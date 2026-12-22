extends CharacterBody3D
class_name IronDreadKnight

## Tahap 3 Ekspansi A & B: Boss Stage 1-2 — IRON DREAD KNIGHT!
## Mekanik Unik:
## - Armor Besi Depan kebal terhadap sihir biasa saat berdiri tegak.
## - Membidik jalur merah di lantai lalu MENYERUDUK cepat (15.5 m/s)!
## - Pancing serudukannya menabrak salah satu dari 4 Pilar Batu Arena -> PUSING 4,2 detik!
## - Atau retakkan pertahanannya secara langsung dengan Stone Slime [2] Ground Slam!
## - Saat PUSING, seluruh serangan (Combo Jelly, Arcane Bolt, Slam, Ultimate [F]) masuk damage penuh!

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const Arch = preload("res://scripts/levels/stylized_architecture.gd")
const JuiceFX = preload("res://scripts/effects/juice_fx.gd")
const SkelAnimatorScript = preload("res://scripts/enemies/kaykit_skeleton_animator.gd")

const SKELETON_PATH := "res://assets/models/kaykit_skeletons/"

signal boss_activated(boss_name: String, current_hp: int, max_hp: int)
signal boss_hp_changed(current_hp: int, max_hp: int)
signal boss_phase_changed(hint_text: String, hint_color: Color)
signal boss_defeated

enum State { SLEEPING, STALKING, TELEGRAPH, CHARGING, STUNNED, DEFEATED }

const MAX_HP: int = 9

var current_hp: int = MAX_HP
var state: State = State.SLEEPING
var pillar_positions: Array[Vector3] = []

var _phase2_enraged: bool = false
var _charges_left: int = 1
var _aura_light: OmniLight3D = null
var _timer: float = 1.6
var _charge_dir: Vector3 = Vector3.FORWARD
var _charge_hit_player: bool = false
var _visual_root: Node3D = null
var _charge_lane: MeshInstance3D = null
var _stun_ring: MeshInstance3D = null
var _label: Label3D = null
var _skel_anim: Node = null
var _col: CollisionShape3D = null
var _time: float = 0.0


func _ready() -> void:
	current_hp = MAX_HP
	collision_layer = 16
	collision_mask = 3
	add_to_group("magic_targets")
	add_to_group("slam_targets")
	add_to_group("bomb_targets")

	_col = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.95
	cap.height = 2.6
	_col.shape = cap
	_col.position.y = 1.3
	add_child(_col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	# Model KayKit Skeleton Warrior raksasa (1.65x) + Pedang & Perisai Besar!
	var skel_scene := load(SKELETON_PATH + "Skeleton_Warrior.glb") as PackedScene
	if skel_scene:
		var skel := skel_scene.instantiate() as Node3D
		skel.scale = Vector3(1.65, 1.65, 1.65)
		_visual_root.add_child(skel)
		_skel_anim = SkelAnimatorScript.new()
		_skel_anim.name = "SkeletonAnimator"
		skel.add_child(_skel_anim)
		if _skel_anim.call("setup_for_model", skel):
			_skel_anim.call("attach_to_hand", SKELETON_PATH + "Skeleton_Blade.gltf", "handslot.r", Vector3.ZERO, Vector3.ZERO, Vector3(1.2, 1.2, 1.2))
			_skel_anim.call("attach_to_hand", SKELETON_PATH + "Skeleton_Shield_Large_A.gltf", "handslot.l", Vector3.ZERO, Vector3.ZERO, Vector3(1.25, 1.25, 1.25))
			_skel_anim.call("play_loop", "Melee_Blocking", 0.9, 0.1)

	_aura_light = OmniLight3D.new()
	_aura_light.position = Vector3(0.0, 1.9, 0.0)
	_aura_light.light_color = Color(1.0, 0.25, 0.22, 1.0)
	_aura_light.light_energy = 2.0
	_aura_light.omni_range = 8.0
	_visual_root.add_child(_aura_light)

	# Jalur merah peringatan serudukan (Charge Telegraph Lane)
	var lane_mat := StandardMaterial3D.new()
	lane_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lane_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lane_mat.albedo_color = Color(1.0, 0.16, 0.22, 0.45)
	var lane_mesh := BoxMesh.new()
	lane_mesh.size = Vector3(2.2, 0.05, 13.5)
	lane_mesh.material = lane_mat
	_charge_lane = MeshInstance3D.new()
	_charge_lane.mesh = lane_mesh
	_charge_lane.visible = false
	add_child(_charge_lane)

	# Cincin bintang kuning berputar di atas kepala saat PUSING!
	var stun_mat := StandardMaterial3D.new()
	stun_mat.albedo_color = Color(1.0, 0.9, 0.25, 1.0)
	stun_mat.emission_enabled = true
	stun_mat.emission = Color(1.0, 0.85, 0.2, 1.0)
	stun_mat.emission_energy_multiplier = 2.4
	var stun_mesh := TorusMesh.new()
	stun_mesh.inner_radius = 0.65
	stun_mesh.outer_radius = 0.85
	stun_mesh.material = stun_mat
	_stun_ring = MeshInstance3D.new()
	_stun_ring.mesh = stun_mesh
	_stun_ring.position.y = 3.55
	_stun_ring.visible = false
	add_child(_stun_ring)

	_label = Label3D.new()
	_label.position = Vector3(0.0, 4.15, 0.0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 28
	_label.outline_size = 7
	_label.text = "IRON DREAD KNIGHT\n[ARMOR BESI AKTIF]"
	_label.modulate = Color(1.0, 0.55, 0.42, 1.0)
	add_child(_label)


func activate_boss() -> void:
	if state != State.SLEEPING:
		return
	state = State.STALKING
	_timer = 2.2
	boss_activated.emit("IRON DREAD KNIGHT", current_hp, MAX_HP)
	_emit_armor_hint()
	if _skel_anim:
		_skel_anim.call("play_loop", "Walking_A", 1.0, 0.15)


func _emit_armor_hint() -> void:
	boss_phase_changed.emit("ARMOR BESI AKTIF • Pancing serudukan menabrak Pilar Batu atau Stone Slam [2]!", Color(1.0, 0.86, 0.38, 1.0))
	if _label:
		_label.text = "IRON DREAD KNIGHT [ARMOR]\nPancing ke Pilar / Stone Slam [2]"
		_label.modulate = Color(1.0, 0.58, 0.42, 1.0)


func _emit_stun_hint() -> void:
	boss_phase_changed.emit("KSATRIA PUSING! • Armor Terbuka — Serang Bebas Sekarang [Spasi] / [F]!", Color(0.38, 0.96, 1.0, 1.0))
	if _label:
		_label.text = "KSATRIA PUSING! ★\nSERANG BEBAS SEKARANG!"
		_label.modulate = Color(0.38, 0.98, 1.0, 1.0)


func _physics_process(delta: float) -> void:
	_time += delta
	if state == State.DEFEATED or state == State.SLEEPING:
		return

	if not is_on_floor():
		velocity.y -= 24.0 * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p := players[0] as Player
	if p == null or p.current_hp <= 0 or p._cinematic_locked:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	var to_p: Vector3 = p.global_position - global_position
	var flat_dist: float = Vector2(to_p.x, to_p.z).length()
	var dir_to_p := Vector3(to_p.x, 0.0, to_p.z).normalized()

	match state:
		State.STALKING:
			_charge_lane.visible = false
			_stun_ring.visible = false
			_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, atan2(dir_to_p.x, dir_to_p.z), 6.5 * delta)
			var stalk_spd := 4.6 if _phase2_enraged else 3.8
			velocity.x = dir_to_p.x * stalk_spd
			velocity.z = dir_to_p.z * stalk_spd
			_timer -= delta
			if _timer <= 0.0:
				_charges_left = 2 if _phase2_enraged else 1
				_begin_telegraph(dir_to_p)

		State.TELEGRAPH:
			velocity.x = 0.0
			velocity.z = 0.0
			_timer -= delta
			if _timer > 0.38:
				_charge_dir = _charge_dir.lerp(dir_to_p, clampf(delta * 4.5, 0.0, 1.0)).normalized()
			_visual_root.rotation.y = atan2(_charge_dir.x, _charge_dir.z)
			_charge_lane.visible = true
			_charge_lane.position = _charge_dir * 6.75 + Vector3(0.0, 0.08, 0.0)
			_charge_lane.rotation.y = atan2(_charge_dir.x, _charge_dir.z)
			if _timer <= 0.0:
				_begin_charge()

		State.CHARGING:
			_charge_lane.visible = false
			var chg_spd := 21.0 if _phase2_enraged else 18.5
			velocity.x = _charge_dir.x * chg_spd
			velocity.z = _charge_dir.z * chg_spd
			_timer -= delta

			# Cek menabrak Pip saat menyeruduk
			if not _charge_hit_player and flat_dist <= 1.65 and abs(to_p.y) < 1.8:
				_charge_hit_player = true
				if not p.is_invulnerable():
					p.take_damage(1)
					p.feedback_message.emit("Kena Serudukan Besi! Hindari jalur merah pakai Wisp Dash [3]!")

			# Cek menabrak salah satu dari 4 Pilar Batu Arena -> PUSING!
			var hit_pillar := false
			for ppos in pillar_positions:
				if Vector2(global_position.x - ppos.x, global_position.z - ppos.z).length() <= 2.15:
					hit_pillar = true
					break

			move_and_slide()
			if hit_pillar or get_slide_collision_count() > 0:
				_charges_left = 0
				_enter_stunned("TABRAK PILAR! PUSING!" if hit_pillar else "BENTURAN! PUSING!", 3.6 if hit_pillar else 2.2)
				return
			if _timer <= 0.0:
				_charges_left -= 1
				if _phase2_enraged:
					_spawn_iron_shockwave()
				if _charges_left > 0:
					_begin_telegraph(dir_to_p)
					return
				state = State.STALKING
				_timer = 1.35 if _phase2_enraged else 1.65
				if _skel_anim:
					_skel_anim.call("play_loop", "Walking_A", 1.15 if _phase2_enraged else 1.0, 0.15)
			return

		State.STUNNED:
			velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
			_stun_ring.visible = true
			_stun_ring.rotation.y += delta * 6.5
			_visual_root.rotation.z = sin(_time * 8.0) * 0.12
			_timer -= delta
			if _timer <= 0.0:
				_visual_root.rotation.z = 0.0
				_stun_ring.visible = false
				_spawn_iron_shockwave()
				state = State.STALKING
				_timer = 1.35 if _phase2_enraged else 1.55
				_emit_armor_hint()
				if _skel_anim:
					_skel_anim.call("play_loop", "Walking_A", 1.15 if _phase2_enraged else 1.0, 0.15)

	move_and_slide()


func _begin_telegraph(dir: Vector3) -> void:
	state = State.TELEGRAPH
	_charge_dir = dir
	_timer = 0.72 if _phase2_enraged else 0.85
	SoundFX.play("ui_click", -3.0)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 3.6, 0.0), "SERUDUKAN GANDA!" if _phase2_enraged else "SERUDUKAN BESI!", Color(1.0, 0.3, 0.25, 1.0), 38)
	if _skel_anim:
		_skel_anim.call("play_loop", "Melee_Blocking", 1.35, 0.1)


func _spawn_iron_shockwave() -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	SoundFX.play("slam", -3.0)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.82
	tm.outer_radius = 1.0
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.22, 0.18, 0.86)
	tm.material = mat
	ring.mesh = tm
	parent_node.add_child(ring)
	ring.global_position = Vector3(global_position.x, global_position.y + 0.18, global_position.z)

	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(9.5, 0.4, 9.5), 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.85)
	tw.chain().tween_callback(ring.queue_free)

	var hit_done := false
	for step_i in range(1, 9):
		await get_tree().create_timer(0.095).timeout
		if not is_instance_valid(self) or not is_instance_valid(ring) or hit_done or state == State.DEFEATED:
			return
		var cur_r := ring.scale.x
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			var p := players[0] as Player
			if p and not p.is_invulnerable() and p.current_hp > 0:
				var fd := Vector2(p.global_position.x - ring.global_position.x, p.global_position.z - ring.global_position.z).length()
				if abs(fd - cur_r) <= 0.95 and abs(p.global_position.y - ring.global_position.y) < 1.15:
					hit_done = true
					p.take_damage(1)
					p.feedback_message.emit("Kena Gelombang Besi! Dash [3] melewati cincin merah!")


func _begin_charge() -> void:
	state = State.CHARGING
	_charge_hit_player = false
	_timer = 1.05
	SoundFX.play("dash", -2.0)
	if _skel_anim:
		_skel_anim.call("play_loop", "Running_A", 1.55, 0.08)


func _enter_stunned(callout: String, duration: float) -> void:
	state = State.STUNNED
	_timer = duration
	_charge_lane.visible = false
	velocity = -_charge_dir * 3.0
	SoundFX.play("shield_break", -2.0)
	JuiceFX.hit_stop(self, 0.065)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 3.6, 0.0), callout, Color(1.0, 0.88, 0.28, 1.0), 42)
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0].has_signal("camera_shake_requested"):
		players[0].camera_shake_requested.emit(0.42)
	if _skel_anim:
		_skel_anim.call("play_loop", "Idle_B", 0.65, 0.12)
		_skel_anim.call("play_one_shot", "Hit_B", 0.9, 0.05, 0.8)
	_emit_stun_hint()


func on_ground_slam(origin: Vector3, _radius: float) -> void:
	if state == State.DEFEATED:
		return
	if state == State.SLEEPING:
		activate_boss()
	if state != State.STUNNED:
		_enter_stunned("ARMOR RETAK! PUSING!", 3.8)
		_take_damage(1, origin)
	else:
		_take_damage(2, origin)


func on_bomb_hit(origin: Vector3) -> void:
	if state == State.DEFEATED:
		return
	if state != State.STUNNED:
		_enter_stunned("ARMOR HANCUR!", 3.8)
	_take_damage(2, origin)


func on_magic_hit(origin: Vector3, _dir: Vector3) -> void:
	if state == State.DEFEATED:
		return
	if state == State.SLEEPING:
		activate_boss()
	if state != State.STUNNED:
		SoundFX.play("ui_click", -3.0)
		JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 3.4, 0.0), "ARMOR BESI!\nPANCING KE PILAR / SLAM [2]", Color(1.0, 0.78, 0.28, 1.0), 32)
		if _skel_anim:
			_skel_anim.call("play_one_shot", "Melee_Block_Hit", 1.1, 0.05, 0.35)
		return
	_take_damage(1, origin)


func _take_damage(amount: int, _origin: Vector3) -> void:
	current_hp = maxi(0, current_hp - amount)
	boss_hp_changed.emit(current_hp, MAX_HP)
	SoundFX.play("hit", -3.0)
	JuiceFX.hit_stop(self, 0.045)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 3.2, 0.0), "-%d HP!" % amount, Color(1.0, 0.38, 0.42, 1.0), 44)
	if _skel_anim and current_hp > 0:
		_skel_anim.call("play_one_shot", "Hit_A", 1.15, 0.05, 0.35)
	if current_hp <= 5 and current_hp > 0 and not _phase2_enraged:
		_trigger_phase2_enrage()
	if current_hp <= 0:
		_defeat_boss()


func _trigger_phase2_enrage() -> void:
	_phase2_enraged = true
	if _aura_light:
		_aura_light.light_energy = 3.4
	SoundFX.play("explode", -4.0)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 3.9, 0.0), "AMUKAN KSATRIA BESI! FASE 2!", Color(1.0, 0.28, 0.24, 1.0), 42)
	boss_phase_changed.emit("FASE 2 • AMUKAN GANDA! Kalahkan bantuan Skeleton & hindari Serudukan Ganda!", Color(1.0, 0.36, 0.32, 1.0))
	var parent_node := get_parent()
	if parent_node:
		Arch.spawn_dungeon_enemy(parent_node, Vector3(-6.5, 0.85, -64.5), false, 2, 3.6, 10.5)
		Arch.spawn_dungeon_enemy(parent_node, Vector3(6.5, 0.85, -64.5), false, 2, 3.6, 10.5)


func _defeat_boss() -> void:
	state = State.DEFEATED
	_charge_lane.visible = false
	_stun_ring.visible = false
	if _col:
		_col.set_deferred("disabled", true)
	if _label:
		_label.visible = false
	SoundFX.play("explode", -2.0)
	JuiceFX.hit_stop(self, 0.08)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 3.6, 0.0), "IRON DREAD KNIGHT KALAH!", Color(1.0, 0.88, 0.3, 1.0), 48)
	boss_defeated.emit()

	if _skel_anim:
		_skel_anim.call("play_death", "Death_B", 0.95)
		await get_tree().create_timer(1.2).timeout
		if not is_instance_valid(self):
			return
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(1.2, 0.05, 1.2), 0.32)
	tw.tween_callback(queue_free)
