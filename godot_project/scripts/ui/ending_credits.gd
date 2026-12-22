extends Control
class_name EndingCredits

## Tahap 4 Ekspansi D: Grand Ending & Credit Roll setelah mengalahkan Final Boss Lord Malakor!

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const SaveData = preload("res://scripts/systems/save_manager.gd")

const HUB_SCENE := "res://scenes/levels/village_hub.tscn"
const MENU_SCENE := "res://scenes/ui/main_menu.tscn"

var _scroll_box: VBoxContainer = null
var _scroll_speed: float = 38.0
var _scroll_y: float = 0.0
var _panel_h: float = 340.0


func _ready() -> void:
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	SoundFX.ensure_started(self)
	SoundFX.set_bgm_mode("explore")
	SoundFX.play("victory", -4.0)
	_build_ui()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.04, 0.12, 1.0)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(760, 540)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.07, 0.17, 0.96)
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 3
	sb.border_color = Color(1.0, 0.84, 0.3, 0.95)
	sb.corner_radius_top_left = 20
	sb.corner_radius_top_right = 20
	sb.corner_radius_bottom_right = 20
	sb.corner_radius_bottom_left = 20
	sb.content_margin_left = 36.0
	sb.content_margin_top = 26.0
	sb.content_margin_right = 36.0
	sb.content_margin_bottom = 26.0
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 14)
	card.add_child(root_vb)

	var title := Label.new()
	title.text = "✨ PETUALANGAN SELESAI — ELDERGROVE SELAMAT! ✨"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.32, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_vb.add_child(title)

	var rec: Dictionary = SaveData.load_record()
	var achs: Array = rec.get("achievements", []) as Array
	var stats := Label.new()
	stats.text = "Dompet: %d Koin  •  Trofi Terbuka: %d / %d  •  Tamat Stage 1-3: %dx" % [
		int(rec.get("wallet_coins", 0)),
		achs.size(),
		SaveData.ACHIEVEMENTS.size(),
		int(rec.get("stage3_clears", 1)),
	]
	stats.add_theme_font_size_override("font_size", 15)
	stats.add_theme_color_override("font_color", Color(0.45, 0.96, 1.0, 1.0))
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_vb.add_child(stats)

	# Area Credit Roll Bergulir Otomatis
	var clip_panel := Control.new()
	clip_panel.clip_contents = true
	clip_panel.custom_minimum_size = Vector2(680, _panel_h)
	clip_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(clip_panel)

	_scroll_box = VBoxContainer.new()
	_scroll_box.custom_minimum_size = Vector2(680, 0)
	_scroll_box.add_theme_constant_override("separation", 12)
	_scroll_y = _panel_h
	_scroll_box.position = Vector2(0.0, _scroll_y)
	clip_panel.add_child(_scroll_box)

	var credits_lines: Array[Array] = [
		["SLIME MAGUS: THE SHIFTING HAT", 22, Color(1.0, 0.88, 0.34, 1.0)],
		["Grand Expansion v2.0 — Complete 3-World Edition", 14, Color(0.55, 0.94, 1.0, 1.0)],
		[" ", 10, Color.WHITE],
		["KISAH AKHIR", 16, Color(1.0, 0.78, 0.38, 1.0)],
		["Lord Malakor telah tumbang dan Kristal Agung kembali bersinar di Alun-alun Eldergrove.\nMaster Glim & Barnaby merayakan kepulangan Pip sang Penyihir Slime Legendaris!", 14, Color(0.92, 0.94, 0.98, 1.0)],
		[" ", 10, Color.WHITE],
		["TUGAS MATA KULIAH TEKNOLOGI MULTIMEDIA — ANIMASI INTERAKTIF", 15, Color(0.55, 0.94, 1.0, 1.0)],
		["Universitas Ahmad Dahlan (UAD) • Semester 5", 14, Color(0.86, 0.9, 0.96, 1.0)],
		[" ", 10, Color.WHITE],
		["ENGINE & TEKNOLOGI", 15, Color(1.0, 0.78, 0.38, 1.0)],
		["Godot Engine 4.8 (GL Compatibility) • Custom Toon & Water Shaders\nAnimasi Prosedural 3D + Skeletal Rigging + Audio PCM 16-bit Sintesis", 13, Color(0.86, 0.9, 0.96, 1.0)],
		[" ", 10, Color.WHITE],
		["KREDIT ASET 3D (CC0 / PUBLIC DOMAIN)", 15, Color(1.0, 0.78, 0.38, 1.0)],
		["KayKit Dungeon Pack 1.1, Forest Nature 1.0, Skeletons 1.1 & Animations 1.1 — Kay Lousberg\nMedieval Village MegaKit — Quaternius", 13, Color(0.86, 0.9, 0.96, 1.0)],
		[" ", 14, Color.WHITE],
		["TERIMA KASIH TELAH BERMAIN! ♥", 20, Color(1.0, 0.62, 0.78, 1.0)],
	]
	for item in credits_lines:
		var lbl := Label.new()
		lbl.text = String(item[0])
		lbl.add_theme_font_size_override("font_size", int(item[1]))
		lbl.add_theme_color_override("font_color", item[2] as Color)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_scroll_box.add_child(lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	root_vb.add_child(btn_row)

	var hub_btn := Button.new()
	hub_btn.text = "Kembali ke Desa Hub Eldergrove"
	hub_btn.pressed.connect(func():
		SoundFX.play("ui_click", -5.0)
		get_tree().change_scene_to_file(HUB_SCENE)
	)
	btn_row.add_child(hub_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Kembali ke Main Menu"
	menu_btn.pressed.connect(func():
		SoundFX.play("ui_click", -5.0)
		get_tree().change_scene_to_file(MENU_SCENE)
	)
	btn_row.add_child(menu_btn)


func _process(delta: float) -> void:
	if _scroll_box == null:
		return
	var speed: float = _scroll_speed * (2.6 if Input.is_action_pressed("action_primary") else 1.0)
	_scroll_y -= speed * delta
	if _scroll_y < -(_scroll_box.size.y + 40.0):
		_scroll_y = _panel_h
	_scroll_box.position.y = _scroll_y
