extends CharacterBody2D

class_name Enemy

signal died(enemy)

const TYPES := {
	"grunt": {"speed": 22.0, "hp": 12.0, "damage": 5, "tint": Color(1.0, 1.0, 1.0)},
	"charger": {"speed": 45.0, "hp": 7.0, "damage": 8, "tint": Color(1.0, 0.55, 0.4)},
	"archer": {"speed": 20.0, "hp": 6.0, "damage": 6, "tint": Color(0.5, 0.7, 1.0), "ranged": true, "range": 230.0, "fire_interval": 2.2}
}
const ELITE_HP_MULT := 8.0
const ELITE_SOUL_POWER := 0.2
const LEVEL_HP_SCALE := 0.18
const LEVEL_DMG_SCALE := 0.06
const LEVEL_SPEED_SCALE := 0.02
const MAX_SPEED := 75

@export_range(1, 100)  var movement_speed = 20
@export var enemy_type := "grunt"

var hp := 10.0
var damage := 5
var is_elite := false
var targets_bait := true
var souls := 0
var dead := false
var base_tint := Color.WHITE
var target: Node2D = null
var retarget_timer := 0.0
var level := 0
var ranged := false
var attack_range := 0.0
var fire_interval := 2.0
var fire_timer := 0.0

@onready var player:Player = get_tree().get_first_node_in_group("Player")
@onready var hitbox: Hitbox = $Hitbox
@onready var sprite:Sprite2D = $Sprite2D

func configure(type:String, elite := false, souls_eaten := 0, player_level := 0) -> void:
	enemy_type = type
	is_elite = elite
	souls = souls_eaten
	level = player_level

func _ready() -> void:
	var stats: Dictionary = TYPES.get(enemy_type, TYPES["grunt"])
	movement_speed = minf(stats["speed"] * (1.0 + LEVEL_SPEED_SCALE * level), MAX_SPEED)
	hp = stats["hp"] * (1.0 + LEVEL_HP_SCALE * level)
	damage = roundi(stats["damage"] * (1.0 + LEVEL_DMG_SCALE * level))
	base_tint = stats["tint"]
	ranged = stats.get("ranged", false)
	attack_range = stats.get("range", 0.0)
	fire_interval = stats.get("fire_interval", 2.0)
	fire_timer = randf_range(0.5, fire_interval)
	if is_elite:
		var power := 1.0 + ELITE_SOUL_POWER * souls
		hp *= ELITE_HP_MULT * power
		movement_speed = minf(movement_speed * 1.15, MAX_SPEED)
		damage = int(damage * 1.5)
		scale = Vector2.ONE * 1.8
		base_tint = base_tint.darkened(0.35)
		targets_bait = false
	sprite.modulate = base_tint
	hitbox.damage = damage
	hitbox.enemy_type = enemy_type
	add_to_group("Enemy")

func _physics_process(delta: float) -> void:
	if dead:
		return
	retarget_timer -= delta
	if retarget_timer <= 0.0 or not is_instance_valid(target):
		target = _pick_target()
		retarget_timer = 0.25
	var dist := INF
	if target != null:
		dist = global_position.distance_to(target.global_position)
	if ranged and target == player and dist <= attack_range:
		velocity = Vector2.ZERO
		fire_timer -= delta
		if fire_timer <= 0.0:
			fire_timer = fire_interval
			_shoot()
	elif target == null or dist < 6.0:
		velocity = Vector2.ZERO
	else:
		velocity = global_position.direction_to(target.global_position) * movement_speed
	move_and_slide()

func _shoot() -> void:
	var proj := Projectile.new()
	proj.position = global_position
	proj.direction = global_position.direction_to(player.global_position)
	proj.damage = damage
	proj.enemy_type = enemy_type
	proj.collision_layer = hitbox.collision_layer
	proj.collision_mask = hitbox.collision_mask
	get_parent().add_child(proj)

func _pick_target() -> Node2D:
	var best:Node2D = null
	var best_dist := INF
	if player != null and player.alive:
		best = player
		best_dist = global_position.distance_squared_to(player.global_position)
	if targets_bait:
		for b:Node2D in get_tree().get_nodes_in_group("Bait"):
			var d := global_position.distance_squared_to(b.global_position)
			if d < best_dist:
				best_dist = d
				best = b
	return best

func take_damage(amount:float) -> void:
	if dead:
		return
	hp -= amount
	sprite.modulate = Color(3.0, 3.0, 3.0)
	create_tween().tween_property(sprite, "modulate", base_tint, 0.1)
	if hp <= 0.0:
		dead = true
		died.emit(self)
		queue_free()

func consume() -> void:
	dead = true
	queue_free()
