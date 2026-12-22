extends Area3D
class_name WindUpdraft

## Kolom arus angin vertikal. Hanya mengangkat Wisp Slime selama berada di dalam radius kolom
## sampai batas ketinggian max_lift_height (mencegah bug terbang bebas ke ruangan lain).

@export var lift_speed: float = 9.2
@export var column_radius: float = 1.6
@export var max_lift_height: float = 3.2

@onready var wind_particles: GPUParticles3D = $WindParticles


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_setup_wind_particles()


func _on_body_entered(body: Node3D) -> void:
	if body.has_method("enter_updraft"):
		body.enter_updraft(self)


func _on_body_exited(body: Node3D) -> void:
	if body.has_method("exit_updraft"):
		body.exit_updraft(self)


func is_lifting_point(world_pos: Vector3) -> bool:
	var flat_dist := Vector2(world_pos.x - global_position.x, world_pos.z - global_position.z).length()
	var rel_y := world_pos.y - global_position.y
	return flat_dist <= (column_radius + 0.35) and rel_y >= -0.4 and rel_y <= max_lift_height


func _setup_wind_particles() -> void:
	if not wind_particles:
		return
	var proc_mat := ParticleProcessMaterial.new()
	proc_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc_mat.emission_box_extents = Vector3(1.1, 0.15, 1.1)
	proc_mat.direction = Vector3(0.0, 1.0, 0.0)
	proc_mat.spread = 8.0
	proc_mat.initial_velocity_min = 4.5
	proc_mat.initial_velocity_max = 7.0
	proc_mat.gravity = Vector3.ZERO
	wind_particles.process_material = proc_mat
