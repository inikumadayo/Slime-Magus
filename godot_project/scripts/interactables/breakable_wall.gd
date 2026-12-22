extends StaticBody3D
class_name BreakableWall

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const JuiceFX = preload("res://scripts/effects/juice_fx.gd")

## Batu/Dinding retak yang hanya bisa dihancurkan oleh Ground Slam (Stone Slime) atau Bom Sihir.
## Fase 5: Dilengkapi SFX pecah batu + semburan partikel pecahan batu 3D!

var _broken: bool = false

@onready var mesh_node: MeshInstance3D = $MeshInstance3D
@onready var collision_node: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	add_to_group("slam_targets")


func on_ground_slam(_origin: Vector3, _radius: float) -> void:
	if _broken:
		return
	_broken = true
	collision_node.set_deferred("disabled", true)
	SoundFX.play("rock_break", -3.0)
	JuiceFX.hit_stop(self, 0.042)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 1.3, 0.0), "HANCUR!", Color(1.0, 0.68, 0.25, 1.0), 38)
	_spawn_debris_burst()

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(mesh_node, "scale", Vector3(1.25, 0.1, 1.25), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(mesh_node, "position:y", mesh_node.position.y - 0.6, 0.18)
	tween.chain().tween_callback(queue_free)


func _spawn_debris_burst() -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	var debris := GPUParticles3D.new()
	debris.position = global_position
	debris.amount = 18
	debris.lifetime = 0.65
	debris.one_shot = true
	debris.explosiveness = 0.95

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(0.6, 0.6, 0.6)
	proc.direction = Vector3(0.0, 1.0, 0.0)
	proc.spread = 75.0
	proc.initial_velocity_min = 3.2
	proc.initial_velocity_max = 6.5
	proc.gravity = Vector3(0.0, -14.0, 0.0)
	proc.scale_min = 0.5
	proc.scale_max = 1.2
	debris.process_material = proc

	var m := BoxMesh.new()
	m.size = Vector3(0.24, 0.24, 0.24)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.38, 0.34, 1.0)
	mat.roughness = 0.9
	m.material = mat
	debris.draw_pass_1 = m

	parent_node.add_child(debris)
	debris.emitting = true
	parent_node.get_tree().create_timer(1.0).timeout.connect(func():
		if is_instance_valid(debris):
			debris.queue_free()
	)
