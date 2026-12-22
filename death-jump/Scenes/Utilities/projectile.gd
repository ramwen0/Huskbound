extends Hitbox
class_name Projectile

const SPEED := 160.0
const LIFETIME := 3.0

var direction := Vector2.RIGHT
var age := 0.0

func _ready() -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 5.0
	shape.shape = circle
	add_child(shape)
	area_entered.connect(_on_area_entered)

func _draw() -> void:
	draw_circle(Vector2.ZERO, 5.0, Color(0.5, 0.8, 1.0))

func _physics_process(delta: float) -> void:
	position += direction * SPEED * delta
	age += delta
	if age >= LIFETIME:
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	if area is Hurtbox and area.get_parent() is Player:
		queue_free()
