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
@export var archer_chance := 0.2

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
var husk_icons:Array[TextureRect] = []

func _ready() -> void:
	respawns_left = starting_respawns
	player.died.connect(_on_player_died)
	_build_hud()
	spawn_timer = Timer.new()
	spawn_timer.wait_time = spawn_interval
	spawn_timer.autostart = true
	spawn_timer.timeout.connect(_spawn_enemy)
	add_child(spawn_timer)
	var pause_menu := PauseMenu.new()
	pause_menu.game = self
	add_child(pause_menu)

func _process(delta: float) -> void:
	_update_hud(delta)
	if game_over:
		if Input.is_key_pressed(KEY_R):
			get_tree().reload_current_scene()
		elif Input.is_key_pressed(KEY_ESCAPE):
			get_tree().change_scene_to_file("res://Scenes/title.tscn")
		return
	time_alive += delta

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
	var roll := randf()
	var type := "grunt"
	if roll < charger_chance:
		type = "charger"
	elif roll < charger_chance + archer_chance:
		type = "archer"
	enemy.configure(type, false, 0, player.get_level())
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
	await get_tree().create_timer(player.respawn_delay, false).timeout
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
	
	var box := VBoxContainer.new()
	box.position = Vector2(12,8)
	box.add_theme_constant_override("separation", 6)
	layer.add_child(box)
	
	hp_bar = ProgressBar.new()
	hp_bar.custom_minimum_size = Vector2(240,24)
	hp_bar.show_percentage = false
	hp_bar.max_value = player.max_hp
	hp_bar.value = player.max_hp
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.85, 0.15, 0.2)
	fill.set_corner_radius_all(4)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.1, 0.1, 0.12, 0.85)
	back.set_corner_radius_all(4)
	hp_bar.add_theme_stylebox_override("fill", fill)
	hp_bar.add_theme_stylebox_override("background", back)
	box.add_child(hp_bar)
	
	hp_label = Label.new()
	hp_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_bar.add_child(hp_label)
	
	var husk_row := HBoxContainer.new()
	husk_row.add_theme_constant_override("separation", 4)
	box.add_child(husk_row)
	for i in max_husks:
		var icon := _make_husk_icon()
		husk_row.add_child(icon)
		husk_icons.append(icon)
	
	info_label = Label.new()
	box.add_child(info_label)
	message_label = Label.new()
	message_label.position = Vector2(12, 190)
	message_label.add_theme_font_size_override("font_size", 28)
	message_label.modulate.a = 0.0
	layer.add_child(message_label)
	var crosshair := Crosshair.new()
	crosshair.player = player
	layer.add_child(crosshair)

func _update_hud(delta:float) -> void:
	var hp := maxf(player.hp, 0.0)
	hp_bar.value = lerpf(hp_bar.value, hp, minf(12.0 * delta, 1.0))
	hp_label.text = "%d / %d" % [hp, player.max_hp]
	_update_husk_icons()
	var build:Dictionary = player.build
	info_label.text = "Time %ds\nBuild lv%d  dmg %.0f\nPlayer level %d" % [
		time_alive,
		build["level"], build["damage"],
		player.get_level()]

func _make_husk_icon() -> TextureRect:
	var atlas := AtlasTexture.new()
	atlas.atlas = PLAYER_TEXTURE
	var frame_width := PLAYER_TEXTURE.get_width() / 2.0
	atlas.region = Rect2(frame_width, 0.0, frame_width, PLAYER_TEXTURE.get_height())
	var icon := TextureRect.new()
	icon.texture = atlas
	icon.custom_minimum_size = Vector2(36,36)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return icon

func _update_husk_icons() -> void:
	for i in husk_icons.size():
		var icon := husk_icons[i]
		if i < husks.size():
			icon.modulate = HUSK_COLOR
			if i == 0 and husks.size() >= max_husks:
				icon.modulate.a = 0.7 + 0.3 * sin(Time.get_ticks_msec() / 150.0)
		else:
			icon.modulate = HUSK_EMPTY_COLOR
