extends Node3D

@export var you_died_screen: CanvasLayer = null
@export var skill_check_canvas_layer: CanvasLayer = null
@export var intro_screen_scene: PackedScene
@export var hud: CanvasLayer
@export var facehugger: FaceHugger = null


func _ready() -> void:
	assert(you_died_screen)
	assert(skill_check_canvas_layer)

	if intro_screen_scene:
		var intro = intro_screen_scene.instantiate()
		add_child(intro)

	skill_check_canvas_layer.visible = true

func player_has_died() -> void:
	you_died_screen.visible = true


func _on_map_map_win_game() -> void:
	if facehugger:
		facehugger.red_vignette.visible = false
		facehugger.black_vignette.visible = false
	Engine.time_scale = 0.0  # just in case we missed disabling something
