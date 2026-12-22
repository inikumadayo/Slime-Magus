extends Area3D
class_name IceZone

## Tahap 4 Ekspansi C: Zona Lantai Es Licin!
## Jelly [1] dan Wisp [3] meluncur licin dengan inersia panjang,
## sedangkan Stone Slime [2] memiliki cengkeraman batu berat yang bisa berhenti seketika!

@export var zone_size: Vector3 = Vector3(16.0, 2.5, 18.0)


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2

	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = zone_size
	col.shape = shp
	col.position.y = zone_size.y * 0.5
	add_child(col)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if body.has_method("set_on_ice"):
		body.call("set_on_ice", true)


func _on_body_exited(body: Node3D) -> void:
	if body.has_method("set_on_ice"):
		body.call("set_on_ice", false)
