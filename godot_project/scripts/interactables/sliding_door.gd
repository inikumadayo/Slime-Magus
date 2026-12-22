extends AnimatableBody3D
class_name SlidingDoor

const SoundFX = preload("res://scripts/audio/sound_manager.gd")

## Pintu batu yang turun/terbuka ketika semua saklar terhubung aktif atau dibuka langsung oleh tuas/arena.

signal door_opened(door_world_pos: Vector3, title_text: String)

@export var required_switches: int = 1
@export var stay_open_once_unlocked: bool = true
@export var play_open_cutscene: bool = true
@export var cutscene_title: String = "GERBANG DUNGEON TERBUKA!"
@export var open_offset: Vector3 = Vector3(0.0, -3.2, 0.0)
@export var open_duration: float = 0.75

var _closed_position: Vector3
var _active_switches: Dictionary = {}
var _is_open: bool = false
var _locked_open: bool = false
var _tween: Tween = null


func _ready() -> void:
	_closed_position = position


func set_switch_state(switch_id: int, active: bool) -> void:
	if _locked_open:
		return

	if active:
		_active_switches[switch_id] = true
	else:
		_active_switches.erase(switch_id)

	var should_open := _active_switches.size() >= required_switches
	if should_open and stay_open_once_unlocked:
		_locked_open = true

	if should_open != _is_open:
		_is_open = should_open
		_animate_door()
		if _is_open and play_open_cutscene:
			door_opened.emit(global_position, cutscene_title)


func open_door() -> void:
	if _is_open:
		return
	_is_open = true
	_locked_open = true
	_animate_door()
	if play_open_cutscene:
		door_opened.emit(global_position, cutscene_title)


func close_door() -> void:
	_locked_open = false
	if not _is_open:
		return
	_is_open = false
	_animate_door()


func _animate_door() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	SoundFX.play("door", -4.0)
	var target_pos := _closed_position + open_offset if _is_open else _closed_position
	_tween = create_tween()
	_tween.tween_property(self, "position", target_pos, open_duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
