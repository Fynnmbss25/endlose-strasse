class_name Player
extends CharacterBody3D
# Spielfigur zu Fuß: laufen, rennen, springen, mit Fallschaden.
# Modell: Kenney "Mini Characters" (CC0) mit Lauf-Animationen.

const WALK := 4.0
const RUN := 7.5
const JUMP := 5.2
const GRAVITY := 9.81 * 1.6

var speed := 0.0
var swimming := false
var splash := false # gerade ins Wasser gekommen
var _under := 0.0
var phase := 0.0
var step_event := false
var landing := 0.0
var model: Node3D
var anim: AnimationPlayer
var _cur_anim := ""
var armed := false # Waffe in der Hand: Figur schaut dorthin, wohin man zielt
var _gesture := 0.0
var _was_floor := true
var _fall_v := 0.0
var _top := 0.0 # höchster Punkt seit dem letzten Bodenkontakt


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2 | 8 | 16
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
	set_look(Look.DEFAULT)
	model.visible = false


# Aussehen wechseln
func set_look(d: Dictionary) -> void:
	for c in model.get_children():
		c.queue_free()
	var inner := Look.figure(d)
	model.add_child(inner)
	anim = Look.anim_of(inner)
	Look.armed_anims(anim)
	_cur_anim = ""


func place_at(x: float, z: float, yaw: float) -> void:
	global_position = Vector3(x, Shape.ground_height(x, z) + 0.05, z)
	velocity = Vector3.ZERO
	model.rotation.y = yaw
	_fall_v = 0.0
	_top = global_position.y
	_was_floor = true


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
	# Wasser: im Flachen langsam waten, im Tiefen schwimmen (der Kopf bleibt oben)
	var gp := global_position
	var under := Shape.WATER_Y - gp.y if gp.y < Shape.WATER_Y and Shape.wet(gp.x, gp.z) >= Shape.WATER_W else 0.0
	var was_swim := swimming
	swimming = under > 1.15 and Shape.water_depth(gp.x, gp.z) > 1.2
	splash = under > 0.3 and _under <= 0.3
	_under = under
	target_speed *= lerpf(1.0, 0.5, clampf(under / 1.1, 0.0, 1.0))
	var want := dir * target_speed
	var accel := 14.0 if is_on_floor() else (8.0 if swimming else 3.0)
	velocity.x = move_toward(velocity.x, want.x, accel * delta * target_speed)
	velocity.z = move_toward(velocity.z, want.z, accel * delta * target_speed)
	if swimming or (was_swim and under > 1.0 and not is_on_floor()):
		velocity.y = lerpf(velocity.y, clampf((under - 1.32) * 5.0, -2.5, 2.5), 1.0 - exp(-delta * 7.0))
		if move.get("jump", false) and under < 1.5:
			velocity.y = JUMP * 0.95 # aus dem Wasser auf einen Steg springen
		_fall_v = 0.0
	elif is_on_floor():
		if move.get("jump", false):
			velocity.y = JUMP * move.get("jump_mul", 1.0)
	else:
		velocity.y -= GRAVITY * delta * (0.45 if under > 0.5 else 1.0)
		if under > 0.5:
			velocity.y = maxf(velocity.y, -3.0) # das Wasser bremst den Sturz
			_fall_v = 0.0
		elif is_on_wall() and get_wall_normal().y > 0.15:
			velocity.y = maxf(velocity.y, -6.0) # einen steilen Hang hinunterrutschen ist kein Sturz
			_fall_v = maxf(_fall_v, -6.0)
	_fall_v = minf(_fall_v, velocity.y)
	var before_v := Vector3(velocity.x, _fall_v, velocity.z)
	var y0 := global_position.y
	move_and_slide()
	_top = maxf(_top, y0)
	# Eingeklemmt fällt man nicht: Tempo nur so weit, wie es wirklich abwärts ging
	if velocity.y < -2.0 and y0 - global_position.y < -velocity.y * delta * 0.2:
		velocity.y = -2.0
	landing = 0.0
	var on_floor := is_on_floor()
	if on_floor and not _was_floor:
		# nur der Teil gegen den Boden zählt: hangabwärts landet man weich
		landing = maxf(0.0, -before_v.dot(get_floor_normal()))
		landing = minf(landing, sqrt(2.0 * GRAVITY * maxf(0.0, _top - global_position.y)) + 1.0) # nie mehr, als die Höhe hergibt
	if on_floor:
		_fall_v = 0.0
		_top = global_position.y
	_was_floor = on_floor
	# nie unter den Boden fallen
	var g := Shape.ground_height(global_position.x, global_position.z)
	if global_position.y < g - 1.5:
		global_position.y = g + 0.1
		velocity.y = 0.0
		_fall_v = 0.0
		_top = global_position.y
	speed = Vector2(velocity.x, velocity.z).length()
	step_event = false
	if on_floor and speed > 0.5:
		var before := phase
		phase += speed * delta * 2.2
		if floori(before / PI) != floori(phase / PI):
			step_event = true
	if armed:
		model.rotation.y = lerp_angle(model.rotation.y, cam_yaw, minf(1.0, delta * 16.0))
	elif dir.length() > 0.1:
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
	if swimming:
		want = "walk" if speed > 0.4 else "idle"
	elif not is_on_floor():
		want = "jump" if velocity.y > 0 else "fall"
	elif speed > 5.0:
		want = "sprint"
	elif speed > 0.4:
		want = "walk"
	if armed and anim.has_animation(want + "_g"):
		want += "_g"
	if want != _cur_anim and anim.has_animation(want):
		anim.play(want, 0.15)
		_cur_anim = want
