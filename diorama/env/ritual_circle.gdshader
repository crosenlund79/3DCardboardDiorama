// Chalk-drawn summoning circle whose lines smoulder with a slow pulse.
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled, cull_disabled;

uniform sampler2D tex : filter_linear_mipmap;
uniform vec3 line_color : source_color = vec3(0.55, 1.0, 0.92);
uniform vec3 glow_color : source_color = vec3(0.15, 0.6, 0.55);
uniform float intensity = 1.0;

void fragment() {
	vec4 t = texture(tex, UV);
	float pulse = 0.75 + 0.25 * sin(TIME * 1.3) + 0.08 * sin(TIME * 5.1 + UV.x * 12.0);
	vec2 d = UV - 0.5;
	float ang = atan(d.y, d.x);
	float sweep = 0.6 + 0.4 * smoothstep(0.7, 1.0, sin(ang * 1.0 - TIME * 0.6));
	vec3 col = line_color * t.r * 0.95 * sweep + glow_color * t.g * 0.35;
	ALBEDO = col * pulse * intensity;
}
