class_name Pad
extends Node
# Controller: Belegung (änderbar), Menüs mit Steuerkreuz, Bildschirmtastatur, Vibration
# und die passenden Tastennamen für alle Hinweise im Spiel.

# Aktion -> [Name, Standardknopf, Tastaturtaste (0 = wird gehalten oder eigens behandelt)]
const FOOT := {
	"jump": ["Springen", JOY_BUTTON_A, 0],
	"use": ["Benutzen", JOY_BUTTON_X, KEY_E],
	"enter": ["Einsteigen", JOY_BUTTON_Y, KEY_G],
	"reload": ["Nachladen", JOY_BUTTON_B, KEY_R],
	"gun_prev": ["Vorige Waffe", JOY_BUTTON_LEFT_SHOULDER, 0],
	"gun_next": ["Nächste Waffe", JOY_BUTTON_RIGHT_SHOULDER, KEY_Q],
	"run": ["Rennen", JOY_BUTTON_LEFT_STICK, 0],
	"cam": ["Ansicht wechseln", JOY_BUTTON_RIGHT_STICK, KEY_C],
	"inv": ["Inventar", JOY_BUTTON_BACK, KEY_TAB],
	"light": ["Taschenlampe", JOY_BUTTON_DPAD_UP, KEY_F],
	"sleep": ["Schlafen", JOY_BUTTON_DPAD_DOWN, KEY_Z],
	"heal": ["Verbandskasten", JOY_BUTTON_DPAD_LEFT, 0],
	"mute": ["Ton aus", JOY_BUTTON_DPAD_RIGHT, KEY_M],
}
const CAR := {
	"hand": ["Handbremse / Steigen", JOY_BUTTON_A, 0],
	"horn": ["Hupe / Sinken", JOY_BUTTON_B, 0],
	"lights": ["Licht", JOY_BUTTON_X, KEY_L],
	"enter": ["Aussteigen", JOY_BUTTON_Y, KEY_G],
	"reset": ["Zurück auf die Straße", JOY_BUTTON_LEFT_SHOULDER, KEY_R],
	"cam": ["Ansicht wechseln", JOY_BUTTON_RIGHT_SHOULDER, KEY_C],
	"mute": ["Ton aus", JOY_BUTTON_LEFT_STICK, KEY_M],
	"back": ["Nach hinten sehen", JOY_BUTTON_RIGHT_STICK, 0],
	"inv": ["Kofferraum", JOY_BUTTON_BACK, KEY_TAB],
	"radio": ["Radio an/aus", JOY_BUTTON_DPAD_UP, KEY_N],
	"sleep": ["Schlafen", JOY_BUTTON_DPAD_DOWN, KEY_Z],
	"volume": ["Radio-Lautstärke", JOY_BUTTON_DPAD_LEFT, KEY_V],
	"station": ["Nächster Sender", JOY_BUTTON_DPAD_RIGHT, KEY_B],
}
const NAMES := {
	"xbox": {0: "A", 1: "B", 2: "X", 3: "Y", 4: "View", 6: "Menü", 7: "L3", 8: "R3", 9: "LB", 10: "RB", "lt": "LT", "rt": "RT"},
	"ps": {0: "Kreuz", 1: "Kreis", 2: "Quadrat", 3: "Dreieck", 4: "Create", 6: "Options", 7: "L3", 8: "R3", 9: "L1", 10: "R1", "lt": "L2", "rt": "R2"},
	"nintendo": {0: "B", 1: "A", 2: "Y", 3: "X", 4: "−", 6: "+", 7: "L3", 8: "R3", 9: "L", 10: "R", "lt": "ZL", "rt": "ZR"},
}
# Platzhalter in Hinweisen: {use} usw. -> Text für die Tastatur
const KEYS := {"use": "E", "enter": "G", "inv": "Tab", "cam": "C", "reset": "R", "reload": "R", "sleep": "Z", "pause": "Esc", "gun_next": "Q", "light": "F", "lights": "L",
	"move": "WASD", "look": "Maus", "shoot": "Linke Maustaste", "aim": "Rechte Maustaste", "gas": "W", "hand": "Leertaste", "horn": "Shift", "steer": "A/D"}

var g
var ui: GameUI
var device := 0
var active := false # zuletzt wurde der Controller benutzt (nicht Maus oder Tastatur)
var style := "xbox"
var sens := 1.0
var invert := false
var vibrate := true
var map := {"foot": {}, "car": {}}
var down := {} # gedrückte Knöpfe
var axes := {}
var running := false # Rennen: einmal drücken, bis der Stick losgelassen wird

var menu: Control
var rows := []
var wait_for = null # [Gruppe, Aktion]: der nächste Knopf wird diese Belegung

var cur: Control
var last_pos := {} # Menü -> zuletzt gewählte Stelle
var _root: Control
var _settle := 0
var _rep := 0.0
var _dir := Vector2.ZERO
var ring: Panel
var bar: PanelContainer
var bar_l: Label

var kb: Control # Bildschirmtastatur
var kb_text: Label
var kb_value := ""
var kb_done := Callable()
var kb_big := true
var kb_grid: VBoxContainer
var kb_max := 40


func _init(main) -> void:
	g = main
	process_priority = 10


func _ready() -> void:
	for grp in ["foot", "car"]:
		for a in table(grp):
			map[grp][a] = table(grp)[a][1]
	var c := ConfigFile.new()
	if c.load(Synth.SETTINGS_PATH) == OK:
		sens = clampf(float(c.get_value("controller", "tempo", 1.0)), 0.3, 2.5)
		invert = bool(c.get_value("controller", "umkehren", false))
		vibrate = bool(c.get_value("controller", "vibration", true))
		for grp in ["foot", "car"]:
			for a in map[grp]:
				map[grp][a] = int(c.get_value("controller", grp + "_" + a, map[grp][a]))
	Input.joy_connection_changed.connect(_connection)
	for p in Input.get_connected_joypads():
		device = p
		_set_style()
		break


static func table(grp: String) -> Dictionary:
	return FOOT if grp == "foot" else CAR


func save() -> void:
	var c := ConfigFile.new()
	c.load(Synth.SETTINGS_PATH)
	c.set_value("controller", "tempo", sens)
	c.set_value("controller", "umkehren", invert)
	c.set_value("controller", "vibration", vibrate)
	for grp in map:
		for a in map[grp]:
			c.set_value("controller", grp + "_" + a, map[grp][a])
	c.save(Synth.SETTINGS_PATH)


func _connection(id: int, on: bool) -> void:
	if on:
		device = id
		_set_style()
		ui.show_hint("Controller verbunden: %s" % Input.get_joy_name(id), 3)
	elif id == device:
		down.clear()
		axes.clear()
		running = false
		_use(false)
		if g.state == "play" and not ui.is_open:
			g.set_paused(true)
		ui.show_hint("Controller getrennt", 4)


func _set_style() -> void:
	var n := Input.get_joy_name(device).to_lower()
	style = "xbox"
	for w in ["playstation", "ps3", "ps4", "ps5", "dualshock", "dualsense", "sony", "wireless controller"]:
		if w in n and not "xbox" in n:
			style = "ps"
	for w in ["nintendo", "switch", "joy-con"]:
		if w in n:
			style = "nintendo"
	if ui:
		refresh()


func _use(on: bool) -> void:
	if active == on:
		return
	active = on
	ui.keys_changed()
	if not on and Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func grp() -> String:
	return "car" if g.mode == "car" else "foot"


func held(a: String) -> bool:
	return map[grp()].has(a) and down.get(map[grp()][a], false)


# Stick mit weicher Mitte: außerhalb der toten Zone sanft von 0 bis 1
func stick(right: bool) -> Vector2:
	var v := Vector2(axes.get(JOY_AXIS_RIGHT_X if right else JOY_AXIS_LEFT_X, 0.0), axes.get(JOY_AXIS_RIGHT_Y if right else JOY_AXIS_LEFT_Y, 0.0))
	var l := v.length()
	return v / l * minf(1.0, (l - 0.16) / 0.8) if l > 0.16 else Vector2.ZERO


func trigger(right: bool) -> float:
	var v: float = axes.get(JOY_AXIS_TRIGGER_RIGHT if right else JOY_AXIS_TRIGGER_LEFT, 0.0)
	return clampf((v - 0.06) / 0.9, 0.0, 1.0)


func rumble(weak: float, strong: float, t: float) -> void:
	if active and vibrate:
		Input.start_joy_vibration(device, clampf(weak, 0, 1), clampf(strong, 0, 1), t)


# Eingaben des Controllers in die Spieleingabe mischen
func add_input(inp: Dictionary, delta: float) -> void:
	if not active:
		return
	var l := stick(false)
	if l != Vector2.ZERO:
		inp.steer = -signf(l.x) * pow(absf(l.x), 1.35) if absf(l.x) > 0.02 else inp.steer
		inp.x = l.x
		inp.z = -l.y
		inp.pull = l.y # im Flugzeug: Stick zu sich ziehen = steigen
	else:
		running = false
	var r := stick(true)
	var k := r * r.length() * sens * delta
	var look := Vector2(k.x * 3.4, k.y * 2.3 * (-1.0 if invert else 1.0))
	inp.look += look
	inp.look_car += look
	inp.throttle = maxf(inp.throttle, trigger(true))
	inp.brake = maxf(inp.brake, trigger(false))
	if grp() == "car":
		inp.handbrake = inp.handbrake or held("hand")
		if held("horn"):
			if g.car.fly:
				inp.run = true
			else:
				inp.horn = true
	else:
		inp.jump = inp.jump or held("jump")
		inp.run = inp.run or running


# Außenkamera im Auto: Umsehen mit dem rechten Stick, Blick zurück auf Knopfdruck
func orbit() -> Vector2:
	if not active or g.mode != "car" or ui.is_open or g.state != "play":
		return Vector2.ZERO
	if held("back"):
		return Vector2(PI, 0)
	var r := stick(true)
	return Vector2(-r.x * 2.6, r.y * 0.6 * (-1.0 if invert else 1.0))


# ---------------------------------------------------------------------------
# Knöpfe
# ---------------------------------------------------------------------------
func event(e: InputEvent) -> void:
	if e is InputEventJoypadMotion:
		if absf(e.axis_value) > 0.4:
			device = e.device
			_use(true)
		if e.device == device:
			axes[e.axis] = e.axis_value
	elif e is InputEventJoypadButton:
		if e.device != device:
			device = e.device
			_set_style()
		_use(true)
		down[e.button_index] = e.pressed
		if e.pressed:
			_press(e.button_index)
	elif e is InputEventMouseMotion:
		if e.relative.length() > 3.0:
			_use(false)
	elif e is InputEventKey or e is InputEventMouseButton:
		if e.pressed:
			_use(false)


func _press(b: int) -> void:
	if wait_for != null:
		_bind(b)
		return
	var r := root()
	if r != null:
		_menu_press(r, b)
		return
	if g.loading:
		return
	if b == JOY_BUTTON_START:
		g.pressed.append(KEY_ESCAPE)
		return
	if g.sleeping >= 0.0:
		if b in [JOY_BUTTON_A, JOY_BUTTON_B]:
			g.pressed.append(KEY_Z)
		return
	var t := table(grp())
	for a in map[grp()]:
		if map[grp()][a] != b:
			continue
		match a:
			"gun_prev":
				g.guns.cycle(-1)
			"run":
				running = not running
			"heal":
				var kits: Array = g.backpack.items.filter(func(it): return it.type == "medkit")
				if kits.is_empty():
					ui.show_hint("Kein Verbandskasten im Rucksack", 2)
				elif g.survival.health < 99.0:
					g.use_item(kits[0])
			_:
				if t[a][2] != 0:
					g.pressed.append(t[a][2])


# ---------------------------------------------------------------------------
# Tastennamen
# ---------------------------------------------------------------------------
func button_name(b: int) -> String:
	if b >= JOY_BUTTON_DPAD_UP and b <= JOY_BUTTON_DPAD_RIGHT:
		return "Kreuz " + ["▲", "▼", "◀", "▶"][b - JOY_BUTTON_DPAD_UP]
	return NAMES[style].get(b, "Knopf %d" % b)


func key(a: String) -> String:
	if not active:
		return KEYS.get(a, "?")
	match a:
		"move", "steer":
			return "Linker Stick"
		"look":
			return "Rechter Stick"
		"shoot", "gas":
			return NAMES[style]["rt"]
		"aim":
			return NAMES[style]["lt"]
		"pause":
			return button_name(JOY_BUTTON_START)
	var first: String = "car" if a in ["hand", "horn", "reset", "lights"] else ("foot" if a in ["use", "reload", "gun_next", "light"] else grp())
	return button_name(map[first].get(a, -1))


# Ersetzt {use}, {enter} … durch die Taste des gerade benutzten Geräts
func fill(text: String) -> String:
	if not "{" in text:
		return text
	for a in KEYS:
		text = text.replace("{" + a + "}", key(a))
	return text


# ---------------------------------------------------------------------------
# Menüs bedienen
# ---------------------------------------------------------------------------
func build(parent: Control) -> void:
	ring = Panel.new()
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.set_border_width_all(3)
	s.border_color = Color("#ffe9b8")
	s.set_corner_radius_all(6)
	s.shadow_color = Color(GameUI.ACCENT, 0.55)
	s.shadow_size = 6
	ring.add_theme_stylebox_override("panel", s)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.visible = false
	_build_menu(parent)
	_build_kb(parent)
	parent.add_child(ring)
	bar = PanelContainer.new()
	bar.add_theme_stylebox_override("panel", ui._sb(Color(0.05, 0.04, 0.03, 0.8), 6, 14))
	bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.offset_bottom = -10
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_l = ui._label("", 15, Color(1, 0.95, 0.88))
	bar.add_child(bar_l)
	bar.visible = false
	parent.add_child(bar)


func root() -> Control:
	if g.loading or ui == null or ui.start_menu == null:
		return null
	for m in [kb, menu, ui.audio_menu, ui.gfx_menu, ui.mp_menu, ui.editor.menu, ui.controls_menu]:
		if m and m.visible:
			return m
	if ui.is_open:
		return ui.panel
	for m in [ui.start_menu, ui.pause_menu, ui.dead_menu]:
		if m.visible:
			return m
	return null


func _usable(c: Control) -> bool:
	if not is_instance_valid(c) or c.is_queued_for_deletion() or not c.is_visible_in_tree():
		return false
	if c is BaseButton:
		return not c.disabled
	return c is Slider or (c is LineEdit and c.editable)


func _collect(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c.is_queued_for_deletion():
			continue
		if c is Control:
			if not c.visible:
				continue
			if _usable(c):
				out.append(c)
		_collect(c, out)


func _select(c: Control, sound := true) -> void:
	cur = c
	if c == null:
		return
	last_pos[_root] = c.get_global_rect().get_center()
	var p := c.get_parent()
	while p:
		if p is ScrollContainer:
			p.ensure_control_visible(c)
		p = p.get_parent()
	if sound:
		g.audio.play("ui")


func _process(delta: float) -> void:
	var r := root()
	if r != _root:
		_root = r
		cur = null
		_settle = 2
	if active and (r != null) and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	ring.visible = false
	bar.visible = active and r != null
	if r == null or not active:
		return
	var tabs := ui.is_open and ((ui.kind == "shop" and not ui.vending) or ui.kind == "mods") or r == ui.editor.menu
	var txt := "%s Auswählen" % button_name(0)
	if r != ui.start_menu and r != ui.dead_menu:
		txt += "     %s Zurück" % button_name(1)
	if tabs:
		txt += "     %s / %s Reiter" % [button_name(9), button_name(10)]
	if r == kb:
		txt = "%s Tippen     %s Löschen     %s Leerzeichen     %s Fertig     %s Abbrechen" % [button_name(0), button_name(2), button_name(3), button_name(6), button_name(1)]
	elif wait_for != null:
		txt = "Drück jetzt den neuen Knopf ({pause} = abbrechen)".replace("{pause}", button_name(6))
	bar_l.text = txt
	# Fenster bauen sich nach jedem Klick neu auf: danach die nächstgelegene Stelle wählen
	if cur != null and not _usable(cur):
		cur = null
		_settle = 2
	if cur == null:
		_settle -= 1
		if _settle < 0:
			_pick_start(r)
	if cur != null:
		var q := cur.get_global_rect().grow(4)
		ring.global_position = q.position
		ring.size = q.size
		ring.visible = true
		last_pos[_root] = q.get_center()
	# Steuerkreuz oder linker Stick, mit Wiederholung beim Halten
	var d := Vector2.ZERO
	var s := stick(false)
	if down.get(JOY_BUTTON_DPAD_UP, false) or s.y < -0.55:
		d = Vector2.UP
	elif down.get(JOY_BUTTON_DPAD_DOWN, false) or s.y > 0.55:
		d = Vector2.DOWN
	elif down.get(JOY_BUTTON_DPAD_LEFT, false) or s.x < -0.55:
		d = Vector2.LEFT
	elif down.get(JOY_BUTTON_DPAD_RIGHT, false) or s.x > 0.55:
		d = Vector2.RIGHT
	if wait_for != null:
		d = Vector2.ZERO
	if d != _dir:
		_dir = d
		_rep = 0.38
		if d != Vector2.ZERO:
			move(d)
	elif d != Vector2.ZERO:
		_rep -= delta
		if _rep <= 0.0:
			_rep = 0.09
			move(d)
	# rechter Stick: blättern, im Editor drehen
	var rs := stick(true)
	if r == ui.editor.menu:
		ui.editor.spin += rs.x * delta * 3.5
	elif absf(rs.y) > 0.1:
		var sc := _scroller(r)
		if sc:
			sc.scroll_vertical += int(rs.y * delta * 1300.0)
			# Auswahl bleibt im sichtbaren Teil der Liste
			var view := sc.get_global_rect()
			if cur != null and sc.is_ancestor_of(cur) and not view.has_point(cur.get_global_rect().get_center()):
				var l := []
				_collect(sc, l)
				var at := cur.get_global_rect().get_center().clamp(view.position, view.end)
				var bd := INF
				for c in l:
					var m: Vector2 = c.get_global_rect().get_center()
					if view.has_point(m) and m.distance_to(at) < bd:
						bd = m.distance_to(at)
						cur = c


func _scroller(n: Node) -> ScrollContainer:
	for c in n.get_children():
		if c is ScrollContainer and c.visible:
			return c
		var x := _scroller(c)
		if x:
			return x
	return null


func _pick_start(r: Control) -> void:
	var l := []
	_collect(r, l)
	if l.is_empty():
		return
	var best: Control = null
	var bd := INF
	var want: Vector2 = last_pos.get(r, Vector2(-1, -1))
	for c in l:
		var q: Rect2 = c.get_global_rect()
		var d: float = q.get_center().distance_to(want) if want.x >= 0.0 else q.position.y * 3.0 + q.position.x
		if d < bd:
			bd = d
			best = c
	_select(best, false)


func move(d: Vector2) -> void:
	if _root == null:
		return
	if cur == null or not _usable(cur):
		return
	if cur is Slider and d.x != 0.0:
		cur.value += d.x * maxf(cur.step, (cur.max_value - cur.min_value) / 20.0)
		return
	var l := []
	_collect(_root, l)
	var a := cur.get_global_rect()
	var best: Control = null
	var bs := INF
	var wrap: Control = null
	var ws := INF
	for c in l:
		if c == cur:
			continue
		var b: Rect2 = c.get_global_rect()
		var to := b.get_center() - a.get_center()
		var side := Vector2(absf(d.y), absf(d.x))
		# Lücke quer zur Richtung (0, wenn sich die Flächen überdecken)
		var gap := maxf(0.0, maxf(b.position.dot(side) - a.end.dot(side), a.position.dot(side) - b.end.dot(side)))
		var along := to.dot(d)
		var cross := absf(to.dot(side))
		if along > 6.0 and (d.y != 0.0 or gap < 4.0):
			var sc := along + gap * 2.5 + cross * 0.15
			if sc < bs:
				bs = sc
				best = c
		elif d.y != 0.0 and along < -6.0:
			var sw := along + gap * 2.5 + cross * 0.15 # am Ende geht es auf der anderen Seite weiter
			if sw < ws:
				ws = sw
				wrap = c
	if best == null:
		best = wrap
	if best:
		_select(best)


func _menu_press(r: Control, b: int) -> void:
	if r == kb:
		match b:
			JOY_BUTTON_A: accept()
			JOY_BUTTON_B: kb_close(false)
			JOY_BUTTON_X: kb_key("⌫")
			JOY_BUTTON_Y: kb_key(" ")
			JOY_BUTTON_START: kb_close(true)
		return
	match b:
		JOY_BUTTON_A:
			accept()
		JOY_BUTTON_B:
			if r != ui.start_menu and r != ui.dead_menu:
				g.pressed.append(KEY_ESCAPE)
		JOY_BUTTON_START:
			if r != ui.start_menu and r != ui.dead_menu:
				g.pressed.append(KEY_ESCAPE)
		JOY_BUTTON_BACK:
			if ui.is_open:
				g.pressed.append(KEY_TAB)
		JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
			var d := 1 if b == JOY_BUTTON_RIGHT_SHOULDER else -1
			if ui.is_open and ui.kind == "shop" and not ui.vending:
				ui.shop_tab = posmod(ui.shop_tab + d, GameUI.SHOP_TABS.size())
				g.audio.play("ui")
				ui.render()
			elif ui.is_open and ui.kind == "mods":
				g.mods.tab = posmod(g.mods.tab + d, Mods.TABS.size())
				g.audio.play("ui")
				ui.render()
			elif r == ui.editor.menu:
				ui.editor._show_tab(1 - ui.editor.tab)
				g.audio.play("ui")
			elif r == ui.pause_menu and down.get(JOY_BUTTON_LEFT_SHOULDER, false) and down.get(JOY_BUTTON_RIGHT_SHOULDER, false):
				ask("Code eingeben", "", 12, g.mods.code) # Codes auch ohne Tastatur


func accept() -> void:
	if cur == null or not _usable(cur):
		return
	if cur is LineEdit:
		var e: LineEdit = cur
		ask(e.placeholder_text, e.text, e.max_length, func(t):
			e.text = t
			e.text_changed.emit(t))
	elif cur is BaseButton:
		var b: BaseButton = cur
		if b.toggle_mode:
			b.set_pressed_no_signal(not b.button_pressed)
		b.pressed.emit()


# ---------------------------------------------------------------------------
# Bildschirmtastatur
# ---------------------------------------------------------------------------
func _build_kb(parent: Control) -> void:
	kb = ColorRect.new()
	kb.color = Color(0, 0, 0, 0.72)
	kb.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(kb)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	kb.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui._sb(Color(0.09, 0.07, 0.055, 0.98), 10, 26))
	cc.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	kb.set_meta("title", ui._section(""))
	v.add_child(kb.get_meta("title"))
	kb_text = ui._label("", 28, Color(1, 0.95, 0.88))
	kb_text.custom_minimum_size = Vector2(760, 44)
	v.add_child(kb_text)
	kb_grid = VBoxContainer.new()
	kb_grid.add_theme_constant_override("separation", 6)
	v.add_child(kb_grid)
	kb.visible = false


func ask(title: String, text: String, max_len: int, done: Callable) -> void:
	kb_value = text
	kb_max = max_len if max_len > 0 else 99
	kb_done = done
	(kb.get_meta("title") as Label).text = title.to_upper()
	_kb_layout()
	kb.visible = true


func _kb_layout() -> void:
	for c in kb_grid.get_children():
		c.queue_free()
	for line in ["1234567890", "QWERTZUIOPÜ", "ASDFGHJKLÖÄ", "YXCVBNMß-._"]:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 6)
		for ch in line:
			var t: String = ch if kb_big else ch.to_lower()
			var b := ui._chip(t, kb_key.bind(t))
			b.custom_minimum_size = Vector2(62, 46)
			row.add_child(b)
		kb_grid.add_child(row)
	var last := HBoxContainer.new()
	last.alignment = BoxContainer.ALIGNMENT_CENTER
	last.add_theme_constant_override("separation", 6)
	for e in [["ABC / abc", "⇧"], ["Leerzeichen", " "], ["Löschen", "⌫"], ["Einfügen", "⎘"], ["Fertig", "OK"]]:
		var b := ui._chip(e[0], kb_key.bind(e[1]))
		b.custom_minimum_size = Vector2(134, 46)
		last.add_child(b)
	kb_grid.add_child(last)
	_kb_show()


func _kb_show() -> void:
	kb_text.text = kb_value + "|"


func kb_key(k: String) -> void:
	g.audio.play("ui")
	match k:
		"⇧":
			kb_big = not kb_big
			_kb_layout()
		"⌫":
			kb_value = kb_value.left(-1)
		"⎘":
			kb_value = (kb_value + DisplayServer.clipboard_get().strip_edges()).left(kb_max)
		"OK":
			kb_close(true)
			return
		_:
			kb_value = (kb_value + k).left(kb_max)
	_kb_show()


func kb_close(ok: bool) -> void:
	kb.visible = false
	if ok and kb_done.is_valid():
		kb_done.call(kb_value)


# ---------------------------------------------------------------------------
# Menü „Controller“
# ---------------------------------------------------------------------------
func _build_menu(parent: Control) -> void:
	menu = ui._menu(parent, "CONTROLLER", "", 1240)
	ui.darken(menu)
	var box: VBoxContainer = menu.get_meta("box")
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 46)
	box.add_child(cols)
	var a := VBoxContainer.new()
	a.custom_minimum_size.x = 330
	a.add_theme_constant_override("separation", 8)
	cols.add_child(a)
	a.add_child(ui._section("Einstellungen"))
	a.add_child(ui._label("Tempo beim Umsehen", 17))
	var sl := HSlider.new()
	sl.min_value = 0.3
	sl.max_value = 2.5
	sl.step = 0.1
	sl.value = sens
	ui._style_slider(sl)
	sl.value_changed.connect(func(v):
		sens = v
		save())
	a.add_child(sl)
	_opt(a, "Hoch/runter umkehren", func(): return ui._onoff(invert), func(): invert = not invert)
	_opt(a, "Vibration", func(): return ui._onoff(vibrate), func():
		vibrate = not vibrate
		rumble(0.6, 0.6, 0.3))
	_opt(a, "Belegung", func(): return "Zurücksetzen", func():
		for q in ["foot", "car"]:
			for k in table(q):
				map[q][k] = table(q)[k][1])
	var info := ui._label("", 15, Color(1, 0.9, 0.75, 0.75))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size.x = 330
	a.add_child(info)
	rows.append([info, func(): return "Fest belegt:\nLinker Stick: laufen, lenken\nRechter Stick: umsehen\n%s: Gas, schießen\n%s: Bremse, zielen\n%s: Pause\n\nWähle rechts eine Aktion und drück dann den Knopf, den du dafür willst. Zwei Aktionen tauschen dabei ihre Plätze." % [NAMES[style]["rt"], NAMES[style]["lt"], button_name(JOY_BUTTON_START)]])
	for q in ["foot", "car"]:
		var c := VBoxContainer.new()
		c.custom_minimum_size.x = 370
		c.add_theme_constant_override("separation", 3)
		cols.add_child(c)
		c.add_child(ui._section("Zu Fuß" if q == "foot" else "Im Fahrzeug"))
		for k in table(q):
			_opt(c, table(q)[k][0], func(): return "…" if wait_for == [q, k] else button_name(map[q][k]), func(): wait_for = [q, k])
	box.add_child(ui._menu_gap())
	box.add_child(ui._back_button(func(): ui.close_sub(menu)))
	menu.visible = false
	menu.visibility_changed.connect(func():
		wait_for = null
		refresh())


func _opt(p: VBoxContainer, title: String, text: Callable, change: Callable) -> void:
	var row := HBoxContainer.new()
	var l := ui._label(title, 17, Color(1, 0.95, 0.88))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var b := ui._chip("", func():
		change.call()
		g.audio.play("ui")
		save()
		refresh())
	b.add_theme_font_size_override("font_size", 16)
	b.custom_minimum_size.x = 130
	row.add_child(b)
	p.add_child(row)
	rows.append([b, text])


func refresh() -> void:
	for r in rows:
		r[0].text = r[1].call()


func _bind(b: int) -> void:
	if b != JOY_BUTTON_START:
		var m: Dictionary = map[wait_for[0]]
		for a in m:
			if m[a] == b:
				m[a] = m[wait_for[1]]
		m[wait_for[1]] = b
		save()
	wait_for = null
	g.audio.play("ui")
	refresh()
