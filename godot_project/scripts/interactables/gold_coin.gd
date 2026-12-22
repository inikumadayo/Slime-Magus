extends Area3D
class_name GoldCoin

## Upgrade #10: Koin Emas Berputar ala Guardian Tales dengan efek magnet lembut saat didekati Pip!

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const JuiceFX = preload("res://scripts/effects/juice_fx.gd")
const SaveData = preload("res://scripts/systems/save_manager.gd")

signal collected(amount: int)

@export var value: int = 10

var _is_collected: bool = false
var _time: float = 0.0
var _base_y: float = 0.0
var _visual: MeshInstance3D = null


func _ready() -> void:
	add_to_group("gold_coins")
	collision_layer = 8
	collision_mask = 2
	_base_y = position.y

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.72
	col.shape = sph
	add_child(col)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.84, 0.22, 1.0)
	mat.metallic = 0.78
	mat.roughness = 0.22
	mat.emission_enabled = true
	mat.emission = Color(0.95, 0.72, 0.12, 1.0)
	mat.emission_energy_multiplier = 0.85

	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.28
	cyl.bottom_radius = 0.28
	cyl.height = 0.09
	cyl.material = mat

	_visual = MeshInstance3D.new()
	_visual.mesh = cyl
	_visual.rotation_degrees.z = 90.0
	add_child(_visual)

	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _is_collected:
		return
	_time += delta
	if _visual:
		_visual.rotation.y += delta * 3.4
		_visual.position.y = sin(_time * 3.8 + global_position.x) * 0.1

	# Efek magnet lembut ketika Pip dekat (< 2.5m)
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Node3D:
		var ppos: Vector3 = (players[0] as Node3D).global_position + Vector3(0.0, 0.55, 0.0)
		var dist: float = global_position.distance_to(ppos)
		if dist < 2.5 and dist > 0.05:
			global_position = global_position.lerp(ppos, clampf(delta * 9.5, 0.0, 1.0))
			if dist < 0.85:
				_collect()


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		_collect()


func _collect() -> void:
	if _is_collected:
		return
	_is_collected = true
	SoundFX.play("pickup", -5.0)
	if is_inside_tree():
		JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 0.65, 0.0), "+%d" % value, Color(1.0, 0.88, 0.3, 1.0), 28)
	var tree := get_tree()
	if tree:
		var players := tree.get_nodes_in_group("player")
		if not players.is_empty() and players[0].has_method("add_mana"):
			players[0].call("add_mana", 8.0)
	var new_achs: Array[String] = SaveData.add_wallet_coins(value)
	if not new_achs.is_empty() and tree and tree.current_scene:
		var hud := tree.current_scene.get_node_or_null("HUD")
		if hud and hud.has_method("show_achievement_toast"):
			hud.call("show_achievement_toast", new_achs[0])
	collected.emit(value)
	queue_free()
