extends CanvasLayer

signal dismissed

@export var volume_db: float = -20.0
@export var intro_music: AudioStream
var music_player: AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	music_player = AudioStreamPlayer.new()
	music_player.stream = intro_music
	music_player.bus = "Music"
	music_player.volume_db = volume_db
	add_child(music_player)

	music_player.process_mode = Node.PROCESS_MODE_ALWAYS

	if music_player.stream:
		music_player.stream.loop = true

	music_player.play()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_pressed():
		close()

func close() -> void:
	if is_instance_valid(music_player):
		music_player.stop()

	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	dismissed.emit()
	queue_free()
