extends Node3D
class_name MainMenuController

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const Arch = preload("res://scripts/levels/stylized_architecture.gd")
const SkelAnimatorScript = preload("res://scripts/enemies/kaykit_skeleton_animator.gd")
const SaveData = preload("res://scripts/systems/save_manager.gd")

## Main Menu Custom Fantasy RPG — 100% bebas style default Godot!
## - tirai gradasi sinematik gelap + ornamen garis emas & partikel debu bintang (_draw)
## - tombol fantasi custom (bevel 3D, garis aksen permata, slide-hover animasi)
## - altar batu ritual oktagonal prosedural untuk Pip (bukan silinder ungu polos)
## - indikator progres pembukaan dungeon (Stage 1-1 -> 1-2 -> 1-3) + tombol Reset Progres

const INTRO_SCENE := "res://scenes/ui/intro_cutscene.tscn"
const HUB_SCENE := "res://scenes/levels/village_hub.tscn"
const DUNGEON_SCENE := "res://scenes/levels/dungeon_01.tscn"
const PLAYGROUND_SCENE := "res://scenes/levels/greybox_playground.tscn"
const DUNGEON_PATH := "res://assets/models/kaykit_dungeon/"
const FOREST_PATH := "res://assets/models/kaykit_forest/"
const SKELETON_PATH := "res://assets/models/kaykit_skeletons/"

@onready var showcase_player: Player = $ShowcasePedestal/ShowcasePip
@onready var camera_pivot: Node3D = $CameraPivot
@onready var canvas_layer: CanvasLayer = $CanvasLayer

var _time: float = 0.0
var _form_timer: float = 3.2
var _preview_index: int = 0
var _torch_lights: Array[OmniLight3D] = []
var _torch_flames: Array[MeshInstance3D] = []
var _arcane_light: OmniLight3D = null

# Referensi UI Custom Fantasy
var _custom_ui: Control = null
var _form_label: Label = null
var _form_bar: ColorRect = null
var _record_label: Label = null
var _stage_badges: Array[PanelContainer] = []
var _boss_btn: Button = null
var _reset_btn: Button = null
var _reset_confirm_timer: float = 0.0
var _notice_label: Label = null


class MenuOrnamentLayer extends Control:
	var _t: float = 0.0
	var _motes: Array[Dictionary] = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var rng := RandomNumberGenerator.new()
		rng.seed = 20261220
		for _i in range(28):
			_motes.append({
				"x": rng.randf_range(0.02, 0.56),
				"y": rng.randf_range(0.0, 1.0),
				"spd": rng.randf_range(0.015, 0.045),
				"sz": rng.randf_range(1.4, 3.2),
				"ph": rng.randf_range(0.0, TAU),
			})

	func _process(delta: float) -> void:
		_t += delta
		for m in _motes:
			m["y"] = float(m["y"]) - float(m["spd"]) * delta
			if float(m["y"]) < -0.02:
				m["y"] = 1.02
		queue_redraw()

	func _draw() -> void:
		var s := size
		var gold := Color(0.92, 0.74, 0.30, 0.55)
		var gold_soft := Color(0.92, 0.74, 0.30, 0.22)

		# Bingkai hairline emas halus di sekeliling layar
		draw_rect(Rect2(18, 18, s.x - 36, s.y - 36), gold_soft, false, 1.5)
		# Tulang punggung vertikal emas di sisi kiri menu
		draw_line(Vector2(38, 44), Vector2(38, s.y - 44), gold, 2.0)

		# Ornamen sudut belah ketupat (diamond flourishes)
		for pt in [Vector2(18, 18), Vector2(s.x - 18, 18), Vector2(18, s.y - 18), Vector2(s.x - 18, s.y - 18), Vector2(38, 44), Vector2(38, s.y - 44)]:
			var r := 6.0
			var diamond := PackedVector2Array([
				pt + Vector2(0, -r),
				pt + Vector2(r, 0),
				pt + Vector2(0, r),
				pt + Vector2(-r, 0),
			])
			draw_colored_polygon(diamond, Color(0.96, 0.80, 0.34, 0.78))

		# Partikel debu bintang emas naik perlahan di belakang area judul
		for m in _motes:
			var a := (sin(_t * 2.2 + float(m["ph"])) * 0.5 + 0.5) * 0.55
			var pos := Vector2(float(m["x"]) * s.x + sin(_t * 0.8 + float(m["ph"])) * 8.0, float(m["y"]) * s.y)
			draw_circle(pos, float(m["sz"]), Color(1.0, 0.86, 0.45, a))


func _ready() -> void:
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	SoundFX.ensure_started(self)
	SoundFX.set_bgm_mode("explore")

	if showcase_player:
		showcase_player.set_physics_process(false)
		showcase_player.set_process_unhandled_input(false)
		showcase_player.visual_root.rotation.y = 0.25

	_replace_pedestal_with_stone_altar()
	_build_spooky_menu_diorama()
	_build_custom_fantasy_ui()
	_update_preview_label()
	_refresh_progress_ui()


func _replace_pedestal_with_stone_altar() -> void:
	var ped := get_node_or_null("ShowcasePedestal") as Node3D
	if ped == null:
		return
	var old_mesh := ped.get_node_or_null("PedestalMesh") as MeshInstance3D
	if old_mesh:
		old_mesh.visible = false

	var mats := Arch.get_biome_materials("ruins")
	var altar := Node3D.new()
	altar.name = "RitualAltar"
	ped.add_child(altar)

	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 1.92
	bm.bottom_radius = 2.18
	bm.height = 0.28
	bm.radial_segments = 8
	bm.material = mats["trim"]
	base.mesh = bm
	base.position.y = -0.32
	altar.add_child(base)

	var col := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.56
	cm.bottom_radius = 1.72
	cm.height = 0.56
	cm.radial_segments = 8
	cm.material = mats["wall"]
	col.mesh = cm
	col.position.y = 0.08
	altar.add_child(col)

	var cap := MeshInstance3D.new()
	var cpm := CylinderMesh.new()
	cpm.top_radius = 1.66
	cpm.bottom_radius = 1.62
	cpm.height = 0.16
	cpm.radial_segments = 8
	cpm.material = mats["trim"]
	cap.mesh = cpm
	cap.position.y = 0.38
	altar.add_child(cap)

	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 1.24
	rm.outer_radius = 1.38
	rm.material = Arch.make_arcane_material(Color(0.38, 0.92, 1.0), Color(0.68, 0.35, 1.0), 1.4, 0.85, 1.3, false)
	ring.mesh = rm
	ring.position.y = 0.46
	altar.add_child(ring)


func _build_spooky_menu_diorama() -> void:
	var diorama := Node3D.new()
	diorama.name = "SpookyMenuDiorama"
	add_child(diorama)

	# Bukit hutan malam berpahat dengan triplanar shader di sekeliling diorama
	var menu_flat: Array[Rect2] = [Rect2(-5.5, -5.5, 14.0, 12.0)]
	Arch.build_sculpted_outer_terrain(diorama, null, "ruins", menu_flat, -4.0, 72.0, 72.0, -0.92, 5.8, false)

	# Lantai batu reruntuhan di bawah podium
	_spawn(diorama, DUNGEON_PATH + "floor_tile_large.gltf", Vector3(1.4, -0.9, 0.0), 0.0, Vector3(1.5, 1.0, 1.5))
	_spawn(diorama, DUNGEON_PATH + "floor_dirt_large_rocky.gltf", Vector3(-2.6, -0.92, -1.2), 90.0, Vector3(1.7, 1.0, 1.7))
	_spawn(diorama, DUNGEON_PATH + "floor_dirt_large_rocky.gltf", Vector3(5.4, -0.92, -1.2), 0.0, Vector3(1.7, 1.0, 1.7))

	# Gerbang lengkung batu gotik & dinding reruntuhan prosedural di belakang Pip
	Arch.build_doorway_arch(diorama, null, Vector3(1.4, -0.9, -3.1), 0.0, 3.6, 3.0, 4.9, "ruins", false)
	Arch.build_masonry_wall(diorama, null, Vector3(-5.8, -0.9, -3.1), Vector3(-0.9, -0.9, -3.1), -0.9, 4.0, "ruins", "ruined", 0.9, false)
	Arch.build_masonry_wall(diorama, null, Vector3(3.7, -0.9, -3.1), Vector3(8.6, -0.9, -3.1), -0.9, 3.6, "ruins", "ruined", 0.9, false)
	_spawn(diorama, DUNGEON_PATH + "banner_patternA_red.gltf", Vector3(-0.75, 1.1, -2.2), 0.0)
	_spawn(diorama, DUNGEON_PATH + "banner_patternA_blue.gltf", Vector3(3.55, 1.1, -2.2), 0.0)

	# Properti dungeon gelap
	_spawn(diorama, DUNGEON_PATH + "chest_gold.gltf", Vector3(3.45, -0.75, -0.75), -38.0, Vector3(0.88, 0.88, 0.88))
	_spawn(diorama, DUNGEON_PATH + "coin_stack_large.gltf", Vector3(2.85, -0.88, 0.35), 20.0)
	_spawn(diorama, DUNGEON_PATH + "candle_triple.gltf", Vector3(-0.35, -0.88, -0.7), 15.0)
	_spawn(diorama, DUNGEON_PATH + "candle_triple.gltf", Vector3(3.0, -0.88, -1.65), -10.0)
	_spawn(diorama, DUNGEON_PATH + "rubble_half.gltf", Vector3(-1.35, -0.88, -1.75), 30.0, Vector3(0.4, 0.4, 0.4))

	# Siluet Skeleton Archmage mengintip dari balik gerbang gelap
	var skel := _spawn(diorama, SKELETON_PATH + "Skeleton_Mage.glb", Vector3(1.4, -0.88, -5.6), 0.0, Vector3(0.95, 0.95, 0.95))
	if skel:
		var anim: Node = SkelAnimatorScript.new()
		anim.name = "SkeletonAnimator"
		skel.add_child(anim)
		if anim.call("setup_for_model", skel):
			anim.call("attach_to_hand", SKELETON_PATH + "Skeleton_Staff.gltf", "handslot.r", Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 1.0))
			anim.call("play_loop", "Ranged_Magic_Spellcasting", 0.75, 0.1)

	# Pohon mati di tepi kabut malam
	var tree_spots: Array[Array] = [
		["Tree_Bare_1_A_Color1.gltf", Vector3(-4.2, -0.9, -4.6), 25.0, 1.4],
		["Tree_Bare_2_A_Color1.gltf", Vector3(6.8, -0.9, -4.8), -30.0, 1.5],
		["Rock_2_A_Color1.gltf", Vector3(-2.6, -0.9, 1.2), 15.0, 1.2],
	]
	for ts in tree_spots:
		var s: float = ts[3]
		_spawn(diorama, FOREST_PATH + String(ts[0]), ts[1], float(ts[2]), Vector3(s, s, s))

	# Obor dinding kiri & kanan (energi seimbang agar warna banner tidak silau putih)
	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color(1.0, 0.78, 0.22, 1.0)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(1.0, 0.52, 0.12, 1.0)
	flame_mat.emission_energy_multiplier = 2.8
	var flame_mesh := SphereMesh.new()
	flame_mesh.radius = 0.14
	flame_mesh.height = 0.34
	flame_mesh.material = flame_mat

	for tx in [-0.75, 3.55]:
		var th := Node3D.new()
		th.position = Vector3(tx, 1.35, -2.1)
		diorama.add_child(th)
		_spawn(th, DUNGEON_PATH + "torch_mounted.gltf", Vector3.ZERO, 0.0)
		var fl := MeshInstance3D.new()
		fl.mesh = flame_mesh
		fl.position = Vector3(0.0, 0.55, 0.42)
		th.add_child(fl)
		_torch_flames.append(fl)

		var tl := OmniLight3D.new()
		tl.position = Vector3(0.0, 0.65, 1.05)
		tl.light_color = Color(1.0, 0.60, 0.22, 1.0)
		tl.light_energy = 1.75
		tl.omni_range = 8.5
		th.add_child(tl)
		_torch_lights.append(tl)

	_arcane_light = OmniLight3D.new()
	_arcane_light.position = Vector3(1.4, 1.4, -4.6)
	_arcane_light.light_color = Color(0.68, 0.28, 1.0, 1.0)
	_arcane_light.light_energy = 2.2
	_arcane_light.omni_range = 10.0
	diorama.add_child(_arcane_light)

	var embers := GPUParticles3D.new()
	embers.position = Vector3(1.2, 0.2, -1.2)
	embers.amount = 42
	embers.lifetime = 4.2
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(4.5, 1.8, 3.5)
	proc.direction = Vector3(0.0, 1.0, 0.0)
	proc.spread = 30.0
	proc.initial_velocity_min = 0.2
	proc.initial_velocity_max = 0.55
	proc.gravity = Vector3(0.0, 0.05, 0.0)
	embers.process_material = proc

	var em := SphereMesh.new()
	em.radius = 0.032
	em.height = 0.064
	var em_mat := StandardMaterial3D.new()
	em_mat.albedo_color = Color(1.0, 0.78, 0.36, 1.0)
	em_mat.emission_enabled = true
	em_mat.emission = Color(1.0, 0.62, 0.22, 1.0)
	em_mat.emission_energy_multiplier = 2.2
	em.material = em_mat
	embers.draw_pass_1 = em
	diorama.add_child(embers)
	Arch.unify_asset_materials(diorama, "ruins")


# ==============================================================================
# CUSTOM FANTASY TITLE SCREEN UI (ZERO DEFAULT GODOT STYLE!)
# ==============================================================================

func _build_custom_fantasy_ui() -> void:
	# Sembunyikan kotak MenuPanel lama bawaan .tscn
	var old_mc := canvas_layer.get_node_or_null("MarginContainer") as Control
	if old_mc:
		old_mc.visible = false

	_custom_ui = Control.new()
	_custom_ui.name = "CustomTitleUI"
	_custom_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas_layer.add_child(_custom_ui)

	# 1. Tirai gradasi gelap sinematik dari kiri ke tengah (menampilkan Pip di kanan!)
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.36, 0.62, 1.0])
	grad.colors = PackedColorArray([
		Color(0.03, 0.025, 0.08, 0.94),
		Color(0.04, 0.035, 0.10, 0.78),
		Color(0.04, 0.03, 0.09, 0.22),
		Color(0.0, 0.0, 0.0, 0.0),
	])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_LINEAR
	gtex.fill_from = Vector2(0.0, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)
	gtex.width = 512
	gtex.height = 64
	var curtain := TextureRect.new()
	curtain.texture = gtex
	curtain.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	curtain.stretch_mode = TextureRect.STRETCH_SCALE
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_custom_ui.add_child(curtain)

	# 2. Lapisan Ornamen Emas & Partikel Bintang
	var ornament := MenuOrnamentLayer.new()
	_custom_ui.add_child(ornament)

	# 3. Kolom Utama Kiri (Judul Regal + Tombol Fantasi + Badge Progres Stage)
	var left_margin := MarginContainer.new()
	left_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	left_margin.add_theme_constant_override("margin_left", 62)
	left_margin.add_theme_constant_override("margin_top", 46)
	left_margin.add_theme_constant_override("margin_right", 48)
	left_margin.add_theme_constant_override("margin_bottom", 42)
	_custom_ui.add_child(left_margin)

	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(440, 0)
	col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 12)
	left_margin.add_child(col)

	# --- HEADER CREST ---
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	col.add_child(header)

	var emblem_frame := PanelContainer.new()
	var e_style := StyleBoxFlat.new()
	e_style.bg_color = Color(0.09, 0.08, 0.19, 0.96)
	e_style.border_width_left = 2; e_style.border_width_top = 2
	e_style.border_width_right = 2; e_style.border_width_bottom = 3
	e_style.border_color = Color(0.96, 0.78, 0.30, 0.96)
	e_style.set_corner_radius_all(36)
	e_style.set_content_margin_all(8)
	e_style.shadow_color = Color(0.28, 0.85, 0.95, 0.25)
	e_style.shadow_size = 10
	emblem_frame.add_theme_stylebox_override("panel", e_style)
	var emblem := TextureRect.new()
	emblem.custom_minimum_size = Vector2(56, 56)
	if ResourceLoader.exists("res://icon.svg"):
		emblem.texture = load("res://icon.svg") as Texture2D
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem_frame.add_child(emblem)
	header.add_child(emblem_frame)

	var title_box := VBoxContainer.new()
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", 1)
	header.add_child(title_box)

	var title := Label.new()
	title.text = "SLIME MAGUS"
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	title.add_theme_color_override("font_outline_color", Color(0.10, 0.05, 0.18))
	title.add_theme_constant_override("outline_size", 7)
	title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.65))
	title.add_theme_constant_override("shadow_offset_y", 4)
	title_box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "T H E   S H I F T I N G   H A T"
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", Color(0.55, 0.94, 1.0))
	subtitle.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.14))
	subtitle.add_theme_constant_override("outline_size", 4)
	title_box.add_child(subtitle)

	# Tagline divider emas
	var tag_lbl := Label.new()
	tag_lbl.text = "◆  GRAND EXPANSION v2.0  •  3 DUNGEONS  ◆"
	tag_lbl.add_theme_font_size_override("font_size", 11)
	tag_lbl.add_theme_color_override("font_color", Color(0.88, 0.76, 0.48, 0.88))
	col.add_child(tag_lbl)

	var spacer_top := Control.new()
	spacer_top.custom_minimum_size = Vector2(0, 12)
	col.add_child(spacer_top)

	# --- TOMBOL FANTASI CUSTOM ---
	var play_btn := _make_fantasy_button(
		"✦   MULAI PETUALANGAN",
		Color(0.08, 0.42, 0.44, 0.94),
		Color(0.14, 0.56, 0.56, 0.98),
		Color(0.98, 0.82, 0.32, 1.0),
		true
	)
	play_btn.pressed.connect(_on_play_pressed)
	col.add_child(play_btn)

	_boss_btn = _make_fantasy_button(
		"🔥   BOSS REMATCH  (HARD MODE)",
		Color(0.38, 0.10, 0.16, 0.92),
		Color(0.52, 0.14, 0.22, 0.98),
		Color(1.0, 0.68, 0.26, 1.0),
		false
	)
	_boss_btn.pressed.connect(_on_boss_rush_pressed)
	col.add_child(_boss_btn)

	var story_btn := _make_fantasy_button(
		"📖   PUTAR CERITA PEMBUKA",
		Color(0.20, 0.12, 0.34, 0.92),
		Color(0.30, 0.18, 0.48, 0.98),
		Color(0.80, 0.58, 1.0, 1.0),
		false
	)
	story_btn.pressed.connect(_on_story_pressed)
	col.add_child(story_btn)

	var sandbox_btn := _make_fantasy_button(
		"⚔   ARENA LATIHAN",
		Color(0.12, 0.15, 0.26, 0.90),
		Color(0.18, 0.24, 0.40, 0.96),
		Color(0.56, 0.78, 0.98, 1.0),
		false
	)
	sandbox_btn.pressed.connect(_on_sandbox_pressed)
	col.add_child(sandbox_btn)

	# Baris tombol kecil bawah: Reset Progres + Keluar
	var bottom_row := HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 10)
	col.add_child(bottom_row)

	_reset_btn = _make_fantasy_button(
		"↺  Reset Progres",
		Color(0.16, 0.12, 0.18, 0.88),
		Color(0.30, 0.18, 0.24, 0.96),
		Color(0.95, 0.62, 0.34, 0.9),
		false,
		false
	)
	_reset_btn.custom_minimum_size = Vector2(0, 42)
	_reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reset_btn.add_theme_font_size_override("font_size", 13)
	_reset_btn.pressed.connect(_on_reset_pressed)
	bottom_row.add_child(_reset_btn)

	var quit_btn := _make_fantasy_button(
		"✕  Keluar",
		Color(0.22, 0.08, 0.12, 0.88),
		Color(0.36, 0.12, 0.18, 0.96),
		Color(0.95, 0.38, 0.42, 0.92),
		false,
		false
	)
	quit_btn.custom_minimum_size = Vector2(0, 42)
	quit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quit_btn.add_theme_font_size_override("font_size", 13)
	quit_btn.pressed.connect(_on_quit_pressed)
	bottom_row.add_child(quit_btn)

	# Notifikasi inline singkat (misal saat klik fitur terkunci / reset progres)
	_notice_label = Label.new()
	_notice_label.text = ""
	_notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice_label.add_theme_font_size_override("font_size", 12)
	_notice_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
	col.add_child(_notice_label)

	var flex := Control.new()
	flex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	flex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(flex)

	# --- STRIP MEDALI PROGRES DUNGEON (1-1 -> 1-2 -> 1-3) ---
	var stage_row := HBoxContainer.new()
	stage_row.add_theme_constant_override("separation", 8)
	col.add_child(stage_row)
	_stage_badges.clear()
	for _i in range(3):
		var badge := PanelContainer.new()
		badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var lbl := Label.new()
		lbl.name = "BadgeLabel"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 12)
		badge.add_child(lbl)
		stage_row.add_child(badge)
		_stage_badges.append(badge)

	# --- BAR REKOR PETUALANG ---
	var rec_panel := PanelContainer.new()
	var r_style := StyleBoxFlat.new()
	r_style.bg_color = Color(0.06, 0.05, 0.13, 0.86)
	r_style.border_width_left = 3
	r_style.border_color = Color(0.92, 0.74, 0.28, 0.9)
	r_style.set_corner_radius_all(4)
	r_style.content_margin_left = 14; r_style.content_margin_right = 14
	r_style.content_margin_top = 8; r_style.content_margin_bottom = 8
	rec_panel.add_theme_stylebox_override("panel", r_style)
	_record_label = Label.new()
	_record_label.add_theme_font_size_override("font_size", 12)
	_record_label.add_theme_color_override("font_color", Color(0.92, 0.90, 0.82))
	rec_panel.add_child(_record_label)
	col.add_child(rec_panel)

	# 4. Pil Showcase Wujud Pip di Pojok Kanan Bawah (tanpa mengganggu altar 3D!)
	var form_panel := PanelContainer.new()
	form_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	form_panel.offset_left = -390
	form_panel.offset_top = -84
	form_panel.offset_right = -44
	form_panel.offset_bottom = -38
	var fp_style := StyleBoxFlat.new()
	fp_style.bg_color = Color(0.05, 0.05, 0.12, 0.82)
	fp_style.border_width_top = 1; fp_style.border_width_bottom = 1; fp_style.border_width_right = 1
	fp_style.border_color = Color(0.88, 0.74, 0.34, 0.45)
	fp_style.corner_radius_top_right = 12; fp_style.corner_radius_bottom_right = 12
	fp_style.corner_radius_top_left = 4; fp_style.corner_radius_bottom_left = 4
	form_panel.add_theme_stylebox_override("panel", fp_style)
	_custom_ui.add_child(form_panel)

	var fp_row := HBoxContainer.new()
	fp_row.add_theme_constant_override("separation", 12)
	form_panel.add_child(fp_row)

	_form_bar = ColorRect.new()
	_form_bar.custom_minimum_size = Vector2(6, 0)
	_form_bar.color = Color(0.24, 0.92, 0.88)
	fp_row.add_child(_form_bar)

	_form_label = Label.new()
	_form_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_form_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_form_label.add_theme_font_size_override("font_size", 13)
	_form_label.add_theme_color_override("font_color", Color(0.90, 0.96, 1.0))
	fp_row.add_child(_form_label)


func _make_fantasy_button(txt: String, bg: Color, hover_bg: Color, accent: Color, is_hero: bool, allow_slide: bool = true) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(440, 54 if is_hero else 46)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 17 if is_hero else 14)
	btn.add_theme_color_override("font_color", Color(0.98, 0.96, 0.90))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.82))
	btn.add_theme_color_override("font_pressed_color", Color(0.95, 0.88, 0.55))

	var norm := _build_btn_style(bg, accent, 5, 3)
	var hov := _build_btn_style(hover_bg, accent.lerp(Color.WHITE, 0.35), 7, 3)
	var prs := _build_btn_style(bg.darkened(0.2), accent, 5, 1)
	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	btn.mouse_entered.connect(func():
		SoundFX.play("ui_click", -14.0)
		if allow_slide:
			if btn.has_meta("_hover_tw"):
				var prev_tw: Tween = btn.get_meta("_hover_tw") as Tween
				if prev_tw and prev_tw.is_valid():
					prev_tw.kill()
			var tw := create_tween()
			btn.set_meta("_hover_tw", tw)
			tw.tween_property(btn, "position:x", 8.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func():
		if allow_slide:
			if btn.has_meta("_hover_tw"):
				var prev_tw: Tween = btn.get_meta("_hover_tw") as Tween
				if prev_tw and prev_tw.is_valid():
					prev_tw.kill()
			var tw := create_tween()
			btn.set_meta("_hover_tw", tw)
			tw.tween_property(btn, "position:x", 0.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	return btn


func _build_btn_style(bg: Color, accent: Color, left_w: int, bottom_w: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_width_left = left_w
	s.border_width_bottom = bottom_w
	s.border_width_top = 1
	s.border_width_right = 1
	s.border_color = accent
	s.corner_radius_top_left = 4
	s.corner_radius_bottom_left = 4
	s.corner_radius_top_right = 16
	s.corner_radius_bottom_right = 6
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	s.shadow_size = 5
	s.shadow_offset = Vector2(0, 3)
	return s


func _set_badge_state(idx: int, title_txt: String, border_col: Color, bg_col: Color, font_col: Color) -> void:
	if idx >= _stage_badges.size():
		return
	var panel := _stage_badges[idx]
	var st := StyleBoxFlat.new()
	st.bg_color = bg_col
	st.border_width_left = 1; st.border_width_top = 1; st.border_width_right = 1; st.border_width_bottom = 2
	st.border_color = border_col
	st.set_corner_radius_all(6)
	st.content_margin_left = 6; st.content_margin_right = 6
	st.content_margin_top = 6; st.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", st)
	var lbl := panel.get_node_or_null("BadgeLabel") as Label
	if lbl:
		lbl.text = title_txt
		lbl.add_theme_color_override("font_color", font_col)


func _refresh_progress_ui() -> void:
	var rec: Dictionary = SaveData.load_record()
	var s1_clear: bool = int(rec.get("clears", 0)) > 0
	var s2_clear: bool = int(rec.get("stage2_clears", 0)) > 0
	var s3_clear: bool = int(rec.get("stage3_clears", 0)) > 0

	_set_badge_state(
		0,
		"1-1  ✓" if s1_clear else "1-1  AKTIF",
		Color(0.32, 0.96, 0.72) if s1_clear else Color(0.38, 0.90, 1.0),
		Color(0.08, 0.24, 0.20, 0.92) if s1_clear else Color(0.08, 0.18, 0.28, 0.92),
		Color(0.75, 1.0, 0.88) if s1_clear else Color(0.72, 0.94, 1.0)
	)
	_set_badge_state(
		1,
		"1-2  ✓" if s2_clear else ("1-2  AKTIF" if s1_clear else "1-2  🔒"),
		Color(0.32, 0.96, 0.62) if s2_clear else (Color(0.95, 0.82, 0.32) if s1_clear else Color(0.45, 0.42, 0.52, 0.7)),
		Color(0.08, 0.24, 0.18, 0.92) if s2_clear else (Color(0.18, 0.18, 0.10, 0.92) if s1_clear else Color(0.10, 0.09, 0.14, 0.82)),
		Color(0.75, 1.0, 0.86) if s2_clear else (Color(1.0, 0.90, 0.55) if s1_clear else Color(0.62, 0.60, 0.70))
	)
	_set_badge_state(
		2,
		"1-3  ✓" if s3_clear else ("1-3  AKTIF" if s2_clear else "1-3  🔒"),
		Color(0.76, 0.48, 1.0) if s3_clear else (Color(0.95, 0.82, 0.32) if s2_clear else Color(0.45, 0.42, 0.52, 0.7)),
		Color(0.20, 0.10, 0.30, 0.92) if s3_clear else (Color(0.18, 0.14, 0.26, 0.92) if s2_clear else Color(0.10, 0.09, 0.14, 0.82)),
		Color(0.88, 0.74, 1.0) if s3_clear else (Color(1.0, 0.90, 0.55) if s2_clear else Color(0.62, 0.60, 0.70))
	)

	if _boss_btn:
		if s1_clear:
			_boss_btn.text = "🔥   BOSS REMATCH  (HARD MODE)"
			_boss_btn.modulate = Color(1.0, 1.0, 1.0, 1.0)
		else:
			_boss_btn.text = "🔒   BOSS REMATCH  (Tamatkan 1-1)"
			_boss_btn.modulate = Color(0.82, 0.76, 0.78, 0.85)

	if _record_label:
		var clears: int = int(rec.get("clears", 0))
		var hard_clears: int = int(rec.get("hard_clears", 0))
		var wallet: int = int(rec.get("wallet_coins", 0))
		var achs: Array = rec.get("achievements", []) as Array
		if clears > 0 or hard_clears > 0:
			var best_stars: int = int(rec.get("best_stars", 0))
			var best_rank: String = String(rec.get("best_rank", "-"))
			var best_time: float = float(rec.get("best_time_sec", 0.0))
			_record_label.text = "🏆 Rank %s  •  ★ %d/3  •  %s  •  Koin %d  •  Trofi %d/%d" % [
				best_rank, best_stars, SaveData.format_time(best_time), wallet, achs.size(), SaveData.ACHIEVEMENTS.size()
			]
		else:
			_record_label.text = "Petualang Baru  •  Koin %d  •  Trofi %d/%d  •  Buka 1-2 dari Stage 1-1" % [
				wallet, achs.size(), SaveData.ACHIEVEMENTS.size()
			]


func _spawn(parent: Node, full_path: String, pos: Vector3, rot_deg_y: float = 0.0, scl: Vector3 = Vector3.ONE) -> Node3D:
	if not ResourceLoader.exists(full_path):
		return null
	var scene := load(full_path) as PackedScene
	if scene == null:
		return null
	var inst := scene.instantiate() as Node3D
	if inst == null:
		return null
	inst.position = pos
	inst.rotation_degrees.y = rot_deg_y
	inst.scale = scl
	parent.add_child(inst)
	return inst


func _process(delta: float) -> void:
	_time += delta
	if camera_pivot:
		camera_pivot.rotation.y = sin(_time * 0.38) * 0.16

	if _reset_confirm_timer > 0.0:
		_reset_confirm_timer -= delta
		if _reset_confirm_timer <= 0.0 and _reset_btn:
			_reset_btn.text = "↺  Reset Progres"

	for i in range(_torch_lights.size()):
		var flicker: float = sin(_time * 7.6 + float(i) * 2.1) * 0.20 + sin(_time * 14.0 + float(i) * 3.3) * 0.10
		_torch_lights[i].light_energy = 1.75 + flicker
		if i < _torch_flames.size():
			var s: float = 1.0 + flicker * 0.32
			_torch_flames[i].scale = Vector3(s, 1.0 + flicker * 0.7, s)

	if _arcane_light:
		_arcane_light.light_energy = 2.2 + sin(_time * 2.2) * 0.4

	if showcase_player and showcase_player.visual_root:
		showcase_player.visual_root.position.y = abs(sin(_time * 2.8)) * 0.1
		showcase_player.visual_root.scale = showcase_player.visual_root.scale.lerp(Vector3.ONE, 8.0 * delta)

	_form_timer -= delta
	if _form_timer <= 0.0 and showcase_player:
		_form_timer = 3.2
		_preview_index = (_preview_index + 1) % 3
		var forms: Array[Player.Form] = [Player.Form.JELLY, Player.Form.STONE, Player.Form.WISP]
		showcase_player.try_switch_form(forms[_preview_index])
		_update_preview_label()


func _update_preview_label() -> void:
	if _form_label == null:
		return
	match _preview_index:
		0:
			_form_label.text = "[1] JELLY MAGE  •  Sihir & Angkat-Lempar"
			if _form_bar: _form_bar.color = Color(0.24, 0.92, 0.88)
		1:
			_form_label.text = "[2] STONE SLIME  •  Ground Slam & Saklar Berat"
			if _form_bar: _form_bar.color = Color(0.68, 0.46, 0.98)
		2:
			_form_label.text = "[3] WISP SLIME  •  Dash, Jeruji & Arus Angin"
			if _form_bar: _form_bar.color = Color(0.42, 0.86, 1.0)


func _on_play_pressed() -> void:
	SoundFX.play("ui_click", -3.0)
	SaveData.start_in_boss_rush = false
	var rec: Dictionary = SaveData.load_record()
	if not bool(rec.get("intro_seen", false)):
		get_tree().change_scene_to_file(INTRO_SCENE)
	else:
		get_tree().change_scene_to_file(HUB_SCENE)


func _on_story_pressed() -> void:
	SoundFX.play("ui_click", -3.0)
	SaveData.start_in_boss_rush = false
	get_tree().change_scene_to_file(INTRO_SCENE)


func _on_boss_rush_pressed() -> void:
	if not SaveData.is_stage2_unlocked():
		SoundFX.play("ui_click", -6.0)
		if _notice_label:
			_notice_label.text = "Tamatkan Stage 1-1 terlebih dahulu untuk membuka Boss Rematch (Hard Mode)!"
		return
	SoundFX.play("ui_click", -3.0)
	SaveData.start_in_boss_rush = true
	get_tree().change_scene_to_file(DUNGEON_SCENE)


func _on_reset_pressed() -> void:
	SoundFX.play("ui_click", -4.0)
	if _reset_confirm_timer <= 0.0:
		_reset_confirm_timer = 3.5
		if _reset_btn:
			_reset_btn.text = "⚠ Yakin? Klik Lagi"
		if _notice_label:
			_notice_label.text = "Klik sekali lagi untuk mengosongkan progres (buka ulang dari Stage 1-1)."
		return
	_reset_confirm_timer = 0.0
	SaveData.reset_progress()
	if _reset_btn:
		_reset_btn.text = "↺  Reset Progres"
	if _notice_label:
		_notice_label.text = "Progres direset! Stage 1-2 & 1-3 kembali terkunci."
	_refresh_progress_ui()


func _on_sandbox_pressed() -> void:
	SoundFX.play("ui_click", -3.0)
	SaveData.start_in_boss_rush = false
	get_tree().change_scene_to_file(PLAYGROUND_SCENE)


func _on_quit_pressed() -> void:
	SoundFX.play("ui_click", -3.0)
	get_tree().quit()
