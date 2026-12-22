extends Area3D
class_name BossProjectile

## Proyektil bola sihir ungu yang ditembakkan oleh Mini-Boss Golem di Fase 2.

var direction: Vector3 = Vector3.FORWARD
var speed: float = 7.5
var lifetime: float = 3.5


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(1)
		queue_free()
	elif body is StaticBody3D:
		queue_free()
