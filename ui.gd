class_name GameUI
extends CanvasLayer
# Anzeige (Körperwerte, Tacho, Hinweise), Menüs und Fenster für Rucksack, Behälter, Laden und Zapfsäule

# Benzinpreis steigt mit der Gefahrenstufe (und im Hardcore-Modus)
var FUEL_PRICE: float:
	get:
		return snappedf(1.8 * g.price_mul(), 0.05) # Grundpreis pro Liter
var pick_hardcore := false # im Startmenü gewählter Modus für ein neues Spiel
var btn_mode: Button
var mode_info: Label
const SHOP := ["water", "soda", "sandwich", "canned", "choco", "jerky", "coffee", "medkit", "flashlight", "jerry", "repair", "tire"]
const SHOP_GUNS := ["bat", "glock", "pistole", "revolver", "uzi", "schrot", "gewehr", "ak47", "m4", "rpg", "ammo9", "shells", "ammo_rifle", "rocket"]
const SHOP_PARTS := ["part_motor", "part_tank", "part_eco", "part_offroad", "part_armor", "part_lights", "part_rack"]
const SHOP_TABS := ["Vorräte", "Waffen", "Autoteile", "Verkaufen"]
var shop_tab := 0
const VENDING := ["water", "soda", "choco", "coffee"]

var g # das Spiel (main.gd)
var hud: Control
var bars := {}
var clock_l: Label
var money_l: Label
var status_l: Label
var carbox: Control
var speed_l: Label
var gear_l: Label
var fuel_fill: Panel
var fuel_l: Label
var engine_l: Label
var tire_rects: Array[ColorRect] = []
var odo_l: Label
var hint_l: Label
var prompt_l: Label
var crosshair: Control
var vignette: ColorRect
var fade: ColorRect
var fade_l: Label
var start_menu: Control
var btn_continue: Button
var btn_new: Button
var pause_menu: Control
var dead_menu: Control
var audio_menu: Control
var audio_back: Control
var audio_sliders: Array[HSlider] = []
var audio_mute: Button
var fs_buttons: Array[Button] = []


# Während die Welt lädt, bleiben die Knöpfe klickbar; das Spiel startet dann automatisch
func set_loading(on: bool, waiting: bool) -> void:
	btn_new.disabled = false
	btn_continue.disabled = false
	var t := "Weiterfahren"
	if on:
		t = "Gleich geht es los …" if waiting else "Weiterfahren (Welt lädt …)"
	if btn_continue.text != t:
		btn_continue.text = t


func update_fullscreen_buttons() -> void:
	var on: bool = g.is_fullscreen()
	for b in fs_buttons:
		b.text = "Vollbild: an (F11)" if on else "Vollbild: aus (F11)"
var dead_reason: Label
var dead_stats: Label
var panel: PanelContainer
var panel_center: CenterContainer
var panel_body: VBoxContainer
var panel_head: VBoxContainer
var kind := "" # "" | inv | shop | pump
var other = null # {label, inv}
var vending := false
var pump_data := {}
var dealer_data := {}
var dealer_msg := ""
var upgrade_discount := 1.0
var hint_timer := 0.0


func _sb(color: Color, radius: int = 8, pad: int = 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.7
	s.content_margin_bottom = pad * 0.7
	return s


func _label(text: String, size: int = 18, color: Color = Color(1, 1, 1)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l


func _button(text: String, cb: Callable, size: int = 20) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_stylebox_override("normal", _sb(Color(0.85, 0.45, 0.18, 0.95), 6, 14))
	b.add_theme_stylebox_override("hover", _sb(Color(0.95, 0.55, 0.25, 1.0), 6, 14))
	b.add_theme_stylebox_override("pressed", _sb(Color(0.7, 0.35, 0.12, 1.0), 6, 14))
	b.add_theme_stylebox_override("disabled", _sb(Color(0.3, 0.3, 0.3, 0.8), 6, 14))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_disabled_color", Color(0.65, 0.65, 0.65))
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b


func _ready() -> void:
	layer = 5
	var theme_root := Control.new()
	theme_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	theme_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(theme_root)

	# Rote Ränder bei Gefahr
	vignette = ColorRect.new()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vs := Shader.new()
	vs.code = "shader_type canvas_item; uniform float amount = 0.0; void fragment() { float d = distance(UV, vec2(0.5)); COLOR = vec4(0.45, 0.0, 0.0, smoothstep(0.3, 0.75, d) * amount); }"
	var vm := ShaderMaterial.new()
	vm.shader = vs
	vignette.material = vm
	theme_root.add_child(vignette)

	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.visible = false
	theme_root.add_child(hud)

	_build_hud()

	# Schwarzblende (Schlafen, Sekundenschlaf)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 1)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.modulate.a = 0.0
	theme_root.add_child(fade)
	fade_l = _label("", 30)
	fade_l.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fade_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fade.add_child(fade_l)

	# Fenster
	panel = PanelContainer.new()
	var pst := StyleBoxFlat.new()
	pst.bg_color = Color(0.075, 0.056, 0.044, 0.96)
	pst.set_corner_radius_all(14)
	pst.set_border_width_all(1)
	pst.border_color = Color(1, 0.85, 0.65, 0.12)
	pst.border_width_top = 4
	pst.border_color = Color(ACCENT, 0.9)
	pst.shadow_color = Color(0, 0, 0, 0.45)
	pst.shadow_size = 24
	pst.content_margin_left = 26
	pst.content_margin_right = 26
	pst.content_margin_top = 18
	pst.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", pst)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_center = CenterContainer.new()
	panel_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_center.visible = false
	dim.visible = false
	theme_root.add_child(dim)
	theme_root.add_child(panel_center)
	panel_center.visibility_changed.connect(func(): dim.visible = panel_center.visible)
	panel_center.add_child(panel)
	var wbox := VBoxContainer.new()
	wbox.add_theme_constant_override("separation", 10)
	panel.add_child(wbox)
	panel_head = VBoxContainer.new()
	wbox.add_child(panel_head)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(900, 470)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	wbox.add_child(scroll)
	panel_body = VBoxContainer.new()
	panel_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_body.add_theme_constant_override("separation", 8)
	scroll.add_child(panel_body)
	# Fußzeile: wie man das Fenster schließt
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot_keys = [_keycap("Tab"), _label("oder", 14, Color(1, 1, 1, 0.5)), _keycap("Esc")]
	for k in foot_keys:
		foot.add_child(k)
	foot.add_child(_label("schließt das Fenster", 14, Color(1, 1, 1, 0.5)))
	wbox.add_child(foot)

	# Menüs
	start_menu = _menu(theme_root, "ENDLOSE\nSTRASSE", "Eine Fahrt durch die Wüste. Wie weit kommst du?")
	btn_continue = _mbutton("Weiterfahren", func(): g.start_game(false), true)
	btn_new = _mbutton("Neues Spiel", func(): g.start_game(true))
	var mv: VBoxContainer = start_menu.get_meta("box")
	mv.add_child(btn_continue)
	save_info = _label("", 16, Color(1, 0.9, 0.75, 0.75))
	save_info.visible = false
	mv.add_child(save_info)
	mv.add_child(btn_new)
	btn_mode = _mbutton("", _toggle_mode)
	mv.add_child(_mbutton("Mehrspieler", func(): open_mp(start_menu)))
	mv.add_child(_mbutton("Figur & Auto", func(): editor.open(start_menu)))
	mv.add_child(btn_mode)
	mode_info = _label("", 15, Color(1, 0.9, 0.75, 0.7))
	mode_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mode_info.custom_minimum_size = Vector2(380, 0)
	mv.add_child(mode_info)
	_update_mode_button()
	mv.add_child(_menu_gap())
	mv.add_child(_mbutton("Steuerung", func(): open_sub(controls_menu, start_menu)))
	mv.add_child(_mbutton("Audio", func(): open_audio(start_menu)))
	mv.add_child(_mbutton("Grafik", func(): open_gfx(start_menu)))
	fs_buttons.append(_mbutton("", func(): g.toggle_fullscreen()))
	mv.add_child(fs_buttons[-1])
	mv.add_child(_menu_gap())
	mv.add_child(_mbutton("Beenden", func(): g.get_tree().quit()))
	var credits := _label("Grafik: Poly Haven und Kenney (CC0) · Autos und Wracks: Mint (mint.gg), CC0 · Engine: Godot\nRadiomusik: Kevin MacLeod (incompetech.com), Licensed under Creative Commons: By Attribution 4.0 License", 12, Color(1, 1, 1, 0.45))
	credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	credits.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	credits.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	credits.grow_vertical = Control.GROW_DIRECTION_BEGIN
	credits.offset_right = -24
	credits.offset_bottom = -18
	start_menu.add_child(credits)

	pause_menu = _menu(theme_root, "PAUSE", " ")
	pause_info = pause_menu.get_meta("sub")
	var pv: VBoxContainer = pause_menu.get_meta("box")
	pv.add_child(_mbutton("Weiterfahren", func(): g.set_paused(false), true))
	btn_to_car = _mbutton("Zurück zum Auto", func(): g.return_to_car())
	pv.add_child(btn_to_car)
	pv.add_child(_mbutton("Auto auf die Straße stellen", func(): g.car_to_road()))
	pv.add_child(_mbutton("Mehrspieler", func(): open_mp(pause_menu)))
	pv.add_child(_mbutton("Figur & Auto", func(): editor.open(pause_menu)))
	btn_mods = _mbutton("Mod-Menü", func(): g.mods.open())
	pv.add_child(btn_mods)
	pv.add_child(_menu_gap())
	pv.add_child(_mbutton("Steuerung", func(): open_sub(controls_menu, pause_menu)))
	pv.add_child(_mbutton("Audio", func(): open_audio(pause_menu)))
	pv.add_child(_mbutton("Grafik", func(): open_gfx(pause_menu)))
	fs_buttons.append(_mbutton("", func(): g.toggle_fullscreen()))
	pv.add_child(fs_buttons[-1])
	update_fullscreen_buttons()
	pv.add_child(_menu_gap())
	pv.add_child(_mbutton("Speichern und beenden", func(): g.quit_game()))
	pause_menu.visible = false
	pause_menu.visibility_changed.connect(_update_pause_info)
	_build_audio_menu(theme_root)
	_build_gfx_menu(theme_root)
	_build_controls_menu(theme_root)
	_build_mp_menu(theme_root)
	editor = Editor.new(self)
	add_child(editor)
	editor.build(theme_root)
	g.player.set_look(editor.look)
	dead_menu = _menu(theme_root, "ENDE DER\nFAHRT", "", 460, Color("#ff9b7a"))
	var dv: VBoxContainer = dead_menu.get_meta("box")
	dead_reason = _label("", 26, Color("#ffd0c0"))
	dead_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dead_stats = _label("", 18, Color(1, 1, 1, 0.8))
	dead_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(dead_reason)
	dv.add_child(dead_stats)
	dv.add_child(_menu_gap())
	btn_dead = _mbutton("Neue Fahrt beginnen", func(): g.dead_button(), true)
	dv.add_child(btn_dead)
	btn_dead2 = _mbutton("Neue Fahrt beginnen", func(): g.restart_after_death())
	dv.add_child(btn_dead2)
	btn_dead3 = _mbutton("Spiel beenden", func(): g.quit_game())
	dv.add_child(btn_dead3)
	dead_menu.visible = false
	g.pad.build(theme_root)


# Zwischen Tastatur und Controller gewechselt: Tastennamen anpassen
func keys_changed() -> void:
	foot_keys[0].visible = not g.pad.active
	foot_keys[1].visible = not g.pad.active
	editor.tip.text = "Rechter Stick: drehen" if g.pad.active else "Mit der Maus ziehen zum Drehen"
	(foot_keys[2].get_child(0) as Label).text = g.pad.button_name(JOY_BUTTON_B) if g.pad.active else "Esc"
	if hint_raw != "" and hint_timer > 0.0:
		hint_l.text = g.pad.fill(hint_raw)


# ---------------------------------------------------------------------------
# Audio-Einstellungen
# ---------------------------------------------------------------------------
func _build_audio_menu(theme_root: Control) -> void:
	audio_menu = _menu(theme_root, "AUDIO", "", 600)
	var box: VBoxContainer = audio_menu.get_meta("box")
	var a: Synth = g.audio
	audio_sliders = [
		_audio_slider(box, "Gesamtlautstärke", a.vol_master),
		_audio_slider(box, "Radio", a.vol_radio),
		_audio_slider(box, "Geräusche (Fahren, Wind, Hupe, Aktionen)", a.vol_sfx),
	]
	box.add_child(_menu_gap())
	var mrow := HBoxContainer.new()
	var ml := _label("Ton komplett aus (Taste M)", 20, Color(1, 0.95, 0.88))
	ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mrow.add_child(ml)
	audio_mute = _chip("Aus", func(): pass)
	audio_mute.toggle_mode = true
	audio_mute.custom_minimum_size = Vector2(120, 0)
	audio_mute.button_pressed = a.muted
	audio_mute.text = "An" if a.muted else "Aus"
	audio_mute.toggled.connect(func(on: bool):
		audio_mute.text = "An" if on else "Aus"
		g.audio.set_muted(on))
	mrow.add_child(audio_mute)
	box.add_child(mrow)
	box.add_child(_menu_gap())
	box.add_child(_back_button(close_audio))
	audio_menu.visible = false


func _audio_slider(box: VBoxContainer, title: String, value: float) -> HSlider:
	var row := HBoxContainer.new()
	var l := _label(title, 20, Color(1, 0.95, 0.88))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var pct := _label("", 20, ACCENT_LIGHT)
	pct.add_theme_font_override("font", _font(700))
	pct.custom_minimum_size = Vector2(70, 0)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(pct)
	box.add_child(row)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 200.0 # über 100 % = lauter als normal
	s.step = 5.0
	s.value = value * 100.0
	_style_slider(s)
	pct.text = "%d %%" % roundi(s.value)
	s.value_changed.connect(func(v: float):
		pct.text = "%d %%" % roundi(v)
		_apply_audio_sliders()
		g.audio.play("ui"))
	box.add_child(s)
	return s


func _style_slider(s: HSlider) -> void:
	s.focus_mode = Control.FOCUS_NONE
	s.custom_minimum_size = Vector2(0, 28)
	var track := _sb(Color(1, 1, 1, 0.16), 4, 0)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	var fill := _sb(ACCENT, 4, 0)
	fill.content_margin_top = 4
	fill.content_margin_bottom = 4
	var knob := GradientTexture2D.new()
	knob.width = 22
	knob.height = 22
	knob.fill = GradientTexture2D.FILL_RADIAL
	knob.fill_from = Vector2(0.5, 0.5)
	knob.fill_to = Vector2(1.0, 0.5)
	var kg := Gradient.new()
	kg.set_color(0, Color("#fff1d6"))
	kg.add_point(0.8, Color("#fff1d6"))
	kg.add_point(0.86, Color(ACCENT, 1.0))
	kg.set_color(kg.get_point_count() - 1, Color(ACCENT, 0.0))
	knob.gradient = kg
	s.add_theme_icon_override("grabber", knob)
	s.add_theme_icon_override("grabber_highlight", knob)
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)


func _apply_audio_sliders() -> void:
	g.audio.set_volumes(audio_sliders[0].value / 100.0, audio_sliders[1].value / 100.0, audio_sliders[2].value / 100.0)


func open_audio(from: Control) -> void:
	audio_back = from
	from.visible = false
	audio_mute.set_pressed_no_signal(g.audio.muted)
	audio_mute.text = "An" if g.audio.muted else "Aus"
	audio_menu.visible = true


func close_audio() -> void:
	if not audio_menu.visible:
		return
	audio_menu.visible = false
	g.audio.save_settings()
	if audio_back and (audio_back != pause_menu or g.state == "pause"):
		audio_back.visible = true


# ---------------------------------------------------------------------------
# Grafik-Einstellungen
# ---------------------------------------------------------------------------
var gfx_menu: Control
var gfx_back: Control
var gfx_preset_btns: Array[Button] = []
var gfx_rows := [] # [Button, Callable text_fn]
var gfx_hint: Label


func _build_gfx_menu(theme_root: Control) -> void:
	gfx_menu = _menu(theme_root, "GRAFIK", "", 640)
	var box: VBoxContainer = gfx_menu.get_meta("box")
	box.add_child(_section("Qualitätsstufe"))
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 8)
	for p in Gfx.PRESETS.size():
		var b := _chip(Gfx.PRESETS[p], func():
			Gfx.set_preset(p)
			_gfx_changed())
		b.custom_minimum_size = Vector2(150, 0)
		b.toggle_mode = true
		prow.add_child(b)
		gfx_preset_btns.append(b)
	box.add_child(prow)
	gfx_hint = _label("", 16, Color(1, 0.9, 0.75, 0.7))
	box.add_child(gfx_hint)
	box.add_child(_menu_gap())
	box.add_child(_section("Einzelne Einstellungen"))
	var cyc := func(cur: int, n: int) -> int: return (cur + 1) % n
	_gfx_row(box, "Schatten", func(): return Gfx.SHADOW_NAMES[Gfx.shadows],
		func(): Gfx.shadows = cyc.call(Gfx.shadows, 4))
	_gfx_row(box, "Kantenglättung", func(): return Gfx.AA_NAMES[Gfx.aa],
		func(): Gfx.aa = cyc.call(Gfx.aa, Gfx.AA_NAMES.size()))
	_gfx_row(box, "Auflösung (niedriger = schneller)", func(): return Gfx.SCALE_NAMES[Gfx.scale_i],
		func(): Gfx.scale_i = cyc.call(Gfx.scale_i, 4))
	_gfx_row(box, "Umgebungsverdeckung (dunkle Ecken)", func(): return _onoff(Gfx.ssao),
		func(): Gfx.ssao = not Gfx.ssao)
	_gfx_row(box, "Indirektes Licht (aufwendig)", func(): return _onoff(Gfx.gi),
		func(): Gfx.gi = not Gfx.gi)
	_gfx_row(box, "Leuchten (Sonne, Lampen)", func(): return _onoff(Gfx.glow),
		func(): Gfx.glow = not Gfx.glow)
	_gfx_row(box, "Wolken", func(): return _onoff(Gfx.clouds),
		func(): Gfx.clouds = not Gfx.clouds)
	_gfx_row(box, "Hitzeflimmern", func(): return _onoff(Gfx.heat),
		func(): Gfx.heat = not Gfx.heat)
	_gfx_row(box, "Staub hinter dem Auto", func(): return _onoff(Gfx.dust),
		func(): Gfx.dust = not Gfx.dust)
	box.add_child(_menu_gap())
	box.add_child(_back_button(close_gfx))
	gfx_menu.visible = false


func _section(text: String) -> Label:
	var l := _label(text.to_upper(), 16, ROAD_YELLOW)
	l.add_theme_font_override("font", _font(700, 2))
	return l


func _back_button(cb: Callable) -> Button:
	var b := _mbutton("Zurück", cb)
	b.custom_minimum_size = Vector2(430, 0)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return b


# Kleiner Auswahlknopf in den Einstellungen (dunkel; gewählt bzw. beim Drüberfahren orange)
func _chip(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", _font(600))
	b.add_theme_font_size_override("font_size", 18)
	var mk := func(bg: Color, border: Color) -> StyleBoxFlat:
		var s := _sb(bg, 4, 12)
		s.content_margin_top = 6
		s.content_margin_bottom = 6
		s.set_border_width_all(1)
		s.border_color = border
		return s
	b.add_theme_stylebox_override("normal", mk.call(Color(0.1, 0.075, 0.06, 0.65), Color(1, 1, 1, 0.2)))
	b.add_theme_stylebox_override("hover", mk.call(Color(ACCENT, 0.55), ACCENT_LIGHT))
	b.add_theme_stylebox_override("pressed", mk.call(Color(ACCENT, 0.95), ACCENT_LIGHT))
	b.add_theme_stylebox_override("hover_pressed", mk.call(Color("#f39a4e"), Color("#fff1d6")))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", Color(1, 0.95, 0.88))
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b


func _onoff(v: bool) -> String:
	return "An" if v else "Aus"


func _gfx_row(box: VBoxContainer, title: String, text_fn: Callable, change: Callable) -> void:
	var row := HBoxContainer.new()
	var l := _label(title, 19, Color(1, 0.95, 0.88))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size = Vector2(380, 0)
	row.add_child(l)
	var b := _chip("", func():
		change.call()
		Gfx.preset = maxi(0, Gfx.matching_preset())
		_gfx_changed())
	b.custom_minimum_size = Vector2(200, 0)
	row.add_child(b)
	box.add_child(row)
	gfx_rows.append([b, text_fn])


func _gfx_changed() -> void:
	g.audio.play("ui")
	Gfx.apply(get_viewport(), g.sky)
	_gfx_refresh()


func _gfx_refresh() -> void:
	var m := Gfx.matching_preset()
	for p in gfx_preset_btns.size():
		gfx_preset_btns[p].set_pressed_no_signal(p == m)
	gfx_hint.text = "Eigene Einstellung" if m < 0 else ["Für schwache PCs und Laptops", "Ausgewogen", "Empfohlen", "Höchste Qualität, braucht eine starke Grafikkarte"][m]
	for r in gfx_rows:
		r[0].text = r[1].call()


func open_gfx(from: Control) -> void:
	gfx_back = from
	from.visible = false
	_gfx_refresh()
	gfx_menu.visible = true


func close_gfx() -> void:
	if not gfx_menu.visible:
		return
	gfx_menu.visible = false
	Gfx.save_settings()
	if gfx_back and (gfx_back != pause_menu or g.state == "pause"):
		gfx_back.visible = true


# ---------------------------------------------------------------------------
# Menü-Design: links eine Spalte über einem Verlauf, rechts bleibt die Szene sichtbar
# ---------------------------------------------------------------------------
const ACCENT := Color("#e8873a")
const ACCENT_LIGHT := Color("#ffc98a")
const ROAD_YELLOW := Color("#f2c14e")

var save_info: Label
var pause_info: Label
var btn_to_car: Button
var controls_menu: Control
var editor: Editor
var mp_menu: Control
var mp_sub: Label
var mp_code: Label
var mp_name: LineEdit
var mp_input: LineEdit
var mp_offline: VBoxContainer # Eröffnen und Beitreten
var mp_join: VBoxContainer
var mp_online: VBoxContainer # Code, Mitspieler, Beenden
var mp_lan: VBoxContainer
var mp_people: VBoxContainer
var mp_host: Button
var mp_host_new: Button
var mp_leave: Button
var mp_wait: VBoxContainer # Gast wartet auf die Verbindung
var mp_answer: Label
var mp_back: VBoxContainer # Gastgeber: Antwort-Code eingeben
var mp_back_in: LineEdit
var btn_dead: Button
var btn_dead2: Button
var btn_dead3: Button
var sub_back := {} # Untermenü -> Menü, zu dem „Zurück“ führt
static var _fonts := {}


# Schrift im Stil von Straßenschildern (Bahnschrift unter Windows, sonst Ersatz)
func _font(weight: int, spacing: int = 0) -> Font:
	var key := "%d|%d" % [weight, spacing]
	if not _fonts.has(key):
		var sf := SystemFont.new()
		sf.font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "Arial"])
		sf.font_weight = weight
		var fv := FontVariation.new()
		fv.base_font = sf
		fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		fv.spacing_glyph = spacing
		_fonts[key] = fv
	return _fonts[key]


func _menu_bg() -> Texture2D:
	var gr := Gradient.new()
	gr.set_color(0, Color(0.05, 0.035, 0.025, 0.93))
	gr.set_color(1, Color(0.05, 0.035, 0.025, 0.0))
	gr.add_point(0.32, Color(0.06, 0.04, 0.03, 0.82))
	gr.add_point(0.62, Color(0.06, 0.04, 0.03, 0.22))
	var t := GradientTexture2D.new()
	t.gradient = gr
	t.width = 512
	t.height = 4
	return t


func _menu(parent: Control, title: String, sub: String, width: float = 430, title_color: Color = ACCENT_LIGHT) -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(root)
	var bg := TextureRect.new()
	bg.texture = _menu_bg()
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	var side := VBoxContainer.new()
	side.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	side.offset_left = 96
	side.offset_right = 96 + width
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 6)
	root.add_child(side)
	var t := _label(title, 76 if title.contains("\n") else 64, title_color)
	t.add_theme_font_override("font", _font(700, 2))
	t.add_theme_constant_override("line_spacing", -18)
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	t.add_theme_constant_override("shadow_offset_x", 3)
	t.add_theme_constant_override("shadow_offset_y", 3)
	side.add_child(t)
	# Mittellinie der Straße als Zierlinie
	var dashes := HBoxContainer.new()
	dashes.add_theme_constant_override("separation", 12)
	for i in 7:
		var d := ColorRect.new()
		d.color = ROAD_YELLOW if i < 6 else Color(ROAD_YELLOW, 0.35)
		d.custom_minimum_size = Vector2(30 if i < 6 else 14, 5)
		dashes.add_child(d)
	side.add_child(dashes)
	var s := _label(sub, 19, Color(1, 1, 1, 0.82))
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.visible = sub != ""
	side.add_child(s)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 22)
	side.add_child(gap)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	side.add_child(box)
	root.set_meta("box", box)
	root.set_meta("sub", s)
	# beim Öffnen sanft einblenden und von links hereingleiten
	root.visibility_changed.connect(func():
		if root.visible:
			root.modulate.a = 0.0
			side.position.x = 66
			var tw := root.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(root, "modulate:a", 1.0, 0.25)
			tw.tween_property(side, "position:x", 96.0, 0.3))
	return root


# Breite Menüs: das ganze Bild abdunkeln, damit alle Spalten gut lesbar sind
func darken(menu: Control) -> void:
	var d := ColorRect.new()
	d.color = Color(0.05, 0.035, 0.025, 0.6)
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(d)
	menu.move_child(d, 0)


func _menu_gap() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 10)
	return c


func _mstyle(bg: Color, bar: Color, bar_w: int, pad_left: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_width_left = bar_w
	s.border_color = bar
	s.set_corner_radius_all(3)
	s.content_margin_left = pad_left
	s.content_margin_right = 16
	s.content_margin_top = 9
	s.content_margin_bottom = 9
	return s


# Großer Menüknopf: dunkel mit feiner Kante, beim Drüberfahren orange und etwas eingerückt
func _mbutton(text: String, cb: Callable, primary: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", _font(600, 1))
	b.add_theme_font_size_override("font_size", 25)
	style_mbutton(b, primary)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_entered.connect(func():
		if not b.disabled:
			g.audio.play("ui"))
	b.pressed.connect(cb)
	return b


func style_mbutton(b: Button, primary: bool) -> void:
	var normal := _mstyle(Color(ACCENT, 0.88), ACCENT_LIGHT, 4, 22) if primary else _mstyle(Color(0.1, 0.075, 0.06, 0.6), Color(1, 1, 1, 0.18), 3, 22)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", _mstyle(Color(ACCENT, 1.0) if not primary else Color("#f39a4e"), Color("#fff1d6"), 6, 32))
	b.add_theme_stylebox_override("pressed", _mstyle(Color("#b8611f"), Color("#fff1d6"), 6, 32))
	b.add_theme_stylebox_override("disabled", _mstyle(Color(0.2, 0.2, 0.2, 0.6), Color(1, 1, 1, 0.1), 3, 22))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", Color.WHITE if primary else Color(1, 0.95, 0.88))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)


func set_save_info(text: String) -> void:
	save_info.text = text
	save_info.visible = text != ""


func _toggle_mode() -> void:
	pick_hardcore = not pick_hardcore
	_update_mode_button()


func _update_mode_button() -> void:
	if pick_hardcore:
		btn_mode.text = "Modus für neues Spiel: HARDCORE"
		btn_mode.add_theme_color_override("font_color", Color("#ff9b7a"))
		btn_mode.add_theme_color_override("font_hover_color", Color("#ffb59a"))
		mode_info.text = "Weniger Startausrüstung, alles teurer, mehr Hunger, Durst und Spritverbrauch, härtere Unfälle, Wunden heilen nur im Schlaf. Die Gefahr steigt fast doppelt so schnell."
	else:
		btn_mode.text = "Modus für neues Spiel: Normal"
		btn_mode.remove_theme_color_override("font_color")
		btn_mode.remove_theme_color_override("font_hover_color")
		mode_info.text = "Je weiter du fährst, desto härter wird es."


func _update_pause_info() -> void:
	if not pause_menu.visible:
		return
	var h := int(g.hours)
	var mi := int((g.hours - h) * 60.0)
	pause_info.text = "Tag %d  ·  %02d:%02d Uhr  ·  %.1f km  ·  $%d\nGefahrenstufe %d von 10%s" % [g.day_count, h, mi, g.odometer / 1000.0, g.money, g.stage(), "  ·  HARDCORE" if g.hardcore else ""]
	# nur zu Fuß sinnvoll
	btn_to_car.visible = g.mode == "foot"
	btn_mods.visible = g.mods.free


# Untermenüs mit „Zurück“ (Steuerung); Audio und Grafik haben eigene Funktionen
func open_sub(m: Control, from: Control) -> void:
	sub_back[m] = from
	from.visible = false
	m.visible = true


func close_sub(m: Control) -> void:
	if not m.visible:
		return
	m.visible = false
	if m == mp_menu:
		g.net.stop_search()
	var back: Control = sub_back.get(m)
	if back and (back != pause_menu or g.state == "pause"):
		back.visible = true


# ---------------------------------------------------------------------------
# Mehrspieler
# ---------------------------------------------------------------------------
func _edit(placeholder: String, max_len: int) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = placeholder
	e.max_length = max_len
	e.add_theme_font_size_override("font_size", 22)
	e.add_theme_color_override("font_color", Color(1, 0.95, 0.88))
	e.add_theme_color_override("font_placeholder_color", Color(1, 1, 1, 0.35))
	e.add_theme_stylebox_override("normal", _mstyle(Color(0.05, 0.04, 0.03, 0.75), Color(1, 1, 1, 0.25), 3, 16))
	e.add_theme_stylebox_override("focus", _mstyle(Color(0, 0, 0, 0), ACCENT, 4, 16))
	return e


func _build_mp_menu(theme_root: Control) -> void:
	mp_menu = _menu(theme_root, "MEHRSPIELER", " ", 560)
	mp_sub = mp_menu.get_meta("sub")
	var box: VBoxContainer = mp_menu.get_meta("box")

	mp_offline = VBoxContainer.new()
	mp_offline.add_theme_constant_override("separation", 7)
	box.add_child(mp_offline)
	mp_offline.add_child(_section("Dein Name"))
	mp_name = _edit("Name", 16)
	mp_name.text = g.net.my_name
	mp_name.text_changed.connect(func(t): g.net.set_player_name(t))
	mp_offline.add_child(mp_name)
	mp_offline.add_child(_section("Selbst eröffnen"))
	mp_host = _mbutton("", _mp_host.bind(false), true)
	mp_offline.add_child(mp_host)
	mp_host_new = _mbutton("Neue Fahrt eröffnen", _mp_host.bind(true))
	mp_offline.add_child(mp_host_new)
	mp_join = VBoxContainer.new()
	mp_join.add_theme_constant_override("separation", 7)
	mp_offline.add_child(mp_join)
	mp_join.add_child(_section("Bei Freunden mitfahren"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	mp_input = _edit("Code vom Gastgeber", 40)
	mp_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mp_input.text_submitted.connect(func(t): g.net.join(t))
	row.add_child(mp_input)
	row.add_child(_mbutton("Beitreten", func(): g.net.join(mp_input.text)))
	mp_join.add_child(row)
	mp_lan = VBoxContainer.new()
	mp_lan.add_theme_constant_override("separation", 5)
	mp_join.add_child(mp_lan)

	mp_wait = VBoxContainer.new()
	mp_wait.add_theme_constant_override("separation", 7)
	box.add_child(mp_wait)
	mp_answer = _label("", 38, ROAD_YELLOW)
	mp_answer.add_theme_font_override("font", _font(700, 2))
	mp_wait.add_child(mp_answer)
	var acopy := _mbutton("Antwort-Code kopieren", func(): DisplayServer.clipboard_set(g.net.answer))
	mp_wait.add_child(acopy)
	mp_answer.visibility_changed.connect(func(): acopy.visible = mp_answer.visible)
	mp_wait.add_child(_mbutton("Abbrechen", func(): g.net.cancel_join()))

	mp_online = VBoxContainer.new()
	mp_online.add_theme_constant_override("separation", 7)
	box.add_child(mp_online)
	mp_code = _label("", 38, ROAD_YELLOW)
	mp_code.add_theme_font_override("font", _font(700, 2))
	mp_online.add_child(mp_code)
	var copy := _mbutton("Code kopieren", func():
		DisplayServer.clipboard_set(g.net.code)
		show_hint("Code kopiert", 2))
	mp_online.add_child(copy)
	mp_code.visibility_changed.connect(func(): copy.visible = mp_code.visible)
	mp_back = VBoxContainer.new()
	mp_back.add_theme_constant_override("separation", 7)
	mp_online.add_child(mp_back)
	mp_back.add_child(_section("Notlösung: Antwort-Code eines Freundes"))
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 8)
	mp_back_in = _edit("Sein Antwort-Code", 20)
	mp_back_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mp_back_in.text_submitted.connect(func(t): g.net.call_back(t))
	brow.add_child(mp_back_in)
	brow.add_child(_mbutton("Verbinden", func(): g.net.call_back(mp_back_in.text)))
	mp_back.add_child(brow)
	mp_online.add_child(_section("Mitspieler"))
	mp_people = VBoxContainer.new()
	mp_people.add_theme_constant_override("separation", 5)
	mp_online.add_child(mp_people)
	mp_leave = _mbutton("", _mp_leave)
	mp_online.add_child(mp_leave)

	box.add_child(_menu_gap())
	box.add_child(_mbutton("Zurück", func(): close_sub(mp_menu)))
	mp_menu.visible = false
	g.net.changed.connect(_mp_refresh)


func open_mp(from: Control) -> void:
	open_sub(mp_menu, from)
	if g.state == "start":
		g.net.start_search()
	_mp_refresh()


func _mp_refresh() -> void:
	if not mp_menu.visible:
		return
	var net: Net = g.net
	mp_sub.text = net.status if net.status != "" else "Bis zu 4 Spieler. Einer eröffnet die Fahrt und schickt den anderen seinen Code."
	mp_wait.visible = net.joining
	mp_answer.visible = net.relay_failed and net.answer != ""
	mp_answer.text = net.answer
	mp_offline.visible = not net.active and not mp_wait.visible
	mp_back.visible = net.is_host
	mp_online.visible = net.active
	var menu: bool = g.state == "start"
	mp_join.visible = menu
	mp_host.text = "Diese Fahrt für Freunde öffnen" if not menu else "Gespeicherte Fahrt eröffnen"
	mp_host.visible = not menu or g.has_save
	mp_host_new.visible = menu
	mp_host_new.text = "Neue Fahrt eröffnen (%s)" % ("HARDCORE" if pick_hardcore else "Normal")
	for b in [mp_host, mp_host_new]:
		b.disabled = net.joining
	for c in mp_lan.get_children():
		c.queue_free()
	for ip in net.found:
		var f: Dictionary = net.found[ip]
		var full: bool = f.players >= Net.MAX_PLAYERS
		var b := _mbutton("Im Heimnetz: %s (%d/%d)" % [f.name, f.players, Net.MAX_PLAYERS], func(): net.connect_to(ip, f.port, f.pin))
		b.disabled = net.joining or full
		mp_lan.add_child(b)
	mp_code.text = net.code
	mp_code.visible = net.is_host
	for c in mp_people.get_children():
		c.queue_free()
	for id in net.names:
		var txt: String = net.names[id] + (" (Gastgeber)" if id == 1 else "")
		if id == net.me():
			mp_people.add_child(_label("%s – du" % txt, 19, Color(1, 0.95, 0.88)))
		elif g.mode == "foot" and g.state == "pause":
			mp_people.add_child(_mbutton("Zu %s springen" % net.names[id], func():
				mp_menu.visible = false
				g.goto_friend(id)))
		else:
			mp_people.add_child(_label(txt, 19, Color(1, 0.95, 0.88)))
	mp_leave.text = "Mehrspieler beenden" if net.is_host else "Fahrt verlassen"


func _mp_host(fresh: bool) -> void:
	if g.state == "start":
		if g.autostart:
			return
		mp_menu.visible = false
		start_menu.visible = true
		g.start_game(fresh)
	if not g.net.host() and g.state == "pause":
		_mp_refresh()


func _mp_leave() -> void:
	if g.net.is_host:
		g.net.stop_host()
		_mp_refresh()
	else:
		g.net.leave_to_menu("Du hast die Fahrt verlassen.")


# Tastensymbol
func _keycap(text: String) -> Control:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.95, 0.92, 0.86, 0.95)
	s.set_corner_radius_all(5)
	s.border_width_bottom = 3
	s.border_color = Color(0.55, 0.5, 0.44)
	s.content_margin_left = 9
	s.content_margin_right = 9
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", s)
	var l := _label(text, 16, Color(0.15, 0.12, 0.1))
	l.add_theme_font_override("font", _font(700))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


func _build_controls_menu(theme_root: Control) -> void:
	controls_menu = _menu(theme_root, "STEUERUNG", "", 820)
	darken(controls_menu)
	var box: VBoxContainer = controls_menu.get_meta("box")
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 48)
	box.add_child(cols)
	var groups := [
		["Im Auto", [[["W", "S"], "Gas und Bremse"], [["A", "D"], "Lenken"], [["Leertaste"], "Handbremse"], [["H"], "Hupe"], [["L"], "Licht"], [["C"], "Außen- oder Ego-Sicht (Maus: umsehen)"], [["R"], "Zurück auf die Straße"], [["G"], "Aussteigen"]]],
		["Im Flugzeug", [[["W", "S"], "Gas, langsamer"], [["Leertaste"], "Abheben, steigen"], [["Shift"], "Sinken"], [["A", "D"], "Kurve fliegen"]]],
		["Radio", [[["N"], "Radio an/aus"], [["B"], "Nächster Sender"], [["V"], "Lautstärke"]]],
		["Zu Fuß", [[["W", "A", "S", "D"], "Laufen"], [["Maus"], "Umsehen"], [["Shift"], "Rennen"], [["Leertaste"], "Springen"], [["E"], "Benutzen"], [["G"], "Einsteigen"], [["F"], "Taschenlampe"], [["Q", "1–9"], "Waffe wechseln"], [["Maus links"], "Schießen, zuschlagen"], [["Maus rechts"], "Zielen"], [["R"], "Nachladen"]]],
		["Allgemein", [[["Tab"], "Inventar"], [["Z"], "Schlafen"], [["M"], "Ton aus"], [["F11"], "Vollbild"], [["Esc"], "Pause"]]],
	]
	var col: VBoxContainer
	for gi in groups.size():
		if gi % 2 == 0:
			col = VBoxContainer.new()
			col.add_theme_constant_override("separation", 6)
			col.custom_minimum_size = Vector2(380, 0)
			cols.add_child(col)
		var head := _label(groups[gi][0].to_upper(), 17, ROAD_YELLOW)
		head.add_theme_font_override("font", _font(700, 2))
		if gi % 2 == 1:
			col.add_child(_menu_gap())
		col.add_child(head)
		for e in groups[gi][1]:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 5)
			var keys := HBoxContainer.new()
			keys.add_theme_constant_override("separation", 4)
			keys.custom_minimum_size = Vector2(150, 0)
			for k in e[0]:
				keys.add_child(_keycap(k))
			row.add_child(keys)
			row.add_child(_label(e[1], 18, Color(1, 0.95, 0.88)))
			col.add_child(row)
	box.add_child(_menu_gap())
	var padb := _mbutton("Controller-Belegung", func(): open_sub(g.pad.menu, controls_menu))
	padb.custom_minimum_size = Vector2(430, 0)
	padb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(padb)
	var back := _mbutton("Zurück", func(): close_sub(controls_menu))
	back.custom_minimum_size = Vector2(430, 0)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(back)
	controls_menu.visible = false


# ---------------------------------------------------------------------------
# Anzeige
# ---------------------------------------------------------------------------
# ---------------------------------------------------------------------------
# HUD: Karte mit Uhr, Geld und Körperwerten oben links, Plaketten oben rechts,
# runder Tacho mit Fahrzeugdaten unten rechts
# ---------------------------------------------------------------------------
var gauge: Control
var gauge_kmh := 0.0
var gauge_max := 160.0
var gauge_gear := "N"
var hint_box: Control
var prompt_box: Control
var prompt_key: Label
var hint_raw := ""
var foot_keys: Array[Control] = [] # Fußzeile der Fenster: [Taste, „oder“, Taste]
var btn_mods: Button
var chips_box: HBoxContainer
var _chips_key := ""
var day_l: Label
var engine_fill: Panel
var tire_body: Control


func _card_style(accent: bool = true) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.06, 0.045, 0.035, 0.66)
	s.set_corner_radius_all(8)
	if accent:
		s.border_width_left = 3
		s.border_color = ACCENT
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 10
	s.content_margin_bottom = 12
	return s


# Abgerundeter Balken: [Hintergrund, Füllung]
func _pill(width: float, color: Color, height: float = 8.0) -> Array:
	var back := Panel.new()
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color(1, 1, 1, 0.13)
	bs.set_corner_radius_all(int(height / 2))
	back.add_theme_stylebox_override("panel", bs)
	back.custom_minimum_size = Vector2(width, height)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := Panel.new()
	var fs := StyleBoxFlat.new()
	fs.bg_color = color
	fs.set_corner_radius_all(int(height / 2))
	fill.add_theme_stylebox_override("panel", fs)
	fill.size = Vector2(width, height)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(fill)
	return [back, fill]


func _set_pill(fill: Panel, width: float, frac: float, color: Color) -> void:
	fill.size.x = maxf(fill.size.y, width * clampf(frac, 0.0, 1.0)) if frac > 0.005 else 0.0
	fill.visible = frac > 0.005
	(fill.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = color


func _small_caps(text: String, color: Color = Color(1, 1, 1, 0.6)) -> Label:
	var l := _label(text.to_upper(), 12, color)
	l.add_theme_font_override("font", _font(700, 1))
	return l


func _build_hud() -> void:
	# Karte oben links
	var stats := PanelContainer.new()
	stats.add_theme_stylebox_override("panel", _card_style())
	stats.position = Vector2(20, 18)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(stats)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	stats.add_child(sv)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	clock_l = _label("07:00", 30, Color.WHITE)
	clock_l.add_theme_font_override("font", _font(700))
	top.add_child(clock_l)
	day_l = _small_caps("Tag 1", ROAD_YELLOW)
	day_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(day_l)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	money_l = _label("$25", 26, Color("#a8e890"))
	money_l.add_theme_font_override("font", _font(700))
	top.add_child(money_l)
	sv.add_child(top)
	for e in [["health", "Gesundheit", Color("#e05a52")], ["food", "Essen", Color("#e7a83e")], ["water", "Wasser", Color("#4fb0ea")], ["energy", "Energie", Color("#93c94e")]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var l := _small_caps(e[1], Color(1, 1, 1, 0.72))
		l.custom_minimum_size = Vector2(84, 0)
		row.add_child(l)
		var p := _pill(150, e[2])
		row.add_child(p[0])
		var v := _label("100", 14, Color(1, 1, 1, 0.8))
		v.add_theme_font_override("font", _font(600))
		v.custom_minimum_size = Vector2(28, 0)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(v)
		sv.add_child(row)
		bars[e[0]] = [p[1], e[2], v]

	# Plaketten oben rechts (Licht, Radio, Gelände …)
	chips_box = HBoxContainer.new()
	chips_box.add_theme_constant_override("separation", 8)
	chips_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	chips_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	chips_box.offset_right = -20
	chips_box.offset_top = 20
	chips_box.alignment = BoxContainer.ALIGNMENT_END
	chips_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(chips_box)
	status_l = _label("", 1) # nicht mehr angezeigt, nur für alte Aufrufe

	_build_friends()
	_build_wrong_way()

	# Fahrzeug unten rechts: Daten links, runder Tacho rechts
	var cb := PanelContainer.new()
	var cbs := _card_style(false)
	cbs.set_corner_radius_all(14)
	cbs.content_margin_left = 18
	cbs.content_margin_right = 10
	cbs.content_margin_top = 8
	cbs.content_margin_bottom = 8
	cb.add_theme_stylebox_override("panel", cbs)
	cb.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cb.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	cb.grow_vertical = Control.GROW_DIRECTION_BEGIN
	cb.offset_right = -20
	cb.offset_bottom = -18
	cb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(cb)
	carbox = cb
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 14)
	cb.add_child(ch)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 5)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.custom_minimum_size = Vector2(176, 0)
	ch.add_child(info)
	odo_l = _label("Coupé", 18, ACCENT_LIGHT)
	odo_l.add_theme_font_override("font", _font(700))
	info.add_child(odo_l)
	engine_l = _label("0.0 km", 14, Color(1, 1, 1, 0.65))
	info.add_child(engine_l)
	var fhead := HBoxContainer.new()
	fhead.add_child(_small_caps("Tank"))
	var fs := Control.new()
	fs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fhead.add_child(fs)
	fuel_l = _label("10.0 L", 14, Color(1, 1, 1, 0.85))
	fuel_l.add_theme_font_override("font", _font(600))
	fhead.add_child(fuel_l)
	info.add_child(fhead)
	var fp := _pill(176, Color("#e7a83e"))
	fuel_fill = fp[1]
	info.add_child(fp[0])
	var ehead := HBoxContainer.new()
	ehead.add_child(_small_caps("Motor"))
	var es := Control.new()
	es.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ehead.add_child(es)
	gear_l = _label("100 %", 14, Color(1, 1, 1, 0.85))
	gear_l.add_theme_font_override("font", _font(600))
	ehead.add_child(gear_l)
	info.add_child(ehead)
	var ep := _pill(176, Color("#93c94e"))
	engine_fill = ep[1]
	info.add_child(ep[0])
	# Reifen: Auto von oben mit vier Rädern
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 10)
	var tl := _small_caps("Reifen")
	tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	trow.add_child(tl)
	tire_body = Control.new()
	tire_body.custom_minimum_size = Vector2(30, 40)
	var body := Panel.new()
	var bst := StyleBoxFlat.new()
	bst.bg_color = Color(1, 1, 1, 0.22)
	bst.set_corner_radius_all(5)
	body.add_theme_stylebox_override("panel", bst)
	body.position = Vector2(6, 2)
	body.size = Vector2(18, 36)
	tire_body.add_child(body)
	for i in 4:
		var t := ColorRect.new()
		t.size = Vector2(5, 10)
		t.position = Vector2(0 if i % 2 == 0 else 25, 5 if i < 2 else 25)
		t.color = Color("#6fbf5a")
		tire_body.add_child(t)
		tire_rects.append(t)
	trow.add_child(tire_body)
	info.add_child(trow)
	gauge = Control.new()
	gauge.custom_minimum_size = Vector2(196, 196)
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gauge.draw.connect(_draw_gauge)
	ch.add_child(gauge)
	speed_l = _label("", 1) # Zahl wird im Tacho gezeichnet

	# Hinweise unten mittig als Pille
	var hc := CenterContainer.new()
	hc.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hc.anchor_left = 0.0
	hc.anchor_right = 1.0
	hc.offset_top = -170
	hc.offset_bottom = -120
	hc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(hc)
	var hp := PanelContainer.new()
	var hs := _card_style(false)
	hs.set_corner_radius_all(22)
	hs.content_margin_left = 22
	hs.content_margin_right = 22
	hs.content_margin_top = 7
	hs.content_margin_bottom = 8
	hp.add_theme_stylebox_override("panel", hs)
	hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hc.add_child(hp)
	hint_box = hp
	hint_l = _label("", 20, Color(1, 0.96, 0.9))
	hint_l.autowrap_mode = TextServer.AUTOWRAP_OFF
	hint_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp.add_child(hint_l)
	hp.visible = false

	# Anvisieren: Taste E + Text unter dem Fadenkreuz
	var pc := CenterContainer.new()
	pc.set_anchors_preset(Control.PRESET_CENTER)
	pc.anchor_left = 0.0
	pc.anchor_right = 1.0
	pc.offset_top = 34
	pc.offset_bottom = 80
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(pc)
	var pp := PanelContainer.new()
	var ps := _card_style(false)
	ps.set_corner_radius_all(20)
	ps.content_margin_left = 8
	ps.content_margin_right = 18
	ps.content_margin_top = 5
	ps.content_margin_bottom = 5
	pp.add_theme_stylebox_override("panel", ps)
	pp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(pp)
	prompt_box = pp
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 10)
	pp.add_child(prow)
	var kc := _keycap("E")
	kc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prow.add_child(kc)
	prompt_key = kc.get_child(0)
	prompt_l = _label("", 19, Color("#ffe6a0"))
	prow.add_child(prompt_l)
	pp.visible = false

	# Fadenkreuz: kleiner Punkt mit dunklem Rand
	crosshair = Panel.new()
	var cs := StyleBoxFlat.new()
	cs.bg_color = Color(1, 1, 1, 0.9)
	cs.set_corner_radius_all(4)
	cs.set_border_width_all(1)
	cs.border_color = Color(0, 0, 0, 0.5)
	crosshair.add_theme_stylebox_override("panel", cs)
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.offset_left = -4
	crosshair.offset_top = -4
	crosshair.offset_right = 4
	crosshair.offset_bottom = 4
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(crosshair)
	_build_gun_hud()


# Runder Tacho: 270°-Skala, Zahl in der Mitte, Gang unten
func _draw_gauge() -> void:
	var c := gauge.size / 2.0
	var r := 90.0
	var a0 := deg_to_rad(135.0)
	var sweep := deg_to_rad(270.0)
	gauge.draw_circle(c, r + 4, Color(0.03, 0.02, 0.015, 0.55))
	gauge.draw_arc(c, r - 8, a0, a0 + sweep, 72, Color(1, 1, 1, 0.12), 8, true)
	var frac := clampf(gauge_kmh / gauge_max, 0.0, 1.0)
	if frac > 0.003:
		var col := ACCENT.lerp(Color("#ff5a3c"), smoothstep(0.75, 1.0, frac))
		gauge.draw_arc(c, r - 8, a0, a0 + sweep * frac, 72, col, 8, true)
	var small := _font(600)
	var step := 20.0
	var n := int(gauge_max / step)
	for i in n + 1:
		var a := a0 + sweep * float(i) / n
		var dir := Vector2(cos(a), sin(a))
		var major := i % 2 == 0
		gauge.draw_line(c + dir * (r - 20), c + dir * (r - (27 if major else 23)), Color(1, 1, 1, 0.55 if major else 0.3), 2.0 if major else 1.0, true)
		if major:
			var tp := c + dir * (r - 39)
			gauge.draw_string(small, tp + Vector2(-20, 5), str(int(i * step)), HORIZONTAL_ALIGNMENT_CENTER, 40, 12, Color(1, 1, 1, 0.5))
	var big := _font(700)
	gauge.draw_string(big, c + Vector2(-70, 14), str(roundi(gauge_kmh)), HORIZONTAL_ALIGNMENT_CENTER, 140, 50, Color.WHITE)
	gauge.draw_string(small, c + Vector2(-40, 34), "km/h", HORIZONTAL_ALIGNMENT_CENTER, 80, 14, Color(1, 1, 1, 0.55))
	# Gang in einem kleinen Feld unten in der Lücke der Skala
	var gb := Rect2(c + Vector2(-26, r - 34), Vector2(52, 26))
	gauge.draw_style_box(_gear_box(), gb)
	gauge.draw_string(big, gb.position + Vector2(0, 20), gauge_gear, HORIZONTAL_ALIGNMENT_CENTER, gb.size.x, 18, ROAD_YELLOW if gauge_gear != "AUS" else Color(1, 1, 1, 0.5))


var _gear_sb: StyleBoxFlat


func _gear_box() -> StyleBoxFlat:
	if _gear_sb == null:
		_gear_sb = StyleBoxFlat.new()
		_gear_sb.bg_color = Color(1, 1, 1, 0.08)
		_gear_sb.set_corner_radius_all(6)
		_gear_sb.set_border_width_all(1)
		_gear_sb.border_color = Color(ROAD_YELLOW, 0.5)
	return _gear_sb


# Waffe und Munition unten rechts, roter Rand bei Verletzung, Zielfernrohr
var gun_box: PanelContainer
var gun_name: Label
var gun_mag: Label
var gun_res: Label
var hurt_rect: ColorRect


func _build_gun_hud() -> void:
	gun_box = PanelContainer.new()
	gun_box.add_theme_stylebox_override("panel", _card_style())
	gun_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	gun_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	gun_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	gun_box.offset_right = -20
	gun_box.offset_bottom = -18
	gun_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	gun_box.add_child(v)
	gun_name = _small_caps("", ROAD_YELLOW)
	gun_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(gun_name)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_END
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	gun_mag = _label("", 38, Color.WHITE)
	gun_mag.add_theme_font_override("font", _font(700))
	h.add_child(gun_mag)
	gun_res = _label("", 20, Color(1, 1, 1, 0.6))
	gun_res.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(gun_res)
	gun_box.visible = false
	hud.add_child(gun_box)
	hurt_rect = ColorRect.new()
	hurt_rect.color = Color(0.75, 0.05, 0.03, 1.0)
	hurt_rect.modulate.a = 0.0
	hurt_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	hurt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(hurt_rect)
	hud.move_child(hurt_rect, 0)
	var sc := Control.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sc.visible = false
	sc.draw.connect(func():
		var c := sc.size / 2.0
		var r := sc.size.y * 0.46
		sc.draw_arc(c, r + sc.size.x, 0, TAU, 96, Color.BLACK, sc.size.x * 2.0)
		sc.draw_arc(c, r, 0, TAU, 96, Color(0, 0, 0, 0.9), 5.0, true)
		for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			sc.draw_line(c + d * 9.0, c + d * r, Color(0, 0, 0, 0.85), 1.5)
			sc.draw_line(c + d * r * 0.45, c + d * r, Color(0, 0, 0, 0.9), 4.0)
		sc.draw_circle(c, 1.8, Color(0.9, 0.1, 0.05)))
	sc.resized.connect(sc.queue_redraw)
	hud.add_child(sc)
	hud.move_child(sc, 0)
	g.guns.scope = sc


func flash_hurt(dmg: float) -> void:
	hurt_rect.modulate.a = clampf(0.10 + dmg * 0.008, 0.0, 0.32)


func _update_gun_hud(delta: float) -> void:
	hurt_rect.modulate.a = move_toward(hurt_rect.modulate.a, 0.0, delta * 0.8)
	var it = g.guns.cur
	gun_box.visible = it != null and g.mode == "foot"
	crosshair.modulate = Color(1, 1, 1).lerp(Color(1.0, 0.25, 0.15), g.guns.hitmark)
	crosshair.scale = Vector2.ONE * (1.0 + g.guns.hitmark * 1.2)
	crosshair.pivot_offset = crosshair.size / 2.0
	if it == null:
		return
	crosshair.visible = kind == "" and g.mode == "foot" and not g.guns.scope.visible
	gun_name.text = str(Items.ITEMS[it.type].name).to_upper()
	var d: Dictionary = Guns.DATA[it.type]
	gun_mag.visible = d.has("mag")
	gun_res.visible = d.has("mag")
	if d.has("mag"):
		var n := int(it.get("mag", 0))
		gun_mag.text = str(n)
		gun_mag.add_theme_color_override("font_color", Color("#ff8a7a") if n * 4 <= d.mag else Color.WHITE)
		gun_res.text = "lädt …" if g.guns.reloading > 0.0 else "/ %d" % g.guns.reserve(d.ammo)


func _chip_label(text: String, accent: bool) -> Control:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.06, 0.045, 0.035, 0.66)
	s.set_corner_radius_all(14)
	s.set_border_width_all(1)
	s.border_color = Color(ACCENT, 0.9) if accent else Color(1, 1, 1, 0.16)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 4
	s.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := _label(text, 15, Color(1, 0.96, 0.9))
	l.add_theme_font_override("font", _font(600))
	p.add_child(l)
	return p


func show_hint(text: String, seconds: float = 3.0) -> void:
	hint_raw = text
	text = g.pad.fill(text)
	hint_l.text = text
	hint_timer = seconds
	hint_box.visible = text != ""
	if text != "":
		hint_box.modulate.a = 0.0
		create_tween().tween_property(hint_box, "modulate:a", 1.0, 0.2)


func update_hud(delta: float) -> void:
	if hint_timer > 0.0:
		hint_timer -= delta
		if hint_timer <= 0.0:
			hint_l.text = ""
			hint_box.visible = false
	var car: Car = g.car
	var on_foot: bool = g.mode == "foot"
	# In der Ego-Perspektive zeigen Tacho und Tankuhr am Armaturenbrett alles an;
	# die Anzeige kommt nur, wenn ein Reifen fast hinüber ist
	carbox.visible = not on_foot and (g.camera_mode != "cockpit" or car.tires.min() < 35.0)
	crosshair.visible = on_foot and g.foot_cam == "first" and kind == ""
	_update_gun_hud(delta)
	_update_friends()
	# Tacho (Skala passend zur Höchstgeschwindigkeit des Fahrzeugs)
	var kmh := absf(car.speed) * 3.6
	gauge_kmh = lerpf(gauge_kmh, kmh, minf(1.0, delta * 12.0))
	gauge_max = ceilf((float(car.spec.get("v_road", 38.0)) + 3.0 * car.lvl("motor")) * 3.6 / 40.0) * 40.0
	gauge_gear = g.gear_text() if car.running else "AUS"
	gauge.queue_redraw()
	# Tank und Motor
	_set_pill(fuel_fill, 176, car.fuel / car.tank, Color("#e05a52") if car.fuel < 4.0 else Color("#e7a83e"))
	fuel_l.text = "%.1f / %d L" % [car.fuel, roundi(car.tank)]
	_set_pill(engine_fill, 176, car.engine / 100.0, Color("#e05a52") if car.engine < 40 else (Color("#e7a83e") if car.engine < 70 else Color("#93c94e")))
	gear_l.text = "%d %%" % roundi(car.engine)
	for i in 4:
		var t: float = car.tires[i]
		tire_rects[i].color = Color("#e0402e") if t <= 0 else (Color("#e7a83e") if t < 35 else Color("#7fcf5a"))
	odo_l.text = car.display_name()
	engine_l.text = "%.1f km gefahren  ·  Gefahr %d/10%s" % [g.odometer / 1000.0, g.stage(), "  ·  HARDCORE" if g.hardcore else ""]
	# Uhr, Tag, Geld, Körperwerte
	clock_l.text = g.format_clock(g.hours)
	day_l.text = "TAG %d" % g.day_count
	money_l.text = "$%d" % g.money
	var sv: Survival = g.survival
	var blink := fmod(Time.get_ticks_msec() / 400.0, 2.0) < 1.0
	for key in bars:
		var v: float = sv.get(key)
		_set_pill(bars[key][0], 150, v / 100.0, Color("#ff3030") if v < 20 and blink else bars[key][1])
		bars[key][2].text = str(roundi(clampf(v, 0, 100)))
		bars[key][2].add_theme_color_override("font_color", Color("#ff8a7a") if v < 20 else Color(1, 1, 1, 0.8))
	# Plaketten oben rechts
	var flags := []
	if g.audio.radio_on and not on_foot:
		var st: Dictionary = Synth.STATIONS[g.audio.station]
		var song: String = g.audio.song_title
		flags.append(["♪  %s MHz%s" % [st.freq, ("  ·  " + song) if song != "" else ""], true])
	if car.lights and not on_foot:
		flags.append(["Licht an", false])
	if g.flash_on:
		flags.append(["Taschenlampe", false])
	if not on_foot and car.fly and car.height > 2.0:
		flags.append(["Höhe %d m" % (roundi(car.height / 5.0) * 5), true])
	elif not on_foot and not car.on_road:
		flags.append(["Gelände", false])
	if g.audio.muted:
		flags.append(["Ton aus", false])
	if car.overheat > 0.0:
		flags.append(["⚠ Motor überhitzt  ·  %d s" % ceili(car.overheat), true])
	if car.leak:
		flags.append(["⚠ Spritleck", true])
	var key2 := str(flags)
	if key2 != _chips_key:
		_chips_key = key2
		for c in chips_box.get_children():
			c.queue_free()
		for f in flags:
			chips_box.add_child(_chip_label(f[0], f[1]))
	var danger := maxf(0.0, maxf((35.0 - sv.health) / 35.0, (12.0 - sv.energy) / 24.0))
	(vignette.material as ShaderMaterial).set_shader_parameter("amount", minf(0.85, danger))


# ---------------------------------------------------------------------------
# Mitspieler: Name, Richtung, Entfernung und ob sie vor oder hinter einem sind
# ---------------------------------------------------------------------------
var friends_box: VBoxContainer
var friend_rows := {} # Kennung -> {box, name, info, dist, arrow}


func _build_friends() -> void:
	friends_box = VBoxContainer.new()
	friends_box.position = Vector2(20, 176)
	friends_box.add_theme_constant_override("separation", 6)
	friends_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(friends_box)


func _friend_row(col: Color) -> Dictionary:
	var p := PanelContainer.new()
	var st := _card_style(false)
	st.border_width_left = 4
	st.border_color = col
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 5
	st.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", st)
	p.custom_minimum_size = Vector2(300, 0)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	var a := Control.new()
	a.custom_minimum_size = Vector2(30, 34)
	a.set_meta("ang", 0.0)
	a.draw.connect(func():
		var c := a.size / 2.0
		a.draw_circle(c, 15.0, Color(1, 1, 1, 0.08))
		var pts := PackedVector2Array()
		for q in [Vector2(0, -11), Vector2(8, 8), Vector2(0, 4), Vector2(-8, 8)]:
			pts.append(c + q.rotated(a.get_meta("ang")))
		a.draw_colored_polygon(pts, col))
	h.add_child(a)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var n := _label("", 16, Color(1, 0.96, 0.9))
	n.add_theme_font_override("font", _font(700))
	n.clip_text = true
	n.custom_minimum_size = Vector2(130, 0)
	v.add_child(n)
	var i := _label("", 13, Color(1, 1, 1, 0.6))
	v.add_child(i)
	var d := _label("", 21, col)
	d.add_theme_font_override("font", _font(700))
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(d)
	friends_box.add_child(p)
	return {"box": p, "name": n, "info": i, "dist": d, "arrow": a}


func _update_friends() -> void:
	for id in friend_rows.keys():
		if not g.net.active or not g.net.remotes.has(id):
			friend_rows[id].box.queue_free()
			friend_rows.erase(id)
	if not g.net.active:
		return
	var me: Vector3 = g.player.global_position if g.mode == "foot" else g.car.global_position
	for id in g.net.remotes:
		var r: RemotePlayer = g.net.remotes[id]
		if not friend_rows.has(id):
			friend_rows[id] = _friend_row(r.color)
		var e: Dictionary = friend_rows[id]
		e.box.visible = r.have_data
		if not r.have_data:
			continue
		var to := r.global_position - me
		var d := to.length()
		var same: bool = g.mode == "car" and r.vid != "" and r.vid == g.car.vid
		e.name.text = r.pname
		e.dist.text = "" if same else RemotePlayer.dist_text(d)
		var what := "bei dir im Fahrzeug"
		if not same:
			var veh: Car = g.vehicles.get(r.vid) if r.vid != "" else null
			what = "bewusstlos" if r.dead else ("zu Fuß" if r.vid == "" else (veh.display_name() if veh else "im Fahrzeug"))
			if absf(to.z) > 40.0: # die Straße führt nach -z
				what += " · vor dir" if to.z < 0.0 else " · hinter dir"
			elif d < 40.0:
				what += " · ganz nah"
		e.info.text = what
		# Pfeil: Richtung aus Sicht der Kamera
		var cb: Basis = g.cam.global_basis
		e.arrow.visible = not same
		e.arrow.set_meta("ang", atan2(to.dot(cb.x), to.dot(-Vector3(cb.z.x, 0, cb.z.z).normalized())))
		e.arrow.queue_redraw()


# ---------------------------------------------------------------------------
# Warnung oben in der Mitte: falsche Richtung
# ---------------------------------------------------------------------------
var wrong_box: Control


func _build_wrong_way() -> void:
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_TOP_WIDE)
	c.offset_top = 84
	c.offset_bottom = 150
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(c)
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.72, 0.13, 0.09, 0.9)
	s.set_corner_radius_all(12)
	s.set_border_width_all(2)
	s.border_color = Color(1, 0.9, 0.8, 0.85)
	s.content_margin_left = 20
	s.content_margin_right = 24
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	p.add_child(h)
	var a := Control.new() # Pfeil zum Umkehren
	a.custom_minimum_size = Vector2(40, 44)
	a.draw.connect(func():
		var w := Color(1, 0.96, 0.9)
		a.draw_arc(Vector2(20, 18), 11.0, PI, TAU, 20, w, 5.0, true)
		a.draw_line(Vector2(31, 17), Vector2(31, 38), w, 5.0, true)
		a.draw_line(Vector2(9, 17), Vector2(9, 28), w, 5.0, true)
		a.draw_colored_polygon(PackedVector2Array([Vector2(0, 26), Vector2(18, 26), Vector2(9, 39)]), w))
	h.add_child(a)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	h.add_child(v)
	var t := _label("FALSCHE RICHTUNG", 24, Color.WHITE)
	t.add_theme_font_override("font", _font(700, 1))
	v.add_child(t)
	v.add_child(_label("Hier geht es zurück zum Anfang", 15, Color(1, 1, 1, 0.8)))
	wrong_box = p
	p.visible = false


func set_prompt(text: String, act: String = "use") -> void:
	prompt_key.text = g.pad.key(act)
	prompt_l.text = text
	prompt_box.visible = text != ""


# ---------------------------------------------------------------------------
# Fenster
# ---------------------------------------------------------------------------
var is_open: bool:
	get:
		return kind != ""


func open_inventory(o = null) -> void:
	other = o
	_show("inv")


func open_shop(v: bool) -> void:
	vending = v
	shop_tab = 0
	_show("shop")


func open_upgrades(discount: float) -> void:
	upgrade_discount = discount
	_show("upgrades")


func open_dealer(d: Dictionary) -> void:
	dealer_data = d
	dealer_msg = ""
	_show("dealer")


func open_fuel() -> void:
	_show("fuel")


func open_pump(p: Dictionary) -> void:
	pump_data = p
	_show("pump")


func _show(k: String) -> void:
	kind = k
	panel_center.visible = true
	render()
	g.on_panel_opened()


func close() -> void:
	if kind == "":
		return
	kind = ""
	other = null
	panel_center.visible = false
	g.on_panel_closed()


# ---------------------------------------------------------------------------
# Fenster-Bausteine
# ---------------------------------------------------------------------------
var _icons := {}


# Kleines 3D-Bild eines Gegenstands (einmal gerendert, dann wiederverwendet)
func _item_icon(type: String) -> Texture2D:
	if _icons.has(type):
		return _icons[type]
	var vp := SubViewport.new()
	vp.size = Vector2i(128, 128)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var m: Node3D
	if type.begins_with("car:"):
		# Fahrzeugbild: Modell der Fahrzeugart, unten auf y = 0 und mittig
		var spec: Dictionary = Car.TYPES[type.substr(4)]
		var raw := Models.raw(spec.model)
		var ab := Models.aabb(spec.model)
		raw.position = Vector3(-ab.get_center().x, -ab.position.y, -ab.get_center().z)
		Car.paint_model(raw, type.substr(4), -1)
		m = Node3D.new()
		m.add_child(raw)
		m.rotation.y = -0.5
		m.set_meta("size", ab.size * Vector3(1.0, 1.0, 0.8))
		vp.size = Vector2i(256, 160)
	else:
		m = Items.build_model(type, 3)
		if Guns.is_gun(type): # im Bild aufrecht von der Seite
			m = Models.fitted(Guns.DATA[type].model, {"size": 0.5, "rotY": PI / 2})
			m.rotation.y = 0.55
			vp.size = Vector2i(192, 192)
	vp.add_child(m)
	var sz: Vector3 = m.get_meta("size", Vector3(0.34, 0.22, 0.3))
	var center := Vector3(0, sz.y * 0.5, 0)
	var rad := maxf(0.05, sz.length() * 0.5)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.current = true
	vp.add_child(cam)
	var dir := Vector3(0.85, 0.7, 1.15).normalized()
	cam.look_at_from_position(center + dir * (rad / sin(deg_to_rad(15.0)) * 1.02), center)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.85, 0.7, 0.0)
	sun.light_energy = 1.3
	vp.add_child(sun)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.93, 0.85)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	vp.add_child(we)
	_icons[type] = vp.get_texture()
	return _icons[type]


# Bild auf einer farbigen Kachel
func _icon_tile(type: String, px: float) -> Control:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	var c := Color(Items.ICON_COLOR.get(type, "#888888"))
	s.bg_color = Color(c.r, c.g, c.b, 0.22) if not Guns.is_gun(type) and not Items.ITEMS.get(type, {}).has("part") else Color("#8d9aa3")
	s.set_corner_radius_all(8)
	s.set_border_width_all(1)
	s.border_color = Color(c.r, c.g, c.b, 0.5)
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size = Vector2(px, px)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tr := TextureRect.new()
	tr.texture = _item_icon(type)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(px - 4, px - 4)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(tr)
	return p


func _card(pad: int = 10) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(1, 0.95, 0.88, 0.045)
	s.set_corner_radius_all(9)
	s.set_border_width_all(1)
	s.border_color = Color(1, 0.9, 0.8, 0.07)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.7
	s.content_margin_bottom = pad * 0.7
	p.add_theme_stylebox_override("panel", s)
	return p


func _price_chip(text: String, ok: bool = true) -> Control:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.45, 0.75, 0.35, 0.18) if ok else Color(0.85, 0.3, 0.25, 0.18)
	s.set_corner_radius_all(10)
	s.content_margin_left = 9
	s.content_margin_right = 9
	s.content_margin_top = 2
	s.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", s)
	var l := _label(text, 16, Color("#b6f09c") if ok else Color("#ffab9c"))
	l.add_theme_font_override("font", _font(700))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	p.add_child(l)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return p


# Kopfzeile eines Fensters: Titel mit Fahrbahnmarkierung, rechts das Geld
func _window_head(title: String, sub: String = "") -> void:
	for c in panel_head.get_children():
		c.queue_free()
	var row := HBoxContainer.new()
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 4)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t := _label(title, 34, ACCENT_LIGHT)
	t.add_theme_font_override("font", _font(700, 1))
	tv.add_child(t)
	var dashes := HBoxContainer.new()
	dashes.add_theme_constant_override("separation", 8)
	for i in 5:
		var d := ColorRect.new()
		d.color = ROAD_YELLOW
		d.custom_minimum_size = Vector2(20, 4)
		dashes.add_child(d)
	tv.add_child(dashes)
	if sub != "":
		tv.add_child(_label(sub, 15, Color(1, 1, 1, 0.6)))
	row.add_child(tv)
	var money := VBoxContainer.new()
	money.alignment = BoxContainer.ALIGNMENT_CENTER
	var mc := _small_caps("Dein Geld")
	mc.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	money.add_child(mc)
	var ml := _label("$%d" % g.money, 30, Color("#a8e890"))
	ml.add_theme_font_override("font", _font(700))
	ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	money.add_child(ml)
	row.add_child(money)
	panel_head.add_child(row)


func _row(it: Dictionary, buttons: Array, price: String = "") -> Control:
	var card := _card(8)
	card.tooltip_text = Items.ITEMS[it.type].desc
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	row.add_child(_icon_tile(it.type, 44))
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 0)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	var l := _label(Items.label(it), 17, Color(1, 0.96, 0.9))
	l.add_theme_font_override("font", _font(600))
	tv.add_child(l)
	var dl := _label(Items.ITEMS[it.type].desc, 13, Color(1, 1, 1, 0.5))
	dl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	dl.custom_minimum_size = Vector2(60, 0)
	tv.add_child(dl)
	row.add_child(tv)
	if price != "":
		row.add_child(_price_chip(price))
	for b in buttons:
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
	return card


# Aktionsknopf in Fenstern (orange; ausgegraut, wenn nicht möglich)
func _small(text: String, cb: Callable, enabled: bool = true) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", _font(600))
	b.add_theme_font_size_override("font_size", 15)
	var mk := func(bg: Color) -> StyleBoxFlat:
		var s := _sb(bg, 6, 12)
		s.content_margin_top = 6
		s.content_margin_bottom = 6
		return s
	b.add_theme_stylebox_override("normal", mk.call(Color(ACCENT, 0.85)))
	b.add_theme_stylebox_override("hover", mk.call(Color("#f39a4e")))
	b.add_theme_stylebox_override("pressed", mk.call(Color("#b8611f")))
	b.add_theme_stylebox_override("disabled", mk.call(Color(1, 1, 1, 0.07)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not enabled
	b.pressed.connect(_on_small.bind(cb))
	return b


func _on_small(cb: Callable) -> void:
	g.audio.play("ui")
	cb.call()
	g.net.share_open()
	if kind != "":
		render()


func _put(it: Dictionary) -> void:
	if other != null and not other.inv.full:
		g.backpack.remove(it)
		other.inv.add(it)


func _drop(it: Dictionary) -> void:
	g.backpack.remove(it)
	g.drop_item(it)


func _take(inv: Inventory, it: Dictionary) -> void:
	if g.can_carry(it):
		inv.remove(it)
		g.take_item(it)


func _take_all(inv: Inventory) -> void:
	for it2 in inv.items.duplicate():
		if g.can_carry(it2):
			inv.remove(it2)
			g.take_item(it2)


func _fill_jerry(it: Dictionary) -> void:
	var liters := minf(liter_sel, minf(Items.ITEMS.jerry.cap - it.fill, g.money / FUEL_PRICE))
	it.fill = roundf((it.fill + liters) * 10.0) / 10.0
	g.money = maxi(0, g.money - ceili(liters * FUEL_PRICE))
	g.audio.play("pour")


# Spaltenkopf mit Füllstand (z. B. Rucksack 3/8)
func _inv_head(title: String, inv: Inventory) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var h := HBoxContainer.new()
	var t := _label(title, 20, Color(1, 0.96, 0.9))
	t.add_theme_font_override("font", _font(700))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	var c := _label("%d / %d" % [inv.items.size(), inv.capacity], 16, ROAD_YELLOW if not inv.full else Color("#ff9a7a"))
	c.add_theme_font_override("font", _font(700))
	h.add_child(c)
	v.add_child(h)
	var p := _pill(200, ACCENT, 6)
	p[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(p[0])
	(p[1] as Panel).set_meta("frac", float(inv.items.size()) / maxf(1.0, inv.capacity))
	p[0].resized.connect(func(): _set_pill(p[1], p[0].size.x, p[1].get_meta("frac"), Color("#e05a52") if inv.full else ACCENT))
	return v


func _empty_note(text: String) -> Control:
	var c := _card(14)
	var l := _label(text, 15, Color(1, 1, 1, 0.45))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(l)
	return c


func render() -> void:
	for c in panel_body.get_children():
		c.queue_free()
	var bag: Inventory = g.backpack
	if kind == "mods":
		g.mods.render(self)
	elif kind == "inv":
		_window_head("Inventar" if other == null else other.label, "Gegenstände benutzen, ablegen oder umpacken")
		var cols := HBoxContainer.new()
		cols.add_theme_constant_override("separation", 22)
		panel_body.add_child(cols)
		var left := VBoxContainer.new()
		left.add_theme_constant_override("separation", 6)
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(left)
		left.add_child(_inv_head("Rucksack", bag))
		if bag.items.is_empty():
			left.add_child(_empty_note("Der Rucksack ist leer"))
		for it in bag.items:
			var bs := []
			var use: String = g.use_label(it)
			if use != "":
				bs.append(_small(use, func(): g.use_item(it)))
			if it.type == "jerry" and g.near_car() and g.car.fuel > 0.1 and it.get("fill", 0.0) < Items.ITEMS.jerry.cap - 0.1:
				if it.get("fill", 0.0) <= 0.0: # sonst steht der Knopf schon da
					bs.append(_small("Umfüllen …", open_fuel))
			if other != null:
				bs.append(_small("→", _put.bind(it), not other.inv.full))
			if g.mode == "foot":
				bs.append(_small("Ablegen", _drop.bind(it)))
			left.add_child(_row(it, bs))
		if other != null:
			var right := VBoxContainer.new()
			right.add_theme_constant_override("separation", 6)
			right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cols.add_child(right)
			var inv: Inventory = other.inv
			right.add_child(_inv_head(other.label, inv))
			if inv.items.is_empty():
				right.add_child(_empty_note("Hier ist nichts drin"))
			for it in inv.items:
				right.add_child(_row(it, [_small("← Nehmen", _take.bind(inv, it), g.can_carry(it))]))
			if inv.items.size() > 1:
				right.add_child(_small("Alles nehmen", _take_all.bind(inv), not bag.full))
	elif kind == "shop":
		var list: Array = VENDING if vending else [SHOP, SHOP_GUNS, SHOP_PARTS, []][shop_tab]
		_window_head("Getränkeautomat" if vending else "Tankstellen-Laden", "Rucksack: %d / %d Plätze belegt" % [bag.items.size(), bag.capacity])
		if not vending:
			var tabs := HBoxContainer.new()
			tabs.add_theme_constant_override("separation", 8)
			for i in SHOP_TABS.size():
				var tb := _small(SHOP_TABS[i], func(): shop_tab = i)
				tb.custom_minimum_size = Vector2(130, 36)
				if i != shop_tab:
					tb.add_theme_stylebox_override("normal", _sb(Color(1, 1, 1, 0.10), 6, 12))
				tabs.add_child(tb)
			panel_body.add_child(tabs)
			if shop_tab == 3:
				_render_sell()
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		panel_body.add_child(grid)
		for type in list:
			var d: Dictionary = Items.ITEMS[type]
			var card := _card(10)
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.tooltip_text = d.desc
			var cv := HBoxContainer.new()
			cv.add_theme_constant_override("separation", 10)
			card.add_child(cv)
			cv.add_child(_icon_tile(type, 62))
			var tv := VBoxContainer.new()
			tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tv.add_theme_constant_override("separation", 3)
			var nl := _label(d.name, 16, Color(1, 0.96, 0.9))
			nl.add_theme_font_override("font", _font(600))
			nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			nl.custom_minimum_size = Vector2(100, 0)
			tv.add_child(nl)
			var br := HBoxContainer.new()
			br.add_theme_constant_override("separation", 8)
			br.add_child(_price_chip("$%d" % item_price(type), g.money >= item_price(type)))
			var sp := Control.new()
			sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			br.add_child(sp)
			br.add_child(_small("Kaufen", func(): _buy(type), g.money >= item_price(type) and (g.can_carry({"type": type}))))
			tv.add_child(br)
			cv.add_child(tv)
			grid.add_child(card)
		if not vending and shop_tab in [0, 2]:
			var scrap := 0
			for it in bag.items:
				if it.type == "scrap":
					scrap += 1
			panel_body.add_child(_menu_gap())
			var extra := HBoxContainer.new()
			extra.add_theme_constant_override("separation", 10)
			extra.add_child(_small("Altmetall verkaufen (%d × $%d)" % [scrap, Items.ITEMS.scrap.sell], _sell, scrap > 0))
			extra.add_child(_small("Ersatzteil-Katalog: Auto aufrüsten", func(): open_upgrades(1.0)))
			panel_body.add_child(extra)
	elif kind == "upgrades":
		_render_upgrades()
	elif kind == "fuel":
		_render_fuel()
	elif kind == "dealer":
		_render_dealer()
	elif kind == "pump":
		var car: Car = g.car
		var near: bool = g.car_near_pump(pump_data)
		var need := maxf(0.0, car.tank - car.fuel)
		var affordable := minf(need, g.money / FUEL_PRICE)
		_window_head("Zapfsäule", "Benzin: $%.2f pro Liter" % FUEL_PRICE)
		_tank_card(car)
		if not near:
			var w := _label("Das Auto steht zu weit weg. Fahr näher an die Zapfsäule.", 17, Color("#ffab9c"))
			panel_body.add_child(w)
		var jerries := []
		for it in bag.items:
			if it.type == "jerry":
				jerries.append(it)
		var most := affordable if near else 0.0
		for it in jerries:
			most = maxf(most, minf(Items.ITEMS.jerry.cap - it.fill, g.money / FUEL_PRICE))
		var texts := [] # [Knopf, Anfang der Beschriftung, höchstens so viele Liter]
		var refresh := func() -> void:
			for e in texts:
				var l: float = maxf(0.0, minf(liter_sel, e[2]))
				e[0].text = "%s  ·  %.1f L für $%d" % [e[1], l, ceili(l * FUEL_PRICE)]
		if most > 0.1:
			_liter_card("Wie viele Liter tanken?", most, refresh)
		var full := affordable >= need - 0.05
		var acts := HBoxContainer.new()
		acts.add_theme_constant_override("separation", 10)
		var tb := _small("", func(): _fill_car(liter_sel), near and affordable > 0.1)
		texts.append([tb, "Tanken", affordable])
		acts.add_child(tb)
		acts.add_child(_small("%s  ·  %.1f L für $%d" % ["Volltanken" if full else "So weit das Geld reicht", affordable, ceili(affordable * FUEL_PRICE)], func(): _fill_car(1e9), near and affordable > 0.1))
		panel_body.add_child(acts)
		if not jerries.is_empty():
			panel_body.add_child(_menu_gap())
			panel_body.add_child(_section("Kanister im Rucksack"))
			for it in jerries:
				var nn := minf(Items.ITEMS.jerry.cap - it.fill, g.money / FUEL_PRICE)
				var jb := _small("", _fill_jerry.bind(it), nn > 0.1)
				texts.append([jb, "Füllen", nn])
				panel_body.add_child(_row(it, [jb]))
		refresh.call()


func _tank_card(car: Car) -> void:
	var tc := _card(16)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 8)
	tc.add_child(tv)
	var th := HBoxContainer.new()
	var tl := _label("Tank: %s" % car.display_name(), 18, Color(1, 0.96, 0.9))
	tl.add_theme_font_override("font", _font(600))
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(tl)
	var tlv := _label("%.1f / %d L" % [car.fuel, car.tank], 22, ROAD_YELLOW)
	tlv.add_theme_font_override("font", _font(700))
	th.add_child(tlv)
	tv.add_child(th)
	var tp := _pill(300, Color("#e05a52") if car.fuel < 4.0 else Color("#e7a83e"), 16)
	tp[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(tp[0])
	tp[0].resized.connect(func(): _set_pill(tp[1], tp[0].size.x, car.fuel / car.tank, Color("#e05a52") if car.fuel < 4.0 else Color("#e7a83e")))
	panel_body.add_child(tc)


var liter_sel := 5.0 # gewählte Liter beim Umfüllen und Tanken (bleibt für das nächste Mal)


# Literauswahl: Regler, feine und grobe Schritte. changed wird bei jeder Änderung gerufen.
func _liter_card(title: String, top: float, changed: Callable) -> void:
	top = maxf(1.0, ceilf(top))
	liter_sel = clampf(liter_sel, 1.0, top)
	var card := _card(16)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var t := _label(title, 18, Color(1, 0.96, 0.9))
	t.add_theme_font_override("font", _font(600))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	var num := _label("%d L" % roundi(liter_sel), 28, ROAD_YELLOW)
	num.add_theme_font_override("font", _font(700))
	h.add_child(num)
	v.add_child(h)
	var s := HSlider.new()
	s.min_value = 1.0
	s.max_value = top
	s.step = 1.0
	s.value = liter_sel
	s.editable = top > 1.0
	_style_slider(s)
	v.add_child(s)
	s.value_changed.connect(func(x: float):
		liter_sel = x
		num.text = "%d L" % roundi(x)
		g.audio.play("ui")
		changed.call())
	var steps := HBoxContainer.new()
	steps.alignment = BoxContainer.ALIGNMENT_CENTER
	steps.add_theme_constant_override("separation", 8)
	for d in [-5, -1, 1, 5]:
		steps.add_child(_step_button(("+%d L" if d > 0 else "%d L") % d, func(): s.value += d))
	steps.add_child(_step_button("Alles", func(): s.value = top))
	v.add_child(steps)
	panel_body.add_child(card)


# Knopf, der das Fenster nicht neu aufbaut (sonst ginge der Regler verloren)
func _step_button(text: String, cb: Callable) -> Button:
	var b := _small(text, Callable())
	for c in b.pressed.get_connections():
		b.pressed.disconnect(c.callable)
	b.pressed.connect(cb)
	b.custom_minimum_size.x = 74
	return b


# Am Tankdeckel: Sprit in beide Richtungen umfüllen, Kanister aus Rucksack und Kofferraum
func _render_fuel() -> void:
	var car: Car = g.car
	_window_head("Sprit umfüllen", "Erst die Liter wählen, dann die Richtung")
	_tank_card(car)
	var places := [["Kanister im Rucksack", g.backpack, false]]
	if not g._trunk_busy():
		places.append(["Kanister im Kofferraum", car.trunk, true])
	var cans := [] # [Kanister, im Kofferraum?]
	for pl in places:
		for it in pl[1].items:
			if it.type == "jerry":
				cans.append([it, pl[2]])
	if cans.is_empty():
		panel_body.add_child(_empty_note("Du brauchst einen Benzinkanister im Rucksack oder Kofferraum"))
		return
	var cap: float = Items.ITEMS.jerry.cap
	var have := 0.0
	var room := 0.0
	for c in cans:
		have += float(c[0].get("fill", 0.0))
		room += cap - float(c[0].get("fill", 0.0))
	var into := minf(have, car.tank - car.fuel) # so viel passt insgesamt in den Tank
	var out := minf(room, car.fuel) # so viel passt insgesamt in die Kanister
	var texts := [] # [Knopf, Anfang der Beschriftung, höchstens so viele Liter]
	var refresh := func() -> void:
		for e in texts:
			e[0].text = "%s  ·  %.1f L" % [e[1], maxf(0.0, minf(liter_sel, e[2]))]
	_liter_card("Wie viele Liter?", maxf(into, out), refresh)
	var acts := HBoxContainer.new()
	acts.alignment = BoxContainer.ALIGNMENT_CENTER
	acts.add_theme_constant_override("separation", 10)
	var b1 := _small("", func(): g.pour_many(cans, true, liter_sel), into > 0.05)
	var b2 := _small("", func(): g.pour_many(cans, false, liter_sel), out > 0.05)
	texts.append([b1, "In den Tank", into])
	texts.append([b2, "Aus dem Tank", out])
	acts.add_child(b1)
	acts.add_child(b2)
	panel_body.add_child(acts)
	for pl in places:
		var list := cans.filter(func(c): return c[1] == pl[2])
		if list.is_empty():
			continue
		panel_body.add_child(_section(pl[0]))
		for c in list:
			var it: Dictionary = c[0]
			var fill: float = it.get("fill", 0.0)
			if cans.size() == 1:
				panel_body.add_child(_row(it, []))
				continue
			var i1 := minf(fill, car.tank - car.fuel)
			var o1 := minf(cap - fill, car.fuel)
			var r1 := _small("", func(): g.pour_jerry(it, pl[2], liter_sel), i1 > 0.05)
			var r2 := _small("", func(): g.siphon(it, pl[2], liter_sel), o1 > 0.05)
			texts.append([r1, "In den Tank", i1])
			texts.append([r2, "Aus dem Tank", o1])
			panel_body.add_child(_row(it, [r1, r2]))
	refresh.call()


# Laden: Altmetall, Waffen und Autoteile zu Geld machen
func _render_sell() -> void:
	var any := false
	for it in g.backpack.items:
		var p := Items.sell_price(it)
		if p > 0:
			any = true
			panel_body.add_child(_row(it, [_small("Verkaufen", _sell_one.bind(it))], "$%d" % p))
	if not any:
		panel_body.add_child(_empty_note("Nichts zu verkaufen. Gekauft werden Altmetall, Waffen und Autoteile."))


func _sell_one(it: Dictionary) -> void:
	if g.backpack.remove(it):
		g.money += Items.sell_price(it)
		g.audio.play("cash")


func item_price(type: String) -> int:
	return maxi(1, roundi(float(Items.ITEMS[type].price) * g.price_mul()))


func _upgrade_price(name: String) -> int:
	var car: Car = g.car
	var l := car.lvl(name)
	if l >= car.max_lvl(name):
		return -1
	return roundi(Car.UPGRADES[name].prices[l] * upgrade_discount * g.price_mul() / 5.0) * 5


func _render_upgrades() -> void:
	var car: Car = g.car
	var title := "Werkstatt" if upgrade_discount < 1.0 else "Ersatzteil-Katalog"
	_window_head(title, "Für: %s%s" % [car.display_name(), "  ·  20 % billiger als im Katalog" if upgrade_discount < 1.0 else ""])
	var near: bool = g.mode == "car" or g.player.global_position.distance_to(car.global_position) < 20.0
	if not near:
		panel_body.add_child(_label("Das Auto steht zu weit weg. Fahr es näher heran, damit die Teile eingebaut werden können.", 17, Color("#ffab9c")))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	panel_body.add_child(grid)
	for name in Car.UPGRADES:
		var u: Dictionary = Car.UPGRADES[name]
		var l := car.lvl(name)
		var mx := car.max_lvl(name)
		var card := _card(12)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 5)
		card.add_child(col)
		var head := HBoxContainer.new()
		var nl := _label(u.name, 18, Color(1, 0.96, 0.9))
		nl.add_theme_font_override("font", _font(700))
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(nl)
		# Stufen als Kästchen
		var pips := HBoxContainer.new()
		pips.add_theme_constant_override("separation", 4)
		for i in mx:
			var pip := Panel.new()
			var ps := StyleBoxFlat.new()
			ps.bg_color = ACCENT if i < l else Color(1, 1, 1, 0.12)
			ps.set_corner_radius_all(3)
			pip.add_theme_stylebox_override("panel", ps)
			pip.custom_minimum_size = Vector2(18, 8)
			pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			pips.add_child(pip)
		head.add_child(pips)
		col.add_child(head)
		var info: String = "Voll ausgebaut" if l >= mx else u.desc[l]
		var il := _label(info, 14, Color(1, 1, 1, 0.6) if l < mx else Color("#b6f09c"))
		il.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		il.custom_minimum_size = Vector2(300, 0)
		col.add_child(il)
		var price := _upgrade_price(name)
		if price >= 0:
			var br := HBoxContainer.new()
			br.add_child(_price_chip("$%d" % price, g.money >= price))
			var sp := Control.new()
			sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			br.add_child(sp)
			br.add_child(_small("Stufe %d einbauen" % (l + 1), _buy_upgrade.bind(name), near and g.money >= price))
			col.add_child(br)
		grid.add_child(card)


# Autohändler: alle Fahrzeugarten mit Werten, Kaufen oder gegen das eigene Fahrzeug tauschen
func _render_dealer() -> void:
	var car: Car = g.car
	_window_head("Autohändler", "Gebrauchtwagen, vollgetankt, mit überholtem Motor und neuen Reifen")
	var trade: bool = g.can_trade_in(dealer_data)
	var tv := car.trade_value() if trade else 0
	# eigenes Fahrzeug und Ankaufswert
	var mine := _card(12)
	var mr := HBoxContainer.new()
	mr.add_theme_constant_override("separation", 14)
	mine.add_child(mr)
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 2)
	mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mv.add_child(_small_caps("Dein Fahrzeug"))
	var ml := _label(car.display_name(), 19, Color(1, 0.96, 0.9))
	ml.add_theme_font_override("font", _font(700))
	mv.add_child(ml)
	var cond := car.condition()
	var ups := 0
	for n in car.upgrades:
		ups += int(car.upgrades[n])
	mv.add_child(_label("Zustand %d %%  ·  %d Upgrade-Stufen  ·  Tank %.0f L" % [roundi(cond * 100.0), ups, car.fuel], 14, Color(1, 1, 1, 0.55)))
	mr.add_child(mv)
	if trade:
		var tvb := VBoxContainer.new()
		tvb.alignment = BoxContainer.ALIGNMENT_CENTER
		var tc := _small_caps("Ankaufswert")
		tc.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tvb.add_child(tc)
		var tl := _label("$%d" % tv, 24, ROAD_YELLOW)
		tl.add_theme_font_override("font", _font(700))
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tvb.add_child(tl)
		mr.add_child(tvb)
	else:
		var far := _label("Steht zu weit weg:\nkein Tausch möglich", 14, Color("#ffab9c"))
		far.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		far.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mr.add_child(far)
	panel_body.add_child(mine)
	if dealer_msg != "":
		panel_body.add_child(_label(dealer_msg, 16, Color("#ffab9c")))
	var stock: Array = dealer_data.stock.duplicate()
	if stock.size() > Sites.DEALER_SLOTS: # das seltene Fahrzeug zuerst
		stock.push_front(stock.pop_back())
	for t in stock:
		var spec: Dictionary = Car.TYPES[t]
		var price: int = g.dealer_price(t, dealer_data)
		var card := _card(10)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)
		# Bild
		var tile := PanelContainer.new()
		var ts := StyleBoxFlat.new()
		ts.bg_color = Color(0.55, 0.7, 0.85, 0.13)
		ts.set_corner_radius_all(8)
		tile.add_theme_stylebox_override("panel", ts)
		var tr := TextureRect.new()
		tr.texture = _item_icon("car:" + t)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(136, 85)
		tile.add_child(tr)
		row.add_child(tile)
		# Name, Beschreibung, Werte
		var tvx := VBoxContainer.new()
		tvx.add_theme_constant_override("separation", 3)
		tvx.alignment = BoxContainer.ALIGNMENT_CENTER
		tvx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nh := HBoxContainer.new()
		nh.add_theme_constant_override("separation", 10)
		var nl := _label(spec.name, 19, Color(1, 0.96, 0.9))
		nl.add_theme_font_override("font", _font(700))
		nh.add_child(nl)
		if spec.has("rare"):
			nh.add_child(_stat_tag("Selten"))
		if car.type == t:
			var same := _label("wie dein Fahrzeug", 13, Color(1, 1, 1, 0.4))
			same.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			nh.add_child(same)
		tvx.add_child(nh)
		tvx.add_child(_label(spec.desc, 14, Color(1, 1, 1, 0.6)))
		var stats := HBoxContainer.new()
		stats.add_theme_constant_override("separation", 6)
		var off := "sehr gut" if spec.v_off >= 27 else ("gut" if spec.v_off >= 24 else ("mittel" if spec.v_off >= 20 else "schwach"))
		var eco := "niedrig" if spec.eco < 0.9 else ("normal" if spec.eco <= 1.05 else "hoch")
		for s in ["%d km/h" % roundi(spec.v_road * 3.6), "Tank %d L" % int(spec.tank), "Laderaum %d" % int(spec.trunk), "Gelände " + off, "Verbrauch " + eco]:
			stats.add_child(_stat_tag(s))
		tvx.add_child(stats)
		row.add_child(tvx)
		# Preis und Knöpfe
		var bv := VBoxContainer.new()
		bv.add_theme_constant_override("separation", 6)
		bv.alignment = BoxContainer.ALIGNMENT_CENTER
		var pc := _price_chip("$%d" % price, g.money >= price)
		pc.size_flags_horizontal = Control.SIZE_SHRINK_END
		bv.add_child(pc)
		var bb := HBoxContainer.new()
		bb.add_theme_constant_override("separation", 6)
		bb.add_child(_small("Kaufen", _dealer_buy.bind(t, false), g.money >= price))
		if trade:
			var cost := price - tv
			var txt := "Tauschen: $%d" % cost if cost >= 0 else "Tauschen: +$%d" % -cost
			var tb := _small(txt, _dealer_buy.bind(t, true), g.money >= cost)
			tb.tooltip_text = "Dein %s wird in Zahlung genommen (Wert $%d). Der Kofferraum-Inhalt kommt ins neue Fahrzeug." % [car.display_name(), tv]
			bb.add_child(tb)
		bv.add_child(bb)
		row.add_child(bv)
		panel_body.add_child(card)


func _stat_tag(text: String) -> Control:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(1, 1, 1, 0.07)
	s.set_corner_radius_all(5)
	s.content_margin_left = 7
	s.content_margin_right = 7
	s.content_margin_top = 1
	s.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", s)
	p.add_child(_label(text, 13, Color(1, 1, 1, 0.75)))
	return p


func _dealer_buy(type: String, trade: bool) -> void:
	dealer_msg = g.buy_car(type, trade, dealer_data)
	if dealer_msg == "":
		close()
	else:
		g.audio.play("error")


func _buy_upgrade(name: String) -> void:
	var price := _upgrade_price(name)
	if price < 0 or g.money < price:
		return
	var car: Car = g.car
	g.money -= price
	car.set_upgrade(name, car.lvl(name) + 1)
	g.trunk.capacity = car.trunk_capacity()
	g.net.send_vehicle(car, false, false)
	g.audio.play("tool")
	show_hint("%s eingebaut (Stufe %d)" % [Car.UPGRADES[name].name, car.lvl(name)], 2.5)


func _buy(type: String) -> void:
	var d: Dictionary = Items.ITEMS[type]
	if g.money < item_price(type):
		return
	var it := Items.new_item(type)
	if type == "water":
		it.fill = 1.0
	if type == "jerry":
		it.fill = 0.0
	if d.has("pack"):
		it["amount"] = d.pack
	if it.has("mag"):
		it["mag"] = Guns.DATA[type].mag
	if g.give_item(it, true):
		g.money -= item_price(type)
		g.audio.play("cash")


func _sell() -> void:
	var bag: Inventory = g.backpack
	var scrap := []
	for it in bag.items:
		if it.type == "scrap":
			scrap.append(it)
	for it in scrap:
		bag.remove(it)
	g.money += scrap.size() * Items.ITEMS.scrap.sell
	g.audio.play("cash")
	show_hint("%d × Altmetall für $%d verkauft" % [scrap.size(), scrap.size() * Items.ITEMS.scrap.sell])


func _fill_car(want: float) -> void:
	var car: Car = g.car
	var need := maxf(0.0, car.tank - car.fuel)
	var liters := minf(minf(need, want), g.money / FUEL_PRICE)
	car.fuel += liters
	g.net.send_vehicle(car, false, false)
	g.money = maxi(0, g.money - ceili(liters * FUEL_PRICE))
	g.audio.play("pour")
