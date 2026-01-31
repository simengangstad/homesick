extends Node3D

const SPEED = 5.0
const JUMP_VELOCITY = 4.5
const LOOK_SENSITIVITY = 0.001
const IMPULSE_FORCE = 7.0
const MAX_HEALTH = 100.0
const DAMAGE_PER_SECOND = 10.0
const REGEN_PER_SECOND = 5.0

@export var host_character: CharacterBody3D = null
@export var player_camera: Camera3D = null
@export var facehugger_body: RigidBody3D = null
@export var facehugger_collider: CollisionShape3D = null
@export var red_screen_edges_ui: ColorRect = null

var previous_host_character: CharacterBody3D = null
var health = MAX_HEALTH

# Task mode variables
var movement_disabled: bool = false

# Alert signal
signal alert_player_position(player_position: Vector3)

func take_over_host(new_host: CharacterBody3D):
	assert(new_host)
	host_character = new_host
	facehugger_body.reparent(new_host)
	facehugger_body.rotation = Vector3.ZERO
	player_camera.rotation = Vector3.ZERO
	facehugger_body.position = Vector3.UP * 0.5  # TODO maybe don't hardcode relative camera transform
	facehugger_collider.disabled = true
	facehugger_body.freeze = true

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	assert(facehugger_body)
	assert(facehugger_collider)
	assert(player_camera)
	assert(red_screen_edges_ui)
	red_screen_edges_ui.visible = true  # it's not visible by default to avoid editor clutter
	
	# Add to player group for easy reference
	add_to_group("player")
	
	# Connect to task area signals (deferred to ensure all nodes are ready)
	call_deferred("connect_task_signals")

func _input(event) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	var character: Node3D = host_character
	if not host_character:
		character = player_camera
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		character.global_rotate(Vector3.DOWN, event.screen_relative.x * LOOK_SENSITIVITY)
		player_camera.rotation.x -= event.screen_relative.y * LOOK_SENSITIVITY

func _physics_process(delta: float) -> void:
	# this can unassign host character, so it must be first
	if Input.is_action_just_pressed("jump"):
		previous_host_character = host_character
		if previous_host_character:
			previous_host_character.set_collision_layer_value(1, 0)
		host_character = null
		facehugger_collider.disabled = false
		facehugger_body.freeze = false
		facehugger_body.reparent(get_tree().root)
		var camera_forward := -player_camera.global_basis.z
		
		if previous_host_character or facehugger_body.linear_velocity.length() < 2.5:
			facehugger_body.apply_impulse(camera_forward * IMPULSE_FORCE)

	var normalized_health = clamp(1.0 - (health / MAX_HEALTH), 0, 1)
	red_screen_edges_ui.material.set("shader_parameter/vignette_intensity", normalized_health)
	if not host_character:
		health -= DAMAGE_PER_SECOND * delta
		if health < 0:
			print("DEAD")  # TODO game manager
		return  # after this is host logic, don't run if no host
	else:
		# TODO only if host_character has health
		health += REGEN_PER_SECOND * delta
		if health > MAX_HEALTH:
			health = MAX_HEALTH

	if not host_character.is_on_floor():
		host_character.velocity += host_character.get_gravity() * delta

	# Only allow movement if not in task mode
	if not movement_disabled:
		var input_dir := Input.get_vector("move_left", "move_right", "move_forwards", "move_backwards")
		var direction := (host_character.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		if direction:
			host_character.velocity.x = direction.x * SPEED
			host_character.velocity.z = direction.z * SPEED
		else:
			host_character.velocity.x = move_toward(host_character.velocity.x, 0, SPEED)
			host_character.velocity.z = move_toward(host_character.velocity.z, 0, SPEED)
	else:
		# In task mode - stop horizontal movement but allow gravity
		host_character.velocity.x = move_toward(host_character.velocity.x, 0, SPEED)
		host_character.velocity.z = move_toward(host_character.velocity.z, 0, SPEED)

	host_character.move_and_slide()

func connect_task_signals() -> void:
	# Find and connect to all task areas in the scene
	var task_areas = get_tree().get_nodes_in_group("task_areas")
	for area in task_areas:
		if area.has_signal("task_started") and not area.task_started.is_connected(_on_task_started):
			area.task_started.connect(_on_task_started)
		if area.has_signal("task_completed") and not area.task_completed.is_connected(_on_task_completed):
			area.task_completed.connect(_on_task_completed)
		if area.has_signal("task_failed") and not area.task_failed.is_connected(_on_task_failed):
			area.task_failed.connect(_on_task_failed)

func _on_task_started() -> void:
	print("Player movement disabled - task started")
	movement_disabled = true

func _on_task_completed() -> void:
	print("Player movement enabled - task completed")
	movement_disabled = false

func _on_task_failed() -> void:
	print("Player movement enabled - task failed")
	movement_disabled = false

func emit_player_alert() -> void:
	# Emit alert with current player position
	if host_character:
		alert_player_position.emit(host_character.global_position)
		print("Player alert emitted at position: ", host_character.global_position)

func _on_facehugger_body_body_entered(body: Node) -> void:
	if body is CharacterBody3D and body != previous_host_character:
		call_deferred("take_over_host", body)
