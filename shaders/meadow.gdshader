shader_type canvas_item;
uniform sampler2D clouds : repeat_enable, filter_linear;
uniform float drift;
void fragment() {
	vec2 p = floor(UV / TEXTURE_PIXEL_SIZE * 0.25) * 0.012;
	float shade = smoothstep(0.39, 0.74, texture(clouds, p + vec2(drift, drift*0.31)).r);
	COLOR.rgb *= mix(vec3(1.035,1.035,1.0), vec3(0.87,0.93,0.99), shade);
}
