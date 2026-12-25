shader_type canvas_item;
// Tree crowns lean a little in the wind; `low` is where the crown meets the trunk.
uniform float low = 0.0;
uniform float tall = 100.0;
uniform float beat = 0.0;

void vertex() {
	float up = clamp((low - VERTEX.y) / tall, 0.0, 1.0);
	VERTEX.x += up * (sin(TIME * 1.1 + beat) * 1.8 + sin(TIME * 2.3 + beat * 1.7) * 0.7);
}
