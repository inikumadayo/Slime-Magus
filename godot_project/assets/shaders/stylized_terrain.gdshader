shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_disabled;

group_uniforms Textures;
uniform sampler2D flat_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cliff_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float flat_uv_scale = 0.11;
uniform float cliff_uv_scale = 0.14;

group_uniforms Palette;
uniform vec4 flat_color : source_color = vec4(0.24, 0.34, 0.23, 1.0);
uniform vec4 flat_accent_color : source_color = vec4(0.18, 0.26, 0.19, 1.0);
uniform vec4 cliff_color : source_color = vec4(0.28, 0.30, 0.36, 1.0);
uniform vec4 low_tint : source_color = vec4(0.10, 0.13, 0.16, 1.0);
uniform float base_y = -0.1;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 triplanar_sample(sampler2D tex, vec3 p, vec3 n, float scale) {
	vec3 w = abs(n);
	w = max(w, vec3(0.001));
	w = w / (w.x + w.y + w.z);
	vec3 sx = texture(tex, p.yz * scale).rgb;
	vec3 sy = texture(tex, p.xz * scale).rgb;
	vec3 sz = texture(tex, p.xy * scale).rgb;
	return sx * w.x + sy * w.y + sz * w.z;
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec3 f_tex = triplanar_sample(flat_tex, world_pos, n, flat_uv_scale);
	vec3 c_tex = triplanar_sample(cliff_tex, world_pos, n, cliff_uv_scale);
	float macro_n = texture(noise_tex, world_pos.xz * 0.032).r;
	float detail_n = texture(noise_tex, world_pos.xz * 0.12).r;

	vec3 ground_col = mix(flat_accent_color.rgb, flat_color.rgb, smoothstep(0.25, 0.78, macro_n)) * mix(0.84, 1.14, f_tex.r * 0.65 + detail_n * 0.35);
	vec3 rock_col = c_tex * cliff_color.rgb * mix(0.82, 1.15, detail_n);

	float slope_blend = smoothstep(0.60, 0.80, n.y);
	vec3 col = mix(rock_col, ground_col, slope_blend);

	// Subtle darkening in low valleys / ravines
	float low_mask = 1.0 - smoothstep(base_y - 0.8, base_y + 1.8, world_pos.y);
	col = mix(col, low_tint.rgb, low_mask * 0.28);

	ALBEDO = col;
	ROUGHNESS = 0.95;
	METALLIC = 0.0;
}
