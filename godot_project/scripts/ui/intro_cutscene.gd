extends Control
class_name IntroCutscene

## Tahap 3 Ekspansi D: Opening Story Cutscene Interaktif (4 Babak Beranimasi + Typewriter + Musik)
## Menceritakan asal-usul Pip menemukan Topi Pengubah Wujud Agung & pencurian Kristal Eldergrove!

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const SaveData = preload("res://scripts/systems/save_manager.gd")

const HUB_SCENE := "res://scenes/levels/village_hub.tscn"

const SCENES: Array[Dictionary] = [
	{
		"chapter": "BABAK I  •  MALAM DI DESA ELDERGROVE",
		"title": "Kristal Penjaga Yang Hilang",
		"text": "Berabad-abad lamanya, Desa Eldergrove dilindungi oleh Kristal Sihir Kuno di pusat alun-alun.\nNamun suatu malam berkabut, Archmage Tengkorak dan pasukan besinya menyerbu desa dan mencuri Kristal itu ke tiga benteng gelap!",
		"bg": Color(0.05, 0.06, 0.14, 1.0),
		"accent": Color(0.35, 0.92, 1.0, 1.0),
		"emblem": "💎",
	},
	{
		"chapter": "BABAK II  •  KECELAKAAN KECIL DI MENARA",
		"title": "Topi Penyihir Agung",
		"text": "Para ksatria desa kewalahan menghadapi perisai batu dan jeruji besi sihir.\nDi tengah kekacauan itu, Topi Pengubah Wujud milik Master Glim jatuh tepat ke atas kepala seekor slime kecil penasaran bernama PIP!",
		"bg": Color(0.08, 0.05, 0.16, 1.0),
		"accent": Color(1.0, 0.84, 0.3, 1.0),
		"emblem": "🎩",
	},
	{
		"chapter": "BABAK III  •  KEKUATAN TIGA WUJUD",
		"title": "Jelly • Stone • Wisp",
		"text": "Ajaibnya, Pip mampu mengendalikan tiga wujud fisika Topi Sihir!\n[1] Jelly yang lincah melempar sihir, [2] Stone seberat batu pemecah perisai, dan [3] Wisp secepat angin yang menembus jeruji serta badai!",
		"bg": Color(0.05, 0.1, 0.14, 1.0),
		"accent": Color(0.42, 0.98, 0.84, 1.0),
		"emblem": "✨",
	},
	{
		"chapter": "BABAK IV  •  PETUALANGAN DIMULAI",
		"title": "Slime Magus: The Shifting Hat",
		"text": "Kini harapan Eldergrove bertumpu pada seekor slime bertopi penyihir.\nBersiaplah di Desa Hub, perkuat topimu di Toko Barnaby, dan taklukkan Menara Reruntuhan serta Hutan Kabut!",
		"bg": Color(0.09, 0.06, 0.14, 1.0),
		"accent": Color(1.0, 0.68, 0.28, 1.0),
		"emblem": "⚔️",
	},
]

var _index: int = 0
var _visible_chars: int = 0
var _full_text: String = ""
var _char_timer: float = 0.0
var _time: float = 0.0

var _bg_rect: ColorRect = null
var _orb_glow: Panel = null
var _chapter_lbl: Label = null
var _title_lbl: Label = null
var _body_lbl: Label = null
var _hint_lbl: Label = null
var _emblem_lbl: Label = null


func _ready() -> void:
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	SoundFX.ensure_started(self)
	SoundFX.set_bgm_mode("explore")
	_build_ui()
	_show_scene(0)


func _build_ui() -> void:
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_rect.color = Color(0.05, 0.06, 0.14, 1.0)
	add_child(_bg_rect)

	# Letterbox sinematik atas & bawah
	for is_top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color(0.02, 0.02, 0.04, 1.0)
		bar.anchor_left = 0.0
		bar.anchor_right = 1.0
		if is_top:
			bar.anchor_top = 0.0
			bar.anchor_bottom = 0.0
			bar.offset_bottom = 54.0
		else:
			bar.anchor_top = 1.0
			bar.anchor_bottom = 1.0
			bar.offset_top = -54.0
		add_child(bar)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(760, 420)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.07, 0.15, 0.92)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.95, 0.78, 0.3, 0.85)
	sb.corner_radius_top_left = 18
	sb.corner_radius_top_right = 18
	sb.corner_radius_bottom_right = 18
	sb.corner_radius_bottom_left = 18
	sb.content_margin_left = 40.0
	sb.content_margin_top = 32.0
	sb.content_margin_right = 40.0
	sb.content_margin_bottom = 28.0
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(vb)

	_chapter_lbl = Label.new()
	_chapter_lbl.add_theme_font_size_override("font_size", 14)
	_chapter_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_chapter_lbl)

	# Lingkaran diorama visual tengah
	var orb_center := CenterContainer.new()
	vb.add_child(orb_center)

	_orb_glow = Panel.new()
	_orb_glow.custom_minimum_size = Vector2(110, 110)
	var osb := StyleBoxFlat.new()
	osb.bg_color = Color(0.16, 0.22, 0.34, 0.9)
	osb.border_width_left = 3
	osb.border_width_top = 3
	osb.border_width_right = 3
	osb.border_width_bottom = 3
	osb.border_color = Color(0.35, 0.92, 1.0, 0.95)
	osb.corner_radius_top_left = 55
	osb.corner_radius_top_right = 55
	osb.corner_radius_bottom_right = 55
	osb.corner_radius_bottom_left = 55
	_orb_glow.add_theme_stylebox_override("panel", osb)
	orb_center.add_child(_orb_glow)

	_emblem_lbl = Label.new()
	_emblem_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_emblem_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_emblem_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_emblem_lbl.add_theme_font_size_override("font_size", 46)
	_orb_glow.add_child(_emblem_lbl)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 30)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55, 1.0))
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_title_lbl)

	_body_lbl = Label.new()
	_body_lbl.custom_minimum_size = Vector2(640, 110)
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.add_theme_font_size_override("font_size", 17)
	_body_lbl.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98, 1.0))
	_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_body_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 18)
	vb.add_child(btn_row)

	_hint_lbl = Label.new()
	_hint_lbl.add_theme_font_size_override("font_size", 13)
	_hint_lbl.add_theme_color_override("font_color", Color(0.75, 0.92, 0.98, 0.9))
	btn_row.add_child(_hint_lbl)

	var skip_btn := Button.new()
	skip_btn.text = "Lewati Cerita [Esc] ⏭"
	skip_btn.pressed.connect(_finish_cutscene)
	btn_row.add_child(skip_btn)


func _show_scene(idx: int) -> void:
	_index = idx
	var sc: Dictionary = SCENES[idx]
	var accent: Color = sc["accent"] as Color
	_chapter_lbl.text = String(sc["chapter"])
	_chapter_lbl.add_theme_color_override("font_color", accent)
	_title_lbl.text = String(sc["title"])
	_emblem_lbl.text = String(sc["emblem"])
	_full_text = String(sc["text"])
	_body_lbl.text = _full_text
	_visible_chars = 0
	_body_lbl.visible_characters = 0
	_char_timer = 0.0
	_hint_lbl.text = "[Spasi / Klik] Masuk Desa Eldergrove ▸" if idx >= SCENES.size() - 1 else "[Spasi / Klik] Babak Berikutnya (%d/%d) ▸" % [idx + 1, SCENES.size()]

	var tw := create_tween()
	tw.tween_property(_bg_rect, "color", sc["bg"] as Color, 0.5)


func _process(delta: float) -> void:
	_time += delta
	if _orb_glow:
		var s: float = 1.0 + sin(_time * 3.0) * 0.045
		_orb_glow.scale = Vector2(s, s)
		_orb_glow.pivot_offset = _orb_glow.size * 0.5

	if _visible_chars < _full_text.length():
		_char_timer += delta
		if _char_timer >= 0.022:
			_char_timer = 0.0
			_visible_chars += 1
			_body_lbl.visible_characters = _visible_chars
			if _visible_chars % 4 == 0:
				SoundFX.play("dialogue_blip", -14.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_finish_cutscene()
		elif event.keycode in [KEY_SPACE, KEY_ENTER, KEY_E]:
			_advance()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()


func _advance() -> void:
	if _visible_chars < _full_text.length():
		_visible_chars = _full_text.length()
		_body_lbl.visible_characters = -1
		return
	SoundFX.play("ui_click", -6.0)
	if _index + 1 >= SCENES.size():
		_finish_cutscene()
	else:
		_show_scene(_index + 1)


func _finish_cutscene() -> void:
	SaveData.mark_intro_seen()
	SoundFX.play("transform", -5.0)
	get_tree().change_scene_to_file(HUB_SCENE)
