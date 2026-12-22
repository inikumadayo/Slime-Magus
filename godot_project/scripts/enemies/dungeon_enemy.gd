extends CharacterBody3D
class_name DungeonEnemy

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const JuiceFX = preload("res://scripts/effects/juice_fx.gd")
const HeartDropScript = preload("res://scripts/interactables/heart_drop.gd")

## Fase 4: AI Musuh Aktif untuk Ruangan 3 (Imp & Penjaga Perisai).
## Mendukung deteksi pemain, mengejar dengan animasi memantul, telegraph serangan,
## knockback saat terkena hit, serta mekanik pecah perisai oleh Stone Slime Ground Slam.

signal defeated(enemy: DungeonEnemy)

enum EnemyType { IMP, SHIELD_GUARD }
enum AIState { IDLE, CHASE, TELEGRAPH, ATTACK, RECOVER, STUNNED, DEAD }

@export var enemy_type: EnemyType = EnemyType.IMP
@export var max_hp: int = 3
@export var has_shield: bool = false
@export var move_speed: float = 3.2
@export var aggro_range: float = 11.5
@export var attack_range: float = 2.0
@export var lunge_speed: float = 9.5

var current_hp: int = 3
var state: AIState = AIState.IDLE
var _state_timer: float = 0.0
var _bob_time: float = 0.0
var _attack_dir: Vector3 = Vector3.FORWARD
var _did_hit_this_attack: bool = false
var _knockback_vel: Vector3 = Vector3.ZERO
var _player: Player = null
var _skel_anim: Node = null

@onready var visual_root: Node3D = $VisualRoot
@onready var body_mesh: MeshInstance3D = $VisualRoot/BodyMesh
@onready var shield_mesh: MeshInstance3D = get_node_or_null("VisualRoot/ShieldMesh")
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var status_label: Label3D = get_node_or_null("StatusLabel")


func _ready() -> void:
	current_hp = max_hp
	if enemy_type == EnemyType.SHIELD_GUARD:
		has_shield = true
		move_speed = 2.15
		attack_range = 2.3
		lunge_speed = 6.5

	add_to_group("enemies")
	add_to_group("magic_targets")
	add_to_group("bomb_targets")
	add_to_group("slam_targets")
	_update_visual()


func bind_skeleton_animator(anim: Node) -> void:
	_skel_anim = anim
	if _skel_anim and _skel_anim.has_method("play_loop"):
		_skel_anim.call("play_loop", "Melee_Blocking" if has_shield else "Idle_A", 1.0, 0.1)


func _physics_process(delta: float) -> void:
	if state == AIState.DEAD:
		return

	if _player == null or not is_instance_valid(_player):
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			_player = players[0] as Player
		else:
			return

	# Gravitasi
	if not is_on_floor():
		velocity.y -= 24.0 * delta
	elif velocity.y < 0.0:
		velocity.y = -0.5

	# Kurangi knockback secara halus
	_knockback_vel = _knockback_vel.move_toward(Vector3.ZERO, 22.0 * delta)

	var to_player := _player.global_position - global_position
	var flat_to_player := Vector3(to_player.x, 0.0, to_player.z)
	var dist := flat_to_player.length()

	match state:
		AIState.IDLE:
			velocity.x = _knockback_vel.x
			velocity.z = _knockback_vel.z
			if _skel_anim:
				_skel_anim.call("play_loop", "Melee_Blocking" if has_shield else "Idle_A", 1.0, 0.18)
			if dist <= aggro_range and _player.current_hp > 0:
				state = AIState.CHASE

		AIState.CHASE:
			if dist > aggro_range * 1.45 or _player.current_hp <= 0:
				state = AIState.IDLE
			elif dist <= attack_range:
				_enter_telegraph(flat_to_player.normalized())
			else:
				var dir := flat_to_player.normalized()
				velocity.x = dir.x * move_speed + _knockback_vel.x
				velocity.z = dir.z * move_speed + _knockback_vel.z
				_face_direction(dir, delta)
				if _skel_anim:
					visual_root.position.y = 0.0
					if has_shield:
						_skel_anim.call("play_loop", "Walking_A", 1.25, 0.16)
					else:
						_skel_anim.call("play_loop", "Running_A", 1.15, 0.14)
				else:
					_bob_time += delta * (11.0 if enemy_type == EnemyType.IMP else 7.0)
					visual_root.position.y = abs(sin(_bob_time)) * 0.16

		AIState.TELEGRAPH:
			velocity.x = _knockback_vel.x
			velocity.z = _knockback_vel.z
			_face_direction(_attack_dir, delta)
			_state_timer -= delta
			# Efek ancang-ancang (anticipation) memipih & bergetar
			var shake := sin(_state_timer * 45.0) * 0.06
			visual_root.position.x = shake
			visual_root.scale = Vector3(1.18, 0.82, 1.18)
			if _state_timer <= 0.0:
				visual_root.position.x = 0.0
				_enter_attack()

		AIState.ATTACK:
			_state_timer -= delta
			velocity.x = _attack_dir.x * lunge_speed
			velocity.z = _attack_dir.z * lunge_speed
			visual_root.scale = Vector3(0.86, 1.15, 1.2)

			# Cek kena pemain saat menerjang
			if not _did_hit_this_attack and dist <= 1.35:
				_did_hit_this_attack = true
				_player.take_damage(1)

			if _state_timer <= 0.0:
				state = AIState.RECOVER
				_state_timer = 0.85 if enemy_type == EnemyType.IMP else 1.25
				visual_root.scale = Vector3.ONE

		AIState.RECOVER:
			velocity.x = move_toward(velocity.x, _knockback_vel.x, 18.0 * delta)
			velocity.z = move_toward(velocity.z, _knockback_vel.z, 18.0 * delta)
			visual_root.position.y = lerp(visual_root.position.y, 0.0, 10.0 * delta)
			if _skel_anim:
				_skel_anim.call("play_loop", "Melee_Blocking" if has_shield else "Idle_A", 1.0, 0.18)
			_state_timer -= delta
			if _state_timer <= 0.0:
				state = AIState.CHASE

		AIState.STUNNED:
			velocity.x = _knockback_vel.x
			velocity.z = _knockback_vel.z
			_state_timer -= delta
			visual_root.rotation.z = sin(_state_timer * 18.0) * 0.24
			if _state_timer <= 0.0:
				visual_root.rotation.z = 0.0
				state = AIState.CHASE

	move_and_slide()


func _enter_telegraph(dir: Vector3) -> void:
	state = AIState.TELEGRAPH
	_attack_dir = dir if dir.length() > 0.01 else Vector3.FORWARD
	_state_timer = 0.48 if enemy_type == EnemyType.IMP else 0.65
	_flash_hit(Color(1.0, 0.65, 0.15), 0.35)
	if _skel_anim:
		_skel_anim.call("play_loop", "Idle_B", 1.4, 0.08)


func _enter_attack() -> void:
	state = AIState.ATTACK
	_did_hit_this_attack = false
	_state_timer = 0.28 if enemy_type == EnemyType.IMP else 0.34
	if _skel_anim:
		var atk_anim := "Melee_Block_Attack" if has_shield else "Melee_1H_Attack_Slice_Diagonal"
		_skel_anim.call("play_one_shot", atk_anim, 1.35, 0.06, 0.45)


func _face_direction(dir: Vector3, delta: float) -> void:
	var target_yaw := atan2(dir.x, dir.z)
	visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, 10.0 * delta)


# ==============================================================================
# INTERAKSI SERANGAN PIP (MAGIC / SLAM / BOMB)
# ==============================================================================

func on_ground_slam(origin: Vector3, _radius: float) -> void:
	if state == AIState.DEAD:
		return
	var push := global_position - origin
	push.y = 0.0
	_knockback_vel = push.normalized() * 8.5

	if has_shield:
		has_shield = false
		state = AIState.STUNNED
		_state_timer = 2.6
		SoundFX.play("shield_break", -3.0)
		JuiceFX.hit_stop(self, 0.055)
		JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 1.8, 0.0), "PERISAI PECAH!", Color(1.0, 0.86, 0.26, 1.0), 40)
		if _skel_anim:
			_skel_anim.call("play_one_shot", "Hit_B", 0.9, 0.06, 0.9)
		_flash_hit(Color(1.0, 0.82, 0.25), 0.22)
		_notify_player("Perisai hancur & Penjaga pusing! Serang cepat pakai Jelly Mage [1]!")
		_update_visual()
	else:
		_take_damage(1, origin)


func on_magic_hit(origin: Vector3, _dir: Vector3) -> void:
	if state == AIState.DEAD:
		return
	if has_shield:
		_bounce_visual()
		JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 1.6, 0.0), "BLOK!", Color(0.9, 0.86, 0.72, 1.0), 32)
		if _skel_anim:
			_skel_anim.call("play_one_shot", "Melee_Block_Hit", 1.2, 0.05, 0.35)
		_notify_player("Terhalang Perisai! Pecahkan dulu pakai Stone Slime [2] Ground Slam!")
		return
	_take_damage(1, origin)


func on_bomb_hit(origin: Vector3) -> void:
	if state == AIState.DEAD:
		return
	has_shield = false
	state = AIState.STUNNED
	_state_timer = 1.8
	_take_damage(2, origin)


func _take_damage(amount: int, origin: Vector3) -> void:
	current_hp -= amount
	var push := global_position - origin
	push.y = 0.0
	if push.length() > 0.01:
		_knockback_vel = push.normalized() * 7.5

	_flash_hit(Color(1.0, 0.95, 0.95), 0.14)
	_bounce_visual()
	SoundFX.play("hit", -5.0)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 1.5, 0.0), "-%d" % amount, Color(1.0, 0.42, 0.42, 1.0), 36)
	if _skel_anim and current_hp > 0:
		_skel_anim.call("play_one_shot", "Hit_A", 1.25, 0.05, 0.35)

	if current_hp <= 0:
		_die()
	else:
		_update_visual()


func _die() -> void:
	state = AIState.DEAD
	collision_shape.set_deferred("disabled", true)
	# Upgrade #10: Jatuhkan Kristal Hati Pemulih (+1 HP) di posisi Skeleton kalah!
	var parent_zone := get_parent()
	if parent_zone:
		var heart := HeartDropScript.new()
		parent_zone.add_child(heart)
		heart.global_position = Vector3(global_position.x, global_position.y - 0.15, global_position.z)
	if status_label:
		status_label.visible = false
	JuiceFX.hit_stop(self, 0.045)
	defeated.emit(self)

	if _skel_anim:
		var death_anim := "Death_B" if enemy_type == EnemyType.SHIELD_GUARD else "Death_A"
		_skel_anim.call("play_death", death_anim, 1.15)
		await get_tree().create_timer(0.95).timeout
		if not is_instance_valid(self):
			return

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(visual_root, "scale", Vector3(1.15, 0.05, 1.15), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)


func _bounce_visual() -> void:
	var tween := create_tween()
	tween.tween_property(visual_root, "scale", Vector3(1.24, 0.76, 1.24), 0.08)
	tween.tween_property(visual_root, "scale", Vector3.ONE, 0.14)


func _collect_flash_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	if node == shield_mesh:
		return
	if node is MeshInstance3D and node.visible and node.mesh != null:
		out.append(node)
	for child in node.get_children():
		_collect_flash_meshes(child, out)


func _flash_hit(color: Color, duration: float) -> void:
	var meshes: Array[MeshInstance3D] = []
	if visual_root:
		_collect_flash_meshes(visual_root, meshes)
	if meshes.is_empty():
		return

	var flash := StandardMaterial3D.new()
	flash.albedo_color = color
	flash.emission_enabled = true
	flash.emission = color
	flash.emission_energy_multiplier = 1.6

	var orig_overlays: Array[Material] = []
	for m in meshes:
		orig_overlays.append(m.material_overlay)
		m.material_overlay = flash

	await get_tree().create_timer(duration).timeout
	for i in range(meshes.size()):
		if is_instance_valid(meshes[i]):
			meshes[i].material_overlay = orig_overlays[i]


func _update_visual() -> void:
	if shield_mesh:
		shield_mesh.visible = has_shield
	if status_label:
		if has_shield:
			status_label.text = "PERISAI BATU\n(Pecahkan: Stone Slam)"
		else:
			status_label.text = "HP: %d/%d" % [max(0, current_hp), max_hp]


func _notify_player(msg: String) -> void:
	if _player and _player.has_signal("feedback_message"):
		_player.feedback_message.emit(msg)
