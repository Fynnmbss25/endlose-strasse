class_name Car
extends VehicleBody3D
# Fahrbare Fahrzeuge mit echter Fahrphysik und den Spielwerten: Tank, Motor, Reifen, Licht.
# Jedes Fahrzeug hat eigenen Tank, Motor, Reifen, Kofferraum und eigene Upgrades.
# Vorne ist +z, links ist +x (Godot-Konvention für Fahrzeuge).
# Modelle: Mint (mint.gg), CC0.

const TANK := 25.0 # Tank des Coupés (Grundwert)
const V_MAX_ROAD := 38.0
const V_MAX_OFFROAD := 22.0
const ENGINE_FORCE := 4600.0
const REVERSE_FORCE := 2400.0
const BRAKE := 60.0
const GROUND_Y := -0.12

# Fahrzeugarten. cab: [Länge als Anteil, Mitte z als Anteil] des Fahrgastraums
const TYPES := {
	"coupe": {"name": "Coupé", "model": "car_coupe", "len": 4.75, "mass": 1250.0, "force": 4600.0,
		"v_road": 38.0, "v_off": 22.0, "grip_off": 1.6, "tank": 25.0, "trunk": 24, "eco": 1.0,
		"wheel_r": 0.34, "cab": [0.42, -0.05], "paint": true,
		"desc": "Schnell auf der Straße", "price": 380},
	"sedan": {"name": "Limousine", "model": "wreck_sedan", "len": 4.6, "mass": 1450.0, "force": 4100.0,
		"v_road": 33.0, "v_off": 19.0, "grip_off": 1.6, "tank": 30.0, "trunk": 22, "eco": 0.75,
		"wheel_r": 0.36, "cab": [0.45, -0.05], "paint": false, "own_rack": true,
		"desc": "Gemütlich, aber sehr sparsam", "price": 300},
	"suv": {"name": "Geländewagen", "model": "wreck_suv", "len": 4.6, "mass": 1750.0, "force": 5600.0,
		"v_road": 34.0, "v_off": 29.0, "grip_off": 2.05, "tank": 40.0, "trunk": 30, "eco": 1.2,
		"wheel_r": 0.38, "cab": [0.62, -0.12], "paint": false,
		"desc": "Stark im Gelände, großer Tank", "price": 560},
	"pickup": {"name": "Pickup", "model": "wreck_pickup", "len": 5.2, "mass": 1650.0, "force": 5200.0,
		"v_road": 33.0, "v_off": 25.0, "grip_off": 1.85, "tank": 35.0, "trunk": 40, "eco": 1.1,
		"wheel_r": 0.37, "cab": [0.27, 0.12], "paint": false,
		"desc": "Große Ladefläche", "price": 460},
	"van": {"name": "Transporter", "model": "wreck_van", "len": 4.9, "mass": 1950.0, "force": 5000.0,
		"v_road": 30.0, "v_off": 18.0, "grip_off": 1.55, "tank": 45.0, "trunk": 60, "eco": 1.25,
		"wheel_r": 0.36, "cab": [0.9, -0.02], "paint": false,
		"desc": "Riesiger Laderaum und Tank, aber träge", "price": 520},
}

var type := "coupe" # vor add_child setzen
var spec: Dictionary
var vid := "" # Kennung zum Speichern
var touched := false # schon benutzt: wird gespeichert
var trunk := Inventory.new(24)
var half_len := 2.375
var half_w := 0.9
var top_y := 1.4

var fuel := 10.0
# Schwierigkeit (von main gesetzt): Spritverbrauch und Reifenverschleiß
static var fuel_mul := 1.0
static var wear_mul := 1.0
# Pannen (nur Hardcore): Spritleck bis zur Reparatur, Überhitzung für einige Sekunden
var leak := false
var overheat := 0.0
var engine := 100.0
var tires := [100.0, 100.0, 100.0, 100.0] # vorne links, vorne rechts, hinten links, hinten rechts
var engine_on := false
var lights := false
var crash := 0.0 # Aufprallstärke für die Verletzung des Fahrers
var impact := 0.0 # Stärke des letzten Aufpralls (Sound/Kamera)
var landing := 0.0
var on_road := true
var speed := 0.0 # vorwärts, m/s
var throttle_in := 0.0
var braking := false
var slip := 0.0
var airborne := false
var distance := 0.0

# ---------------------------------------------------------------------------
# Upgrades: Stufe je Teil, Preis je Stufe und was sie bringt
# ---------------------------------------------------------------------------
const UPGRADES := {
	"motor": {"name": "Motortuning", "prices": [120, 220, 380],
		"desc": ["Mehr Kraft, +11 km/h Spitze", "Noch mehr Kraft, +22 km/h", "Volle Leistung, +33 km/h"]},
	"tank": {"name": "Großer Tank", "prices": [80, 160],
		"desc": ["10 Liter mehr Tank", "20 Liter mehr Tank"]},
	"eco": {"name": "Sparvergaser", "prices": [70, 140],
		"desc": ["15 % weniger Benzinverbrauch", "30 % weniger Benzinverbrauch"]},
	"offroad": {"name": "Geländereifen", "prices": [150],
		"desc": ["Schneller und griffiger im Sand, Reifen nutzen sich abseits der Straße kaum ab"]},
	"armor": {"name": "Rammschutz", "prices": [90, 180],
		"desc": ["Unfälle schaden Motor und Reifen 40 % weniger", "Unfälle schaden 65 % weniger"]},
	"lights": {"name": "Zusatzscheinwerfer", "prices": [50],
		"desc": ["Lichtleiste auf dem Dach: heller und weiter"]},
	"rack": {"name": "Dachgepäckträger", "prices": [100],
		"desc": ["12 Plätze mehr im Kofferraum"]},
}
var upgrades := {} # name -> Stufe
var tank := TANK
var _parts: Node3D
var _roof_lights: Array[SpotLight3D] = []


func lvl(name: String) -> int:
	return int(upgrades.get(name, 0))


func max_lvl(name: String) -> int:
	return UPGRADES[name].prices.size()


func set_upgrade(name: String, level: int) -> void:
	upgrades[name] = clampi(level, 0, max_lvl(name))
	apply_upgrades()


func apply_upgrades() -> void:
	tank = float(spec.tank) + 10.0 * lvl("tank")
	fuel = minf(fuel, tank)
	trunk.capacity = trunk_capacity()
	for h in headlights:
		h.spot_range = 95.0 + 35.0 * lvl("lights")
	_build_parts()


func trunk_capacity() -> int:
	return int(spec.trunk) + 12 * lvl("rack")


func display_name() -> String:
	return spec.name


# Zustand 0..1 aus Motor und Reifen
func condition() -> float:
	var t := 0.0
	for x in tires:
		t += x
	return clampf(engine / 100.0 * 0.6 + t / 400.0 * 0.4, 0.0, 1.0)


# Was ein Autohändler bei Inzahlungnahme zahlt: Grundwert nach Zustand plus ein Teil der Upgrades
func trade_value() -> int:
	var v := float(spec.price) * (0.2 + 0.35 * condition())
	for name in upgrades:
		var prices: Array = UPGRADES[name].prices
		for i in mini(int(upgrades[name]), prices.size()):
			v += prices[i] * 0.3
	v += fuel * 0.5
	return roundi(v / 5.0) * 5


# Dachform aus den Eckpunkten des Modells (Fahrzeug-Koordinaten), einmal je Fahrzeug
var _roof_pts := PackedVector3Array()


func _roof_points() -> PackedVector3Array:
	if not _roof_pts.is_empty() or model == null:
		return _roof_pts
	var inv := transform.affine_inverse() if not is_inside_tree() else global_transform.affine_inverse()
	var stack: Array[Node] = [model]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if not (n is MeshInstance3D) or (n as MeshInstance3D).mesh == null:
			continue
		var mi := n as MeshInstance3D
		var tr := inv * mi.global_transform
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for v in verts:
				var p := tr * v
				# nur die obere Hälfte in der Mitte der Breite ist für das Dach wichtig
				if absf(p.x) < half_w * 0.8 and p.y > (GROUND_Y + top_y) * 0.5:
					_roof_pts.append(p)
	return _roof_pts


# Vorder- (y) und Hinterkante (x) der Dachfläche
func _roof_span() -> Vector2:
	var front := -INF
	var back := INF
	for p in _roof_points():
		if absf(p.x) < half_w * 0.5 and p.y > top_y - 0.1:
			front = maxf(front, p.z)
			back = minf(back, p.z)
	if front == -INF: # Notfall: Werte der Fahrzeugart
		var cl: float = float(spec.cab[0]) * spec.len
		var cz: float = float(spec.cab[1]) * spec.len
		return Vector2(cz - cl * 0.4, cz + cl * 0.4)
	return Vector2(back, front)


# Höhe der Karosserie an einer Stelle (höchster Modellpunkt in der Nähe)
func _roof_height(x: float, z: float) -> float:
	# erst eng suchen, dann weiter (große flache Dreiecke haben wenige Eckpunkte)
	for r in [0.12, 0.25, 0.4]:
		var h := -INF
		for p in _roof_points():
			if absf(p.x - x) < r and absf(p.z - z) < r:
				h = maxf(h, p.y)
		if h > -INF:
			return h
	return top_y


# sichtbare Anbauteile
func _build_parts() -> void:
	if _parts:
		_parts.queue_free()
	_roof_lights.clear()
	for w in wheels:
		for c in w.get_children():
			if c.has_meta("offroad"):
				c.queue_free()
	_parts = Node3D.new()
	add_child(_parts)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.12, 0.12, 0.13)
	metal.metallic = 0.6
	metal.roughness = 0.45
	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = Color(0.75, 0.75, 0.78)
	chrome.metallic = 1.0
	chrome.roughness = 0.2
	var B := func(size: Vector3, pos: Vector3, mat: Material) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = mat
		mi.position = pos
		_parts.add_child(mi)
	if lvl("armor") > 0:
		# Rammbügel vorne
		var m: Material = chrome if lvl("armor") == 1 else metal
		var fz := half_len + 0.1
		B.call(Vector3(1.6, 0.08, 0.08), Vector3(0, 0.42, fz), m)
		B.call(Vector3(1.3, 0.08, 0.08), Vector3(0, 0.72, fz + 0.02), m)
		for x in [-0.45, 0.45]:
			B.call(Vector3(0.08, 0.4, 0.08), Vector3(x, 0.57, fz), m)
		if lvl("armor") > 1:
			B.call(Vector3(1.5, 0.05, 1.2), Vector3(0, 0.22, half_len - 0.7), metal) # Unterbodenschutz
	# Dachträger und Lichtleiste sitzen auf dem Fahrgastraum
	# Lage und Länge der Dachfläche aus dem Modell, nicht geschätzt
	var span := _roof_span()
	var cz: float = (span.x + span.y) / 2.0
	var rl := minf(1.7, (span.y - span.x) * 0.85)
	var rw := half_w * 0.62
	var ry := -INF
	for x in [-rw, rw]:
		for z in [cz - rl / 2, cz, cz + rl / 2]:
			ry = maxf(ry, _roof_height(x, z))
	ry += 0.09
	# die Limousine hat schon einen Gepäckträger mit Koffern auf dem Dach
	if lvl("rack") > 0 and not spec.get("own_rack", false):
		for x in [-rw, rw]:
			B.call(Vector3(0.05, 0.05, rl), Vector3(x, ry, cz), metal)
		for z in [cz - rl / 2 + 0.05, cz, cz + rl / 2 - 0.05]:
			B.call(Vector3(rw * 2.0 + 0.05, 0.04, 0.05), Vector3(0, ry, z), metal)
		for x in [-rw, rw]:
			for z in [cz - rl / 2 + 0.05, cz + rl / 2 - 0.05]:
				# Füße bis auf das Dach (das Dach ist vorne und hinten oft tiefer)
				var fy := minf(_roof_height(x, z), ry - 0.02)
				B.call(Vector3(0.05, ry - fy, 0.05), Vector3(x, (ry + fy) / 2.0, z), metal)
				B.call(Vector3(0.09, 0.02, 0.12), Vector3(x, fy + 0.01, z), metal)
	if lvl("lights") > 0:
		# Lichtleiste vorne auf dem Dach, mit zwei Haltern bis auf das Blech
		var roof := _roof_span()
		var zl: float = roof.y - 0.16
		var bx := minf(0.6, half_w * 0.62)
		var feet := [_roof_height(-bx * 0.75, zl), _roof_height(bx * 0.75, zl)]
		if spec.get("own_rack", false):
			# Limousine: Stützen stehen auf den Schienen des vorhandenen Gepäckträgers (hinten frei von Koffern)
			var rail := minf(_roof_height(-bx * 0.75, roof.x + 0.35), _roof_height(bx * 0.75, roof.x + 0.35))
			feet = [rail, rail]
		# Leiste über allem, was auf ihrer Linie liegt (z. B. Koffer), Stützen bis zum Untergrund
		var yb: float = -INF
		for k in 7:
			yb = maxf(yb, _roof_height(-bx + bx * k / 3.0, zl))
		yb += 0.12
		if lvl("rack") > 0 and not spec.get("own_rack", false):
			yb = maxf(yb, ry + 0.06) # auf gleicher Höhe wie der Dachträger
		B.call(Vector3(bx * 2.0, 0.11, 0.11), Vector3(0, yb, zl), metal)
		for i in 2:
			var fx: float = (-1.0 if i == 0 else 1.0) * bx * 0.75
			var fy: float = feet[i]
			var hh: float = yb - fy
			B.call(Vector3(0.05, hh, 0.06), Vector3(fx, fy + hh / 2.0, zl - 0.02), metal) # Stütze
			B.call(Vector3(0.12, 0.025, 0.22), Vector3(fx, fy + 0.012, zl - 0.06), metal) # Fuß auf dem Dach
			B.call(Vector3(0.04, 0.04, 0.2), Vector3(fx, fy + 0.04, zl - 0.12), metal) # Strebe nach hinten
		var nl := 4
		for j in nl:
			var x := -bx * 0.75 + bx * 1.5 * j / float(nl - 1)
			var lamp := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.06
			cm.bottom_radius = 0.06
			cm.height = 0.04
			lamp.mesh = cm
			lamp.material_override = head_mat
			lamp.rotation.x = PI / 2
			lamp.position = Vector3(x, yb, zl + 0.065)
			_parts.add_child(lamp)
		var sl := SpotLight3D.new()
		sl.position = Vector3(0, yb + 0.03, zl + 0.1)
		sl.rotation = Vector3(-0.12, PI, 0)
		sl.spot_range = 150.0
		sl.spot_angle = 40.0
		sl.spot_attenuation = 0.6
		sl.light_energy = 0.0
		sl.light_color = Color(1.0, 0.97, 0.9)
		sl.shadow_enabled = false
		_parts.add_child(sl)
		_roof_lights.append(sl)
	if lvl("offroad") > 0:
		# grobe Stollen: dunkle Ringe außen an den Rädern
		var rub := StandardMaterial3D.new()
		rub.albedo_color = Color(0.05, 0.05, 0.05)
		rub.roughness = 1.0
		for w in wheels:
			var t := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = w.wheel_radius - 0.07
			tm.outer_radius = w.wheel_radius + 0.03
			t.mesh = tm
			t.material_override = rub
			t.rotation.z = PI / 2
			t.position = Vector3(0.06 * signf(w.position.x), 0, 0)
			w.add_child(t)
			t.set_meta("offroad", true)

var wheels: Array[VehicleWheel3D] = []
var headlights: Array[SpotLight3D] = []
var head_mat: StandardMaterial3D
var tail_mat: StandardMaterial3D
var smoke: CPUParticles3D
var dust: CPUParticles3D
static var dust_enabled := true
var model: Node3D
var _prev_vel := Vector3.ZERO
var _burst := 0.0
var _steer := 0.0
var _last_pos := Vector3.ZERO


# Mehrspieler: Fahrzeug wird vom PC eines Mitspielers berechnet, hier nur nachgeführt
var remote := false
var net_ok := false # schon eine Position bekommen?
var _net_pos := Vector3.ZERO
var _net_rot := Quaternion.IDENTITY
var _net_vel := Vector3.ZERO
var _net_ang := Vector3.ZERO
var _net_age := 0.0


# c: [Ort, Drehung, Tempo, Drehtempo, Licht, Bremse, Motor an, Rutschen, Sprit, Motor, Leck, Hitze, Reifen]
func net_state(c: Array) -> void:
	_net_pos = c[0]
	_net_rot = c[1]
	_net_vel = c[2]
	_net_ang = c[3]
	_net_age = 0.0
	lights = c[4]
	braking = c[5]
	engine_on = c[6]
	slip = c[7]
	fuel = c[8]
	engine = c[9]
	leak = c[10]
	overheat = c[11]
	for i in 4:
		tires[i] = c[12][i]
	if not net_ok:
		net_ok = true
		global_transform = Transform3D(Basis(_net_rot), _net_pos)
		reset_physics_interpolation()


# zwischen zwei Meldungen weiterrechnen und Abweichungen sanft ausgleichen
func net_step(delta: float) -> void:
	freeze = true
	impact = 0.0
	landing = 0.0
	if not net_ok:
		speed = 0.0
		return
	_net_age += delta
	if _net_age > 0.5: # Verbindung hakt: nicht endlos weiterrollen
		_net_vel = _net_vel.move_toward(Vector3.ZERO, 30.0 * delta)
		_net_ang = Vector3.ZERO
	_net_pos += _net_vel * delta
	if _net_ang.length() > 0.001:
		_net_rot = (Quaternion(_net_ang.normalized(), _net_ang.length() * delta) * _net_rot).normalized()
	var k := 1.0 - exp(-delta * 9.0)
	var p := global_position + _net_vel * delta
	if p.distance_to(_net_pos) > 15.0:
		global_transform = Transform3D(Basis(_net_rot), _net_pos)
		reset_physics_interpolation()
	else:
		var q := global_basis.get_rotation_quaternion().slerp(_net_rot, k)
		global_transform = Transform3D(Basis(q), p.lerp(_net_pos, k))
	speed = _net_vel.dot(forward())
	on_road = Shape.dist_to_road(global_position.x, global_position.z) < Shape.ROAD_HALF + 0.5
	airborne = false
	_last_pos = global_position
	_prev_vel = Vector3.ZERO


func _ready() -> void:
	if not TYPES.has(type):
		type = "coupe"
	spec = TYPES[type]
	mass = spec.mass
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.2, 0.1)
	collision_layer = 2
	# Die Spielfigur stößt sich am Auto, schiebt oder schleudert es aber nicht
	collision_mask = 1
	can_sleep = false

	# sichtbares Modell (Mint, CC0), auf die Länge der Fahrzeugart gebracht
	var mname: String = spec.model
	var aabb := Models.aabb(mname)
	model = Models.raw(mname)
	var s: float = spec.len / aabb.size.z
	model.scale = Vector3.ONE * s
	model.position = Vector3(-aabb.get_center().x * s, GROUND_Y - aabb.position.y * s, -aabb.get_center().z * s)
	add_child(model)
	if spec.paint:
		_repaint(model) # Coupé: orange umlackiert
	half_len = spec.len / 2.0
	half_w = aabb.size.x * s / 2.0
	top_y = GROUND_Y + aabb.size.y * s

	# Kollision: Unterbau über die ganze Länge, darüber der Fahrgastraum
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(half_w * 1.9, 0.7, spec.len * 0.96)
	cs.shape = box
	cs.position = Vector3(0, 0.6, 0)
	add_child(cs)
	var cab: Array = spec.cab
	var ch := maxf(0.3, top_y - 0.98)
	var cabin := CollisionShape3D.new()
	var box2 := BoxShape3D.new()
	box2.size = Vector3(half_w * 1.6, ch, float(cab[0]) * spec.len)
	cabin.shape = box2
	cabin.position = Vector3(0, 0.95 + ch / 2.0, float(cab[1]) * spec.len)
	add_child(cabin)

	# Räder: Hinterradantrieb, vorne gelenkt (links = +x)
	var wr: float = spec.wheel_r
	var wx := half_w - 0.15
	var wz: float = spec.len * 0.29
	var wy := GROUND_Y + 0.16 + wr
	for p in [Vector3(wx, wy, wz), Vector3(-wx, wy, wz), Vector3(wx, wy, -wz), Vector3(-wx, wy, -wz)]:
		var w := VehicleWheel3D.new()
		w.position = p
		w.wheel_radius = wr
		w.wheel_rest_length = 0.16
		w.suspension_travel = 0.2
		w.suspension_stiffness = 55.0
		w.suspension_max_force = 14000.0
		w.damping_compression = 1.6
		w.damping_relaxation = 2.2
		w.wheel_friction_slip = 2.4
		w.wheel_roll_influence = 0.15
		w.use_as_steering = p.z > 0.0
		w.use_as_traction = p.z < 0.0
		add_child(w)
		wheels.append(w)

	# Scheinwerfer, Rücklichter
	head_mat = StandardMaterial3D.new()
	head_mat.albedo_color = Color(1, 0.97, 0.9)
	head_mat.emission_enabled = true
	head_mat.emission = Color(1.0, 0.95, 0.8)
	head_mat.emission_energy_multiplier = 0.0
	tail_mat = StandardMaterial3D.new()
	tail_mat.albedo_color = Color(0.5, 0.05, 0.04)
	tail_mat.emission_enabled = true
	tail_mat.emission = Color(1.0, 0.08, 0.05)
	tail_mat.emission_energy_multiplier = 0.0
	for x in [-0.6, 0.6]:
		var l := SpotLight3D.new()
		l.position = Vector3(x, 0.65, half_len - 0.08)
		l.rotation = Vector3(-0.09, PI, 0)
		l.spot_range = 95.0
		l.spot_angle = 34.0
		l.spot_attenuation = 0.7
		l.light_energy = 0.0
		l.light_color = Color(1.0, 0.94, 0.8)
		l.shadow_enabled = true
		add_child(l)
		headlights.append(l)
		var disc := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.085
		sm.height = 0.12
		disc.mesh = sm
		disc.material_override = head_mat
		disc.position = Vector3(x, 0.56, half_len - 0.08)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if spec.paint: # nur beim Coupé sitzen die Leuchtkugeln genau in den Scheinwerfern
			add_child(disc)
		var tl := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.3, 0.07, 0.04)
		tl.mesh = tm
		tl.material_override = tail_mat
		tl.position = Vector3(x * 1.05, 0.62, -half_len - 0.01)
		tl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tl)

	# Rauch, wenn der Motor schwer beschädigt ist
	smoke = CPUParticles3D.new()
	smoke.emitting = false
	smoke.amount = 40
	smoke.lifetime = 2.2
	smoke.position = Vector3(0, 1.0, half_len - 0.5)
	smoke.direction = Vector3(0, 1, 0)
	smoke.spread = 25.0
	smoke.initial_velocity_min = 0.6
	smoke.initial_velocity_max = 1.3
	smoke.gravity = Vector3(0, 0.4, 0)
	smoke.scale_amount_min = 0.6
	smoke.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 2.6))
	smoke.scale_amount_curve = curve
	smoke.local_coords = false
	var qm := QuadMesh.new()
	qm.size = Vector2(0.8, 0.8)
	var smat := StandardMaterial3D.new()
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.vertex_color_use_as_albedo = true
	var grad := Gradient.new()
	grad.set_color(0, Color(0.55, 0.55, 0.55, 0.5))
	grad.set_color(1, Color(0.55, 0.55, 0.55, 0.0))
	smoke.color_ramp = grad
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var g2 := Gradient.new()
	g2.set_color(0, Color(1, 1, 1, 1))
	g2.set_color(1, Color(1, 1, 1, 0))
	tex.gradient = g2
	smat.albedo_texture = tex
	qm.material = smat
	smoke.mesh = qm
	add_child(smoke)
	# Staubfahne hinter den Hinterrädern (im Sand oder beim Rutschen)
	dust = CPUParticles3D.new()
	dust.emitting = false
	dust.amount = 70
	dust.lifetime = 2.6
	dust.position = Vector3(0, 0.25, half_len - 0.4)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(half_w, 0.1, 0.3)
	dust.direction = Vector3(0, 1, 0.6)
	dust.spread = 35.0
	dust.initial_velocity_min = 0.8
	dust.initial_velocity_max = 2.2
	dust.gravity = Vector3(0, 0.15, 0)
	dust.damping_min = 0.6
	dust.damping_max = 1.2
	dust.scale_amount_min = 1.0
	dust.scale_amount_max = 1.8
	var dc := Curve.new()
	dc.add_point(Vector2(0, 0.5))
	dc.add_point(Vector2(1, 3.2))
	dust.scale_amount_curve = dc
	dust.local_coords = false
	var dq := QuadMesh.new()
	dq.size = Vector2(1.2, 1.2)
	var dmat := smat.duplicate() as StandardMaterial3D
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	dq.material = dmat
	dust.mesh = dq
	var dg := Gradient.new()
	dg.set_color(0, Color(0.78, 0.66, 0.5, 0.0))
	dg.add_point(0.12, Color(0.78, 0.66, 0.5, 0.38))
	dg.set_color(dg.get_point_count() - 1, Color(0.82, 0.72, 0.58, 0.0))
	dust.color_ramp = dg
	add_child(dust)
	apply_upgrades()


# Grünen Lack der Vorlage durch den Orange-Lack-Shader ersetzen
static func _repaint(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if m == null or m.albedo_texture == null:
				continue
			var sm := ShaderMaterial.new()
			sm.shader = load("res://carpaint.gdshader")
			sm.set_shader_parameter("alb", m.albedo_texture)
			sm.set_shader_parameter("orm", m.roughness_texture if m.roughness_texture else m.albedo_texture)
			sm.set_shader_parameter("nor", m.normal_texture)
			mi.set_surface_override_material(i, sm)
	for ch in n.get_children():
		_repaint(ch)


var running: bool:
	get:
		return engine_on and fuel > 0.0 and engine > 0.0 and overheat <= 0.0


func forward() -> Vector3:
	return global_transform.basis.z


# Auto auf die rechte Fahrspur stellen
func reset_to_road(z: float) -> void:
	var x := Shape.road_x(z)
	var dir := Vector3(Shape.road_x(z - 1.0) - x, 0.0, -1.0).normalized()
	var pos := Vector3(x + 1.8, Shape.road_y(z) + 0.6, z)
	place(pos, Basis.looking_at(-dir, Vector3.UP))


func place(pos: Vector3, basis_in: Basis) -> void:
	freeze = true
	global_transform = Transform3D(basis_in, pos)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_prev_vel = Vector3.ZERO
	_last_pos = pos
	set_deferred("freeze", false)


# input: {throttle, brake, steer, handbrake}
func drive(input: Dictionary, delta: float) -> void:
	var fwd := forward()
	speed = linear_velocity.dot(fwd)
	on_road = Shape.dist_to_road(global_position.x, global_position.z) < Shape.ROAD_HALF + 0.5
	var contact := 0
	for w in wheels:
		if w.is_in_contact():
			contact += 1
	airborne = contact == 0

	# Lenkung: bei hoher Geschwindigkeit weniger Einschlag
	var limit := 0.55 / (1.0 + absf(speed) * 0.07)
	_steer = move_toward(_steer, input.get("steer", 0.0) * limit, delta * 2.4)
	steering = _steer

	var run := running
	var thr: float = input.get("throttle", 0.0) if run else 0.0
	throttle_in = thr
	var brk: float = input.get("brake", 0.0)
	var power := 1.0 if engine >= 40.0 else 0.4 + 0.6 * engine / 40.0
	var flats := 0
	for t in tires:
		if t <= 0.0:
			flats += 1
	if run:
		var eco: float = (1.0 - 0.15 * lvl("eco")) * float(spec.eco)
		fuel = maxf(0.0, fuel - (0.0009 + thr * 0.024 * (0.4 + absf(speed) / 38.0)) * eco * fuel_mul * delta)
		if leak:
			fuel = maxf(0.0, fuel - 0.025 * delta) # tropft beim Fahren raus
	var v_road: float = spec.v_road + 3.0 * lvl("motor")
	var v_off: float = spec.v_off + (7.0 if lvl("offroad") > 0 else 0.0) + 1.5 * lvl("motor")
	var vmax := (v_road if on_road else v_off) * (1.0 - flats * 0.22) * (0.6 + 0.4 * power)
	power *= 1.0 + 0.15 * lvl("motor")
	var force := 0.0
	var brake_f := 0.0
	braking = false
	if thr > 0.0:
		if speed < -0.5:
			brake_f = BRAKE * thr
		else:
			force = float(spec.force) * power * thr * clampf(1.0 - speed / vmax, 0.0, 1.0)
	if brk > 0.0:
		if speed > 0.5:
			brake_f = BRAKE * brk
			braking = true
		elif run:
			force = -REVERSE_FORCE * brk * (1.0 if speed > -8.0 else 0.0)
	# Motorbremse beim Rollen, im Stand festhalten
	if thr == 0.0 and brk == 0.0:
		brake_f = maxf(brake_f, 3.0 if absf(speed) > 2.5 else 30.0)
	engine_force = force
	var hand: bool = input.get("handbrake", false)
	for i in 4:
		var w := wheels[i]
		w.brake = brake_f
		if hand and i >= 2:
			w.brake = 90.0
		# platte Reifen greifen schlecht, abseits der Straße rutscht es mehr
		var grip: float = 2.4 if on_road else maxf(float(spec.grip_off), 2.1 if lvl("offroad") > 0 else 0.0)
		if tires[i] <= 0.0:
			grip *= 0.45
		if hand and i >= 2:
			grip *= 0.5
		w.wheel_friction_slip = grip
		w.wheel_radius = 0.34 if tires[i] > 0.0 else 0.27
	# Roll- und Luftwiderstand, Gelände bremst stärker
	var v := linear_velocity
	var drag := v * v.length() * 0.45
	if not on_road and not airborne:
		drag += v * 180.0
	apply_central_force(-drag)
	var side := linear_velocity.dot(global_transform.basis.x)
	slip = clampf(absf(side) / 6.0, 0.0, 1.0)

	# Reifenverschleiß, im Gelände viel stärker
	var moved := global_position.distance_to(_last_pos)
	_last_pos = global_position
	if moved < 5.0:
		distance += moved
		var wear := moved * (0.00004 if on_road else (0.0004 if lvl("offroad") > 0 else 0.0016)) * wear_mul
		for i in 4:
			if tires[i] > 0.0:
				tires[i] = maxf(0.0, tires[i] - wear * (0.7 + float((i * 37) % 10) / 15.0))

	# Aufprall: plötzlicher Geschwindigkeitsverlust
	impact = 0.0
	landing = 0.0
	var hv := Vector2(linear_velocity.x, linear_velocity.z)
	var hp := Vector2(_prev_vel.x, _prev_vel.z)
	var drop := hp.length() - hv.length()
	if drop > 0.6:
		_burst += drop
	elif _burst > 0.0:
		impact = _burst
		_burst = 0.0
	if _prev_vel.y < -4.0 and linear_velocity.y > _prev_vel.y + 3.0:
		landing = -_prev_vel.y
	_prev_vel = linear_velocity
	var prot: float = [1.0, 0.6, 0.35][lvl("armor")]
	if impact > 3.0:
		engine = maxf(0.0, engine - (impact - 3.0) * 2.2 * prot)
		if impact > 7.0:
			var i := randi() % 4
			tires[i] = maxf(0.0, tires[i] - impact * 3.0 * prot)
		crash = maxf(crash, impact)
	if landing > 7.0:
		var hard := landing - 7.0
		for i in 4:
			tires[i] = maxf(0.0, tires[i] - hard * 4.0 * prot)
		engine = maxf(0.0, engine - hard * 1.5 * prot)
		crash = maxf(crash, landing * 0.8)


func update_visuals(night: float) -> void:
	var on := lights
	for h in headlights:
		h.light_energy = 30.0 if on else 0.0
	for h in _roof_lights:
		h.light_energy = 40.0 if on else 0.0
	head_mat.emission_energy_multiplier = 6.0 if on else 0.0
	tail_mat.emission_energy_multiplier = (5.0 if braking else 0.0) + (2.0 if on else 0.0)
	smoke.emitting = engine < 40.0 and engine_on
	var spd := absf(speed) if remote else linear_velocity.length()
	dust.emitting = dust_enabled and spd > 4.0 and (not on_road or slip > 0.35) and (remote or not freeze)
	var dark := engine < 15.0
	smoke.color_ramp.set_color(0, Color(0.18, 0.18, 0.18, 0.6) if dark else Color(0.55, 0.55, 0.55, 0.5))
	night = night


# Punkte am Auto, an denen man zu Fuß etwas tun kann (in Weltkoordinaten).
# lx: rechts, lz: hinten (wie im alten Spiel)
func interact_points() -> Array:
	var t := global_transform
	var P := func(lx: float, lz: float, kind: String, extra: Dictionary = {}) -> Dictionary:
		var p := t * Vector3(-lx, 0.8, -lz)
		var d := {"x": p.x, "y": p.y, "z": p.z, "kind": kind, "veh": self}
		d.merge(extra)
		return d
	var dx := half_w + 0.25
	var wx := half_w + 0.15
	var wz: float = spec.len * 0.29
	var dz: float = -float(spec.cab[1]) * spec.len
	return [
		P.call(-dx, dz, "door"), P.call(dx, dz, "door"), P.call(0, half_len + 0.25, "trunk"),
		P.call(wx, half_len * 0.74, "fuelcap"), P.call(0, -half_len - 0.25, "hood"),
		P.call(-wx, -wz, "wheel", {"wheel": 0}), P.call(wx, -wz, "wheel", {"wheel": 1}),
		P.call(-wx, wz, "wheel", {"wheel": 2}), P.call(wx, wz, "wheel", {"wheel": 3}),
	]


# Augenpunkt für die Fahrersicht (lokal)
func eye() -> Vector3:
	if type == "coupe":
		return Vector3(0, 1.42, 1.3)
	var cab: Array = spec.cab
	var front: float = (float(cab[1]) + float(cab[0]) / 2.0) * spec.len
	return Vector3(0, top_y - 0.28, front - 0.45)


# Zustand zum Speichern
func to_dict() -> Dictionary:
	var p := global_position
	return {"id": vid, "type": type, "x": p.x, "y": p.y, "z": p.z, "yaw": atan2(global_basis.z.x, global_basis.z.z),
		"fuel": fuel, "engine": engine, "tires": tires, "lights": lights, "upgrades": upgrades, "trunk": trunk.items, "leak": leak}


# Werte aus dem Spielstand (Position setzt der Aufrufer)
func from_dict(d: Dictionary) -> void:
	vid = str(d.get("id", vid))
	fuel = float(d.get("fuel", 5.0))
	engine = float(d.get("engine", 100.0))
	var t: Array = d.get("tires", [100.0, 100.0, 100.0, 100.0])
	tires = [float(t[0]), float(t[1]), float(t[2]), float(t[3])]
	lights = bool(d.get("lights", false))
	leak = bool(d.get("leak", false))
	upgrades = {}
	var ups: Dictionary = d.get("upgrades", {})
	for k in ups:
		if UPGRADES.has(k):
			upgrades[k] = clampi(int(ups[k]), 0, max_lvl(k))
	trunk.items = d.get("trunk", [])
	touched = true
	if spec:
		apply_upgrades()
