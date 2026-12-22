extends Control

const TITLE = "Huskbound"
const BACKGROUND = preload("res://Textures/background.png")

func _ready() -> void:
	var bg := TextureRect.new()
	bg.texture = BACKGROUND
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_TILE
	var tile := BACKGROUND.get_size()
	bg.size = get_viewport_rect().size + tile
	add_child(bg)
	var drift := create_tween().set_loops()
	drift.tween_property(bg, "position", -tile, 6.0).from(Vector2.ZERO)

	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.0, 0.55)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	
	var title := Label.new()
	title.text = TITLE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 72)
	title.add_theme_color_override("font_color", Color(0.5, 0.7, 0.0))
	box.add_child(title)
	
	var sub := Label.new()
	sub.text = "Your husk, weaponized"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	
	var controls := Label.new()
	controls.text = "WASD: move		left mouse: shoot"
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.modulate.a = 0.7
	box.add_child(controls)
	
	var play := Button.new()
	play.text = "Play"
	play.custom_minimum_size = Vector2(200,44)
	play.pressed.connect(func(): get_tree().change_scene_to_file("res://Scenes/game.tscn"))
	box.add_child(play)
	
	var quit := Button.new()
	quit.text = "Quit"
	quit.custom_minimum_size = Vector2(200,44)
	quit.pressed.connect(func(): get_tree().quit())
	box.add_child(quit)
	
	play.grab_focus()
