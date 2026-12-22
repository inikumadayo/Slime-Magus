extends Node3D
class_name VillageHubBuilder

## Tahap 2 Ekspansi A: Desa Hub "Eldergrove" — Alun-alun RPG penuh kehidupan!
## - 4 Pondok Medieval + Air Mancur Kristal tengah + Jalan Batu + Hutan Malam Solid di sekeliling
## - 3 NPC: Master Glim, Barnaby si Pandai Topi (Toko Upgrade & 5 Skin!), & Papan Misi/Trofi
## - 3 Portal Dunia di Teras Utara: Stage 1-1 (Aktif), Stage 1-2 (Hutan Kabut), & Stage 1-3 (Benteng Es)

const DUNGEON_PATH := "res://assets/models/kaykit_dungeon/"
const FOREST_PATH := "res://assets/models/kaykit_forest/"
const VILLAGE_PATH := "res://assets/models/medieval_village/"

const SoundFX = preload("res://scripts/audio/sound_manager.gd")
const Arch = preload("res://scripts/levels/stylized_architecture.gd")
const SaveData = preload("res://scripts/systems/save_manager.gd")
const GuideNPCScript = preload("res://scripts/interactables/guide_npc.gd")
const ShopNPCScript = preload("res://scripts/interactables/shop_npc.gd")
const QuestBoardScript = preload("res://scripts/interactables/quest_board.gd")
const WorldPortalScript = preload("res://scripts/interactables/world_portal.gd")

var _cache: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _phys_root: Node3D = null
var _vis_root: Node3D = null
var _torch_lights: Array[OmniLight3D] = []
var _fountain_crystal: MeshInstance3D = null
var _time: float = 0.0


func _ready() -> void:
	_rng.seed = 20261217
	SoundFX.ensure_started(self)
	SoundFX.set_bgm_mode("explore")

	_phys_root = Node3D.new()
	_phys_root.name = "HubPhysics"
	add_child(_phys_root)

	_vis_root = Node3D.new()
	_vis_root.name = "HubVisuals"
	add_child(_vis_root)

	_build_forest_and_ground()
	_build_town_square_and_cottages()
	_build_crystal_fountain()
	_build_npcs_and_portals()
	Arch.unify_asset_materials(_vis_root, "hub")

	var cur := get_parent()
	if cur:
		var hud := cur.get_node_or_null("HUD")
		if hud and hud.has_method("set_room_title"):
			hud.call("set_room_title", "Desa Hub Eldergrove — Pusat Petualangan")


func _process(delta: float) -> void:
	_time += delta
	for i in range(_torch_lights.size()):
		var fl: float = sin(_time * 7.5 + float(i) * 1.7) * 0.22
		_torch_lights[i].light_energy = 2.3 + fl
	if _fountain_crystal:
		_fountain_crystal.rotation.y += delta * 1.3
		_fountain_crystal.position.y = 2.15 + sin(_time * 2.6) * 0.14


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


func _add_box(pos: Vector3, size: Vector3, rot_y: float = 0.0) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	body.rotation_degrees.y = rot_y
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = size
	col.shape = shp
	body.add_child(col)
	_phys_root.add_child(body)


func _spawn_solid(parent: Node, path: String, pos: Vector3, rot_y: float, scl: Vector3, _col_size: Vector3) -> Node3D:
	var inst := _spawn(parent, path, pos, rot_y, scl)
	if inst:
		Arch.add_auto_collider(inst, _phys_root, 0.08)
	return inst


func _build_forest_and_ground() -> void:
	# Medan bukit hutan berpahat dengan triplanar shader (nol baseplate datar!)
	var flat_zone: Array[Rect2] = [Rect2(-19.5, -19.5, 39.0, 39.0)]
	Arch.build_sculpted_outer_terrain(_vis_root, _phys_root, "hub", flat_zone, 0.0, 210.0, 210.0, -0.06, 8.5, true)

	# Cincin hutan & semak mengelilingi Eldergrove
	var trees: Array[String] = [
		FOREST_PATH + "Tree_2_A_Color1.gltf",
		FOREST_PATH + "Tree_4_A_Color1.gltf",
		FOREST_PATH + "Tree_Bare_1_A_Color1.gltf",
		FOREST_PATH + "Tree_Bare_2_A_Color1.gltf",
	]
	var bushes: Array[String] = [
		FOREST_PATH + "Bush_1_A_Color1.gltf",
		FOREST_PATH + "Bush_2_A_Color1.gltf",
	]
	var rocks: Array[String] = [
		FOREST_PATH + "Rock_1_A_Color1.gltf",
		FOREST_PATH + "Rock_2_A_Color1.gltf",
	]

	for i in range(44):
		var ang: float = float(i) * (TAU / 44.0)
		var rad: float = 21.5 + _rng.randf_range(0.0, 9.5)
		var tx: float = cos(ang) * rad
		var tz: float = sin(ang) * rad
		var s: float = _rng.randf_range(1.4, 2.3)
		_spawn(_vis_root, trees[_rng.randi() % trees.size()], Vector3(tx, -0.06, tz), _rng.randf_range(0.0, 360.0), Vector3(s, s, s))
		if i % 2 == 0:
			var bx: float = cos(ang) * 18.6
			var bz: float = sin(ang) * 18.6
			_spawn(_vis_root, bushes[_rng.randi() % bushes.size()], Vector3(bx, -0.06, bz), _rng.randf_range(0.0, 360.0), Vector3(1.7, 1.7, 1.7))
		if i % 3 == 0:
			var rx: float = cos(ang) * 19.8
			var rz: float = sin(ang) * 19.8
			_spawn(_vis_root, rocks[_rng.randi() % rocks.size()], Vector3(rx, -0.06, rz), _rng.randf_range(0.0, 360.0), Vector3(2.0, 2.0, 2.0))


func _build_town_square_and_cottages() -> void:
	# Ubin batu alun-alun Eldergrove (X: -16..+16, Z: -16..+16)
	var x: float = -14.0
	while x <= 14.1:
		var z: float = -14.0
		while z <= 14.1:
			var is_road: bool = (abs(x) <= 2.5 or abs(z) <= 2.5)
			var tile := VILLAGE_PATH + ("Floor_Brick.gltf" if is_road else "Floor_UnevenBrick.gltf")
			_spawn(_vis_root, tile, Vector3(x, 0.01, z), 0.0, Vector3(2.0, 1.0, 2.0))
			z += 4.0
		x += 4.0

	# Dinding batu rendah abad pertengahan mengelilingi alun-alun (bukan pagar kayu berulang!)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(-16.9, 0.0, 16.9), Vector3(16.9, 0.0, 16.9), 0.0, 1.32, "hub", "village_low", 0.72, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(-16.9, 0.0, -16.9), Vector3(16.9, 0.0, -16.9), 0.0, 1.32, "hub", "village_low", 0.72, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(-16.9, 0.0, -16.9), Vector3(-16.9, 0.0, 16.9), 0.0, 1.32, "hub", "village_low", 0.72, true)
	Arch.build_masonry_wall(_vis_root, _phys_root, Vector3(16.9, 0.0, -16.9), Vector3(16.9, 0.0, 16.9), 0.0, 1.32, "hub", "village_low", 0.72, true)
	# Lengkungan gerbang batu kecil membingkai teras portal utara
	Arch.build_stone_pillar(_vis_root, _phys_root, Vector3(-4.2, 0.0, -16.5), 3.4, 0.52, "hub", true)
	Arch.build_stone_pillar(_vis_root, _phys_root, Vector3(4.2, 0.0, -16.5), 3.4, 0.52, "hub", true)

	# 4 Pondok Medieval (Barat Laut Toko Barnaby, Timur Laut, Barat Daya, Timur Daya)
	_build_cottage(Vector3(-12.2, 0.0, -3.5), 90.0)
	_build_cottage(Vector3(12.2, 0.0, -3.5), -90.0)
	_build_cottage(Vector3(-12.2, 0.0, 8.5), 90.0)
	_build_cottage(Vector3(12.2, 0.0, 8.5), -90.0)

	# Kanopi kayu beratap genteng untuk kios Barnaby si Pandai Topi
	_build_market_stall_canopy(Vector3(-9.2, 0.0, -0.4))

	# Properti suasana desa (semua SOLID!)
	_spawn_solid(_vis_root, VILLAGE_PATH + "Prop_Wagon.gltf", Vector3(-8.4, 0.0, 12.6), 28.0, Vector3(0.95, 0.95, 0.95), Vector3(2.0, 1.6, 3.3))
	_spawn_solid(_vis_root, VILLAGE_PATH + "Prop_Crate.gltf", Vector3(-7.6, 0.0, -7.2), 15.0, Vector3(1.1, 1.1, 1.1), Vector3(1.1, 1.1, 1.1))
	_spawn_solid(_vis_root, DUNGEON_PATH + "crates_stacked.gltf", Vector3(8.5, 0.0, 12.2), -20.0, Vector3.ONE, Vector3(1.8, 1.8, 1.8))
	_spawn_solid(_vis_root, DUNGEON_PATH + "barrel_large_decorated.gltf", Vector3(8.4, 0.0, -7.2), 10.0, Vector3.ONE, Vector3(1.2, 1.4, 1.2))
	_spawn_solid(_vis_root, DUNGEON_PATH + "table_medium_decorated_A.gltf", Vector3(-9.2, 0.0, -0.4), 90.0, Vector3.ONE, Vector3(2.4, 1.2, 1.4))

	# 8 Tiang Lentera besi & batu hangat di alun-alun
	var lantern_pts: Array[Vector3] = [
		Vector3(-5.2, 0.0, 9.5), Vector3(5.2, 0.0, 9.5),
		Vector3(-5.2, 0.0, -5.5), Vector3(5.2, 0.0, -5.5),
		Vector3(-9.5, 0.0, 2.5), Vector3(9.5, 0.0, 2.5),
		Vector3(-4.5, 0.0, -13.2), Vector3(4.5, 0.0, -13.2),
	]
	var hub_mats := Arch.get_biome_materials("hub")
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(1.0, 0.84, 0.45, 1.0)
	glass_mat.emission_enabled = true
	glass_mat.emission = Color(1.0, 0.72, 0.28, 1.0)
	glass_mat.emission_energy_multiplier = 2.4
	for lp in lantern_pts:
		_add_box(lp + Vector3(0.0, 1.35, 0.0), Vector3(0.62, 2.7, 0.62))
		var post := Node3D.new()
		post.position = lp
		_vis_root.add_child(post)
		var base := MeshInstance3D.new()
		base.mesh = Arch.create_world_uv_box(Vector3(0.56, 0.48, 0.56), 1.5)
		base.material_override = hub_mats["trim"]
		base.position.y = 0.24
		post.add_child(base)
		var pole := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.08
		pm.bottom_radius = 0.11
		pm.height = 2.05
		pm.radial_segments = 6
		pm.material = hub_mats["dark_iron"]
		pole.mesh = pm
		pole.position.y = 1.48
		post.add_child(pole)
		var box := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.32, 0.38, 0.32)
		bm.material = glass_mat
		box.mesh = bm
		box.position.y = 2.66
		post.add_child(box)
		var cap := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.04
		cm.bottom_radius = 0.34
		cm.height = 0.22
		cm.radial_segments = 4
		cm.material = hub_mats["dark_iron"]
		cap.mesh = cm
		cap.position.y = 2.94
		cap.rotation_degrees.y = 45.0
		post.add_child(cap)
		Arch.attach_contact_shadow(post, 0.65, 0.03)
		var light := OmniLight3D.new()
		light.position = lp + Vector3(0.0, 2.68, 0.0)
		light.light_color = Color(1.0, 0.72, 0.32, 1.0)
		light.light_energy = 2.3
		light.omni_range = 11.5
		_vis_root.add_child(light)
		_torch_lights.append(light)


func _build_cottage(center: Vector3, rot_y: float) -> void:
	var c := Node3D.new()
	c.position = center
	c.rotation_degrees.y = rot_y
	_vis_root.add_child(c)
	_add_box(center + Vector3(0.0, 2.4, 0.0), Vector3(5.0, 4.8, 5.0))

	_spawn(c, VILLAGE_PATH + "Wall_Plaster_Door_Round.gltf", Vector3(-1.0, 0.0, 2.0), 0.0)
	_spawn(c, VILLAGE_PATH + "Wall_Plaster_Straight_Base.gltf", Vector3(1.0, 0.0, 2.0), 0.0)
	_spawn(c, VILLAGE_PATH + "DoorFrame_Round_WoodDark.gltf", Vector3(-1.0, 0.0, 2.02), 0.0)
	_spawn(c, VILLAGE_PATH + "Door_1_Round.gltf", Vector3(-1.515, 0.0, 2.02), 0.0)
	_spawn(c, VILLAGE_PATH + "Wall_Plaster_Straight_Base.gltf", Vector3(-1.0, 0.0, -2.0), 180.0)
	_spawn(c, VILLAGE_PATH + "Wall_Plaster_Straight_Base.gltf", Vector3(1.0, 0.0, -2.0), 180.0)
	_spawn(c, VILLAGE_PATH + "Wall_Plaster_Straight_Base.gltf", Vector3(-2.0, 0.0, -1.0), -90.0)
	_spawn(c, VILLAGE_PATH + "Wall_Plaster_Straight_Base.gltf", Vector3(-2.0, 0.0, 1.0), -90.0)
	_spawn(c, VILLAGE_PATH + "Wall_Plaster_Straight_Base.gltf", Vector3(2.0, 0.0, -1.0), 90.0)
	_spawn(c, VILLAGE_PATH + "Wall_Plaster_Straight_Base.gltf", Vector3(2.0, 0.0, 1.0), 90.0)
	_spawn(c, VILLAGE_PATH + "Roof_RoundTiles_4x4.gltf", Vector3(0.0, 3.05, 0.0), 0.0, Vector3(0.95, 0.95, 0.95))
	_spawn(c, VILLAGE_PATH + "Prop_Chimney.gltf", Vector3(1.1, 3.4, -0.8), 0.0)
	_spawn(c, VILLAGE_PATH + "Prop_Vine1.gltf", Vector3(1.1, 1.2, 2.15), 0.0)


func _build_market_stall_canopy(center: Vector3) -> void:
	var mats := Arch.get_biome_materials("hub")
	var stall := Node3D.new()
	stall.position = center
	_vis_root.add_child(stall)
	for pz in [-1.55, 1.55]:
		for px in [-0.95, 0.95]:
			var ph := 2.65 if px < 0.0 else 2.25
			var post := MeshInstance3D.new()
			post.mesh = Arch.create_world_uv_box(Vector3(0.18, ph, 0.18), 1.8)
			post.material_override = mats["wood"]
			post.position = Vector3(px, ph * 0.5, pz)
			stall.add_child(post)
			_add_box(center + Vector3(px, ph * 0.5, pz), Vector3(0.28, ph, 0.28))
	var roof := MeshInstance3D.new()
	roof.mesh = Arch.create_world_uv_box(Vector3(2.55, 0.18, 3.65), 1.6)
	roof.material_override = mats["roof"]
	roof.position = Vector3(0.05, 2.52, 0.0)
	roof.rotation_degrees.z = -11.5
	stall.add_child(roof)


func _build_crystal_fountain() -> void:
	# Air Mancur Kristal oktagonal bertekstur batu pahat + shader air mengalir!
	var center := Vector3(0.0, 0.0, 2.0)
	var fbody := StaticBody3D.new()
	fbody.collision_layer = 1
	fbody.collision_mask = 0
	fbody.position = center + Vector3(0.0, 1.3, 0.0)
	var fcol := CollisionShape3D.new()
	var fcyl := CylinderShape3D.new()
	fcyl.radius = 2.42
	fcyl.height = 2.6
	fcol.shape = fcyl
	fbody.add_child(fcol)
	_phys_root.add_child(fbody)
	var mats := Arch.get_biome_materials("hub")

	var f_root := Node3D.new()
	f_root.position = center
	_vis_root.add_child(f_root)

	# Langkah batu oktagonal bawah
	var step := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 2.25
	sm.bottom_radius = 2.42
	sm.height = 0.24
	sm.radial_segments = 8
	sm.material = mats["trim"]
	step.mesh = sm
	step.position.y = 0.12
	f_root.add_child(step)

	# Dinding kolam oktagonal bertekstur T_RockTrim
	var basin := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 1.92
	bm.bottom_radius = 2.04
	bm.height = 0.58
	bm.radial_segments = 8
	bm.material = mats["trim"]
	basin.mesh = bm
	basin.position.y = 0.48
	f_root.add_child(basin)

	# Air mengalir shader di permukaan kolam
	var water_mat := ShaderMaterial.new()
	if ResourceLoader.exists("res://assets/shaders/flowing_water.gdshader"):
		water_mat.shader = load("res://assets/shaders/flowing_water.gdshader") as Shader
		water_mat.set_shader_parameter("deep_color", Color(0.08, 0.34, 0.48, 0.90))
		water_mat.set_shader_parameter("foam_color", Color(0.50, 0.94, 1.0, 0.96))
		water_mat.set_shader_parameter("flow_speed", 0.9)
	var water := MeshInstance3D.new()
	var wm := CylinderMesh.new()
	wm.top_radius = 1.62
	wm.bottom_radius = 1.62
	wm.height = 0.08
	wm.radial_segments = 8
	wm.material = water_mat
	water.mesh = wm
	water.position.y = 0.76
	f_root.add_child(water)

	# Tiang tumpuan tengah berukir batu
	var ped := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.36
	pm.bottom_radius = 0.54
	pm.height = 0.92
	pm.radial_segments = 8
	pm.material = mats["wall"]
	ped.mesh = pm
	ped.position.y = 0.98
	f_root.add_child(ped)

	# Gugusan kristal utama melayang dengan shader arcane_rune_glow
	var c_holder := Node3D.new()
	c_holder.position.y = 2.15
	f_root.add_child(c_holder)
	Arch.build_crystal_cluster(c_holder, Vector3(0.0, -0.35, 0.0), 0.72, Color(0.38, 0.96, 1.0), Color(0.32, 0.42, 1.0), 77)
	# Dummy proxy supaya rotasi melayang di _process tetap mulus
	_fountain_crystal = MeshInstance3D.new()
	_fountain_crystal.position = center + Vector3(0.0, 2.15, 0.0)
	_vis_root.add_child(_fountain_crystal)
	_fountain_crystal.reparent(_vis_root)
	c_holder.reparent(_fountain_crystal)
	c_holder.position = Vector3.ZERO

	# 4 lilin di sudut kolam oktagonal
	for ang_deg in [45.0, 135.0, 225.0, 315.0]:
		var rad := deg_to_rad(ang_deg)
		var cpos := Vector3(cos(rad) * 1.98, 0.76, sin(rad) * 1.98)
		_spawn(f_root, DUNGEON_PATH + "candle_triple.gltf", cpos, ang_deg, Vector3(0.55, 0.55, 0.55))

	Arch.attach_contact_shadow(f_root, 2.85, 0.03)

	var fl := OmniLight3D.new()
	fl.position = center + Vector3(0.0, 2.3, 0.0)
	fl.light_color = Color(0.35, 0.92, 1.0, 1.0)
	fl.light_energy = 2.2
	fl.omni_range = 10.5
	_vis_root.add_child(fl)


func _build_npcs_and_portals() -> void:
	# 1. NPC Master Glim (kanan alun-alun dekat pintu masuk selatan)
	var glim := GuideNPCScript.new()
	glim.name = "MasterGlim_Hub"
	glim.position = Vector3(3.4, 0.0, 7.6)
	var trig := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.85
	trig.shape = sph
	trig.position.y = 0.8
	glim.add_child(trig)
	add_child(glim)

	# 2. NPC Barnaby si Pandai Topi (sisi Barat depan meja toko!)
	var shop := ShopNPCScript.new()
	shop.name = "BarnabyShopNPC"
	shop.position = Vector3(-7.4, 0.0, -0.4)
	shop.rotation_degrees.y = 90.0
	add_child(shop)

	# 3. Papan Misi & Trofi (sisi Timur alun-alun!)
	var board := QuestBoardScript.new()
	board.name = "VillageQuestBoard"
	board.position = Vector3(7.6, 0.0, 0.4)
	board.rotation_degrees.y = -90.0
	add_child(board)

	# 4. 3 Portal Dunia di Teras Utara (Z = -12.6)
	var p1 := WorldPortalScript.new()
	p1.name = "Portal_Stage1_1"
	p1.position = Vector3(0.0, 0.0, -12.6)
	p1.stage_code = "STAGE 1-1"
	p1.stage_title = "Menara Reruntuhan Malam"
	p1.target_scene = "res://scenes/levels/dungeon_01.tscn"
	p1.portal_color = Color(0.28, 0.92, 1.0, 1.0)
	p1.is_unlocked = true
	add_child(p1)

	var p2 := WorldPortalScript.new()
	p2.name = "Portal_Stage1_2"
	p2.position = Vector3(-8.5, 0.0, -12.2)
	p2.rotation_degrees.y = 18.0
	p2.stage_code = "STAGE 1-2"
	p2.stage_title = "Hutan Kabut & Ngarai Kuno"
	p2.target_scene = "res://scenes/levels/dungeon_02.tscn"
	p2.portal_color = Color(0.32, 0.94, 0.56, 1.0)
	p2.is_unlocked = SaveData.is_stage2_unlocked()
	p2.locked_message = "Tamatkan Stage 1-1 (Menara Reruntuhan Malam) terlebih dahulu untuk membuka segel Hutan Kabut!"
	add_child(p2)

	var p3 := WorldPortalScript.new()
	p3.name = "Portal_Stage1_3"
	p3.position = Vector3(8.5, 0.0, -12.2)
	p3.rotation_degrees.y = -18.0
	p3.stage_code = "STAGE 1-3"
	p3.stage_title = "Benteng Kristal Beku"
	p3.target_scene = "res://scenes/levels/dungeon_03.tscn"
	p3.portal_color = Color(0.76, 0.42, 1.0, 1.0)
	p3.is_unlocked = SaveData.is_stage3_unlocked()
	p3.locked_message = "Tamatkan Stage 1-2 (Hutan Kabut & Ngarai Kuno) terlebih dahulu untuk membuka segel Benteng Kristal Beku!"
	add_child(p3)
