class_name Ram
extends RefCounted
# Zusammenstöße mit Autos, die ein anderer PC berechnet.
# (Autos auf demselben PC stoßen über die normale Physik zusammen.)
# Wer den Stoß zuerst bemerkt, rechnet ihn für beide aus, gibt dem eigenen Auto seinen Anteil
# und schickt dem anderen PC den Gegenstoß. Bemerken ihn beide gleichzeitig, zählt für jeden der eigene.

const WAIT := 0.35 # so lange gilt ein Stoß als derselbe
const BOUNCE := 0.25
const RUB := 0.3

var g
var pairs := {} # "vid|vid" -> Restzeit


func _init(main) -> void:
	g = main


static func key(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


func step(delta: float) -> void:
	for k in pairs.keys():
		pairs[k] -= delta
		if pairs[k] <= 0.0:
			pairs.erase(k)
	var mine: Car = g.car if g.mode == "car" and not g.riding else null
	if mine and not mine.remote and not mine.freeze:
		for o in g.vehicles.values():
			if o.remote and o.net_ok:
				var d: Vector3 = mine.global_position - o.global_position
				if absf(d.y) < 1.5 and Vector2(d.x, d.z).length() < mine.half_len + o.half_len + 0.5:
					_check(mine, o, delta)
	_parked(mine, delta)


# Leere Autos rechnet jeder PC selbst. Wer eins anschiebt, sagt den anderen, wo es landet.
var shoved := {} # vid -> [Zeit bis zur nächsten Meldung, Sekunden in Ruhe]
var given := {} # vid -> so lange gilt noch die Meldung eines anderen


func _parked(mine: Car, delta: float) -> void:
	for vid in given.keys():
		given[vid] -= delta
		if given[vid] <= 0.0:
			given.erase(vid)
	for vid in g.vehicles:
		var v: Car = g.vehicles[vid]
		if v.remote or v == mine or v.freeze or given.has(vid):
			shoved.erase(vid)
			continue
		var fast := v.linear_velocity.length() > 0.5
		if not shoved.has(vid):
			if mine and fast and v.global_position.distance_to(mine.global_position) < v.half_len + mine.half_len + 1.0:
				shoved[vid] = [0.0, 0.0]
			continue
		var e: Array = shoved[vid]
		e[0] -= delta
		e[1] = 0.0 if fast else e[1] + delta
		if e[1] > 0.6:
			shoved.erase(vid)
			g.net.send_vehicle(v, false, true) # Endstand mit Schäden
		elif e[0] <= 0.0:
			e[0] = 0.08
			g.net._send("shove", [vid, v.global_position, v.global_basis.get_rotation_quaternion(), v.linear_velocity, v.angular_velocity])


func pushed(vid: String, pos: Vector3, rot: Quaternion, vel: Vector3, spin: Vector3) -> void:
	var v: Car = g.vehicles.get(vid)
	if v == null:
		if g.vehicle_states.has(vid):
			var f := rot * Vector3(0, 0, 1)
			g.vehicle_states[vid].merge({"x": pos.x, "y": pos.y, "z": pos.z, "yaw": atan2(f.x, f.z)}, true)
		return
	if v.remote or v.freeze or (v == g.car and g.mode == "car" and not g.riding) or not pos.is_finite() or not vel.is_finite():
		return
	given[vid] = 0.6
	v.shift(pos, rot, vel, spin)


static func corners(c: Car) -> Array:
	var x := Vector2(c.global_basis.x.x, c.global_basis.x.z).normalized() * c.half_w
	var z := Vector2(c.global_basis.z.x, c.global_basis.z.z).normalized() * c.half_len
	var p := Vector2(c.global_position.x, c.global_position.z)
	return [p + x + z, p - x + z, p - x - z, p + x - z]


# Überlappen sich die Grundrisse? [Richtung vom anderen weg, Tiefe, Berührpunkt] oder leer
static func overlap(a: Car, b: Car) -> Array:
	var ca := corners(a)
	var cb := corners(b)
	var best := INF
	var n := Vector2.ZERO
	for ax: Vector2 in [ca[0] - ca[1], ca[1] - ca[2], cb[0] - cb[1], cb[1] - cb[2]]:
		ax = ax.normalized()
		var a0 := INF
		var a1 := -INF
		var b0 := INF
		var b1 := -INF
		for i in 4:
			a0 = minf(a0, ax.dot(ca[i]))
			a1 = maxf(a1, ax.dot(ca[i]))
			b0 = minf(b0, ax.dot(cb[i]))
			b1 = maxf(b1, ax.dot(cb[i]))
		var plus := b1 - a0 # so weit muss a in Richtung +ax
		var minus := a1 - b0
		if plus <= 0.0 or minus <= 0.0:
			return []
		if minf(plus, minus) < best:
			best = minf(plus, minus)
			n = ax if plus < minus else -ax
	# Berührpunkt: Mitte der Ecken, die im anderen Auto stecken
	var sum := Vector2.ZERO
	var cnt := 0
	for pair in [[ca, cb], [cb, ca]]:
		for p: Vector2 in pair[0]:
			if Geometry2D.is_point_in_polygon(p, PackedVector2Array(pair[1])):
				sum += p
				cnt += 1
	var at: Vector2 = sum / cnt if cnt > 0 else (ca[0] + ca[2] + cb[0] + cb[2]) / 4.0
	return [Vector3(n.x, 0, n.y), best, Vector3(at.x, a.global_position.y + 0.4, at.y)]


static func _spin_mass(c: Car) -> float:
	return c.mass * (c.half_w * c.half_w + c.half_len * c.half_len) / 3.0


func _check(v: Car, o: Car, delta: float) -> void:
	var hit := overlap(v, o)
	if hit.is_empty():
		return
	var n: Vector3 = hit[0]
	var k := key(v.vid, o.vid)
	var rv: Vector3 = hit[2] - v.global_position
	var ro: Vector3 = hit[2] - o.global_position
	rv.y = 0.0
	ro.y = 0.0
	var rel: Vector3 = v.linear_velocity + v.angular_velocity.cross(rv) - o.net_velocity() - o.net_spin().cross(ro)
	rel.y = 0.0
	var closing := -rel.dot(n)
	if closing > 0.8 and not pairs.has(k):
		var cv := rv.cross(n).y
		var co := ro.cross(n).y
		var j := (1.0 + BOUNCE) * closing / (1.0 / v.mass + 1.0 / o.mass + cv * cv / _spin_mass(v) + co * co / _spin_mass(o))
		var tang := rel + n * closing
		var push := n * j
		if tang.length() > 0.5:
			push -= tang.normalized() * minf(j * RUB, tang.length() * v.mass * 0.3)
		pairs[k] = WAIT
		v.ram(push, rv)
		o.net_push(-push / o.mass)
		g.net._send("ram", [o.vid, v.vid, -push, ro])
	# ineinander steckende Autos sanft auseinanderschieben
	var out: float = v.linear_velocity.dot(n)
	if out < 2.0:
		v.linear_velocity += n * minf(2.0 - out, minf(hit[1], 0.5) * 90.0 * delta)


# Ein anderer PC meldet: Auto vid wurde von by gerammt
func received(vid: String, by: String, push: Vector3, at: Vector3) -> void:
	var v: Car = g.vehicles.get(vid)
	if v == null or v != g.car or g.mode != "car" or v.remote or v.freeze or not push.is_finite() or not at.is_finite():
		return
	var k := key(vid, by)
	if pairs.has(k):
		return
	pairs[k] = WAIT
	v.ram(push.limit_length(v.mass * 45.0), at.limit_length(3.0))
