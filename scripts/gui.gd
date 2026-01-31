extends CanvasLayer

# Signals for task mode communication
signal skill_check_success
signal skill_check_failed

@onready var skill_check_rect: ColorRect = $ColorRect

var marker_position: float = 0.0
var marker_speed: float = 0.3 # Speed of marker movement
var marker_active: bool = false
var original_marker_color: Color = Color.WHITE
var hit_marker_color: Color = Color.GREEN
var miss_marker_color: Color = Color.RED

# Skill check zones
var zones: Array[Dictionary] = []

# Task mode variables
var task_mode_active: bool = false
var skill_check_timer: Timer = null
var skill_check_frequency: float = 2.0
var task_difficulty: int = 1
var current_skill_check_active: bool = false

func _ready() -> void:
	# Set up skill check timer
	skill_check_timer = Timer.new()
	skill_check_timer.wait_time = skill_check_frequency
	skill_check_timer.timeout.connect(_spawn_skill_check)
	add_child(skill_check_timer)
	
	# Initially hide skill check UI
	hide_skill_check()
	
	# Add to gui group for easy reference
	add_to_group("gui")

func _process(delta: float) -> void:
	if marker_active:
		# Move marker from 0 to 1 (clockwise around the circle)
		marker_position += marker_speed * delta
		if marker_position >= 1.0:
			marker_position = 0.0 # Loop back to start

		var material = skill_check_rect.material as ShaderMaterial
		if material:
			material.set_shader_parameter("marker_position", marker_position)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("skill_check") and current_skill_check_active:
		trigger_skill_check()

func setup_skill_check(skill_zones: Array, speed: float = 0.3) -> void:
	"""Setup skill check with 1-3 zones. Each zone is a dict with 'position' and 'width'."""
	marker_speed = speed
	zones = []

	var material = skill_check_rect.material as ShaderMaterial
	if not material:
		return

	# Disable all zones first
	material.set_shader_parameter("zone1_enabled", false)
	material.set_shader_parameter("zone2_enabled", false)
	material.set_shader_parameter("zone3_enabled", false)

	# Enable and configure zones (max 3)
	for i in min(skill_zones.size(), 3):
		zones.append(skill_zones[i])
		var zone_param = "zone" + str(i + 1)
		material.set_shader_parameter(zone_param + "_position", skill_zones[i].position)
		material.set_shader_parameter(zone_param + "_width", skill_zones[i].width)
		material.set_shader_parameter(zone_param + "_enabled", true)

func start_skill_check() -> void:
	marker_active = true
	marker_position = 0.0
	var material = skill_check_rect.material as ShaderMaterial
	if material:
		material.set_shader_parameter("marker_color", original_marker_color)

func trigger_skill_check() -> void:
	var material = skill_check_rect.material as ShaderMaterial
	if not material:
		return

	# Check if marker is in any skill check zone
	var hit = check_if_in_zone()

	if hit:
		# Success! Change marker to green
		material.set_shader_parameter("marker_color", hit_marker_color)
	else:
		# Miss! Change marker to red
		material.set_shader_parameter("marker_color", miss_marker_color)

	# Reset color after short delay
	await get_tree().create_timer(0.2).timeout
	material.set_shader_parameter("marker_color", original_marker_color)
	
	# Handle result in task mode
	if task_mode_active:
		_handle_skill_check_result(hit)

func check_if_in_zone() -> bool:
	"""Check if the marker is currently within any skill check zone."""
	for zone in zones:
		var zone_pos = zone.position
		var zone_width = zone.width

		# Calculate zone boundaries
		var zone_start = zone_pos - zone_width / 2.0
		var zone_end = zone_pos + zone_width / 2.0

		# Handle wrap-around at 0/1
		if zone_start < 0.0:
			# Zone wraps around start
			if marker_position >= (1.0 + zone_start) or marker_position <= zone_end:
				return true
		elif zone_end > 1.0:
			# Zone wraps around end
			if marker_position >= zone_start or marker_position <= (zone_end - 1.0):
				return true
		else:
			# Normal case
			if marker_position >= zone_start and marker_position <= zone_end:
				return true

	return false

# Task Mode Methods
func start_task_mode(difficulty: int, frequency: float) -> void:
	"""Start task mode with sporadic skill checks"""
	task_mode_active = true
	task_difficulty = difficulty
	skill_check_frequency = frequency
	skill_check_timer.wait_time = skill_check_frequency
	
	# Set up difficulty-based skill check parameters
	setup_difficulty_based_skill_check(difficulty)
	
	# Start the sporadic timer
	skill_check_timer.start()
	
	print("Task mode started - difficulty: ", difficulty, ", frequency: ", frequency)

func end_task_mode() -> void:
	"""End task mode and hide skill check UI"""
	task_mode_active = false
	current_skill_check_active = false
	skill_check_timer.stop()
	hide_skill_check()
	print("Task mode ended")

func show_skill_check() -> void:
	"""Show the skill check UI"""
	skill_check_rect.visible = true
	start_skill_check()
	current_skill_check_active = true

func hide_skill_check() -> void:
	"""Hide the skill check UI"""
	skill_check_rect.visible = false
	marker_active = false
	current_skill_check_active = false

func _spawn_skill_check() -> void:
	"""Spawn a new skill check during task mode"""
	if task_mode_active and not current_skill_check_active:
		show_skill_check()
		# Set a timeout to auto-fail if player doesn't respond
		await get_tree().create_timer(3.0).timeout
		if current_skill_check_active:
			# Player didn't respond in time - auto fail
			_handle_skill_check_result(false)

func setup_difficulty_based_skill_check(difficulty: int) -> void:
	"""Setup skill check zones and speed based on difficulty"""
	var zones_config: Array[Dictionary] = []
	var speed: float = 0.3
	
	match difficulty:
		1: # Easy
			zones_config = [{"position": 0.5, "width": 0.2}]
			speed = 0.2
		2: # Medium-Easy
			zones_config = [{"position": 0.3, "width": 0.15}, {"position": 0.7, "width": 0.15}]
			speed = 0.25
		3: # Medium
			zones_config = [{"position": 0.25, "width": 0.1}, {"position": 0.75, "width": 0.1}]
			speed = 0.3
		4: # Hard
			zones_config = [{"position": 0.2, "width": 0.08}, {"position": 0.5, "width": 0.08}, {"position": 0.8, "width": 0.08}]
			speed = 0.4
		5: # Very Hard
			zones_config = [{"position": 0.15, "width": 0.06}, {"position": 0.45, "width": 0.06}, {"position": 0.75, "width": 0.06}]
			speed = 0.5
		_: # Default
			zones_config = [{"position": 0.5, "width": 0.15}]
			speed = 0.3
	
	setup_skill_check(zones_config, speed)

func _handle_skill_check_result(success: bool) -> void:
	"""Handle the result of a skill check attempt"""
	current_skill_check_active = false
	hide_skill_check()
	
	if success:
		skill_check_success.emit()
		print("Skill check SUCCESS!")
	else:
		skill_check_failed.emit()
		print("Skill check FAILED!")
