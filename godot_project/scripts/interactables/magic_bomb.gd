extends RigidBody3D
class_name MagicBomb

const SoundFX = preload("res://scripts/audio/sound_manager.gd")

## Bom Sihir ala Guardian Tales: bisa diangkat & dilempar oleh Jelly Mage,
## meledak setelah dilempar untuk menghancurkan batu retak atau melukai/stun Boss & Musuh,
## lalu respawn otomatis di posisi awal agar pemain tidak bisa softlock!

@export var fuse_time: float = 1.65
@export var blast_radius: float = 4.6
@export var respawn_delay: float = 2.2

var _spawn_position: Vector3
var _is_carried: bool = false
var _carry_anchor: Node3D = null
var _is_armed: bool = false
var _fuse_timer: float = 0.0
var _flight_time: float = 0.0
var _is_exploded: bool = false
var _original_layer: int = 4
var _original_mask: int = 5
var _tag_label: Label3D = null

@onready var body_mesh: MeshInstance3D = $BodyMesh
@onready var blast_sphere: MeshInstance3D = $BlastSphere


func _ready() -> void:
	add_to_group("pickables")
	_spawn_position = global_position
	_original_layer = collision_layer
	_original_mask = collision_mask
	if blast_sphere:
		blast_sphere.visible = false

	_tag_label = Label3D.new()
	_tag_label.text = "BOM SIHIR [1]+[E]"
	_tag_label.position = Vector3(0.0, 0.95, 0.0)
	_tag_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag_label.font_size = 24
	_tag_label.outline_size = 6
	_tag_label.modulate = Color(1.0, 0.78, 0.3, 1.0)
	add_child(_tag_label)


func _physics_process(delta: float) -> void:
	if _is_carried and is_instance_valid(_carry_anchor):
		global_position = _carry_anchor.global_position
		global_rotation = Vector3.ZERO

	if _is_armed and not _is_exploded:
		_fuse_timer -= delta
		_flight_time += delta
		# Efek kedip cepat menjelang meledak
		var pulse := 1.0 + sin(_fuse_timer * 24.0) * 0.14
		if body_mesh:
			body_mesh.scale = Vector3(pulse, pulse, pulse)

		# Langsung meledak saat menyentuh/mendekati Boss atau musuh agar tidak memantul menjauh!
		if _flight_time >= 0.14:
			for node in get_tree().get_nodes_in_group("bomb_targets"):
				if is_instance_valid(node) and node is Node3D:
					var npos: Vector3 = (node as Node3D).global_position
					var flat_d: float = Vector2(npos.x - global_position.x, npos.z - global_position.z).length()
					var dy: float = abs(npos.y - global_position.y)
					var trigger_r: float = 2.25 if node is BossCore else 1.45
					if flat_d <= trigger_r and dy <= 2.4:
						_explode()
						return

		if _fuse_timer <= 0.0:
			_explode()


func pick_up(anchor: Node3D) -> void:
	if _is_exploded:
		return
	_is_carried = true
	_carry_anchor = anchor
	freeze = true
	collision_layer = 0
	collision_mask = 0
	if _tag_label:
		_tag_label.visible = false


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

	# Mulai sumbu ledak saat dilempar
	if launch_velocity.length() > 1.0:
		_is_armed = true
		_fuse_timer = fuse_time
		_flight_time = 0.0
	elif _tag_label:
		_tag_label.visible = true


func get_prompt_text(player: Player) -> String:
	if _is_exploded:
		return ""
	if player.current_form == Player.Form.JELLY:
		return "[E] Angkat Bom Sihir"
	return "Ubah ke Jelly [1] untuk angkat Bom"


func _explode() -> void:
	_is_exploded = true
	_is_armed = false
	SoundFX.play("explode", -2.0)
	freeze = true
	collision_layer = 0
	collision_mask = 0
	if body_mesh:
		body_mesh.visible = false

	# Visual bola ledakan
	if blast_sphere:
		blast_sphere.visible = true
		blast_sphere.scale = Vector3(0.3, 0.3, 0.3)
		var tween := create_tween()
		tween.tween_property(blast_sphere, "scale", Vector3(blast_radius, blast_radius, blast_radius), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_callback(func(): blast_sphere.visible = false)

	# Beri efek ledakan pada semua target dalam radius horizontal (anti-miss beda ketinggian!)
	var hit_bomb_targets: Array[Node] = []
	for node in get_tree().get_nodes_in_group("bomb_targets"):
		if is_instance_valid(node) and node is Node3D:
			var npos: Vector3 = (node as Node3D).global_position
			var flat_d: float = Vector2(npos.x - global_position.x, npos.z - global_position.z).length()
			var dy: float = abs(npos.y - global_position.y)
			if flat_d <= blast_radius and dy <= 2.8:
				if node.has_method("on_bomb_hit"):
					node.on_bomb_hit(global_position)
					hit_bomb_targets.append(node)

	for node in get_tree().get_nodes_in_group("slam_targets"):
		if is_instance_valid(node) and node is Node3D and not hit_bomb_targets.has(node):
			var npos2: Vector3 = (node as Node3D).global_position
			var flat_d2: float = Vector2(npos2.x - global_position.x, npos2.z - global_position.z).length()
			var dy2: float = abs(npos2.y - global_position.y)
			if flat_d2 <= blast_radius and dy2 <= 2.8:
				if node.has_method("on_ground_slam"):
					node.on_ground_slam(global_position, blast_radius)

	# Getarkan kamera pemain
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var p: Node = players[0]
		if p.has_signal("camera_shake_requested"):
			p.camera_shake_requested.emit(0.42)

	# Respawn bom di posisi awal supaya tidak softlock
	await get_tree().create_timer(respawn_delay).timeout
	_respawn()


func _respawn() -> void:
	_is_exploded = false
	_is_armed = false
	_is_carried = false
	_carry_anchor = null
	global_position = _spawn_position
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	freeze = false
	collision_layer = _original_layer
	collision_mask = _original_mask
	if body_mesh:
		body_mesh.visible = true
		body_mesh.scale = Vector3(0.2, 0.2, 0.2)
		var tween := create_tween()
		tween.tween_property(body_mesh, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _tag_label:
		_tag_label.visible = true
