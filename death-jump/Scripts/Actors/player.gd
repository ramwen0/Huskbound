extends CharacterBody2D

class_name Player

signal died(death_position, killer_type, carried_build)

# life vars
@export_range(1, 100) var movement_speed = 40
var hp := 0.0
var alive := true
@export var respawn_delay := 1.0
@export var respawn_distance := 220.0
@export var respawn_invulnerability := 2.0
@export var strip_build_on_death := true
var build_is_stripped := false
var invulnerable_time := 0.0

# attack vars
@export var max_hp := 40.0
@export var hit_cooldown := 0.5

# build vars
const BASE_BUILD := {"level": 0, "damage": 6.0, "cooldown": 0.9, "range": 120.0}
@export var kills_per_level := 5
var build = BASE_BUILD.duplicate()
var kills := 0
var attack_timer := 0.0
const HIT_RADIUS = 14.0

func _ready() -> void:
	hp = max_hp
	$Hurtbox/DisableTimer.wait_time = hit_cooldown
	if get_viewport().get_camera_2d() == null:
		add_child(Camera2D.new())

func _physics_process(delta: float) -> void:
	if not alive:
		return
	invulnerable_time = maxf(invulnerable_time - delta, 0.0)
	if invulnerable_time > 0.0 and int(Time.get_ticks_msec() / 100) % 2 == 0:
		modulate.a = 0.4
	else:
		modulate.a = 1.0
	movement()
	_handle_shooting(delta)

func movement() -> void:
	var input = Input.get_vector("left", "right", "up", "down")
	velocity = input * movement_speed
	move_and_slide()

func _on_hurtbox_hurt(damage: Variant, enemy_type: Variant) -> void:
	if not alive or invulnerable_time > 0.0:
		return
	hp -= damage
	print(name + " lost " + str(damage) + " HP to " + str(enemy_type) + ".")
	if hp <= 0.0:
		_die(str(enemy_type))

func _die(killer_type:String) -> void:
	alive = false
	var carried := {}
	if strip_build_on_death and not build_is_stripped:
		carried = build.duplicate()
		build = BASE_BUILD.duplicate()
		build_is_stripped = true
	visible = false
	$CollisionShape2D.set_deferred("disabled", true)
	$Hurtbox.set_deferred("monitoring", false)
	died.emit(global_position, killer_type, carried)

func respawn(at: Vector2) -> void:
	global_position = at
	hp = max_hp
	alive = true
	visible = true
	invulnerable_time = respawn_invulnerability
	$CollisionShape2D.set_deferred("disabled", false)
	$Hurtbox.set_deferred("monitoring", true)

func restore_build(restored: Dictionary) -> void:
	if restored.is_empty():
		return
	if restored["level"] >= build["level"]:
		build = restored.duplicate()
	build_is_stripped = false

func _handle_shooting(delta: float) -> void:
	attack_timer = maxf(attack_timer - delta, 0.0)
	if attack_timer > 0.0 or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	attack_timer = build["cooldown"]
	var dir := global_position.direction_to(get_global_mouse_position())
	var shot_range:float = build["range"]
	var end := global_position + dir * shot_range
	var target := _first_enemy_on_ray(dir, shot_range)
	if target != null:
		target.take_damage(build["damage"])
		end = target.global_position
	_spawn_trace(global_position + dir * 10.0, end, target != null)

func _spawn_trace(from:Vector2, to:Vector2, hit:bool) -> void:
	var trace := ShotTrace.new()
	trace.from_pos = from
	trace.to_pos = to
	trace.hit = hit
	get_parent().add_child(trace)

func _first_enemy_on_ray(dir:Vector2, max_range: float) -> Enemy:
	var best: Enemy = null
	var best_along := max_range
	for e: Enemy in get_tree().get_nodes_in_group("Enemy"):
		var to_enemy := e.global_position - global_position
		var along := to_enemy.dot(dir)
		if along < 0.0 or along > best_along:
			continue
		if absf(dir.cross(to_enemy)) <= HIT_RADIUS * e.scale.x:
			best_along = along
			best = e
	return best

func register_kill() -> void:
	kills += 1
	if kills % kills_per_level == 0:
		_level_up()

func get_level() -> int:
	return floori(float(kills) / kills_per_level)

func _level_up() -> void:
	build["level"] += 1
	build["damage"] += 2.0
	build["cooldown"] = maxf(0.25, build["cooldown"] * 0.92)
	build["range"] += 8.0
