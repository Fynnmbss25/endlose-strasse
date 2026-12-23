class_name Look
# Aussehen einer Figur: ein Wörterbuch aus Nummern (gespeichert und an Mitspieler geschickt)
# und der Bau der Figur daraus. Grundmodell: Kenney "Mini Characters" (CC0), umgefärbt und
# mit Frisuren, Hüten, Bärten und Rucksack ergänzt.

const SKIN := [Color("#f3cdb0"), Color("#e3ac86"), Color("#c98a62"), Color("#a45d41"), Color("#7a4630"), Color("#543024")]
const HAIR := [Color("#2b2a2f"), Color("#5a3a26"), Color("#8f5a30"), Color("#d9ac55"), Color("#b34a22"), Color("#b9b9bd"), Color("#f0f0f0"), Color("#d0508c"), Color("#3f7fd0")]
const CLOTH := [Color("#40a97b"), Color("#c8402f"), Color("#e8873a"), Color("#f2c14e"), Color("#3f73c4"), Color("#7ec3e6"), Color("#7b4fa8"), Color("#e07fa6"), Color("#6b7a45"), Color("#8a6242"), Color("#efe9dc"), Color("#8b8f96"), Color("#2e3036")]
const CLOTH_NAMES := ["Grün", "Rot", "Orange", "Gelb", "Blau", "Hellblau", "Lila", "Rosa", "Oliv", "Braun", "Weiß", "Grau", "Schwarz"]

# Reihenfolge im Editor: Schlüssel, Titel, Auswahl (Texte) oder Farben
const PARTS := [
	["skin", "Hautfarbe", SKIN, ["Sehr hell", "Hell", "Gebräunt", "Braun", "Dunkel", "Sehr dunkel"]],
	["hair", "Frisur", [], ["Kurz", "Lang", "Pferdeschwanz", "Dutt", "Locken", "Glatze"]],
	["hairc", "Haarfarbe", HAIR, ["Schwarz", "Braun", "Hellbraun", "Blond", "Rot", "Grau", "Weiß", "Pink", "Blau"]],
	["beard", "Bart", [], ["Keiner", "Schnauzer", "Vollbart"]],
	["glasses", "Brille", [], ["Keine", "Brille", "Sonnenbrille"]],
	["hat", "Kopfbedeckung", [], ["Keine", "Kappe", "Cowboyhut", "Mütze"]],
	["hatc", "Hutfarbe", CLOTH, CLOTH_NAMES],
	["shirt", "Oberteil", CLOTH, CLOTH_NAMES],
	["pants", "Hose", CLOTH, CLOTH_NAMES],
	["long", "Hosenlänge", [], ["Kurz", "Lang"]],
	["shoes", "Schuhe", CLOTH, CLOTH_NAMES],
	["pack", "Rucksack", [], ["Keiner", "Klein", "Groß"]],
	["size", "Größe", [], ["Klein", "Normal", "Groß"]],
	["build", "Statur", [], ["Schmal", "Normal", "Kräftig"]],
]
const DEFAULT := {"skin": 3, "hair": 0, "hairc": 0, "beard": 0, "glasses": 1, "hat": 0, "hatc": 1, "shirt": 0, "pants": 4, "long": 0, "shoes": 3, "pack": 0, "size": 1, "build": 1}
const PRESETS := [
	["Tourist", DEFAULT],
	["Cowboy", {"skin": 2, "hair": 0, "hairc": 1, "beard": 1, "glasses": 0, "hat": 2, "hatc": 9, "shirt": 1, "pants": 4, "long": 1, "shoes": 9, "pack": 0, "size": 2, "build": 1}],
	["Wanderin", {"skin": 1, "hair": 2, "hairc": 4, "beard": 0, "glasses": 0, "hat": 0, "hatc": 3, "shirt": 2, "pants": 8, "long": 1, "shoes": 9, "pack": 2, "size": 1, "build": 0}],
	["Mechaniker", {"skin": 1, "hair": 0, "hairc": 0, "beard": 2, "glasses": 0, "hat": 1, "hatc": 1, "shirt": 4, "pants": 4, "long": 1, "shoes": 12, "pack": 0, "size": 1, "build": 2}],
	["Rockstar", {"skin": 0, "hair": 1, "hairc": 3, "beard": 0, "glasses": 2, "hat": 0, "hatc": 12, "shirt": 12, "pants": 12, "long": 1, "shoes": 1, "pack": 0, "size": 2, "build": 0}],
	["Oma Erna", {"skin": 0, "hair": 3, "hairc": 6, "beard": 0, "glasses": 1, "hat": 0, "hatc": 6, "shirt": 6, "pants": 11, "long": 1, "shoes": 9, "pack": 0, "size": 0, "build": 2}],
	["Surferin", {"skin": 2, "hair": 1, "hairc": 3, "beard": 0, "glasses": 2, "hat": 0, "hatc": 5, "shirt": 5, "pants": 7, "long": 0, "shoes": 10, "pack": 0, "size": 1, "build": 0}],
	["Opa Hans", {"skin": 1, "hair": 5, "hairc": 6, "beard": 2, "glasses": 1, "hat": 3, "hatc": 1, "shirt": 9, "pants": 11, "long": 1, "shoes": 9, "pack": 1, "size": 0, "build": 1}],
	["DJ", {"skin": 4, "hair": 4, "hairc": 0, "beard": 0, "glasses": 2, "hat": 0, "hatc": 3, "shirt": 3, "pants": 6, "long": 1, "shoes": 10, "pack": 1, "size": 1, "build": 1}],
]


# Nur gültige Werte übernehmen (Spielstand, Mitspieler)
static func clean(d) -> Dictionary:
	var out := DEFAULT.duplicate()
	if typeof(d) == TYPE_DICTIONARY:
		for p in PARTS:
			var v = d.get(p[0])
			if typeof(v) in [TYPE_INT, TYPE_FLOAT] and v >= 0 and v < p[3].size():
				out[p[0]] = int(v)
	return out


static func random() -> Dictionary:
	var out := {}
	for p in PARTS:
		out[p[0]] = randi() % p[3].size()
	if randf() < 0.6:
		out.beard = 0
	if randf() < 0.5:
		out.hat = 0
	return out


# Fertige Figur, 1,75 m groß (bei normaler Größe), schaut nach -z
static func figure(d: Dictionary) -> Node3D:
	var n := Models.raw("character-male-a")
	var k: float = 1.75 / Models.aabb("character-male-a").size.y * [0.9, 1.0, 1.08][d.size]
	var w: float = [0.86, 1.0, 1.18][d.build]
	n.scale = Vector3(k * w, k, k * w)
	n.rotation.y = PI
	var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		mi.mesh = _recolor(mi.mesh, d, String(mi.name).begins_with("head"))
	_dress(sk, d)
	for a in n.find_children("*", "AnimationPlayer", true, false):
		for an in ["idle", "walk", "sprint", "fall"]:
			if a.has_animation(an):
				a.get_animation(an).loop_mode = Animation.LOOP_LINEAR
	return n


static func anim_of(n: Node) -> AnimationPlayer:
	var l := n.find_children("*", "AnimationPlayer", true, false)
	return l[0] if l.size() > 0 else null


# Laufen, Stehen usw. noch einmal mit nach vorn gestreckten Armen (Waffe in der Hand, Zombies): "walk_g" …
static func armed_anims(ap: AnimationPlayer) -> void:
	if ap == null or ap.has_animation("walk_g") or not ap.has_animation("holding-both"):
		return
	var lib := ap.get_animation_library("")
	var arms := ap.get_animation("holding-both")
	for an in ["idle", "walk", "sprint", "jump", "fall"]:
		if not ap.has_animation(an):
			continue
		var a: Animation = ap.get_animation(an).duplicate(true)
		for i in range(a.get_track_count() - 1, -1, -1):
			if String(a.track_get_path(i)).contains("arm-"):
				a.remove_track(i)
		for i in arms.get_track_count():
			if String(arms.track_get_path(i)).contains("arm-"):
				arms.copy_track(i, a)
		lib.add_animation(an + "_g", a)


static var _mat: StandardMaterial3D
static var _img: Image


# Das Modell holt seine Farben aus einer kleinen Farbtafel: jedes Feld steht für ein Körperteil.
# Hier wird daraus eine Farbe je Eckpunkt, die feine Abstufung der Tafel bleibt erhalten.
static func _recolor(m: Mesh, d: Dictionary, head: bool) -> ArrayMesh:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 0.85
		var src := m.surface_get_material(0) as BaseMaterial3D
		_img = src.albedo_texture.get_image()
		if _img.is_compressed():
			_img.decompress()
	var a := m.surface_get_arrays(0)
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var cols := PackedColorArray()
	cols.resize(uv.size())
	var skin: Color = d.get("skinc", SKIN[d.skin]) # Zombies haben eine eigene Hautfarbe
	var dirt: float = d.get("dirt", 0.0)
	var hair: Color = HAIR[d.hairc]
	for i in uv.size():
		var u := uv[i]
		var px := _img.get_pixel(clampi(int(u.x * _img.get_width()), 0, _img.get_width() - 1), clampi(int(u.y * _img.get_height()), 0, _img.get_height() - 1))
		var c := px
		var ref := 0.0 # Helligkeit, die dem reinen Farbton entspricht
		if u.x < 0.16 and u.y < 0.5:
			c = CLOTH[d.pants]
			ref = 0.82
		elif u.x < 0.12 and u.y < 0.75: # Saum des Oberteils
			c = CLOTH[d.shirt].darkened(0.28)
			ref = 0.85
		elif u.x < 0.12:
			c = CLOTH[d.shoes]
			ref = 0.9
		elif u.x < 0.28:
			c = skin
			ref = 0.64
			if not head and vs[i].y < 0.13 and d.long == 1:
				c = CLOTH[d.pants]
		elif u.x < 0.4: # Brillengestell
			c = skin if d.glasses == 0 else Color("#26262b")
		elif u.x < 0.5:
			var mouth := vs[i].z > 0.15 and vs[i].y < 0.45
			c = Color("#5a2a24") if mouth else (skin if d.hair == 5 else hair)
			ref = 0.0 if mouth else 0.27
		elif u.x < 0.7:
			c = CLOTH[d.shirt]
			ref = 0.66
		elif head: # Gläser
			c = [skin, Color("#eef2f6"), Color("#17181c")][d.glasses]
		if ref > 0.0:
			var f := clampf(px.v / ref, 0.8, 1.18)
			c = Color(minf(1.0, c.r * f), minf(1.0, c.g * f), minf(1.0, c.b * f))
		if dirt > 0.0:
			c = c.lerp(Color("#3a3324"), dirt * (0.6 + 0.8 * fmod(absf(sin(vs[i].x * 91.0 + vs[i].y * 47.0) * 43.7), 1.0)))
		cols[i] = c
	a[Mesh.ARRAY_COLOR] = cols
	var out := ArrayMesh.new()
	var flags := 0
	if a[Mesh.ARRAY_BONES] != null and a[Mesh.ARRAY_BONES].size() == vs.size() * 8:
		flags = Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
	out.surface_set_material(0, _mat)
	return out


# Teile anbauen; Maße im Modell (Kopf: y 0,34 bis 0,67, Gesicht bei z = +0,16)
static func _dress(sk: Skeleton3D, d: Dictionary) -> void:
	var on := {}
	var add := func(bone: String, mesh: PrimitiveMesh, pos: Vector3, c: Color, rot := Vector3.ZERO) -> void:
		if not on.has(bone):
			var at := BoneAttachment3D.new()
			at.name = "An_" + bone # fester Name, sonst geht das Teil beim Kopieren der Figur verloren
			at.bone_name = bone
			sk.add_child(at)
			on[bone] = at
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = c
		mat.roughness = 0.85
		mi.material_override = mat
		mi.transform = sk.get_bone_global_rest(sk.find_bone(bone)).affine_inverse() * Transform3D(Basis.from_euler(rot), pos)
		mi.name = "Teil%d" % on[bone].get_child_count()
		on[bone].add_child(mi)
	var hc: Color = HAIR[d.hairc]
	var ha: Color = CLOTH[d.hatc]
	match d.hair:
		1:
			add.call("head", _box(0.4, 0.36, 0.09), Vector3(0, 0.46, -0.165), hc)
			for s in [-1, 1]:
				add.call("head", _box(0.06, 0.3, 0.16), Vector3(s * 0.2, 0.45, -0.1), hc)
		2:
			add.call("head", _box(0.09, 0.07, 0.08), Vector3(0, 0.6, -0.2), CLOTH[d.shirt])
			add.call("head", _box(0.12, 0.28, 0.1), Vector3(0, 0.47, -0.245), hc, Vector3(0.22, 0, 0))
		3:
			add.call("head", _ball(0.095), Vector3(0, 0.7, -0.09), hc)
		4:
			for p in [[0, .7, 0, .14], [-.13, .67, .04, .12], [.13, .67, .04, .12], [-.12, .66, -.1, .13], [.12, .66, -.1, .13], [0, .64, -.17, .13], [-.19, .57, -.06, .1], [.19, .57, -.06, .1], [-.12, .52, -.17, .11], [.12, .52, -.17, .11], [0, .67, .11, .1]]:
				add.call("head", _ball(p[3]), Vector3(p[0], p[1], p[2]), hc)
	var bc: Color = hc if d.hair != 5 or d.hairc != 0 else HAIR[0]
	if d.beard > 0:
		add.call("head", _box(0.15, 0.03, 0.03), Vector3(0, 0.452, 0.166), bc)
	if d.beard == 2:
		add.call("head", _box(0.3, 0.06, 0.06), Vector3(0, 0.372, 0.14), bc)
		for s in [-1, 1]:
			add.call("head", _box(0.06, 0.1, 0.1), Vector3(s * 0.155, 0.41, 0.115), bc)
	if d.has("eye"): # Zombie: leuchtende Augen in dunklen Höhlen, offener Mund, Stirnfalte
		for s in [-1, 1]:
			add.call("head", _box(0.105, 0.085, 0.02), Vector3(s * 0.085, 0.487, 0.176), Color("#14100e"))
			add.call("head", _box(0.05, 0.04, 0.02), Vector3(s * 0.08, 0.48, 0.184), d.eye)
			(on["head"].get_child(-1).material_override as StandardMaterial3D).emission_enabled = true
			on["head"].get_child(-1).material_override.emission = d.eye
			on["head"].get_child(-1).material_override.emission_energy_multiplier = 1.6
			add.call("head", _box(0.12, 0.028, 0.03), Vector3(s * 0.08, 0.543, 0.178), Color("#2a2a1c"), Vector3(0, 0, s * 0.35))
		add.call("head", _box(0.15, 0.06, 0.02), Vector3(0, 0.402, 0.17), Color("#1c0a08"))
		for i in 4:
			add.call("head", _box(0.018, 0.02, 0.02), Vector3(-0.052 + i * 0.035, 0.425 if i % 2 == 0 else 0.382, 0.174), Color("#cfc49a"))
	elif d.glasses == 0:
		for s in [-1, 1]:
			add.call("head", _box(0.035, 0.05, 0.012), Vector3(s * 0.085, 0.487, 0.166), Color("#1c1a1c"))
	match d.hat:
		1:
			add.call("head", _cyl(0.19, 0.235, 0.12, 10), Vector3(0, 0.68, 0), ha)
			add.call("head", _box(0.3, 0.022, 0.18), Vector3(0, 0.632, 0.25), ha.darkened(0.25), Vector3(0.12, 0, 0))
		2:
			add.call("head", _cyl(0.38, 0.36, 0.022, 14), Vector3(0, 0.63, 0), ha)
			add.call("head", _cyl(0.16, 0.225, 0.19, 10), Vector3(0, 0.73, 0), ha)
			add.call("head", _cyl(0.232, 0.236, 0.035, 10), Vector3(0, 0.658, 0), ha.darkened(0.5))
		3:
			add.call("head", _cyl(0.13, 0.225, 0.15, 10), Vector3(0, 0.71, 0), ha)
			add.call("head", _cyl(0.24, 0.24, 0.06, 10), Vector3(0, 0.635, 0), ha.lightened(0.25))
			add.call("head", _ball(0.055), Vector3(0, 0.81, 0), Color("#efe9dc"))
	if d.pack > 0:
		var big: bool = d.pack == 2
		var pc: Color = Color("#7a5a34") if d.shirt != 9 else Color("#4d5a3a")
		add.call("torso", _box(0.24 if big else 0.18, 0.24 if big else 0.16, 0.13 if big else 0.09), Vector3(0, 0.29 if big else 0.27, -0.2 if big else -0.18), pc)
		if big: # Schlafmatte
			add.call("torso", _cyl(0.05, 0.05, 0.3, 10), Vector3(0, 0.15, -0.2), Color("#4f7f8f"), Vector3(0, 0, PI / 2))
		for s in [-1, 1]:
			add.call("torso", _box(0.03, 0.16, 0.015), Vector3(s * 0.085, 0.275, 0.088), pc.darkened(0.3))


static func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


static func _ball(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 10
	s.rings = 5
	return s


static func _cyl(rt: float, rb: float, h: float, seg: int) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c
