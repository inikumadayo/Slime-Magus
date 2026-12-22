extends StaticBody3D
class_name LordMalakor

## Tahap 4 Ekspansi A & B: FINAL BOSS — LORD MALAKOR, RAJA SIHIR KRISTAL BEKU! (9 HP, 3 Fase Epik!)
## - FASE 1 (HP 9 -> 6): PERISAI KRISTAL ES -> Pecahkan dengan Stone Slime [2] Ground Slam / Titan Quake [F]!
## - FASE 2 (HP 6 -> 3): KLONING BAYANGAN   -> Kalahkan 2 Kloning Bayangan di kiri & kanan arena untuk menghancurkan tirai kebal Malakor!
## - FASE 3 (HP 3 -> 0): BADAI LASER PUTAR  -> Semua serangan masuk damage penuh sambil menghindari Laser Putar raksasa & Meteor Es pakai Wisp Dash [3]!

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const Arch = preload("res://scripts/levels/stylized_architecture.gd")
const JuiceFX = preload("res://scripts/effects/juice_fx.gd")
const SkelAnimatorScript = preload("res://scripts/enemies/kaykit_skeleton_animator.gd")
const SkeletonArcherScript = preload("res://scripts/enemies/skeleton_archer.gd")

const SKELETON_PATH := "res://assets/models/kaykit_skeletons/"

signal boss_activated(boss_name: String, current_hp: int, max_hp: int)
signal boss_hp_changed(current_hp: int, max_hp: int)
signal boss_phase_changed(hint_text: String, hint_color: Color)
signal boss_defeated

enum Phase { SLEEPING, ICE_SHIELD, SHADOW_CLONES, LASER_STORM, DEFEATED }

const MAX_HP: int = 15

var current_hp: int = MAX_HP
var phase: Phase = Phase.SLEEPING

var _visual_root: Node3D = null
var _ice_shield: MeshInstance3D = null
var _shadow_veil: MeshInstance3D = null
var _laser_pivot: Node3D = null
var _laser_beam: MeshInstance3D = null
var _laser_beam_2: MeshInstance3D = null
var _label: Label3D = null
var _skel_anim: Node = null
var _col: CollisionShape3D = null

var _time: float = 0.0
var _orb_timer: float = 2.0
var _meteor_timer: float = 3.6
var _laser_hit_cd: float = 0.0
var _laser_spin_dir: float = 1.0
var _laser_reversed: bool = false
var _shield_hits_left: int = 2
var _clones_remaining: int = 0
var _p3_hits_since_wave: int = 0


func _ready() -> void:
	current_hp = MAX_HP
	collision_layer = 16
	collision_mask = 0
	add_to_group("magic_targets")
	add_to_group("slam_targets")
	add_to_group("bomb_targets")

	_col = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.1, 3.2, 2.1)
	_col.shape = box
	_col.position.y = 1.6
	add_child(_col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	# Model KayKit Skeleton Mage raksasa (1.8x) + Tongkat Sihir & Mahkota Kristal Melayang!
	var skel_scene := load(SKELETON_PATH + "Skeleton_Mage.glb") as PackedScene
	if skel_scene:
		var skel := skel_scene.instantiate() as Node3D
		skel.scale = Vector3(1.8, 1.8, 1.8)
		_visual_root.add_child(skel)
		_skel_anim = SkelAnimatorScript.new()
		_skel_anim.name = "SkeletonAnimator"
		skel.add_child(_skel_anim)
		if _skel_anim.call("setup_for_model", skel):
			_skel_anim.call("attach_to_hand", SKELETON_PATH + "Skeleton_Staff.gltf", "handslot.r", Vector3.ZERO, Vector3.ZERO, Vector3(1.3, 1.3, 1.3))
			_skel_anim.call("play_loop", "Idle_A", 0.9, 0.1)

	# Mahkota cincin kristal ungu berkilau di atas kepala
	var crown_mat := StandardMaterial3D.new()
	crown_mat.albedo_color = Color(0.75, 0.42, 1.0, 1.0)
	crown_mat.emission_enabled = true
	crown_mat.emission = Color(0.68, 0.3, 1.0, 1.0)
	crown_mat.emission_energy_multiplier = 2.6
	var crown := MeshInstance3D.new()
	var cm := TorusMesh.new()
	cm.inner_radius = 0.6
	cm.outer_radius = 0.78
	cm.material = crown_mat
	crown.mesh = cm
	crown.position.y = 3.8
	_visual_root.add_child(crown)

	# Perisai Kristal Es (Fase 1)
	var ice_mat := StandardMaterial3D.new()
	ice_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice_mat.albedo_color = Color(0.45, 0.92, 1.0, 0.34)
	ice_mat.emission_enabled = true
	ice_mat.emission = Color(0.32, 0.86, 1.0, 1.0)
	ice_mat.emission_energy_multiplier = 1.4
	var ice_mesh := SphereMesh.new()
	ice_mesh.radius = 2.0
	ice_mesh.height = 4.0
	ice_mesh.material = ice_mat
	_ice_shield = MeshInstance3D.new()
	_ice_shield.mesh = ice_mesh
	_ice_shield.position.y = 1.8
	add_child(_ice_shield)

	# Tirai Bayangan Ungu (Fase 2 selama Kloning hidup)
	var sh_mat := StandardMaterial3D.new()
	sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sh_mat.albedo_color = Color(0.68, 0.22, 0.96, 0.38)
	sh_mat.emission_enabled = true
	sh_mat.emission = Color(0.62, 0.18, 0.95, 1.0)
	sh_mat.emission_energy_multiplier = 1.6
	var sh_mesh := SphereMesh.new()
	sh_mesh.radius = 2.15
	sh_mesh.height = 4.3
	sh_mesh.material = sh_mat
	_shadow_veil = MeshInstance3D.new()
	_shadow_veil.mesh = sh_mesh
	_shadow_veil.position.y = 1.8
	_shadow_veil.visible = false
	add_child(_shadow_veil)

	# Laser Putar Raksasa (Fase 3)
	_laser_pivot = Node3D.new()
	_laser_pivot.position.y = 0.85
	_laser_pivot.visible = false
	add_child(_laser_pivot)

	var lmat := StandardMaterial3D.new()
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lmat.albedo_color = Color(1.0, 0.22, 0.65, 1.0)
	var lm := BoxMesh.new()
	lm.size = Vector3(0.42, 0.42, 21.0)
	lm.material = lmat
	_laser_beam = MeshInstance3D.new()
	_laser_beam.mesh = lm
	_laser_pivot.add_child(_laser_beam)

	_laser_beam_2 = MeshInstance3D.new()
	_laser_beam_2.mesh = lm
	_laser_beam_2.rotation_degrees.y = 90.0
	_laser_pivot.add_child(_laser_beam_2)

	var aura := OmniLight3D.new()
	aura.position = Vector3(0.0, 2.5, 0.0)
	aura.light_color = Color(0.68, 0.38, 1.0, 1.0)
	aura.light_energy = 2.6
	aura.omni_range = 14.0
	add_child(aura)

	_label = Label3D.new()
	_label.position = Vector3(0.0, 4.65, 0.0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 28
	_label.outline_size = 7
	_label.text = "LORD MALAKOR [FASE 1/3]\nPecahkan Perisai Es: Stone Slam [2]!"
	_label.modulate = Color(0.55, 0.94, 1.0, 1.0)
	add_child(_label)


func activate_boss() -> void:
	if phase != Phase.SLEEPING:
		return
	phase = Phase.ICE_SHIELD
	_shield_hits_left = 2
	_orb_timer = 2.2
	_meteor_timer = 3.4
	if _skel_anim:
		_skel_anim.call("play_loop", "Ranged_Magic_Spellcasting", 1.15, 0.15)
	boss_activated.emit("FINAL BOSS — LORD MALAKOR", current_hp, MAX_HP)
	boss_phase_changed.emit("FASE 1/3 • Pecahkan Perisai Es (2x Stone Slam [2]) sambil hindari kipas 3 Bola Es!", Color(0.55, 0.96, 1.0, 1.0))


func _physics_process(delta: float) -> void:
	_time += delta
	if phase == Phase.SLEEPING or phase == Phase.DEFEATED:
		return

	if _visual_root:
		_visual_root.position.y = sin(_time * 2.5) * 0.16

	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p := players[0] as Player
	if p == null or p.current_hp <= 0 or p._cinematic_locked:
		return

	var to_p := p.global_position - global_position
	if Vector2(to_p.x, to_p.z).length() > 0.1:
		_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, atan2(to_p.x, to_p.z), 4.0 * delta)

	# Fase 1: Kipas 3 Bola Es & 4 Meteor Es!
	if phase == Phase.ICE_SHIELD:
		_orb_timer -= delta
		if _orb_timer <= 0.0:
			_orb_timer = 2.0
			_shoot_frost_fan(p)
		_meteor_timer -= delta
		if _meteor_timer <= 0.0:
			_meteor_timer = 3.6
			_cast_ice_meteors(p, 4)

	# Fase 2: Tekanan Bola Es + 3 Meteor sembari 3 Kloning Bayangan menyerang!
	elif phase == Phase.SHADOW_CLONES:
		_orb_timer -= delta
		if _orb_timer <= 0.0:
			_orb_timer = 2.3
			_shoot_frost_orb(p, 0.0)
		_meteor_timer -= delta
		if _meteor_timer <= 0.0:
			_meteor_timer = 3.9
			_cast_ice_meteors(p, 3)

	# Fase 3: BADAI LASER SILANG X-CROSS + 4 Meteor + Bola Es!
	elif phase == Phase.LASER_STORM:
		_laser_pivot.visible = true
		_laser_pivot.rotation.y += delta * 1.32 * _laser_spin_dir
		if _laser_hit_cd > 0.0:
			_laser_hit_cd -= delta
		else:
			_check_laser_hit_player(p)

		_orb_timer -= delta
		if _orb_timer <= 0.0:
			_orb_timer = 2.1
			_shoot_frost_orb(p, 0.0)
		_meteor_timer -= delta
		if _meteor_timer <= 0.0:
			_meteor_timer = 3.2
			_cast_ice_meteors(p, 4)


func _check_laser_hit_player(p: Player) -> void:
	if p.is_invulnerable():
		return
	var rel: Vector3 = p.global_position - global_position
	if abs(rel.y) > 1.8:
		return
	var flat_dist: float = Vector2(rel.x, rel.z).length()
	if flat_dist > 10.6 or flat_dist < 1.2:
		return
	var p2 := Vector2(rel.x, rel.z)
	# Cek kedua sumbu laser silang (X-Cross: basis.z & basis.x)
	for axis in [_laser_pivot.global_transform.basis.z, _laser_pivot.global_transform.basis.x]:
		var b2 := Vector2((axis as Vector3).x, (axis as Vector3).z).normalized()
		var perp_dist: float = abs(p2.x * b2.y - p2.y * b2.x)
		if perp_dist <= 0.65:
			_laser_hit_cd = 0.95
			p.take_damage(1)
			p.feedback_message.emit("Kena Laser Silang Malakor! Lewati berkas cahaya pakai Wisp Dash [3]!")
			return


func _shoot_frost_fan(p: Player) -> void:
	for ang_deg in [-20.0, 0.0, 20.0]:
		_shoot_frost_orb(p, ang_deg)


func _shoot_frost_orb(p: Player, yaw_offset_deg: float = 0.0) -> void:
	var dir := p.global_position - global_position
	dir.y = 0.0
	if dir.length() < 0.1:
		return
	dir = dir.normalized().rotated(Vector3.UP, deg_to_rad(yaw_offset_deg))
	if _skel_anim and abs(yaw_offset_deg) < 0.1:
		_skel_anim.call("play_one_shot", "Ranged_Magic_Shoot", 1.35, 0.06, 0.45)
	var orb := BossProjectile.new()
	orb.collision_layer = 16
	orb.collision_mask = 3
	orb.direction = dir
	orb.speed = 9.8
	var mesh := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.36
	sph.height = 0.72
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.94, 1.0, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.35, 0.9, 1.0, 1.0)
	mat.emission_energy_multiplier = 2.2
	sph.material = mat
	mesh.mesh = sph
	orb.add_child(mesh)
	var c := CollisionShape3D.new()
	var cs := SphereShape3D.new()
	cs.radius = 0.36
	c.shape = cs
	orb.add_child(c)
	get_parent().add_child(orb)
	orb.global_position = global_position + dir * 1.5 + Vector3(0.0, 1.1, 0.0)


func _cast_ice_meteors(p: Player, count: int) -> void:
	var parent_zone := get_parent()
	if parent_zone == null:
		return
	if _skel_anim:
		_skel_anim.call("play_one_shot", "Ranged_Magic_Summon", 1.3, 0.06, 0.65)
	var floor_y: float = global_position.y + 0.04
	var spots: Array[Vector3] = [
		Vector3(clampf(p.global_position.x, -9.5, 9.5), floor_y, clampf(p.global_position.z, global_position.z - 8.0, global_position.z + 9.0))
	]
	for _i in range(count - 1):
		spots.append(Vector3(randf_range(-8.8, 8.8), floor_y, global_position.z + randf_range(-7.5, 8.5)))
	for sp in spots:
		_spawn_ice_meteor(parent_zone, sp)


func _spawn_ice_meteor(parent_zone: Node, target_pos: Vector3) -> void:
	var h := Node3D.new()
	parent_zone.add_child(h)
	h.global_position = target_pos

	var rmat := StandardMaterial3D.new()
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_color = Color(0.68, 0.28, 1.0, 0.85)
	rmat.emission_enabled = true
	rmat.emission = Color(0.75, 0.25, 1.0, 1.0)
	rmat.emission_energy_multiplier = 2.0
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.6
	tm.outer_radius = 1.85
	tm.material = rmat
	ring.mesh = tm
	ring.scale = Vector3(1.0, 0.12, 1.0)
	h.add_child(ring)

	await get_tree().create_timer(0.95).timeout
	if not is_instance_valid(self) or not is_instance_valid(h) or phase == Phase.DEFEATED:
		if is_instance_valid(h):
			h.queue_free()
		return

	var shard := MeshInstance3D.new()
	var sm := PrismMesh.new()
	sm.size = Vector3(1.1, 1.8, 1.1)
	var smat := StandardMaterial3D.new()
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_color = Color(0.45, 0.94, 1.0, 1.0)
	smat.emission_enabled = true
	smat.emission = Color(0.65, 0.4, 1.0, 1.0)
	smat.emission_energy_multiplier = 2.8
	sm.material = smat
	shard.mesh = sm
	shard.rotation_degrees.x = 180.0
	shard.position.y = 13.0
	h.add_child(shard)

	var ftw := h.create_tween()
	ftw.tween_property(shard, "position:y", 0.5, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await ftw.finished
	if not is_instance_valid(self) or not is_instance_valid(h):
		return

	SoundFX.play("explode", -7.0)
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var p := players[0] as Player
		if p and not p.is_invulnerable() and p.current_hp > 0:
			var fd: float = Vector2(p.global_position.x - target_pos.x, p.global_position.z - target_pos.z).length()
			if fd <= 1.95 and abs(p.global_position.y - target_pos.y) < 1.8:
				p.take_damage(1)

	var btw := h.create_tween()
	btw.set_parallel(true)
	btw.tween_property(shard, "scale", Vector3(2.4, 0.3, 2.4), 0.22)
	btw.tween_property(smat, "albedo_color:a", 0.0, 0.22)
	btw.tween_property(rmat, "albedo_color:a", 0.0, 0.22)
	btw.chain().tween_callback(h.queue_free)


func _spawn_frost_shockwave() -> void:
	var parent_zone := get_parent()
	if parent_zone == null:
		return
	SoundFX.play("slam", -3.0)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.80
	tm.outer_radius = 1.0
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.45, 0.94, 1.0, 0.88)
	tm.material = mat
	ring.mesh = tm
	parent_zone.add_child(ring)
	ring.global_position = Vector3(global_position.x, global_position.y + 0.18, global_position.z)

	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(10.0, 0.4, 10.0), 0.82).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.82)
	tw.chain().tween_callback(ring.queue_free)

	var hit_done := false
	for _s in range(8):
		await get_tree().create_timer(0.095).timeout
		if not is_instance_valid(self) or not is_instance_valid(ring) or hit_done or phase == Phase.DEFEATED:
			return
		var cur_r := ring.scale.x
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			var p := players[0] as Player
			if p and not p.is_invulnerable() and p.current_hp > 0:
				var fd := Vector2(p.global_position.x - ring.global_position.x, p.global_position.z - ring.global_position.z).length()
				if abs(fd - cur_r) <= 1.0 and abs(p.global_position.y - ring.global_position.y) < 1.25:
					hit_done = true
					p.take_damage(1)
					p.feedback_message.emit("Kena Gelombang Beku! Dash [3] melewati cincin es!")


func _enter_phase2_clones() -> void:
	phase = Phase.SHADOW_CLONES
	current_hp = 10
	boss_hp_changed.emit(current_hp, MAX_HP)
	_ice_shield.visible = false
	_shadow_veil.visible = true
	_clones_remaining = 3
	_orb_timer = 2.0
	_meteor_timer = 3.2

	SoundFX.play("shield_break", -2.0)
	JuiceFX.hit_stop(self, 0.07)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 3.8, 0.0), "PERISAI ES PECAH!\n3 KLONING BAYANGAN!", Color(0.85, 0.45, 1.0, 1.0), 42)
	boss_phase_changed.emit("FASE 2/3 • Kalahkan 2 Archer & 1 Shield Guard Bayangan untuk memecah Tirai Kebal!", Color(0.85, 0.48, 1.0, 1.0))
	if _label:
		_label.text = "LORD MALAKOR [FASE 2/3]\nKalahkan 3 Garnisun Bayangan!"
		_label.modulate = Color(0.85, 0.45, 1.0, 1.0)

	var parent_zone := get_parent()
	if parent_zone:
		for cx in [-7.2, 7.2]:
			var clone := SkeletonArcherScript.new()
			clone.name = "ShadowClone"
			clone.max_hp = 3
			clone.aim_duration = 0.78
			clone.position = Vector3(cx, global_position.y + 0.1, global_position.z + 3.5)
			clone.defeated.connect(_on_clone_defeated)
			parent_zone.add_child(clone)
		var guard := Arch.spawn_dungeon_enemy(parent_zone, Vector3(0.0, global_position.y + 0.8, global_position.z + 5.2), true, 4, 2.7, 7.8)
		if guard and guard.has_signal("defeated"):
			guard.connect("defeated", _on_clone_defeated)


func _on_clone_defeated(_target: Node = null) -> void:
	_clones_remaining = maxi(0, _clones_remaining - 1)
	if _clones_remaining == 0 and phase == Phase.SHADOW_CLONES:
		_enter_phase3_laser_storm()


func _enter_phase3_laser_storm() -> void:
	phase = Phase.LASER_STORM
	current_hp = 5
	_p3_hits_since_wave = 0
	_laser_spin_dir = 1.0
	_laser_reversed = false
	boss_hp_changed.emit(current_hp, MAX_HP)
	_shadow_veil.visible = false
	_laser_pivot.visible = true
	_orb_timer = 1.8
	_meteor_timer = 2.8
	SoundFX.play("shield_break", -2.0)
	JuiceFX.hit_stop(self, 0.075)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 3.9, 0.0), "TIRAI PECAH! BADAI LASER SILANG!", Color(1.0, 0.35, 0.72, 1.0), 44)
	boss_phase_changed.emit("FASE 3/3 • PERTAHANAN HANCUR! Habisi Malakor & lompati/Dash Laser Silang X!", Color(1.0, 0.42, 0.75, 1.0))
	if _label:
		_label.text = "LORD MALAKOR [FASE FINAL!]\nHabisi — Hindari Laser Silang X!"
		_label.modulate = Color(1.0, 0.42, 0.75, 1.0)


func on_ground_slam(_origin: Vector3, _radius: float) -> void:
	if phase == Phase.DEFEATED:
		return
	if phase == Phase.SLEEPING:
		activate_boss()
	if phase == Phase.ICE_SHIELD:
		_shield_hits_left -= 1
		if _shield_hits_left > 0:
			current_hp = 12
			boss_hp_changed.emit(current_hp, MAX_HP)
			SoundFX.play("shield_break", -3.0)
			JuiceFX.hit_stop(self, 0.055)
			JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 3.8, 0.0), "PERISAI ES RETAK (1/2)!\nSLAM SEKALI LAGI!", Color(0.55, 0.96, 1.0, 1.0), 40)
			boss_phase_changed.emit("PERISAI RETAK (1/2) • Hantam Stone Slam [2] sekali lagi untuk menghancurkannya!", Color(0.55, 0.96, 1.0, 1.0))
			_spawn_frost_shockwave()
		else:
			_enter_phase2_clones()
	elif phase == Phase.SHADOW_CLONES:
		_blocked_msg("TIRAI KEBAL!\nKALAHKAN 3 KLONING DULU!")
	elif phase == Phase.LASER_STORM:
		_damage_final(1)


func on_bomb_hit(_origin: Vector3) -> void:
	on_ground_slam(_origin, 3.0)


func on_magic_hit(_origin: Vector3, _dir: Vector3) -> void:
	if phase == Phase.DEFEATED:
		return
	if phase == Phase.SLEEPING:
		activate_boss()
	if phase == Phase.ICE_SHIELD:
		_blocked_msg("PERISAI ES KEBAL!\nPAKAI STONE SLAM [2] (%d/2)!" % (2 - _shield_hits_left))
	elif phase == Phase.SHADOW_CLONES:
		_blocked_msg("TIRAI KEBAL!\nKALAHKAN 3 KLONING DULU!")
	elif phase == Phase.LASER_STORM:
		_damage_final(1)


func _blocked_msg(txt: String) -> void:
	SoundFX.play("ui_click", -3.0)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 3.6, 0.0), txt, Color(1.0, 0.82, 0.32, 1.0), 34)


func _damage_final(amount: int) -> void:
	current_hp = maxi(0, current_hp - amount)
	_p3_hits_since_wave += amount
	boss_hp_changed.emit(current_hp, MAX_HP)
	SoundFX.play("hit", -3.0)
	JuiceFX.hit_stop(self, 0.05)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 3.3, 0.0), "-%d HP!" % amount, Color(1.0, 0.35, 0.45, 1.0), 44)
	if _skel_anim and current_hp > 0:
		_skel_anim.call("play_one_shot", "Hit_A", 1.2, 0.05, 0.4)
	if current_hp <= 2 and current_hp > 0 and not _laser_reversed:
		_laser_reversed = true
		_laser_spin_dir = -1.0
		JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 4.1, 0.0), "LASER BERBALIK ARAH!", Color(1.0, 0.35, 0.85, 1.0), 40)
	if _p3_hits_since_wave >= 2 and current_hp > 0:
		_p3_hits_since_wave = 0
		_spawn_frost_shockwave()
	if current_hp <= 0:
		_defeat_boss()


func _defeat_boss() -> void:
	phase = Phase.DEFEATED
	_ice_shield.visible = false
	_shadow_veil.visible = false
	_laser_pivot.visible = false
	if _col:
		_col.set_deferred("disabled", true)
	if _label:
		_label.visible = false
	SoundFX.play("explode", -2.0)
	JuiceFX.hit_stop(self, 0.1)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 4.0, 0.0), "LORD MALAKOR TAKLUK!", Color(1.0, 0.88, 0.3, 1.0), 50)
	boss_defeated.emit()

	if _skel_anim:
		_skel_anim.call("play_death", "Death_B", 0.9)
		await get_tree().create_timer(1.3).timeout
		if not is_instance_valid(self):
			return
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(1.2, 0.05, 1.2), 0.35)
	tw.tween_callback(queue_free)
