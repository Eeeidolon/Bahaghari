shader_type canvas_item;
// Rotates pixel art without blur: of nine samples inside a pixel, show the one
// closest to their average, so every colour on screen comes from the artwork.
varying vec4 v_tint;

void vertex() {
	v_tint = COLOR;
}

void fragment() {
	vec2 dx = dFdx(UV) / 3.0;
	vec2 dy = dFdy(UV) / 3.0;
	vec4 taken[9];
	vec4 sum = vec4(0.0);
	for (int i = 0; i < 9; i++) {
		vec4 s = textureLod(TEXTURE, UV + dx * float(i % 3 - 1) + dy * float(i / 3 - 1), 0.0);
		s.a = step(0.5, s.a);
		taken[i] = s;
		sum += vec4(s.rgb * s.a, s.a);
	}
	if (sum.a < 4.5) {
		discard;
	}
	vec3 middle = sum.rgb / sum.a;
	vec3 best = middle;
	float nearest = 1000.0;
	for (int i = 0; i < 9; i++) {
		vec3 d = taken[i].rgb - middle;
		float e = dot(d, d) + (1.0 - taken[i].a) * 100.0;
		if (e < nearest) {
			nearest = e;
			best = taken[i].rgb;
		}
	}
	COLOR = vec4(best * v_tint.rgb, 1.0);
}
