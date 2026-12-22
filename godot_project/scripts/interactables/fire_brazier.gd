extends Area3D
class_name FireBrazier

const SoundFX = preload("res://scripts/audio/sound_manager.gd")

## Pedupaan Api ala Guardian Tales!
## Menyala otomatis ketika disentuh/dilempari FireTorch (atau dibawa dekat oleh Pip).
## Ketika semua FireBrazier yang terhubung ke SlidingDoor menyala, pintu terbuka!

signal lit_changed(is_lit: bool)

@export var start_lit: bool = false
@export var linked_door_path: NodePath

var is_lit: bool = false

@onready var flame_mesh: MeshInstance3D = $FlameMesh
@onready var flame_light: OmniLight3D = $FlameLight


func _ready() -> void:
	is_lit = start_lit
	_update_visual()
	body_entered.connect(_on_body_entered)


func _physics_process(_delta: float) -> void:
	if is_lit:
		return
	# Deteksi juga jika Pip membawa FireTorch di atas kepala saat mendekati pedupaan!
	for body in get_overlapping_bodies():
		if body is Player:
			var p: Player = body as Player
			if p.carried_object != null and p.carried_object.is_in_group("fire_sources"):
				ignite()
				return


func _on_body_entered(body: Node3D) -> void:
	if is_lit:
		return
	if body.is_in_group("fire_sources"):
		ignite()
	elif body is Player:
		var p: Player = body as Player
		if p.carried_object != null and p.carried_object.is_in_group("fire_sources"):
			ignite()


func ignite() -> void:
	if is_lit:
		return
	is_lit = true
	_update_visual()
	SoundFX.play("fire", -4.0)
	lit_changed.emit(true)

	if not linked_door_path.is_empty():
		var door: Node = get_node_or_null(linked_door_path)
		if door and door.has_method("set_switch_state"):
			door.set_switch_state(get_instance_id(), true)

	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var p: Node = players[0]
		if p.has_signal("feedback_message"):
			p.feedback_message.emit("Pedupaan api menyala!")


func _update_visual() -> void:
	if flame_mesh:
		flame_mesh.visible = is_lit
	if flame_light:
		flame_light.visible = is_lit
