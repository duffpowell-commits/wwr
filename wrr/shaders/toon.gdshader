// Cel shading for Wash, Rinse, Regret: three flat light bands and a thin rim, comic-book style.
// Works in the Compatibility renderer (phone + web). Ink outlines are a separate pass.
shader_type spatial;
render_mode cull_back;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float use_tex = 0.0;
uniform float sharp = 0.0;     // mip levels sharper than usual: people's skins pack scraps of every colour edge to edge, and blur mixes them
uniform float rim = 0.22;
uniform vec4 back_light : source_color = vec4(0.0);  // a coloured light from behind: lifts dark figures off a dark floor
uniform float lit = 1.0;    // 0 = flat colour (signs, screens)
uniform float use_vcol = 0.0;  // 1 = per-vertex colour (pack models merged to one mesh, Look.model)
uniform float wash = 0.0;      // 0..1 fades a texture toward white before the tint (raw fries, Look.model "~")

uniform sampler2D over : source_color, filter_linear_mipmap, hint_default_transparent;  // laid over the skin, same layout: Duff's smile
uniform float over_in = 0.0;   // 0..1: how much of it
uniform float vcol_gain = 1.0;  // SetKit stores half-strength colours so a tint can go past 1
uniform float soft = 0.0;      // 1 = places (SetKit): the same three tones with a softer step, so a lamp doesn't draw a hard ring on a wall

void fragment() {
	vec3 c = albedo.rgb;
	if (use_tex > 0.5) {
		vec3 skin = texture(tex, UV, -sharp).rgb;
		if (over_in > 0.0) {
			vec4 o = texture(over, UV, -sharp);
			skin = mix(skin, o.rgb, o.a * over_in);
		}
		c *= mix(skin, vec3(1.0), wash);
	}
	if (use_vcol > 0.5) {
		c *= COLOR.rgb * vcol_gain;
	}
	ALBEDO = c;
	float r = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	EMISSION = c * (smoothstep(0.62, 0.68, r) * rim + (1.0 - lit) * 0.9) + back_light.rgb * smoothstep(0.42, 0.72, r);
}

void light() {
	float l = dot(NORMAL, LIGHT) * ATTENUATION;
	float band = l > 0.32 ? 1.0 : (l > 0.03 ? 0.62 : 0.34);
	if (soft > 0.5) {
		band = 0.34 + 0.28 * smoothstep(0.0, 0.16, l) + 0.38 * smoothstep(0.20, 0.62, l);
	}
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * band * lit;
}
