class_name RemotePlayer
extends Node3D
# Ein Mitspieler, wie er auf diesem PC zu sehen ist: Figur zu Fuß oder Namensschild über dem Auto

const COLORS := [Color("#ffb45a"), Color("#6ec6ff"), Color("#8fe07a"), Color("#ff8fb0")]

var id := 0
var pname := "Mitspieler"
var color: Color = COLORS[0]
var pos := Vector3.ZERO # letzte gemeldete Position
var vel := Vector3.ZERO
var yaw := 0.0
var speed := 0.0
var on_floor := true
var vid := "" # Fahrzeug, in dem er sitzt ("" = zu Fuß)
var dead := false
var horn := false
var have_data := false
var model: Node3D
var anim: AnimationPlayer
var label: Label3D
var _cur := ""
var gun := "" # Waffe in der Hand
var _gun_shown := ""
var _gun: Node3D
var look := Look.DEFAULT


func _ready() -> void:
	# Position wird in jedem Bild selbst geglättet
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	model = Node3D.new()
	add_child(model)
	set_look(look)
	label = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = true
	label.pixel_size = 0.0011
	label.font_size = 40
	label.outline_size = 12
	label.modulate = color
	label.position.y = 2.1
	add_child(label)
	visible = false


# Entfernung zum Ablesen: nah genau, weit weg gerundet
static func dist_text(d: float) -> String:
	if d < 100.0:
		return "%d m" % roundi(d)
	if d < 1000.0:
		return "%d m" % (roundi(d / 10.0) * 10)
	return ("%.1f km" % (d / 1000.0)).replace(".", ",")


func set_look(d: Dictionary) -> void:
	look = d
	if model == null:
		return
	for c in model.get_children():
		c.queue_free()
	var inner := Look.figure(d)
	model.add_child(inner)
	anim = Look.anim_of(inner)
	Look.armed_anims(anim)
	_gun_shown = ""
	_cur = ""


# car: Fahrzeug, in dem er sitzt (oder null), my_car: sitzt man selbst im selben Auto?
func show_state(delta: float, car: Car, my_car: bool, eye: Vector3) -> void:
	visible = have_data
	if not have_data:
		return
	pos += vel * delta
	var goal := pos
	if car:
		goal = car.get_global_transform_interpolated().origin
	if car or global_position.distance_to(goal) > 12.0:
		global_position = goal
	else:
		global_position = global_position.lerp(goal, 1.0 - exp(-delta * 12.0))
	model.visible = vid == ""
	model.rotation.y = lerp_angle(model.rotation.y, yaw, minf(1.0, delta * 12.0))
	label.visible = not my_car
	label.position.y = 2.1 if car == null else car.top_y + 0.6
	var d := eye.distance_to(global_position)
	var txt := pname + (" (bewusstlos)" if dead else "")
	if d > 25.0:
		txt += "\n" + dist_text(d)
	# weit weg etwas kleiner und durchsichtiger, damit das Schild nicht stört
	label.modulate.a = clampf(1.15 - d / 2500.0, 0.55, 1.0)
	label.pixel_size = lerpf(0.0011, 0.0008, clampf((d - 60.0) / 500.0, 0.0, 1.0))
	if label.text != txt:
		label.text = txt
	if gun != _gun_shown:
		_gun_shown = gun
		if is_instance_valid(_gun):
			_gun.queue_free()
		_gun = null
		if Guns.is_gun(gun):
			_gun = Guns.body_gun(gun)
			model.add_child(_gun)
	if anim == null or not model.visible:
		return
	var want := "idle"
	if dead:
		if _cur != "die" and anim.has_animation("die"):
			anim.play("die", 0.1)
			_cur = "die"
		return
	if not on_floor:
		want = "fall"
	elif speed > 5.0:
		want = "sprint"
	elif speed > 0.4:
		want = "walk"
	if gun != "" and anim.has_animation(want + "_g"):
		want += "_g"
	if want != _cur and anim.has_animation(want):
		anim.play(want, 0.15)
		_cur = want
