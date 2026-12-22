extends Node3D
class_name Dungeon02Builder

## Tahap 3 Ekspansi A & C & D: STAGE 1-2 — HUTAN KABUT & NGARAI KUNO!
## - Cuaca Dinamis: Hujan rintik (GPUParticles3D) + kilat petir berkala di langit malam berkabut
## - Sungai Ngarai ber-shader air mengalir (flowing_water.gdshader)
## - Zona 1: Kincir Angin Wisp -> mengangkat Jembatan Ngarai
## - Zona 2: Puzzle 2 Cermin Pantul Sinar Kristal + Skeleton Archer -> membuka Gerbang Segel
## - Zona 3: Jembatan Batu Retak (Stone Slam [2]) + 3 Star Pieces & 14 Koin Emas
## - Zona 4: Arena 4 Pilar Batu + Boss IRON DREAD KNIGHT + Peti Harta Emas!

const DUNGEON_PATH := "res://assets/models/kaykit_dungeon/"
const FOREST_PATH := "res://assets/models/kaykit_forest/"
const VILLAGE_PATH := "res://assets/models/medieval_village/"
const WATER_SHADER_PATH := "res://assets/shaders/flowing_water.gdshader"

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const Arch = preload("res://scripts/levels/stylized_architecture.gd")
const SaveData = preload("res://scripts/systems/save_manager.gd")
const WindWindmillScript = preload("res://scripts/interactables/wind_windmill.gd")
const LightMirrorScript = preload("res://scripts/interactables/light_mirror.gd")
const IronDreadKnightScript = preload("res://scripts/enemies/iron_dread_knight.gd")
const SkeletonArcherScript = preload("res://scripts/enemies/skeleton_archer.gd")
const SpikeTrapScript = preload("res://scripts/interactables/spike_trap.gd")
const TreasureMimicScript = preload("res://scripts/enemies/treasure_mimic.gd")
const HeartDropScript = preload("res://scripts/interactables/heart_drop.gd")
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
var _sun_light: DirectionalLight3D = null
var _rain_particles: GPUParticles3D = null

# Gameplay Stage 1-2
var _bridge_node: Node3D = null
var _bridge_collider: CollisionShape3D = null
var _bridge_rail_cols: Array[CollisionShape3D] = []
var _river_barrier_node: Node3D = null
var _river_barrier_col: CollisionShape3D = null
var _mirror_a: Node = null
var _mirror_b: Node = null
var _beam_meshes: Array[MeshInstance3D] = []
var _receptor_mat: StandardMaterial3D = null
var _gate_z2: Node3D = null
var _gate_z2_col: CollisionShape3D = null
var _gate_z2_open: bool = false
var _boss: Node = null
var _chest: Node = null
var _boss_started: bool = false

var _lightning_timer: float = 7.5
var _current_zone: int = 0
var _stars_collected: int = 0
var _stars_total: int = 3
var _coins_collected: int = 0
var _elapsed_time: float = 0.0
var _is_cleared: bool = false


func _ready() -> void:
	_rng.seed = 20261218
	SoundFX.ensure_started(self)
	SoundFX.set_bgm_mode("explore")

	var root := get_parent()
	if root == null:
		return
	_player = root.get_node_or_null("Player") as Player
	_hud = root.get_node_or_null("HUD")
	_cam_rig = root.get_node_or_null("CameraRig") as FollowCameraRig
	_sun_light = root.get_node_or_null("DirectionalLight3D") as DirectionalLight3D

	if _cam_rig and _hud:
		_cam_rig.cinematic_started.connect(func(t: String): _hud.call("show_cinematic_bars", t))
		_cam_rig.cinematic_ended.connect(func(): _hud.call("hide_cinematic_bars"))

	_phys_root = Node3D.new()
	_phys_root.name = "Stage2Physics"
	add_child(_phys_root)

	_vis_root = Node3D.new()
	_vis_root.name = "Stage2Visuals"
	add_child(_vis_root)

	_build_outer_rainy_forest_and_river()
	_build_four_zone_terrain_and_walls()
	_build_zone1_windmill_and_bridge()
	_build_zone2_mirror_beam_puzzle()
	_build_zone3_breakable_and_collectibles()
	_build_zone4_dread_knight_arena()
	_setup_rain_weather()
	Arch.unify_asset_materials(_vis_root, "mist")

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

	# Hujan mengikuti posisi Pip agar selalu lebat di sekitar kamera!
	if _rain_particles:
		_rain_particles.global_position = _player.global_position + Vector3(0.0, 12.0, 0.0)

	# Kilat petir berkala menerangi hutan berkabut!
	_lightning_timer -= delta
	if _lightning_timer <= 0.0:
		_lightning_timer = _rng.randf_range(9.5, 16.0)
		_trigger_lightning_flash()

	# Deteksi Zona & Aktivasi Boss Iron Dread Knight
	var z: float = _player.global_position.z
	var z_idx: int = 1
	if z < -50.5:
		z_idx = 4
	elif z < -36.0:
		z_idx = 3
	elif z < -11.5:
		z_idx = 2

	if z_idx != _current_zone:
		_set_zone_banner(z_idx)
	if z_idx == 4 and not _boss_started:
		_start_dread_knight_encounter()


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
			_hud.call("set_room_title", "Stage 1-2 • Zona 1: Gerbang Hutan Hujan")
		2:
			_hud.call("set_room_title", "Zona 2: Pelataran Cermin Sinar Kristal")
		3:
			_hud.call("set_room_title", "Zona 3: Jembatan Ngarai Berbatu")
		4:
			_hud.call("set_room_title", "Zona 4: Arena Ksatria Besi")


func _trigger_lightning_flash() -> void:
	if _sun_light == null:
		return
	var base_e: float = 0.42
	var tw := create_tween()
	tw.tween_property(_sun_light, "light_energy", 2.1, 0.06)
	tw.tween_property(_sun_light, "light_energy", base_e, 0.14)
	tw.tween_property(_sun_light, "light_energy", 1.5, 0.05)
	tw.tween_property(_sun_light, "light_energy", base_e, 0.25)
	SoundFX.play("slam", -14.0)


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


func _build_outer_rainy_forest_and_river() -> void:
	# Dua bukit hutan berpahat terpisah (Selatan & Utara Sungai Ngarai) — sungai di Z: -2..-12 tetap terbuka lebar!
	var south_flat: Array[Rect2] = [Rect2(-13.5, -2.0, 27.0, 22.0)]
	Arch.build_sculpted_outer_terrain(_vis_root, null, "mist", south_flat, 52.0, 220.0, 108.0, -0.08, 10.5, false)

	var north_flat: Array[Rect2] = [Rect2(-14.5, -82.0, 29.0, 70.0)]
	Arch.build_sculpted_outer_terrain(_vis_root, null, "mist", north_flat, -86.0, 220.0, 148.0, -0.08, 11.0, false)

	# Tanggul batu ngarai di kedua tepi sungai
	Arch.build_masonry_wall(_vis_root, null, Vector3(-110.0, 0.0, -2.1), Vector3(-3.3, 0.0, -2.1), -2.0, 2.0, "mist", "canyon", 1.2, false)
	Arch.build_masonry_wall(_vis_root, null, Vector3(3.3, 0.0, -2.1), Vector3(110.0, 0.0, -2.1), -2.0, 2.0, "mist", "canyon", 1.2, false)
	Arch.build_masonry_wall(_vis_root, null, Vector3(-110.0, 0.0, -11.9), Vector3(-3.3, 0.0, -11.9), -2.0, 2.0, "mist", "canyon", 1.2, false)
	Arch.build_masonry_wall(_vis_root, null, Vector3(3.3, 0.0, -11.9), Vector3(110.0, 0.0, -11.9), -2.0, 2.0, "mist", "canyon", 1.2, false)

	# Sungai Ngarai Mengalir Ber-Shader (Z: -2 .. -12, Y = -1.65)
	var river := MeshInstance3D.new()
	var rp := PlaneMesh.new()
	rp.size = Vector2(220.0, 14.0)
	var wmat := ShaderMaterial.new()
	if ResourceLoader.exists(WATER_SHADER_PATH):
		wmat.shader = load(WATER_SHADER_PATH) as Shader
	rp.material = wmat
	river.mesh = rp
	river.position = Vector3(0.0, -1.65, -7.0)
	_vis_root.add_child(river)

	# Pepohonan pinus, pohon mati, semak & batu besar sepanjang hutan hujan
	var trees: Array[String] = [
		FOREST_PATH + "Tree_1_A_Color1.gltf",
		FOREST_PATH + "Tree_2_A_Color1.gltf",
		FOREST_PATH + "Tree_3_A_Color1.gltf",
		FOREST_PATH + "Tree_4_A_Color1.gltf",
		FOREST_PATH + "Tree_Bare_1_A_Color1.gltf",
	]
	var rocks: Array[String] = [
		FOREST_PATH + "Rock_1_A_Color1.gltf",
		FOREST_PATH + "Rock_2_A_Color1.gltf",
		FOREST_PATH + "Rock_3_A_Color1.gltf",
	]
	var bushes: Array[String] = [
		FOREST_PATH + "Bush_1_A_Color1.gltf",
		FOREST_PATH + "Bush_2_A_Color1.gltf",
	]

	for z_step in range(22, -88, -6):
		if z_step <= -1 and z_step >= -13:
			continue # Biarkan jalur Sungai Ngarai terbuka lebar!
		for side in [-1.0, 1.0]:
			for layer in range(2):
				var tx: float = side * (14.5 + float(layer) * 6.5 + _rng.randf_range(-1.0, 2.0))
				var s: float = _rng.randf_range(1.6, 2.5)
				_spawn(_vis_root, trees[_rng.randi() % trees.size()], Vector3(tx, -0.08, float(z_step)), _rng.randf_range(0.0, 360.0), Vector3(s, s, s))
			_spawn(_vis_root, rocks[_rng.randi() % rocks.size()], Vector3(side * 13.0, -0.08, float(z_step)), _rng.randf_range(0.0, 360.0), Vector3(2.2, 2.2, 2.2))
			_spawn(_vis_root, bushes[_rng.randi() % bushes.size()], Vector3(side * 12.2, -0.08, float(z_step) + 1.8), _rng.randf_range(0.0, 360.0), Vector3(1.8, 1.8, 1.8))


func _build_four_zone_terrain_and_walls() -> void:
	# --- LANTAI FISIKA SOLID ---
	# Zona 1 (Z: +16 .. -2, Y = 0)
	_add_box(Vector3(0.0, -0.5, 7.0), Vector3(26.0, 1.0, 18.0))
	# Zona 2 (Z: -12 .. -36, Y = 0)
	_add_box(Vector3(0.0, -0.5, -24.0), Vector3(26.0, 1.0, 24.0))
	# Tanjakan Zona 2 -> Zona 3 (Z: -36.0 .. -39.0, Y: 0.0 -> 0.8, 100% flush tanpa bibir!)
	_add_box(Vector3(0.0, 0.236, -37.54), Vector3(8.5, 0.34, 3.26), rad_to_deg(atan2(0.8, 3.0)))
	# Zona 3 Jembatan Ngarai (Z: -39.0 .. -50.0, Y = 0.8)
	_add_box(Vector3(0.0, 0.3, -44.5), Vector3(10.0, 1.0, 11.0))
	# Zona 4 Arena Iron Dread Knight (Z: -50 .. -76, Y = 0.8)
	_add_box(Vector3(0.0, 0.3, -63.0), Vector3(26.0, 1.0, 26.0))

	# --- VISUAL UBIN ---
	_tile_area(-10.0, 10.0, -2.0, 16.0, 0.0, true)
	_tile_area(-10.0, 10.0, -36.0, -12.0, 0.0, false)
	_spawn(_vis_root, DUNGEON_PATH + "stairs_wide.gltf", Vector3(0.0, 0.0, -39.0), 0.0, Vector3(1.3, 0.2, 0.78))
	_tile_area(-4.0, 4.0, -50.0, -39.0, 0.8, true)
	_tile_area(-12.0, 12.0, -76.0, -50.0, 0.8, false)

	# --- DINDING BATU NGARAI PROSEDURAL RAPAT + COLLIDER MENYATU (nol tembok tembus!) ---
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(-11.5, 0.0, 16.5), Vector3(11.5, 0.0, 16.5), 0.0, 4.0, "mist", "canyon", 0.95, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(-11.5, 0.0, -2.0), Vector3(-11.5, 0.0, 16.5), 0.0, 4.2, "mist", "canyon", 0.95, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(11.5, 0.0, -2.0), Vector3(11.5, 0.0, 16.5), 0.0, 4.2, "mist", "canyon", 0.95, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(-11.5, 0.0, -2.0), Vector3(-3.3, 0.0, -2.0), 0.0, 1.5, "mist", "village_low", 0.8, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(3.3, 0.0, -2.0), Vector3(11.5, 0.0, -2.0), 0.0, 1.5, "mist", "village_low", 0.8, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(-11.5, 0.0, -12.0), Vector3(-3.3, 0.0, -12.0), 0.0, 1.5, "mist", "village_low", 0.8, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(3.3, 0.0, -12.0), Vector3(11.5, 0.0, -12.0), 0.0, 1.5, "mist", "village_low", 0.8, true)
	# Zona 2
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(-11.5, 0.0, -36.0), Vector3(-11.5, 0.0, -12.0), 0.0, 4.6, "mist", "canyon", 0.95, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(11.5, 0.0, -36.0), Vector3(11.5, 0.0, -12.0), 0.0, 4.6, "mist", "canyon", 0.95, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(-11.5, 0.0, -36.0), Vector3(-3.4, 0.0, -36.0), 0.0, 4.6, "mist", "canyon", 0.95, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(3.4, 0.0, -36.0), Vector3(11.5, 0.0, -36.0), 0.0, 4.6, "mist", "canyon", 0.95, true)
	Arch.build_doorway_arch(_vis_root, _phys_root, Vector3(0.0, 0.0, -36.0), 0.0, 6.4, 3.6, 5.2, "mist", true)
	# Zona 3 Jembatan Ngarai
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(-4.8, 0.8, -50.2), Vector3(-4.8, 0.8, -39.0), 0.8, 1.65, "mist", "village_low", 0.72, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(4.8, 0.8, -50.2), Vector3(4.8, 0.8, -39.0), 0.8, 1.65, "mist", "village_low", 0.72, true)
	# Zona 4 Arena Iron Dread Knight
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(-12.2, 0.8, -50.2), Vector3(-3.8, 0.8, -50.2), 0.8, 5.0, "mist", "sanctum", 1.0, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(3.8, 0.8, -50.2), Vector3(12.2, 0.8, -50.2), 0.8, 5.0, "mist", "sanctum", 1.0, true)
	Arch.build_doorway_arch(_vis_root, _phys_root, Vector3(0.0, 0.8, -50.2), 0.0, 7.2, 3.8, 5.6, "mist", true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(-12.2, 0.8, -76.2), Vector3(-12.2, 0.8, -50.2), 0.8, 5.2, "mist", "canyon", 1.0, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(12.2, 0.8, -76.2), Vector3(12.2, 0.8, -50.2), 0.8, 5.2, "mist", "canyon", 1.0, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(-12.2, 0.8, -76.2), Vector3(12.2, 0.8, -76.2), 0.8, 5.4, "mist", "sanctum", 1.0, true)

	for wz in [14.0, 8.0, 2.0, -16.0, -24.0, -32.0]:
		for side in [-1.0, 1.0]:
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(side * 9.5, 2.8, wz)
			lamp.light_color = Color(0.45, 0.92, 0.82, 1.0)
			lamp.light_energy = 1.75
			lamp.omni_range = 12.0
			_vis_root.add_child(lamp)

	for az in [-54.0, -63.0, -72.0]:
		for side in [-1.0, 1.0]:
			var al := OmniLight3D.new()
			al.position = Vector3(side * 10.2, 3.6, az)
			al.light_color = Color(1.0, 0.62, 0.25, 1.0)
			al.light_energy = 2.4
			al.omni_range = 13.0
			_vis_root.add_child(al)


func _tile_area(x_min: float, x_max: float, z_min: float, z_max: float, y: float, mossy: bool) -> void:
	var x: float = x_min + 2.0
	while x < x_max + 0.1:
		var z: float = z_max - 2.0
		while z > z_min - 0.1:
			var tile := DUNGEON_PATH + ("floor_dirt_large_rocky.gltf" if (mossy and abs(x) > 2.5) else "floor_tile_large.gltf")
			if abs(x) < 2.2:
				tile = VILLAGE_PATH + "Floor_Brick.gltf"
				_spawn(_vis_root, tile, Vector3(x, y + 0.01, z), 0.0, Vector3(2.0, 1.0, 2.0))
			else:
				_spawn(_vis_root, tile, Vector3(x, y - 0.04, z), float(_rng.randi() % 4) * 90.0)
			z -= 4.0
		x += 4.0


func _build_zone1_windmill_and_bridge() -> void:
	# Kincir Angin Wisp di Barat Zona 1 (-4.8, 0.0, 2.8) — jelas terlihat dari jalan utama!
	var mill := WindWindmillScript.new()
	mill.name = "Windmill_Z1"
	mill.position = Vector3(-4.8, 0.0, 2.8)
	mill.activated.connect(_on_windmill_activated)
	add_child(mill)

	# Jejak batu bercahaya cyan dari jalan tengah menuju Kincir Angin agar pemain langsung paham!
	var step_mat := StandardMaterial3D.new()
	step_mat.albedo_color = Color(0.32, 0.92, 1.0, 1.0)
	step_mat.emission_enabled = true
	step_mat.emission = Color(0.24, 0.85, 1.0, 1.0)
	step_mat.emission_energy_multiplier = 1.6
	for sx in [-1.2, -2.6, -3.9]:
		var disc := MeshInstance3D.new()
		var dm := CylinderMesh.new()
		dm.top_radius = 0.34
		dm.bottom_radius = 0.38
		dm.height = 0.06
		dm.material = step_mat
		disc.mesh = dm
		disc.position = Vector3(sx, 0.04, 2.8)
		_vis_root.add_child(disc)

	# Penghalang pengaman sementara + Papan Petunjuk terang tepat di tepi sungai (hilang saat jembatan naik!)
	_river_barrier_node = Node3D.new()
	_river_barrier_node.position = Vector3(0.0, 0.0, -1.75)
	add_child(_river_barrier_node)

	var rbody := StaticBody3D.new()
	rbody.collision_layer = 1
	rbody.collision_mask = 0
	_river_barrier_col = CollisionShape3D.new()
	var rshp := BoxShape3D.new()
	rshp.size = Vector3(6.8, 2.6, 0.6)
	_river_barrier_col.shape = rshp
	_river_barrier_col.position.y = 1.3
	rbody.add_child(_river_barrier_col)
	_river_barrier_node.add_child(rbody)

	# Penghalang rune sihir dengan 2 obelisk batu berukir (bukan kotak biru polos!)
	var m_mats := Arch.get_biome_materials("mist")
	for ox in [-3.15, 3.15]:
		var ob := MeshInstance3D.new()
		ob.mesh = Arch.create_world_uv_box(Vector3(0.68, 2.1, 0.68), 1.6)
		ob.material_override = m_mats["trim"]
		ob.position = Vector3(ox, 1.05, 0.0)
		_river_barrier_node.add_child(ob)
	var warn_mat := Arch.make_arcane_material(Color(0.32, 0.94, 1.0), Color(0.18, 0.45, 0.95), 1.8, 0.46, 1.5, false)
	var wall_m := MeshInstance3D.new()
	var wm := BoxMesh.new()
	wm.size = Vector3(5.8, 1.15, 0.08)
	wm.material = warn_mat
	wall_m.mesh = wm
	wall_m.position.y = 0.72
	_river_barrier_node.add_child(wall_m)

	var sign_lbl := Label3D.new()
	sign_lbl.text = "Putar Kincir Angin ⬅ [3]"
	sign_lbl.position = Vector3(0.0, 2.15, 0.3)
	sign_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_lbl.font_size = 24
	sign_lbl.outline_size = 6
	sign_lbl.modulate = Color(1.0, 0.92, 0.45, 1.0)
	_river_barrier_node.add_child(sign_lbl)

	# Jembatan Ngarai — visual terpisah dari fisika statis agar tidak ada lip/overshoot saat terangkat!
	_bridge_node = Node3D.new()
	_bridge_node.name = "CanyonDrawbridge"
	_bridge_node.position = Vector3(0.0, -2.4, -7.0)
	add_child(_bridge_node)

	# Lantai jembatan statis di _phys_root (top Y = -0.006, mulus tanpa bibir menabrak Zona 1 & Zona 2!)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector3(0.0, -0.506, -7.0)
	_bridge_collider = CollisionShape3D.new()
	var bshp := BoxShape3D.new()
	bshp.size = Vector3(6.6, 1.0, 10.4)
	_bridge_collider.shape = bshp
	_bridge_collider.disabled = true
	body.add_child(_bridge_collider)
	_phys_root.add_child(body)

	# Pagar kiri-kanan jembatan statis di _phys_root (ketat di antara Z = -2.0 dan Z = -12.0)
	_bridge_rail_cols.clear()
	for rside in [-3.35, 3.35]:
		var rail_body := StaticBody3D.new()
		rail_body.collision_layer = 1
		rail_body.collision_mask = 0
		rail_body.position = Vector3(rside, 0.7, -7.0)
		var rcol := CollisionShape3D.new()
		var rail_s := BoxShape3D.new()
		rail_s.size = Vector3(0.4, 1.4, 10.0)
		rcol.shape = rail_s
		rcol.disabled = true
		rail_body.add_child(rcol)
		_phys_root.add_child(rail_body)
		_bridge_rail_cols.append(rcol)
		for rz in [-4.0, -1.5, 1.5, 4.0]:
			_spawn(_bridge_node, VILLAGE_PATH + "Prop_WoodenFence_Single.gltf", Vector3(rside, 0.0, rz), 90.0, Vector3(1.15, 1.1, 1.1))

	for bz in [-3.8, 0.0, 3.8]:
		_spawn(_bridge_node, DUNGEON_PATH + "floor_wood_large.gltf", Vector3(0.0, 0.02, bz), 0.0, Vector3(1.68, 1.0, 1.0))


func _on_windmill_activated() -> void:
	if _river_barrier_col:
		_river_barrier_col.set_deferred("disabled", true)
		_river_barrier_col = null
	if _river_barrier_node:
		_river_barrier_node.queue_free()
		_river_barrier_node = null
	if _bridge_collider:
		_bridge_collider.set_deferred("disabled", false)
	for rc in _bridge_rail_cols:
		if rc:
			rc.set_deferred("disabled", false)
	if _bridge_node:
		var tw := create_tween()
		tw.tween_property(_bridge_node, "position:y", 0.0, 1.05).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _cam_rig:
		_cam_rig.play_cinematic_focus(
			Vector3(0.0, 0.5, -7.0),
			Vector3(4.5, 3.8, 7.5),
			1.35,
			"JEMBATAN SUNGAI NGARAI TERANGKAT!",
			Vector3(-0.35, 0.05, 0.0),
			0.14
		)


func _build_zone2_mirror_beam_puzzle() -> void:
	# 1. Kristal Pemancar Sinar di (-6.0, 0.0, -15.8) menembak lurus ke Utara (-Z)
	_add_box(Vector3(-6.0, 1.2, -15.8), Vector3(1.55, 2.4, 1.55))
	var mist_mats := Arch.get_biome_materials("mist")
	var e_ped := MeshInstance3D.new()
	e_ped.mesh = Arch.create_world_uv_box(Vector3(1.25, 0.92, 1.25), 1.6)
	e_ped.material_override = mist_mats["trim"]
	e_ped.position = Vector3(-6.0, 0.46, -15.8)
	_vis_root.add_child(e_ped)
	Arch.build_crystal_cluster(_vis_root, Vector3(-6.0, 0.92, -15.8), 0.72, Color(0.38, 0.96, 1.0), Color(0.28, 0.42, 1.0), 15)

	# 2. Cermin A di (-6.0, 0.0, -24.0) — solusi: TIMUR (dir_index = 1)
	_mirror_a = LightMirrorScript.new()
	_mirror_a.name = "Mirror_A"
	_mirror_a.position = Vector3(-6.0, 0.0, -24.0)
	_mirror_a.set("dir_index", 2) # Awalnya menghadap Selatan (salah)
	_mirror_a.set("mirror_name", "Cermin Barat")
	_mirror_a.rotated.connect(_recalculate_light_beams)
	add_child(_mirror_a)

	# 3. Cermin B di (+6.0, 0.0, -24.0) — solusi: UTARA (dir_index = 0)
	_mirror_b = LightMirrorScript.new()
	_mirror_b.name = "Mirror_B"
	_mirror_b.position = Vector3(6.0, 0.0, -24.0)
	_mirror_b.set("dir_index", 3) # Awalnya menghadap Barat (salah)
	_mirror_b.set("mirror_name", "Cermin Timur")
	_mirror_b.rotated.connect(_recalculate_light_beams)
	add_child(_mirror_b)

	# 4. Reseptor Kristal di (+6.0, 0.0, -33.2) dengan pedestal batu oktagonal
	_add_box(Vector3(6.0, 1.2, -33.2), Vector3(1.55, 2.4, 1.55))
	var r_ped := MeshInstance3D.new()
	r_ped.mesh = Arch.create_world_uv_box(Vector3(1.35, 0.95, 1.35), 1.6)
	r_ped.material_override = mist_mats["trim"]
	r_ped.position = Vector3(6.0, 0.48, -33.2)
	_vis_root.add_child(r_ped)
	_receptor_mat = StandardMaterial3D.new()
	_receptor_mat.albedo_color = Color(0.32, 0.4, 0.56, 1.0)
	_receptor_mat.emission_enabled = true
	_receptor_mat.emission = Color(0.2, 0.78, 1.0, 1.0)
	_receptor_mat.emission_energy_multiplier = 0.5
	var rec := MeshInstance3D.new()
	var rm := SphereMesh.new()
	rm.radius = 0.52
	rm.height = 1.04
	rm.radial_segments = 16
	rm.material = _receptor_mat
	rec.mesh = rm
	rec.position = Vector3(6.0, 1.55, -33.2)
	_vis_root.add_child(rec)
	var rec_ring := MeshInstance3D.new()
	var rr := TorusMesh.new()
	rr.inner_radius = 0.62
	rr.outer_radius = 0.72
	rr.material = mist_mats["dark_iron"]
	rec_ring.mesh = rr
	rec_ring.position = Vector3(6.0, 1.55, -33.2)
	_vis_root.add_child(rec_ring)

	var r_lbl := Label3D.new()
	r_lbl.text = "RESEPTOR"
	r_lbl.position = Vector3(6.0, 2.55, -33.2)
	r_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	r_lbl.font_size = 20
	r_lbl.outline_size = 5
	r_lbl.modulate = Color(0.55, 0.94, 1.0, 0.9)
	_vis_root.add_child(r_lbl)

	# 5. Gerbang Segel Zona 2 -> Zona 3 (Z = -36.0)
	_gate_z2 = Node3D.new()
	_gate_z2.position = Vector3(0.0, 1.6, -36.0)
	add_child(_gate_z2)
	var gbody := StaticBody3D.new()
	gbody.collision_layer = 1
	gbody.collision_mask = 0
	_gate_z2_col = CollisionShape3D.new()
	var gshp := BoxShape3D.new()
	gshp.size = Vector3(6.6, 3.4, 0.9)
	_gate_z2_col.shape = gshp
	gbody.add_child(_gate_z2_col)
	_gate_z2.add_child(gbody)
	_spawn(_gate_z2, DUNGEON_PATH + "wall_gated.gltf", Vector3(0.0, -1.6, 0.0), 0.0, Vector3(1.6, 0.85, 0.9))

	# 6. Pasukan Penjaga Zona 2 (2 Crossfire Archer + 1 Patrol Shield Guard!)
	var archer := SkeletonArcherScript.new()
	archer.name = "Archer_Stage2"
	archer.max_hp = 3
	archer.aim_duration = 0.85
	archer.position = Vector3(-7.6, 0.05, -31.5)
	add_child(archer)

	var archer_e := SkeletonArcherScript.new()
	archer_e.name = "Archer_Stage2_East"
	archer_e.max_hp = 3
	archer_e.aim_duration = 0.85
	archer_e.position = Vector3(8.0, 0.05, -17.5)
	add_child(archer_e)

	Arch.spawn_dungeon_enemy(self, Vector3(0.0, 0.85, -24.0), true, 4, 2.6, 7.2)

	# Properti taktis solid di Zona 1 & Zona 2
	for pspec in [
		[DUNGEON_PATH + "barrel_large_decorated.gltf", Vector3(8.2, 0.0, 11.2), 18.0, Vector3.ONE],
		[DUNGEON_PATH + "rubble_half.gltf", Vector3(-8.8, 0.0, 11.0), 40.0, Vector3(0.45, 0.45, 0.45)],
		[DUNGEON_PATH + "crates_stacked.gltf", Vector3(8.4, 0.0, -29.0), -15.0, Vector3.ONE],
		[DUNGEON_PATH + "barrel_small_stack.gltf", Vector3(-8.6, 0.0, -18.5), 25.0, Vector3.ONE],
	]:
		var pi := _spawn(_vis_root, String(pspec[0]), pspec[1] as Vector3, float(pspec[2]), pspec[3] as Vector3)
		if pi:
			Arch.add_auto_collider(pi, _phys_root, 0.08)

	# Buat 3 segmen sinar laser tebal menyala (Pemancar->A, A->B, B->Reseptor)
	for _i in range(3):
		var b := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.16
		bm.bottom_radius = 0.16
		bm.height = 1.0
		var bmat := StandardMaterial3D.new()
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bmat.albedo_color = Color(0.35, 0.98, 1.0, 1.0)
		bm.material = bmat
		b.mesh = bm
		b.visible = false
		_vis_root.add_child(b)
		_beam_meshes.append(b)

	_recalculate_light_beams()


func _place_beam(beam: MeshInstance3D, p1: Vector3, p2: Vector3) -> void:
	var diff: Vector3 = p2 - p1
	var length: float = diff.length()
	if length < 0.1:
		beam.visible = false
		return
	beam.visible = true
	beam.position = (p1 + p2) * 0.5
	beam.scale = Vector3(1.0, length, 1.0)
	var dir_n := diff.normalized()
	if abs(dir_n.x) > 0.5:
		beam.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	else:
		beam.rotation_degrees = Vector3(90.0, 0.0, 0.0)


func _recalculate_light_beams() -> void:
	var y: float = 1.55
	var p_emit := Vector3(-6.0, y, -15.8)
	var p_a := Vector3(-6.0, y, -24.0)
	var p_b := Vector3(6.0, y, -24.0)
	var p_rec := Vector3(6.0, y, -33.2)

	# Segmen 0 selalu menyala dari Pemancar ke Cermin A
	_place_beam(_beam_meshes[0], p_emit, p_a)
	_mirror_a.call("set_lit", true)

	# Segmen 1: arah keluar dari Cermin A
	var dir_a: Vector3 = _mirror_a.call("get_out_direction") as Vector3
	var hit_b: bool = (dir_a.x > 0.5)
	if hit_b:
		_place_beam(_beam_meshes[1], p_a, p_b)
		_mirror_b.call("set_lit", true)
	else:
		_place_beam(_beam_meshes[1], p_a, p_a + dir_a * 6.5)
		_mirror_b.call("set_lit", false)
		_beam_meshes[2].visible = false
		return

	# Segmen 2: arah keluar dari Cermin B
	var dir_b: Vector3 = _mirror_b.call("get_out_direction") as Vector3
	var hit_rec: bool = (dir_b.z < -0.5)
	if hit_rec:
		_place_beam(_beam_meshes[2], p_b, p_rec)
		if _receptor_mat:
			_receptor_mat.albedo_color = Color(0.45, 1.0, 0.85, 1.0)
			_receptor_mat.emission_energy_multiplier = 3.2
		if not _gate_z2_open:
			_open_mirror_gate()
	else:
		_place_beam(_beam_meshes[2], p_b, p_b + dir_b * 6.5)


func _open_mirror_gate() -> void:
	_gate_z2_open = true
	SoundFX.play("door", -2.0)
	if _gate_z2_col:
		_gate_z2_col.set_deferred("disabled", true)
	if _gate_z2:
		var tw := create_tween()
		tw.tween_property(_gate_z2, "position:y", -3.2, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	if _player:
		_player.feedback_message.emit("Sinar Kristal terhubung penuh! Gerbang Ngarai terbuka!")
	if _cam_rig:
		_cam_rig.play_cinematic_focus(
			Vector3(0.0, 1.5, -36.0),
			Vector3(0.0, 2.8, 7.5),
			1.3,
			"GERBANG SEGEL CERMIN TERBUKA!",
			Vector3(0.3, 0.05, 0.0),
			0.16
		)


func _build_zone3_breakable_and_collectibles() -> void:
	# Batu Retak di tengah Jembatan Zona 3 (pecahkan pakai Stone Slam [2]!)
	var bw := BreakableWallScript.new()
	bw.name = "BreakableBridgeRock"
	bw.position = Vector3(0.0, 1.85, -44.2)
	bw.collision_layer = 1
	bw.collision_mask = 0
	var bcol := CollisionShape3D.new()
	bcol.name = "CollisionShape3D"
	var bshp := BoxShape3D.new()
	bshp.size = Vector3(3.6, 2.2, 1.6)
	bcol.shape = bshp
	bw.add_child(bcol)
	var bmesh := MeshInstance3D.new()
	bmesh.name = "MeshInstance3D"
	bw.add_child(bmesh)
	_spawn(bmesh, DUNGEON_PATH + "rubble_large.gltf", Vector3(0.0, -1.05, 0.0), 0.0, Vector3(0.45, 0.65, 0.48))
	add_child(bw)

	# Pasukan Zona 1 (Imp patroli dekat Kincir + Sniper lintas sungai!)
	Arch.spawn_dungeon_enemy(self, Vector3(-4.8, 0.7, 7.5), false, 3, 3.5, 10.5)
	var sniper := SkeletonArcherScript.new()
	sniper.name = "BridgeSniper_Z1"
	sniper.max_hp = 2
	sniper.aim_duration = 0.85
	sniper.position = Vector3(-7.2, 0.05, -14.2)
	add_child(sniper)

	# Jebakan Duri berirama di Jembatan Ngarai Zona 3 + Mimic penjaga Star Piece!
	for sp_spec in [[Vector3(0.0, 0.8, -41.8), 0.0], [Vector3(0.0, 0.8, -47.0), 1.6]]:
		var trap := SpikeTrapScript.new()
		trap.position = sp_spec[0] as Vector3
		trap.set("cycle_offset", float(sp_spec[1]))
		add_child(trap)

	var mimic := TreasureMimicScript.new()
	mimic.name = "BridgeMimic_Z3"
	mimic.position = Vector3(2.8, 0.85, -47.8)
	add_child(mimic)

	# 1 HeartDrop di pojok barat daya Arena Boss untuk pemulihan yang adil
	var hd := HeartDropScript.new()
	hd.position = Vector3(-9.2, 1.2, -54.0)
	add_child(hd)

	# 3 Star Pieces tersembunyi di Stage 1-2
	var star_specs: Array = [
		[Vector3(8.2, 0.95, 7.5), "Star Piece Hutan Hujan"],
		[Vector3(8.5, 0.95, -16.5), "Star Piece Cermin Timur"],
		[Vector3(-3.0, 1.65, -48.2), "Star Piece Jembatan Ngarai"],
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

	# 14 Koin Emas di sepanjang Hutan Kabut
	var c_pts: Array[Vector3] = [
		Vector3(0.0, 0.7, 9.5), Vector3(0.0, 0.7, 5.5), Vector3(-5.2, 0.7, 8.0),
		Vector3(0.0, 0.7, -5.0), Vector3(0.0, 0.7, -9.0),
		Vector3(0.0, 0.7, -18.0), Vector3(0.0, 0.7, -24.0), Vector3(0.0, 0.7, -30.0),
		Vector3(-8.2, 0.7, -24.0), Vector3(8.2, 0.7, -24.0),
		Vector3(0.0, 1.5, -41.5), Vector3(0.0, 1.5, -47.5),
		Vector3(-6.0, 1.5, -54.0), Vector3(6.0, 1.5, -54.0),
	]
	for cp in c_pts:
		var coin := GoldCoinScript.new()
		coin.position = cp
		coin.collected.connect(_on_coin_collected)
		add_child(coin)


func _build_zone4_dread_knight_arena() -> void:
	# 4 Pilar Batu Kuno tempat memancing serudukan Iron Dread Knight!
	var pillars: Array[Vector3] = [
		Vector3(-5.8, 0.8, -58.0),
		Vector3(5.8, 0.8, -58.0),
		Vector3(-5.8, 0.8, -68.0),
		Vector3(5.8, 0.8, -68.0),
	]
	for pp in pillars:
		Arch.build_stone_pillar(_vis_root, _phys_root, pp, 4.8, 0.72, "mist", true)

	# Boss Stage 1-2: IRON DREAD KNIGHT!
	_boss = IronDreadKnightScript.new()
	_boss.name = "IronDreadKnight"
	_boss.position = Vector3(0.0, 0.9, -64.5)
	_boss.set("pillar_positions", pillars)
	_boss.boss_activated.connect(_on_boss_activated)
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

	# Peti Harta Emas Stage 1-2 di Utara Arena (0.0, 0.8, -73.0)
	_chest = TreasureChestScript.new()
	_chest.name = "TreasureChest_Stage2"
	_chest.position = Vector3(0.0, 0.8, -73.0)
	_chest.collision_layer = 8
	_chest.collision_mask = 2
	var ccol := CollisionShape3D.new()
	var csph := SphereShape3D.new()
	csph.radius = 1.6
	ccol.shape = csph
	ccol.position.y = 0.6
	_chest.add_child(ccol)
	var lid := Node3D.new()
	lid.name = "LidPivot"
	_chest.add_child(lid)
	var cry := MeshInstance3D.new()
	cry.name = "CrystalMesh"
	var cm := SphereMesh.new()
	cm.radius = 0.34
	cm.height = 0.85
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.35, 0.98, 0.65, 1.0)
	cmat.emission_enabled = true
	cmat.emission = Color(0.28, 0.95, 0.58, 1.0)
	cmat.emission_energy_multiplier = 2.4
	cm.material = cmat
	cry.mesh = cm
	cry.position.y = 0.75
	_chest.add_child(cry)
	var aura := MeshInstance3D.new()
	aura.name = "LockAura"
	var am := SphereMesh.new()
	am.radius = 1.1
	am.height = 2.2
	var amat := StandardMaterial3D.new()
	amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	amat.albedo_color = Color(1.0, 0.32, 0.32, 0.25)
	am.material = amat
	aura.mesh = am
	aura.position.y = 0.75
	_chest.add_child(aura)
	var ch_vis := _spawn(_chest, DUNGEON_PATH + "chest_gold.gltf", Vector3(0.0, 0.16, 0.0), 0.0, Vector3(1.15, 1.15, 1.15))
	_chest.chest_opened.connect(_on_chest_opened)
	add_child(_chest)
	if ch_vis:
		Arch.add_auto_collider(ch_vis, _phys_root, 0.08)


func _setup_rain_weather() -> void:
	_rain_particles = GPUParticles3D.new()
	_rain_particles.name = "MistForestRain"
	_rain_particles.amount = 340
	_rain_particles.lifetime = 0.95
	_rain_particles.visibility_aabb = AABB(Vector3(-25, -18, -25), Vector3(50, 24, 50))

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(18.0, 1.0, 18.0)
	proc.direction = Vector3(-0.12, -1.0, 0.06)
	proc.spread = 3.0
	proc.initial_velocity_min = 18.0
	proc.initial_velocity_max = 22.0
	proc.gravity = Vector3(0.0, -6.0, 0.0)
	_rain_particles.process_material = proc

	var drop := BoxMesh.new()
	drop.size = Vector3(0.025, 0.65, 0.025)
	var dmat := StandardMaterial3D.new()
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.albedo_color = Color(0.72, 0.88, 1.0, 0.42)
	drop.material = dmat
	_rain_particles.draw_pass_1 = drop
	add_child(_rain_particles)


func _start_dread_knight_encounter() -> void:
	_boss_started = true
	SoundFX.set_bgm_mode("boss")
	if _boss and _boss.has_method("activate_boss"):
		_boss.call("activate_boss")
	if _cam_rig and _boss and is_instance_valid(_boss):
		await _cam_rig.play_cinematic_focus(
			(_boss as Node3D).global_position + Vector3(0.0, 1.6, 0.0),
			Vector3(2.2, 1.6, 7.2),
			1.75,
			"BOSS STAGE 1-2  •  IRON DREAD KNIGHT",
			Vector3(-0.7, 0.1, -0.2),
			0.26
		)
		if is_instance_valid(self) and is_instance_valid(_hud) and _hud.has_method("start_dialogue"):
			var banter: Array[Dictionary] = [
				{"speaker": "Iron Dread Knight", "color": Color(1.0, 0.45, 0.35), "text": "KLANG! Armor besiku tak tertembus! Bersiaplah menerima Serudukan Ksatria!"},
				{"speaker": "Pip", "color": Color(0.35, 0.96, 0.92), "text": "Bloop! (Pilar batu besar di arena ini kelihatannya keras sekali kalau ditabrak...)"},
			]
			_hud.call("start_dialogue", banter, _player)


func _on_boss_activated(bname: String, hp: int, mhp: int) -> void:
	if _hud and _hud.has_method("show_boss_bar"):
		_hud.call("show_boss_bar", bname, hp, mhp)


func _on_boss_defeated() -> void:
	SoundFX.set_bgm_mode("explore")
	if _chest and _chest.has_method("unlock_chest"):
		_chest.call("unlock_chest")
	await get_tree().create_timer(0.95).timeout
	if is_instance_valid(self) and _cam_rig and _chest and is_instance_valid(_chest):
		_cam_rig.play_cinematic_focus(
			(_chest as Node3D).global_position + Vector3(0.0, 0.75, 0.0),
			Vector3(1.5, 1.85, 4.9),
			1.25,
			"PETI HARTA HUTAN KABUT TERBUKA!",
			Vector3(-0.35, 0.06, 0.0),
			0.12
		)


func _on_star_collected(_piece: Node) -> void:
	_stars_collected += 1
	if _hud and _hud.has_method("update_stars"):
		_hud.call("update_stars", _stars_collected, _stars_total)


func _on_coin_collected(amount: int) -> void:
	_coins_collected += amount


func _on_chest_opened() -> void:
	_is_cleared = true
	var was_s3_unlocked: bool = SaveData.is_stage3_unlocked()
	var hp_left: int = _player.current_hp if _player else 5
	var rank: String = SaveData.compute_rank(_stars_collected, _stars_total, _coins_collected, _elapsed_time, hp_left, false)
	var new_achs: Array[String] = SaveData.record_stage2_clear(45)
	if not was_s3_unlocked and _player:
		_player.feedback_message.emit("★ PORTAL STAGE 1-3 (Benteng Kristal Beku) kini TERBUKA di Desa Eldergrove!")
	if _hud and _hud.has_method("show_stage_clear"):
		_hud.call("show_stage_clear", _stars_collected, _stars_total, _coins_collected, _elapsed_time, rank, false, false)
	if not new_achs.is_empty() and _hud and _hud.has_method("show_achievement_toast"):
		_hud.call("show_achievement_toast", new_achs[0])
