class_name CrewMember extends CharacterBody3D

# Constants
const SPEED = 100.0
const MAX_HEALTH = 200.0
@export var ALERT_RANGE = 100.0  # 5 meter alert detection range
@export var CHASE_SPEED = 300.0  # Speed when chasing player
@onready var crew_animated: Node3D = %crew_animated

# States
enum State { IDLE, WAITING_TO_MOVE, MOVE, ALERTED, CHASING, SEARCHING }
var state : State = State.IDLE
var health = MAX_HEALTH
var is_alive: bool = true

# Timer
var idle_wait_time: float = 1.5
var idle_timer_count: float = 0

# Search timer
var search_duration: float = 5.0  # How long to search at alert location
var search_timer: float = 0.0
var search_move_interval: float = 0.8  # Time between search movements
var search_move_timer: float = 0.0

# Alert state
var is_alerted: bool = false
var alert_target_position: Vector3 = Vector3.ZERO
var face: Node3D = null
var visible_bodies = []

# Node references
@onready var navigation_agent_3d: NavigationAgent3D = $NavigationAgent3D

var attached_facehugger: FaceHugger = null

# This is called by the facehugger when attaching
func attach_facehugger(facehugger: FaceHugger) -> void:
	attached_facehugger = facehugger
	visible = false

# This is called by the facehugger when detaching
func detach_facehugger() -> void:
	attached_facehugger = null
	health = 0  # we want the character to die when we detach from it
	visible = true

# returns the damage taken
func take_damage(damage: float) -> float:
	var health_before = health
	health -= damage
	if health <= 0:
		health = 0
	var damage_taken = health_before - health
	return damage_taken

func die() -> void:
	if is_alive:
		print("CrewMember died: ", self)
		is_alive = false
		crew_animated.position += Vector3.UP * 0.2
		crew_animated.global_rotate(Vector3.RIGHT, PI/2)  # TODO animation

func _ready() -> void:
	# Add to crew member group for easy reference
	add_to_group("crew_members")
	
	# Find player controller reference
	face = get_tree().get_first_node_in_group("player")
	
	# Connect to player alert signal (deferred to ensure all nodes ready)
	call_deferred("connect_alert_signals")

func connect_alert_signals() -> void:
	# Connect directly to player's alert signal
	if face and face.has_signal("alert_player_position"):
		if not face.alert_player_position.is_connected(_on_alert):
			face.alert_player_position.connect(_on_alert)
			print("Crew member connected to player alerts")

func _on_alert(player_position: Vector3) -> void:
	# Always respond to alerts - move to the player's position
	print("Crew member alerted! Moving to player position: ", player_position)
	is_alerted = true
	alert_target_position = player_position
	state = State.ALERTED

func _physics_process(delta: float) -> void:
	if health <= 0:
		die()
	if not is_alive:
		return
	if attached_facehugger:
		return  # CharacteBody is controlled by the facehugger script

	for body in visible_bodies:
		var body_is_suspicious: bool = false
		if body is FaceHugger:
			body_is_suspicious = true
		if body is CrewMember:
			if body.attached_facehugger and not body.attached_facehugger.movement_disabled:
				body_is_suspicious = true

		if body_is_suspicious:
			print("CrewMember saw something suspicious: ", body)
			_on_alert(body.global_position)

	if not is_on_floor():
		velocity += get_gravity() * delta

	match state:
		State.IDLE:
			_on_idle()
		State.WAITING_TO_MOVE:
			_on_waiting_to_move(delta)
		State.MOVE:
			_on_move(delta)
		State.ALERTED:
			_on_alerted()
		State.CHASING:
			_on_chasing(delta)
		State.SEARCHING:
			_on_searching(delta)

	move_and_slide()
	
	# Rotate crew_animated to face velocity direction
	var horizontal_velocity = Vector3(velocity.x, 0, velocity.z)
	if horizontal_velocity.length() > 0.1:
		crew_animated.rotation.y = atan2(horizontal_velocity.x, horizontal_velocity.z)

func _on_alerted() -> void:
	# Move towards the alert target position
	navigation_agent_3d.target_position = alert_target_position
	state = State.CHASING
	print("Crew member now chasing player at: ", alert_target_position)

func _on_chasing(delta: float) -> void:
	# Navigate to the fixed alert position (don't continuously track player)
	var current_position = global_transform.origin
	var next_position = navigation_agent_3d.get_next_path_position()
	var direction = (next_position - current_position).normalized()
	
	navigation_agent_3d.velocity = direction * CHASE_SPEED * delta
	
	# Check if we've reached the alert position
	var distance_to_target = global_position.distance_to(alert_target_position)
	if distance_to_target < 2.0:
		print("Crew member reached alert position, searching...")
		velocity = Vector3.ZERO
		search_timer = search_duration
		search_move_timer = 0.0  # Start moving immediately
		state = State.SEARCHING

func _on_searching(delta: float) -> void:
	# Move around the alert location in a 1m radius
	search_timer -= delta
	search_move_timer -= delta
	
	# Pick a new random position within 1m radius
	if search_move_timer <= 0.0:
		var random_offset = Vector3(
			randf_range(-1.0, 1.0),
			0.0,
			randf_range(-1.0, 1.0)
		).normalized() * randf_range(0.2, 1.0)  # Random distance between 0.2-1.0m
		
		var search_position = alert_target_position + random_offset
		
		# Ensure position is valid on navmesh
		var valid_position = NavigationServer3D.map_get_closest_point(
			navigation_agent_3d.get_navigation_map(),
			search_position
		)
		
		navigation_agent_3d.target_position = valid_position
		search_move_timer = search_move_interval
	
	# Navigate to current search position
	var current_position = global_transform.origin
	var next_position = navigation_agent_3d.get_next_path_position()
	var direction = (next_position - current_position).normalized()
	
	# Move slower while searching
	navigation_agent_3d.velocity = direction * SPEED * delta * 0.5
	
	if search_timer <= 0.0:
		print("Crew member finished searching, resuming patrol")
		is_alerted = false
		state = State.IDLE

func _on_idle():
	velocity = Vector3.ZERO
	idle_timer_count = idle_wait_time
	state = State.WAITING_TO_MOVE
	
func _on_waiting_to_move(delta: float):
	idle_timer_count -= delta

	if idle_timer_count <= 0.0:
		var offset_x = randf_range(1, 100) * (-1 if randf() < 0.5 else 1)
		var offset_z = randf_range(1, 100) * (-1 if randf() < 0.5 else 1)
		var target_location = global_transform.origin + Vector3(offset_x, 0.0, offset_z)

		var target_within_map = \
			NavigationServer3D.map_get_closest_point(
				navigation_agent_3d.get_navigation_map(),
				target_location,
			)

		idle_timer_count = 0.0
		navigation_agent_3d.target_position = target_within_map
		state = State.MOVE

func _on_move(delta: float):
	var current_position = global_transform.origin
	var next_position = navigation_agent_3d.get_next_path_position()

	var direction = (next_position - current_position).normalized()
	
	navigation_agent_3d.velocity = direction * SPEED * delta

func _on_navigation_agent_3d_velocity_computed(safe_velocity: Vector3) -> void:
	if is_on_floor():
		velocity = safe_velocity

func _on_vision_area_body_exited(body: Node3D) -> void:
	if body not in visible_bodies:
		print("WARNING: body exited vision area but was not in visible_bodies: ", body)
	else:
		visible_bodies.erase(body)


func _on_vision_area_body_entered(body: Node3D) -> void:
	if body not in visible_bodies:
		visible_bodies.append(body)
	pass # Replace with function body.


func _on_navigation_agent_3d_navigation_finished() -> void:
	# Only return to idle if not alerted
	if state != State.CHASING:
		state = State.IDLE
