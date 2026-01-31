extends CanvasLayer

@onready var skill_check_rect: ColorRect = $ColorRect

var marker_position: float = 0.0
var marker_speed: float = 0.3 # Speed of marker movement
var marker_active: bool = false
var original_marker_color: Color = Color.WHITE
var hit_marker_color: Color = Color.GREEN
var miss_marker_color: Color = Color.RED

# Skill check zones
var zones: Array[Dictionary] = []

func _ready() -> void:
	# Example: Set up 2 skill check zones
	setup_skill_check([
		{"position": 0.3, "width": 0.08},
		{"position": 0.7, "width": 0.1}
	], 0.3)
	start_skill_check()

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
	if event.is_action_pressed("skill_check"):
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
		print("Skill check SUCCESS!")
	else:
		# Miss! Change marker to red
		material.set_shader_parameter("marker_color", miss_marker_color)
		print("Skill check MISS!")

	# Reset color after short delay
	await get_tree().create_timer(0.2).timeout
	material.set_shader_parameter("marker_color", original_marker_color)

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
