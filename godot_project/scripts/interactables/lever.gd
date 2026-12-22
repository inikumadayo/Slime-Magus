extends Area3D
class_name DungeonLever

const SoundFX = preload("res://scripts/audio/sound_manager.gd")

## Tuas interaktif yang ditarik dengan [E] untuk membuka pintu atau mekanisme dungeon.

signal toggled(is_on: bool)

@export var linked_door_path: NodePath
@export var one_shot: bool = true
@export var prompt_label: String = "[E] Tarik Tuas"

var is_on: bool = false

@onready var handle_pivot: Node3D = $HandlePivot
@onready var gem_mesh: MeshInstance3D = $HandlePivot/GemMesh


func interact(player: Player) -> void:
	if one_shot and is_on:
		return
	is_on = not is_on
	_animate_lever()
	SoundFX.play("switch", -5.0)
	toggled.emit(is_on)

	if not linked_door_path.is_empty():
		var door := get_node_or_null(linked_door_path)
		if door:
			if is_on and door.has_method("open_door"):
				door.open_door()
			elif not is_on and door.has_method("close_door"):
				door.close_door()

	if player and is_on:
		player.feedback_message.emit("Tuas aktif! Pintu terbuka.")


func get_prompt_text(_player: Player) -> String:
	if one_shot and is_on:
		return ""
	return prompt_label


func _animate_lever() -> void:
	if handle_pivot:
		var target_rot := deg_to_rad(35.0) if is_on else deg_to_rad(-35.0)
		var tween := create_tween()
		tween.tween_property(handle_pivot, "rotation:z", target_rot, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if gem_mesh:
		var mat := StandardMaterial3D.new()
		if is_on:
			mat.albedo_color = Color(0.25, 0.95, 0.45, 1.0)
			mat.emission_enabled = true
			mat.emission = Color(0.2, 0.95, 0.4, 1.0)
			mat.emission_energy_multiplier = 1.4
		else:
			mat.albedo_color = Color(0.95, 0.32, 0.28, 1.0)
			mat.emission_enabled = true
			mat.emission = Color(0.9, 0.22, 0.18, 1.0)
			mat.emission_energy_multiplier = 0.8
		gem_mesh.set_surface_override_material(0, mat)
