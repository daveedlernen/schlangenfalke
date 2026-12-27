shader_type canvas_item;
// Colors in the pictures of people and their things. In the pictures, white and grey are the
// bone and its shadow, and red and dark red are the two colors of a thing. Everything else
// already has its own color.

uniform vec4 bone = vec4(1.0);
uniform vec4 bone_shadow = vec4(1.0);
uniform vec4 thing = vec4(1.0);
uniform vec4 thing_shade = vec4(1.0);

const vec3 BONE = vec3(1.0);
const vec3 BONE_SHADOW = vec3(0.753);
const vec3 THING = vec3(1.0, 0.0, 0.0);
const vec3 THING_SHADE = vec3(0.502, 0.0, 0.0);
const float NEAR = 0.02;

void fragment() {
	vec3 drawn = COLOR.rgb;
	if (distance(drawn, BONE) < NEAR) {
		COLOR.rgb = bone.rgb;
	} else if (distance(drawn, BONE_SHADOW) < NEAR) {
		COLOR.rgb = bone_shadow.rgb;
	} else if (distance(drawn, THING) < NEAR) {
		COLOR.rgb = thing.rgb;
	} else if (distance(drawn, THING_SHADE) < NEAR) {
		COLOR.rgb = thing_shade.rgb;
	}
}
