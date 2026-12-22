extends Area3D
class_name SpikeTrap

## Tahap 4 Ekspansi C: Perangkap Duri Kristal Berirama!
## Siklus: AMAN (1,6s) -> PERINGATAN merah bergetar (0,75s) -> AKTIF duri mencuat (1,15s).
## Gunakan Stone [2] untuk berhenti tepat di es, atau Wisp Dash [3] melintas saat aman!

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const Arch = preload("res://scripts/levels/stylized_architecture.gd")

@export var cycle_offset: float = 0.0
@export var fast_cycle: bool = false

var _time: float = 0.0
var _spikes_root: Node3D = null
var _base_mat: StandardMaterial3D = null
var _is_active: bool = false
var _hit_cd: float = 0.0

const T_SAFE: float = 1.6
const T_WARN: float = 0.75
const T_ACTIVE: float = 1.15
const T_TOTAL: float = T_SAFE + T_WARN + T_ACTIVE


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2
	_time = cycle_offset

	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = Vector3(2.2, 1.4, 2.2)
	col.shape = shp
	col.position.y = 0.7
	add_child(col)

	_build_visual()


func _build_visual() -> void:
	var mats := Arch.get_biome_materials("ice")
	# Bingkai batu es berukir + plat besi gelap di tengah
	var border := MeshInstance3D.new()
	border.mesh = Arch.create_world_uv_box(Vector3(2.58, 0.12, 2.58), 1.8)
	border.material_override = mats["trim"]
	border.position.y = 0.05
	add_child(border)

	_base_mat = StandardMaterial3D.new()
	_base_mat.albedo_color = Color(0.16, 0.18, 0.26, 1.0)
	_base_mat.metallic = 0.45
	_base_mat.roughness = 0.58
	_base_mat.emission_enabled = true
	_base_mat.emission = Color(0.1, 0.12, 0.2, 1.0)
	_base_mat.emission_energy_multiplier = 0.2

	var pad := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(2.12, 0.14, 2.12)
	pm.material = _base_mat
	pad.mesh = pm
	pad.position.y = 0.06
	add_child(pad)

	_spikes_root = Node3D.new()
	_spikes_root.position.y = -0.65
	add_child(_spikes_root)

	var sp_mat := StandardMaterial3D.new()
	sp_mat.albedo_color = Color(0.76, 0.90, 1.0, 1.0)
	sp_mat.metallic = 0.55
	sp_mat.roughness = 0.26
	sp_mat.emission_enabled = true
	sp_mat.emission = Color(0.95, 0.25, 0.42, 1.0)
	sp_mat.emission_energy_multiplier = 0.72

	var cone := CylinderMesh.new()
	cone.top_radius = 0.015
	cone.bottom_radius = 0.17
	cone.height = 0.92
	cone.radial_segments = 6
	cone.material = sp_mat

	for sx in [-0.72, 0.0, 0.72]:
		for sz in [-0.72, 0.0, 0.72]:
			var s := MeshInstance3D.new()
			s.mesh = cone
			s.position = Vector3(sx, 0.42, sz)
			_spikes_root.add_child(s)


func _physics_process(delta: float) -> void:
	var t_safe := 1.12 if fast_cycle else T_SAFE
	var t_warn := 0.60 if fast_cycle else T_WARN
	var t_total := t_safe + t_warn + T_ACTIVE
	_time = fposmod(_time + delta, t_total)
	if _hit_cd > 0.0:
		_hit_cd -= delta

	var prev_active := _is_active
	if _time < t_safe:
		_is_active = false
		_spikes_root.position.y = lerpf(_spikes_root.position.y, -0.78, 12.0 * delta)
		_base_mat.emission = Color(0.1, 0.14, 0.24, 1.0)
		_base_mat.emission_energy_multiplier = 0.2
	elif _time < t_safe + t_warn:
		_is_active = false
		var jitter: float = sin(_time * 48.0) * 0.04
		_spikes_root.position.y = -0.45 + jitter
		_base_mat.emission = Color(1.0, 0.26, 0.22, 1.0)
		_base_mat.emission_energy_multiplier = 1.6
	else:
		_is_active = true
		_spikes_root.position.y = lerpf(_spikes_root.position.y, 0.04, 24.0 * delta)
		_base_mat.emission = Color(1.0, 0.14, 0.24, 1.0)
		_base_mat.emission_energy_multiplier = 2.2
		if not prev_active:
			# Bunyi tajam saat duri mencuat (hanya jika Pip dekat)
			var players := get_tree().get_nodes_in_group("player")
			if not players.is_empty() and players[0] is Node3D:
				if global_position.distance_to((players[0] as Node3D).global_position) < 13.0:
					SoundFX.play("hit", -12.0)

	if _is_active and _hit_cd <= 0.0:
		for body in get_overlapping_bodies():
			if body is Player:
				var p := body as Player
				if not p.is_invulnerable() and p.current_hp > 0:
					_hit_cd = 0.9
					p.take_damage(1)
					p.feedback_message.emit("Kena Duri Es! Berhenti tepat pakai Stone [2] atau Dash lewat saat aman!")
