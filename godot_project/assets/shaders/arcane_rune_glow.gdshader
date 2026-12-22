shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

uniform vec4 primary_color : source_color = vec4(0.28, 0.92, 1.0, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.45, 0.35, 1.0, 1.0);
uniform float swirl_speed = 1.5;
uniform float alpha_val : hint_range(0.0, 1.0) = 0.88;
uniform float edge_glow : hint_range(0.0, 3.0) = 1.35;
uniform bool is_portal_disc = false;

void fragment() {
	float t = TIME * swirl_speed;
	vec2 centered = UV * 2.0 - vec2(1.0);
	float dist = length(centered);
	float ang = atan(centered.y, centered.x);

	float wave = 0.0;
	if (is_portal_disc) {
		float spiral = sin(ang * 4.0 - dist * 10.0 + t * 2.2) * 0.5 + 0.5;
		float rings = sin(dist * 14.0 - t * 3.0) * 0.5 + 0.5;
		wave = mix(spiral, rings, 0.45);
	} else {
		float v1 = sin(UV.y * 12.0 - t * 1.8 + sin(UV.x * 8.0 + t) * 0.8) * 0.5 + 0.5;
		float v2 = cos(UV.x * 10.0 + t * 1.1 + UV.y * 6.0) * 0.5 + 0.5;
		wave = v1 * 0.6 + v2 * 0.4;
	}

	float fresnel = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.2);
	vec3 col = mix(secondary_color.rgb, primary_color.rgb, smoothstep(0.2, 0.85, wave));
	col += mix(primary_color.rgb, vec3(1.0), 0.4) * fresnel * edge_glow * 0.55;

	float final_alpha = alpha_val;
	if (is_portal_disc) {
		float vignette = 1.0 - smoothstep(0.72, 1.0, dist);
		float core_boost = smoothstep(0.32, 0.0, dist) * 0.25;
		col += vec3(0.85, 0.96, 1.0) * core_boost;
		final_alpha *= vignette * (0.72 + 0.28 * wave);
	}

	ALBEDO = col;
	ALPHA = clamp(final_alpha, 0.0, 1.0);
}
