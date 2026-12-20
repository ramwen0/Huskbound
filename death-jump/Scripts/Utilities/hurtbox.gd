extends Area2D

class_name Hurtbox

signal hurt(damage, enemy_type)

@onready var collider = $CollisionShape2D
@onready var timer = $DisableTimer

var can_take_damage = true

func _on_area_entered(area: Area2D) -> void:
	_try_hit(area)

func _try_hit(area:Area2D) -> void:
	if area is Hitbox and can_take_damage:
		hurt.emit(area.damage, area.enemy_type)
		can_take_damage = false
		timer.start()

func _on_disable_timer_timeout() -> void:
	can_take_damage = true
	if not monitoring:
		return
	for area in get_overlapping_areas():
		_try_hit(area)
