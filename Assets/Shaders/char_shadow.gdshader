shader_type canvas_item;
// [0.9.8] เงาตัวละครในกล่องบทพูด (CharacterSprite) — รูปเดียวกับตัวละคร ทาสีน้ำตาลเข้ม + เบลอนิด ๆ (ขอบนุ่ม)
uniform vec4 shadow_color : source_color = vec4(0.12, 0.06, 0.02, 0.42);
uniform float blur_px = 4.0;

void fragment() {
	vec2 ps = TEXTURE_PIXEL_SIZE * blur_px;
	float a = 0.0;
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			a += texture(TEXTURE, UV + vec2(float(x), float(y)) * ps * 0.5).a;
		}
	}
	a /= 25.0;
	COLOR = vec4(shadow_color.rgb, shadow_color.a * a);
}
