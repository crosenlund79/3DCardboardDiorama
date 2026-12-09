// Hanging cloth banner: gentle sway that grows toward the free bottom edge.
shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform float phase = 0.0;
uniform float sway = 0.018;

void vertex() {
	float free = clamp(0.5 - VERTEX.y, 0.0, 1.0);   // 0 at the rod, 1 at the hem
	float t = TIME * 0.9 + phase;
	VERTEX.z += sin(t + VERTEX.y * 3.0) * sway * free * free * 1.6 + sin(VERTEX.x * 9.0) * 0.006 * free;
	VERTEX.x += sin(t * 0.7) * sway * 0.4 * free;
}

void fragment() {
	vec4 c = texture(tex, UV);
	if (c.a < 0.5) {
		discard;
	}
	ALBEDO = c.rgb;
	ROUGHNESS = 0.95;
	// faint cloth translucency so torchlight glows through
	BACKLIGHT = c.rgb * 0.25;
}
