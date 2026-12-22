extends Node

## Upgrade #3: JuiceFX Helper (Preloadable)
## - hit_stop(): jeda mikro dramatis (freeze-frame ~0.045s) pada hantaman berat / pecah perisai
## - spawn_callout(): teks 3D melayang (floating damage / "PERISAI PECAH!" / "STUN!" / "+2 HP")

static var _hitstop_active: bool = false


static func hit_stop(caller: Node, duration_sec: float = 0.048, slow_scale: float = 0.08) -> void:
	if _hitstop_active or caller == null or not caller.is_inside_tree():
		return
	_hitstop_active = true
	Engine.time_scale = slow_scale
	var tree := caller.get_tree()
	# ignore_time_scale = true agar timer berjalan dalam waktu nyata (real-time)
	tree.create_timer(duration_sec, true, false, true).timeout.connect(func():
		Engine.time_scale = 1.0
		_hitstop_active = false
	)


static func spawn_callout(parent: Node, world_pos: Vector3, text: String, color: Color = Color(1.0, 0.92, 0.4, 1.0), font_size: int = 38) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var host := parent.get_tree().current_scene
	if host == null:
		host = parent

	var lbl := Label3D.new()
	lbl.text = text
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = font_size
	lbl.outline_size = 10
	lbl.modulate = color
	lbl.outline_modulate = Color(0.06, 0.04, 0.1, 1.0)
	lbl.global_position = world_pos
	lbl.scale = Vector3(0.45, 0.45, 0.45)
	host.add_child(lbl)

	var tween := lbl.create_tween()
	tween.set_parallel(true)
	tween.tween_property(lbl, "global_position:y", world_pos.y + 1.15, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(lbl, "scale", Vector3(1.05, 1.05, 1.05), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(lbl, "modulate:a", 0.0, 0.25)
	tween.chain().tween_callback(lbl.queue_free)
