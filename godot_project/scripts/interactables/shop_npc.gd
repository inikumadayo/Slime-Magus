extends Area3D
class_name ShopNPC

## Tahap 2 Ekspansi A: Barnaby si Pandai Topi — Pemilik Toko Upgrade & Skin Topi di Desa Hub Eldergrove!

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const Arch = preload("res://scripts/levels/stylized_architecture.gd")

@export var merchant_name: String = "Barnaby si Pandai Topi"

var _time: float = 0.0
var _visual: Node3D = null
var _badge: Label3D = null


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2

	var trig := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 2.0
	trig.shape = sph
	trig.position.y = 0.8
	add_child(trig)

	# Collider inti solid agar Pip tidak menembus tubuh Barnaby
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var bcol := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.55
	cyl.height = 1.7
	bcol.shape = cyl
	bcol.position.y = 0.85
	body.add_child(bcol)
	add_child(body)

	_build_visual()


func _build_visual() -> void:
	_visual = Node3D.new()
	add_child(_visual)

	# Gaya Cel-Shaded Toon + Outline senada 100% dengan Pip!
	var robe_mat := Arch.make_toon_material(Color(0.74, 0.42, 0.16), Color(1.0, 0.82, 0.52), 0.35, Color.BLACK, 0.0, 0.65, true, 0.022)
	var cape_mat := Arch.make_toon_material(Color(0.46, 0.16, 0.22), Color(0.95, 0.55, 0.52), 0.32, Color.BLACK, 0.0, 0.68, true, 0.020)
	var skin_mat := Arch.make_toon_material(Color(0.95, 0.80, 0.66), Color(1.0, 0.92, 0.82), 0.28, Color.BLACK, 0.0, 0.55, true, 0.018)
	var hat_mat := Arch.make_toon_material(Color(0.14, 0.38, 0.34), Color(0.55, 0.95, 0.82), 0.38, Color.BLACK, 0.0, 0.62, true, 0.022)
	var gold_mat := Arch.make_toon_material(Color(0.98, 0.78, 0.24), Color(1.0, 0.95, 0.68), 0.5, Color(0.85, 0.58, 0.12), 0.25, 0.35, false)
	var hair_mat := Arch.make_toon_material(Color(0.92, 0.90, 0.88), Color.WHITE, 0.2, Color.BLACK, 0.0, 0.75, true, 0.014)

	# Jubah pandai topi gemuk & ramah
	var robe := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.28; rm.bottom_radius = 0.50; rm.height = 0.95; rm.radial_segments = 16
	rm.material = robe_mat
	robe.mesh = rm
	robe.position.y = 0.50
	_visual.add_child(robe)

	# Mantel bahu & sabuk emas
	var cape := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.24; cm.bottom_radius = 0.44; cm.height = 0.34; cm.radial_segments = 16
	cm.material = cape_mat
	cape.mesh = cm
	cape.position.y = 0.92
	_visual.add_child(cape)

	var buckle := MeshInstance3D.new()
	var bkm := BoxMesh.new()
	bkm.size = Vector3(0.22, 0.14, 0.08); bkm.material = gold_mat
	buckle.mesh = bkm
	buckle.position = Vector3(0.0, 0.56, 0.39)
	_visual.add_child(buckle)

	# Tangan bulat bergaya toon
	for hx in [-0.42, 0.42]:
		var hand := MeshInstance3D.new()
		var hsm := SphereMesh.new()
		hsm.radius = 0.11; hsm.height = 0.22; hsm.material = skin_mat
		hand.mesh = hsm
		hand.position = Vector3(hx, 0.68, 0.14)
		_visual.add_child(hand)

	# Kepala + mata hangat + kumis putih melengkung khas Barnaby
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.29; hm.height = 0.56; hm.material = skin_mat
	head.mesh = hm
	head.position.y = 1.24
	_visual.add_child(head)

	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.12, 0.08, 0.10)
	for ex in [-0.10, 0.10]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.04; em.height = 0.09; em.material = eye_mat
		eye.mesh = em
		eye.position = Vector3(ex, 1.27, 0.25)
		_visual.add_child(eye)
		var must := MeshInstance3D.new()
		var mm := SphereMesh.new()
		mm.radius = 0.085; mm.height = 0.11; mm.material = hair_mat
		must.mesh = mm
		must.scale = Vector3(1.4, 0.75, 0.7)
		must.position = Vector3(ex * 1.05, 1.15, 0.26)
		_visual.add_child(must)

	# Topi tinggi ikonik Pandai Topi + pita emas + bulu merah
	var brim := MeshInstance3D.new()
	var brm := CylinderMesh.new()
	brm.top_radius = 0.56; brm.bottom_radius = 0.56; brm.height = 0.07; brm.radial_segments = 18; brm.material = hat_mat
	brim.mesh = brm
	brim.position.y = 1.48
	_visual.add_child(brim)

	var crown := MeshInstance3D.new()
	var crm := CylinderMesh.new()
	crm.top_radius = 0.34; crm.bottom_radius = 0.29; crm.height = 0.58; crm.radial_segments = 18; crm.material = hat_mat
	crown.mesh = crm
	crown.position.y = 1.79
	_visual.add_child(crown)

	var band := MeshInstance3D.new()
	var bdm := CylinderMesh.new()
	bdm.top_radius = 0.315; bdm.bottom_radius = 0.31; bdm.height = 0.10; bdm.radial_segments = 18; bdm.material = gold_mat
	band.mesh = bdm
	band.position.y = 1.56
	_visual.add_child(band)

	var feather := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 0.01; fm.bottom_radius = 0.07; fm.height = 0.38; fm.material = cape_mat
	feather.mesh = fm
	feather.position = Vector3(0.30, 1.82, -0.02)
	feather.rotation_degrees = Vector3(0.0, 0.0, -28.0)
	_visual.add_child(feather)

	# Lentera gantung hangat di sisi kanan
	var lantern_mat := StandardMaterial3D.new()
	lantern_mat.albedo_color = Color(1.0, 0.85, 0.42)
	lantern_mat.emission_enabled = true
	lantern_mat.emission = Color(1.0, 0.72, 0.25)
	lantern_mat.emission_energy_multiplier = 2.4
	var lan := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.18, 0.24, 0.18); lm.material = lantern_mat
	lan.mesh = lm
	lan.position = Vector3(0.54, 0.88, 0.22)
	_visual.add_child(lan)

	Arch.attach_contact_shadow(self, 0.85, 0.03)

	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.4, 1.5, 0.5)
	lamp.light_color = Color(1.0, 0.82, 0.35, 1.0)
	lamp.light_energy = 1.8
	lamp.omni_range = 6.5
	_visual.add_child(lamp)

	_badge = Label3D.new()
	_badge.text = "Barnaby • Toko Topi"
	_badge.position = Vector3(0.0, 2.45, 0.0)
	_badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_badge.font_size = 22
	_badge.outline_size = 6
	_badge.modulate = Color(1.0, 0.90, 0.42, 1.0)
	_badge.outline_modulate = Color(0.06, 0.04, 0.1, 0.92)
	add_child(_badge)


func _process(delta: float) -> void:
	_time += delta
	if _visual:
		_visual.position.y = sin(_time * 2.8) * 0.05
	if _badge:
		_badge.position.y = 2.45 + sin(_time * 4.0) * 0.08
	Arch.update_proximity_label(_badge, self, 5.0, 10.0)


func get_prompt_text(_player: Player) -> String:
	return "[E] Buka Toko Barnaby (Upgrade & Skin Topi)"


func interact(player: Player) -> void:
	SoundFX.play("ui_click", -5.0)
	var cur := get_tree().current_scene
	if cur:
		var hud := cur.get_node_or_null("HUD")
		if hud and hud.has_method("open_shop_overlay"):
			hud.call("open_shop_overlay", player)
