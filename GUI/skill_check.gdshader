shader_type canvas_item;

uniform vec4 bg_color : source_color = vec4(0.2, 0.2, 0.25, 1.0);
uniform vec4 border_color : source_color = vec4(0.3, 0.3, 0.35, 1.0);

uniform float radius : hint_range(0.0, 1.0) = 0.4; // Radius of the circle
uniform float ring_thickness : hint_range(0.0, 0.2) = 0.04; // Thickness of the ring
uniform float border_thickness : hint_range(0.0, 0.2) = 0.04; // Border thickness around ring

uniform float marker_position : hint_range(0.0, 1.0) = 0.0; // Marker position (0 = top, moving clockwise)
uniform float marker_size : hint_range(0.01, 0.2) = 0.08; // Marker width
uniform float marker_height : hint_range(0.0, 1.0) = 0.12; // Marker radial thickness (height)
uniform vec4 marker_color : source_color = vec4(1.0, 1.0, 1.0, 1.0); // Marker color

// Skill check zones (up to 3)
uniform float zone1_position : hint_range(0.0, 1.0) = 0.25; // First zone position
uniform float zone1_width : hint_range(0.0, 0.5) = 0.1; // First zone width
uniform bool zone1_enabled = true;

uniform float zone2_position : hint_range(0.0, 1.0) = 0.5; // Second zone position
uniform float zone2_width : hint_range(0.0, 0.5) = 0.1; // Second zone width
uniform bool zone2_enabled = false;

uniform float zone3_position : hint_range(0.0, 1.0) = 0.75; // Third zone position
uniform float zone3_width : hint_range(0.0, 0.5) = 0.1; // Third zone width
uniform bool zone3_enabled = false;

uniform vec4 zone_color : source_color = vec4(0.2, 1.0, 0.4, 1.0); // Skill check zone color

uniform float edge_softness : hint_range(0.0, 0.02) = 0.002; // Soft transition width

void fragment() {
    // === Step 1: Generate symmetric coordinates ===
    // UV centered at (0,0) in [-1,1]
    vec2 uv = UV * 2.0 - 1.0;

    // === Step 2: Compute radius and angle ===
    float r = length(uv);
    float angle = atan(uv.y, uv.x); // [-PI, PI]
    float theta = mod(angle + 1.5 * PI, 2.0 * PI); // Top = 0°, increasing clockwise

    float s = edge_softness;

    // === Step 3: Calculate ring boundaries ===
    // Main ring boundaries (centered at radius)
    float ring_outer_radius = radius + ring_thickness / 2.0;
    float ring_inner_radius = radius - ring_thickness / 2.0;

    // Border boundaries (extends beyond main ring)
    float border_outer_radius = ring_outer_radius + border_thickness;
    float border_inner_radius = ring_inner_radius - border_thickness;

    // === Step 4: Define ring regions ===
    float border_mask = smoothstep(border_inner_radius - s, border_inner_radius + s, r) - smoothstep(border_outer_radius - s, border_outer_radius + s, r);
    float ring_mask = smoothstep(ring_inner_radius - s, ring_inner_radius + s, r) - smoothstep(ring_outer_radius - s, ring_outer_radius + s, r);

    // === Step 5: Draw border and background ===
    vec4 col = border_color * border_mask;
    col = mix(col, bg_color, ring_mask);

    // === Step 6: Draw skill check zones ===
    float zone_mask = 0.0;

    if (zone1_enabled) {
        float zone1_angle = zone1_position * 2.0 * PI;
        float zone1_half = zone1_width * PI;
        float angle_diff1 = abs(theta - zone1_angle);
        if (angle_diff1 > PI) angle_diff1 = 2.0 * PI - angle_diff1;
        zone_mask = max(zone_mask, 1.0 - smoothstep(zone1_half - s, zone1_half + s, angle_diff1));
    }

    if (zone2_enabled) {
        float zone2_angle = zone2_position * 2.0 * PI;
        float zone2_half = zone2_width * PI;
        float angle_diff2 = abs(theta - zone2_angle);
        if (angle_diff2 > PI) angle_diff2 = 2.0 * PI - angle_diff2;
        zone_mask = max(zone_mask, 1.0 - smoothstep(zone2_half - s, zone2_half + s, angle_diff2));
    }

    if (zone3_enabled) {
        float zone3_angle = zone3_position * 2.0 * PI;
        float zone3_half = zone3_width * PI;
        float angle_diff3 = abs(theta - zone3_angle);
        if (angle_diff3 > PI) angle_diff3 = 2.0 * PI - angle_diff3;
        zone_mask = max(zone_mask, 1.0 - smoothstep(zone3_half - s, zone3_half + s, angle_diff3));
    }

    zone_mask *= ring_mask; // Only show zones on the ring
    col = mix(col, zone_color, zone_mask);

    // === Step 7: Draw marker ===
    float marker_angle = marker_position * 2.0 * PI;
    float angle_diff = abs(theta - marker_angle);
    // Handle wrap-around at 0/2π
    if (angle_diff > PI) {
        angle_diff = 2.0 * PI - angle_diff;
    }
    float marker_half_width = marker_size * PI;
    float marker_mask = 1.0 - smoothstep(marker_half_width - s, marker_half_width + s, angle_diff);

    // Marker radial boundaries (centered at radius, extending by marker_height/2)
    float marker_outer = radius + marker_height / 2.0;
    float marker_inner = radius - marker_height / 2.0;
    float marker_radial_mask = smoothstep(marker_inner - s, marker_inner + s, r) - smoothstep(marker_outer - s, marker_outer + s, r);

    marker_mask *= marker_radial_mask; // Apply radial mask to marker
    col = mix(col, marker_color, marker_mask);

    // === Step 8: Transparent outside/inside ===
    // Calculate maximum extent considering marker can extend beyond borders
    float max_outer = max(border_outer_radius, radius + marker_height / 2.0);
    float min_inner = min(border_inner_radius, radius - marker_height / 2.0);

    if (r < min_inner - s || r > max_outer + s) {
        col.a = 0.0;
    }

    COLOR = col;
}
