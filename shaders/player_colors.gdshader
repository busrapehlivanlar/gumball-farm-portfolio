shader_type canvas_item;

// Karakterin saç, göz ve gömlek renklerini değiştirir.
// Sprite'taki orijinal renkleri bulur, yerine seçilen rengi koyar.
// Saç ve pantolon aynı sarı; göz ve gömlek aynı mavi. Ayırmak için
// pikselin kendi karesinde (48x48) ne kadar aşağıda olduğuna bakıyoruz.

uniform vec4 hair_color : source_color = vec4(1.0, 0.835, 0.255, 1.0);
uniform vec4 eye_color : source_color = vec4(0.157, 0.361, 0.769, 1.0);
uniform vec4 shirt_color : source_color = vec4(0.157, 0.361, 0.769, 1.0);

uniform vec4 pants_color : source_color = vec4(1.0, 0.835, 0.255, 1.0);
uniform int outfit = 0;

const float FRAME = 48.0;

bool same(vec3 a, vec3 b) {
	// HDR açıkken doku örnekleri doğrusaldır, kaynak paleti sRGB'dir.
	vec3 linear_b = pow((b + vec3(0.055)) / 1.055, vec3(2.4));
	return distance(a, linear_b) < 0.015;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float x = floor(mod(UV.x / TEXTURE_PIXEL_SIZE.x, FRAME));
	float y = mod(UV.y / TEXTURE_PIXEL_SIZE.y, FRAME);
	if (y >= 24.0 && same(c.rgb, vec3(1.0, 0.835, 0.255))) {
		c.rgb = pants_color.rgb;
	} else if (y < 24.0) {
		if (same(c.rgb, vec3(1.0, 0.835, 0.255))) c.rgb = hair_color.rgb;
		else if (same(c.rgb, vec3(0.976, 0.639, 0.106))) c.rgb = hair_color.rgb * 0.72;
		else if (same(c.rgb, vec3(0.996, 0.953, 0.753))) c.rgb = mix(hair_color.rgb, vec3(1.0), 0.65);
	}
	bool blue = same(c.rgb, vec3(0.157, 0.361, 0.769));
	bool dark_blue = same(c.rgb, vec3(0.078, 0.204, 0.392));
	if (blue || dark_blue) {
		vec3 chosen = y < 21.0 ? eye_color.rgb : shirt_color.rgb;
		if (y >= 21.0 && outfit == 1 && mod(floor(y), 3.0) == 0.0) {
			chosen = vec3(1.0, 0.869, 0.554);
		}
		if (y >= 21.0 && outfit == 2 && x >= 20.0 && x <= 28.0) {
			if (y >= 24.0 || x == 21.0 || x == 27.0) chosen = pants_color.rgb;
			if (floor(y) == 24.0 && (x == 21.0 || x == 27.0)) chosen = vec3(1.0, 0.638, 0.073);
		}
		c.rgb = blue ? chosen : chosen * 0.5;
	}
	COLOR = c;
}
