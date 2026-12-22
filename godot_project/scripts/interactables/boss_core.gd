extends StaticBody3D
class_name BossCore

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const JuiceFX = preload("res://scripts/effects/juice_fx.gd")

## Fase 4: Mini-Boss Aktif (Golem Penjaga Menara) — menguji ketiga wujud Pip + HP Bar Boss di HUD!
## Fase 1 (HP 6->4): Perisai Batu     -> Pecahkan pakai Stone Slime [2] Ground Slam.
## Fase 2 (HP 4->2): Inti Kristal     -> Golem menembak bola sihir & gelombang kejut; lempar BOM SIHIR pakai Jelly [1]!
## Fase 3 (HP 2->0): Stun / Terbuka   -> Habisi dengan 2 serangan sihir Jelly Mage [1] + [Spasi]!

signal boss_activated(boss_name: String, current_hp: int, max_hp: int)
signal boss_hp_changed(current_hp: int, max_hp: int)
signal boss_phase_changed(hint_text: String, hint_color: Color)
signal boss_defeated

enum Phase { SHIELD, BOMB_VULNERABLE, FINAL_STRIKE, DEFEATED }

@export var shockwave_interval: float = 4.4
@export var shockwave_max_radius: float = 8.8
@export var orb_interval: float = 2.9
@export var hard_mode: bool = false

const MAX_HP: int = 6

var max_hp_runtime: int = MAX_HP
var current_hp: int = MAX_HP
var phase: Phase = Phase.SHIELD
var _is_active: bool = false
var _shock_timer: float = 2.6
var _shock_anticipation: float = 0.0
var _shock_active: bool = false
var _shock_current_radius: float = 0.0
var _shock_hit_player: bool = false
var _orb_timer: float = 2.4
var _meteor_timer: float = 4.8
var _bob_time: float = 0.0
var _skel_anim: Node = null

@onready var core_mesh: MeshInstance3D = $CoreMesh
@onready var shield_dome: MeshInstance3D = $ShieldDome
@onready var shockwave_ring: MeshInstance3D = $ShockwaveRing
@onready var phase_label: Label3D = $PhaseLabel
@onready var collision_shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	current_hp = MAX_HP
	add_to_group("slam_targets")
	add_to_group("bomb_targets")
	add_to_group("magic_targets")
	if shockwave_ring:
		shockwave_ring.visible = false
	_update_phase_visual()


func bind_skeleton_animator(anim: Node) -> void:
	_skel_anim = anim
	if _skel_anim:
		_skel_anim.call("play_loop", "Idle_A", 0.9, 0.1)


func configure_hard_mode() -> void:
	hard_mode = true
	max_hp_runtime = 8
	current_hp = 8
	shockwave_interval = 3.25
	orb_interval = 2.05


func activate_boss() -> void:
	if _is_active or phase == Phase.DEFEATED:
		return
	_is_active = true
	_shock_timer = 3.8 if hard_mode else 4.4
	_orb_timer = 2.6 if hard_mode else 3.2
	_meteor_timer = 3.6 if hard_mode else 4.8
	if _skel_anim:
		_skel_anim.call("play_loop", "Ranged_Magic_Spellcasting", 1.15 if hard_mode else 1.0, 0.2)
		_skel_anim.call("play_one_shot", "Ranged_Magic_Summon", 1.1, 0.1, 0.9)
	var title_name := "🔥 ARCHMAGE PENJAGA [HARD MODE]" if hard_mode else "ARCHMAGE PENJAGA MENARA"
	boss_activated.emit(title_name, current_hp, max_hp_runtime)
	boss_phase_changed.emit("FASE 1/3 • Pecahkan Perisai: Stone [2] + Ground Slam [Spasi] di dekat Boss!", Color(1.0, 0.88, 0.42, 1.0))
	_notify_player("MINI-BOSS: Archmage Penjaga Menara! Pecahkan perisainya pakai Stone Slam [2]!")


func _physics_process(delta: float) -> void:
	if not _is_active or phase == Phase.DEFEATED:
		return

	_bob_time += delta * 2.6
	if core_mesh:
		if phase == Phase.FINAL_STRIKE:
			core_mesh.rotation.z = sin(_bob_time * 5.0) * 0.14
			core_mesh.position.y = -0.18
		else:
			core_mesh.rotation.z = 0.0
			core_mesh.position.y = sin(_bob_time) * 0.14
			# Hadapkan Archmage secara halus ke arah Pip!
			var players_list := get_tree().get_nodes_in_group("player")
			if not players_list.is_empty() and players_list[0] is Node3D:
				var to_p: Vector3 = (players_list[0] as Node3D).global_position - global_position
				if Vector2(to_p.x, to_p.z).length() > 0.1:
					var target_yaw: float = atan2(to_p.x, to_p.z)
					core_mesh.rotation.y = lerp_angle(core_mesh.rotation.y, target_yaw, 4.5 * delta)

	# Tunggu selama Boss Intro Cutscene atau dialog banter masih aktif
	var players_check := get_tree().get_nodes_in_group("player")
	if not players_check.is_empty():
		var p_node := players_check[0] as Player
		if p_node and p_node._cinematic_locked:
			return

	# Fase 1 & 2: Gelombang kejut lantai dengan anticipation jump!
	if phase != Phase.FINAL_STRIKE:
		if _shock_anticipation > 0.0:
			_shock_anticipation -= delta
			if core_mesh:
				core_mesh.position.y = 0.55
			if _shock_anticipation <= 0.0:
				_start_shockwave()
		elif not _shock_active:
			_shock_timer -= delta
			if _shock_timer <= 0.0:
				_shock_anticipation = 0.5
				if _skel_anim:
					_skel_anim.call("play_one_shot", "Ranged_Magic_Raise", 1.4, 0.08, 0.65)
		else:
			_process_shockwave(delta)

	# Fase 2 (dan Fase 1 di Hard Mode): Bola sihir ungu & Hujan Meteor Sihir!
	if phase == Phase.BOMB_VULNERABLE or (hard_mode and phase == Phase.SHIELD):
		_orb_timer -= delta
		if _orb_timer <= 0.0:
			_orb_timer = orb_interval
			_shoot_magic_orb()

		_meteor_timer -= delta
		if _meteor_timer <= 0.0:
			_meteor_timer = 4.2 if hard_mode else 5.4
			_cast_meteor_barrage()


func _start_shockwave() -> void:
	_shock_active = true
	_shock_current_radius = 1.0
	_shock_hit_player = false
	if shockwave_ring:
		shockwave_ring.visible = true
		shockwave_ring.scale = Vector3(1.0, 1.0, 1.0)
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0].has_signal("camera_shake_requested"):
		players[0].camera_shake_requested.emit(0.24)
	SoundFX.play("slam", -4.0)


func _process_shockwave(delta: float) -> void:
	_shock_current_radius += delta * 6.8
	if shockwave_ring:
		shockwave_ring.scale = Vector3(_shock_current_radius, 1.0, _shock_current_radius)

	if not _shock_hit_player:
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			var player := players[0] as Player
			if player and player.current_hp > 0:
				var flat_dist := Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length()
				var height_diff: float = abs(player.global_position.y - global_position.y)
				if abs(flat_dist - _shock_current_radius) < 0.78 and height_diff < 1.3:
					if not player.is_invulnerable():
						_shock_hit_player = true
						player.take_damage(1)
						_notify_player("Kena gelombang kejut! Hindari dengan Wisp Dash [3] + [Spasi]!")

	if _shock_current_radius >= shockwave_max_radius:
		_shock_active = false
		_shock_timer = shockwave_interval
		if shockwave_ring:
			shockwave_ring.visible = false


func _shoot_magic_orb() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var player := players[0] as Node3D
	var dir := player.global_position - global_position
	dir.y = 0.0
	if dir.length() < 0.1:
		return
	dir = dir.normalized()
	if _skel_anim:
		_skel_anim.call("play_one_shot", "Ranged_Magic_Shoot", 1.35, 0.06, 0.55)

	var orb := BossProjectile.new()
	orb.collision_layer = 16
	orb.collision_mask = 3 # Player (2) + World (1)
	orb.direction = dir
	orb.speed = 7.4

	var orb_mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.34
	sphere.height = 0.68
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.86, 0.25, 0.98, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.82, 0.2, 0.96, 1.0)
	mat.emission_energy_multiplier = 1.8
	sphere.material = mat
	orb_mesh.mesh = sphere
	orb.add_child(orb_mesh)

	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.34
	col.shape = shape
	orb.add_child(col)

	get_parent().add_child(orb)
	orb.global_position = global_position + dir * 1.4 + Vector3(0.0, -0.35, 0.0)


func _cast_meteor_barrage() -> void:
	# Upgrade #12: Hujan Meteor Sihir dengan lingkaran merah peringatan di lantai!
	var parent_zone := get_parent()
	if parent_zone == null:
		return
	if _skel_anim:
		_skel_anim.call("play_one_shot", "Ranged_Magic_Summon", 1.35, 0.08, 0.7)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 2.55, 0.0), "HUJAN METEOR!", Color(1.0, 0.34, 0.52, 1.0), 36)

	var spots: Array[Vector3] = []
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Node3D:
		var pp: Vector3 = (players[0] as Node3D).global_position
		spots.append(Vector3(clampf(pp.x, -9.5, 9.5), 2.24, clampf(pp.z, -114.0, -97.5)))

	var extra_count: int = 4 if hard_mode else 2
	for _i in range(extra_count):
		var rx: float = randf_range(-8.8, 8.8)
		var rz: float = randf_range(-113.0, -98.5)
		if Vector2(rx - global_position.x, rz - global_position.z).length() < 2.2:
			rx += 3.5 if rx >= 0.0 else -3.5
		spots.append(Vector3(rx, 2.24, rz))

	for spot in spots:
		_spawn_single_meteor(parent_zone, spot)


func _spawn_single_meteor(parent_zone: Node, target_pos: Vector3) -> void:
	var holder := Node3D.new()
	parent_zone.add_child(holder)
	holder.global_position = target_pos

	# Lingkaran luar merah peringatan (radius 1.85m)
	var outer_mat := StandardMaterial3D.new()
	outer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outer_mat.albedo_color = Color(1.0, 0.16, 0.24, 0.85)
	outer_mat.emission_enabled = true
	outer_mat.emission = Color(1.0, 0.14, 0.22, 1.0)
	outer_mat.emission_energy_multiplier = 2.0

	var outer_ring := TorusMesh.new()
	outer_ring.inner_radius = 1.68
	outer_ring.outer_radius = 1.88
	outer_ring.material = outer_mat
	var outer_inst := MeshInstance3D.new()
	outer_inst.mesh = outer_ring
	outer_inst.scale = Vector3(1.0, 0.12, 1.0)
	holder.add_child(outer_inst)

	# Lingkaran dalam yang membesar penuh sebagai timer jatuh (1.15 detik)
	var fill_mat := StandardMaterial3D.new()
	fill_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fill_mat.albedo_color = Color(1.0, 0.22, 0.28, 0.34)
	fill_mat.emission_enabled = true
	fill_mat.emission = Color(1.0, 0.2, 0.28, 1.0)
	fill_mat.emission_energy_multiplier = 1.2

	var fill_disc := CylinderMesh.new()
	fill_disc.top_radius = 1.75
	fill_disc.bottom_radius = 1.75
	fill_disc.height = 0.03
	fill_disc.material = fill_mat
	var fill_inst := MeshInstance3D.new()
	fill_inst.mesh = fill_disc
	fill_inst.scale = Vector3(0.08, 1.0, 0.08)
	holder.add_child(fill_inst)

	var telegraph_time: float = 1.0 if hard_mode else 1.18
	var tw := holder.create_tween()
	tw.tween_property(fill_inst, "scale", Vector3(1.0, 1.0, 1.0), telegraph_time).set_trans(Tween.TRANS_LINEAR)

	await get_tree().create_timer(telegraph_time).timeout
	if not is_instance_valid(self) or not is_instance_valid(holder) or phase == Phase.DEFEATED:
		if is_instance_valid(holder):
			holder.queue_free()
		return

	# Bola Meteor jatuh cepat dari langit!
	var meteor_mat := StandardMaterial3D.new()
	meteor_mat.albedo_color = Color(1.0, 0.42, 0.16, 1.0)
	meteor_mat.emission_enabled = true
	meteor_mat.emission = Color(1.0, 0.28, 0.58, 1.0)
	meteor_mat.emission_energy_multiplier = 3.0

	var meteor_mesh := SphereMesh.new()
	meteor_mesh.radius = 0.62
	meteor_mesh.height = 1.24
	meteor_mesh.material = meteor_mat
	var m_inst := MeshInstance3D.new()
	m_inst.mesh = meteor_mesh
	m_inst.position = Vector3(0.0, 13.5, 0.0)
	holder.add_child(m_inst)

	var fall_tw := holder.create_tween()
	fall_tw.tween_property(m_inst, "position:y", 0.35, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await fall_tw.finished
	if not is_instance_valid(self) or not is_instance_valid(holder):
		return

	# Ledakan benturan meteor!
	SoundFX.play("explode", -7.0)
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var p := players[0] as Player
		if p:
			if p.has_signal("camera_shake_requested"):
				p.camera_shake_requested.emit(0.2)
			var flat_d: float = Vector2(p.global_position.x - target_pos.x, p.global_position.z - target_pos.z).length()
			if flat_d <= 1.95 and abs(p.global_position.y - target_pos.y) < 1.8 and not p.is_invulnerable() and p.current_hp > 0:
				p.take_damage(1)
				_notify_player("Kena Meteor Sihir! Keluar dari lingkaran merah pakai Wisp Dash [3]!")

	var boom_tw := holder.create_tween()
	boom_tw.set_parallel(true)
	boom_tw.tween_property(m_inst, "scale", Vector3(2.8, 2.8, 2.8), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	boom_tw.tween_property(meteor_mat, "albedo_color:a", 0.0, 0.22)
	boom_tw.tween_property(outer_mat, "albedo_color:a", 0.0, 0.22)
	boom_tw.tween_property(fill_mat, "albedo_color:a", 0.0, 0.22)
	meteor_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	boom_tw.chain().tween_callback(holder.queue_free)


func _show_blocked_feedback(callout_text: String, hud_msg: String) -> void:
	SoundFX.play("ui_click", -2.0)
	_pulse_boss()
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 2.35, 0.0), callout_text, Color(1.0, 0.78, 0.25, 1.0), 34)
	_notify_player(hud_msg)


func _deal_stun_damage(amount: int) -> void:
	current_hp = maxi(0, current_hp - amount)
	boss_hp_changed.emit(current_hp, max_hp_runtime)
	SoundFX.play("hit", -3.0)
	JuiceFX.hit_stop(self, 0.045)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 2.1, 0.0), "-%d HP!" % amount, Color(1.0, 0.38, 0.42, 1.0), 44)
	if _skel_anim and current_hp > 0:
		_skel_anim.call("play_one_shot", "Hit_A", 1.2, 0.05, 0.4)
	_pulse_boss()
	if current_hp <= 0:
		_defeat_boss()
	else:
		_notify_player("Telak! Terus serang untuk mengalahkan Archmage!")


func on_ground_slam(_origin: Vector3, _radius: float) -> void:
	if phase == Phase.DEFEATED:
		return
	if not _is_active:
		activate_boss()
	if phase == Phase.SHIELD:
		phase = Phase.BOMB_VULNERABLE
		current_hp = 5 if hard_mode else 4
		boss_hp_changed.emit(current_hp, max_hp_runtime)
		boss_phase_changed.emit("FASE 2/3 • Angkat & Lempar BOM SIHIR (kiri/kanan) pakai Jelly [1] + [E]!", Color(1.0, 0.62, 0.28, 1.0))
		SoundFX.play("shield_break", -2.0)
		JuiceFX.hit_stop(self, 0.06)
		JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 2.2, 0.0), "PERISAI PECAH!", Color(1.0, 0.86, 0.28, 1.0), 44)
		if _skel_anim:
			_skel_anim.call("play_one_shot", "Hit_B", 1.0, 0.06, 0.6)
		_pulse_boss()
		_update_phase_visual()
		_notify_player("Perisai hancur! Ambil & lempar BOM SIHIR di sisi kiri/kanan pakai Jelly [1] + [E]!")
	elif phase == Phase.BOMB_VULNERABLE:
		_show_blocked_feedback("KEBAL!\nLEMPAR BOM [1]+[E]", "Fase 2: Stone Slam tidak mempan! Lempar BOM SIHIR di kiri/kanan pakai Jelly [1] + [E]!")
	elif phase == Phase.FINAL_STRIKE:
		_deal_stun_damage(1)


func on_bomb_hit(_origin: Vector3) -> void:
	if phase == Phase.DEFEATED:
		return
	if not _is_active:
		activate_boss()
	if phase == Phase.SHIELD:
		_show_blocked_feedback("PERISAI KEBAL!\nSTONE SLAM [2]", "Perisai Batu terlalu keras! Pecahkan dulu pakai Stone Slam [2] + [Spasi]!")
		return
	if phase == Phase.BOMB_VULNERABLE:
		phase = Phase.FINAL_STRIKE
		current_hp = 3 if hard_mode else 2
		boss_hp_changed.emit(current_hp, max_hp_runtime)
		boss_phase_changed.emit("FASE 3/3 • BOSS STUN! Habisi dengan serangan apa saja [Spasi]!", Color(0.38, 0.96, 1.0, 1.0))
		SoundFX.play("shield_break", -3.0)
		JuiceFX.hit_stop(self, 0.065)
		JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 2.2, 0.0), "STUN! -2", Color(0.38, 0.96, 1.0, 1.0), 46)
		if _skel_anim:
			_skel_anim.call("play_loop", "Idle_B", 0.6, 0.15)
			_skel_anim.call("play_one_shot", "Hit_B", 0.85, 0.06, 0.9)
		_shock_active = false
		_shock_anticipation = 0.0
		if shockwave_ring:
			shockwave_ring.visible = false
		_pulse_boss()
		_update_phase_visual()
		_notify_player("Archmage STUN! Habisi sekarang dengan serangan [Spasi]!")
	elif phase == Phase.FINAL_STRIKE:
		_deal_stun_damage(2)


func on_magic_hit(_origin: Vector3, _dir: Vector3) -> void:
	if phase == Phase.DEFEATED:
		return
	if not _is_active:
		activate_boss()
	if phase == Phase.SHIELD:
		_show_blocked_feedback("PERISAI KEBAL!\nSTONE SLAM [2]", "Terkunci Perisai Batu! Ubah ke Stone [2] lalu Ground Slam [Spasi] di dekat Boss!")
	elif phase == Phase.BOMB_VULNERABLE:
		_show_blocked_feedback("KEBAL!\nLEMPAR BOM [1]+[E]", "Fase 2: Sihir biasa memantul! Lempar BOM SIHIR di sisi kiri/kanan pakai Jelly [1] + [E]!")
	elif phase == Phase.FINAL_STRIKE:
		_deal_stun_damage(1)


func _defeat_boss() -> void:
	phase = Phase.DEFEATED
	_is_active = false
	collision_shape.set_deferred("disabled", true)
	if shockwave_ring:
		shockwave_ring.visible = false
	_notify_player("GOLEM KALAH! Buka Peti Harta Karun di utara altar!")
	SoundFX.play("explode", -2.0)
	JuiceFX.hit_stop(self, 0.075)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 2.4, 0.0), "ARCHMAGE KALAH!", Color(1.0, 0.88, 0.3, 1.0), 48)
	if phase_label:
		phase_label.visible = false
	boss_defeated.emit()

	if _skel_anim:
		_skel_anim.call("play_death", "Death_B", 1.0)
		await get_tree().create_timer(1.1).timeout
		if not is_instance_valid(self):
			return

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector3(1.2, 0.05, 1.2), 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)


func _pulse_boss() -> void:
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3(1.22, 0.8, 1.22), 0.1)
	tween.tween_property(self, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _update_phase_visual() -> void:
	if shield_dome:
		shield_dome.visible = (phase == Phase.SHIELD)

	if core_mesh and core_mesh.mesh != null:
		var mat := StandardMaterial3D.new()
		match phase:
			Phase.SHIELD:
				mat.albedo_color = Color(0.45, 0.38, 0.56, 1.0)
			Phase.BOMB_VULNERABLE:
				mat.albedo_color = Color(0.95, 0.48, 0.22, 1.0)
				mat.emission_enabled = true
				mat.emission = Color(0.95, 0.42, 0.15, 1.0)
				mat.emission_energy_multiplier = 0.85
			Phase.FINAL_STRIKE:
				mat.albedo_color = Color(0.32, 0.95, 0.88, 1.0)
				mat.emission_enabled = true
				mat.emission = Color(0.25, 0.95, 0.9, 1.0)
				mat.emission_energy_multiplier = 1.5
		core_mesh.set_surface_override_material(0, mat)

	if phase_label:
		match phase:
			Phase.SHIELD:
				phase_label.text = "FASE 1/3 — PERISAI\nPecahkan: Stone Slam [2] + [Spasi]"
			Phase.BOMB_VULNERABLE:
				phase_label.text = "FASE 2/3 — LEMPAR BOM\nBom Kiri/Kanan: Jelly [1] + [E]"
			Phase.FINAL_STRIKE:
				phase_label.text = "FASE 3/3 — BOSS STUN!\nHabisi Sekarang: [Spasi]!"


func _notify_player(msg: String) -> void:
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var p: Node = players[0]
		if p.has_signal("feedback_message"):
			p.feedback_message.emit(msg)
