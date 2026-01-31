shader_type canvas_item;

uniform float vignette_intensity = 0.4;

float vignette(vec2 uv){
	uv *= 1.0 - uv.xy;
	float vignette = uv.x * uv.y * 15.0;
	return pow(vignette, vignette_intensity);
}

void fragment(){
	float v = 1.0 - vignette(UV);
	
	COLOR.a = v;
}
//void light() {
//	// Called for every pixel for every light affecting the CanvasItem.
//	// Uncomment to replace the default light processing function with this one.
//}
