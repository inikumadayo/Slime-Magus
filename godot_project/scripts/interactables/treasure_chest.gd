extends Area3D
class_name TreasureChest

const SoundFX = preload("res://scripts/audio/sound_manager.gd")

## Peti Harta Karun akhir Dungeon! Terbuka setelah Mini-Boss kalah.

signal chest_opened

@export var start_locked: bool = true

var is_locked: bool = true
var is_opened: bool = false

@onready var lid_pivot: Node3D = $LidPivot
@onready var crystal_mesh: MeshInstance3D = $CrystalMesh
@onready var lock_glow: MeshInstance3D = $LockAura


func _ready() -> void:
	is_locked = start_locked
	if crystal_mesh:
		crystal_mesh.visible = false
	_update_lock_visual()


func unlock_chest() -> void:
	is_locked = false
	_update_lock_visual()
	# Efek muncul/memantul saat terbuka kuncinya
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3(1.18, 0.85, 1.18), 0.14)
	tween.tween_property(self, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func interact(player: Player) -> void:
	if is_opened:
		return
	if is_locked:
		player.feedback_message.emit("Kalahkan Golem Penjaga dulu untuk membuka Peti Harta!")
		return

	is_opened = true
	SoundFX.play("victory", -3.0)
	_spawn_gold_sparkles()
	if lid_pivot:
		var tween := create_tween()
		tween.tween_property(lid_pivot, "rotation:x", deg_to_rad(-115.0), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if crystal_mesh:
		crystal_mesh.visible = true
		crystal_mesh.position.y = 0.6
		var c_tween := create_tween()
		c_tween.tween_property(crystal_mesh, "position:y", 1.85, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	if player and player.has_method("play_victory_celebration"):
		player.play_victory_celebration()

	chest_opened.emit()


func get_prompt_text(_player: Player) -> String:
	if is_opened:
		return ""
	if is_locked:
		return "Terkunci — Kalahkan Golem Penjaga"
	return "[E] Buka Peti Harta Karun!"


func _update_lock_visual() -> void:
	if lock_glow:
		lock_glow.visible = is_locked


func _spawn_gold_sparkles() -> void:
	var burst := GPUParticles3D.new()
	burst.position = Vector3(0.0, 1.0, 0.0)
	burst.amount = 36
	burst.lifetime = 1.4
	burst.one_shot = true
	burst.explosiveness = 0.85

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	proc.emission_sphere_radius = 0.45
	proc.direction = Vector3(0.0, 1.0, 0.0)
	proc.spread = 85.0
	proc.initial_velocity_min = 3.2
	proc.initial_velocity_max = 6.2
	proc.gravity = Vector3(0.0, -5.0, 0.0)
	burst.process_material = proc

	var m := SphereMesh.new()
	m.radius = 0.09
	m.height = 0.18
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.88, 0.3, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.82, 0.22, 1.0)
	mat.emission_energy_multiplier = 2.6
	m.material = mat
	burst.draw_pass_1 = m

	add_child(burst)
	burst.emitting = true
