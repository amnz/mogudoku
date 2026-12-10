shader_type canvas_item;

uniform bool earned = true;

void fragment() {
	vec4 badge = COLOR;
	if (!earned) {
		float shade = dot(badge.rgb, vec3(0.2126, 0.7152, 0.0722));
		badge.rgb = mix(vec3(0.59, 0.62, 0.55), vec3(0.93, 0.94, 0.87), shade);
	}
	badge.a = smoothstep(0.14, 0.78, badge.a);
	COLOR = badge;
}
