class_name Guns
extends Node3D
# Waffen in der Hand: ziehen, zielen, schießen, nachladen, Raketen und Explosionen.
# Getroffen wird auf dem PC des Schützen, die anderen bekommen das Ergebnis gemeldet.

# muz: Mündung, left: linke Hand, sight: Höhe der Visierlinie (Modell: x links, y oben, z vorne)
const DATA := {
	"bat": {"model": "waffe_schlaeger", "melee": true, "dmg": 45.0, "rate": 0.6, "range": 2.4, "noise": 6.0},
	"glock": {"model": "waffe_glock", "ammo": "ammo9", "mag": 17, "dmg": 28.0, "rate": 0.15, "spread": 0.012, "kick": 0.016, "range": 80.0, "reload": 1.3, "snd": "shot_pistol", "noise": 45.0,
		"muz": Vector3(0, 0.055, 0.14), "left": Vector3(0.012, -0.03, 0.012), "sight": 0.078},
	"pistole": {"model": "waffe_pistole", "ammo": "ammo9", "mag": 8, "dmg": 40.0, "rate": 0.2, "spread": 0.010, "kick": 0.024, "range": 80.0, "reload": 1.3, "snd": "shot_pistol", "noise": 45.0,
		"muz": Vector3(0, 0.053, 0.16), "left": Vector3(0.012, -0.03, 0.010), "sight": 0.078},
	"revolver": {"model": "waffe_revolver", "ammo": "ammo9", "mag": 6, "dmg": 64.0, "rate": 0.42, "spread": 0.008, "kick": 0.045, "range": 100.0, "reload": 2.2, "snd": "shot_shotgun", "noise": 60.0,
		"muz": Vector3(0, 0.062, 0.22), "left": Vector3(0.012, -0.02, 0.0), "sight": 0.090},
	"uzi": {"model": "waffe_uzi", "ammo": "ammo9", "mag": 32, "auto": true, "dmg": 20.0, "rate": 0.075, "spread": 0.028, "kick": 0.010, "range": 60.0, "reload": 1.7, "snd": "shot_pistol", "noise": 45.0,
		"muz": Vector3(0, 0.055, 0.22), "left": Vector3(0, 0.012, 0.12), "sight": 0.108},
	"schrot": {"model": "waffe_schrot", "ammo": "shells", "mag": 6, "dmg": 15.0, "pellets": 9, "rate": 0.85, "spread": 0.050, "kick": 0.060, "range": 40.0, "reload": 2.6, "snd": "shot_shotgun", "noise": 65.0,
		"muz": Vector3(0, 0.062, 0.645), "left": Vector3(0, 0.008, 0.33), "sight": 0.085},
	"ak47": {"model": "waffe_ak47", "ammo": "ammo_rifle", "mag": 30, "auto": true, "dmg": 36.0, "rate": 0.1, "spread": 0.018, "kick": 0.017, "range": 160.0, "reload": 2.1, "snd": "shot_rifle", "noise": 70.0,
		"muz": Vector3(0, 0.050, 0.63), "left": Vector3(0, 0.010, 0.23), "sight": 0.112},
	"m4": {"model": "waffe_m4", "ammo": "ammo_rifle", "mag": 30, "auto": true, "dmg": 31.0, "rate": 0.08, "spread": 0.011, "kick": 0.012, "range": 180.0, "reload": 1.9, "snd": "shot_rifle", "noise": 65.0,
		"muz": Vector3(0, 0.055, 0.54), "left": Vector3(0, 0.025, 0.24), "sight": 0.112},
	"gewehr": {"model": "waffe_gewehr", "ammo": "ammo_rifle", "mag": 5, "dmg": 140.0, "rate": 1.25, "spread": 0.002, "kick": 0.070, "range": 400.0, "reload": 2.8, "snd": "shot_rifle", "noise": 90.0, "scope": true,
		"muz": Vector3(0, 0.060, 0.75), "left": Vector3(0, 0.010, 0.24), "sight": 0.112},
	"rpg": {"model": "waffe_raketenwerfer", "ammo": "rocket", "mag": 1, "dmg": 420.0, "rate": 1.0, "spread": 0.004, "kick": 0.090, "range": 300.0, "reload": 3.0, "snd": "shot_rocket", "noise": 90.0, "rocket": true,
		"muz": Vector3(0, 0.085, 0.62), "left": Vector3(0, 0.01, 0.17), "sight": 0.150},
}
const BLAST := 7.0 # Radius einer Explosion
const MASK := 1 | 2 | 8 | 16

var g
var cur = null # Gegenstand aus dem Rucksack oder null
var test_fire := false # für Tests
var test_aim := false
var aim := 0.0 # 0 Hüfte … 1 über das Visier
var reloading := 0.0
var cool := 0.0
var kick := 0.0
var hitmark := 0.0
var kills := 0
var _free := false # Taste muss nach einem Fenster erst losgelassen werden
var _pulled := false
var _raise := 0.0
var _swing := -1.0
var _bob := 0.0
var _view: Node3D
var _view_type := ""
var _body: Node3D
var _body_type := ""
var _rockets := []
var _wear := {} # Kiste oder Fass -> bisheriger Schaden
var _flash: OmniLight3D
var _flash_t := 0.0
var scope: Control


static func is_gun(type: String) -> bool:
	return DATA.has(type)


static func model_of(type: String) -> Node3D:
	return Models.raw(DATA[type].model)


# Waffe vor die Brust einer Figur (Blick nach -z)
static func body_gun(type: String) -> Node3D:
	var n := Node3D.new()
	var m := model_of(type)
	n.add_child(m)
	if DATA[type].has("melee"):
		m.rotation = Vector3(-1.1, PI, 0)
		m.position = Vector3(0.24, 0.82, -0.52)
	else:
		m.rotation.y = PI
		m.position = Vector3(0.10, 0.78, -0.55) if DATA[type].has("reload") and DATA[type].left.z < 0.05 else Vector3(0.12, 0.74, -0.42)
	n.scale = Vector3.ONE * 1.15
	return n


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_flash = OmniLight3D.new()
	_flash.light_color = Color("#ffc070")
	_flash.omni_range = 9.0
	_flash.light_energy = 0.0
	add_child(_flash)


func held() -> String:
	return cur.type if cur != null and g.mode == "foot" else ""


func list() -> Array:
	return g.backpack.items.filter(func(it): return is_gun(it.type))


func hold(it) -> void:
	if it != null and cur != null and is_same(it, cur):
		it = null # dieselbe Taste steckt sie wieder weg
	cur = it
	reloading = 0.0
	_swing = -1.0
	_raise = 0.0
	cool = 0.25
	if it != null:
		g.audio.play("click_on")


func pick(i: int) -> void:
	var l := list()
	if i < l.size():
		hold(l[i])


# Nächste Waffe, nach der letzten kommen leere Hände
func cycle(step: int = 1) -> void:
	var l := list()
	if l.is_empty():
		return
	var at := l.size()
	for i in l.size():
		if cur != null and is_same(l[i], cur):
			at = i
	at = posmod(at + step, l.size() + 1)
	if at < l.size():
		hold(l[at])
	else:
		cur = null


func reserve(type: String) -> int:
	var n := 0
	for it in g.backpack.items:
		if it.type == type:
			n += int(it.get("amount", 0))
	return n


func reload() -> void:
	if cur == null or reloading > 0.0 or not DATA[cur.type].has("mag"):
		return
	var d: Dictionary = DATA[cur.type]
	if int(cur.get("mag", 0)) >= d.mag:
		return
	if reserve(d.ammo) <= 0:
		g.audio.play("dry")
		g.ui.show_hint("Keine %s mehr" % Items.ITEMS[d.ammo].name, 1.5)
		return
	reloading = d.reload
	g.audio.play("reload")


func _finish_reload() -> void:
	var d: Dictionary = DATA[cur.type]
	var need: int = d.mag - int(cur.get("mag", 0))
	for it in g.backpack.items.duplicate():
		if need <= 0:
			break
		if it.type == d.ammo:
			var n := mini(need, int(it.get("amount", 0)))
			it["amount"] = int(it.get("amount", 0)) - n
			cur["mag"] = int(cur.get("mag", 0)) + n
			need -= n
			if it.amount <= 0:
				g.backpack.remove(it)


# Blickwinkel und Mausgefühl beim Zielen
func fov(base: float) -> float:
	if cur == null or aim <= 0.0:
		return base
	return lerpf(base, 16.0 if DATA[cur.type].get("scope", false) else 48.0, aim)


func sens() -> float:
	return fov(72.0) / 72.0 if cur != null else 1.0


# In jedem Bild. active: zu Fuß, wach, kein Fenster offen
func update(delta: float, active: bool) -> void:
	if cur != null and not g.backpack.items.any(func(it): return is_same(it, cur)):
		cur = null
	hitmark = maxf(0.0, hitmark - delta * 5.0)
	cool -= delta
	_flash_t -= delta
	_flash.light_energy = 5.0 if _flash_t > 0.0 else 0.0
	kick = lerpf(kick, 0.0, 1.0 - exp(-delta * 9.0))
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var lmb := test_fire or (captured and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	var rmb := test_aim or (captured and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))
	for pad in Input.get_connected_joypads():
		lmb = lmb or Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_RIGHT) > 0.5
		rmb = rmb or Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_LEFT) > 0.5
	if not active:
		_free = false
	elif not lmb:
		_free = true
	var melee: bool = cur != null and DATA[cur.type].has("melee")
	aim = move_toward(aim, 1.0 if active and rmb and cur != null and not melee and reloading <= 0.0 else 0.0, delta * 6.0)
	if active and cur != null:
		_raise = minf(1.0, _raise + delta * 4.0)
		var d: Dictionary = DATA[cur.type]
		if reloading > 0.0:
			reloading -= delta
			if reloading <= 0.0:
				_finish_reload()
		elif lmb and _free and cool <= 0.0 and (d.get("auto", false) or not _pulled):
			if melee:
				_swing = 0.0
				cool = d.rate
				g.audio.play("swing")
				g.player.gesture("attack-melee-right")
				_pulled = false
			elif int(cur.get("mag", 0)) <= 0:
				_pulled = true
				cool = 0.3
				if reserve(d.ammo) > 0:
					reload()
				else:
					g.audio.play("dry")
					g.ui.show_hint("Keine %s mehr" % Items.ITEMS[d.ammo].name, 1.5)
			else:
				_pulled = true
				_fire(d)
		if not lmb:
			_pulled = false
	if _swing >= 0.0:
		var before := _swing
		_swing += delta
		if before < 0.16 and _swing >= 0.16:
			_strike()
		if _swing > 0.5:
			_swing = -1.0
	g.player.armed = cur != null
	_update_view(delta)
	_update_body()
	if scope:
		scope.visible = cur != null and DATA[cur.type].get("scope", false) and aim > 0.85 and g.foot_cam == "first" and g.mode == "foot"


func _aim_ray() -> Array:
	var dir: Vector3 = -g.cam.global_basis.z
	var from: Vector3 = g.cam.global_position
	if g.foot_cam != "first":
		from += dir * 4.0
	return [from, dir]


func _muzzle(d: Dictionary) -> Vector3:
	var m: Node3D = _view if g.foot_cam == "first" else _body
	if m and m.is_inside_tree() and m.get_child_count() > 0:
		return (m.get_child(0) as Node3D).to_global(d.muz)
	return g.player.global_position + Vector3(0, 1.2, 0)


func _query(from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = MASK
	q.collide_with_areas = true
	q.exclude = [g.player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q)


func _fire(d: Dictionary) -> void:
	cur["mag"] = int(cur.get("mag", 0)) - 1
	cool = d.rate
	var r := _aim_ray()
	var muz := _muzzle(d)
	var spread: float = d.spread * lerpf(1.0, 0.3, aim) * (1.0 + minf(1.5, g.player.speed * 0.2))
	g.audio.play(d.snd)
	_flash_at(muz)
	kick = minf(1.0, kick + 0.6)
	g.cam_pitch = minf(1.1, g.cam_pitch + d.kick * (0.6 if aim > 0.5 else 1.0))
	g.cam_yaw += randf_range(-0.35, 0.35) * d.kick
	g.zombies.noise(g.player.global_position, d.noise)
	if d.get("rocket", false):
		var dir := _scatter(r[1], spread)
		var hit0 := _query(r[0], r[0] + dir * 300.0)
		var goal: Vector3 = hit0.position if hit0 else r[0] + dir * 300.0
		# steht etwas direkt vor dem Rohr, startet die Rakete am Kopf
		if _query(r[0], muz):
			muz = r[0]
		dir = (goal - muz).normalized() if goal.distance_to(muz) > 1.0 else dir
		_launch(muz, dir, true)
		g.net._send("shot", [g.net.me(), cur.type, muz, muz + dir])
		return
	var hurt := {} # Zombie -> [Schaden, Kopf]
	var last := Vector3.ZERO
	for i in int(d.get("pellets", 1)):
		var dir := _scatter(r[1], spread)
		var hit := _query(r[0], r[0] + dir * d.range)
		last = hit.position if hit else r[0] + dir * d.range
		if i < 4:
			_tracer(muz, last)
		if not hit:
			continue
		var c: Object = hit.collider
		if c.has_meta("z"):
			var z = c.get_meta("z")
			var head := c is Area3D
			var fall: float = clampf(1.3 - r[0].distance_to(last) / d.range, 0.35, 1.0)
			var e: Array = hurt.get(z, [0.0, false, last])
			e[0] += d.dmg * fall * (1.8 if head else 1.0)
			e[1] = e[1] or head
			hurt[z] = e
		else:
			_puff(last, hit.normal, Color("#c9b592") if c is StaticBody3D else Color("#ffd27a"), 5)
			if c is StaticBody3D:
				_wear_down(last, d.dmg, dir)
	for z in hurt:
		_puff(hurt[z][2], -r[1], Zombies.BLOOD, 9)
		g.zombies.hit(z, hurt[z][0], r[1] * 3.0)
		hitmark = 1.0
	g.net._send("shot", [g.net.me(), cur.type, muz, last])


func _scatter(dir: Vector3, s: float) -> Vector3:
	var side := dir.cross(Vector3.UP).normalized()
	var up := side.cross(dir)
	var a := randf() * TAU
	var k := sqrt(randf()) * s
	return (dir + side * cos(a) * k + up * sin(a) * k).normalized()


# Schlag mit dem Schläger: bis zu zwei Gegner vor einem
func _strike() -> void:
	if cur == null or not DATA[cur.type].has("melee"):
		return
	var d: Dictionary = DATA[cur.type]
	var f := Vector3(-sin(g.cam_yaw), 0, -cos(g.cam_yaw))
	var pp: Vector3 = g.player.global_position
	var n := 0
	for z in g.zombies.near(pp, d.range + 0.3):
		var to: Vector3 = z.global_position - pp
		to.y = 0.0
		if to.length() > 0.6 and to.normalized().dot(f) < 0.55:
			continue
		if not g.zombies.sees(pp, z.global_position):
			continue
		_puff(z.global_position + Vector3(0, 1.2, 0), f, Zombies.BLOOD, 8)
		g.zombies.hit(z, d.dmg, f * 5.0)
		n += 1
		if n >= 2:
			break
	if n > 0:
		hitmark = 1.0
		g.audio.play("thud_l")
		return
	var r := _aim_ray()
	var hit := _query(r[0], r[0] + r[1] * d.range)
	if hit and hit.collider is StaticBody3D:
		g.audio.play("thud_m")
		_wear_down(hit.position, d.dmg, r[1])


# Kisten, Fässer, Tonnen und Schilder gehen nach einigen Treffern kaputt
func _wear_down(p: Vector3, dmg: float, dir: Vector3) -> void:
	for e in _breaks(p, 1.0):
		if e.kind in ["crate", "barrel", "bin", "sign", "light"]:
			_wear[e.id] = _wear.get(e.id, 0.0) + dmg
			if _wear[e.id] >= 80.0:
				_smash(e, dir * 4.0)
			return


func _breaks(p: Vector3, r: float) -> Array:
	var out := []
	for e in g.breaker.by_id.values():
		for q in e.pts:
			if Vector2(q.x - p.x, q.z - p.z).length() < r + e.r and p.y > q.y - r and p.y < q.y + e.h + r:
				out.append(e)
				break
	return out


func _smash(e, vel: Vector3) -> void:
	if e.box_id != "":
		if g.net.active and g.net.locks.has("c:" + e.box_id):
			return
		g.spill_container(e.box_id, vel)
	g.net._send("broke", [e.id, vel])
	g.breaker.smash(e.id, vel)


# ---------------------------------------------------------------------------
# Raketen
# ---------------------------------------------------------------------------
func _launch(pos: Vector3, dir: Vector3, own: bool) -> void:
	var n := Node3D.new()
	var m := Models.raw("ding_rakete")
	m.rotation.y = PI
	n.add_child(m)
	add_child(n)
	n.look_at_from_position(pos, pos + dir, Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT)
	var fire := OmniLight3D.new()
	fire.light_color = Color("#ff9a40")
	fire.omni_range = 12.0
	fire.light_energy = 4.0
	n.add_child(fire)
	var s := _smoke(40, 0.9, 0.35, Color(0.8, 0.78, 0.74, 0.6))
	s.one_shot = false
	s.explosiveness = 0.0
	n.add_child(s)
	s.emitting = true
	_rockets.append({"node": n, "dir": dir, "own": own, "t": 0.0})


func _physics_process(delta: float) -> void:
	for k in _rockets.duplicate():
		var n: Node3D = k.node
		var from := n.global_position
		var to: Vector3 = from + k.dir * 48.0 * delta
		k.t += delta
		var hit := _query(from, to)
		if hit or k.t > 6.0:
			_rockets.erase(k)
			n.queue_free()
			if k.own:
				explode(hit.position if hit else to)
			continue
		n.global_position = to


# Explosion einer eigenen Rakete: Schaden berechnet nur dieser PC
func explode(p: Vector3) -> void:
	boom(p)
	g.net._send("boom", [p])
	for z in g.zombies.near(p, BLAST):
		var d: float = z.global_position.distance_to(p)
		var away: Vector3 = (z.global_position - p).normalized() * 9.0
		away.y = 0.0
		g.zombies.hit(z, 420.0 * (1.0 - 0.75 * d / BLAST), away)
		hitmark = 1.0
	for e in _breaks(p, 4.0):
		var v: Vector3 = e.pts[0] - p
		v.y = 0.0
		_smash(e, v.normalized() * 9.0)
	for vid in g.vehicles:
		var v: Car = g.vehicles[vid]
		var to := v.global_position - p
		var d := maxf(0.0, to.length() - v.half_w)
		if d > BLAST:
			continue
		to.y = 0.0
		var push := to.normalized() * v.mass * 9.0 * (1.0 - d / BLAST)
		if v.remote:
			g.net._send("ram", [vid, "rakete%d" % randi(), push, Vector3.ZERO])
		else:
			v.ram(push, Vector3.ZERO)
			if g.net.active and not (g.mode == "car" and v == g.car):
				g.rams.shoved[vid] = [0.0, 0.0]
	if g.mode == "foot":
		var d: float = (g.player.global_position + Vector3(0, 0.8, 0)).distance_to(p)
		if d < BLAST:
			g.hurt(95.0 * (1.0 - d / BLAST), "Du hast dich selbst in die Luft gesprengt.")


# Feuerball, Rauch, Trümmer und Knall (auf allen PCs)
func boom(p: Vector3) -> void:
	for k in _rockets.duplicate():
		if not k.own and k.node.global_position.distance_to(p) < 25.0:
			k.node.queue_free()
			_rockets.erase(k)
	g.zombies.noise(p, 90.0)
	g.snd("boom", p, 500.0)
	var ball := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	ball.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(3.0, 1.5, 0.5, 0.95)
	ball.material_override = mat
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ball)
	ball.global_position = p
	ball.scale = Vector3.ONE * 0.5
	var l := OmniLight3D.new()
	l.light_color = Color("#ffa050")
	l.omni_range = 30.0
	l.light_energy = 14.0
	add_child(l)
	l.global_position = p + Vector3(0, 1, 0)
	var tw := create_tween().set_parallel()
	tw.tween_property(ball, "scale", Vector3.ONE * 2.6, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mat, "albedo_color", Color(1.2, 0.3, 0.05, 0.0), 0.26)
	tw.tween_property(l, "light_energy", 0.0, 0.5)
	tw.chain().tween_callback(func():
		ball.queue_free()
		l.queue_free())
	var f := _smoke(34, 0.55, 1.5, Color(3.0, 1.1, 0.25, 0.95))
	add_child(f)
	f.global_position = p + Vector3(0, 0.5, 0)
	f.emitting = true
	get_tree().create_timer(1.0).timeout.connect(f.queue_free)
	var s := _smoke(46, 2.6, 1.5, Color(0.16, 0.14, 0.13, 0.85))
	add_child(s)
	s.global_position = p + Vector3(0, 0.6, 0)
	s.emitting = true
	get_tree().create_timer(3.2).timeout.connect(s.queue_free)
	g.breaker._chips(p + Vector3(0, 0.3, 0), Vector3(0, 0, 9), Color("#5a4a3a"), 40)
	var d: float = g.cam.global_position.distance_to(p)
	g.shake = maxf(g.shake, clampf(1.6 - d / 30.0, 0.0, 1.4))


func _smoke(n: int, life: float, size: float, col: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = n
	p.lifetime = life
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = size * 0.8
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = size * 0.6
	p.initial_velocity_max = size * 3.0
	p.damping_min = size
	p.damping_max = size * 2.0
	p.gravity = Vector3(0, 0.9, 0)
	p.scale_amount_min = size * 0.8
	p.scale_amount_max = size * 2.0
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.4))
	grow.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = grow
	var gr := Gradient.new()
	gr.set_color(0, col)
	gr.set_color(1, Color(col.r, col.g, col.b, 0.0))
	p.color_ramp = gr
	var q := QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = _blob()
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static var _blob_tex: GradientTexture2D


static func _blob() -> Texture2D:
	if _blob_tex == null:
		var gr := Gradient.new()
		gr.set_color(0, Color.WHITE)
		gr.set_color(1, Color(1, 1, 1, 0))
		_blob_tex = GradientTexture2D.new()
		_blob_tex.gradient = gr
		_blob_tex.fill = GradientTexture2D.FILL_RADIAL
		_blob_tex.fill_from = Vector2(0.5, 0.5)
		_blob_tex.fill_to = Vector2(0.5, 0.0)
		_blob_tex.width = 64
		_blob_tex.height = 64
	return _blob_tex


# ---------------------------------------------------------------------------
# Effekte
# ---------------------------------------------------------------------------
func _flash_at(p: Vector3) -> void:
	_flash.global_position = p
	_flash_t = 0.05
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.22, 0.22)
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = _blob()
	m.albedo_color = Color(3.0, 1.9, 0.8)
	q.material_override = m
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	q.global_position = p
	get_tree().create_timer(0.045).timeout.connect(q.queue_free)


func _tracer(a: Vector3, b: Vector3) -> void:
	var len := a.distance_to(b)
	if len < 1.5:
		return
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.012, 0.012, 1.0)
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(2.2, 1.7, 0.9, 0.55)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var dir := (b - a) / len
	mi.look_at_from_position((a + b) / 2.0, b, Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT)
	mi.scale.z = len
	var tw := create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, 0.08)
	tw.tween_callback(mi.queue_free)


func _puff(p: Vector3, n: Vector3, col: Color, cnt: int) -> void:
	var s := CPUParticles3D.new()
	s.one_shot = true
	s.explosiveness = 1.0
	s.amount = cnt
	s.lifetime = 0.5
	s.local_coords = false
	s.direction = n
	s.spread = 50.0
	s.initial_velocity_min = 1.0
	s.initial_velocity_max = 3.5
	s.gravity = Vector3(0, -9.8, 0)
	s.scale_amount_min = 0.5
	s.scale_amount_max = 1.3
	var bm := BoxMesh.new()
	bm.size = Vector3(0.035, 0.035, 0.035)
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	bm.material = m
	s.mesh = bm
	add_child(s)
	s.global_position = p
	s.emitting = true
	get_tree().create_timer(0.8).timeout.connect(s.queue_free)


# Schuss eines Mitspielers
func remote_shot(type: String, a: Vector3, b: Vector3) -> void:
	if not DATA.has(type) or DATA[type].has("melee") or not a.is_finite() or not b.is_finite():
		return
	var d: Dictionary = DATA[type]
	g.snd(d.snd, a, 260.0)
	_flash_at(a)
	g.zombies.noise(a, d.noise)
	if d.get("rocket", false):
		_launch(a, (b - a).normalized(), false)
	else:
		_tracer(a, b)


# ---------------------------------------------------------------------------
# Waffe im Bild: aus den Augen (mit Händen) und an der Figur
# ---------------------------------------------------------------------------
func _update_view(delta: float) -> void:
	var want: String = cur.type if cur != null and g.mode == "foot" and g.foot_cam == "first" and g.state in ["play", "pause"] and g.sleeping < 0.0 else ""
	var vk := want + str(g.ui.editor.look) if want != "" else ""
	if vk != _view_type:
		_view_type = vk
		if _view:
			_view.queue_free()
			_view = null
		if want != "":
			_view = Node3D.new()
			var m := model_of(want)
			m.rotation.y = PI
			_view.add_child(m)
			_hands(m, DATA[want])
			Models.set_shadows(_view, false)
			g.cam.add_child(_view)
	if _view == null:
		return
	var d: Dictionary = DATA[want]
	_bob += delta * g.player.speed * 1.7
	var sway := Vector3(sin(_bob) * 0.006, -absf(cos(_bob)) * 0.007, 0) * minf(1.0, g.player.speed / 4.0) * (1.0 - aim * 0.8)
	if d.has("melee"):
		var t := clampf(_swing / 0.5, 0.0, 1.0) if _swing >= 0.0 else 0.0
		var s := sin(minf(1.0, t * 1.8) * PI)
		_view.position = Vector3(0.24 - 0.22 * s, -0.27 + 0.05 * s, -0.42 - 0.16 * s) + sway
		_view.rotation = Vector3(0.95 - 1.75 * s, 0.25 + 0.5 * s, -0.15 + 0.35 * s)
	else:
		var long: bool = d.left.z > 0.05
		var hip := Vector3(0.15, -0.17, -0.34) if long else Vector3(0.13, -0.15, -0.42)
		var sight := Vector3(0, -d.sight, -0.24 if long else -0.36)
		_view.position = hip.lerp(sight, smoothstep(0.0, 1.0, aim)) + sway + Vector3(0, 0, kick * (0.05 if aim < 0.5 else 0.025))
		_view.rotation = Vector3(kick * 0.10 * (1.0 - aim * 0.7), 0.03 * (1.0 - aim), 0)
		if reloading > 0.0:
			var r := sin(clampf(1.0 - reloading / d.reload, 0.0, 1.0) * PI)
			_view.position += Vector3(0, -0.10 * r, 0.02 * r)
			_view.rotation += Vector3(0.45 * r, 0, 0.5 * r)
	var up := 1.0 - _raise
	_view.position.y -= 0.35 * up * up
	_view.rotation.x -= 0.8 * up * up
	_view.visible = not (d.get("scope", false) and aim > 0.85)


func _hands(m: Node3D, d: Dictionary) -> void:
	var lk: Dictionary = g.ui.editor.look
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Look.SKIN[lk.skin]
	skin.roughness = 0.8
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Look.CLOTH[lk.shirt]
	cloth.roughness = 0.9
	var hand := func(at: Vector3, elbow: Vector3, right: bool) -> void:
		var fist := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 1.0
		s.radial_segments = 16
		s.rings = 8
		fist.mesh = s
		fist.material_override = skin
		fist.position = at
		fist.scale = Vector3(0.062, 0.088, 0.070) if right else Vector3(0.082, 0.052, 0.088)
		m.add_child(fist)
		for i in 2:
			var arm := MeshInstance3D.new()
			var c := CylinderMesh.new()
			var a := at.lerp(elbow, 0.0 if i == 0 else 0.3)
			var b := at.lerp(elbow, 0.34 if i == 0 else 1.0)
			c.top_radius = 0.022 if i == 0 else 0.036
			c.bottom_radius = 0.026 if i == 0 else 0.048
			c.height = a.distance_to(b)
			arm.mesh = c
			arm.material_override = skin if i == 0 else cloth
			var y := (a - b).normalized()
			var x := y.cross(Vector3(0, 0, 1)).normalized()
			arm.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0)
			m.add_child(arm)
	if d.has("melee"):
		hand.call(Vector3(0, 0, -0.03), Vector3(-0.12, -0.36, -0.22), true)
		hand.call(Vector3(0, 0, 0.055), Vector3(0.20, -0.34, -0.16), true)
	else:
		hand.call(Vector3(0, -0.022, -0.018), Vector3(-0.10, -0.24, -0.36), true)
		hand.call(d.left + (Vector3(0.012, -0.022, 0) if d.left.z > 0.05 else Vector3(0.02, -0.02, 0)), Vector3(0.24, -0.26, -0.22), d.left.z <= 0.05)


func _update_body() -> void:
	var want := held() if g.foot_cam != "first" else ""
	if want == _body_type and (want == "" or is_instance_valid(_body)):
		return
	_body_type = want
	if is_instance_valid(_body):
		_body.queue_free()
	_body = null
	if want != "":
		_body = body_gun(want)
		g.player.model.add_child(_body)
