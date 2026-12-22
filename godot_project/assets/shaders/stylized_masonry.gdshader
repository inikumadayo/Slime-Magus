shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_disabled;

group_uniforms Textures;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float uv_scale = 1.0;
uniform float normal_depth : hint_range(0.0, 2.5) = 1.15;

group_uniforms Palette;
uniform vec4 base_tint : source_color = vec4(0.44, 0.45, 0.54, 1.0);
uniform vec4 grime_color : source_color = vec4(0.14, 0.18, 0.15, 1.0);
uniform vec4 top_color : source_color = vec4(0.24, 0.30, 0.24, 1.0);
uniform vec4 vein_color : source_color = vec4(0.42, 0.72, 1.0, 1.0);
uniform vec4 rim_color : source_color = vec4(0.45, 0.58, 0.85, 1.0);

group_uniforms Blending;
uniform float ground_y = 0.0;
uniform float grime_height : hint_range(0.1, 5.0) = 1.4;
uniform float grime_strength : hint_range(0.0, 1.0) = 0.45;
uniform float top_blend_strength : hint_range(0.0, 1.0) = 0.35;
uniform float painterly_strength : hint_range(0.0, 0.6) = 0.22;
uniform float vein_strength : hint_range(0.0, 2.0) = 0.0;
uniform float rim_strength : hint_range(0.0, 1.5) = 0.18;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = UV * uv_scale;
	vec3 tex_col = texture(albedo_tex, uv).rgb;

	// World-space painterly breakup (removes tiling repetition like hand-painted stone)
	float n_detail = texture(noise_tex, (world_pos.xz + world_pos.xy) * 0.14).r;
	float n_macro = texture(noise_tex, world_pos.xz * 0.045 + vec2(world_pos.y * 0.08, world_pos.y * 0.05)).r;
	float brush_mod = mix(1.0 - painterly_strength, 1.0 + painterly_strength * 0.7, n_detail * 0.65 + n_macro * 0.35);

	vec3 col = tex_col * base_tint.rgb * brush_mod;

	// Grounding moss/crevice darkening near wall bases
	float h_factor = 1.0 - smoothstep(ground_y - 0.1, ground_y + grime_height, world_pos.y);
	float grime_mask = clamp(h_factor * grime_strength * (0.65 + 0.35 * n_macro), 0.0, 0.92);
	col = mix(col, grime_color.rgb, grime_mask);

	// Top cap blend (moss / snow / damp stone on upward-facing ledges)
	float top_mask = smoothstep(0.55, 0.85, world_normal.y) * clamp(top_blend_strength * (0.75 + 0.25 * n_detail), 0.0, 1.0);
	col = mix(col, top_color.rgb, top_mask);

	ALBEDO = col;
	NORMAL_MAP = texture(normal_tex, uv).rgb;
	NORMAL_MAP_DEPTH = normal_depth;
	ROUGHNESS = 0.94;
	METALLIC = 0.0;

	// Subtle cool rim + optional glowing crystal veins (Ice Citadel)
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.5);
	vec3 em = rim_color.rgb * fresnel * rim_strength;
	if (vein_strength > 0.001) {
		float ridge = pow(max(0.0, 1.0 - abs(n_macro * 2.0 - 1.0)), 8.0);
		em += vein_color.rgb * ridge * vein_strength;
	}
	EMISSION = em;
}
