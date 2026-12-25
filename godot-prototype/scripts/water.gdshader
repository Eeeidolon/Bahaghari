shader_type canvas_item;
// The village ground. Wherever the painting is river blue the water ripples and
// small glints drift by; everything else is left exactly as painted.
uniform vec2 flow = vec2(0.6, 0.5);

float river(vec3 c) {
	return smoothstep(0.02, 0.12, c.b - c.r) * step(0.2, c.b);
}

varying vec4 shade; // the darker sky of the rain, and fading

void vertex() {
	shade = COLOR;
}

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec4 here = texture(TEXTURE, UV);
	float wet = river(here.rgb);
	if (wet > 0.0) {
		vec2 p = floor(UV * size / 2.0) * 2.0; // move in the painting's own pixels
		vec2 push = vec2(sin(p.y * 0.21 + TIME * 1.7) + sin(p.x * 0.09 - TIME * 1.1), sin(p.x * 0.17 - TIME * 1.4) * 0.8) * 1.6;
		vec4 there = texture(TEXTURE, UV + push / size);
		here.rgb = mix(here.rgb, there.rgb, wet * river(there.rgb));
		vec2 q = p - flow * TIME * 16.0;
		float wave = sin(q.x * 0.13 + sin(q.y * 0.19) * 1.7) * sin(q.y * 0.23 - q.x * 0.05 + TIME * 0.6);
		here.rgb += vec3(0.16, 0.22, 0.2) * step(0.86, wave) * wet;
	}
	COLOR = here * shade;
}
