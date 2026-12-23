class_name Kit
# Baukasten für Orte am Straßenrand: einfache Formen werden je Material zu einem Mesh verschmolzen,
# dazu Modelle, Kollisionen, Behälter, Beute-Punkte, Lichter und Schilder.
# Koordinaten sind Ortskoordinaten (lx weg von der Straße, lz entlang der Straße), y = Höhe über dem Platz.

static var M := {}
static var _piece_mats := {}
static var _shader: Shader
static var _tex := {}

var def: Dictionary
var root: Node3D
var body: StaticBody3D
var sts := {}
var inter := []
var spawns := []
var lights := []
var anims := []
var n := 0


static func _t(name: String) -> Texture2D:
	if not _tex.has(name):
		_tex[name] = load("res://tex/%s_diff.jpg" % name)
	return _tex[name]


static func _def_mat(key: String, hex: int, opts: Dictionary = {}) -> void:
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("albedo", Color.hex((hex << 8) | 0xff))
	m.set_shader_parameter("rough", opts.get("rough", 0.85))
	m.set_shader_parameter("metal", opts.get("metal", 0.0))
	m.set_shader_parameter("weather", 0.0)
	if opts.has("emit"):
		m.set_shader_parameter("emit", Color.hex((int(opts.emit) << 8) | 0xff))
		m.set_shader_parameter("emit_energy", opts.get("energy", 1.6))
	M[key] = m


static func _detail(keys: Array, tex: String, scale: float, strength: float, weather: float) -> void:
	for k in keys:
		var m: ShaderMaterial = M[k]
		m.set_shader_parameter("detail", _t(tex))
		m.set_shader_parameter("has_detail", true)
		m.set_shader_parameter("detail_scale", scale)
		m.set_shader_parameter("strength", strength)
		m.set_shader_parameter("weather", weather)


static func init_materials() -> void:
	if not M.is_empty():
		return
	_shader = load("res://building.gdshader")
	_def_mat("concrete", 0x857d72)
	_def_mat("concrete2", 0x6f685f)
	_def_mat("asphalt", 0x45423f)
	_def_mat("white", 0xe9e5dc)
	_def_mat("offwhite", 0xcfc6b4)
	_def_mat("canopy", 0xe4e0d6)
	_def_mat("brandRed", 0xa8402f)
	_def_mat("fadedRed", 0x9a6a5c)
	_def_mat("brandYellow", 0xcfa448)
	_def_mat("lamp", 0xfff6dc, {"emit": 0xfff1c8, "energy": 2.2})
	_def_mat("lampOff", 0x9a978e)
	_def_mat("tile", 0xd8d2c4)
	_def_mat("woodFloor", 0x8a6a4a)
	_def_mat("wood", 0x7a5a3c)
	_def_mat("darkWood", 0x4e3a28)
	_def_mat("plank", 0x9a7b58)
	_def_mat("fabric", 0x5a7da0)
	_def_mat("pillow", 0xe8e2d4)
	_def_mat("rug", 0x9b3b32)
	_def_mat("metal", 0x8e959b, {"metal": 0.6, "rough": 0.45})
	_def_mat("darkMetal", 0x3d4145, {"metal": 0.5, "rough": 0.5})
	_def_mat("rust", 0x8a4b2a, {"rough": 1.0})
	_def_mat("rust2", 0x6e3c24, {"rough": 1.0})
	_def_mat("black", 0x1d1d1d)
	_def_mat("screen", 0x223a2a, {"emit": 0x3aff7a, "energy": 0.5})
	_def_mat("screenOff", 0x1a1f1c)
	_def_mat("roofFlat", 0x6a6661)
	_def_mat("roofRed", 0x8e3a2c)
	_def_mat("roofTin", 0x8d9296, {"metal": 0.5, "rough": 0.55})
	_def_mat("roofDark", 0x3f3a36)
	_def_mat("wallWhite", 0xe2dccd)
	_def_mat("wallBlue", 0x7f9bb0)
	_def_mat("wallYellow", 0xd8c07a)
	_def_mat("wallWood", 0x9c7650)
	_def_mat("wallGreen", 0x8fa37f)
	_def_mat("barnRed", 0x8a2f24)
	_def_mat("hay", 0xd6b860)
	_def_mat("prodA", 0xd64a3a)
	_def_mat("prodB", 0x3a7fd6)
	_def_mat("prodC", 0xe0c040)
	_def_mat("prodD", 0x4aa65a)
	_def_mat("paintA", 0x4a6b8a)
	_def_mat("paintB", 0x7a8a4a)
	_def_mat("paintC", 0xb89a5a)
	_def_mat("tank", 0x9aa3a8, {"metal": 0.4, "rough": 0.6})
	_def_mat("water", 0x5c86a0, {"rough": 0.2})
	_def_mat("ice", 0xa9c8d8, {"rough": 0.12, "metal": 0.1})
	_def_mat("mossstone", 0x5f6b4c)
	_def_mat("thatch", 0xa58a50)
	_detail(["concrete", "concrete2"], "concrete_floor_worn_001", 3.0, 0.9, 1.0)
	_detail(["mossstone"], "rock_face", 2.5, 1.0, 1.0)
	_detail(["ice"], "snow_02", 6.0, 0.35, 0.0)
	_detail(["tile"], "concrete_floor_worn_001", 3.0, 0.9, 0.5)
	_detail(["asphalt", "roofFlat", "roofDark"], "asphalt_02", 3.0, 0.9, 1.0)
	_detail(["white", "offwhite", "canopy", "wallWhite", "wallBlue", "wallYellow", "wallGreen"], "patterned_clay_plaster", 3.5, 0.3, 1.0)
	_detail(["thatch"], "weathered_planks", 0.7, 0.8, 0.5)
	_detail(["wood", "darkWood", "plank", "wallWood", "barnRed"], "weathered_planks", 2.0, 0.8, 1.0)
	_detail(["woodFloor"], "weathered_planks", 2.0, 0.8, 0.4)
	_detail(["rust", "rust2", "roofTin", "roofRed", "tank", "darkMetal"], "rusty_corrugated_iron", 2.0, 0.7, 1.0)
	_detail(["brandRed", "fadedRed", "brandYellow", "metal", "lampOff", "paintA", "paintB", "paintC"], "concrete_floor_worn_001", 2.0, 0.25, 1.0)
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(0.62, 0.77, 0.84, 0.32)
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.roughness = 0.05
	g.metallic = 0.2
	M["glass"] = g


# Baukasten-Material (Kenney-Textur) umgefärbt und verwittert, über alle Orte geteilt
static func piece_material(orig: BaseMaterial3D, color: int, amount: float) -> Material:
	var key := "%d|%d|%f" % [orig.get_instance_id(), color, amount]
	if _piece_mats.has(key):
		return _piece_mats[key]
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("albedo", Color.WHITE)
	m.set_shader_parameter("base_tex", orig.albedo_texture)
	m.set_shader_parameter("has_base", orig.albedo_texture != null)
	m.set_shader_parameter("tint", Color.hex((color << 8) | 0xff))
	m.set_shader_parameter("tint_amount", amount)
	m.set_shader_parameter("detail", _t("patterned_clay_plaster"))
	m.set_shader_parameter("has_detail", true)
	m.set_shader_parameter("detail_scale", 3.5)
	m.set_shader_parameter("strength", 0.3)
	m.set_shader_parameter("weather", 1.0)
	m.set_shader_parameter("rough", 0.85)
	if orig.albedo_texture == null:
		m.set_shader_parameter("albedo", orig.albedo_color.lerp(Color.hex((color << 8) | 0xff), amount))
	_piece_mats[key] = m
	return m


func _init(d: Dictionary) -> void:
	init_materials()
	def = d
	root = Node3D.new()
	body = StaticBody3D.new()
	root.add_child(body)


# ---------------------------------------------------------------------------
# Formen
# ---------------------------------------------------------------------------
func _st(mat: String) -> SurfaceTool:
	if not sts.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		sts[mat] = st
	return sts[mat]


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, nrm: Vector3) -> void:
	# Godot zeichnet Dreiecke im Uhrzeigersinn als Vorderseite
	if (b - a).cross(c - a).dot(nrm) > 0.0:
		var t := b
		b = c
		c = t
	st.set_normal(nrm)
	st.add_vertex(a)
	st.set_normal(nrm)
	st.add_vertex(b)
	st.set_normal(nrm)
	st.add_vertex(c)


static func box_into(st: SurfaceTool, xf: Transform3D, w: float, h: float, d: float) -> void:
	var e := Vector3(w, h, d) * 0.5
	for axis in 3:
		for sgn in [-1.0, 1.0]:
			var nl := Vector3.ZERO
			nl[axis] = sgn
			var u := Vector3.ZERO
			var v := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			v[(axis + 2) % 3] = 1.0
			var c := nl * e
			var uu := u * e
			var vv := v * e
			var p0 := xf * (c - uu - vv)
			var p1 := xf * (c + uu - vv)
			var p2 := xf * (c + uu + vv)
			var p3 := xf * (c - uu + vv)
			var nw := (xf.basis * nl).normalized()
			_tri(st, p0, p1, p2, nw)
			_tri(st, p0, p2, p3, nw)


# Zylinder bzw. Kegel (rt = 0), Mitte im Ursprung
static func cyl_into(st: SurfaceTool, xf: Transform3D, rt: float, rb: float, h: float, seg: int) -> void:
	var hy := h * 0.5
	var slope := (rb - rt) / h
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var d0 := Vector3(sin(a0), 0, cos(a0))
		var d1 := Vector3(sin(a1), 0, cos(a1))
		var b0 := xf * (d0 * rb + Vector3(0, -hy, 0))
		var b1 := xf * (d1 * rb + Vector3(0, -hy, 0))
		var t0 := xf * (d0 * rt + Vector3(0, hy, 0))
		var t1 := xf * (d1 * rt + Vector3(0, hy, 0))
		var n0 := (xf.basis * (d0 + Vector3(0, slope, 0))).normalized()
		var n1 := (xf.basis * (d1 + Vector3(0, slope, 0))).normalized()
		var fn := (n0 + n1).normalized()
		# Seiten mit weichen Normalen
		for tri in [[b0, b1, t1, n0, n1, n1], [b0, t1, t0, n0, n1, n0]]:
			var a: Vector3 = tri[0]
			var b: Vector3 = tri[1]
			var c: Vector3 = tri[2]
			var na: Vector3 = tri[3]
			var nb: Vector3 = tri[4]
			var nc: Vector3 = tri[5]
			if (b - a).cross(c - a).dot(fn) > 0.0:
				var tp := b
				b = c
				c = tp
				var tn := nb
				nb = nc
				nc = tn
			if a.distance_to(b) < 1e-5 or a.distance_to(c) < 1e-5 or b.distance_to(c) < 1e-5:
				continue
			st.set_normal(na)
			st.add_vertex(a)
			st.set_normal(nb)
			st.add_vertex(b)
			st.set_normal(nc)
			st.add_vertex(c)
		var down := (xf.basis * Vector3.DOWN).normalized()
		_tri(st, xf * Vector3(0, -hy, 0), b0, b1, down)
		if rt > 0.0:
			_tri(st, xf * Vector3(0, hy, 0), t0, t1, -down)


# Satteldach: Dreieck in x/y, entlang z gezogen
static func gable_into(st: SurfaceTool, xf: Transform3D, w: float, h: float, d: float) -> void:
	var hw := w / 2.0
	var hd := d / 2.0
	var A := Vector3(-hw, 0, -hd)
	var B := Vector3(hw, 0, -hd)
	var C := Vector3(0, h, -hd)
	var D := Vector3(-hw, 0, hd)
	var E := Vector3(hw, 0, hd)
	var F := Vector3(0, h, hd)
	var ctr := Vector3(0, h / 3.0, 0)
	for t in [[A, C, B], [D, E, F], [A, D, F], [A, F, C], [B, C, F], [B, F, E], [A, B, E], [A, E, D]]:
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		var c: Vector3 = t[2]
		var nl := (b - a).cross(c - a).normalized()
		if nl.dot((a + b + c) / 3.0 - ctr) < 0.0:
			nl = -nl
		_tri(st, xf * a, xf * b, xf * c, (xf.basis * nl).normalized())


static func _ry(ry: float) -> Basis:
	return Basis(Vector3.UP, ry)


# y ist die Unterkante
func box(w: float, h: float, d: float, mat: String, x: float, y: float, z: float, ry: float = 0.0) -> void:
	box_into(_st(mat), Transform3D(_ry(ry), Vector3(x, y + h / 2.0, z)), w, h, d)
	# begehbare Böden und Plattformen
	if h <= 0.16 and y + h <= 0.35 and y + h > -0.05 and w * d >= 2.0 and mat != "glass":
		_shape_box(Vector3(w, h + 0.2, d), Vector3(x, y + h / 2.0 - 0.1, z), ry)


func solid(w: float, h: float, d: float, mat: String, x: float, y: float, z: float, ry: float = 0.0) -> void:
	box(w, h, d, mat, x, y, z, ry)
	_shape_box(Vector3(w, h + y + 0.3, d), Vector3(x, (h + y) / 2.0 - 0.15, z), ry)


func cyl(rt: float, rb: float, h: float, seg: int, mat: String, x: float, y: float, z: float) -> void:
	cyl_into(_st(mat), Transform3D(Basis(), Vector3(x, y + h / 2.0, z)), rt, rb, h, seg)


# Kegel, Mitte im Ursprung (wie ein Kegel, der bei y = Mitte steht)
func cone(r: float, h: float, seg: int, mat: String, x: float, ymid: float, z: float, ry: float = 0.0) -> void:
	cyl_into(_st(mat), Transform3D(_ry(ry), Vector3(x, ymid, z)), 0.0, r, h, seg)


func gable(w: float, h: float, d: float, mat: String, x: float, y: float, z: float, ry: float = 0.0) -> void:
	gable_into(_st(mat), Transform3D(_ry(ry), Vector3(x, y, z)), w, h, d)


# Teil eines gedrehten Objekts: Versatz (ox, oy, oz) um den Mittelpunkt (x, z) gedreht
func part(w: float, h: float, d: float, mat: String, ox: float, oy: float, oz: float, x: float, z: float, ry: float, tilt: float = 0.0) -> void:
	var c := cos(ry)
	var s := sin(ry)
	var b := _ry(ry) * Basis(Vector3.RIGHT, tilt)
	box_into(_st(mat), Transform3D(b, Vector3(x + ox * c + oz * s, oy + h / 2.0, z - ox * s + oz * c)), w, h, d)


# eigenes Mesh, z. B. ein Ring
func mesh(m: Mesh, mat: String, xf: Transform3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = M[mat]
	mi.transform = xf
	root.add_child(mi)
	return mi


# ---------------------------------------------------------------------------
# Kollision
# ---------------------------------------------------------------------------
func _shape_box(size: Vector3, pos: Vector3, ry: float) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.transform = Transform3D(_ry(ry), pos)
	body.add_child(cs)


func collider(x: float, z: float, hx: float, hz: float, ry: float = 0.0, h: float = 2.6) -> void:
	_shape_box(Vector3(hx * 2.0, h + 0.4, hz * 2.0), Vector3(x, h / 2.0 - 0.2, z), ry)


func circle(x: float, z: float, r: float, h: float = 2.4) -> void:
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = h + 0.4
	cs.shape = c
	cs.position = Vector3(x, h / 2.0 - 0.2, z)
	body.add_child(cs)


# ---------------------------------------------------------------------------
# Modelle
# ---------------------------------------------------------------------------
# Fertiges Modell aufstellen (Mitte unten); null, wenn es fehlt
func model(name: String, opts: Dictionary, x: float, y: float, z: float, ry: float = 0.0, collide: bool = true, pad: float = 0.0) -> Node3D:
	if not Models.has(name):
		return null
	var o := Models.fitted(name, opts)
	o.position = Vector3(x, y, z)
	o.rotation.y = ry
	root.add_child(o)
	if collide:
		var s: Vector3 = o.get_meta("size")
		collider(x, z, s.x / 2.0 + pad, s.z / 2.0 + pad, ry, maxf(0.5, s.y + y))
	return o


# Baukasten-Teil (Ursprung wie im Modell), auf Wunsch umgefärbt
func piece(name: String, x: float, y: float, z: float, ry: float = 0.0, opt: Dictionary = {}) -> Node3D:
	var o := Models.raw(name)
	if o == null:
		return null
	o.transform = Transform3D(_ry(ry).scaled(Vector3(opt.get("sx", 1.0), opt.get("sy", 1.0), opt.get("sz", 1.0))), Vector3(x, y, z))
	if opt.has("tint"):
		_tint_piece(o, opt.tint, opt.get("amount", 0.85))
	root.add_child(o)
	return o


func _tint_piece(n: Node, color: int, amount: float) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		mi.set_instance_shader_parameter("site_base", def.h0)
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if m == null or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			mi.set_surface_override_material(i, piece_material(m, color, amount))
	for ch in n.get_children():
		_tint_piece(ch, color, amount)


# ---------------------------------------------------------------------------
# Spielinhalte
# ---------------------------------------------------------------------------
func interact(x: float, y: float, z: float, data: Dictionary) -> void:
	data["lx"] = x
	data["ly"] = y
	data["lz"] = z
	inter.append(data)


func container(x: float, y: float, z: float, label: String, table: String, mn: int = 1, mx: int = 3) -> void:
	var id := "c%d-%d" % [def.i, n]
	n += 1
	var m: float = def.get("loot", 1.0)
	# Meist ist etwas drin. Leer ist ein Behälter nur selten: in geplünderten Orten
	# zu 25 %, in normalen zu 5 %, in unberührten nie (insgesamt etwa jeder zehnte).
	mn = maxi(1, mn)
	if m < 1.0:
		mn = 1
	mx = maxi(mn, roundi(mx * m))
	var empty_chance := 0.25 if m < 1.0 else (0.05 if m <= 1.0 else 0.0)
	if float(absi(hash([id, Shape.seed_value])) % 1000) / 1000.0 < empty_chance:
		mn = 0
		mx = 0
	interact(x, y, z, {"kind": "container", "id": id, "label": label, "table": table, "min": mn, "max": mx})


func spawn(x: float, y: float, z: float, table: String, chance: float = 1.0) -> void:
	chance = minf(1.0, chance * def.get("loot", 1.0))
	spawns.append({"id": "i%d-%d" % [def.i, n], "lx": x, "ly": y, "lz": z, "table": table, "chance": chance})
	n += 1


func light(x: float, y: float, z: float) -> void:
	lights.append(Vector3(x, y, z))


# Wand entlang einer Achse mit Tür- und Fensteröffnungen.
# axis "z": Wand bei x = fixed von a bis b; axis "x": Wand bei z = fixed.
# meshes = false: nur Kollision (wenn die Wand aus Baukasten-Teilen besteht)
func wall(axis: String, fixed: float, a: float, b: float, H: float, T: float, mat: String, openings: Array = [], glass: bool = true, meshes: bool = true) -> void:
	var seg := func(u0: float, u1: float, y0: float, y1: float, is_solid: bool) -> void:
		if u1 - u0 < 0.01 or y1 - y0 < 0.01:
			return
		var ln := u1 - u0
		var mid := (u0 + u1) / 2.0
		if axis == "z":
			if meshes:
				box(T, y1 - y0, ln, mat, fixed, y0, mid)
			if is_solid:
				_shape_box(Vector3(T + 0.04, y1 + 0.3, ln), Vector3(fixed, y1 / 2.0 - 0.15, mid), 0.0)
		else:
			if meshes:
				box(ln, y1 - y0, T, mat, mid, y0, fixed)
			if is_solid:
				_shape_box(Vector3(ln, y1 + 0.3, T + 0.04), Vector3(mid, y1 / 2.0 - 0.15, fixed), 0.0)
	var ops := openings.duplicate()
	ops.sort_custom(func(p, q): return p.c < q.c)
	var cur := a
	for op in ops:
		var o0: float = op.c - op.w / 2.0
		var o1: float = op.c + op.w / 2.0
		seg.call(cur, o0, 0.0, H, true)
		seg.call(o0, o1, 0.0, op.y0, op.y0 > 0.5)
		seg.call(o0, o1, op.y1, H, false)
		if op.y1 < H:
			# Sturz über der Öffnung: Kollision, damit man nicht durchs Dach springt
			pass
		if op.y0 > 0.5 and glass and meshes:
			var ln := o1 - o0
			if axis == "z":
				box(0.04, op.y1 - op.y0, ln, "glass", fixed, op.y0, op.c)
			else:
				box(ln, op.y1 - op.y0, 0.04, "glass", op.c, op.y0, fixed)
		cur = o1
	seg.call(cur, b, 0.0, H, true)


# Schild mit Text
func sign_text(lines: Array, w: float, h: float, x: float, y: float, z: float, ry: float, opts: Dictionary = {}) -> void:
	var g := Node3D.new()
	g.transform = Transform3D(_ry(ry), Vector3(x, y, z))
	var bg := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	bg.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(opts.get("bg", "#1f6b3a"))
	m.roughness = 0.7
	bg.material_override = m
	g.add_child(bg)
	var fg := Color(opts.get("fg", "#f1efe6"))
	if opts.get("border", true):
		var bm := StandardMaterial3D.new()
		bm.albedo_color = fg
		var t := h * 0.035
		for e in [[Vector2(w * 0.94, t), Vector2(0, h * 0.44)], [Vector2(w * 0.94, t), Vector2(0, -h * 0.44)], [Vector2(t, h * 0.9), Vector2(w * 0.47 - h * 0.03, 0)], [Vector2(t, h * 0.9), Vector2(-w * 0.47 + h * 0.03, 0)]]:
			var bi := MeshInstance3D.new()
			var bq := QuadMesh.new()
			bq.size = e[0]
			bi.mesh = bq
			bi.material_override = bm
			bi.position = Vector3(e[1].x, e[1].y, 0.004)
			g.add_child(bi)
	var lb := Label3D.new()
	lb.text = "\n".join(lines)
	var longest := 1
	for l in lines:
		longest = maxi(longest, (l as String).length())
	lb.font_size = 64
	lb.outline_size = 0
	lb.modulate = fg
	lb.double_sided = false
	lb.shaded = true
	var by_h := h * 0.72 / (lines.size() * 64.0 * 1.15)
	var by_w := w * 0.88 / (longest * 64.0 * 0.62)
	lb.pixel_size = minf(by_h, by_w)
	lb.position = Vector3(0, 0, 0.008)
	lb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(lb)
	root.add_child(g)


# ---------------------------------------------------------------------------
# Abschluss: Meshes erzeugen, Ort in die Welt stellen
# ---------------------------------------------------------------------------
# Alles, was zwischen brk_begin und brk_end gebaut wird, ist ein zerstörbares Hindernis.
# pts: Fußpunkte [x, z], an denen das Auto es treffen kann; der erste ist der Drehpunkt
var breaks := []
var _bs := {}


func brk_begin() -> void:
	_bs = {"sts": sts, "rc": root.get_child_count(), "bc": body.get_child_count(), "ic": inter.size()}
	sts = {}


func brk_end(kind: String, pts: Array, r: float, h: float) -> void:
	var c := Vector3.ZERO
	for p in pts:
		c += Vector3(p[0], 0, p[1]) / pts.size()
	var grp := Node3D.new()
	grp.position = c
	for i in range(root.get_child_count() - 1, int(_bs.rc) - 1, -1):
		var n := root.get_child(i) as Node3D
		root.remove_child(n)
		grp.add_child(n)
		n.position -= c
	for mat in sts:
		var mi := MeshInstance3D.new()
		mi.mesh = sts[mat].commit()
		mi.material_override = M[mat]
		mi.set_instance_shader_parameter("site_base", def.h0)
		mi.position = -c
		grp.add_child(mi)
	root.add_child(grp)
	var shapes := []
	for i in range(int(_bs.bc), body.get_child_count()):
		shapes.append(body.get_child(i))
	var ids := []
	for i in range(int(_bs.ic), inter.size()):
		if inter[i].has("id"):
			ids.append(inter[i].id)
	sts = _bs.sts
	breaks.append({"kind": kind, "pts": pts, "r": r, "h": h, "node": grp, "shapes": shapes, "boxes": ids})


func finish() -> Dictionary:
	var d := def
	root.position = Vector3(d.cx, d.h0, d.cz)
	root.rotation.y = d.yaw
	for mat in sts:
		var st: SurfaceTool = sts[mat]
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = M[mat]
		if mat == "glass" or mat == "lamp":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_instance_shader_parameter("site_base", d.h0)
		root.add_child(mi)
	var world_pt := func(p: Dictionary) -> Dictionary:
		var w := Shape.site_to_world(d, p.lx, p.lz)
		var o := p.duplicate()
		o["x"] = w.x
		o["y"] = d.h0 + p.ly
		o["z"] = w.y
		return o
	var out_inter := []
	for p in inter:
		out_inter.append(world_pt.call(p))
	var out_sp := []
	for p in spawns:
		out_sp.append(world_pt.call(p))
	var out_l := []
	for l in lights:
		var w := Shape.site_to_world(d, l.x, l.z)
		out_l.append(Vector3(w.x, d.h0 + l.y, w.y))
	return {"def": d, "node": root, "interactables": out_inter, "spawns": out_sp, "lights": out_l, "anims": anims, "breaks": breaks}
