shader_type canvas_item;
// Every color in "drawn" gets the color with the same number in "shown". See palette.gd.

uniform vec4 drawn[12];
uniform vec4 shown[12];

const float SAME = 0.004;

void fragment() {
	vec3 color = COLOR.rgb;
	for (int i = 0; i < 12; i++) {
		if (distance(color, drawn[i].rgb) < SAME) {
			COLOR.rgb = shown[i].rgb;
		}
	}
}
