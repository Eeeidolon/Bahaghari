shader_type canvas_item;
// Turns the large part drawings into clean pixels: average the area one pixel
// covers, then snap to the fighter's own palette. No soft edges, no blur.
uniform vec3 palette[48];
uniform int palette_size = 0;

varying vec4 v_tint;
void vertex() {
	v_tint = COLOR;
}

void fragment() {
	vec2 dx = dFdx(UV) / 3.0;
	vec2 dy = dFdy(UV) / 3.0;
	vec4 sum = vec4(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec4 s = textureLod(TEXTURE, UV + dx * float(x) + dy * float(y), 0.0);
			sum += vec4(s.rgb * s.a, s.a);
		}
	}
	if (sum.a < 4.5) {
		discard;
	}
	vec3 c = sum.rgb / sum.a;
	vec3 best = c;
	float nearest = 1000.0;
	for (int i = 0; i < palette_size; i++) {
		vec3 d = c - palette[i];
		float e = dot(d * d, vec3(0.3, 0.55, 0.25));
		if (e < nearest) {
			nearest = e;
			best = palette[i];
		}
	}
	COLOR = vec4(best * v_tint.rgb, 1.0);
}
