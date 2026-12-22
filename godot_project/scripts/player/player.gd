extends CharacterBody3D
class_name Player

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const JuiceFX = preload("res://scripts/effects/juice_fx.gd")
const ArcaneBoltScript = preload("res://scripts/player/arcane_bolt.gd")
const SaveData = preload("res://scripts/systems/save_manager.gd")

## Slime Magus: The Shifting Hat — Kontroler Karakter Utama (Pip)
## Fase 3: Stylized 3D Toon Look, 2D Face Swap dinamis, 2-segmen Secondary Motion Topi,
## animasi lengan angkat/jalan, tongkat sihir, partikel debu, serta AnimationPlayer.

enum Form { JELLY, STONE, WISP }

signal form_changed(new_form: int)
signal hp_changed(current_hp: int, max_hp: int)
signal mana_changed(current_mana: float, max_mana: float)
signal prompt_changed(prompt_text: String)
signal feedback_message(message: String)
signal camera_shake_requested(intensity: float)

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_PICKABLES := 3
const LAYER_INTERACTABLES := 4
const LAYER_ENEMIES := 5
const LAYER_SMALL_GAP := 6

@export_group("Movement Stats")
@export var jelly_speed: float = 6.2
@export var stone_speed: float = 3.4
@export var wisp_speed: float = 8.0
@export var rotation_speed: float = 14.0
@export var gravity: float = 24.0
@export var stone_gravity_multiplier: float = 1.65
@export var wisp_gravity_multiplier: float = 0.55

@export_group("Abilities")
@export var slam_jump_velocity: float = 7.5
@export var slam_fall_speed: float = 24.0
@export var slam_radius: float = 4.2
@export var slam_cooldown: float = 0.75

@export var dash_speed: float = 17.0
@export var dash_duration: float = 0.22
@export var dash_cooldown: float = 0.6

@export var throw_forward_speed: float = 10.5
@export var throw_upward_speed: float = 4.5

@export_group("Health")
@export var max_hp: int = 5

var current_form: Form = Form.JELLY
var current_hp: int = 5
var _power_level: int = 0
var facing_dir: Vector3 = Vector3(0.0, 0.0, -1.0) # Awalnya menghadap Utara (-Z) membelakangi kamera Third-Person

# Animasi prosedural (Squash & Stretch + Secondary Motion Topi 2-segmen)
var _walk_bob_time: float = 0.0
var _visual_scale_velocity: Vector3 = Vector3.ZERO
var _target_visual_scale: Vector3 = Vector3.ONE
var _hat_tip_angle: float = 0.0
var _hat_tip_vel: float = 0.0
var _was_on_floor: bool = true

# State Ability
var _is_slamming: bool = false
var _slam_phase: int = 0
var _slam_timer: float = 0.0
var _slam_cd_timer: float = 0.0

var _is_dashing: bool = false
var _dash_timer: float = 0.0
var _dash_cd_timer: float = 0.0
var _dash_ghost_timer: float = 0.0
var _dash_dir: Vector3 = Vector3.FORWARD

var _attack_timer: float = 0.0
var _combo_step: int = 0
var _combo_window: float = 0.0
var mana: float = 35.0
const MAX_MANA: float = 100.0
var _mana_ready_notified: bool = false
var _phantom_storm_timer: float = 0.0
var _phantom_zap_timer: float = 0.0
var _invuln_timer: float = 0.0
var _is_celebrating: bool = false
var _cinematic_locked: bool = false
var _active_updrafts: Array[Area3D] = []
var _ice_zone_count: int = 0
var _aura_light: OmniLight3D = null
var _last_safe_pos: Vector3 = Vector3.ZERO
var _safe_pos_timer: float = 0.0

# Upgrade #3: Drop Shadow & Throw Trajectory Arc
var _shadow_ray: RayCast3D = null
var _shadow_disc: MeshInstance3D = null
var _shadow_mat: StandardMaterial3D = null
var _arc_dots: Array[MeshInstance3D] = []
var _arc_ring: MeshInstance3D = null
var _arc_mat: StandardMaterial3D = null

# Interaksi & Carry (ala Guardian Tales)
var carried_object: Node3D = null
var _nearby_interactables: Array[Node] = []
var _last_prompt: String = ""

# --- Referensi Node ---
@onready var body_collision: CollisionShape3D = $CollisionShape3D
@onready var visual_root: Node3D = $VisualRoot
@onready var hat_pivot: Node3D = $VisualRoot/HatPivot
@onready var hat_tip_pivot: Node3D = $VisualRoot/HatPivot/HatTipPivot
@onready var face_controller: FaceController = $VisualRoot/FaceQuad
@onready var form_jelly_visual: Node3D = $VisualRoot/FormJelly
@onready var arm_left: Node3D = $VisualRoot/FormJelly/ArmLeft
@onready var arm_right: Node3D = $VisualRoot/FormJelly/ArmRight
@onready var wand_pivot: Node3D = $VisualRoot/FormJelly/WandPivot
@onready var form_stone_visual: Node3D = $VisualRoot/FormStone
@onready var form_wisp_visual: Node3D = $VisualRoot/FormWisp
@onready var wisp_orbit: Node3D = $VisualRoot/FormWisp/OrbitWisps
@onready var carry_point: Marker3D = $VisualRoot/CarryPoint
@onready var interact_area: Area3D = $VisualRoot/InteractArea
@onready var small_gap_check: Area3D = $SmallGapCheck
@onready var transform_particles: GPUParticles3D = $TransformParticles
@onready var dust_particles: GPUParticles3D = $DustParticles
@onready var slam_ring: MeshInstance3D = $SlamRing
@onready var spark_burst: MeshInstance3D = $VisualRoot/SparkBurst
@onready var anim_player: AnimationPlayer = $AnimationPlayer

const HAT_POS_JELLY := Vector3(0.0, 0.84, 0.0)
const HAT_POS_STONE := Vector3(0.0, 1.02, 0.0)
const HAT_POS_WISP := Vector3(0.0, 0.72, 0.0)


func _ready() -> void:
	current_hp = max_hp
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.35
	_last_safe_pos = global_position
	add_to_group("player")
	_setup_particles()
	_setup_aura_light()
	_setup_drop_shadow()
	_setup_throw_arc()
	_apply_form_immediately(Form.JELLY)
	visual_root.rotation.y = PI # Menghadap ke depan (Utara / -Z) saat mulai di mode Third-Person

	interact_area.body_entered.connect(_on_interact_area_entered)
	interact_area.body_exited.connect(_on_interact_area_exited)
	interact_area.area_entered.connect(_on_interact_area_entered)
	interact_area.area_exited.connect(_on_interact_area_exited)

	slam_ring.visible = false
	spark_burst.visible = false

	refresh_rpg_stats_and_skin(true)
	mana_changed.emit(mana, MAX_MANA)
	form_changed.emit(current_form)


func refresh_rpg_stats_and_skin(refill_hp: bool = false) -> void:
	var rec: Dictionary = SaveData.load_record()
	var hp_lvl: int = int(rec.get("hp_level", 0))
	var pwr_lvl: int = int(rec.get("power_level", 0))
	var agi_lvl: int = int(rec.get("agility_level", 0))

	var old_max: int = max_hp
	max_hp = 5 + hp_lvl
	if refill_hp:
		current_hp = max_hp
	elif max_hp > old_max:
		current_hp = mini(max_hp, current_hp + (max_hp - old_max))
	_power_level = pwr_lvl
	slam_cooldown = maxf(0.35, 0.75 - float(agi_lvl) * 0.16)
	dash_cooldown = maxf(0.28, 0.60 - float(agi_lvl) * 0.13)
	hp_changed.emit(current_hp, max_hp)

	# Terapkan Skin Warna Topi & Slime yang sedang dipakai!
	var pal: Dictionary = SaveData.get_equipped_palette()
	_tint_subtree(form_jelly_visual, pal["jelly"] as Color, "Wand")
	_tint_subtree(form_stone_visual, pal["stone"] as Color, "")
	_tint_subtree(form_wisp_visual, pal["wisp"] as Color, "")
	_tint_subtree(hat_pivot, pal["hat"] as Color, "Band")
	var hat_band := hat_pivot.get_node_or_null("HatBand")
	if hat_band:
		_tint_subtree(hat_band, pal["band"] as Color, "")


func _tint_subtree(node: Node, col: Color, skip_substr: String) -> void:
	if node == null:
		return
	if not skip_substr.is_empty() and node.name.contains(skip_substr):
		return
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var mat := mi.get_active_material(0)
		if mat != null:
			var dup := mat.duplicate()
			if dup is ShaderMaterial:
				(dup as ShaderMaterial).set_shader_parameter("albedo_color", col)
			elif dup is StandardMaterial3D:
				(dup as StandardMaterial3D).albedo_color = col
			mi.set_surface_override_material(0, dup)
	for child in node.get_children():
		_tint_subtree(child, col, skip_substr)


func _physics_process(delta: float) -> void:
	_update_timers(delta)

	if _is_celebrating or _cinematic_locked:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		_update_procedural_animation(delta)
		return

	_handle_form_input()
	_handle_action_input()
	_handle_ultimate_input()
	_handle_interact_input()

	if _phantom_storm_timer > 0.0:
		_process_phantom_storm(delta)

	if _is_slamming:
		_process_ground_slam(delta)
	elif _is_dashing:
		_process_dash(delta)
	else:
		_process_normal_movement(delta)

	move_and_slide()

	# Simpan posisi aman saat berpijak di lantai & tangani jatuh ke jurang (ala Guardian Tales)
	if is_on_floor() and global_position.y > -0.5:
		_safe_pos_timer += delta
		if _safe_pos_timer >= 0.25:
			_safe_pos_timer = 0.0
			_last_safe_pos = global_position
	elif global_position.y < -3.2:
		_handle_pit_fall()

	# Deteksi mendarat -> squash & stretch + partikel debu + ayunan ujung topi
	if is_on_floor() and not _was_on_floor:
		_hat_tip_vel += 7.5
		if dust_particles:
			dust_particles.restart()
			dust_particles.emitting = true
		if current_form == Form.STONE:
			_trigger_squash(Vector3(1.3, 0.7, 1.3))
			camera_shake_requested.emit(0.2)
		else:
			_trigger_squash(Vector3(1.22, 0.78, 1.22))
	_was_on_floor = is_on_floor()

	_update_procedural_animation(delta)
	_update_drop_shadow()
	_update_throw_arc()
	_update_context_prompt()


# ==============================================================================
# GERAKAN & FISIKA
# ==============================================================================

func _get_move_input() -> Vector3:
	var input_2d := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_2d.length() < 0.05:
		return Vector3.ZERO
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return Vector3(input_2d.x, 0.0, input_2d.y)
	var cam_forward := -cam.global_transform.basis.z
	cam_forward.y = 0.0
	if cam_forward.length_squared() < 0.001:
		cam_forward = Vector3.FORWARD
	else:
		cam_forward = cam_forward.normalized()
	var cam_right := cam.global_transform.basis.x
	cam_right.y = 0.0
	cam_right = cam_right.normalized()
	return (cam_right * input_2d.x + cam_forward * (-input_2d.y)).normalized()


func _get_current_speed() -> float:
	var boost: float = 1.48 if _phantom_storm_timer > 0.0 else 1.0
	match current_form:
		Form.JELLY:
			return jelly_speed * (0.82 if carried_object != null else 1.0) * boost
		Form.STONE:
			return stone_speed * boost
		Form.WISP:
			return wisp_speed * boost
	return jelly_speed * boost


func set_on_ice(active: bool) -> void:
	if active:
		_ice_zone_count += 1
	else:
		_ice_zone_count = maxi(0, _ice_zone_count - 1)


func _process_normal_movement(delta: float) -> void:
	var move_dir := _get_move_input()
	var speed := _get_current_speed()
	var on_ice: bool = (_ice_zone_count > 0 and is_on_floor())

	if move_dir.length() > 0.05:
		move_dir = move_dir.normalized()
		facing_dir = move_dir
		var accel: float = 14.0 if current_form != Form.STONE else 9.0
		if on_ice and current_form != Form.STONE:
			accel = 2.8
		velocity.x = move_toward(velocity.x, move_dir.x * speed, accel * delta * 4.0)
		velocity.z = move_toward(velocity.z, move_dir.z * speed, accel * delta * 4.0)

		var target_yaw := atan2(move_dir.x, move_dir.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, rotation_speed * delta)
	else:
		var friction: float = 18.0 if current_form != Form.WISP else 10.0
		if on_ice:
			friction = 22.0 if current_form == Form.STONE else 1.1
		velocity.x = move_toward(velocity.x, 0.0, friction * delta * 4.0)
		velocity.z = move_toward(velocity.z, 0.0, friction * delta * 4.0)

	var updraft_lift := _get_active_updraft_lift()
	if updraft_lift > 0.0 and current_form == Form.WISP:
		velocity.y = move_toward(velocity.y, updraft_lift, 24.0 * delta)
	else:
		var grav_mult := 1.0
		if current_form == Form.STONE:
			grav_mult = stone_gravity_multiplier
		elif current_form == Form.WISP:
			grav_mult = wisp_gravity_multiplier

		if not is_on_floor():
			velocity.y -= gravity * grav_mult * delta
		elif velocity.y < 0.0:
			velocity.y = -0.5


# ==============================================================================
# SISTEM TRANSFORMASI 3 WUJUD
# ==============================================================================

func _handle_form_input() -> void:
	if _is_slamming or _is_dashing:
		return

	if Input.is_action_just_pressed("form_jelly"):
		try_switch_form(Form.JELLY)
	elif Input.is_action_just_pressed("form_stone"):
		try_switch_form(Form.STONE)
	elif Input.is_action_just_pressed("form_wisp"):
		try_switch_form(Form.WISP)
	elif Input.is_action_just_pressed("form_cycle"):
		var form_order: Array[Form] = [Form.JELLY, Form.STONE, Form.WISP]
		var next_index := (int(current_form) + 1) % form_order.size()
		try_switch_form(form_order[next_index])


func try_switch_form(target_form: Form) -> void:
	if target_form == current_form:
		return

	if current_form == Form.WISP and target_form != Form.WISP:
		if small_gap_check.has_overlapping_bodies():
			_trigger_squash(Vector3(1.18, 0.85, 1.18))
			if face_controller:
				face_controller.trigger_expression(FaceController.Mood.SHOCK, 0.55)
			feedback_message.emit("Terlalu sempit untuk membesar di dalam jeruji!")
			return

	if carried_object != null:
		_drop_carried_object()

	_apply_form_immediately(target_form)
	_play_transform_effect()
	form_changed.emit(current_form)


func _apply_form_immediately(form: Form) -> void:
	current_form = form

	form_jelly_visual.visible = (form == Form.JELLY)
	form_stone_visual.visible = (form == Form.STONE)
	form_wisp_visual.visible = (form == Form.WISP)

	if face_controller:
		face_controller.configure_for_form(int(form))

	var shape := body_collision.shape as CapsuleShape3D
	match form:
		Form.JELLY:
			if shape:
				shape.radius = 0.45
				shape.height = 1.0
				body_collision.position.y = 0.5
			hat_pivot.position = HAT_POS_JELLY
			hat_pivot.scale = Vector3.ONE
			hat_pivot.rotation.z = 0.0
			set_collision_mask_value(LAYER_SMALL_GAP, true)
			if _aura_light:
				_aura_light.light_color = Color(0.38, 0.92, 0.96, 1.0)
				_aura_light.light_energy = 0.8

		Form.STONE:
			if shape:
				shape.radius = 0.52
				shape.height = 1.1
				body_collision.position.y = 0.55
			hat_pivot.position = HAT_POS_STONE
			hat_pivot.scale = Vector3(1.06, 1.06, 1.06)
			hat_pivot.rotation.z = -0.14
			set_collision_mask_value(LAYER_SMALL_GAP, true)
			if _aura_light:
				_aura_light.light_color = Color(0.68, 0.45, 1.0, 1.0)
				_aura_light.light_energy = 0.7

		Form.WISP:
			if shape:
				shape.radius = 0.24
				shape.height = 0.65
				body_collision.position.y = 0.35
			hat_pivot.position = HAT_POS_WISP
			hat_pivot.scale = Vector3(0.72, 0.72, 0.72)
			hat_pivot.rotation.z = 0.0
			set_collision_mask_value(LAYER_SMALL_GAP, false)
			if _aura_light:
				_aura_light.light_color = Color(0.68, 0.96, 1.0, 1.0)
				_aura_light.light_energy = 1.25


func _play_transform_effect() -> void:
	visual_root.scale = Vector3(1.4, 0.6, 1.4)
	_target_visual_scale = Vector3.ONE
	_hat_tip_vel -= 10.0
	if face_controller and current_form != Form.STONE:
		face_controller.trigger_expression(FaceController.Mood.HAPPY, 0.4)
	if transform_particles:
		transform_particles.restart()
		transform_particles.emitting = true
	SoundFX.play("transform", -6.0)


func is_heavy() -> bool:
	return current_form == Form.STONE


func is_light() -> bool:
	return current_form == Form.WISP


# ==============================================================================
# ABILITY UTAMA (SPASI / KLIK KIRI)
# ==============================================================================

func _handle_action_input() -> void:
	if not Input.is_action_just_pressed("action_primary"):
		return

	if carried_object != null:
		_throw_carried_object()
		return

	match current_form:
		Form.JELLY:
			_do_jelly_magic_burst()
		Form.STONE:
			_start_ground_slam()
		Form.WISP:
			_start_wisp_dash()


func _do_jelly_magic_burst() -> void:
	if _attack_timer > 0.0:
		return
	# Combo 3-Hit Jelly Mage: 1 (Bolt) -> 2 (Twin Bolt) -> 3 (Arcane Nova 360!)
	if _combo_window > 0.0:
		_combo_step = (_combo_step + 1) % 3
	else:
		_combo_step = 0
	_combo_window = 0.92
	_attack_timer = 0.36 if _combo_step == 2 else 0.28

	_trigger_squash(Vector3(0.76, 1.32, 1.24) if _combo_step == 2 else Vector3(0.82, 1.24, 1.18))
	if face_controller:
		face_controller.trigger_expression(FaceController.Mood.FOCUS, 0.38)
	if anim_player and anim_player.has_animation("cast_magic"):
		anim_player.play("cast_magic")
	SoundFX.play("magic", -5.0 if _combo_step == 2 else -7.0)

	# Putaran 360 derajat keren pada Hit ke-3 (Arcane Nova)
	if _combo_step == 2 and visual_root:
		var spin_tw := create_tween()
		spin_tw.tween_property(visual_root, "rotation:y", visual_root.rotation.y + TAU, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	spark_burst.visible = true
	spark_burst.scale = Vector3(0.25, 0.25, 0.25)
	var burst_target := Vector3(2.15, 2.15, 2.15) if _combo_step == 2 else Vector3(1.4, 1.4, 1.4)
	var tween := create_tween()
	tween.tween_property(spark_burst, "scale", burst_target, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func(): spark_burst.visible = false)

	var hit_nodes: Array[Node] = []
	for node in _nearby_interactables:
		if is_instance_valid(node) and node.has_method("on_magic_hit"):
			hit_nodes.append(node)

	var reach_fwd: float = 3.8 if _combo_step == 2 else 3.1
	var reach_self: float = 3.6 if _combo_step == 2 else 2.7
	var forward_point := global_position + Vector3(sin(visual_root.rotation.y), 0.0, cos(visual_root.rotation.y)) * 1.25
	for node in get_tree().get_nodes_in_group("magic_targets"):
		if is_instance_valid(node) and node is Node3D and not hit_nodes.has(node):
			var npos: Vector3 = (node as Node3D).global_position
			var dy: float = abs(npos.y - global_position.y)
			var flat_fwd: float = Vector2(npos.x - forward_point.x, npos.z - forward_point.z).length()
			var flat_self: float = Vector2(npos.x - global_position.x, npos.z - global_position.z).length()
			if dy <= 2.6 and (flat_fwd <= reach_fwd or flat_self <= reach_self) and node.has_method("on_magic_hit"):
				hit_nodes.append(node)

	for node in hit_nodes:
		node.on_magic_hit(global_position, facing_dir)
		add_mana(14.0)

	# Tembakkan Proyektil Sihir 3D sesuai langkah Combo (1 Bolt / 2 Twin / 3 Fan Nova!)
	var cast_dir := Vector3(sin(visual_root.rotation.y), 0.0, cos(visual_root.rotation.y)).normalized()
	var parent_world := get_parent()
	if parent_world:
		var angles: Array[float] = [0.0]
		var b_color := Color(0.35, 0.96, 1.0, 1.0)
		var b_scale: float = 1.0
		if _combo_step == 1:
			angles = [-11.0, 11.0]
			b_color = Color(0.42, 1.0, 0.86, 1.0)
		elif _combo_step == 2:
			angles = [-18.0, 0.0, 18.0]
			b_color = Color(1.0, 0.82, 0.32, 1.0)
			b_scale = 1.25
			JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 1.85, 0.0), "ARCANE NOVA!", Color(1.0, 0.86, 0.35, 1.0), 30)

		for deg in angles:
			var bdir := cast_dir.rotated(Vector3.UP, deg_to_rad(deg)).normalized()
			var bolt := ArcaneBoltScript.new()
			bolt.direction = bdir
			bolt.speed = 16.5 + float(_power_level) * 2.2
			bolt.bolt_color = b_color
			bolt.bolt_scale = b_scale + float(_power_level) * 0.18
			bolt.owner_player = self
			bolt.excluded_targets = hit_nodes.duplicate()
			parent_world.add_child(bolt)
			bolt.global_position = global_position + bdir * 0.85 + Vector3(0.0, 0.72, 0.0)


# ==============================================================================
# MANA GAUGE & ULTIMATE SKILL [F] — "THE SHIFTING NOVA" (3 JURUS PER WUJUD!)
# ==============================================================================

func add_mana(amount: float) -> void:
	if amount <= 0.0:
		return
	var mult: float = 1.0 + float(_power_level) * 0.22
	var prev: float = mana
	mana = clampf(mana + amount * mult, 0.0, MAX_MANA)
	if abs(mana - prev) > 0.01:
		mana_changed.emit(mana, MAX_MANA)
	if mana >= MAX_MANA and not _mana_ready_notified:
		_mana_ready_notified = true
		SoundFX.play("star", -6.0)
		JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 2.0, 0.0), "★ ULTIMATE [F] SIAP!", Color(1.0, 0.88, 0.3, 1.0), 34)
		feedback_message.emit("Mana Penuh! Tekan [F] untuk melancarkan ULTIMATE sesuai wujud aktif!")


func _handle_ultimate_input() -> void:
	if not Input.is_action_just_pressed("ultimate"):
		return
	if mana < MAX_MANA:
		feedback_message.emit("Mana belum penuh (%d%%)! Kumpulkan koin atau serang musuh untuk mengisi [F] Ultimate." % int(mana))
		return
	if _is_slamming or _is_dashing:
		return
	_cast_ultimate()


func _cast_ultimate() -> void:
	mana = 0.0
	_mana_ready_notified = false
	mana_changed.emit(mana, MAX_MANA)
	_invuln_timer = maxf(_invuln_timer, 1.1)
	camera_shake_requested.emit(0.45)
	JuiceFX.hit_stop(self, 0.09)
	SoundFX.play("shield_break", -2.0)
	if face_controller:
		face_controller.trigger_expression(FaceController.Mood.FOCUS, 1.2)

	match current_form:
		Form.JELLY:
			_ultimate_jelly_starfall()
		Form.STONE:
			_ultimate_stone_titan_quake()
		Form.WISP:
			_ultimate_wisp_phantom_storm()


func _ultimate_jelly_starfall() -> void:
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 2.2, 0.0), "★ STARFALL BARRAGE!", Color(0.42, 0.98, 1.0, 1.0), 42)
	feedback_message.emit("ULTIMATE JELLY: Starfall Barrage — 8 Bola Sihir Homing!")
	_trigger_squash(Vector3(0.75, 1.45, 0.75))
	var parent_world := get_parent()
	if parent_world == null:
		return
	for i in range(8):
		var angle := float(i) * (TAU / 8.0)
		var dir := Vector3(sin(angle), 0.25, cos(angle)).normalized()
		var bolt := ArcaneBoltScript.new()
		bolt.direction = dir
		bolt.speed = 18.0
		bolt.max_lifetime = 1.65
		bolt.is_homing = true
		bolt.bolt_color = Color(1.0, 0.82, 0.32, 1.0) if i % 2 == 0 else Color(0.38, 0.96, 1.0, 1.0)
		bolt.bolt_scale = 1.35
		bolt.owner_player = null # Ultimate tidak langsung isi balik mana sendiri
		parent_world.add_child(bolt)
		bolt.global_position = global_position + Vector3(sin(angle) * 0.9, 1.05, cos(angle) * 0.9)


func _ultimate_stone_titan_quake() -> void:
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 2.3, 0.0), "★ TITAN QUAKE!", Color(1.0, 0.65, 0.22, 1.0), 44)
	feedback_message.emit("ULTIMATE STONE: Titan Quake — 3 Gelombang Gempa Penghancur Perisai!")
	_trigger_squash(Vector3(1.65, 0.45, 1.65))
	_spawn_slam_crater()
	for wave in range(3):
		if not is_instance_valid(self):
			return
		SoundFX.play("slam", -2.0)
		camera_shake_requested.emit(0.38)
		_spawn_quake_ring(6.8)
		for node in get_tree().get_nodes_in_group("slam_targets"):
			if is_instance_valid(node) and node is Node3D:
				var npos: Vector3 = (node as Node3D).global_position
				var flat_d: float = Vector2(npos.x - global_position.x, npos.z - global_position.z).length()
				if flat_d <= 6.8 and abs(npos.y - global_position.y) <= 3.0 and node.has_method("on_ground_slam"):
					node.on_ground_slam(global_position, 6.8)
		await get_tree().create_timer(0.28).timeout


func _spawn_quake_ring(target_radius: float) -> void:
	var parent_world := get_parent()
	if parent_world == null:
		return
	var ring_inst := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 1.0
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.72, 0.22, 0.88)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.52, 0.14, 1.0)
	mat.emission_energy_multiplier = 2.4
	torus.material = mat
	ring_inst.mesh = torus
	parent_world.add_child(ring_inst)
	ring_inst.global_position = global_position + Vector3(0.0, 0.16, 0.0)
	ring_inst.scale = Vector3(0.5, 0.25, 0.5)
	var tw := ring_inst.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring_inst, "scale", Vector3(target_radius, 0.25, target_radius), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.34)
	tw.chain().tween_callback(ring_inst.queue_free)


func _ultimate_wisp_phantom_storm() -> void:
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 2.2, 0.0), "★ PHANTOM STORM!", Color(0.45, 0.96, 1.0, 1.0), 42)
	feedback_message.emit("ULTIMATE WISP: Phantom Storm — Kebal & Badai Petir 3,6 Detik!")
	_phantom_storm_timer = 3.6
	_phantom_zap_timer = 0.0
	_invuln_timer = maxf(_invuln_timer, 3.6)


func _process_phantom_storm(delta: float) -> void:
	_phantom_storm_timer = maxf(0.0, _phantom_storm_timer - delta)
	_dash_ghost_timer -= delta
	if _dash_ghost_timer <= 0.0:
		_dash_ghost_timer = 0.075
		_spawn_wisp_afterimage()

	_phantom_zap_timer -= delta
	if _phantom_zap_timer <= 0.0:
		_phantom_zap_timer = 0.42
		for node in get_tree().get_nodes_in_group("magic_targets"):
			if is_instance_valid(node) and node is Node3D:
				var npos: Vector3 = (node as Node3D).global_position
				var flat_d: float = Vector2(npos.x - global_position.x, npos.z - global_position.z).length()
				if flat_d <= 4.6 and abs(npos.y - global_position.y) <= 2.8 and node.has_method("on_magic_hit"):
					node.on_magic_hit(global_position, facing_dir)
					SoundFX.play("magic", -6.0)
					JuiceFX.spawn_callout(self, npos + Vector3(0.0, 1.6, 0.0), "⚡ ZAP!", Color(0.45, 0.98, 1.0, 1.0), 30)


func set_showcase_mood(mood_idx: int) -> void:
	if face_controller == null:
		return
	var moods: Array = [
		FaceController.Mood.NORMAL,
		FaceController.Mood.FOCUS,
		FaceController.Mood.EFFORT,
		FaceController.Mood.SHOCK,
		FaceController.Mood.HAPPY,
	]
	var clamped: int = clampi(mood_idx, 0, moods.size() - 1)
	face_controller.set_base_expression(moods[clamped])


func _start_ground_slam() -> void:
	if _is_slamming or _slam_cd_timer > 0.0:
		return
	_is_slamming = true
	_slam_phase = 1
	_slam_timer = 0.16
	velocity.x *= 0.2
	velocity.z *= 0.2
	velocity.y = slam_jump_velocity
	_trigger_squash(Vector3(0.74, 1.38, 0.74))
	if face_controller:
		face_controller.trigger_expression(FaceController.Mood.FOCUS, 0.7)


func _process_ground_slam(delta: float) -> void:
	if _slam_phase == 1:
		_slam_timer -= delta
		velocity.y -= gravity * 0.5 * delta
		if _slam_timer <= 0.0:
			_slam_phase = 2
			velocity.y = -slam_fall_speed
	elif _slam_phase == 2:
		velocity.y = -slam_fall_speed
		if is_on_floor():
			_finish_ground_slam()


func _finish_ground_slam() -> void:
	_is_slamming = false
	_slam_phase = 0
	_slam_cd_timer = slam_cooldown
	_trigger_squash(Vector3(1.5, 0.52, 1.5))
	_hat_tip_vel += 14.0
	camera_shake_requested.emit(0.45)
	SoundFX.play("slam", -3.0)

	if dust_particles:
		dust_particles.restart()
		dust_particles.emitting = true

	slam_ring.visible = true
	slam_ring.scale = Vector3(0.3, 1.0, 0.3)
	var mat := slam_ring.get_active_material(0)
	if mat is StandardMaterial3D:
		mat.albedo_color.a = 0.85

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(slam_ring, "scale", Vector3(slam_radius * 1.1, 1.0, slam_radius * 1.1), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if mat is StandardMaterial3D:
		tween.tween_property(mat, "albedo_color:a", 0.0, 0.24)
	tween.chain().tween_callback(func(): slam_ring.visible = false)

	for node in get_tree().get_nodes_in_group("slam_targets"):
		if is_instance_valid(node) and node is Node3D:
			var npos: Vector3 = (node as Node3D).global_position
			var flat_dist: float = Vector2(npos.x - global_position.x, npos.z - global_position.z).length()
			var dy: float = abs(npos.y - global_position.y)
			if flat_dist <= slam_radius and dy <= 2.8 and node.has_method("on_ground_slam"):
				node.on_ground_slam(global_position, slam_radius)

	# Upgrade #8: Efek Retakan Kawah Lantai sementara di titik benturan Ground Slam!
	_spawn_slam_crater()


func _spawn_slam_crater() -> void:
	var parent_world := get_parent()
	if parent_world == null:
		return
	var crater := Node3D.new()
	parent_world.add_child(crater)
	crater.global_position = Vector3(global_position.x, global_position.y + 0.03, global_position.z)

	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.08, 0.07, 0.12, 0.78)
	mat.roughness = 0.95

	var ring := TorusMesh.new()
	ring.inner_radius = 0.85
	ring.outer_radius = 1.32
	ring.material = mat
	var ring_inst := MeshInstance3D.new()
	ring_inst.mesh = ring
	ring_inst.scale = Vector3(1.0, 0.12, 1.0)
	crater.add_child(ring_inst)

	# 6 garis retakan radial dari pusat benturan
	for i in range(6):
		var crack := BoxMesh.new()
		crack.size = Vector3(0.14, 0.025, 2.35)
		crack.material = mat
		var c_inst := MeshInstance3D.new()
		c_inst.mesh = crack
		c_inst.rotation_degrees.y = float(i) * 60.0 + randf_range(-10.0, 10.0)
		crater.add_child(c_inst)

	crater.scale = Vector3(0.45, 1.0, 0.45)
	var tw := crater.create_tween()
	tw.tween_property(crater, "scale", Vector3(1.12, 1.0, 1.12), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(3.0)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.9)
	tw.tween_callback(crater.queue_free)


func _start_wisp_dash() -> void:
	if _is_dashing or _dash_cd_timer > 0.0:
		return
	var input_dir := _get_move_input()
	_dash_dir = input_dir.normalized() if input_dir.length() > 0.1 else facing_dir.normalized()
	facing_dir = _dash_dir
	visual_root.rotation.y = atan2(_dash_dir.x, _dash_dir.z)
	_is_dashing = true
	_dash_timer = dash_duration
	_dash_cd_timer = dash_cooldown
	_dash_ghost_timer = 0.0
	_spawn_wisp_afterimage()
	_trigger_squash(Vector3(0.68, 0.84, 1.48))
	_hat_tip_vel -= 12.0
	if face_controller:
		face_controller.trigger_expression(FaceController.Mood.FOCUS, 0.3)
	if dust_particles:
		dust_particles.restart()
		dust_particles.emitting = true
	SoundFX.play("dash", -7.0)


func _process_dash(delta: float) -> void:
	_dash_timer -= delta
	_dash_ghost_timer -= delta
	if _dash_ghost_timer <= 0.0:
		_dash_ghost_timer = 0.055
		_spawn_wisp_afterimage()
	velocity.x = _dash_dir.x * dash_speed
	velocity.z = _dash_dir.z * dash_speed
	velocity.y = 0.0
	if _dash_timer <= 0.0:
		_is_dashing = false
		velocity.x *= 0.45
		velocity.z *= 0.45


func _spawn_wisp_afterimage() -> void:
	var parent_world := get_parent()
	if parent_world == null:
		return
	var ghost := Node3D.new()
	parent_world.add_child(ghost)
	ghost.global_position = global_position + Vector3(0.0, 0.42, 0.0)
	ghost.rotation.y = visual_root.rotation.y

	var gmat := StandardMaterial3D.new()
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.albedo_color = Color(0.32, 0.92, 1.0, 0.52)
	gmat.emission_enabled = true
	gmat.emission = Color(0.26, 0.85, 1.0, 1.0)
	gmat.emission_energy_multiplier = 1.8

	var body := SphereMesh.new()
	body.radius = 0.28
	body.height = 0.52
	body.material = gmat
	var b_inst := MeshInstance3D.new()
	b_inst.mesh = body
	ghost.add_child(b_inst)

	var hat := CylinderMesh.new()
	hat.top_radius = 0.02
	hat.bottom_radius = 0.24
	hat.height = 0.36
	hat.material = gmat
	var h_inst := MeshInstance3D.new()
	h_inst.mesh = hat
	h_inst.position.y = 0.36
	ghost.add_child(h_inst)

	var tw := ghost.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ghost, "scale", Vector3(0.45, 0.55, 0.45), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(gmat, "albedo_color:a", 0.0, 0.28)
	tw.chain().tween_callback(ghost.queue_free)


# ==============================================================================
# INTERAKSI & ANGKAT-LEMPAR ALA GUARDIAN TALES
# ==============================================================================

func _handle_interact_input() -> void:
	if not Input.is_action_just_pressed("interact"):
		return

	if carried_object != null:
		_throw_carried_object()
		return

	var target := _find_closest_interactable()
	if target == null:
		return

	if target.has_method("interact"):
		target.interact(self)
		_trigger_squash(Vector3(1.16, 0.86, 1.16))
		if face_controller:
			face_controller.trigger_expression(FaceController.Mood.HAPPY, 0.45)
		return

	if target.has_method("pick_up"):
		if current_form != Form.JELLY:
			feedback_message.emit("Ubah ke Wujud Jelly [1] untuk mengangkat benda!")
			return
		_pick_up_object(target)


func _pick_up_object(obj: Node3D) -> void:
	carried_object = obj
	obj.pick_up(carry_point)
	_trigger_squash(Vector3(1.24, 0.76, 1.24))
	if face_controller:
		face_controller.set_base_expression(FaceController.Mood.EFFORT)
	SoundFX.play("pickup", -7.0)


func _drop_carried_object() -> void:
	if carried_object == null:
		return
	var obj := carried_object
	carried_object = null
	var drop_pos := global_position + facing_dir.normalized() * 1.1 + Vector3(0.0, 0.5, 0.0)
	obj.drop_at(drop_pos, Vector3.ZERO)
	if face_controller and current_form == Form.JELLY:
		face_controller.set_base_expression(FaceController.Mood.NORMAL)


func _throw_carried_object() -> void:
	if carried_object == null:
		return
	var obj := carried_object
	carried_object = null
	var throw_dir := Vector3(sin(visual_root.rotation.y), 0.0, cos(visual_root.rotation.y)).normalized()
	var launch_pos := global_position + throw_dir * 0.9 + Vector3(0.0, 1.15, 0.0)
	var launch_vel := throw_dir * throw_forward_speed + Vector3(0.0, throw_upward_speed, 0.0)
	obj.drop_at(launch_pos, launch_vel)
	_trigger_squash(Vector3(0.84, 1.26, 1.16))
	if face_controller:
		face_controller.set_base_expression(FaceController.Mood.NORMAL)
		face_controller.trigger_expression(FaceController.Mood.FOCUS, 0.35)
	SoundFX.play("throw", -7.0)


func _find_closest_interactable() -> Node:
	var closest: Node = null
	var min_dist := INF
	for node in _nearby_interactables:
		if not is_instance_valid(node) or node == carried_object:
			continue
		if node is Node3D:
			var d := global_position.distance_to(node.global_position)
			if d < min_dist:
				min_dist = d
				closest = node
	return closest


func _on_interact_area_entered(node: Node) -> void:
	if node == self:
		return
	if node.has_method("interact") or node.has_method("pick_up") or node.has_method("on_magic_hit"):
		if not _nearby_interactables.has(node):
			_nearby_interactables.append(node)


func _on_interact_area_exited(node: Node) -> void:
	_nearby_interactables.erase(node)


# ==============================================================================
# ARUS ANGIN, DAMAGE & SELEBRASI
# ==============================================================================

func enter_updraft(updraft_area: Area3D) -> void:
	if updraft_area and not _active_updrafts.has(updraft_area):
		_active_updrafts.append(updraft_area)


func exit_updraft(updraft_area: Area3D) -> void:
	_active_updrafts.erase(updraft_area)


func _get_active_updraft_lift() -> float:
	if _active_updrafts.is_empty():
		return 0.0
	var max_lift := 0.0
	var still_valid: Array[Area3D] = []
	for u in _active_updrafts:
		if not is_instance_valid(u):
			continue
		if not u.overlaps_body(self):
			continue
		still_valid.append(u)
		if u.has_method("is_lifting_point"):
			if u.is_lifting_point(global_position):
				max_lift = maxf(max_lift, float(u.get("lift_speed")))
		else:
			max_lift = maxf(max_lift, 9.0)
	_active_updrafts = still_valid
	return max_lift


func _setup_aura_light() -> void:
	_aura_light = OmniLight3D.new()
	_aura_light.name = "PipAuraLight"
	_aura_light.position = Vector3(0.0, 0.9, 0.0)
	_aura_light.omni_range = 5.2
	_aura_light.light_energy = 0.8
	_aura_light.light_color = Color(0.38, 0.92, 0.96, 1.0)
	_aura_light.shadow_enabled = false
	add_child(_aura_light)


func _setup_drop_shadow() -> void:
	_shadow_ray = RayCast3D.new()
	_shadow_ray.name = "DropShadowRay"
	_shadow_ray.position = Vector3(0.0, 0.35, 0.0)
	_shadow_ray.target_position = Vector3(0.0, -12.0, 0.0)
	_shadow_ray.collision_mask = LAYER_WORLD
	_shadow_ray.enabled = true
	add_child(_shadow_ray)

	_shadow_disc = MeshInstance3D.new()
	_shadow_disc.name = "DropShadowDisc"
	_shadow_disc.top_level = true
	_shadow_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.52
	cyl.bottom_radius = 0.52
	cyl.height = 0.015
	cyl.radial_segments = 20
	_shadow_mat = StandardMaterial3D.new()
	_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_mat.albedo_color = Color(0.03, 0.02, 0.06, 0.48)
	cyl.material = _shadow_mat
	_shadow_disc.mesh = cyl
	add_child(_shadow_disc)


func _update_drop_shadow() -> void:
	if _shadow_ray == null or _shadow_disc == null:
		return
	if _shadow_ray.is_colliding():
		var hit_pt: Vector3 = _shadow_ray.get_collision_point()
		var height: float = maxf(0.0, global_position.y - hit_pt.y)
		_shadow_disc.visible = true
		_shadow_disc.global_position = hit_pt + Vector3(0.0, 0.03, 0.0)
		var form_scale: float = 0.65 if current_form == Form.WISP else (1.12 if current_form == Form.STONE else 0.95)
		var height_shrink: float = clampf(1.0 - height * 0.14, 0.38, 1.0)
		var s: float = form_scale * height_shrink
		_shadow_disc.scale = Vector3(s, 1.0, s)
		if _shadow_mat:
			_shadow_mat.albedo_color.a = clampf(0.52 - height * 0.08, 0.18, 0.52)
	else:
		_shadow_disc.visible = false


func _setup_throw_arc() -> void:
	_arc_mat = StandardMaterial3D.new()
	_arc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_arc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_arc_mat.albedo_color = Color(1.0, 0.78, 0.25, 0.88)

	var dot_mesh := SphereMesh.new()
	dot_mesh.radius = 0.085
	dot_mesh.height = 0.17
	dot_mesh.radial_segments = 10
	dot_mesh.rings = 6
	dot_mesh.material = _arc_mat

	for i in range(14):
		var dot := MeshInstance3D.new()
		dot.top_level = true
		dot.visible = false
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dot.mesh = dot_mesh
		add_child(dot)
		_arc_dots.append(dot)

	_arc_ring = MeshInstance3D.new()
	_arc_ring.top_level = true
	_arc_ring.visible = false
	_arc_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.42
	ring_mesh.outer_radius = 0.56
	ring_mesh.rings = 20
	ring_mesh.ring_segments = 10
	ring_mesh.material = _arc_mat
	_arc_ring.mesh = ring_mesh
	add_child(_arc_ring)


func _update_throw_arc() -> void:
	if _arc_ring == null or _arc_dots.is_empty():
		return
	if carried_object == null or _cinematic_locked or _is_celebrating:
		_arc_ring.visible = false
		for d in _arc_dots:
			d.visible = false
		return

	# Warna garis menyesuaikan benda (oranye untuk Api/Bom, cyan-emas untuk Kotak)
	if _arc_mat:
		if carried_object.is_in_group("fire_sources") or carried_object is MagicBomb:
			_arc_mat.albedo_color = Color(1.0, 0.56, 0.18, 0.9)
		else:
			_arc_mat.albedo_color = Color(0.42, 0.95, 0.96, 0.88)

	var throw_dir := Vector3(sin(visual_root.rotation.y), 0.0, cos(visual_root.rotation.y)).normalized()
	var launch_pos := global_position + throw_dir * 0.9 + Vector3(0.0, 1.15, 0.0)
	var launch_vel := throw_dir * throw_forward_speed + Vector3(0.0, throw_upward_speed, 0.0)
	var space_state := get_world_3d().direct_space_state

	var prev_pt := launch_pos
	var landed: bool = false
	var land_pos := launch_pos

	for i in range(_arc_dots.size()):
		var dot := _arc_dots[i]
		if landed:
			dot.visible = false
			continue
		var t: float = float(i + 1) * 0.075
		var pt := launch_pos + launch_vel * t + Vector3(0.0, -4.9 * t * t, 0.0)

		var mask_bits: int = (1 << (LAYER_WORLD - 1)) | (1 << (LAYER_ENEMIES - 1))
		var query := PhysicsRayQueryParameters3D.create(prev_pt, pt, mask_bits)
		var hit: Dictionary = space_state.intersect_ray(query)
		if not hit.is_empty():
			landed = true
			land_pos = hit["position"] as Vector3
			dot.visible = false
		else:
			dot.visible = true
			dot.global_position = pt
			var dot_s: float = lerpf(1.0, 0.55, float(i) / float(_arc_dots.size()))
			dot.scale = Vector3(dot_s, dot_s, dot_s)
			prev_pt = pt
			land_pos = pt

	_arc_ring.visible = true
	_arc_ring.global_position = land_pos + Vector3(0.0, 0.06, 0.0)
	var pulse: float = 1.0 + sin(_walk_bob_time * 2.5) * 0.1
	_arc_ring.scale = Vector3(pulse, 1.0, pulse)


func is_invulnerable() -> bool:
	return _is_dashing or _invuln_timer > 0.0 or _is_celebrating or _cinematic_locked


func set_cinematic_lock(locked: bool) -> void:
	_cinematic_locked = locked
	if locked:
		_is_dashing = false
		_is_slamming = false
		velocity.x = 0.0
		velocity.z = 0.0


func take_damage(amount: int) -> void:
	if is_invulnerable():
		return
	current_hp = max(0, current_hp - amount)
	_invuln_timer = 1.0
	hp_changed.emit(current_hp, max_hp)
	_trigger_squash(Vector3(1.38, 0.62, 1.38))
	_hat_tip_vel += 14.0
	if face_controller:
		face_controller.trigger_expression(FaceController.Mood.SHOCK, 0.9)
	camera_shake_requested.emit(0.35)
	SoundFX.play("hurt", -4.0)
	if current_hp == 0:
		feedback_message.emit("HP habis! Tekan [R] untuk mengulang Dungeon.")


func heal(amount: int) -> void:
	current_hp = min(max_hp, current_hp + amount)
	hp_changed.emit(current_hp, max_hp)
	_trigger_squash(Vector3(0.88, 1.24, 0.88))
	if face_controller:
		face_controller.trigger_expression(FaceController.Mood.HAPPY, 0.8)
	SoundFX.play("heal", -5.0)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 1.4, 0.0), "+%d HP" % amount, Color(0.32, 0.98, 0.56, 1.0), 34)


func _handle_pit_fall() -> void:
	velocity = Vector3.ZERO
	_active_updrafts.clear()
	global_position = _last_safe_pos + Vector3(0.0, 0.6, 0.0)
	_invuln_timer = 0.0
	take_damage(1)
	if current_hp > 0:
		feedback_message.emit("Terjatuh! Kembali ke pijakan aman (-1 HP)")


func play_victory_celebration() -> void:
	_is_celebrating = true
	if current_form != Form.JELLY:
		_apply_form_immediately(Form.JELLY)
		_play_transform_effect()
		form_changed.emit(current_form)
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var to_cam := cam.global_position - global_position
		visual_root.rotation.y = atan2(to_cam.x, to_cam.z)
	else:
		visual_root.rotation.y = 0.0
	velocity.y = 6.5
	_trigger_squash(Vector3(0.8, 1.32, 0.8))
	if face_controller:
		face_controller.set_base_expression(FaceController.Mood.HAPPY)
	if anim_player and anim_player.has_animation("victory_dance"):
		anim_player.play("victory_dance")


# ==============================================================================
# ANIMASI PROSEDURAL (SQUASH-STRETCH, LENGAN, ORBIT WISP & TOPI 2-SEGMEN)
# ==============================================================================

func _trigger_squash(new_scale: Vector3) -> void:
	visual_root.scale = new_scale


func _update_procedural_animation(delta: float) -> void:
	# 1. Spring kembalikan skala VisualRoot ke (1,1,1) secara kenyal
	var stiffness := 180.0 if current_form != Form.STONE else 140.0
	var damping := 14.0
	var force := (_target_visual_scale - visual_root.scale) * stiffness
	_visual_scale_velocity += force * delta
	_visual_scale_velocity *= max(0.0, 1.0 - damping * delta)
	visual_root.scale += _visual_scale_velocity * delta

	var horiz_speed := Vector2(velocity.x, velocity.z).length()

	# 2. Gerak jalan memantul / melayang + animasi lengan Jelly & orbit Wisp
	if current_form == Form.WISP:
		_walk_bob_time += delta * 5.0
		form_wisp_visual.position.y = 0.38 + sin(_walk_bob_time) * 0.08
		hat_pivot.position.y = HAT_POS_WISP.y + sin(_walk_bob_time - 0.5) * 0.07
		if wisp_orbit:
			wisp_orbit.rotation.y += delta * 3.4
	elif horiz_speed > 0.35 and is_on_floor():
		var freq := 13.0 if current_form == Form.JELLY else 8.0
		var amp := 0.14 if current_form == Form.JELLY else 0.06
		_walk_bob_time += delta * freq
		var bounce: float = abs(sin(_walk_bob_time))
		visual_root.position.y = bounce * amp
	else:
		_walk_bob_time += delta * 3.2
		visual_root.position.y = lerp(visual_root.position.y, 0.0, 12.0 * delta)
		var breath := sin(_walk_bob_time) * 0.032
		if current_form == Form.JELLY:
			form_jelly_visual.scale = Vector3(1.0 + breath, 1.0 - breath, 1.0 + breath)

	# Animasi lengan Jelly (mengayun saat jalan, mengangkat ke atas saat membawa kotak/bom!)
	if current_form == Form.JELLY and arm_left and arm_right:
		if carried_object != null:
			arm_left.rotation.x = lerp(arm_left.rotation.x, deg_to_rad(-135.0), 14.0 * delta)
			arm_right.rotation.x = lerp(arm_right.rotation.x, deg_to_rad(-135.0), 14.0 * delta)
		elif horiz_speed > 0.35:
			var swing := sin(_walk_bob_time) * 0.55
			arm_left.rotation.x = lerp(arm_left.rotation.x, swing, 16.0 * delta)
			arm_right.rotation.x = lerp(arm_right.rotation.x, -swing, 16.0 * delta)
		else:
			arm_left.rotation.x = lerp(arm_left.rotation.x, 0.0, 10.0 * delta)
			arm_right.rotation.x = lerp(arm_right.rotation.x, 0.0, 10.0 * delta)

		# Tongkat sihir mengambang lembut di samping kanan Pip
		if wand_pivot and not (anim_player and anim_player.is_playing() and anim_player.current_animation == "cast_magic"):
			wand_pivot.position.y = 0.52 + sin(_walk_bob_time * 0.8) * 0.06

	# 3. Secondary Motion Topi Penyihir (pangkal topi + ujung topi berpegas!)
	var speed_ratio := clampf(horiz_speed / 8.0, 0.0, 1.0)
	var target_pitch := -speed_ratio * 0.26
	hat_pivot.rotation.x = lerp(hat_pivot.rotation.x, target_pitch, 9.0 * delta)

	if hat_tip_pivot:
		var tip_target := -0.22 - speed_ratio * 0.52
		var tip_force := (tip_target - _hat_tip_angle) * 110.0
		_hat_tip_vel += tip_force * delta
		_hat_tip_vel *= max(0.0, 1.0 - 9.5 * delta)
		_hat_tip_angle = clampf(_hat_tip_angle + _hat_tip_vel * delta, -1.15, 0.55)
		hat_tip_pivot.rotation.x = _hat_tip_angle


func _update_timers(delta: float) -> void:
	if _slam_cd_timer > 0.0:
		_slam_cd_timer = max(0.0, _slam_cd_timer - delta)
	if _dash_cd_timer > 0.0:
		_dash_cd_timer = max(0.0, _dash_cd_timer - delta)
	if _attack_timer > 0.0:
		_attack_timer = maxf(0.0, _attack_timer - delta)
	if _combo_window > 0.0:
		_combo_window = maxf(0.0, _combo_window - delta)
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)
	if mana < MAX_MANA and not _cinematic_locked and not _is_celebrating:
		add_mana(2.4 * delta)


func _update_context_prompt() -> void:
	var prompt := ""
	if carried_object != null:
		prompt = "[E / Klik Kiri] Lempar Benda"
	else:
		var target := _find_closest_interactable()
		if target != null and target.has_method("get_prompt_text"):
			prompt = target.get_prompt_text(self)

	if prompt != _last_prompt:
		_last_prompt = prompt
		prompt_changed.emit(prompt)


func _setup_particles() -> void:
	if transform_particles:
		var proc_mat := ParticleProcessMaterial.new()
		proc_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		proc_mat.emission_sphere_radius = 0.35
		proc_mat.direction = Vector3(0.0, 1.0, 0.0)
		proc_mat.spread = 180.0
		proc_mat.initial_velocity_min = 2.6
		proc_mat.initial_velocity_max = 5.4
		proc_mat.gravity = Vector3(0.0, -3.5, 0.0)
		proc_mat.scale_min = 0.45
		proc_mat.scale_max = 1.05
		transform_particles.process_material = proc_mat

	if dust_particles:
		var dust_mat := ParticleProcessMaterial.new()
		dust_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		dust_mat.emission_ring_radius = 0.42
		dust_mat.emission_ring_inner_radius = 0.15
		dust_mat.emission_ring_height = 0.05
		dust_mat.direction = Vector3(0.0, 0.6, 0.0)
		dust_mat.spread = 120.0
		dust_mat.initial_velocity_min = 1.2
		dust_mat.initial_velocity_max = 2.6
		dust_mat.gravity = Vector3(0.0, -2.0, 0.0)
		dust_mat.scale_min = 0.35
		dust_mat.scale_max = 0.8
		dust_particles.process_material = dust_mat
