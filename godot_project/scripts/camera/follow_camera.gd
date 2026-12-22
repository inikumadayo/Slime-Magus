extends Node3D
class_name FollowCameraRig

## Kamera Third-Person (Mouse Look + SpringArm3D anti-tembus dinding)
## dengan tombol [V] toggle 3/4 Top-Down, [Scroll] zoom, camera shake,
## serta Mode Sinematik (Door-Open Pan, Boss Intro Cutscene, & Chest Unlock Pan)!

signal cinematic_started(title_text: String)
signal cinematic_ended

@export var target_path: NodePath
@export var follow_speed: float = 12.0
@export var target_height_offset: float = 1.15
@export var mouse_sensitivity: float = 0.0032
@export var default_distance: float = 4.8
@export var min_distance: float = 3.0
@export var max_distance: float = 6.2
@export var shake_decay: float = 2.6

@export var topdown_offset: Vector3 = Vector3(0.0, 10.5, 9.5)

var is_third_person: bool = true
var is_in_cinematic: bool = false
var is_photo_mode: bool = false
var _photo_dragging: bool = false

var _target: Node3D = null
var _yaw: float = 0.0
var _pitch: float = -0.34
var _desired_distance: float = 4.8
var _shake_trauma: float = 0.0
var _rng := RandomNumberGenerator.new()

var _yaw_pivot: Node3D = null
var _pitch_pivot: Node3D = null
var _spring_arm: SpringArm3D = null

# State Sinematik
var _cinematic_cam_pos: Vector3 = Vector3.ZERO
var _cinematic_look_at: Vector3 = Vector3.ZERO
var _cinematic_drift_dir: Vector3 = Vector3.ZERO
var _cinematic_tween: Tween = null

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_desired_distance = default_distance

	if not target_path.is_empty():
		_target = get_node_or_null(target_path) as Node3D

	_setup_third_person_rig()

	if _target != null:
		global_position = _target.global_position + Vector3(0.0, target_height_offset, 0.0)
		if _target.has_signal("camera_shake_requested"):
			_target.camera_shake_requested.connect(add_shake)

	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _setup_third_person_rig() -> void:
	_yaw_pivot = Node3D.new()
	_yaw_pivot.name = "YawPivot"
	add_child(_yaw_pivot)

	_pitch_pivot = Node3D.new()
	_pitch_pivot.name = "PitchPivot"
	_yaw_pivot.add_child(_pitch_pivot)

	_spring_arm = SpringArm3D.new()
	_spring_arm.name = "SpringArm3D"
	_spring_arm.spring_length = _desired_distance
	_spring_arm.margin = 0.28
	_spring_arm.collision_mask = 1
	_pitch_pivot.add_child(_spring_arm)

	if camera and camera.get_parent() == self:
		remove_child(camera)
		_spring_arm.add_child(camera)
		camera.position = Vector3.ZERO
		camera.rotation = Vector3.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if is_in_cinematic:
		return
	if get_tree().paused and not is_photo_mode:
		return

	if is_photo_mode:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
				_photo_dragging = mb.pressed
			elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				_desired_distance = clampf(_desired_distance - 0.35, 1.5, 7.5)
			elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_desired_distance = clampf(_desired_distance + 0.35, 1.5, 7.5)
		elif event is InputEventMouseMotion and _photo_dragging:
			var mm := event as InputEventMouseMotion
			_yaw -= mm.relative.x * mouse_sensitivity * 1.4
			_pitch = clampf(_pitch - mm.relative.y * mouse_sensitivity * 1.4, deg_to_rad(-55.0), deg_to_rad(25.0))
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_V:
			_toggle_camera_mode()
			return

	if event is InputEventMouseButton and event.pressed:
		if is_third_person and Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			if event.button_index == MOUSE_BUTTON_LEFT:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
				return
		if is_third_person:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				_desired_distance = clampf(_desired_distance - 0.45, min_distance, max_distance)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_desired_distance = clampf(_desired_distance + 0.45, min_distance, max_distance)

	if event is InputEventMouseMotion and is_third_person and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * mouse_sensitivity
		_pitch = clampf(_pitch - event.relative.y * mouse_sensitivity, deg_to_rad(-42.0), deg_to_rad(12.0))


func _toggle_camera_mode() -> void:
	is_third_person = not is_third_person
	if is_third_person:
		_spring_arm.spring_length = _desired_distance
		camera.position = Vector3.ZERO
		camera.rotation = Vector3.ZERO
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		_notify_player("Kamera: Third-Person")
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		_notify_player("Kamera: 3/4 Top-Down")


func set_photo_mode(enabled: bool) -> void:
	is_photo_mode = enabled
	_photo_dragging = false
	if enabled:
		is_third_person = true
		_desired_distance = clampf(_desired_distance, 1.8, 3.2)
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		_desired_distance = clampf(_desired_distance, min_distance, max_distance)
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _physics_process(delta: float) -> void:
	if _target == null:
		return
	if get_tree().paused and not is_photo_mode:
		return

	if is_in_cinematic:
		# Gerak kamera halus ke titik sinematik + subtle cinematic drift
		_cinematic_cam_pos += _cinematic_drift_dir * delta
		camera.global_position = camera.global_position.lerp(_cinematic_cam_pos, clampf(5.5 * delta, 0.0, 1.0))
		camera.look_at(_cinematic_look_at, Vector3.UP)
	elif is_third_person:
		var pivot_target := _target.global_position + Vector3(0.0, target_height_offset, 0.0)
		global_position = global_position.lerp(pivot_target, clampf(follow_speed * delta, 0.0, 1.0))
		_yaw_pivot.rotation.y = _yaw
		_pitch_pivot.rotation.x = _pitch
		_spring_arm.spring_length = lerpf(_spring_arm.spring_length, _desired_distance, 10.0 * delta)
		camera.position = Vector3.ZERO
		camera.rotation = Vector3.ZERO
	else:
		var desired_pos := _target.global_position + topdown_offset
		global_position = global_position.lerp(desired_pos, clampf(7.5 * delta, 0.0, 1.0))
		_yaw_pivot.rotation = Vector3.ZERO
		_pitch_pivot.rotation = Vector3.ZERO
		_spring_arm.spring_length = 0.0
		camera.position = Vector3.ZERO
		camera.look_at(_target.global_position + Vector3(0.0, 0.6, 0.0), Vector3.UP)

	if _shake_trauma > 0.0:
		_shake_trauma = maxf(0.0, _shake_trauma - shake_decay * delta)
		var amount: float = _shake_trauma * _shake_trauma * 0.48
		camera.h_offset = _rng.randf_range(-amount, amount)
		camera.v_offset = _rng.randf_range(-amount, amount)
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0


# ==============================================================================
# SISTEM CUTSCENE SINEMATIK (DOOR-OPEN PAN, BOSS INTRO & CHEST UNLOCK)
# ==============================================================================

func play_cinematic_focus(
	focus_world_pos: Vector3,
	cam_offset: Vector3,
	hold_duration: float = 1.4,
	title_text: String = "",
	drift_velocity: Vector3 = Vector3(0.45, 0.08, 0.0),
	shake_intensity: float = 0.0
) -> void:
	if is_in_cinematic or camera == null:
		return

	is_in_cinematic = true
	var saved_cam_global := camera.global_transform
	camera.top_level = true
	camera.global_transform = saved_cam_global

	_cinematic_cam_pos = focus_world_pos + cam_offset
	_cinematic_look_at = focus_world_pos
	_cinematic_drift_dir = drift_velocity

	if _target and _target.has_method("set_cinematic_lock"):
		_target.call("set_cinematic_lock", true)

	cinematic_started.emit(title_text)
	if shake_intensity > 0.0:
		add_shake(shake_intensity)

	# Tunggu selama fase pan + hold
	await get_tree().create_timer(hold_duration + 0.55).timeout
	if not is_instance_valid(self) or not is_instance_valid(camera):
		return

	# Kembalikan kamera mulus ke posisi Third-Person / Top-Down di belakang Pip
	_cinematic_drift_dir = Vector3.ZERO
	if _target != null:
		var return_pos: Vector3
		var return_look: Vector3 = _target.global_position + Vector3(0.0, target_height_offset, 0.0)
		if is_third_person:
			var back_dir := (_yaw_pivot.global_transform.basis * _pitch_pivot.transform.basis * Vector3(0.0, 0.0, 1.0)).normalized()
			return_pos = return_look + back_dir * _desired_distance
		else:
			return_pos = _target.global_position + topdown_offset
		_cinematic_cam_pos = return_pos
		_cinematic_look_at = return_look

	await get_tree().create_timer(0.45).timeout
	if not is_instance_valid(self) or not is_instance_valid(camera):
		return

	camera.top_level = false
	camera.position = Vector3.ZERO
	camera.rotation = Vector3.ZERO
	is_in_cinematic = false

	if _target and _target.has_method("set_cinematic_lock"):
		_target.call("set_cinematic_lock", false)

	cinematic_ended.emit()


func add_shake(intensity: float) -> void:
	_shake_trauma = clampf(_shake_trauma + intensity, 0.0, 1.0)


func _notify_player(msg: String) -> void:
	if _target and _target.has_signal("feedback_message"):
		_target.feedback_message.emit(msg)
