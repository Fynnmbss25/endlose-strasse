class_name Mods
extends RefCounted
# Mod-Menü: im Spiel „mbss“ tippen. Danach steht es auch im Pausemenü.

const CODE := "mbss"
const TABS := ["Spieler", "Fahrzeug", "Gegenstände", "Reisen", "Welt"]
const SITES := {"gas": "Tankstelle", "dealer": "Autohändler", "motel": "Motel", "diner": "Diner", "store": "Laden", "garage": "Werkstatt", "house": "Wohnhaus", "farm": "Farm", "church": "Kirche",
	"saloon": "Saloon", "junkyard": "Schrottplatz", "mine": "Mine", "radio": "Funkstation", "camp": "Zeltlager", "drivein": "Autokino", "cabin": "Blockhütte", "sawmill": "Sägewerk", "ranger": "Försterei",
	"lodge": "Berghütte", "lookout": "Aussichtspunkt", "geo": "Kraftwerk", "observatory": "Observatorium", "springs": "Heiße Quellen", "station": "Polarstation", "iglu": "Iglu-Dorf", "skihuette": "Skihütte",
	"eisfischer": "Eisangler", "stelzen": "Stelzenhaus", "bootsverleih": "Bootsverleih", "tempel": "Tempelruine", "anleger": "Bootssteg", "leuchtturm": "Leuchtturm", "strandbar": "Strandbar", "pier": "Seebrücke",
	"schiffswrack": "Schiffswrack", "strandhaus": "Strandhaus"}

var g
var free := false # einmal freigeschaltet: Knopf im Pausemenü
var tab := 0
var typed := ""
var wants_open := false
var _before := [] # Ton und Radio vor dem Tippen (M und B sind auch Tasten im Spiel)

var god := false
var needs := false
var ammo := false
var legs := false
var fuel := false
var solid := false
var boost := 1.0
var calm := false # keine Zombies
var clock := false # Uhr angehalten


func _init(main) -> void:
	g = main
	var c := ConfigFile.new()
	if c.load(Synth.SETTINGS_PATH) == OK:
		free = bool(c.get_value("mods", "frei", false))


func key(code: int) -> void:
	var ch := OS.get_keycode_string(code).to_lower()
	if ch.length() != 1:
		return
	if ch == "m" and typed == "":
		_before = [g.audio.muted, g.audio.radio_on, g.audio.station]
	typed += ch
	while typed != "" and not CODE.begins_with(typed):
		typed = typed.substr(1)
	if typed == "":
		return
	if typed == CODE:
		typed = ""
		wants_open = true


func code(t: String) -> void:
	if t.strip_edges().to_lower() == CODE:
		_before = []
		wants_open = true
	else:
		g.ui.show_hint("Unbekannter Code", 2)


func open() -> void:
	wants_open = false
	if g.state not in ["play", "pause"] or g.sleeping >= 0.0 or g.loading:
		return
	if not _before.is_empty(): # was beim Tippen verstellt wurde, wieder zurück
		if g.audio.muted != _before[0]:
			g.audio.set_muted(_before[0])
		if g.audio.station != _before[2]:
			g.audio.station = posmod(_before[2] - 1, Synth.STATIONS.size())
			g.audio.next_station()
		if g.audio.radio_on != _before[1]:
			g.audio.set_radio(_before[1])
		_before = []
	if not free:
		free = true
		var c := ConfigFile.new()
		c.load(Synth.SETTINGS_PATH)
		c.set_value("mods", "frei", true)
		c.save(Synth.SETTINGS_PATH)
	if g.state == "pause":
		g.set_paused(false)
	if g.ui.is_open:
		g.ui.close()
	g.ui._show("mods")


# Neue Fahrt oder anderer Spielstand: alles wieder aus
func reset() -> void:
	god = false
	needs = false
	ammo = false
	legs = false
	fuel = false
	solid = false
	boost = 1.0
	calm = false
	clock = false


func can_world() -> bool:
	return not g.net.active or g.net.is_host


# In jedem Bild
func update() -> void:
	if g.state != "play":
		return
	var s: Survival = g.survival
	if god:
		s.health = 100.0
	if needs:
		s.food = 100.0
		s.water = 100.0
		s.energy = 100.0
	var c: Car = g.car
	var mine: bool = g.mode == "car" and not g.riding
	for v in g.vehicles.values():
		v.boost = boost if v == c and mine else 1.0
	if mine:
		if fuel:
			c.fuel = c.tank
			c.leak = false
			c.overheat = 0.0
		if solid:
			c.engine = 100.0
			for i in 4:
				c.tires[i] = 100.0
	if ammo and g.guns.cur != null and Guns.DATA[g.guns.cur.type].has("mag"):
		g.guns.cur["mag"] = Guns.DATA[g.guns.cur.type].mag
	if calm and (not g.zombies.all.is_empty() or not g.zombies._queue.is_empty()):
		g.zombies.clear()


# ---------------------------------------------------------------------------
# Aktionen
# ---------------------------------------------------------------------------
func _say(t: String) -> void:
	g.ui.show_hint(t, 2.5)


func _heal() -> void:
	for k in ["health", "food", "water", "energy"]:
		g.survival.set(k, 100.0)
	_say("Gesund, satt und ausgeruht")


func _my_car() -> Car:
	if g.net.active and (g.riding or g.net.is_remote(g.car.vid)):
		_say("Das geht nur mit deinem eigenen Fahrzeug")
		return null
	return g.car


func _fix() -> void:
	var c := _my_car()
	if c == null:
		return
	c.engine = 100.0
	c.fuel = c.tank
	c.leak = false
	c.overheat = 0.0
	for i in 4:
		c.tires[i] = 100.0
	g.net.send_vehicle(c, false, false)
	_say("%s ist repariert und vollgetankt" % c.display_name())


func _tune() -> void:
	var c := _my_car()
	if c == null:
		return
	for u in Car.UPGRADES:
		c.set_upgrade(u, c.max_lvl(u))
	c.fuel = c.tank
	g.net.send_vehicle(c, false, false)
	_say("%s ist voll aufgerüstet" % c.display_name())


func give(type: String) -> void:
	var it: Dictionary = Items.new_item(type)
	if Items.ITEMS[type].has("cap"):
		it["fill"] = float(Items.ITEMS[type].cap)
	if Items.ITEMS[type].has("pack"):
		it["amount"] = int(Items.ITEMS[type].pack)
	if Guns.is_gun(type) and Guns.DATA[type].has("mag"):
		it["mag"] = Guns.DATA[type].mag
	if g.give_item(it, true):
		_say("Bekommen: " + Items.ITEMS[type].name)


# Fahrzeug vor die Füße stellen; ist dort kein Platz, auf die Straße
func spawn(type: String) -> Car:
	var at: Vector3 = g.car.global_position if g.mode == "car" else g.player.global_position
	var l: float = Car.TYPES[type].len
	var yaw: float = g._yaw_of(g.car.global_basis) if g.mode == "car" else g.cam_yaw + PI
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var gap: float = l * 0.5 + 3.0 + (g.car.half_len if g.mode == "car" else 0.0)
	var pos := at + fwd * gap
	if not _free_spot(pos, l * 0.5):
		var z := at.z - gap
		for k in 12:
			pos = Vector3(Shape.road_x(z) + 1.8, 0, z)
			if _free_spot(pos, l * 0.5):
				break
			z -= 6.0
		yaw = PI
	var v: Car = g._make_vehicle(type, "b%d_%d" % [int(Time.get_unix_time_from_system()), randi() % 100000])
	v.fuel = v.tank
	v.touched = true
	pos.y = maxf(Shape.ground_height(pos.x, pos.z), pos.y if absf(pos.y - Shape.ground_height(pos.x, pos.z)) < 1.5 else -1e9) + 0.8
	v.place(pos, Basis(Vector3.UP, yaw))
	g.net.send_vehicle(v, true, true)
	g.ui.close()
	_say("%s steht bereit. {enter} = einsteigen" % v.display_name())
	return v


func _free_spot(p: Vector3, r: float) -> bool:
	for v in g.vehicles.values():
		if Vector2(v.global_position.x - p.x, v.global_position.z - p.z).length() < v.half_len + r + 0.3:
			return false
	p.y = Shape.ground_height(p.x, p.z)
	for d in [Vector3.ZERO, Vector3(0, 0, r * 0.7), Vector3(0, 0, -r * 0.7), Vector3(1.2, 0, 0), Vector3(-1.2, 0, 0)]:
		if g._blocked(p + d):
			return false
	return Shape.water_depth(p.x, p.z) < 0.4


# Mit dem Auto an eine andere Stelle der Strecke
func travel(z: float, where: String) -> void:
	if _my_car() == null:
		return
	if g.net.active and g.mode != "car":
		_say("Setz dich dafür in dein Fahrzeug")
		return
	g.ui.close()
	g._rebuild_world(minf(z, 0.0))
	if g.mode == "foot":
		var c: Car = g.car
		g.player.place_at(c.global_position.x + c.half_w + 1.2, c.global_position.z, 0.0)
	g.last_car_pos = g.car.global_position
	g.cur_zone = -1
	g.net.send_vehicle(g.car, false, true)
	_say("Angekommen: " + where)


func _here() -> float:
	return g.car.global_position.z if g.mode == "car" else g.player.global_position.z


func to_biome(zone: int) -> void:
	var z := _here() - 400.0
	var run := 0
	for i in 8000:
		z -= 50.0
		run = run + 1 if Shape.zone_at(Shape.road_x(z), z) == zone else 0
		if run >= 8:
			travel(z, Shape.ZONE_NAMES[zone])
			return
	_say("Nichts gefunden")


func to_site(type: String) -> void:
	var z := _here()
	var i := maxi(0, int(-z / 150.0) - 1)
	for k in 4000:
		var d = Shape.site_def(i + k)
		if d != null and d.type == type and d.zc < z - 40.0:
			travel(d.zc + 14.0, SITES[type])
			return
	_say("Nichts gefunden")


func set_hour(h: float) -> void:
	if can_world():
		g.hours = h
		_say("Es ist jetzt %s Uhr" % g.format_clock(h))


func zombie(kind: String) -> void:
	calm = false
	var dir: Vector3 = g.view_dir() if g.mode == "foot" else g.car.global_basis.z
	dir.y = 0.0
	var p: Vector3 = (g.player.global_position if g.mode == "foot" else g.car.global_position) + dir.normalized() * 12.0
	p.y = Shape.ground_height(p.x, p.z) + 0.3
	g.zombies.add("m%d" % (randi() % 1000000000), kind, p, randf() * TAU, randi() % 4, -99999)


func kill_all() -> void:
	var n := 0
	for z in g.zombies.near(g.player.global_position if g.mode == "foot" else g.car.global_position, 90.0):
		if not z.dead:
			g.zombies.hit(z, 9999.0, Vector3.ZERO)
			n += 1
	_say("%d Zombies erledigt" % n)


# ---------------------------------------------------------------------------
# Fenster
# ---------------------------------------------------------------------------
func render(ui: GameUI) -> void:
	ui._window_head("Mod-Menü", "Hier ist alles erlaubt")
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	for i in TABS.size():
		var b := ui._small(TABS[i], func(): tab = i)
		b.custom_minimum_size = Vector2(130, 36)
		if i != tab:
			b.add_theme_stylebox_override("normal", ui._sb(Color(1, 1, 1, 0.10), 6, 12))
		tabs.add_child(b)
	ui.panel_body.add_child(tabs)
	match tab:
		0:
			_switch(ui, "Unverwundbar", "Nichts kann dich verletzen", god, func(): god = not god)
			_switch(ui, "Kein Hunger, Durst und keine Müdigkeit", "Die Werte bleiben auf 100", needs, func(): needs = not needs)
			_switch(ui, "Unendlich Munition", "Das Magazin wird nie leer", ammo, func(): ammo = not ammo)
			_switch(ui, "Super-Beine", "Doppelt so schnell laufen und viel höher springen", legs, func(): legs = not legs)
			_grid(ui, "Sofort", [["Heilen und satt machen", _heal], ["+ $100", func(): g.money += 100], ["+ $1000", func(): g.money += 1000], ["+ $10000", func(): g.money += 10000]], 4)
		1:
			_switch(ui, "Unendlich Sprit", "Der Tank bleibt voll", fuel, func(): fuel = not fuel)
			_switch(ui, "Unzerstörbares Auto", "Motor und Reifen bleiben heil", solid, func(): solid = not solid)
			_grid(ui, "Turbo: %s" % ("aus" if boost == 1.0 else ("%.1f-fach" % boost).replace(".", ",")), [["Aus", func(): boost = 1.0], ["1,5-fach", func(): boost = 1.5], ["2-fach", func(): boost = 2.0], ["3-fach", func(): boost = 3.0]], 4)
			_grid(ui, "Dein Fahrzeug: " + g.car.display_name(), [["Reparieren und volltanken", _fix], ["Alles aufrüsten", _tune]], 4)
			var l := []
			for t in ui.editor._all_types():
				l.append([Car.TYPES[t].name, spawn.bind(t)])
			_grid(ui, "Fahrzeug herbeirufen", l, 4)
		2:
			for e in [["Vorräte und Werkzeug", GameUI.SHOP], ["Waffen und Munition", GameUI.SHOP_GUNS], ["Autoteile", GameUI.SHOP_PARTS]]:
				_grid(ui, e[0], e[1].map(func(t): return [Items.ITEMS[t].name, give.bind(t)]), 4)
		3:
			var here := _here()
			_grid(ui, "Weiter auf der Strecke", [["1 km", func(): travel(here - 1000.0, "1 km weiter")], ["10 km", func(): travel(here - 10000.0, "10 km weiter")], ["50 km", func(): travel(here - 50000.0, "50 km weiter")], ["Zurück zum Start", func(): travel(0.0, "Start")]], 4)
			var z := []
			for i in Shape.ZONE_NAMES.size():
				z.append([Shape.ZONE_NAMES[i], to_biome.bind(i)])
			_grid(ui, "Nächste Landschaft", z, 4)
			_grid(ui, "Nächster Ort dieser Art", SITES.keys().map(func(t): return [SITES[t], to_site.bind(t)]), 4)
		4:
			if can_world():
				_grid(ui, "Uhrzeit: " + g.format_clock(g.hours), [["Morgen", set_hour.bind(7.0)], ["Mittag", set_hour.bind(12.0)], ["Abend", set_hour.bind(18.5)], ["Nacht", set_hour.bind(23.0)]], 4)
				_switch(ui, "Uhr anhalten", "Die Tageszeit bleibt stehen", clock, func(): clock = not clock)
			else:
				ui.panel_body.add_child(ui._empty_note("Die Uhrzeit kann nur der Gastgeber ändern"))
			_switch(ui, "Keine Zombies", "Alle verschwinden und es kommen keine neuen" + (" (nur für dich)" if g.net.active else ""), calm, func(): calm = not calm)
			_grid(ui, "Zombies", [["Alle in der Nähe erledigen", kill_all]] if g.net.active else [["Alle in der Nähe erledigen", kill_all], ["Zombie herbeirufen", zombie.bind("normal")], ["Schneller Zombie", zombie.bind("runner")], ["Riesen-Zombie", zombie.bind("brute")]], 4)


func _switch(ui: GameUI, title: String, desc: String, on: bool, cb: Callable) -> void:
	var card := ui._card(8)
	var row := HBoxContainer.new()
	card.add_child(row)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 0)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(ui._label(title, 17, Color(1, 0.96, 0.9)))
	tv.add_child(ui._label(desc, 13, Color(1, 1, 1, 0.5)))
	row.add_child(tv)
	var b := ui._small("An" if on else "Aus", cb)
	b.custom_minimum_size.x = 90
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not on:
		b.add_theme_stylebox_override("normal", ui._sb(Color(1, 1, 1, 0.12), 6, 12))
	row.add_child(b)
	ui.panel_body.add_child(card)


func _grid(ui: GameUI, title: String, list: Array, n: int) -> void:
	ui.panel_body.add_child(ui._section(title))
	var gr := GridContainer.new()
	gr.columns = n
	gr.add_theme_constant_override("h_separation", 8)
	gr.add_theme_constant_override("v_separation", 8)
	for e in list:
		var b := ui._small(e[0], e[1])
		b.custom_minimum_size = Vector2(214, 36)
		b.clip_text = true
		gr.add_child(b)
	ui.panel_body.add_child(gr)
