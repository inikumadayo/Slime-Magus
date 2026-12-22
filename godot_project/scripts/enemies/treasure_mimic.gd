extends CharacterBody3D
class_name TreasureMimic

## Tahap 1 Ekspansi B: Musuh Kejutan — Treasure Mimic!
## Menyamar sebagai peti emas biasa di sudut rahasia Zona 2, lalu melompat & mengejar saat Pip mendekat!
## Mengalahkannya menjatuhkan 5 Koin Emas (+50 Koin) + 1 Kristal Hati (+1 HP)!

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const JuiceFX = preload("res://scripts/effects/juice_fx.gd")
const SaveData = preload("res://scripts/systems/save_manager.gd")
const GoldCoinScript = preload("res://scripts/interactables/gold_coin.gd")
const HeartDropScript = preload("res://scripts/interactables/heart_drop.gd")

const CHEST_MODEL := "res://assets/models/kaykit_dungeon/chest_gold.gltf"

@export var max_hp: int = 3
@export var wake_range: float = 3.2

var current_hp: int = 3
var _awake: bool = false
var _is_dead: bool = false
var _hop_timer: float = 0.0
var _attack_cd: float = 0.0
var _visual_root: Node3D = null
var _eyes_node: Node3D = null
var _tag_label: Label3D = null
var _col: CollisionShape3D = null


func _ready() -> void:
	current_hp = max_hp
	collision_layer = 16
	collision_mask = 3
	add_to_group("magic_targets")
	add_to_group("slam_targets")
	add_to_group("bomb_targets")

	_col = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.15, 0.95, 0.95)
	_col.shape = box
	_col.position.y = 0.48
	add_child(_col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	if ResourceLoader.exists(CHEST_MODEL):
		var scene := load(CHEST_MODEL) as PackedScene
		if scene:
			var chest := scene.instantiate() as Node3D
			chest.scale = Vector3(0.95, 0.95, 0.95)
			_visual_root.add_child(chest)

	# Mata merah menyala + aura ungu (tersembunyi saat masih menyamar!)
	_eyes_node = Node3D.new()
	_eyes_node.visible = false
	_visual_root.add_child(_eyes_node)

	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(1.0, 0.16, 0.25, 1.0)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(1.0, 0.12, 0.2, 1.0)
	eye_mat.emission_energy_multiplier = 3.2
	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.11
	eye_mesh.height = 0.22
	eye_mesh.material = eye_mat

	for ex in [-0.24, 0.24]:
		var e := MeshInstance3D.new()
		e.mesh = eye_mesh
		e.position = Vector3(ex, 0.72, 0.48)
		_eyes_node.add_child(e)

	var aura := OmniLight3D.new()
	aura.position = Vector3(0.0, 0.8, 0.3)
	aura.light_color = Color(0.9, 0.15, 0.55, 1.0)
	aura.light_energy = 2.0
	aura.omni_range = 4.5
	_eyes_node.add_child(aura)

	_tag_label = Label3D.new()
	_tag_label.text = "?"
	_tag_label.position = Vector3(0.0, 1.45, 0.0)
	_tag_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag_label.font_size = 28
	_tag_label.outline_size = 6
	_tag_label.modulate = Color(1.0, 0.84, 0.3, 0.85)
	add_child(_tag_label)


func _physics_process(delta: float) -> void:
	if _is_dead:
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
		return

	var to_p: Vector3 = p.global_position - global_position
	var flat_dist: float = Vector2(to_p.x, to_p.z).length()

	if not _awake:
		if flat_dist <= wake_range and abs(to_p.y) < 1.5:
			_wake_up()
		move_and_slide()
		return

	if _attack_cd > 0.0:
		_attack_cd -= delta

	# Kejar Pip dengan lompatan mengunyah ala Mimic RPG!
	var dir := Vector3(to_p.x, 0.0, to_p.z).normalized()
	_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, atan2(dir.x, dir.z), 9.0 * delta)

	_hop_timer -= delta
	if is_on_floor() and _hop_timer <= 0.0:
		_hop_timer = 0.55
		velocity.y = 6.2
		velocity.x = dir.x * 5.2
		velocity.z = dir.z * 5.2
		_visual_root.scale = Vector3(0.84, 1.25, 0.84)
		SoundFX.play("slam", -11.0)
	else:
		velocity.x = move_toward(velocity.x, dir.x * 3.8, 8.0 * delta)
		velocity.z = move_toward(velocity.z, dir.z * 3.8, 8.0 * delta)

	_visual_root.scale = _visual_root.scale.lerp(Vector3.ONE, 10.0 * delta)
	move_and_slide()

	if flat_dist <= 1.25 and abs(to_p.y) < 1.3 and _attack_cd <= 0.0:
		_attack_cd = 1.15
		if not p.is_invulnerable():
			p.take_damage(1)
			p.feedback_message.emit("Awas digigit PETI MIMIC! Serang dengan sihir [1] atau Stone Slam [2]!")


func _wake_up() -> void:
	if _awake:
		return
	_awake = true
	_eyes_node.visible = true
	velocity.y = 7.2
	_visual_root.scale = Vector3(1.3, 0.72, 1.3)
	SoundFX.play("explode", -4.0)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 1.85, 0.0), "JEBAKAN MIMIC!!", Color(1.0, 0.28, 0.45, 1.0), 40)
	_update_label()
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0].has_signal("feedback_message"):
		players[0].feedback_message.emit("Kejutan! Peti itu adalah MIMIC! Kalahkan untuk hadiah +50 Koin!")


func on_magic_hit(origin: Vector3, _dir: Vector3) -> void:
	if not _awake:
		_wake_up()
	_take_damage(1, origin)


func on_ground_slam(origin: Vector3, _radius: float) -> void:
	if not _awake:
		_wake_up()
	_take_damage(2, origin)


func on_bomb_hit(origin: Vector3) -> void:
	if not _awake:
		_wake_up()
	_take_damage(2, origin)


func _take_damage(amount: int, origin: Vector3) -> void:
	if _is_dead:
		return
	current_hp -= amount
	var push := global_position - origin
	push.y = 0.0
	if push.length() > 0.05:
		velocity = push.normalized() * 6.5 + Vector3(0.0, 3.2, 0.0)
	_visual_root.scale = Vector3(1.28, 0.74, 1.28)
	SoundFX.play("hit", -4.0)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 1.65, 0.0), "-%d" % amount, Color(1.0, 0.42, 0.42, 1.0), 34)
	_update_label()
	if current_hp <= 0:
		_die()


func _update_label() -> void:
	if _tag_label:
		_tag_label.text = "MIMIC (%d/%d)" % [maxi(0, current_hp), max_hp]
		_tag_label.modulate = Color(1.0, 0.35, 0.48, 1.0)


func _die() -> void:
	_is_dead = true
	if _col:
		_col.set_deferred("disabled", true)
	if _tag_label:
		_tag_label.visible = false
	SoundFX.play("explode", -3.0)
	JuiceFX.hit_stop(self, 0.055)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 2.0, 0.0), "MIMIC KALAH! +50 KOIN", Color(1.0, 0.88, 0.28, 1.0), 40)
	if SaveData.unlock_achievement("mimic_slayer"):
		var hud := get_tree().current_scene.get_node_or_null("HUD")
		if hud and hud.has_method("show_achievement_toast"):
			hud.call("show_achievement_toast", "mimic_slayer")

	# Jatuhkan 5 Koin Emas + 1 Kristal Hati!
	var parent_zone := get_parent()
	if parent_zone:
		var heart := HeartDropScript.new()
		parent_zone.add_child(heart)
		heart.global_position = global_position + Vector3(0.0, 0.65, 0.0)
		for i in range(5):
			var ang := float(i) * (TAU / 5.0)
			var coin := GoldCoinScript.new()
			parent_zone.add_child(coin)
			coin.global_position = global_position + Vector3(cos(ang) * 1.1, 0.65, sin(ang) * 1.1)
			# Hubungkan koin baru ke DungeonController jika ada
			var ctrl := get_tree().current_scene.get_node_or_null("DungeonController")
			if ctrl and ctrl.has_method("_on_coin_collected"):
				coin.collected.connect(ctrl._on_coin_collected)

	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(1.3, 0.05, 1.3), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)
