extends Area3D
class_name WorldPortal

## Tahap 2 Ekspansi A: Portal Dunia Berpijar di Desa Hub Eldergrove menuju Stage 1-1, 1-2, & 1-3!

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const Arch = preload("res://scripts/levels/stylized_architecture.gd")
const SaveData = preload("res://scripts/systems/save_manager.gd")

@export var stage_code: String = "STAGE 1-1"
@export var stage_title: String = "Menara Reruntuhan Malam"
@export var target_scene: String = "res://scenes/levels/dungeon_01.tscn"
@export var portal_color: Color = Color(0.28, 0.92, 1.0, 1.0)
@export var is_unlocked: bool = true
@export var is_hard_boss_portal: bool = false
@export var locked_message: String = "Portal ini segera dibuka pada Ekspansi Tahap berikutnya!"

var _time: float = 0.0
var _outer_ring: MeshInstance3D = null
var _inner_disc: MeshInstance3D = null
var _label: Label3D = null


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2

	var trig := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 3.25
	trig.shape = sph
	trig.position.y = 1.4
	add_child(trig)

	# Collider solid pada dasar batu oktagonal, tiang kiri/kanan, & dinding belakang portal
	var solid_body := StaticBody3D.new()
	solid_body.collision_layer = 1
	solid_body.collision_mask = 0
	var dais_col := CollisionShape3D.new()
	var dais_cyl := CylinderShape3D.new()
	dais_cyl.radius = 2.12
	dais_cyl.height = 0.44
	dais_col.shape = dais_cyl
	dais_col.position.y = 0.22
	solid_body.add_child(dais_col)
	for spec in [
		[Vector3(-1.48, 1.7, 0.0), Vector3(0.82, 3.4, 0.88)],
		[Vector3(1.48, 1.7, 0.0), Vector3(0.82, 3.4, 0.88)],
		[Vector3(0.0, 1.7, -0.35), Vector3(2.6, 3.4, 0.32)],
	]:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = spec[1] as Vector3
		cs.shape = bx
		cs.position = spec[0] as Vector3
		solid_body.add_child(cs)
	add_child(solid_body)

	_build_portal_visual()


func _build_portal_visual() -> void:
	var mats := Arch.get_biome_materials("hub")
	var trim_mat: Material = mats["trim"]
	var iron_mat: Material = mats["dark_iron"]

	# Dasar batu oktagonal bertingkat (bukan silinder abu polos!)
	var step := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 1.95
	sm.bottom_radius = 2.15
	sm.height = 0.22
	sm.radial_segments = 8
	sm.material = trim_mat
	step.mesh = sm
	step.position.y = 0.11
	add_child(step)

	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 1.56
	bm.bottom_radius = 1.72
	bm.height = 0.20
	bm.radial_segments = 8
	bm.material = mats["wall"]
	base.mesh = bm
	base.position.y = 0.30
	add_child(base)

	# Dua pilar batu gotik di kiri-kanan portal
	for side in [-1.0, 1.0]:
		var px: float = side * 1.48
		var pier := MeshInstance3D.new()
		pier.mesh = Arch.create_world_uv_box(Vector3(0.46, 2.75, 0.56), 1.6)
		pier.material_override = trim_mat
		pier.position = Vector3(px, 1.68, 0.0)
		add_child(pier)
		var p_cap := MeshInstance3D.new()
		p_cap.mesh = Arch.create_world_uv_box(Vector3(0.62, 0.26, 0.68), 1.4)
		p_cap.material_override = trim_mat
		p_cap.position = Vector3(px, 3.06, 0.0)
		add_child(p_cap)

	# Lengkung batu berukir 5 segmen + batu kunci atas
	var arch_segs := 5
	for i in range(arch_segs):
		var t := float(i) / float(arch_segs - 1)
		var ang := lerpf(PI * 0.16, PI * 0.84, t)
		var seg := MeshInstance3D.new()
		seg.mesh = Arch.create_world_uv_box(Vector3(0.84, 0.38 if i != 2 else 0.56, 0.58 if i != 2 else 0.72), 1.5)
		seg.material_override = trim_mat
		seg.position = Vector3(cos(ang) * 1.42, 2.02 + sin(ang) * 1.42, 0.0)
		seg.rotation.z = ang - PI * 0.5
		add_child(seg)

	# Cincin rune besi gelap berputar pelan di dalam lengkung
	var ring_mat: Material = iron_mat
	var ring := TorusMesh.new()
	ring.inner_radius = 1.12
	ring.outer_radius = 1.24
	ring.rings = 16
	ring.material = ring_mat
	_outer_ring = MeshInstance3D.new()
	_outer_ring.mesh = ring
	_outer_ring.position.y = 1.78
	_outer_ring.rotation_degrees.x = 90.0
	add_child(_outer_ring)

	# Pusaran energi sihir ber-shader arcane_rune_glow!
	var sec_col := portal_color.darkened(0.45).lerp(Color(0.32, 0.18, 0.85), 0.45)
	var disc_mat := Arch.make_arcane_material(
		portal_color if is_unlocked else Color(0.42, 0.45, 0.55),
		sec_col if is_unlocked else Color(0.18, 0.2, 0.28),
		1.45 if is_unlocked else 0.3,
		0.88 if is_unlocked else 0.28,
		1.4,
		true
	)
	var disc := QuadMesh.new()
	disc.size = Vector2(2.38, 2.38)
	disc.material = disc_mat
	_inner_disc = MeshInstance3D.new()
	_inner_disc.mesh = disc
	_inner_disc.position.y = 1.78
	add_child(_inner_disc)

	# 2 serpihan kristal kecil mengorbit samping portal (atau segel besi silang X jika terkunci!)
	if is_unlocked:
		Arch.build_crystal_cluster(self, Vector3(-1.48, 3.16, 0.0), 0.26, portal_color, sec_col, 11)
		Arch.build_crystal_cluster(self, Vector3(1.48, 3.16, 0.0), 0.26, portal_color, sec_col, 22)
	else:
		for ang_z in [42.0, -42.0]:
			var bar := MeshInstance3D.new()
			var bbm := BoxMesh.new()
			bbm.size = Vector3(2.85, 0.16, 0.16)
			bbm.material = iron_mat
			bar.mesh = bbm
			bar.position = Vector3(0.0, 1.78, 0.14)
			bar.rotation_degrees.z = ang_z
			add_child(bar)
		var seal_mat := StandardMaterial3D.new()
		seal_mat.albedo_color = Color(0.96, 0.34, 0.28, 1.0)
		seal_mat.emission_enabled = true
		seal_mat.emission = Color(0.95, 0.42, 0.18, 1.0)
		seal_mat.emission_energy_multiplier = 2.0
		var seal := MeshInstance3D.new()
		var slm := BoxMesh.new()
		slm.size = Vector3(0.56, 0.56, 0.24)
		slm.material = seal_mat
		seal.mesh = slm
		seal.position = Vector3(0.0, 1.78, 0.22)
		seal.rotation_degrees.z = 45.0
		add_child(seal)

	Arch.attach_contact_shadow(self, 2.4, 0.03)

	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 1.8, 0.85)
	light.light_color = portal_color if is_unlocked else Color(0.95, 0.38, 0.28, 1.0)
	light.light_energy = 2.2 if is_unlocked else 0.85
	light.omni_range = 8.5
	add_child(light)

	_label = Label3D.new()
	if is_unlocked:
		_label.text = "%s\n%s" % [stage_code, stage_title]
	else:
		_label.text = "🔒 %s [TERKUNCI]\n%s\nTamatkan Stage Sebelumnya" % [stage_code, stage_title]
	_label.position = Vector3(0.0, 3.95, 0.0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 22
	_label.outline_size = 6
	_label.modulate = portal_color.lerp(Color.WHITE, 0.4) if is_unlocked else Color(1.0, 0.72, 0.58, 0.95)
	_label.outline_modulate = Color(0.05, 0.04, 0.1, 0.92)
	add_child(_label)


func _process(delta: float) -> void:
	_time += delta
	if _outer_ring:
		_outer_ring.rotation.y += delta * (1.2 if is_unlocked else 0.25)
	if _inner_disc:
		var pulse: float = 1.0 + sin(_time * 3.5) * 0.04
		_inner_disc.scale = Vector3(pulse, pulse, 1.0)
	Arch.update_proximity_label(_label, self, 5.8, 11.2)


func get_prompt_text(_player: Player) -> String:
	if is_unlocked:
		return "[E] Masuk %s — %s" % [stage_code, stage_title]
	return "[E] 🔒 %s Terkunci (Periksa Syarat)" % stage_code


func interact(player: Player) -> void:
	if not is_unlocked or target_scene.is_empty():
		SoundFX.play("ui_click", -5.0)
		var cur := get_tree().current_scene
		if cur:
			var hud := cur.get_node_or_null("HUD")
			if hud and hud.has_method("start_dialogue"):
				var lines: Array[Dictionary] = [
					{"speaker": stage_code, "color": portal_color.lerp(Color.WHITE, 0.25), "text": "%s — %s" % [stage_title, locked_message]},
				]
				hud.call("start_dialogue", lines, player)
		return

	SoundFX.play("transform", -4.0)
	SaveData.start_in_boss_rush = is_hard_boss_portal
	get_tree().change_scene_to_file(target_scene)
