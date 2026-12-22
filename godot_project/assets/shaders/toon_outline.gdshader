shader_type spatial;
render_mode cull_front, unshaded;

uniform vec4 outline_color : source_color = vec4(0.11, 0.09, 0.17, 1.0);
uniform float outline_width : hint_range(0.0, 0.12) = 0.028;

void vertex() {
	VERTEX += NORMAL * outline_width;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
