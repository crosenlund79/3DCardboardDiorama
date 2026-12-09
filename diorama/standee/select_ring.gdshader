// Soft chalk-white selection ring drawn on the floor around a base.
shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, shadows_disabled, cull_disabled;

uniform float strength = 1.0;
uniform vec3 color : source_color = vec3(0.96, 0.92, 0.82);

void fragment() {
	vec2 d = UV - 0.5;
	float r = length(d) * 2.0;
	float ring = smoothstep(0.83, 0.86, r) * (1.0 - smoothstep(0.93, 0.96, r));
	float inner = smoothstep(0.7, 0.86, r) * (1.0 - smoothstep(0.86, 0.9, r)) * 0.25;
	// dashes that slowly rotate
	float a = atan(d.y, d.x);
	float dash = smoothstep(-0.2, 0.2, sin(a * 18.0 + TIME * 1.2));
	float pulse = 0.85 + 0.15 * sin(TIME * 3.0);
	ALBEDO = color * 1.4;
	ALPHA = clamp((ring * mix(0.6, 1.0, dash) + inner) * strength * pulse, 0.0, 1.0);
}
