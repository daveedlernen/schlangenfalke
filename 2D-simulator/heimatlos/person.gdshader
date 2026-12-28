shader_type canvas_item;
// Colors in the pictures of people and their things. In the pictures, white and grey are the
// bone and its shadow, red and dark red are the two colors of a thing, and a dark gray is the
// shadow on the floor. Everything else already has its own color.

uniform vec4 bone = vec4(1.0);
uniform vec4 bone_shadow = vec4(1.0);
uniform vec4 floor_shadow = vec4(1.0);
uniform vec4 thing = vec4(1.0);
uniform vec4 thing_shade = vec4(1.0);
// Something with more than one gender can have two other colors to the right of its middle.
uniform vec4 other_half = vec4(1.0);
uniform vec4 other_half_shade = vec4(1.0);
uniform float middle = 1000000.0;

const vec3 BONE = vec3(1.0);
const vec3 BONE_SHADOW = vec3(0.753);
const vec3 FLOOR_SHADOW = vec3(0.188);   // the darkest one of the grays in palette.gd
const vec3 THING = vec3(1.0, 0.0, 0.0);
const vec3 THING_SHADE = vec3(0.502, 0.0, 0.0);
const float NEAR = 0.02;

void fragment() {
	vec3 drawn = COLOR.rgb;
	bool is_other_half = UV.x / TEXTURE_PIXEL_SIZE.x > middle;
	if (distance(drawn, BONE) < NEAR) {
		COLOR.rgb = bone.rgb;
	} else if (distance(drawn, BONE_SHADOW) < NEAR) {
		COLOR.rgb = bone_shadow.rgb;
	} else if (distance(drawn, FLOOR_SHADOW) < NEAR) {
		COLOR.rgb = floor_shadow.rgb;
	} else if (distance(drawn, THING) < NEAR) {
		COLOR.rgb = is_other_half ? other_half.rgb : thing.rgb;
	} else if (distance(drawn, THING_SHADE) < NEAR) {
		COLOR.rgb = is_other_half ? other_half_shade.rgb : thing_shade.rgb;
	}
}
