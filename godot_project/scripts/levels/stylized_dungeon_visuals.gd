extends Node3D
class_name StylizedDungeonVisuals

## Fase 3: Menerapkan gaya visual Stylized Toon + Cartoon Outline secara otomatis ke seluruh
## properti dungeon serta membangun obor dinding beranimasi & pilar dekoratif di tiap ruangan.

const TOON_SHADER: Shader = preload("res://assets/shaders/toon_surface.gdshader")
const OUTLINE_SHADER: Shader = preload("res://assets/shaders/toon_outline.gdshader")

var _outline_mat: ShaderMaterial = null
var _torch_lights: Array[OmniLight3D] = []
var _torch_flames: Array[MeshInstance3D] = []
var _time: float = 0.0


func _ready() -> void:
	_outline_mat = ShaderMaterial.new()
	_outline_mat.shader = OUTLINE_SHADER
	_outline_mat.set_shader_parameter("outline_color", Color(0.11, 0.09, 0.17, 1.0))
	_outline_mat.set_shader_parameter("outline_width", 0.025)

	_apply_toon_to_dungeon_props(get_parent())
	_build_dungeon_torches()


func _process(delta: float) -> void:
	_time += delta
	# Animasi kerlip api obor hangat di sepanjang dungeon
	for i in range(_torch_lights.size()):
		var flicker := sin(_time * 7.5 + float(i) * 1.9) * 0.16 + sin(_time * 13.0 + float(i) * 3.1) * 0.08
		_torch_lights[i].light_energy = 1.65 + flicker
		if i < _torch_flames.size():
			var s := 1.0 + flicker * 0.45
			_torch_flames[i].scale = Vector3(s, 1.0 + flicker * 0.85, s)


func _apply_toon_to_dungeon_props(root: Node) -> void:
	for child in root.get_children():
		# Jangan timpa Player (sudah punya toon shader khusus + FaceQuad) atau HUD
		if child.name == "Player" or child is CanvasLayer or child == self:
			continue
		_stylize_recursive(child)


func _stylize_recursive(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_inst := node as MeshInstance3D
		# Jangan timpa mesh yang warnanya berubah dinamis oleh script gameplay
		if mesh_inst.name in ["PlateMesh", "CoreMesh", "GemMesh"]:
			return
		var mat := mesh_inst.get_active_material(0)
		if mat is StandardMaterial3D:
			var std := mat as StandardMaterial3D
			# Lewati material transparan (perisai, gelombang kejut, ledakan, partikel)
			if std.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
				var toon := ShaderMaterial.new()
				toon.shader = TOON_SHADER
				toon.set_shader_parameter("albedo_color", std.albedo_color)
				toon.set_shader_parameter("rim_color", std.albedo_color.lightened(0.45))
				toon.set_shader_parameter("rim_strength", 0.25)
				toon.set_shader_parameter("rim_power", 3.5)
				toon.set_shader_parameter("roughness_value", std.roughness)
				if std.emission_enabled:
					toon.set_shader_parameter("emission_color", std.emission)
					toon.set_shader_parameter("emission_strength", std.emission_energy_multiplier * 0.65)
				# Tambahkan outline untuk objek prop/musuh (hindari lantai/dinding besar agar tetap rapi)
				var is_shell := mesh_inst.get_parent() and mesh_inst.get_parent().get_parent() and mesh_inst.get_parent().get_parent().name == "DungeonShell"
				if not is_shell:
					toon.next_pass = _outline_mat
				mesh_inst.set_surface_override_material(0, toon)

	for child in node.get_children():
		_stylize_recursive(child)


func _build_dungeon_torches() -> void:
	# Posisi obor dinding kiri & kanan di setiap ruangan (Ruangan 1 -> 4)
	var torch_z_positions: Array[float] = [3.5, -7.5, -16.0, -25.5, -36.5, -45.0, -54.0, -64.5]

	var bracket_mat := ShaderMaterial.new()
	bracket_mat.shader = TOON_SHADER
	bracket_mat.set_shader_parameter("albedo_color", Color(0.24, 0.22, 0.28, 1.0))
	bracket_mat.next_pass = _outline_mat

	var flame_mat := ShaderMaterial.new()
	flame_mat.shader = TOON_SHADER
	flame_mat.set_shader_parameter("albedo_color", Color(1.0, 0.72, 0.2, 1.0))
	flame_mat.set_shader_parameter("emission_color", Color(1.0, 0.56, 0.14, 1.0))
	flame_mat.set_shader_parameter("emission_strength", 2.2)

	var bracket_mesh := CylinderMesh.new()
	bracket_mesh.top_radius = 0.16
	bracket_mesh.bottom_radius = 0.08
	bracket_mesh.height = 0.55
	bracket_mesh.material = bracket_mat

	var flame_mesh := SphereMesh.new()
	flame_mesh.radius = 0.2
	flame_mesh.height = 0.46
	flame_mesh.material = flame_mat

	for z in torch_z_positions:
		for side in [-1.0, 1.0]:
			var torch_root := Node3D.new()
			torch_root.position = Vector3(side * 8.65, 2.1, z)
			add_child(torch_root)

			var holder := MeshInstance3D.new()
			holder.mesh = bracket_mesh
			torch_root.add_child(holder)

			var flame := MeshInstance3D.new()
			flame.mesh = flame_mesh
			flame.position = Vector3(0.0, 0.42, 0.0)
			torch_root.add_child(flame)
			_torch_flames.append(flame)

			var light := OmniLight3D.new()
			light.position = Vector3(-side * 0.4, 0.55, 0.0)
			light.light_color = Color(1.0, 0.76, 0.42, 1.0)
			light.light_energy = 1.65
			light.omni_range = 8.5
			light.shadow_enabled = false
			torch_root.add_child(light)
			_torch_lights.append(light)
