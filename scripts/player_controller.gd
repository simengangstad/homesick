extends Node3D

const SPEED = 5.0
const JUMP_VELOCITY = 4.5
const LOOK_SENSITIVITY = 0.001
const CAMERA_HEIGHT = 0.5

@export var host_character: CharacterBody3D = null
@export var player_camera: Camera3D = null

var targeted_character: CharacterBody3D = null
var currently_switching_host: bool = false
var camera_interpolation_start_position: Transform3D = Transform3D.IDENTITY
var camera_interpolation_progress: float = 0.0

func take_over_host(new_host: CharacterBody3D):
	assert(new_host)
	host_character = new_host
	player_camera.reparent(new_host, true)
	camera_interpolation_start_position = player_camera.transform
	camera_interpolation_progress = 0.0
	currently_switching_host = true

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _input(event) -> void:
	assert(player_camera)
	if not host_character:
		# no host, nothing to do
		return
	if currently_switching_host:
		# in animation
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		host_character.global_rotate(Vector3.DOWN, event.screen_relative.x * LOOK_SENSITIVITY)
		player_camera.rotation.x -= event.screen_relative.y * LOOK_SENSITIVITY
	
	if event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _physics_process(delta: float) -> void:
	if not host_character:
		# no host, nothing to do
		return

	if currently_switching_host:
		# camera animation
		var target_camera_position = Transform3D.IDENTITY.translated(Vector3.UP * CAMERA_HEIGHT)
		var camera_position_error: Vector3 = target_camera_position.origin - player_camera.position
		if camera_position_error.length() < 0.1:
			player_camera.transform = target_camera_position
			currently_switching_host = false
		else:
			camera_interpolation_progress += 0.8 * delta
			player_camera.transform = camera_interpolation_start_position.interpolate_with(target_camera_position, camera_interpolation_progress)
			return # no more controls, we're switching host

	if not host_character.is_on_floor():
		host_character.velocity += host_character.get_gravity() * delta
	
	if player_camera:
		var targeting_raycast: RayCast3D = player_camera.find_child("TargetRaycast")
		if targeting_raycast:
			var target: Node3D = targeting_raycast.get_collider()
			if target is CharacterBody3D:
				targeted_character = target

	if Input.is_action_just_pressed("interact"):
		if not targeted_character:
			print("DEBUG: Interact action pressed without target")
		else:
			take_over_host(targeted_character)

	if Input.is_action_just_pressed("jump") and host_character.is_on_floor():
		host_character.velocity.y = JUMP_VELOCITY

	var input_dir := Input.get_vector("move_left", "move_right", "move_forwards", "move_backwards")
	var direction := (host_character.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		host_character.velocity.x = direction.x * SPEED
		host_character.velocity.z = direction.z * SPEED
	else:
		host_character.velocity.x = move_toward(host_character.velocity.x, 0, SPEED)
		host_character.velocity.z = move_toward(host_character.velocity.z, 0, SPEED)

	host_character.move_and_slide()
