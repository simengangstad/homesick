extends Area3D
class_name TaskArea

# Signals for task mode communication
signal task_started
signal task_completed
signal task_failed

 # Export variables for task configuration
@export var task_difficulty: int = 1 # 1-5 scale
@export var required_successes: int = 3
@export var skill_check_frequency: float = 2.0 # seconds between checks
@export var interaction_prompt: String = "Press E to start task"
@export var gpu_particles_3d: GPUParticles3D = null

# Internal state
var player_in_area: bool = false
var task_active: bool = false
var task_completed_flag: bool = false
var success_count: int = 0
var face: Node3D = null
var gui_controller: CanvasLayer = null

# UI elements
var interaction_label: Label = null

func _ready() -> void:
	# Add to task areas group for easy reference
	add_to_group("task_areas")

	# Connect area signals
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	# Find references to other systems (with fallback)
	face = get_tree().get_first_node_in_group("player")
	gui_controller = get_tree().get_first_node_in_group("gui")

	# Create interaction prompt UI
	create_interaction_prompt()

	# Connect to facehugger host_changed signal
	if face and face.has_signal("host_changed"):
		face.host_changed.connect(_on_host_changed)

func create_interaction_prompt() -> void:
	# Create a simple interaction prompt (you may want to customize this)
	var prompt_container = Control.new()
	prompt_container.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	interaction_label = Label.new()
	interaction_label.text = interaction_prompt
	interaction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_container.add_child(interaction_label)
	prompt_container.visible = false
	get_tree().current_scene.add_child.call_deferred(prompt_container)

func _on_body_entered(body: Node3D) -> void:
	# Check if body is the player's host character
	if face and face.host_character and body == face.host_character:
		player_in_area = true
		if not task_completed_flag:
			show_interaction_prompt()

func _on_body_exited(body: Node3D) -> void:
	# Check if body is the player's host character
	if face and face.host_character and body == face.host_character:
		player_in_area = false
		hide_interaction_prompt()
		if task_active:
			cancel_task()

func show_interaction_prompt() -> void:
	if interaction_label and interaction_label.get_parent():
		interaction_label.get_parent().visible = true

func hide_interaction_prompt() -> void:
	if interaction_label and interaction_label.get_parent():
		interaction_label.get_parent().visible = false

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and player_in_area:
		if task_active:
			# Cancel task if already active
			cancel_task()
		elif not task_completed_flag:
			# Start task if not completed
			start_task()

func start_task() -> void:
	task_active = true
	success_count = 0
	hide_interaction_prompt()

	# Signal to disable player movement
	task_started.emit()

	# Connect to GUI signals for this task instance
	if gui_controller:
		if not gui_controller.skill_check_success.is_connected(_on_skill_check_success):
			gui_controller.skill_check_success.connect(_on_skill_check_success)
		if not gui_controller.skill_check_failed.is_connected(_on_skill_check_failed):
			gui_controller.skill_check_failed.connect(_on_skill_check_failed)
		gui_controller.start_task_mode(task_difficulty, skill_check_frequency)

func _on_skill_check_success() -> void:
	success_count += 1
	print("Task progress: ", success_count, "/", required_successes)

	if success_count >= required_successes:
		complete_task()

func _on_skill_check_failed() -> void:
	print("Skill check failed! Alerting crew members...")

	# Tell player controller to emit alert
	if face:
		face.emit_player_alert()

	task_failed.emit()

func _on_host_changed(new_host: CrewMember) -> void:
	# Cancel task if player detaches from host
	if new_host == null and task_active:
		print("Player detached from host - cancelling task")
		cancel_task()

func complete_task() -> void:
	task_active = false
	task_completed_flag = true
	print("Task completed successfully!")
	task_completed.emit()

	# Stop particle effect if it exists
	if gpu_particles_3d:
		gpu_particles_3d.emitting = false

	# Disconnect from GUI signals
	if gui_controller:
		if gui_controller.skill_check_success.is_connected(_on_skill_check_success):
			gui_controller.skill_check_success.disconnect(_on_skill_check_success)
		if gui_controller.skill_check_failed.is_connected(_on_skill_check_failed):
			gui_controller.skill_check_failed.disconnect(_on_skill_check_failed)
		gui_controller.end_task_mode()

	# Hide interaction prompt permanently
	hide_interaction_prompt()

func cancel_task() -> void:
	task_active = false
	success_count = 0
	task_failed.emit()

	# Disconnect from GUI signals
	if gui_controller:
		if gui_controller.skill_check_success.is_connected(_on_skill_check_success):
			gui_controller.skill_check_success.disconnect(_on_skill_check_success)
		if gui_controller.skill_check_failed.is_connected(_on_skill_check_failed):
			gui_controller.skill_check_failed.disconnect(_on_skill_check_failed)
		gui_controller.end_task_mode()
