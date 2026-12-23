class_name Car
extends VehicleBody3D
# Fahrbare Fahrzeuge mit echter Fahrphysik und den Spielwerten: Tank, Motor, Reifen, Licht.
# Jedes Fahrzeug hat eigenen Tank, Motor, Reifen, Kofferraum und eigene Upgrades.
# Vorne ist +z, links ist +x (Godot-Konvention für Fahrzeuge).
# Modelle: eigene, mit Blender gebaut (Ordner blender/, Skript autos.py).

const TANK := 25.0 # Tank des Coupés (Grundwert)
const V_MAX_ROAD := 38.0
const V_MAX_OFFROAD := 22.0
const ENGINE_FORCE := 4600.0
const REVERSE_FORCE := 2400.0
const BRAKE := 60.0
const GROUND_Y := -0.12

# Fahrzeugarten. cab: [Länge als Anteil, Mitte z als Anteil] des Fahrgastraums
const TYPES := {
	"coupe": {"name": "Coupé", "model": "auto_coupe", "w": 0.93, "h": 1.33, "len": 4.75, "mass": 1250.0, "force": 4600.0,
		"v_road": 38.0, "v_off": 22.0, "grip_off": 1.6, "tank": 25.0, "trunk": 24, "eco": 1.0,
		"wheel_r": 0.34, "cab": [0.36, -0.07],
		"desc": "Schnell auf der Straße", "price": 380},
	"sedan": {"name": "Limousine", "model": "auto_sedan", "w": 0.90, "h": 1.60, "len": 4.6, "mass": 1450.0, "force": 4100.0,
		"v_road": 33.0, "v_off": 19.0, "grip_off": 1.6, "tank": 30.0, "trunk": 22, "eco": 0.75,
		"wheel_r": 0.36, "cab": [0.42, -0.06],
		"desc": "Gemütlich, aber sehr sparsam", "price": 300},
	"suv": {"name": "Geländewagen", "model": "auto_suv", "w": 0.95, "h": 1.86, "len": 4.6, "mass": 1750.0, "force": 5600.0,
		"v_road": 34.0, "v_off": 29.0, "grip_off": 2.05, "tank": 40.0, "trunk": 30, "eco": 1.2,
		"wheel_r": 0.38, "cab": [0.6, -0.14],
		"desc": "Stark im Gelände, großer Tank", "price": 560},
	"pickup": {"name": "Pickup", "model": "auto_pickup", "w": 0.95, "h": 1.76, "len": 5.2, "mass": 1650.0, "force": 5200.0,
		"v_road": 33.0, "v_off": 25.0, "grip_off": 1.85, "tank": 35.0, "trunk": 40, "eco": 1.1,
		"wheel_r": 0.37, "cab": [0.23, 0.05],
		"desc": "Große Ladefläche", "price": 460},
	"van": {"name": "Transporter", "model": "auto_van", "w": 0.93, "h": 2.06, "len": 4.9, "mass": 1950.0, "force": 5000.0,
		"v_road": 30.0, "v_off": 18.0, "grip_off": 1.55, "tank": 45.0, "trunk": 60, "eco": 1.25,
		"wheel_r": 0.36, "cab": [0.86, -0.04],
		"desc": "Riesiger Laderaum und Tank, aber träge", "price": 520},
	"mini": {"name": "Kleinwagen", "model": "auto_mini", "w": 0.80, "h": 1.53, "len": 3.5, "mass": 900.0, "force": 3000.0,
		"v_road": 29.0, "v_off": 17.0, "grip_off": 1.6, "tank": 18.0, "trunk": 14, "eco": 0.55,
		"wheel_r": 0.29, "cab": [0.55, -0.03],
		"desc": "Winzig und billig, braucht kaum Sprit", "price": 220},
	"kombi": {"name": "Kombi", "model": "auto_kombi", "w": 0.90, "h": 1.62, "len": 4.8, "mass": 1600.0, "force": 4300.0,
		"v_road": 32.0, "v_off": 20.0, "grip_off": 1.65, "tank": 35.0, "trunk": 44, "eco": 0.9,
		"wheel_r": 0.36, "cab": [0.62, -0.14],
		"desc": "Familienauto mit viel Platz fürs Gepäck", "price": 420},
	"cabrio": {"name": "Cabrio", "model": "auto_cabrio", "w": 0.90, "h": 1.28, "len": 4.5, "mass": 1200.0, "force": 4900.0,
		"v_road": 40.0, "v_off": 20.0, "grip_off": 1.6, "tank": 28.0, "trunk": 16, "eco": 1.0,
		"wheel_r": 0.34, "cab": [0.40, -0.02], "bare": true,
		"desc": "Offen und flott, wenig Stauraum", "price": 480},
	"muscle": {"name": "Muscle-Car", "model": "auto_muscle", "w": 0.97, "h": 1.37, "len": 4.95, "mass": 1550.0, "force": 7800.0,
		"v_road": 47.0, "damp": 0.05, "v_off": 22.0, "grip_off": 1.6, "tank": 35.0, "trunk": 20, "eco": 1.6,
		"wheel_r": 0.36, "cab": [0.36, -0.07],
		"desc": "Brutale Kraft und großer Durst", "price": 780},
	"polizei": {"name": "Polizeiwagen", "model": "auto_polizei", "w": 0.90, "h": 1.62, "len": 4.6, "mass": 1550.0, "force": 6600.0,
		"v_road": 44.0, "damp": 0.06, "v_off": 22.0, "grip_off": 1.7, "tank": 35.0, "trunk": 24, "eco": 1.1,
		"wheel_r": 0.36, "cab": [0.42, -0.06],
		"desc": "Schnell, mit Blaulicht (geht mit dem Licht an)", "price": 700},
	"buggy": {"name": "Strandbuggy", "model": "auto_buggy", "w": 0.86, "h": 1.74, "len": 3.8, "mass": 850.0, "force": 4400.0,
		"v_road": 31.0, "v_off": 33.0, "grip_off": 2.3, "tank": 22.0, "trunk": 10, "eco": 0.8,
		"wheel_r": 0.40, "cab": [0.5, -0.05], "wz": 1.13, "track": 0.86,
		"desc": "Fliegt über den Sand, aber kaum Stauraum", "price": 390},
	"monster": {"name": "Monstertruck", "model": "auto_monster", "w": 1.0, "h": 2.31, "len": 5.2, "mass": 2600.0, "force": 10000.0,
		"v_road": 31.0, "v_off": 31.0, "grip_off": 2.4, "tank": 50.0, "trunk": 40, "eco": 1.8,
		"wheel_r": 0.62, "cab": [0.23, 0.05], "lift": 0.55, "track": 1.05,
		"desc": "Rollt über fast alles drüber, säuft wie ein Loch", "price": 980},
	"rettung": {"name": "Rettungswagen", "model": "auto_rettung", "w": 0.93, "h": 2.08, "len": 4.9, "mass": 2100.0, "force": 6400.0,
		"v_road": 37.0, "v_off": 18.0, "grip_off": 1.55, "tank": 45.0, "trunk": 52, "eco": 1.25,
		"wheel_r": 0.36, "cab": [0.86, -0.04],
		"desc": "Schneller Transporter mit Blaulicht", "price": 660},
	"eiswagen": {"name": "Eiswagen", "model": "auto_eiswagen", "w": 0.93, "h": 2.06, "len": 4.9, "mass": 2000.0, "force": 4900.0,
		"v_road": 28.0, "v_off": 17.0, "grip_off": 1.55, "tank": 40.0, "trunk": 56, "eco": 1.15,
		"wheel_r": 0.36, "cab": [0.86, -0.04],
		"desc": "Langsam, viel Laderaum und eine Riesentüte auf dem Dach", "price": 540},
	"taxi": {"name": "Taxi", "model": "auto_taxi", "w": 0.90, "h": 1.62, "len": 4.6, "mass": 1480.0, "force": 4700.0,
		"v_road": 36.0, "v_off": 19.0, "grip_off": 1.6, "tank": 38.0, "trunk": 26, "eco": 0.65,
		"wheel_r": 0.36, "cab": [0.42, -0.06],
		"desc": "Für lange Strecken gebaut: großer Tank, wenig Durst", "price": 440},
	"limo": {"name": "Stretch-Limousine", "model": "auto_limo", "w": 0.92, "h": 1.55, "len": 6.0, "mass": 2300.0, "force": 6800.0,
		"v_road": 38.0, "damp": 0.06, "v_off": 14.0, "grip_off": 1.45, "tank": 50.0, "trunk": 48, "eco": 1.35,
		"wheel_r": 0.36, "cab": [0.62, -0.03], "wz": 2.03, "door": 0.95,
		"desc": "Sechs Meter Luxus mit Bar, im Gelände hoffnungslos", "price": 890},
	"feuerwehr": {"name": "Feuerwehr", "model": "auto_feuerwehr", "w": 1.06, "h": 2.45, "len": 6.4, "mass": 4200.0, "force": 11500.0,
		"v_road": 34.0, "damp": 0.05, "v_off": 21.0, "grip_off": 1.8, "tank": 70.0, "trunk": 80, "eco": 1.7,
		"wheel_r": 0.42, "cab": [0.92, -0.01], "wz": 1.914, "door": 1.9,
		"desc": "Bullig, viel Platz und Blaulicht (geht mit dem Licht an)", "price": 1150},
	"bus": {"name": "Reisebus", "model": "auto_bus", "w": 1.25, "h": 2.92, "len": 10.3, "mass": 7000.0, "force": 15000.0,
		"v_road": 29.0, "damp": 0.03, "v_off": 14.0, "grip_off": 1.6, "tank": 90.0, "trunk": 120, "eco": 2.2,
		"wheel_r": 0.48, "cab": [0.95, 0.0], "wz": 3.016, "door": 4.0, "rare": true,
		"desc": "Rollendes Zuhause mit riesigem Laderaum", "price": 1500},
	"lambo": {"name": "Lamborghini", "model": "auto_lambo", "w": 0.98, "h": 1.13, "len": 4.55, "mass": 1350.0, "force": 10500.0,
		"v_road": 74.0, "damp": 0.02, "v_off": 16.0, "grip": 3.2, "grip_off": 1.5, "tank": 45.0, "trunk": 10, "eco": 1.6,
		"wheel_r": 0.345, "cab": [0.42, -0.03], "rare": true, "range": [2000, 3000],
		"desc": "Extrem selten und mit Abstand das schnellste Auto", "price": 2500},
	"flugzeug": {"name": "Flugzeug", "model": "auto_flugzeug", "w": 0.62, "h": 2.15, "len": 7.0, "mass": 1000.0, "force": 7600.0,
		"v_road": 58.0, "damp": 0.0, "v_off": 40.0, "grip_off": 2.0, "tank": 60.0, "trunk": 16, "eco": 1.5,
		"wheel_r": 0.30, "cab": [0.42, 0.08], "wz": 1.6, "track": 1.13, "lift": 0.35, "bare": true, "fly": true, "rare": true, "range": [5000, 5000],
		"desc": "Fliegt über alles hinweg", "price": 5000},
}

# Fundchancen: Flugzeug 1 %, Bus 10 %, Lamborghini 0,5 %; der Rest verteilt sich auf die übrigen Autos
const COMMON := ["sedan", "sedan", "suv", "suv", "pickup", "pickup", "van", "coupe", "mini", "mini", "kombi", "kombi", "cabrio", "muscle", "polizei", "buggy", "monster", "rettung", "eiswagen", "taxi", "limo", "feuerwehr"]
const P_PLANE := 0.01
const P_BUS := 0.10
const P_LAMBO := 0.005


static func pick_type(x: float) -> String:
	if x < P_PLANE:
		return "flugzeug"
	x -= P_PLANE
	if x < P_BUS:
		return "bus"
	x -= P_BUS
	if x < P_LAMBO:
		return "lambo"
	x = (x - P_LAMBO) / (1.0 - P_PLANE - P_BUS - P_LAMBO)
	return COMMON[clampi(int(x * COMMON.size()), 0, COMMON.size() - 1)]


# Autos, mit denen man eine neue Fahrt beginnen darf: nur die einfachen
static func start_types() -> Array:
	return TYPES.keys().filter(func(t): return TYPES[t].price <= 600)


# Händlerpreis; seltene Fahrzeuge haben feste Grenzen
static func list_price(t: String, mult: float) -> int:
	var p := roundi(TYPES[t].price * mult / 10.0) * 10
	return clampi(p, TYPES[t].range[0], TYPES[t].range[1]) if TYPES[t].has("range") else p

var fly := false # Flugzeug
var water := 0.0 # wie tief die Räder im Wasser stehen
var flooded := false # Motor abgesoffen
var height := 0.0 # Höhe über dem Boden (nur Flugzeug)
var heavy := 1.0 # schwere Fahrzeuge: stärkere Bremsen und Federn
var boost := 1.0 # Turbo aus dem Mod-Menü
var hold := [] # Flug angehalten (Pause): [Tempo, Drehtempo]
var type := "coupe" # vor add_child setzen
var spec: Dictionary
var vid := "" # Kennung zum Speichern
var touched := false # schon benutzt: wird gespeichert
var trunk := Inventory.new(24)
var half_len := 2.375
var half_w := 0.9
var top_y := 1.4

var fuel := 10.0
# Schwierigkeit (von main gesetzt): Spritverbrauch und Reifenverschleiß
static var fuel_mul := 1.0
static var wear_mul := 1.0
# Pannen (nur Hardcore): Spritleck bis zur Reparatur, Überhitzung für einige Sekunden
var leak := false
var overheat := 0.0
var engine := 100.0
var tires := [100.0, 100.0, 100.0, 100.0] # vorne links, vorne rechts, hinten links, hinten rechts
var engine_on := false
var lights := false
var crash := 0.0 # Aufprallstärke für die Verletzung des Fahrers
var impact := 0.0 # Stärke des letzten Aufpralls (Sound/Kamera)
var landing := 0.0
var on_road := true
var speed := 0.0 # vorwärts, m/s
var throttle_in := 0.0
var braking := false
var slip := 0.0
var airborne := false
var distance := 0.0

# ---------------------------------------------------------------------------
# Upgrades: Stufe je Teil, Preis je Stufe und was sie bringt
# ---------------------------------------------------------------------------
const UPGRADES := {
	"motor": {"name": "Motortuning", "prices": [120, 220, 380],
		"desc": ["Mehr Kraft, +11 km/h Spitze", "Noch mehr Kraft, +22 km/h", "Volle Leistung, +33 km/h"]},
	"tank": {"name": "Großer Tank", "prices": [80, 160],
		"desc": ["10 Liter mehr Tank", "20 Liter mehr Tank"]},
	"eco": {"name": "Sparvergaser", "prices": [70, 140],
		"desc": ["15 % weniger Benzinverbrauch", "30 % weniger Benzinverbrauch"]},
	"offroad": {"name": "Geländereifen", "prices": [150],
		"desc": ["Schneller und griffiger im Sand, Reifen nutzen sich abseits der Straße kaum ab"]},
	"armor": {"name": "Rammschutz", "prices": [90, 180],
		"desc": ["Unfälle schaden Motor und Reifen 40 % weniger", "Unfälle schaden 65 % weniger"]},
	"lights": {"name": "Zusatzscheinwerfer", "prices": [50],
		"desc": ["Lichtleiste auf dem Dach: heller und weiter"]},
	"rack": {"name": "Dachgepäckträger", "prices": [100],
		"desc": ["12 Plätze mehr im Kofferraum"]},
}
var upgrades := {} # name -> Stufe
var tank := TANK
var _parts: Node3D
var _roof_lights: Array[SpotLight3D] = []


func lvl(name: String) -> int:
	return int(upgrades.get(name, 0))


func max_lvl(name: String) -> int:
	return UPGRADES[name].prices.size()


func set_upgrade(name: String, level: int) -> void:
	upgrades[name] = clampi(level, 0, max_lvl(name))
	apply_upgrades()


func apply_upgrades() -> void:
	tank = float(spec.tank) + 10.0 * lvl("tank")
	fuel = minf(fuel, tank)
	trunk.capacity = trunk_capacity()
	for h in headlights:
		h.spot_range = 95.0 + 35.0 * lvl("lights")
	_build_parts()


func trunk_capacity() -> int:
	return int(spec.trunk) + 12 * lvl("rack")


func display_name() -> String:
	return spec.name


# Zustand 0..1 aus Motor und Reifen
func condition() -> float:
	var t := 0.0
	for x in tires:
		t += x
	return clampf(engine / 100.0 * 0.6 + t / 400.0 * 0.4, 0.0, 1.0)


# Was ein Autohändler bei Inzahlungnahme zahlt: Grundwert nach Zustand plus ein Teil der Upgrades
func trade_value() -> int:
	var v := float(spec.price) * (0.2 + 0.35 * condition())
	for name in upgrades:
		var prices: Array = UPGRADES[name].prices
		for i in mini(int(upgrades[name]), prices.size()):
			v += prices[i] * 0.3
	v += fuel * 0.5
	return roundi(v / 5.0) * 5


# Dachform aus den Eckpunkten des Modells (Fahrzeug-Koordinaten), einmal je Fahrzeug
var _roof_pts := PackedVector3Array()
static var _roof_known := {}


func _roof_points() -> PackedVector3Array:
	if not _roof_pts.is_empty() or model == null:
		return _roof_pts
	if _roof_known.has(type): # jeder Fahrzeugtyp wird nur einmal vermessen
		_roof_pts = _roof_known[type]
		return _roof_pts
	var inv := transform.affine_inverse() if not is_inside_tree() else global_transform.affine_inverse()
	var stack: Array[Node] = [model]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if not (n is MeshInstance3D) or (n as MeshInstance3D).mesh == null:
			continue
		var mi := n as MeshInstance3D
		var tr := inv * mi.global_transform
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for v in verts:
				var p := tr * v
				# nur die obere Hälfte in der Mitte der Breite ist für das Dach wichtig
				if absf(p.x) < half_w * 0.8 and p.y > (GROUND_Y + top_y) * 0.5:
					_roof_pts.append(p)
	_roof_known[type] = _roof_pts
	return _roof_pts


# Vorder- (y) und Hinterkante (x) der Dachfläche
func _roof_span() -> Vector2:
	var front := -INF
	var back := INF
	for p in _roof_points():
		if absf(p.x) < half_w * 0.5 and p.y > top_y - 0.1:
			front = maxf(front, p.z)
			back = minf(back, p.z)
	if front == -INF: # Notfall: Werte der Fahrzeugart
		var cl: float = float(spec.cab[0]) * spec.len
		var cz: float = float(spec.cab[1]) * spec.len
		return Vector2(cz - cl * 0.4, cz + cl * 0.4)
	return Vector2(back, front)


# Höhe der Karosserie an einer Stelle (höchster Modellpunkt in der Nähe)
func _roof_height(x: float, z: float) -> float:
	# erst eng suchen, dann weiter (große flache Dreiecke haben wenige Eckpunkte)
	for r in [0.12, 0.25, 0.4]:
		var h := -INF
		for p in _roof_points():
			if absf(p.x - x) < r and absf(p.z - z) < r:
				h = maxf(h, p.y)
		if h > -INF:
			return h
	return top_y


# sichtbare Anbauteile
func _build_parts() -> void:
	if _parts:
		_parts.queue_free()
	_roof_lights.clear()
	if fly:
		return # am Flugzeug wirken Teile, sind aber nicht zu sehen
	for w in wheels:
		for c in w.get_children():
			if c.has_meta("offroad"):
				c.queue_free()
	_parts = Node3D.new()
	add_child(_parts)
	var up: float = spec.get("lift", 0.0)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.12, 0.12, 0.13)
	metal.metallic = 0.6
	metal.roughness = 0.45
	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = Color(0.75, 0.75, 0.78)
	chrome.metallic = 1.0
	chrome.roughness = 0.2
	var B := func(size: Vector3, pos: Vector3, mat: Material) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = mat
		mi.position = pos
		_parts.add_child(mi)
	if lvl("armor") > 0:
		# Rammbügel vorne
		var m: Material = chrome if lvl("armor") == 1 else metal
		var fz := half_len + 0.1
		B.call(Vector3(1.6, 0.08, 0.08), Vector3(0, 0.42 + up, fz), m)
		B.call(Vector3(1.3, 0.08, 0.08), Vector3(0, 0.72 + up, fz + 0.02), m)
		for x in [-0.45, 0.45]:
			B.call(Vector3(0.08, 0.4, 0.08), Vector3(x, 0.57 + up, fz), m)
		if lvl("armor") > 1:
			B.call(Vector3(1.5, 0.05, 1.2), Vector3(0, 0.22 + up, half_len - 0.7), metal) # Unterbodenschutz
	# Dachträger und Lichtleiste sitzen auf dem Fahrgastraum
	# Lage und Länge der Dachfläche aus dem Modell, nicht geschätzt
	var on_roof: bool = (lvl("rack") > 0 or lvl("lights") > 0) and not spec.has("bare")
	var span := _roof_span() if on_roof else Vector2(-1, 1)
	var cz: float = (span.x + span.y) / 2.0
	var rl := minf(1.7, (span.y - span.x) * 0.85)
	var rw := half_w * 0.62
	var ry := -INF
	for x in ([-rw, rw] if on_roof else []):
		for z in [cz - rl / 2, cz, cz + rl / 2]:
			ry = maxf(ry, _roof_height(x, z))
	ry += 0.09
	if lvl("rack") > 0 and not spec.has("bare"):
		for x in [-rw, rw]:
			B.call(Vector3(0.05, 0.05, rl), Vector3(x, ry, cz), metal)
		for z in [cz - rl / 2 + 0.05, cz, cz + rl / 2 - 0.05]:
			B.call(Vector3(rw * 2.0 + 0.05, 0.04, 0.05), Vector3(0, ry, z), metal)
		for x in [-rw, rw]:
			for z in [cz - rl / 2 + 0.05, cz + rl / 2 - 0.05]:
				# Füße bis auf das Dach (das Dach ist vorne und hinten oft tiefer)
				var fy := minf(_roof_height(x, z), ry - 0.02)
				B.call(Vector3(0.05, ry - fy, 0.05), Vector3(x, (ry + fy) / 2.0, z), metal)
				B.call(Vector3(0.09, 0.02, 0.12), Vector3(x, fy + 0.01, z), metal)
	if lvl("lights") > 0 and not spec.has("bare"):
		# Lichtleiste vorne auf dem Dach, mit zwei Haltern bis auf das Blech
		var roof := _roof_span()
		var zl: float = roof.y - 0.16
		var bx := minf(0.6, half_w * 0.62)
		var feet := [_roof_height(-bx * 0.75, zl), _roof_height(bx * 0.75, zl)]
		# Leiste über allem, was auf ihrer Linie liegt (z. B. Koffer), Stützen bis zum Untergrund
		var yb: float = -INF
		for k in 7:
			yb = maxf(yb, _roof_height(-bx + bx * k / 3.0, zl))
		yb += 0.12
		if lvl("rack") > 0:
			yb = maxf(yb, ry + 0.06) # auf gleicher Höhe wie der Dachträger
		B.call(Vector3(bx * 2.0, 0.11, 0.11), Vector3(0, yb, zl), metal)
		for i in 2:
			var fx: float = (-1.0 if i == 0 else 1.0) * bx * 0.75
			var fy: float = feet[i]
			var hh: float = yb - fy
			B.call(Vector3(0.05, hh, 0.06), Vector3(fx, fy + hh / 2.0, zl - 0.02), metal) # Stütze
			B.call(Vector3(0.12, 0.025, 0.22), Vector3(fx, fy + 0.012, zl - 0.06), metal) # Fuß auf dem Dach
			B.call(Vector3(0.04, 0.04, 0.2), Vector3(fx, fy + 0.04, zl - 0.12), metal) # Strebe nach hinten
		var nl := 4
		for j in nl:
			var x := -bx * 0.75 + bx * 1.5 * j / float(nl - 1)
			var lamp := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.06
			cm.bottom_radius = 0.06
			cm.height = 0.04
			lamp.mesh = cm
			lamp.material_override = head_mat
			lamp.rotation.x = PI / 2
			lamp.position = Vector3(x, yb, zl + 0.065)
			_parts.add_child(lamp)
		var sl := SpotLight3D.new()
		sl.position = Vector3(0, yb + 0.03, zl + 0.1)
		sl.rotation = Vector3(-0.12, PI, 0)
		sl.spot_range = 150.0
		sl.spot_angle = 40.0
		sl.spot_attenuation = 0.6
		sl.light_energy = 0.0
		sl.light_color = Color(1.0, 0.97, 0.9)
		sl.shadow_enabled = false
		_parts.add_child(sl)
		_roof_lights.append(sl)
	if lvl("offroad") > 0:
		# grobe Stollen: dunkle Ringe außen an den Rädern
		var rub := StandardMaterial3D.new()
		rub.albedo_color = Color(0.05, 0.05, 0.05)
		rub.roughness = 1.0
		for w in wheels:
			var t := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = w.wheel_radius - 0.07
			tm.outer_radius = w.wheel_radius + 0.03
			t.mesh = tm
			t.material_override = rub
			t.rotation.z = PI / 2
			t.position = Vector3(0.06 * signf(w.position.x), 0, 0)
			w.add_child(t)
			t.set_meta("offroad", true)

var wheels: Array[VehicleWheel3D] = []
var headlights: Array[SpotLight3D] = []
var head_mat: StandardMaterial3D
var tail_mat: StandardMaterial3D
var smoke: CPUParticles3D
var dust: CPUParticles3D
static var dust_enabled := true
var model: Node3D
var _prev_vel := Vector3.ZERO
var _burst := 0.0
var _steer := 0.0
var _last_pos := Vector3.ZERO


# Mehrspieler: Fahrzeug wird vom PC eines Mitspielers berechnet, hier nur nachgeführt
var remote := false
var net_ok := false # schon eine Position bekommen?
var _net_pos := Vector3.ZERO
var _net_rot := Quaternion.IDENTITY
var _net_vel := Vector3.ZERO
var _net_ang := Vector3.ZERO
var _net_age := 0.0


# c: [Ort, Drehung, Tempo, Drehtempo, Licht, Bremse, Motor an, Rutschen, Sprit, Motor, Leck, Hitze, Reifen]
func net_state(c: Array) -> void:
	_net_pos = c[0]
	_net_rot = c[1]
	_net_vel = c[2]
	_net_ang = c[3]
	_net_age = 0.0
	lights = c[4]
	braking = c[5]
	engine_on = c[6]
	slip = c[7]
	fuel = c[8]
	engine = c[9]
	leak = c[10]
	overheat = c[11]
	for i in 4:
		tires[i] = c[12][i]
	if not net_ok:
		net_ok = true
		global_transform = Transform3D(Basis(_net_rot), _net_pos)
		reset_physics_interpolation()


# zwischen zwei Meldungen weiterrechnen und Abweichungen sanft ausgleichen
func net_step(delta: float) -> void:
	freeze = true
	collision_layer = 8
	impact = 0.0
	landing = 0.0
	if not net_ok:
		speed = 0.0
		return
	_net_age += delta
	if _net_age > 0.5: # Verbindung hakt: nicht endlos weiterrollen
		_net_vel = _net_vel.move_toward(Vector3.ZERO, 30.0 * delta)
		_net_ang = Vector3.ZERO
	_net_pos += _net_vel * delta
	if _net_ang.length() > 0.001:
		_net_rot = (Quaternion(_net_ang.normalized(), _net_ang.length() * delta) * _net_rot).normalized()
	var k := 1.0 - exp(-delta * 9.0)
	var p := global_position + _net_vel * delta
	if p.distance_to(_net_pos) > 15.0:
		global_transform = Transform3D(Basis(_net_rot), _net_pos)
		reset_physics_interpolation()
	else:
		var q := global_basis.get_rotation_quaternion().slerp(_net_rot, k)
		global_transform = Transform3D(Basis(q), p.lerp(_net_pos, k))
	speed = _net_vel.dot(forward())
	on_road = Shape.dist_to_road(global_position.x, global_position.z) < Shape.ROAD_HALF + 0.5
	airborne = false
	_last_pos = global_position
	_prev_vel = Vector3.ZERO


func _ready() -> void:
	if not TYPES.has(type):
		type = "coupe"
	spec = TYPES[type]
	mass = spec.mass
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.2, 0.1)
	collision_layer = 2
	# Die Spielfigur stößt sich am Auto, schiebt oder schleudert es aber nicht.
	# Autos auf diesem PC stoßen zusammen; die der Mitspieler (Ebene 8) übernimmt ram.gd
	collision_mask = 1 | 2
	can_sleep = false

	# sichtbares Modell in echter Größe; Räder und Lenkrad sind eigene Teile
	model = Models.raw(spec.model)
	model.position.y = GROUND_Y
	add_child(model)
	half_len = spec.len / 2.0
	half_w = spec.w
	fly = spec.has("fly")
	if spec.has("damp"): # weniger Luftwiderstand als die übrigen
		linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
		linear_damp = spec.damp
	heavy = maxf(1.0, mass / 2000.0)
	top_y = GROUND_Y + float(spec.h)

	# Kollision: Unterbau über die ganze Länge, darüber der Fahrgastraum
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(half_w * 1.9, 0.7, spec.len * 0.96)
	cs.shape = box
	cs.position = Vector3(0, 0.6 + float(spec.get("lift", 0.0)), 0)
	add_child(cs)
	var cab: Array = spec.cab
	var cy: float = 0.95 + float(spec.get("lift", 0.0))
	var ch := maxf(0.15, top_y - cy - 0.03)
	var cabin := CollisionShape3D.new()
	var box2 := BoxShape3D.new()
	box2.size = Vector3(half_w * 1.6, ch, float(cab[0]) * spec.len)
	cabin.shape = box2
	cabin.position = Vector3(0, cy + ch / 2.0, float(cab[1]) * spec.len)
	add_child(cabin)

	# Räder: Hinterradantrieb, vorne gelenkt (links = +x)
	var wr: float = spec.wheel_r
	var wx: float = spec.get("track", half_w) - 0.15
	var wz: float = spec.get("wz", spec.len * 0.29)
	var wy := GROUND_Y + 0.16 + wr
	for p in [Vector3(wx, wy, wz), Vector3(-wx, wy, wz), Vector3(wx, wy, -wz), Vector3(-wx, wy, -wz)]:
		var w := VehicleWheel3D.new()
		w.position = p
		w.wheel_radius = wr
		w.wheel_rest_length = 0.16
		w.suspension_travel = 0.2
		w.suspension_stiffness = 55.0
		w.suspension_max_force = 14000.0 * heavy
		w.damping_compression = 1.6
		w.damping_relaxation = 2.2
		w.wheel_friction_slip = 2.4
		w.wheel_roll_influence = 0.15
		w.use_as_steering = p.z > 0.0
		w.use_as_traction = p.z < 0.0
		add_child(w)
		wheels.append(w)

	# Scheinwerfer, Rücklichter
	head_mat = StandardMaterial3D.new()
	head_mat.albedo_color = Color(1, 0.97, 0.9)
	head_mat.emission_enabled = true
	head_mat.emission = Color(1.0, 0.95, 0.8)
	head_mat.emission_energy_multiplier = 0.0
	tail_mat = StandardMaterial3D.new()
	tail_mat.albedo_color = Color(0.5, 0.05, 0.04)
	tail_mat.emission_enabled = true
	tail_mat.emission = Color(1.0, 0.08, 0.05)
	tail_mat.emission_energy_multiplier = 0.0
	for x in [-0.6, 0.6]:
		var l := SpotLight3D.new()
		l.position = Vector3(x, 0.65 + float(spec.get("lift", 0.0)), half_len + 0.06)
		l.rotation = Vector3(-0.09, PI, 0)
		l.spot_range = 95.0
		l.spot_angle = 34.0
		l.spot_attenuation = 0.7
		l.light_energy = 0.0
		l.light_color = Color(1.0, 0.94, 0.8)
		l.shadow_enabled = true
		add_child(l)
		headlights.append(l)

	# Rauch, wenn der Motor schwer beschädigt ist
	smoke = CPUParticles3D.new()
	smoke.emitting = false
	smoke.amount = 40
	smoke.lifetime = 2.2
	smoke.position = Vector3(0, 1.0, half_len - 0.5)
	smoke.direction = Vector3(0, 1, 0)
	smoke.spread = 25.0
	smoke.initial_velocity_min = 0.6
	smoke.initial_velocity_max = 1.3
	smoke.gravity = Vector3(0, 0.4, 0)
	smoke.scale_amount_min = 0.6
	smoke.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 2.6))
	smoke.scale_amount_curve = curve
	smoke.local_coords = false
	var qm := QuadMesh.new()
	qm.size = Vector2(0.8, 0.8)
	var smat := StandardMaterial3D.new()
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.vertex_color_use_as_albedo = true
	var grad := Gradient.new()
	grad.set_color(0, Color(0.55, 0.55, 0.55, 0.5))
	grad.set_color(1, Color(0.55, 0.55, 0.55, 0.0))
	smoke.color_ramp = grad
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var g2 := Gradient.new()
	g2.set_color(0, Color(1, 1, 1, 1))
	g2.set_color(1, Color(1, 1, 1, 0))
	tex.gradient = g2
	smat.albedo_texture = tex
	qm.material = smat
	smoke.mesh = qm
	add_child(smoke)
	# Staubfahne hinter den Hinterrädern (im Sand oder beim Rutschen)
	dust = CPUParticles3D.new()
	dust.emitting = false
	dust.amount = 70
	dust.lifetime = 2.6
	dust.position = Vector3(0, 0.25, half_len - 0.4)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(half_w, 0.1, 0.3)
	dust.direction = Vector3(0, 1, 0.6)
	dust.spread = 35.0
	dust.initial_velocity_min = 0.8
	dust.initial_velocity_max = 2.2
	dust.gravity = Vector3(0, 0.15, 0)
	dust.damping_min = 0.6
	dust.damping_max = 1.2
	dust.scale_amount_min = 1.0
	dust.scale_amount_max = 1.8
	var dc := Curve.new()
	dc.add_point(Vector2(0, 0.5))
	dc.add_point(Vector2(1, 3.2))
	dust.scale_amount_curve = dc
	dust.local_coords = false
	var dq := QuadMesh.new()
	dq.size = Vector2(1.2, 1.2)
	var dmat := smat.duplicate() as StandardMaterial3D
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	dq.material = dmat
	dust.mesh = dq
	var dg := Gradient.new()
	dg.set_color(0, Color(0.78, 0.66, 0.5, 0.0))
	dg.add_point(0.12, Color(0.78, 0.66, 0.5, 0.38))
	dg.set_color(dg.get_point_count() - 1, Color(0.82, 0.72, 0.58, 0.0))
	dust.color_ramp = dg
	add_child(dust)
	paint_model(model, type, paint)
	_use_lamps()
	for n in ["Rad_VL", "Rad_VR", "Rad_HL", "Rad_HR"]:
		var r: Node3D = model.find_child(n, true, false)
		_rims.append([r, r.transform])
	_wheel = model.find_child("Lenkrad", true, false)
	_wheel_base = _wheel.basis
	_prop = model.find_child("Propeller", true, false)
	if _prop: # Propellerkreis, sobald er schnell dreht
		var pm := CylinderMesh.new()
		pm.top_radius = 0.94
		pm.bottom_radius = 0.94
		pm.height = 0.01
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.12, 0.12, 0.13, 0.16)
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_disc = MeshInstance3D.new()
		_disc.mesh = pm
		_disc.material_override = pmat
		_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_disc.position = _prop.position
		_disc.rotation.x = PI / 2.0
		_disc.visible = false
		model.add_child(_disc)
	apply_upgrades()


# Lackfarben zur Auswahl; -1 = Originallack
const PAINTS := [Color("#b8302a"), Color("#c2571f"), Color("#d9a520"), Color("#4a7a3a"), Color("#2f8f86"), Color("#2f62b0"), Color("#1f2f55"), Color("#6a3f8f"), Color("#d982a0"), Color("#e6dfce"), Color("#8b9096"), Color("#24262a")]
const PAINT_NAMES := ["Rot", "Orange", "Gelb", "Grün", "Türkis", "Blau", "Nachtblau", "Lila", "Rosa", "Cremeweiß", "Silber", "Schwarz"]
# Farbe ab Werk
const STOCK := {"coupe": Color("#bf571f"), "sedan": Color("#7d9a86"), "suv": Color("#8f9f6a"), "pickup": Color("#7f3f2c"), "van": Color("#c98a3c"),
	"mini": Color("#6f9fb0"), "kombi": Color("#3f6656"), "cabrio": Color("#d9c9a4"), "muscle": Color("#1c1d21"), "polizei": Color("#20242b"), "buggy": Color("#cf5a22"),
	"monster": Color("#25489a"), "rettung": Color("#e6e2d8"), "eiswagen": Color("#dd8fa6"), "bus": Color("#2b7480"), "lambo": Color("#e2a80c"), "flugzeug": Color("#b5332a"),
	"taxi": Color("#e3b112"), "limo": Color("#15161a"), "feuerwehr": Color("#b3201a")}
var paint := -1


func set_paint(p: int) -> void:
	paint = clampi(p, -1, PAINTS.size() - 1)
	if model:
		paint_model(model, type, paint)
		_use_lamps()


# Werkstoffe nach den Namen aus Blender: Lack mit Staub und Rost, Leder mit Narbung, Glas ...
static func paint_model(n: Node3D, t: String, p: int) -> void:
	var col: Color = PAINTS[p] if p >= 0 else STOCK[t]
	var mine := {}
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name) == "Glas":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if m == null:
				continue
			var name := m.resource_name
			if name == "Lack":
				if not mine.has(name):
					mine[name] = _lacquer(col)
				mi.set_surface_override_material(i, mine[name])
			elif name == "Lack2":
				if _shared.get(name) == null:
					_shared[name] = _lacquer(Color("#e2dccb"))
				mi.set_surface_override_material(i, _shared[name])
			else:
				var key := t + name
				if _shared.get(key) == null:
					_shared[key] = _finish(m.duplicate(), name)
				mi.set_surface_override_material(i, _shared[key])


static var _shared := {} # Werkstoffe, die sich alle Autos teilen
static var _noise := {}


static func noise_tex(freq: float, bump: bool) -> NoiseTexture2D:
	var k := "%s%s" % [freq, bump]
	if not _noise.has(k):
		var f := FastNoiseLite.new()
		f.frequency = freq
		f.fractal_octaves = 4
		var x := NoiseTexture2D.new()
		x.noise = f
		x.seamless = true
		x.width = 256
		x.height = 256
		x.generate_mipmaps = true
		x.as_normal_map = bump
		x.bump_strength = 3.0
		_noise[k] = x
	return _noise[k]


static func _lacquer(col: Color) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://autolack.gdshader")
	sm.set_shader_parameter("paint", col)
	sm.set_shader_parameter("noise", noise_tex(0.02, false))
	return sm


static func _finish(m: StandardMaterial3D, name: String) -> StandardMaterial3D:
	match name:
		"Glas":
			m.albedo_color = Color(0.16, 0.22, 0.21, 0.16)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.04
			m.metallic_specular = 0.8
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"Leder", "Leder2", "Armatur", "Himmel", "Teppich":
			m.normal_enabled = true
			m.normal_texture = noise_tex(0.12, true)
			m.normal_scale = 0.5
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * (3.0 if name == "Teppich" else 6.0)
		"Chrom":
			m.roughness = 0.22
		"Holz":
			m.albedo_texture = noise_tex(0.02, false)
			m.albedo_color = Color(0.72, 0.42, 0.24)
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(0.6, 9.0, 0.6)
	return m


# Scheinwerfer und Rücklichter leuchten mit dem Licht dieses Autos
func _use_lamps() -> void:
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m: Material = mi.mesh.surface_get_material(i)
			if m and m.resource_name == "Scheinwerfer":
				mi.set_surface_override_material(i, head_mat)
			elif m and m.resource_name == "Ruecklicht":
				mi.set_surface_override_material(i, tail_mat)
			elif m and m.resource_name == "Blaulicht":
				if _siren == null:
					_siren = m.duplicate()
					_siren.emission_enabled = true
					_siren.emission = Color(0.1, 0.3, 1.0)
				mi.set_surface_override_material(i, _siren)


var _rims := []
var _wheel: Node3D
var _prop: Node3D
var _disc: MeshInstance3D
var _prop_v := 0.0
var _siren: StandardMaterial3D # Blaulicht
var _wheel_base: Basis
var _roll := 0.0
var wheel_turn := 0.0 # Lenkradwinkel, auch für die Hände in der Ego-Perspektive


# Räder drehen, einschlagen und federn; Lenkrad mitdrehen
func _animate(delta: float) -> void:
	_roll = fmod(_roll + speed * delta / float(spec.wheel_r), TAU)
	wheel_turn = lerpf(wheel_turn, clampf(steering * 4.5, -2.4, 2.4), 1.0 - exp(-delta * 14.0))
	_wheel.basis = _wheel_base * Basis(Vector3.BACK, wheel_turn)
	if _prop:
		_prop_v = move_toward(_prop_v, (34.0 if height > 0.6 or throttle_in > 0.0 or (remote and speed > 3.0) else 16.0) if running else 0.0, delta * 12.0)
		_prop.rotate_object_local(Vector3.BACK, _prop_v * delta)
		_disc.visible = _prop_v > 12.0
	for i in 4:
		var r: Node3D = _rims[i][0]
		var t: Transform3D = _rims[i][1]
		var spin := _roll
		if i >= 2 and braking and absf(speed) > 1.0 and slip > 0.6:
			spin = _roll * 0.2
		var b := Basis(Vector3.RIGHT, spin)
		if i < 2:
			b = Basis(Vector3.UP, wheel_turn / 4.5) * b
		r.basis = b * t.basis
		if not remote and not freeze and wheels[i].is_in_contact():
			var y := clampf(wheels[i].position.y - GROUND_Y - float(spec.wheel_r), -0.10, 0.10)
			r.position.y = lerpf(r.position.y, t.origin.y + y, 1.0 - exp(-delta * 18.0))


# Leute im Auto (von außen durch die Scheiben zu sehen): Liste aus [Aussehen, fährt]
var _people: Node3D
var _people_key := ""


func set_people(list: Array) -> void:
	var k := str(list)
	if k == _people_key:
		return
	_people_key = k
	if _people:
		_people.queue_free()
		_people = null
	if list.is_empty():
		return
	_people = Node3D.new()
	add_child(_people)
	var e: Vector3 = (model.find_child("P_Auge", true, false) as Node3D).position
	for p in list:
		var d := Look.clean(p[0]).duplicate()
		d.hat = 0 # der Hut passt nicht unters Dach
		d.pack = 0
		d.size = 1
		d.build = mini(d.build, 1)
		var f := Look.figure(d)
		f.scale *= 0.62
		f.rotation.y = 0.0
		f.position = Vector3(e.x if p[1] else -e.x, e.y + GROUND_Y - 0.80, e.z - 0.04)
		_people.add_child(f)
		var a := Look.anim_of(f)
		a.play("drive" if p[1] and a.has_animation("drive") else "sit")


var running: bool:
	get:
		return engine_on and fuel > 0.0 and engine > 0.0 and overheat <= 0.0


func forward() -> Vector3:
	return global_transform.basis.z


# Auto auf die rechte Fahrspur stellen
func reset_to_road(z: float) -> void:
	var x := Shape.road_x(z)
	var dir := Vector3(Shape.road_x(z - 1.0) - x, 0.0, -1.0).normalized()
	var pos := Vector3(x + 1.8, Shape.road_y(z) + 0.6, z)
	place(pos, Basis.looking_at(-dir, Vector3.UP))


func place(pos: Vector3, basis_in: Basis) -> void:
	freeze = true
	global_transform = Transform3D(basis_in, pos)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_prev_vel = Vector3.ZERO
	_burst = 0.0
	hold = []
	_last_pos = pos
	set_deferred("freeze", false)


func net_velocity() -> Vector3:
	return _net_vel


func net_spin() -> Vector3:
	return _net_ang


# Auto eines Mitspielers wurde gerammt: gleich mitbewegen, bis seine nächste Meldung kommt
func net_push(dv: Vector3) -> void:
	_net_vel += dv


# Leeres Auto, das ein Mitspieler anschiebt: dorthin gleiten, wo es bei ihm steht
func shift(pos: Vector3, rot: Quaternion, vel: Vector3, spin: Vector3) -> void:
	sleeping = false
	if global_position.distance_to(pos) > 4.0:
		global_position = pos
		reset_physics_interpolation()
	global_basis = Basis(global_basis.get_rotation_quaternion().slerp(rot, 0.5))
	linear_velocity = vel + (pos - global_position) * 6.0
	angular_velocity = spin
	_prev_vel = linear_velocity # kein eigener Schaden, der kommt mit dem Endstand


# Stoß von einem anderen Auto: push = Kraftstoß, at = Stelle ab der Fahrzeugmitte
func ram(push: Vector3, at: Vector3) -> void:
	sleeping = false
	linear_velocity += push / mass
	angular_velocity.y = clampf(angular_velocity.y + at.cross(push).y / Ram._spin_mass(self), -5.0, 5.0)
	_prev_vel = linear_velocity
	_burst += push.length() / mass # zählt als Aufprall: Schaden, Geräusch, Wackeln


# input: {throttle, brake, steer, handbrake}
func drive(input: Dictionary, delta: float) -> void:
	collision_layer = 2
	var fwd := forward()
	speed = linear_velocity.dot(fwd)
	on_road = Shape.dist_to_road(global_position.x, global_position.z) < Shape.ROAD_HALF + 0.5
	var contact := 0
	for w in wheels:
		if w.is_in_contact():
			contact += 1
	airborne = contact == 0

	# Lenkung: bei hoher Geschwindigkeit weniger Einschlag
	var limit := 0.55 / (1.0 + absf(speed) * 0.07)
	_steer = move_toward(_steer, input.get("steer", 0.0) * limit, delta * 2.4)
	steering = _steer

	# Wasser: bremst stark, zu tief säuft der Motor ab
	var gp := global_position
	water = clampf(Shape.WATER_Y - gp.y - GROUND_Y, 0.0, 3.0) if gp.y < Shape.WATER_Y - GROUND_Y and Shape.wet(gp.x, gp.z) >= Shape.WATER_W else 0.0
	flooded = water > (0.75 if not flooded else 0.6) + float(spec.get("lift", 0.0)) + float(spec.wheel_r) * 0.3
	var run := running and not flooded
	var thr: float = input.get("throttle", 0.0) if run else 0.0
	throttle_in = thr
	var brk: float = input.get("brake", 0.0)
	var power := 1.0 if engine >= 40.0 else 0.4 + 0.6 * engine / 40.0
	var flats := 0
	for t in tires:
		if t <= 0.0:
			flats += 1
	if run:
		var eco: float = (1.0 - 0.15 * lvl("eco")) * float(spec.eco)
		fuel = maxf(0.0, fuel - (0.0009 + thr * 0.024 * (0.4 + absf(speed) / 38.0)) * eco * fuel_mul * delta)
		if leak:
			fuel = maxf(0.0, fuel - 0.025 * delta) # tropft beim Fahren raus
	var v_road: float = spec.v_road + 3.0 * lvl("motor")
	var v_off: float = spec.v_off + (7.0 if lvl("offroad") > 0 else 0.0) + 1.5 * lvl("motor")
	var vmax := (v_road if on_road else v_off) * (1.0 - flats * 0.22) * (0.6 + 0.4 * power) * boost
	power *= (1.0 + 0.15 * lvl("motor")) * boost * boost
	var force := 0.0
	var brake_f := 0.0
	if fly:
		height = global_position.y + GROUND_Y - Shape.surface_height(global_position.x, global_position.z)
		_fly(input, delta)
	braking = false
	if thr > 0.0:
		if speed < -0.5:
			brake_f = BRAKE * thr
		else:
			force = float(spec.force) * power * thr * clampf(1.0 - speed / vmax, 0.0, 1.0) if not fly else 0.0
	if brk > 0.0:
		if speed > 0.5:
			brake_f = BRAKE * brk
			braking = true
		elif run:
			force = -REVERSE_FORCE * brk * (1.0 if speed > -8.0 else 0.0)
	# Motorbremse beim Rollen, im Stand festhalten
	if thr == 0.0 and brk == 0.0:
		brake_f = maxf(brake_f, 3.0 if absf(speed) > 2.5 else 30.0)
	engine_force = force
	brake_f *= heavy
	var hand: bool = input.get("handbrake", false) and not (fly and (airborne or speed > 10.0))
	for i in 4:
		var w := wheels[i]
		w.brake = brake_f
		if hand and i >= 2:
			w.brake = 90.0 * heavy
		# platte Reifen greifen schlecht, abseits der Straße rutscht es mehr
		var grip: float = float(spec.get("grip", 2.4)) if on_road else maxf(float(spec.grip_off), 2.1 if lvl("offroad") > 0 else 0.0)
		if tires[i] <= 0.0:
			grip *= 0.45
		if hand and i >= 2:
			grip *= 0.5
		w.wheel_friction_slip = grip
		w.wheel_radius = float(spec.wheel_r) * (1.0 if tires[i] > 0.0 else 0.8)
	# Roll- und Luftwiderstand, Gelände bremst stärker
	var v := linear_velocity
	var drag := v * v.length() * 0.45
	if not on_road and not airborne:
		drag += v * (45.0 if fly else 180.0 * heavy)
	if water > 0.0:
		drag += v * mass * minf(water, 1.6) * 0.95
		angular_velocity *= 1.0 - minf(1.0, water * 1.5 * delta)
	apply_central_force(-drag)
	var side := linear_velocity.dot(global_transform.basis.x)
	slip = clampf(absf(side) / 6.0, 0.0, 1.0)

	# Reifenverschleiß, im Gelände viel stärker
	var moved := global_position.distance_to(_last_pos)
	_last_pos = global_position
	if moved < 5.0 and not (fly and airborne):
		distance += moved
		var wear := moved * (0.00004 if on_road else (0.0004 if lvl("offroad") > 0 else 0.0016)) * wear_mul
		for i in 4:
			if tires[i] > 0.0:
				tires[i] = maxf(0.0, tires[i] - wear * (0.7 + float((i * 37) % 10) / 15.0))

	# Aufprall: plötzlicher Geschwindigkeitsverlust
	impact = 0.0
	landing = 0.0
	var hv := Vector2(linear_velocity.x, linear_velocity.z)
	var hp := Vector2(_prev_vel.x, _prev_vel.z)
	var drop := hp.length() - hv.length()
	if absf(drop) > 0.6: # auch plötzlich schneller: von hinten gerammt
		_burst += absf(drop)
	elif _burst > 0.0:
		impact = _burst
		_burst = 0.0
	if _prev_vel.y < -4.0 and linear_velocity.y > _prev_vel.y + 3.0:
		landing = -_prev_vel.y
	_prev_vel = linear_velocity
	var prot: float = [1.0, 0.6, 0.35][lvl("armor")]
	if impact > 3.0:
		engine = maxf(0.0, engine - (impact - 3.0) * 2.2 * prot)
		if impact > 7.0:
			var i := randi() % 4
			tires[i] = maxf(0.0, tires[i] - impact * 3.0 * prot)
		crash = maxf(crash, impact)
	if landing > 7.0:
		var hard := landing - 7.0
		for i in 4:
			tires[i] = maxf(0.0, tires[i] - hard * 4.0 * prot)
		engine = maxf(0.0, engine - hard * 1.5 * prot)
		crash = maxf(crash, landing * 0.8)


# Flugzeug: Propellerschub, Auftrieb ab etwa 80 km/h und einfache Steuerung.
# In der Luft: Lenken = Kurve, Leertaste = steigen, Shift = sinken, W = Gas, S = langsamer.
const LIFT_V := 21.0
const CEILING := 120.0 # höher über dem Boden geht es nicht


func _fly(input: Dictionary, delta: float) -> void:
	var g: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
	var b := global_transform.basis
	var fwd := b.z
	var v := linear_velocity.dot(fwd)
	var auto: bool = input.get("auto", false)
	var climb: float = 0.0 if auto else clampf((1.0 if input.get("handbrake", false) else 0.0) - (1.0 if input.get("run", false) else 0.0) + float(input.get("pull", 0.0)), -1.0, 1.0)
	var steer: float = 0.0 if auto else input.get("steer", 0.0)
	var thr := throttle_in
	var brk: float = 0.0 if auto else input.get("brake", 0.0)
	if auto and airborne and running: # Fenster offen: Geschwindigkeit und Höhe halten
		thr = clampf((36.0 - v) * 0.2, 0.0, 1.0)
		fuel = maxf(0.0, fuel - 0.012 * delta)
	var vmax: float = spec.v_road + 3.0 * lvl("motor")
	var power := (1.0 if engine >= 40.0 else 0.4 + 0.6 * engine / 40.0) * (1.0 + 0.15 * lvl("motor"))
	apply_central_force(fwd * float(spec.force) * power * thr * clampf(1.0 - v * absf(v) / (vmax * vmax), 0.0, 1.0))
	var lift := clampf(v * absf(v) / (LIFT_V * LIFT_V), 0.0, 1.0)
	if not airborne:
		if climb > 0.0 and v > LIFT_V:
			apply_central_force(Vector3.UP * mass * g * 1.35 * climb)
			angular_velocity = angular_velocity.lerp(-b.x * 0.35, 1.0 - exp(-delta * 4.0))
		return
	var pitch := asin(clampf(fwd.y, -1.0, 1.0))
	var roll := asin(clampf(b.x.y, -1.0, 1.0))
	if b.y.y < 0.0: # auf dem Rücken: auf kürzestem Weg zurückdrehen
		roll = (PI - absf(roll)) * (1.0 if roll >= 0.0 else -1.0)
	var pitch_t := 0.38 * climb if climb > 0.0 else 0.42 * climb
	if height < 14.0: # vor dem Boden flacher werden, damit die Landung sanft ist
		pitch_t = maxf(pitch_t, -lerpf(0.10, 0.42, clampf((height - 2.0) / 12.0, 0.0, 1.0)))
	if height > CEILING:
		pitch_t = minf(pitch_t, -(height - CEILING) * 0.02)
	# zu langsam: erst weniger steigen, dann senkt sich die Nase
	var slow := clampf((LIFT_V * 1.3 - v) / (LIFT_V * 0.3), 0.0, 2.0)
	if slow > 0.0:
		pitch_t = minf(pitch_t, lerpf(0.38, 0.02, slow) if slow < 1.0 else (-0.26 * (slow - 1.0) if height > 3.0 else 0.03))
	var roll_t := -steer * 0.75
	var want := -b.x * (pitch_t - pitch) * 2.6 + fwd * (roll_t - roll) * 3.2 + Vector3.UP * steer * 0.75
	angular_velocity = angular_velocity.lerp(want, (1.0 - exp(-delta * 5.0)) * maxf(lift, 0.25))
	# Auftrieb trägt, der Flug folgt der Nase; steigen kostet Tempo, sinken bringt welches
	apply_central_force(Vector3.UP * mass * g * lift)
	apply_central_force(-fwd * fwd.y * g * 0.7 * mass)
	apply_central_force(-fwd * v * (22.0 + 190.0 * brk))
	linear_velocity = linear_velocity.lerp(fwd * v, (1.0 - exp(-delta * 3.0)) * lift)


func update_visuals(night: float) -> void:
	var on := lights
	for h in headlights:
		h.light_energy = 30.0 if on else 0.0
	for h in _roof_lights:
		h.light_energy = 40.0 if on else 0.0
	head_mat.emission_energy_multiplier = 6.0 if on else 0.0
	tail_mat.emission_energy_multiplier = (5.0 if braking else 0.0) + (2.0 if on else 0.0)
	if _siren:
		_siren.emission_energy_multiplier = (7.0 if fmod(Time.get_ticks_msec() / 1000.0, 0.7) < 0.35 else 0.4) if on else 0.0
	smoke.emitting = engine < 40.0 and engine_on
	var spd := absf(speed) if remote else linear_velocity.length()
	dust.emitting = dust_enabled and spd > 4.0 and (not on_road or slip > 0.35) and (remote or not freeze) and not (fly and global_position.y > Shape.ground_height(global_position.x, global_position.z) + 1.5)
	var dark := engine < 15.0
	smoke.color_ramp.set_color(0, Color(0.18, 0.18, 0.18, 0.6) if dark else Color(0.55, 0.55, 0.55, 0.5))
	_animate(get_process_delta_time())


# Punkte am Auto, an denen man zu Fuß etwas tun kann (in Weltkoordinaten).
# lx: rechts, lz: hinten (wie im alten Spiel)
func interact_points() -> Array:
	var t := global_transform
	var P := func(lx: float, lz: float, kind: String, extra: Dictionary = {}) -> Dictionary:
		var p := t * Vector3(-lx, 0.8, -lz)
		var d := {"x": p.x, "y": p.y, "z": p.z, "kind": kind, "veh": self}
		d.merge(extra)
		return d
	var dx := half_w + 0.25
	var wx := half_w + 0.15
	var wz: float = spec.get("wz", spec.len * 0.29)
	var dz: float = -float(spec.get("door", float(spec.cab[1]) * spec.len))
	return [
		P.call(-dx, dz, "door"), P.call(dx, dz, "door"), P.call(0, half_len + 0.25, "trunk"),
		P.call(wx, half_len * 0.74, "fuelcap"), P.call(0, -half_len - 0.25, "hood"),
		P.call(-wx, -wz, "wheel", {"wheel": 0}), P.call(wx, -wz, "wheel", {"wheel": 1}),
		P.call(-wx, wz, "wheel", {"wheel": 2}), P.call(wx, wz, "wheel", {"wheel": 3}),
	]


# Zustand zum Speichern
func to_dict() -> Dictionary:
	var p := global_position
	return {"id": vid, "type": type, "x": p.x, "y": p.y, "z": p.z, "yaw": atan2(global_basis.z.x, global_basis.z.z),
		"fuel": fuel, "engine": engine, "tires": tires, "lights": lights, "upgrades": upgrades, "trunk": trunk.items, "leak": leak, "paint": paint}


# Werte aus dem Spielstand (Position setzt der Aufrufer)
func from_dict(d: Dictionary) -> void:
	vid = str(d.get("id", vid))
	fuel = float(d.get("fuel", 5.0))
	engine = float(d.get("engine", 100.0))
	var t: Array = d.get("tires", [100.0, 100.0, 100.0, 100.0])
	tires = [float(t[0]), float(t[1]), float(t[2]), float(t[3])]
	lights = bool(d.get("lights", false))
	leak = bool(d.get("leak", false))
	upgrades = {}
	var ups: Dictionary = d.get("upgrades", {})
	for k in ups:
		if UPGRADES.has(k):
			upgrades[k] = clampi(int(ups[k]), 0, max_lvl(k))
	trunk.items = d.get("trunk", [])
	touched = true
	if int(d.get("paint", -1)) != paint:
		set_paint(int(d.get("paint", -1)))
	if spec:
		apply_upgrades()
