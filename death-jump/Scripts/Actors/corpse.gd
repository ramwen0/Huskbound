extends Node2D

class_name Corpse

signal defeated(build)
signal husked(corpse)

enum State { BAIT, MORPHING, HOSTILE, HUSK }

const ENEMY_SCENE := preload("res://Scenes/enemy.tscn")
const BAIT_TIME := 8.0
const MORPH_TIME := 1.5
const FEED_RADIUS := 22.0
const HUSK_PULSE_RADIUS := 70.0
const HUSK_PULSE_DAMAGE := 4.0
const HUSK_PULSE_INTERVAL := 1.0


var killer_type := "grunt"
var build := {}

var state := State.BAIT
var time_left := BAIT_TIME
var souls_eaten := 0
var elite: Enemy = null
var pulse_timer := HUSK_PULSE_INTERVAL
var pulse_flash := 0.0
var label: Label

var spawn_timer:Timer

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	add_to_group("Bait")
	label = Label.new()
	label.position = Vector2(-50, -52)
	add_child(label)

func _physics_process(delta: float) -> void:
	match state:
		State.BAIT:
			_feed()
			time_left -= delta
			if time_left <= 0.0:
				_start_morph()
		State.MORPHING:
			time_left -= delta
			sprite.position = Vector2(randf_range(-2, 2), randf_range(-2, 2))
			if time_left <= 0.0:
				_rise()
		State.HUSK:
			pulse_timer -= delta
			if pulse_timer <= 0.0:
				_pulse()
	if pulse_flash > 0.0:
		pulse_flash -= delta
		queue_redraw()
	_update_visuals()

func _update_visuals() -> void:
	var tint: Color = Enemy.TYPES[killer_type]["tint"] if Enemy.TYPES.has(killer_type) else Color.WHITE
	match state:
		State.BAIT:
			sprite.modulate = tint.darkened(0.4)
			label.text = "BAIT (%s)  %.1fs  souls: %d" % [killer_type, time_left, souls_eaten]
		State.MORPHING:
			sprite.modulate = Color(1.0, 0.2, 0.2)
			label.text = "RISING..."
		State.HOSTILE:
			label.text = ""
		State.HUSK:
			sprite.modulate = Color(0.55, 0.4, 0.7)
			label.text = "husk"

func _feed() -> void:
	for e: Enemy in get_tree().get_nodes_in_group("Enemy"):
		if not e.is_elite and global_position.distance_to(e.global_position) <= FEED_RADIUS:
			souls_eaten += 1
			e.consume()

func _start_morph() -> void:
	state = State.MORPHING
	time_left = MORPH_TIME
	remove_from_group("Bait")

func _rise() -> void:
	state = State.HOSTILE
	sprite.visible = false
	sprite.position = Vector2.ZERO
	elite = ENEMY_SCENE.instantiate() as Enemy
	var player := get_tree().get_first_node_in_group("Player") as Player
	elite.configure(killer_type, true, souls_eaten, player.get_level())
	elite.position = position
	elite.died.connect(_on_elite_died)
	get_parent().add_child(elite)

func _on_elite_died(dead_elite: Enemy) -> void:
	state = State.HUSK
	position = dead_elite.position
	sprite.visible = true
	add_to_group("Bait")
	defeated.emit(build)
	husked.emit(self)

func _pulse() -> void:
	pulse_timer = HUSK_PULSE_INTERVAL
	pulse_flash = 0.15
	for e: Enemy in get_tree().get_nodes_in_group("Enemy"):
		if global_position.distance_to(e.global_position) <= HUSK_PULSE_RADIUS:
			e.take_damage(HUSK_PULSE_DAMAGE)

func _draw() -> void:
	if pulse_flash > 0.0:
		draw_arc(Vector2.ZERO, HUSK_PULSE_RADIUS, 0.0, TAU, 32, Color(0.7, 0.3, 0.9, 0.8), 2.0)

func crumble() -> void:
	set_physics_process(false)
	remove_from_group("Bait")
	label.text = ""
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.6)
	tween.tween_callback(queue_free)
