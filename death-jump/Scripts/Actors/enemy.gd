extends CharacterBody2D

@export_range(1, 100) var movement_speed = 20

@onready var player = get_tree().get_first_node_in_group("Player")

func _physics_process(delta: float) -> void:
	var direction = global_position.direction_to(player.global_position)
	velocity = direction * movement_speed
	move_and_slide()
