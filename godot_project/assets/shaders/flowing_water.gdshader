shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 deep_color : source_color = vec4(0.06, 0.24, 0.34, 0.92);
uniform vec4 foam_color : source_color = vec4(0.45, 0.92, 0.98, 0.96);
uniform float flow_speed = 1.6;

void fragment() {
	vec2 uv1 = UV * vec2(8.0, 2.5) + vec2(TIME * flow_speed * 0.22, sin(UV.x * 12.0 + TIME * 1.4) * 0.08);
	float wave = sin(uv1.x * 6.2831 + cos(uv1.y * 6.2831)) * 0.5 + 0.5;
	float crest = smoothstep(0.76, 0.94, wave);
	vec3 col = mix(deep_color.rgb, foam_color.rgb, crest * 0.72);
	ALBEDO = col;
	EMISSION = foam_color.rgb * crest * 0.45 + deep_color.rgb * 0.18;
	ROUGHNESS = 0.18;
	ALPHA = 0.88;
}
