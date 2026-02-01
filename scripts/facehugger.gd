class_name FaceHugger extends RigidBody3D

const SPEED = 5.0
const SPRINT_SPEED = 6.0
const JUMP_VELOCITY = 4.5
const LOOK_SENSITIVITY = 0.001
const IMPULSE_FORCE = 7.0
const MAX_HEALTH = 50.0
const DAMAGE_PER_SECOND = 10.0
const REGEN_PER_SECOND = 5.0
const SPRINT_DAMAGE_MULTIPLIER = 3.0 # Extra damage when sprinting

@export var host_character: CrewMember = null
@export var player_camera: Camera3D = null
@export var facehugger_collider: CollisionShape3D = null
@export var red_vignette: ColorRect = null
@export var black_vignette: ColorRect = null
@export var game_manager: Node3D = null
@onready var audio_stream_player: AudioStreamPlayer = $AudioStreamPlayer

var previous_host_character: CrewMember = null
var health = MAX_HEALTH
var is_alive: bool = true
var force_detach: bool = false

# Task mode variables
var movement_disabled: bool = false


# Signal
signal alert_player_position(player_position: Vector3)
signal health_changed(current: float, max: float)
signal host_changed(host: CrewMember)

func die() -> void:
	if is_alive:
		is_alive = false
		if game_manager:
			game_manager.player_has_died()
		else:
			print("WARN: Player died, but couldn't find a GameManager to handle it")

func take_over_host(new_host: CrewMember):
	assert(new_host)
	host_character = new_host

	# Reset the host's velocity to prevent bobbing
	host_character.velocity = Vector3.ZERO

	host_character.attach_facehugger(self )
	reparent(new_host)
	rotation = Vector3.ZERO
	player_camera.rotation = Vector3.ZERO
	position = Vector3.UP * 1.5 # TODO maybe don't hardcode relative camera transform
	facehugger_collider.disabled = true
	freeze = true
	host_changed.emit(host_character)

	# Play audio when taking over host
	if audio_stream_player:
		audio_stream_player.play()

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	assert(facehugger_collider)
	assert(player_camera)
	assert(red_vignette)
	assert(black_vignette)

	red_vignette.visible = true # it's not visible by default to avoid editor clutter

	# Add to player group for easy reference
	add_to_group("player")

	# Connect to task area signals (deferred to ensure all nodes are ready)
	call_deferred("connect_task_signals")

	health_changed.emit(health, MAX_HEALTH)
	host_changed.emit(host_character)

func _input(event) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if not is_alive:
		return

	var character: Node3D = host_character
	if not host_character:
		character = player_camera
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		character.global_rotate(Vector3.DOWN, event.screen_relative.x * LOOK_SENSITIVITY)
		player_camera.rotation.x -= event.screen_relative.y * LOOK_SENSITIVITY
		player_camera.rotation.x = clamp(player_camera.rotation.x, -1.5, 1.5)


func _physics_process(delta: float) -> void:
	if not is_alive:
		return
	# this can unassign host character, so it must be first
	if force_detach or (Input.is_action_just_pressed("jump") and not movement_disabled):
		if host_character:
			host_character.detach_facehugger()
		previous_host_character = host_character
		if previous_host_character:
			previous_host_character.set_collision_layer_value(1, 0)
		host_character = null
		host_changed.emit(null)
		facehugger_collider.disabled = false
		freeze = false
		reparent(get_tree().root)
		var camera_forward := -player_camera.global_basis.z

		if previous_host_character or linear_velocity.length() < 2.5:
			var impulse_force = IMPULSE_FORCE / 2 if force_detach else IMPULSE_FORCE
			apply_impulse(camera_forward * impulse_force)
		force_detach = false

	var amount_healed = 0.0
	if host_character:
		var amount_attempted_healed = DAMAGE_PER_SECOND * delta

		# Apply extra damage when sprinting
		if Input.is_action_pressed("sprint"):
			amount_attempted_healed *= SPRINT_DAMAGE_MULTIPLIER

		if health < MAX_HEALTH:
			amount_attempted_healed += REGEN_PER_SECOND * delta

		amount_healed += host_character.take_damage(amount_attempted_healed)
		if not host_character.is_alive:
			force_detach = true

	var delta_health = - DAMAGE_PER_SECOND * delta + amount_healed
	health += delta_health

	var _last_health := MAX_HEALTH
	if health != _last_health:
		_last_health = health
		health_changed.emit(health, MAX_HEALTH)

	if health >= MAX_HEALTH:
		health = MAX_HEALTH

	if health < 0:
		health = 0
		die()
	var normalized_health = clamp(1.0 - (health / MAX_HEALTH), 0, 1)
	red_vignette.material.set("shader_parameter/vignette_intensity", normalized_health ** 2)

	if host_character:
		var normalized_host_health = clamp(1.0 - host_character.health / host_character.MAX_HEALTH, 0, 1)
		black_vignette.material.set("shader_parameter/vignette_intensity", normalized_host_health ** 2)
		black_vignette.visible = true
	else:
		black_vignette.visible = false


	if not host_character:
		return # after this is host-only logic

	if not host_character.is_on_floor():
		host_character.velocity += host_character.get_gravity() * delta

	# Only allow movement if not in task mode
	if not movement_disabled:
		var input_dir := Input.get_vector("move_left", "move_right", "move_forwards", "move_backwards")
		var direction := (host_character.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

		# Determine movement speed based on sprint input
		var current_speed = SPRINT_SPEED if Input.is_action_pressed("sprint") else SPEED

		if direction:
			host_character.velocity.x = direction.x * current_speed
			host_character.velocity.z = direction.z * current_speed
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

func _on_body_entered(body: Node) -> void:
	if body is CrewMember and body != previous_host_character:
		call_deferred("take_over_host", body)
