shader_type canvas_item;
// How dark the picture under it is, in steps. Every shade of the room becomes the one that's "step"
// shades darker, and everything else gets closer to the night. See darkness.gd.

const int SHADES = 5;

uniform sampler2D picture : hint_screen_texture, filter_nearest, repeat_disable;
// The shades of the room, from dark to light.
uniform vec4 shades[SHADES];
uniform vec4 night = vec4(0.0, 0.0, 0.0, 1.0);
uniform int step = 0;

const float SAME = 0.004;

void fragment() {
	vec3 color = textureLod(picture, SCREEN_UV, 0.0).rgb;
	vec3 darker = mix(color, night.rgb, float(step) / float(SHADES));
	for (int i = 0; i < SHADES; i++) {
		if (distance(color, shades[i].rgb) < SAME) {
			darker = i < step ? night.rgb : shades[i - step].rgb;
		}
	}
	COLOR = vec4(darker, 1.0);
}
