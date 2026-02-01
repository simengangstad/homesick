extends CanvasLayer

@export var player_path: NodePath

@onready var face_bar: ProgressBar = $HBoxContainer/BarContainer/FaceHuggerBar
@onready var host_bar: ProgressBar = $HBoxContainer/BarContainer/HostBar
@onready var host_label: Label = $HBoxContainer/LabelContainer/HostLabel

var player: FaceHugger
var host: CrewMember

func health_to_color(t: float) -> Color:
	t = clamp(t, 0.0, 1.0)
	var color = Color.RED.lerp(Color.GREEN, t)
	return color

func _make_bar_styles_unique(bar: ProgressBar) -> void:
	var fill := bar.get_theme_stylebox("fill")
	if fill:
		bar.add_theme_stylebox_override("fill", fill.duplicate(true))

	var bg := bar.get_theme_stylebox("background")
	if bg:
		bar.add_theme_stylebox_override("background", bg.duplicate(true))
		
func set_bar_color(bar: ProgressBar, t: float) -> void:
	var fill := bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill:
		fill.bg_color = health_to_color(t)
		
func _ready() -> void:
	player = get_node(player_path) as FaceHugger
	assert(player)
	
	_make_bar_styles_unique(face_bar)
	_make_bar_styles_unique(host_bar)

	player.health_changed.connect(_on_face_health_changed)
	player.host_changed.connect(_on_host_changed)

	_on_face_health_changed(player.health, player.MAX_HEALTH)
	_on_host_changed(player.host_character)
	
func _on_face_health_changed(current: float, max_health: float) -> void:
	var t := current / max_health
	face_bar.value = t
	set_bar_color(face_bar, t)

func _on_host_changed(new_host: CrewMember) -> void:
	if host and host.health_changed.is_connected(_on_host_health_changed):
		host.health_changed.disconnect(_on_host_health_changed)

	host = new_host

	if host:
		host_label.text = "Host life"
		host.health_changed.connect(_on_host_health_changed)
		_on_host_health_changed(host.health, host.MAX_HEALTH)
	else:
		host_label.text = "No host"

func _on_host_health_changed(current: float, max_health: float) -> void:
	var t := current / max_health
	host_bar.value = t
	set_bar_color(host_bar, t)
