extends CharacterBody3D

# Constants
const SPEED = 250.0

# States
enum State { IDLE, WAITING_TO_MOVE, MOVE }
var state : State = State.IDLE

# Timer
var idle_wait_time: float = 1.5
var idle_timer_count: float = 0

# Node references
@onready var navigation_agent_3d: NavigationAgent3D = $NavigationAgent3D

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	match state:
		State.IDLE:
			_on_idle()
		State.WAITING_TO_MOVE:
			_on_waiting_to_move(delta);
		State.MOVE:
			_on_move(delta) 

	move_and_slide()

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

func _on_navigation_agent_3d_target_reached() -> void:
	state = State.IDLE

func _on_navigation_agent_3d_velocity_computed(safe_velocity: Vector3) -> void:
	if is_on_floor():
		velocity = safe_velocity
