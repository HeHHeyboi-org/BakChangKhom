shader_type canvas_item;
// [0.9.8] ลงเงาตัวละคร (cel shading) จากรูปเดิม ไม่ต้องวาดใหม่ — CharacterSprite
// เงา: ด้านที่หันออกจากแสง (ใกล้ขอบฝั่งตรงข้ามแสง) มืดลงเป็นแถบนุ่ม ๆ เหมือนลงเงาก้อนกลม
// แสงขอบ: ขอบด้านที่หันเข้าหาแสงสว่างอุ่นขึ้นนิด ๆ · เส้นหมึกดำไม่ถูกแตะ
// light_dir = ทิศที่แสงมา (หน้าจอ: x ขวา +, y ลง +) · flip = ตัวละครกลับด้าน (กลับทิศแสงในพิกัดภาพ)

uniform vec2 light_dir = vec2(1.0, -0.55);
uniform float flip = 0.0;
uniform float shade_px = 28.0;
uniform vec4 shade_color : source_color = vec4(0.72, 0.6, 0.68, 1.0); // คูณ (ม่วงน้ำตาล เงาอบอุ่นแบบภาพวาด)
uniform float shade_strength = 0.55;
uniform float rim_px = 7.0;
uniform vec4 rim_color : source_color = vec4(1.0, 0.86, 0.62, 1.0);
uniform float rim_strength = 0.28;
uniform float bottom_shade = 0.1; // ช่วงล่างของรูปมืดลงนิด (ใต้คาง/ลำตัว)

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec2 L = normalize(vec2(light_dir.x * (flip > 0.5 ? -1.0 : 1.0), light_dir.y));
	vec2 px = TEXTURE_PIXEL_SIZE;
	// เงา: เฉลี่ยความทึบตามทางที่ห่างจากแสง · ใกล้ขอบฝั่งมืด = ค่าน้อย = เงา
	float far = 0.0;
	for (int i = 1; i <= 8; i++) {
		far += texture(TEXTURE, UV - L * px * shade_px * float(i) / 8.0).a;
	}
	far /= 8.0;
	float shade = smoothstep(0.97, 0.55, far);
	// แสงขอบ: ฝั่งที่หันเข้าหาแสง
	float near = 0.0;
	for (int i = 1; i <= 4; i++) {
		near += texture(TEXTURE, UV + L * px * rim_px * float(i) / 4.0).a;
	}
	near /= 4.0;
	float luma = dot(base.rgb, vec3(0.3, 0.59, 0.11));
	float not_ink = smoothstep(0.12, 0.3, luma); // ไม่ลงสีบนเส้นหมึก
	float rim = smoothstep(0.9, 0.4, near) * not_ink;
	shade = max(shade, smoothstep(0.8, 1.0, UV.y) * bottom_shade / max(shade_strength, 0.01));
	vec3 c = base.rgb * mix(vec3(1.0), shade_color.rgb, clamp(shade * shade_strength, 0.0, 1.0) * not_ink);
	c += rim_color.rgb * rim * rim_strength * (1.0 - shade);
	COLOR = vec4(c, base.a) * COLOR;
}
