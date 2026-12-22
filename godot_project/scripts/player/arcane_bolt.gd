extends Node3D
class_name ArcaneBolt

## Upgrade #8: Proyektil Sihir 3D (Arcane Bolt) milik Jelly Mage [1]!
## Melesat lurus ke depan, meninggalkan kilau cahaya, dan meledak saat mengenai musuh/Boss/dinding.

const SoundFX = preload("res://scripts/audio/sound_manager.gd")

var direction: Vector3 = Vector3.FORWARD
var speed: float = 16.5
var max_lifetime: float = 0.95
var is_homing: bool = false
var bolt_color: Color = Color(0.35, 0.96, 1.0, 1.0)
var bolt_scale: float = 1.0
var owner_player: Node = null
var excluded_targets: Array[Node] = []

var _age: float = 0.0
var _trail_timer: float = 0.0
var _orb_mesh: MeshInstance3D = null


func _ready() -> void:
	_build_visual()
	scale = Vector3(bolt_scale, bolt_scale, bolt_scale)


func _build_visual() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = bolt_color
	mat.emission_enabled = true
	mat.emission = bolt_color
	mat.emission_energy_multiplier = 2.8

	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	sphere.material = mat
	_orb_mesh = MeshInstance3D.new()
	_orb_mesh.mesh = sphere
	add_child(_orb_mesh)

	var ring_mat := StandardMaterial3D.new()
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_color = Color(0.75, 0.55, 1.0, 0.72)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(0.65, 0.42, 1.0, 1.0)
	ring_mat.emission_energy_multiplier = 2.0

	var ring := TorusMesh.new()
	ring.inner_radius = 0.22
	ring.outer_radius = 0.32
	ring.material = ring_mat
	var ring_inst := MeshInstance3D.new()
	ring_inst.mesh = ring
	ring_inst.rotation_degrees.x = 90.0
	_orb_mesh.add_child(ring_inst)

	var light := OmniLight3D.new()
	light.light_color = Color(0.32, 0.92, 1.0, 1.0)
	light.light_energy = 1.6
	light.omni_range = 4.2
	add_child(light)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= max_lifetime:
		_impact_and_free()
		return

	# Mode Homing (dipakai Ultimate Starfall Barrage [F]): melengkung mengejar musuh/Boss terdekat!
	if is_homing and _age >= 0.08:
		var nearest: Node3D = null
		var best_d: float = 28.0
		for t in get_tree().get_nodes_in_group("magic_targets"):
			if is_instance_valid(t) and t is Node3D and not excluded_targets.has(t):
				var td: float = global_position.distance_to((t as Node3D).global_position)
				if td < best_d:
					best_d = td
					nearest = t as Node3D
		if nearest != null:
			var desired := (nearest.global_position + Vector3(0.0, 0.35, 0.0) - global_position).normalized()
			direction = direction.lerp(desired, clampf(delta * 9.5, 0.0, 1.0)).normalized()

	var step: Vector3 = direction.normalized() * speed * delta
	var prev_pos: Vector3 = global_position
	var next_pos: Vector3 = prev_pos + step

	# Cek benturan dinding (Layer 1) via raycast cepat
	var space_state := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(prev_pos, next_pos, 1)
	var wall_hit: Dictionary = space_state.intersect_ray(query)
	if not wall_hit.is_empty():
		global_position = wall_hit["position"] as Vector3
		_impact_and_free()
		return

	global_position = next_pos
	if _orb_mesh:
		_orb_mesh.rotation.y += delta * 11.0
		_orb_mesh.rotation.z += delta * 7.0

	# Jejak partikel kecil melayang di belakang bola sihir
	_trail_timer -= delta
	if _trail_timer <= 0.0:
		_trail_timer = 0.045
		_spawn_trail_spark()

	# Cek mengenai target sihir (Musuh / Boss) pakai jarak horizontal XZ
	for node in get_tree().get_nodes_in_group("magic_targets"):
		if not is_instance_valid(node) or not (node is Node3D) or excluded_targets.has(node):
			continue
		var npos: Vector3 = (node as Node3D).global_position
		var flat_d: float = Vector2(npos.x - global_position.x, npos.z - global_position.z).length()
		var dy: float = abs(npos.y - global_position.y)
		var hit_r: float = 1.65 if node is BossCore else 1.05
		if flat_d <= hit_r and dy <= 2.3:
			if node.has_method("on_magic_hit"):
				node.on_magic_hit(global_position, direction)
			if owner_player and is_instance_valid(owner_player) and owner_player.has_method("add_mana"):
				owner_player.call("add_mana", 14.0)
			_impact_and_free()
			return


func _spawn_trail_spark() -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	var spark := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.1
	sm.height = 0.2
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.42, 0.96, 1.0, 0.72)
	mat.emission_enabled = true
	mat.emission = Color(0.32, 0.92, 1.0, 1.0)
	mat.emission_energy_multiplier = 2.0
	sm.material = mat
	spark.mesh = sm
	parent_node.add_child(spark)
	spark.global_position = global_position
	var tw := spark.create_tween()
	tw.set_parallel(true)
	tw.tween_property(spark, "scale", Vector3(0.05, 0.05, 0.05), 0.18)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.18)
	tw.chain().tween_callback(spark.queue_free)


func _impact_and_free() -> void:
	var parent_node := get_parent()
	if parent_node:
		var burst := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.45
		sm.height = 0.9
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.45, 0.98, 1.0, 0.8)
		mat.emission_enabled = true
		mat.emission = Color(0.35, 0.95, 1.0, 1.0)
		mat.emission_energy_multiplier = 2.6
		sm.material = mat
		burst.mesh = sm
		parent_node.add_child(burst)
		burst.global_position = global_position
		burst.scale = Vector3(0.25, 0.25, 0.25)
		var tw := burst.create_tween()
		tw.set_parallel(true)
		tw.tween_property(burst, "scale", Vector3(1.45, 1.45, 1.45), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.18)
		tw.chain().tween_callback(burst.queue_free)
	queue_free()
