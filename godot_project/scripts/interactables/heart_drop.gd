extends Area3D
class_name HeartDrop

## Upgrade #10: Kristal Hati Pemulih (+1 HP) yang jatuh saat Skeleton dikalahkan!

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const JuiceFX = preload("res://scripts/effects/juice_fx.gd")

var _is_collected: bool = false
var _time: float = 0.0
var _visual: Node3D = null


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.85
	col.shape = sph
	add_child(col)

	_visual = Node3D.new()
	add_child(_visual)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.26, 0.45, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.18, 0.38, 1.0)
	mat.emission_energy_multiplier = 1.8

	# Bentuk hati sederhana bergaya kristal 3D
	var left_lobe := SphereMesh.new()
	left_lobe.radius = 0.18
	left_lobe.height = 0.36
	left_lobe.material = mat
	var l_inst := MeshInstance3D.new()
	l_inst.mesh = left_lobe
	l_inst.position = Vector3(-0.12, 0.12, 0.0)
	_visual.add_child(l_inst)

	var r_inst := MeshInstance3D.new()
	r_inst.mesh = left_lobe
	r_inst.position = Vector3(0.12, 0.12, 0.0)
	_visual.add_child(r_inst)

	var tip := PrismMesh.new()
	tip.size = Vector3(0.46, 0.36, 0.24)
	tip.material = mat
	var tip_inst := MeshInstance3D.new()
	tip_inst.mesh = tip
	tip_inst.rotation_degrees.z = 180.0
	tip_inst.position = Vector3(0.0, -0.06, 0.0)
	_visual.add_child(tip_inst)

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.3, 0.48, 1.0)
	light.light_energy = 1.4
	light.omni_range = 3.5
	_visual.add_child(light)

	# Muncul dengan animasi pop-up kecil
	scale = Vector3(0.2, 0.2, 0.2)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _is_collected:
		return
	_time += delta
	if _visual:
		_visual.rotation.y += delta * 2.8
		_visual.position.y = sin(_time * 4.2) * 0.12


func _on_body_entered(body: Node3D) -> void:
	if _is_collected or not (body is Player):
		return
	var p := body as Player
	if p.current_hp >= p.max_hp:
		return
	_is_collected = true
	p.heal(1)
	SoundFX.play("star", -4.0)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 0.75, 0.0), "+1 HP ♥", Color(1.0, 0.35, 0.55, 1.0), 34)
	queue_free()
