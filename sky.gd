class_name SkyCtl
extends Node3D
# Tageszeit: Himmel, Sonne und Mond, Licht, Dunst und ferne Berge

const NIGHT_TOP := Color("#070b1c")
const NIGHT_HOR := Color("#141a33")
const DUSK_TOP := Color("#2d3d72")
const DUSK_HOR := Color("#ee8a52")
const DAY_TOP := Color("#3f7fd4")
const DAY_HOR := Color("#d6e2e6")
const HAZE := Color("#e3c9a6")

var env: Environment
var sky_mat: ShaderMaterial
var sun: DirectionalLight3D
var mountains: MeshInstance3D
var mountain_mat: ShaderMaterial
var night := 0.0
var day := 1.0
var _last_hours := -99.0
var shadows_on := true


func _ready() -> void:
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.95
	env.ssao_enabled = true
	env.ssao_radius = 1.5
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.glow_bloom = 0.05
	# Kein Dunst in der Nähe: nur der Rand der geladenen Welt blendet weich in den Horizont
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 250.0
	env.fog_depth_end = 340.0
	env.fog_depth_curve = 1.0
	env.fog_density = 1.0
	env.fog_aerial_perspective = 0.0
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.97
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 180.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.04
	add_child(sun)
	# Die fernen Berge sind abgeschaltet (flacher, weiter Horizont). Zum Wiedereinschalten:
	# _build_mountains() aufrufen.


# Ferne Berge: ein echtes Gebirgsrelief als Ring von 1 bis 2,3 km um die Kamera.
# Vorne niedrige Hügel, die aus dem Dunst auftauchen, hinten hohe Gipfel mit Graten.
func _build_mountains() -> void:
	var segs := 960
	var rows := 44
	var r0 := 950.0
	var r1 := 2300.0
	var n := FastNoiseLite.new()
	n.seed = 5
	n.frequency = 1.0 / 900.0
	n.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	n.fractal_octaves = 5
	var big := FastNoiseLite.new()
	big.seed = 9
	big.frequency = 1.0 / 2600.0
	var pts := PackedVector3Array()
	for j in rows + 1:
		var t := float(j) / rows
		var r := lerpf(r0, r1, t)
		for i in segs:
			var a := TAU * i / segs
			var x := cos(a) * r
			var z := sin(a) * r
			# Grate (ridged noise), große Gebirgszüge, nach hinten höher
			var ridge := (n.get_noise_2d(x, z) + 1.0) * 0.5
			var mass := clampf(big.get_noise_2d(x, z) * 1.2 + 0.55, 0.0, 1.0)
			var env := smoothstep(0.0, 0.55, t) * (1.0 - smoothstep(0.85, 1.0, t) * 0.6)
			var h := -70.0 + env * (40.0 + mass * (ridge * ridge * 330.0 + 40.0))
			pts.append(Vector3(x, h, z))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in pts:
		st.add_vertex(p)
	for j in rows:
		for i in segs:
			var i2 := (i + 1) % segs
			var a := j * segs + i
			var b := j * segs + i2
			var c := (j + 1) * segs + i
			var d := (j + 1) * segs + i2
			for v in [a, c, b, b, c, d]:
				st.add_index(v)
	st.generate_normals()
	mountains = MeshInstance3D.new()
	mountains.mesh = st.commit()
	mountain_mat = ShaderMaterial.new()
	mountain_mat.shader = load("res://mountains.gdshader")
	mountain_mat.set_shader_parameter("rock_alb", load("res://tex/rock_face_diff.jpg"))
	mountain_mat.set_shader_parameter("sand_alb", load("res://tex/sandy_gravel_02_diff.jpg"))
	mountains.material_override = mountain_mat
	mountains.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mountains.extra_cull_margin = 4000.0
	add_child(mountains)


static func _smooth(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


# hours: 0 bis 24
func update(hours: float, cam_pos: Vector3) -> void:
	if mountains:
		mountains.global_position = cam_pos
	if absf(hours - _last_hours) < 0.02:
		return
	_last_hours = hours
	# Sonne: Aufgang 6 Uhr, Untergang 18 Uhr, wandert von Osten (+x) nach Westen
	var ang := (hours - 6.0) / 12.0 * PI
	var sun_dir := Vector3(cos(ang), sin(ang), -0.35).normalized()
	var e := sun_dir.y
	day = _smooth(-0.05, 0.3, e)
	var twilight := maxf(0.0, 1.0 - absf(e + 0.02) / 0.22)
	night = _smooth(0.02, -0.25, e)
	var top := NIGHT_TOP.lerp(DAY_TOP, day).lerp(DUSK_TOP, twilight * 0.6)
	var hor := NIGHT_HOR.lerp(DAY_HOR, day).lerp(DUSK_HOR, twilight * 0.85)
	var fog := hor.lerp(HAZE, 0.3 * day)
	sky_mat.set_shader_parameter("top_color", top)
	sky_mat.set_shader_parameter("horizon_color", hor)
	sky_mat.set_shader_parameter("below_color", fog)
	sky_mat.set_shader_parameter("sun_dir", sun_dir)
	sky_mat.set_shader_parameter("sun_vis", _smooth(-0.12, 0.02, e))
	sky_mat.set_shader_parameter("moon_vis", night)
	sky_mat.set_shader_parameter("star_vis", night * 0.9)
	sky_mat.set_shader_parameter("sun_color", Color("#fff2d0").lerp(Color("#ff8a40"), twilight))
	sky_mat.set_shader_parameter("cloud_light", 0.08 + 0.92 * maxf(day, twilight * 0.8))
	sky_mat.set_shader_parameter("cloud_shade", Color(0.62, 0.64, 0.7).lerp(Color(0.55, 0.38, 0.42), twilight))
	# Weltrand in Sandfarbe ausblenden (passt zum Fuß der Berge), nicht in weißen Dunst
	var light := 0.12 + 0.88 * maxf(day, twilight * 0.7)
	env.fog_light_color = _base_fog.lerp(Color("#c47a5a"), twilight * 0.6).lerp(NIGHT_HOR, night * 0.5) * light
	# Unter dem Horizont zeigt der Himmel dieselbe Sandfarbe: der Boden läuft nahtlos aus
	sky_mat.set_shader_parameter("below_color", env.fog_light_color)
	# Umgebungslicht: warmes Streulicht vom Sand statt blauem Himmelslicht
	env.ambient_light_sky_contribution = 0.35
	env.ambient_light_color = Color(0.22, 0.26, 0.4).lerp(Color(0.86, 0.74, 0.6), day)
	env.ambient_light_energy = 0.3 + 0.55 * day
	env.tonemap_exposure = lerpf(0.95, 0.70, day) # tagsüber etwas dunkler
	if mountain_mat:
		mountain_mat.set_shader_parameter("haze_color", fog)
		mountain_mat.set_shader_parameter("haze_light", 0.12 + 0.88 * maxf(day, twilight * 0.7))
	# Sonnen- bzw. Mondlicht
	var moon := e < 0.0
	var dir := -sun_dir if moon else sun_dir
	var up := Vector3.UP if absf(dir.y) < 0.99 else Vector3.BACK
	sun.global_basis = Basis.looking_at(-dir, up)
	if moon:
		sun.light_energy = _smooth(0.05, 0.3, -e) * 0.16
		sun.light_color = Color("#9fb2e0")
	else:
		sun.light_energy = day * 2.0
		sun.light_color = Color("#fff1dc").lerp(Color("#ff9a5a"), twilight * 0.8)
	sun.shadow_enabled = shadows_on and sun.light_energy > 0.02


# Farbe und Dichte des Dunstes je Landschaft (0 = Sand wie in der Wüste)
var _base_fog := Color("#c39a76")


func set_biome(w: PackedFloat32Array) -> void:
	var sn: float = w[Shape.B_SNOW]
	var sw: float = w[Shape.B_SWAMP]
	var co: float = w[Shape.B_COAST]
	env.fog_depth_begin = 250.0 - 190.0 * sw - 130.0 * sn
	env.fog_depth_end = 340.0 - 40.0 * sw
	var c := Color("#c39a76").lerp(Color("#cdd6df"), sn).lerp(Color("#8d9a7c"), sw).lerp(Color("#b9d0da"), co)
	if not c.is_equal_approx(_base_fog):
		_base_fog = c
		_last_hours = -99.0


func force_update() -> void:
	_last_hours = -99.0
