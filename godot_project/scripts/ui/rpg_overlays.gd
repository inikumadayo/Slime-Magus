extends Control
class_name RPGOverlays

## Tahap 2 Ekspansi A & E:
## 1. Toko Barnaby si Pandai Topi (Beli Upgrade Permanen + 5 Skin Topi & Slime secara real-time!)
## 2. Buku Sihir [Tab] dengan 3 Tab: Kostum & Status | Bestiary Musuh | 8 Trofi Achievement
## 3. Toast Emas "TROFI TERBUKA!" saat mendapatkan achievement baru!

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const SaveData = preload("res://scripts/systems/save_manager.gd")

const BESTIARY_ENTRIES: Array[Dictionary] = [
	{
		"name": "Skeleton Minion",
		"zone": "Zona 4 — Pelataran Penjaga",
		"hp": "2 HP",
		"tip": "Mengejar & menebas dari jarak dekat. Mudah dihabisi pakai Combo Sihir Jelly [1] atau Stone Slam [2]. Menjatuhkan +1 HP Heart!",
	},
	{
		"name": "Skeleton Warrior (Perisai)",
		"zone": "Zona 4 — Pelataran Penjaga",
		"hp": "3 HP",
		"tip": "Perisai kayunya menangkis sihir biasa! Pecahkan dulu pakai Stone Slime [2] Ground Slam atau Bom Sihir, lalu serang saat pusing!",
	},
	{
		"name": "Skeleton Archer (Laser)",
		"zone": "Zona 4 — Sudut Timur Laut",
		"hp": "2 HP",
		"tip": "Membidik dengan garis laser merah sebelum melepaskan panah cepat. Berlindung di balik pilar atau hindari pakai Wisp Dash [3]!",
	},
	{
		"name": "Treasure Mimic (Rahasia)",
		"zone": "Zona 2 — Ceruk Alkimia Timur",
		"hp": "3 HP",
		"tip": "Menyamar jadi peti emas biasa! Melompat mengunyah saat didekati. Kalahkan untuk hadiah +50 Koin Emas & +1 HP Heart!",
	},
	{
		"name": "Archmage Penjaga Menara (Boss)",
		"zone": "Zona 5 — Altar Tertinggi",
		"hp": "6 HP (3 Fase)",
		"tip": "Fase 1: Stone Slam [2] pecahkan perisai. Fase 2: Lempar Bom Sihir [1]+[E] sambil hindari Hujan Meteor. Fase 3: Habisi saat STUN!",
	},
	{
		"name": "Archmage [HARD MODE]",
		"zone": "Boss Rematch (Main Menu)",
		"hp": "8 HP (Agresif)",
		"tip": "Memicu Hujan 5 Meteor sejak Fase 1 & gelombang kejut lebih cepat! Manfaatkan Ultimate [F] dan upgrade Toko Barnaby!",
	},
	{
		"name": "Iron Dread Knight (Boss 1-2)",
		"zone": "Stage 1-2 — Hutan Kabut & Ngarai Kuno",
		"hp": "6 HP (Armor Besi)",
		"tip": "Armor depannya kebal saat normal! Pancing serudukannya (garis merah) menabrak salah satu dari 4 Pilar Batu agar PUSING, atau retakkan armornya pakai Stone Slam [2]!",
	},
	{
		"name": "Lord Malakor (FINAL BOSS 1-3)",
		"zone": "Stage 1-3 — Singgasana Kristal Beku",
		"hp": "9 HP (3 Fase Epik)",
		"tip": "Fase 1: Stone Slam [2] pecahkan Perisai Es. Fase 2: Kalahkan 2 Kloning Bayangan! Fase 3: Hindari Laser Putar pakai Wisp Dash [3] lalu habisi dengan semua serangan & Ultimate [F]!",
	},
]

var bound_player: Node = null
var is_open: bool = false

var _backdrop: ColorRect = null
var _center_box: CenterContainer = null
var _shop_panel: PanelContainer = null
var _shop_wallet_lbl: Label = null
var _shop_status_lbl: Label = null
var _shop_body_vbox: VBoxContainer = null

var _book_panel: PanelContainer = null
var _book_tab_content: VBoxContainer = null
var _book_wallet_lbl: Label = null
var _book_tab_index: int = 0
var _book_tab_btns: Array[Button] = []

var _toast_panel: PanelContainer = null
var _toast_title: Label = null
var _toast_desc: Label = null
var _toast_tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fill_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_backdrop()
	_build_shop_panel()
	_build_spellbook_panel()
	_build_toast_banner()


func _fill_rect(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.grow_vertical = Control.GROW_DIRECTION_BOTH


func _make_panel_style(bg: Color, border: Color, radius: int = 16, pad_x: float = 24.0, pad_y: float = 18.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = border
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_right = radius
	sb.corner_radius_bottom_left = radius
	sb.content_margin_left = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_right = pad_x
	sb.content_margin_bottom = pad_y
	return sb


func _build_backdrop() -> void:
	_backdrop = ColorRect.new()
	_fill_rect(_backdrop)
	_backdrop.color = Color(0.04, 0.04, 0.09, 0.72)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.visible = false
	add_child(_backdrop)

	_center_box = CenterContainer.new()
	_fill_rect(_center_box)
	_center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.add_child(_center_box)


func _build_shop_panel() -> void:
	_shop_panel = PanelContainer.new()
	_shop_panel.custom_minimum_size = Vector2(680, 490)
	_shop_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.08, 0.16, 0.97), Color(0.96, 0.78, 0.28, 0.95)))
	_shop_panel.visible = false
	_center_box.add_child(_shop_panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	_shop_panel.add_child(root_vb)

	var hdr := HBoxContainer.new()
	root_vb.add_child(hdr)

	var title := Label.new()
	title.text = "TOKO BARNABY — UPGRADE & SKIN TOPI"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.32, 1.0))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	_shop_wallet_lbl = Label.new()
	_shop_wallet_lbl.text = "Dompet: 0 Koin"
	_shop_wallet_lbl.add_theme_font_size_override("font_size", 16)
	_shop_wallet_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45, 1.0))
	hdr.add_child(_shop_wallet_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(scroll)

	_shop_body_vbox = VBoxContainer.new()
	_shop_body_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_body_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(_shop_body_vbox)

	_shop_status_lbl = Label.new()
	_shop_status_lbl.text = "Selamat datang! Gunakan Koin Emas untuk memperkuat Pip & mengganti warna topi."
	_shop_status_lbl.add_theme_font_size_override("font_size", 13)
	_shop_status_lbl.add_theme_color_override("font_color", Color(0.62, 0.94, 0.98, 1.0))
	_shop_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_vb.add_child(_shop_status_lbl)

	var close_btn := Button.new()
	close_btn.text = "Tutup Toko [Esc]"
	close_btn.pressed.connect(close_all)
	root_vb.add_child(close_btn)


func _build_spellbook_panel() -> void:
	_book_panel = PanelContainer.new()
	_book_panel.custom_minimum_size = Vector2(700, 500)
	_book_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.08, 0.17, 0.97), Color(0.45, 0.88, 0.98, 0.95)))
	_book_panel.visible = false
	_center_box.add_child(_book_panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	_book_panel.add_child(root_vb)

	var hdr := HBoxContainer.new()
	root_vb.add_child(hdr)

	var title := Label.new()
	title.text = "BUKU SIHIR PIP [TAB]"
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color(0.48, 0.95, 1.0, 1.0))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	_book_wallet_lbl = Label.new()
	_book_wallet_lbl.text = "Dompet: 0 Koin"
	_book_wallet_lbl.add_theme_font_size_override("font_size", 15)
	_book_wallet_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36, 1.0))
	hdr.add_child(_book_wallet_lbl)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	root_vb.add_child(tab_row)

	var tab_titles := ["1. Upgrade & Kostum", "2. Bestiary Musuh", "3. Trofi & Misi (10)"]
	for i in range(tab_titles.size()):
		var b := Button.new()
		b.text = tab_titles[i]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx: int = i
		b.pressed.connect(func(): _switch_book_tab(idx))
		tab_row.add_child(b)
		_book_tab_btns.append(b)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(scroll)

	_book_tab_content = VBoxContainer.new()
	_book_tab_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_book_tab_content.add_theme_constant_override("separation", 8)
	scroll.add_child(_book_tab_content)

	var close_btn := Button.new()
	close_btn.text = "Tutup Buku Sihir [Tab / Esc]"
	close_btn.pressed.connect(close_all)
	root_vb.add_child(close_btn)


func _build_toast_banner() -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.offset_left = -210.0
	_toast_panel.offset_right = 210.0
	_toast_panel.offset_top = 18.0
	_toast_panel.offset_bottom = 86.0
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.1, 0.22, 0.96), Color(1.0, 0.84, 0.26, 1.0), 12, 16.0, 10.0))
	_toast_panel.visible = false
	add_child(_toast_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	_toast_panel.add_child(vb)

	_toast_title = Label.new()
	_toast_title.text = "🏆 TROFI TERBUKA!"
	_toast_title.add_theme_font_size_override("font_size", 14)
	_toast_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.3, 1.0))
	_toast_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_toast_title)

	_toast_desc = Label.new()
	_toast_desc.text = ""
	_toast_desc.add_theme_font_size_override("font_size", 12)
	_toast_desc.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0, 1.0))
	_toast_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_toast_desc)


func show_achievement_toast(ach_id: String) -> void:
	var info: Dictionary = SaveData.get_achievement_info(ach_id)
	if _toast_panel == null:
		return
	_toast_title.text = "🏆 TROFI TERBUKA: %s" % String(info.get("title", ach_id))
	_toast_desc.text = String(info.get("desc", ""))
	_toast_panel.visible = true
	_toast_panel.modulate.a = 0.0
	SoundFX.play("star", -4.0)
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast_panel, "modulate:a", 1.0, 0.3)
	_toast_tween.tween_interval(3.0)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.45)
	_toast_tween.tween_callback(func(): _toast_panel.visible = false)


func open_shop(player: Node) -> void:
	bound_player = player
	is_open = true
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_backdrop.visible = true
	_shop_panel.visible = true
	_book_panel.visible = false
	_rebuild_shop_rows()


func open_spellbook(player: Node, tab_idx: int = 0) -> void:
	bound_player = player
	is_open = true
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_backdrop.visible = true
	_shop_panel.visible = false
	_book_panel.visible = true
	_switch_book_tab(tab_idx)


func close_all() -> void:
	if not is_open:
		return
	SoundFX.play("ui_click", -7.0)
	is_open = false
	_backdrop.visible = false
	_shop_panel.visible = false
	_book_panel.visible = false
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _clear_container(box: Container) -> void:
	for c in box.get_children():
		c.queue_free()


func _rebuild_shop_rows() -> void:
	_clear_container(_shop_body_vbox)
	var rec: Dictionary = SaveData.load_record()
	var wallet: int = int(rec.get("wallet_coins", 0))
	_shop_wallet_lbl.text = "Dompet: %d Koin" % wallet

	# Bagian 1: Upgrade Permanen
	var sec1 := Label.new()
	sec1.text = "— UPGRADE PERMANEN —"
	sec1.add_theme_font_size_override("font_size", 14)
	sec1.add_theme_color_override("font_color", Color(0.55, 0.94, 1.0, 1.0))
	_shop_body_vbox.add_child(sec1)

	var upgs: Array[Dictionary] = [
		{"key": "hp_level", "name": "Heart Vessel (+1 Max HP)", "desc": "Menambah kapasitas darah Pip (Max 7 HP)."},
		{"key": "power_level", "name": "Arcane Lens (+Power & +22% Mana)", "desc": "Memperbesar & mempercepat Arcane Bolt serta mengisi Ultimate lebih cepat."},
		{"key": "agility_level", "name": "Feather Charm (-Cooldown Dash/Slam)", "desc": "Mempercepat cooldown Wisp Dash & Stone Ground Slam."},
	]
	for u in upgs:
		var k: String = String(u["key"])
		var lvl: int = int(rec.get(k, 0))
		var cost: int = SaveData.get_upgrade_cost(k, lvl)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.13, 0.12, 0.22, 0.92), Color(0.45, 0.45, 0.65, 0.55), 10, 12.0, 8.0))
		var row := HBoxContainer.new()
		card.add_child(row)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info_vb)
		var nl := Label.new()
		nl.text = "%s   [Lv.%d / 2]" % [String(u["name"]), lvl]
		nl.add_theme_font_size_override("font_size", 14)
		info_vb.add_child(nl)
		var dl := Label.new()
		dl.text = String(u["desc"])
		dl.add_theme_font_size_override("font_size", 12)
		dl.add_theme_color_override("font_color", Color(0.78, 0.82, 0.92, 0.9))
		info_vb.add_child(dl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(130, 34)
		if lvl >= 2:
			btn.text = "MAX"
			btn.disabled = true
		else:
			btn.text = "Beli (%d Koin)" % cost
			var key_cap: String = k
			btn.pressed.connect(func(): _on_buy_upgrade(key_cap))
		row.add_child(btn)
		_shop_body_vbox.add_child(card)

	# Bagian 2: 5 Skin Warna Topi & Slime
	var sec2 := Label.new()
	sec2.text = "— 5 KOSTUM TOPI & WARNA SLIME —"
	sec2.add_theme_font_size_override("font_size", 14)
	sec2.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34, 1.0))
	_shop_body_vbox.add_child(sec2)

	var owned: Array = rec.get("unlocked_skins", ["classic"]) as Array
	var equipped: String = String(rec.get("equipped_skin", "classic"))
	for sid in ["classic", "ember", "gold", "void", "sakura"]:
		var sdata: Dictionary = SaveData.SKINS[sid]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.13, 0.12, 0.22, 0.92), (sdata["jelly"] as Color) if sid == equipped else Color(0.42, 0.42, 0.58, 0.45), 10, 12.0, 8.0))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var swatch := ColorRect.new()
		swatch.custom_minimum_size = Vector2(28, 28)
		swatch.color = sdata["jelly"] as Color
		row.add_child(swatch)

		var hat_sw := ColorRect.new()
		hat_sw.custom_minimum_size = Vector2(20, 28)
		hat_sw.color = sdata["hat"] as Color
		row.add_child(hat_sw)

		var nl := Label.new()
		nl.text = String(sdata["name"])
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.add_theme_font_size_override("font_size", 14)
		row.add_child(nl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(130, 32)
		if sid == equipped:
			btn.text = "DIPAKAI ✓"
			btn.disabled = true
		elif owned.has(sid):
			btn.text = "Pakai Skin"
		else:
			btn.text = "Beli (%d Koin)" % int(sdata["cost"])
		var sid_cap: String = sid
		btn.pressed.connect(func(): _on_buy_or_equip_skin(sid_cap, true))
		row.add_child(btn)
		_shop_body_vbox.add_child(card)


func _on_buy_upgrade(upgrade_key: String) -> void:
	var res: Dictionary = SaveData.buy_upgrade(upgrade_key)
	_shop_status_lbl.text = String(res.get("msg", ""))
	if bool(res.get("ok", false)):
		SoundFX.play("star", -5.0)
		if bound_player and is_instance_valid(bound_player) and bound_player.has_method("refresh_rpg_stats_and_skin"):
			bound_player.call("refresh_rpg_stats_and_skin", false)
		var ach: String = String(res.get("achievement", ""))
		if not ach.is_empty():
			show_achievement_toast(ach)
		_rebuild_shop_rows()
	else:
		SoundFX.play("ui_click", -4.0)


func _on_buy_or_equip_skin(skin_id: String, from_shop: bool) -> void:
	var res: Dictionary = SaveData.buy_or_equip_skin(skin_id)
	if from_shop and _shop_status_lbl:
		_shop_status_lbl.text = String(res.get("msg", ""))
	if bool(res.get("ok", false)):
		SoundFX.play("transform", -5.0)
		if bound_player and is_instance_valid(bound_player) and bound_player.has_method("refresh_rpg_stats_and_skin"):
			bound_player.call("refresh_rpg_stats_and_skin", false)
		var ach: String = String(res.get("achievement", ""))
		if not ach.is_empty():
			show_achievement_toast(ach)
		if from_shop:
			_rebuild_shop_rows()
		else:
			_switch_book_tab(0)
	else:
		SoundFX.play("ui_click", -4.0)


func _switch_book_tab(idx: int) -> void:
	_book_tab_index = clampi(idx, 0, 2)
	SoundFX.play("ui_click", -8.0)
	for i in range(_book_tab_btns.size()):
		_book_tab_btns[i].modulate = Color(1.0, 0.92, 0.45, 1.0) if i == _book_tab_index else Color(0.75, 0.8, 0.92, 0.8)

	_clear_container(_book_tab_content)
	var rec: Dictionary = SaveData.load_record()
	_book_wallet_lbl.text = "Dompet: %d Koin" % int(rec.get("wallet_coins", 0))

	match _book_tab_index:
		0:
			_fill_book_stats_and_skins(rec)
		1:
			_fill_book_bestiary()
		2:
			_fill_book_achievements(rec)


func _fill_book_stats_and_skins(rec: Dictionary) -> void:
	var stats_card := PanelContainer.new()
	stats_card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.13, 0.12, 0.24, 0.92), Color(0.45, 0.86, 0.95, 0.55), 10, 14.0, 10.0))
	var sl := Label.new()
	sl.text = "STATUS UPGRADE PIP (Belanja di Barnaby — Desa Hub Eldergrove)\n• Heart Vessel: Lv.%d/2 (Max HP: %d)\n• Arcane Lens: Lv.%d/2 (+Power Bolt & +Mana)\n• Feather Charm: Lv.%d/2 (-Cooldown Dash & Slam)" % [
		int(rec.get("hp_level", 0)), 5 + int(rec.get("hp_level", 0)),
		int(rec.get("power_level", 0)),
		int(rec.get("agility_level", 0)),
	]
	sl.add_theme_font_size_override("font_size", 13)
	stats_card.add_child(sl)
	_book_tab_content.add_child(stats_card)

	var owned: Array = rec.get("unlocked_skins", ["classic"]) as Array
	var equipped: String = String(rec.get("equipped_skin", "classic"))
	for sid in ["classic", "ember", "gold", "void", "sakura"]:
		var sdata: Dictionary = SaveData.SKINS[sid]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.12, 0.12, 0.22, 0.9), (sdata["jelly"] as Color) if sid == equipped else Color(0.4, 0.4, 0.56, 0.45), 10, 12.0, 8.0))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var sw := ColorRect.new()
		sw.custom_minimum_size = Vector2(24, 24)
		sw.color = sdata["jelly"] as Color
		row.add_child(sw)

		var nl := Label.new()
		nl.text = String(sdata["name"])
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(140, 30)
		if sid == equipped:
			btn.text = "DIPAKAI ✓"
			btn.disabled = true
		elif owned.has(sid):
			btn.text = "Pakai Kostum"
			var sc: String = sid
			btn.pressed.connect(func(): _on_buy_or_equip_skin(sc, false))
		else:
			btn.text = "Terkunci (%d Koin)" % int(sdata["cost"])
			btn.disabled = true
		row.add_child(btn)
		_book_tab_content.add_child(card)


func _fill_book_bestiary() -> void:
	for entry in BESTIARY_ENTRIES:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.13, 0.11, 0.22, 0.92), Color(0.92, 0.55, 0.35, 0.55), 10, 12.0, 8.0))
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 3)
		card.add_child(vb)

		var tl := Label.new()
		tl.text = "%s   •   %s   (%s)" % [String(entry["name"]), String(entry["hp"]), String(entry["zone"])]
		tl.add_theme_font_size_override("font_size", 14)
		tl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.36, 1.0))
		vb.add_child(tl)

		var dl := Label.new()
		dl.text = String(entry["tip"])
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.add_theme_font_size_override("font_size", 12)
		dl.add_theme_color_override("font_color", Color(0.86, 0.9, 0.96, 0.95))
		vb.add_child(dl)
		_book_tab_content.add_child(card)


func _fill_book_achievements(rec: Dictionary) -> void:
	var unlocked: Array = rec.get("achievements", []) as Array
	var sum_lbl := Label.new()
	sum_lbl.text = "Trofi Terbuka: %d / %d" % [unlocked.size(), SaveData.ACHIEVEMENTS.size()]
	sum_lbl.add_theme_font_size_override("font_size", 14)
	sum_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35, 1.0))
	_book_tab_content.add_child(sum_lbl)

	for a in SaveData.ACHIEVEMENTS:
		var aid: String = String(a["id"])
		var has_it: bool = unlocked.has(aid)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.16, 0.22, 0.94) if has_it else Color(0.1, 0.1, 0.16, 0.78), Color(1.0, 0.84, 0.26, 0.9) if has_it else Color(0.4, 0.42, 0.52, 0.45), 10, 12.0, 8.0))
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		card.add_child(vb)

		var tl := Label.new()
		tl.text = ("%s  %s" % ["🏆 [TERBUKA]" if has_it else "🔒 [TERKUNCI]", String(a["title"])])
		tl.add_theme_font_size_override("font_size", 14)
		tl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.32, 1.0) if has_it else Color(0.65, 0.68, 0.76, 0.85))
		vb.add_child(tl)

		var dl := Label.new()
		dl.text = String(a["desc"])
		dl.add_theme_font_size_override("font_size", 12)
		dl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.95, 0.9) if has_it else Color(0.55, 0.58, 0.66, 0.8))
		vb.add_child(dl)
		_book_tab_content.add_child(card)
