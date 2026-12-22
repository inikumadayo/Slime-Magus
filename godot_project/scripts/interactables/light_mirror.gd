extends Area3D
class_name LightMirror

## Tahap 3 Ekspansi C: Pilar Cermin Pantul Sinar Kristal!
## Tekan [E] untuk memutar cermin 90 derajat (Utara / Timur / Selatan / Barat)
## agar berkas sinar kristal memantul ke cermin berikutnya & reseptor pembuka gerbang!

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const Arch = preload("res://scripts/levels/stylized_architecture.gd")

signal rotated

# 0 = Utara (-Z), 1 = Timur (+X), 2 = Selatan (+Z), 3 = Barat (-X)
@export var dir_index: int = 0
@export var mirror_name: String = "Cermin Kristal"

var is_lit: bool = false
var _pivot: Node3D = null
var _glass_mat: StandardMaterial3D = null
var _label: Label3D = null

const DIR_VECTORS: Array[Vector3] = [
	Vector3(0.0, 0.0, -1.0),
	Vector3(1.0, 0.0, 0.0),
	Vector3(0.0, 0.0, 1.0),
	Vector3(-1.0, 0.0, 0.0),
]
const DIR_NAMES: Array[String] = ["UTARA ↑", "TIMUR →", "SELATAN ↓", "BARAT ←"]


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2

	var trig := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 2.1
	trig.shape = sph
	trig.position.y = 1.0
	add_child(trig)

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var bcol := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.56, 2.4, 1.56)
	bcol.shape = box
	bcol.position.y = 1.2
	body.add_child(bcol)
	add_child(body)

	_build_visual()
	_apply_rotation_immediate()


func _build_visual() -> void:
	var mats := Arch.get_biome_materials("mist")
	var trim_mat: Material = mats["trim"]
	var iron_mat: Material = mats["dark_iron"]

	# Dudukan batu oktagonal berukir
	var plinth := MeshInstance3D.new()
	plinth.mesh = Arch.create_world_uv_box(Vector3(1.42, 0.28, 1.42), 1.6)
	plinth.material_override = trim_mat
	plinth.position.y = 0.14
	add_child(plinth)

	var ped := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.50; pm.bottom_radius = 0.68; pm.height = 0.92; pm.radial_segments = 8; pm.material = trim_mat
	ped.mesh = pm
	ped.position.y = 0.68
	add_child(ped)

	_pivot = Node3D.new()
	_pivot.position.y = 1.62
	add_child(_pivot)

	# Bingkai besi gelap kokoh mengelilingi cermin kristal
	var frame := MeshInstance3D.new()
	frame.mesh = Arch.create_world_uv_box(Vector3(1.12, 1.24, 0.22), 1.4)
	frame.material_override = iron_mat
	_pivot.add_child(frame)

	for sx in [-0.52, 0.52]:
		var rail := MeshInstance3D.new()
		rail.mesh = Arch.create_world_uv_box(Vector3(0.14, 1.38, 0.30), 1.4)
		rail.material_override = trim_mat
		rail.position.x = sx
		_pivot.add_child(rail)

	_glass_mat = StandardMaterial3D.new()
	_glass_mat.albedo_color = Color(0.45, 0.92, 1.0, 1.0)
	_glass_mat.metallic = 0.55
	_glass_mat.roughness = 0.16
	_glass_mat.emission_enabled = true
	_glass_mat.emission = Color(0.25, 0.85, 1.0, 1.0)
	_glass_mat.emission_energy_multiplier = 0.7

	var glass := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.84, 0.98, 0.26); gm.material = _glass_mat
	glass.mesh = gm
	_pivot.add_child(glass)

	# Penunjuk arah pantul emas (menghadap lokal -Z)
	var arrow_mat := StandardMaterial3D.new()
	arrow_mat.albedo_color = Color(1.0, 0.84, 0.26, 1.0)
	arrow_mat.emission_enabled = true
	arrow_mat.emission = Color(1.0, 0.76, 0.18, 1.0)
	arrow_mat.emission_energy_multiplier = 1.6

	var arrow := MeshInstance3D.new()
	var am := CylinderMesh.new()
	am.top_radius = 0.02; am.bottom_radius = 0.20; am.height = 0.46; am.radial_segments = 4; am.material = arrow_mat
	arrow.mesh = am
	arrow.rotation_degrees.x = -90.0
	arrow.position = Vector3(0.0, 0.74, -0.26)
	_pivot.add_child(arrow)

	Arch.attach_contact_shadow(self, 1.05, 0.03)

	_label = Label3D.new()
	_label.position = Vector3(0.0, 2.75, 0.0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 20
	_label.outline_size = 5
	_label.modulate = Color(0.62, 0.95, 1.0, 1.0)
	_label.outline_modulate = Color(0.05, 0.04, 0.1, 0.92)
	add_child(_label)
	_update_label()


func _process(_delta: float) -> void:
	Arch.update_proximity_label(_label, self, 5.2, 10.5)


func get_out_direction() -> Vector3:
	return DIR_VECTORS[dir_index % 4]


func set_lit(lit: bool) -> void:
	is_lit = lit
	if _glass_mat:
		_glass_mat.emission_energy_multiplier = 2.8 if lit else 0.65
	_update_label()


func _apply_rotation_immediate() -> void:
	if _pivot:
		_pivot.rotation_degrees.y = -float(dir_index % 4) * 90.0


func _update_label() -> void:
	if _label:
		var state := "TERPANTUL ★" if is_lit else "Putar [E]"
		_label.text = "%s (%s)\n%s" % [mirror_name, DIR_NAMES[dir_index % 4], state]
		_label.modulate = Color(1.0, 0.92, 0.35, 1.0) if is_lit else Color(0.65, 0.94, 1.0, 1.0)


func get_prompt_text(_player: Player) -> String:
	return "[E] Putar %s 90° (%s)" % [mirror_name, DIR_NAMES[dir_index % 4]]


func interact(_player: Player) -> void:
	dir_index = (dir_index + 1) % 4
	SoundFX.play("pickup", -5.0)
	if _pivot:
		var tw := create_tween()
		tw.tween_property(_pivot, "rotation_degrees:y", -float(dir_index) * 90.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_update_label()
	rotated.emit()
