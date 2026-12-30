// nuansa diorama ala game taktik klasik: redup hangat, pinggir gelap, blur tipis di atas dan bawah
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;

void fragment() {
	float soft = smoothstep(0.24, 0.5, abs(SCREEN_UV.y - 0.47));
	vec2 step_size = SCREEN_PIXEL_SIZE * 2.4 * soft;
	vec3 colour = texture(screen, SCREEN_UV).rgb * 4.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			colour += texture(screen, SCREEN_UV + vec2(float(x), float(y)) * step_size).rgb;
		}
	}
	colour /= 13.0;
	float light = dot(colour, vec3(0.3, 0.59, 0.11));
	colour = mix(vec3(light), colour, 0.9);
	colour *= mix(vec3(0.72, 0.74, 0.92), vec3(1.04, 0.98, 0.9), smoothstep(0.3, 0.85, light));
	vec2 from_centre = (SCREEN_UV - vec2(0.5, 0.48)) * vec2(1.0, 1.15);
	colour *= 1.0 - 0.55 * smoothstep(0.28, 0.72, length(from_centre));
	COLOR = vec4(colour, 1.0);
}
