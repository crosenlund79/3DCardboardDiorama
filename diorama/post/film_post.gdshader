// Analog photographic finish, applied after Godot's tonemapper:
// restrained desaturation, split-toned grade (cool shadows / warm lights),
// faint lens chromatic aberration, soft vignette and animated film grain.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;

uniform bool grade_on = true;
uniform float saturation = 0.8;
uniform float contrast = 1.05;
uniform float lift = 0.022;
uniform vec3 lift_color : source_color = vec3(0.12, 0.14, 0.2);
uniform vec3 shadow_tint : source_color = vec3(0.36, 0.44, 0.58);
uniform vec3 highlight_tint : source_color = vec3(1.0, 0.84, 0.64);
uniform float split = 0.32;

uniform bool vignette_on = true;
uniform float vignette = 0.42;
uniform float vignette_soft = 0.62;

uniform bool grain_on = true;
uniform float grain = 0.055;
uniform float grain_size = 1.4;

uniform bool aberration_on = true;
uniform float aberration = 0.9;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec3 soft_light(vec3 a, vec3 b) {
	return mix(2.0 * a * b + a * a * (1.0 - 2.0 * b), sqrt(a) * (2.0 * b - 1.0) + 2.0 * a * (1.0 - b), step(0.5, b));
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - 0.5;
	vec3 col;
	if (aberration_on) {
		vec2 off = d * dot(d, d) * aberration * 0.02;
		col.r = texture(screen_tex, uv + off).r;
		col.g = texture(screen_tex, uv).g;
		col.b = texture(screen_tex, uv - off).b;
	} else {
		col = texture(screen_tex, uv).rgb;
	}
	float l = dot(col, vec3(0.2126, 0.7152, 0.0722));
	if (grade_on) {
		col = mix(vec3(l), col, saturation);
		col = max((col - 0.5) * contrast + 0.5, 0.0);
		vec3 tone = mix(shadow_tint, highlight_tint, smoothstep(0.05, 0.6, l));
		col = mix(col, soft_light(clamp(col, 0.0, 1.0), tone), split);
		col = col * (1.0 - lift) + lift_color * lift * 4.0;
	}
	if (vignette_on) {
		float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
		vec2 vd = d * vec2(aspect, 1.0) * 1.25;
		float v = smoothstep(1.05, 1.05 - vignette_soft * 1.4, length(vd));
		col *= mix(1.0 - vignette, 1.0, v);
	}
	if (grain_on) {
		vec2 px = floor(FRAGCOORD.xy / grain_size);
		float t = floor(TIME * 24.0);
		float n = hash(px + vec2(t * 13.1, t * 7.7)) + hash(px * 1.7 + vec2(t * 3.3, -t * 5.1)) - 1.0;
		float lw = 1.0 - smoothstep(0.0, 0.9, l) * 0.65;
		col += n * grain * lw;
	}
	COLOR = vec4(col, 1.0);
}
