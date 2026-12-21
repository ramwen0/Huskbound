extends Node2D

const ENEMY_SCENE := preload("res://Scenes/enemy.tscn")
const CORPSE_SCENE := preload("res://Scenes/corpse.tscn")
const PLAYER_TEXTURE := preload("res://Textures/player.png")
const HUSK_COLOR := Color(0.7, 0.5, 0.9)
const HUSK_EMPTY_COLOR := Color(0.15, 0.15, 0.2, 0.7)

@export var starting_respawns := 3
@export var max_husks := 3
@export var spawn_interval := 2.0
@export var min_spawn_interval := 0.5
@export var spawn_ramp_time := 300.0
@export var spawn_min_distance := 380.0
@export var spawn_max_distance := 460.0
@export var no_spawn_cone := 60.0
@export var max_enemies := 60
@export var charger_chance := 0.3

var respawns_left := 0
var husks: Array[Corpse] = []
var game_over := false
var time_alive := 0.0
var spawn_timer: Timer
var info_label: Label
var message_label: Label

@onready var player: Player = $Player
@onready var background: Sprite2D = $Background
var hp_bar:ProgressBar
var hp_label:Label
var huskIcons:Array[TextureRect] = []

func _ready() -> void:
	respawns_left = starting_respawns
	player.died.connect(_on_player_died)
	_build_hud()
	spawn_timer = Timer.new()
	spawn_timer.wait_time = spawn_interval
	spawn_timer.autostart = true
	spawn_timer.timeout.connect(_spawn_enemy)
	add_child(spawn_timer)

func _process(delta: float) -> void:
	if game_over:
		if Input.is_key_pressed(KEY_R):
			get_tree().reload_current_scene()
		return
	time_alive += delta
	var build: Dictionary = player.build
	var held := "   [BUILD HELD BY A CORPSE]" if player.build_is_stripped else ""
	info_label.text = "HP %d/%d   Respawns %d   Husks %d/%d   Time %ds\nBuild lv%d  dmg %.0f  cd %.2fs  range %.0f%s\nPlayer level %d" % [
		maxf(player.hp, 0.0), player.max_hp, respawns_left, husks.size(), max_husks, time_alive,
		build["level"], build["damage"], build["cooldown"], build["range"], held,
		player.get_level()]

func _spawn_position() -> Vector2:
	var angle := randf() * TAU
	if player.alive and player.velocity.length() > 1.0:
		var half_cone := deg_to_rad(no_spawn_cone)
		var heading := player.velocity.angle()
		angle = heading + half_cone + randf() * (TAU - 2.0 * half_cone)
	var distance := randf_range(spawn_min_distance, spawn_max_distance)
	return player.global_position + Vector2.RIGHT.rotated(angle) * distance

func _spawn_enemy() -> void:
	spawn_timer.wait_time = lerpf(spawn_interval, min_spawn_interval, clampf(time_alive / spawn_ramp_time, 0.0, 1.0))
	if game_over or get_tree().get_nodes_in_group("Enemy").size() >= max_enemies:
		return
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	enemy.configure("charger" if randf() < charger_chance else "grunt", false, 0, player.get_level())
	enemy.position = _spawn_position()
	enemy.died.connect(_on_enemy_died)
	add_child(enemy)

func _on_enemy_died(_enemy: Enemy) -> void:
	player.register_kill()

func _on_player_died(death_position: Vector2, killer_type: String, carried_build: Dictionary) -> void:
	var corpse := CORPSE_SCENE.instantiate() as Corpse
	corpse.position = death_position
	corpse.killer_type = killer_type
	corpse.build = carried_build
	corpse.defeated.connect(_on_morph_defeated)
	corpse.husked.connect(_on_corpse_husked)
	add_child(corpse)
	move_child(corpse, background.get_index() + 1)

	if respawns_left <= 0:
		_end_game()
		return
	respawns_left -= 1
	await get_tree().create_timer(player.respawn_delay).timeout
	if game_over:
		return
	player.respawn(death_position + Vector2.RIGHT.rotated(randf() * TAU) * player.respawn_distance)

func _on_morph_defeated(recovered_build: Dictionary) -> void:
	player.restore_build(recovered_build)
	_flash_message("Build recovered!")

func _on_corpse_husked(corpse: Corpse) -> void:
	husks.append(corpse)
	while husks.size() > max_husks:
		var oldest: Corpse = husks.pop_front()
		if is_instance_valid(oldest):
			oldest.crumble()

func _end_game() -> void:
	game_over = true
	message_label.text = "GAME OVER - survived %ds. Press R to restart." % time_alive
	message_label.modulate.a = 1.0

func _flash_message(text: String) -> void:
	message_label.text = text
	message_label.modulate.a = 1.0
	create_tween().tween_property(message_label, "modulate:a", 0.0, 2.0)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	info_label = Label.new()
	info_label.position = Vector2(12, 8)
	layer.add_child(info_label)
	message_label = Label.new()
	message_label.position = Vector2(12, 90)
	message_label.add_theme_font_size_override("font_size", 28)
	message_label.modulate.a = 0.0
	layer.add_child(message_label)
