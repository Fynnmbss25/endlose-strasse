class_name Breaker
extends Node3D
# Hindernisse, die beim Dagegenfahren kaputtgehen: Strommasten, Schilder, Bäume, Fässer, Kisten …
# Geprüft wird kurz vor dem Aufprall. Ist das Auto schnell genug, wird das Hindernis durch
# umkippende oder wegfliegende Teile ersetzt; sonst bleibt es fest stehen.

# min: nötiges Tempo (m/s), loss: Anteil des Tempos, den das Auto verliert, fall: kippt um statt wegzufliegen
const KINDS := {
	"pole": {"min": 9.0, "loss": 0.38, "fall": true, "snd": "crash_wood", "chip": Color("#6a4e36"), "n": 26},
	"sign": {"min": 3.0, "loss": 0.04, "fall": true, "snd": "crash_metal", "chip": Color("#8d9296"), "n": 8},
	"board": {"min": 9.0, "loss": 0.3, "fall": true, "snd": "crash_wood", "chip": Color("#7d5c3e"), "n": 40},
	"fence": {"min": 3.0, "loss": 0.05, "fall": true, "snd": "crash_metal", "chip": Color("#8d9296"), "n": 8},
	"tree": {"min": 12.0, "loss": 0.5, "fall": true, "snd": "crash_wood", "chip": Color("#4d5f34"), "n": 40},
	"trunk": {"min": 7.0, "loss": 0.22, "fall": true, "snd": "crash_wood", "chip": Color("#8a7355"), "n": 24},
	"bush": {"min": 3.0, "loss": 0.05, "fall": false, "snd": "crash_wood", "chip": Color("#6c7342"), "n": 22, "gone": true},
	"barrel": {"min": 3.0, "loss": 0.09, "fall": false, "snd": "crash_metal", "chip": Color("#7b4a34"), "n": 6},
	"bin": {"min": 3.0, "loss": 0.05, "fall": false, "snd": "crash_metal", "chip": Color("#c9c2b4"), "n": 12},
	"crate": {"min": 3.0, "loss": 0.08, "fall": false, "snd": "crash_wood", "chip": Color("#9a7448"), "n": 18, "planks": true},
	"light": {"min": 1.5, "loss": 0.01, "fall": false, "snd": "thud_s", "chip": Color("#b08d62"), "n": 5},
}
const CELL := 16.0


class Entry extends RefCounted:
	var id := ""
	var kind := ""
	var pts: Array[Vector3] = [] # Fußpunkte in der Welt
	var r := 0.3
	var h := 1.0
	var shapes: Array = [] # CollisionShape3D
	var take: Callable # liefert das sichtbare Teil als Node3D (Ursprung = Fußpunkt) und entfernt das Original
	var after: Callable # Zusätzliches, z. B. Leitungen kappen
	var box_id := "" # Behälter, dessen Inhalt herausfällt


var g
var broken := {} # Kennung -> true (wird gespeichert)
var grid := {} # Feld -> [Entry]
var by_id := {}
var falling := [] # [Knoten, Achse, Winkel, Tempo, Zielwinkel, Grundausrichtung]
var loose := [] # [Körper, Restzeit]
var hits := 0 # für Tests


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func reset(ids: Array = []) -> void:
	broken.clear()
	for i in ids:
		broken[str(i)] = true
	for l in loose:
		l[0].queue_free()
	loose.clear()


# owner: verschwindet dieser Knoten (Abschnitt entladen), verschwinden auch seine Hindernisse
func add(e: Entry, owner_node: Node) -> void:
	by_id[e.id] = e
	for p in e.pts:
		var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
		if not grid.has(c):
			grid[c] = []
		grid[c].append(e)
	if not owner_node.has_meta("brk"):
		var list := []
		owner_node.set_meta("brk", list)
		owner_node.tree_exiting.connect(func():
			for x in list:
				_forget(x))
	owner_node.get_meta("brk").append(e)


func _forget(e: Entry) -> void:
	if by_id.get(e.id) == e:
		by_id.erase(e.id)
	for p in e.pts:
		var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
		if grid.has(c):
			grid[c].erase(e)
			if grid[c].is_empty():
				grid.erase(c)


# In jedem Physik-Schritt für jedes selbst berechnete Auto
func check(v: Car, delta: float) -> void:
	var vel := v.linear_velocity
	var sp := vel.length()
	if sp < 1.5 or v.freeze:
		return
	var p := v.global_position
	var inv := v.global_transform.affine_inverse()
	var lv := v.global_basis.inverse() * vel
	var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var cell = grid.get(c + Vector2i(dx, dz))
			if cell == null:
				continue
			for e: Entry in cell.duplicate():
				for q in e.pts:
					if absf(q.x - p.x) > 8.0 or absf(q.z - p.z) > 8.0:
						continue
					if p.y - 0.4 > q.y + e.h or p.y + v.top_y < q.y:
						continue
					var l := inv * Vector3(q.x, p.y, q.z)
					if lv.x * l.x + lv.z * l.z <= 0.0:
						continue # fährt davon weg
					if _touch(l, lv, v, e.r, delta):
						_hit(v, e, vel, sp)
						vel = v.linear_velocity
						sp = vel.length()
						break
	

func _touch(l: Vector3, lv: Vector3, v: Car, r: float, delta: float) -> bool:
	for k in 4:
		var s := l - lv * delta * float(k)
		var ox := maxf(0.0, absf(s.x) - v.half_w)
		var oz := maxf(0.0, absf(s.z) - v.half_len)
		if ox * ox + oz * oz < (r + 0.06) * (r + 0.06):
			return true
	return false


func _hit(v: Car, e: Entry, vel: Vector3, sp: float) -> void:
	var k: Dictionary = KINDS[e.kind]
	if sp < k.min:
		return
	if e.box_id != "" and g.net.active and g.net.locks.has("c:" + e.box_id):
		return # ein Mitspieler hat die Kiste gerade offen
	hits += 1
	var loss: float = k.loss * [1.0, 0.75, 0.55][v.lvl("armor")]
	v.linear_velocity = vel * (1.0 - loss)
	if loss * sp > 1.0:
		v.apply_torque_impulse(Vector3(0, randf_range(-1, 1) * v.mass * loss * sp * 0.12, 0))
	if e.box_id != "":
		g.spill_container(e.box_id, vel)
	g.net._send("broke", [e.id, vel])
	smash(e.id, vel)
	if v == g.car and g.mode == "car":
		g.shake = maxf(g.shake, minf(1.2, loss * sp * 0.16))


# Zerstören mit Teilen, Staub und Geräusch (auch für Meldungen von Mitspielern)
func smash(id: String, vel: Vector3) -> void:
	if broken.has(id):
		return
	broken[id] = true
	var e: Entry = by_id.get(id)
	if e == null:
		return # gerade nicht in der Nähe
	var k: Dictionary = KINDS[e.kind]
	_forget(e)
	for s in e.shapes:
		if is_instance_valid(s):
			s.queue_free()
	var base: Vector3 = e.pts[0]
	if e.pts.size() > 1:
		base = Vector3.ZERO
		for q in e.pts:
			base += q / e.pts.size()
	var n: Node3D = e.take.call() if e.take.is_valid() else null
	if e.after.is_valid():
		e.after.call()
	if n:
		if k.fall:
			# schräg zur Seite kippen, damit es nicht vor der Kamera liegt (bei allen Mitspielern gleich)
			_topple(n, base, vel.rotated(Vector3.UP, 0.95 if e.id.hash() % 2 == 0 else -0.95), e.h)
		elif k.get("planks", false):
			n.queue_free()
			_planks(base, vel)
		elif k.get("gone", false):
			n.queue_free()
		else:
			_fling(n, base, vel, e.r, e.h)
	_chips(base + Vector3(0, minf(0.8, e.h * 0.5), 0), vel, k.chip, k.n)
	var d: float = g.cam.global_position.distance_to(base)
	if d < 150.0:
		g.audio.play(k.snd, -minf(30.0, d * 0.22))


func _topple(n: Node3D, base: Vector3, vel: Vector3, h: float) -> void:
	var dir := Vector3(vel.x, 0, vel.z).normalized()
	if dir == Vector3.ZERO:
		dir = Vector3.FORWARD
	var axis := Vector3.UP.cross(dir).normalized()
	# am Boden (auch am Hang) liegen bleiben
	var tip := base + dir * h
	var rise := Shape.ground_height(tip.x, tip.z) - base.y
	var goal := clampf(PI / 2.0 - atan2(rise, h), 0.9, 2.1)
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	falling.append([n, axis, 0.0, clampf(vel.length() * 0.09, 0.5, 2.6), goal, n.global_basis])


func _body(size: Vector3, pos: Vector3, vel: Vector3, life: float) -> RigidBody3D:
	var b := RigidBody3D.new()
	b.collision_layer = 0
	b.collision_mask = 1
	b.mass = 8.0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	b.add_child(cs)
	b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	add_child(b)
	b.global_position = pos
	b.linear_velocity = vel * randf_range(0.75, 1.1) + Vector3(randf_range(-2, 2), randf_range(2.0, 5.0), randf_range(-2, 2))
	b.angular_velocity = Vector3(randf_range(-7, 7), randf_range(-5, 5), randf_range(-7, 7))
	loose.append([b, life])
	while loose.size() > 40:
		loose.pop_front()[0].queue_free()
	return b


func _fling(n: Node3D, base: Vector3, vel: Vector3, r: float, h: float) -> void:
	var b := _body(Vector3(r * 1.7, h * 0.95, r * 1.7), base + Vector3(0, h * 0.5 + 0.05, 0), vel, 20.0)
	var gb := n.global_basis
	if n.get_parent():
		n.get_parent().remove_child(n)
	b.add_child(n)
	n.transform = Transform3D(gb, Vector3(0, -h * 0.5, 0))
	b.reset_physics_interpolation()


func _planks(base: Vector3, vel: Vector3) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#8f6b43")
	mat.roughness = 0.95
	for i in 6:
		var size := Vector3(0.12, 0.03, randf_range(0.45, 0.8))
		var b := _body(size, base + Vector3(randf_range(-0.3, 0.3), 0.2 + i * 0.1, randf_range(-0.3, 0.3)), vel * 0.8, 15.0)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = mat
		b.add_child(mi)
		b.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
		b.reset_physics_interpolation()


func _chips(pos: Vector3, vel: Vector3, col: Color, n: int) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = n
	p.lifetime = 1.6
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.4
	p.direction = (Vector3(vel.x, 0, vel.z).normalized() + Vector3(0, 0.7, 0)).normalized()
	p.spread = 45.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 3.0 + vel.length() * 0.6
	p.angular_velocity_min = -400.0
	p.angular_velocity_max = 400.0
	p.particle_flag_rotate_y = true
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.4
	var bm := BoxMesh.new()
	bm.size = Vector3(0.09, 0.03, 0.16)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	bm.material = mat
	p.mesh = bm
	add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)


func _process(delta: float) -> void:
	for f in falling.duplicate():
		if not is_instance_valid(f[0]) or not f[0].is_inside_tree():
			falling.erase(f)
			continue
		f[3] += sin(maxf(f[2], 0.12)) * 3.4 * delta
		f[2] += f[3] * delta
		if f[2] >= f[4]:
			f[2] = f[4]
			if f[3] > 0.6:
				f[3] *= -0.18 # kleiner Nachfederer
			else:
				falling.erase(f)
		f[0].global_basis = Basis(f[1], f[2]) * f[5]
	for l in loose.duplicate():
		l[1] -= delta
		if l[1] <= 0.0:
			loose.erase(l)
			l[0].queue_free()
