shader_type sky;

uniform sampler2D sky_panorama : source_color, filter_linear;

void sky() {
	// Place the photographed horizon well below the floating arena.
	const float CLOUD_HORIZON = 0.61;
	float latitude = SKY_COORDS.y * (0.5 / CLOUD_HORIZON);
	vec3 photograph = texture(sky_panorama, vec2(SKY_COORDS.x, latitude)).rgb;
	float haze = smoothstep(0.59, 0.82, SKY_COORDS.y);
	vec3 haze_color = mix(vec3(0.66, 0.78, 0.86), vec3(0.50, 0.64, 0.75), haze);
	COLOR = mix(photograph, haze_color, mix(0.18, 1.0, haze));
}
