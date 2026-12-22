extends Node3D
class_name Dungeon03Builder

## Tahap 4 Ekspansi A & C & D: STAGE 1-3 — BENTENG KRISTAL BEKU!
## - Cuaca Salju Berkilau (GPUParticles3D) + Bioma Kastil Es Ungu-Biru
## - Zona 1: Lantai Es Licin (IceZone) + 4 Perangkap Duri Berirama (SpikeTrap)
## - Zona 2: Pelataran Penjaga Beku (Skeleton Archer + Duri + Dinding Es Retak)
## - Zona 3: Tangga Kristal Megah naik ke Singgasana + 3 Star Pieces & 16 Koin Emas
## - Zona 4: Final Boss 3-Fase LORD MALAKOR -> Peti Kristal Agung -> Ending Credit Roll!

const DUNGEON_PATH := "res://assets/models/kaykit_dungeon/"
const FOREST_PATH := "res://assets/models/kaykit_forest/"
const VILLAGE_PATH := "res://assets/models/medieval_village/"
const ENDING_SCENE := "res://scenes/ui/ending_credits.tscn"

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const Arch = preload("res://scripts/levels/stylized_architecture.gd")
const SaveData = preload("res://scripts/systems/save_manager.gd")
const IceZoneScript = preload("res://scripts/interactables/ice_zone.gd")
const SpikeTrapScript = preload("res://scripts/interactables/spike_trap.gd")
const LordMalakorScript = preload("res://scripts/enemies/lord_malakor.gd")
const SkeletonArcherScript = preload("res://scripts/enemies/skeleton_archer.gd")
const HeartDropScript = preload("res://scripts/interactables/heart_drop.gd")
const TreasureMimicScript = preload("res://scripts/enemies/treasure_mimic.gd")
const GoldCoinScript = preload("res://scripts/interactables/gold_coin.gd")
const StarPieceScript = preload("res://scripts/interactables/star_piece.gd")
const BreakableWallScript = preload("res://scripts/interactables/breakable_wall.gd")
const TreasureChestScript = preload("res://scripts/interactables/treasure_chest.gd")

var _cache: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _phys_root: Node3D = null
var _vis_root: Node3D = null

var _player: Player = null
var _hud: Node = null
var _cam_rig: FollowCameraRig = null
var _snow_particles: GPUParticles3D = null

var _boss: Node = null
var _chest: Node = null
var _z2_seal_node: Node3D = null
var _z2_seal_col: CollisionShape3D = null
var _z2_enemies_remaining: int = 0
var _boss_started: bool = false
var _current_zone: int = 0
var _stars_collected: int = 0
var _stars_total: int = 3
var _coins_collected: int = 0
var _elapsed_time: float = 0.0
var _is_cleared: bool = false


func _ready() -> void:
	_rng.seed = 20261219
	SoundFX.ensure_started(self)
	SoundFX.set_bgm_mode("explore")

	var root := get_parent()
	if root == null:
		return
	_player = root.get_node_or_null("Player") as Player
	_hud = root.get_node_or_null("HUD")
	_cam_rig = root.get_node_or_null("CameraRig") as FollowCameraRig

	if _cam_rig and _hud:
		_cam_rig.cinematic_started.connect(func(t: String): _hud.call("show_cinematic_bars", t))
		_cam_rig.cinematic_ended.connect(func(): _hud.call("hide_cinematic_bars"))

	_phys_root = Node3D.new()
	_phys_root.name = "Stage3Physics"
	add_child(_phys_root)

	_vis_root = Node3D.new()
	_vis_root.name = "Stage3Visuals"
	add_child(_vis_root)

	_build_frozen_outer_world()
	_build_citadel_floors_and_walls()
	_build_zone1_ice_and_spikes()
	_build_zone2_frost_courtyard()
	_build_zone3_collectibles_and_crystals()
	_build_zone4_malakor_throne()
	_setup_snow_weather()
	Arch.unify_asset_materials(_vis_root, "ice")

	if _hud and _hud.has_method("update_stars"):
		_hud.call("update_stars", 0, _stars_total)
	_set_zone_banner(1)


func _physics_process(delta: float) -> void:
	if get_tree().paused or _player == null:
		return

	if not _is_cleared and _player.current_hp > 0:
		_elapsed_time += delta
		if _hud and _hud.has_method("update_coins_and_time"):
			_hud.call("update_coins_and_time", _coins_collected, _elapsed_time)

	if _snow_particles:
		_snow_particles.global_position = _player.global_position + Vector3(0.0, 11.0, 0.0)

	var z: float = _player.global_position.z
	var z_idx: int = 1
	if z < -52.5:
		z_idx = 4
	elif z < -36.5:
		z_idx = 3
	elif z < -12.0:
		z_idx = 2

	if z_idx != _current_zone:
		_set_zone_banner(z_idx)
	if z_idx == 4 and not _boss_started:
		_start_malakor_showdown()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		get_tree().paused = false
		get_tree().reload_current_scene()


func _set_zone_banner(z_idx: int) -> void:
	_current_zone = z_idx
	if _hud == null or not _hud.has_method("set_room_title"):
		return
	match z_idx:
		1:
			_hud.call("set_room_title", "Stage 1-3 • Zona 1: Aula Es Licin & Duri")
		2:
			_hud.call("set_room_title", "Zona 2: Pelataran Penjaga Beku")
		3:
			_hud.call("set_room_title", "Zona 3: Tangga Kristal Singgasana")
		4:
			_hud.call("set_room_title", "FINAL • Singgasana Lord Malakor")


func _load_scene(path: String) -> PackedScene:
	if _cache.has(path):
		return _cache[path] as PackedScene
	if ResourceLoader.exists(path):
		var s := load(path) as PackedScene
		_cache[path] = s
		return s
	return null


func _spawn(parent: Node, path: String, pos: Vector3, rot_y: float = 0.0, scl: Vector3 = Vector3.ONE) -> Node3D:
	var s := _load_scene(path)
	if s == null:
		return null
	var inst := s.instantiate() as Node3D
	if inst == null:
		return null
	inst.position = pos
	inst.rotation_degrees.y = rot_y
	inst.scale = scl
	parent.add_child(inst)
	return inst


func _add_box(pos: Vector3, size: Vector3, rot_x: float = 0.0, rot_y: float = 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	body.rotation_degrees = Vector3(rot_x, rot_y, 0.0)
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = size
	col.shape = shp
	body.add_child(col)
	_phys_root.add_child(body)
	return body


func _build_frozen_outer_world() -> void:
	# Pegunungan salju berpahat mengelilingi Benteng Kristal Beku
	var flat_zones: Array[Rect2] = [Rect2(-14.5, -82.0, 29.0, 102.0)]
	Arch.build_sculpted_outer_terrain(_vis_root, null, "ice", flat_zones, -30.0, 240.0, 240.0, -0.1, 12.5, false)

	# Pohon mati bersalju & gugusan kristal es faset organik membingkai kastil
	for z_step in range(20, -86, -8):
		for side in [-1.0, 1.0]:
			var tx: float = side * (16.5 + _rng.randf_range(0.0, 7.0))
			_spawn(_vis_root, FOREST_PATH + "Tree_Bare_2_A_Color1.gltf", Vector3(tx, -0.08, float(z_step)), _rng.randf_range(0.0, 360.0), Vector3(2.0, 2.0, 2.0))
			var c_scale := _rng.randf_range(1.6, 2.8)
			Arch.build_crystal_cluster(_vis_root, Vector3(side * 14.5, -0.08, float(z_step) - 3.0), c_scale, Color(0.48, 0.88, 1.0), Color(0.55, 0.36, 1.0), int(abs(z_step) * 7 + (1 if side > 0.0 else 3)))


func _build_citadel_floors_and_walls() -> void:
	# Lantai rapat anti-lubang:
	# Zona 1 + Zona 2 (Z: +16 .. -36, Y = 0.0)
	_add_box(Vector3(0.0, -0.5, -10.0), Vector3(26.0, 1.0, 52.0))
	# Tangga Kristal Zona 3 (Z: -36.0 -> -40.5, Y: 0.0 -> 1.2, 100% flush!)
	var dz: float = 4.5
	var dy: float = 1.2
	var theta: float = atan2(dy, dz)
	var slen: float = sqrt(dz * dz + dy * dy) + 0.16
	var cy: float = 0.6 - 0.17 * cos(theta)
	var cz: float = -38.25 - 0.17 * sin(theta)
	_add_box(Vector3(0.0, cy, cz), Vector3(9.0, 0.34, slen), rad_to_deg(theta))
	# Koridor atas Zona 3 + Singgasana Zona 4 (Z: -40.5 .. -78.0, Y = 1.2)
	_add_box(Vector3(0.0, 0.7, -59.25), Vector3(28.0, 1.0, 37.5))

	# Ubin Kastil
	_tile_citadel(-10.0, 10.0, -36.0, 16.0, 0.0)
	_spawn(_vis_root, DUNGEON_PATH + "stairs_wide.gltf", Vector3(0.0, 0.0, -40.5), 0.0, Vector3(1.35, 0.30, 1.12))
	_tile_citadel(-4.0, 4.0, -52.0, -40.5, 1.2)
	_tile_citadel(-12.0, 12.0, -78.0, -52.0, 1.2)

	# Dinding benteng es obsidian berurat kristal + collider menyatu (nol tembok tembus!)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(-11.2, 0.0, 16.5), Vector3(11.2, 0.0, 16.5), 0.0, 5.4, "ice", "citadel", 1.0, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(-11.2, 0.0, -36.0), Vector3(-11.2, 0.0, 16.5), 0.0, 5.4, "ice", "citadel", 1.0, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(11.2, 0.0, -36.0), Vector3(11.2, 0.0, 16.5), 0.0, 5.4, "ice", "citadel", 1.0, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(-11.2, 0.0, -36.0), Vector3(-2.3, 0.0, -36.0), 0.0, 5.4, "ice", "citadel", 1.0, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(2.3, 0.0, -36.0), Vector3(11.2, 0.0, -36.0), 0.0, 5.4, "ice", "citadel", 1.0, true)
	Arch.build_doorway_arch(_vis_root, _phys_root, Vector3(0.0, 0.0, -36.0), 0.0, 4.4, 3.2, 5.8, "ice", true)

	# Koridor tangga kristal Zona 3
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(-4.8, 1.2, -52.0), Vector3(-4.8, 1.2, -40.5), 1.2, 4.6, "ice", "citadel", 0.85, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(4.8, 1.2, -52.0), Vector3(4.8, 1.2, -40.5), 1.2, 4.6, "ice", "citadel", 0.85, true)

	# Singgasana Final Boss Zona 4
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(-12.5, 1.2, -52.0), Vector3(-4.4, 1.2, -52.0), 1.2, 5.6, "ice", "citadel", 1.0, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(4.4, 1.2, -52.0), Vector3(12.5, 1.2, -52.0), 1.2, 5.6, "ice", "citadel", 1.0, true)
	Arch.build_doorway_arch(_vis_root, _phys_root, Vector3(0.0, 1.2, -52.0), 0.0, 8.0, 4.0, 6.2, "ice", true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(-12.5, 1.2, -78.2), Vector3(-12.5, 1.2, -52.0), 1.2, 5.8, "ice", "citadel", 1.0, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(12.5, 1.2, -78.2), Vector3(12.5, 1.2, -52.0), 1.2, 5.8, "ice", "citadel", 1.0, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(-12.5, 1.2, -78.2), Vector3(12.5, 1.2, -78.2), 1.2, 6.2, "ice", "citadel", 1.0, true)

	# Cahaya kristal biru-ungu dramatis di sepanjang benteng
	for wz in [12.0, 4.0, -4.0, -14.0, -22.0, -30.0]:
		for side in [-1.0, 1.0]:
			var l := OmniLight3D.new()
			l.position = Vector3(side * 9.2, 3.2, wz)
			l.light_color = Color(0.48, 0.82, 1.0, 1.0)
			l.light_energy = 1.9
			l.omni_range = 12.0
			_vis_root.add_child(l)

	for tz in [-56.0, -65.0, -74.0]:
		for side in [-1.0, 1.0]:
			var tl := OmniLight3D.new()
			tl.position = Vector3(side * 10.4, 4.2, tz)
			tl.light_color = Color(0.68, 0.42, 1.0, 1.0)
			tl.light_energy = 2.4
			tl.omni_range = 14.0
			_vis_root.add_child(tl)


func _tile_citadel(x_min: float, x_max: float, z_min: float, z_max: float, y: float) -> void:
	var x: float = x_min + 2.0
	while x < x_max + 0.1:
		var z: float = z_max - 2.0
		while z > z_min - 0.1:
			_spawn(_vis_root, DUNGEON_PATH + "floor_tile_large.gltf", Vector3(x, y - 0.04, z), 0.0)
			z -= 4.0
		x += 4.0


func _build_zone1_ice_and_spikes() -> void:
	# Lapisan Lantai Es Licin bertekstur beku + IceZone fisika (Z: +8 .. -10)
	var ice_mat := StandardMaterial3D.new()
	ice_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice_mat.albedo_color = Color(0.52, 0.86, 1.0, 0.62)
	ice_mat.roughness = 0.22
	ice_mat.metallic = 0.14
	if ResourceLoader.exists(VILLAGE_PATH + "T_BrushedNoise.png"):
		ice_mat.albedo_texture = load(VILLAGE_PATH + "T_BrushedNoise.png") as Texture2D
	if ResourceLoader.exists(VILLAGE_PATH + "T_RockTrim_Normal.png"):
		ice_mat.normal_enabled = true
		ice_mat.normal_texture = load(VILLAGE_PATH + "T_RockTrim_Normal.png") as Texture2D
		ice_mat.normal_scale = 0.42
	ice_mat.uv1_scale = Vector3(4.0, 4.0, 1.0)
	ice_mat.emission_enabled = true
	ice_mat.emission = Color(0.28, 0.72, 1.0, 1.0)
	ice_mat.emission_energy_multiplier = 0.24

	var sheet := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(18.0, 0.04, 18.0)
	sm.material = ice_mat
	sheet.mesh = sm
	sheet.position = Vector3(0.0, 0.02, -1.0)
	_vis_root.add_child(sheet)

	var ice_z := IceZoneScript.new()
	ice_z.position = Vector3(0.0, 0.0, -1.0)
	ice_z.set("zone_size", Vector3(18.0, 2.5, 18.0))
	add_child(ice_z)

	var hint_lbl := Label3D.new()
	hint_lbl.text = "Es Licin • Stone [2] untuk rem"
	hint_lbl.position = Vector3(0.0, 2.2, 9.5)
	hint_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hint_lbl.font_size = 20
	hint_lbl.outline_size = 5
	hint_lbl.modulate = Color(0.68, 0.94, 1.0, 0.85)
	_vis_root.add_child(hint_lbl)

	# 8 Perangkap Duri CEPAT Berirama di Lantai Es Licin Zona 1 + 2 Frost Archer Crossfire!
	var spike_pts: Array = [
		[Vector3(-3.2, 0.0, 5.2), 0.0],
		[Vector3(3.2, 0.0, 5.2), 1.4],
		[Vector3(-5.8, 0.0, 0.5), 0.7],
		[Vector3(0.0, 0.0, 0.5), 1.9],
		[Vector3(5.8, 0.0, 0.5), 0.3],
		[Vector3(-3.0, 0.0, -4.5), 1.2],
		[Vector3(3.0, 0.0, -4.5), 2.3],
		[Vector3(0.0, 0.0, -8.2), 0.6],
	]
	for sp in spike_pts:
		var trap := SpikeTrapScript.new()
		trap.position = sp[0] as Vector3
		trap.set("cycle_offset", float(sp[1]))
		trap.set("fast_cycle", true)
		add_child(trap)

	for ax in [-8.4, 8.4]:
		var fa := SkeletonArcherScript.new()
		fa.name = "FrostArcher_Z1"
		fa.max_hp = 3
		fa.aim_duration = 0.78
		fa.cooldown_duration = 1.75
		fa.position = Vector3(ax, 0.05, -9.2)
		add_child(fa)


func _build_zone2_frost_courtyard() -> void:
	# 4 Perangkap Duri CEPAT di Pelataran Penjaga Beku
	var z2_spikes: Array = [
		[Vector3(-3.8, 0.0, -17.5), 0.0],
		[Vector3(3.8, 0.0, -17.5), 1.5],
		[Vector3(-3.8, 0.0, -26.5), 1.2],
		[Vector3(3.8, 0.0, -26.5), 0.4],
	]
	for zsp in z2_spikes:
		var trap := SpikeTrapScript.new()
		trap.position = zsp[0] as Vector3
		trap.set("cycle_offset", float(zsp[1]))
		trap.set("fast_cycle", true)
		add_child(trap)

	# Cover taktis solid (puing batu es & peti kayu) di Zona 2
	for pspec in [
		[DUNGEON_PATH + "rubble_half.gltf", Vector3(-8.2, 0.0, -20.5), 30.0, Vector3(0.45, 0.45, 0.45)],
		[DUNGEON_PATH + "crates_stacked.gltf", Vector3(8.2, 0.0, -20.5), -20.0, Vector3.ONE],
	]:
		var pi := _spawn(_vis_root, String(pspec[0]), pspec[1] as Vector3, float(pspec[2]), pspec[3] as Vector3)
		if pi:
			Arch.add_auto_collider(pi, _phys_root, 0.08)

	# 5 Pasukan Garnisun Beku (2 Shield Guard + 2 Imp Cepat + 1 Elite Frost Archer)
	_z2_enemies_remaining = 5
	for gx in [-4.5, 4.5]:
		var g := Arch.spawn_dungeon_enemy(self, Vector3(gx, 0.8, -22.0), true, 4, 2.75, 7.6)
		if g and g.has_signal("defeated"):
			g.connect("defeated", _on_z2_enemy_defeated)

	for ix in [-7.2, 7.2]:
		var imp := Arch.spawn_dungeon_enemy(self, Vector3(ix, 0.8, -28.0), false, 3, 3.9, 11.2)
		if imp and imp.has_signal("defeated"):
			imp.connect("defeated", _on_z2_enemy_defeated)

	var archer := SkeletonArcherScript.new()
	archer.name = "FrostArcher_Z2"
	archer.max_hp = 3
	archer.aim_duration = 0.75
	archer.cooldown_duration = 1.65
	archer.position = Vector3(0.0, 0.05, -32.2)
	archer.defeated.connect(_on_z2_enemy_defeated)
	add_child(archer)

	# Segel Energi Beku di depan BreakableIceGate (terbuka setelah 5 musuh Zona 2 kalah!)
	_z2_seal_node = Node3D.new()
	_z2_seal_node.name = "FrostSealBarrier_Z2"
	_z2_seal_node.position = Vector3(0.0, 1.8, -34.2)
	add_child(_z2_seal_node)
	var sbody := StaticBody3D.new()
	sbody.collision_layer = 1
	sbody.collision_mask = 0
	_z2_seal_col = CollisionShape3D.new()
	var sshp := BoxShape3D.new()
	sshp.size = Vector3(4.8, 3.6, 0.5)
	_z2_seal_col.shape = sshp
	sbody.add_child(_z2_seal_col)
	_z2_seal_node.add_child(sbody)
	var seal_m := MeshInstance3D.new()
	var sbm := BoxMesh.new()
	sbm.size = Vector3(4.8, 3.4, 0.14)
	sbm.material = Arch.make_arcane_material(Color(0.55, 0.92, 1.0), Color(0.68, 0.32, 1.0), 1.8, 0.58, 1.6, false)
	seal_m.mesh = sbm
	_z2_seal_node.add_child(seal_m)

	# HeartDrop hadiah di sisi barat daya sebelum naik tangga
	var hd2 := HeartDropScript.new()
	hd2.position = Vector3(-8.5, 0.6, -33.2)
	add_child(hd2)

	# Dinding Es Retak menutup jalan masuk Tangga Singgasana (pecahkan pakai Stone Slam [2]!)
	var bw := BreakableWallScript.new()
	bw.name = "BreakableIceGate"
	bw.position = Vector3(0.0, 1.1, -35.8)
	bw.collision_layer = 1
	bw.collision_mask = 0
	var bcol := CollisionShape3D.new()
	bcol.name = "CollisionShape3D"
	var bshp := BoxShape3D.new()
	bshp.size = Vector3(4.2, 2.4, 1.6)
	bcol.shape = bshp
	bw.add_child(bcol)
	var bmesh := MeshInstance3D.new()
	bmesh.name = "MeshInstance3D"
	bw.add_child(bmesh)
	_spawn(bmesh, DUNGEON_PATH + "rubble_large.gltf", Vector3(0.0, -1.05, 0.0), 0.0, Vector3(0.46, 0.68, 0.48))
	add_child(bw)

	# Tantangan Zona 3: 2 Duri CEPAT + 1 Elite Frost Shield Guard di tangga menuju Singgasana!
	for z3s in [[Vector3(0.0, 1.2, -43.5), 0.0], [Vector3(0.0, 1.2, -48.5), 1.45]]:
		var t3 := SpikeTrapScript.new()
		t3.position = z3s[0] as Vector3
		t3.set("cycle_offset", float(z3s[1]))
		t3.set("fast_cycle", true)
		add_child(t3)
	Arch.spawn_dungeon_enemy(self, Vector3(0.0, 2.0, -46.0), true, 4, 2.8, 8.0)

	# HeartDrop pemulihan di sisi timur gerbang Singgasana Final Boss
	var hd4 := HeartDropScript.new()
	hd4.position = Vector3(8.8, 1.65, -55.0)
	add_child(hd4)


func _on_z2_enemy_defeated(_target: Node = null) -> void:
	_z2_enemies_remaining = maxi(0, _z2_enemies_remaining - 1)
	if _z2_enemies_remaining > 0:
		if _player:
			_player.feedback_message.emit("Segel Beku aktif: kalahkan %d penjaga lagi!" % _z2_enemies_remaining)
	else:
		SoundFX.play("shield_break", -2.0)
		if _z2_seal_col:
			_z2_seal_col.set_deferred("disabled", true)
		if _z2_seal_node:
			var tw := create_tween()
			tw.tween_property(_z2_seal_node, "scale", Vector3(1.15, 0.02, 1.0), 0.45)
			tw.tween_callback(_z2_seal_node.queue_free)
		if _player:
			_player.feedback_message.emit("Segel Beku hancur! Pecahkan Dinding Es Retak pakai Stone Slam [2]!")


func _build_zone3_collectibles_and_crystals() -> void:
	# 3 Star Pieces Stage 1-3
	var star_specs: Array = [
		[Vector3(-8.4, 0.95, 2.0), "Star Piece Aula Es"],
		[Vector3(8.4, 0.95, -28.0), "Star Piece Penjaga Beku"],
		[Vector3(3.0, 2.05, -46.5), "Star Piece Tangga Singgasana"],
	]
	for sp in star_specs:
		var st := StarPieceScript.new()
		st.position = sp[0] as Vector3
		st.set("star_title", String(sp[1]))
		var scol := CollisionShape3D.new()
		var ssph := SphereShape3D.new()
		ssph.radius = 0.85
		scol.shape = ssph
		st.add_child(scol)
		st.collected.connect(_on_star_collected)
		add_child(st)

	# 16 Koin Emas
	var c_pts: Array[Vector3] = [
		Vector3(0.0, 0.7, 11.0), Vector3(0.0, 0.7, 7.0), Vector3(6.5, 0.7, 1.0), Vector3(-6.5, 0.7, -5.0),
		Vector3(0.0, 0.7, -14.0), Vector3(0.0, 0.7, -19.0), Vector3(0.0, 0.7, -26.0), Vector3(0.0, 0.7, -32.0),
		Vector3(-7.0, 0.7, -18.0), Vector3(7.0, 0.7, -18.0),
		Vector3(0.0, 1.9, -43.0), Vector3(0.0, 1.9, -46.5), Vector3(0.0, 1.9, -50.0),
		Vector3(-6.5, 1.9, -55.0), Vector3(6.5, 1.9, -55.0), Vector3(0.0, 1.9, -56.0),
	]
	for cp in c_pts:
		var coin := GoldCoinScript.new()
		coin.position = cp
		coin.collected.connect(_on_coin_collected)
		add_child(coin)


func _build_zone4_malakor_throne() -> void:
	# 4 Pilar Kristal oktagonal di Singgasana Final Boss
	for pp in [Vector3(-7.5, 1.2, -58.5), Vector3(7.5, 1.2, -58.5), Vector3(-7.5, 1.2, -71.5), Vector3(7.5, 1.2, -71.5)]:
		Arch.build_stone_pillar(_vis_root, _phys_root, pp, 5.2, 0.76, "ice", true)
		Arch.build_crystal_cluster(_vis_root, pp + Vector3(0.0, 5.1, 0.0), 0.55, Color(0.75, 0.45, 1.0), Color(0.35, 0.85, 1.0), int(abs(pp.x * 5 + pp.z)))

	# FINAL BOSS — LORD MALAKOR!
	_boss = LordMalakorScript.new()
	_boss.name = "LordMalakor"
	_boss.position = Vector3(0.0, 1.2, -65.5)
	_boss.boss_activated.connect(func(bn: String, hp: int, mhp: int):
		if _hud and _hud.has_method("show_boss_bar"):
			_hud.call("show_boss_bar", bn, hp, mhp)
	)
	_boss.boss_hp_changed.connect(func(hp: int, mhp: int):
		if _hud and _hud.has_method("update_boss_hp"):
			_hud.call("update_boss_hp", hp, mhp)
	)
	_boss.boss_phase_changed.connect(func(txt: String, col: Color):
		if _hud and _hud.has_method("set_boss_hint"):
			_hud.call("set_boss_hint", txt, col)
	)
	_boss.boss_defeated.connect(_on_boss_defeated)
	add_child(_boss)

	# Peti Kristal Agung (membuka Ending & Credit Roll!)
	_chest = TreasureChestScript.new()
	_chest.name = "GrandCrystalChest"
	_chest.position = Vector3(0.0, 1.2, -74.5)
	_chest.collision_layer = 8
	_chest.collision_mask = 2
	var ccol := CollisionShape3D.new()
	var csph := SphereShape3D.new()
	csph.radius = 1.65
	ccol.shape = csph
	ccol.position.y = 0.6
	_chest.add_child(ccol)
	var lid := Node3D.new()
	lid.name = "LidPivot"
	_chest.add_child(lid)
	var cry := MeshInstance3D.new()
	cry.name = "CrystalMesh"
	var cm := SphereMesh.new()
	cm.radius = 0.42
	cm.height = 1.0
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.78, 0.48, 1.0, 1.0)
	cmat.emission_enabled = true
	cmat.emission = Color(0.68, 0.35, 1.0, 1.0)
	cmat.emission_energy_multiplier = 2.8
	cm.material = cmat
	cry.mesh = cm
	cry.position.y = 0.8
	_chest.add_child(cry)
	var aura := MeshInstance3D.new()
	aura.name = "LockAura"
	var am := SphereMesh.new()
	am.radius = 1.15
	am.height = 2.3
	var amat := StandardMaterial3D.new()
	amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	amat.albedo_color = Color(0.75, 0.25, 1.0, 0.28)
	am.material = amat
	aura.mesh = am
	aura.position.y = 0.75
	_chest.add_child(aura)
	var ch_vis := _spawn(_chest, DUNGEON_PATH + "chest_gold.gltf", Vector3(0.0, 0.16, 0.0), 0.0, Vector3(1.25, 1.25, 1.25))
	_chest.chest_opened.connect(_on_chest_opened)
	add_child(_chest)
	if ch_vis:
		Arch.add_auto_collider(ch_vis, _phys_root, 0.08)


func _setup_snow_weather() -> void:
	_snow_particles = GPUParticles3D.new()
	_snow_particles.name = "CitadelSnow"
	_snow_particles.amount = 280
	_snow_particles.lifetime = 3.2
	_snow_particles.visibility_aabb = AABB(Vector3(-25, -16, -25), Vector3(50, 24, 50))

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(18.0, 1.0, 18.0)
	proc.direction = Vector3(0.18, -1.0, 0.08)
	proc.spread = 22.0
	proc.initial_velocity_min = 2.2
	proc.initial_velocity_max = 4.0
	proc.gravity = Vector3(0.0, -0.5, 0.0)
	_snow_particles.process_material = proc

	var flake := SphereMesh.new()
	flake.radius = 0.055
	flake.height = 0.11
	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.albedo_color = Color(0.88, 0.96, 1.0, 0.85)
	flake.material = fmat
	_snow_particles.draw_pass_1 = flake
	add_child(_snow_particles)


func _start_malakor_showdown() -> void:
	_boss_started = true
	SoundFX.set_bgm_mode("boss")
	if _boss and _boss.has_method("activate_boss"):
		_boss.call("activate_boss")
	if _cam_rig and _boss and is_instance_valid(_boss):
		await _cam_rig.play_cinematic_focus(
			(_boss as Node3D).global_position + Vector3(0.0, 2.0, 0.0),
			Vector3(-2.0, 1.8, 7.6),
			1.9,
			"FINAL BOSS  •  LORD MALAKOR",
			Vector3(0.75, 0.1, -0.2),
			0.3
		)
		if is_instance_valid(self) and is_instance_valid(_hud) and _hud.has_method("start_dialogue"):
			var banter: Array[Dictionary] = [
				{"speaker": "Lord Malakor", "color": Color(0.82, 0.45, 1.0), "text": "Luar biasa... seekor slime bertopi mampu menembus Menara Malam dan Hutan Kabut!"},
				{"speaker": "Lord Malakor", "color": Color(0.82, 0.45, 1.0), "text": "Namun di Singgasana Kristal Beku ini, kekuatan tiga wujudmu akan berhadapan dengan Sihir Es & Badai Laserku!"},
				{"speaker": "Pip", "color": Color(0.35, 0.96, 0.92), "text": "Bloop! ★ Demi Desa Eldergrove dan Master Glim — mari kita akhiri ini sekarang!"},
			]
			_hud.call("start_dialogue", banter, _player)


func _on_boss_defeated() -> void:
	SoundFX.set_bgm_mode("explore")
	if _chest and _chest.has_method("unlock_chest"):
		_chest.call("unlock_chest")
	await get_tree().create_timer(1.0).timeout
	if is_instance_valid(self) and _cam_rig and _chest and is_instance_valid(_chest):
		_cam_rig.play_cinematic_focus(
			(_chest as Node3D).global_position + Vector3(0.0, 0.8, 0.0),
			Vector3(1.5, 1.9, 5.2),
			1.4,
			"KRISTAL AGUNG ELDERGROVE TERBEBASKAN!",
			Vector3(-0.35, 0.06, 0.0),
			0.14
		)


func _on_star_collected(_piece: Node) -> void:
	_stars_collected += 1
	if _hud and _hud.has_method("update_stars"):
		_hud.call("update_stars", _stars_collected, _stars_total)


func _on_coin_collected(amount: int) -> void:
	_coins_collected += amount


func _on_chest_opened() -> void:
	_is_cleared = true
	var new_achs: Array[String] = SaveData.record_stage3_clear(60)
	if not new_achs.is_empty() and _hud and _hud.has_method("show_achievement_toast"):
		_hud.call("show_achievement_toast", new_achs[0])
	if _player:
		_player.feedback_message.emit("SELAMAT! Lord Malakor telah kalah! Menuju Ending & Credit Roll...")
	await get_tree().create_timer(1.6).timeout
	if is_instance_valid(self):
		get_tree().change_scene_to_file(ENDING_SCENE)
