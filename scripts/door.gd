extends Node3D

var left_door_initial_position: Vector3
var right_door_initial_position: Vector3
var is_open: bool = false
var count = 0

func _ready() -> void:
	left_door_initial_position = $LeftDoor.global_position;
	right_door_initial_position = $RightDoor.global_position;

func _process(_delta: float) -> void:
	pass

func _on_area_3d_body_entered(body: Node3D) -> void:
	if !body.is_in_group("player") and !body.is_in_group("crew"):
		return

	count += 1;
	
	print("Entered, count: %d" % count)

	if !is_open:
		$RightDoor.position.x += 4;
		$LeftDoor.position.x -= 4;
		is_open = true;


func _on_area_3d_body_exited(body: Node3D) -> void:
	if !body.is_in_group("player") and !body.is_in_group("crew"):
		return

	count -= 1
	
	print("Exited, count: %d" % count)

	if is_open && count == 0:
		$RightDoor.position.x -= 4
		$LeftDoor.position.x += 4
		is_open = false
