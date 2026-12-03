extends Area2D

class_name Hurtbox

signal hurt(damage)

@onready var collider = $CollisionShape2D
@onready var timer = $DisableTimer

var can_take_damage = true

func _on_area_entered(area: Area2D) -> void:
	if area is Hitbox and can_take_damage:
		hurt.emit(area.damage)
		can_take_damage = false
		timer.start()

func _on_disable_timer_timeout() -> void:
	can_take_damage = true
