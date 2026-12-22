extends Area3D
class_name TimedGateSwitch

const SoundFX = preload("res://scripts/audio/sound_manager.gd")

## Saklar Ber-Timer (Puzzle Kecepatan Wisp Slime [3] Dash)!
## Membuka pintu terhubung selama duration detik dengan indikator visual hitung mundur.

@export var linked_door_path: NodePath
@export var open_duration: float = 6.5

var _timer: float = 0.0
var _is_running: bool = false

@onready var plate_mesh: MeshInstance3D = $PlateMesh
@onready var timer_label: Label3D = get_node_or_null("TimerLabel")


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if timer_label:
		timer_label.visible = false


func _physics_process(delta: float) -> void:
	if not _is_running:
		return
	_timer -= delta
	if timer_label:
		timer_label.visible = true
		timer_label.text = "%.1fs" % maxf(0.0, _timer)
	if _timer <= 0.0:
		_finish_timer()


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_trigger_timer()


func _trigger_timer() -> void:
	_timer = open_duration
	if not _is_running:
		_is_running = true
		_set_plate_color(Color(0.25, 0.96, 0.92, 1.0), true)
		SoundFX.play("timer", -5.0)
		var door: Node = get_node_or_null(linked_door_path)
		if door and door.has_method("open_door"):
			door.open_door()
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			var p: Node = players[0]
			if p.has_signal("feedback_message"):
				p.feedback_message.emit("Gerbang terbuka %.0f detik! Cepat Dash pakai Wisp [3]!" % open_duration)


func _finish_timer() -> void:
	_is_running = false
	if timer_label:
		timer_label.visible = false
	_set_plate_color(Color(0.22, 0.65, 0.92, 1.0), false)
	var door: Node = get_node_or_null(linked_door_path)
	if door and door.has_method("close_door"):
		door.close_door()


func _set_plate_color(col: Color, bright: bool) -> void:
	if not plate_mesh:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.6 if bright else 0.5
	plate_mesh.set_surface_override_material(0, mat)
