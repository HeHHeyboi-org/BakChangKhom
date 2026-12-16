shader_type canvas_item;
// [0.9.8 f] ขอบเรืองรอบตัวละครที่กดคุยได้ (ชี้เมาส์ = on) · PlaceScene.make_talkable
uniform vec4 glow_color : source_color = vec4(1.0, 0.86, 0.35, 1.0);
uniform float width = 4.0;
uniform float on = 0.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (on > 0.5 && c.a < 0.5) {
		float a = 0.0;
		vec2 px = TEXTURE_PIXEL_SIZE * width;
		for (int i = 0; i < 12; i++) {
			float t = float(i) * 6.2831853 / 12.0;
			a = max(a, texture(TEXTURE, UV + vec2(cos(t), sin(t)) * px).a);
		}
		c = mix(c, glow_color, a * glow_color.a);
	}
	COLOR = c;
}
