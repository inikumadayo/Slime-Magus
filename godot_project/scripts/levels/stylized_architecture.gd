extends RefCounted
class_name StylizedArchitecture

## Modul Arsitektur Prosedural & Penyatuan Art Style Anti-Roblox!
## - Membangun tembok batu bertingkat, pilaster/penopang, plinth bawah, cornice atas,
##   gerbang lengkung gotik, pilar oktagonal, dan medan bukit hutan ber-triplanar shader.
## - Semua UV dihitung berdasarkan ukuran dunia (meter) agar tekstur batu/kayu tidak melar!
## - Menyediakan utilitas penyeragaman material agar aset KayKit & Medieval Village menyatu.

const TEX_DIR := "res://assets/models/medieval_village/"
const SHADER_MASONRY := "res://assets/shaders/stylized_masonry.gdshader"
const SHADER_TERRAIN := "res://assets/shaders/stylized_terrain.gdshader"
const SHADER_ARCANE := "res://assets/shaders/arcane_rune_glow.gdshader"
const SHADER_TOON := "res://assets/shaders/toon_surface.gdshader"
const SHADER_OUTLINE := "res://assets/shaders/toon_outline.gdshader"

static var _biome_cache: Dictionary = {}
static var _tex_cache: Dictionary = {}
static var _box_mesh_cache: Dictionary = {}
static var _unified_mat_cache: Dictionary = {}
static var _shadow_mat: StandardMaterial3D = null


static func _get_tex(file_name: String) -> Texture2D:
	if _tex_cache.has(file_name):
		return _tex_cache[file_name] as Texture2D
	var full := TEX_DIR + file_name
	if ResourceLoader.exists(full):
		var t := load(full) as Texture2D
		_tex_cache[file_name] = t
		return t
	return null


static func _make_masonry_mat(
	albedo_file: String,
	normal_file: String,
	tint: Color,
	grime: Color,
	top_col: Color,
	rim_col: Color,
	grime_h: float,
	grime_str: float,
	top_str: float,
	rim_str: float,
	vein_col: Color = Color(0.4, 0.72, 1.0),
	vein_str: float = 0.0,
	uv_s: float = 1.0,
	norm_d: float = 1.2,
	ground_y: float = 0.0
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER_MASONRY) as Shader
	var a_tex := _get_tex(albedo_file)
	var n_tex := _get_tex(normal_file)
	var br_tex := _get_tex("T_BrushedNoise.png")
	if a_tex:
		mat.set_shader_parameter("albedo_tex", a_tex)
	if n_tex:
		mat.set_shader_parameter("normal_tex", n_tex)
	if br_tex:
		mat.set_shader_parameter("noise_tex", br_tex)
	mat.set_shader_parameter("base_tint", tint)
	mat.set_shader_parameter("grime_color", grime)
	mat.set_shader_parameter("top_color", top_col)
	mat.set_shader_parameter("rim_color", rim_col)
	mat.set_shader_parameter("vein_color", vein_col)
	mat.set_shader_parameter("grime_height", grime_h)
	mat.set_shader_parameter("grime_strength", grime_str)
	mat.set_shader_parameter("top_blend_strength", top_str)
	mat.set_shader_parameter("rim_strength", rim_str)
	mat.set_shader_parameter("vein_strength", vein_str)
	mat.set_shader_parameter("uv_scale", uv_s)
	mat.set_shader_parameter("normal_depth", norm_d)
	mat.set_shader_parameter("ground_y", ground_y)
	mat.set_shader_parameter("painterly_strength", 0.22)
	return mat


static func get_biome_materials(biome: String) -> Dictionary:
	if _biome_cache.has(biome):
		return _biome_cache[biome] as Dictionary

	var wall_tint := Color(0.46, 0.46, 0.54)
	var trim_tint := Color(0.38, 0.39, 0.46)
	var grime := Color(0.14, 0.18, 0.15)
	var top_col := Color(0.24, 0.32, 0.23)
	var rim_col := Color(0.45, 0.58, 0.85)
	var vein_col := Color(0.45, 0.78, 1.0)
	var vein_str := 0.0
	var top_str := 0.36
	var flat_col := Color(0.22, 0.32, 0.22)
	var flat_acc := Color(0.14, 0.22, 0.16)
	var cliff_col := Color(0.28, 0.30, 0.35)
	var low_tint := Color(0.08, 0.11, 0.14)

	match biome:
		"hub":
			wall_tint = Color(0.56, 0.54, 0.52)
			trim_tint = Color(0.44, 0.43, 0.45)
			grime = Color(0.18, 0.28, 0.16)
			top_col = Color(0.26, 0.38, 0.22)
			rim_col = Color(0.50, 0.58, 0.86)
			top_str = 0.42
			flat_col = Color(0.26, 0.38, 0.24)
			flat_acc = Color(0.16, 0.25, 0.17)
			cliff_col = Color(0.34, 0.32, 0.34)
			low_tint = Color(0.10, 0.13, 0.16)
		"ruins":
			wall_tint = Color(0.44, 0.45, 0.54)
			trim_tint = Color(0.34, 0.35, 0.44)
			grime = Color(0.14, 0.18, 0.15)
			top_col = Color(0.22, 0.28, 0.24)
			rim_col = Color(0.42, 0.52, 0.82)
			top_str = 0.38
			flat_col = Color(0.20, 0.29, 0.20)
			flat_acc = Color(0.12, 0.18, 0.15)
			cliff_col = Color(0.25, 0.26, 0.34)
			low_tint = Color(0.06, 0.08, 0.12)
		"mist":
			wall_tint = Color(0.36, 0.45, 0.44)
			trim_tint = Color(0.28, 0.36, 0.36)
			grime = Color(0.14, 0.28, 0.20)
			top_col = Color(0.18, 0.38, 0.24)
			rim_col = Color(0.36, 0.72, 0.74)
			top_str = 0.58
			flat_col = Color(0.18, 0.32, 0.24)
			flat_acc = Color(0.10, 0.20, 0.18)
			cliff_col = Color(0.22, 0.28, 0.29)
			low_tint = Color(0.06, 0.12, 0.14)
		"ice":
			wall_tint = Color(0.42, 0.50, 0.68)
			trim_tint = Color(0.32, 0.40, 0.58)
			grime = Color(0.18, 0.26, 0.44)
			top_col = Color(0.82, 0.90, 0.98)
			rim_col = Color(0.56, 0.76, 1.0)
			vein_col = Color(0.55, 0.46, 1.0)
			vein_str = 0.52
			top_str = 0.62
			flat_col = Color(0.58, 0.68, 0.84)
			flat_acc = Color(0.34, 0.44, 0.64)
			cliff_col = Color(0.26, 0.32, 0.48)
			low_tint = Color(0.14, 0.18, 0.34)

	var wall_mat := _make_masonry_mat(
		"T_UnevenBrick_BaseColor.png", "T_UnevenBrick_Normal.png",
		wall_tint, grime, top_col, rim_col, 1.45, 0.48, top_str, 0.16, vein_col, vein_str, 1.0, 1.25
	)
	var trim_mat := _make_masonry_mat(
		"T_RockTrim_BaseColor.png", "T_RockTrim_Normal.png",
		trim_tint, grime, top_col, rim_col, 1.1, 0.42, top_str * 1.1, 0.19, vein_col, vein_str * 0.45, 1.0, 1.35
	)
	var wood_mat := _make_masonry_mat(
		"T_WoodTrim_BaseColor.png", "T_WoodTrim_Normal.png",
		Color(0.68, 0.54, 0.40), Color(0.22, 0.14, 0.10), Color(0.35, 0.32, 0.26), Color(0.65, 0.52, 0.38),
		0.8, 0.28, 0.18, 0.10, vein_col, 0.0, 1.0, 1.1
	)
	var roof_mat := _make_masonry_mat(
		"T_RoundTiles_BaseColor.png", "T_RoundTiles_Normal.png",
		Color(0.64, 0.36, 0.28) if biome != "ice" else Color(0.36, 0.46, 0.68),
		Color(0.18, 0.14, 0.16), top_col, rim_col, 0.5, 0.18, 0.35, 0.14, vein_col, 0.0, 1.0, 1.2
	)

	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.16, 0.17, 0.22, 1.0)
	iron_mat.metallic = 0.45
	iron_mat.roughness = 0.62

	var terrain_mat := ShaderMaterial.new()
	terrain_mat.shader = load(SHADER_TERRAIN) as Shader
	var tn_tex := _get_tex("T_Noise_Terrain.png")
	var rk_tex := _get_tex("T_RockTrim_BaseColor.png")
	var br_tex := _get_tex("T_BrushedNoise.png")
	if tn_tex:
		terrain_mat.set_shader_parameter("flat_tex", tn_tex)
	if rk_tex:
		terrain_mat.set_shader_parameter("cliff_tex", rk_tex)
	if br_tex:
		terrain_mat.set_shader_parameter("noise_tex", br_tex)
	terrain_mat.set_shader_parameter("flat_color", flat_col)
	terrain_mat.set_shader_parameter("flat_accent_color", flat_acc)
	terrain_mat.set_shader_parameter("cliff_color", cliff_col)
	terrain_mat.set_shader_parameter("low_tint", low_tint)

	var result := {
		"wall": wall_mat,
		"trim": trim_mat,
		"wood": wood_mat,
		"roof": roof_mat,
		"dark_iron": iron_mat,
		"terrain": terrain_mat,
	}
	_biome_cache[biome] = result
	return result


static func make_arcane_material(
	primary: Color,
	secondary: Color,
	swirl_speed: float = 1.5,
	alpha_val: float = 0.90,
	edge_glow: float = 1.4,
	is_portal_disc: bool = false
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER_ARCANE) as Shader
	mat.set_shader_parameter("primary_color", primary)
	mat.set_shader_parameter("secondary_color", secondary)
	mat.set_shader_parameter("swirl_speed", swirl_speed)
	mat.set_shader_parameter("alpha_val", alpha_val)
	mat.set_shader_parameter("edge_glow", edge_glow)
	mat.set_shader_parameter("is_portal_disc", is_portal_disc)
	return mat


static func make_toon_material(
	albedo: Color,
	rim: Color = Color(0.9, 0.95, 1.0),
	rim_str: float = 0.42,
	emission_col: Color = Color.BLACK,
	emission_str: float = 0.0,
	rough_val: float = 0.52,
	with_outline: bool = true,
	outline_width: float = 0.024
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER_TOON) as Shader
	mat.set_shader_parameter("albedo_color", albedo)
	mat.set_shader_parameter("rim_color", rim)
	mat.set_shader_parameter("rim_strength", rim_str)
	mat.set_shader_parameter("rim_power", 3.0)
	mat.set_shader_parameter("emission_color", emission_col)
	mat.set_shader_parameter("emission_strength", emission_str)
	mat.set_shader_parameter("roughness_value", rough_val)
	if with_outline:
		var out_mat := ShaderMaterial.new()
		out_mat.shader = load(SHADER_OUTLINE) as Shader
		out_mat.set_shader_parameter("outline_color", Color(0.09, 0.07, 0.14, 1.0))
		out_mat.set_shader_parameter("outline_width", outline_width)
		mat.next_pass = out_mat
	return mat


static func create_world_uv_box(size: Vector3, tile_m: float = 2.6) -> ArrayMesh:
	var key := "%0.2f_%0.2f_%0.2f_%0.2f" % [size.x, size.y, size.z, tile_m]
	if _box_mesh_cache.has(key):
		return _box_mesh_cache[key] as ArrayMesh

	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var sx := size.x / tile_m
	var sy := size.y / tile_m
	var sz := size.z / tile_m

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 6 faces with outward CCW winding & metric world-scale UVs
	var faces: Array = [
		# Front (+Z)
		[Vector3(0, 0, 1), Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz), sx, sy],
		# Back (-Z)
		[Vector3(0, 0, -1), Vector3(hx, -hy, -hz), Vector3(-hx, -hy, -hz), Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz), sx, sy],
		# Right (+X)
		[Vector3(1, 0, 0), Vector3(hx, -hy, hz), Vector3(hx, -hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz), sz, sy],
		# Left (-X)
		[Vector3(-1, 0, 0), Vector3(-hx, -hy, -hz), Vector3(-hx, -hy, hz), Vector3(-hx, hy, hz), Vector3(-hx, hy, -hz), sz, sy],
		# Top (+Y)
		[Vector3(0, 1, 0), Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, hy, -hz), Vector3(-hx, hy, -hz), sx, sz],
		# Bottom (-Y)
		[Vector3(0, -1, 0), Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz), Vector3(-hx, -hy, hz), sx, sz],
	]

	for f in faces:
		var n: Vector3 = f[0]
		var v0: Vector3 = f[1]
		var v1: Vector3 = f[2]
		var v2: Vector3 = f[3]
		var v3: Vector3 = f[4]
		var uw: float = f[5]
		var vh: float = f[6]

		# Godot 4 front-face winding is CLOCKWISE (CW) when viewed from outside.
		st.set_normal(n)
		st.set_uv(Vector2(0.0, vh))
		st.add_vertex(v0)
		st.set_normal(n)
		st.set_uv(Vector2(0.0, 0.0))
		st.add_vertex(v3)
		st.set_normal(n)
		st.set_uv(Vector2(uw, 0.0))
		st.add_vertex(v2)

		st.set_normal(n)
		st.set_uv(Vector2(0.0, vh))
		st.add_vertex(v0)
		st.set_normal(n)
		st.set_uv(Vector2(uw, 0.0))
		st.add_vertex(v2)
		st.set_normal(n)
		st.set_uv(Vector2(uw, vh))
		st.add_vertex(v1)

	st.generate_tangents()
	var mesh := st.commit()
	_box_mesh_cache[key] = mesh
	return mesh


static func _add_box_mesh(parent: Node3D, size: Vector3, local_pos: Vector3, mat: Material, tile_m: float = 2.6) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = create_world_uv_box(size, tile_m)
	mi.material_override = mat
	mi.position = local_pos
	parent.add_child(mi)
	return mi


static func _add_collider(phys_parent: Node, pos: Vector3, size: Vector3, rot_deg_y: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	body.rotation_degrees.y = rot_deg_y
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = size
	col.shape = shp
	body.add_child(col)
	phys_parent.add_child(body)


static func build_masonry_wall(
	vis_parent: Node3D,
	phys_parent: Node,
	p1: Vector3,
	p2: Vector3,
	base_y: float,
	height: float = 5.6,
	biome: String = "ruins",
	style: String = "normal",
	thickness: float = 0.95,
	add_collider: bool = true
) -> Node3D:
	var diff := p2 - p1
	var length: float = Vector2(diff.x, diff.z).length()
	if length < 0.25:
		return null

	var mid := (p1 + p2) * 0.5
	var angle_rad: float = atan2(diff.x, diff.z)
	var rot_deg: float = rad_to_deg(angle_rad) - 90.0

	if add_collider and phys_parent != null:
		var col_h := maxf(height, 3.8) if style == "village_low" else (height + 0.45)
		var col_thick := thickness + (0.50 if style == "village_low" else 0.40)
		var col_len := length + 0.24
		_add_collider(phys_parent, Vector3(mid.x, base_y + col_h * 0.5, mid.z), Vector3(col_len, col_h, col_thick), rot_deg)

	var mats := get_biome_materials(biome)
	var wall_mat: Material = mats["wall"]
	var trim_mat: Material = mats["trim"]
	var wood_mat: Material = mats["wood"]
	var iron_mat: Material = mats["dark_iron"]

	var root := Node3D.new()
	root.position = Vector3(mid.x, base_y, mid.z)
	root.rotation_degrees.y = rot_deg
	vis_parent.add_child(root)

	if style == "village_low":
		var h_low := minf(height, 1.32)
		_add_box_mesh(root, Vector3(length, 0.34, thickness + 0.16), Vector3(0.0, 0.17, 0.0), trim_mat, 2.2)
		_add_box_mesh(root, Vector3(length, h_low - 0.26, thickness), Vector3(0.0, (h_low - 0.26) * 0.5 + 0.16, 0.0), wall_mat, 2.0)
		_add_box_mesh(root, Vector3(length + 0.14, 0.22, thickness + 0.28), Vector3(0.0, h_low + 0.05, 0.0), trim_mat, 2.2)
		# Decorative timber rail above low cobblestone wall
		_add_box_mesh(root, Vector3(length, 0.12, 0.16), Vector3(0.0, h_low + 0.42, 0.0), wood_mat, 2.4)
		var pier_count: int = maxi(2, int(round(length / 4.2)) + 1)
		for i in range(pier_count):
			var t := float(i) / float(maxi(1, pier_count - 1))
			var px := lerpf(-length * 0.5 + 0.28, length * 0.5 - 0.28, t)
			_add_box_mesh(root, Vector3(0.68, h_low + 0.48, thickness + 0.30), Vector3(px, (h_low + 0.48) * 0.5, 0.0), trim_mat, 1.8)
			_add_box_mesh(root, Vector3(0.84, 0.20, thickness + 0.46), Vector3(px, h_low + 0.56, 0.0), trim_mat, 1.8)
		return root

	# 1. Stepped stone plinth (heavy foundation baseboard)
	var plinth_h := minf(0.56, height * 0.24)
	_add_box_mesh(root, Vector3(length + 0.08, plinth_h, thickness + 0.24), Vector3(0.0, plinth_h * 0.5, 0.0), trim_mat, 2.4)

	# 2. Main world-UV masonry core
	_add_box_mesh(root, Vector3(length, height, thickness), Vector3(0.0, height * 0.5, 0.0), wall_mat, 2.5)

	# 3. Overhanging top cornice / coping stone
	var cornice_h := minf(0.32, height * 0.14)
	_add_box_mesh(root, Vector3(length + 0.14, cornice_h, thickness + 0.28), Vector3(0.0, height + cornice_h * 0.35, 0.0), trim_mat, 2.4)

	# 4. Buttress pilasters along wall every ~4.4m
	var spacing := 4.4
	var p_count := maxi(2, int(round(length / spacing)) + 1)
	if length < 3.6:
		p_count = 2
	for i in range(p_count):
		var t := float(i) / float(maxi(1, p_count - 1))
		var px := lerpf(-length * 0.5 + 0.30, length * 0.5 - 0.30, t)
		_add_box_mesh(root, Vector3(0.62, height + 0.18, thickness + 0.34), Vector3(px, (height + 0.18) * 0.5, 0.0), trim_mat, 2.2)
		_add_box_mesh(root, Vector3(0.78, 0.42, thickness + 0.50), Vector3(px, 0.21, 0.0), trim_mat, 2.0)
		_add_box_mesh(root, Vector3(0.78, 0.28, thickness + 0.48), Vector3(px, height + 0.18, 0.0), trim_mat, 2.0)

	# 5. Architectural silhouette accents by style
	if style == "crypt":
		# Mid-wall stringcourse ledge & dark recessed niches
		_add_box_mesh(root, Vector3(length + 0.08, 0.24, thickness + 0.22), Vector3(0.0, height * 0.52, 0.0), trim_mat, 2.4)
		for i in range(p_count - 1):
			var tx0 := lerpf(-length * 0.5 + 0.30, length * 0.5 - 0.30, float(i) / float(maxi(1, p_count - 1)))
			var tx1 := lerpf(-length * 0.5 + 0.30, length * 0.5 - 0.30, float(i + 1) / float(maxi(1, p_count - 1)))
			var bay_w := (tx1 - tx0) - 0.85
			if bay_w > 1.0:
				var cx := (tx0 + tx1) * 0.5
				_add_box_mesh(root, Vector3(bay_w, 1.85, thickness + 0.08), Vector3(cx, height * 0.30, 0.0), iron_mat, 2.0)
	elif style == "ruined" or style == "canyon" or style == "varied":
		# Organic castle merlons along wall crest
		var merlon_count := maxi(1, int(floor(length / 2.2)))
		for m in range(merlon_count):
			if (m + int(mid.z)) % 3 == 1 and style == "ruined":
				continue # Broken silhouette gap!
			var mx := lerpf(-length * 0.5 + 1.0, length * 0.5 - 1.0, (float(m) + 0.5) / float(merlon_count))
			var mh := 0.55 if m % 2 == 0 else 0.78
			_add_box_mesh(root, Vector3(1.12, mh, thickness + 0.14), Vector3(mx, height + cornice_h * 0.7 + mh * 0.45, 0.0), wall_mat, 2.0)
			_add_box_mesh(root, Vector3(1.24, 0.14, thickness + 0.24), Vector3(mx, height + cornice_h * 0.7 + mh * 0.9, 0.0), trim_mat, 2.0)
	elif style == "sanctum" or style == "citadel":
		# Crenellated battlements + vertical recessed relief/glowing crystal slits
		var batt_count := maxi(2, int(floor(length / 2.4)))
		for b in range(batt_count):
			var bx := lerpf(-length * 0.5 + 0.9, length * 0.5 - 0.9, (float(b) + 0.5) / float(batt_count))
			_add_box_mesh(root, Vector3(1.05, 0.85, thickness + 0.16), Vector3(bx, height + cornice_h * 0.65 + 0.42, 0.0), wall_mat, 2.0)
			_add_box_mesh(root, Vector3(1.18, 0.18, thickness + 0.26), Vector3(bx, height + cornice_h * 0.65 + 0.88, 0.0), trim_mat, 2.0)
		if biome == "ice":
			var slit_mat := make_arcane_material(Color(0.55, 0.92, 1.0), Color(0.62, 0.35, 1.0), 1.1, 0.92, 1.35, false)
			for i in range(p_count - 1):
				var tx0 := lerpf(-length * 0.5 + 0.30, length * 0.5 - 0.30, float(i) / float(maxi(1, p_count - 1)))
				var tx1 := lerpf(-length * 0.5 + 0.30, length * 0.5 - 0.30, float(i + 1) / float(maxi(1, p_count - 1)))
				var cx := (tx0 + tx1) * 0.5
				if (tx1 - tx0) > 2.2:
					_add_box_mesh(root, Vector3(0.22, height * 0.42, thickness + 0.08), Vector3(cx, height * 0.56, 0.0), slit_mat, 1.0)
	else:
		# Subtle horizontal stringcourse belt on normal walls
		if height >= 3.2:
			_add_box_mesh(root, Vector3(length + 0.06, 0.22, thickness + 0.18), Vector3(0.0, height * 0.58, 0.0), trim_mat, 2.4)

	return root


static func build_doorway_arch(
	vis_parent: Node3D,
	phys_parent: Node,
	pos: Vector3,
	rot_y: float,
	opening_w: float = 4.4,
	opening_h: float = 3.1,
	total_h: float = 6.0,
	biome: String = "ruins",
	add_overhead_collider: bool = true
) -> Node3D:
	var mats := get_biome_materials(biome)
	var wall_mat: Material = mats["wall"]
	var trim_mat: Material = mats["trim"]

	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y
	vis_parent.add_child(root)

	var jamb_w := 0.96
	var depth := 1.32
	var half_span := opening_w * 0.5 + jamb_w * 0.5
	var top_h := maxf(0.8, total_h - opening_h)

	# Left & Right stepped Gothic jamb piers
	for side in [-1.0, 1.0]:
		var jx: float = side * half_span
		_add_box_mesh(root, Vector3(jamb_w, total_h + 0.2, depth), Vector3(jx, (total_h + 0.2) * 0.5, 0.0), trim_mat, 2.2)
		_add_box_mesh(root, Vector3(jamb_w + 0.26, 0.55, depth + 0.24), Vector3(jx, 0.275, 0.0), trim_mat, 2.0)
		_add_box_mesh(root, Vector3(jamb_w + 0.24, 0.34, depth + 0.22), Vector3(jx, opening_h - 0.12, 0.0), trim_mat, 2.0)
		_add_box_mesh(root, Vector3(jamb_w + 0.32, 0.36, depth + 0.32), Vector3(jx, total_h + 0.32, 0.0), trim_mat, 2.0)
		# Beveled inner corbel brackets forming a Gothic shoulder arch
		var corbel := _add_box_mesh(root, Vector3(0.68, 0.62, depth - 0.08), Vector3(side * (opening_w * 0.5 - 0.16), opening_h - 0.28, 0.0), trim_mat, 1.8)
		corbel.rotation_degrees.z = side * 34.0
		if phys_parent != null:
			var world_off := Vector3(jx, total_h * 0.5, 0.0).rotated(Vector3.UP, deg_to_rad(rot_y))
			_add_collider(phys_parent, pos + world_off, Vector3(jamb_w + 0.30, total_h, depth + 0.28), rot_y)

	# Spandrel wall above doorway + carved lintel + central keystone
	_add_box_mesh(root, Vector3(opening_w + jamb_w * 2.0 + 0.2, 0.52, depth + 0.14), Vector3(0.0, opening_h + 0.24, 0.0), trim_mat, 2.2)
	_add_box_mesh(root, Vector3(opening_w + 0.4, top_h, depth - 0.22), Vector3(0.0, opening_h + top_h * 0.5, 0.0), wall_mat, 2.4)
	_add_box_mesh(root, Vector3(opening_w + jamb_w * 2.0 + 0.5, 0.36, depth + 0.34), Vector3(0.0, total_h + 0.14, 0.0), trim_mat, 2.4)
	# Keystone crest in the center of the lintel
	_add_box_mesh(root, Vector3(0.76, 1.05, depth + 0.30), Vector3(0.0, opening_h + 0.36, 0.0), trim_mat, 1.8)

	if add_overhead_collider and phys_parent != null:
		var over_off := Vector3(0.0, opening_h + top_h * 0.5, 0.0).rotated(Vector3.UP, deg_to_rad(rot_y))
		_add_collider(phys_parent, pos + over_off, Vector3(opening_w + 0.4, top_h, 1.05), rot_y)

	return root


static func build_stone_pillar(
	vis_parent: Node3D,
	phys_parent: Node,
	pos: Vector3,
	height: float = 4.6,
	radius: float = 0.68,
	biome: String = "ruins",
	add_collider: bool = true
) -> Node3D:
	var mats := get_biome_materials(biome)
	var wall_mat: Material = mats["wall"]
	var trim_mat: Material = mats["trim"]

	var root := Node3D.new()
	root.position = pos
	vis_parent.add_child(root)

	# Stepped square stone base plinth
	_add_box_mesh(root, Vector3(radius * 2.55, 0.42, radius * 2.55), Vector3(0.0, 0.21, 0.0), trim_mat, 1.8)
	_add_box_mesh(root, Vector3(radius * 2.15, 0.34, radius * 2.15), Vector3(0.0, 0.59, 0.0), trim_mat, 1.8)

	# Octagonal fluted masonry shaft
	var shaft_h := maxf(1.2, height - 1.35)
	var shaft := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius * 0.88
	cyl.bottom_radius = radius * 0.96
	cyl.height = shaft_h
	cyl.radial_segments = 8
	cyl.material = wall_mat
	shaft.mesh = cyl
	shaft.position.y = 0.76 + shaft_h * 0.5
	root.add_child(shaft)

	# Mid-shaft stone collar ring
	var collar := MeshInstance3D.new()
	var col_m := CylinderMesh.new()
	col_m.top_radius = radius * 1.08
	col_m.bottom_radius = radius * 1.08
	col_m.height = 0.26
	col_m.radial_segments = 8
	col_m.material = trim_mat
	collar.mesh = col_m
	collar.position.y = 0.76 + shaft_h * 0.52
	root.add_child(collar)

	# Two-tier Gothic capital
	_add_box_mesh(root, Vector3(radius * 2.1, 0.34, radius * 2.1), Vector3(0.0, height - 0.56, 0.0), trim_mat, 1.8)
	_add_box_mesh(root, Vector3(radius * 2.6, 0.32, radius * 2.6), Vector3(0.0, height - 0.22, 0.0), trim_mat, 1.8)

	attach_contact_shadow(root, radius * 1.85, 0.03)

	if add_collider and phys_parent != null:
		_add_collider(phys_parent, pos + Vector3(0.0, height * 0.5, 0.0), Vector3(radius * 2.65, height, radius * 2.65), 0.0)

	return root


static func build_sculpted_outer_terrain(
	vis_parent: Node3D,
	phys_parent: Node,
	biome: String,
	flat_rects: Array[Rect2],
	center_z: float,
	size_x: float,
	size_z: float,
	base_y: float = -0.1,
	hill_height: float = 9.0,
	add_floor_collider: bool = false
) -> MeshInstance3D:
	var segs := 52
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var step_x := size_x / float(segs)
	var step_z := size_z / float(segs)
	var start_x := -size_x * 0.5
	var start_z := center_z - size_z * 0.5

	for gz in range(segs + 1):
		var vz := start_z + float(gz) * step_z
		for gx in range(segs + 1):
			var vx := start_x + float(gx) * step_x
			var min_d := 99999.0
			for r in flat_rects:
				var dx := maxf(maxf(r.position.x - vx, 0.0), vx - (r.position.x + r.size.x))
				var dz := maxf(maxf(r.position.y - vz, 0.0), vz - (r.position.y + r.size.y))
				var d := sqrt(dx * dx + dz * dz)
				if d < min_d:
					min_d = d
			var t := clampf((min_d - 1.5) / 16.0, 0.0, 1.0)
			var blend := t * t * (3.0 - 2.0 * t)
			var ridge := 0.52 + 0.30 * sin(vx * 0.075 + vz * 0.055) + 0.22 * cos(vx * 0.042 - vz * 0.088) + 0.14 * sin((vx - vz) * 0.16)
			ridge = clampf(ridge, 0.05, 1.25)
			var vy := base_y + blend * hill_height * ridge
			verts.append(Vector3(vx, vy, vz))
			uvs.append(Vector2(vx * 0.08, vz * 0.08))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var row := segs + 1
	for gz in range(segs):
		for gx in range(segs):
			var i0 := gz * row + gx
			var i1 := i0 + 1
			var i2 := i0 + row
			var i3 := i2 + 1

			st.set_uv(uvs[i0]); st.add_vertex(verts[i0])
			st.set_uv(uvs[i1]); st.add_vertex(verts[i1])
			st.set_uv(uvs[i3]); st.add_vertex(verts[i3])

			st.set_uv(uvs[i0]); st.add_vertex(verts[i0])
			st.set_uv(uvs[i3]); st.add_vertex(verts[i3])
			st.set_uv(uvs[i2]); st.add_vertex(verts[i2])

	st.generate_normals()
	var mesh := st.commit()
	var mats := get_biome_materials(biome)
	var t_mat := mats["terrain"] as ShaderMaterial
	if t_mat:
		t_mat.set_shader_parameter("base_y", base_y)

	var mi := MeshInstance3D.new()
	mi.name = "SculptedOuterTerrain_" + biome
	mi.mesh = mesh
	mi.material_override = t_mat
	vis_parent.add_child(mi)

	if add_floor_collider and phys_parent != null:
		_add_collider(phys_parent, Vector3(0.0, base_y - 0.5, center_z), Vector3(size_x, 1.0, size_z), 0.0)

	return mi


static func build_crystal_cluster(
	parent: Node3D,
	pos: Vector3,
	scale_val: float,
	primary_col: Color,
	secondary_col: Color,
	seed_val: int = 1
) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * scale_val
	parent.add_child(root)

	# Dark rocky socket base
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.20, 0.22, 0.29, 1.0)
	rock_mat.roughness = 0.92
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.58
	bm.bottom_radius = 0.78
	bm.height = 0.36
	bm.radial_segments = 7
	bm.material = rock_mat
	base.mesh = bm
	base.position.y = 0.16
	root.add_child(base)

	var c_mat := make_arcane_material(primary_col, secondary_col, 1.15, 0.94, 1.55, false)

	var spire_specs: Array = [
		[Vector3(0.0, 0.95, 0.0), Vector3(0.04, 0.0, -0.05), 0.28, 2.0],
		[Vector3(-0.34, 0.62, 0.22), Vector3(0.26, 0.4, 0.28), 0.20, 1.32],
		[Vector3(0.32, 0.58, -0.18), Vector3(-0.22, -0.6, -0.30), 0.19, 1.24],
		[Vector3(0.18, 0.46, 0.34), Vector3(0.34, 1.1, -0.18), 0.15, 0.98],
		[Vector3(-0.22, 0.42, -0.32), Vector3(-0.36, 2.0, 0.16), 0.14, 0.88],
	]
	for s in spire_specs:
		var sp := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.02
		cm.bottom_radius = float(s[2])
		cm.height = float(s[3]) * rng.randf_range(0.92, 1.12)
		cm.radial_segments = 6
		cm.material = c_mat
		sp.mesh = cm
		sp.position = s[0] as Vector3
		sp.rotation = s[1] as Vector3
		root.add_child(sp)

	return root


static func attach_contact_shadow(parent: Node3D, radius: float, y_offset: float = 0.03) -> MeshInstance3D:
	if _shadow_mat == null:
		var grad := Gradient.new()
		grad.colors = PackedColorArray([Color(0.02, 0.02, 0.05, 0.46), Color(0.02, 0.02, 0.05, 0.0)])
		grad.offsets = PackedFloat32Array([0.0, 1.0])
		var gtex := GradientTexture2D.new()
		gtex.gradient = grad
		gtex.fill = GradientTexture2D.FILL_RADIAL
		gtex.fill_from = Vector2(0.5, 0.5)
		gtex.fill_to = Vector2(1.0, 0.5)
		gtex.width = 64
		gtex.height = 64
		_shadow_mat = StandardMaterial3D.new()
		_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shadow_mat.albedo_texture = gtex
		_shadow_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var quad := QuadMesh.new()
	quad.size = Vector2(radius * 2.0, radius * 2.0)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = _shadow_mat
	mi.rotation_degrees.x = -90.0
	mi.position.y = y_offset
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func unify_asset_materials(root_node: Node, biome: String) -> void:
	if root_node == null:
		return
	var tint := Color(0.84, 0.82, 0.86)
	match biome:
		"hub":
			tint = Color(0.84, 0.80, 0.84)
		"ruins":
			tint = Color(0.76, 0.78, 0.88)
		"mist":
			tint = Color(0.74, 0.84, 0.82)
		"ice":
			tint = Color(0.78, 0.84, 0.98)

	_unify_recursive(root_node, biome, tint)


static func _unify_recursive(node: Node, biome: String, tint: Color) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.material_override == null:
			var sc := mi.mesh.get_surface_count()
			for si in range(sc):
				var mat := mi.get_active_material(si)
				if mat is StandardMaterial3D:
					var sm := mat as StandardMaterial3D
					if sm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
						continue
					# Skip transparent glowing FX & alpha cards that already look stylized
					if sm.emission_enabled and sm.emission_energy_multiplier >= 1.2:
						continue
					var key := "%s_%d" % [biome, sm.get_instance_id()]
					var cached: StandardMaterial3D = _unified_mat_cache.get(key) as StandardMaterial3D
					if cached == null:
						cached = sm.duplicate() as StandardMaterial3D
						cached.roughness = clampf(cached.roughness, 0.76, 0.96)
						cached.metallic = minf(cached.metallic, 0.28)
						if not cached.emission_enabled:
							cached.albedo_color = Color(
								cached.albedo_color.r * tint.r,
								cached.albedo_color.g * tint.g,
								cached.albedo_color.b * tint.b,
								cached.albedo_color.a
							)
						_unified_mat_cache[key] = cached
					mi.set_surface_override_material(si, cached)
	for child in node.get_children():
		_unify_recursive(child, biome, tint)


static func update_proximity_label(label: Label3D, owner_node: Node3D, fade_near: float = 5.5, fade_far: float = 10.5) -> void:
	if label == null or owner_node == null or not owner_node.is_inside_tree():
		return
	var players := owner_node.get_tree().get_nodes_in_group("player")
	if players.is_empty() or not (players[0] is Node3D):
		return
	var p := players[0] as Node3D
	var d := Vector2(p.global_position.x - owner_node.global_position.x, p.global_position.z - owner_node.global_position.z).length()
	var alpha := clampf(1.0 - (d - fade_near) / maxf(0.5, fade_far - fade_near), 0.0, 1.0)
	label.visible = alpha > 0.03
	if label.visible:
		label.modulate.a = alpha
		label.outline_modulate.a = alpha * 0.92


static func _merge_mesh_aabb(node: Node, acc_xform: Transform3D, has_any: bool, merged: AABB) -> Array:
	var cur := acc_xform
	if node is Node3D:
		cur = acc_xform * (node as Node3D).transform
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			var local_box := mi.mesh.get_aabb()
			var corners: Array[Vector3] = [
				local_box.position,
				local_box.position + Vector3(local_box.size.x, 0, 0),
				local_box.position + Vector3(0, local_box.size.y, 0),
				local_box.position + Vector3(0, 0, local_box.size.z),
				local_box.position + Vector3(local_box.size.x, local_box.size.y, 0),
				local_box.position + Vector3(local_box.size.x, 0, local_box.size.z),
				local_box.position + Vector3(0, local_box.size.y, local_box.size.z),
				local_box.position + local_box.size,
			]
			for c in corners:
				var pt := cur * c
				if not has_any:
					merged = AABB(pt, Vector3.ZERO)
					has_any = true
				else:
					merged = merged.expand(pt)
	for child in node.get_children():
		var res := _merge_mesh_aabb(child, cur, has_any, merged)
		has_any = bool(res[0])
		merged = res[1] as AABB
	return [has_any, merged]


static func add_auto_collider(vis_inst: Node3D, phys_parent: Node, pad: float = 0.08) -> StaticBody3D:
	if vis_inst == null or phys_parent == null:
		return null
	var has_any := false
	var merged := AABB()
	for child in vis_inst.get_children():
		var res := _merge_mesh_aabb(child, Transform3D.IDENTITY, has_any, merged)
		has_any = bool(res[0])
		merged = res[1] as AABB
	if vis_inst is MeshInstance3D and (vis_inst as MeshInstance3D).mesh != null:
		var res0 := _merge_mesh_aabb(vis_inst, Transform3D.IDENTITY, has_any, merged)
		has_any = bool(res0[0])
		merged = res0[1] as AABB
	if not has_any:
		return null

	var scl := vis_inst.scale.abs()
	var size := Vector3(
		maxf(0.25, merged.size.x * scl.x + pad),
		maxf(0.30, merged.size.y * scl.y + pad * 0.5),
		maxf(0.25, merged.size.z * scl.z + pad)
	)
	var local_center := merged.position + merged.size * 0.5
	var scaled_center := Vector3(local_center.x * scl.x, local_center.y * scl.y, local_center.z * scl.z)
	var rot_y := 0.0
	var base_pos := Vector3.ZERO
	if vis_inst.is_inside_tree():
		rot_y = vis_inst.global_rotation.y
		base_pos = vis_inst.global_position
	else:
		var chain := Transform3D.IDENTITY
		var cur_n: Node = vis_inst
		while cur_n is Node3D:
			chain = (cur_n as Node3D).transform * chain
			cur_n = cur_n.get_parent()
		base_pos = chain.origin
		rot_y = chain.basis.get_euler().y
	var world_center := base_pos + scaled_center.rotated(Vector3.UP, rot_y)

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = world_center
	body.rotation_degrees.y = rad_to_deg(rot_y)
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = size
	col.shape = shp
	body.add_child(col)
	phys_parent.add_child(body)
	return body


static func spawn_dungeon_enemy(
	parent: Node,
	pos: Vector3,
	is_shield_guard: bool,
	hp: int,
	move_spd: float = 3.4,
	lunge_spd: float = 10.0
) -> CharacterBody3D:
	var enemy_script := load("res://scripts/enemies/dungeon_enemy.gd") as Script
	var skel_anim_script := load("res://scripts/enemies/kaykit_skeleton_animator.gd") as Script
	var skel_dir := "res://assets/models/kaykit_skeletons/"

	var enemy := CharacterBody3D.new()
	enemy.set_script(enemy_script)
	enemy.collision_layer = 16
	enemy.collision_mask = 19
	enemy.position = pos
	enemy.set("enemy_type", 1 if is_shield_guard else 0)
	enemy.set("max_hp", hp)
	enemy.set("has_shield", is_shield_guard)
	enemy.set("move_speed", move_spd)
	enemy.set("lunge_speed", lunge_spd)

	var vr := Node3D.new()
	vr.name = "VisualRoot"
	enemy.add_child(vr)

	var bm := MeshInstance3D.new()
	bm.name = "BodyMesh"
	vr.add_child(bm)

	if is_shield_guard:
		var sm := MeshInstance3D.new()
		sm.name = "ShieldMesh"
		var sph := SphereMesh.new()
		sph.radius = 1.18
		sph.height = 2.15
		var sh_mat := StandardMaterial3D.new()
		sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sh_mat.albedo_color = Color(0.96, 0.72, 0.22, 0.36)
		sh_mat.emission_enabled = true
		sh_mat.emission = Color(0.94, 0.64, 0.14, 1.0)
		sh_mat.emission_energy_multiplier = 1.2
		sph.material = sh_mat
		sm.mesh = sph
		vr.add_child(sm)

	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.52 if is_shield_guard else 0.48
	cap.height = 1.45 if is_shield_guard else 1.35
	col.shape = cap
	enemy.add_child(col)

	var lbl := Label3D.new()
	lbl.name = "StatusLabel"
	lbl.position = Vector3(0.0, 1.85 if is_shield_guard else 1.5, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 26
	lbl.outline_size = 6
	enemy.add_child(lbl)

	parent.add_child(enemy)

	var model_path := skel_dir + ("Skeleton_Warrior.glb" if is_shield_guard else "Skeleton_Minion.glb")
	if ResourceLoader.exists(model_path):
		var sc := load(model_path) as PackedScene
		if sc:
			var inst := sc.instantiate() as Node3D
			var s_val := 0.95 if is_shield_guard else 0.78
			inst.position = Vector3(0.0, -0.82 if is_shield_guard else -0.68, 0.0)
			inst.scale = Vector3(s_val, s_val, s_val)
			vr.add_child(inst)
			var anim: Node = skel_anim_script.new()
			anim.name = "SkeletonAnimator"
			inst.add_child(anim)
			if anim.call("setup_for_model", inst):
				anim.call("attach_to_hand", skel_dir + "Skeleton_Blade.gltf", "handslot.r", Vector3.ZERO, Vector3.ZERO, Vector3(s_val, s_val, s_val))
				if is_shield_guard:
					anim.call("attach_to_hand", skel_dir + "Skeleton_Shield_Large_A.gltf", "handslot.l", Vector3.ZERO, Vector3.ZERO, Vector3(s_val, s_val, s_val))
				if enemy.has_method("bind_skeleton_animator"):
					enemy.call("bind_skeleton_animator", anim)

	return enemy
