extends Node2D
class_name Crosshair

var player:Player

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(delta: float) -> void:
	position = get_viewport().get_mouse_position()
	queue_redraw()
	visible = not get_tree().paused

func _draw() -> void:
	var col := Color(1.0, 1.0, 1.0, 0.9)
	var ready_frac := 1.0
	if player != null:
		ready_frac = 1.0 - clampf(player.attack_timer / maxf(player.build["cooldown"], 0.01), 0.0, 1.0)
		if not player.alive:
			col = Color(1.0, 0.3, 0.3, 0.6)
		draw_arc(Vector2.ZERO, 12.0, 0.0, TAU, 32, Color(col, 0.3), 2.0)
		if ready_frac > 0.02:
			draw_arc(Vector2.ZERO, 12.0, -PI/2.0, -PI/2.0+TAU*ready_frac, 32, col, 2.0)
		draw_circle(Vector2.ZERO, 1.5, col)
		for dir: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(dir * 16.0, dir * 22.0, col, 2.0)
