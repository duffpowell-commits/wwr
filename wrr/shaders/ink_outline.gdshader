// Thin ink outline (inverted hull), same width on screen at any distance and on any screen size; next_pass on the fighters.
// depth_draw_never keeps it out of the shadow pass, where every outline used to be drawn a second time.
// From the Devil You Owe (hunter) shaders. Works on skinned meshes.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(0.04, 0.03, 0.05, 1.0);
uniform float width_px = 3.0;   // outline width in pixels of a 1080-high screen (Duff's phone)
uniform float behind = 0.0;     // metres the ink sits behind the skin: keeps it out of small creases (a far-off face)

void vertex() {
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	view.xyz += normalize(view.xyz) * behind;
	vec4 clip = PROJECTION_MATRIX * view;
	vec3 n_view = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec2 n_clip = (PROJECTION_MATRIX * vec4(n_view, 0.0)).xy;
	if (length(n_clip) > 0.0001) {
		// The same share of every screen. In plain pixels a small screen got ink three times as heavy, and faces filled in.
		float px = width_px * clamp(VIEWPORT_SIZE.y / 1080.0, 0.4, 2.0);
		clip.xy += normalize(n_clip) * px * 2.0 / VIEWPORT_SIZE * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	ALBEDO = color.rgb;
}
