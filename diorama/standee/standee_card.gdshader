// Printed card face. Satin print sheen, hit flash, selection rim glow.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec3 flash_color : source_color = vec3(0.85, 0.12, 0.08);
uniform float highlight : hint_range(0.0, 1.0) = 0.0;
uniform float fill_light : hint_range(0.0, 1.0) = 0.06;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.62;
uniform float specular_val : hint_range(0.0, 1.0) = 0.38;

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	ALBEDO = mix(c, flash_color, flash * 0.55);
	ROUGHNESS = roughness_val;
	SPECULAR = specular_val;
	// a little bounce/fill keeps the painted figures readable in the dark,
	// like a game master's lamp off-camera
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	// selection lifts the print's own colours (never a white veil) plus a faint warm rim
	EMISSION = c * (fill_light + highlight * 0.1) + flash_color * flash * 0.5 + vec3(1.0, 0.85, 0.6) * highlight * rim * 0.12;
}
