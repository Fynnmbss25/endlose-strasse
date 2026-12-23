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


func _ready() -> void:
	# Position wird in jedem Bild selbst geglättet
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	model = Node3D.new()
	add_child(model)
	var inner := Models.raw("character-male-a")
	inner.scale = Vector3.ONE * (1.75 / Models.aabb("character-male-a").size.y)
	inner.rotation.y = PI
	model.add_child(inner)
	Models.tint(inner, color, 0.45)
	anim = _find_anim(inner)
	if anim:
		for a in ["idle", "walk", "sprint", "fall"]:
			if anim.has_animation(a):
				anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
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


func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var a := _find_anim(c)
		if a:
			return a
	return null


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
	model.visible = vid == "" and not dead
	model.rotation.y = lerp_angle(model.rotation.y, yaw, minf(1.0, delta * 12.0))
	label.visible = not my_car
	label.position.y = 2.1 if car == null else car.top_y + 0.6
	var d := eye.distance_to(global_position)
	var txt := pname + (" (bewusstlos)" if dead else "")
	if d >= 1000.0:
		txt += "\n%.1f km" % (d / 1000.0)
	elif d > 30.0:
		txt += "\n%d m" % (roundi(d / 10.0) * 10)
	if label.text != txt:
		label.text = txt
	if anim == null or not model.visible:
		return
	var want := "idle"
	if not on_floor:
		want = "fall"
	elif speed > 5.0:
		want = "sprint"
	elif speed > 0.4:
		want = "walk"
	if want != _cur and anim.has_animation(want):
		anim.play(want, 0.15)
		_cur = want
