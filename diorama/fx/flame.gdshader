// Procedural candle / torch flame on a Y-axis billboard. Additive & HDR so
// the glow pass blooms it.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec3 core_color : source_color = vec3(1.0, 0.86, 0.55);
uniform vec3 edge_color : source_color = vec3(1.0, 0.36, 0.07);
uniform float intensity = 3.0;
uniform float speed = 1.0;
uniform float seed = 0.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0),
		vec4(0.0, 1.0, 0.0, 0.0),
		vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0),
		MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 uv = UV;
	float y = 1.0 - uv.y;               // 0 at base, 1 at tip
	float t = TIME * speed + seed * 17.0;
	float n1 = texture(noise_tex, vec2(uv.x * 0.8 + seed, y * 0.7 - t * 0.9)).r;
	float n2 = texture(noise_tex, vec2(uv.x * 1.7 - seed, y * 1.4 - t * 1.6)).r;
	float sway = (n1 - 0.5) * 0.5 * y + sin(t * 2.3) * 0.03 * y;
	float width = 0.36 * pow(1.0 - y, 0.75) * smoothstep(0.0, 0.22, y + 0.06);
	float d = abs(uv.x - 0.5 - sway) / max(width, 0.001);
	float body = smoothstep(1.0, 0.25, d + (n2 - 0.5) * 0.6 * y);
	body *= smoothstep(1.0, 0.7, y + (n1 - 0.5) * 0.35);
	float core = smoothstep(0.75, 0.0, d) * smoothstep(0.75, 0.15, y);
	vec3 col = mix(edge_color, core_color, core);
	ALBEDO = col * body * intensity;
	ALPHA = clamp(body, 0.0, 1.0);
}
