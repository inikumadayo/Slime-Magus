extends CanvasLayer
class_name GameHUD

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const SaveData = preload("res://scripts/systems/save_manager.gd")
const RPGOverlaysScript = preload("res://scripts/ui/rpg_overlays.gd")

const HUB_SCENE := "res://scenes/levels/village_hub.tscn"

## HUD Minimalis Gaya Guardian Tales:
## - Kiri Atas : Portrait Pip + HP Bar mulus & badge wujud
## - Kanan Bawah : Cluster tombol Wujud [1][2][3] & Aksi [Spasi][E] ala Guardian Tales
## - Tengah Atas : Banner ruangan (auto-fade) & Boss HP Bar
## - Kanan Atas : Pill kecil [Esc] Pause | [V] Kamera (tanpa teks panjang menutupi layar!)

@export var player_path: NodePath

const MAIN_MENU_SCENE := "res://scenes/ui/main_menu.tscn"

@onready var hp_bar: ProgressBar = $TopLeft/VBox/PortraitCard/HBox/Stats/HPBar
@onready var mana_bar: ProgressBar = $TopLeft/VBox/PortraitCard/HBox/Stats/ManaBar
@onready var hp_value_label: Label = $TopLeft/VBox/PortraitCard/HBox/Stats/HeaderRow/HPValue
@onready var form_tag_label: Label = $TopLeft/VBox/PortraitCard/HBox/Stats/HeaderRow/FormTag
@onready var star_pill: PanelContainer = $TopLeft/VBox/StarPill
@onready var star_label: Label = $TopLeft/VBox/StarPill/StarLabel
@onready var stats_pill: PanelContainer = $TopLeft/VBox/StatsPill
@onready var stats_label: Label = $TopLeft/VBox/StatsPill/StatsLabel
@onready var minimap_widget: Control = $TopRight/VBox/MinimapWidget

@onready var form_jelly_card: PanelContainer = $BottomRight/VBox/FormRow/JellyBtn
@onready var form_stone_card: PanelContainer = $BottomRight/VBox/FormRow/StoneBtn
@onready var form_wisp_card: PanelContainer = $BottomRight/VBox/FormRow/WispBtn
@onready var primary_action_label: Label = $BottomRight/VBox/ActionRow/PrimaryAction/VBox/ActionName
@onready var interact_action_label: Label = $BottomRight/VBox/ActionRow/InteractAction/VBox/ActionName
@onready var interact_action_card: PanelContainer = $BottomRight/VBox/ActionRow/InteractAction
@onready var ultimate_action_card: PanelContainer = $BottomRight/VBox/ActionRow/UltimateAction
@onready var ultimate_action_label: Label = $BottomRight/VBox/ActionRow/UltimateAction/VBox/ActionName

@onready var room_banner_panel: PanelContainer = $TopCenter/VBox/RoomBannerPanel
@onready var room_banner_label: Label = $TopCenter/VBox/RoomBannerPanel/RoomBannerLabel
@onready var boss_bar_panel: PanelContainer = $TopCenter/VBox/BossBarPanel
@onready var boss_name_label: Label = $TopCenter/VBox/BossBarPanel/VBox/BossNameLabel
@onready var boss_hp_bar: ProgressBar = $TopCenter/VBox/BossBarPanel/VBox/BossHPBar
@onready var boss_hint_label: Label = $TopCenter/VBox/BossBarPanel/VBox/BossHintLabel

@onready var prompt_panel: PanelContainer = $BottomCenter/PromptPanel
@onready var prompt_label: Label = $BottomCenter/PromptPanel/PromptLabel
@onready var feedback_label: Label = $BottomCenter/FeedbackLabel

@onready var top_left_ui: Control = $TopLeft
@onready var top_right_ui: Control = $TopRight
@onready var bottom_right_ui: Control = $BottomRight
@onready var cinematic_top_bar: ColorRect = $CinematicBars/TopBar
@onready var cinematic_bottom_bar: ColorRect = $CinematicBars/BottomBar
@onready var cinematic_label: Label = $CinematicBars/BottomBar/CinematicLabel

@onready var pause_overlay: ColorRect = $PauseOverlay
@onready var resume_button: Button = $PauseOverlay/CenterContainer/PausePanel/VBox/ResumeButton
@onready var mute_button: Button = $PauseOverlay/CenterContainer/PausePanel/VBox/MuteButton
@onready var bgm_slider: HSlider = $PauseOverlay/CenterContainer/PausePanel/VBox/BGMRow/BGMSlider
@onready var bgm_val_label: Label = $PauseOverlay/CenterContainer/PausePanel/VBox/BGMRow/BGMVal
@onready var sfx_slider: HSlider = $PauseOverlay/CenterContainer/PausePanel/VBox/SFXRow/SFXSlider
@onready var sfx_val_label: Label = $PauseOverlay/CenterContainer/PausePanel/VBox/SFXRow/SFXVal
@onready var pause_restart_button: Button = $PauseOverlay/CenterContainer/PausePanel/VBox/RestartButton
@onready var pause_menu_button: Button = $PauseOverlay/CenterContainer/PausePanel/VBox/MenuButton

@onready var dialogue_panel: PanelContainer = $DialoguePanel
@onready var dialogue_speaker_label: Label = $DialoguePanel/VBox/SpeakerLabel
@onready var dialogue_text_label: Label = $DialoguePanel/VBox/BodyLabel
@onready var dialogue_next_label: Label = $DialoguePanel/VBox/NextHint

@onready var game_over_overlay: ColorRect = $GameOverOverlay
@onready var gameover_restart_button: Button = $GameOverOverlay/CenterContainer/GameOverPanel/VBox/RestartButton
@onready var gameover_menu_button: Button = $GameOverOverlay/CenterContainer/GameOverPanel/VBox/MenuButton

@onready var stage_clear_overlay: ColorRect = $StageClearOverlay
@onready var clear_stars_label: Label = $StageClearOverlay/CenterContainer/ClearPanel/VBox/StarRatingLabel
@onready var clear_rank_label: Label = $StageClearOverlay/CenterContainer/ClearPanel/VBox/RankLabel
@onready var clear_stats_label: Label = $StageClearOverlay/CenterContainer/ClearPanel/VBox/StatsSummaryLabel
@onready var clear_subtitle_label: Label = $StageClearOverlay/CenterContainer/ClearPanel/VBox/Subtitle
@onready var restart_button: Button = $StageClearOverlay/CenterContainer/ClearPanel/VBox/RestartButton
@onready var clear_menu_button: Button = $StageClearOverlay/CenterContainer/ClearPanel/VBox/MenuButton

@onready var critical_vignette: Panel = $CriticalVignette
@onready var photo_mode_bar: PanelContainer = $PhotoModeBar

var _feedback_timer: float = 0.0
var _banner_tween: Tween = null
var _is_game_finished: bool = false
var _is_photo_mode: bool = false
var _is_critical_hp: bool = false
var _pulse_time: float = 0.0
var _bound_player: Node = null
var _rpg_overlays: Control = null

# State Dialog Interaktif ala Guardian Tales
var _dialogue_active: bool = false
var _dialogue_lines: Array[Dictionary] = []
var _dialogue_index: int = 0
var _dialogue_player: Node = null
var _dialogue_char_timer: float = 0.0
var _dialogue_visible_chars: int = 0
var _dialogue_full_text: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	SoundFX.ensure_started(self)

	prompt_panel.visible = false
	feedback_label.visible = false
	room_banner_panel.visible = false
	boss_bar_panel.visible = false
	pause_overlay.visible = false
	game_over_overlay.visible = false
	stage_clear_overlay.visible = false
	if cinematic_top_bar:
		cinematic_top_bar.visible = false
	if cinematic_bottom_bar:
		cinematic_bottom_bar.visible = false
	if star_pill:
		star_pill.visible = false
	if stats_pill:
		stats_pill.visible = false
	if minimap_widget:
		minimap_widget.visible = false
	if dialogue_panel:
		dialogue_panel.visible = false
	if critical_vignette:
		critical_vignette.visible = false
	if photo_mode_bar:
		photo_mode_bar.visible = false
		_wire_photo_mode_buttons()

	_rpg_overlays = RPGOverlaysScript.new()
	_rpg_overlays.name = "RPGOverlays"
	add_child(_rpg_overlays)

	# Tambahkan tombol "Kembali ke Desa Hub" di Pause Menu & Stage Clear (jika sedang di dalam Dungeon)
	var cur_sc := get_tree().current_scene
	if cur_sc != null and cur_sc.name != "VillageHub":
		var pause_vb := pause_menu_button.get_parent()
		if pause_vb:
			var hub_btn := Button.new()
			hub_btn.text = "Desa Hub Eldergrove (Toko)"
			hub_btn.pressed.connect(_on_hub_pressed)
			pause_vb.add_child(hub_btn)
			pause_vb.move_child(hub_btn, pause_menu_button.get_index())
		var clear_vb := clear_menu_button.get_parent()
		if clear_vb:
			var hub_btn2 := Button.new()
			hub_btn2.text = "Ke Desa Hub (Belanja Koin)"
			hub_btn2.pressed.connect(_on_hub_pressed)
			clear_vb.add_child(hub_btn2)
			clear_vb.move_child(hub_btn2, clear_menu_button.get_index())

	resume_button.pressed.connect(_resume_game)
	mute_button.pressed.connect(_on_mute_pressed)
	pause_restart_button.pressed.connect(_on_restart_pressed)
	pause_menu_button.pressed.connect(_on_main_menu_pressed)
	_update_mute_button_text()

	if bgm_slider:
		bgm_slider.value = SoundFX.get_bgm_volume()
		bgm_slider.value_changed.connect(_on_bgm_slider_changed)
		_update_volume_labels()
	if sfx_slider:
		sfx_slider.value = SoundFX.get_sfx_volume()
		sfx_slider.value_changed.connect(_on_sfx_slider_changed)
		_update_volume_labels()

	gameover_restart_button.pressed.connect(_on_restart_pressed)
	gameover_menu_button.pressed.connect(_on_main_menu_pressed)

	restart_button.pressed.connect(_on_restart_pressed)
	clear_menu_button.pressed.connect(_on_main_menu_pressed)

	if not player_path.is_empty():
		var player: Node = get_node_or_null(player_path)
		if player:
			_bound_player = player
			player.form_changed.connect(_on_form_changed)
			player.hp_changed.connect(_on_hp_changed)
			if player.has_signal("mana_changed"):
				player.mana_changed.connect(_on_mana_changed)
			player.prompt_changed.connect(_on_prompt_changed)
			player.feedback_message.connect(_on_feedback_message)
			_on_form_changed(player.current_form)
			_on_hp_changed(player.current_hp, player.max_hp)
			_on_mana_changed(player.mana, player.MAX_MANA)
			if minimap_widget and player is Player:
				minimap_widget.set("player", player)
				# Tampilkan Minimap secara konsisten di semua map playable
				var cur_scene := get_tree().current_scene
				minimap_widget.visible = (cur_scene != null and cur_scene.name in ["VillageHub", "Dungeon_01", "Dungeon_02", "Dungeon_03", "GreyboxPlayground"])


func _unhandled_input(event: InputEvent) -> void:
	if _is_game_finished:
		return

	# Kontrol lanjutkan dialog dengan [E] / [Spasi] / [Enter] / Klik Kiri
	if _dialogue_active:
		var advance := false
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
				advance = true
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			advance = true
		if advance:
			get_viewport().set_input_as_handled()
			_advance_dialogue()
			return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB and not pause_overlay.visible and not _is_photo_mode:
			if _rpg_overlays and bool(_rpg_overlays.get("is_open")):
				_rpg_overlays.call("close_all")
			elif _rpg_overlays:
				_rpg_overlays.call("open_spellbook", _bound_player, 0)
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_P and not pause_overlay.visible and not (_rpg_overlays and bool(_rpg_overlays.get("is_open"))):
			_toggle_photo_mode()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_ESCAPE:
			if _rpg_overlays and bool(_rpg_overlays.get("is_open")):
				_rpg_overlays.call("close_all")
			elif _is_photo_mode:
				_toggle_photo_mode()
			elif get_tree().paused:
				_resume_game()
			else:
				_pause_game()


func _process(delta: float) -> void:
	_pulse_time += delta
	if _is_critical_hp and critical_vignette:
		critical_vignette.visible = true
		critical_vignette.modulate.a = 0.52 + sin(_pulse_time * 5.2) * 0.36
	elif critical_vignette:
		critical_vignette.visible = false

	if _feedback_timer > 0.0 and not get_tree().paused:
		_feedback_timer -= delta
		if _feedback_timer <= 0.0:
			feedback_label.visible = false

	if _dialogue_active and _dialogue_visible_chars < _dialogue_full_text.length():
		_dialogue_char_timer += delta
		if _dialogue_char_timer >= 0.022:
			_dialogue_char_timer = 0.0
			_dialogue_visible_chars += 1
			dialogue_text_label.visible_characters = _dialogue_visible_chars
			if _dialogue_visible_chars % 4 == 0:
				SoundFX.play("dialogue_blip", -12.0, 0.1)


func _pause_game() -> void:
	SoundFX.play("ui_click", -5.0)
	_update_mute_button_text()
	get_tree().paused = true
	pause_overlay.visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _resume_game() -> void:
	SoundFX.play("ui_click", -5.0)
	pause_overlay.visible = false
	get_tree().paused = false
	var cam_rig: Node = get_parent().get_node_or_null("CameraRig")
	if cam_rig and cam_rig.get("is_third_person") == true:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _on_mute_pressed() -> void:
	SoundFX.toggle_mute_global()
	_update_mute_button_text()
	SoundFX.play("ui_click", -5.0)


func _update_mute_button_text() -> void:
	if mute_button:
		mute_button.text = "Audio: MATI [M]" if SoundFX.is_audio_muted() else "Audio: NYALA [M]"


func _on_bgm_slider_changed(val: float) -> void:
	SoundFX.set_bgm_volume(val)
	_update_volume_labels()


func _on_sfx_slider_changed(val: float) -> void:
	SoundFX.set_sfx_volume(val)
	_update_volume_labels()


func _update_volume_labels() -> void:
	if bgm_val_label and bgm_slider:
		bgm_val_label.text = "%d%%" % int(round(bgm_slider.value * 100.0))
	if sfx_val_label and sfx_slider:
		sfx_val_label.text = "%d%%" % int(round(sfx_slider.value * 100.0))


# ==============================================================================
# SISTEM KOTAK DIALOG INTERAKTIF ALA GUARDIAN TALES
# ==============================================================================

func start_dialogue(lines: Array[Dictionary], player_node: Node = null) -> void:
	if lines.is_empty() or dialogue_panel == null:
		return
	_dialogue_active = true
	_dialogue_lines = lines
	_dialogue_index = 0
	_dialogue_player = player_node
	if _dialogue_player and _dialogue_player.has_method("set_cinematic_lock"):
		_dialogue_player.call("set_cinematic_lock", true)
	prompt_panel.visible = false
	dialogue_panel.visible = true
	_show_current_dialogue_line()


func _show_current_dialogue_line() -> void:
	var line: Dictionary = _dialogue_lines[_dialogue_index]
	dialogue_speaker_label.text = String(line.get("speaker", "???"))
	if line.has("color"):
		dialogue_speaker_label.add_theme_color_override("font_color", line["color"] as Color)
	_dialogue_full_text = String(line.get("text", ""))
	dialogue_text_label.text = _dialogue_full_text
	_dialogue_visible_chars = 0
	dialogue_text_label.visible_characters = 0
	_dialogue_char_timer = 0.0
	if dialogue_next_label:
		dialogue_next_label.text = "[E / Spasi] Tutup ✕" if _dialogue_index >= _dialogue_lines.size() - 1 else "[E / Spasi] Lanjut ▸"


func _advance_dialogue() -> void:
	if _dialogue_visible_chars < _dialogue_full_text.length():
		_dialogue_visible_chars = _dialogue_full_text.length()
		dialogue_text_label.visible_characters = -1
		return
	SoundFX.play("ui_click", -7.0)
	_dialogue_index += 1
	if _dialogue_index >= _dialogue_lines.size():
		_dialogue_active = false
		dialogue_panel.visible = false
		if _dialogue_player and is_instance_valid(_dialogue_player) and _dialogue_player.has_method("set_cinematic_lock"):
			_dialogue_player.call("set_cinematic_lock", false)
		_dialogue_player = null
	else:
		_show_current_dialogue_line()


func set_room_title(title: String) -> void:
	if title.is_empty():
		room_banner_panel.visible = false
		return
	room_banner_label.text = title
	room_banner_panel.visible = true
	room_banner_panel.modulate.a = 0.0
	if _banner_tween and _banner_tween.is_valid():
		_banner_tween.kill()
	# Muncul halus lalu menghilang setelah 2.6 detik agar layar tetap bersih!
	_banner_tween = create_tween()
	_banner_tween.tween_property(room_banner_panel, "modulate:a", 1.0, 0.3)
	_banner_tween.tween_interval(2.6)
	_banner_tween.tween_property(room_banner_panel, "modulate:a", 0.0, 0.5)
	_banner_tween.tween_callback(func(): room_banner_panel.visible = false)


func show_cinematic_bars(title_text: String) -> void:
	if cinematic_top_bar and cinematic_bottom_bar:
		cinematic_top_bar.visible = true
		cinematic_bottom_bar.visible = true
		cinematic_top_bar.offset_bottom = 0.0
		cinematic_bottom_bar.offset_top = 0.0
		if cinematic_label:
			cinematic_label.text = title_text
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(cinematic_top_bar, "offset_bottom", 56.0, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(cinematic_bottom_bar, "offset_top", -64.0, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(top_left_ui, "modulate:a", 0.0, 0.25)
		tween.tween_property(top_right_ui, "modulate:a", 0.0, 0.25)
		tween.tween_property(bottom_right_ui, "modulate:a", 0.0, 0.25)


func hide_cinematic_bars() -> void:
	if cinematic_top_bar and cinematic_bottom_bar:
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(cinematic_top_bar, "offset_bottom", 0.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tween.tween_property(cinematic_bottom_bar, "offset_top", 0.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tween.tween_property(top_left_ui, "modulate:a", 1.0, 0.28)
		tween.tween_property(top_right_ui, "modulate:a", 1.0, 0.28)
		tween.tween_property(bottom_right_ui, "modulate:a", 1.0, 0.28)
		tween.chain().tween_callback(func():
			cinematic_top_bar.visible = false
			cinematic_bottom_bar.visible = false
		)


func show_boss_bar(boss_name: String, current_hp: int, max_hp: int) -> void:
	boss_name_label.text = boss_name
	boss_hp_bar.max_value = max_hp
	boss_hp_bar.value = current_hp
	set_boss_hint("FASE 1/3 • Pecahkan Perisai: Stone [2] + Ground Slam [Spasi]", Color(1.0, 0.88, 0.42, 1.0))
	boss_bar_panel.visible = true


func set_boss_hint(hint_text: String, hint_color: Color = Color(1.0, 0.88, 0.42, 1.0)) -> void:
	if boss_hint_label:
		boss_hint_label.text = hint_text
		boss_hint_label.add_theme_color_override("font_color", hint_color)


func update_boss_hp(current_hp: int, max_hp: int) -> void:
	boss_hp_bar.max_value = max_hp
	var tween := create_tween()
	tween.tween_property(boss_hp_bar, "value", float(current_hp), 0.22)
	if current_hp <= 0:
		await get_tree().create_timer(0.55).timeout
		if is_instance_valid(boss_bar_panel):
			boss_bar_panel.visible = false


func update_stars(collected: int, total: int) -> void:
	if star_pill == null or star_label == null:
		return
	if total <= 0:
		star_pill.visible = false
		return
	star_pill.visible = true
	var stars_str := ""
	for i in range(total):
		stars_str += "★ " if i < collected else "☆ "
	star_label.text = "%s (%d/%d)" % [stars_str.strip_edges(), collected, total]
	if collected > 0:
		star_pill.scale = Vector2(1.18, 1.18)
		var tween := create_tween()
		tween.tween_property(star_pill, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func update_coins_and_time(coins: int, elapsed_sec: float) -> void:
	if stats_pill == null or stats_label == null:
		return
	stats_pill.visible = true
	stats_label.text = "Koin: %d   |   %s" % [coins, SaveData.format_time(elapsed_sec)]


func show_stage_clear(
	stars_collected: int = 0,
	stars_total: int = 3,
	coins: int = 0,
	elapsed_sec: float = 0.0,
	rank: String = "A",
	is_new_record: bool = false,
	is_hard: bool = false
) -> void:
	_is_game_finished = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if clear_stars_label:
		if is_hard:
			clear_stars_label.text = "🔥 HARD MODE CLEAR!"
		elif stars_total > 0:
			var rating := ""
			for i in range(stars_total):
				rating += "★ " if i < stars_collected else "☆ "
			clear_stars_label.text = rating.strip_edges()
	if clear_rank_label:
		var badge := "  •  🏆 REKOR BARU!" if is_new_record else ""
		clear_rank_label.text = "RANK %s%s" % [rank, badge]
		match rank:
			"S":
				clear_rank_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.25, 1.0))
			"A":
				clear_rank_label.add_theme_color_override("font_color", Color(0.42, 0.96, 0.95, 1.0))
			_:
				clear_rank_label.add_theme_color_override("font_color", Color(0.82, 0.86, 0.96, 1.0))
	if clear_stats_label:
		if is_hard:
			clear_stats_label.text = "Waktu Rematch: %s   •   Archmage Hard Mode Takluk!" % SaveData.format_time(elapsed_sec)
		else:
			clear_stats_label.text = "Waktu: %s   •   Koin: %d   •   Bintang: %d/%d" % [SaveData.format_time(elapsed_sec), coins, stars_collected, stars_total]
	if clear_subtitle_label:
		if is_hard:
			clear_subtitle_label.text = "Luar biasa! Pip berhasil menumbangkan\nArchmage Penjaga dalam Mode Hard!"
		elif stars_total > 0 and stars_collected >= stars_total:
			clear_subtitle_label.text = "SEMPURNA! Semua Star Piece ditemukan\ndan Kristal Sihir berhasil direbut kembali!"
		elif stars_collected > 0:
			clear_subtitle_label.text = "Dungeon selesai! (%d/%d Star Piece)\nMasih ada bintang rahasia tersembunyi di reruntuhan." % [stars_collected, stars_total]
		else:
			clear_subtitle_label.text = "Pip berhasil menaklukkan Menara Reruntuhan!\nCoba jelajahi sudut rahasia untuk 3 Star Piece."
	stage_clear_overlay.visible = true
	stage_clear_overlay.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(stage_clear_overlay, "modulate:a", 1.0, 0.45)


func _show_game_over() -> void:
	if _is_game_finished:
		return
	_is_game_finished = true
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	game_over_overlay.visible = true
	game_over_overlay.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(game_over_overlay, "modulate:a", 1.0, 0.35)


func _on_restart_pressed() -> void:
	get_tree().paused = false
	SoundFX.set_bgm_mode("explore")
	get_tree().reload_current_scene()


func open_shop_overlay(player_node: Node) -> void:
	if _rpg_overlays and _rpg_overlays.has_method("open_shop"):
		_rpg_overlays.call("open_shop", player_node)


func open_spellbook_at_tab(tab_idx: int) -> void:
	if _rpg_overlays and _rpg_overlays.has_method("open_spellbook"):
		_rpg_overlays.call("open_spellbook", _bound_player, tab_idx)


func show_achievement_toast(ach_id: String) -> void:
	if _rpg_overlays and _rpg_overlays.has_method("show_achievement_toast"):
		_rpg_overlays.call("show_achievement_toast", ach_id)


func _on_hub_pressed() -> void:
	get_tree().paused = false
	SoundFX.set_bgm_mode("explore")
	SaveData.start_in_boss_rush = false
	get_tree().change_scene_to_file(HUB_SCENE)


func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	SoundFX.set_bgm_mode("explore")
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _on_hp_changed(current_hp: int, max_hp: int) -> void:
	hp_bar.max_value = max_hp
	var tween := create_tween()
	tween.tween_property(hp_bar, "value", float(current_hp), 0.18)
	hp_value_label.text = "%d/%d" % [current_hp, max_hp]
	_is_critical_hp = (current_hp == 1)
	if current_hp <= 0:
		_show_game_over()


func _on_mana_changed(current_mana: float, max_mana: float) -> void:
	if mana_bar:
		mana_bar.max_value = max_mana
		mana_bar.value = current_mana
	if ultimate_action_card and ultimate_action_label:
		var ready_now: bool = current_mana >= max_mana
		ultimate_action_label.text = "ULTI!" if ready_now else "%d%%" % int((current_mana / maxf(1.0, max_mana)) * 100.0)
		ultimate_action_card.modulate = Color(1.0, 1.0, 1.0, 1.0) if ready_now else Color(0.58, 0.58, 0.68, 0.72)


func _wire_photo_mode_buttons() -> void:
	var row := photo_mode_bar.get_node_or_null("VBox/BtnRow")
	if row == null:
		return
	var b_jelly := row.get_node_or_null("FormJelly") as Button
	var b_stone := row.get_node_or_null("FormStone") as Button
	var b_wisp := row.get_node_or_null("FormWisp") as Button
	if b_jelly:
		b_jelly.pressed.connect(func(): _photo_set_form(0))
	if b_stone:
		b_stone.pressed.connect(func(): _photo_set_form(1))
	if b_wisp:
		b_wisp.pressed.connect(func(): _photo_set_form(2))

	var mood_names := ["MoodNormal", "MoodFocus", "MoodEffort", "MoodShock", "MoodHappy"]
	for i in range(mood_names.size()):
		var btn := row.get_node_or_null(mood_names[i]) as Button
		if btn:
			var idx: int = i
			btn.pressed.connect(func(): _photo_set_mood(idx))

	var b_close := row.get_node_or_null("ClosePhoto") as Button
	if b_close:
		b_close.pressed.connect(_toggle_photo_mode)


func _photo_set_form(form_idx: int) -> void:
	if _bound_player and _bound_player.has_method("try_switch_form"):
		_bound_player.call("try_switch_form", form_idx)


func _photo_set_mood(mood_idx: int) -> void:
	if _bound_player and _bound_player.has_method("set_showcase_mood"):
		_bound_player.call("set_showcase_mood", mood_idx)


func _toggle_photo_mode() -> void:
	_is_photo_mode = not _is_photo_mode
	get_tree().paused = _is_photo_mode
	if photo_mode_bar:
		photo_mode_bar.visible = _is_photo_mode
	top_left_ui.visible = not _is_photo_mode
	top_right_ui.visible = not _is_photo_mode
	bottom_right_ui.visible = not _is_photo_mode
	var cur := get_tree().current_scene
	if cur:
		var cam := cur.get_node_or_null("CameraRig")
		if cam and cam.has_method("set_photo_mode"):
			cam.call("set_photo_mode", _is_photo_mode)


func _on_form_changed(new_form: int) -> void:
	form_jelly_card.modulate = Color(1, 1, 1, 1) if new_form == 0 else Color(0.5, 0.5, 0.58, 0.65)
	form_stone_card.modulate = Color(1, 1, 1, 1) if new_form == 1 else Color(0.5, 0.5, 0.58, 0.65)
	form_wisp_card.modulate = Color(1, 1, 1, 1) if new_form == 2 else Color(0.5, 0.5, 0.58, 0.65)

	match new_form:
		0:
			form_tag_label.text = "JELLY"
			primary_action_label.text = "SIHIR"
		1:
			form_tag_label.text = "STONE"
			primary_action_label.text = "SLAM"
		2:
			form_tag_label.text = "WISP"
			primary_action_label.text = "DASH"


func _on_prompt_changed(prompt_text: String) -> void:
	var has_prompt := not prompt_text.is_empty()
	prompt_panel.visible = has_prompt
	prompt_label.text = prompt_text
	if has_prompt:
		interact_action_card.modulate = Color(1, 1, 1, 1)
		interact_action_label.text = "LEMPAR" if prompt_text.contains("Lempar") else "AKSI"
	else:
		interact_action_card.modulate = Color(0.65, 0.65, 0.72, 0.78)
		interact_action_label.text = "AKSI"


func _on_feedback_message(message: String) -> void:
	feedback_label.text = message
	feedback_label.visible = true
	_feedback_timer = 2.4
