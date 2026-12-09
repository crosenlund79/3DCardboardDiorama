// Painted-miniature terrain material.
//
//  * world-space triplanar texture (no UVs needed, scales with the piece)
//  * per-instance tint variation (MultiMesh colour) so every stone differs
//  * dry-brush edge highlight driven by vertex colour alpha (set by MeshKit)
//  * a darker "wash" that collects toward the bottom of each piece
//  * optional dynamic cutaway: wall pieces between the camera and the focus
//    point collapse below a ruined height, like lifting the front off a set
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(0.55, 0.53, 0.5);
uniform float tex_scale = 1.6;
uniform float tex_contrast = 1.0;
uniform float edge_highlight = 0.45;
uniform vec3 edge_color : source_color = vec3(0.86, 0.8, 0.7);
uniform float wash = 0.35;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.86;
uniform float specular_val : hint_range(0.0, 1.0) = 0.3;
uniform float normal_strength = 0.7;
uniform float grain_axis_y = 0.0;   // 1.0 = wood: stretch texture along local Y
uniform float emission_mul = 0.0;

uniform bool use_cutaway = false;
uniform bool core_mode = false;      // wall cores squash instead of collapsing

global uniform vec3 cut_camera_pos;
global uniform vec3 cut_focus;
global uniform float cut_enabled;
global uniform float cut_height;

varying vec3 wpos;
varying vec3 wnrm;
varying float edge;
varying vec3 itint;
varying float hgt;

float plane_cut(vec2 n, vec2 c) {
	float s_cam = dot(cut_camera_pos.xz - c, n);
	float s_foc = dot(cut_focus.xz - c, n);
	float a = smoothstep(0.1, 0.6, s_cam) * smoothstep(-0.2, 0.5, -s_foc);
	float b = smoothstep(0.1, 0.6, -s_cam) * smoothstep(-0.2, 0.5, s_foc);
	return max(a, b);
}

float cut_amount(vec4 custom) {
	if (!use_cutaway || cut_enabled < 0.5 || custom.x < -50.0) {
		return 0.0;
	}
	if (custom.x < -5.0) {
		// corner pillar: bitmask of the wall orientations meeting here
		int mask = int(round(-custom.x - 10.0));
		float k = 0.0;
		if ((mask & 1) != 0) { k = max(k, plane_cut(vec2(0.0, 1.0), custom.yz)); }
		if ((mask & 2) != 0) { k = max(k, plane_cut(vec2(1.0, 0.0), custom.yz)); }
		return k * cut_enabled;
	}
	vec2 n = vec2(cos(custom.x), sin(custom.x));
	vec2 c = custom.yz;
	float s_cam = dot(cut_camera_pos.xz - c, n);
	float s_foc = dot(cut_focus.xz - c, n);
	float a = smoothstep(0.1, 0.6, s_cam) * smoothstep(-0.2, 0.5, -s_foc);
	float b = smoothstep(0.1, 0.6, -s_cam) * smoothstep(-0.2, 0.5, s_foc);
	return clamp(max(a, b), 0.0, 1.0) * cut_enabled;
}

void vertex() {
	edge = COLOR.a;
	itint = COLOR.rgb;
	vec4 custom = INSTANCE_CUSTOM;
	float cut = cut_amount(custom);
	if (cut > 0.001) {
		vec3 origin = MODEL_MATRIX[3].xyz;
		if (core_mode) {
			vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
			float limit = cut_height - 0.04;
			if (wp.y > limit) {
				wp.y = mix(wp.y, limit, cut);
				VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
			}
		} else {
			float jag = cut_height + custom.w * 0.32;
			if (origin.y > jag) {
				float k = clamp(cut * 1.15, 0.0, 1.0);
				VERTEX *= 1.0 - k;
			}
		}
	}
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	hgt = VERTEX.y;
}

vec3 tri_sample(sampler2D t, vec3 p, vec3 w) {
	vec3 x = texture(t, p.zy * tex_scale * vec2(1.0, mix(1.0, 0.18, grain_axis_y))).rgb;
	vec3 y = texture(t, p.xz * tex_scale).rgb;
	vec3 z = texture(t, p.xy * tex_scale * vec2(1.0, mix(1.0, 0.18, grain_axis_y))).rgb;
	return x * w.x + y * w.y + z * w.z;
}

void fragment() {
	vec3 w = pow(abs(wnrm), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec3 tex = tri_sample(albedo_tex, wpos, w);
	tex = (tex - 0.5) * tex_contrast + 0.5;
	vec3 base = tint * itint * tex * 2.0;
	// dry-brushed edges catch the light, recesses hold a darker wash
	base = mix(base, base * 0.55 + edge_color * 0.55, edge * edge_highlight);
	float low = clamp(1.0 - (hgt + 0.5) * 1.2, 0.0, 1.0);
	base *= 1.0 - wash * low * 0.5;
	ALBEDO = base;
	ROUGHNESS = roughness_val - edge * 0.08;
	SPECULAR = specular_val;
	// triplanar normal map (whiteout blend), converted to view space
	vec3 nx = texture(normal_tex, wpos.zy * tex_scale).rgb * 2.0 - 1.0;
	vec3 ny = texture(normal_tex, wpos.xz * tex_scale).rgb * 2.0 - 1.0;
	vec3 nz = texture(normal_tex, wpos.xy * tex_scale).rgb * 2.0 - 1.0;
	nx = vec3(nx.xy * normal_strength + wnrm.zy, abs(nx.z) * wnrm.x);
	ny = vec3(ny.xy * normal_strength + wnrm.xz, abs(ny.z) * wnrm.y);
	nz = vec3(nz.xy * normal_strength + wnrm.xy, abs(nz.z) * wnrm.z);
	vec3 nw = normalize(nx.zyx * w.x + ny.xzy * w.y + nz.xyz * w.z);
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	EMISSION = base * emission_mul;
}
