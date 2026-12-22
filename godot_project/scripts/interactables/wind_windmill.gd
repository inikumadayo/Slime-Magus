extends Area3D
class_name WindWindmill

## Tahap 3 Ekspansi C: Kincir Angin Wisp!
## Berputar kencang saat Pip dalam wujud Wisp [3] mendekat/Dash atau menekan [E],
## mengangkat jembatan gantung di atas Sungai Ngarai!

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const Arch = preload("res://scripts/levels/stylized_architecture.gd")
const JuiceFX = preload("res://scripts/effects/juice_fx.gd")

signal activated

var is_activated: bool = false
var _spin_speed: float = 0.65
var _rotor: Node3D = null
var _blade_mat: StandardMaterial3D = null
var _light: OmniLight3D = null
var _label: Label3D = null


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2

	var trig := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 2.6
	trig.shape = sph
	trig.position.y = 1.2
	add_child(trig)

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var bcol := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.05
	cyl.height = 3.6
	bcol.shape = cyl
	bcol.position.y = 1.8
	body.add_child(bcol)
	add_child(body)

	_build_visual()
	body_entered.connect(_on_body_entered)


func _build_visual() -> void:
	var mats := Arch.get_biome_materials("mist")
	var wall_mat: Material = mats["wall"]
	var trim_mat: Material = mats["trim"]
	var wood_mat: Material = mats["wood"]
	var roof_mat: Material = mats["roof"]
	var iron_mat: Material = mats["dark_iron"]

	# Pondasi oktagonal + menara batu bertekstur T_UnevenBrick + cornice + atap kerucut genteng!
	var base := MeshInstance3D.new()
	var bm0 := CylinderMesh.new()
	bm0.top_radius = 0.88; bm0.bottom_radius = 0.98; bm0.height = 0.36; bm0.radial_segments = 8; bm0.material = trim_mat
	base.mesh = bm0
	base.position.y = 0.18
	add_child(base)

	var tower := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.50; tm.bottom_radius = 0.76; tm.height = 3.1; tm.radial_segments = 8; tm.material = wall_mat
	tower.mesh = tm
	tower.position.y = 1.72
	add_child(tower)

	var cornice := MeshInstance3D.new()
	var cm0 := CylinderMesh.new()
	cm0.top_radius = 0.66; cm0.bottom_radius = 0.58; cm0.height = 0.24; cm0.radial_segments = 8; cm0.material = trim_mat
	cornice.mesh = cm0
	cornice.position.y = 3.30
	add_child(cornice)

	var roof := MeshInstance3D.new()
	var rm0 := CylinderMesh.new()
	rm0.top_radius = 0.04; rm0.bottom_radius = 0.78; rm0.height = 0.95; rm0.radial_segments = 8; rm0.material = roof_mat
	roof.mesh = rm0
	roof.position.y = 3.88
	add_child(roof)

	_rotor = Node3D.new()
	_rotor.position = Vector3(0.0, 2.75, 0.60)
	add_child(_rotor)

	var hub := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.22; hm.bottom_radius = 0.24; hm.height = 0.26; hm.radial_segments = 8; hm.material = iron_mat
	hub.mesh = hm
	hub.rotation_degrees.x = 90.0
	_rotor.add_child(hub)

	_blade_mat = StandardMaterial3D.new()
	_blade_mat.albedo_color = Color(0.76, 0.84, 0.88, 1.0)
	_blade_mat.roughness = 0.82
	_blade_mat.emission_enabled = true
	_blade_mat.emission = Color(0.24, 0.82, 1.0, 1.0)
	_blade_mat.emission_energy_multiplier = 0.35

	for i in range(4):
		var arm := Node3D.new()
		arm.rotation.z = float(i) * (PI * 0.5)
		_rotor.add_child(arm)
		# Balok kayu utama
		var spar := MeshInstance3D.new()
		spar.mesh = Arch.create_world_uv_box(Vector3(0.11, 1.75, 0.08), 1.4)
		spar.material_override = wood_mat
		spar.position = Vector3(0.0, 0.90, 0.0)
		arm.add_child(spar)
		# Layar kain rune di sisi balok
		var sail := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.42, 1.28, 0.04); sm.material = _blade_mat
		sail.mesh = sm
		sail.position = Vector3(0.24, 1.06, 0.02)
		arm.add_child(sail)

	Arch.attach_contact_shadow(self, 1.35, 0.03)

	_light = OmniLight3D.new()
	_light.position = Vector3(0.0, 2.75, 1.0)
	_light.light_color = Color(0.32, 0.92, 1.0, 1.0)
	_light.light_energy = 0.9
	_light.omni_range = 7.5
	add_child(_light)

	_label = Label3D.new()
	_label.text = "Kincir Angin • Wisp [3]"
	_label.position = Vector3(0.0, 4.75, 0.0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 22
	_label.outline_size = 5
	_label.modulate = Color(0.65, 0.95, 1.0, 1.0)
	_label.outline_modulate = Color(0.05, 0.04, 0.1, 0.92)
	add_child(_label)


func _process(delta: float) -> void:
	if _rotor:
		_rotor.rotation.z -= delta * _spin_speed
	Arch.update_proximity_label(_label, self, 6.0, 12.0)
	if is_activated:
		_spin_speed = lerpf(_spin_speed, 7.2, delta * 3.0)
	else:
		# Otomatis aktif begitu Pip berubah jadi Wisp [3] di dekat Kincir Angin (tidak perlu keluar-masuk!)
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty() and players[0] is Player:
			var p := players[0] as Player
			if p.current_form == Player.Form.WISP:
				var flat_d: float = Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
				if flat_d <= 3.3 and abs(p.global_position.y - global_position.y) <= 2.4:
					_activate(p)


func _on_body_entered(body: Node3D) -> void:
	if is_activated:
		return
	if body is Player:
		var p := body as Player
		if p.current_form == Player.Form.WISP:
			_activate(p)


func get_prompt_text(player: Player) -> String:
	if is_activated:
		return ""
	if player.current_form == Player.Form.WISP:
		return "[E] Tiup Kincir Angin (Wisp)"
	return "Ubah ke Wisp [3] untuk memutar Kincir Angin!"


func interact(player: Player) -> void:
	if is_activated:
		return
	if player.current_form == Player.Form.WISP:
		_activate(player)
	else:
		SoundFX.play("ui_click", -5.0)
		player.feedback_message.emit("Kincir terlalu berat untuk tangan biasa! Ubah ke Wisp [3] agar anginmu memutarnya!")


func _activate(player: Player) -> void:
	is_activated = true
	SoundFX.play("door", -4.0)
	JuiceFX.spawn_callout(self, global_position + Vector3(0.0, 3.6, 0.0), "KINCIR AKTIF! JEMBATAN NAIK!", Color(0.38, 0.98, 1.0, 1.0), 40)
	if _blade_mat:
		_blade_mat.emission_energy_multiplier = 2.6
	if _light:
		_light.light_energy = 2.8
	if _label:
		_label.text = "KINCIR AKTIF ✓"
		_label.modulate = Color(0.35, 1.0, 0.65, 1.0)
	player.feedback_message.emit("Kincir Angin berputar kencang! Jembatan Sungai Ngarai telah terangkat!")
	activated.emit()
