extends MeshInstance3D
class_name FaceController

## Pengatur Ekspresi Wajah 2D Dinamis pada Model 3D Pip (ala LEGO / Animal Crossing / Guardian Tales).
## Mendukung pergantian ekspresi otomatis sesuai aksi + animasi kedipan mata (procedural blink).

enum Mood { NORMAL, FOCUS, EFFORT, SHOCK, HAPPY }

const TEX_NORMAL: Texture2D = preload("res://assets/textures/faces/face_normal.svg")
const TEX_FOCUS: Texture2D = preload("res://assets/textures/faces/face_focus.svg")
const TEX_EFFORT: Texture2D = preload("res://assets/textures/faces/face_effort.svg")
const TEX_SHOCK: Texture2D = preload("res://assets/textures/faces/face_shock.svg")
const TEX_HAPPY: Texture2D = preload("res://assets/textures/faces/face_happy.svg")

var _base_expression: Mood = Mood.NORMAL
var _override_expression: Mood = Mood.NORMAL
var _override_timer: float = 0.0
var _blink_timer: float = 2.8
var _base_scale: Vector3 = Vector3(0.56, 0.56, 1.0)
var _face_mat: StandardMaterial3D = null
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_face_mat = StandardMaterial3D.new()
	_face_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_face_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_face_mat.albedo_texture = TEX_NORMAL
	_face_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	set_surface_override_material(0, _face_mat)
	scale = _base_scale


func _process(delta: float) -> void:
	if _override_timer > 0.0:
		_override_timer -= delta
		if _override_timer <= 0.0:
			_apply_texture(_base_expression)

	# Kedipan mata alami saat ekspresi normal
	if _override_timer <= 0.0 and _base_expression == Mood.NORMAL:
		_blink_timer -= delta
		if _blink_timer <= 0.0:
			_blink_timer = _rng.randf_range(2.6, 4.8)
			_play_blink()


func configure_for_form(form: int) -> void:
	match form:
		0: # JELLY
			position = Vector3(0.0, 0.45, 0.495)
			_base_scale = Vector3(0.56, 0.56, 1.0)
			set_base_expression(Mood.NORMAL)
		1: # STONE
			position = Vector3(0.0, 0.52, 0.495)
			_base_scale = Vector3(0.62, 0.62, 1.0)
			set_base_expression(Mood.FOCUS)
		2: # WISP
			position = Vector3(0.0, 0.40, 0.285)
			_base_scale = Vector3(0.36, 0.36, 1.0)
			set_base_expression(Mood.NORMAL)
	scale = _base_scale


func set_base_expression(expr: Mood) -> void:
	_base_expression = expr
	if _override_timer <= 0.0:
		_apply_texture(_base_expression)


func trigger_expression(expr: Mood, duration: float = 0.55) -> void:
	_override_expression = expr
	_override_timer = duration
	_apply_texture(expr)


func _apply_texture(expr: Mood) -> void:
	if not _face_mat:
		return
	match expr:
		Mood.NORMAL:
			_face_mat.albedo_texture = TEX_NORMAL
		Mood.FOCUS:
			_face_mat.albedo_texture = TEX_FOCUS
		Mood.EFFORT:
			_face_mat.albedo_texture = TEX_EFFORT
		Mood.SHOCK:
			_face_mat.albedo_texture = TEX_SHOCK
		Mood.HAPPY:
			_face_mat.albedo_texture = TEX_HAPPY


func _play_blink() -> void:
	var tween := create_tween()
	tween.tween_property(self, "scale:y", _base_scale.y * 0.1, 0.05)
	tween.tween_property(self, "scale:y", _base_scale.y, 0.07)
