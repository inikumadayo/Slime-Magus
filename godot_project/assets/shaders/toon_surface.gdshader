shader_type spatial;
render_mode diffuse_toon, specular_toon;

uniform vec4 albedo_color : source_color = vec4(0.24, 0.86, 0.82, 1.0);
uniform vec4 rim_color : source_color = vec4(0.75, 0.98, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 2.0) = 0.45;
uniform float rim_power : hint_range(1.0, 8.0) = 3.2;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_strength : hint_range(0.0, 4.0) = 0.0;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.45;

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	ALBEDO = albedo_color.rgb;
	ROUGHNESS = roughness_value;
	EMISSION = emission_color.rgb * emission_strength + rim_color.rgb * fresnel * rim_strength;
}
