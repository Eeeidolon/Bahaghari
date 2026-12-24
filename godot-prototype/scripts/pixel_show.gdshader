shader_type canvas_item;
// Shows the small pixel picture large: square pixels with even edges at any zoom.
uniform sampler2D picture : filter_linear, repeat_disable;

void fragment() {
	vec2 size = vec2(textureSize(picture, 0));
	vec2 p = UV * size;
	vec2 width = max(fwidth(p), vec2(0.0001));
	vec2 middle = floor(p + 0.5);
	p = middle + clamp((p - middle) / width, -0.5, 0.5);
	COLOR = texture(picture, p / size);
	if (COLOR.a > 0.001) {
		COLOR.rgb /= COLOR.a;
	}
}
