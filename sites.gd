class_name Sites
# Alle Arten von Orten am Straßenrand. Jeder Ort wird aus seinem Seed gewürfelt:
# Größe, Zustand, Einrichtung und Beute sind bei jedem Ort anders.

const FLOOR := 0.06 # Oberkante der Holzböden
const ROOF_GREY := 0x8d8780
const HOUSE_COLORS := [["wallWhite", 0xece4d4], ["wallBlue", 0x9cb8cc], ["wallYellow", 0xe4cc8e], ["wallWood", 0xc0946a], ["wallGreen", 0xa9bf98], ["wallWhite", 0xd9b48e]]
const REAL_WRECKS := [["wreck_sedan", 4.6], ["wreck_suv", 4.6], ["wreck_pickup", 5.2], ["wreck_van", 4.9]]
const PIECES := {
	"w": ["wall", 2.0, 0.0, ""],
	"win": ["wall-window-square", 2.0, 0.45, "win"],
	"wwin": ["wall-window-wide-square", 4.0, 1.45, "win"],
	"door": ["wall-doorway-square", 2.0, 0.45, "door"],
	"wdoor": ["wall-doorway-wide-square", 4.0, 1.45, "door"],
}
const BILLBOARDS := [
	["MOTEL PARADIES", "NUR NOCH 9000 KM"], ["TANK VOLL?", "BIST DU SICHER?"], ["WASSER IST LEBEN", "TRINK MEHR"],
	["DREH NICHT UM", "ES LOHNT SICH"], ["HIER KÖNNTE", "IHRE WERBUNG STEHEN"], ["LETZTE AUSFAHRT", "KEINE"],
	["SCHLAF IST", "KEINE SCHWÄCHE"], ["BOHNEN IN DOSEN", "SEIT 1952"], ["DIE STRASSE", "ENDET NIE"],
]


static func build(d: Dictionary) -> Dictionary:
	var k := Kit.new(d)
	var r := RandomNumberGenerator.new()
	r.seed = d.seed
	match d.type:
		"gas": _gas(k, r)
		"house": _house(k, r)
		"farm": _farm(k, r)
		"wreck": _wreck(k, r)
		"rest": _rest(k, r)
		"tower": _tower(k, r)
		"billboard": _billboard(k, r)
		"diner": _diner(k, r)
		"motel": _motel(k, r)
		"garage": _garage(k, r)
		"trailer": _trailer_site(k, r)
		"ruin": _ruin(k, r)
		"church": _church(k, r)
		"store": _store(k, r)
		"shack": _shack(k, r)
		"radio": _radio(k, r)
		"camp": _camp(k, r)
		"junkyard": _junkyard(k, r)
		"mine": _mine(k, r)
		"silos": _silos(k, r)
		"pumpjack": _pumpjack(k, r)
		"drivein": _drivein(k, r)
		"saloon": _saloon(k, r)
		"busstop": _busstop(k, r)
		"dealer": _dealer(k, r)
		"cabin": _cabin(k, r)
		"sawmill": _sawmill(k, r)
		"ranger": _ranger(k, r)
		"lodge": _lodge(k, r)
		"lookout": _lookout(k, r)
		"geo": _geo(k, r)
		"observatory": _observatory(k, r)
		"springs": _springs(k, r)
		"station": _station(k, r)
		"iglu": _iglu(k, r)
		"skihuette": _skihuette(k, r)
		"eisfischer": _eisfischer(k, r)
		"stelzen": _stelzen(k, r)
		"bootsverleih": _bootsverleih(k, r)
		"tempel": _tempel(k, r)
		"anleger": _anleger(k, r)
		"leuchtturm": _leuchtturm(k, r)
		"strandbar": _strandbar(k, r)
		"pier": _pier(k, r)
		"schiffswrack": _schiffswrack(k, r)
		"strandhaus": _strandhaus(k, r)
	return k.finish()


static func _pick(arr: Array, r: RandomNumberGenerator):
	return arr[r.randi() % arr.size()]


# ---------------------------------------------------------------------------
# Wände und Dächer aus dem Baukasten (Kenney Building Kit, CC0): Wandteile je 2 m, 2,4 m hoch
# ---------------------------------------------------------------------------
# Eine Wand aus Teilen, layout z. B. ["w", "win", "door", "w"]
static func mod_wall(k: Kit, axis: String, fixed: float, a: float, layout: Array, H: float, style: Dictionary) -> float:
	var sy := H / 2.4
	var ry := 0.0 if axis == "z" else PI / 2.0
	var at := func(u: float, off: float) -> Vector2:
		return Vector2(fixed + off, u) if axis == "z" else Vector2(u, fixed + off)
	var out: float = style.get("out", 1.0)
	var openings := []
	var u := a
	for key in layout:
		var pc: Array = PIECES[key]
		var ln: float = pc[1]
		var half: float = pc[2]
		var kind: String = pc[3]
		var c := u + ln / 2.0
		if kind == "door":
			openings.append({"c": c, "w": half * 2.0, "y0": 0.0, "y1": 2.1 * sy})
		if kind == "win":
			openings.append({"c": c, "w": half * 2.0, "y0": 0.7 * sy, "y1": 1.9 * sy})
		var p: Vector2 = at.call(c, 0.0)
		k.piece(pc[0], p.x, 0.0, p.y, ry, {"sy": sy, "tint": style.get("color", 0xffffff)})
		# verlassene Häuser: Fenster mit Brettern vernagelt
		if kind == "win" and style.get("boarded", false):
			var bcs := [c - 0.72, c + 0.72] if half > 1.0 else [c]
			for bc in bcs:
				var bp: Vector2 = at.call(bc, out * 0.1)
				var br := (PI if out > 0 else 0.0) if axis == "z" else out * PI / 2.0
				k.piece("barricade-window-a" if fmod(absf(bc * 7.3), 2.0) < 1.0 else "barricade-window-b", bp.x, 0.62 * sy, bp.y, br, {"sy": sy * 1.2})
		# offene Tür nach innen gedreht
		if kind == "door" and style.get("doors", false) and half < 1.0:
			var hp: Vector2 = at.call(c - half, -out * 0.05)
			var op := (-out * PI / 2.0) if axis == "z" else (PI if out > 0 else 0.0)
			k.piece(style.get("doorModel", "door-rotate-square-a"), hp.x, 0.0, hp.y, op, {"sy": sy})
		u += ln
	k.wall(axis, fixed, a, u, H, 0.2, style.get("mat", "offwhite"), openings, style.get("glass", true), false)
	return u


static func mod_roof(k: Kit, X0: float, X1: float, Z0: float, Z1: float, y: float) -> void:
	var nx := roundi((X1 - X0) / 2.0)
	var nz := roundi((Z1 - Z0) / 2.0)
	for i in nx:
		for j in nz:
			var ex := -1 if i == 0 else (1 if i == nx - 1 else 0)
			var ez := -1 if j == 0 else (1 if j == nz - 1 else 0)
			var name := "roof-flat-center"
			var rr := 0.0
			if ex != 0 and ez != 0:
				name = "roof-flat-corner"
				rr = (0.0 if ez > 0 else PI / 2.0) if ex > 0 else (PI if ez < 0 else -PI / 2.0)
			elif ex != 0 or ez != 0:
				name = "roof-flat-side"
				rr = 0.0 if ex > 0 else (PI if ex < 0 else (PI / 2.0 if ez < 0 else -PI / 2.0))
			k.piece(name, X0 + 1 + i * 2, y, Z0 + 1 + j * 2, rr, {"tint": ROOF_GREY, "amount": 0.9})


static func mod_building(k: Kit, X0: float, X1: float, Z0: float, Z1: float, H: float, walls: Dictionary, style: Dictionary) -> void:
	var s := style.duplicate()
	s["out"] = -1.0
	mod_wall(k, "z", X0, Z0, walls.w, H, s)
	s["out"] = 1.0
	mod_wall(k, "z", X1, Z0, walls.e, H, s)
	s["out"] = -1.0
	mod_wall(k, "x", Z0, X0, walls.n, H, s)
	s["out"] = 1.0
	mod_wall(k, "x", Z1, X0, walls.s, H, s)
	# Fallrohre verdecken die Fugen an den Ecken
	for p in [Vector2(X0, Z0), Vector2(X1, Z0), Vector2(X0, Z1), Vector2(X1, Z1)]:
		k.piece("gutter-vertical", p.x + signf(p.x - (X0 + X1) / 2.0) * 0.06, 0.0, p.y + signf(p.y - (Z0 + Z1) / 2.0) * 0.06, 0.0, {"sy": H / 2.0, "tint": 0x9a968e, "amount": 0.9})
	if style.get("flatRoof", false):
		mod_roof(k, X0, X1, Z0, Z1, H)


# ---------------------------------------------------------------------------
# Möbel und Kleinkram
# ---------------------------------------------------------------------------
static func table(k: Kit, x: float, z: float, w: float = 1.4, d: float = 0.9, picnic: bool = false) -> void:
	if not picnic and k.model("table", {"height": 0.72}, x, FLOOR, z):
		return
	k.box(w, 0.06, d, "wood", x, 0.72, z)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			k.box(0.07, 0.72, 0.07, "darkWood", x + sx * (w / 2 - 0.07), 0, z + sz * (d / 2 - 0.07))
	k.collider(x, z, w / 2, d / 2, 0.0, 0.78)


static func chair(k: Kit, x: float, z: float, ry: float) -> void:
	k.model("chair", {"height": 0.95}, x, FLOOR, z, ry, false)


# Regal: lang entlang z, Böden auf drei Höhen
static func shelf(k: Kit, x: float, z: float, ln: float, depth: float, decorate: bool, r: RandomNumberGenerator) -> Array:
	var levels := [0.12, 0.7, 1.28]
	k.box(depth, 1.85, 0.05, "darkMetal", x, 0, z - ln / 2)
	k.box(depth, 1.85, 0.05, "darkMetal", x, 0, z + ln / 2)
	for y in levels:
		k.box(depth, 0.04, ln, "metal", x, y, z)
	k.box(depth, 0.04, ln, "metal", x, 1.83, z)
	k.collider(x, z, depth / 2, ln / 2 + 0.03, 0.0, 1.9)
	if decorate:
		var mats := ["prodA", "prodB", "prodC", "prodD"]
		for y in levels:
			var u := -ln / 2 + 0.15
			while u < ln / 2 - 0.1:
				if r.randf() >= 0.15:
					var h := 0.12 + r.randf() * 0.25
					k.box(depth * 0.6, h, 0.14, _pick(mats, r), x, y + 0.04, u + z)
				u += 0.18 + r.randf() * 0.12
	var out := []
	for y in levels:
		out.append(y + 0.04)
	return out


static func bed(k: Kit, x: float, z: float) -> void:
	if not k.model("bedSingle", {"length": 2.1}, x, FLOOR, z, -PI / 2, true):
		k.box(2.0, 0.32, 1.4, "wood", x, 0, z)
		k.box(1.9, 0.18, 1.3, "fabric", x, 0.32, z)
		k.collider(x, z, 1.04, 0.72, 0.0, 0.5)
	k.interact(x, 0.6, z, {"kind": "bed", "label": "Bett"})


static func fridge(k: Kit, x: float, z: float, ry: float, label: String = "Kühlschrank", tbl: String = "fridge") -> void:
	if not k.model("kitchenFridge", {"height": 1.85}, x, FLOOR, z, ry):
		k.part(0.7, 1.75, 0.7, "white", 0, 0, 0, x, z, ry)
		k.collider(x, z, 0.36, 0.36, ry)
	k.container(x, 1.0, z, label, tbl, 0, 3)


static func crate(k: Kit, x: float, z: float, ry: float = 0.0, label: String = "Kiste", tbl: String = "crate") -> void:
	k.brk_begin()
	if not k.model("wooden_crate_01", {"height": 0.75}, x, 0, z, ry, true):
		k.part(0.9, 0.7, 0.7, "plank", 0, 0, 0, x, z, ry)
		k.collider(x, z, 0.46, 0.36, ry, 0.75)
	k.container(x, 0.7, z, label, tbl, 1, 3)
	k.brk_end("crate", [[x, z]], 0.45, 0.8)


static func barrel(k: Kit, x: float, z: float, mat: String = "rust") -> void:
	k.brk_begin()
	var name := "barrel_03" if mat == "brandRed" else "Barrel_01"
	var m := k.model(name, {"height": 0.95}, x, 0, z, x * 1.7, false)
	if m:
		if mat == "brandRed":
			Models.tint(m, Color.hex(0xd04030ff), 0.35)
	else:
		k.cyl(0.32, 0.32, 0.95, 10, mat, x, 0, z)
	k.circle(x, z, 0.34, 1.0)
	k.brk_end("barrel", [[x, z]], 0.34, 0.95)


static func workbench(k: Kit, x: float, z: float, ry: float, label: String = "Werkbank") -> void:
	if not k.model("workbench", {"height": 0.95}, x, 0, z, ry):
		k.part(0.9, 0.9, 1.6, "wood", 0, 0, 0, x, z, ry)
		k.collider(x, z, 0.45, 0.8, ry, 1.0)
	k.container(x, 1.0, z, label, "workbench", 1, 3)


static func trash_bin(k: Kit, x: float, z: float) -> void:
	k.brk_begin()
	if not k.model("trashcan", {"height": 0.85}, x, 0, z, 0.0, false):
		k.cyl(0.28, 0.24, 0.85, 10, "darkMetal", x, 0, z)
	k.circle(x, z, 0.3, 0.9)
	k.container(x, 0.9, z, "Mülleimer", "trash", 0, 2)
	k.brk_end("bin", [[x, z]], 0.3, 0.9)


static func tap(k: Kit, x: float, y: float, z: float, works: bool, label: String = "Wasserhahn") -> void:
	k.box(0.05, 0.05, 0.2, "metal", x, y, z)
	k.box(0.08, 0.08, 0.08, "metal", x, y + 0.05, z - 0.08)
	k.interact(x, y, z, {"kind": "tap", "label": label, "works": works})


static func pump(k: Kit, x: float, y: float, z: float, open: bool) -> void:
	k.box(0.55, 1.75, 0.85, "white" if open else "offwhite", x, y, z)
	k.box(0.57, 0.35, 0.87, "brandRed" if open else "fadedRed", x, y + 1.4, z)
	for sx in [-1, 1]:
		k.box(0.02, 0.22, 0.4, "screen" if open else "screenOff", x + sx * 0.285, y + 1.0, z)
		k.box(0.08, 0.25, 0.08, "black", x + sx * 0.3, y + 0.65, z + 0.25)
	k.collider(x, z, 0.4, 0.55, 0.0, 2.0)


# Schrottteile neben einem Wrack
static func wreck_debris(k: Kit, x: float, z: float, r: RandomNumberGenerator) -> void:
	var debris := ["debris-door", "debris-bumper", "debris-tire", "debris-plate-a"]
	var real := [["old_tyre", {"rotX": PI / 2, "height": 0.2}], ["rusted_wheel_rim_01", {"rotX": PI / 2, "height": 0.18}], ["metal_jerrycan", {"height": 0.45}]]
	var cnt := r.randi() % 3 + 1
	for i in cnt:
		var a := r.randf() * TAU
		var dd := 2.8 + r.randf() * 1.5
		var px := x + cos(a) * dd
		var pz := z + sin(a) * dd
		if r.randf() < 0.6:
			var e: Array = _pick(real, r)
			k.model(e[0], e[1], px, 0, pz, r.randf() * TAU, false)
		else:
			k.model(_pick(debris, r), {"size": 0.9}, px, 0, pz, r.randf() * TAU, false)


static func wreck_car(k: Kit, x: float, z: float, ry: float, _paint: String = "") -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([k.def.seed, roundi(x * 977 + z * 7919)])
	var e: Array = _pick(REAL_WRECKS, r)
	var o := k.model(e[0], {"length": e[1]}, x, -0.04, z, ry, false)
	if o == null:
		return
	o.rotation.z = (r.randf() - 0.5) * 0.05 # leicht abgesackt
	var s: Vector3 = o.get_meta("size")
	k.collider(x, z, s.x / 2, s.z / 2, ry, 1.5)
	var back := s.z / 2 + 0.45
	k.container(x + back * sin(ry), 0.8, z + back * cos(ry), "Kofferraum (Wrack)", "wreck", 1, 3)
	wreck_debris(k, x, z, r)


static func windmill(k: Kit, x: float, z: float, height: float = 9.0) -> void:
	var tilt := 0.12
	var spread := sin(tilt) * height
	var st := k._st("darkMetal")
	for o in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var b := Basis(Vector3.RIGHT, -signf(o.y) * tilt) * Basis(Vector3.BACK, signf(o.x) * tilt)
		Kit.cyl_into(st, Transform3D(b, Vector3(x + o.x * 0.9, height / 2, z + o.y * 0.9)), 0.07, 0.1, height, 5)
	for y in [2.5, 5.0, 7.5]:
		var w: float = 2 * (0.9 + spread / 2 - spread * y / height)
		k.box(w, 0.06, 0.06, "darkMetal", x, y, z - w / 2)
		k.box(w, 0.06, 0.06, "darkMetal", x, y, z + w / 2)
		k.box(0.06, 0.06, w, "darkMetal", x - w / 2, y, z)
		k.box(0.06, 0.06, w, "darkMetal", x + w / 2, y, z)
	k.collider(x, z, 1.45, 1.45, 0.0, 3.0)
	k.box(0.4, 0.4, 0.9, "darkMetal", x, height, z)
	# Rotor dreht sich
	var rotor := Node3D.new()
	rotor.position = Vector3(x, height + 0.2, z - 0.6)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.22, 1.6, 0.03)
	for b in 12:
		var holder := Node3D.new()
		holder.rotation.z = b / 12.0 * TAU
		var blade := MeshInstance3D.new()
		blade.mesh = bm
		blade.material_override = Kit.M.metal
		blade.position.y = 1.0
		blade.rotation.y = 0.4
		holder.add_child(blade)
		rotor.add_child(holder)
	k.root.add_child(rotor)
	var tail := BoxMesh.new()
	tail.size = Vector3(0.04, 0.9, 1.6)
	k.mesh(tail, "metal", Transform3D(Basis(), Vector3(x, height + 0.3, z + 1.2)))
	k.anims.append(func(_dt: float, t: float) -> void: rotor.rotation.z = t * 1.3)


static func random_layout(cnt: int, r: RandomNumberGenerator, door: int) -> Array:
	var out := []
	for i in cnt:
		if i == door:
			out.append("door")
		elif i == 0 or i == cnt - 1:
			out.append("win" if r.randf() < 0.25 else "w")
		else:
			out.append("win" if r.randf() < 0.55 else "w")
	return out


# ---------------------------------------------------------------------------
# Tankstelle
# ---------------------------------------------------------------------------
static func _gas(k: Kit, r: RandomNumberGenerator) -> void:
	var open: bool = k.def.open
	k.box(34, 0.1, 48, "concrete", 0, -0.07, 0)
	var CX := -6.0
	for p in [Vector2(CX - 4, -6.5), Vector2(CX + 4, -6.5), Vector2(CX - 4, 6.5), Vector2(CX + 4, 6.5)]:
		k.solid(0.4, 4.6, 0.4, "white", p.x, 0, p.y)
	k.box(11, 0.5, 17, "canopy", CX, 4.6, 0)
	k.box(11.2, 0.45, 17.2, "brandRed" if open else "fadedRed", CX, 4.75, 0)
	for px in [CX - 2.5, CX + 2.5]:
		for pz in [-4.5, 0.0, 4.5]:
			k.box(1.2, 0.04, 2.2, "lamp" if open else "lampOff", px, 4.56, pz)
	for pz in [-3.5, 3.5]:
		k.solid(1.3, 0.2, 3.4, "concrete2", CX, 0, pz)
		pump(k, CX, 0.2, pz, open)
		k.interact(CX, 1.1, pz, {"kind": "pump", "label": "Zapfsäule", "open": open})
	if open:
		k.light(CX, 4.2, 0)
	# Laden
	var X0 := 4.0
	var X1 := 14.0
	var H := 3.0
	k.box(10, 0.06, 16, "tile", 9, 0, 0)
	mod_building(k, X0, X1, -8, 8, H, {
		"w": ["w", "wwin", "wdoor", "wwin", "w"], "e": ["w", "w", "w", "w", "w", "w", "w", "w"],
		"n": ["w", "w", "win", "w", "w"], "s": ["w", "w", "w", "w", "w"],
	}, {"color": 0xfaf6ee if open else 0xcbbfa8, "boarded": not open, "glass": open, "flatRoof": true})
	k.box(0.2, 0.7, 12, "brandRed" if open else "fadedRed", X0 - 0.3, H - 0.4, 0)
	k.sign_text(["SHOP" if open else "GESCHLOSSEN"], 4, 0.6, X0 - 0.42, H - 0.05, 0, -PI / 2, {"bg": "#c23a2b" if open else "#7a5a50", "fg": "#fff6e6", "border": false})
	k.box(9.8, 0.02, 15.8, "white", 9, H - 0.03, 0)
	for pz in [-4, 0, 4]:
		k.box(1.2, 0.04, 1.2, "lamp" if open else "lampOff", 9, H - 0.08, pz)
	if open:
		k.light(9, 2.6, 0)
	# Theke mit Kasse
	k.solid(1.0, 1.0, 3.2, "darkWood", 6.6, 0, -5)
	k.box(0.4, 0.25, 0.35, "darkMetal", 6.6, 1.0, -4.4)
	if open:
		k.interact(6.6, 1.1, -4.4, {"kind": "shop", "label": "Kasse (Selbstbedienung)"})
	else:
		k.container(6.6, 1.1, -4.4, "Kasse", "register", 1, 1)
	# Regale
	for pz in [-5.2, -1.4, 2.4]:
		var lv := shelf(k, 13.4, pz, 2.8, 0.55, open, r)
		if not open:
			for y in lv:
				if r.randf() < 0.55:
					k.spawn(13.4, y, pz + (r.randf() - 0.5) * 2, "shelf", 0.75)
	var lv2 := shelf(k, 9.8, 1.2, 4, 0.7, open, r)
	if not open:
		for y in lv2:
			k.spawn(9.8, y, 1.2 + (r.randf() - 0.5) * 3, "shelf", 0.6)
	# Kühlregal
	k.box(4.6, 2.0, 0.7, "darkMetal", 10.3, 0, 7.45)
	k.box(4.4, 1.7, 0.04, "glass", 10.3, 0.15, 7.08)
	if open:
		var mats := ["prodA", "prodB", "prodD"]
		for y in [0.3, 0.85, 1.4]:
			var u := 8.3
			while u < 12.3:
				k.box(0.12, 0.3, 0.12, _pick(mats, r), u, y, 7.4)
				u += 0.22
		k.interact(10.3, 1.1, 7.0, {"kind": "shop", "label": "Kühlregal"})
	else:
		k.container(10.3, 1.1, 7.0, "Kühlregal", "fridge", 0, 3)
	k.collider(10.3, 7.45, 2.3, 0.36)
	# Draußen: Automat, Wasserhahn, Mülleimer
	k.solid(0.8, 1.9, 1.0, "brandYellow" if open else "fadedRed", 3.4, 0, 2.6)
	k.box(0.04, 1.1, 0.7, "screen" if open else "screenOff", 2.99, 0.6, 2.6)
	if open:
		k.interact(3.0, 1.2, 2.6, {"kind": "shop", "label": "Getränkeautomat", "vending": true})
	else:
		k.container(3.0, 1.2, 2.6, "Automat (aufbrechen)", "vending", 0, 3)
	tap(k, 3.85, 0.9, -2.2, open or r.randf() < 0.4)
	trash_bin(k, 3.3, -1.3)
	# Preisschild
	k.brk_begin()
	k.solid(0.3, 5, 0.3, "darkMetal", -14, 0, -20)
	k.box(0.25, 1.8, 3.0, "brandRed" if open else "fadedRed", -14, 4.5, -20)
	var text := ["TANKSTELLE", "BENZIN $1.20"] if open else ["TANKSTELLE", "GESCHLOSSEN"]
	var bg := "#c23a2b" if open else "#7a5a50"
	k.sign_text(text, 2.8, 1.6, -14.13, 5.4, -20, -PI / 2, {"bg": bg, "fg": "#fff6e6"})
	k.sign_text(text, 2.8, 1.6, -13.87, 5.4, -20, PI / 2, {"bg": bg, "fg": "#fff6e6"})
	k.brk_end("pole", [[-14, -20]], 0.2, 6.2)
	if not open:
		wreck_car(k, 9, 15, 0.6 + r.randf())
		barrel(k, 15, -10)
		barrel(k, 15.6, -9.2, "rust2")
		k.spawn(-6, 0.03, 0.2, "crate", 0.6)
		for j in 4:
			var cx := -12 + r.randf() * 6
			var cz := -10 + r.randf() * 20
			k.brk_begin()
			k.model("cone", {"height": 0.6}, cx, 0.03, cz, r.randf() * 6, false)
			k.brk_end("light", [[cx, cz]], 0.2, 0.6)
		k.model("cardboardBoxClosed", {"height": 0.5}, 12.5, 0.06, -7, 0.3, false)
	else:
		barrel(k, 15, -10, "brandRed")
		crate(k, 15, -6, 0.2)
		k.model("cardboardBoxClosed", {"height": 0.5}, 7.6, 0.06, -7.3, 0.2)
		k.model("cardboardBoxClosed", {"height": 0.5}, 7.6, 0.56, -7.3, 0.5, false)
		k.model("radio", {"height": 0.3}, 6.6, 1.0, -5.9, -PI / 2, false)


# ---------------------------------------------------------------------------
# Zufallshaus: Größe, Fenster, Dach, Einrichtung und Zustand werden gewürfelt
# ---------------------------------------------------------------------------
static func _house(k: Kit, r: RandomNumberGenerator) -> void:
	var hc: Array = _pick(HOUSE_COLORS, r)
	var rm: String = _pick(["roofRed", "roofTin", "roofDark"], r)
	var nx := 4 if r.randf() < 0.5 else 5
	var nz := 4 if r.randf() < 0.5 else 5
	var X0 := -3.0
	var X1 := X0 + nx * 2
	var Z0 := -float(nz)
	var Z1 := float(nz)
	var W := X1 - X0
	var D := Z1 - Z0
	var mx := (X0 + X1) / 2
	var H := 2.5 + r.randf() * 0.5
	var cond := r.randf()
	var glass := cond < 0.45
	var boarded := not glass and cond < 0.8
	var flat := r.randf() < 0.45
	var door_at := nz / 2 - (1 if r.randf() < 0.5 else 0)
	var west := random_layout(nz, r, maxi(1, door_at))
	west[0] = "w"
	k.box(W, 0.06, D, "woodFloor", mx, 0, 0)
	mod_building(k, X0, X1, Z0, Z1, H, {
		"w": west, "e": random_layout(nz, r, -1), "n": random_layout(nx, r, -1), "s": random_layout(nx, r, -1),
	}, {"color": hc[1], "mat": hc[0], "glass": glass, "boarded": boarded, "doors": true,
		"doorModel": "door-rotate-square-a" if r.randf() < 0.5 else "door-rotate-square-c", "flatRoof": flat})
	if not flat:
		k.gable(W + 1, 1.6 + r.randf() * 0.8, D + 0.8, rm, mx, H, 0)
	k.box(W - 0.2, 0.02, D - 0.2, "offwhite", mx, H - 0.03, 0)
	var door_z := Z0 + maxi(1, door_at) * 2 + 1
	k.box(0.9, 0.12, 1.5, "concrete2", X0 - 0.55, 0, door_z)
	if flat and r.randf() < 0.6:
		k.model("solar-panel-landscape", {"width": 2.6}, X1 - 2.6, H + 0.1, Z0 + 3, PI, false)
	# Veranda mit Vordach
	if r.randf() < 0.35:
		k.box(2.2, 0.1, 3.2, "plank", X0 - 1.1, 0, door_z)
		k.box(2.4, 0.08, 3.4, "roofTin" if rm == "roofRed" else rm, X0 - 1.2, H - 0.1, door_z)
		for sz in [-1.5, 1.5]:
			k.box(0.1, H - 0.1, 0.1, "darkWood", X0 - 2.2, 0, door_z + sz)
	# Schlafen oder Lager
	if r.randf() < 0.8:
		bed(k, X1 - 1.2, Z0 + 1.2)
		if r.randf() < 0.4 and nz == 5:
			bed(k, X1 - 1.2, Z0 + 3.0)
	else:
		crate(k, X1 - 0.7, Z0 + 0.7, r.randf() * 0.4)
		crate(k, X1 - 0.7, Z0 + 1.8, r.randf() * 0.4)
		if r.randf() < 0.5:
			crate(k, X1 - 1.8, Z0 + 0.7, r.randf() * 0.4, "Kiste", "cabinet")
	# Essen
	var tx := mx - 0.4
	var tz := Z1 - 2.4
	table(k, tx, tz)
	var chairs := 1 + r.randi() % 2
	chair(k, tx - 1.35, tz, PI / 2)
	if chairs > 1:
		chair(k, tx + 1.35, tz, -PI / 2)
	k.spawn(tx - 0.2, 0.78, tz - 0.2, "cabinet", 0.6)
	k.spawn(tx + 0.3, 0.78, tz + 0.2, "fridge", 0.45)
	# Küche an der Rückwand
	var kx := X1 - 0.54
	k.model("kitchenCabinet", {"scale": 2.0}, kx, FLOOR, Z1 - 3.26, -PI / 2, false)
	k.model("kitchenSink", {"scale": 2.0}, kx, FLOOR, Z1 - 2.4, -PI / 2, false)
	k.model("kitchenCabinet", {"scale": 2.0}, kx, FLOOR, Z1 - 1.54, -PI / 2, false)
	k.collider(kx, Z1 - 2.4, 0.45, 1.3, 0.0, 1.0)
	tap(k, X1 - 0.6, 1.0, Z1 - 2.4, r.randf() < 0.6, "Spüle")
	k.spawn(X1 - 0.6, 0.96, Z1 - 1.5, "cabinet", 0.5)
	fridge(k, X1 - 0.4, Z1 - 4.6, -PI / 2)
	# Schrank in der Ecke
	k.model("bookcaseClosedDoors", {"height": 1.95}, X0 + 0.4, FLOOR, Z0 + 0.9, PI / 2)
	k.container(X0 + 0.9, 1.0, Z0 + 0.9, "Schrank", "cabinet", 0, 3)
	k.model("rugRectangle", {"width": 2.4}, mx - 0.2, FLOOR, -1.4, 0, false)
	k.spawn(mx + 0.5, 0.08, -0.9, "cabinet", 0.35)
	if r.randf() < 0.75:
		# Wohnecke: Sofa, Fernseher, Lampe
		var tvz := Z0 + 5.2 - (1.2 if nz == 4 else 0.0)
		k.model("loungeSofa", {"height": 0.9}, mx - 0.4, FLOOR, Z0 + 0.55, 0)
		k.model("sideTable", {"height": 0.6}, mx - 0.4, FLOOR, tvz, PI)
		k.model("televisionVintage", {"height": 0.55}, mx - 0.4, FLOOR + 0.6, tvz, PI, false)
		if r.randf() < 0.6:
			k.model("sideTable", {"height": 0.6}, mx + 1.35, FLOOR, Z0 + 0.5, 0)
			k.model("lampRoundTable", {"height": 0.6}, mx + 1.35, FLOOR + 0.6, Z0 + 0.5, 0, false)
		if r.randf() < 0.5:
			k.model("radio", {"height": 0.35}, tx + 0.5, 0.78, tz + 0.3, PI, false)
	if r.randf() < 0.4:
		crate(k, mx + 0.8, Z0 + 2.2 + r.randf(), r.randf() * TAU, "Karton", "trash")
	# Draußen
	var nb := r.randi() % 3
	for b in nb:
		barrel(k, X0 - 0.8 - b * 0.7, Z1 + 0.6 + (b % 2) * 0.5)
	if r.randf() < 0.7:
		var u := -9.0
		while u <= 9.0:
			if r.randf() < 0.85:
				k.box(0.1, 1.0, 0.1, "plank", 10.5, 0, u)
			u += 2.2
		k.box(0.05, 0.08, 18.5, "plank", 10.5, 0.75, 0)
		k.box(0.05, 0.08, 18.5, "plank", 10.5, 0.4, 0)
	k.box(0.1, 1.1, 0.1, "darkWood", -10.5, 0, 6)
	k.box(0.3, 0.25, 0.5, "metal", -10.5, 1.1, 6)
	if r.randf() < 0.4:
		trash_bin(k, X0 - 1.0, Z0 + 0.6)
	var yard := r.randf()
	if yard < 0.4:
		# Schuppen mit Werkbank
		k.wall("z", 7.5, -10.5, -6.5, 2.4, 0.12, "plank", [{"c": -8.5, "w": 1.4, "y0": 0.0, "y1": 2.0}], false)
		k.wall("z", 10.2, -10.5, -6.5, 2.4, 0.12, "plank")
		k.wall("x", -10.5, 7.5, 10.2, 2.4, 0.12, "plank")
		k.wall("x", -6.5, 7.5, 10.2, 2.4, 0.12, "plank")
		k.box(3.1, 0.1, 4.4, "roofTin", 8.85, 2.4, -8.5)
		workbench(k, 9.6, -8.5, -PI / 2)
	elif yard < 0.8:
		wreck_car(k, 9, -8, 1.2 + r.randf())
	else:
		k.model("detail-tank-large", {"height": 2.4}, 9, 0, -8, r.randf(), false)
		k.circle(9, -8, 1.1, 2.5)
		tap(k, 8.0, 0.6, -8, r.randf() < 0.5, "Wassertank")


static func _farm(k: Kit, r: RandomNumberGenerator) -> void:
	var X0 := 1.0
	var X1 := 13.0
	var Z0 := -6.0
	var Z1 := 6.0
	var H := 4.2
	k.box(12, 0.06, 12, "woodFloor", 7, 0, 0)
	k.wall("z", X0, Z0, Z1, H, 0.2, "barnRed", [{"c": 0.0, "w": 4.0, "y0": 0.0, "y1": 3.4}])
	k.wall("z", X1, Z0, Z1, H, 0.2, "barnRed")
	k.wall("x", Z0, X0, X1, H, 0.2, "barnRed", [{"c": 7.0, "w": 1.4, "y0": 1.4, "y1": 2.4}], false)
	k.wall("x", Z1, X0, X1, H, 0.2, "barnRed")
	k.gable(13, 3.2, 12.8, "roofTin", 7, H, 0, PI / 2)
	for p in [Vector2(10, -4), Vector2(11.4, -4), Vector2(10.7, -4), Vector2(11, 4.5)]:
		k.solid(1.2, 0.6, 0.8, "hay", p.x, 0, p.y)
	k.box(1.2, 0.6, 0.8, "hay", 10.7, 0.6, -4)
	workbench(k, 12.3, 1, -PI / 2)
	crate(k, 3, 5, 0.3)
	crate(k, 4.2, 5.1, -0.2)
	k.spawn(10.6, 0.06, 2.5, "workbench", 0.7)
	k.model("bucket", {"height": 0.4}, 9.5, 0.06, 4.8, 0, false)
	# Windrad mit Tränke
	windmill(k, -8, -9, 9)
	k.box(3, 0.6, 1, "darkMetal", -8, 0, -5.8)
	k.box(2.8, 0.05, 0.8, "water", -8, 0.5, -5.8)
	k.collider(-8, -5.8, 1.5, 0.5, 0.0, 0.7)
	tap(k, -6.4, 0.7, -5.8, true, "Wasserpumpe")
	if r.randf() < 0.6:
		barrel(k, -10, 8)
		barrel(k, -9.3, 8.6)
	wreck_car(k, -6, 8, 0.4 + r.randf())
	k.model("detail-tank-large", {"height": 2.6}, -13, 0, -2, 0.2)
	var cont: String = _pick(["shipping-container-a", "shipping-container-b", "shipping-container-c"], r)
	if k.model(cont, {"length": 6}, 7, 0, 11.5, PI / 2):
		k.container(3.7, 1.2, 11.5, "Frachtcontainer", "workbench", 1, 3)


static func _wreck(k: Kit, r: RandomNumberGenerator) -> void:
	var cnt := 2 if r.randf() < 0.4 else 1
	for j in cnt:
		var x := -2 + r.randf() * 5
		var z := (-3.0 if j == 0 else 4.0) + (r.randf() - 0.5) * 2
		wreck_car(k, x, z, r.randf() * TAU)
	for j in 2:
		k.spawn(-4 + r.randf() * 8, 0, -7 + r.randf() * 14, "wreck", 0.7)
	if r.randf() < 0.5:
		barrel(k, 5, -6)
	if cnt == 1 and r.randf() < 0.45:
		if k.model("covered_car", {"length": 4.4}, 4.5, 0, 6, r.randf() * TAU, true, -0.1):
			k.container(6.8, 0.8, 6, "Unter der Plane", "wreck", 1, 3)


static func _rest(k: Kit, r: RandomNumberGenerator) -> void:
	k.box(10, 0.08, 16, "concrete2", -2, -0.05, 0)
	for p in [Vector2(-3, -2.5), Vector2(1, -2.5), Vector2(-3, 2.5), Vector2(1, 2.5)]:
		k.solid(0.2, 2.6, 0.2, "darkWood", p.x, 0, p.y)
	k.gable(5, 1, 6.2, "roofDark", -1, 2.6, 0)
	if not k.model("wooden_picnic_table", {"height": 0.75}, -1, 0, 0, 0):
		table(k, -1, 0, 2.0, 0.9, true)
	k.spawn(-1.3, 0.78, 0, "trash", 0.6)
	trash_bin(k, 2.2, 3.5)
	if k.model("campfire-pit", {"size": 1.2}, 3.5, 0, -0.5, 0, false):
		k.circle(3.5, -0.5, 0.5, 0.4)
	if k.model("detail-parasol-a", {"height": 2.5}, 3.2, 0, 4.8, r.randf() * 6, false):
		k.circle(3.2, 4.8, 0.2)
	tap(k, 2.2, 0.9, -3.6, r.randf() < 0.5, "Trinkbrunnen")
	k.box(0.15, 1.0, 0.15, "metal", 2.2, 0, -3.6)
	k.solid(0.2, 2.6, 0.2, "darkMetal", -6, 0, -6)
	k.solid(0.2, 2.6, 0.2, "darkMetal", -6, 0, -3)
	k.box(0.1, 1.2, 3.4, "darkMetal", -6, 1.8, -4.5)
	k.sign_text(["RASTPLATZ", "BITTE SAUBER HALTEN"], 3.2, 1.1, -6.06, 2.4, -4.5, -PI / 2, {"bg": "#1f5a8a"})


static func _tower(k: Kit, r: RandomNumberGenerator) -> void:
	var tower := k.model("water-tower", {"height": 17}, 0, 0, 0, 0, false)
	if tower:
		var sc: float = tower.get_meta("size").x / 0.9
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				k.circle(sx * 0.35 * sc, sz * 0.3 * sc, 0.5, 4.0)
	crate(k, 3.5, -1, 0.4)
	if r.randf() < 0.5:
		crate(k, 3.6, 0.2, -0.3)
	tap(k, 0.4, 0.8, 0, true, "Wasserturm-Hahn")
	k.box(0.1, 0.8, 0.1, "metal", 0.4, 0, 0)
	k.spawn(2, 0, 3, "crate", 0.5)
	if r.randf() < 0.5:
		k.model("detail-tank", {"length": 3.2}, -4.5, 0, 3.5, 0.3)


static func _billboard(k: Kit, r: RandomNumberGenerator) -> void:
	var lines: Array = _pick(BILLBOARDS, r)
	k.brk_begin()
	for z in [-3, 3]:
		k.solid(0.3, 7, 0.3, "wood", 0, 0, z)
	k.box(0.2, 3.6, 8.4, "wood", 0.15, 3.4, 0)
	k.sign_text(lines, 8, 3.4, -0.06, 5.2, 0, -PI / 2, {"bg": "#e8dcc0", "fg": "#8a2f24"})
	k.brk_end("board", [[0, -3], [0, 3]], 0.25, 6.8)


# ---------------------------------------------------------------------------
# Imbiss, Motel, Werkstatt, Wohnwagen, Ruine
# ---------------------------------------------------------------------------
static func _diner(k: Kit, r: RandomNumberGenerator) -> void:
	var X0 := -4.0
	var X1 := 4.0
	var Z0 := -6.0
	var Z1 := 6.0
	var H := 3.0
	var hc: Array = _pick(HOUSE_COLORS, r)
	var glass := r.randf() < 0.5
	k.box(8, 0.06, 12, "tile", 0, 0, 0)
	mod_building(k, X0, X1, Z0, Z1, H, {
		"w": ["wwin", "door", "wwin", "w"], "e": ["w", "w", "door", "w", "w", "w"],
		"n": ["w", "win", "win", "w"], "s": ["w", "win", "win", "w"],
	}, {"color": hc[1], "mat": hc[0], "glass": glass, "boarded": not glass and r.randf() < 0.5, "doors": true, "flatRoof": true})
	k.box(7.8, 0.02, 11.8, "offwhite", 0, H - 0.03, 0)
	k.box(0.15, 1.2, 5.4, "darkMetal", X0 - 0.25, H, 0)
	k.sign_text(["DINER"], 5, 1.0, X0 - 0.34, H + 0.6, 0, -PI / 2, {"bg": "#b8452f", "fg": "#fff1d8", "border": false})
	# Theke mit Hockern
	k.solid(0.7, 1.05, 6, "darkWood", 1.6, 0, -1.5)
	k.box(0.8, 0.05, 6.1, "offwhite", 1.6, 1.05, -1.5)
	var z := -4.0
	while z <= 1.2:
		k.cyl(0.04, 0.04, 0.7, 6, "metal", 0.85, 0, z)
		k.cyl(0.2, 0.2, 0.06, 10, "fadedRed", 0.85, 0.7, z)
		z += 1.3
	k.container(1.6, 1.1, -3.9, "Kasse", "register", 0, 1)
	k.container(1.6, 1.1, 0.6, "Unter der Theke", "cabinet", 0, 3)
	fridge(k, 3.5, -4.6, -PI / 2)
	shelf(k, 3.6, 0.8, 2.4, 0.5, true, r)
	k.container(3.3, 1.0, 0.8, "Vorratsregal", "shelf", 1, 4)
	for zz in [-4.0, -0.5, 3.0]:
		table(k, -3.1, zz, 0.8, 1.2)
		chair(k, -3.1, zz - 0.85, 0)
		chair(k, -3.1, zz + 0.85, PI)
		k.spawn(-3.1, 0.78, zz, "fridge", 0.35)
	k.box(6, 0.05, 14, "asphalt", -8, -0.02, 0)
	if r.randf() < 0.6:
		wreck_car(k, -8, -3.5 if r.randf() < 0.5 else 3.5, PI / 2 + (r.randf() - 0.5) * 0.4)
	trash_bin(k, X0 - 0.8, Z1 - 0.6)
	if r.randf() < 0.5:
		barrel(k, X1 + 0.8, Z0 + 0.8)


static func _motel(k: Kit, r: RandomNumberGenerator) -> void:
	var X0 := 0.0
	var X1 := 6.0
	var rooms := 4 + r.randi() % 3
	var Z0 := -rooms * 2.0
	var Z1 := rooms * 2.0
	var H := 2.8
	var hc: Array = _pick(HOUSE_COLORS, r)
	var glass := r.randf() < 0.4
	var front := []
	for i in rooms:
		front.append_array(["door", "win"])
	var back := []
	for i in rooms * 2:
		back.append("win" if i % 2 else "w")
	k.box(6, 0.06, Z1 - Z0, "woodFloor", 3, 0, 0)
	mod_building(k, X0, X1, Z0, Z1, H, {"w": front, "e": back, "n": ["w", "w", "w"], "s": ["w", "w", "w"]},
		{"color": hc[1], "mat": hc[0], "glass": glass, "boarded": not glass and r.randf() < 0.7, "doors": true, "flatRoof": true})
	k.box(5.8, 0.02, Z1 - Z0 - 0.2, "offwhite", 3, H - 0.03, 0)
	k.box(2, 0.1, Z1 - Z0, "concrete2", -1, 0, 0)
	k.box(2.2, 0.08, Z1 - Z0 + 0.4, "roofTin", -1.1, H - 0.1, 0)
	var zz := Z0
	while zz <= Z1:
		k.box(0.1, H - 0.1, 0.1, "darkWood", -1.95, 0, zz)
		zz += 4.0
	for i in rooms:
		var z0 := Z0 + i * 4
		var zc := z0 + 2
		if i > 0:
			k.wall("x", z0, X0, X1, H, 0.12, "offwhite")
		if i == 0:
			k.solid(0.6, 1.05, 2.4, "darkWood", 2.6, 0, zc)
			k.container(2.6, 1.1, zc - 0.6, "Rezeption", "register", 0, 1)
			k.container(X1 - 0.5, 1.0, zc + 1.2, "Aktenschrank", "cabinet", 0, 3)
			continue
		bed(k, X1 - 1.2, zc - 0.7)
		k.solid(0.45, 0.55, 0.45, "darkWood", X1 - 0.35, 0, zc + 0.9)
		k.container(X1 - 0.35, 0.7, zc + 0.9, "Nachttisch", "cabinet", 0, 2)
		k.spawn(X0 + 1.4, 0.08, zc + 0.6, "cabinet", 0.25)
	k.solid(0.3, 6, 0.3, "darkMetal", -6, 0, Z0 - 1)
	k.sign_text(["MOTEL", "ZIMMER FREI" if r.randf() < 0.5 else "GESCHLOSSEN"], 3.2, 1.8, -6.17, 4.6, Z0 - 1, -PI / 2, {"bg": "#2f6b8a", "fg": "#ffe9c0"})
	k.box(5.5, 0.05, Z1 - Z0, "asphalt", -5, -0.02, 0)
	var nw := r.randi() % 3
	for j in nw:
		wreck_car(k, -5, Z0 + 3 + j * 7 + r.randf() * 2, PI / 2 + (r.randf() - 0.5) * 0.3)
	if r.randf() < 0.6:
		trash_bin(k, -1.2, Z1 - 0.5)


static func _garage(k: Kit, r: RandomNumberGenerator) -> void:
	var X0 := -2.0
	var X1 := 6.0
	var Z0 := -5.0
	var Z1 := 5.0
	var H := 3.4
	var hc: Array = _pick(HOUSE_COLORS, r)
	k.box(8, 0.06, 10, "concrete", 2, 0, 0)
	mod_building(k, X0, X1, Z0, Z1, H, {
		"w": ["w", "wdoor", "w", "w"], "e": ["w", "win", "w", "win", "w"],
		"n": ["w", "win", "w", "w"], "s": ["w", "w", "win", "w"],
	}, {"color": hc[1], "mat": hc[0], "glass": r.randf() < 0.4, "boarded": false, "doors": false, "flatRoof": true})
	k.box(7.8, 0.02, 9.8, "offwhite", 2, H - 0.03, 0)
	k.sign_text(["WERKSTATT"], 3.6, 0.5, X0 - 0.42, H - 0.2, -1, -PI / 2, {"bg": "#3d4145", "fg": "#e7b43a", "border": false})
	workbench(k, X1 - 0.5, -2.5, -PI / 2)
	k.interact(X1 - 1.0, 1.1, -2.5, {"kind": "upgrade", "label": "Werkstatt: Auto aufrüsten (20 % billiger)", "discount": 0.8})
	if r.randf() < 0.6:
		workbench(k, X1 - 0.5, 1.5, -PI / 2)
	shelf(k, X0 + 0.45, 3.6, 2.2, 0.5, false, r)
	k.container(X0 + 0.7, 1.0, 3.6, "Werkzeugregal", "workbench", 1, 3)
	var stacks := 1 + r.randi() % 3
	for s in stacks:
		var tx := 2.0 + s * 0.9
		var h := 2 + r.randi() % 3
		for j in h:
			k.cyl(0.34, 0.34, 0.24, 12, "black", tx, j * 0.24, Z0 + 0.6)
		k.circle(tx, Z0 + 0.6, 0.36, h * 0.24)
	barrel(k, X1 - 0.6, Z1 - 0.6)
	if r.randf() < 0.5:
		barrel(k, X1 - 1.3, Z1 - 0.6, "brandRed")
	crate(k, 3.5, Z1 - 0.7, r.randf() * 0.4, "Ersatzteilkiste", "workbench")
	k.spawn(1, 0.06, 1, "workbench", 0.5)
	k.box(7, 0.05, 12, "concrete2", -6, -0.02, 0)
	wreck_car(k, -6, (r.randf() - 0.5) * 5, r.randf() * TAU)


static func trailer(k: Kit, x: float, z: float, r: RandomNumberGenerator) -> void:
	var L := 6 + r.randf() * 1.5
	k.box(2.4, 2.4, L, _pick(["wallWhite", "offwhite", "wallYellow", "wallBlue"], r), x, 0.45, z)
	k.collider(x, z, 1.25, L / 2 + 0.1, 0.0, 2.9)
	k.box(2.42, 0.25, L + 0.02, _pick(["fadedRed", "paintA", "paintB", "paintC"], r), x, 1.3, z)
	k.box(2.3, 0.08, L - 0.1, "roofTin", x, 2.85, z)
	for wz in [-L / 2 + 1.2, L / 2 - 1.4]:
		k.box(0.04, 0.6, 1.1, "black", x - 1.22, 1.6, z + wz)
	k.box(0.04, 1.9, 0.8, "darkMetal", x - 1.22, 0.5, z + 0.4)
	k.box(0.6, 0.12, 0.9, "concrete2", x - 1.6, 0, z + 0.4)
	for sx in [-1, 1]:
		k.box(0.25, 0.6, 0.6, "black", x + sx * 1.15, 0, z)
	k.box(0.12, 0.12, 1.2, "darkMetal", x, 0.35, z - L / 2 - 0.6)
	k.container(x - 1.4, 1.0, z + 0.4, "Wohnwagen", "cabinet", 1, 3)
	if r.randf() < 0.6:
		k.box(2.2, 0.05, 3.6, "canopy", x - 2.3, 2.35, z - 1.2)
		for pz in [-2.9, 0.5]:
			k.box(0.06, 2.35, 0.06, "metal", x - 3.35, 0, z + pz)
		chair(k, x - 2.6, z - 1.8, -PI / 2 + (r.randf() - 0.5))
		if r.randf() < 0.5:
			chair(k, x - 2.4, z - 0.6, -PI / 2 + (r.randf() - 0.5))


static func _trailer_site(k: Kit, r: RandomNumberGenerator) -> void:
	var cnt := 1 + r.randi() % 3
	var slots := [-7.0, 0.5, 8.0]
	for j in cnt:
		trailer(k, 1 + (r.randf() - 0.5) * 2, slots[j], r)
	k.cyl(0.6, 0.7, 0.2, 10, "darkMetal", -4, 0, slots[0] + 3)
	k.circle(-4, slots[0] + 3, 0.7, 0.3)
	if r.randf() < 0.7:
		barrel(k, 4, slots[0] - 2)
	if r.randf() < 0.5:
		trash_bin(k, -3, slots[maxi(0, cnt - 1)] + 2.5)
	k.spawn(-3.5, 0, slots[0] + 1.5, "trash", 0.6)
	if r.randf() < 0.4:
		crate(k, 4, 2, r.randf())


static func _ruin(k: Kit, r: RandomNumberGenerator) -> void:
	var X0 := -3.0
	var X1 := 4.0
	var Z0 := -4.0
	var Z1 := 4.0
	var mat: String = _pick(["concrete", "concrete2", "wallYellow", "wallWood"], r)
	k.box(X1 - X0, 0.12, Z1 - Z0, "concrete2", (X0 + X1) / 2, 0, 0)
	var side := func(axis: String, fixed: float, a: float, b: float) -> void:
		var u := a
		while u < b - 0.01:
			if r.randf() >= 0.18:
				var h := 0.3 + r.randf() * r.randf() * 2.6
				k.wall(axis, fixed, u, u + 1, h, 0.25, mat)
			u += 1.0
	side.call("z", X0, Z0, Z1)
	side.call("z", X1, Z0, Z1)
	side.call("x", Z0, X0, X1)
	side.call("x", Z1, X0, X1)
	for j in 10:
		var w := 0.2 + r.randf() * 0.6
		k.box(w, 0.1 + r.randf() * 0.3, 0.2 + r.randf() * 0.6, mat if r.randf() < 0.5 else "concrete2", X0 + 0.5 + r.randf() * 6, 0.1, Z0 + 0.5 + r.randf() * 7, r.randf() * 3)
	for j in 3:
		k.part(0.18, 0.18, 3 + r.randf() * 2, "darkWood", 0, 0.2, 0, X0 + 1 + r.randf() * 5, Z0 + 1 + r.randf() * 6, r.randf() * 3, (r.randf() - 0.5) * 0.6)
	k.container(X0 + 1.5 + r.randf() * 3, 0.4, Z0 + 1.5 + r.randf() * 4, "Schutthaufen", "trash", 0, 2)
	k.spawn(X0 + 2 + r.randf() * 2, 0.12, Z0 + 2 + r.randf() * 3, "crate", 0.4)
	if r.randf() < 0.5:
		barrel(k, X1 + 1.2, Z1 - 1)


# ---------------------------------------------------------------------------
# Kirche, Gemischtwarenladen, Bretterbude, Funkmast, Zeltlager, Schrottplatz
# ---------------------------------------------------------------------------
static func _church(k: Kit, r: RandomNumberGenerator) -> void:
	var X0 := 0.0
	var X1 := 8.0
	var Z0 := -6.0
	var Z1 := 6.0
	var H := 4.5
	var wm := "wallWhite" if r.randf() < 0.6 else "wallYellow"
	k.box(8, 0.08, 12, "woodFloor", 4, 0, 0)
	var tall := func(c: float) -> Dictionary: return {"c": c, "w": 0.8, "y0": 1.6, "y1": 3.7}
	k.wall("z", X0, Z0, Z1, H, 0.3, wm, [{"c": 0.0, "w": 1.6, "y0": 0.0, "y1": 2.8}, tall.call(-3.8), tall.call(3.8)])
	k.wall("z", X1, Z0, Z1, H, 0.3, wm, [tall.call(-2.5), tall.call(2.5)])
	k.wall("x", Z0, X0, X1, H, 0.3, wm, [tall.call(2.0), tall.call(6.0)])
	k.wall("x", Z1, X0, X1, H, 0.3, wm, [tall.call(2.0), tall.call(6.0)])
	k.gable(9, 3.2, 12.8, "roofDark" if r.randf() < 0.5 else "roofTin", 4, H, 0)
	var tx := X1 + 1.4
	k.solid(2.8, 9, 2.8, wm, tx, 0, 0)
	k.cone(2.1, 4, 4, "roofDark", tx, 11, 0, PI / 4)
	k.box(0.14, 1.4, 0.14, "darkWood", tx, 13, 0)
	k.box(0.14, 0.14, 0.8, "darkWood", tx, 13.8, 0)
	k.box(0.04, 1.2, 0.9, "black", tx - 1.42, 6.5, 0)
	var x := 1.5
	while x < X1 - 2:
		if r.randf() >= 0.12:
			for z in [-3, 3]:
				k.solid(0.45, 0.45, 3.4, "wood", x, 0, z)
				k.box(0.06, 0.5, 3.4, "wood", x + 0.22, 0.45, z)
		x += 1.15
	k.solid(1, 1.0, 2.2, "darkWood", X1 - 0.9, 0, 0)
	k.container(X1 - 0.9, 1.1, 0, "Altar", "cabinet", 0, 2)
	k.container(X0 + 0.6, 1.0, -4.8, "Opferstock", "register", 0, 1)
	k.spawn(X0 + 1, 0.1, 4.6, "cabinet", 0.4)
	var graves := 4 + r.randi() % 6
	for j in graves:
		var gx := -3 + (j % 4) * 2.2
		var gz := 9 + (j / 4) * 2.0
		k.box(0.1, 0.9 + r.randf() * 0.2, 0.1, "darkWood", gx, 0, gz)
		k.box(0.1, 0.1, 0.55, "darkWood", gx, 0.65, gz)
		k.box(0.9, 0.12, 1.8, "concrete2", gx + 0.6, 0, gz)


static func _store(k: Kit, r: RandomNumberGenerator) -> void:
	var X0 := -4.0
	var X1 := 4.0
	var Z0 := -5.0
	var Z1 := 5.0
	var H := 3.0
	var hc: Array = _pick(HOUSE_COLORS, r)
	var glass := r.randf() < 0.5
	k.box(8, 0.06, 10, "woodFloor", 0, 0, 0)
	mod_building(k, X0, X1, Z0, Z1, H, {
		"w": ["wwin", "door", "w", "w"], "e": ["w", "w", "win", "w", "w"],
		"n": ["w", "win", "w", "w"], "s": ["w", "w", "win", "w"],
	}, {"color": hc[1], "mat": hc[0], "glass": glass, "boarded": not glass and r.randf() < 0.6, "doors": true, "flatRoof": true})
	k.box(7.8, 0.02, 9.8, "offwhite", 0, H - 0.03, 0)
	k.box(2.4, 0.1, 10, "plank", X0 - 1.2, 0, 0)
	k.box(2.6, 0.08, 10.2, "roofTin", X0 - 1.3, H - 0.15, 0)
	for z in [-4.8, 0.0, 4.8]:
		k.box(0.1, H - 0.15, 0.1, "darkWood", X0 - 2.4, 0, z)
	k.sign_text(["GEMISCHTWAREN"], 4.4, 0.6, X0 - 2.48, H - 0.55, 0, -PI / 2, {"bg": "#4e3a28", "fg": "#e8d6a8", "border": false})
	for x in [-0.8, 1.4]:
		shelf(k, x, -1.2, 4.4, 0.55, r.randf() < 0.7, r)
		k.container(x - 0.35, 1.0, -1.2, "Regal", "shelf", 0, 3)
	shelf(k, X1 - 0.4, 2.2, 3, 0.5, true, r)
	k.container(X1 - 0.7, 1.0, 2.2, "Wandregal", "shelf", 1, 3)
	k.solid(2.2, 1.0, 0.7, "darkWood", -1.6, 0, 3.6)
	k.container(-1.6, 1.1, 3.6, "Kasse", "register", 0, 1)
	fridge(k, X1 - 0.5, -4.2, -PI / 2, "Kühltruhe", "fridge")
	if r.randf() < 0.6:
		barrel(k, X0 - 1.4, Z1 - 0.5)
	if r.randf() < 0.5:
		trash_bin(k, X0 - 1.4, Z0 + 0.5)


static func _shack(k: Kit, r: RandomNumberGenerator) -> void:
	var H := 2.2
	k.box(4.2, 0.08, 4.2, "plank", 0, 0, 0)
	k.wall("z", -2, -2, 2, H, 0.08, "plank", [{"c": 0.6, "w": 0.9, "y0": 0.0, "y1": 1.9}], false)
	k.wall("z", 2, -2, 2, H, 0.08, "plank", [{"c": 0.0, "w": 0.6, "y0": 1.0, "y1": 1.5}], false)
	k.wall("x", -2, -2, 2, H, 0.08, "plank")
	k.wall("x", 2, -2, 2, H, 0.08, "plank")
	k.part(4.8, 0.06, 4.8, "roofTin", 0, H + 0.1, 0, 0, 0, 0, 0.12)
	k.solid(0.8, 0.35, 1.9, "fabric", 1.4, 0, -1)
	k.cyl(0.25, 0.28, 0.7, 8, "darkMetal", -1.4, 0, -1.5)
	k.circle(-1.4, -1.5, 0.3, 0.8)
	k.cyl(0.05, 0.05, 1.8, 6, "darkMetal", -1.4, 0.7, -1.5)
	crate(k, 1.4, 1.3, 0.2, "Kiste", "crate" if r.randf() < 0.5 else "cabinet")
	k.spawn(-0.5, 0.1, 0.5, "trash", 0.5)
	if r.randf() < 0.6:
		barrel(k, -2.8, 1.5)
	if r.randf() < 0.5:
		for z in [-4, 0]:
			k.box(0.08, 1.8, 0.08, "darkWood", -4, 0, z)
		k.box(0.02, 0.02, 4, "black", -4, 1.75, -2)
		chair(k, -3, 2.5, -PI / 2 + r.randf())


static func _radio(k: Kit, r: RandomNumberGenerator) -> void:
	var Hm := 20 + r.randf() * 8
	for p in [Vector2(-0.7, -0.7), Vector2(0.7, -0.7), Vector2(-0.7, 0.7), Vector2(0.7, 0.7)]:
		k.box(0.12, Hm, 0.12, "metal", p.x, 0, p.y)
	k.collider(0, 0, 0.8, 0.8, 0.0, 4.0)
	var y := 2.0
	while y < Hm:
		k.box(1.5, 0.06, 0.06, "metal", 0, y, -0.7)
		k.box(1.5, 0.06, 0.06, "metal", 0, y, 0.7)
		k.box(0.06, 0.06, 1.5, "metal", -0.7, y, 0)
		k.box(0.06, 0.06, 1.5, "metal", 0.7, y, 0)
		y += 2.5
	k.box(0.3, 0.3, 0.3, "lamp", 0, Hm, 0)
	for yy in [Hm * 0.6, Hm * 0.85]:
		k.box(0.1, 0.9, 0.5, "offwhite", 0.85, yy, 0)
	k.solid(3, 2.4, 2.6, "concrete", -4, 0, 3)
	k.box(3.2, 0.12, 2.8, "roofFlat", -4, 2.4, 3)
	k.box(0.04, 1.9, 0.9, "darkMetal", -5.52, 0, 3)
	k.container(-5.7, 1.0, 3, "Technikschrank", "workbench", 0, 2)
	var u := -6.0
	while u <= 6.0:
		k.box(0.06, 1.8, 0.06, "metal", -6.5, 0, u)
		k.box(0.06, 1.8, 0.06, "metal", 6.5, 0, u)
		u += 2.0
	k.box(0.02, 1.5, 12, "darkMetal", 6.5, 0.2, 0)
	k.box(0.02, 1.5, 4, "darkMetal", -6.5, 0.2, -4)
	if r.randf() < 0.5:
		barrel(k, -2, -3)


static func _camp(k: Kit, r: RandomNumberGenerator) -> void:
	var cnt := 2 + r.randi() % 3
	var colors := ["fabric", "fadedRed", "paintB", "wallYellow"]
	for j in cnt:
		var a := float(j) / cnt * TAU + r.randf() * 0.5
		var x := cos(a) * 4.5
		var z := sin(a) * 4.5
		k.cone(1.5, 1.9, 4, _pick(colors, r), x, 0.95, z, r.randf() * 3)
		k.circle(x, z, 1.2, 1.9)
		k.container(x * 0.75, 0.4, z * 0.75, "Rucksack" if r.randf() < 0.5 else "Schlafsack", "cabinet" if r.randf() < 0.5 else "trash", 0, 2)
	k.cyl(0.7, 0.8, 0.15, 10, "darkMetal", 0, 0, 0)
	for j in 8:
		k.box(0.25, 0.2, 0.25, "concrete2", cos(j) * 0.85, 0, sin(j) * 0.85, j)
	k.circle(0, 0, 0.9, 0.3)
	for a in [0.6, 2.4]:
		k.part(0.35, 0.35, 2.2, "darkWood", 0, 0, 0, cos(a) * 2, sin(a) * 2, a)
	k.solid(0.6, 0.4, 0.4, "wallBlue", 1.6, 0, -1.4)
	k.container(1.6, 0.5, -1.4, "Kühlbox", "fridge", 0, 3)
	k.spawn(-1.5, 0, 1.2, "trash", 0.6)
	if r.randf() < 0.5:
		wreck_car(k, -6, 6, r.randf() * TAU)


static func _junkyard(k: Kit, r: RandomNumberGenerator) -> void:
	var R := 12.0
	k.wall("z", -R, -R, R, 2.2, 0.08, "rust", [{"c": 0.0, "w": 5.0, "y0": 0.0, "y1": 2.2}], false)
	k.wall("z", R, -R, R, 2.2, 0.08, "rust2")
	k.wall("x", -R, -R, R, 2.2, 0.08, "rust")
	k.wall("x", R, -R, R, 2.2, 0.08, "rust2")
	var cnt := 3 + r.randi() % 3
	for j in cnt:
		var x := -5 + (j % 3) * 6 + (r.randf() - 0.5) * 2
		var z := (-6.0 if j < 3 else 6.0) + (r.randf() - 0.5) * 2
		wreck_car(k, x, z, r.randf() * TAU)
	for s in 3:
		var tx := 8 + (r.randf() - 0.5) * 2
		var tz := -8 + s * 1.2
		var h := 2 + r.randi() % 4
		for j in h:
			k.cyl(0.34, 0.34, 0.24, 12, "black", tx, j * 0.24, tz)
		k.circle(tx, tz, 0.36, h * 0.24)
	trailer(k, 8.5, 6, r)
	for j in 4:
		k.spawn(-8 + r.randf() * 16, 0, -9 + r.randf() * 18, "wreck", 0.6)
	if r.randf() < 0.7:
		crate(k, -9, -9, r.randf(), "Ersatzteilkiste", "workbench")


# ---------------------------------------------------------------------------
# Mine, Silos, Ölpumpe, Autokino, Saloon, Bushaltestelle
# ---------------------------------------------------------------------------
static func _mine(k: Kit, r: RandomNumberGenerator) -> void:
	var H := 9.0
	for p in [Vector2(2, -2), Vector2(2, 2), Vector2(6, -2), Vector2(6, 2)]:
		k.solid(0.3, H, 0.3, "darkWood", p.x, 0, p.y)
	var y := 2.5
	while y < H:
		k.box(4.3, 0.2, 0.2, "darkWood", 4, y, -2)
		k.box(4.3, 0.2, 0.2, "darkWood", 4, y, 2)
		k.box(0.2, 0.2, 4.3, "darkWood", 2, y, 0)
		k.box(0.2, 0.2, 4.3, "darkWood", 6, y, 0)
		y += 3.0
	var tor := TorusMesh.new()
	tor.inner_radius = 1.02
	tor.outer_radius = 1.18
	tor.rings = 20
	tor.ring_segments = 6
	var wm := k.mesh(tor, "darkMetal", Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(4, H + 0.6, 0)))
	wm.set_instance_shader_parameter("site_base", k.def.h0)
	k.box(4.4, 0.15, 4.4, "plank", 4, H, 0)
	k.box(2.4, 0.05, 2.4, "black", 4, 0.02, 0)
	for z in [-0.45, 0.45]:
		k.box(10, 0.08, 0.08, "rust2", -2, 0, z + 4)
	k.box(1.4, 0.7, 1.0, "rust", -3, 0.3, 4)
	k.collider(-3, 4, 0.7, 0.5, 0.0, 1.0)
	k.container(-3, 0.9, 4, "Lore", "wreck", 0, 2)
	k.wall("z", -6, -6, -2, 2.4, 0.1, "plank", [{"c": -4.0, "w": 1.0, "y0": 0.0, "y1": 2.0}], false)
	k.wall("z", -2.5, -6, -2, 2.4, 0.1, "plank")
	k.wall("x", -6, -6, -2.5, 2.4, 0.1, "plank")
	k.wall("x", -2, -6, -2.5, 2.4, 0.1, "plank")
	k.part(4, 0.06, 4.6, "roofTin", 0, 2.45, 0, -4.25, -4, 0, 0.1)
	k.container(-3, 1.0, -4, "Werkzeugkiste", "workbench", 1, 3)
	crate(k, 8, -4, r.randf(), "Sprengstoffkiste (leer)", "crate")
	if r.randf() < 0.6:
		crate(k, 8.2, -2.9, r.randf())
	k.sign_text(["MINE", "BETRETEN VERBOTEN"], 2.6, 1.1, -7.06, 1.6, 2, -PI / 2, {"bg": "#8a2f24", "fg": "#f1e6cf"})
	k.box(0.1, 2.2, 0.1, "darkWood", -7, 0, 1)
	k.box(0.1, 2.2, 0.1, "darkWood", -7, 0, 3)


static func _silos(k: Kit, r: RandomNumberGenerator) -> void:
	var cnt := 2 + r.randi() % 2
	for j in cnt:
		var z := (j - (cnt - 1) / 2.0) * 5
		var h := 9 + r.randf() * 3
		k.cyl(2.2, 2.2, h, 16, "roofTin" if j % 2 else "tank", 3, 0, z)
		k.cone(2.35, 1.4, 16, "roofTin", 3, h + 0.7, z)
		k.circle(3, z, 2.25, 4.0)
		var y := 0.4
		while y < h:
			k.box(0.05, 0.05, 0.5, "darkMetal", 0.75, y, z)
			y += 0.4
		k.container(0.7, 0.8, z, "Wartungsluke", "crate", 0, 2)
	k.part(0.6, 0.2, 9, "darkMetal", 0, 3.2, 0, -1.5, -cnt * 2.5 - 1, 0, -0.9)
	k.solid(3, 2.4, 3.5, "barnRed", -4, 0, 6)
	k.box(3.3, 0.1, 3.8, "roofTin", -4, 2.4, 6)
	k.container(-5.7, 1.0, 6, "Schuppen", "workbench", 0, 3)
	k.solid(2, 0.8, 3.6, "rust", -4, 0.4, -6)
	for sx in [-1, 1]:
		k.box(0.2, 0.6, 0.6, "black", -4 + sx * 1.05, 0, -6)
	k.box(1.8, 0.4, 3.2, "hay", -4, 1.2, -6)


static func _pumpjack(k: Kit, r: RandomNumberGenerator) -> void:
	k.box(8, 0.3, 4, "concrete", 2, 0, 0)
	for z in [-0.6, 0.6]:
		k.part(0.25, 4.2, 0.25, "darkMetal", 0, 0, 0, 2, z, 0, -0.15 if z > 0 else 0.15)
	k.solid(1.6, 1.4, 1.8, "darkMetal", 5.2, 0.3, 0)
	k.cyl(0.15, 0.15, 0.6, 8, "metal", -1.5, 0.3, 0)
	k.collider(2, 0, 0.5, 0.8, 0.0, 4.0)
	# Schwingbalken mit Pferdekopf
	var beam := Node3D.new()
	beam.position = Vector3(2, 4.3, 0)
	for e in [[Vector3(6.5, 0.45, 0.35), Vector3(0.2, 0, 0), "darkMetal"], [Vector3(0.6, 1.8, 0.5), Vector3(-3.1, -0.5, 0), "brandYellow"], [Vector3(0.8, 0.9, 0.6), Vector3(3.1, -0.4, 0), "darkMetal"]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = e[0]
		mi.mesh = bm
		mi.position = e[1]
		mi.material_override = Kit.M[e[2]]
		mi.set_instance_shader_parameter("site_base", k.def.h0)
		beam.add_child(mi)
	k.root.add_child(beam)
	var phase := r.randf() * 6
	k.anims.append(func(_dt: float, t: float) -> void: beam.rotation.z = sin(t * 1.4 + phase) * 0.28)
	k.cyl(1.2, 1.2, 2.6, 14, "tank", -4, 0, 4.2)
	k.cyl(1.25, 1.25, 0.1, 14, "darkMetal", -4, 2.6, 4.2)
	k.circle(-4, 4.2, 1.3, 2.7)
	k.box(5, 0.15, 0.15, "darkMetal", -2, 0.2, 2.5)
	barrel(k, -5.5, -2, "brandRed")
	if r.randf() < 0.6:
		barrel(k, -4.8, -2.6)
	k.container(5.2, 1.0, -1.3, "Wartungskasten", "workbench", 0, 2)
	k.sign_text(["ÖLFELD 7", "GEFAHR"], 2, 0.9, -6.56, 1.5, 0, -PI / 2, {"bg": "#e7b43a", "fg": "#1d1d1d"})
	k.box(0.1, 2, 0.1, "darkWood", -6.5, 0, 0.7)


static func _drivein(k: Kit, r: RandomNumberGenerator) -> void:
	k.box(0.4, 7.5, 15, "offwhite", 9, 2.5, 0)
	for z in [-6, -2, 2, 6]:
		k.solid(0.4, 10, 0.4, "darkWood", 9.4, 0, z)
	k.box(0.6, 0.3, 15.5, "darkWood", 9.1, 10, 0)
	for x in [-4, 0, 4]:
		var z := -9.0
		while z <= 9.0:
			k.box(0.08, 1.2, 0.08, "metal", x, 0, z)
			k.box(0.25, 0.3, 0.15, "darkMetal", x, 1.2, z)
			z += 4.5
	k.solid(3, 2.6, 4, "wallYellow", -8, 0, 0)
	k.box(3.3, 0.12, 4.3, "roofFlat", -8, 2.6, 0)
	k.box(0.05, 0.8, 2.4, "black", -6.47, 1.1, 0)
	k.container(-6.3, 1.1, 0, "Imbissbude", "fridge" if r.randf() < 0.5 else "shelf", 0, 3)
	k.sign_text(["AUTOKINO", "HEUTE: NICHTS"], 3.6, 1.4, -14.06, 4.2, -10, -PI / 2, {"bg": "#1d3a5a", "fg": "#ffd27a"})
	k.box(0.2, 5, 0.2, "darkMetal", -14, 0, -10)
	var cars := r.randi() % 3
	for j in cars:
		wreck_car(k, (j - 1) * 4 + 2, -4.5 + j * 4.5, -PI / 2 + (r.randf() - 0.5) * 0.2)


static func _saloon(k: Kit, r: RandomNumberGenerator) -> void:
	var X0 := -4.0
	var X1 := 4.0
	var Z0 := -5.0
	var Z1 := 5.0
	var H := 3.2
	var wm := "wallWood" if r.randf() < 0.7 else "barnRed"
	k.box(8, 0.08, 10, "woodFloor", 0, 0, 0)
	k.wall("z", X0, Z0, Z1, H, 0.15, wm, [{"c": 0.0, "w": 1.6, "y0": 0.0, "y1": 2.4}, {"c": -3.0, "w": 1.6, "y0": 0.9, "y1": 2.2}, {"c": 3.0, "w": 1.6, "y0": 0.9, "y1": 2.2}], r.randf() < 0.3)
	k.wall("z", X1, Z0, Z1, H, 0.15, wm, [{"c": 2.5, "w": 0.9, "y0": 0.0, "y1": 2.1}])
	k.wall("x", Z0, X0, X1, H, 0.15, wm, [{"c": 0.0, "w": 1.2, "y0": 1.0, "y1": 2.0}])
	k.wall("x", Z1, X0, X1, H, 0.15, wm, [{"c": 0.0, "w": 1.2, "y0": 1.0, "y1": 2.0}])
	k.box(8.4, 0.15, 10.4, "roofDark", 0, H, 0)
	k.box(0.2, 2.2, 10.4, wm, X0 - 0.1, H, 0)
	k.sign_text(["SALOON"], 5, 1.0, X0 - 0.22, H + 1.1, 0, -PI / 2, {"bg": "#4e3a28", "fg": "#e8d6a8", "border": false})
	k.box(2.4, 0.12, 10.4, "plank", X0 - 1.2, 0, 0)
	k.box(2.6, 0.08, 10.6, "roofTin", X0 - 1.3, H - 0.4, 0)
	for z in [-5.0, -1.5, 1.5, 5.0]:
		k.box(0.14, H - 0.4, 0.14, "darkWood", X0 - 2.4, 0, z)
	k.box(0.1, 0.1, 9, "darkWood", X0 - 2.6, 0.9, 0)
	k.solid(0.7, 1.1, 5.5, "darkWood", 2, 0, -1.5)
	k.container(2, 1.2, -3, "Bartresen", "fridge", 0, 3)
	k.container(2, 1.2, 0.5, "Kasse", "register", 0, 1)
	shelf(k, X1 - 0.35, -1.5, 4, 0.4, true, r)
	for p in [Vector2(-2, -3), Vector2(-1.6, 2.6)]:
		table(k, p.x, p.y)
		chair(k, p.x - 0.8, p.y, PI / 2)
		if r.randf() < 0.6:
			chair(k, p.x + 0.8, p.y, -PI / 2 + (r.randf() - 0.5))
		k.spawn(p.x, 0.78, p.y, "cabinet", 0.4)
	if r.randf() < 0.6:
		barrel(k, X0 - 0.6, Z1 + 0.8)


static func _busstop(k: Kit, r: RandomNumberGenerator) -> void:
	k.box(1.2, 0.1, 3.4, "concrete2", -3, 0, 0)
	for z in [-1.5, 1.5]:
		k.box(0.08, 2.4, 0.08, "metal", -2.5, 0, z)
	k.box(0.05, 2.2, 3.1, "glass", -2.45, 0.1, 0)
	k.box(1.4, 0.08, 3.6, "roofTin", -3, 2.4, 0)
	k.solid(0.4, 0.45, 2.6, "wood", -2.7, 0, 0)
	k.sign_text(["HALTESTELLE"], 1.4, 0.4, -3.7, 2.1, -1.9, -PI / 2, {"bg": "#2f6b8a", "fg": "#ffffff", "border": false})
	k.box(0.08, 2.3, 0.08, "metal", -3.65, 0, -1.9)
	var bx := 3.5
	var bz := (r.randf() - 0.5) * 3
	var ry := (r.randf() - 0.5) * 0.3
	var paint := "wallYellow" if r.randf() < 0.6 else "wallWhite"
	k.part(2.5, 2.4, 10, paint, 0, 0.5, 0, bx, bz, ry)
	k.part(2.52, 0.8, 9.6, "black", 0, 1.7, 0.1, bx, bz, ry)
	k.part(2.4, 0.1, 9.8, "roofTin", 0, 2.9, 0, bx, bz, ry)
	for oz in [-3.5, 3.5]:
		for ox in [-1.15, 1.15]:
			k.part(0.3, 0.9, 0.9, "black", ox, 0, oz, bx, bz, ry)
	k.collider(bx, bz, 1.3, 5.1, ry, 3.0)
	k.container(bx - 1.4 * cos(ry), 1.0, bz + 1.4 * sin(ry) + 2, "Bus", "cabinet", 1, 3)
	k.spawn(-2.8, 0.5, 0.8, "trash", 0.5)
	trash_bin(k, -3.4, 2.2)


# ---------------------------------------------------------------------------
# Autohändler: Ausstellungsfläche mit je einem Fahrzeug jeder Art, Büro mit Verkäufer
# ---------------------------------------------------------------------------
const DEALER_SLOTS := 5


# Angebot: fünf verschiedene Autos, dazu mit Glück ein seltenes Fahrzeug (Flugzeug 1 %, Bus 10 %, Lamborghini 2 %)
static func dealer_stock(d: Dictionary) -> Array:
	var r := Shape.rng(d.i, 13, 57)
	var x := r.randf()
	var special := ""
	if x < 0.01:
		special = "flugzeug"
	elif x < 0.11:
		special = "bus"
	elif x < 0.13:
		special = "lambo"
	var row := []
	while row.size() < DEALER_SLOTS:
		var t: String = Car.COMMON[r.randi() % Car.COMMON.size()]
		if not row.has(t):
			row.append(t)
	row.sort_custom(func(a, b): return Car.TYPES[a].price < Car.TYPES[b].price)
	return row + ([special] if special != "" else [])


static func _dealer(k: Kit, r: RandomNumberGenerator) -> void:
	var d: Dictionary = k.def
	# Preise je Händler etwas anders
	var mult := snappedf(0.9 + r.randf() * 0.25, 0.05)
	var lot := Shape.site_to_world(d, 1.0, 10.5)
	var deal := {"kind": "dealer", "mult": mult, "lot_x": lot.x, "lot_z": lot.y, "lot_y": d.h0, "lot_yaw": d.yaw - PI / 2.0, "stock": dealer_stock(d)}
	k.box(30, 0.08, 36, "asphalt", 0, -0.05, 0)
	# Parkmarkierungen zwischen den Ausstellungsplätzen
	for z in [-17.5, -10.5, -3.5, 3.5, 10.5, 17.5]:
		k.box(5.5, 0.01, 0.12, "white", -7, 0.03, z)
	# Ausstellungsreihe zur Straße hin
	for i in deal.stock.size():
		var t: String = deal.stock[i]
		var spec: Dictionary = Car.TYPES[t]
		var rare: bool = i >= DEALER_SLOTS # steht einzeln hinten auf dem Hof
		var x := 10.6 if rare else -7.0
		var z: float = 7.5 if rare else -14.0 + i * 7.0
		var ry := PI if rare else -PI / 2.0 + 0.5
		var o := k.model(spec.model, {"length": Models.aabb(spec.model).size.z}, x, -0.04, z, ry, false)
		if o:
			Car.paint_model(o, t, -1)
			var s: Vector3 = o.get_meta("size")
			k.collider(x, z, float(spec.w) if spec.has("fly") else s.x / 2, s.z / 2, ry, 1.5)
		var price := Car.list_price(t, mult)
		var info := deal.duplicate()
		info["label"] = "Ansehen: %s · $%d" % [spec.name, price]
		var sx := x - 4.4 if not rare else x - float(spec.w) - 1.4
		k.interact(-7 if not rare else x - float(spec.w) - 0.3, 1.0, z, info)
		# Preisschild davor
		k.box(0.08, 1.0, 0.08, "darkMetal", sx, 0, z)
		k.box(0.06, 0.9, 1.9, "darkMetal", sx, 0.95, z)
		k.sign_text([spec.name.to_upper(), "$%d" % price], 1.8, 0.8, sx - 0.05, 1.4, z, -PI / 2, {"bg": "#f4efe2", "fg": "#b8452f"})
	# Abholplatz für gekaufte Fahrzeuge
	for e in [[1.0, 8.2, 6.0, 0.12], [1.0, 12.8, 6.0, 0.12], [4.0, 10.5, 0.12, 4.7]]:
		k.box(e[2], 0.01, e[3], "brandYellow", e[0], 0.03, e[1])
	k.sign_text(["ABHOLUNG"], 2.4, 0.5, 4.4, 0.04, 10.5, -PI / 2, {"bg": "#e7b43a", "fg": "#1d1d1d", "border": false})
	# Büro
	var X0 := 5.0
	var X1 := 13.0
	var Z0 := -16.0
	var Z1 := -6.0
	var H := 3.2
	k.box(8, 0.06, 10, "tile", 9, 0, -11)
	mod_building(k, X0, X1, Z0, Z1, H, {
		"w": ["wwin", "door", "wwin"], "e": ["w", "w", "w", "w", "w"],
		"n": ["w", "win", "w", "w"], "s": ["w", "w", "win", "w"],
	}, {"color": 0xf1ede4, "glass": true, "boarded": false, "doors": true, "flatRoof": true})
	k.box(7.8, 0.02, 9.8, "offwhite", 9, H - 0.03, -11)
	k.box(0.2, 0.9, 9, "paintB", X0 - 0.3, H - 0.1, -11)
	k.sign_text(["AUTOHAUS"], 4.6, 0.7, X0 - 0.42, H + 0.35, -11, -PI / 2, {"bg": "#1f4f7a", "fg": "#ffe9c0", "border": false})
	k.box(1.2, 0.04, 1.2, "lamp", 9, H - 0.08, -11)
	k.light(9, 2.7, -11)
	# Schreibtisch mit Verkäufer-Ecke
	k.solid(1.0, 0.78, 2.4, "darkWood", 10.0, 0, -11)
	k.box(0.4, 0.3, 0.35, "darkMetal", 10.1, 0.78, -10.3)
	chair(k, 11.0, -11, -PI / 2)
	chair(k, 8.9, -11.6, PI / 2)
	chair(k, 8.9, -10.4, PI / 2)
	var desk := deal.duplicate()
	desk["label"] = "Verkäufer: Auto kaufen oder tauschen"
	k.interact(9.4, 1.1, -11, desk)
	k.model("bookcaseClosedDoors", {"height": 1.95}, X1 - 0.4, FLOOR, -14.5, -PI / 2)
	k.container(X1 - 0.9, 1.0, -14.5, "Aktenschrank", "cabinet", 0, 2)
	k.model("loungeSofa", {"height": 0.9}, 7.0, FLOOR, -6.6, PI)
	k.model("cardboardBoxClosed", {"height": 0.5}, X1 - 0.6, 0.06, -7.0, 0.3, false)
	# Wimpelkette über der Ausstellung
	for z in [-17.0, 17.0]:
		k.solid(0.16, 4.2, 0.16, "metal", -11.4, 0, z)
	k.box(0.03, 0.03, 34, "darkMetal", -11.4, 4.0, 0)
	var flags := ["brandRed", "brandYellow", "paintB", "white"]
	var u := -16.4
	var j := 0
	while u < 16.5:
		k.box(0.02, 0.45, 0.35, flags[j % flags.size()], -11.4, 3.55, u)
		u += 0.9
		j += 1
	# großes Schild an der Straße
	k.solid(0.3, 6, 0.3, "darkMetal", -14, 0, 17)
	k.box(0.25, 2.0, 3.6, "paintB", -14, 5.0, 17)
	k.sign_text(["GEBRAUCHTWAGEN", "KAUF · TAUSCH"], 3.4, 1.8, -14.13, 6.0, 17, -PI / 2, {"bg": "#1f4f7a", "fg": "#ffe9c0"})
	k.sign_text(["GEBRAUCHTWAGEN", "KAUF · TAUSCH"], 3.4, 1.8, -13.87, 6.0, 17, PI / 2, {"bg": "#1f4f7a", "fg": "#ffe9c0"})
	k.light(0, 5.0, 0)
	barrel(k, 13.6, 4, "brandRed")
	trash_bin(k, X0 - 1.0, -5.0)

# ---------------------------------------------------------------------------
# Orte im Nadelwald, im Gebirge und im Vulkanland
# ---------------------------------------------------------------------------
# Liegender Baumstamm (Rundholz) entlang der lokalen x-Achse, gedreht um ry
static func log_piece(k: Kit, x: float, y: float, z: float, ln: float, rad: float, ry: float, mat: String = "darkWood") -> void:
	var b := Kit._ry(ry) * Basis(Vector3(0, 0, 1), -PI / 2.0)
	var c := Vector3(x, y + rad, z) - b * Vector3(0, ln / 2.0, 0)
	Kit.cyl_into(k._st(mat), Transform3D(b, c), rad, rad * 0.92, ln, 8)


# Holzstapel aus Rundhölzern
static func log_pile(k: Kit, x: float, z: float, ln: float, rows: int, ry: float) -> void:
	var rad := 0.22
	for row in rows:
		var n := rows - row + 1
		for i in n:
			var off := (i - (n - 1) / 2.0) * rad * 2.05
			log_piece(k, x - off * sin(ry), row * rad * 1.75, z - off * cos(ry), ln, rad, ry)
	k.collider(x, z, ln / 2.0 * absf(cos(ry)) + 0.6, ln / 2.0 * absf(sin(ry)) + 0.6, 0.0, rows * 0.4)


# Blockhaus-Ecken: überstehende Balkenköpfe
static func log_corners(k: Kit, pts: Array, H: float) -> void:
	for p in pts:
		var y := 0.0
		while y < H - 0.1:
			k.box(0.42, 0.22, 0.42, "darkWood", p.x, y, p.y)
			y += 0.34


static func _cabin(k: Kit, r: RandomNumberGenerator) -> void:
	var H := 2.7
	k.box(7.6, 0.3, 6.6, "concrete2", 1, 0, 0)
	k.wall("z", -2.6, -3, 3, H, 0.26, "wallWood", [{"c": 0.2, "w": 1.0, "y0": 0.3, "y1": 2.4}, {"c": -1.8, "w": 0.9, "y0": 1.2, "y1": 2.0}])
	k.wall("z", 4.6, -3, 3, H, 0.26, "wallWood", [{"c": 0.8, "w": 1.0, "y0": 1.2, "y1": 2.0}])
	k.wall("x", -3.1, -2.6, 4.6, H, 0.26, "wallWood", [{"c": 1.2, "w": 0.9, "y0": 1.2, "y1": 2.0}])
	k.wall("x", 3.1, -2.6, 4.6, H, 0.26, "wallWood")
	log_corners(k, [Vector2(-2.6, -3.1), Vector2(4.6, -3.1), Vector2(-2.6, 3.1), Vector2(4.6, 3.1)], H)
	k.box(7.0, 0.06, 6.0, "woodFloor", 1, 0.3, 0)
	k.gable(8.4, 2.0, 7.6, "roofDark", 1, H, 0, PI / 2)
	k.solid(0.8, 5.2, 0.8, "concrete2", 3.8, 0, 2.4)
	# Veranda zur Straße
	k.box(2.0, 0.25, 6.6, "plank", -3.7, 0, 0)
	for z in [-3.0, 3.0]:
		k.box(0.16, 2.5, 0.16, "darkWood", -4.5, 0, z)
	k.part(2.4, 0.08, 7.0, "roofDark", -3.8, 2.5, 0, 0, 0, 0, 0.0)
	chair(k, -3.6, -2.0, -PI / 2 + 0.3)
	bed(k, 3.3, -1.9)
	table(k, 0.8, 1.6)
	chair(k, 0.8, 0.8, 0.0)
	k.box(1.2, 0.9, 0.6, "concrete2", 3.9, 0.3, 1.4) # Kamin innen
	k.container(3.9, 1.0, -0.4, "Schrank", "cabinet", 1, 3)
	crate(k, -1.4, 2.2, 0.3, "Vorratskiste", "fridge" if r.randf() < 0.5 else "crate")
	k.spawn(0.8, 1.05, 1.6, "trash", 0.5)
	log_pile(k, 2.0, 5.3, 3.0, 3, 0.0)
	# Hackklotz
	k.cyl(0.32, 0.36, 0.55, 8, "darkWood", -1.5, 0, 5.0)
	k.circle(-1.5, 5.0, 0.4, 0.6)
	if r.randf() < 0.5:
		barrel(k, 5.4, -2.6, "darkMetal")
	k.light(-3.9, 2.3, 0)


static func _sawmill(k: Kit, r: RandomNumberGenerator) -> void:
	# offene Halle mit Blechdach
	k.box(12, 0.12, 9, "concrete2", 1, 0, -2)
	for x in [-4.6, 1.0, 6.6]:
		for z in [-6.2, 2.2]:
			k.solid(0.3, 4.2, 0.3, "darkWood", x, 0, z)
	k.part(13, 0.08, 10, "roofTin", 1, 4.2, -2, 0, 0, 0, 0.1)
	k.wall("z", 6.8, -6.4, 2.4, 3.0, 0.1, "plank", [], false)
	# Säge: Tisch mit Sägeblatt
	k.solid(6.0, 0.9, 1.4, "darkMetal", 1, 0, -2)
	k.box(0.04, 1.1, 1.1, "metal", 1.2, 0.6, -2)
	log_piece(k, -1.0, 0.9, -2.0, 4.0, 0.3, 0.0)
	workbench(k, 5.6, -5.4, 0.0, "Werkbank")
	crate(k, 5.8, 1.2, 0.2, "Werkzeugkiste", "workbench")
	# Stämme und Bretter im Hof
	log_pile(k, -2.5, 6.0, 7.0, 3, 0.0)
	log_pile(k, 5.0, 6.5, 6.0, 2, 0.0)
	for i in 3:
		k.solid(4.0, 0.35, 1.2, "plank", 9.6, i * 0.35, -4 + i * 0.05)
	k.solid(3.6, 0.7, 1.1, "plank", 9.6, 0, -1.6)
	k.spawn(-3.0, 0.15, -4.5, "crate", 0.6)
	k.spawn(3.0, 0.15, 1.0, "trash", 0.5)
	if r.randf() < 0.6:
		wreck_car(k, -5.5, -9.5, 0.2)
	k.solid(0.2, 2.6, 0.2, "darkWood", -9.5, 0, 9)
	k.solid(0.2, 2.6, 0.2, "darkWood", -9.5, 0, 12)
	k.sign_text(["SÄGEWERK", "HOLZ · BRETTER"], 3.2, 1.2, -9.62, 1.6, 10.5, -PI / 2, {"bg": "#5a3b22"})
	k.light(1, 4.0, -2)


static func _ranger(k: Kit, r: RandomNumberGenerator) -> void:
	var H := 2.8
	# Försterhaus
	k.box(7.0, 0.25, 6.0, "concrete2", 1, 0, -3)
	k.wall("z", -2.4, -6, 0, H, 0.2, "wallGreen", [{"c": -3.0, "w": 1.0, "y0": 0.25, "y1": 2.4}, {"c": -1.0, "w": 1.0, "y0": 1.1, "y1": 2.1}])
	k.wall("z", 4.4, -6, 0, H, 0.2, "wallGreen", [{"c": -3.0, "w": 1.0, "y0": 1.1, "y1": 2.1}])
	k.wall("x", -6, -2.4, 4.4, H, 0.2, "wallGreen")
	k.wall("x", 0, -2.4, 4.4, H, 0.2, "wallGreen", [{"c": 1.0, "w": 1.0, "y0": 1.1, "y1": 2.1}])
	k.box(6.6, 0.06, 5.8, "woodFloor", 1, 0.25, -3)
	k.gable(7.6, 1.6, 6.8, "roofDark", 1, H, -3, PI / 2)
	k.container(3.6, 1.0, -5.3, "Erste-Hilfe-Schrank", "cabinet", 1, 3)
	table(k, 1.2, -2.0)
	chair(k, 1.2, -1.2, 0.0)
	bed(k, 3.2, -0.8)
	shelf(k, -1.6, -5.5, 2.0, 0.4, true, r)
	k.spawn(1.2, 1.05, -2.0, "crate", 0.6)
	# Aussichtsturm (Feuerwache)
	var tx := 3.0
	var tz := 5.0
	var th := 9.0
	for p in [Vector2(-1.3, -1.3), Vector2(1.3, -1.3), Vector2(-1.3, 1.3), Vector2(1.3, 1.3)]:
		k.box(0.2, th, 0.2, "darkWood", tx + p.x, 0, tz + p.y)
	k.collider(tx, tz, 1.5, 1.5, 0.0, 3.0)
	var y := 1.5
	while y < th:
		k.box(2.8, 0.1, 0.1, "darkWood", tx, y, tz - 1.3)
		k.box(2.8, 0.1, 0.1, "darkWood", tx, y, tz + 1.3)
		k.box(0.1, 0.1, 2.8, "darkWood", tx - 1.3, y, tz)
		k.box(0.1, 0.1, 2.8, "darkWood", tx + 1.3, y, tz)
		y += 2.2
	k.box(3.4, 0.15, 3.4, "plank", tx, th, tz)
	k.wall("z", tx - 1.6, tz - 1.6, tz + 1.6, 1.0, 0.08, "plank", [], false)
	k.wall("z", tx + 1.6, tz - 1.6, tz + 1.6, 1.0, 0.08, "plank", [], false)
	for c in [-1.6, 1.6]:
		k.box(3.2, 1.0, 0.08, "plank", tx, th, tz + c)
	k.gable(3.8, 1.2, 3.8, "roofDark", tx, th + 2.2, tz)
	for p in [Vector2(-1.6, -1.6), Vector2(1.6, -1.6), Vector2(-1.6, 1.6), Vector2(1.6, 1.6)]:
		k.box(0.1, 2.2, 0.1, "darkWood", tx + p.x, th, tz + p.y)
	k.box(0.5, th, 0.08, "metal", tx - 1.45, 0, tz) # Leiter
	k.light(tx, th + 2.0, tz)
	k.solid(0.2, 2.4, 0.2, "darkWood", -6.5, 0, -6)
	k.solid(0.2, 2.4, 0.2, "darkWood", -6.5, 0, -3)
	k.sign_text(["FÖRSTEREI", "WALDBRANDGEFAHR!"], 3.2, 1.2, -6.62, 1.6, -4.5, -PI / 2, {"bg": "#2d5a2a"})


static func _lodge(k: Kit, r: RandomNumberGenerator) -> void:
	var H1 := 1.3
	var H := 3.4
	# Steinsockel, darüber Holz
	k.wall("z", -3.0, -4.5, 4.5, H1, 0.4, "concrete2", [{"c": 0.0, "w": 1.1, "y0": 0.0, "y1": 2.3}])
	k.wall("z", 5.0, -4.5, 4.5, H1, 0.4, "concrete2")
	k.wall("x", -4.5, -3.0, 5.0, H1, 0.4, "concrete2")
	k.wall("x", 4.5, -3.0, 5.0, H1, 0.4, "concrete2")
	k.box(0.3, H - H1, 9.0, "wallWood", -3.0, H1, 3.0)
	k.box(0.3, H - H1, 3.4, "wallWood", -3.0, H1, -2.8)
	k.box(0.3, H - 2.3, 1.2, "wallWood", -3.0, 2.3, 0.0)
	for wx in [-1.6, 1.6]:
		k.box(0.06, 0.9, 1.0, "glass", -3.17, 1.5, wx * 2.2)
	k.wall("z", 5.0, -4.5, 4.5, H, 0.3, "wallWood", [{"c": 1.5, "w": 1.0, "y0": 1.5, "y1": 2.4}], true, true)
	k.wall("x", -4.5, -3.0, 5.0, H, 0.3, "wallWood", [{"c": 1.0, "w": 1.0, "y0": 1.5, "y1": 2.4}])
	k.wall("x", 4.5, -3.0, 5.0, H, 0.3, "wallWood", [{"c": 1.0, "w": 1.0, "y0": 1.5, "y1": 2.4}])
	k.box(8.0, 0.06, 9.0, "woodFloor", 1, 0.05, 0)
	k.gable(9.4, 3.2, 10.4, "roofDark", 1, H, 0, 0.0)
	k.solid(0.8, 6.8, 0.8, "concrete2", 3.6, 0, -3.0)
	# Balkon zur Straße
	k.box(1.6, 0.15, 7.0, "plank", -3.9, 2.4, 0)
	k.box(0.08, 1.0, 7.0, "plank", -4.65, 2.55, 0)
	# Einrichtung
	table(k, 1.0, 1.2)
	chair(k, 1.0, 0.4, 0.0)
	chair(k, 1.0, 2.0, PI)
	bed(k, 3.6, 3.2)
	fridge(k, 4.4, -1.0, -PI / 2, "Vorratsschrank", "fridge")
	shelf(k, -1.5, -4.0, 2.4, 0.4, true, r)
	k.container(-2.2, 1.0, 3.8, "Schrank", "cabinet", 1, 3)
	k.spawn(1.0, 1.05, 1.2, "fridge", 0.6)
	# Bänke und Brennholz vor der Hütte
	for z in [-3.5, 3.5]:
		k.solid(0.5, 0.45, 2.0, "darkWood", -5.5, 0, z)
	log_pile(k, 2.0, -6.0, 3.0, 2, 0.0)
	k.box(0.12, 7.0, 0.12, "metal", -7.5, 0, 5.5) # Fahnenmast
	k.box(0.03, 0.9, 1.4, "brandRed", -7.5, 5.9, 6.2)
	k.solid(0.2, 2.4, 0.2, "darkWood", -7.5, 0, -6)
	k.solid(0.2, 2.4, 0.2, "darkWood", -7.5, 0, -3)
	k.sign_text(["BERGHÜTTE", "EINKEHR · LAGER"], 3.2, 1.2, -7.62, 1.6, -4.5, -PI / 2, {"bg": "#6b3a20"})
	k.light(-3.9, 3.0, 0)


static func _lookout(k: Kit, r: RandomNumberGenerator) -> void:
	k.box(9, 0.08, 14, "asphalt", -4, -0.04, 0)
	for z in [-4.0, 0.0, 4.0]:
		k.box(0.12, 0.02, 4.0, "white", -4, 0.03, z)
	# Plattform am Abhang mit Geländer
	k.solid(6.0, 0.4, 12.0, "concrete", 4, 0, 0)
	var z := -6.0
	while z <= 6.0:
		k.box(0.08, 1.1, 0.08, "metal", 7.0, 0.4, z)
		z += 1.5
	k.box(0.06, 0.06, 12.0, "metal", 7.0, 1.45, 0)
	k.box(0.06, 0.06, 12.0, "metal", 7.0, 0.95, 0)
	k.collider(7.0, 0, 0.2, 6.0, 0.0, 1.5)
	# Münzfernrohr
	k.cyl(0.08, 0.1, 1.1, 8, "darkMetal", 5.8, 0.4, -1.5)
	k.box(0.7, 0.22, 0.22, "darkMetal", 5.85, 1.5, -1.5)
	k.circle(5.8, -1.5, 0.15, 1.6)
	for zz in [2.0, 4.0]:
		k.solid(0.5, 0.45, 1.8, "darkWood", 4.5, 0.4, zz)
	trash_bin(k, 2.0, -5.0)
	k.spawn(4.5, 0.9, 2.0, "trash", 0.6)
	k.spawn(1.5, 0.45, 5.0, "crate", 0.4)
	k.solid(0.15, 2.2, 0.15, "darkMetal", -8.5, 0, -3)
	k.solid(0.15, 2.2, 0.15, "darkMetal", -8.5, 0, 0)
	k.sign_text(["AUSSICHTSPUNKT", "▲ 2.140 M"], 3.2, 1.2, -8.6, 1.4, -1.5, -PI / 2, {"bg": "#5a4a2a"})
	if r.randf() < 0.5:
		wreck_car(k, -5, -3.5, 0.1)


static func _geo(k: Kit, r: RandomNumberGenerator) -> void:
	# Maschinenhalle
	k.box(16, 0.1, 30, "concrete2", 1, 0, 0)
	k.wall("z", -2.0, -8, 0, 5.0, 0.3, "concrete", [{"c": -4.0, "w": 2.0, "y0": 0.0, "y1": 2.6}])
	k.wall("z", 8.0, -8, 0, 5.0, 0.3, "concrete")
	k.wall("x", -8, -2.0, 8.0, 5.0, 0.3, "concrete", [{"c": 3.0, "w": 2.0, "y0": 2.6, "y1": 3.8}])
	k.wall("x", 0, -2.0, 8.0, 5.0, 0.3, "concrete")
	k.box(10.6, 0.3, 8.6, "roofFlat", 3, 5.0, -4)
	# Turbine und Schaltschränke
	k.cyl(1.1, 1.1, 1.6, 12, "metal", 3.5, 0.1, -4)
	k.collider(3.5, -4, 1.2, 1.2, 0.0, 1.8)
	k.box(3.0, 1.4, 1.2, "darkMetal", 3.5, 0.1, -6.2)
	k.box(0.06, 0.4, 0.6, "screen", 1.94, 1.0, -6.2)
	workbench(k, 6.8, -1.2, PI, "Werkbank")
	k.container(-1.2, 1.0, -7.2, "Schaltschrank", "workbench", 1, 3)
	crate(k, 6.6, -7.0, 0.2, "Ersatzteile", "crate")
	# Kühltürme mit Dampf
	for tz in [6.0, 12.5]:
		k.cyl(2.6, 3.4, 9.0, 14, "concrete", 4.5, 0, tz)
		k.collider(4.5, tz, 3.3, 3.3, 0.0, 9.0)
		k.root.add_child(World.steam(Vector3(4.5, 9.0, tz), 1.6))
	# Rohrleitungen auf Stützen
	for zz in [2.0, 9.25]:
		for xx in [-1.0, 1.5]:
			k.box(0.15, 1.6, 0.15, "metal", xx, 0, zz)
	Kit.cyl_into(k._st("tank"), Transform3D(Basis(Vector3(1, 0, 0), PI / 2.0), Vector3(0.25, 1.75, 0.0)), 0.35, 0.35, 12.5, 10)
	# Bohrkopf mit kleiner Dampfwolke
	k.cyl(0.5, 0.6, 1.4, 10, "rust", -4.0, 0, 10.0)
	k.circle(-4.0, 10.0, 0.6, 1.4)
	k.root.add_child(World.steam(Vector3(-4.0, 1.4, 10.0), 0.7))
	# Zaun
	var zf := -14.0
	while zf <= 14.0:
		k.brk_begin()
		k.box(0.08, 2.0, 0.08, "metal", -7.5, 0, zf)
		if zf < 14.0:
			for wy in [0.5, 1.1, 1.7]:
				k.box(0.03, 0.03, 3.5, "metal", -7.5, wy, zf + 1.75)
		k.brk_end("fence", [[-7.5, zf], [-7.5, minf(14.0, zf + 1.75)]], 0.2 if zf >= 14.0 else 0.85, 1.9)
		zf += 3.5
	k.sign_text(["GEOTHERMIE-KRAFTWERK", "ZUTRITT VERBOTEN"], 3.8, 1.2, -7.7, 1.2, -12.0, -PI / 2, {"bg": "#3a4a5a"})
	k.spawn(0.0, 0.1, -3.0, "crate", 0.6)
	k.light(-2.4, 4.0, -4)
	k.light(4.5, 0.6, 9.2)


static func _observatory(k: Kit, r: RandomNumberGenerator) -> void:
	var H := 3.2
	k.box(9, 0.2, 8, "concrete2", 1, 0, 0)
	k.wall("z", -3.0, -3.5, 3.5, H, 0.25, "white", [{"c": 0.0, "w": 1.1, "y0": 0.2, "y1": 2.4}, {"c": -2.0, "w": 1.0, "y0": 1.2, "y1": 2.2}])
	k.wall("z", 5.0, -3.5, 3.5, H, 0.25, "white")
	k.wall("x", -3.5, -3.0, 5.0, H, 0.25, "white", [{"c": 2.0, "w": 1.2, "y0": 1.2, "y1": 2.2}])
	k.wall("x", 3.5, -3.0, 5.0, H, 0.25, "white", [{"c": 2.0, "w": 1.2, "y0": 1.2, "y1": 2.2}])
	k.box(8.4, 0.25, 7.4, "roofFlat", 1, H, 0)
	# Kuppel
	k.cyl(2.4, 2.3, 0.6, 16, "metal", 2.0, H + 0.25, 0)
	k.cyl(2.3, 1.7, 0.9, 16, "metal", 2.0, H + 0.85, 0)
	k.cyl(1.7, 0.4, 0.9, 16, "metal", 2.0, H + 1.75, 0)
	# Antennenmast mit Schüssel
	k.box(0.15, 9.0, 0.15, "metal", -1.5, H, 2.8)
	k.cyl(0.8, 0.1, 0.35, 12, "offwhite", -1.5, H + 6.5, 2.8)
	k.light(-1.5, H + 9.0, 2.8)
	# Messgeräte innen
	k.box(2.2, 0.9, 0.7, "darkMetal", 1.2, 0.2, -2.9)
	k.box(0.06, 0.45, 0.8, "screen", 0.08, 1.3, -2.9)
	k.container(1.2, 1.1, -2.9, "Seismograph-Schrank", "workbench", 0, 2)
	shelf(k, 4.2, 0.5, 2.0, 0.4, true, r)
	k.container(-2.2, 1.0, 2.8, "Notfallschrank", "cabinet", 1, 3)
	table(k, 2.0, 1.8)
	chair(k, 2.0, 1.0, 0.0)
	# Messstation im Gelände: Dreibein mit Sensor
	for a in 3:
		var ang := TAU * a / 3.0
		k.part(0.06, 1.6, 0.06, "metal", cos(ang) * 0.4, 0, sin(ang) * 0.4, 7.5, -4.5, 0.0, 0.25)
	k.box(0.4, 0.3, 0.4, "brandYellow", 7.5, 1.5, -4.5)
	k.solid(0.15, 2.2, 0.15, "darkMetal", -6, 0, -5)
	k.solid(0.15, 2.2, 0.15, "darkMetal", -6, 0, -2)
	k.sign_text(["VULKANWARTE", "MESSSTATION · NOTRUF"], 3.2, 1.2, -6.1, 1.4, -3.5, -PI / 2, {"bg": "#7a2a1a"})
	k.spawn(2.0, 1.05, 1.8, "crate", 0.6)


static func _springs(k: Kit, r: RandomNumberGenerator) -> void:
	# Becken mit dampfendem Wasser, eingefasst von dunklen Lavasteinen
	k.box(7.0, 0.12, 5.0, "water", 2.5, -0.02, 0)
	var rocks := ["moon_rock_01", "moon_rock_03", "moon_rock_05"]
	for i in 14:
		var a := TAU * i / 14.0
		var o := k.model(rocks[i % 3], {"height": 0.5 + r.randf() * 0.5}, 2.5 + cos(a) * 3.8, 0, sin(a) * 2.8, r.randf() * TAU, true)
		if o:
			Models.tint(o, Color(0.12, 0.11, 0.1), 0.75)
	k.root.add_child(World.steam(Vector3(1.5, 0.1, -0.8), 1.0))
	k.root.add_child(World.steam(Vector3(3.6, 0.1, 0.9), 0.9))
	tap(k, -1.6, 0.9, -2.8, true, "Heiße Quelle (abgekocht, trinkbar)")
	k.box(0.15, 0.9, 0.15, "metal", -1.6, 0, -2.8)
	# Umkleidehütte und Bänke
	k.box(3.0, 0.1, 3.0, "plank", 8.0, 0, -5.5)
	k.wall("z", 6.5, -7, -4, 2.3, 0.08, "plank", [{"c": -5.5, "w": 0.9, "y0": 0.1, "y1": 2.0}], false)
	k.wall("z", 9.5, -7, -4, 2.3, 0.08, "plank", [], false)
	k.wall("x", -7, 6.5, 9.5, 2.3, 0.08, "plank", [], false)
	k.wall("x", -4, 6.5, 9.5, 2.3, 0.08, "plank", [], false)
	k.part(3.6, 0.06, 3.6, "roofTin", 8.0, 2.35, -5.5, 0, 0, 0, 0.1)
	k.container(8.6, 0.9, -6.4, "Spind", "cabinet", 1, 3)
	for zz in [4.0, 6.5]:
		k.solid(1.8, 0.45, 0.5, "darkWood", 2.5, 0, zz)
	trash_bin(k, -1.0, 4.5)
	k.spawn(2.5, 0.5, 4.0, "trash", 0.6)
	k.spawn(8.0, 0.15, -5.0, "fridge", 0.5)
	k.solid(0.15, 2.2, 0.15, "darkWood", -6, 0, 1)
	k.solid(0.15, 2.2, 0.15, "darkWood", -6, 0, 4)
	k.sign_text(["HEISSE QUELLEN", "BADEN AUF EIGENE GEFAHR"], 3.2, 1.2, -6.1, 1.4, 2.5, -PI / 2, {"bg": "#2a4a5a"})


# ---------------------------------------------------------------------------
# Winterland
# ---------------------------------------------------------------------------
# Wegweiser an zwei Pfosten, zur Straße gedreht
static func post_sign(k: Kit, lines: Array, z: float, bg: String, x: float = -7.5, w: float = 3.2) -> void:
	for s in [-1, 1]:
		k.solid(0.16, 2.5, 0.16, "darkWood", x, 0, z + s * (w / 2.0 - 0.2))
	k.sign_text(lines, w, 1.2, x - 0.12, 1.6, z, -PI / 2, {"bg": bg})


# Kuppel aus Ringen
static func dome(k: Kit, mat: String, x: float, y: float, z: float, r: float) -> void:
	for i in 5:
		var a0 := PI / 2.0 * i / 5.0
		var a1 := PI / 2.0 * (i + 1) / 5.0
		k.cyl(maxf(0.02, cos(a1) * r), cos(a0) * r, (sin(a1) - sin(a0)) * r, 18, mat, x, y + sin(a0) * r, z)


static func _station(k: Kit, r: RandomNumberGenerator) -> void:
	# Hauptmodul: rot, begehbar
	var H := 2.7
	k.box(9.0, 0.08, 6.4, "darkMetal", 2, 0, -5)
	k.wall("z", -2.4, -8, -2, H, 0.24, "brandRed", [{"c": -4.0, "w": 1.1, "y0": 0.0, "y1": 2.1}, {"c": -6.4, "w": 1.2, "y0": 1.0, "y1": 1.9}])
	k.wall("z", 6.4, -8, -2, H, 0.24, "brandRed", [{"c": -5.0, "w": 1.6, "y0": 1.0, "y1": 1.9}])
	k.wall("x", -8, -2.4, 6.4, H, 0.24, "brandRed", [{"c": 0.0, "w": 1.4, "y0": 1.0, "y1": 1.9}, {"c": 4.0, "w": 1.4, "y0": 1.0, "y1": 1.9}])
	k.wall("x", -2, -2.4, 6.4, H, 0.24, "brandRed", [{"c": 3.6, "w": 1.4, "y0": 1.0, "y1": 1.9}])
	k.box(9.6, 0.3, 6.8, "white", 2, H, -5)
	for x in [-2.4, 2.0, 6.4]:
		k.box(0.3, H + 0.1, 0.3, "white", x, 0, -8.0)
		k.box(0.3, H + 0.1, 0.3, "white", x, 0, -2.0)
	# Labor innen
	bed(k, 5.2, -7.0)
	table(k, 2.4, -7.2)
	chair(k, 2.4, -6.4, 0.0)
	k.box(0.7, 0.9, 2.4, "darkMetal", 5.8, 0.06, -3.6)
	for z in [-4.3, -3.6, -2.9]:
		k.box(0.06, 0.4, 0.5, "screen", 5.75, 1.05, z)
	k.container(5.6, 1.0, -3.6, "Funkgerät-Schrank", "workbench", 1, 3)
	fridge(k, 0.2, -7.4, 0.0, "Vorratsschrank", "fridge")
	k.container(-1.6, 1.0, -2.6, "Notfallschrank", "cabinet", 1, 3)
	# Radarkuppel auf Sockel
	k.solid(5.0, 1.6, 5.0, "paintA", 4, 0, 6)
	k.cyl(2.3, 2.3, 0.5, 18, "white", 4, 1.6, 6)
	dome(k, "white", 4, 2.1, 6, 2.3)
	# Schüssel auf Mast
	k.solid(0.3, 5.0, 0.3, "metal", -3.5, 0, 4)
	Kit.cyl_into(k._st("offwhite"), Transform3D(Basis(Vector3(0, 0, 1), 0.9), Vector3(-3.7, 5.3, 4)), 1.5, 0.15, 0.6, 16)
	Kit.cyl_into(k._st("darkMetal"), Transform3D(Basis(Vector3(0, 0, 1), 0.9), Vector3(-4.3, 5.8, 4)), 0.03, 0.05, 1.4, 6)
	# Schneemobil, Fässer, Kisten, Fahne
	k.model("nat_schneemobil", {"scale": 1.0}, -4.2, 0, -0.4, 0.5, true)
	barrel(k, 7.6, 2.0, "brandRed")
	barrel(k, 8.4, 2.6, "darkMetal")
	crate(k, 0.2, 2.2, 0.3, "Expeditionskiste", "crate")
	crate(k, 1.3, 2.5, -0.2, "Expeditionskiste", "workbench")
	k.box(0.08, 7.0, 0.08, "metal", -7.0, 0, 9)
	k.box(0.03, 0.9, 1.5, "brandYellow", -7.0, 6.0, 9.8)
	k.spawn(1.0, 0.15, -4.5, "crate", 0.6)
	k.spawn(-2.0, 0.1, 6.5, "trash", 0.5)
	post_sign(k, ["POLARSTATION", "ENDLOS-NORD · −32 °C"], 5.0, "#1e3f66", -10.5)
	k.light(2, 2.4, -5)
	k.light(-3.0, 2.6, -1.4)


static func _one_iglu(k: Kit, x: float, z: float) -> void:
	k.model("nat_iglu", {"scale": 1.0}, x - 0.53, -0.02, z, 0.0, false)
	for i in 14:
		var a := TAU * i / 14.0
		if absf(angle_difference(a, PI)) < 0.40:
			continue
		k.collider(x + cos(a) * 2.45, z + sin(a) * 2.45, 0.2, 0.62, -a, 2.4)
	for s in [-1, 1]:
		k.collider(x - 3.0, z + s * 0.98, 0.72, 0.15, 0.0, 1.6)
	k.box(2.4, 0.05, 2.4, "rug", x + 0.3, 0.01, z)


static func _snowman(k: Kit, x: float, z: float) -> void:
	k.brk_begin()
	for e in [[0.55, 0.42], [0.40, 1.18], [0.27, 1.74]]:
		var s := SphereMesh.new()
		s.radius = e[0]
		s.height = e[0] * 1.9
		k.mesh(s, "white", Transform3D(Basis(), Vector3(x, e[1], z)))
	Kit.cyl_into(k._st("brandRed"), Transform3D(Basis(Vector3(0, 0, 1), PI / 2.0), Vector3(x - 0.38, 1.75, z)), 0.0, 0.045, 0.3, 6)
	for s in [-1, 1]:
		k.box(0.05, 0.06, 0.06, "black", x - 0.25, 1.83, z + s * 0.1)
		k.box(0.04, 0.04, 0.9, "darkWood", x, 1.35, z + s * 0.65)
	k.cyl(0.19, 0.2, 0.32, 12, "black", x, 1.96, z)
	k.cyl(0.32, 0.32, 0.03, 12, "black", x, 1.95, z)
	k.circle(x, z, 0.5, 1.8)
	k.brk_end("bush", [[x, z]], 0.5, 1.9)


static func _iglu(k: Kit, r: RandomNumberGenerator) -> void:
	_one_iglu(k, 4.0, -5.5)
	_one_iglu(k, 5.0, 5.0)
	bed(k, 5.2, -6.0)
	crate(k, 4.2, -4.0, 0.3, "Vorratskiste", "fridge")
	k.container(6.4, 0.5, 5.6, "Fellbündel", "cabinet", 1, 3)
	k.box(0.7, 0.4, 0.9, "fabric", 6.4, 0.04, 5.6)
	k.spawn(4.8, 0.1, 4.2, "crate", 0.7)
	# Feuerstelle mit Baumstämmen
	for i in 7:
		var a := TAU * i / 7.0
		k.box(0.3, 0.2, 0.3, "concrete2", -2.5 + cos(a) * 0.7, 0, sin(a) * 0.7, a)
	k.cyl(0.1, 0.35, 0.35, 6, "darkWood", -2.5, 0, 0)
	k.root.add_child(World.steam(Vector3(-2.5, 0.5, 0), 0.5))
	k.light(-2.5, 0.9, 0)
	for z in [-1.9, 1.9]:
		log_piece(k, -2.5, 0.0, z, 1.8, 0.24, 0.0)
		k.collider(-2.5, z, 0.95, 0.25, 0.0, 0.45)
	_snowman(k, -5.5, 5.5)
	# Schlitten
	for s in [-1, 1]:
		k.box(0.05, 0.05, 2.0, "metal", -4.0 + s * 0.35, 0.03, -6)
		k.box(0.05, 0.3, 0.05, "darkWood", -4.0 + s * 0.35, 0.05, -5.4)
		k.box(0.05, 0.3, 0.05, "darkWood", -4.0 + s * 0.35, 0.05, -6.6)
	k.box(0.85, 0.06, 1.9, "plank", -4.0, 0.32, -6)
	k.collider(-4.0, -6, 0.45, 1.0, 0.0, 0.5)
	k.container(-4.0, 0.7, -6, "Schlitten", "crate", 1, 2)
	k.box(0.6, 0.35, 0.8, "wood", -4.0, 0.38, -6.2)
	post_sign(k, ["IGLU-DORF", "BITTE TÜR ZU"], 0.0, "#3a6a8a", -10.0)


static func _skihuette(k: Kit, r: RandomNumberGenerator) -> void:
	var H := 2.8
	k.box(9.4, 0.08, 8.4, "plank", 0, 0, -6)
	k.wall("z", -3.0, -9.5, -2.5, H, 0.26, "wallWood", [{"c": -6.0, "w": 1.2, "y0": 0.0, "y1": 2.2}, {"c": -8.2, "w": 1.1, "y0": 1.0, "y1": 2.0}, {"c": -3.8, "w": 1.1, "y0": 1.0, "y1": 2.0}])
	k.wall("z", 4.2, -9.5, -2.5, H, 0.26, "wallWood", [{"c": -6.0, "w": 2.4, "y0": 1.0, "y1": 2.0}])
	k.wall("x", -9.5, -3.0, 4.2, H, 0.26, "wallWood")
	k.wall("x", -2.5, -3.0, 4.2, H, 0.26, "wallWood", [{"c": 1.0, "w": 1.1, "y0": 1.0, "y1": 2.0}])
	log_corners(k, [Vector2(-3.0, -9.5), Vector2(4.2, -9.5), Vector2(-3.0, -2.5), Vector2(4.2, -2.5)], H)
	k.gable(9.6, 2.8, 8.6, "white", 0.6, H + 0.1, -6, 0) # verschneites Dach
	k.gable(9.2, 2.6, 8.4, "darkWood", 0.6, H - 0.02, -6, 0)
	k.solid(0.8, 6.0, 0.8, "concrete2", 3.0, 0, -8.6)
	k.root.add_child(World.steam(Vector3(3.0, 6.0, -8.6), 0.6))
	# Gaststube
	for z in [-7.6, -4.4]:
		table(k, 1.2, z)
		chair(k, 1.2, z - 0.8, 0.0)
		chair(k, 1.2, z + 0.8, PI)
	k.solid(0.6, 1.05, 2.6, "darkWood", 3.2, 0, -5.4)
	fridge(k, 3.7, -3.2, -PI / 2, "Getränkekühlschrank", "fridge")
	k.container(-2.4, 1.0, -9.0, "Garderobe", "cabinet", 1, 3)
	k.spawn(1.2, 0.85, -7.6, "fridge", 0.6)
	# Ski an der Hauswand
	for i in 5:
		k.part(0.03, 1.9, 0.10, ["prodA", "prodB", "prodC", "prodD", "brandRed"][i], 0, 0.1, 0, -3.35, -4.9 + i * 0.22, 0.0, 0.0)
	# Sessellift: Stützen den Hang hinauf, Sessel laufen am Seil um
	var y := 7.0
	for z in [1.5, 12.0]:
		k.solid(0.4, y, 0.4, "metal", 5.0, 0, z)
		k.box(4.4, 0.25, 0.3, "metal", 5.0, y, z)
	k.solid(3.4, 2.6, 2.4, "brandYellow", 5.0, 0, 13.2)
	for s in [-1, 1]:
		k.box(0.05, 0.05, 10.5, "black", 5.0 + s * 2.0, y + 0.28, 6.75)
	for i in 4:
		var c := Node3D.new()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		Kit.box_into(st, Transform3D(Basis(), Vector3(0, -1.1, -0.3)), 0.06, 2.2, 0.06)
		Kit.box_into(st, Transform3D(Basis(), Vector3(0, -2.2, 0)), 1.5, 0.08, 0.6)
		Kit.box_into(st, Transform3D(Basis(Vector3.RIGHT, -0.15), Vector3(0, -1.85, -0.32)), 1.5, 0.6, 0.06)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = Kit.M["brandRed"]
		c.add_child(mi)
		c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		k.root.add_child(c)
		var off := i * 5.25
		k.anims.append(func(_dt: float, t: float) -> void:
			var u := fposmod(t * 0.8 + off, 21.0)
			c.position = Vector3(3.0 if u < 10.5 else 7.0, y + 0.28, 1.5 + (u if u < 10.5 else 21.0 - u))
			c.rotation.y = 0.0 if u < 10.5 else PI)
	k.model("nat_schneemobil", {"scale": 1.0}, -6.0, 0, 2.5, 0.2, true)
	crate(k, -1.0, 1.0, 0.2, "Skikiste", "crate")
	_snowman(k, -8.0, -1.5)
	post_sign(k, ["SKIHÜTTE", "HEISSE SCHOKOLADE · LIFT"], 6.0, "#8a2a24", -12.0, 3.8)
	k.light(0.5, 2.4, -6)
	k.light(-4.0, 2.4, -6)


static func _eisfischer(k: Kit, r: RandomNumberGenerator) -> void:
	# zugefrorener See mit Angellöchern
	k.cyl(8.5, 8.6, 0.05, 40, "ice", 2, 0.0, 1)
	k.collider(2, 1, 6.0, 6.0, 0.0, 0.02)
	for e in [[1.0, 4.5], [4.8, -2.0], [-2.2, -1.2]]:
		k.cyl(0.36, 0.36, 0.02, 18, "water", e[0], 0.05, e[1])
		k.cyl(0.02, 0.03, 1.1, 5, "darkWood", e[0] + 0.55, 0.05, e[1])
		k.part(0.02, 0.02, 0.9, "darkWood", 0, 1.12, 0, e[0] + 0.3, e[1], PI / 2, 0.0)
		k.cyl(0.004, 0.004, 1.0, 4, "black", e[0], 0.1, e[1])
		k.solid(0.4, 0.4, 0.4, "paintA", e[0] + 1.1, 0.05, e[1] + 0.3)
	# zwei Fischerhütten auf Kufen
	for h in [[4.4, 6.0, "wallBlue"], [6.2, -5.0, "barnRed"]]:
		var x: float = h[0]
		var z: float = h[1]
		k.box(3.0, 0.08, 2.8, "plank", x, 0.0, z)
		k.wall("z", x - 1.4, z - 1.3, z + 1.3, 2.2, 0.1, h[2], [{"c": z, "w": 0.95, "y0": 0.0, "y1": 1.95}], false)
		k.wall("z", x + 1.4, z - 1.3, z + 1.3, 2.2, 0.1, h[2], [{"c": z, "w": 0.8, "y0": 1.0, "y1": 1.6}])
		k.wall("x", z - 1.3, x - 1.4, x + 1.4, 2.2, 0.1, h[2])
		k.wall("x", z + 1.3, x - 1.4, x + 1.4, 2.2, 0.1, h[2])
		k.gable(3.4, 0.9, 3.2, "white", x, 2.2, z, 0)
		k.cyl(0.07, 0.07, 1.4, 8, "darkMetal", x + 0.9, 2.3, z - 0.8)
	crate(k, 5.0, 6.6, 0.0, "Fischkiste", "fridge")
	bed(k, 6.6, -5.4)
	k.container(5.2, 0.6, -4.2, "Angelkiste", "workbench", 1, 3)
	k.box(0.5, 0.4, 0.7, "brandYellow", 5.2, 0.08, -4.2)
	k.spawn(4.2, 0.15, 5.4, "crate", 0.6)
	k.spawn(0.0, 0.1, 1.5, "trash", 0.5)
	k.model("nat_schneemobil", {"scale": 1.0}, -6.5, 0, -6.0, 2.5, true)
	post_sign(k, ["EISANGELN", "DÜNNES EIS!"], 6.5, "#2a5a7a", -9.0)
	k.light(4.4, 1.9, 6.0)


# ---------------------------------------------------------------------------
# Sumpf: Bauten auf Pfählen über dem Wasser (Boden darunter ausgehoben, siehe Shape.SUNK)
# ---------------------------------------------------------------------------
# Holzdeck mit Pfählen; Oberkante auf Höhe des Platzes
static func deck(k: Kit, x0: float, x1: float, z0: float, z1: float, depth: float = 4.0) -> void:
	k.box(x1 - x0, 0.14, z1 - z0, "plank", (x0 + x1) / 2.0, -0.08, (z0 + z1) / 2.0)
	k.box(x1 - x0, 0.2, 0.14, "darkWood", (x0 + x1) / 2.0, -0.26, z0 + 0.1)
	k.box(x1 - x0, 0.2, 0.14, "darkWood", (x0 + x1) / 2.0, -0.26, z1 - 0.1)
	var nx := maxi(1, roundi((x1 - x0) / 3.5))
	var nz := maxi(1, roundi((z1 - z0) / 3.5))
	for i in nx + 1:
		for j in nz + 1:
			k.cyl(0.13, 0.15, depth, 8, "darkWood", lerpf(x0 + 0.2, x1 - 0.2, float(i) / nx), -depth - 0.05, lerpf(z0 + 0.2, z1 - 0.2, float(j) / nz))


# Geländer aus Pfosten und zwei Stangen
static func railing(k: Kit, a: Vector2, b: Vector2) -> void:
	var ln := a.distance_to(b)
	var m := maxi(1, roundi(ln / 2.0))
	for i in m + 1:
		var p := a.lerp(b, float(i) / m)
		k.box(0.09, 1.05, 0.09, "darkWood", p.x, 0.05, p.y)
	var c := (a + b) / 2.0
	var ry := -atan2(b.y - a.y, b.x - a.x)
	for y in [0.55, 1.05]:
		k.box(ln, 0.06, 0.07, "darkWood", c.x, y, c.y, ry)
	k.collider(c.x, c.y, ln / 2.0, 0.06, ry, 1.1)


static func _stelzen(k: Kit, r: RandomNumberGenerator) -> void:
	deck(k, -13.5, -2.0, -1.2, 1.2)
	deck(k, -2.0, 9.0, -6.0, 6.0)
	var H := 2.6
	var m: String = _pick(["wallGreen", "wallWood", "wallBlue"], r)
	k.wall("z", 0.4, -5.0, 3.0, H, 0.18, m, [{"c": -1.0, "w": 1.1, "y0": 0.0, "y1": 2.1}, {"c": 1.6, "w": 1.0, "y0": 1.0, "y1": 1.9}, {"c": -3.6, "w": 1.0, "y0": 1.0, "y1": 1.9}])
	k.wall("z", 7.6, -5.0, 3.0, H, 0.18, m, [{"c": -1.0, "w": 1.6, "y0": 1.0, "y1": 1.9}])
	k.wall("x", -5.0, 0.4, 7.6, H, 0.18, m, [{"c": 4.0, "w": 1.0, "y0": 1.0, "y1": 1.9}])
	k.wall("x", 3.0, 0.4, 7.6, H, 0.18, m, [{"c": 5.0, "w": 1.0, "y0": 1.0, "y1": 1.9}])
	k.gable(8.8, 1.9, 9.4, "roofTin", 3.6, H, -1.0, 0)
	k.part(2.6, 0.06, 8.4, "roofTin", -1.0, H - 0.15, -1.0, 0, 0, 0, 0.0)
	for z in [-5.0, 3.0]:
		k.box(0.12, H - 0.1, 0.12, "darkWood", -1.8, 0, z)
	railing(k, Vector2(-1.9, 1.4), Vector2(-1.9, 5.9))
	railing(k, Vector2(-1.9, -1.4), Vector2(-1.9, -5.9))
	railing(k, Vector2(-1.9, 5.9), Vector2(8.9, 5.9))
	bed(k, 6.0, -3.8)
	table(k, 3.0, 1.6)
	chair(k, 3.0, 0.8, 0.0)
	fridge(k, 6.9, 2.3, -PI / 2)
	k.container(1.2, 1.0, -4.4, "Anrichte", "cabinet", 1, 3)
	k.box(1.2, 0.9, 0.5, "wood", 1.2, 0.05, -4.5)
	chair(k, -1.0, 2.4, -PI / 2)
	crate(k, 7.8, 4.8, 0.2, "Reusenkiste", "crate")
	k.spawn(3.0, 0.85, 1.6, "fridge", 0.6)
	k.spawn(4.0, 0.1, 4.6, "trash", 0.5)
	k.model("nat_boot", {"scale": 1.0}, -4.6, -1.62, 4.0, 0.3, false)
	k.light(3.6, 2.3, -1.0)
	k.light(-1.4, 2.2, 0.0)


static func _bootsverleih(k: Kit, r: RandomNumberGenerator) -> void:
	deck(k, -14.5, 0.0, -1.4, 1.4)
	deck(k, 0.0, 6.5, -7.0, 7.0)
	deck(k, 6.5, 12.0, -7.0, -5.0)
	deck(k, 6.5, 12.0, 5.0, 7.0)
	var H := 2.5
	k.wall("z", 1.6, -5.6, -1.0, H, 0.14, "barnRed", [{"c": -3.4, "w": 2.0, "y0": 1.0, "y1": 2.0}], false)
	k.wall("z", 5.6, -5.6, -1.0, H, 0.14, "barnRed")
	k.wall("x", -5.6, 1.6, 5.6, H, 0.14, "barnRed")
	k.wall("x", -1.0, 1.6, 5.6, H, 0.14, "barnRed", [{"c": 3.6, "w": 1.1, "y0": 0.0, "y1": 2.0}], false)
	k.box(5.0, 0.14, 5.6, "roofTin", 3.6, H, -3.3)
	k.box(0.5, 0.08, 2.2, "wood", 1.4, 0.95, -3.4)
	k.container(5.0, 1.0, -4.8, "Spind", "cabinet", 1, 3)
	workbench(k, 5.0, -2.4, 0.0, "Bootswerkstatt")
	if r.randf() < 0.6:
		k.interact(2.0, 1.1, -3.4, {"kind": "shop", "label": "Kasse (Selbstbedienung)"})
	# Rettungsringe und Paddel
	for z in [-4.8, -2.0]:
		var t := TorusMesh.new()
		t.inner_radius = 0.22
		t.outer_radius = 0.38
		k.mesh(t, "brandRed", Transform3D(Basis(Vector3(0, 0, 1), PI / 2.0), Vector3(1.45, 1.6, z)))
	# Boote im Wasser
	k.model("nat_sumpfboot", {"scale": 1.0}, 9.4, -1.72, 0.0, 0.2, true)
	k.model("nat_boot", {"scale": 1.0}, 9.0, -1.62, 3.0, 1.4, false)
	k.model("nat_boot", {"scale": 1.0}, 9.2, -1.62, -3.4, 1.7, false)
	railing(k, Vector2(0.1, 1.6), Vector2(0.1, 6.9))
	railing(k, Vector2(0.1, -1.6), Vector2(0.1, -6.9))
	barrel(k, 5.8, 4.4, "darkMetal")
	crate(k, 4.4, 5.6, 0.3, "Schwimmwesten", "crate")
	k.solid(1.6, 0.45, 0.5, "darkWood", 2.0, 0, 5.8)
	k.spawn(2.0, 0.55, 5.8, "trash", 0.6)
	k.spawn(3.4, 0.1, -2.0, "crate", 0.6)
	k.box(0.12, 3.6, 0.12, "darkWood", -11.0, -0.2, -1.6)
	k.box(0.12, 3.6, 0.12, "darkWood", -11.0, -0.2, -4.0)
	k.sign_text(["BOOTSVERLEIH", "ACHTUNG KROKODILE"], 3.2, 1.2, -11.1, 2.6, -2.8, -PI / 2, {"bg": "#2f4a22"})
	k.light(3.6, 2.2, -3.3)
	k.light(1.0, 2.2, 0.0)


static func _anleger(k: Kit, r: RandomNumberGenerator) -> void:
	deck(k, -13.0, 7.0, -1.1, 1.1)
	deck(k, 3.0, 7.0, -5.0, 5.0)
	k.model("nat_boot", {"scale": 1.0}, 0.0, -1.95, 2.8, 1.35, false)
	k.model("nat_krokodil", {"scale": 1.0}, 8.6, -2.05, 1.5, 0.4, false)
	k.model("nat_krokodil", {"scale": 0.85}, -4.0, -2.0, -3.4, -1.0, false)
	k.solid(1.8, 0.45, 0.5, "darkWood", 5.0, 0, -4.4)
	crate(k, 6.2, 3.8, 0.2, "Angelkiste", "crate")
	barrel(k, 3.8, 4.2, "rust")
	# Laterne
	k.solid(0.14, 3.0, 0.14, "darkWood", 3.3, 0, -1.4)
	k.box(0.7, 0.08, 0.08, "darkWood", 3.6, 2.9, -1.4)
	k.box(0.22, 0.3, 0.22, "lamp", 3.9, 2.55, -1.4)
	k.light(3.9, 2.5, -1.4)
	# Reusen
	for z in [-2.6, -3.4]:
		k.cyl(0.3, 0.35, 0.5, 10, "hay", 6.3, 0.06, z)
	k.container(6.3, 0.6, -3.0, "Fischreuse", "fridge", 1, 2)
	k.spawn(5.0, 0.55, -4.4, "trash", 0.7)
	k.spawn(4.4, 0.1, 2.4, "crate", 0.6)
	k.sign_text(["BADEN", "VERBOTEN"], 1.6, 0.9, 6.92, 1.2, 0.0, -PI / 2, {"bg": "#8a2a1a"})
	k.box(0.08, 1.7, 0.08, "darkWood", 7.0, 0, 0)


static func _tempel(k: Kit, r: RandomNumberGenerator) -> void:
	# überwucherte Stufenpyramide mit Kammer
	for i in 4:
		var w := 15.0 - i * 3.0
		k.solid(w, 0.42, w, "mossstone", 3.0, i * 0.42, 0)
	var Y := 1.68
	# Rampe zur Straße hin, damit man ohne Springen hinaufkommt
	var ramp := Transform3D(Basis(Vector3(0, 0, 1), atan2(Y, 6.0)), Vector3(-2.9, Y / 2.0 - 0.09, 0))
	Kit.box_into(k._st("concrete2"), ramp, 6.4, 0.2, 2.4)
	var cs := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = Vector3(6.4, 0.2, 2.4)
	cs.shape = shp
	cs.transform = ramp
	k.body.add_child(cs)
	for z in [-2.2, 2.2]:
		for x in [0.6, 5.4]:
			k.solid(0.9, 3.0, 0.9, "mossstone", x, Y, z)
			k.box(1.15, 0.3, 1.15, "mossstone", x, Y + 3.0, z)
	k.solid(0.6, 3.0, 4.0, "mossstone", 5.6, Y, 0)
	k.box(7.0, 0.5, 6.4, "mossstone", 3.0, Y + 3.3, 0)
	k.box(5.0, 0.6, 4.6, "mossstone", 3.0, Y + 3.8, 0)
	k.box(3.0, 0.7, 2.8, "mossstone", 3.0, Y + 4.4, 0)
	# Altar mit Truhe
	k.solid(1.0, 0.9, 1.8, "concrete2", 4.4, Y, 0)
	k.container(4.0, Y + 1.0, 0, "Steintruhe", "crate", 2, 4)
	k.box(0.5, 0.35, 0.7, "brandYellow", 4.4, Y + 0.9, 0)
	k.box(0.14, 0.14, 0.14, "lamp", 4.4, Y + 1.25, 0)
	k.light(3.0, Y + 1.8, 0)
	# Säulen, manche umgestürzt, und Köpfe am Weg
	for e in [[-6.5, -8.0, 1.0], [-6.5, 8.0, 0.55], [10.5, -9.0, 0.7], [11.0, 9.5, 1.0]]:
		k.cyl(0.42, 0.5, 4.2 * e[2], 10, "mossstone", e[0], 0, e[1])
		k.circle(e[0], e[1], 0.55, 4.0 * e[2])
	Kit.cyl_into(k._st("mossstone"), Transform3D(Basis(Vector3(0, 1, 0), 0.5) * Basis(Vector3(1, 0, 0), PI / 2.0), Vector3(-7.0, 0.4, 4.8)), 0.42, 0.46, 3.4, 10)
	k.collider(-7.0, 4.8, 0.5, 1.7, 0.5, 0.8)
	for z in [-2.6, 2.6]: # steinerne Wächterköpfe
		k.solid(1.1, 1.7, 1.1, "mossstone", -7.4, 0, z)
		k.box(0.3, 0.6, 0.3, "mossstone", -8.0, 0.65, z)
		for s in [-1, 1]:
			k.box(0.1, 0.2, 0.26, "black", -7.94, 1.15, z + s * 0.28)
		k.box(0.1, 0.12, 0.7, "black", -7.94, 0.35, z)
	for e in [[-5.2, 9.5, 1.6], [9.5, 6.0, 1.3], [-4.8, -5.8, 1.1]]:
		var o := k.model("fern_02", {"height": e[2] * 0.6}, e[0], 0, e[1], e[2], false)
		if o == null:
			break
	k.model("nat_schilf", {"scale": 1.0}, 11.5, 0, 2.0, 0.0, false)
	k.model("nat_krokodil", {"scale": 1.0}, -6.0, 0, -11.0, 1.2, false)
	k.spawn(1.4, Y + 0.1, 0.8, "crate", 0.8)
	k.spawn(-4.0, 0.1, 5.5, "trash", 0.4)
	k.spawn(9.5, 0.1, -4.0, "workbench", 0.4)


# ---------------------------------------------------------------------------
# Küste
# ---------------------------------------------------------------------------
static func _leuchtturm(k: Kit, r: RandomNumberGenerator) -> void:
	k.model("nat_leuchtturm", {"scale": 1.0}, 6.0, -1.0, -5.0, 0.0, false)
	k.circle(6.0, -5.0, 3.0, 17.0)
	# kreisendes Licht: zwei blasse Kegel
	var beam := Node3D.new()
	beam.position = Vector3(6.0, 18.4, -5.0)
	beam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.albedo_color = Color(1.0, 0.92, 0.7, 0.05)
	for s in [-1, 1]:
		var c := CylinderMesh.new()
		c.top_radius = 0.3
		c.bottom_radius = 5.0
		c.height = 60.0
		c.cap_top = false
		c.cap_bottom = false
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.material_override = bm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transform = Transform3D(Basis(Vector3(0, 0, 1), s * PI / 2.0), Vector3(s * 30.5, 0, 0))
		beam.add_child(mi)
	k.root.add_child(beam)
	k.anims.append(func(_dt: float, t: float) -> void: beam.rotation.y = t * 0.7)
	k.light(6.0, 18.0, -5.0)
	# Wärterhaus
	var H := 2.6
	k.box(6.4, 0.08, 6.4, "woodFloor", 3.5, 0, 6)
	k.wall("z", 0.5, 3, 9, H, 0.2, "white", [{"c": 6.0, "w": 1.1, "y0": 0.0, "y1": 2.1}, {"c": 4.0, "w": 0.9, "y0": 1.0, "y1": 1.9}, {"c": 8.0, "w": 0.9, "y0": 1.0, "y1": 1.9}])
	k.wall("z", 6.5, 3, 9, H, 0.2, "white", [{"c": 6.0, "w": 1.4, "y0": 1.0, "y1": 1.9}])
	k.wall("x", 3, 0.5, 6.5, H, 0.2, "white")
	k.wall("x", 9, 0.5, 6.5, H, 0.2, "white", [{"c": 3.5, "w": 1.0, "y0": 1.0, "y1": 1.9}])
	k.gable(7.2, 2.0, 7.2, "roofRed", 3.5, H, 6, 0)
	bed(k, 5.2, 4.2)
	table(k, 4.6, 7.6)
	chair(k, 4.6, 6.8, 0.0)
	k.container(1.2, 1.0, 8.4, "Seekiste", "cabinet", 1, 3)
	k.box(0.7, 0.5, 1.0, "darkWood", 1.2, 0.08, 8.4)
	k.spawn(4.6, 0.85, 7.6, "crate", 0.7)
	k.model("nat_boot", {"scale": 1.0}, -2.6, 0.0, 9.5, 0.6, true)
	crate(k, 0.8, -0.5, 0.3, "Werkzeugkiste", "workbench")
	barrel(k, 9.6, 2.0, "darkMetal")
	k.spawn(9.0, 0.1, -9.0, "trash", 0.5)
	post_sign(k, ["LEUCHTTURM", "KAP ENDLOS"], -8.5, "#8a2a24", -8.5)
	k.light(3.5, 2.3, 6)


static func _strandbar(k: Kit, r: RandomNumberGenerator) -> void:
	# runde Bar mit Strohdach
	k.cyl(4.6, 4.7, 0.10, 24, "plank", 1.5, 0, -3)
	k.collider(1.5, -3, 3.3, 3.3, 0.0, 0.10)
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		k.solid(0.18, 3.0, 0.18, "darkWood", 1.5 + cos(a) * 3.6, 0, -3 + sin(a) * 3.6)
	k.cone(5.4, 2.4, 20, "thatch", 1.5, 4.0, -3)
	k.cyl(5.4, 5.6, 0.25, 20, "thatch", 1.5, 2.65, -3)
	# Tresen
	k.solid(0.6, 1.1, 3.8, "wood", 0.0, 0, -3)
	k.box(0.85, 0.07, 4.1, "plank", 0.0, 1.1, -3)
	k.solid(2.4, 1.1, 0.6, "wood", 1.4, 0, -4.8)
	for z in [-4.4, -3.4, -2.4, -1.4]:
		k.cyl(0.2, 0.2, 0.08, 10, "brandRed", -1.1, 0.75, z)
		k.cyl(0.04, 0.05, 0.75, 6, "darkMetal", -1.1, 0.05, z)
	fridge(k, 3.6, -2.0, -PI / 2, "Bar-Kühlschrank", "fridge")
	k.container(1.4, 1.2, -4.7, "Barschrank", "fridge", 1, 3)
	if r.randf() < 0.7:
		k.interact(0.2, 1.2, -2.2, {"kind": "shop", "label": "Getränke an der Bar", "vending": true})
	k.spawn(0.0, 1.25, -3.8, "fridge", 0.7)
	# Sonnenschirme und Liegen zum Meer hin
	for e in [[7.5, 3.0], [8.5, 7.0], [7.0, -9.0]]:
		k.brk_begin()
		k.model("nat_schirm", {"scale": 1.0}, e[0], 0, e[1], r.randf() * TAU, false)
		k.circle(e[0], e[1], 0.08, 2.0)
		k.brk_end("sign", [[e[0], e[1]]], 0.2, 2.2)
		for s in [-1, 1]:
			k.model("nat_liege", {"scale": 1.0}, e[0] + 0.3, 0, e[1] + s * 1.0, -PI / 2, true)
	k.spawn(8.0, 0.5, 4.0, "trash", 0.6)
	k.model("nat_palme_c", {"scale": 1.0}, -3.0, 0, 5.0, 0.4, false)
	k.circle(-3.0, 5.0, 0.3, 5.0)
	k.model("nat_palme_a", {"scale": 1.0}, 4.5, 0, 10.0, 1.4, false)
	k.circle(3.8, 10.0, 0.3, 5.0)
	# Surfbretter
	for i in 3:
		k.part(0.08, 2.1, 0.5, ["prodB", "prodC", "prodA"][i], 0, 0, 0, 5.6, -5.6 + i * 0.65, 0.0, 0.05)
	crate(k, 4.8, 0.6, 0.2, "Strandkiste", "crate")
	trash_bin(k, -3.4, -6.5)
	post_sign(k, ["STRANDBAR", "KOKOSNUSS · EIS · SCHATTEN"], 8.0, "#1f7a80", -8.5, 4.0)
	k.light(1.5, 2.4, -3)


static func _pier(k: Kit, r: RandomNumberGenerator) -> void:
	# langer Steg weit ins Meer hinaus
	deck(k, -4.0, 40.0, -1.6, 1.6, 7.0)
	deck(k, 40.0, 72.0, -1.6, 1.6, 13.0)
	deck(k, 72.0, 84.0, -6.0, 6.0, 14.0)
	for s in [-1.0, 1.0]:
		railing(k, Vector2(12.0, s * 1.5), Vector2(72.0, s * 1.5))
		railing(k, Vector2(72.1, s * 1.6), Vector2(72.1, s * 5.9))
		railing(k, Vector2(72.1, s * 5.9), Vector2(83.9, s * 5.9))
	railing(k, Vector2(83.9, -5.9), Vector2(83.9, 5.9))
	# Angelpavillon am Ende
	k.wall("z", 80.6, -4.4, 0.0, 2.5, 0.12, "wallBlue", [{"c": -2.2, "w": 1.4, "y0": 1.0, "y1": 1.9}])
	k.wall("x", -4.4, 76.6, 80.6, 2.5, 0.12, "wallBlue")
	k.wall("x", 0.0, 76.6, 80.6, 2.5, 0.12, "wallBlue", [{"c": 77.8, "w": 1.1, "y0": 0.0, "y1": 2.0}], false)
	k.wall("z", 76.6, -4.4, 0.0, 2.5, 0.12, "wallBlue", [{"c": -2.2, "w": 1.0, "y0": 1.0, "y1": 1.9}])
	k.gable(5.0, 1.3, 5.2, "roofRed", 78.6, 2.5, -2.2, 0)
	k.container(80.0, 1.0, -3.8, "Köderschrank", "fridge", 1, 3)
	k.container(77.2, 1.0, -3.8, "Netzkiste", "crate", 2, 4)
	k.box(0.8, 0.8, 0.8, "plank", 77.2, 0.06, -3.8)
	k.solid(1.8, 0.45, 0.5, "darkWood", 79.0, 0, 5.0)
	k.spawn(79.0, 0.55, 5.0, "crate", 0.8)
	k.spawn(82.5, 0.1, -5.0, "workbench", 0.6)
	k.spawn(74.0, 0.1, 3.0, "trash", 0.6)
	var x := 16.0
	while x < 72.0: # Laternen
		k.box(0.09, 2.6, 0.09, "darkMetal", x, 0.05, -1.5)
		k.box(0.2, 0.26, 0.2, "lamp", x, 2.6, -1.5)
		x += 14.0
	k.light(30, 2.5, -1.2)
	k.light(58, 2.5, -1.2)
	k.light(78.5, 2.2, -2.2)
	# am Strand: Kiosk
	k.solid(2.6, 2.4, 2.6, "wallYellow", -1.5, 0, 6.5)
	k.box(3.4, 0.12, 3.6, "brandRed", -1.8, 2.4, 6.5)
	k.box(0.1, 0.8, 1.6, "black", -2.83, 1.1, 6.5)
	k.interact(-3.0, 1.2, 6.5, {"kind": "shop", "label": "Kiosk", "vending": true})
	k.model("nat_boot", {"scale": 1.0}, 7.0, 0, -6.0, 0.8, true)
	trash_bin(k, -3.0, 3.6)
	post_sign(k, ["SEEBRÜCKE", "ANGELN ERLAUBT"], -6.5, "#1f5a80", -6.5)


static func _schiffswrack(k: Kit, r: RandomNumberGenerator) -> void:
	# der Frachter liegt schräg in der Brandung
	var o := k.model("nat_schiff", {"scale": 1.0}, 30.0, -4.0, 2.0, 0.25, false)
	if o:
		o.rotation.z = 0.20
		o.rotation.x = -0.05
	k.collider(30.0, 2.0, 3.3, 12.0, 0.25, 4.0)
	# Strandgut
	crate(k, 6.0, -8.0, 0.4, "Angespülte Kiste", "crate")
	crate(k, 7.6, -5.8, -0.5, "Angespülte Kiste", "cabinet")
	crate(k, 8.8, 9.0, 1.1, "Angespülte Kiste", "fridge")
	for e in [[4.0, 3.0], [9.5, 1.0], [5.2, 11.0], [2.0, -12.0]]:
		barrel(k, e[0], e[1], "rust" if r.randf() < 0.6 else "darkMetal")
	k.solid(6.0, 2.4, 2.4, "paintA", 5.0, -0.25, -13.2, 0.25) # Seecontainer
	k.container(1.9, 1.0, -12.4, "Seecontainer", "workbench", 1, 3)
	for i in 6:
		k.part(0.25, 0.06, 2.2, "darkWood", 0, 0.02, 0, 2.0 + r.randf() * 8.0, -3.0 + r.randf() * 14.0, r.randf() * TAU, 0.0)
	# Rettungsboot mit Lager
	k.model("nat_boot", {"scale": 1.2}, -2.0, 0, 6.0, 0.5, true)
	k.gable(2.4, 1.5, 2.8, "fabric", -3.0, 0.02, -2.5, 0)
	k.interact(-3.0, 0.6, -2.5, {"kind": "bed", "label": "Schlaflager"})
	k.spawn(-1.0, 0.1, -4.5, "crate", 0.7)
	k.spawn(7.0, 0.1, 5.0, "crate", 0.6)
	k.spawn(3.0, 0.1, 8.0, "trash", 0.6)
	k.light(-1.5, 1.2, -1.0)


static func _strandhaus(k: Kit, r: RandomNumberGenerator) -> void:
	var H := 2.7
	var m: String = _pick(["wallBlue", "wallYellow", "white", "wallGreen"], r)
	k.box(8.4, 0.1, 9.4, "plank", 2.6, 0, -1)
	k.wall("z", 0.0, -5, 3, H, 0.2, m, [{"c": -1.0, "w": 1.2, "y0": 0.0, "y1": 2.1}, {"c": 1.4, "w": 1.4, "y0": 0.9, "y1": 2.0}, {"c": -3.4, "w": 1.4, "y0": 0.9, "y1": 2.0}])
	k.wall("z", 6.6, -5, 3, H, 0.2, m, [{"c": -1.0, "w": 3.0, "y0": 0.9, "y1": 2.1}])
	k.wall("x", -5, 0.0, 6.6, H, 0.2, m, [{"c": 3.3, "w": 1.2, "y0": 0.9, "y1": 2.0}])
	k.wall("x", 3, 0.0, 6.6, H, 0.2, m)
	for z in [-5.0, 3.0]:
		for x in [0.0, 6.6]:
			k.box(0.26, H, 0.26, "white", x, 0, z)
	k.gable(8.0, 2.0, 9.6, "roofRed" if r.randf() < 0.5 else "roofTin", 3.3, H, -1, 0)
	# Veranda
	for z in [-5.3, -2.4, 0.4, 3.3]:
		k.box(0.12, H - 0.2, 0.12, "white", -1.4, 0, z)
	k.box(2.0, 0.08, 9.4, "white", -0.6, H - 0.25, -1)
	chair(k, -0.8, 1.6, -PI / 2)
	bed(k, 5.2, -3.8)
	table(k, 3.0, 1.4)
	chair(k, 3.0, 0.6, 0.0)
	chair(k, 3.0, 2.2, PI)
	fridge(k, 5.9, 2.4, -PI / 2)
	k.container(0.8, 1.0, -4.4, "Kommode", "cabinet", 1, 3)
	k.box(1.2, 0.85, 0.5, "white", 0.8, 0.08, -4.6)
	k.spawn(3.0, 0.85, 1.4, "fridge", 0.6)
	# Garten
	k.model("nat_palme_b", {"scale": 0.9}, -4.0, 0, 6.5, 2.0, false)
	k.circle(-4.8, 6.0, 0.3, 5.0)
	for i in 2:
		k.part(0.08, 2.1, 0.5, ["prodC", "prodD"][i], 0, 0, 0, -0.3, 4.0 + i * 0.7, 0.0, 0.04)
	k.model("nat_liege", {"scale": 1.0}, 3.0, 0, 6.5, 0.6, true)
	trash_bin(k, -3.0, -4.5)
	if r.randf() < 0.5:
		crate(k, 7.8, -4.0, 0.2, "Gartenkiste", "workbench")
	k.spawn(8.0, 0.1, 4.0, "trash", 0.4)
	k.light(3.3, 2.4, -1)
	k.light(-0.8, 2.1, -1)
