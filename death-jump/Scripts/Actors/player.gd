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
var flash_time := 0.0
var flash_taget := Vector2.ZERO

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
	_auto_attack(delta)
	if flash_time > 0.0:
		flash_time -= delta
		queue_redraw()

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

func _auto_attack(delta: float) -> void:
	attack_timer -= delta
	if attack_timer > 0.0:
		return
	var target := _nearest_enemy(build["range"])
	if target == null:
		return
	target.take_damage(build["damage"])
	flash_taget = target.global_position
	flash_time = 0.08
	attack_timer = build["cooldown"]

func _nearest_enemy(max_range: float) -> Enemy:
	var best: Enemy = null
	var best_dist := max_range
	for e: Enemy in get_tree().get_nodes_in_group("Enemy"):
		var d := global_position.distance_to(e.global_position)
		if d <= best_dist:
			best_dist = d
			best = e
	return best

func _draw() -> void:
	if flash_time > 0.0:
		draw_line(Vector2.ZERO, to_local(flash_taget), Color(1.0, 0.9, 0.3), 2.0)

func register_kill() -> void:
	kills += 1
	if kills % kills_per_level == 0:
		_level_up()

func _level_up() -> void:
	build["level"] += 1
	build["damage"] += 2.0
	build["cooldown"] = maxf(0.25, build["cooldown"] * 0.92)
	build["range"] += 8.0
