// Cel shading for Wash, Rinse, Regret: three flat light bands and a thin rim, comic-book style.
// Works in the Compatibility renderer (phone + web). Ink outlines are a separate pass.
shader_type spatial;
render_mode cull_back;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float use_tex = 0.0;
uniform float rim = 0.22;
uniform float lit = 1.0;    // 0 = flat colour (signs, screens)
uniform float use_vcol = 0.0;  // 1 = per-vertex colour (pack models merged to one mesh, Look.model)
uniform float wash = 0.0;      // 0..1 fades a texture toward white before the tint (raw fries, Look.model "~")

void fragment() {
	vec3 c = albedo.rgb;
	if (use_tex > 0.5) {
		c *= mix(texture(tex, UV).rgb, vec3(1.0), wash);
	}
	if (use_vcol > 0.5) {
		c *= COLOR.rgb;
	}
	ALBEDO = c;
	float r = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	EMISSION = c * (smoothstep(0.62, 0.68, r) * rim + (1.0 - lit) * 0.9);
}

void light() {
	float l = dot(NORMAL, LIGHT) * ATTENUATION;
	float band = l > 0.32 ? 1.0 : (l > 0.03 ? 0.62 : 0.34);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * band * lit;
}
