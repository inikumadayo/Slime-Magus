extends Area3D
class_name GuideNPC

## Upgrade #5: NPC Pemandu "Master Glim" (Roh Penyihir Tua) dengan Balon Emosi (! / ♥)
## dan dialog pendek jenaka ala Guardian Tales!

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const Arch = preload("res://scripts/levels/stylized_architecture.gd")

@export var npc_name: String = "Master Glim"

var _has_talked: bool = false
var _time: float = 0.0
var _visual_root: Node3D = null
var _emote_label: Label3D = null


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2
	_build_spirit_visual()
	# Collider inti solid agar karakter tidak menembus tubuh Master Glim
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.45
	cyl.height = 1.6
	col.shape = cyl
	col.position.y = 0.8
	body.add_child(col)
	add_child(body)


func _build_spirit_visual() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "SpiritVisual"
	add_child(_visual_root)

	# Roh penyihir tua bergaya Cel-Shaded Toon + Outline senada dengan Pip!
	var body_mat := Arch.make_toon_material(Color(0.56, 0.74, 1.0), Color(0.84, 0.96, 1.0), 0.7, Color(0.32, 0.56, 0.95), 0.42, 0.48, true, 0.020)
	var hat_mat := Arch.make_toon_material(Color(0.18, 0.24, 0.54), Color(0.62, 0.78, 1.0), 0.45, Color(0.1, 0.14, 0.35), 0.15, 0.62, true, 0.022)
	var gold_mat := Arch.make_toon_material(Color(1.0, 0.84, 0.28), Color(1.0, 0.96, 0.75), 0.6, Color(0.95, 0.72, 0.18), 0.35, 0.3, false)
	var beard_mat := Arch.make_toon_material(Color(0.90, 0.94, 1.0), Color.WHITE, 0.35, Color(0.45, 0.65, 0.95), 0.18, 0.68, true, 0.015)

	var robe := CylinderMesh.new()
	robe.top_radius = 0.22; robe.bottom_radius = 0.46; robe.height = 1.02; robe.radial_segments = 16
	robe.material = body_mat
	var robe_inst := MeshInstance3D.new()
	robe_inst.mesh = robe
	robe_inst.position.y = 0.64
	_visual_root.add_child(robe_inst)

	# Kerah jubah & kepala sage
	var mantle := MeshInstance3D.new()
	var mm := CylinderMesh.new()
	mm.top_radius = 0.26; mm.bottom_radius = 0.42; mm.height = 0.22; mm.radial_segments = 16; mm.material = hat_mat
	mantle.mesh = mm
	mantle.position.y = 1.06
	_visual_root.add_child(mantle)

	var head := SphereMesh.new()
	head.radius = 0.27; head.height = 0.54; head.material = body_mat
	var head_inst := MeshInstance3D.new()
	head_inst.mesh = head
	head_inst.position.y = 1.32
	_visual_root.add_child(head_inst)

	# Janggut panjang melengkung khas penyihir tua
	var beard := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.18; bm.bottom_radius = 0.03; bm.height = 0.46; bm.radial_segments = 10; bm.material = beard_mat
	beard.mesh = bm
	beard.position = Vector3(0.0, 1.02, 0.22)
	beard.rotation_degrees.x = -12.0
	_visual_root.add_child(beard)

	# Mata bersinar hangat
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(1.0, 0.92, 0.42, 1.0)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(1.0, 0.85, 0.28, 1.0)
	eye_mat.emission_energy_multiplier = 2.6
	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.048; eye_mesh.height = 0.096; eye_mesh.material = eye_mat
	for ex in [-0.10, 0.10]:
		var e := MeshInstance3D.new()
		e.mesh = eye_mesh
		e.position = Vector3(ex, 1.35, 0.24)
		_visual_root.add_child(e)

	# Topi penyihir tua berujung lengkung + pita emas
	var brim := CylinderMesh.new()
	brim.top_radius = 0.54; brim.bottom_radius = 0.58; brim.height = 0.06; brim.radial_segments = 18; brim.material = hat_mat
	var brim_inst := MeshInstance3D.new()
	brim_inst.mesh = brim
	brim_inst.position.y = 1.56
	_visual_root.add_child(brim_inst)

	var band := MeshInstance3D.new()
	var bdm := CylinderMesh.new()
	bdm.top_radius = 0.30; bdm.bottom_radius = 0.31; bdm.height = 0.08; bdm.radial_segments = 16; bdm.material = gold_mat
	band.mesh = bdm
	band.position.y = 1.63
	_visual_root.add_child(band)

	var cone1 := MeshInstance3D.new()
	var c1m := CylinderMesh.new()
	c1m.top_radius = 0.16; c1m.bottom_radius = 0.30; c1m.height = 0.36; c1m.radial_segments = 14; c1m.material = hat_mat
	cone1.mesh = c1m
	cone1.position = Vector3(0.0, 1.80, -0.02)
	cone1.rotation_degrees.x = -12.0
	_visual_root.add_child(cone1)

	var cone2 := MeshInstance3D.new()
	var c2m := CylinderMesh.new()
	c2m.top_radius = 0.02; c2m.bottom_radius = 0.16; c2m.height = 0.38; c2m.radial_segments = 12; c2m.material = hat_mat
	cone2.mesh = c2m
	cone2.position = Vector3(0.0, 2.04, -0.14)
	cone2.rotation_degrees.x = -34.0
	_visual_root.add_child(cone2)

	# Buku sihir kecil melayang di samping Master Glim
	var book := MeshInstance3D.new()
	var bkm := BoxMesh.new()
	bkm.size = Vector3(0.28, 0.34, 0.08); bkm.material = hat_mat
	book.mesh = bkm
	book.position = Vector3(-0.56, 1.05, 0.22)
	book.rotation_degrees = Vector3(14.0, 32.0, -10.0)
	_visual_root.add_child(book)

	Arch.attach_contact_shadow(self, 0.72, 0.03)

	# Aura cahaya lembut di sekitar NPC
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 1.3, 0.3)
	light.light_color = Color(0.55, 0.82, 1.0, 1.0)
	light.light_energy = 1.6
	light.omni_range = 6.5
	_visual_root.add_child(light)

	# Balon Emosi ala Guardian Tales ("!" emas sebelum bicara -> "♥" pink sesudah bicara)
	_emote_label = Label3D.new()
	_emote_label.text = "!"
	_emote_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_emote_label.font_size = 54
	_emote_label.outline_size = 11
	_emote_label.modulate = Color(1.0, 0.86, 0.24, 1.0)
	_emote_label.outline_modulate = Color(0.1, 0.06, 0.16, 1.0)
	_emote_label.position = Vector3(0.0, 2.65, 0.0)
	add_child(_emote_label)


func _process(delta: float) -> void:
	_time += delta
	if _visual_root:
		_visual_root.position.y = sin(_time * 2.4) * 0.12
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty() and players[0] is Node3D:
			var to_p: Vector3 = (players[0] as Node3D).global_position - global_position
			if Vector2(to_p.x, to_p.z).length() < 9.0:
				var yaw: float = atan2(to_p.x, to_p.z)
				_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, yaw, 5.0 * delta)

	if _emote_label:
		_emote_label.position.y = 2.55 + abs(sin(_time * 4.2)) * 0.18


func interact(player: Player) -> void:
	var hud := get_tree().current_scene.get_node_or_null("HUD")
	if hud == null or not hud.has_method("start_dialogue"):
		return

	SoundFX.play("ui_click", -4.0)
	var cur := get_tree().current_scene
	var is_hub: bool = (cur != null and cur.name == "VillageHub")
	if is_hub:
		if not _has_talked:
			_has_talked = true
			if _emote_label:
				_emote_label.text = "♥"
				_emote_label.modulate = Color(1.0, 0.52, 0.68, 1.0)
		var hub_lines: Array[Dictionary] = [
			{"speaker": "Master Glim", "color": Color(0.62, 0.86, 1.0), "text": "Selamat datang di Desa Hub Eldergrove, Pip! Di sebelah kiri ada Barnaby si Pandai Topi — gunakan Koin Emasmu untuk Upgrade & ganti Skin Topi!"},
			{"speaker": "Master Glim", "color": Color(0.62, 0.86, 1.0), "text": "Di sebelah kanan ada Papan Misi, atau tekan [Tab] kapan saja untuk membuka Buku Sihir (Kostum, Bestiary, & Trofi)."},
			{"speaker": "Pip", "color": Color(0.35, 0.96, 0.92), "text": "Bloop! ♪ Kalau sudah siap, ayo masuk lewat Portal STAGE 1-1 di teras utara!"},
		]
		hud.call("start_dialogue", hub_lines, player)
		return

	if not _has_talked:
		_has_talked = true
		if _emote_label:
			_emote_label.text = "♥"
			_emote_label.modulate = Color(1.0, 0.52, 0.68, 1.0)
		var intro_lines: Array[Dictionary] = [
			{"speaker": "Master Glim", "color": Color(0.62, 0.86, 1.0), "text": "Whoa! Tunggu... apakah kau seekor SLIME yang tak sengaja memakai Topi Pengubah Wujud kuno milikku?!"},
			{"speaker": "Pip", "color": Color(0.35, 0.96, 0.92), "text": "Bloop! ♪ (Topinya pas sekali di kepalaku... dan rasanya penuh sihir!)"},
			{"speaker": "Master Glim", "color": Color(0.62, 0.86, 1.0), "text": "Haha, cocok juga! Tekan [1] Jelly untuk angkat/lempar benda, [2] Stone untuk Ground Slam berat, dan [3] Wisp untuk lewat jeruji & Dash!"},
			{"speaker": "Master Glim", "color": Color(0.62, 0.86, 1.0), "text": "Skeleton Archmage mencuri Kristal Sihir ke puncak reruntuhan utara. Rebut kembali — dan temukan 3 Star Piece rahasia di jalan!"},
		]
		hud.call("start_dialogue", intro_lines, player)
	else:
		var repeat_lines: Array[Dictionary] = [
			{"speaker": "Master Glim", "color": Color(0.62, 0.86, 1.0), "text": "Ingat ya Pip: [1] Jelly (Sihir & Angkat), [2] Stone (Slam & Saklar Berat), [3] Wisp (Jeruji, Angin & Dash)!"},
			{"speaker": "Pip", "color": Color(0.35, 0.96, 0.92), "text": "Bloop! Ayo berangkat ke gerbang reruntuhan di utara!"},
		]
		hud.call("start_dialogue", repeat_lines, player)


func get_prompt_text(_player: Player) -> String:
	return "[E] Bicara dengan Master Glim"
