class_name World
extends Node3D
# Welt mit nachladenden Abschnitten: Gelände, Straße mit Strommasten, Pflanzen, Felsen und Orte.

const CHUNK := 80.0
const RES := 2.5
const VIEW := 4
const POLE_STEP := 50.0
const POLE_OFFSET := Shape.ROAD_HALF + 4.0
const SITE_LOAD := 360.0
const SITE_UNLOAD := 470.0

signal site_built(site: Dictionary)
signal site_removed(site: Dictionary)

var keep_pos := Vector3.ZERO # hier bleibt der Boden immer geladen (Auto)


func has_ground(x: float, z: float) -> bool:
	return terrain.has(Vector2i(floori(x / CHUNK), floori(z / CHUNK)))

var terrain := {} # Vector2i -> Node3D
var roads := {} # Zeile -> Node3D
var sites := {} # Abschnitt -> gebauter Ort
var terrain_mat: ShaderMaterial
var road_mat: ShaderMaterial
var pole_mesh: ArrayMesh
var pole_mat: StandardMaterial3D
var wire_mat: StandardMaterial3D
var time := 0.0
var job = null # Gelände-Abschnitt, der gerade gebaut wird
var outcrops: Array[Vector2] = [] # zuletzt gebaute Felsgruppen (für Testbilder)

# Wie viel von was je Landschaftszone wächst bzw. liegt:
# [Salzpfanne, Dünen, Buschsteppe, Steinwüste, Rote Erde], 1.0 = wie bisher
const ZONE_DENSITY := {
	"outcrop": [0.0, 0.15, 0.6, 3.0, 2.0],
	"boulder": [0.1, 0.25, 0.6, 2.6, 1.6],
	"bush": [0.04, 0.35, 2.0, 0.55, 0.7],
	"succ": [0.08, 0.6, 1.0, 0.7, 1.8],
	"flower": [0.0, 0.15, 2.4, 0.25, 0.6],
	"branch": [0.8, 0.8, 1.0, 1.0, 1.0],
	"stone": [0.25, 0.2, 0.8, 2.4, 1.5],
	"tree": [0.4, 0.3, 2.2, 0.6, 1.0],
}
var _tri_idx := PackedInt32Array()


func _ready() -> void:
	terrain_mat = ShaderMaterial.new()
	terrain_mat.shader = load("res://terrain.gdshader")
	for e in [["base", "gravelly_sand"], ["rock", "dry_ground_rocks"], ["sand", "sandy_gravel_02"], ["cliff", "rock_face"]]:
		terrain_mat.set_shader_parameter(e[0] + "_alb", load("res://tex/%s_diff.jpg" % e[1]))
		terrain_mat.set_shader_parameter(e[0] + "_nor", load("res://tex/%s_nor.jpg" % e[1]))
	road_mat = ShaderMaterial.new()
	road_mat.shader = load("res://road.gdshader")
	road_mat.set_shader_parameter("asp_alb", load("res://tex/asphalt_02_diff.jpg"))
	road_mat.set_shader_parameter("asp_nor", load("res://tex/asphalt_02_nor.jpg"))
	road_mat.set_shader_parameter("asp_rgh", load("res://tex/asphalt_02_rough.jpg"))
	pole_mat = StandardMaterial3D.new()
	pole_mat.albedo_texture = load("res://tex/weathered_planks_diff.jpg")
	pole_mat.albedo_color = Color(0.62, 0.52, 0.42)
	pole_mat.uv1_triplanar = true
	pole_mat.uv1_scale = Vector3(0.5, 0.5, 0.5)
	pole_mat.roughness = 0.95
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Kit.cyl_into(st, Transform3D(Basis(), Vector3(0, 4, 0)), 0.1, 0.14, 8, 7)
	Kit.box_into(st, Transform3D(Basis(), Vector3(0, 7.5, 0)), 2.2, 0.12, 0.12)
	for x in [-0.95, 0.0, 0.95]:
		Kit.cyl_into(st, Transform3D(Basis(), Vector3(x, 7.6, 0)), 0.03, 0.04, 0.14, 6)
	pole_mesh = st.commit()
	wire_mat = StandardMaterial3D.new()
	wire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wire_mat.albedo_color = Color(0.08, 0.08, 0.08)


func clear() -> void:
	for k in terrain:
		terrain[k].queue_free()
	for k in roads:
		roads[k].queue_free()
	for i in sites:
		site_removed.emit(sites[i])
		sites[i].node.queue_free()
	terrain.clear()
	roads.clear()
	sites.clear()
	job = null


# Lädt Abschnitte um (px, pz) und entfernt weit entfernte; gibt zurück, wie viel noch fehlt
func update(px: float, pz: float, budget: int) -> int:
	var c := Vector2i(floori(px / CHUNK), floori(pz / CHUNK))
	var missing := []
	for dz in range(-VIEW, VIEW + 1):
		for dx in range(-VIEW, VIEW + 1):
			var k := c + Vector2i(dx, dz)
			if not terrain.has(k):
				missing.append([dx * dx + dz * dz, "t", k])
	for row in range(c.y - VIEW, c.y + VIEW + 1):
		if not roads.has(row):
			missing.append([(row - c.y) * (row - c.y) - 0.5, "r", row])
	missing.sort_custom(func(a, b): return a[0] < b[0])
	# Ein Gelände-Abschnitt wird in Häppchen über mehrere Bilder gebaut,
	# damit das Bild beim Fahren nicht stockt (beim Laden mit viel mehr Zeit).
	if job != null and (absi(job.k.x - c.x) > VIEW or absi(job.k.y - c.y) > VIEW):
		job = null
	var deadline := Time.get_ticks_usec() + (3000 if budget <= 1 else 40000)
	var used := 0
	for m in missing:
		if used >= budget:
			break
		if m[1] == "t":
			if job == null:
				job = _terrain_job(m[2])
			elif job.k != m[2]:
				continue
			while Time.get_ticks_usec() < deadline:
				if _job_step(job):
					terrain[job.k] = job.root
					job = null
					break
			if job != null:
				break # Zeit für dieses Bild aufgebraucht
		else:
			roads[m[2]] = _build_road(m[2])
		used += 1
	var site_missing := _update_sites(px, pz, maxi(0, mini(1, budget - used)))
	# Boden unter dem geparkten Auto nie entfernen, sonst fällt es durch
	var kc := Vector2i(floori(keep_pos.x / CHUNK), floori(keep_pos.z / CHUNK))
	for k in terrain.keys():
		if absi(k.x - kc.x) <= 1 and absi(k.y - kc.y) <= 1:
			continue
		if absi(k.x - c.x) > VIEW + 1 or absi(k.y - c.y) > VIEW + 1:
			terrain[k].queue_free()
			terrain.erase(k)
	for row in roads.keys():
		if absi(row - kc.y) <= 1:
			continue
		if absi(row - c.y) > VIEW + 1:
			roads[row].queue_free()
			roads.erase(row)
	return missing.size() - used + site_missing


func _update_sites(px: float, pz: float, budget: int) -> int:
	var built := 0
	var miss := 0
	var i0 := Shape.slot_of(pz + SITE_LOAD)
	var i1 := Shape.slot_of(pz - SITE_LOAD)
	for i in range(maxi(0, i0), i1 + 1):
		if sites.has(i):
			continue
		var d = Shape.site_def(i)
		if d == null:
			continue
		if Vector2(d.cx - px, d.zc - pz).length() > SITE_LOAD:
			continue
		if built >= budget:
			miss += 1
			continue
		var site := Sites.build(d)
		add_child(site.node)
		sites[i] = site
		built += 1
		site_built.emit(site)
	for i in sites.keys():
		var s: Dictionary = sites[i]
		if Vector2(s.def.cx - px, s.def.cz - pz).length() > SITE_UNLOAD:
			site_removed.emit(s)
			s.node.queue_free()
			sites.erase(i)
	return miss


func interactables_near(x: float, z: float, r: float) -> Array:
	var out := []
	for i in sites:
		var s: Dictionary = sites[i]
		if Vector2(s.def.cx - x, s.def.cz - z).length() > s.def.r + r:
			continue
		for it in s.interactables:
			if absf(it.x - x) < r and absf(it.z - z) < r:
				out.append(it)
	return out


# Lichter der nächsten Orte (für die Nacht)
func lights_near(x: float, z: float) -> Array:
	var out := []
	for i in sites:
		for l in sites[i].lights:
			out.append(l)
	out.sort_custom(func(a, b): return Vector2(a.x - x, a.z - z).length() < Vector2(b.x - x, b.z - z).length())
	return out


func _process(delta: float) -> void:
	time += delta
	for i in sites:
		for a in sites[i].anims:
			a.call(delta, time)


# ---------------------------------------------------------------------------
# Gelände
# ---------------------------------------------------------------------------
func _terrain_job(k: Vector2i) -> Dictionary:
	var n := int(CHUNK / RES) + 1
	var m := n + 2 # Höhen mit einem Rand, damit die Normalen an den Kanten passen
	var hs := PackedFloat32Array()
	hs.resize(m * m)
	if _tri_idx.is_empty():
		for j in n - 1:
			for i in n - 1:
				var a := j * n + i
				_tri_idx.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	return {
		"k": k, "n": n, "m": m, "x0": k.x * CHUNK, "z0": k.y * CHUNK, "hs": hs,
		"stage": 0, "row": 0, "root": null,
		"verts": PackedVector3Array(), "norms": PackedVector3Array(), "tans": PackedFloat32Array(),
		"cols": PackedColorArray(), "uvs": PackedVector2Array(), "uv2s": PackedVector2Array(),
		"patches": Shape._noise("patch", 1.0 / 45.0, 3), "sandn": Shape._noise("sand", 1.0 / 70.0, 2),
	}


# Ein Häppchen Arbeit am Gelände-Abschnitt; true, wenn er fertig ist
func _job_step(jb: Dictionary) -> bool:
	var n: int = jb.n
	var m: int = jb.m
	var x0: float = jb.x0
	var z0: float = jb.z0
	var hs: PackedFloat32Array = jb.hs
	match jb.stage:
		0: # eine Zeile Höhen
			var j: int = jb.row
			for i in m:
				hs[j * m + i] = Shape.ground_height(x0 + (i - 1) * RES, z0 + (j - 1) * RES)
			jb.hs = hs
			jb.row = j + 1
			if jb.row >= m:
				jb.stage = 1
				jb.row = 0
		1: # eine Zeile Eckpunkte mit Normalen, Tangenten und Bodenart
			var j: int = jb.row
			var patches: FastNoiseLite = jb.patches
			var sandn: FastNoiseLite = jb.sandn
			var verts: PackedVector3Array = jb.verts
			var norms: PackedVector3Array = jb.norms
			var tans: PackedFloat32Array = jb.tans
			var cols: PackedColorArray = jb.cols
			var uvs: PackedVector2Array = jb.uvs
			var uv2s: PackedVector2Array = jb.uv2s
			var z := z0 + j * RES
			var ry := Shape.road_y(z)
			for i in n:
				var x := x0 + i * RES
				var h := hs[(j + 1) * m + i + 1]
				var hl := hs[(j + 1) * m + i]
				var hr := hs[(j + 1) * m + i + 2]
				var hd := hs[j * m + i + 1]
				var hu := hs[(j + 2) * m + i + 1]
				var nrm := Vector3(hl - hr, 2.0 * RES, hd - hu).normalized()
				var tg := Vector3(2.0 * RES, hr - hl, 0.0)
				tg = (tg - nrm * nrm.dot(tg)).normalized()
				var d_road := Shape.dist_to_road(x, z)
				var zw := Shape.zone_weights(x, z)
				var rocky := clampf((patches.get_noise_2d(x, z) * 1.6 - 0.05) * 2.2, 0.0, 1.0)
				# Zonen: Steinwüste fast ganz Geröll, rote Erde teils, Dünen und Salz kaum
				rocky = lerpf(rocky, 1.0, zw[Shape.Z_ROCK] * 0.85 + zw[Shape.Z_RED] * 0.3)
				rocky *= (1.0 - 0.85 * zw[Shape.Z_DUNE]) * (1.0 - 0.9 * zw[Shape.Z_SALT])
				rocky = maxf(rocky, 1.0 - clampf((d_road - Shape.ROAD_HALF - 1.5) / 3.0, 0.0, 1.0)) # Bankett
				rocky = maxf(rocky, minf(1.0, Shape.site_influence(x, z) * 1.3)) # Plätze vor Häusern
				var sand := clampf((sandn.get_noise_2d(x, z) * 1.5 + 0.05) * 2.5, 0.0, 1.0)
				sand = lerpf(sand, 1.0, zw[Shape.Z_DUNE] * 0.95) * (1.0 - zw[Shape.Z_SALT]) * (1.0 - rocky)
				uv2s.append(Vector2(zw[Shape.Z_SALT], zw[Shape.Z_RED]))
				var cliff := clampf((h - ry - 6.0) / 7.0, 0.0, 1.0)
				cliff = maxf(cliff, clampf((1.0 - nrm.y - 0.25) * 4.0, 0.0, 1.0))
				verts.append(Vector3(x, h, z))
				norms.append(nrm)
				tans.append_array([tg.x, tg.y, tg.z, 1.0])
				cols.append(Color(rocky * (1.0 - cliff), sand * (1.0 - cliff), cliff, zw[Shape.Z_STEPPE]))
				uvs.append(Vector2(x, z))
			jb.verts = verts
			jb.norms = norms
			jb.tans = tans
			jb.cols = cols
			jb.uvs = uvs
			jb.uv2s = uv2s
			jb.row = j + 1
			if jb.row >= n:
				jb.stage = 2
		2: # Mesh und Kollision
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = jb.verts
			arr[Mesh.ARRAY_NORMAL] = jb.norms
			arr[Mesh.ARRAY_TANGENT] = jb.tans
			arr[Mesh.ARRAY_COLOR] = jb.cols
			arr[Mesh.ARRAY_TEX_UV] = jb.uvs
			arr[Mesh.ARRAY_TEX_UV2] = jb.uv2s
			arr[Mesh.ARRAY_INDEX] = _tri_idx
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			var root := Node3D.new()
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = terrain_mat
			root.add_child(mi)
			var body := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			cs.shape = mesh.create_trimesh_shape()
			body.add_child(cs)
			root.add_child(body)
			jb.root = root
			jb.body = body
			jb.stage = 3
		3: # Pflanzen und Felsen, dann in die Welt hängen
			_scatter(jb.root, jb.body, jb.k)
			add_child(jb.root)
			return true
	return false


# Fotogescannte Wüstenpflanzen und Felsen (Poly Haven, CC0)
func _scatter(root: Node3D, body: StaticBody3D, k: Vector2i) -> void:
	var r := Shape.rng(k.x, k.y, 31)
	var ox := k.x * CHUNK
	var oz := k.y * CHUNK
	var buckets := {} # "name|variante|Sichtweite" -> [Transform3D]
	var place := func(count: int, min_road: float) -> Array:
		var out := []
		var tries := 0
		while tries < count * 3 and out.size() < count:
			tries += 1
			var x := ox + r.randf() * CHUNK
			var z := oz + r.randf() * CHUNK
			if Shape.dist_to_road(x, z) < min_road:
				continue
			if Shape.site_influence(x, z) > 0.02:
				continue
			out.append(Vector2(x, z))
		return out
	var add := func(name: String, p: Vector2, s: float, sink: float, view: float) -> void:
		var vars: Array = Models.variants(name)
		var vi := r.randi() % mini(vars.size(), 3)
		var key := "%s|%d|%d" % [name, vi, int(view)]
		if not buckets.has(key):
			buckets[key] = []
		var y := Shape.ground_height(p.x, p.y) - sink * s
		# Felsen: auf den tiefsten Punkt unter der Grundfläche setzen, damit am Hang nichts schwebt
		if name.contains("boulder") or name.contains("cliff"):
			var bs: Vector3 = Models.aabb(name).size
			var rad := maxf(bs.x, bs.z) * s * 0.45
			var lo := Shape.ground_height(p.x, p.y)
			for a in 8:
				var ang := TAU * a / 8.0
				lo = minf(lo, Shape.ground_height(p.x + cos(ang) * rad, p.y + sin(ang) * rad))
			y = lo - sink * s
		var b := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * s)
		buckets[key].append(Transform3D(b, Vector3(p.x, y, p.y) + b * vars[vi][1]))
	var collide := func(p: Vector2, rad: float, h: float) -> void:
		var cs := CollisionShape3D.new()
		var c := CylinderShape3D.new()
		c.radius = rad
		c.height = h
		cs.shape = c
		cs.position = Vector3(p.x, Shape.ground_height(p.x, p.y) + h * 0.5 - 0.3, p.y)
		body.add_child(cs)
	var boulders := ["namaqualand_boulder_02", "namaqualand_boulder_03", "namaqualand_boulder_04", "namaqualand_boulder_05", "namaqualand_boulder_06"]
	# Dichte je Landschaftszone (Mitte des Abschnitts)
	var zw := Shape.zone_weights(ox + CHUNK * 0.5, oz + CHUNK * 0.5)
	var dens := func(cat: String) -> float:
		var t: Array = ZONE_DENSITY[cat]
		var s := 0.0
		for zi in 5:
			s += zw[zi] * t[zi]
		return s
	var cnt := func(base: int, cat: String) -> int:
		var f: float = base * dens.call(cat)
		return int(f) + (1 if r.randf() < f - int(f) else 0)
	# Ab und zu eine Felsgruppe abseits der Straße: ein großer Brocken, tief eingesunken,
	# dazu kleinere drumherum (statt der frei stehenden Felswand, die kopflastig aussah)
	if r.randf() < 0.22 * dens.call("outcrop"):
		for p in place.call(1, Shape.ROAD_HALF + 25):
			outcrops.append(p)
			if outcrops.size() > 40:
				outcrops.pop_front()
			var n := 3 + r.randi() % 4
			for j in n:
				var big := j == 0
				var q: Vector2 = p if big else p + Vector2.from_angle(r.randf() * TAU) * (2.0 + r.randf() * 3.5)
				var name: String = boulders[r.randi() % boulders.size()]
				var s := (2.0 + r.randf() * 0.9) if big else (0.7 + r.randf() * 1.0)
				var sz: Vector3 = Models.aabb(name).size
				add.call(name, q, s, sz.y * (0.38 if big else 0.28), 0.0)
				if s * sz.y > 0.5:
					collide.call(q, maxf(sz.x, sz.z) * s * 0.38, sz.y * s)
	for p in place.call(cnt.call(3 + r.randi() % 7, "boulder"), Shape.ROAD_HALF + 5):
		var name: String = boulders[r.randi() % boulders.size()]
		var s := 1.6 + r.randf() * 1.6 if r.randf() < 0.15 else 0.5 + r.randf() * 0.8
		var sz: Vector3 = Models.aabb(name).size
		add.call(name, p, s, sz.y * (0.3 if s > 1.5 else 0.2), 0.0)
		if s * sz.y > 0.5:
			collide.call(p, maxf(sz.x, sz.z) * s * 0.38, sz.y * s)
	for p in place.call(cnt.call(10 + r.randi() % 12, "bush"), Shape.ROAD_HALF + 3.5):
		add.call("searsia_lucida", p, 0.7 + r.randf() * 0.7, 0.05, 230.0)
	for p in place.call(cnt.call(2 + r.randi() % 5, "bush"), Shape.ROAD_HALF + 5):
		var s := 0.7 + r.randf() * 0.6
		add.call("searsia_burchellii", p, s, 0.05, 230.0)
		collide.call(p, 0.6 * s, 2.0)
	for p in place.call(cnt.call(14 + r.randi() % 16, "bush"), Shape.ROAD_HALF + 3):
		add.call("wild_rooibos_bush", p, 0.9 + r.randf() * 0.9, 0.05, 150.0)
	for p in place.call(cnt.call(6 + r.randi() % 10, "succ"), Shape.ROAD_HALF + 2.5):
		add.call("crystalline_iceplant", p, 1.0 + r.randf() * 1.2, 0.05, 150.0)
	# Blumenfelder (in der Buschsteppe auch mehrere)
	for fi in cnt.call(1, "flower"):
		var f := Vector2(ox + r.randf() * CHUNK, oz + r.randf() * CHUNK)
		for j in 12 + r.randi() % 14:
			var p := f + Vector2((r.randf() - 0.5) * 16, (r.randf() - 0.5) * 16)
			if Shape.dist_to_road(p.x, p.y) < Shape.ROAD_HALF + 2.5 or Shape.site_influence(p.x, p.y) > 0.02:
				continue
			add.call("flower_gazania", p, 1.0 + r.randf() * 0.8, 0.02, 150.0)
	for p in place.call(cnt.call(14 + r.randi() % 20, "succ"), Shape.ROAD_HALF + 2.5):
		add.call("cheiridopsis_succulent", p, 1.0 + r.randf() * 1.2, 0.05, 150.0)
	for p in place.call(cnt.call(5 + r.randi() % 8, "branch"), Shape.ROAD_HALF + 2.5):
		add.call("dry_branches_medium_01", p, 0.9 + r.randf() * 0.7, 0.05, 150.0)
	for p in place.call(cnt.call(25 + r.randi() % 25, "stone"), Shape.ROAD_HALF + 1.2):
		add.call("namaqualand_stones_01", p, 0.7 + r.randf() * 1.3, 0.1, 110.0)
	for p in place.call(cnt.call(1 + r.randi() % 4, "succ"), Shape.ROAD_HALF + 5):
		add.call("othonna_cerarioides", p, 1.0 + r.randf() * 0.8, 0.05, 230.0)
	var trees := ["quiver_tree_01", "quiver_tree_02", "dead_quiver_trunk"]
	var nt: int = cnt.call(0 if r.randf() < 0.35 else 1 + r.randi() % 3, "tree")
	if zw[Shape.Z_SALT] > 0.6:
		trees = ["dead_quiver_trunk"] # in der Salzpfanne nur abgestorbene Stämme
	for p in place.call(nt, Shape.ROAD_HALF + 6):
		var name: String = trees[r.randi() % trees.size()]
		var s := 0.9 + r.randf() * 0.8 if name == "quiver_tree_01" else 1.0 + r.randf() * 0.9
		add.call(name, p, s, 0.03, 0.0)
		collide.call(p, 0.3 * s, 3.0)
	for key in buckets:
		var parts: PackedStringArray = (key as String).split("|")
		var v: Array = Models.variants(parts[0])[int(parts[1])]
		var list: Array = buckets[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = v[0]
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		var view := float(parts[2])
		if view > 0.0:
			mmi.visibility_range_end = view
			mmi.visibility_range_end_margin = 20.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		if view > 0.0 and view < 200.0:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mmi)


# ---------------------------------------------------------------------------
# Straße, Strommasten, Kilometerschilder
# ---------------------------------------------------------------------------
func _build_road(row: int) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z0 := row * CHUNK
	var steps := int(CHUNK / 2.0)
	for j in steps + 1:
		var z := z0 + j * 2.0
		var rx := Shape.road_x(z)
		var ry := Shape.road_y(z) + 0.05
		for side in [0, 1]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(side, z))
			st.add_vertex(Vector3(rx + (side * 2 - 1) * Shape.ROAD_HALF, ry, z))
	for j in steps:
		var a := j * 2
		st.add_index(a)
		st.add_index(a + 1)
		st.add_index(a + 2)
		st.add_index(a + 1)
		st.add_index(a + 3)
		st.add_index(a + 2)
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = road_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	# Strommasten mit Leitungen auf der rechten Seite
	var body := StaticBody3D.new()
	root.add_child(body)
	var lines := PackedVector3Array()
	var z := ceilf(z0 / POLE_STEP) * POLE_STEP
	while z < z0 + CHUNK:
		var p := _pole_pos(z)
		var pm := MeshInstance3D.new()
		pm.mesh = pole_mesh
		pm.material_override = pole_mat
		pm.position = p
		root.add_child(pm)
		var cs := CollisionShape3D.new()
		var c := CylinderShape3D.new()
		c.radius = 0.3
		c.height = 8.0
		cs.shape = c
		cs.position = p + Vector3(0, 4, 0)
		body.add_child(cs)
		var q := _pole_pos(z + POLE_STEP)
		for off in [-0.95, 0.0, 0.95]:
			for s in 10:
				for t in [s / 10.0, (s + 1) / 10.0]:
					lines.append(Vector3(p.x + (q.x - p.x) * t + off, p.y + (q.y - p.y) * t + 7.62 - sin(t * PI) * 0.9, p.z + (q.z - p.z) * t))
		z += POLE_STEP
	if lines.size() > 0:
		var am := ArrayMesh.new()
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = lines
		am.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arr)
		var wm := MeshInstance3D.new()
		wm.mesh = am
		wm.material_override = wire_mat
		wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(wm)
	# Kilometerschild an jedem vollen Kilometer (Fahrtrichtung ist -z)
	var km := ceili(-(z0 + CHUNK) / 1000.0)
	var kz := -km * 1000.0
	if km > 0 and kz >= z0 and kz < z0 + CHUNK:
		var x := Shape.road_x(kz) + Shape.ROAD_HALF + 1.6
		var ks := _km_sign("%d km" % km)
		ks.position = Vector3(x, Shape.ground_height(x, kz), kz)
		ks.rotation.y = atan(Shape.road_slope(kz))
		root.add_child(ks)
	return root


func _pole_pos(z: float) -> Vector3:
	var x := Shape.road_x(z) + POLE_OFFSET
	return Vector3(x, Shape.ground_height(x, z), z)


func _km_sign(text: String) -> Node3D:
	var g := Node3D.new()
	var post := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.06
	c.bottom_radius = 0.06
	c.height = 2.2
	post.mesh = c
	post.position.y = 1.1
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.55, 0.55, 0.55)
	grey.metallic = 0.5
	post.material_override = grey
	g.add_child(post)
	var face := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(1.4, 0.7, 0.04)
	face.mesh = b
	face.position.y = 2.4
	var green := StandardMaterial3D.new()
	green.albedo_color = Color("#1f6b3a")
	face.material_override = green
	g.add_child(face)
	for zside in [1.0, -1.0]:
		var l := Label3D.new()
		l.text = text
		l.font_size = 64
		l.pixel_size = 0.006
		l.modulate = Color("#f1efe6")
		l.shaded = true
		l.double_sided = false
		l.position = Vector3(0, 2.4, 0.025 * zside)
		l.rotation.y = 0.0 if zside > 0 else PI
		g.add_child(l)
	return g
