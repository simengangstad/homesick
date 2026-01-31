extends Node3D

@export var slide_distance := 4.0
@export var open_time := 0.4
@export var ease_amount := -4.0

@onready var left_door: Node3D = $LeftDoor
@onready var right_door: Node3D = $RightDoor
@onready var door_open_sound: AudioStreamPlayer3D = $DoorOpenSound
@onready var door_closed_sound: AudioStreamPlayer3D = $DoorClosedSound

var left_closed_pos: Vector3
var right_closed_pos: Vector3
var left_open_pos: Vector3
var right_open_pos: Vector3

var is_open := false
var count := 0

var progress := 0.0 # 0 = closed, 1 = open

func _ready() -> void:
	left_closed_pos = left_door.position
	right_closed_pos = right_door.position

	left_open_pos = left_closed_pos + Vector3(slide_distance, 0, 0)
	right_open_pos = right_closed_pos + Vector3(-slide_distance, 0, 0)

func _process(delta: float) -> void:
	var target := 1.0 if is_open else 0.0
	progress = move_toward(progress, target, delta / open_time)

	var eased := ease(progress, ease_amount)

	left_door.position = left_closed_pos.lerp(left_open_pos, eased)
	right_door.position = right_closed_pos.lerp(right_open_pos, eased)

func _on_area_3d_body_entered(body: Node3D) -> void:
	if !body.is_in_group("player") and !body.is_in_group("crew"):
		return

	count += 1

	if !is_open:
		is_open = true
		if door_open_sound and !door_open_sound.playing:
			door_open_sound.play()

func _on_area_3d_body_exited(body: Node3D) -> void:
	if !body.is_in_group("player") and !body.is_in_group("crew"):
		return

	count = max(0, count - 1)

	if is_open and count == 0:
		is_open = false
		if door_closed_sound and !door_closed_sound.playing:
			door_closed_sound.play()
