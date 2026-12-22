extends Area3D
class_name StarPiece

## Upgrade #4: Kolektibel Rahasia "Star Piece" ala Guardian Tales (3 per Dungeon)!
## Berputar melayang dengan cahaya emas; memicu kilau partikel, callout 3D, & ekspresi senang Pip.

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const JuiceFX = preload("res://scripts/effects/juice_fx.gd")

signal collected(piece: StarPiece)

@export var star_title: String = "Star Piece"

var _is_collected: bool = false
var _time: float = 0.0
var _visual_root: Node3D = null
var _base_y: float = 0.0


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2
	add_to_group("star_pieces")
	_build_star_visual()
	body_entered.connect(_on_body_entered)


func _build_star_visual() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "StarVisual"
	add_child(_visual_root)

	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color(1.0, 0.86, 0.24, 1.0)
	gold_mat.metallic = 0.4
	gold_mat.roughness = 0.2
	gold_mat.emission_enabled = true
	gold_mat.emission = Color(1.0, 0.78, 0.16, 1.0)
	gold_mat.emission_energy_multiplier = 1.9

	# Dua kristal prisma berpotongan membentuk bintang berlian berkilau
	var prism_a := PrismMesh.new()
	prism_a.size = Vector3(0.55, 0.78, 0.55)
	prism_a.material = gold_mat
	var m1 := MeshInstance3D.new()
	m1.mesh = prism_a
	m1.position.y = 0.12
	_visual_root.add_child(m1)

	var m2 := MeshInstance3D.new()
	m2.mesh = prism_a
	m2.position.y = -0.12
	m2.rotation_degrees = Vector3(180.0, 45.0, 0.0)
	_visual_root.add_child(m2)

	# Cincin halo tipis miring
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.48
	ring_mesh.outer_radius = 0.54
	ring_mesh.rings = 20
	ring_mesh.ring_segments = 8
	var ring_mat := StandardMaterial3D.new()
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_color = Color(1.0, 0.94, 0.55, 0.72)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(1.0, 0.88, 0.4, 1.0)
	ring_mat.emission_energy_multiplier = 1.5
	ring_mesh.material = ring_mat
	var ring_inst := MeshInstance3D.new()
	ring_inst.mesh = ring_mesh
	ring_inst.rotation_degrees = Vector3(28.0, 0.0, 18.0)
	_visual_root.add_child(ring_inst)

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.84, 0.28, 1.0)
	light.light_energy = 1.85
	light.omni_range = 5.5
	light.shadow_enabled = false
	_visual_root.add_child(light)


func _process(delta: float) -> void:
	if _is_collected or _visual_root == null:
		return
	_time += delta
	_visual_root.rotation.y += delta * 2.2
	_visual_root.position.y = _base_y + sin(_time * 3.0) * 0.14

	# Fallback jarak horizontal agar Star Piece selalu terambil mulus di semua stage!
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Player:
		var p := players[0] as Player
		var flat_d: float = Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
		var dy: float = abs(p.global_position.y - global_position.y)
		if flat_d <= 1.3 and dy <= 1.7:
			_collect(p)


func _on_body_entered(body: Node3D) -> void:
	if _is_collected:
		return
	if body.is_in_group("player"):
		_collect(body)


func _collect(player: Node3D) -> void:
	_is_collected = true
	monitoring = false
	SoundFX.play("heal", -3.0)
	SoundFX.play("transform", -5.0)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 0.9, 0.0), "★ STAR PIECE!", Color(1.0, 0.9, 0.28, 1.0), 42)
	_spawn_collect_burst()

	if player is Player:
		var p: Player = player as Player
		if p.face_controller:
			p.face_controller.trigger_expression(FaceController.Mood.HAPPY, 0.9)

	collected.emit(self)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_visual_root, "position:y", 1.35, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_visual_root, "scale", Vector3(0.05, 0.05, 0.05), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(_visual_root, "rotation:y", _visual_root.rotation.y + TAU * 2.0, 0.35)
	tween.chain().tween_callback(queue_free)


func _spawn_collect_burst() -> void:
	var host := get_tree().current_scene
	if host == null:
		return
	var burst := GPUParticles3D.new()
	burst.global_position = global_position
	burst.amount = 22
	burst.lifetime = 0.75
	burst.one_shot = true
	burst.explosiveness = 0.92

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	proc.emission_sphere_radius = 0.25
	proc.direction = Vector3(0.0, 1.0, 0.0)
	proc.spread = 180.0
	proc.initial_velocity_min = 2.4
	proc.initial_velocity_max = 5.0
	proc.gravity = Vector3(0.0, -4.5, 0.0)
	burst.process_material = proc

	var m := SphereMesh.new()
	m.radius = 0.08
	m.height = 0.16
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.9, 0.3, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.82, 0.2, 1.0)
	mat.emission_energy_multiplier = 2.4
	m.material = mat
	burst.draw_pass_1 = m

	host.add_child(burst)
	burst.emitting = true
	host.get_tree().create_timer(1.1).timeout.connect(func():
		if is_instance_valid(burst):
			burst.queue_free()
	)
