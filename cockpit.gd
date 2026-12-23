class_name Cockpit
extends Node3D
# Ego-Perspektive: Der Innenraum selbst gehört zum Blender-Modell des Autos. Hier kommen die lebenden
# Teile dazu: Zeiger und Zahlen, Radioanzeige, Hände am Lenkrad, Rückspiegel und Nachtbeleuchtung.
# Die Stellen dafür stehen als Punkte (P_Auge, P_Instr, P_Radio, P_Spiegel) im Modell.

const HOLD := 0.95 # Handhaltung am Lenkrad (Winkel von oben)

var car: Car
var eye: Vector3
var key := ""
var riding := false
var _arms := []
var _needles := {}
var _glow: Array[Label3D] = []
var _marks: StandardMaterial3D
var _odo: Label3D
var _radio: Label3D
var _lamp: StandardMaterial3D
var _mirror_vp: SubViewport
var _mirror_cam: Camera3D
var _shine: OmniLight3D
var _glass: StandardMaterial3D
var _max := 160.0
var _frame := 0


static func key_of(c: Car, look: Dictionary, ride: bool) -> String:
	return "%s|%d|%d|%s|%s" % [c.type, c.paint, c.lvl("motor"), str(look), ride]


func setup(c: Car, look: Dictionary, ride: bool) -> void:
	car = c
	riding = ride
	key = key_of(c, look, ride)
	eye = _spot("P_Auge").origin
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	c.add_child(self)
	c.dust.visible = false
	_build(look)


func close() -> void:
	if is_instance_valid(car):
		car.dust.visible = true
	queue_free()


func _spot(n: String) -> Transform3D:
	return car.model.transform * (car.model.find_child(n, true, false) as Node3D).transform


# Augenpunkt; als Beifahrer sitzt man rechts. Beim Umschauen lehnt man sich zur Mitte.
func head(yaw: float) -> Vector3:
	var t := smoothstep(1.2, 2.4, absf(yaw))
	var e := eye
	e.x = lerpf(e.x, 0.05, t * 0.7)
	e.z += t * 0.12
	return Vector3(-e.x, e.y, e.z) if riding else e


# ---------------------------------------------------------------------------
# Bauteile
# ---------------------------------------------------------------------------
func _mat(col: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _put(mesh: Mesh, mat: Material, tr: Transform3D, par: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = tr
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(par if par else self).add_child(mi)
	return mi


func _box(size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO, par: Node3D = null) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _put(b, mat, Transform3D(Basis.from_euler(rot), pos), par)


func _text(t: String, size: int, par: Node3D, pos: Vector3, col := Color.WHITE) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font_size = size * 2
	l.pixel_size = 0.0005
	l.outline_size = 0
	l.position = pos
	l.set_meta("col", col)
	par.add_child(l)
	_glow.append(l)
	return l


func _build(look: Dictionary) -> void:
	var chrome := _mat(Color(0.62, 0.62, 0.64), 0.25, 0.85)
	var black := _mat(Color(0.03, 0.03, 0.032), 0.55)

	# Tacho, Tank und Motor
	_marks = StandardMaterial3D.new()
	_marks.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_max = ceilf((float(car.spec.get("v_road", 38.0)) + 3.0 * car.lvl("motor")) * 3.6 / 40.0) * 40.0
	var pan := Node3D.new()
	pan.transform = _spot("P_Instr")
	add_child(pan)
	_dial(pan, "speed", Vector3(0, 0, 0), 0.066, chrome, black)
	_dial(pan, "fuel", Vector3(-0.142, -0.008, 0), 0.044, chrome, black)
	_dial(pan, "motor", Vector3(0.142, -0.008, 0), 0.044, chrome, black)
	for i in 9:
		var v := _max * i / 8.0
		if _max / 8.0 == 20.0 or i % 2 == 0:
			_ring_text(pan, str(roundi(v)), 8, Vector3.ZERO, 0.046, i / 8.0)
	_ring_text(pan, "L", 9, Vector3(-0.142, -0.008, 0), 0.028, 0.0)
	_ring_text(pan, "V", 9, Vector3(-0.142, -0.008, 0), 0.028, 1.0)
	_text("TANK", 6, pan, Vector3(-0.142, -0.036, 0.003))
	_text("MOTOR", 6, pan, Vector3(0.142, -0.036, 0.003))
	_text("km/h", 6, pan, Vector3(0, 0.02, 0.003))
	_odo = _text("", 8, pan, Vector3(0, -0.03, 0.003), Color("#ffd9a0"))
	_lamp = _mat(Color(0.12, 0.01, 0.01), 0.4)
	_lamp.emission_enabled = true
	_lamp.emission = Color(1.0, 0.1, 0.05)
	_lamp.emission_energy_multiplier = 0.0
	_box(Vector3(0.012, 0.012, 0.006), Vector3(0.142, 0.014, 0.001), _lamp, Vector3.ZERO, pan)

	# Schein der Instrumente bei Nacht
	_shine = OmniLight3D.new()
	_shine.light_color = Color("#ffc98a")
	_shine.omni_range = 1.1
	_shine.light_energy = 0.0
	_shine.light_specular = 0.0
	_shine.position = pan.position + Vector3(-eye.x * 0.4, 0.03, -0.2)
	add_child(_shine)

	# Radio in der Mitte
	var rad := Node3D.new()
	rad.transform = _spot("P_Radio")
	add_child(rad)
	_radio = _text("", 9, rad, Vector3(0, 0.008, 0.009), Color("#ffb347"))
	# Bezugspunkt der Hände: das Lenkrad im Modell
	var tilt := Node3D.new()
	tilt.transform = car.model.transform * Transform3D(car._wheel_base, car._wheel.position)
	add_child(tilt)

	# Hände und Unterarme in den Farben der eigenen Figur
	if not riding:
		var d := Look.clean(look)
		var skin := _mat(Look.SKIN[d.skin], 0.8)
		var shirt := _mat(Look.CLOTH[d.shirt], 0.9)
		for s in [-1.0, 1.0]:
			var hand := _box(Vector3(0.075, 0.09, 0.07), Vector3.ZERO, skin, Vector3.ZERO, tilt)
			_box(Vector3(0.03, 0.035, 0.05), Vector3(-s * 0.045, 0.02, 0.012), skin, Vector3.ZERO, hand)
			var arm := Node3D.new()
			add_child(arm)
			_box(Vector3(0.062, 0.062, 0.45), Vector3(0, 0, -0.225), skin, Vector3.ZERO, arm)
			_box(Vector3(0.1, 0.1, 0.26), Vector3(0, 0, -0.13), shirt, Vector3.ZERO, arm)
			_arms.append([s, hand, arm, tilt])

	# Rückspiegel
	var mir := Node3D.new()
	var mp := _spot("P_Spiegel").origin
	add_child(mir)
	mir.position = mp
	var from := head(0.0)
	mir.basis = Basis.looking_at(-((from - mp).normalized() * 0.75 + Vector3(0, 0, -0.35)), Vector3.UP)
	_box(Vector3(0.012, 0.16, 0.012), Vector3(0, 0.09, -0.024), chrome, Vector3.ZERO, mir)
	_box(Vector3(0.25, 0.07, 0.018), Vector3(0, 0, -0.012), black, Vector3.ZERO, mir)
	_mirror_vp = SubViewport.new()
	_mirror_vp.size = Vector2i(384, 96)
	_mirror_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_mirror_vp.positional_shadow_atlas_size = 0
	add_child(_mirror_vp)
	_mirror_cam = Camera3D.new()
	_mirror_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mirror_cam.fov = 17.0
	_mirror_cam.near = 0.1
	_mirror_cam.far = 700.0
	_mirror_vp.add_child(_mirror_cam)
	var gm := StandardMaterial3D.new()
	_glass = gm
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_texture = _mirror_vp.get_texture()
	gm.albedo_color = Color(0.85, 0.88, 0.9)
	gm.uv1_scale = Vector3(-1, 1, 1)
	gm.uv1_offset = Vector3(1, 0, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.236, 0.058)
	_put(q, gm, Transform3D(), mir)


func _knob(par: Node3D, pos: Vector3, r: float, mat: Material) -> void:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	_put(s, mat, Transform3D(Basis(), pos), par)


# Rundinstrument: a = 0 links unten, 1 rechts unten
func _ang(a: float) -> float:
	return deg_to_rad(lerpf(220.0, -40.0, a))


func _dial(par: Node3D, name: String, pos: Vector3, r: float, chrome: Material, black: Material) -> void:
	var rim := TorusMesh.new()
	rim.inner_radius = r
	rim.outer_radius = r + 0.006
	rim.rings = 40
	_put(rim, chrome, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), pos), par)
	var n := 16 if name == "speed" else 4
	for i in n + 1:
		var a := _ang(float(i) / n)
		var big := i % 2 == 0
		_box(Vector3(0.009 if big else 0.005, 0.0018, 0.001), pos + Vector3(cos(a), sin(a), 0) * (r - (0.006 if big else 0.004)), _marks, Vector3(0, 0, a), par)
	var nd := Node3D.new()
	nd.position = pos + Vector3(0, 0, 0.007)
	par.add_child(nd)
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Color("#ff5a2a")
	_box(Vector3(r * 0.95, 0.0026, 0.0015), Vector3(r * 0.36, 0, 0), red, Vector3.ZERO, nd)
	_knob(nd, Vector3.ZERO, 0.006, black)
	_needles[name] = [nd, 0.0, red]


func _ring_text(par: Node3D, t: String, size: int, c: Vector3, r: float, a: float) -> void:
	var g := _ang(a)
	_text(t, size, par, c + Vector3(cos(g), sin(g), 0) * r + Vector3(0, 0, 0.003))


# ---------------------------------------------------------------------------
# Jedes Bild: Zeiger, Lenkrad, Hände, Spiegel
# ---------------------------------------------------------------------------
func update(delta: float, day: float, km: float, radio: String, gear: String, ct: Transform3D) -> void:
	var vals := {"speed": absf(car.speed) * 3.6 / _max, "fuel": car.fuel / car.tank, "motor": car.engine / 100.0}
	for n in _needles:
		var e: Array = _needles[n]
		e[1] = lerpf(e[1], clampf(vals[n], 0.0, 1.03), 1.0 - exp(-delta * 10.0))
		e[0].rotation.z = _ang(e[1])
	# Instrumente leuchten nachts nur mit Licht
	var b := clampf(maxf(day, 1.0 if car.lights else 0.12), 0.0, 1.0)
	var warm := Color(1, 1, 1).lerp(Color("#ffd49a"), 1.0 - day)
	_marks.albedo_color = warm * Color(b, b, b)
	for l in _glow:
		var k := maxf(b, 0.9) if l == _radio else b
		l.modulate = Color(l.get_meta("col")) * warm * Color(k, k, k)
	for n in _needles:
		_needles[n][2].albedo_color = Color("#ff5a2a") * Color(b, b, b)
	_shine.light_energy = 0.05 * (1.0 - day) if car.lights else 0.0
	var o := "%s  %06.1f" % [gear, km]
	if _odo.text != o:
		_odo.text = o
	if _radio.text != radio:
		_radio.text = radio
	var warn := car.leak or car.overheat > 0.0 or car.engine < 25.0
	_lamp.emission_energy_multiplier = 3.0 if warn and fmod(Time.get_ticks_msec() / 500.0, 2.0) < 1.2 else 0.0
	var st := car.wheel_turn
	for a in _arms:
		# Hände fahren ein Stück mit und greifen dann nach
		var ang: float = PI / 2.0 - a[0] * HOLD + clampf(st, -0.75, 0.75)
		var p := Vector3(cos(ang), sin(ang), 0) * 0.19 + Vector3(0, 0, 0.012)
		a[1].position = p
		a[1].rotation.z = ang - PI / 2.0 + a[0] * 0.5
		var hand: Vector3 = a[3].transform * p
		var elbow := Vector3(eye.x - a[0] * 0.3, eye.y - 0.6, eye.z + 0.0)
		a[2].transform = Transform3D(Basis.looking_at(hand - elbow, Vector3.UP), elbow)
		a[2].scale.z = maxf(0.2, (hand.distance_to(elbow) - 0.03) / 0.45)
	# Spiegelbild: jedes zweite Bild reicht
	_frame += 1
	var live := Gfx.mirror and Gfx.glow
	_glass.albedo_texture = _mirror_vp.get_texture() if live else null
	_glass.albedo_color = Color(0.85, 0.88, 0.9) if live else Color(0.3, 0.33, 0.36) * maxf(day, 0.08)
	if _frame % 2 == 0 and live:
		_mirror_cam.global_transform = ct * Transform3D(Basis(Vector3.RIGHT, -0.02), Vector3(0, eye.y, -car.half_len - 0.15))
		_mirror_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
