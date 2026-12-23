class_name Models
# Laden der 3D-Modelle (Kenney und Poly Haven, CC0; Autos von Mint, CC0) und Einpassen auf eine Größe.

static var _scenes := {}
static var _aabbs := {}
static var _variants := {}


static func path_of(name: String) -> String:
	var p := "res://kenney/%s.glb" % name
	if ResourceLoader.exists(p):
		return p
	p = "res://models/%s.glb" % name
	if ResourceLoader.exists(p):
		return p
	p = "res://models/%s/%s.gltf" % [name, name] # Poly-Haven-Pakete im eigenen Ordner
	if ResourceLoader.exists(p):
		return p
	return ""


static func has(name: String) -> bool:
	if _scenes.has(name):
		return true
	return path_of(name) != ""


static func scene(name: String) -> PackedScene:
	if not _scenes.has(name):
		var p := path_of(name)
		if p == "":
			return null
		_scenes[name] = load(p)
		if name.begins_with("nat_"):
			Natur.dress(name, _scenes[name])
	return _scenes[name]


static func aabb(name: String) -> AABB:
	if not _aabbs.has(name):
		var ps := scene(name)
		var n: Node3D = ps.instantiate()
		_aabbs[name] = node_aabb(n, Transform3D.IDENTITY)
		n.free()
	return _aabbs[name]


static func node_aabb(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		out = t * (n as MeshInstance3D).mesh.get_aabb()
		first = false
	for ch in n.get_children():
		var b := node_aabb(ch, t)
		if b.size == Vector3.ZERO:
			continue
		out = b if first else out.merge(b)
		first = false
	return out


# Modell unverändert (Ursprung wie in der Datei)
static func raw(name: String) -> Node3D:
	var ps := scene(name)
	if ps == null:
		return null
	return ps.instantiate()


# Modell auf eine Größe gebracht: Mitte unten im Ursprung.
# opts: height | length (z) | width (x) | size (größte Kante) | scale, dazu rotX/rotY/rotZ vorab
static func fitted(name: String, opts: Dictionary = {}) -> Node3D:
	var ps := scene(name)
	if ps == null:
		return null
	var inner: Node3D = ps.instantiate()
	var rot := Basis.from_euler(Vector3(opts.get("rotX", 0.0), opts.get("rotY", 0.0), opts.get("rotZ", 0.0)))
	var box: AABB = Transform3D(rot, Vector3.ZERO) * aabb(name)
	var s := 1.0
	if opts.has("height"):
		s = opts.height / maxf(box.size.y, 0.001)
	elif opts.has("length"):
		s = opts.length / maxf(box.size.z, 0.001)
	elif opts.has("width"):
		s = opts.width / maxf(box.size.x, 0.001)
	elif opts.has("size"):
		s = opts.size / maxf(maxf(box.size.x, box.size.y), maxf(box.size.z, 0.001))
	elif opts.has("scale"):
		s = opts.scale
	var c := box.get_center()
	inner.transform = Transform3D(rot.scaled(Vector3.ONE * s), Vector3(-c.x * s, -box.position.y * s, -c.z * s))
	var root := Node3D.new()
	root.add_child(inner)
	root.set_meta("size", box.size * s)
	return root


# Einzelne Varianten eines Scan-Pakets (z. B. fünf verschiedene Büsche): [Mesh, Verschiebung zur Mitte unten, Größe]
static func variants(name: String) -> Array:
	if _variants.has(name):
		return _variants[name]
	var out := []
	var n: Node3D = scene(name).instantiate()
	_collect(n, out)
	n.free()
	# vereinfachte Fassung (weniger Dreiecke), falls vorhanden
	for i in out.size():
		var lp := "res://models/lod/%s_%d.res" % [name, i]
		if ResourceLoader.exists(lp):
			out[i][0] = load(lp)
	_variants[name] = out
	return out


static var _tinted := {}


# Kopie eines Meshes mit abgedunkelten/umgefärbten Materialien (z. B. schwarzes Lavagestein)
static func tinted_mesh(m: Mesh, color: Color) -> Mesh:
	var key := "%d|%s" % [m.get_instance_id(), color.to_html()]
	if _tinted.has(key):
		return _tinted[key]
	var c := m.duplicate() as Mesh
	for i in c.get_surface_count():
		var mat := c.surface_get_material(i) as BaseMaterial3D
		if mat:
			var d := mat.duplicate() as BaseMaterial3D
			d.albedo_color = d.albedo_color * color
			c.surface_set_material(i, d)
	_tinted[key] = c
	return c


static func _collect(n: Node, out: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var m := (n as MeshInstance3D).mesh
		var b := m.get_aabb()
		var c := b.get_center()
		out.append([m, Vector3(-c.x, -b.position.y, -c.z), b.size])
	for ch in n.get_children():
		_collect(ch, out)


# Alle Modellteile tönen (für Fässer)
static func tint(n: Node, color: Color, amount: float) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if m == null:
				continue
			var d := m.duplicate() as BaseMaterial3D
			d.albedo_color = d.albedo_color.lerp(color, amount)
			mi.set_surface_override_material(i, d)
	for ch in n.get_children():
		tint(ch, color, amount)


static func set_shadows(n: Node, on: bool) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch in n.get_children():
		set_shadows(ch, on)
