extends Node3D

@export var you_died_screen: CanvasLayer = null
@export var skill_check_canvas_layer: CanvasLayer = null
@export var intro_screen_scene: PackedScene
@export var hud: CanvasLayer
@export var facehugger: FaceHugger = null

# --- Music ---
@export var gameplay_songs: Array[AudioStream] = []
@export var win_song: AudioStream
@export var music_bus: StringName = &"Music"
@export var gameplay_volume_db: float = -20.0
@export var win_volume_db: float = -20.0
@export var crossfade_seconds: float = 0.8

var _music: AudioStreamPlayer
var _playlist: Array[AudioStream] = []
var _song_index := 0
var _won := false

func _ready() -> void:
	assert(you_died_screen)
	assert(skill_check_canvas_layer)

	_music = AudioStreamPlayer.new()
	_music.bus = music_bus
	add_child(_music)

	_playlist = gameplay_songs.duplicate()
	_song_index = 0

	if intro_screen_scene:
		var intro = intro_screen_scene.instantiate()
		add_child(intro)

		if intro.has_signal("dismissed"):
			intro.connect("dismissed", Callable(self, "_on_intro_dismissed"))
		else:
			_start_gameplay_music()
	else:
		_start_gameplay_music()

	skill_check_canvas_layer.visible = true


func _on_intro_dismissed() -> void:
	_start_gameplay_music()


func _start_gameplay_music() -> void:
	if _won:
		return
	if _playlist.is_empty():
		return

	_playlist.shuffle()
	_song_index = 0

	_play_stream(_playlist[_song_index], gameplay_volume_db)


func _unhandled_input(_event: InputEvent) -> void:
	pass


func _process(_delta: float) -> void:
	if _won:
		return
	if _music.playing:
		return
	if _playlist.is_empty():
		return

	_song_index = (_song_index + 1) % _playlist.size()
	_play_stream(_playlist[_song_index], gameplay_volume_db)


func _play_stream(stream: AudioStream, target_db: float) -> void:
	if stream == null:
		return

	if crossfade_seconds > 0.0 and _music.playing:
		var t := create_tween()
		t.tween_property(_music, "volume_db", -80.0, crossfade_seconds)
		t.tween_callback(Callable(self, "_swap_and_play").bind(stream, target_db))
	else:
		_music.stream = stream
		_music.volume_db = target_db
		_music.play()


func _swap_and_play(stream: AudioStream, target_db: float) -> void:
	_music.stop()
	_music.stream = stream
	_music.volume_db = -80.0
	_music.play()

	if crossfade_seconds > 0.0:
		var t := create_tween()
		t.tween_property(_music, "volume_db", target_db, crossfade_seconds)
	else:
		_music.volume_db = target_db


func player_has_died() -> void:
	you_died_screen.visible = true


func _on_map_map_win_game() -> void:
	_won = true

	if facehugger:
		facehugger.red_vignette.visible = false
		facehugger.black_vignette.visible = false

	if win_song != null:
		_play_stream(win_song, win_volume_db)

	Engine.time_scale = 0.0  # just in case we missed disabling something
