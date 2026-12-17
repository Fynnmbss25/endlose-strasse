class_name Items
# Gegenstände: Daten, Beute-Tabellen und 3D-Modelle

# food = Sättigung, water = Durst, energy = Energie, health = Gesundheit
const ITEMS := {
	"water": {"name": "Wasserflasche", "cap": 1, "unit": "L", "price": 3, "desc": "Trinken löscht Durst. An Wasserhähnen auffüllbar."},
	"soda": {"name": "Limonade", "water": 22, "energy": 6, "price": 2, "desc": "Süß und klebrig."},
	"canned": {"name": "Bohnendose", "food": 38, "water": -4, "price": 4, "desc": "Macht lange satt."},
	"choco": {"name": "Schokoriegel", "food": 14, "energy": 6, "price": 2, "desc": "Kleiner Snack."},
	"sandwich": {"name": "Sandwich", "food": 28, "water": -2, "price": 5, "desc": "Frisch belegt, mehr oder weniger."},
	"jerky": {"name": "Trockenfleisch", "food": 22, "water": -8, "price": 3, "desc": "Salzig. Macht durstig."},
	"coffee": {"name": "Kaffeebecher", "energy": 32, "water": 6, "price": 3, "desc": "Kalt, aber hält wach."},
	"medkit": {"name": "Verbandskasten", "health": 45, "price": 20, "desc": "Heilt Verletzungen."},
	"jerry": {"name": "Benzinkanister", "cap": 20, "unit": "L", "price": 15, "desc": "Am Tankdeckel des Autos einfüllen, an Zapfsäulen auffüllen."},
	"repair": {"name": "Werkzeugkasten", "price": 35, "desc": "An der Motorhaube benutzen: repariert den Motor."},
	"tire": {"name": "Ersatzreifen", "price": 40, "desc": "Am kaputten Rad benutzen."},
	"scrap": {"name": "Altmetall", "price": 0, "sell": 4, "desc": "Lässt sich an Tankstellen verkaufen."},
	"cash": {"name": "Geldbündel", "price": 0, "desc": "Wird beim Aufheben eingesteckt."},
	"flashlight": {"name": "Taschenlampe", "price": 12, "desc": "F schaltet sie ein, solange sie im Rucksack ist."},
}

# Farbe des kleinen Symbols in den Listen
const ICON_COLOR := {
	"water": "#6fb7e0", "soda": "#5fbf5a", "canned": "#d0563c", "choco": "#8a3a2a", "sandwich": "#e3c38a",
	"jerky": "#a0683a", "coffee": "#6b4a32", "medkit": "#e04848", "jerry": "#c8402e", "repair": "#3a72c0",
	"tire": "#555555", "scrap": "#9aa0a6", "cash": "#6fae5a", "flashlight": "#e0b020",
}

const LOOT := {
	"fridge": [["water", 4], ["soda", 4], ["sandwich", 2], ["canned", 1], ["coffee", 2]],
	"cabinet": [["canned", 3], ["choco", 2], ["medkit", 1], ["flashlight", 1], ["cash", 2], ["coffee", 1], ["jerky", 2]],
	"register": [["cash", 1]],
	"wreck": [["scrap", 4], ["tire", 1], ["jerry", 1], ["repair", 1], ["water", 1], ["cash", 1]],
	"trash": [["scrap", 2], ["choco", 1], ["soda", 1], ["cash", 1]],
	"crate": [["scrap", 2], ["repair", 1], ["jerry", 2], ["canned", 2], ["water", 2], ["medkit", 1]],
	"workbench": [["repair", 2], ["scrap", 3], ["jerry", 1], ["tire", 1], ["flashlight", 1]],
	"vending": [["soda", 3], ["choco", 3], ["water", 1]],
	"shelf": [["canned", 3], ["choco", 3], ["water", 2], ["jerky", 2], ["coffee", 2], ["soda", 2], ["medkit", 1], ["sandwich", 1]],
}

# Seltenheit: wertvolle Dinge sind selten, werden aber weiter draußen häufiger
const RARITY := {
	"scrap": 0, "water": 0, "soda": 0, "choco": 0,
	"canned": 1, "sandwich": 1, "jerky": 1, "coffee": 1, "cash": 1,
	"jerry": 2, "flashlight": 2, "medkit": 2,
	"repair": 3, "tire": 3,
}
const RARITY_MUL := [1.0, 0.85, 0.6, 0.4]


static func label(it: Dictionary) -> String:
	var d: Dictionary = ITEMS[it.type]
	if d.has("cap"):
		return "%s (%.1f/%d %s)" % [d.name, it.get("fill", 0.0), d.cap, d.unit]
	if it.type == "cash":
		return "%s ($%d)" % [d.name, it.get("amount", 0)]
	return d.name


static func new_item(type: String, r: RandomNumberGenerator = null) -> Dictionary:
	if r == null:
		r = RandomNumberGenerator.new()
		r.randomize()
	var it := {"type": type}
	if type == "water":
		it["fill"] = 1.0 if r.randf() < 0.5 else roundf((0.2 + r.randf() * 0.8) * 10.0) / 10.0
	if type == "jerry":
		it["fill"] = float(roundi(r.randf() * 12.0))
	if type == "cash":
		it["amount"] = 60 + r.randi() % 90 if r.randf() < 0.06 else 5 + r.randi() % 26
	return it


# Würfelt den Inhalt eines Behälters. Hängt vom Weltseed ab: jedes neue Spiel hat andere Beute.
static func roll_loot(table: String, seed_id: String, mn: int, mx: int, luck: float = 0.0) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = ("%s:%d" % [seed_id, Shape.seed_value]).hash()
	var entries := []
	var total := 0.0
	for e in LOOT[table]:
		var rr: int = RARITY.get(e[0], 1)
		var w: float = e[1] * RARITY_MUL[rr] * (1.0 + luck * rr * 0.35)
		entries.append([e[0], w])
		total += w
	var cnt := mn + r.randi() % (mx - mn + 1)
	var out := []
	for k in cnt:
		var x := r.randf() * total
		for e in entries:
			x -= e[1]
			if x <= 0.0:
				out.append(new_item(e[0], r))
				break
	# Glücksfund: ab und zu ein zusätzliches seltenes Teil
	if cnt > 0 and r.randf() < 0.04 + luck * 0.04:
		var rare := ["medkit", "repair", "tire", "jerry", "flashlight"]
		var it := new_item(rare[r.randi() % rare.size()], r)
		if it.type == "jerry":
			it["fill"] = float(10 + roundi(r.randf() * 10.0))
		out.append(it)
	return out


# Glück je nach Entfernung vom Start (z ist negativ in Fahrtrichtung)
static func loot_luck(z: float) -> float:
	return clampf(-z / 20000.0, 0.0, 1.5)


# ---------------------------------------------------------------------------
# Modelle
# ---------------------------------------------------------------------------
const MODEL_ITEMS := {
	"water": ["bottle", {"height": 0.28}],
	"soda": ["soda-can", {"height": 0.13}],
	"canned": ["can", {"height": 0.11}],
	"choco": ["chocolate", {"size": 0.16}],
	"sandwich": ["sandwich", {"size": 0.16}],
	"jerky": ["meat-cooked", {"size": 0.17}],
	"coffee": ["cup-coffee", {"height": 0.13}],
	"tire": ["debris-tire", {"size": 0.66, "rotZ": PI / 2}],
	"jerry": ["metal_jerrycan", {"height": 0.45}],
}
const SCRAP_MODELS := [
	["debris-plate-small-a", {"size": 0.45}], ["debris-bolt", {"size": 0.25}], ["debris-drivetrain-axle", {"size": 0.6}],
	["debris-plate-a", {"size": 0.6}], ["debris-door", {"size": 0.8, "rotZ": PI / 2}], ["debris-bumper", {"size": 0.8}],
]

static var _mats := {}


static func _mat(hex: String, metal: float = 0.0, rough: float = 0.7) -> StandardMaterial3D:
	var key := "%s%f%f" % [hex, metal, rough]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(hex)
		m.metallic = metal
		m.roughness = rough
		_mats[key] = m
	return _mats[key]


static func _box(g: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	g.add_child(mi)


static func _cyl(g: Node3D, r: float, h: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 10
	mi.mesh = c
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	g.add_child(mi)


static func build_model(type: String, seed_n: int = 7) -> Node3D:
	if type == "scrap":
		var e: Array = SCRAP_MODELS[absi(seed_n) % SCRAP_MODELS.size()]
		return Models.fitted(e[0], e[1])
	if MODEL_ITEMS.has(type) and Models.has(MODEL_ITEMS[type][0]):
		return Models.fitted(MODEL_ITEMS[type][0], MODEL_ITEMS[type][1])
	var g := Node3D.new()
	match type:
		"medkit":
			_box(g, Vector3(0.32, 0.12, 0.22), Vector3(0, 0.06, 0), _mat("#eeeeee"))
			_box(g, Vector3(0.12, 0.122, 0.035), Vector3(0, 0.061, 0), _mat("#c42020"))
			_box(g, Vector3(0.035, 0.122, 0.12), Vector3(0, 0.061, 0), _mat("#c42020"))
		"repair":
			_box(g, Vector3(0.46, 0.2, 0.2), Vector3(0, 0.1, 0), _mat("#2a5fb0", 0.4, 0.5))
			_box(g, Vector3(0.46, 0.03, 0.21), Vector3(0, 0.2, 0), _mat("#9aa0a6", 0.7, 0.4))
			_box(g, Vector3(0.2, 0.05, 0.03), Vector3(0, 0.245, 0), _mat("#1b1b1b"))
		"cash":
			_box(g, Vector3(0.15, 0.03, 0.07), Vector3(0, 0.015, 0), _mat("#5c8a4a"))
			_box(g, Vector3(0.02, 0.032, 0.072), Vector3(0, 0.016, 0), _mat("#d9cfa8"))
		"flashlight":
			_cyl(g, 0.025, 0.2, Vector3(0, 0.03, 0), _mat("#1b1b1b"), Vector3(0, 0, PI / 2))
			_cyl(g, 0.038, 0.06, Vector3(0.12, 0.04, 0), _mat("#e0b020"), Vector3(0, 0, PI / 2))
		_:
			_box(g, Vector3(0.2, 0.2, 0.2), Vector3(0, 0.1, 0), _mat("#888888"))
	return g
