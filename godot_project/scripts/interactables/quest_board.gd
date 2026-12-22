extends Area3D
class_name QuestBoard

## Tahap 2 Ekspansi A & E: Papan Misi & Trofi di Desa Hub Eldergrove!
## Membuka langsung tab Trofi/Achievement pada Buku Sihir [Tab].

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const Arch = preload("res://scripts/levels/stylized_architecture.gd")

var _time: float = 0.0
var _badge: Label3D = null


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2

	var trig := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.9
	trig.shape = sph
	trig.position.y = 0.8
	add_child(trig)

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var bcol := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 2.0, 0.45)
	bcol.shape = box
	bcol.position.y = 1.0
	body.add_child(bcol)
	add_child(body)

	_build_board_visual()


func _build_board_visual() -> void:
	var mats := Arch.get_biome_materials("hub")
	var wood_mat: Material = mats["wood"]
	var trim_mat: Material = mats["trim"]
	var roof_mat: Material = mats["roof"]

	# Pondasi batu & tiang kayu bertekstur T_WoodTrim
	for px in [-0.78, 0.78]:
		var foot := MeshInstance3D.new()
		foot.mesh = Arch.create_world_uv_box(Vector3(0.32, 0.28, 0.32), 1.4)
		foot.material_override = trim_mat
		foot.position = Vector3(px, 0.14, 0.0)
		add_child(foot)

		var post := MeshInstance3D.new()
		post.mesh = Arch.create_world_uv_box(Vector3(0.16, 2.15, 0.16), 1.6)
		post.material_override = wood_mat
		post.position = Vector3(px, 1.15, 0.0)
		add_child(post)

	# Papan pengumuman kayu + bingkai trim
	var board := MeshInstance3D.new()
	board.mesh = Arch.create_world_uv_box(Vector3(1.78, 1.18, 0.12), 1.8)
	board.material_override = wood_mat
	board.position = Vector3(0.0, 1.45, 0.0)
	add_child(board)

	# Atap genteng kecil miring melindungi papan pengumuman
	for side in [-1.0, 1.0]:
		var r := MeshInstance3D.new()
		r.mesh = Arch.create_world_uv_box(Vector3(2.18, 0.12, 0.56), 1.2)
		r.material_override = roof_mat
		r.position = Vector3(0.0, 2.28, side * 0.22)
		r.rotation_degrees.x = side * 26.0
		add_child(r)

	# Kertas pengumuman miring + segel lilin merah
	var paper_mat := StandardMaterial3D.new()
	paper_mat.albedo_color = Color(0.92, 0.85, 0.66, 1.0)
	paper_mat.roughness = 0.9
	var wax_mat := StandardMaterial3D.new()
	wax_mat.albedo_color = Color(0.76, 0.16, 0.18, 1.0)
	wax_mat.roughness = 0.55

	var notes: Array = [[-0.46, 1.48, 4.0], [0.04, 1.56, -3.5], [0.49, 1.44, 6.0]]
	for n in notes:
		var note := MeshInstance3D.new()
		var nm := BoxMesh.new()
		nm.size = Vector3(0.36, 0.46, 0.03); nm.material = paper_mat
		note.mesh = nm
		note.position = Vector3(float(n[0]), float(n[1]), 0.075)
		note.rotation_degrees.z = float(n[2])
		add_child(note)
		var seal := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.045; sm.bottom_radius = 0.045; sm.height = 0.025; sm.material = wax_mat
		seal.mesh = sm
		seal.rotation_degrees.x = 90.0
		seal.position = Vector3(float(n[0]), float(n[1]) + 0.16, 0.095)
		add_child(seal)

	# Lentera hangat tergantung di sisi papan
	var lan_mat := StandardMaterial3D.new()
	lan_mat.albedo_color = Color(1.0, 0.84, 0.42)
	lan_mat.emission_enabled = true
	lan_mat.emission = Color(1.0, 0.72, 0.28)
	lan_mat.emission_energy_multiplier = 2.2
	var lan := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.18, 0.24, 0.18); lm.material = lan_mat
	lan.mesh = lm
	lan.position = Vector3(0.95, 1.98, 0.14)
	add_child(lan)

	Arch.attach_contact_shadow(self, 1.35, 0.03)

	_badge = Label3D.new()
	_badge.text = "Papan Misi & Trofi"
	_badge.position = Vector3(0.0, 2.75, 0.0)
	_badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_badge.font_size = 21
	_badge.outline_size = 5
	_badge.modulate = Color(0.68, 0.94, 1.0, 1.0)
	_badge.outline_modulate = Color(0.05, 0.04, 0.1, 0.92)
	add_child(_badge)


func _process(delta: float) -> void:
	_time += delta
	if _badge:
		_badge.position.y = 2.75 + sin(_time * 3.6) * 0.07
	Arch.update_proximity_label(_badge, self, 5.0, 10.0)


func get_prompt_text(_player: Player) -> String:
	return "[E] Baca Papan Misi & Trofi"


func interact(_player: Player) -> void:
	SoundFX.play("ui_click", -5.0)
	var cur := get_tree().current_scene
	if cur:
		var hud := cur.get_node_or_null("HUD")
		if hud and hud.has_method("open_spellbook_at_tab"):
			hud.call("open_spellbook_at_tab", 2)
