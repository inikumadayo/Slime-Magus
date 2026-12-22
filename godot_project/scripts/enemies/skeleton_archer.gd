extends CharacterBody3D
class_name SkeletonArcher

## Tahap 1 Ekspansi B: Musuh Baru — Skeleton Archer (Penembak Jarak Jauh dengan Laser Bidik Merah!)
## Bersembunyi di sisi Arena Penjaga; memunculkan garis bidik merah 0,95 detik sebelum menembakkan panah sihir cepat.

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const JuiceFX = preload("res://scripts/effects/juice_fx.gd")
const SkelAnimatorScript = preload("res://scripts/enemies/kaykit_skeleton_animator.gd")
const HeartDropScript = preload("res://scripts/interactables/heart_drop.gd")

const SKELETON_PATH := "res://assets/models/kaykit_skeletons/"

signal defeated(target: Node)

@export var max_hp: int = 2
@export var detect_range: float = 18.0
@export var aim_duration: float = 0.95
@export var cooldown_duration: float = 2.1

var current_hp: int = 2
var _is_dead: bool = false
var _state: int = 0 # 0=IDLE, 1=AIMING, 2=COOLDOWN
var _timer: float = 1.0
var _aim_dir: Vector3 = Vector3.FORWARD
var _visual_root: Node3D = null
var _laser_beam: MeshInstance3D = null
var _hp_label: Label3D = null
var _skel_anim: Node = null
var _col: CollisionShape3D = null


func _ready() -> void:
	current_hp = max_hp
	collision_layer = 16
	collision_mask = 3
	add_to_group("magic_targets")
	add_to_group("slam_targets")
	add_to_group("bomb_targets")
	add_to_group("zone4_extra_enemies")

	_col = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.48
	cap.height = 1.4
	_col.shape = cap
	_col.position.y = 0.7
	add_child(_col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	# Model KayKit Skeleton Minion + Busur Sihir Merah di tangan kiri!
	var skel_scene := load(SKELETON_PATH + "Skeleton_Minion.glb") as PackedScene
	if skel_scene:
		var skel := skel_scene.instantiate() as Node3D
		skel.scale = Vector3(0.8, 0.8, 0.8)
		_visual_root.add_child(skel)
		_skel_anim = SkelAnimatorScript.new()
		_skel_anim.name = "SkeletonAnimator"
		skel.add_child(_skel_anim)
		if _skel_anim.call("setup_for_model", skel):
			_skel_anim.call("attach_node_to_hand", _build_crimson_bow(), "handslot.l")
			_skel_anim.call("play_loop", "Idle_A", 0.95, 0.1)

	# Garis bidik laser merah (Telegraph sebelum panah dilepas!)
	var beam_mat := StandardMaterial3D.new()
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.albedo_color = Color(1.0, 0.18, 0.24, 0.82)
	var beam_mesh := BoxMesh.new()
	beam_mesh.size = Vector3(0.06, 0.06, 1.0)
	beam_mesh.material = beam_mat
	_laser_beam = MeshInstance3D.new()
	_laser_beam.mesh = beam_mesh
	_laser_beam.visible = false
	add_child(_laser_beam)

	_hp_label = Label3D.new()
	_hp_label.position = Vector3(0.0, 2.05, 0.0)
	_hp_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hp_label.font_size = 24
	_hp_label.outline_size = 6
	_hp_label.modulate = Color(1.0, 0.55, 0.45, 1.0)
	add_child(_hp_label)
	_update_label()


func _build_crimson_bow() -> Node3D:
	var bow := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.12, 0.16, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.2, 0.25, 1.0)
	mat.emission_energy_multiplier = 1.4

	var arc := TorusMesh.new()
	arc.inner_radius = 0.42
	arc.outer_radius = 0.5
	arc.material = mat
	var arc_inst := MeshInstance3D.new()
	arc_inst.mesh = arc
	arc_inst.scale = Vector3(0.55, 1.0, 0.22)
	arc_inst.rotation_degrees = Vector3(0.0, 90.0, 90.0)
	bow.add_child(arc_inst)
	return bow


func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	if not is_on_floor():
		velocity.y -= 24.0 * delta
	else:
		velocity.y = 0.0
	velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	move_and_slide()

	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p := players[0] as Player
	if p == null or p.current_hp <= 0 or p._cinematic_locked:
		_laser_beam.visible = false
		return

	var to_p: Vector3 = p.global_position - global_position
	var flat_dist: float = Vector2(to_p.x, to_p.z).length()
	if flat_dist > detect_range or abs(to_p.y) > 3.0:
		_laser_beam.visible = false
		_state = 0
		return

	var dir := Vector3(to_p.x, 0.0, to_p.z).normalized()
	_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, atan2(dir.x, dir.z), 8.0 * delta)

	match _state:
		0: # IDLE -> Mulai membidik
			_state = 1
			_timer = aim_duration
			_aim_dir = dir
			if _skel_anim:
				_skel_anim.call("play_loop", "Ranged_Bow_Aiming_Idle", 1.0, 0.12)
		1: # AIMING dengan garis laser merah!
			_timer -= delta
			# Ikuti Pip selama 70% awal, lalu kunci arah di 30% akhir agar bisa di-dash!
			if _timer > aim_duration * 0.3:
				_aim_dir = _aim_dir.lerp(dir, clampf(delta * 5.0, 0.0, 1.0)).normalized()
			_update_laser_beam(minf(flat_dist + 2.5, 16.0))
			if _timer <= 0.0:
				_fire_arrow()
				_state = 2
				_timer = cooldown_duration
				_laser_beam.visible = false
		2: # COOLDOWN
			_timer -= delta
			if _timer <= 0.0:
				_state = 0


func _update_laser_beam(beam_len: float) -> void:
	_laser_beam.visible = true
	var yaw := atan2(_aim_dir.x, _aim_dir.z)
	_laser_beam.position = _aim_dir * (beam_len * 0.5) + Vector3(0.0, 1.05, 0.0)
	_laser_beam.rotation.y = yaw
	_laser_beam.scale = Vector3(1.0, 1.0, beam_len)


func _fire_arrow() -> void:
	if _skel_anim:
		_skel_anim.call("play_one_shot", "Ranged_Bow_Release", 1.25, 0.05, 0.45)
	SoundFX.play("throw", -5.0)
	var arrow := BossProjectile.new()
	arrow.collision_layer = 16
	arrow.collision_mask = 3
	arrow.direction = _aim_dir
	arrow.speed = 13.5

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.28, 0.24, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.2, 0.22, 1.0)
	mat.emission_energy_multiplier = 2.6

	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.06
	shaft.bottom_radius = 0.09
	shaft.height = 0.95
	shaft.material = mat
	var m_inst := MeshInstance3D.new()
	m_inst.mesh = shaft
	m_inst.rotation_degrees.x = 90.0
	arrow.add_child(m_inst)

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.28
	col.shape = sph
	arrow.add_child(col)

	var parent_zone := get_parent()
	if parent_zone:
		parent_zone.add_child(arrow)
		arrow.global_position = global_position + _aim_dir * 0.9 + Vector3(0.0, 1.0, 0.0)
		arrow.rotation.y = atan2(_aim_dir.x, _aim_dir.z)


func on_magic_hit(origin: Vector3, _dir: Vector3) -> void:
	_take_damage(1, origin)


func on_ground_slam(origin: Vector3, _radius: float) -> void:
	_take_damage(2, origin)


func on_bomb_hit(origin: Vector3) -> void:
	_take_damage(2, origin)


func _take_damage(amount: int, origin: Vector3) -> void:
	if _is_dead:
		return
	current_hp -= amount
	var push := (global_position - origin)
	push.y = 0.0
	if push.length() > 0.05:
		velocity = push.normalized() * 6.5
	SoundFX.play("hit", -5.0)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 1.9, 0.0), "-%d" % amount, Color(1.0, 0.42, 0.42, 1.0), 34)
	if _skel_anim and current_hp > 0:
		_skel_anim.call("play_one_shot", "Hit_A", 1.2, 0.05, 0.35)
	_update_label()
	if current_hp <= 0:
		_die()


func _update_label() -> void:
	if _hp_label:
		_hp_label.text = "ARCHER (%d/%d)" % [maxi(0, current_hp), max_hp]


func _die() -> void:
	_is_dead = true
	_laser_beam.visible = false
	if _col:
		_col.set_deferred("disabled", true)
	if _hp_label:
		_hp_label.visible = false
	SoundFX.play("explode", -6.0)
	JuiceFX.hit_stop(self, 0.04)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 1.8, 0.0), "ARCHER KALAH!", Color(1.0, 0.85, 0.32, 1.0), 36)

	var parent_zone := get_parent()
	if parent_zone:
		var heart := HeartDropScript.new()
		parent_zone.add_child(heart)
		heart.global_position = Vector3(global_position.x, global_position.y + 0.4, global_position.z)

	defeated.emit(self)

	if _skel_anim:
		_skel_anim.call("play_death", "Death_A", 1.05)
		await get_tree().create_timer(0.95).timeout
		if not is_instance_valid(self):
			return
	queue_free()
