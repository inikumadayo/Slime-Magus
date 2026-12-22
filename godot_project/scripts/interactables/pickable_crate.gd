extends RigidBody3D
class_name PickableCrate

## Kotak / batu yang bisa diangkat dan dilempar oleh Jelly Mage (ala Guardian Tales).
## Juga dapat mengaktifkan saklar lantai biasa.

var _is_carried: bool = false
var _carry_anchor: Node3D = null
var _original_layer: int = 4
var _original_mask: int = 5


func _ready() -> void:
	add_to_group("pickables")
	_original_layer = collision_layer
	_original_mask = collision_mask


func _physics_process(_delta: float) -> void:
	if _is_carried and is_instance_valid(_carry_anchor):
		global_position = _carry_anchor.global_position
		global_rotation = Vector3(0.0, _carry_anchor.global_rotation.y, 0.0)


func pick_up(anchor: Node3D) -> void:
	_is_carried = true
	_carry_anchor = anchor
	freeze = true
	collision_layer = 0
	collision_mask = 0


func drop_at(world_pos: Vector3, launch_velocity: Vector3) -> void:
	_is_carried = false
	_carry_anchor = null
	global_position = world_pos
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	freeze = false
	collision_layer = _original_layer
	collision_mask = _original_mask
	linear_velocity = launch_velocity


func get_prompt_text(player: Player) -> String:
	if player.current_form == Player.Form.JELLY:
		return "[E] Angkat Kotak"
	return "Ubah ke Jelly [1] untuk mengangkat"
