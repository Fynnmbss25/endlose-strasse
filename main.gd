extends Node3D
# Endlose Straße – Hauptprogramm: verbindet Welt, Auto, Spielfigur, Überleben, Anzeige und Ton.

const HOURS_PER_SECOND := 1.0 / 30.0 # 1 Spielstunde = 30 Sekunden
const START_HOUR := 7.0
const MAX_EXIT_SPEED := 2.5
const MOUSE_SENS := 0.0022
var SAVE_PATH := Synth.user_file("spielstand.json")
const START_MONEY := 25

var world: World
var sky: SkyCtl
var car: Car
var player: Player
var audio: Synth
var item_mgr: ItemManager
var ui: GameUI
var net: Net
var breaker: Breaker
var guns: Guns
var zombies: Zombies
var hurt_by := "" # Todesursache, solange die letzte Verletzung frisch ist
var hurt_t := 0.0
var riding := false # Mehrspieler: sitzt als Beifahrer im Auto
var cam: Camera3D
var heat: MeshInstance3D
var heat_mat: ShaderMaterial
var flashlight: SpotLight3D
var site_lights: Array[OmniLight3D] = []
var survival := Survival.new()
var backpack := Inventory.new(12)
# Kofferraum des aktuellen Fahrzeugs (jedes Fahrzeug hat seinen eigenen)
var trunk: Inventory:
	get:
		return car.trunk

# Alle Fahrzeuge: car ist das aktuelle (gefahrene oder das, neben dem man steht)
const VEH_SPAWN := 300.0 # Fundfahrzeuge erscheinen in diesem Umkreis
const VEH_DESPAWN := 380.0
const VEH_CHANCE := 0.075 # je Straßenabschnitt (150 m): etwa alle 2 km ein Fahrzeug
var vehicles := {} # Kennung -> Car (in der Welt)
var driven_vid := "" # zuletzt gefahrenes Fahrzeug (für „Zurück zum Auto“)
var vehicle_states := {} # Kennung -> gespeicherter Zustand (benutzt, gerade weit weg)
var veh_timer := 0.0
var cur_zone := -1

var state := "start" # start | play | pause | dead
var mode := "car" # car | foot
var camera_mode := "chase" # im Auto: chase | cockpit
var rams := Ram.new(self) # Zusammenstöße mit Autos der Mitspieler
var cockpit: Cockpit # Innenraum, nur in der Ego-Perspektive vorhanden
var cab_yaw := 0.0 # Umschauen im Auto
var cab_pitch := 0.0
var cab_idle := 0.0 # Sekunden ohne Mausbewegung
var cab_sway := Vector3.ZERO # Kopf wippt bei Gas, Bremse und Kurven
var _cab_vel := Vector3.ZERO
var foot_cam := "first" # zu Fuß: first | third
var cam_yaw := 0.0
var cam_pitch := -0.15
var hours := START_HOUR
var day_count := 1
var odometer := 0.0
var money := START_MONEY
# Schwierigkeit: steigt mit der gefahrenen Strecke, im Hardcore-Modus schneller und stärker
const DANGER_KM := Shape.DANGER_KM # ab hier ist die höchste Gefahrenstufe erreicht
var hardcore := false
var danger_stage := 1
var breakdown_timer := 300.0 # Sekunden Fahrt bis zur nächsten möglichen Panne (nur Hardcore)
var shake := 0.0
var flash_on := false
var sleeping := -1.0 # verbleibende Schlafstunden, -1 = wach
var sleep_real := 0.0 # echte Sekunden seit dem Hinlegen
var blink_timer := 12.0
var blink := 0.0
var warn_timer := 0.0
var save_timer := 60.0
var target = null
var taken := {}
var containers := {}
var loading := true
var autostart := false
var has_save := false
var cam_init := false
var cam_pos := Vector3.ZERO
var cam_look := Vector3.ZERO
var mouse := Vector2.ZERO
var pressed: Array[int] = []
var fade_alpha := 0.0
var last_car_pos := Vector3.ZERO
var _input_now := {}
var preload_list: Array[String] = []

# Testmodus über die Kommandozeile, z. B.: -- shot=bild.png drive=20 seed=5 hours=21 site=3
var test := {}
var test_time := 0.0
var test_done := false
var test_placed := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.split("=")
		test[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Kit.init_materials()
	net = Net.new()
	net.name = "Net"
	net.g = self
	add_child(net)
	# alle Modelle beim Laden vorbereiten, damit es später beim Fahren nicht ruckelt
	for dir in ["res://kenney", "res://models"]:
		for f in DirAccess.get_files_at(dir):
			var fn := f.trim_suffix(".import").trim_suffix(".remap")
			if fn.ends_with(".glb") and not preload_list.has(fn.get_basename()):
				preload_list.append(fn.get_basename())
	sky = SkyCtl.new()
	add_child(sky)
	breaker = Breaker.new()
	breaker.g = self
	add_child(breaker)
	zombies = Zombies.new()
	zombies.g = self
	add_child(zombies)
	guns = Guns.new()
	guns.g = self
	add_child(guns)
	world = World.new()
	world.breaker = breaker
	add_child(world)
	world.site_built.connect(_on_site_built)
	world.site_built.connect(zombies.on_site)
	world.site_removed.connect(func(s): item_mgr.remove_owner(str(s.def.i)))
	world.site_removed.connect(func(s): zombies.remove_site(s.def.i))
	item_mgr = ItemManager.new()
	add_child(item_mgr)
	car = _make_vehicle("coupe", "start")
	car.touched = true
	player = Player.new()
	add_child(player)
	_player_active(false)
	audio = Synth.new()
	add_child(audio)
	cam = Camera3D.new()
	cam.far = 2600.0
	cam.near = 0.08
	cam.fov = 62.0
	add_child(cam)
	cam.make_current()
	# Hitzeflimmern als bildschirmfüllendes Rechteck vor der Kamera
	natur = Natur.new()
	add_child(natur)
	heat = MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(2, 2)
	heat.mesh = hq
	heat_mat = ShaderMaterial.new()
	heat_mat.shader = load("res://heat.gdshader")
	heat.material_override = heat_mat
	heat.custom_aabb = AABB(Vector3(-1e5, -1e5, -1e5), Vector3(2e5, 2e5, 2e5))
	heat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(heat)
	flashlight = SpotLight3D.new()
	flashlight.light_color = Color("#fff4e0")
	flashlight.spot_range = 28.0
	flashlight.spot_angle = 26.0
	flashlight.light_energy = 0.0
	flashlight.shadow_enabled = true
	add_child(flashlight)
	for i in 2:
		var l := OmniLight3D.new()
		l.light_color = Color("#fff0d0")
		l.omni_range = 26.0
		l.light_energy = 0.0
		l.shadow_enabled = i == 0
		add_child(l)
		site_lights.append(l)
	mods = Mods.new(self)
	pad = Pad.new(self)
	ui = GameUI.new()
	ui.g = self
	pad.ui = ui
	add_child(ui)
	add_child(pad)
	# Kamera, Lampen und Berge werden in jedem Bild aus schon interpolierten
	# Positionen gesetzt. Eine zweite Interpolation würde sie nachziehen lassen
	# und beim Fahren ruckeln.
	for n in [cam, flashlight] + site_lights:
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if sky.mountains:
		sky.mountains.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if test.is_empty():
		var cfg := ConfigFile.new()
		if cfg.load(Synth.SETTINGS_PATH) == OK and bool(cfg.get_value("anzeige", "vollbild", false)):
			set_fullscreen(true)
	Gfx.load_settings()
	if test.has("gfx"):
		Gfx.set_preset(int(test.gfx))
	# Einzelne Grafikschalter für Messungen, z. B. -- gfx=2 ssao=0 aa=0 heat=0
	if test.has("ssao"): Gfx.ssao = test.ssao == "1"
	if test.has("heat"): Gfx.heat = test.heat == "1"
	if test.has("glow"): Gfx.glow = test.glow == "1"
	if test.has("clouds"): Gfx.clouds = test.clouds == "1"
	if test.has("dust"): Gfx.dust = test.dust == "1"
	if test.has("aa"): Gfx.aa = int(test.aa)
	if test.has("shadows"): Gfx.shadows = int(test.shadows)
	Gfx.apply(get_viewport(), sky)

	if test.has("seed"):
		Shape.set_seed(int(test.seed))
		_new_game_state()
		if test.has("hc"):
			apply_mode(test.hc == "1")
			ui.pick_hardcore = hardcore
			ui._update_mode_button()
		if test.has("km"):
			odometer = float(test.km) * 1000.0
			danger_stage = stage()
		if test.has("site"):
			_rebuild_world(Shape.site_def(int(test.site)).zc)
		if test.has("veh"):
			# veh=Fahrzeugart: mit Lichtleiste und Dachträger, zum Ansehen der Anbauteile
			_reset_vehicles(str(test.veh), {})
			car.upgrades = {"lights": 1, "rack": 1, "armor": 1}
			car.apply_upgrades()
			_rebuild_world(-200.0)
		if test.has("zone"):
			# mitten in die erste Strecke dieser Landschaftszone setzen
			var want := int(test.zone)
			var zz := 0.0
			var run := 0
			while zz > -80000.0:
				zz -= 50.0
				run = run + 1 if Shape.zone_at(Shape.road_x(zz), zz) == want else 0
				if run >= 8:
					break
			_rebuild_world(zz)
		if test.has("dealer"):
			# vor den ersten Autohändler setzen
			for i in range(3, 4000):
				var sd = Shape.site_def(i)
				if sd != null and sd.type == "dealer":
					test["_dealer_i"] = i
					_rebuild_world(sd.zc + 30.0)
					break
	else:
		has_save = load_game()
		if not has_save:
			new_game()
	if has_save:
		var hh := int(hours)
		ui.set_save_info("Gespeichert: Tag %d  ·  %02d:%02d Uhr  ·  %.1f km  ·  %s" % [day_count, hh, int((hours - hh) * 60.0), odometer / 1000.0, car.display_name()] + ("  ·  HARDCORE" if hardcore else ""))
		ui.btn_new.text = "Neues Spiel"
	else:
		ui.btn_continue.visible = false
		ui.btn_new.text = "Losfahren"
		ui.style_mbutton(ui.btn_new, true)
	if test.has("hours"):
		hours = float(test.hours)


# ---------------------------------------------------------------------------
# Spielstart, Pause, Speichern
# ---------------------------------------------------------------------------
func _new_game_state() -> void:
	mods.reset()
	hours = START_HOUR
	day_count = 1
	odometer = 0.0
	money = START_MONEY
	survival.reset()
	breaker.reset()
	_reset_vehicles(ui.editor.start_type, {"paint": ui.editor.paint})
	driven_vid = car.vid
	backpack.items =[{"type": "water", "fill": 1.0}, {"type": "choco"}]
	trunk.items = [{"type": "jerry", "fill": 5.0}, {"type": "tire"}, {"type": "canned"}, {"type": "bat"}]
	car.fuel = 10.0
	car.engine = 100.0
	car.tires = [100.0, 100.0, 100.0, 100.0]
	car.lights = false
	car.upgrades = {}
	car.apply_upgrades()
	trunk.capacity = car.trunk_capacity()
	taken.clear()
	containers.clear()
	flash_on = false
	mode = "car"
	_player_active(false)
	item_mgr.clear_all(false)
	_rebuild_world(0.0)


# 0 am Start bis 1 bei voller Härte
func danger() -> float:
	return clampf(odometer / 1000.0 / (DANGER_KM * (0.6 if hardcore else 1.0)), 0.0, 1.0)


# Gefahr an einer Stelle der Straße: bestimmt Beute und Fundfahrzeuge. Hängt nur vom Ort ab,
# damit im Mehrspieler alle dasselbe finden
func danger_at(z: float) -> float:
	return clampf(-z / 1000.0 / (DANGER_KM * (0.6 if hardcore else 1.0)), 0.0, 1.0)


# Gefahrenstufe 1 bis 10
func stage() -> int:
	return 1 + int(danger() * 9.0)


# Faktor für einen Spielwert: wächst mit der Strecke um extra, im Hardcore zusätzlich mal hc
func hard_mul(extra: float, hc: float = 1.0) -> float:
	return (1.0 + extra * danger()) * (hc if hardcore else 1.0)


func price_mul() -> float:
	return hard_mul(0.6, 1.3)


# Neues Spiel im gewählten Modus ausstatten
func apply_mode(hc: bool) -> void:
	hardcore = hc
	danger_stage = 1
	breakdown_timer = _next_breakdown_time()
	if Shape.hardcore != hc:
		# im Hardcore stehen weniger Gebäude: Welt neu aufbauen
		Shape.set_hardcore(hc)
		_rebuild_world(car.global_position.z)
	if hc:
		money = 10
		car.fuel = 7.0
		trunk.items = [{"type": "jerry", "fill": 2.0}, {"type": "canned"}]
		backpack.items = [{"type": "water", "fill": 0.6}]


func new_game() -> void:
	if not test.has("seed"):
		Shape.set_seed(randi())
	_new_game_state()
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func _rebuild_world(car_z: float) -> void:
	sleeping = -1.0
	blink = 0.0
	fade_alpha = 0.0
	world.clear()
	zombies.clear()
	item_mgr.clear_all(true)
	car.reset_to_road(car_z)
	car.freeze = true
	loading = true
	cam_init = false


func start_game(fresh: bool) -> void:
	if state != "start" or autostart:
		return
	if fresh and (has_save or car.type != ui.editor.start_type):
		new_game()
		apply_mode(ui.pick_hardcore)
		has_save = false
		ui.btn_continue.visible = false
		ui.set_save_info("")
		autostart = true
		return
	if fresh:
		apply_mode(ui.pick_hardcore)
	if loading:
		# Welt lädt noch: losfahren, sobald sie fertig ist (statt den Klick zu verschlucken)
		autostart = true
		return
	_begin()


func _begin() -> void:
	state = "play"
	ui.start_menu.visible = false
	ui.hud.visible = true
	if net.active and not net.is_host:
		ui.show_hint("Du bist bei %s dabei. {inv} = Inventar, {pause} = Menü" % net.names.get(1, "?"), 6)
		goto_friend(1)
		return
	if mode == "car":
		car.engine_on = true
		ui.show_hint("Gute Fahrt! Die erste Tankstelle kommt gleich. {enter} = Aussteigen, {inv} = Inventar", 7)


func set_paused(p: bool) -> void:
	if state != "play" and state != "pause":
		return
	state = "pause" if p else "play"
	ui.pause_menu.visible = p
	audio.set_paused(p)
	if p:
		save_game()


func quit_game() -> void:
	save_game()
	await net.say_goodbye()
	get_tree().quit()


func restart_after_death() -> void:
	if net.active:
		return # hier hilft nur ein Verbandskasten, siehe dead_button
	ui.dead_menu.visible = false
	audio.set_paused(false)
	var hc := hardcore
	new_game()
	apply_mode(hc)
	state = "start"
	autostart = true


# Nach dem Umkippen: Aufstehen kostet einen Verbandskasten.
# Hat man keinen, muss im Mehrspieler ein Mitspieler einen bringen; allein ist die Fahrt zu Ende.
const SAFE_AFTER := 4.0 # so lange kann einem nach dem Aufstehen nichts passieren
var safe_t := 0.0
var pad: Pad
var mods: Mods
var orbit := Vector2.ZERO # Umsehen mit der Außenkamera
var died_in_net := false


func can_revive() -> bool:
	return backpack.has("medkit") and (net.active or died_in_net or not hardcore)


func _nobody_awake() -> bool:
	for id in net.remotes:
		if net.remotes[id].have_data and not net.remotes[id].dead:
			return false
	return true


func dead_button() -> void:
	if state != "dead":
		return
	if can_revive():
		backpack.remove(backpack.items.filter(func(it): return it.type == "medkit")[0])
		_stand_up("Mit dem Verbandskasten wieder auf die Beine gekommen")
	elif died_in_net:
		if _nobody_awake():
			_stand_up("Du bist von allein wieder aufgewacht")
	else:
		restart_after_death()


# Ein Mitspieler hat geholfen
func revived(who: String) -> void:
	if state == "dead":
		_stand_up("%s hat dich mit einem Verbandskasten gerettet" % who)


func _stand_up(text: String) -> void:
	ui.dead_menu.visible = false
	ui.hud.visible = true
	audio.set_paused(false)
	survival.health = 50.0
	survival.food = maxf(survival.food, 45.0)
	survival.water = maxf(survival.water, 45.0)
	survival.energy = maxf(survival.energy, 45.0)
	hurt_by = ""
	hurt_t = 0.0
	car.crash = 0.0
	safe_t = SAFE_AFTER
	died_in_net = false
	state = "play"
	last_car_pos = car.global_position
	save_game()
	ui.show_hint(text, 5)


# Text und Knöpfe des Endbildschirms; ändert sich, wenn Mitspieler umkippen oder gehen
func _update_dead_menu() -> void:
	var n: int = backpack.items.filter(func(it): return it.type == "medkit").size()
	var t := ""
	var b := "Neue Fahrt beginnen"
	var on := true
	if can_revive():
		b = "Mit Verbandskasten aufstehen (%d übrig)" % n
		t = "Du hast einen Verbandskasten dabei und kannst hier wieder aufstehen."
	elif died_in_net:
		on = _nobody_awake()
		b = "Aufwachen" if on else "Warte auf einen Verbandskasten …"
		t = "Niemand ist mehr wach. Du kommst von allein wieder zu dir." if on else "Zum Aufstehen brauchst du einen Verbandskasten. Ein Mitspieler kann einen zu dir bringen und dich verarzten. Dein Rucksack liegt neben dir."
	else:
		t = "Hardcore: Hier hilft auch kein Verbandskasten." if hardcore else "Mit einem Verbandskasten im Rucksack hättest du wieder aufstehen können."
	if not died_in_net:
		t += "\n\nDu bist %.1f km weit gekommen, hast %d Tag%s überlebt und Gefahrenstufe %d erreicht.%s" % [odometer / 1000.0, day_count, "" if day_count == 1 else "e", stage(), "\nHardcore-Modus" if hardcore else ""]
	if ui.dead_stats.text != t:
		ui.dead_stats.text = t
	if ui.btn_dead.text != b:
		ui.btn_dead.text = b
	ui.btn_dead.disabled = not on
	ui.btn_dead.modulate.a = 1.0 if on else 0.45
	ui.btn_dead2.visible = not died_in_net and can_revive()


func die(reason: String) -> void:
	state = "dead"
	died_in_net = net.active
	sleeping = -1.0
	ui.close()
	if net.active:
		net.set_sleep(false)
		if mode == "car":
			_leave_car()
		if not can_revive():
			for it in backpack.items.duplicate():
				var a := randf() * TAU
				_net_drop(it, player.global_position + Vector3(0, 1.0, 0), Vector3(cos(a) * 1.5, 1.5, sin(a) * 1.5))
			backpack.items.clear()
	elif not can_revive() and FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	ui.dead_reason.text = reason
	_update_dead_menu()
	ui.dead_menu.visible = true
	ui.hud.visible = false
	audio.set_paused(true)


func _yaw_of(b: Basis) -> float:
	var f := b.z
	return atan2(f.x, f.z)


func save_game() -> void:
	if net.active and not net.is_host:
		net._send_record() # Gäste: der Stand liegt beim Gastgeber, der eigene Spielstand bleibt unberührt
		return
	if state == "dead" or test.has("seed") or loading:
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_save_dict()))


func _save_dict() -> Dictionary:
	# alle benutzten Fahrzeuge außer dem aktuellen
	var others := []
	for vid in vehicles:
		var v: Car = vehicles[vid]
		if v != car and v.touched:
			others.append(v.to_dict())
	for vid in vehicle_states:
		others.append(vehicle_states[vid])
	return {
		"v": 3, "seed": Shape.seed_value, "old_segs": Shape.old_segs, "hours": hours, "day": day_count, "odometer": odometer, "money": money, "mode": mode, "hardcore": hardcore,
		"survival": survival.to_dict(),
		"car": car.to_dict(), "vehicles": others, "driven": driven_vid,
		"player": {"x": player.global_position.x, "z": player.global_position.z, "yaw": cam_yaw},
		"backpack": backpack.items, "trunk": trunk.items, "taken": taken.keys(), "containers": containers,
		"dropped": item_mgr.dropped_list(), "radio": audio.radio_on, "radio_station": audio.station, "radio_volume": audio.volume_i,
		"players": net.records, "broken": breaker.broken.keys(),
	}


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(data) != TYPE_DICTIONARY or int(data.get("v", 0)) != 3:
		return false
	_apply_save(data)
	net.records = data.get("players", {})
	return true


# Spielstand von vor den neuen Landschaften: bis kurz hinter die weiteste Stelle bleibt alles beim Alten
func _segs_before(data: Dictionary) -> int:
	var far := minf(float(data.car.z), float(data.get("player", {}).get("z", 0.0)))
	for d in data.get("vehicles", []):
		far = minf(far, float(d.z))
	return floori(maxf(-far, 0.0) / Shape.BIOME_LEN) + 1


func _apply_save(data: Dictionary) -> void:
	Shape.set_seed(int(data.seed))
	Shape.old_segs = int(data.old_segs) if data.has("old_segs") else _segs_before(data)
	hours = data.hours
	day_count = int(data.day)
	odometer = data.odometer
	money = int(data.money)
	hardcore = bool(data.get("hardcore", false))
	Shape.set_hardcore(hardcore)
	danger_stage = stage()
	survival.from_dict(data.survival)
	backpack.items = data.backpack
	taken.clear()
	for id in data.taken:
		taken[id] = true
	containers = data.containers
	breaker.reset(data.get("broken", []))
	var c: Dictionary = data.car
	if not c.has("id"): # Spielstand von vor den Fundfahrzeugen
		c["id"] = "start"
		c["type"] = "coupe"
	if not c.has("trunk"):
		c["trunk"] = data.get("trunk", [])
	_reset_vehicles(str(c.get("type", "coupe")), c)
	for d in data.get("vehicles", []):
		vehicle_states[str(d.id)] = d
	driven_vid = str(data.get("driven", car.vid))
	audio.radio_on = data.get("radio", false)
	audio.station = clampi(int(data.get("radio_station", 0)), 0, Synth.STATIONS.size() - 1)
	audio.volume_i = clampi(int(data.get("radio_volume", 2)), 0, Synth.VOLUMES.size() - 1)
	_rebuild_world(c.z)
	car.global_transform = Transform3D(Basis(Vector3.UP, c.yaw), Vector3(c.x, Shape.ground_height(c.x, c.z) + 0.6, c.z))
	mode = data.mode
	if mode == "foot":
		_player_active(true)
		player.place_at(data.player.x, data.player.z, data.player.yaw)
		cam_yaw = data.player.yaw
	for d in data.get("dropped", []):
		# nie unter dem Boden (falls sich das Gelände seit dem Speichern geändert hat)
		var dy := maxf(float(d.y), Shape.ground_height(d.x, d.z) + 0.3)
		item_mgr.spawn(d.id, d.item, Vector3(d.x, dy, d.z), d.yaw, "dropped")


func _on_site_built(site: Dictionary) -> void:
	for sp in site.spawns:
		if taken.has(sp.id):
			continue
		var r := RandomNumberGenerator.new()
		r.seed = ("%s:%d" % [sp.id, Shape.seed_value]).hash() + 1
		# weiter draußen (und im Hardcore) liegt weniger herum
		if r.randf() > sp.chance * (1.0 - 0.65 * danger_at(sp.z)) * (0.6 if hardcore else 1.0):
			continue
		var got := Items.roll_loot(sp.table, sp.id, 1, 1, Items.loot_luck(sp.z))
		if got.size() > 0:
			item_mgr.spawn(sp.id, got[0], Vector3(sp.x, sp.y, sp.z), r.randf() * TAU, str(site.def.i))


# ---------------------------------------------------------------------------
# Vollbild (F11, Alt+Enter oder Knopf im Menü), wird gespeichert
# ---------------------------------------------------------------------------
func is_fullscreen() -> bool:
	var m := DisplayServer.window_get_mode()
	return m == DisplayServer.WINDOW_MODE_FULLSCREEN or m == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


func set_fullscreen(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	var cfg := ConfigFile.new()
	cfg.load(Synth.SETTINGS_PATH)
	cfg.set_value("anzeige", "vollbild", on)
	cfg.save(Synth.SETTINGS_PATH)
	if ui:
		ui.update_fullscreen_buttons()


func toggle_fullscreen() -> void:
	set_fullscreen(not is_fullscreen())


# ---------------------------------------------------------------------------
# Fahrzeuge: das eigene und Fundfahrzeuge am Straßenrand
# ---------------------------------------------------------------------------
func _make_vehicle(type: String, vid: String) -> Car:
	var v := Car.new()
	v.type = type
	v.vid = vid
	v.remote = net.is_remote(vid)
	add_child(v)
	vehicles[vid] = v
	return v


# Alle Fahrzeuge entfernen und das aktuelle neu anlegen (neues Spiel oder Laden)
func _reset_vehicles(type: String, state: Dictionary) -> void:
	for vid in vehicles:
		vehicles[vid].queue_free()
	vehicles.clear()
	vehicle_states.clear()
	car = _make_vehicle(type, str(state.get("id", "start")))
	if state.size() == 1:
		car.set_paint(int(state.paint)) # neues Auto, nur der Lack ist gewählt
	elif not state.is_empty():
		car.from_dict(state)
	car.touched = true


# Gibt es im Straßenabschnitt i ein Fundfahrzeug? (immer gleich für eine Welt)
func _vehicle_def(i: int) -> Dictionary:
	if i < 3:
		return {}
	var r := Shape.rng(i, 7, 91)
	if r.randf() > VEH_CHANCE:
		return {}
	var type := Car.pick_type(r.randf())
	var z := -(i + 0.15 + r.randf() * 0.7) * Shape.SLOT
	var side := 1.0 if r.randf() < 0.5 else -1.0
	var big := type in ["bus", "flugzeug"]
	var off := Shape.ROAD_HALF + (6.0 if type == "flugzeug" else (4.6 if big else 3.4))
	if big:
		side = -1.0 # auf der anderen Seite stehen die Strommasten
		for k in 40: # lange Fahrzeuge brauchen eine freie Stelle ohne Häuser
			var clear := true
			for q in [-9.0, 0.0, 9.0]:
				clear = clear and Shape.site_influence(Shape.road_x(z + q) - off, z + q) < 0.02
			if clear:
				break
			z -= 7.0
	var x := Shape.road_x(z) + side * off
	if Shape.site_influence(x, z) > 0.02:
		if big:
			return {}
		side = -side
		x = Shape.road_x(z) + side * off
		if Shape.site_influence(x, z) > 0.02:
			return {}
	var dir := Vector2(Shape.road_x(z - 1.0) - Shape.road_x(z), -1.0)
	var yaw := atan2(dir.x, dir.y) + (r.randf() - 0.5) * (0.1 if big else 0.5) + (PI if r.randf() < 0.4 and not big else 0.0)
	var tires := []
	for k in 4:
		tires.append(0.0 if r.randf() < 0.08 else 25.0 + r.randf() * 75.0)
	var loot := Items.roll_loot("wreck", "v%d" % i, 1, 2, Items.loot_luck(z)) if r.randf() > 0.15 + 0.45 * danger_at(z) + (0.2 if hardcore else 0.0) else []
	# je gefährlicher die Strecke, desto leerer die Tanks der Fundfahrzeuge
	var fuel_left := (0.5 + r.randf() * 5.5) * (1.0 - 0.7 * danger_at(z)) * (0.6 if hardcore else 1.0)
	return {"id": "v%d" % i, "type": type, "x": x, "z": z, "yaw": yaw,
		"fuel": roundf(fuel_left * 10.0) / 10.0, "engine": roundf(35.0 + r.randf() * 50.0),
		"tires": tires, "lights": false, "upgrades": {}, "trunk": loot}


func _spawn_vehicle(d: Dictionary) -> void:
	var v := _make_vehicle(str(d.type), str(d.id))
	var was_touched := vehicle_states.has(v.vid)
	v.from_dict(d)
	v.touched = was_touched
	var x: float = d.x
	var z: float = d.z
	v.place(Vector3(x, Shape.ground_height(x, z) + 0.7, z), Basis(Vector3.UP, float(d.yaw)))


# Fundfahrzeuge in der Nähe erscheinen lassen, weit entfernte wegräumen
func _update_vehicles() -> void:
	var p := player.global_position if mode == "foot" else car.global_position
	# benutzte Fahrzeuge, die gerade weit weg waren
	for vid in vehicle_states.keys():
		var d: Dictionary = vehicle_states[vid]
		if Vector2(d.x - p.x, d.z - p.z).length() < VEH_SPAWN and world.has_ground(d.x, d.z):
			_spawn_vehicle(d)
			vehicle_states.erase(vid)
			return # höchstens eins pro Aufruf
	# neue Fundfahrzeuge
	for i in range(maxi(0, Shape.slot_of(p.z + VEH_SPAWN)), Shape.slot_of(p.z - VEH_SPAWN) + 1):
		var vid := "v%d" % i
		if vehicles.has(vid) or vehicle_states.has(vid):
			continue
		var d := _vehicle_def(i)
		if d.is_empty() or Vector2(d.x - p.x, d.z - p.z).length() > VEH_SPAWN or not world.has_ground(d.x, d.z):
			continue
		_spawn_vehicle(d)
		return
	for vid in vehicles.keys():
		var v: Car = vehicles[vid]
		if v == car:
			continue
		if v.global_position.distance_to(p) > VEH_DESPAWN:
			if v.touched:
				vehicle_states[vid] = v.to_dict()
			vehicles.erase(vid)
			v.queue_free()


# Fahrzeug wird das aktuelle (zum Einsteigen, Tanken, Reparieren, Aufrüsten)
func _focus_vehicle(v: Car) -> void:
	if v == null or v == car or not is_instance_valid(v):
		return
	car = v
	v.touched = true
	last_car_pos = v.global_position


# ---------------------------------------------------------------------------
# Autohändler
# ---------------------------------------------------------------------------
func dealer_price(type: String, deal: Dictionary) -> int:
	return Car.list_price(type, float(deal.get("mult", 1.0)) * price_mul())


# Kann das aktuelle Fahrzeug beim Händler in Zahlung gegeben werden? (muss in der Nähe stehen)
func can_trade_in(deal: Dictionary) -> bool:
	return car != null and Vector2(car.global_position.x - deal.lot_x, car.global_position.z - deal.lot_z).length() < 70.0


func _lot_blocked(deal: Dictionary, ignore: Car) -> bool:
	for vid in vehicles:
		var v: Car = vehicles[vid]
		if v != ignore and Vector2(v.global_position.x - deal.lot_x, v.global_position.z - deal.lot_z).length() < 4.0:
			return true
	return false


# Kauft ein Fahrzeug (voller Tank, neuer Motor und neue Reifen). Gibt einen Fehlertext zurück oder "".
func buy_car(type: String, trade_in: bool, deal: Dictionary) -> String:
	var price := dealer_price(type, deal)
	var old := car
	if trade_in:
		if not can_trade_in(deal):
			return "Dein Fahrzeug steht zu weit weg"
		if net.active and net.occupied(old.vid):
			return "In deinem Fahrzeug sitzt noch jemand"
		price -= old.trade_value()
	if money < price:
		return "Nicht genug Geld"
	if _lot_blocked(deal, old if trade_in else null):
		return "Der Abholplatz ist belegt. Fahr das Auto dort weg."
	var vid := "b%d_%d" % [int(Time.get_unix_time_from_system()), randi() % 100000]
	var v := _make_vehicle(type, vid)
	v.fuel = v.tank
	v.touched = true
	var pos := Vector3(deal.lot_x, float(deal.lot_y) + 0.7, deal.lot_z)
	v.place(pos, Basis(Vector3.UP, float(deal.lot_yaw)))
	if trade_in:
		v.trunk.items = old.trunk.items
		vehicles.erase(old.vid)
		vehicle_states.erase(old.vid)
		old.queue_free()
		car = v
		driven_vid = v.vid
	else:
		_focus_vehicle(v)
	last_car_pos = v.global_position
	money -= price
	net.send_vehicle(v, true, true)
	if trade_in:
		net._send("vehgone", [old.vid, v.vid])
	audio.play("cash")
	ui.show_hint("Gekauft: %s. Er steht vollgetankt auf dem Abholplatz." % v.display_name(), 4)
	save_game()
	return ""


func _nearest_vehicle(p: Vector3, r: float) -> Car:
	var best: Car = null
	var bd := r
	for vid in vehicles:
		var v: Car = vehicles[vid]
		var d := v.global_position.distance_to(p) - v.half_len * 0.5
		if d < bd:
			bd = d
			best = v
	return best


func _player_active(on: bool) -> void:
	player.visible = on
	player.collision_layer = 4 if on else 0
	player.collision_mask = (1 | 2 | 8 | 16) if on else 0


# ---------------------------------------------------------------------------
# Gegenstände benutzen
# ---------------------------------------------------------------------------
func give_item(it: Dictionary, to_trunk_if_full: bool) -> bool:
	if it.type == "cash":
		money += int(it.get("amount", 0))
		audio.play("cash")
		ui.show_hint("$%d eingesteckt" % int(it.get("amount", 0)), 2)
		return true
	if Items.ITEMS[it.type].has("pack"): # Munition stapelt sich
		var same = backpack.find(it.type)
		if same != null:
			same["amount"] = int(same.get("amount", 0)) + int(it.get("amount", 0))
			return true
	if backpack.add(it):
		if Guns.is_gun(it.type):
			if guns.cur == null and mode == "foot":
				guns.hold(it)
				ui.show_hint("%s gezogen. {shoot} = %s, {gun_next} = wechseln" % [Items.ITEMS[it.type].name, "zuschlagen" if it.type == "bat" else "schießen, {reload} = nachladen"], 4)
		return true
	if to_trunk_if_full and player.global_position.distance_to(car.global_position) < 12 and not _trunk_busy() and trunk.add(it):
		net.send_vehicle(car, true, false)
		ui.show_hint("Rucksack voll: in den Kofferraum gelegt", 2.5)
		return true
	ui.show_hint("Der Rucksack ist voll", 2)
	audio.play("error")
	return false


func can_carry(it: Dictionary) -> bool:
	return not backpack.full or it.type == "cash" or (Items.ITEMS[it.type].has("pack") and backpack.has(it.type))


func take_item(it: Dictionary) -> void:
	give_item(it, false)


func near_car(r: float = 4.0) -> bool:
	return mode == "car" or player.global_position.distance_to(car.global_position) < r


func use_label(it: Dictionary) -> String:
	var d: Dictionary = Items.ITEMS[it.type]
	if it.type == "water":
		return "Trinken" if it.get("fill", 0.0) > 0 else ""
	if d.has("food") or d.has("water"):
		return "Essen" if d.has("food") else "Trinken"
	if d.has("energy"):
		return "Trinken"
	if d.has("health"):
		return "Benutzen"
	if it.type == "flashlight":
		return "Ausschalten" if flash_on else "Einschalten"
	if it.type == "jerry" and it.get("fill", 0.0) > 0 and near_car():
		return "Umfüllen …"
	if it.type == "repair" and near_car():
		return "Motor reparieren"
	if Guns.is_gun(it.type):
		return "Wegstecken" if guns.cur != null and is_same(guns.cur, it) else "In die Hand"
	if d.has("part") and near_car():
		return "Einbauen" if car.lvl(d.part) < car.max_lvl(d.part) else ""
	if it.type == "tire" and near_car() and mode == "foot":
		return "Reifen wechseln"
	return ""


func use_item(it: Dictionary) -> void:
	if Guns.is_gun(it.type):
		guns.hold(it)
		return
	if Items.ITEMS[it.type].has("part"):
		install_part(it)
		return
	match it.type:
		"flashlight":
			toggle_flashlight()
			return
		"jerry":
			ui.open_fuel() # dort die Literzahl wählen
			return
		"repair":
			repair_engine(it)
			return
		"tire":
			var worst := 0
			for i in 4:
				if car.tires[i] < car.tires[worst]:
					worst = i
			change_tire(it, worst)
			return
	var msg := survival.consume(it)
	if msg == "":
		return
	if it.type != "water":
		backpack.remove(it)
	var d: Dictionary = Items.ITEMS[it.type]
	audio.play("eat" if d.has("food") else ("tool" if d.has("health") else "drink"))
	ui.show_hint("%s: %s" % [msg, d.name], 2)


# want: gewünschte Liter; es fließt höchstens, was da ist und noch hineinpasst
func pour_jerry(it: Dictionary, in_trunk: bool = false, want: float = 1e9) -> void:
	if not _can_refuel():
		return
	var liters := minf(want, minf(it.get("fill", 0.0), car.tank - car.fuel))
	if liters <= 0.05:
		ui.show_hint("Der Tank ist schon voll" if it.get("fill", 0.0) > 0 else "Der Kanister ist leer", 2)
		return
	car.fuel += liters
	it.fill = roundf((it.fill - liters) * 10.0) / 10.0
	net.send_vehicle(car, in_trunk, false)
	audio.play("pour")
	ui.show_hint("%.1f L eingefüllt. Tank: %.1f L" % [liters, car.fuel], 3)


# Umgekehrt: Benzin aus dem Tank zurück in den Kanister
func siphon(it: Dictionary, in_trunk: bool = false, want: float = 1e9) -> void:
	if not _can_refuel():
		return
	var liters := minf(want, minf(Items.ITEMS.jerry.cap - float(it.get("fill", 0.0)), car.fuel))
	if liters <= 0.05:
		ui.show_hint("Der Tank ist leer" if car.fuel <= 0.05 else "Der Kanister ist schon voll", 2)
		return
	car.fuel = maxf(0.0, car.fuel - liters)
	it["fill"] = roundf((float(it.get("fill", 0.0)) + liters) * 10.0) / 10.0
	net.send_vehicle(car, in_trunk, false)
	audio.play("pour")
	ui.show_hint("%.1f L abgezapft. Tank: %.1f L" % [liters, car.fuel], 3)


# Mehrere Kanister nacheinander, bis die gewünschten Liter geflossen sind.
# list: [[Kanister, im Kofferraum?]], into: true = in den Tank, false = aus dem Tank
func pour_many(list: Array, into: bool, want: float) -> void:
	if not _can_refuel():
		return
	var before := car.fuel
	var trunk_used := false
	for e in list:
		var it: Dictionary = e[0]
		var left := want - absf(car.fuel - before)
		var fill := float(it.get("fill", 0.0))
		var l := minf(left, minf(fill, car.tank - car.fuel) if into else minf(Items.ITEMS.jerry.cap - fill, car.fuel))
		if l <= 0.001:
			continue
		car.fuel = clampf(car.fuel + (l if into else -l), 0.0, car.tank)
		it["fill"] = maxf(0.0, roundf((fill + (-l if into else l)) * 10.0) / 10.0)
		trunk_used = trunk_used or e[1]
	var done := absf(car.fuel - before)
	if done <= 0.05:
		return
	net.send_vehicle(car, trunk_used, false)
	audio.play("pour")
	ui.show_hint(("%.1f L eingefüllt. Tank: %.1f L" if into else "%.1f L abgezapft. Tank: %.1f L") % [done, car.fuel], 3)


func _can_refuel() -> bool:
	if net.is_remote(car.vid) or absf(car.speed) > 1.0:
		ui.show_hint("Dafür muss das Auto stehen und der Fahrersitz frei sein" if net.active else "Erst anhalten", 2)
		return false
	return true


# Gefundenes Autoteil einbauen: das passende Upgrade steigt um eine Stufe
func install_part(it: Dictionary) -> void:
	var up: String = Items.ITEMS[it.type].part
	if not near_car():
		ui.show_hint("Geh damit zu deinem Auto", 2)
		return
	if net.is_remote(car.vid) or absf(car.speed) > 1.0:
		ui.show_hint("Dafür muss das Auto stehen", 2)
		return
	if car.lvl(up) >= car.max_lvl(up):
		ui.show_hint("%s ist schon voll ausgebaut" % Car.UPGRADES[up].name, 2.5)
		return
	backpack.remove(it)
	car.set_upgrade(up, car.lvl(up) + 1)
	trunk.capacity = car.trunk_capacity()
	net.send_vehicle(car, false, false)
	audio.play("tool")
	ui.show_hint("%s eingebaut (Stufe %d): %s" % [Car.UPGRADES[up].name, car.lvl(up), Car.UPGRADES[up].desc[car.lvl(up) - 1]], 4)


# Erstes Teil im Rucksack, das ins aktuelle Auto noch passt
func _fitting_part():
	for it in backpack.items:
		var p: String = Items.ITEMS[it.type].get("part", "")
		if p != "" and car.lvl(p) < car.max_lvl(p):
			return it
	return null


# Verletzung mit Ursache (Zombies, Explosionen)
func hurt(dmg: float, reason: String) -> void:
	if state == "dead" or safe_t > 0.0 or mods.god:
		return
	survival.damage(dmg)
	hurt_by = reason
	hurt_t = 4.0
	shake = maxf(shake, minf(0.8, dmg * 0.03))
	pad.rumble(0.3 + dmg * 0.02, 0.3 + dmg * 0.03, 0.25)
	ui.flash_hurt(dmg)
	if sleeping >= 0.0:
		wake_up("Du wirst angegriffen!")


# Geräusch an einem Ort: leiser mit der Entfernung, jenseits von reach still
func snd(name: String, p: Vector3, reach: float) -> void:
	var d := cam.global_position.distance_to(p)
	if d < reach:
		audio.play(name, linear_to_db(1.0 / (1.0 + d / (reach * 0.12))))


func repair_engine(it: Dictionary) -> void:
	if car.engine >= 99 and not car.leak:
		ui.show_hint("Der Motor ist in gutem Zustand", 2)
		return
	var was_leak := car.leak
	car.leak = false
	car.engine = minf(100.0, car.engine + 45.0)
	net.send_vehicle(car, false, false)
	backpack.remove(it)
	audio.play("tool")
	ui.show_hint("Motor repariert: %d %%%s" % [roundi(car.engine), ", Spritleck abgedichtet" if was_leak else ""], 3)


func change_tire(it: Dictionary, wheel: int) -> void:
	if car.tires[wheel] >= 95:
		ui.show_hint("Der Reifen ist noch gut", 2)
		return
	car.tires[wheel] = 100.0
	net.send_vehicle(car, false, false)
	backpack.remove(it)
	backpack.add({"type": "scrap"})
	audio.play("tool")
	ui.show_hint("Reifen gewechselt. Der alte ist nur noch Altmetall.", 3)


func drop_item(it: Dictionary) -> void:
	var f := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
	_net_drop(it, player.global_position + f * 0.6 + Vector3(0, 1.2, 0), f * 2.2 + Vector3(0, 1.5, 0))
	audio.play("ui")


func toggle_flashlight() -> void:
	if not flash_on and not backpack.has("flashlight"):
		ui.show_hint("Du hast keine Taschenlampe", 2)
		return
	flash_on = not flash_on
	audio.play("click_on" if flash_on else "click_off")


func car_near_pump(p: Dictionary) -> bool:
	return Vector2(car.global_position.x - p.x, car.global_position.z - p.z).length() < 9.0


func on_panel_opened() -> void:
	pass


func on_panel_closed() -> void:
	net.release_open()


# ---------------------------------------------------------------------------
# Mehrspieler: Antworten des Netzwerks (net.gd) auf Aktionen dieses Spielers
# ---------------------------------------------------------------------------
# Gast: Welt des Gastgebers übernehmen
func join_world(data: Dictionary) -> void:
	item_mgr.clear_all(false)
	data["radio_volume"] = audio.volume_i
	_apply_save(data)
	backpack.items = data.backpack
	ui.mp_menu.visible = false
	has_save = false
	flash_on = false
	riding = false
	autostart = true
	ui.start_menu.visible = true
	ui.btn_continue.visible = true
	ui.btn_new.visible = false


func _net_drop(it: Dictionary, pos: Vector3, vel: Vector3) -> void:
	net.sent_drop(item_mgr.drop(it, pos, vel))


# Umgefahrene Kiste: der Inhalt fällt heraus
func spill_container(id: String, vel: Vector3) -> void:
	var t = world.box_at(id)
	if t == null:
		return
	var items: Array = containers[id] if containers.has(id) else roll_container(t)
	for it in items:
		var side := Vector3(randf_range(-2, 2), randf_range(2, 4), randf_range(-2, 2))
		_net_drop(it, Vector3(t.x, t.y + 0.3, t.z), vel * 0.35 + side)
	containers[id] = []
	net._send("cont", [id, []])
	if items.size() > 0 and mode == "car":
		ui.show_hint("Da ist etwas herausgefallen", 2.5)


# Lack aus dem Editor auf das eigene Auto bringen
func paint_my_car(p: int) -> void:
	if car == null or (state != "start" and state != "pause") or riding or net.is_remote(car.vid) or car.paint == p:
		return
	car.set_paint(p)
	net.send_vehicle(car, false, false)


# Hat gerade ein Mitspieler den Kofferraum offen?
func _trunk_busy() -> bool:
	return net.active and net.locks.get("t:" + car.vid, net.me()) != net.me()


func roll_container(t: Dictionary) -> Array:
	var mx: int = maxi(maxi(int(t.min), 1), int(t.max) - int(danger_at(t.z) * 2.2) - (1 if hardcore else 0))
	return Items.roll_loot(t.table, t.id, t.min, mx, Items.loot_luck(t.z))


func net_open(t: Dictionary) -> void:
	audio.play("thud_s")
	if t.kind == "trunk":
		var v: Car = vehicles.get(t.vid)
		if v == null:
			net.release_open()
			return
		if mode == "foot":
			_focus_vehicle(v)
		ui.open_inventory({"label": "Kofferraum (%s)" % v.display_name(), "inv": v.trunk})
	else:
		_open_container(t)


func _open_container(t: Dictionary) -> void:
	var inv := Inventory.new(10)
	inv.items = containers[t.id]
	ui.open_inventory({"label": t.label, "inv": inv})


func net_item_taken(id: String) -> void:
	if not item_mgr.active.has(id):
		return
	var e: Dictionary = item_mgr.active[id]
	item_mgr.remove(id)
	if e.owner != "dropped":
		taken[id] = true
	if not give_item(e.item, false):
		_net_drop(e.item, e.pos + Vector3(0, 0.3, 0), Vector3(0, 1, 0))
		return
	_picked_up(e)


func _picked_up(e: Dictionary) -> void:
	player.gesture("pick-up")
	if e.item.type != "cash":
		audio.play("pickup")
		ui.show_hint(Items.ITEMS[e.item.type].name + " eingepackt", 1.5)


# Ein Mitspieler hat ein Fahrzeug eingetauscht: überall entfernen
func net_vehicle_gone(vid: String, new_vid: String) -> void:
	vehicle_states.erase(vid)
	var v: Car = vehicles.get(vid)
	if v == null:
		return
	if v == car:
		var n := _need_vehicle(new_vid)
		if n == null:
			return
		car = n
		last_car_pos = n.global_position
	if driven_vid == vid:
		driven_vid = new_vid
	vehicles.erase(vid)
	v.queue_free()


# Fahrzeug holen, auch wenn es gerade zu weit weg ist, um angezeigt zu werden
func _need_vehicle(vid: String) -> Car:
	if not vehicles.has(vid) and vehicle_states.has(vid):
		_spawn_vehicle(vehicle_states[vid])
		vehicle_states.erase(vid)
	return vehicles.get(vid)


# Der Gastgeber hat einen Sitz vergeben
func net_seated(vid: String, drives: bool) -> void:
	var v := _need_vehicle(vid)
	if v == null or state != "play":
		net.leave_seat()
		return
	var switched := mode == "car" and v == car
	_focus_vehicle(v)
	if switched:
		riding = not drives
		car.engine_on = drives or car.engine_on
		if drives:
			ui.show_hint("Du sitzt jetzt am Steuer", 3)
	else:
		_sit_down(drives)


# Zu einem Mitspieler springen (0 = irgendeiner): in sein Auto oder neben ihn
func goto_friend(id: int) -> void:
	if mode != "foot":
		return
	if state == "pause":
		set_paused(false)
	if id == 0:
		for k in net.remotes:
			if net.remotes[k].have_data and not net.remotes[k].dead:
				id = k
				break
	if net.seats.has(id) and (vehicles.has(net.seats[id][0]) or vehicle_states.has(net.seats[id][0])):
		net.request_seat(net.seats[id][0])
		return
	var r: RemotePlayer = net.remotes.get(id)
	if r == null or not r.have_data:
		return
	player.place_at(r.pos.x + 1.2, r.pos.z + 0.8, 0)
	player.global_position.y = maxf(player.global_position.y, r.pos.y + 0.1)
	player.reset_physics_interpolation()


# ---------------------------------------------------------------------------
# Aus- und Einsteigen
# ---------------------------------------------------------------------------
func exit_car() -> void:
	if mode != "car":
		return
	# auf dem Dach oder der Seite hat kein Rad Bodenkontakt: raus darf man trotzdem
	if car.linear_velocity.length() > MAX_EXIT_SPEED:
		ui.show_hint("Erst anhalten, dann aussteigen", 2)
		return
	_leave_car()
	audio.play("thud_m")
	ui.show_hint("Zu Fuß: {move} laufen, {look} umsehen, {use} benutzen, {enter} einsteigen, {inv} Inventar, {cam} Kamera", 6)


func _leave_car() -> void:
	var t := car.global_transform
	var spot := free_beside(car, -1.0 if riding else 1.0) # Beifahrer steigen auf ihrer Seite aus
	mode = "foot"
	_player_active(true)
	cam_yaw = _yaw_of(t.basis) + PI
	cam_pitch = -0.12
	_put_player(spot, cam_yaw)
	if not riding:
		car.engine_on = false
		net.send_vehicle(car, false, true)
	riding = false
	if net.active:
		net.leave_seat()


# Pausemenü „Zurück zum Auto“: die Spielfigur neben das zuletzt gefahrene Auto stellen
func return_to_car() -> void:
	if mode != "foot":
		set_paused(false)
		return
	var v: Car = vehicles.get(driven_vid)
	if v == null or not is_instance_valid(v):
		v = car
	if v == null or not is_instance_valid(v):
		return
	_focus_vehicle(v)
	var t := v.global_transform
	var spot := free_beside(v)
	_put_player(spot, 0.0)
	cam_yaw = atan2(-(t.origin.x - spot.x), -(t.origin.z - spot.z))
	cam_pitch = -0.15
	cam_init = false
	set_paused(false)
	ui.show_hint("Zurück bei deinem Auto: %s" % v.display_name(), 2.5)


# Pausemenü „Auto auf die Straße stellen“: festgefahrenes oder umgekipptes Auto auf die rechte Spur setzen
func car_to_road() -> void:
	var v: Car = car if mode == "car" else vehicles.get(driven_vid)
	if v == null or not is_instance_valid(v):
		v = car
	if v == null or not is_instance_valid(v):
		return
	if net.active and (riding or net.is_remote(v.vid)):
		set_paused(false)
		ui.show_hint("Das kann nur der Fahrer", 2.5)
		return
	if mode == "foot":
		_focus_vehicle(v)
	var z := v.global_position.z
	# nicht mitten in einen Ort oder in ein anderes Fahrzeug stellen: notfalls ein Stück weiter
	for k in 16:
		var free := true
		var x := Shape.road_x(z) + 1.8
		for vid in vehicles:
			var o: Car = vehicles[vid]
			if o != v and Vector2(o.global_position.x - x, o.global_position.z - z).length() < maxf(6.0, o.half_len + v.half_len + 0.6):
				free = false
		if free:
			break
		z -= 8.0
	v.reset_to_road(z)
	v.speed = 0.0
	net.send_vehicle(v, false, true)
	cam_init = false
	if mode == "foot":
		# Spielfigur gleich mitnehmen, damit man nicht zurücklaufen muss
		var t := v.global_transform
		var spot := free_beside(v)
		_put_player(spot, 0.0)
		cam_yaw = atan2(-(t.origin.x - spot.x), -(t.origin.z - spot.z))
		cam_pitch = -0.15
	set_paused(false)
	audio.play("thud_m")
	ui.show_hint("%s steht wieder auf der Straße" % v.display_name(), 2.5)


# Sicherheitsnetz: das Auto darf nie durch den Boden fallen oder verschwinden
func _car_safety(v: Car) -> void:
	if loading or (state != "play" and not net.active):
		return
	var p := v.global_position
	if v.fly and p.y > Shape.ground_height(p.x, p.z) + 3.0 and v.linear_velocity.length() < 90.0:
		v.freeze = false # in der Luft braucht es keinen geladenen Boden
		return
	if not world.has_ground(p.x, p.z):
		# Boden fehlt (noch nicht geladen): Auto festhalten statt fallen lassen
		if not v.freeze:
			# (das Tempo merken, sonst zählt das Anhalten als Aufprall gegen eine Wand)
			v.hold = [v.linear_velocity, v.angular_velocity]
			v.freeze = true
			v.linear_velocity = Vector3.ZERO
			v.angular_velocity = Vector3.ZERO
			v._prev_vel = Vector3.ZERO
			v._burst = 0.0
		return
	if v.freeze and not loading:
		v.freeze = false
		if not v.hold.is_empty():
			v.linear_velocity = v.hold[0]
			v.angular_velocity = v.hold[1]
			v._prev_vel = v.hold[0]
			v.hold = []
	var g := Shape.ground_height(p.x, p.z)
	if p.y < g - 1.5 or not is_finite(p.y) or v.linear_velocity.length() > 130.0 * maxf(1.0, v.boost):
		# unter den Boden gerutscht oder weggeschleudert: wieder hinstellen
		var yaw := _yaw_of(v.global_basis) if is_finite(p.y) else 0.0
		if not is_finite(p.x) or not is_finite(p.z):
			v.reset_to_road(last_car_pos.z)
		else:
			v.place(Vector3(p.x, g + 0.8, p.z), Basis(Vector3.UP, yaw))


func _blocked(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.4
	q.shape = s
	q.transform = Transform3D(Basis(), p + Vector3(0, 1.0, 0))
	q.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(q, 1).size() > 0


# Hat die Spielfigur mit den Füßen an dieser Stelle Platz?
func _fits(p: Vector3, r: float = 0.36) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := CapsuleShape3D.new()
	s.radius = r
	s.height = 1.55
	q.shape = s
	q.transform = Transform3D(Basis(), p + Vector3(0, 0.98, 0))
	q.collision_mask = 1 | 2 | 8 | 16
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


# Boden unter einem Punkt (Gelände, Steg, Hallenboden), höchstens einen Schritt höher oder tiefer
func _floor_at(p: Vector3) -> float:
	var g := Shape.ground_height(p.x, p.z)
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.3, 0), p - Vector3(0, 2.5, 0), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return maxf(g, hit.position.y) if not hit.is_empty() else g


# Nächste freie Stelle um einen Punkt herum. from: von dort darf keine Wand dazwischen sein
func _free_near(c: Vector3, from: Vector3, dirs: Array, near: float, far: float) -> Vector3:
	var space := get_world_3d().direct_space_state
	var r := near
	while r <= far:
		for d: Vector3 in dirs:
			var p := c + d * r
			p.y = _floor_at(p)
			if not _fits(p):
				continue
			var ray := PhysicsRayQueryParameters3D.create(from + Vector3(0, 1.0, 0), p + Vector3(0, 1.0, 0), 1)
			if space.intersect_ray(ray).is_empty():
				return p
		r += 0.35
	return Vector3.INF


# Freie Stelle neben einem Fahrzeug: zuerst an der Tür, dann rundherum. Klappt auch,
# wenn es auf der Seite oder dem Dach liegt oder zugeparkt ist.
func free_beside(v: Car, side: float = 1.0) -> Vector3:
	var t := v.global_transform
	var yaw := _yaw_of(t.basis)
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	if t.basis.y.y < -0.3: # auf dem Dach sind die Seiten vertauscht
		side = -side
	var mid := Vector3(t.origin.x, minf(t.origin.y, Shape.ground_height(t.origin.x, t.origin.z) + 0.6) if not v.airborne else t.origin.y, t.origin.z)
	mid.y = maxf(t.origin.y - 0.5, mid.y)
	var door: Vector3 = mid + fwd * float(v.spec.get("door", -0.4))
	var near: float = v.half_w + 0.75
	for s: float in [side, -side]:
		var p := _free_near(door, door, [right * s], near, near + 1.1)
		if p.is_finite():
			return p
	for z: float in [0.0, 0.5, -0.5, 0.9, -0.9]:
		for s: float in [side, -side]:
			var c := mid + fwd * v.half_len * z
			var p := _free_near(c, c, [right * s], near, near + 1.1)
			if p.is_finite():
				return p
	var ends := _free_near(mid, mid, [-fwd, fwd], v.half_len + 0.6, v.half_len + 2.5)
	if ends.is_finite():
		return ends
	var round_ := _ring()
	var any := _free_near(mid, mid, round_, near, v.half_len + 6.0)
	if any.is_finite():
		return any
	any = _free_near(mid, mid + Vector3(0, 60, 0), round_, near, v.half_len + 12.0) # notfalls auch hinter einer Wand
	return any if any.is_finite() else mid + right * near


func _ring() -> Array:
	var l := []
	for i in 12:
		l.append(Vector3(cos(TAU * i / 12.0), 0, sin(TAU * i / 12.0)))
	return l


func _put_player(p: Vector3, yaw: float) -> void:
	player.place_at(p.x, p.z, yaw)
	player.global_position.y = maxf(player.global_position.y, p.y + 0.03)
	player.reset_physics_interpolation()
	stuck_t = 0.0


# Steckt die Figur in einem Auto oder einer Wand (z. B. weil ein Auto über sie gerollt ist),
# oder hängt sie eingeklemmt in der Luft, wird sie auf die nächste freie Stelle gesetzt.
var stuck_t := 0.0
var _stuck_p := Vector3.ZERO


func _unstick(delta: float, wants: bool) -> void:
	var p := player.global_position
	var moved := p.distance_to(_stuck_p)
	var inside := not _fits(p + Vector3(0, 0.12, 0), 0.14)
	var hangs := not player.is_on_floor() and not player.swimming and moved < 0.4 * delta
	_stuck_p = p
	if not inside and not hangs:
		stuck_t = maxf(0.0, stuck_t - delta * 2.0)
		return
	stuck_t += delta
	if stuck_t < (0.35 if inside or wants else 0.8):
		return
	stuck_t = 0.0
	var to := _free_near(p, p, _ring(), 0.35, 6.0)
	if not to.is_finite():
		to = _free_near(p, p + Vector3(0, 60, 0), _ring(), 0.35, 14.0)
	if to.is_finite():
		_put_player(to, player.model.rotation.y)
		player.velocity = Vector3.ZERO


# Fahrzeug, in das man von hier aus einsteigen kann (Abstand zum Blech, nicht zur Mitte)
func enterable() -> Car:
	var best: Car = null
	var bd := 3.0
	for v: Car in vehicles.values():
		if v.remote and absf(v.speed) > MAX_EXIT_SPEED:
			continue
		var lp := v.to_local(player.global_position)
		var d := Vector2(maxf(0.0, absf(lp.x) - v.half_w), maxf(0.0, absf(lp.z) - v.half_len)).length()
		if d < bd and absf(lp.y) < 4.0:
			bd = d
			best = v
	return best


# Eigene Taste zum Einsteigen: egal, wohin man gerade schaut
func enter_near() -> void:
	var v := enterable()
	if v == null:
		ui.show_hint("Kein Fahrzeug in der Nähe", 1.5)
		return
	_focus_vehicle(v)
	enter_car()


func enter_car() -> void:
	if mode != "foot":
		return
	var lp := car.to_local(player.global_position)
	if Vector2(maxf(0.0, absf(lp.x) - car.half_w), maxf(0.0, absf(lp.z) - car.half_len)).length() > 3.0 or absf(lp.y) > 4.0:
		ui.show_hint("Zu weit vom Auto entfernt", 1.5)
		return
	if net.active:
		net.request_seat(car.vid)
		return
	_sit_down(true)


func _sit_down(drives: bool) -> void:
	riding = not drives
	mode = "car"
	driven_vid = car.vid
	_player_active(false)
	cam_init = false
	flash_on = false
	audio.play("thud_m")
	if riding:
		ui.show_hint("Du fährst bei %s mit. {enter} = Aussteigen (wenn das Auto steht)" % net.names.get(net.driver_of(car.vid), "einem Mitspieler"), 4)
		return
	car.engine_on = true
	if car.fly:
		ui.show_hint("Flugzeug: {gas} Gas. Ab 80 km/h {hand} halten = abheben und steigen, {horn} = sinken, {steer} = Kurve", 10)
	elif car.vid != "start":
		ui.show_hint("Du fährst jetzt: %s. %s." % [car.display_name(), car.spec.desc], 3)
	if car.overheat > 0.0:
		ui.show_hint("Der Motor ist noch überhitzt (%d s). Wasser an der Motorhaube hilft sofort." % ceili(car.overheat), 4)
	elif car.engine <= 0:
		ui.show_hint("Der Motor ist kaputt. Werkzeugkasten an der Motorhaube benutzen.", 4)
	elif car.fuel <= 0:
		ui.show_hint("Der Tank ist leer!", 3)


# ---------------------------------------------------------------------------
# Anvisieren und Benutzen (zu Fuß)
# ---------------------------------------------------------------------------
func view_dir() -> Vector3:
	return Vector3(-sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), -cos(cam_yaw) * cos(cam_pitch))


func find_target():
	if mode != "foot" or state != "play":
		return null
	var pp := player.global_position
	var eye := pp + Vector3(0, 1.6, 0)
	var dir := view_dir()
	var first := foot_cam == "first"
	var best = null
	var best_score := INF
	var cands := []
	for id in item_mgr.active:
		var e: Dictionary = item_mgr.active[id]
		if absf(e.pos.x - pp.x) > 3 or absf(e.pos.z - pp.z) > 3:
			continue
		cands.append([{"kind": "item", "entry": e}, e.pos + Vector3(0, 0.05, 0), 2.4])
	for it in world.interactables_near(pp.x, pp.z, 4.0):
		cands.append([it, Vector3(it.x, it.y, it.z), 2.6])
	for vid in vehicles:
		var v: Car = vehicles[vid]
		if pp.distance_to(v.global_position) > v.half_len + 3.0 or (v.remote and absf(v.speed) > MAX_EXIT_SPEED):
			continue
		for p in v.interact_points():
			if p.kind == "wheel" and v.tires[p.wheel] >= 95:
				continue
			cands.append([p, Vector3(p.x, p.y, p.z), 2.1])
	for id in net.remotes: # bewusstlose Mitspieler
		var r: RemotePlayer = net.remotes[id]
		if r.have_data and r.dead and r.vid == "":
			cands.append([{"kind": "friend", "id": id, "name": r.pname}, r.pos + Vector3(0, 0.3, 0), 2.6])
	for c in cands:
		var pos: Vector3 = c[1]
		var dx := pos.x - eye.x
		var dz := pos.z - eye.z
		var dh := sqrt(dx * dx + dz * dz)
		if dh > c[2] or absf(pos.y - pp.y) > 2.6:
			continue
		var ang := 0.0
		if first:
			var v := (pos - eye).normalized()
			ang = acos(clampf(v.dot(dir), -1, 1))
			if ang > 0.42 and dh > 0.7:
				continue
		else:
			var f := Vector2(-sin(cam_yaw), -cos(cam_yaw))
			ang = acos(clampf((dx * f.x + dz * f.y) / maxf(dh, 0.001), -1, 1))
			if ang > 0.95 and dh > 0.8:
				continue
		var score := ang + dh * 0.12
		if score < best_score:
			best_score = score
			best = c[0]
	return best


func target_label(t: Dictionary) -> String:
	if t.has("veh"):
		_focus_vehicle(t.veh) # Tank, Motor usw. beziehen sich auf dieses Fahrzeug
	match t.kind:
		"friend":
			return "%s verarzten (1 Verbandskasten)" % t.name if backpack.has("medkit") else "%s ist bewusstlos – du brauchst einen Verbandskasten" % t.name
		"item":
			return "Aufheben: " + Items.label(t.entry.item)
		"container":
			var c = containers.get(t.id)
			return "Durchsuchen: %s%s" % [t.label, " (leer)" if c != null and c.is_empty() else ""]
		"shop", "upgrade", "dealer":
			return t.label
		"pump":
			return "Zapfsäule benutzen" if t.open else "Zapfsäule (außer Betrieb)"
		"tap":
			return "%s: trinken und Flaschen füllen" % t.label
		"bed":
			return "Schlafen"
		"door":
			if net.is_remote(car.vid):
				return "Mitfahren bei " + str(net.names.get(net.driver_of(car.vid), "Mitspieler"))
			if car.vid == "start":
				return "Einsteigen"
			return "Einsteigen: %s (%s) · Tank %.1f/%d L · Motor %d %%" % [car.display_name(), car.spec.desc, car.fuel, car.tank, roundi(car.engine)]
		"trunk":
			return "Kofferraum öffnen (%d/%d)" % [trunk.items.size(), trunk.capacity]
		"fuelcap":
			return "Tankdeckel: Sprit umfüllen (%.1f/%d L)" % [car.fuel, car.tank]
		"hood":
			if car.overheat > 0.0:
				return "Motorhaube: überhitzt (%d s) – Wasser nachfüllen" % ceili(car.overheat)
			return "Motorhaube: Motor %d %%%s%s" % [roundi(car.engine), " · Spritleck" if car.leak else "", (" – reparieren" if backpack.has("repair") and (car.engine < 99 or car.leak) else (" – %s einbauen" % Items.ITEMS[_fitting_part().type].name if _fitting_part() != null else ""))]
		"wheel":
			return "Reifen %d %%%s" % [roundi(car.tires[t.wheel]), " – wechseln" if backpack.has("tire") else ""]
	return t.get("label", "")


func interact(t) -> void:
	if t == null:
		return
	if t.has("veh"):
		_focus_vehicle(t.veh)
	match t.kind:
		"friend":
			if not backpack.has("medkit"):
				ui.show_hint("Du hast keinen Verbandskasten. Es gibt sie in Läden, Schränken und Kisten.", 4)
				audio.play("error")
			elif net.remotes.has(t.id) and net.remotes[t.id].dead:
				backpack.remove(backpack.items.filter(func(it): return it.type == "medkit")[0])
				net.remotes[t.id].dead = false
				net._send("revive", [t.id, net.my_name])
				audio.play("tool")
				ui.show_hint("%s ist wieder wach" % t.name, 3)
		"item":
			var e: Dictionary = t.entry
			if net.active:
				if not can_carry(e.item):
					ui.show_hint("Der Rucksack ist voll", 2)
					audio.play("error")
				else:
					net.take(e)
				return
			if not give_item(e.item, false):
				return
			item_mgr.remove(e.id)
			if e.owner != "dropped":
				taken[e.id] = true
			_picked_up(e)
		"container":
			if net.active:
				net.request_open("c:" + str(t.id), t)
				return
			if not containers.has(t.id):
				containers[t.id] = roll_container(t)
			audio.play("thud_s")
			_open_container(t)
		"shop":
			ui.open_shop(t.get("vending", false))
		"upgrade":
			ui.open_upgrades(float(t.get("discount", 1.0)))
		"dealer":
			ui.open_dealer(t)
		"pump":
			if not t.open:
				ui.show_hint("Diese Zapfsäule ist trocken", 2)
				audio.play("error")
			else:
				ui.open_pump(t)
		"tap":
			if not t.works:
				ui.show_hint("Es kommt kein Wasser", 2)
				audio.play("error")
				return
			survival.water = minf(100.0, survival.water + 30.0)
			var all := backpack.items.duplicate()
			var with_trunk := near_car(12) and not _trunk_busy()
			if with_trunk:
				all.append_array(trunk.items)
			for it in all:
				if it.type == "water":
					it.fill = 1.0
			if with_trunk:
				net.send_vehicle(car, true, false)
			audio.play("drink")
			ui.show_hint("Getrunken. Alle Wasserflaschen sind voll.", 2.5)
		"bed":
			try_sleep()
		"door":
			enter_car()
		"trunk":
			if net.active:
				net.request_open("t:" + car.vid, {"kind": "trunk", "vid": car.vid})
				return
			audio.play("thud_s")
			ui.open_inventory({"label": "Kofferraum (%s)" % car.display_name(), "inv": trunk})
		"fuelcap":
			ui.open_fuel()
		"hood":
			var kit = backpack.find("repair")
			if car.overheat > 0.0:
				var water = null
				for it in backpack.items:
					if it.type == "water" and it.get("fill", 0.0) >= 0.3:
						water = it
						break
				if water:
					cool_engine(water)
				else:
					ui.show_hint("Der Motor ist überhitzt (noch %d s). Mit einer Wasserflasche geht's sofort." % ceili(car.overheat), 3)
			elif kit and (car.engine < 99 or car.leak):
				repair_engine(kit)
			elif _fitting_part() != null:
				install_part(_fitting_part())
			elif kit:
				repair_engine(kit)
			else:
				ui.show_hint("Motor %d %%. Zum Reparieren brauchst du einen Werkzeugkasten." % roundi(car.engine), 3)
		"wheel":
			var tire = backpack.find("tire")
			if tire:
				change_tire(tire, t.wheel)
			else:
				ui.show_hint("Du brauchst einen Ersatzreifen im Rucksack", 2.5)


func try_sleep() -> void:
	if zombies.hunted():
		ui.show_hint("Nicht jetzt: ein Zombie ist hinter dir her!", 2.5)
		return
	if survival.energy > 75 and not (net.active and net.sleepers.size() > 0):
		ui.show_hint("Du bist noch nicht müde", 2)
		return
	if mode == "car" and absf(car.speed) > 0.5:
		ui.show_hint("Erst anhalten, dann schlafen", 2)
		return
	sleeping = 10.0
	sleep_real = 0.0
	if not riding:
		car.engine_on = false
	ui.fade_l.text = "Du schläfst …\nZ = aufwachen"
	if net.active:
		net.set_sleep(true)


# ---------------------------------------------------------------------------
# Anzeige-Helfer
# ---------------------------------------------------------------------------
func _gear_rpm(v: float) -> Array:
	var s := absf(v)
	if v < -0.3:
		return ["R", 900.0 + s / 8.0 * 3500.0]
	var edges := [0.0, 7.0, 14.0, 22.0, 30.0, 42.0]
	var gear := 1
	while gear < 5 and s > edges[gear]:
		gear += 1
	var lo: float = edges[gear - 1]
	var hi: float = edges[gear]
	var frac := minf(1.0, (s - lo) / (hi - lo))
	var label := "N" if s < 0.3 and car.throttle_in == 0.0 else str(gear)
	return [label, 850.0 + frac * 4600.0 * (1.0 if gear == 1 else 0.75) + (1100.0 if gear > 1 else 0.0)]


func gear_text() -> String:
	return _gear_rpm(car.speed)[0]


func format_clock(h: float) -> String:
	var hh := floori(h)
	var mm := floori((h - hh) * 60.0)
	return "%02d:%02d" % [hh, mm]


# ---------------------------------------------------------------------------
# Eingabe
# ---------------------------------------------------------------------------
func _input(e: InputEvent) -> void:
	pad.event(e)
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		mouse += (e as InputEventMouseMotion).relative
	elif e is InputEventKey and e.pressed and not e.echo:
		pressed.append((e as InputEventKey).physical_keycode)
		if not get_viewport().gui_get_focus_owner() is LineEdit:
			mods.key((e as InputEventKey).physical_keycode)
		if (e as InputEventKey).physical_keycode == KEY_TAB:
			get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if mode == "foot" and state == "play" and not ui.is_open:
			guns.cycle(1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)


func _key(k: int) -> bool:
	return Input.is_physical_key_pressed(k)


func _read_input() -> Dictionary:
	var look := mouse * MOUSE_SENS
	mouse = Vector2.ZERO
	var inp := {
		"throttle": 1.0 if _key(KEY_W) or _key(KEY_UP) else 0.0,
		"brake": 1.0 if _key(KEY_S) or _key(KEY_DOWN) else 0.0,
		"steer": (1.0 if _key(KEY_A) or _key(KEY_LEFT) else 0.0) - (1.0 if _key(KEY_D) or _key(KEY_RIGHT) else 0.0),
		"handbrake": _key(KEY_SPACE),
		"horn": _key(KEY_H),
		"x": (1.0 if _key(KEY_D) else 0.0) - (1.0 if _key(KEY_A) else 0.0),
		"z": (1.0 if _key(KEY_W) else 0.0) - (1.0 if _key(KEY_S) else 0.0),
		"run": _key(KEY_SHIFT),
		"jump": _key(KEY_SPACE),
		"look_car": look,
		"look": look + Vector2((1.0 if _key(KEY_RIGHT) else 0.0) - (1.0 if _key(KEY_LEFT) else 0.0), (1.0 if _key(KEY_DOWN) else 0.0) - (1.0 if _key(KEY_UP) else 0.0)) * 0.03,
	}
	pad.add_input(inp, minf(get_process_delta_time(), 0.05))
	# Autopilot für Tests
	if test.has("drive") and mode == "car":
		var cp := car.global_position
		var look_z := cp.z - 18.0
		var tgt := Vector3(Shape.road_x(look_z) + 1.8, cp.y, look_z) - cp
		tgt.y = 0.0
		inp.steer = clampf(car.global_basis.x.dot(tgt.normalized()) * 2.5, -1.0, 1.0)
		inp.throttle = 1.0 if car.speed * 3.6 < float(test.get("kmh", "90")) else 0.0
		inp.brake = 0.0
	if test.has("inp"): # feste Eingaben aus Testskripten
		inp.merge(test.inp, true)
	return inp


func _handle_keys() -> void:
	var keys := pressed.duplicate()
	pressed.clear()
	for k in keys:
		if k == KEY_F11 or (k == KEY_ENTER and Input.is_key_pressed(KEY_ALT)):
			toggle_fullscreen()
			continue
		if pad.kb.visible:
			if k == KEY_ESCAPE:
				pad.kb_close(false)
			continue
		if pad.menu.visible:
			if k == KEY_ESCAPE:
				if pad.wait_for != null:
					pad.wait_for = null
					pad.refresh()
				else:
					ui.close_sub(pad.menu)
			continue
		if ui.audio_menu.visible:
			if k == KEY_ESCAPE:
				ui.close_audio()
			continue
		if ui.gfx_menu.visible:
			if k == KEY_ESCAPE:
				ui.close_gfx()
			continue
		if ui.mp_menu.visible:
			if k == KEY_ESCAPE:
				ui.close_sub(ui.mp_menu)
			continue
		if ui.editor.menu.visible:
			if k == KEY_ESCAPE:
				ui.close_sub(ui.editor.menu)
			continue
		if ui.controls_menu.visible:
			if k == KEY_ESCAPE:
				ui.close_sub(ui.controls_menu)
			continue
		if k == KEY_ESCAPE:
			if ui.is_open:
				ui.close()
			elif state == "play":
				set_paused(true)
			elif state == "pause":
				set_paused(false)
			continue
		if state == "start" and (k == KEY_ENTER or k == KEY_KP_ENTER):
			start_game(false)
			continue
		if sleeping >= 0.0 and state == "play" and k in [KEY_Z, KEY_E]:
			wake_up("Aufgewacht. Es ist %s Uhr." % format_clock(hours))
			continue
		if state != "play" or sleeping >= 0.0:
			continue
		if k == KEY_TAB or k == KEY_I:
			if ui.is_open:
				ui.close()
			elif net.active and mode == "car":
				net.request_open("t:" + car.vid, {"kind": "trunk", "vid": car.vid})
			else:
				ui.open_inventory({"label": "Kofferraum", "inv": trunk} if mode == "car" else null)
			continue
		if ui.is_open:
			continue
		match k:
			KEY_E:
				if mode == "car":
					exit_car()
				else:
					interact(target)
			KEY_G:
				if mode == "car":
					exit_car()
				else:
					enter_near()
			KEY_C:
				if mode == "car":
					camera_mode = "cockpit" if camera_mode == "chase" else "chase"
					cam_init = false
					if camera_mode == "cockpit":
						ui.show_hint("Ego-Perspektive: {look} = umsehen, {cam} wechselt zurück", 3)
				else:
					foot_cam = "third" if foot_cam == "first" else "first"
			KEY_L:
				if mode == "car" and not riding:
					car.lights = not car.lights
				elif mode == "foot":
					guns.reload()
			KEY_Q:
				if mode == "foot":
					guns.cycle()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
				if mode == "foot":
					guns.pick(k - KEY_1)
			KEY_F:
				toggle_flashlight()
			KEY_N:
				if mode == "car":
					audio.set_radio(not audio.radio_on)
					audio.play("click_on" if audio.radio_on else "click_off")
					ui.show_hint(("Radio an: " + audio.station_text()) if audio.radio_on else "Radio aus", 2)
			KEY_B:
				if mode == "car":
					if not audio.radio_on:
						audio.set_radio(true)
					else:
						audio.next_station()
					audio.play("click_on")
					ui.show_hint("Radio: " + audio.station_text(), 2)
			KEY_V:
				if mode == "car" and audio.radio_on:
					audio.next_volume()
					audio.play("click_on")
					ui.show_hint("Radio-Lautstärke: " + audio.volume_text(), 1.5)
			KEY_M:
				audio.set_muted(not audio.muted)
			KEY_Z:
				try_sleep()
			KEY_R:
				if mode == "car" and not riding:
					if absf(car.speed) > 3:
						ui.show_hint("Erst anhalten", 1.5)
					else:
						car_to_road() # achtet darauf, dass dort kein anderes Fahrzeug steht
				elif mode == "foot":
					guns.reload()


# ---------------------------------------------------------------------------
# Hauptschleife
# ---------------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	if loading:
		return
	var frozen := ui.is_open or sleeping >= 0.0 or state != "play"
	var inp: Dictionary = _input_now
	var parked := {"throttle": 0.0, "brake": 0.0, "steer": 0.0, "handbrake": true, "auto": mode == "car"}
	var car_in: Dictionary = inp if mode == "car" and not riding and not frozen and not inp.is_empty() else parked
	if riding and net.driver_of(car.vid) == 0 and not frozen and inp.get("throttle", 0.0) > 0.5:
		net.request_seat(car.vid) # Fahrersitz ist frei: Gas geben heißt rüberrutschen
	if mode == "car" and blink > 0.0:
		car_in = car_in.duplicate()
		car_in.steer = car_in.get("steer", 0.0) + sin(Time.get_ticks_msec() / 300.0) * 0.4
	for vid in vehicles:
		var v: Car = vehicles[vid]
		if v.remote:
			v.net_step(delta)
			continue
		if v.fly: # in der Pause bleibt das Flugzeug in der Luft stehen
			if state == "pause" and not net.active:
				if v.hold.is_empty():
					v.hold = [v.linear_velocity, v.angular_velocity]
					v.freeze = true
				continue
			if not v.hold.is_empty():
				v.freeze = false
				v.linear_velocity = v.hold[0]
				v.angular_velocity = v.hold[1]
				v._prev_vel = v.hold[0]
				v.hold = []
		v.drive(car_in if v == car else parked, delta)
		breaker.check(v, delta)
		_car_safety(v)
	if net.active:
		rams.step(delta)
	var cp := car.global_position
	if state == "play" and cp.distance_to(last_car_pos) < 5.0 and (mode == "car" or not net.active):
		odometer += Vector2(cp.x - last_car_pos.x, cp.z - last_car_pos.z).length()
	last_car_pos = cp
	if car.impact > 2.0:
		audio.thud(car.impact * 1.5)
		if mode == "car":
			shake = minf(1.5, car.impact * 0.12)
			pad.rumble(car.impact * 0.06, car.impact * 0.09, 0.3)
	if mode == "car" and car.flooded and not was_flooded:
		audio.play("pour")
		ui.show_hint("Der Motor ist abgesoffen! Stell das Auto mit {reset} (oder im Pausemenü) zurück auf die Straße.", 6)
	was_flooded = car.flooded
	if car.landing > 3.0:
		audio.thud(car.landing)
		if mode == "car":
			shake = maxf(shake, minf(1.0, car.landing * 0.06))
			pad.rumble(0.2, car.landing * 0.07, 0.2)
	if mode == "foot":
		var tired := 0.75 if survival.energy < 10 else 1.0
		var mv := {"x": 0.0, "z": 0.0}
		if not frozen and not inp.is_empty():
			mv = {"x": inp.x, "z": inp.z, "run": inp.run and survival.energy > 5, "jump": inp.jump, "speed_mul": tired * (2.0 if mods.legs else 1.0), "jump_mul": 1.9 if mods.legs else 1.0}
		player.step(delta, mv, cam_yaw)
		_unstick(delta, mv.x != 0.0 or mv.z != 0.0)
		if player.step_event:
			audio.step(Shape.dist_to_road(player.global_position.x, player.global_position.z) < Shape.ROAD_HALF)
		if player.landing > 3.0:
			audio.step(false)
		if player.splash:
			audio.play("pour")
		if player.landing > 10.0 and not mods.legs:
			hurt((player.landing - 10.0) * 6.0, "Du bist zu tief gestürzt.")
			ui.show_hint("Autsch!", 1.5)
	else:
		player.global_position = cp + Vector3(0, 0.5, 0)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_input_now = _read_input()
	_handle_keys()
	if mods.wants_open:
		mods.open()
	mods.update()
	var focus := player.global_position if mode == "foot" else car.global_position
	# Welt laden: beim Start alles, danach ein Abschnitt pro Bild
	if loading:
		for k in 4:
			if preload_list.size() > 0:
				Models.aabb(preload_list.pop_back())
		var miss := world.update(focus.x, focus.z, 6) + preload_list.size()
		ui.set_loading(true, autostart)
		if miss <= 0:
			loading = false
			ui.set_loading(false, false)
			if mode == "car":
				car.global_position.y = Shape.ground_height(car.global_position.x, car.global_position.z) + 0.6
				car.freeze = false
				car.reset_physics_interpolation()
			last_car_pos = car.global_position
			if autostart or (test.size() > 0 and not test.has("menu")):
				autostart = false
				_begin()
	else:
		world.keep_pos = car.global_position
		world.rush = clampf(absf(car.speed) / 34.0, 1.0, 2.4) if mode == "car" else 1.0
		world.update(focus.x, focus.z, 1)
		if state == "play":
			veh_timer -= delta
			if veh_timer <= 0.0:
				veh_timer = 0.4
				_update_vehicles()
				# neue Landschaftszone: kurz einblenden
				var zp := car.global_position if mode == "car" else player.global_position
				var zn := Shape.zone_at(zp.x, zp.z)
				if zn != cur_zone:
					if cur_zone >= 0:
						var sub := ["", "", "", "", "", " — Blockhütten, Sägewerke, Förstereien", " — Berghütten, Aussichtspunkte, Minen", " — Lavafelder, Kraftwerke, heiße Quellen", " — Forschungsstationen, Iglus, Skihütten", " — Stelzenhäuser, Tempelruinen, Bootsverleihe", " — Leuchttürme, Strandbars, gestrandete Schiffe"]
						ui.show_hint(Shape.ZONE_NAMES[zn] + sub[zn], 4)
					cur_zone = zn
			# zu Fuß gilt das Fahrzeug, neben dem man steht, als das aktuelle
			if mode == "foot" and not ui.is_open:
				var near := _nearest_vehicle(player.global_position, 3.5)
				if near and near != car:
					_focus_vehicle(near)
	var frozen := ui.is_open or sleeping >= 0.0
	# Maus fangen, wenn man zu Fuß unterwegs ist
	var want_capture := state == "play" and (mode == "foot" or camera_mode == "cockpit") and not ui.is_open and sleeping < 0.0 and test.is_empty()
	if want_capture and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif not want_capture and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	safe_t = maxf(0.0, safe_t - delta)
	if state == "dead":
		_update_dead_menu()
	if state == "play":
		_update_sleep(delta)
		if mode == "foot" and not frozen:
			var lk: Vector2 = _input_now.look * guns.sens()
			cam_yaw -= lk.x
			cam_pitch = clampf(cam_pitch - lk.y, -1.3, 1.1)
		_update_difficulty(delta)
		if sleeping < 0.0:
			var h := delta * HOURS_PER_SECOND
			_advance_time(h)
			var activity := "drive" if mode == "car" else ("run" if player.speed > 5.0 else "walk")
			survival.update(h, activity)
		if car.crash > 0.0:
			var limit := 4.5 if hardcore else 6.0
			if net.active and mode == "car" and not riding and car.crash > limit:
				net._send("crash", [car.vid, car.crash])
			if mode == "car" and car.crash > limit:
				hurt((car.crash - limit) * 2.5 * hard_mul(0.6, 1.6), "Du hattest einen schweren Unfall.")
				ui.show_hint("Unfall! Motor %d %%" % roundi(car.engine), 2.5)
			car.crash = 0.0
		# Sekundenschlaf bei großer Müdigkeit
		if survival.energy < 8 and mode == "car" and sleeping < 0.0:
			blink_timer -= delta
			if blink_timer <= 0.0:
				blink = 1.2
				blink_timer = 8.0 + randf() * 10.0
		if blink > 0.0:
			blink -= delta
			ui.fade_l.text = ""
		target = null if frozen else find_target()
		var ask := ""
		var act := "use"
		if not frozen and mode == "foot":
			var ev := enterable()
			if target != null:
				ask = target_label(target)
				if target.kind == "door":
					act = "enter"
			elif ev != null:
				ask = "Mitfahren" if net.is_remote(ev.vid) else "Einsteigen: " + ev.display_name()
				act = "enter"
		ui.set_prompt(ask, act)
		save_timer -= delta
		if save_timer <= 0.0:
			save_timer = 60.0
			save_game()
		if survival.dead:
			hurt_t = hurt_t if hurt_by != "" else 0.0
			var why := hurt_by if hurt_t > 0.0 else "Du bist verdurstet." if survival.water <= 0 else ("Du bist verhungert." if survival.food <= 0 and hurt_t <= 0.0 else "Deine Verletzungen waren zu schwer.")
			die(why)
		_warnings(delta)
		_check_direction(delta)
	elif state == "start":
		_advance_time(delta * HOURS_PER_SECOND * 0.2)
	elif net.active:
		if state == "pause":
			_update_sleep(delta) # wer im Schlaf auf Pause drückt, wacht trotzdem mit den anderen auf
		if sleeping < 0.0:
			_advance_time(delta * HOURS_PER_SECOND) # Pause hält die Welt der anderen nicht an
	# Schwarzblende
	var want := 0.0
	if sleeping >= 0.0:
		want = 0.75 if net.active and not net.sleep_go else 1.0 # beim Warten bleibt die Welt sichtbar
		fade_alpha = move_toward(fade_alpha, want, delta * 1.5)
	elif blink > 0.0:
		fade_alpha = minf(1.0, sin(maxf(0.0, blink) / 1.2 * PI) * 1.2)
	else:
		fade_alpha = move_toward(fade_alpha, 0.0, delta * 1.5)
	ui.fade.modulate.a = fade_alpha
	if fade_alpha <= 0.01:
		ui.fade_l.text = ""

	var in_car := mode == "car" and state == "play"
	audio.update(car.speed, car.on_road, car.slip, (in_car and _input_now.get("horn", false) and not frozen) or (net.active and net.horn_near(focus)))
	audio.set_radio_audible(in_car and sleeping < 0.0)
	if audio.song_started:
		audio.song_started = false
		if in_car and audio.radio_on and state == "play":
			ui.show_hint("%s   Jetzt läuft: %s" % [audio.station_text(), audio.song_text()], 4)
	audio.set_wind(1.0 if mode == "foot" and state == "play" else 0.0)
	for vid in vehicles:
		var folk := []
		if mode == "car" and car.vid == vid and state != "start" and not (camera_mode == "cockpit" and state != "dead"):
			folk.append([ui.editor.look, not riding])
		if net.active:
			for id in net.seats:
				if id != net.me() and net.seats[id][0] == vid and net.remotes.has(id):
					folk.append([net.remotes[id].look, net.seats[id][1]])
		vehicles[vid].set_people(folk)
		vehicles[vid].update_visuals(sky.night)
	hurt_t -= delta
	guns.update(delta, mode == "foot" and state == "play" and not ui.is_open and sleeping < 0.0)
	player.update_model(mode == "foot" and foot_cam == "third", delta)
	_update_camera(delta)
	_update_lights()
	var here := Shape.biome_weights(cam.global_position.x, cam.global_position.z)
	sky.set_biome(here)
	sky.update(hours, cam.global_position)
	natur.update(cam.global_position, car.linear_velocity if mode == "car" and not car.freeze else Vector3.ZERO, here)
	# Flimmern nur in der Mittagshitze (etwa 9 bis 18 Uhr, am stärksten um 14 Uhr)
	var hot := clampf(1.0 - absf(hours - 14.0) / 5.0, 0.0, 1.0) * (1.0 - here[Shape.B_SNOW] - here[Shape.B_SWAMP] - here[Shape.B_COAST])
	heat.visible = Gfx.heat and hot > 0.01
	if heat.visible:
		heat_mat.set_shader_parameter("strength", hot * sky.day)
	if state == "play":
		ui.update_hud(delta)
	_test_tick(delta)


# Falsche Richtung: vorwärts geht es immer nach -z die Straße entlang
var wrong_t := 0.0
var was_flooded := false
var natur: Natur


func _check_direction(delta: float) -> void:
	var bad := false
	if mode == "car":
		var p := car.global_position
		var v := car.net_velocity() if car.remote else car.linear_velocity
		v.y = 0.0
		if v.length() > 5.0 and Shape.dist_to_road(p.x, p.z) < 60.0:
			var along := Vector3(Shape.road_x(p.z - 2.0) - Shape.road_x(p.z), 0.0, -2.0).normalized()
			bad = v.normalized().dot(along) < -0.4
	wrong_t = minf(wrong_t + delta, 2.0) if bad else maxf(0.0, wrong_t - delta * 2.0)
	if mode != "car":
		wrong_t = 0.0
	if wrong_t >= 1.2:
		ui.wrong_box.visible = true
	elif wrong_t <= 0.0:
		ui.wrong_box.visible = false


func _update_difficulty(delta: float) -> void:
	survival.drain_mul = hard_mul(0.5, 1.35)
	survival.hardcore = hardcore
	Car.fuel_mul = hard_mul(0.35, 1.2)
	Car.wear_mul = hard_mul(0.8, 1.5)
	_update_breakdowns(delta)
	var s := stage()
	if s > danger_stage:
		danger_stage = s
		audio.play("error")
		ui.show_hint("Die Straße wird härter: Gefahrenstufe %d von 10. Hunger, Durst und Spritverbrauch steigen, alles wird teurer." % s, 6)


# ---------------------------------------------------------------------------
# Pannen (nur im Hardcore-Modus): je höher die Gefahrenstufe, desto öfter
# ---------------------------------------------------------------------------
func _next_breakdown_time() -> float:
	return lerpf(360.0, 120.0, danger()) * randf_range(0.6, 1.4)


func _update_breakdowns(delta: float) -> void:
	# Überhitzung kühlt mit der Zeit ab, bei jedem Fahrzeug
	for vid in vehicles:
		var v: Car = vehicles[vid]
		if v.overheat > 0.0:
			v.overheat = maxf(0.0, v.overheat - delta)
			if v.overheat <= 0.0 and v == car:
				ui.show_hint("Der Motor ist abgekühlt. Weiter geht's.", 3)
	if not hardcore or mode != "car" or riding or sleeping >= 0.0 or absf(car.speed) < 8.0:
		return
	breakdown_timer -= delta
	if breakdown_timer > 0.0:
		return
	breakdown_timer = _next_breakdown_time()
	trigger_breakdown("")


# kind: "" = zufällig, sonst tire | heat | leak
func trigger_breakdown(kind: String) -> void:
	if kind == "":
		var opts := []
		for i in 4:
			if car.tires[i] > 0.0:
				opts.append_array(["tire", "tire"])
				break
		opts.append_array(["heat", "heat"])
		if not car.leak:
			opts.append("leak")
		kind = opts[randi() % opts.size()]
	match kind:
		"tire":
			var good := []
			for i in 4:
				if car.tires[i] > 0.0:
					good.append(i)
			if good.is_empty():
				return
			car.tires[good[randi() % good.size()]] = 0.0
			audio.play("thud_m")
			shake = maxf(shake, 0.6)
			ui.show_hint("Reifenplatzer! Anhalten und mit einem Ersatzreifen am Rad wechseln.", 6)
		"heat":
			car.overheat = 60.0
			car.engine = maxf(1.0, car.engine - 12.0)
			audio.play("error")
			ui.show_hint("Der Motor ist überhitzt und ausgegangen! Warte eine Minute oder kipp Wasser nach (Motorhaube).", 7)
		"leak":
			car.leak = true
			audio.play("error")
			ui.show_hint("Spritleck! Der Tank verliert Benzin. Mit einem Werkzeugkasten an der Motorhaube abdichten.", 7)


func cool_engine(water: Dictionary) -> void:
	if car.overheat <= 0.0:
		ui.show_hint("Der Motor ist nicht überhitzt", 2)
		return
	water.fill = roundf(maxf(0.0, water.get("fill", 0.0) - 0.5) * 100.0) / 100.0
	car.overheat = 0.0
	net.send_vehicle(car, false, false)
	audio.play("pour")
	ui.show_hint("Wasser nachgefüllt, der Motor ist abgekühlt", 3)


func _update_sleep(delta: float) -> void:
	if sleeping < 0.0:
		return
	sleep_real += delta
	if net.active and not net.sleep_go:
		# im Mehrspieler warten, bis alle liegen; aber nicht ewig
		var left := ceili(SLEEP_WAIT - sleep_real)
		if left <= 0:
			var who := net.awake_names()
			wake_up("%s möchte gerade nicht schlafen" % who if who != "" else "Schlafen abgebrochen")
			return
		ui.fade_l.text = "Warte auf %s … (%d s)\nZ = doch wach bleiben" % [net.awake_names(), left]
		return
	if fade_alpha < 0.99 and sleep_real < 2.0:
		return
	var step := minf(sleeping, delta * 3.0)
	sleeping -= step
	_advance_time(step)
	survival.update(step, "sleep")
	var night := hours >= 20.0 or hours < 6.0
	if survival.health < 30.0 and (survival.water <= 0.0 or survival.food <= 0.0):
		wake_up("Du wachst mit %s auf!" % ("schlimmem Durst" if survival.water <= 0.0 else "schlimmem Hunger"))
	elif sleeping <= 0.001 or (survival.energy >= 99 and not night):
		wake_up("Ausgeschlafen. Es ist %s Uhr." % format_clock(hours))


const SLEEP_WAIT := 40.0 # so lange wartet man im Mehrspieler auf die anderen


func wake_up(text: String) -> void:
	if sleeping < 0.0:
		return
	sleeping = -1.0
	net.set_sleep(false)
	if mode == "car" and not riding:
		car.engine_on = true
	ui.show_hint(text, 3)
	save_game()


func _advance_time(h: float) -> void:
	if mods.clock and sleeping < 0.0 and mods.can_world():
		return
	hours += h
	while hours >= 24.0:
		hours -= 24.0
		day_count += 1


func _warnings(delta: float) -> void:
	warn_timer -= delta
	if warn_timer > 0.0 or ui.hint_timer > 0.0:
		return
	warn_timer = 25.0
	var on_foot := mode == "foot"
	if survival.water < 20:
		ui.show_hint("Du hast Durst. Trink etwas ({inv}).", 4)
	elif survival.food < 20:
		ui.show_hint("Du hast Hunger. Iss etwas ({inv}).", 4)
	elif survival.energy < 15:
		ui.show_hint("Du bist sehr müde. Halte an und schlaf im Auto ({sleep}).", 5)
	elif not on_foot and car.fuel < 3 and car.fuel > 0:
		ui.show_hint("Der Tank ist fast leer!", 4)
	elif not on_foot and car.leak:
		ui.show_hint("Spritleck! Werkzeugkasten an der Motorhaube benutzen.", 4)
	elif not on_foot and car.engine < 25:
		ui.show_hint("Der Motor raucht. Repariere ihn mit einem Werkzeugkasten.", 4)
	elif not on_foot and sky.night > 0.5 and not car.lights:
		ui.show_hint("Es wird dunkel: {lights} schaltet das Licht ein", 4)
	else:
		warn_timer = 3.0


# ---------------------------------------------------------------------------
# Kamera und Lichter
# ---------------------------------------------------------------------------
func _update_camera(delta: float) -> void:
	var ct := car.get_global_transform_interpolated()
	var cpos := ct.origin
	var inside := mode == "car" and camera_mode == "cockpit" and state in ["play", "pause"]
	if cockpit != null and (not is_instance_valid(cockpit) or not inside or cockpit.car != car or cockpit.key != Cockpit.key_of(car, ui.editor.look, riding)):
		if is_instance_valid(cockpit):
			cockpit.close()
		cockpit = null
	if inside and cockpit == null:
		cockpit = Cockpit.new()
		cockpit.setup(car, ui.editor.look, riding)
		cab_yaw = 0.0
		cab_pitch = 0.0
		_cab_vel = car.linear_velocity
	if state == "start" or state == "dead":
		var t := Time.get_ticks_msec() / 1000.0
		var f := player.global_position if mode == "foot" else cpos
		# Menükamera: schwenkt langsam auf der Seite ohne Strommasten hin und her,
		# das Auto steht rechts im Bild (links ist das Menü)
		var a := sin(t * 0.08) * 0.75
		var cp := f + Vector3(-cos(a) * 8.5, 2.0, sin(a) * 8.5)
		cp.y = maxf(cp.y, Shape.surface_height(cp.x, cp.z) + 1.2)
		cam.global_position = cp
		cam.look_at(f + Vector3(0, 0.8, 0))
		cam.rotate_object_local(Vector3.UP, 0.3)
		cam.fov = 55.0
		return
	if mode == "foot":
		var dir := view_dir()
		var pp := player.get_global_transform_interpolated().origin
		var bob := absf(sin(player.phase)) * 0.04 * minf(1.0, player.speed / 4.0) if player.is_on_floor() else 0.0
		var head := pp + Vector3(0, 1.68 + bob, 0)
		if foot_cam == "first":
			cam.global_position = head + dir * 0.15
			cam.look_at(head + dir * 10.0)
			cam.fov = guns.fov(72.0)
		else:
			var tgt := pp + Vector3(0, 1.5, 0)
			var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
			var pos := tgt - dir * 4.2 + right * 0.5
			pos.y = maxf(pos.y, Shape.surface_height(pos.x, pos.z) + 0.4)
			cam.global_position = pos
			cam.look_at(tgt + right * 0.5 + dir * 2.0)
			cam.fov = guns.fov(65.0)
	elif camera_mode == "cockpit":
		_cockpit_camera(delta, ct)
	else:
		var fwd := ct.basis.z
		var flat := Vector3(fwd.x, 0, fwd.z).normalized()
		var far := 1.0 + maxf(0.0, car.half_len - 2.7) * 0.2 + (0.35 if car.fly else 0.0) # große Fahrzeuge: mehr Abstand
		var tp := cpos - flat * 7.5 * far + Vector3(0, 3.0 * far + float(car.spec.get("lift", 0.0)), 0)
		var lk := cpos + flat * 6.0 + Vector3(0, 1.0, 0)
		if not cam_init:
			cam_pos = tp
			cam_look = lk
			cam_init = true
		cam_pos = cam_pos.lerp(tp, 1.0 - exp(-delta * (6.0 + maxf(0.0, absf(car.speed) - 38.0) * 0.2)))
		cam_look = cam_look.lerp(lk, 1.0 - exp(-delta * 12.0))
		cam_pos.y = maxf(cam_pos.y, Shape.surface_height(cam_pos.x, cam_pos.z) + 0.8)
		var o := pad.orbit()
		orbit = Vector2(lerp_angle(orbit.x, o.x, 1.0 - exp(-delta * 9.0)), lerpf(orbit.y, o.y, 1.0 - exp(-delta * 9.0)))
		var cp := cam_pos
		var cl := cam_look
		if orbit.length() > 0.01:
			cp = cpos + (cam_pos - cpos).rotated(Vector3.UP, orbit.x) + Vector3(0, orbit.y * 4.0, 0)
			cp.y = maxf(cp.y, Shape.surface_height(cp.x, cp.z) + 0.6)
			cl = cam_look.lerp(cpos + Vector3(0, 1.0, 0), clampf(orbit.length() * 1.2, 0.0, 1.0))
		cam.global_position = cp
		cam.look_at(cl)
		cam.fov = 60.0 + minf(14.0, absf(car.speed) * 0.35)
	if shake > 0.0:
		cam.global_position += Vector3(randf() - 0.5, randf() - 0.5, 0) * shake * 0.3
		shake = maxf(0.0, shake - delta * 3.0)


# Ego-Perspektive: Kopf im Innenraum, Maus zum Umsehen. Beim Fahren dreht der Blick
# nach einer Weile von selbst wieder nach vorn.
func _cockpit_camera(delta: float, ct: Transform3D) -> void:
	var lk: Vector2 = _input_now.get("look_car", Vector2.ZERO) if state == "play" and not ui.is_open and sleeping < 0.0 else Vector2.ZERO
	cab_idle = 0.0 if lk.length() > 0.0005 else cab_idle + delta
	cab_yaw = clampf(cab_yaw - lk.x, -2.6, 2.6)
	cab_pitch = clampf(cab_pitch - lk.y, -1.0, 0.7)
	if cab_idle > 2.0 and absf(car.speed) > 4.0 and not riding:
		cab_yaw = lerpf(cab_yaw, 0.0, 1.0 - exp(-delta * 2.5))
		cab_pitch = lerpf(cab_pitch, 0.0, 1.0 - exp(-delta * 2.5))
	var acc := Vector3.ZERO
	if delta > 0.0 and not car.freeze:
		acc = ct.basis.inverse() * (car.linear_velocity - _cab_vel) / delta
	_cab_vel = car.linear_velocity
	cab_sway = cab_sway.lerp((-acc * 0.0035).limit_length(0.035), 1.0 - exp(-delta * 5.0))
	var into := clampf(car.steering * 0.35, -0.12, 0.12) # Blick geht leicht in die Kurve
	cam.global_transform = ct * Transform3D(Basis(Vector3.UP, PI + cab_yaw + into) * Basis(Vector3.RIGHT, cab_pitch - 0.1), cockpit.head(cab_yaw) + cab_sway)
	cam.fov = 75.0
	cockpit.update(delta, sky.day, odometer / 1000.0, ("%s MHz" % Synth.STATIONS[audio.station].freq) if audio.radio_on else "AUS", gear_text() if car.running else "–", ct)


func _update_lights() -> void:
	var on := flash_on and mode == "foot" and backpack.has("flashlight")
	if flash_on and not on and mode == "foot":
		flash_on = false
	flashlight.light_energy = 6.0 if on else 0.0
	if on:
		var dir := view_dir()
		var p := cam.global_position + Vector3(0, -0.15, 0) if foot_cam == "first" else player.global_position + Vector3(0, 1.3, 0)
		flashlight.global_position = p
		flashlight.look_at(p + dir * 10.0)
	var f := player.global_position if mode == "foot" else car.global_position
	var lst: Array = world.lights_near(f.x, f.z) if sky.night > 0.15 else []
	for i in 2:
		var l := site_lights[i]
		if i < lst.size() and (lst[i] as Vector3).distance_to(f) < 160.0:
			l.global_position = lst[i]
			l.light_energy = 3.0 * sky.night
		else:
			l.light_energy = 0.0


# ---------------------------------------------------------------------------
# Testmodus: fährt oder stellt sich irgendwo hin, speichert ein Bild und beendet sich
# ---------------------------------------------------------------------------
func _test_tick(delta: float) -> void:
	if not test.has("shot") or loading or test_done:
		return
	test_time += delta
	# perf=1: Bildzeiten messen (ab 3 s): Mittel, schlechtestes Bild, Ruckler über 25 ms
	if test.has("perf") and test_time > float(test.get("perf_from", "3")):
		var pf: Dictionary = test.get("_pf_d", {"n": 0, "sum": 0.0, "max": 0.0, "hitch": 0, "proc": 0.0, "phys": 0.0})
		pf.n += 1
		pf.sum += delta
		pf.max = maxf(pf.max, delta)
		if delta > 0.025:
			pf.hitch += 1
		pf.proc += Performance.get_monitor(Performance.TIME_PROCESS)
		pf.phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		test["_pf_d"] = pf
	# panne=tire|heat|leak: Panne nach 2 s auslösen, nach 4 s Zustand ausgeben, bei fix=1 danach beheben
	if test.has("panne") and test_time > 2.0 and not test.has("_p1"):
		test["_p1"] = true
		var f0 := car.fuel
		trigger_breakdown(str(test.panne))
		test["_pf"] = f0
		print("TEST panne %s: reifen=%s hitze=%.0f leck=%s laeuft=%s" % [test.panne, str(car.tires), car.overheat, car.leak, car.running])
	if test.has("panne") and test_time > 4.5 and not test.has("_p2"):
		test["_p2"] = true
		print("TEST panne nach 2.5 s: kmh=%d sprit %.2f -> %.2f laeuft=%s" % [roundi(car.speed * 3.6), float(test._pf), car.fuel, car.running])
		if test.has("fix"):
			if car.leak:
				repair_engine({"type": "repair"})
			if car.overheat > 0.0:
				cool_engine({"type": "water", "fill": 1.0})
			print("TEST behoben: hitze=%.0f leck=%s laeuft=%s" % [car.overheat, car.leak, car.running])
	if test.has("func"):
		_func_test()
	if test.has("site") and not test_placed:
		test_placed = true
		var d = Shape.site_def(int(test.site))
		if d:
			# Spielfigur vor den Ort stellen und hinschauen
			var off: float = d.hw + float(test.get("dist", "9"))
			var px: float = d.cx - d.c * off
			var pz: float = d.cz + d.s * off
			mode = "foot"
			_player_active(true)
			if test.has("inside"):
				var w := Shape.site_to_world(d, float(test.get("lx", "0")), float(test.get("lz", "0")))
				px = w.x
				pz = w.y
			player.place_at(px, pz, 0)
			player.global_position.y = d.h0 + 0.2
			cam_yaw = atan2(-(d.cx - px), -(d.cz - pz)) if not test.has("yaw") else float(test.yaw) + d.yaw
			cam_pitch = float(test.get("pitch", "-0.08"))
			if test.has("third"):
				foot_cam = "third"
	if test.has("veh") and not test_placed and test_time > 1.0:
		# schräg von vorne seitlich auf das Fahrzeug schauen
		test_placed = true
		var cp := car.global_position
		var f := car.forward()
		var side := car.global_basis.x
		var vp := cp + f * 3.6 + side * float(test.get("side", "2.6"))
		mode = "foot"
		_player_active(true)
		player.place_at(vp.x, vp.z, 0)
		cam_yaw = atan2(-(cp.x - vp.x), -(cp.z - vp.z))
		cam_pitch = float(test.get("pitch", "-0.25"))
	# stuck=before|after: Auto umgekippt ins Gelände legen, dann (after) „Auto auf die Straße stellen“
	if test.has("stuck") and test_time > 0.8 and not test.has("_stuck1"):
		test["_stuck1"] = true
		var sp := car.global_position + Vector3(28, 0, 0)
		car.place(Vector3(sp.x, Shape.ground_height(sp.x, sp.z) + 1.2, sp.z), Basis(Vector3.FORWARD, 2.6))
		print("TEST stuck: abstand zur strasse=%.1f" % (sp.x - Shape.road_x(sp.z)))
	if test.has("stuck") and str(test.stuck) == "after" and test_time > 2.5 and not test.has("_stuck2"):
		test["_stuck2"] = true
		set_paused(true)
		car_to_road()
		print("TEST road: abstand zur strasse=%.1f oben=%.2f state=%s mode=%s" % [car.global_position.x - Shape.road_x(car.global_position.z), car.global_basis.y.y, state, mode])
	# away=menu|back: aussteigen, weit weglaufen, dann Pausemenü zeigen oder „Zurück zum Auto“ drücken
	if test.has("away") and test_time > 0.8 and not test.has("_away1"):
		test["_away1"] = true
		car.linear_velocity = Vector3.ZERO
		car.speed = 0.0
		exit_car()
		var fp := car.global_position + Vector3(60, 0, 40)
		player.place_at(fp.x, fp.z, 0)
		print("TEST away: abstand=%.0f" % player.global_position.distance_to(car.global_position))
		if str(test.away) == "menu":
			set_paused(true)
	if test.has("away") and str(test.away) == "back" and test_time > 1.6 and not test.has("_away2"):
		test["_away2"] = true
		set_paused(true)
		return_to_car()
		print("TEST back: abstand=%.1f state=%s mode=%s" % [player.global_position.distance_to(car.global_position), state, mode])
	if test.has("inv") and test_time > 1.0 and not ui.is_open:
		ui.open_inventory({"label": "Kofferraum", "inv": trunk})
	# rock=1: zu Fuß vor die nächste Felsgruppe stellen und sie anschauen
	if test.has("rock") and not test_placed and world.outcrops.size() > 0:
		test_placed = true
		var best: Vector2 = world.outcrops[0]
		for o in world.outcrops:
			if o.distance_to(Vector2(car.global_position.x, car.global_position.z)) < best.distance_to(Vector2(car.global_position.x, car.global_position.z)):
				best = o
		var pp := best + Vector2(float(test.get("dist", "14")), 0)
		mode = "foot"
		_player_active(true)
		player.place_at(pp.x, pp.y, 0)
		player.global_position.y = Shape.ground_height(pp.x, pp.y) + 0.2
		cam_yaw = atan2(-(best.x - pp.x), -(best.y - pp.y))
		cam_pitch = -0.05
	# dealer=view|buy|window: Autohändler ansehen, ein Auto kaufen oder das Fenster öffnen
	if test.has("_dealer_i") and test_time > 1.0 and not test.has("_dealer_done"):
		var dp = _site_point(int(test._dealer_i), "dealer")
		if dp != null:
			test["_dealer_done"] = true
			var sd: Dictionary = world.sites[int(test._dealer_i)].def
			money = 900
			var vp := Shape.site_to_world(sd, -24.0, -12.0)
			var look := Shape.site_to_world(sd, 0.0, 2.0)
			mode = "foot"
			_player_active(true)
			player.place_at(vp.x, vp.y, 0)
			cam_yaw = atan2(-(look.x - vp.x), -(look.y - vp.y))
			cam_pitch = -0.08
			match str(test.dealer):
				"window":
					ui.open_dealer(dp)
				"buy":
					print("TEST dealer: wert=", car.trade_value(), " geld=", money, " tausch=", can_trade_in(dp))
					var err := buy_car("suv", true, dp)
					print("TEST dealer buy suv(tausch): '", err, "' car=", car.display_name(), " fuel=", car.fuel, " geld=", money, " fahrzeuge=", vehicles.size())
					var err2 := buy_car("van", false, dp)
					print("TEST dealer buy van (platz belegt erwartet): '", err2, "'")
	# screen=pause|controls|audio|gfx|dead: ein Menü für Testbilder öffnen
	if test.has("screen") and test_time > 1.0 and not test.has("_screen_done"):
		test["_screen_done"] = true
		var from: Control = ui.start_menu if state == "start" else ui.pause_menu
		if state == "play" and test.screen != "dead":
			set_paused(true)
		match str(test.screen):
			"controls":
				ui.open_sub(ui.controls_menu, from)
			"audio":
				ui.open_audio(from)
			"gfx":
				ui.open_gfx(from)
			"dead":
				die("Du bist verdurstet.")
			"hud":
				set_paused(false)
				audio.set_radio(true)
				car.lights = true
				survival.water = 15.0
				ui.show_hint("Buschsteppe", 9)
			"shop", "pump", "upgrades", "inv":
				set_paused(false)
				money = 140
				backpack.add(Items.new_item("water"))
				backpack.add(Items.new_item("jerry"))
				backpack.add(Items.new_item("canned"))
				match str(test.screen):
					"shop":
						ui.open_shop(false)
					"pump":
						ui.open_pump({"x": car.global_position.x, "z": car.global_position.z})
					"upgrades":
						ui.open_upgrades(0.8)
					"inv":
						ui.open_inventory({"label": "Kofferraum", "inv": trunk})
	if test.has("gfxmenu") and test_time > 1.0 and not ui.gfx_menu.visible:
		ui.open_gfx(ui.pause_menu)
	if test.has("cockpit"):
		camera_mode = "cockpit"
	if test.has("lights"):
		car.lights = true
	var wait := float(test.get("wait", test.get("drive", "3"))) + 2.0
	if test_time > wait:
		test_done = true
		var cp := car.global_position
		print("TEST diff: hc=%s stufe=%d gefahr=%.2f hunger_x=%.2f sprit_x=%.2f reifen_x=%.2f preis_x=%.2f benzin=$%.2f wasser=$%d geld=$%d tank=%.1f" % [hardcore, stage(), danger(), survival.drain_mul, Car.fuel_mul, Car.wear_mul, price_mul(), ui.FUEL_PRICE, ui.item_price("water"), money, car.fuel])
		if test.has("_pf_d"):
			var pf: Dictionary = test._pf_d
			print("TEST perf: bilder=%d mittel=%.1f ms (%.0f fps) schlechtestes=%.1f ms ruckler=%d skripte=%.2f ms physik=%.2f ms drawcalls=%d objekte=%d dreiecke=%dk" % [pf.n, pf.sum / pf.n * 1000.0, pf.n / pf.sum, pf.max * 1000.0, pf.hitch, pf.proc / pf.n * 1000.0, pf.phys / pf.n * 1000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
		print("TEST state=%s mode=%s kmh=%d z=%.1f x_off=%.2f fuel=%.2f engine=%.0f tires=%s chunks=%d sites=%d items=%d fps=%d" % [state, mode, roundi(car.speed * 3.6), cp.z, cp.x - Shape.road_x(cp.z), car.fuel, car.engine, str(car.tires), world.terrain.size(), world.sites.size(), item_mgr.active.size(), Engine.get_frames_per_second()])
		var names := []
		for i in world.sites:
			names.append("%d:%s@%d" % [i, world.sites[i].def.type, roundi(-world.sites[i].def.zc)])
		print("TEST sites: ", ", ".join(names))
		get_viewport().get_texture().get_image().save_png(test.shot)
		get_tree().quit()


var _ft_stage := 0


func _site_point(i: int, kind: String):
	if not world.sites.has(i):
		return null
	for it in world.sites[i].interactables:
		if it.kind == kind:
			return it
	return null


# Spielt die wichtigsten Abläufe einmal durch und schreibt die Ergebnisse in die Konsole
func _func_test() -> void:
	var s := _ft_stage
	if s == 0 and test_time > 3.0 and absf(car.speed) < 1.0:
		exit_car()
		print("FT exit: mode=", mode, " player=", player.global_position)
		_ft_stage = 1
	elif s == 1 and test_time > 3.5:
		var p = _site_point(0, "pump")
		player.place_at(p.x - 1.2, p.z, 0)
		cam_yaw = atan2(-(p.x - player.global_position.x), -(p.z - player.global_position.z))
		cam_pitch = -0.3
		_ft_stage = 2
	elif s == 2 and test_time > 4.0:
		target = find_target()
		print("FT target: ", target_label(target) if target else "nichts")
		interact(target)
		print("FT panel: ", ui.kind, " near=", car_near_pump(target) if target else false)
		var f0 := car.fuel
		ui._fill_car(10.0)
		print("FT tanken: ", f0, " -> ", car.fuel, " geld=", money)
		ui.close()
		var shop = _site_point(0, "shop")
		interact(shop)
		ui._buy("water")
		ui._buy("medkit")
		print("FT laden: panel=", ui.kind, " rucksack=", backpack.items.size(), " geld=", money)
		ui.close()
		_ft_stage = 3
	elif s == 3 and test_time > 4.5:
		var found := false
		for i in world.sites:
			for it in world.sites[i].interactables:
				if it.kind == "container" and not found:
					found = true
					interact(it)
					print("FT behaelter ", it.label, ": ", ui.other.inv.items.size() if ui.other else -1, " Teile")
					if ui.other:
						ui._take_all(ui.other.inv)
					ui.close()
		var picked := 0
		for id in item_mgr.active.keys():
			if picked < 2:
				interact({"kind": "item", "entry": item_mgr.active[id]})
				picked += 1
		print("FT aufgehoben: ", picked, " rucksack=", backpack.items.size(), " ", backpack.items.map(func(x): return Items.label(x)))
		var w = backpack.find("water")
		survival.water = 40.0
		use_item(w)
		print("FT trinken: wasser=", survival.water)
		ui.open_inventory({"label": "Kofferraum", "inv": trunk})
		ui.render()
		ui.close()
		drop_item(backpack.items[0])
		backpack.remove(backpack.items[0])
		survival.energy = 50.0
		try_sleep()
		_ft_stage = 4
	elif s == 4 and sleeping < 0.0 and test_time > 6.0:
		print("FT geschlafen: energie=", survival.energy, " uhr=", format_clock(hours))
		player.place_at(car.global_position.x + 2.0, car.global_position.z, 0)
		enter_car()
		print("FT einsteigen: mode=", mode)
		var d := _save_dict()
		var back = JSON.parse_string(JSON.stringify(d))
		print("FT speichern: ", typeof(back) == TYPE_DICTIONARY, " felder=", back.size())
		_apply_save(back)
		print("FT laden: mode=", mode, " geld=", money, " seed=", Shape.seed_value)
		_ft_stage = 5
		test["drive"] = "1"