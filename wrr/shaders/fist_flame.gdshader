shader_type spatial;
// The fire on Duff's right fist (scripts/red_right_hand.gd): flat bands of ink, crimson, red and red-orange on a card that
// faces the camera. Nothing past red-orange: no yellow, no glow.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque;

uniform float grow = 1.0;      // 0 not lit, 1 all of it
uniform float seed = 0.0;
uniform vec2 lean = vec2(0.0); // where the tips blow, on screen
uniform bool ring = false;     // the burst where it lands
uniform float age = 0.0;       // 0..1 through the burst
uniform vec3 ink : source_color = vec3(.13, .02, .05);
uniform vec3 crimson : source_color = vec3(.545, .039, .102);
uniform vec3 red : source_color = vec3(.80, .10, .10);
uniform vec3 core : source_color = vec3(1.0, .231, .122);

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, 1, 0), vec4(0, 0, 0, 1));
}

void fragment() {
	vec2 p = vec2(UV.x - .5, .5 - UV.y) * 2.0;
	float t = floor(TIME * 14.0) / 14.0 + seed;  // it jumps like drawn frames, it doesn't swim
	float f;
	if (ring) {
		float a = atan(p.y, p.x);
		float spike = pow(abs(sin(a * 5.0 + seed)), 6.0) * .22 + pow(abs(sin(a * 8.0 + seed * 2.0)), 10.0) * .10;
		float r = mix(.18, .72, 1.0 - pow(1.0 - age, 3.0)) + spike * (1.0 - age * .5);
		float wide = mix(.30, .03, age);
		f = (wide - abs(length(p) - r + wide)) / .30;
	} else {
		float up = clamp((p.y + .5) * .75, 0.0, 1.0);
		p -= lean * up * up;
		float n = noise(vec2(p.x * 3.4, p.y * 2.2 - t * 5.0)) * .65 + noise(vec2(p.x * 7.0, p.y * 4.5 - t * 8.0)) * .35;
		float body = length(vec2(p.x * (1.0 + max(p.y + .3, 0.0) * 1.1), (p.y + .42) * (p.y > -.42 ? .52 : 1.0)));
		f = .46 * grow - body + (n - .42) * .62 * up * grow;
	}
	if (f < 0.0) discard;
	ALBEDO = f < .05 ? ink : (f < .15 ? crimson : (f < .27 ? red : core));
}
