extends CharacterBody2D

@export_range(1, 100) var movement_speed = 40

func _physics_process(delta: float) -> void:
	movement()

func movement() -> void:
	var input = Input.get_vector("left", "right", "up", "down")
	velocity = input * movement_speed
	move_and_slide()

func _on_hurtbox_hurt(damage: Variant) -> void:
	print(name + " lost " + str(damage) + " HP.")
