extends Node3D
class_name KayKitDungeonBuilder

const SkelAnimatorScript = preload("res://scripts/enemies/kaykit_skeleton_animator.gd")
const Arch = preload("res://scripts/levels/stylized_architecture.gd")
const GoldCoinScript = preload("res://scripts/interactables/gold_coin.gd")
const SkeletonArcherScript = preload("res://scripts/enemies/skeleton_archer.gd")
const TreasureMimicScript = preload("res://scripts/enemies/treasure_mimic.gd")

## Guardian Tales 3D — 5-Zone Spacious Spooky Multi-Elevation Dungeon Builder.
## - Dinding tinggi 5.6m + ambang pintu atas + plafon batas terbang (anti-skip & anti-intip)
## - Lantai rapat tanpa lubang (overlap di bawah tembok) + tanjakan flush 100% mulus
## - Jeruji besi murni tanpa tembok bawah di Zona 1
## - 5 Zona variatif & luas: Gerbang Angin, Kripta Api+Timbangan, Lorong Pacu Waktu, Arena Tengkorak, Altar Boss!

const DUNGEON_PATH := "res://assets/models/kaykit_dungeon/"
const FOREST_PATH := "res://assets/models/kaykit_forest/"
const SKELETON_PATH := "res://assets/models/kaykit_skeletons/"
const VILLAGE_PATH := "res://assets/models/medieval_village/"

var _cache: Dictionary = {}
var _torch_lights: Array[OmniLight3D] = []
var _torch_flames: Array[MeshInstance3D] = []
var _arcane_lights: Array[OmniLight3D] = []
var _time: float = 0.0
var _rng := RandomNumberGenerator.new()

var _phys_root: Node3D = null
var _vis_root: Node3D = null


func _ready() -> void:
	_rng.seed = 20261216
	var root := get_parent()
	if root == null:
		return

	_phys_root = Node3D.new()
	_phys_root.name = "GeneratedPhysics"
	add_child(_phys_root)

	_vis_root = Node3D.new()
	_vis_root.name = "GeneratedVisuals"
	add_child(_vis_root)

	_build_spooky_midnight_forest()
	_build_watertight_floors_and_flush_ramps()
	_build_medieval_village_prologue()
	_build_five_zone_walls_and_corridors()
	_build_interior_puzzles_and_cover()
	_build_spooky_decorations()
	_build_dramatic_torches_and_braziers()
	_build_floating_embers()
	_build_gold_coins()
	_build_expansion_enemies(root)
	_upgrade_gameplay_props(root)
	_upgrade_enemies_and_boss(root)
	Arch.unify_asset_materials(_vis_root, "ruins")


func _process(delta: float) -> void:
	_time += delta
	for i in range(_torch_lights.size()):
		var flicker: float = sin(_time * 7.8 + float(i) * 1.9) * 0.25 + sin(_time * 14.5 + float(i) * 3.1) * 0.12
		_torch_lights[i].light_energy = 2.6 + flicker
		if i < _torch_flames.size():
			var s: float = 1.0 + flicker * 0.35
			_torch_flames[i].scale = Vector3(s, 1.0 + flicker * 0.75, s)

	for j in range(_arcane_lights.size()):
		var pulse: float = sin(_time * 2.4 + float(j) * 1.3) * 0.35
		_arcane_lights[j].light_energy = 1.95 + pulse


# ==============================================================================
# HELPER FISIKA & VISUAL KAYKIT
# ==============================================================================

func _load_scene(full_path: String) -> PackedScene:
	if _cache.has(full_path):
		return _cache[full_path] as PackedScene
	if ResourceLoader.exists(full_path):
		var res := load(full_path) as PackedScene
		_cache[full_path] = res
		return res
	return null


func _spawn(parent: Node, full_path: String, pos: Vector3, rot_deg_y: float = 0.0, scl: Vector3 = Vector3.ONE) -> Node3D:
	var scene := _load_scene(full_path)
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


func _add_box_collider(pos: Vector3, size: Vector3, rot_deg_x: float = 0.0, layer: int = 1, rot_deg_y: float = 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.position = pos
	body.rotation_degrees = Vector3(rot_deg_x, rot_deg_y, 0.0)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	_phys_root.add_child(body)
	return body


func _spawn_solid(parent: Node, full_path: String, pos: Vector3, rot_deg_y: float, scl: Vector3, _col_size: Vector3) -> Node3D:
	var inst := _spawn(parent, full_path, pos, rot_deg_y, scl)
	if inst:
		Arch.add_auto_collider(inst, _phys_root, 0.08)
	return inst


func _add_wall_segment(p1: Vector3, p2: Vector3, base_y: float, height: float = 5.6, style: String = "normal") -> void:
	# Tembok batu prosedural berlapis (world-UV, pilaster, plinth, cornice & siluet merlon/battlement)
	Arch.build_masonry_wall(_vis_root, _phys_root, p1, p2, base_y, height, "ruins", style, 0.95, true)


func _add_doorway_overhead(door_z: float, floor_y: float) -> void:
	# Gerbang lengkung batu gotik solid (mencegah Wisp terbang melewati atas pintu terkunci!)
	Arch.build_doorway_arch(_vis_root, _phys_root, Vector3(0.0, floor_y, door_z), 0.0, 4.4, 3.1, 6.0, "ruins", true)


func _add_flush_ramp(center_x: float, z_start: float, y_start: float, z_end: float, y_end: float, width: float) -> void:
	# Tanjakan matematis 100% rata (flush) dengan lantai bawah di z_start dan lantai atas di z_end!
	var dz: float = z_start - z_end
	var dy: float = y_end - y_start
	var slope_len: float = sqrt(dz * dz + dy * dy)
	var theta: float = atan2(dy, dz)
	var thickness: float = 0.34

	var mid_z: float = (z_start + z_end) * 0.5
	var mid_y: float = (y_start + y_end) * 0.5
	# Geser pusat kotak mundur sepanjang -normal permukaan agar permukaan ATAS tepat di garis tangga!
	var center_y: float = mid_y - (thickness * 0.5) * cos(theta)
	var center_z: float = mid_z - (thickness * 0.5) * sin(theta)

	_add_box_collider(
		Vector3(center_x, center_y, center_z),
		Vector3(width, thickness, slope_len + 0.16),
		rad_to_deg(theta),
		1
	)


# ==============================================================================
# 1. HUTAN MALAM BERKABUT DI LUAR RERUNTUHAN
# ==============================================================================

func _build_spooky_midnight_forest() -> void:
	var forest := Node3D.new()
	forest.name = "SpookyMidnightForest"
	_vis_root.add_child(forest)

	# Medan bukit hutan malam berpahat dengan triplanar shader (nol bidang datar!)
	var flat_zones: Array[Rect2] = [Rect2(-16.0, -124.0, 32.0, 166.0)]
	Arch.build_sculpted_outer_terrain(forest, _phys_root, "ruins", flat_zones, -35.0, 260.0, 290.0, -0.08, 10.5, true)

	# Hamparan tanah & batu 3D (skirt) mengelilingi pagar Desa Prolog & dinding luar Dungeon agar transisi mulus tanpa tepi kosong!
	var dirt_tiles: Array[String] = [
		DUNGEON_PATH + "floor_dirt_large.gltf",
		DUNGEON_PATH + "floor_dirt_large_rocky.gltf",
	]
	for dx in [-19.0, -13.0, 13.0, 19.0]:
		for dz in [12.0, 18.0, 24.0, 30.0, 36.0, 42.0]:
			var dtile: String = dirt_tiles[_rng.randi() % dirt_tiles.size()]
			var rot_y: float = float(_rng.randi() % 4) * 90.0
			_spawn(forest, dtile, Vector3(dx, -0.05, dz), rot_y, Vector3(1.6, 1.0, 1.6))
	for sx in [-9.0, -3.0, 3.0, 9.0]:
		for sz in [36.5, 42.5]:
			var dtile_s: String = dirt_tiles[_rng.randi() % dirt_tiles.size()]
			var rot_s: float = float(_rng.randi() % 4) * 90.0
			_spawn(forest, dtile_s, Vector3(sx, -0.05, sz), rot_s, Vector3(1.6, 1.0, 1.6))
	# Hamparan tanah berbatu di luar jendela-jendela dinding Dungeon (Zona 1..5)
	for dz_out in range(6, -124, -6):
		var out_x: float = 17.0 if (dz_out <= -16 and dz_out >= -44) else 14.5
		for side_d in [-1.0, 1.0]:
			var dtile_d: String = dirt_tiles[_rng.randi() % dirt_tiles.size()]
			var rot_d: float = float(_rng.randi() % 4) * 90.0
			_spawn(forest, dtile_d, Vector3(side_d * out_x, -0.05, float(dz_out)), rot_d, Vector3(1.6, 1.0, 1.6))

	# Cahaya bulan lembut di sisi hutan sekitar desa agar tanah, batu, & semak hutan jelas terlihat
	for moon_pos in [Vector3(-18.0, 7.5, 24.0), Vector3(18.0, 7.5, 24.0), Vector3(0.0, 7.5, 42.0)]:
		var ml := OmniLight3D.new()
		ml.position = moon_pos
		ml.light_color = Color(0.38, 0.52, 0.78, 1.0)
		ml.light_energy = 1.25
		ml.omni_range = 28.0
		forest.add_child(ml)

	var spooky_trees: Array[String] = [
		FOREST_PATH + "Tree_Bare_1_A_Color1.gltf",
		FOREST_PATH + "Tree_Bare_2_A_Color1.gltf",
		FOREST_PATH + "Tree_Bare_2_B_Color1.gltf",
		FOREST_PATH + "Tree_2_A_Color1.gltf",
		FOREST_PATH + "Tree_4_A_Color1.gltf",
	]
	var rocks: Array[String] = [
		FOREST_PATH + "Rock_1_A_Color1.gltf",
		FOREST_PATH + "Rock_2_A_Color1.gltf",
		FOREST_PATH + "Rock_3_A_Color1.gltf",
	]
	var bushes: Array[String] = [
		FOREST_PATH + "Bush_1_A_Color1.gltf",
		FOREST_PATH + "Bush_2_A_Color1.gltf",
		FOREST_PATH + "Bush_3_A_Color1.gltf",
	]
	var grasses: Array[String] = [
		FOREST_PATH + "Grass_1_A_Color1.gltf",
		FOREST_PATH + "Grass_1_B_Color1.gltf",
	]

	# Hutan kiri & kanan membentang penuh dari selatan Desa Prolog (+42) sampai belakang Altar Boss (-128)
	for z_step in range(42, -128, -6):
		for side in [-1.0, 1.0]:
			var min_x: float = 15.5
			if z_step <= -16 and z_step >= -44:
				min_x = 17.0
			elif z_step < 10:
				min_x = 14.5
			for layer in range(2):
				var x_pos: float = side * (min_x + float(layer) * 6.5 + _rng.randf_range(-1.0, 2.2))
				var z_pos: float = float(z_step) + _rng.randf_range(-2.0, 2.0)
				var s: float = _rng.randf_range(1.4, 2.3)
				var model: String = spooky_trees[_rng.randi() % spooky_trees.size()]
				_spawn(forest, model, Vector3(x_pos, -0.08, z_pos), _rng.randf_range(0.0, 360.0), Vector3(s, s, s))

			var rx: float = side * (min_x - 1.2 + _rng.randf_range(0.0, 3.8))
			var rs: float = _rng.randf_range(1.5, 2.8)
			_spawn(forest, rocks[_rng.randi() % rocks.size()], Vector3(rx, -0.08, float(z_step)), _rng.randf_range(0.0, 360.0), Vector3(rs, rs, rs))

			# Semak & rumput di permukaan tanah hutan dekat pagar/dinding luar
			var bx: float = side * (min_x - 2.4 + _rng.randf_range(-0.6, 2.5))
			var bs: float = _rng.randf_range(1.3, 2.1)
			_spawn(forest, bushes[_rng.randi() % bushes.size()], Vector3(bx, -0.08, float(z_step) + 1.5), _rng.randf_range(0.0, 360.0), Vector3(bs, bs, bs))
			var gx: float = side * (min_x - 2.8 + _rng.randf_range(-0.5, 3.5))
			var gs: float = _rng.randf_range(1.8, 2.8)
			_spawn(forest, grasses[_rng.randi() % grasses.size()], Vector3(gx, -0.08, float(z_step) - 1.5), _rng.randf_range(0.0, 360.0), Vector3(gs, gs, gs))

	# Barisan hutan penutup di belakang Selatan Desa Prolog (+39, +45, +52) & Utara Altar Boss (-123, -129)
	for x_step in range(-28, 30, 6):
		for z_cap in [39.0, 45.0, 52.0, -123.0, -129.0]:
			var s: float = _rng.randf_range(1.5, 2.4)
			var jx: float = float(x_step) + _rng.randf_range(-1.2, 1.2)
			_spawn(forest, spooky_trees[_rng.randi() % spooky_trees.size()], Vector3(jx, -0.08, z_cap), _rng.randf_range(0.0, 360.0), Vector3(s, s, s))
			if z_cap == 39.0:
				var bs_cap: float = _rng.randf_range(1.4, 2.2)
				_spawn(forest, bushes[_rng.randi() % bushes.size()], Vector3(jx + 1.4, -0.08, 36.8), _rng.randf_range(0.0, 360.0), Vector3(bs_cap, bs_cap, bs_cap))
				var gs_cap: float = _rng.randf_range(1.8, 2.8)
				_spawn(forest, grasses[_rng.randi() % grasses.size()], Vector3(jx - 1.2, -0.08, 36.2), _rng.randf_range(0.0, 360.0), Vector3(gs_cap, gs_cap, gs_cap))


# ==============================================================================
# 2. LANTAI RAPAT (TANPA LUBANG!) & TANJAKAN FLUSH 100% MULUS
# ==============================================================================

func _build_watertight_floors_and_flush_ramps() -> void:
	# --- FISIKA LANTAI (overlap +3m di bawah tembok agar nol celah jatuh!) ---
	# 1. Zona 0 Desa Prolog + Zona 1 + Lorong 1->2 + Zona 2 Bawah (Y = 0.0, Z: +36.0 .. -32.0)
	_add_box_collider(Vector3(0.0, -0.5, 2.0), Vector3(34.0, 1.0, 68.0))
	# 2. Tanjakan Lebar Zona 2 menuju Altar Api+Saklar (Z: -32.0 -> -34.4, Y: 0.0 -> 0.6, lebar 16m!)
	_add_flush_ramp(0.0, -32.0, 0.0, -34.4, 0.6, 16.0)
	# Sisi kiri & kanan tanjakan Zona 2 (dinding penahan solid agar tidak ada celah!)
	_add_box_collider(Vector3(-11.0, 0.3, -33.2), Vector3(6.2, 0.6, 2.6))
	_add_box_collider(Vector3(11.0, 0.3, -33.2), Vector3(6.2, 0.6, 2.6))
	# 3. Zona 2 Altar Atas + Lorong 2->3 + Zona 3 Pacu Waktu + Zona 4 Arena (Y = 0.6, Z: -34.4 .. -90.0)
	_add_box_collider(Vector3(0.0, 0.1, -62.2), Vector3(34.0, 1.0, 55.6))
	# 4. Tangga Megah 4->5 (Z: -90.0 -> -95.2, Y: 0.6 -> 2.2, lebar 7.6m, sudut landai 17 derajat!)
	_add_flush_ramp(0.0, -90.0, 0.6, -95.2, 2.2, 7.6)
	# 5. Zona 5 Altar Tertinggi Archmage (Y = 2.2, Z: -95.2 .. -120.0)
	_add_box_collider(Vector3(0.0, 1.7, -107.6), Vector3(30.0, 1.0, 24.8))

	# Plafon transparan pembatas terbang di Zona 1 (Y = 4.2) agar Wisp tidak bisa terbang jauh ke langit!
	_add_box_collider(Vector3(0.0, 4.45, -2.0), Vector3(22.0, 0.5, 25.0))

	# --- VISUAL UBIN MODULAR KAYKIT ---
	_tile_rect(-10.0, 10.0, -14.0, 10.0, 0.0, "ruin")      # Zona 1
	_tile_rect(-4.0, 4.0, -18.0, -14.0, 0.0, "stone")      # Lorong 1->2
	_tile_rect(-14.0, 14.0, -32.0, -18.0, 0.0, "crypt")    # Zona 2 Bawah
	_tile_rect(-14.0, 14.0, -42.0, -34.4, 0.6, "stone")    # Zona 2 Altar Atas
	# Visual Tangga Lebar Zona 2 (Y = 0 -> 0.6, Z: -32.0 -> -34.4)
	_spawn(_vis_root, DUNGEON_PATH + "stairs_wide.gltf", Vector3(-4.0, 0.0, -34.4), 0.0, Vector3(1.15, 0.15, 0.6))
	_spawn(_vis_root, DUNGEON_PATH + "stairs_wide.gltf", Vector3(4.0, 0.0, -34.4), 0.0, Vector3(1.15, 0.15, 0.6))
	_spawn(_vis_root, DUNGEON_PATH + "floor_foundation_allsides.gltf", Vector3(-11.0, -1.4, -33.2), 0.0, Vector3(2.8, 1.0, 1.1))
	_spawn(_vis_root, DUNGEON_PATH + "floor_foundation_allsides.gltf", Vector3(11.0, -1.4, -33.2), 0.0, Vector3(2.8, 1.0, 1.1))

	_tile_rect(-4.0, 4.0, -46.0, -42.0, 0.6, "stone")      # Lorong 2->3
	_tile_rect(-10.0, 10.0, -68.0, -46.0, 0.6, "gauntlet") # Zona 3 Pacu Waktu
	_tile_rect(-12.0, 12.0, -90.0, -68.0, 0.6, "arena")    # Zona 4 Pelataran Penjaga

	# Visual Tangga Megah 4->5 (Y = 0.6 -> 2.2, Z: -90.0 -> -95.2)
	_spawn(_vis_root, DUNGEON_PATH + "stairs_wide.gltf", Vector3(0.0, 0.6, -95.2), 0.0, Vector3(1.06, 0.40, 1.3))

	_tile_rect(-12.0, 12.0, -117.2, -95.2, 2.2, "sanctum") # Zona 5 Altar Archmage
	# Pondasi batu tebal di bawah Altar Boss agar terlihat megah dari samping/bawah
	for fx in [-10.0, -6.0, 0.0, 6.0, 10.0]:
		_spawn(_vis_root, DUNGEON_PATH + "floor_foundation_allsides.gltf", Vector3(fx, 0.2, -95.6), 0.0, Vector3(2.0, 1.0, 0.9))


# ==============================================================================
# 2B. ZONA 0: AREA PROLOG DESA TERKUTUK (MEDIEVAL VILLAGE MEGAKIT)
# ==============================================================================

func _build_medieval_village_prologue() -> void:
	var v_root := Node3D.new()
	v_root.name = "PrologueMedievalVillage"
	_vis_root.add_child(v_root)

	# Lantai jalan berbatu desa (Z: +10 .. +34, X: -10 .. +10) memakai Floor_UnevenBrick & Floor_Brick (2m x 2m -> skala 2 = 4m)
	var x: float = -8.0
	while x <= 8.1:
		var z: float = 32.0
		while z >= 12.0:
			var tile_path := VILLAGE_PATH + ("Floor_Brick.gltf" if abs(x) < 2.5 else "Floor_UnevenBrick.gltf")
			_spawn(v_root, tile_path, Vector3(x, 0.01, z), 0.0, Vector3(2.0, 1.0, 2.0))
			z -= 4.0
		x += 4.0

	# Dua Pondok Medieval di sisi Barat (-9.2, 23.0) & Timur (+9.2, 23.0) dengan atap genteng & cerobong
	_build_village_cottage(v_root, Vector3(-9.2, 0.0, 23.0), 90.0)
	_build_village_cottage(v_root, Vector3(9.2, 0.0, 23.0), -90.0)

	# Pagar kayu & pagar besi membatasi alun-alun desa secara rapat (Barat, Timur, & Selatan Z=+34)
	_add_box_collider(Vector3(0.0, 1.5, 34.2), Vector3(24.0, 3.0, 1.0))
	_add_box_collider(Vector3(-11.2, 1.5, 22.0), Vector3(1.0, 3.0, 25.0))
	_add_box_collider(Vector3(11.2, 1.5, 22.0), Vector3(1.0, 3.0, 25.0))

	for fx in [-9.0, -7.0, -5.0, -3.0, -1.0, 1.0, 3.0, 5.0, 7.0, 9.0]:
		var f_model := VILLAGE_PATH + ("Prop_MetalFence_Ornament.gltf" if abs(fx) < 3.5 else "Prop_WoodenFence_Single.gltf")
		_spawn(v_root, f_model, Vector3(fx, 0.0, 33.6), 0.0, Vector3(1.05, 1.25, 1.05))

	for fz in [13.0, 15.0, 17.0, 29.0, 31.0, 33.0]:
		_spawn(v_root, VILLAGE_PATH + "Prop_WoodenFence_Single.gltf", Vector3(-10.6, 0.0, fz), 90.0, Vector3(1.05, 1.25, 1.05))
		_spawn(v_root, VILLAGE_PATH + "Prop_WoodenFence_Single.gltf", Vector3(10.6, 0.0, fz), -90.0, Vector3(1.05, 1.25, 1.05))

	# Properti suasana desa: gerobak kayu medieval, peti, tong, & tanaman rambat (SEMUA BERSIFAT SOLID!)
	_spawn_solid(v_root, VILLAGE_PATH + "Prop_Wagon.gltf", Vector3(-5.2, 0.0, 29.2), 18.0, Vector3(0.95, 0.95, 0.95), Vector3(2.0, 1.6, 3.3))
	_spawn_solid(v_root, VILLAGE_PATH + "Prop_Crate.gltf", Vector3(5.6, 0.0, 28.8), 25.0, Vector3(1.1, 1.1, 1.1), Vector3(1.1, 1.1, 1.1))
	_spawn_solid(v_root, VILLAGE_PATH + "Prop_Crate.gltf", Vector3(6.6, 0.0, 29.5), -10.0, Vector3(0.9, 0.9, 0.9), Vector3(0.95, 0.95, 0.95))
	_spawn_solid(v_root, DUNGEON_PATH + "barrel_large_decorated.gltf", Vector3(-4.2, 0.0, 16.5), 10.0, Vector3.ONE, Vector3(1.2, 1.4, 1.2))
	_spawn_solid(v_root, DUNGEON_PATH + "crates_stacked.gltf", Vector3(5.8, 0.0, 15.8), -20.0, Vector3.ONE, Vector3(1.85, 1.8, 1.85))

	# Lentera / Obor menyambut jalan desa menuju gerbang reruntuhan (tiang solid tidak bisa ditembus)
	for lz in [29.0, 19.0, 11.2]:
		for side in [-1.0, 1.0]:
			var lpos := Vector3(side * 4.2, 2.2, lz)
			var l := OmniLight3D.new()
			l.position = lpos
			l.light_color = Color(1.0, 0.68, 0.28, 1.0)
			l.light_energy = 2.2
			l.omni_range = 10.0
			v_root.add_child(l)
			_torch_lights.append(l)

			var post := _spawn_solid(v_root, DUNGEON_PATH + "pillar_decorated.gltf", Vector3(side * 4.5, 0.0, lz), 0.0, Vector3(0.32, 0.62, 0.32), Vector3(0.68, 2.6, 0.68))
			if post:
				_spawn(v_root, DUNGEON_PATH + "candle_triple.gltf", Vector3(side * 4.5, 2.45, lz), 0.0, Vector3(0.9, 0.9, 0.9))

	# Semak & rumput desa di tepi halaman batu dekat rumah
	for vdeco in [Vector3(-7.6, 0.0, 14.5), Vector3(7.6, 0.0, 14.5), Vector3(-8.2, 0.0, 31.8), Vector3(8.2, 0.0, 31.8)]:
		_spawn(v_root, FOREST_PATH + "Grass_1_A_Color1.gltf", vdeco, _rng.randf_range(0.0, 360.0), Vector3(2.0, 2.0, 2.0))


func _build_village_cottage(parent: Node3D, center: Vector3, facing_deg_y: float) -> void:
	var cottage := Node3D.new()
	cottage.position = center
	cottage.rotation_degrees.y = facing_deg_y
	parent.add_child(cottage)

	# Collider solid untuk rumah 5.0m x 5.0m
	_add_box_collider(center + Vector3(0.0, 2.4, 0.0), Vector3(5.0, 4.8, 5.0))

	# 4 Dinding (Depan berpintu + 3 sisi dinding plester kayu medieval)
	_spawn(cottage, VILLAGE_PATH + "Wall_Plaster_Door_Round.gltf", Vector3(-1.0, 0.0, 2.0), 0.0)
	_spawn(cottage, VILLAGE_PATH + "Wall_Plaster_Straight_Base.gltf", Vector3(1.0, 0.0, 2.0), 0.0)
	_spawn(cottage, VILLAGE_PATH + "DoorFrame_Round_WoodDark.gltf", Vector3(-1.0, 0.0, 2.02), 0.0)
	_spawn(cottage, VILLAGE_PATH + "Door_1_Round.gltf", Vector3(-1.515, 0.0, 2.02), 0.0)

	_spawn(cottage, VILLAGE_PATH + "Wall_Plaster_Straight_Base.gltf", Vector3(-1.0, 0.0, -2.0), 180.0)
	_spawn(cottage, VILLAGE_PATH + "Wall_Plaster_Straight_Base.gltf", Vector3(1.0, 0.0, -2.0), 180.0)
	_spawn(cottage, VILLAGE_PATH + "Wall_Plaster_Straight_Base.gltf", Vector3(-2.0, 0.0, -1.0), -90.0)
	_spawn(cottage, VILLAGE_PATH + "Wall_Plaster_Straight_Base.gltf", Vector3(-2.0, 0.0, 1.0), -90.0)
	_spawn(cottage, VILLAGE_PATH + "Wall_Plaster_Straight_Base.gltf", Vector3(2.0, 0.0, -1.0), 90.0)
	_spawn(cottage, VILLAGE_PATH + "Wall_Plaster_Straight_Base.gltf", Vector3(2.0, 0.0, 1.0), 90.0)

	# Atap genteng bundar 4x4 + Cerobong + Tanaman Rambat
	_spawn(cottage, VILLAGE_PATH + "Roof_RoundTiles_4x4.gltf", Vector3(0.0, 3.05, 0.0), 0.0, Vector3(0.95, 0.95, 0.95))
	_spawn(cottage, VILLAGE_PATH + "Prop_Chimney.gltf", Vector3(1.1, 3.4, -0.8), 0.0, Vector3(1.0, 1.0, 1.0))
	_spawn(cottage, VILLAGE_PATH + "Prop_Vine1.gltf", Vector3(1.1, 1.2, 2.15), 0.0, Vector3(1.0, 1.0, 1.0))


func _tile_rect(x_min: float, x_max: float, z_min: float, z_max: float, floor_y: float, theme: String) -> void:
	var x: float = x_min + 2.0
	while x < x_max + 0.1:
		var z: float = z_max - 2.0
		while z > z_min - 0.1:
			var tile := DUNGEON_PATH + "floor_tile_large.gltf"
			if theme == "ruin":
				if abs(x) > 5.5 and _rng.randf() < 0.45:
					tile = DUNGEON_PATH + "floor_dirt_large_rocky.gltf"
			elif theme == "crypt":
				if abs(x) > 8.5:
					tile = DUNGEON_PATH + "floor_dirt_large.gltf"
			elif theme == "gauntlet":
				if abs(x) < 2.5:
					tile = DUNGEON_PATH + "floor_wood_large.gltf"
			elif theme == "arena":
				if abs(x) > 8.0:
					tile = DUNGEON_PATH + "floor_dirt_large_rocky.gltf"
			elif theme == "sanctum":
				if abs(x) < 2.5:
					tile = DUNGEON_PATH + "floor_wood_large.gltf"

			var rot_y: float = float(_rng.randi() % 4) * 90.0 if abs(x) > 2.5 else 0.0
			_spawn(_vis_root, tile, Vector3(x, floor_y - 0.04, z), rot_y)
			z -= 4.0
		x += 4.0


# ==============================================================================
# 3. DINDING TINGGI (5.6m) & KORIDOR 5 ZONA VARIATIF
# ==============================================================================

func _build_five_zone_walls_and_corridors() -> void:
	# --- ZONA 1: GERBANG RERUNTUHAN ANGIN (X: -10..+10, Z: +10..-14, Y=0) ---
	# Gerbang masuk terbuka 4.6m dari Desa Prolog (Zona 0) menuju Reruntuhan (Zona 1)
	_add_wall_segment(Vector3(-10.0, 0, 10.0), Vector3(-2.3, 0, 10.0), 0.0, 5.2, "ruined")
	_add_wall_segment(Vector3(2.3, 0, 10.0), Vector3(10.0, 0, 10.0), 0.0, 5.2, "ruined")
	_add_doorway_overhead(10.0, 0.0)
	_add_wall_segment(Vector3(-10.0, 0, 10.0), Vector3(-10.0, 0, -14.0), 0.0, 5.6, "varied")
	_add_wall_segment(Vector3(10.0, 0, -14.0), Vector3(10.0, 0, 10.0), 0.0, 5.6, "varied")
	_add_wall_segment(Vector3(-10.0, 0, -14.0), Vector3(-2.1, 0, -14.0), 0.0, 5.8, "normal")
	_add_wall_segment(Vector3(2.1, 0, -14.0), Vector3(10.0, 0, -14.0), 0.0, 5.8, "normal")
	_add_doorway_overhead(-14.0, 0.0)

	# --- LORONG 1->2 (X: -3.2..+3.2, Z: -14..-18, Y=0) ---
	_add_wall_segment(Vector3(-3.2, 0, -14.0), Vector3(-3.2, 0, -18.0), 0.0, 5.8, "normal")
	_add_wall_segment(Vector3(3.2, 0, -18.0), Vector3(3.2, 0, -14.0), 0.0, 5.8, "normal")

	# --- ZONA 2: KRIPTA API & TIMBANGAN KUNO (LEBAR 28m! X: -14..+14, Z: -18..-42) ---
	_add_wall_segment(Vector3(-14.0, 0, -18.0), Vector3(-3.2, 0, -18.0), 0.0, 5.8, "crypt")
	_add_wall_segment(Vector3(3.2, 0, -18.0), Vector3(14.0, 0, -18.0), 0.0, 5.8, "crypt")
	_add_wall_segment(Vector3(-14.0, 0, -18.0), Vector3(-14.0, 0, -42.0), 0.0, 6.0, "crypt")
	_add_wall_segment(Vector3(14.0, 0, -42.0), Vector3(14.0, 0, -18.0), 0.0, 6.0, "crypt")
	_add_wall_segment(Vector3(-14.0, 0, -42.0), Vector3(-2.1, 0, -42.0), 0.6, 5.6, "normal")
	_add_wall_segment(Vector3(2.1, 0, -42.0), Vector3(14.0, 0, -42.0), 0.6, 5.6, "normal")
	_add_doorway_overhead(-42.0, 0.6)

	# --- LORONG 2->3 (X: -3.2..+3.2, Z: -42..-46, Y=0.6) ---
	_add_wall_segment(Vector3(-3.2, 0, -42.0), Vector3(-3.2, 0, -46.0), 0.6, 5.6, "normal")
	_add_wall_segment(Vector3(3.2, 0, -46.0), Vector3(3.2, 0, -42.0), 0.6, 5.6, "normal")

	# --- ZONA 3: LORONG PACU WAKTU (X: -9..+9, Z: -46..-68, Y=0.6) ---
	_add_wall_segment(Vector3(-9.0, 0, -46.0), Vector3(-3.2, 0, -46.0), 0.6, 5.6, "normal")
	_add_wall_segment(Vector3(3.2, 0, -46.0), Vector3(9.0, 0, -46.0), 0.6, 5.6, "normal")
	_add_wall_segment(Vector3(-9.0, 0, -46.0), Vector3(-9.0, 0, -68.0), 0.6, 5.6, "varied")
	_add_wall_segment(Vector3(9.0, 0, -68.0), Vector3(9.0, 0, -46.0), 0.6, 5.6, "varied")
	_add_wall_segment(Vector3(-9.0, 0, -68.0), Vector3(-2.1, 0, -68.0), 0.6, 5.6, "normal")
	_add_wall_segment(Vector3(2.1, 0, -68.0), Vector3(9.0, 0, -68.0), 0.6, 5.6, "normal")
	_add_doorway_overhead(-68.0, 0.6)

	# --- ZONA 4: PELATARAN PENJAGA TENGKORAK (LEBAR 24m! X: -12..+12, Z: -68..-90, Y=0.6) ---
	_add_wall_segment(Vector3(-12.0, 0, -68.0), Vector3(-9.0, 0, -68.0), 0.6, 5.6, "normal")
	_add_wall_segment(Vector3(9.0, 0, -68.0), Vector3(12.0, 0, -68.0), 0.6, 5.6, "normal")
	_add_wall_segment(Vector3(-12.0, 0, -68.0), Vector3(-12.0, 0, -90.0), 0.6, 5.8, "varied")
	_add_wall_segment(Vector3(12.0, 0, -90.0), Vector3(12.0, 0, -68.0), 0.6, 5.8, "varied")
	_add_wall_segment(Vector3(-12.0, 0, -90.0), Vector3(-2.1, 0, -90.0), 0.6, 5.8, "normal")
	_add_wall_segment(Vector3(2.1, 0, -90.0), Vector3(12.0, 0, -90.0), 0.6, 5.8, "normal")
	_add_doorway_overhead(-90.0, 0.6)

	# --- LORONG TANGGA MEGAH 4->5 (X: -3.8..+3.8, Z: -90..-95.2) ---
	_add_wall_segment(Vector3(-3.8, 0, -90.0), Vector3(-3.8, 0, -95.2), 0.6, 6.8, "sanctum")
	_add_wall_segment(Vector3(3.8, 0, -95.2), Vector3(3.8, 0, -90.0), 0.6, 6.8, "sanctum")

	# --- ZONA 5: ALTAR TERTINGGI ARCHMAGE (24m x 22m! X: -12..+12, Z: -95.2..-117.2, Y=2.2) ---
	_add_wall_segment(Vector3(-12.0, 0, -95.2), Vector3(-3.8, 0, -95.2), 2.2, 5.6, "sanctum")
	_add_wall_segment(Vector3(3.8, 0, -95.2), Vector3(12.0, 0, -95.2), 2.2, 5.6, "sanctum")
	_add_wall_segment(Vector3(-12.0, 0, -95.2), Vector3(-12.0, 0, -117.2), 2.2, 5.6, "sanctum")
	_add_wall_segment(Vector3(12.0, 0, -117.2), Vector3(12.0, 0, -95.2), 2.2, 5.6, "sanctum")
	_add_wall_segment(Vector3(-12.0, 0, -117.2), Vector3(12.0, 0, -117.2), 2.2, 5.8, "sanctum")


# ==============================================================================
# 4. STRUKTUR PUZZLE INTERIOR (JERUJI MURNI, BALKON, CERUK, HALANGAN & PILAR)
# ==============================================================================

func _build_interior_puzzles_and_cover() -> void:
	# --- ZONA 1: SEKAT TENGAH TINGGI + JERUJI BESI MURNI (X: -6.9..-4.1, Z = -2.0) ---
	_add_wall_segment(Vector3(-10.0, 0, -2.0), Vector3(-6.9, 0, -2.0), 0.0, 5.6, "normal")
	_add_wall_segment(Vector3(-4.1, 0, -2.0), Vector3(10.0, 0, -2.0), 0.0, 5.6, "normal")
	# Ambang batu di atas jeruji (Y = 2.8..5.6) agar tidak bisa diterbangi!
	Arch.build_doorway_arch(_vis_root, _phys_root, Vector3(-5.5, 0.0, -2.0), 0.0, 2.8, 2.8, 5.6, "ruins", true)

	# --- ZONA 1: BALKON TINGGI (Y = 2.4, X: -2.6..+6.4, Z: -9.8..-5.8) ---
	_add_box_collider(Vector3(1.9, 1.2, -7.8), Vector3(9.35, 2.4, 4.35), 0.0, 1)
	var r_mats := Arch.get_biome_materials("ruins")
	var bastion := MeshInstance3D.new()
	bastion.mesh = Arch.create_world_uv_box(Vector3(9.0, 2.38, 4.0), 2.4)
	bastion.material_override = r_mats["wall"]
	bastion.position = Vector3(1.9, 1.19, -7.8)
	_vis_root.add_child(bastion)
	var b_trim := MeshInstance3D.new()
	b_trim.mesh = Arch.create_world_uv_box(Vector3(9.28, 0.24, 4.28), 2.4)
	b_trim.material_override = r_mats["trim"]
	b_trim.position = Vector3(1.9, 2.32, -7.8)
	_vis_root.add_child(b_trim)
	_spawn(_vis_root, DUNGEON_PATH + "floor_wood_large.gltf", Vector3(-0.3, 2.42, -7.8), 0.0, Vector3(1.15, 1.0, 1.0))
	_spawn(_vis_root, DUNGEON_PATH + "floor_wood_large.gltf", Vector3(4.1, 2.42, -7.8), 0.0, Vector3(1.15, 1.0, 1.0))
	for bp in [Vector3(-2.5, 0.0, -5.85), Vector3(6.3, 0.0, -5.85)]:
		Arch.build_stone_pillar(_vis_root, _phys_root, bp, 2.7, 0.36, "ruins", true)

	# --- ZONA 2: CERUK BARAT KOTAK + 2 PILAR KRIPTA ---
	_add_wall_segment(Vector3(-14.0, 0, -27.0), Vector3(-8.8, 0, -27.0), 0.0, 3.0, "crypt")
	_add_wall_segment(Vector3(-14.0, 0, -23.0), Vector3(-8.8, 0, -23.0), 0.0, 3.0, "crypt")
	for p2 in [Vector3(-4.2, 0.0, -25.0), Vector3(4.2, 0.0, -25.0)]:
		Arch.build_stone_pillar(_vis_root, _phys_root, p2, 4.8, 0.68, "ruins", true)

	# --- ZONA 3: BARIKADE TENGAH BERBATU RETAK (HARUS DIHANCURKAN DULU UNTUK JALUR DASH!) ---
	_add_wall_segment(Vector3(-9.0, 0, -58.0), Vector3(-1.8, 0, -58.0), 0.6, 3.8, "normal")
	_add_wall_segment(Vector3(1.8, 0, -58.0), Vector3(9.0, 0, -58.0), 0.6, 3.8, "normal")
	# Pilar oktagonal di sisi lorong pacu waktu
	for p3 in [Vector3(-4.6, 0.6, -52.5), Vector3(4.6, 0.6, -52.5), Vector3(-4.6, 0.6, -63.5), Vector3(4.6, 0.6, -63.5)]:
		Arch.build_stone_pillar(_vis_root, _phys_root, p3, 4.4, 0.62, "ruins", true)

	# --- ZONA 4: 4 PILAR TAKTIS + BARIKADE BATU RUNTUH (ARENA TEMPUR!) ---
	for p4 in [Vector3(-5.6, 0.6, -75.0), Vector3(5.6, 0.6, -75.0), Vector3(-5.6, 0.6, -83.5), Vector3(5.6, 0.6, -83.5)]:
		Arch.build_stone_pillar(_vis_root, _phys_root, p4, 4.4, 0.68, "ruins", true)
	var bar_l := _spawn(_vis_root, DUNGEON_PATH + "barrier.gltf", Vector3(-9.6, 0.6, -79.2), 0.0, Vector3(0.8, 1.0, 1.0))
	if bar_l:
		Arch.add_auto_collider(bar_l, _phys_root, 0.08)
	var bar_r := _spawn(_vis_root, DUNGEON_PATH + "barrier.gltf", Vector3(9.6, 0.6, -79.2), 0.0, Vector3(0.8, 1.0, 1.0))
	if bar_r:
		Arch.add_auto_collider(bar_r, _phys_root, 0.08)

	# --- ZONA 5: 4 PILAR MEGAH ALTAR ARCHMAGE ---
	for p5 in [Vector3(-7.4, 2.2, -100.5), Vector3(7.4, 2.2, -100.5), Vector3(-7.4, 2.2, -111.5), Vector3(7.4, 2.2, -111.5)]:
		Arch.build_stone_pillar(_vis_root, _phys_root, p5, 5.2, 0.74, "ruins", true)


# ==============================================================================
# 5. DEKORASI RERUNTUHAN MENYERAMKAN & COZY
# ==============================================================================

func _build_spooky_decorations() -> void:
	var deco := Node3D.new()
	deco.name = "SpookyDecorations"
	_vis_root.add_child(deco)

	# Zona 1 (Semua properti lantai diberi collider solid!)
	_spawn(deco, DUNGEON_PATH + "floor_tile_grate.gltf", Vector3(-5.0, 0.05, -7.8), 0.0, Vector3(0.85, 1.0, 0.85))
	_spawn(deco, DUNGEON_PATH + "banner_patternA_blue.gltf", Vector3(-4.2, 2.0, -13.45), 0.0)
	_spawn(deco, DUNGEON_PATH + "banner_patternA_blue.gltf", Vector3(4.2, 2.0, -13.45), 0.0)
	_spawn_solid(deco, DUNGEON_PATH + "rubble_half.gltf", Vector3(8.2, 0.0, 7.6), 25.0, Vector3(0.45, 0.45, 0.45), Vector3(1.6, 1.2, 1.4))
	_spawn_solid(deco, DUNGEON_PATH + "barrel_large_decorated.gltf", Vector3(-8.2, 0.0, 7.4), 15.0, Vector3.ONE, Vector3(1.2, 1.4, 1.2))
	_spawn_solid(deco, DUNGEON_PATH + "candle_triple.gltf", Vector3(5.0, 2.42, -6.8), 0.0, Vector3.ONE, Vector3(0.75, 1.0, 0.75))
	_spawn_solid(deco, DUNGEON_PATH + "crates_stacked.gltf", Vector3(5.0, 2.42, -8.8), -20.0, Vector3.ONE, Vector3(1.8, 1.8, 1.8))
	for gpos in [Vector3(-8.5, 0.0, 4.0), Vector3(8.5, 0.0, 3.0), Vector3(-8.4, 0.0, -11.5), Vector3(8.2, 0.0, -11.8)]:
		_spawn(deco, FOREST_PATH + "Grass_1_A_Color1.gltf", gpos, _rng.randf_range(0.0, 360.0), Vector3(2.2, 2.2, 2.2))

	# Zona 2 (Sayap Alkimia Timur & Kripta — meja, rak, tong & batu solid!)
	_spawn_solid(deco, DUNGEON_PATH + "table_medium_decorated_A.gltf", Vector3(11.4, 0.0, -21.5), -90.0, Vector3.ONE, Vector3(2.4, 1.2, 1.4))
	_spawn_solid(deco, DUNGEON_PATH + "shelf_small_candles.gltf", Vector3(13.0, 0.0, -28.0), -90.0, Vector3.ONE, Vector3(1.8, 2.2, 0.9))
	_spawn_solid(deco, DUNGEON_PATH + "barrel_small_stack.gltf", Vector3(12.2, 0.0, -19.6), 30.0, Vector3.ONE, Vector3(1.4, 1.5, 1.4))
	_spawn_solid(deco, DUNGEON_PATH + "rubble_half.gltf", Vector3(-12.0, 0.0, -19.6), 45.0, Vector3(0.45, 0.45, 0.45), Vector3(1.6, 1.2, 1.4))
	_spawn(deco, DUNGEON_PATH + "banner_triple_blue.gltf", Vector3(-7.5, 2.6, -41.4), 0.0)
	_spawn(deco, DUNGEON_PATH + "banner_triple_blue.gltf", Vector3(7.5, 2.6, -41.4), 0.0)

	# Zona 3 (Lorong Pacu Waktu)
	_spawn(deco, DUNGEON_PATH + "banner_shield_yellow.gltf", Vector3(-4.2, 2.6, -67.4), 0.0)
	_spawn(deco, DUNGEON_PATH + "banner_shield_yellow.gltf", Vector3(4.2, 2.6, -67.4), 0.0)
	_spawn_solid(deco, DUNGEON_PATH + "candle_triple.gltf", Vector3(-7.6, 0.6, -49.0), 0.0, Vector3.ONE, Vector3(0.75, 1.0, 0.75))
	_spawn_solid(deco, DUNGEON_PATH + "candle_triple.gltf", Vector3(7.6, 0.6, -49.0), 0.0, Vector3.ONE, Vector3(0.75, 1.0, 0.75))

	# Zona 4 (Arena Penjaga)
	_spawn(deco, DUNGEON_PATH + "sword_shield_gold.gltf", Vector3(-11.35, 2.8, -79.2), 90.0)
	_spawn(deco, DUNGEON_PATH + "sword_shield_gold.gltf", Vector3(11.35, 2.8, -79.2), -90.0)
	_spawn(deco, DUNGEON_PATH + "banner_patternA_red.gltf", Vector3(-6.0, 2.8, -89.4), 0.0)
	_spawn(deco, DUNGEON_PATH + "banner_patternA_red.gltf", Vector3(6.0, 2.8, -89.4), 0.0)
	_spawn_solid(deco, DUNGEON_PATH + "crates_stacked.gltf", Vector3(-10.2, 0.6, -70.6), 18.0, Vector3.ONE, Vector3(1.8, 1.8, 1.8))
	_spawn_solid(deco, DUNGEON_PATH + "barrel_large_decorated.gltf", Vector3(10.2, 0.6, -87.6), -15.0, Vector3.ONE, Vector3(1.2, 1.4, 1.2))

	# Zona 5 (Altar Tertinggi Archmage)
	_spawn(deco, DUNGEON_PATH + "banner_triple_red.gltf", Vector3(0.0, 4.2, -116.5), 0.0)
	_spawn(deco, DUNGEON_PATH + "banner_patternA_red.gltf", Vector3(-5.0, 4.0, -116.5), 0.0)
	_spawn(deco, DUNGEON_PATH + "banner_patternA_red.gltf", Vector3(5.0, 4.0, -116.5), 0.0)
	_spawn(deco, DUNGEON_PATH + "banner_patternA_red.gltf", Vector3(-3.2, 3.4, -92.6), 90.0)
	_spawn(deco, DUNGEON_PATH + "banner_patternA_red.gltf", Vector3(3.2, 3.4, -92.6), -90.0)
	_spawn_solid(deco, DUNGEON_PATH + "coin_stack_large.gltf", Vector3(-2.1, 2.2, -113.8), 15.0, Vector3.ONE, Vector3(0.95, 0.9, 0.95))
	_spawn_solid(deco, DUNGEON_PATH + "coin_stack_large.gltf", Vector3(2.1, 2.2, -113.8), -25.0, Vector3.ONE, Vector3(0.95, 0.9, 0.95))
	_spawn_solid(deco, DUNGEON_PATH + "coin_stack_medium.gltf", Vector3(-2.7, 2.2, -112.8), 35.0, Vector3.ONE, Vector3(0.75, 0.7, 0.75))
	_spawn_solid(deco, DUNGEON_PATH + "candle_triple.gltf", Vector3(-3.6, 2.2, -114.2), 0.0, Vector3.ONE, Vector3(0.75, 1.0, 0.75))
	_spawn_solid(deco, DUNGEON_PATH + "candle_triple.gltf", Vector3(3.6, 2.2, -114.2), 0.0, Vector3.ONE, Vector3(0.75, 1.0, 0.75))


# ==============================================================================
# 6. PENCAHAYAAN DRAMATIS (OBOR HANGAT + CAHAYA MISTIS FOKUS PUZZLE)
# ==============================================================================

func _build_dramatic_torches_and_braziers() -> void:
	var lights_group := Node3D.new()
	lights_group.name = "DramaticLighting"
	_vis_root.add_child(lights_group)

	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color(1.0, 0.78, 0.22, 1.0)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(1.0, 0.52, 0.12, 1.0)
	flame_mat.emission_energy_multiplier = 3.2

	var flame_mesh := SphereMesh.new()
	flame_mesh.radius = 0.16
	flame_mesh.height = 0.38
	flame_mesh.material = flame_mat

	var torch_specs: Array[Array] = [
		# Zona 1
		[-9.5, 2.3, 4.5, -1.0], [9.5, 2.3, 4.5, 1.0],
		[-9.5, 2.3, -9.0, -1.0], [9.5, 2.3, -9.0, 1.0],
		# Lorong 1->2
		[-2.75, 2.3, -16.0, -1.0], [2.75, 2.3, -16.0, 1.0],
		# Zona 2
		[-13.5, 2.5, -21.0, -1.0], [13.5, 2.5, -21.0, 1.0],
		[-13.5, 2.5, -29.0, -1.0], [13.5, 2.5, -29.0, 1.0],
		[-13.5, 3.0, -38.0, -1.0], [13.5, 3.0, -38.0, 1.0],
		# Lorong 2->3
		[-2.75, 2.9, -44.0, -1.0], [2.75, 2.9, -44.0, 1.0],
		# Zona 3
		[-8.5, 2.9, -51.5, -1.0], [8.5, 2.9, -51.5, 1.0],
		[-8.5, 2.9, -63.0, -1.0], [8.5, 2.9, -63.0, 1.0],
		# Zona 4
		[-11.5, 3.0, -74.0, -1.0], [11.5, 3.0, -74.0, 1.0],
		[-11.5, 3.0, -85.0, -1.0], [11.5, 3.0, -85.0, 1.0],
		# Tangga 4->5
		[-3.35, 3.8, -92.6, -1.0], [3.35, 3.8, -92.6, 1.0],
		# Zona 5
		[-11.5, 4.5, -101.0, -1.0], [11.5, 4.5, -101.0, 1.0],
		[-11.5, 4.5, -112.0, -1.0], [11.5, 4.5, -112.0, 1.0],
	]

	for spec in torch_specs:
		var x: float = spec[0]
		var y: float = spec[1]
		var z: float = spec[2]
		var side: float = spec[3]

		var holder := Node3D.new()
		holder.position = Vector3(x, y, z)
		lights_group.add_child(holder)

		var rot_y: float = 90.0 if side < 0.0 else -90.0
		_spawn(holder, DUNGEON_PATH + "torch_mounted.gltf", Vector3.ZERO, rot_y)

		var flame := MeshInstance3D.new()
		flame.mesh = flame_mesh
		flame.position = Vector3(-side * 0.42, 0.58, 0.0)
		holder.add_child(flame)
		_torch_flames.append(flame)

		var light := OmniLight3D.new()
		light.position = Vector3(-side * 0.75, 0.75, 0.0)
		light.light_color = Color(1.0, 0.58, 0.2, 1.0)
		light.light_energy = 2.6
		light.omni_range = 11.5
		light.shadow_enabled = false
		holder.add_child(light)
		_torch_lights.append(light)

	var arcane_spots: Array[Array] = [
		[Vector3(-5.0, 1.2, -7.8), Color(0.28, 0.9, 1.0), 8.0],    # Pusaran Angin Zona 1
		[Vector3(2.6, 3.3, -7.8), Color(1.0, 0.42, 0.32), 6.0],   # Tuas Balkon Zona 1
		[Vector3(0.0, 2.4, -38.2), Color(0.68, 0.36, 1.0), 9.0],  # Altar Saklar Zona 2
		[Vector3(0.0, 2.2, -49.2), Color(0.24, 0.85, 1.0), 8.5],  # Saklar Ber-Timer Zona 3
		[Vector3(0.0, 5.2, -106.0), Color(0.75, 0.28, 1.0), 13.0],# Boss Archmage Zona 5
		[Vector3(0.0, 3.8, -113.8), Color(1.0, 0.82, 0.28), 8.0], # Peti Emas Zona 5
	]
	for a in arcane_spots:
		var al := OmniLight3D.new()
		al.position = a[0]
		al.light_color = a[1]
		al.omni_range = a[2]
		al.light_energy = 1.95
		al.shadow_enabled = false
		lights_group.add_child(al)
		_arcane_lights.append(al)


func _build_floating_embers() -> void:
	var embers := GPUParticles3D.new()
	embers.name = "DungeonAmbientEmbers"
	embers.position = Vector3(0.0, 2.5, -55.0)
	embers.amount = 110
	embers.lifetime = 5.5
	embers.visibility_aabb = AABB(Vector3(-25, -6, -75), Vector3(50, 16, 150))

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(14.0, 3.2, 62.0)
	proc.direction = Vector3(0.0, 1.0, 0.0)
	proc.spread = 35.0
	proc.initial_velocity_min = 0.25
	proc.initial_velocity_max = 0.65
	proc.gravity = Vector3(0.0, 0.05, 0.0)
	embers.process_material = proc

	var m := SphereMesh.new()
	m.radius = 0.045
	m.height = 0.09
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.96, 0.76, 0.45, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.92, 0.65, 0.35, 1.0)
	mat.emission_energy_multiplier = 2.2
	m.material = mat
	embers.draw_pass_1 = m
	_vis_root.add_child(embers)


func _build_gold_coins() -> void:
	# Upgrade #10: 20 Koin Emas Berputar tersebar di Desa Prolog & Zona 1..4 (total 200 koin!)
	var coins_root := Node3D.new()
	coins_root.name = "CollectibleCoins"
	add_child(coins_root)

	var coin_positions: Array[Vector3] = [
		# Zona 0: Desa Prolog
		Vector3(0.0, 0.7, 25.0),
		Vector3(0.0, 0.7, 21.0),
		Vector3(0.0, 0.7, 17.0),
		Vector3(-6.2, 0.7, 22.5),
		# Zona 1: Gerbang Angin & Balkon
		Vector3(-5.5, 0.7, 3.5),
		Vector3(-5.5, 0.7, -5.0),
		Vector3(-0.2, 3.15, -7.8),
		Vector3(1.4, 3.15, -7.8),
		# Zona 2: Kripta Api & Altar Atas
		Vector3(0.0, 0.7, -23.0),
		Vector3(7.5, 0.7, -25.0),
		Vector3(-11.0, 0.7, -25.0),
		Vector3(-6.5, 1.35, -36.5),
		Vector3(6.5, 1.35, -36.5),
		# Zona 3: Lorong Pacu Waktu
		Vector3(0.0, 1.35, -53.5),
		Vector3(0.0, 1.35, -62.5),
		Vector3(-6.8, 1.35, -55.0),
		# Zona 4: Pelataran Penjaga & Tangga Megah
		Vector3(-8.0, 1.35, -79.2),
		Vector3(8.0, 1.35, -79.2),
		Vector3(0.0, 1.65, -91.5),
		Vector3(0.0, 2.35, -93.8),
	]
	for pos in coin_positions:
		var coin := GoldCoinScript.new()
		coin.position = pos
		coins_root.add_child(coin)


func _build_expansion_enemies(root: Node) -> void:
	# Tahap 1 Ekspansi B: Treasure Mimic di Sayap Timur Zona 2 & Skeleton Archer di Zona 4!
	var z2: Node = root.get_node_or_null("Zone2_CryptPuzzle")
	if z2:
		var mimic := TreasureMimicScript.new()
		mimic.name = "TreasureMimic_Z2"
		mimic.position = Vector3(10.6, 0.05, -29.8)
		mimic.rotation_degrees.y = -90.0
		z2.add_child(mimic)

	var z4: Node = root.get_node_or_null("Zone4_GuardArena")
	if z4:
		var archer := SkeletonArcherScript.new()
		archer.name = "SkeletonArcher_Z4"
		archer.position = Vector3(8.4, 0.65, -86.2)
		z4.add_child(archer)


# ==============================================================================
# 7. UPGRADE PROPS GAMEPLAY & MUSUH SKELETON KAYKIT
# ==============================================================================

func _upgrade_gameplay_props(root: Node) -> void:
	var shell: Node = root.get_node_or_null("DungeonShell")
	if shell:
		for door_name in ["Door_1to2", "Door_2to3", "Door_3to4", "Door_4to5"]:
			var door: Node = shell.get_node_or_null(door_name)
			if door:
				_spawn(door, DUNGEON_PATH + "wall_gated.gltf", Vector3(0.0, -1.55, 0.0), 0.0, Vector3(1.0, 0.8, 0.85))

	var z2: Node = root.get_node_or_null("Zone2_CryptPuzzle")
	if z2:
		var crate: Node = z2.get_node_or_null("Crate_Z2")
		if crate:
			_spawn(crate, DUNGEON_PATH + "box_small_decorated.gltf", Vector3(-0.08, -0.45, -0.06), 0.0, Vector3(0.62, 0.62, 0.62))

		# Collider solid & cincin batu berukir untuk 2 Pedupaan Api Zona 2
		var r_mats := Arch.get_biome_materials("ruins")
		for bz_name in ["Brazier_Z2_Left", "Brazier_Z2_Right"]:
			var bz: Node = z2.get_node_or_null(bz_name)
			if bz is Node3D:
				var bzn := bz as Node3D
				_add_box_collider(bzn.global_position + Vector3(0.0, 0.55, 0.0), Vector3(1.65, 1.25, 1.65))
				var bowl := bzn.get_node_or_null("BowlMesh") as MeshInstance3D
				if bowl:
					bowl.material_override = r_mats["trim"]
				var rim := MeshInstance3D.new()
				var rm := TorusMesh.new()
				rm.inner_radius = 0.60
				rm.outer_radius = 0.78
				rm.material = r_mats["trim"]
				rim.mesh = rm
				rim.position.y = 0.74
				bzn.add_child(rim)
				Arch.attach_contact_shadow(bzn, 1.05, 0.03)

		# Bingkai batu oktagonal untuk saklar lantai agar terlihat tertanam di lantai
		for sw_name in ["NormalSwitch_Z2", "HeavySwitch_Z2"]:
			var sw := z2.get_node_or_null(sw_name) as Node3D
			if sw:
				var fr := MeshInstance3D.new()
				var fm := CylinderMesh.new()
				fm.top_radius = 1.24
				fm.bottom_radius = 1.34
				fm.height = 0.08
				fm.radial_segments = 8
				fm.material = r_mats["trim"]
				fr.mesh = fm
				fr.position.y = 0.04
				sw.add_child(fr)

		var boulder: Node = z2.get_node_or_null("BreakableBoulder_Z2")
		if boulder:
			var bm := boulder.get_node_or_null("MeshInstance3D")
			if bm is MeshInstance3D:
				_spawn(bm, DUNGEON_PATH + "rubble_large.gltf", Vector3(0.0, -1.1, 0.0), 90.0, Vector3(0.38, 0.65, 0.48))

	var z3: Node = root.get_node_or_null("Zone3_TimedGauntlet")
	if z3:
		var tsw := z3.get_node_or_null("TimedSwitch_Z3") as Node3D
		if tsw:
			var r_mats3 := Arch.get_biome_materials("ruins")
			var fr3 := MeshInstance3D.new()
			var fm3 := CylinderMesh.new()
			fm3.top_radius = 1.26
			fm3.bottom_radius = 1.36
			fm3.height = 0.08
			fm3.radial_segments = 8
			fm3.material = r_mats3["trim"]
			fr3.mesh = fm3
			fr3.position.y = 0.04
			tsw.add_child(fr3)
		var b3: Node = z3.get_node_or_null("BreakableBoulder_Z3")
		if b3:
			var bm3 := b3.get_node_or_null("MeshInstance3D")
			if bm3 is MeshInstance3D:
				_spawn(bm3, DUNGEON_PATH + "rubble_large.gltf", Vector3(0.0, -1.1, 0.0), 0.0, Vector3(0.42, 0.65, 0.48))

	var z5: Node = root.get_node_or_null("Zone5_BossAltar")
	if z5:
		var chest: Node = z5.get_node_or_null("TreasureChest")
		if chest is Node3D:
			var ch_vis := _spawn(chest, DUNGEON_PATH + "chest_gold.gltf", Vector3(0.0, 0.16, 0.0), 0.0, Vector3(1.15, 1.15, 1.15))
			if ch_vis:
				Arch.add_auto_collider(ch_vis, _phys_root, 0.08)


func _upgrade_enemies_and_boss(root: Node) -> void:
	var z4: Node = root.get_node_or_null("Zone4_GuardArena")
	if z4:
		for imp_name in ["ImpTarget_Left", "ImpTarget_Right", "ImpTarget_Back"]:
			var imp: Node = z4.get_node_or_null(imp_name)
			if imp:
				var vr: Node = imp.get_node_or_null("VisualRoot")
				if vr:
					var skel := _spawn(vr, SKELETON_PATH + "Skeleton_Minion.glb", Vector3(0.0, -0.68, 0.0), 0.0, Vector3(0.76, 0.76, 0.76))
					if skel:
						var anim: Node = SkelAnimatorScript.new()
						anim.name = "SkeletonAnimator"
						skel.add_child(anim)
						if anim.call("setup_for_model", skel):
							anim.call("attach_to_hand", SKELETON_PATH + "Skeleton_Blade.gltf", "handslot.r", Vector3.ZERO, Vector3.ZERO, Vector3(0.9, 0.9, 0.9))
							if imp.has_method("bind_skeleton_animator"):
								imp.call("bind_skeleton_animator", anim)

		var guard: Node = z4.get_node_or_null("ShieldGuard_Center")
		if guard:
			var vr: Node = guard.get_node_or_null("VisualRoot")
			if vr:
				var skel := _spawn(vr, SKELETON_PATH + "Skeleton_Warrior.glb", Vector3(0.0, -0.82, 0.0), 0.0, Vector3(0.95, 0.95, 0.95))
				if skel:
					var anim: Node = SkelAnimatorScript.new()
					anim.name = "SkeletonAnimator"
					skel.add_child(anim)
					if anim.call("setup_for_model", skel):
						anim.call("attach_to_hand", SKELETON_PATH + "Skeleton_Blade.gltf", "handslot.r", Vector3.ZERO, Vector3.ZERO, Vector3(0.95, 0.95, 0.95))
						anim.call("attach_to_hand", SKELETON_PATH + "Skeleton_Shield_Large_A.gltf", "handslot.l", Vector3.ZERO, Vector3.ZERO, Vector3(0.95, 0.95, 0.95))
						if guard.has_method("bind_skeleton_animator"):
							guard.call("bind_skeleton_animator", anim)

	var z5: Node = root.get_node_or_null("Zone5_BossAltar")
	if z5:
		var boss: Node = z5.get_node_or_null("BossCore")
		if boss:
			var cm := boss.get_node_or_null("CoreMesh")
			if cm is MeshInstance3D:
				var mage := _spawn(cm, SKELETON_PATH + "Skeleton_Mage.glb", Vector3(0.0, -1.15, 0.0), 0.0, Vector3(1.55, 1.55, 1.55))
				if mage:
					var anim: Node = SkelAnimatorScript.new()
					anim.name = "SkeletonAnimator"
					mage.add_child(anim)
					if anim.call("setup_for_model", mage):
						anim.call("attach_to_hand", SKELETON_PATH + "Skeleton_Staff.gltf", "handslot.r", Vector3.ZERO, Vector3.ZERO, Vector3(1.1, 1.1, 1.1))
						if boss.has_method("bind_skeleton_animator"):
							boss.call("bind_skeleton_animator", anim)
