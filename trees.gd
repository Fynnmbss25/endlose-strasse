class_name Trees
# Selbst gebaute Nadelbäume für den Wald: Stamm mit Rinde und Astetagen aus Zweig-Karten
# (Rinden- und Zweigtexturen der Tanne von Poly Haven, CC0). Wenige Dreiecke, daher viele Bäume möglich.

const VARIANTS := 4
const NEAR := 85.0 # bis hier volle Krone, danach die einfache Fassung
static var _meshes := {} # Variante -> [ArrayMesh, Höhe]
static var _bark: StandardMaterial3D
static var _twig: StandardMaterial3D
# Zweig-Bereiche in der Textur: [u0, v0, u1, v1], Ansatz unten, Spitze oben
const TWIGS := [[0.29, 0.40, 0.66, 0.80], [0.62, 0.45, 0.98, 0.86], [0.64, 0.02, 0.97, 0.42]]


static func _materials() -> void:
	if _bark != null:
		return
	_bark = StandardMaterial3D.new()
	_bark.albedo_texture = load("res://tex/fir_bark_diff.jpg")
	_bark.normal_enabled = true
	_bark.normal_texture = load("res://tex/fir_bark_nor.jpg")
	_bark.roughness = 0.95
	_bark.albedo_color = Color(0.85, 0.8, 0.75)
	_twig = StandardMaterial3D.new()
	_twig.albedo_texture = load("res://tex/fir_twig_rgba.png") # Farbe mit Maske (aus twig_diff + twig_alpha)
	_twig.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_twig.alpha_scissor_threshold = 0.45
	_twig.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE_AND_TO_ONE
	_twig.alpha_antialiasing_edge = 0.3
	_twig.cull_mode = BaseMaterial3D.CULL_DISABLED
	_twig.roughness = 0.9
	_twig.albedo_color = Color(0.78, 0.86, 0.74)
	_twig.backlight_enabled = true
	_twig.backlight = Color(0.25, 0.3, 0.15)
	_twig.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


# Baum-Mesh einer Variante, Fuß bei (0, 0, 0); lod 0 = volle Krone (nah), 1 = einfache Fassung (fern)
static func fir(v: int, lod: int = 0) -> Array:
	v = v % VARIANTS
	var key := v * 10 + lod
	if _meshes.has(key):
		return _meshes[key]
	_materials()
	var r := RandomNumberGenerator.new()
	r.seed = 9100 + v
	var H := 11.0 + v * 2.2 + r.randf() * 1.5
	var R := H * (0.26 + r.randf() * 0.05)
	# Stamm
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 7 if lod == 0 else 4
	var r0 := 0.16 + H * 0.011
	var top := H * 0.96
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var p := [Vector3(cos(a0) * r0, 0, sin(a0) * r0), Vector3(cos(a1) * r0, 0, sin(a1) * r0),
			Vector3(cos(a1) * 0.04, top, sin(a1) * 0.04), Vector3(cos(a0) * 0.04, top, sin(a0) * 0.04)]
		var uv := [Vector2(float(i) / seg, top / 2.5), Vector2(float(i + 1) / seg, top / 2.5), Vector2(float(i + 1) / seg, 0), Vector2(float(i) / seg, 0)]
		var n0 := Vector3(cos(a0), 0.1, sin(a0)).normalized()
		var n1 := Vector3(cos(a1), 0.1, sin(a1)).normalized()
		for k in [[0, n0], [2, n1], [1, n1], [0, n0], [3, n0], [2, n1]]:
			st.set_normal(k[1])
			st.set_uv(uv[k[0]])
			st.add_vertex(p[k[0]])
	var mesh := st.commit()
	mesh.surface_set_material(0, _bark)
	# Astetagen: unten breit und hängend, nach oben schmaler
	var sf := SurfaceTool.new()
	sf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y0 := H * (0.1 + r.randf() * 0.06)
	var layers := (12 + v) if lod == 0 else 6
	for li in layers:
		var f := float(li) / layers
		var y := lerpf(y0, H * 0.94, f)
		var rr := R * pow(1.0 - f, 0.8) + 0.4
		var cards := (7 if f < 0.45 else (5 if f < 0.75 else 4)) if lod == 0 else 5
		var off := r.randf() * TAU
		for ci in cards:
			var a := off + TAU * ci / cards + (r.randf() - 0.5) * 0.35
			var dir := Vector3(cos(a), 0, sin(a))
			var droop := -rr * (0.25 + 0.3 * (1.0 - f))
			var base := Vector3(0, y + 0.2, 0) + dir * 0.05
			var tip := base + dir * rr + Vector3(0, droop, 0)
			var tw: Array = TWIGS[r.randi() % TWIGS.size()]
			var nrm := (dir * 0.8 + Vector3.UP).normalized()
			var w := rr * (1.05 if lod == 0 else 1.6)
			var tilts := [0.55, -0.55] if lod == 0 else [0.0]
			for tilt in tilts:
				var side := Vector3(-dir.z, 0, dir.x)
				side = (side * cos(tilt) + Vector3.UP * sin(tilt)).normalized()
				var q := [base - side * w * 0.22, base + side * w * 0.22, tip + side * w * 0.5, tip - side * w * 0.5]
				var quv := [Vector2(tw[0] + (tw[2] - tw[0]) * 0.35, tw[3]), Vector2(tw[0] + (tw[2] - tw[0]) * 0.65, tw[3]), Vector2(tw[2], tw[1]), Vector2(tw[0], tw[1])]
				for k in [0, 1, 2, 0, 2, 3]:
					st_vert(sf, q[k], quv[k], nrm)
	# Spitze: zwei gekreuzte, aufrechte Karten
	var tw0: Array = TWIGS[0]
	for k2 in 2:
		var sd := Vector3(1, 0, 0) if k2 == 0 else Vector3(0, 0, 1)
		var b0 := Vector3(0, H * 0.8, 0)
		var t0 := Vector3(0, H * 1.03, 0)
		var q2 := [b0 - sd * 0.6, b0 + sd * 0.6, t0 + sd * 0.6, t0 - sd * 0.6]
		var uv2 := [Vector2(tw0[0], tw0[3]), Vector2(tw0[2], tw0[3]), Vector2(tw0[2], tw0[1]), Vector2(tw0[0], tw0[1])]
		for k in [0, 1, 2, 0, 2, 3]:
			st_vert(sf, q2[k], uv2[k], Vector3.UP)
	sf.commit(mesh)
	mesh.surface_set_material(1, _twig)
	_meshes[key] = [mesh, H]
	return _meshes[key]


# Schattenwerfer: fester Kegel in Baumform (ohne durchsichtige Zweige, daher sehr günstig)
static func shadow_mesh(v: int) -> Mesh:
	v = v % VARIANTS
	var key := v * 10 + 9
	if _meshes.has(key):
		return _meshes[key][0]
	var H: float = fir(v, 1)[1]
	var R := H * 0.24
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 8
	var y0 := H * 0.14
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var p0 := Vector3(cos(a0) * R, y0, sin(a0) * R)
		var p1 := Vector3(cos(a1) * R, y0, sin(a1) * R)
		var tp := Vector3(0, H, 0)
		for q in [p0, tp, p1, p0, p1, Vector3(0, y0, 0)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(q)
	# Stamm als schmale Säule
	Kit.box_into(st, Transform3D(Basis(), Vector3(0, y0 * 0.5, 0)), 0.35, y0, 0.35)
	var m := st.commit()
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.surface_set_material(0, mat)
	_meshes[key] = [m, H]
	return m


static func st_vert(st: SurfaceTool, p: Vector3, uv: Vector2, n: Vector3) -> void:
	st.set_normal(n)
	st.set_uv(uv)
	st.add_vertex(p)
