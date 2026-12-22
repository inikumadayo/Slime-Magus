extends StaticBody3D
class_name GuardTarget

## Target / Penjaga Greybox untuk Ruangan 3 (siap ditingkatkan menjadi AI aktif di Fase 4).
## Mendukung mode biasa (Imp) dan mode berperisai (Penjaga Perisai yang harus di-Ground Slam dulu).

signal defeated(target: GuardTarget)

@export var max_hp: int = 2
@export var has_shield: bool = false

var current_hp: int = 2
var _is_dead: bool = false

@onready var body_mesh: MeshInstance3D = $BodyMesh
@onready var shield_mesh: MeshInstance3D = get_node_or_null("ShieldMesh")
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var status_label: Label3D = get_node_or_null("StatusLabel")


func _ready() -> void:
	current_hp = max_hp
	add_to_group("magic_targets")
	add_to_group("bomb_targets")
	add_to_group("slam_targets")
	_update_visual()


func on_ground_slam(_origin: Vector3, _radius: float) -> void:
	if _is_dead:
		return
	if has_shield:
		has_shield = false
		_flash_hit(Color(1.0, 0.78, 0.25))
		_notify_player("Perisai pecah! Sekarang serang pakai Jelly Mage [1]!")
		_update_visual()
	else:
		_take_damage(1)


func on_magic_hit(_origin: Vector3, _dir: Vector3) -> void:
	if _is_dead:
		return
	if has_shield:
		_bounce_visual()
		_notify_player("Terhalang Perisai! Pecahkan dulu pakai Stone Slime [2] Ground Slam!")
		return
	_take_damage(1)


func on_bomb_hit(_origin: Vector3) -> void:
	if _is_dead:
		return
	has_shield = false
	_take_damage(2)


func _take_damage(amount: int) -> void:
	current_hp -= amount
	_flash_hit(Color(1.0, 0.35, 0.35))
	_bounce_visual()

	if current_hp <= 0:
		_die()
	else:
		_update_visual()


func _die() -> void:
	_is_dead = true
	collision_shape.set_deferred("disabled", true)
	defeated.emit(self)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector3(1.3, 0.05, 1.3), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)


func _bounce_visual() -> void:
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3(1.22, 0.78, 1.22), 0.08)
	tween.tween_property(self, "scale", Vector3.ONE, 0.14)


func _flash_hit(color: Color) -> void:
	if not body_mesh:
		return
	var orig := body_mesh.get_surface_override_material(0)
	var flash := StandardMaterial3D.new()
	flash.albedo_color = color
	flash.emission_enabled = true
	flash.emission = color
	flash.emission_energy_multiplier = 1.6
	body_mesh.set_surface_override_material(0, flash)
	await get_tree().create_timer(0.12).timeout
	if is_instance_valid(body_mesh):
		body_mesh.set_surface_override_material(0, orig)


func _update_visual() -> void:
	if shield_mesh:
		shield_mesh.visible = has_shield
	if status_label:
		if has_shield:
			status_label.text = "PERISAI BATU\n(Pecahkan: Stone Slam)"
		else:
			status_label.text = "HP: %d/%d" % [max(0, current_hp), max_hp]


func _notify_player(msg: String) -> void:
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var p: Node = players[0]
		if p.has_signal("feedback_message"):
			p.feedback_message.emit(msg)
