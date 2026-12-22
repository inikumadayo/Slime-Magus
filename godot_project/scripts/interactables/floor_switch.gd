extends Area3D
class_name FloorSwitch

const SoundFX = preload("res://scripts/audio/sound_manager.gd")

## Saklar lantai interaktif.
## Jika require_heavy = false: aktif oleh Jelly, Stone, atau Kotak.
## Jika require_heavy = true : HANYA aktif oleh Stone Slime (Wujud Berat)!

signal state_changed(is_active: bool)

@export var require_heavy: bool = false
@export var stay_pressed: bool = false
@export var linked_door_path: NodePath

var is_active: bool = false
var _bodies_on_plate: Array[Node3D] = []

@onready var plate_mesh: MeshInstance3D = $PlateMesh
var _plate_rest_y: float = 0.08


func _ready() -> void:
	if plate_mesh:
		_plate_rest_y = plate_mesh.position.y
		_update_visual()

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _physics_process(_delta: float) -> void:
	# Pantau perubahan wujud pemain saat berdiri di atas saklar berat
	if not _bodies_on_plate.is_empty():
		_reevaluate_state()


func _on_body_entered(body: Node3D) -> void:
	if not _bodies_on_plate.has(body):
		_bodies_on_plate.append(body)
	_reevaluate_state()


func _on_body_exited(body: Node3D) -> void:
	_bodies_on_plate.erase(body)
	_reevaluate_state()


func _reevaluate_state() -> void:
	var should_be_active := false
	for body in _bodies_on_plate:
		if not is_instance_valid(body):
			continue
		if require_heavy:
			if body.has_method("is_heavy") and body.is_heavy():
				should_be_active = true
				break
		else:
			if body.is_in_group("player") or body.is_in_group("pickables"):
				# Wisp terlalu ringan untuk menekan saklar
				if body.has_method("is_light") and body.is_light():
					continue
				should_be_active = true
				break

	if stay_pressed and is_active:
		should_be_active = true

	if should_be_active != is_active:
		is_active = should_be_active
		_update_visual()
		if is_active:
			SoundFX.play("switch", -6.0)
		state_changed.emit(is_active)
		if not linked_door_path.is_empty():
			var door := get_node_or_null(linked_door_path)
			if door and door.has_method("set_switch_state"):
				door.set_switch_state(get_instance_id(), is_active)


func _update_visual() -> void:
	if not plate_mesh:
		return
	var target_y := _plate_rest_y - 0.06 if is_active else _plate_rest_y
	var tween := create_tween()
	tween.tween_property(plate_mesh, "position:y", target_y, 0.12)

	var mat := plate_mesh.get_active_material(0)
	if mat is StandardMaterial3D:
		var dup_mat := mat.duplicate() as StandardMaterial3D
		if is_active:
			dup_mat.albedo_color = Color(0.25, 0.95, 0.45, 1.0)
			dup_mat.emission_enabled = true
			dup_mat.emission = Color(0.2, 0.9, 0.4, 1.0)
			dup_mat.emission_energy_multiplier = 1.1
		else:
			dup_mat.albedo_color = Color(0.55, 0.25, 0.8, 1.0) if require_heavy else Color(0.92, 0.55, 0.18, 1.0)
			dup_mat.emission_enabled = false
		plate_mesh.set_surface_override_material(0, dup_mat)
