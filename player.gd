class_name Player
extends CharacterBody3D
# Spielfigur zu Fuß: laufen, rennen, springen, mit Fallschaden.
# Modell: Kenney "Mini Characters" (CC0) mit Lauf-Animationen.

const WALK := 4.0
const RUN := 7.5
const JUMP := 5.2
const GRAVITY := 9.81 * 1.6

var speed := 0.0
var phase := 0.0
var step_event := false
var landing := 0.0
var model: Node3D
var anim: AnimationPlayer
var _cur_anim := ""
var _gesture := 0.0
var _was_floor := true
var _fall_v := 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2
	floor_snap_length = 0.4
	floor_max_angle = deg_to_rad(50)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.33
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	model = Node3D.new()
	add_child(model)
	var inner := Models.raw("character-male-a")
	var box := Models.aabb("character-male-a")
	var k := 1.75 / box.size.y
	inner.scale = Vector3.ONE * k
	inner.rotation.y = PI # Modell schaut nach +z, Spielfigur nach -z
	model.add_child(inner)
	anim = _find_anim(inner)
	if anim:
		for a in ["idle", "walk", "sprint", "fall"]:
			if anim.has_animation(a):
				anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	model.visible = false


func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var a := _find_anim(c)
		if a:
			return a
	return null


func place_at(x: float, z: float, yaw: float) -> void:
	global_position = Vector3(x, Shape.ground_height(x, z) + 0.05, z)
	velocity = Vector3.ZERO
	model.rotation.y = yaw
	_fall_v = 0.0


func gesture(name: String) -> void:
	if anim and anim.has_animation(name):
		anim.play(name)
		_cur_anim = name
		_gesture = 0.6


# move: {x: rechts, z: vorwärts, run, jump, speed_mul}, cam_yaw: Blickrichtung
func step(delta: float, move: Dictionary, cam_yaw: float) -> void:
	var fwd := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
	var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
	var dir: Vector3 = fwd * move.get("z", 0.0) + right * move.get("x", 0.0)
	if dir.length() > 1.0:
		dir = dir.normalized()
	var target_speed: float = (RUN if move.get("run", false) else WALK) * move.get("speed_mul", 1.0)
	var want := dir * target_speed
	var accel := 14.0 if is_on_floor() else 3.0
	velocity.x = move_toward(velocity.x, want.x, accel * delta * target_speed)
	velocity.z = move_toward(velocity.z, want.z, accel * delta * target_speed)
	if is_on_floor():
		if move.get("jump", false):
			velocity.y = JUMP
	else:
		velocity.y -= GRAVITY * delta
	_fall_v = minf(_fall_v, velocity.y)
	move_and_slide()
	landing = 0.0
	var on_floor := is_on_floor()
	if on_floor and not _was_floor:
		landing = -_fall_v
	if on_floor:
		_fall_v = 0.0
	_was_floor = on_floor
	# nie unter den Boden fallen
	var g := Shape.ground_height(global_position.x, global_position.z)
	if global_position.y < g - 1.5:
		global_position.y = g + 0.1
		velocity.y = 0.0
	speed = Vector2(velocity.x, velocity.z).length()
	step_event = false
	if on_floor and speed > 0.5:
		var before := phase
		phase += speed * delta * 2.2
		if floori(before / PI) != floori(phase / PI):
			step_event = true
	if dir.length() > 0.1:
		var yaw := atan2(-dir.x, -dir.z)
		model.rotation.y = lerp_angle(model.rotation.y, yaw, minf(1.0, delta * 12.0))


func update_model(visible_now: bool, delta: float) -> void:
	model.visible = visible_now
	if anim == null:
		return
	_gesture -= delta
	if _gesture > 0.0:
		return
	var want := "idle"
	if not is_on_floor():
		want = "jump" if velocity.y > 0 else "fall"
	elif speed > 5.0:
		want = "sprint"
	elif speed > 0.4:
		want = "walk"
	if want != _cur_anim and anim.has_animation(want):
		anim.play(want, 0.15)
		_cur_anim = want
