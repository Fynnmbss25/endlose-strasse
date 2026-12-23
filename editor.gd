class_name Editor
extends Node
# Menü "Figur & Auto": eigene Figur gestalten, Startauto und Lack wählen, mit drehbarer Vorschau

var ui: GameUI
var g
var menu: Control
var look := Look.DEFAULT.duplicate() # eigenes Aussehen
var start_type := "coupe" # Auto für neue Fahrten
var seen := "" # gerade angesehenes Fahrzeug (auch solche, die kein Startauto sein können)
var paint := -1 # gewählter Lack (-1 = Original)
var tab := 0
var box_figure: VBoxContainer
var box_car: VBoxContainer
var tabs := []
var rows := [] # [Textfeld, Farbfeld, Text-Funktion, Farb-Funktion]
var car_info: Label
var preset := 0
var stage: Node3D # dreht sich in der Vorschau
var cam: Camera3D
var spin := 0.0
var tip: Label
var dragging := false


func _init(u: GameUI) -> void:
	ui = u
	g = u.g
	var cfg := ConfigFile.new()
	cfg.load(Synth.SETTINGS_PATH)
	look = Look.clean(cfg.get_value("figur", "aussehen", {}))
	start_type = str(cfg.get_value("figur", "auto", "coupe"))
	if not start_type in Car.start_types():
		start_type = "coupe"
	paint = clampi(int(cfg.get_value("figur", "lack", -1)), -1, Car.PAINTS.size() - 1)


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(Synth.SETTINGS_PATH)
	cfg.set_value("figur", "aussehen", look)
	cfg.set_value("figur", "auto", start_type)
	cfg.set_value("figur", "lack", paint)
	cfg.save(Synth.SETTINGS_PATH)


func build(theme_root: Control) -> void:
	menu = ui._menu(theme_root, "FIGUR & AUTO", "", 540)
	var box: VBoxContainer = menu.get_meta("box")
	box.add_theme_constant_override("separation", 10)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	for i in 2:
		var b := ui._chip(["Figur", "Auto"][i], _show_tab.bind(i))
		b.toggle_mode = true
		b.custom_minimum_size.x = 120
		tabs.append(b)
		top.add_child(b)
	var dice := ui._chip("Zufall", _random)
	dice.custom_minimum_size.x = 120
	top.add_child(dice)
	box.add_child(top)

	box_figure = VBoxContainer.new()
	box_figure.add_theme_constant_override("separation", 3)
	box.add_child(box_figure)
	_row(box_figure, "Vorlage", func(): return _preset_name(), Callable(), func(d):
		preset = posmod(preset + d, Look.PRESETS.size())
		look = Look.PRESETS[preset][1].duplicate())
	for p in Look.PARTS:
		var key: String = p[0]
		_row(box_figure, p[1], func(): return p[3][look[key]], (func(): return p[2][look[key]]) if p[2].size() > 0 else Callable(), func(d):
			look[key] = posmod(look[key] + d, p[3].size()))

	box_car = VBoxContainer.new()
	box_car.add_theme_constant_override("separation", 3)
	box.add_child(box_car)
	_row(box_car, "Fahrzeug", func(): return Car.TYPES[seen].name, Callable(), func(d):
		var k := _all_types()
		seen = k[posmod(k.find(seen) + d, k.size())]
		if seen in Car.start_types():
			start_type = seen)
	rows[-1][0].custom_minimum_size.x = 200
	_row(box_car, "Lack", func(): return "Original" if paint < 0 else Car.PAINT_NAMES[paint],
		func(): return Color(0, 0, 0, 0) if paint < 0 else Car.PAINTS[paint], func(d):
			paint = posmod(paint + 1 + d, Car.PAINTS.size() + 1) - 1
			g.paint_my_car(paint))
	car_info = ui._label("", 17, Color(1, 0.9, 0.75, 0.85))
	car_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	car_info.custom_minimum_size = Vector2(500, 0)
	box_car.add_child(car_info)
	box.add_child(ui._mbutton("Fertig", func(): ui.close_sub(menu), true))

	# Vorschau rechts, in einer eigenen kleinen Welt
	var vc := SubViewportContainer.new()
	vc.stretch = true
	vc.set_anchors_preset(Control.PRESET_FULL_RECT)
	vc.offset_left = 680
	vc.offset_right = -40
	vc.offset_top = 40
	vc.offset_bottom = -60
	menu.add_child(vc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	vc.add_child(vp)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#dfe6f2")
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.75, 0.6, 0)
	sun.light_color = Color("#fff0d8")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	vp.add_child(sun)
	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 1.0
	dm.bottom_radius = 1.05
	dm.height = 0.06
	disc.mesh = dm
	disc.position.y = -0.03
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#4a4038")
	mat.roughness = 0.9
	disc.material_override = mat
	stage = Node3D.new()
	stage.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	vp.add_child(stage)
	stage.add_child(disc)
	stage.set_meta("disc", disc)
	cam = Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	vp.add_child(cam)
	vc.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			dragging = ev.pressed
		elif ev is InputEventMouseMotion and dragging:
			spin += ev.relative.x * 0.012)
	tip = ui._label("Mit der Maus ziehen zum Drehen", 15, Color(1, 1, 1, 0.6))
	tip.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	tip.position = Vector2(300, -48)
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(tip)
	menu.visible = false
	menu.visibility_changed.connect(func():
		if not menu.visible and stage.has_meta("shown"):
			save()
			g.net.send_look())


# Alle Fahrzeuge: erst die Startautos, dann die, die man nur findet oder kauft (nach Preis)
func _all_types() -> Array:
	var k := Car.TYPES.keys()
	var ok := Car.start_types()
	k.sort_custom(func(a, b): return Car.TYPES[a].price + (0 if a in ok else 100000) < Car.TYPES[b].price + (0 if b in ok else 100000))
	return k


func open(from: Control) -> void:
	seen = start_type
	ui.open_sub(menu, from)
	_show_tab(tab)


func _preset_name() -> String:
	for i in Look.PRESETS.size():
		if Look.PRESETS[i][1] == look:
			preset = i
			return Look.PRESETS[i][0]
	return "Eigene Figur"


func _row(parent: VBoxContainer, title: String, text_fn: Callable, color_fn: Callable, change: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var l := ui._label(title, 18, Color(1, 0.95, 0.88))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var sw := Panel.new()
	sw.custom_minimum_size = Vector2(22, 22)
	sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(11)
	sb.set_border_width_all(1)
	sb.border_color = Color(1, 1, 1, 0.5)
	sw.add_theme_stylebox_override("panel", sb)
	var val := ui._label("", 18, Color.WHITE)
	val.custom_minimum_size.x = 140
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for d in [-1, 1]:
		var b := ui._chip("◀" if d < 0 else "▶", func():
			change.call(d)
			g.audio.play("ui")
			_changed())
		b.add_theme_font_size_override("font_size", 14)
		row.add_child(b)
		if d < 0:
			row.add_child(sw)
			row.add_child(val)
	sw.modulate.a = 1.0 if color_fn.is_valid() else 0.0
	parent.add_child(row)
	rows.append([val, sb, text_fn, color_fn])


func _random() -> void:
	g.audio.play("ui")
	if tab == 0:
		look = Look.random()
	else:
		start_type = Car.start_types().pick_random()
		seen = start_type
		paint = randi() % Car.PAINTS.size()
		g.paint_my_car(paint)
	_changed()


func _show_tab(i: int) -> void:
	tab = i
	for k in 2:
		tabs[k].set_pressed_no_signal(k == i)
	box_figure.visible = i == 0
	box_car.visible = i == 1
	spin = PI - 0.35 if i == 0 else 0.6
	_changed()


func _changed() -> void:
	for r in rows:
		r[0].text = r[2].call()
		if r[3].is_valid():
			r[1].bg_color = r[3].call()
	if seen == "":
		seen = start_type
	var s: Dictionary = Car.TYPES[seen]
	var locked := not seen in Car.start_types()
	var how := "Mit diesem Auto beginnt jede neue Fahrt. Unterwegs wechselst du Autos beim Händler oder steigst in gefundene ein. Der neue Lack gilt sofort auch für dein jetziges Auto."
	if locked:
		var odds: String = {"flugzeug": "Es ist sehr selten: Nur etwa jedes hundertste Fundfahrzeug ist eins. ", "lambo": "Er ist extrem selten. ", "bus": "Etwa jedes zehnte Fundfahrzeug ist einer. "}.get(seen, "")
		var cost: String = "$%d bis $%d" % [s.range[0], s.range[1]] if s.has("range") and s.range[0] != s.range[1] else ("$%d" % s.price if s.has("range") else "etwa $%d" % s.price)
		how = "KEIN STARTAUTO: Dieses Fahrzeug musst du unterwegs finden oder beim Händler kaufen (%s). %s\n\nDeine neue Fahrt beginnt weiter mit: %s." % [cost, odds, Car.TYPES[start_type].name]
	car_info.add_theme_color_override("font_color", Color("#ffc07a") if locked else Color(1, 0.9, 0.75, 0.85))
	car_info.text = "%s. Tank %d l, Kofferraum %d kg, bis %d km/h auf der Straße und %d km/h im Gelände.\n\n" % [s.desc, int(s.tank), int(s.trunk), roundi(s.v_road * 3.6), roundi(s.v_off * 3.6)] + how
	if stage.has_meta("shown"):
		stage.get_meta("shown").queue_free()
	var n: Node3D
	var disc: MeshInstance3D = stage.get_meta("disc")
	if tab == 0:
		g.player.set_look(look)
		n = Look.figure(look)
		stage.add_child(n)
		Look.anim_of(n).play("idle")
		disc.scale = Vector3(0.75, 1, 0.75)
		cam.position = Vector3(0, 1.25, 4.3)
		cam.fov = 34.0
		cam.look_at_from_position(cam.position, Vector3(0, 0.95, 0))
	else:
		n = Models.raw(s.model)
		Car.paint_model(n, seen, paint)
		stage.add_child(n)
		var big := maxf(1.0, float(s.len) / 5.2)
		disc.scale = Vector3(3.0 * big, 1, 3.0 * big)
		cam.fov = 34.0
		cam.look_at_from_position(Vector3(0, 2.8, 11.0) * big, Vector3(0, 0.75 * big, 0))
	stage.set_meta("shown", n)


func _process(delta: float) -> void:
	if menu == null or not menu.visible:
		return
	if not dragging:
		spin += delta * 0.25
	stage.rotation.y = spin
