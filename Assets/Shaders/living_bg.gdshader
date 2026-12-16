shader_type canvas_item;
// [0.9.8] ฉากมีชีวิต — ใส่ที่ TextureRect ของภาพพื้นหลัง (LivingScene ตั้งค่าให้) · Docs/LIVING_SCENE_0_9_8.md
// ไหว (ใบไม้/ต้นไม้): ดึงพิกเซลข้างเคียงในกรอบที่กำหนด แรงขึ้นตามความสูงจากโคน (โคนนิ่ง ปลายไหว)
// พัดลม: หมุนพิกเซลในวงกลม + เบลอตามแนวหมุน (เหมือนใบพัดหมุนเร็ว) · ภาพเดิม ไม่ต้องวาดใหม่

uniform vec2 tex_size = vec2(1152.0, 648.0);
uniform int sway_n = 0;
uniform vec4 sway_rect[6];   // x0 y0 x1 y1 (พิกเซลของภาพ)
uniform vec4 sway_param[6];  // แรง (px) · ความเร็ว · เฟส · y ของโคน (px)
uniform vec3 fan = vec3(0.0); // cx cy รัศมี (px) · รัศมี 0 = ไม่มีพัดลม
uniform float fan_speed = 9.0;
uniform float motion = 1.0;   // 0 = หยุดทุกอย่าง (ตั้งค่าลดการเคลื่อนไหว)

float feather(vec2 p, vec4 r, float f) {
	vec2 a = smoothstep(r.xy, r.xy + f, p);
	vec2 b = 1.0 - smoothstep(r.zw - f, r.zw, p);
	return a.x * a.y * b.x * b.y;
}

void fragment() {
	vec2 px = UV * tex_size;
	vec2 off = vec2(0.0);
	for (int i = 0; i < 6; i++) {
		if (i >= sway_n) break;
		vec4 r = sway_rect[i];
		vec4 s = sway_param[i];
		float w = feather(px, r, 14.0);
		if (w <= 0.0) continue;
		float h = clamp((s.w - px.y) / max(s.w - r.y, 1.0), 0.0, 1.0); // 0 ที่โคน → 1 ที่ปลาย
		float t = TIME * s.y + s.z;
		// คลื่นช้าคลื่นเดียว + ลมพัดเบา ๆ ทั้งก้อน (ไม่มีคลื่นถี่ → ไม่ดูสั่น)
		float gust = 0.75 + 0.25 * sin(t * 0.31 + s.z);
		float wave = sin(t + px.y * 0.012) * gust;
		off.x += wave * s.x * w * h * h;
		off.y += sin(t * 0.5 + px.x * 0.01) * s.x * 0.15 * w * h * h;
	}
	vec2 uv = UV - off * motion / tex_size;
	vec4 col = texture(TEXTURE, uv);

	if (fan.z > 0.0) {
		vec2 d = px - fan.xy;
		float dist = length(d);
		if (dist < fan.z) {
			float edge = 1.0 - smoothstep(fan.z - 4.0, fan.z, dist); // ขอบวงนุ่ม
			float base = TIME * fan_speed * motion;
			vec4 acc = vec4(0.0);
			for (int k = 0; k < 7; k++) {
				float a = base + float(k) * 0.11; // เบลอตามแนวหมุน
				mat2 rot = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
				acc += texture(TEXTURE, (fan.xy + rot * d) / tex_size);
			}
			col = mix(col, acc / 7.0, edge * step(0.001, motion));
		}
	}
	COLOR = col * COLOR;
}
