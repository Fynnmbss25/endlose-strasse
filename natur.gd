class_name Natur
extends Node3D
# Winterland, Sumpf und Küste: Werkstoffe der eigenen Modelle (nat_*.glb aus blender/natur.py),
# Wasserflächen, Schneefall und das Umfärben des Dunstes.

static var _done := {}
static var _mats := {}
static var _water: ShaderMaterial
static var _snow_twig: ShaderMaterial
static var _snowy := {}

const WOOD := ["Planke", "Rumpf", "RumpfRot"]
const LEAVES := ["Palmblatt", "Palmtrocken", "Sumpflaub", "Moos", "Schilf", "Seerose", "Bluete", "Stoff1", "Stoff2"]


# Materialien eines nat_-Modells einmal durch die Spielfassung ersetzen (die Meshes teilen sich alle Kopien)
static func dress(name: String, ps: PackedScene) -> void:
	if _done.has(name):
		return
	_done[name] = true
	var n := ps.instantiate()
	for mi in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		var m: Mesh = mi.mesh
		for i in m.get_surface_count():
			var o := m.surface_get_material(i) as BaseMaterial3D
			if o:
				m.surface_set_material(i, _finish(o))
	n.free()


static func _finish(o: BaseMaterial3D) -> Material:
	var name := o.resource_name
	if _mats.has(name):
		return _mats[name]
	var m := o.duplicate() as BaseMaterial3D
	_mats[name] = m
	if name in LEAVES:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.backlight_enabled = true
		m.backlight = m.albedo_color * 0.55
	var tex := ""
	if name in ["Rinde", "Sumpfrinde"]:
		tex = "fir_bark"
	elif name in WOOD:
		tex = "weathered_planks"
	elif name in ["Rost", "Aufbau"]:
		tex = "rusty_corrugated_iron"
	elif name in ["Turmweiss", "Turmrot"]:
		tex = "patterned_clay_plaster"
	elif name == "Schnee":
		tex = "snow_02"
	if tex != "":
		m.albedo_texture = load("res://tex/%s_diff.jpg" % tex)
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.5
		if name != "Schnee":
			m.albedo_color = (m.albedo_color * 2.6).clamp(Color.BLACK, Color.WHITE)
	if name == "Schnee":
		m.albedo_color = Color(1, 1, 1)
	if name == "Lampe":
		m.emission_enabled = true
		m.emission = Color("#ffe9b0")
		m.emission_energy_multiplier = 2.5
	return m


# Tanne mit Schnee auf den Zweigen
static func snowy(m: Mesh) -> Mesh:
	var id := m.get_instance_id()
	if _snowy.has(id):
		return _snowy[id]
	if _snow_twig == null:
		_snow_twig = ShaderMaterial.new()
		_snow_twig.shader = load("res://snowfir.gdshader")
		_snow_twig.set_shader_parameter("tex", load("res://tex/fir_twig_rgba.png"))
	var c := m.duplicate() as Mesh
	c.surface_set_material(1, _snow_twig)
	_snowy[id] = c
	return c


# ---------------------------------------------------------------------------
# Wasser
# ---------------------------------------------------------------------------
static func water_mat() -> ShaderMaterial:
	if _water == null:
		_water = ShaderMaterial.new()
		_water.shader = load("res://water.gdshader")
		_water.set_shader_parameter("waves", Car.noise_tex(0.03, true))
		_water.set_shader_parameter("noise_tex", Car.noise_tex(0.02, false))
	return _water


# Wasserfläche eines Gelände-Abschnitts oder null, wenn dort alles trocken ist.
# hs: Höhen mit einem Rand (m x m), n Punkte je Kante im Abstand RES
static func water_mesh(hs: PackedFloat32Array, n: int, m: int, x0: float, z0: float, res: float) -> MeshInstance3D:
	var low := false
	for h in hs:
		if h < Shape.WATER_Y:
			low = true
			break
	if not low:
		return null
	var size := (n - 1) * res
	var hi := 0.0
	for c in [Vector2(0, 0), Vector2(size, 0), Vector2(0, size), Vector2(size, size), Vector2(size, size) * 0.5]:
		hi = maxf(hi, Shape.wet(x0 + c.x, z0 + c.y))
	if hi < Shape.WATER_W:
		return null
	var bw := Shape.biome_weights(x0 + size * 0.5, z0 + size * 0.5)
	var sea := bw[Shape.B_COAST] / maxf(0.01, bw[Shape.B_COAST] + bw[Shape.B_SWAMP])
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var nr := PackedVector3Array()
	var ix := PackedInt32Array()
	for j in n:
		for i in n:
			var d := Shape.WATER_Y - hs[(j + 1) * m + i + 1]
			v.append(Vector3(x0 + i * res, Shape.WATER_Y, z0 + j * res))
			c.append(Color(clampf(d / 6.0, 0.0, 1.0), sea, 0.0))
			nr.append(Vector3.UP)
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			# trockene Felder weglassen
			if c[a].r + c[a + 1].r + c[a + n].r + c[a + n + 1].r <= 0.0:
				continue
			ix.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	if ix.is_empty():
		return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = water_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# ---------------------------------------------------------------------------
# Schneefall: folgt der Kamera, nur im Winterland
# ---------------------------------------------------------------------------
var flakes: GPUParticles3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	flakes = GPUParticles3D.new()
	flakes.amount = 1800
	flakes.lifetime = 7.0
	flakes.local_coords = false
	flakes.emitting = false
	flakes.visibility_aabb = AABB(Vector3(-40, -30, -40), Vector3(80, 50, 80))
	flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(26, 5, 26)
	p.direction = Vector3(0.4, -1, 0.1)
	p.spread = 14.0
	p.initial_velocity_min = 1.3
	p.initial_velocity_max = 2.4
	p.gravity = Vector3.ZERO
	p.turbulence_enabled = true
	p.turbulence_noise_strength = 0.6
	p.turbulence_noise_scale = 4.0
	p.scale_min = 0.5
	p.scale_max = 1.3
	flakes.process_material = p
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(0.93, 0.95, 1.0, 0.85)
	m.roughness = 1.0
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	g.width = 32
	g.height = 32
	var gr := Gradient.new()
	gr.set_color(0, Color.WHITE)
	gr.set_color(1, Color(1, 1, 1, 0))
	g.gradient = gr
	m.albedo_texture = g
	q.material = m
	flakes.draw_pass_1 = q
	add_child(flakes)


# w: Biom-Anteile am Standort, vel: Geschwindigkeit (die Flocken fallen dem Auto entgegen)
func update(cam_pos: Vector3, vel: Vector3, w: PackedFloat32Array) -> void:
	var s: float = w[Shape.B_SNOW]
	flakes.emitting = s > 0.35 and Gfx.dust
	flakes.global_position = cam_pos + Vector3(vel.x, 0, vel.z).limit_length(45.0) * 1.1 + Vector3(0, 6, 0)
