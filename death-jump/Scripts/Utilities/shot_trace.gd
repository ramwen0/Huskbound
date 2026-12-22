extends Node2D

class_name ShotTrace

const LIFETIME = 0.25

var from_pos := Vector2.ZERO
var to_pos := Vector2.ZERO
var hit := false

func _ready() -> void:
	position = from_pos
	var local_end := to_pos - from_pos
	var line := Line2D.new()
	line.points = PackedVector2Array([Vector2.ZERO, local_end])
	line.width = 4.0
	line.default_color = Color(1.0, 0.9, 0.4)
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	var taper := Curve.new()
	taper.add_point(Vector2(0.0, 0.15))
	taper.add_point(Vector2(1.0, 1.0))
	line.width_curve = taper
	add_child(line)
	
	if hit:
		_impact_sparks(local_end)
	
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, LIFETIME)
	tween.tween_callback(queue_free)

func _impact_sparks(at:Vector2) -> void:
	var sparks := CPUParticles2D.new()
	sparks.position = at
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.amount = 8
	sparks.lifetime = LIFETIME
	sparks.direction = (from_pos - to_pos).normalized()
	sparks.spread = 50.0
	sparks.gravity = Vector2.ZERO
	sparks.initial_velocity_min = 60.0
	sparks.initial_velocity_max = 140.0
	sparks.scale_amount_min = 2.0
	sparks.scale_amount_max = 4.0
	sparks.color = Color(1.0, 0.55, 0.2)
	add_child(sparks)
	sparks.emitting = true
