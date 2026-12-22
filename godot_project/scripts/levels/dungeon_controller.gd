extends Node
class_name DungeonController

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const SaveData = preload("res://scripts/systems/save_manager.gd")

## Pengatur alur Dungeon 1 (5 Zona Luas & Bertingkat) + Pengatur Sinematografi Cutscene:
## - Door-Open Camera Pan (Gerbang 1->2, 2->3, 4->5)
## - Boss Intro Cutscene saat memasuki Altar Archmage (Zona 5)
## - Treasure Chest Unlock Pan setelah Boss tumbang
## - Banner ruangan, HP Bar Boss, & tombol [R] ulang cepat

@export var player_path: NodePath
@export var hud_path: NodePath
@export var zone4_door_path: NodePath
@export var boss_core_path: NodePath
@export var treasure_chest_path: NodePath

var _zone4_enemies_remaining: int = 0
var _current_zone: int = -1
var _stars_collected: int = 0
var _stars_total: int = 0
var _coins_collected: int = 0
var _elapsed_time: float = 0.0
var _is_cleared: bool = false
var _is_boss_rush: bool = false
var _boss_banter_shown: bool = false

@onready var _player: Player = get_node_or_null(player_path) as Player
@onready var _hud: GameHUD = get_node_or_null(hud_path) as GameHUD
@onready var _zone4_door: SlidingDoor = get_node_or_null(zone4_door_path) as SlidingDoor
@onready var _boss_core: BossCore = get_node_or_null(boss_core_path) as BossCore
@onready var _chest: TreasureChest = get_node_or_null(treasure_chest_path) as TreasureChest
@onready var _cam_rig: FollowCameraRig = get_parent().get_node_or_null("CameraRig") as FollowCameraRig


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Hubungkan sinyal Letterbox Sinematik antara CameraRig dan HUD
	if _cam_rig and _hud:
		_cam_rig.cinematic_started.connect(_hud.show_cinematic_bars)
		_cam_rig.cinematic_ended.connect(_hud.hide_cinematic_bars)

	# Hubungkan pintu-pintu yang memiliki Door-Open Pan Cutscene
	var shell: Node = get_parent().get_node_or_null("DungeonShell")
	if shell:
		for child in shell.get_children():
			if child is SlidingDoor and child.has_signal("door_opened"):
				(child as SlidingDoor).door_opened.connect(_on_door_opened_cutscene)

	var arena_node: Node = get_parent().get_node_or_null("Zone4_GuardArena")
	if arena_node:
		for child in arena_node.get_children():
			if child.has_signal("defeated"):
				_zone4_enemies_remaining += 1
				child.defeated.connect(_on_zone4_enemy_defeated)

	if _boss_core:
		_boss_core.boss_defeated.connect(_on_boss_defeated)
		if _boss_core.has_signal("boss_activated"):
			_boss_core.boss_activated.connect(_on_boss_activated)
		if _boss_core.has_signal("boss_hp_changed"):
			_boss_core.boss_hp_changed.connect(_on_boss_hp_changed)
		if _boss_core.has_signal("boss_phase_changed"):
			_boss_core.boss_phase_changed.connect(_on_boss_phase_changed)

	if _chest:
		_chest.chest_opened.connect(_on_chest_opened)

	SoundFX.set_bgm_mode("explore")
	call_deferred("_connect_collectibles")

	# Upgrade #12: Mode Boss Rematch (Hard Mode) langsung melompat ke Altar Archmage!
	if SaveData.start_in_boss_rush:
		SaveData.start_in_boss_rush = false
		_is_boss_rush = true
		if _boss_core and _boss_core.has_method("configure_hard_mode"):
			_boss_core.configure_hard_mode()
		if _player:
			_player.global_position = Vector3(0.0, 2.35, -96.8)
			_player._last_safe_pos = _player.global_position
			_player.feedback_message.emit("🔥 BOSS REMATCH (HARD MODE)! Waspadai Hujan Meteor sejak Fase 1!")
		_current_zone = 5
		if _hud and _hud.has_method("set_room_title"):
			_hud.set_room_title("🔥 BOSS REMATCH (HARD) — ARCHMAGE")
	else:
		_update_zone_banner(0)


func _connect_collectibles() -> void:
	var star_nodes := get_tree().get_nodes_in_group("star_pieces")
	_stars_total = star_nodes.size()
	for s_node in star_nodes:
		if s_node.has_signal("collected"):
			s_node.collected.connect(_on_star_collected)
	if _hud and _hud.has_method("update_stars"):
		_hud.update_stars(_stars_collected, _stars_total)

	var coin_nodes := get_tree().get_nodes_in_group("gold_coins")
	for c_node in coin_nodes:
		if c_node.has_signal("collected"):
			c_node.collected.connect(_on_coin_collected)
	if _hud and _hud.has_method("update_coins_and_time"):
		_hud.update_coins_and_time(_coins_collected, _elapsed_time)

	# Hubungkan musuh tambahan (Skeleton Archer) di Zona 4 ke counter pembuka tangga Boss
	for ex_enemy in get_tree().get_nodes_in_group("zone4_extra_enemies"):
		if ex_enemy.has_signal("defeated"):
			_zone4_enemies_remaining += 1
			ex_enemy.defeated.connect(_on_zone4_enemy_defeated)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		get_tree().paused = false
		get_tree().reload_current_scene()


func _physics_process(delta: float) -> void:
	if get_tree().paused or _player == null:
		return

	if not _is_cleared and _player.current_hp > 0:
		_elapsed_time += delta
		if _hud and _hud.has_method("update_coins_and_time"):
			_hud.update_coins_and_time(_coins_collected, _elapsed_time)

	var z := _player.global_position.z
	var detected_zone := 0
	if z < -92.5:
		detected_zone = 5
	elif z < -68.5:
		detected_zone = 4
	elif z < -44.0:
		detected_zone = 3
	elif z < -16.0:
		detected_zone = 2
	elif z < 10.0:
		detected_zone = 1

	if detected_zone != _current_zone:
		_update_zone_banner(detected_zone)
		if detected_zone == 5 and _boss_core and is_instance_valid(_boss_core):
			_boss_core.activate_boss()


func _update_zone_banner(zone_num: int) -> void:
	_current_zone = zone_num
	if not _hud or not _hud.has_method("set_room_title"):
		return
	match zone_num:
		0:
			_hud.set_room_title("Prolog — Desa Terkutuk (Bicara dengan Master Glim!)")
		1:
			_hud.set_room_title("Zona 1 — Gerbang Reruntuhan Angin")
		2:
			_hud.set_room_title("Zona 2 — Kripta Api & Timbangan Kuno")
		3:
			_hud.set_room_title("Zona 3 — Lorong Pacu Waktu")
		4:
			_hud.set_room_title("Zona 4 — Pelataran Penjaga Tengkorak")
		5:
			_hud.set_room_title("Zona 5 — Altar Tertinggi Archmage")


func _on_door_opened_cutscene(door_world_pos: Vector3, title_text: String) -> void:
	if _cam_rig and not _cam_rig.is_in_cinematic:
		_cam_rig.play_cinematic_focus(
			door_world_pos + Vector3(0.0, 0.3, 0.0),
			Vector3(1.8, 2.2, 6.2),
			1.15,
			title_text,
			Vector3(-0.35, 0.05, 0.0),
			0.2
		)


func _on_zone4_enemy_defeated(_target: Node = null) -> void:
	_zone4_enemies_remaining = maxi(0, _zone4_enemies_remaining - 1)
	if _zone4_enemies_remaining == 0:
		if _zone4_door:
			_zone4_door.open_door()
		if _player:
			_player.heal(2)
			_player.feedback_message.emit("Semua Penjaga kalah! HP pulih & Tangga Altar terbuka!")
	elif _player:
		_player.feedback_message.emit("Penjaga kalah! Tersisa %d musuh lagi di Arena untuk membuka Tangga Boss!" % _zone4_enemies_remaining)


func _on_boss_activated(boss_name: String, current_hp: int, max_hp: int) -> void:
	SoundFX.set_bgm_mode("boss")
	if _hud and _hud.has_method("show_boss_bar"):
		_hud.show_boss_bar(boss_name, current_hp, max_hp)
	# Cutscene Boss Intro dramatis menyorot Skeleton Archmage!
	if _cam_rig and _boss_core and is_instance_valid(_boss_core):
		await _cam_rig.play_cinematic_focus(
			_boss_core.global_position + Vector3(0.0, 0.65, 0.0),
			Vector3(-1.8, 1.15, 6.6),
			1.85,
			"MINI-BOSS  •  ARCHMAGE PENJAGA MENARA",
			Vector3(0.8, 0.14, -0.25),
			0.26
		)
		if not _boss_banter_shown and is_instance_valid(self) and is_instance_valid(_hud) and is_instance_valid(_boss_core) and _hud.has_method("start_dialogue"):
			_boss_banter_shown = true
			var banter: Array[Dictionary] = [
				{"speaker": "Archmage Penjaga", "color": Color(1.0, 0.42, 0.48), "text": "Hah?! Seekor SLIME kecil bertopi berani mengusik Altar Tertinggi?!"},
				{"speaker": "Pip", "color": Color(0.35, 0.96, 0.92), "text": "Bloop! Topi ini bukan sekadar hiasan — kembalikan Kristal Sihir itu!"},
			]
			_hud.call("start_dialogue", banter, _player)


func _on_boss_hp_changed(current_hp: int, max_hp: int) -> void:
	if _hud and _hud.has_method("update_boss_hp"):
		_hud.update_boss_hp(current_hp, max_hp)


func _on_boss_phase_changed(hint_text: String, hint_color: Color) -> void:
	if _hud and _hud.has_method("set_boss_hint"):
		_hud.set_boss_hint(hint_text, hint_color)


func _on_boss_defeated() -> void:
	SoundFX.set_bgm_mode("explore")
	if _chest:
		_chest.unlock_chest()
	# Tunggu sebentar menyaksikan animasi Death_B Boss, lalu sorot Peti Harta Emas yang terbuka segelnya!
	await get_tree().create_timer(0.95).timeout
	if is_instance_valid(self) and _cam_rig and _chest and is_instance_valid(_chest):
		_cam_rig.play_cinematic_focus(
			_chest.global_position + Vector3(0.0, 0.75, 0.0),
			Vector3(1.5, 1.85, 4.9),
			1.25,
			"SEGEL PETI HARTA EMAS TERBUKA!",
			Vector3(-0.35, 0.06, 0.0),
			0.12
		)


func _on_star_collected(_piece: Node) -> void:
	_stars_collected += 1
	if _hud and _hud.has_method("update_stars"):
		_hud.update_stars(_stars_collected, _stars_total)
	if _player:
		_player.feedback_message.emit("Star Piece ditemukan! (%d/%d ★)" % [_stars_collected, _stars_total])


func _on_coin_collected(amount: int) -> void:
	_coins_collected += amount
	if _hud and _hud.has_method("update_coins_and_time"):
		_hud.update_coins_and_time(_coins_collected, _elapsed_time)


func _on_chest_opened() -> void:
	_is_cleared = true
	var was_s2_unlocked: bool = SaveData.is_stage2_unlocked()
	var hp_left: int = _player.current_hp if _player else 5
	var rank: String = SaveData.compute_rank(_stars_collected, _stars_total, _coins_collected, _elapsed_time, hp_left, _is_boss_rush)
	var rec_res: Dictionary = SaveData.record_clear(_elapsed_time, _stars_collected, _coins_collected, rank, _is_boss_rush)
	var is_new_record: bool = bool(rec_res.get("is_new_record", false))
	var new_achs: Array = rec_res.get("new_achievements", []) as Array
	if not was_s2_unlocked and not _is_boss_rush and _player:
		_player.feedback_message.emit("★ PORTAL STAGE 1-2 (Hutan Kabut) kini TERBUKA di Desa Eldergrove!")
	if _hud and _hud.has_method("show_stage_clear"):
		_hud.show_stage_clear(_stars_collected, _stars_total, _coins_collected, _elapsed_time, rank, is_new_record, _is_boss_rush)
	if not new_achs.is_empty() and _hud and _hud.has_method("show_achievement_toast"):
		_hud.call("show_achievement_toast", String(new_achs[0]))
