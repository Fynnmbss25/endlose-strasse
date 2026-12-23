class_name Zombies
extends Node3D
# Zombies an Orten mit Beute. Welche wo stehen, folgt aus dem Weltseed. Bewegt werden sie im
# Mehrspieler von genau einem PC: dem Spieler mit der kleinsten Nummer in der Nähe.

const KINDS := {
	"normal": {"hp": 100.0, "walk": 1.2, "run": 4.4, "dmg": 13.0, "every": 1.4, "size": 1.0, "wide": 1.0},
	"runner": {"hp": 65.0, "walk": 1.5, "run": 6.2, "dmg": 10.0, "every": 1.1, "size": 0.94, "wide": 0.88},
	"brute": {"hp": 280.0, "walk": 0.9, "run": 3.3, "dmg": 27.0, "every": 2.0, "size": 1.2, "wide": 1.25},
}
const BLOOD := Color("#4d5b2a")
const AWAKE := 90.0 # weiter weg stehen sie still
const LOSE := 38.0 # so weit verfolgen sie einen
const SKINS := [Color("#8fa078"), Color("#7d9384"), Color("#a3a07c"), Color("#6f8268")]


class Z extends CharacterBody3D:
	var id := ""
	var site := -1
	var kind := "normal"
	var hp := 100.0
	var dead := false
	var home := Vector3.ZERO
	var fig: Node3D
	var anim: AnimationPlayer
	var cur := ""
	var st := 0 # 0 steht, 1 geht, 2 rennt, 3 schlägt
	var yaw := 0.0
	var mine := true
	var target := 0 # Spielernummer, 0 = keiner
	var lost := 0.0
	var goal := Vector3.ZERO
	var dir := Vector3.ZERO
	var side := 1.0
	var think := 0.0
	var steer := 0.0
	var stuck := 0.0
	var cool := 0.0
	var wind := -1.0 # Ausholen: Zeit bis zum Treffer
	var roam := 0.0
	var groan := 3.0
	var push := Vector3.ZERO
	var car_cool := 0.0
	var npos := Vector3.ZERO # Meldung des zuständigen PCs
	var nyaw := 0.0
	var gone := 0.0
	var head: Area3D


var g
var all := {} # Kennung -> Z
var _queue := [] # [Ort, Wartebilder]
var _crumbs := {} # Spielernummer -> letzte Positionen (Spur durch Türen)
var _own_t := 0.0
var _net_t := 0.0
var _looks := []


func on_site(site: Dictionary) -> void:
	_queue.append([site, 4])


func clear() -> void:
	for z in all.values():
		z.queue_free()
	all.clear()
	_queue.clear()
	_crumbs.clear()


func remove_site(i: int) -> void:
	_queue = _queue.filter(func(q): return q[0].def.i != i)
	for id in all.keys():
		if all[id].site == i:
			all[id].queue_free()
			all.erase(id)


# Wie viele stehen an diesem Ort? Etwa jeder dritte Ort ist betroffen, die ersten beiden nie.
func plan(d: Dictionary) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = ("zombies:%d:%d" % [d.i, Shape.seed_value]).hash()
	var danger: float = g.danger_at(d.zc)
	if d.i < 2 or d.type == "billboard" or r.randf() > 0.30 + 0.15 * danger + (0.10 if g.hardcore else 0.0):
		return []
	var n := 1 + r.randi() % 2 + int(danger * 1.6 + r.randf() * 0.7) + (1 if g.hardcore else 0)
	var out := []
	for k in n:
		var x := r.randf()
		var kind := "normal"
		if x > 0.88 - 0.08 * danger and d.i > 6:
			kind = "brute"
		elif x > 0.62 and d.i > 3:
			kind = "runner"
		var spots := []
		for a in 14:
			spots.append(Vector2(r.randf_range(-0.92, 0.92) * d.hw, r.randf_range(-0.92, 0.92) * d.hl))
		out.append({"id": "z%d-%d" % [d.i, k], "kind": kind, "spots": spots, "yaw": r.randf() * TAU, "look": r.randi() % 6})
	return out


func _spawn_site(site: Dictionary) -> void:
	var d: Dictionary = site.def
	for e in plan(d):
		if g.taken.has(e.id) or all.has(e.id):
			continue
		for s in e.spots:
			var w := Shape.site_to_world(d, s.x, s.y)
			var p := Vector3(w.x, d.h0 + 0.3, w.y)
			if Shape.dist_to_road(p.x, p.z) > Shape.ROAD_HALF + 2.0 and _is_free(p):
				add(e.id, e.kind, p, e.yaw, e.look, d.i)
				break


func _is_free(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.5
	c.height = 1.7
	q.shape = c
	q.transform.origin = p + Vector3(0, 0.95, 0)
	q.collision_mask = 1 | 2 | 8
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _figure(i: int) -> Node3D:
	if _looks.is_empty():
		for k in 6:
			var d := Look.DEFAULT.duplicate()
			d.merge({"hair": [0, 5, 1, 4, 0, 5][k], "hairc": [0, 5, 1, 0, 2, 0][k], "beard": [0, 2, 0, 0, 1, 0][k], "glasses": 0, "shirt": [11, 9, 8, 4, 10, 1][k],
				"pants": [12, 9, 12, 11, 8, 12][k], "long": k % 2, "shoes": 12, "skinc": SKINS[k % 4], "dirt": 0.35, "eye": Color("#ff5a1e")}, true)
			_looks.append(Look.figure(d))
	return _looks[i % 6].duplicate()


func _exit_tree() -> void:
	for f in _looks:
		f.free()
	_looks.clear()


func add(id: String, kind: String, p: Vector3, yaw: float, look: int, site: int) -> Z:
	var k: Dictionary = KINDS[kind]
	var z := Z.new()
	z.id = id
	z.kind = kind
	z.site = site
	z.hp = k.hp
	z.home = p
	z.npos = p
	z.yaw = yaw
	z.nyaw = yaw
	z.side = 1.0 if id.hash() % 2 == 0 else -1.0
	z.collision_layer = 16
	z.collision_mask = 1 | 2 | 4 | 8 | 16
	z.floor_snap_length = 0.4
	z.floor_max_angle = deg_to_rad(50)
	z.set_meta("z", z)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34 * k.wide
	cap.height = 1.6 * k.size
	cs.shape = cap
	cs.position.y = cap.height / 2.0
	z.add_child(cs)
	# der Kopf ist größer als der Körper und bekommt eine eigene Trefferfläche
	z.head = Area3D.new()
	z.head.collision_layer = 16
	z.head.collision_mask = 0
	z.head.monitoring = false
	z.head.set_meta("z", z)
	var hs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.42 * k.size
	hs.shape = sp
	hs.position.y = 1.3 * k.size
	z.head.add_child(hs)
	z.add_child(z.head)
	z.fig = Node3D.new()
	z.fig.scale = Vector3(k.size * k.wide, k.size, k.size * k.wide)
	z.fig.add_child(_figure(look))
	z.add_child(z.fig)
	z.anim = Look.anim_of(z.fig)
	Look.armed_anims(z.anim)
	add_child(z)
	z.global_position = p
	z.fig.rotation.y = yaw
	z.reset_physics_interpolation()
	all[id] = z
	return z


func near(p: Vector3, r: float) -> Array:
	var out := []
	for z in all.values():
		if not z.dead and z.global_position.distance_to(p) < r:
			out.append(z)
	out.sort_custom(func(a, b): return a.global_position.distance_squared_to(p) < b.global_position.distance_squared_to(p))
	return out


# Ist gerade einer hinter diesem Spieler her?
func hunted() -> bool:
	for z in near(g.car.global_position if g.mode == "car" else g.player.global_position, 25.0):
		if z.st >= 2 or z.target != 0:
			return true
	return false


func sees(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a + Vector3(0, 1.2, 0), b + Vector3(0, 1.2, 0))
	q.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


# Alle Spieler: [Nummer, Ort, Auto oder null, lebt]
func _players() -> Array:
	var out := []
	var alive: bool = g.state in ["play", "pause"] and not g.survival.dead
	out.append([g.net.me() if g.net.active else 1, g.car.global_position if g.mode == "car" else g.player.global_position, g.car if g.mode == "car" else null, alive])
	if g.net.active:
		for id in g.net.remotes:
			var r: RemotePlayer = g.net.remotes[id]
			if r.have_data:
				var c = g.vehicles.get(r.vid) if r.vid != "" else null
				out.append([id, c.global_position if c else r.pos, c, not r.dead])
	return out


# Lärm lockt an
func noise(p: Vector3, r: float) -> void:
	var pl := _players()
	for z in near(p, r):
		if not z.mine or z.target != 0:
			continue
		var best := 0
		var bd := 60.0
		for e in pl:
			var d: float = e[1].distance_to(p)
			if e[3] and d < bd:
				bd = d
				best = e[0]
		if best != 0:
			z.target = best
			z.lost = 0.0


func _physics_process(delta: float) -> void:
	if g.loading:
		return
	for q in _queue.duplicate():
		q[1] -= 1
		if q[1] <= 0:
			_queue.erase(q)
			_spawn_site(q[0])
	if g.state != "play" and not g.net.active:
		return
	var pl := _players()
	_leave_crumbs(pl)
	_own_t -= delta
	var owner_check := _own_t <= 0.0
	if owner_check:
		_own_t = 0.5
	for id in all.keys():
		var z: Z = all[id]
		if z.dead:
			_step_dead(z, delta)
			continue
		if owner_check:
			_find_owner(z, pl)
		var dist := INF
		for e in pl:
			dist = minf(dist, e[1].distance_to(z.global_position))
		z.visible = dist < 170.0
		if dist > AWAKE:
			if z.anim.is_playing():
				z.anim.pause()
				z.cur = ""
			continue
		if z.mine:
			_step(z, delta, pl)
		else:
			_follow(z, delta)
		_check_cars(z, delta)
		_animate(z)
		z.groan -= delta
		if z.groan <= 0.0:
			z.groan = randf_range(3.0, 7.0) if z.st >= 2 else randf_range(7.0, 16.0)
			g.snd("z_groan%d" % (randi() % 2), z.global_position, 32.0)
	if g.net.active:
		_net_t -= delta
		if _net_t <= 0.0:
			_net_t = 0.1
			var a := []
			for z in all.values():
				if z.mine and not z.dead and z.visible:
					a.append([z.id, z.global_position, z.yaw, z.st])
			if not a.is_empty():
				g.net.send_zombies(a)


func _leave_crumbs(pl: Array) -> void:
	for e in pl:
		if e[2] != null:
			_crumbs.erase(e[0])
			continue
		if not _crumbs.has(e[0]):
			_crumbs[e[0]] = [e[1]]
		var c: Array = _crumbs[e[0]]
		if c[-1].distance_to(e[1]) > 0.8:
			c.append(e[1])
			if c.size() > 30:
				c.pop_front()


func _find_owner(z: Z, pl: Array) -> void:
	if not g.net.active:
		z.mine = true
		return
	var best := 0
	for e in pl:
		if e[1].distance_to(z.global_position) < 130.0 and (best == 0 or e[0] < best):
			best = e[0]
	var was := z.mine
	z.mine = best == 0 or best == g.net.me()
	if z.mine and not was:
		z.think = 0.0


func _step(z: Z, delta: float, pl: Array) -> void:
	var k: Dictionary = KINDS[z.kind]
	var pos := z.global_position
	if not g.world.has_ground(pos.x, pos.z):
		return
	z.cool -= delta
	z.think -= delta
	if z.think <= 0.0:
		z.think = randf_range(0.2, 0.32)
		_think(z, pl)
	var prey = null
	for e in pl:
		if e[0] == z.target and e[3]:
			prey = e
	var want := Vector3.ZERO
	var sp := 0.0
	var close := false
	if prey != null:
		var to: Vector3 = z.goal - pos
		to.y = 0.0
		var gap := _gap(pos, prey)
		close = gap < (1.65 if prey[2] == null else 0.9) and absf(prey[1].y - pos.y) < 1.8
		sp = k.run
		if close:
			sp = 0.0
			var f: Vector3 = prey[1] - pos
			z.yaw = lerp_angle(z.yaw, atan2(-f.x, -f.z), minf(1.0, delta * 10.0))
			if z.cool <= 0.0 and z.wind < 0.0:
				z.wind = 0.32
				z.cool = k.every
		elif to.length() > 0.2:
			want = to.normalized()
	else:
		# herumschlurfen, in der Nähe des Ausgangspunkts bleiben
		z.roam -= delta
		if z.roam <= 0.0:
			z.roam = randf_range(3.0, 8.0)
			var a := randf() * TAU
			z.dir = Vector3.ZERO
			z.goal = z.home + Vector3(cos(a), 0, sin(a)) * randf_range(1.0, 5.0) if randf() < 0.5 else pos
		var to: Vector3 = z.goal - pos
		to.y = 0.0
		if to.length() > 0.5:
			want = to.normalized()
			sp = k.walk
	if z.wind >= 0.0:
		z.wind -= delta
		sp *= 0.35
		if z.wind < 0.0 and prey != null and _gap(pos, prey) < (2.15 if prey[2] == null else 1.3) and absf(prey[1].y - pos.y) < 1.8 and (prey[2] != null or sees(pos, prey[1])):
			_bite(prey, k.dmg * randf_range(0.85, 1.15))
	if want != Vector3.ZERO:
		z.steer -= delta
		if z.steer <= 0.0:
			z.steer = 0.1
			z.dir = _way(z, want, prey != null and prey[2] != null)
		z.yaw = lerp_angle(z.yaw, atan2(-z.dir.x, -z.dir.z), minf(1.0, delta * 7.0))
	var v := z.dir * sp if want != Vector3.ZERO else Vector3.ZERO
	z.push = z.push.move_toward(Vector3.ZERO, delta * 14.0)
	z.velocity.x = move_toward(z.velocity.x, v.x, delta * 16.0) + z.push.x * delta * 6.0
	z.velocity.z = move_toward(z.velocity.z, v.z, delta * 16.0) + z.push.z * delta * 6.0
	z.velocity.y = -1.0 if z.is_on_floor() else z.velocity.y - 15.0 * delta
	z.move_and_slide()
	var real := Vector2(z.velocity.x, z.velocity.z).length()
	if want != Vector3.ZERO and real < sp * 0.25:
		z.stuck += delta
		if z.stuck > 0.8: # hängt fest: andersherum versuchen
			z.stuck = 0.0
			z.side = -z.side
			z.steer = 0.0
	else:
		z.stuck = 0.0
	var gy := Shape.ground_height(pos.x, pos.z)
	if z.global_position.y < gy - 1.5:
		z.global_position.y = gy + 0.3
		z.velocity.y = 0.0
	z.st = 3 if z.wind >= 0.0 or z.cool > k.every - 0.3 else (0 if real < 0.3 else (2 if real > 2.4 else 1))


# Abstand zum Spieler; beim Auto bis zum Blech
func _gap(p: Vector3, e: Array) -> float:
	if e[2] == null:
		return Vector2(e[1].x - p.x, e[1].z - p.z).length() - 0.3
	var c: Car = e[2]
	var l := c.global_transform.affine_inverse() * p
	return Vector2(maxf(0.0, absf(l.x) - c.half_w), maxf(0.0, absf(l.z) - c.half_len)).length()


func _think(z: Z, pl: Array) -> void:
	var pos := z.global_position
	var best := 0
	var bd := INF
	var bright := 13.0 if g.sky.day > 0.4 else 9.0
	for e in pl:
		if not e[3]:
			continue
		var d: float = e[1].distance_to(pos)
		var r := bright
		if e[2] != null:
			r = 15.0 if e[2].running else 7.0
		elif e[0] == (g.net.me() if g.net.active else 1) and g.player.speed > 5.0:
			r += 4.0
		if e[0] == z.target:
			r = LOSE
		if d < r and d < bd and (e[0] == z.target or d < 4.0 or sees(pos, e[1])):
			bd = d
			best = e[0]
	if best == 0:
		if z.target != 0:
			z.target = 0
			z.roam = 0.0
			z.home = pos
		return
	if z.target == 0:
		g.snd("z_groan1", pos, 40.0)
		z.groan = 2.5
	z.target = best
	for e in pl:
		if e[0] != best:
			continue
		if e[2] != null or sees(pos, e[1]):
			z.goal = e[1]
			z.lost = 0.0
			return
		z.lost += 0.26
		# keine freie Sicht: der Spur des Spielers folgen, dem jüngsten sichtbaren Punkt
		var c: Array = _crumbs.get(best, [])
		for i in range(c.size() - 1, -1, -1):
			if sees(pos, c[i]):
				z.goal = c[i]
				return
		if z.lost > 6.0:
			z.target = 0
		else:
			z.goal = e[1]


# Freie Richtung möglichst nah an der gewünschten
func _way(z: Z, want: Vector3, to_car: bool) -> Vector3:
	var space := get_world_3d().direct_space_state
	var from := z.global_position + Vector3(0, 0.55, 0)
	for a in [0.0, 0.5 * z.side, -0.5 * z.side, 1.0 * z.side, 1.5 * z.side, -1.0 * z.side, 2.1 * z.side, -1.5 * z.side]:
		var d := want.rotated(Vector3.UP, a)
		var s := d.cross(Vector3.UP) * 0.28
		var ok := true
		for o in [s, -s]:
			var q := PhysicsRayQueryParameters3D.create(from + o, from + o + d * 1.1)
			q.collision_mask = 1 if to_car else 1 | 2 | 8
			if space.intersect_ray(q):
				ok = false
				break
		if ok:
			if a != 0.0:
				z.side = signf(a)
			return d
	return want


func _bite(e: Array, dmg: float) -> void:
	if e[0] == (g.net.me() if g.net.active else 1):
		bitten(dmg)
	else:
		g.net._send("zbite", [e[0], dmg])


# Dieser Spieler wurde getroffen
func bitten(dmg: float) -> void:
	if g.mods.calm:
		return
	if g.state not in ["play", "pause"]:
		return
	if g.mode == "car":
		dmg *= 0.25 # das Blech hält das meiste ab
		if not g.riding:
			g.car.engine = maxf(0.0, g.car.engine - 1.5)
		g.audio.play("thud_l")
	g.audio.play("z_hit")
	g.hurt(dmg * (1.25 if g.hardcore else 1.0), "Ein Zombie hat dich erwischt.")


func _follow(z: Z, delta: float) -> void:
	z.global_position = z.global_position.lerp(z.npos, 1.0 - exp(-delta * 9.0)) if z.global_position.distance_to(z.npos) < 8.0 else z.npos
	z.yaw = lerp_angle(z.yaw, z.nyaw, minf(1.0, delta * 10.0))


func net_states(a: Array) -> void:
	for e in a:
		if typeof(e) != TYPE_ARRAY or e.size() != 4:
			continue
		var z = all.get(e[0])
		if z != null and not z.dead and not z.mine and (e[1] as Vector3).is_finite():
			z.npos = e[1]
			z.nyaw = e[2]
			z.st = e[3]


# Überfahren: das rechnet der PC, der das Auto fährt
func _check_cars(z: Z, delta: float) -> void:
	z.car_cool -= delta
	if z.car_cool > 0.0:
		return
	for vid in g.vehicles:
		var v: Car = g.vehicles[vid]
		if v.remote or v.freeze:
			continue
		var vel := v.linear_velocity
		var sp := Vector2(vel.x, vel.z).length()
		if sp < 3.0:
			continue
		var l := v.global_transform.affine_inverse() * z.global_position
		if absf(l.x) > v.half_w + 0.35 or absf(l.z) > v.half_len + 0.5 or absf(l.y) > 1.6:
			continue
		if vel.dot(z.global_position - v.global_position) < 0.0:
			continue
		z.car_cool = 0.6
		v.linear_velocity = vel * (0.94 if z.kind != "brute" else 0.85)
		v.engine = maxf(0.0, v.engine - sp * 0.06)
		g.snd("thud_l", z.global_position, 60.0)
		hit(z, sp * sp * 1.6, Vector3(vel.x, 0, vel.z) * 0.8)
		return


# Treffer dieses Spielers
func hit(z: Z, dmg: float, push: Vector3) -> void:
	if z.dead:
		return
	g.net._send("zhit", [z.id, dmg, push])
	_apply_hit(z, dmg, push)
	if z.hp <= 0.0:
		g.net._send("zdead", [z.id, push])
		kill(z, push)
		g.guns.kills += 1
		_loot(z)
	elif z.target == 0:
		noise(z.global_position, 1.0)


func _apply_hit(z: Z, dmg: float, push: Vector3) -> void:
	z.hp -= dmg
	z.push = push.limit_length(12.0) / KINDS[z.kind].wide
	if dmg > 30.0 and z.kind != "brute":
		z.wind = -1.0 # aus dem Tritt gebracht
		z.cool = maxf(z.cool, 0.45)
	g.snd("z_hit", z.global_position, 40.0)


func net_hit(id: String, dmg: float, push: Vector3) -> void:
	var z = all.get(id)
	if z != null and not z.dead:
		_apply_hit(z, dmg, push)
		if z.mine:
			noise(z.global_position, 1.0)


func net_dead(id: String, push: Vector3) -> void:
	g.taken[id] = true
	var z = all.get(id)
	if z != null and not z.dead:
		kill(z, push)


func kill(z: Z, push: Vector3) -> void:
	g.taken[z.id] = true
	z.dead = true
	z.push = push
	z.gone = 0.0
	z.collision_layer = 0
	z.collision_mask = 1
	z.head.collision_layer = 0
	if z.anim.has_animation("die"):
		z.anim.play("die", 0.1)
	g.snd("z_die", z.global_position, 45.0)


func _step_dead(z: Z, delta: float) -> void:
	z.gone += delta
	z.push = z.push.move_toward(Vector3.ZERO, delta * 9.0)
	z.velocity = Vector3(z.push.x, z.velocity.y - 15.0 * delta, z.push.z)
	if z.gone < 3.0:
		z.move_and_slide()
	if z.gone > 14.0:
		z.fig.position.y -= delta * 0.4
	if z.gone > 16.0:
		z.queue_free()
		all.erase(z.id)


func _loot(z: Z) -> void:
	var x := randf()
	var it := {}
	if z.kind == "brute":
		it = Items.new_item("@gun" if x < 0.3 else ("@part" if x < 0.65 else "@ammo"))
	elif x < 0.28:
		it = Items.new_item("@ammo")
	elif x < 0.5:
		it = Items.new_item("cash")
	elif x < 0.55:
		it = Items.new_item("@part")
	elif x < 0.63:
		it = Items.new_item("@gun")
	if not it.is_empty():
		g._net_drop(it, z.global_position + Vector3(0, 0.9, 0), Vector3(randf_range(-1, 1), 2.0, randf_range(-1, 1)))


func _animate(z: Z) -> void:
	z.fig.rotation.y = z.yaw
	var want: String = ["idle_g", "walk_g", "sprint_g", "attack-melee-right"][z.st]
	if want != z.cur and z.anim.has_animation(want):
		z.anim.play(want, 0.15)
		z.anim.speed_scale = [1.0, 0.55, 0.8, 1.2][z.st]
		z.cur = want
