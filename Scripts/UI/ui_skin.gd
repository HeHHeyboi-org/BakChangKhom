class_name UISkin
extends RefCounted
## [0.9.8] ผิว UI สไตล์ B (กรอบไม้ + กระดาษ · เส้นขอบหนาแบบเส้นตัวละคร · เงาแข็ง) สำหรับ UI ที่สร้างจากโค้ด — Docs/UI_SKIN_0_9_8.md
## ภาพ/ระยะ 9-slice อยู่ที่ Assets/UI/Skin/ (สร้างด้วย Assets/UI/Skin/src/gen_ui_skin.py) · ฉาก .tscn ใช้ผ่าน apply_skin.py
##   UISkin.card()   หน้าต่าง/แผง (กรอบไม้บาง + กระดาษ)      UISkin.frame()  กรอบไม้ใหญ่ (กล่องบทพูด)
##   UISkin.paper()  กระดาษขอบหมึก (กล่องคำพูด · แถวในรายการ)  UISkin.name_tag() ป้ายไม้เข้ม (ตัวอักษรขาว)
##   UISkin.button(b) ปุ่มไม้ (ปุ่มหลัก · ตัวอักษรเข้ม)       UISkin.tag_button(b) ปุ่มป้ายกระดาษ (ปุ่มรอง)
## ไม่ใช้กับ ขมOS/แอปในคอม และมินิเกมซ่อม (ตั้งใจให้หน้าตาเหมือนจอคอมจริง)

const DIR := "res://Assets/UI/Skin/"
const INK := Color(0.24, 0.13, 0.05) ## เส้นขอบ (โทนเดียวกับเส้นตัวละคร)
const TEXT := Color(0.17, 0.1, 0.05) ## ตัวอักษรบนกระดาษ/ปุ่มไม้


## StyleBox ชื่อ sb_<name>.tres (สำเนา แก้ระยะได้) · margin = ขอบเนื้อหา (x ซ้าย y บน z ขวา w ล่าง) ค่าติดลบ = ใช้ค่าในไฟล์
static func box(name: String, margin := Vector4(-1, -1, -1, -1)) -> StyleBox:
	var sb := (load(DIR + "sb_%s.tres" % name) as StyleBox).duplicate() as StyleBox
	if margin.x >= 0:
		sb.content_margin_left = margin.x
	if margin.y >= 0:
		sb.content_margin_top = margin.y
	if margin.z >= 0:
		sb.content_margin_right = margin.z
	if margin.w >= 0:
		sb.content_margin_bottom = margin.w
	return sb


static func card(margin := Vector4(-1, -1, -1, -1)) -> StyleBox:
	return box("card", margin)


static func frame(margin := Vector4(-1, -1, -1, -1)) -> StyleBox:
	return box("frame", margin)


static func paper(margin := Vector4(-1, -1, -1, -1)) -> StyleBox:
	return box("paper", margin)


static func name_tag() -> StyleBox:
	return box("name")


## ปุ่มไม้ทุกสถานะ + สีตัวอักษรเข้ม
static func button(b: Button) -> Button:
	_states(b, "btn", { &"normal": "", &"hover": "_hover", &"pressed": "_pressed", &"hover_pressed": "_pressed", &"disabled": "_disabled", &"focus": "" })
	return b


## ปุ่มป้ายกระดาษ (ปุ่มรอง/ตัวเลือก) · on = เลือกอยู่
static func tag_button(b: Button, on := false) -> Button:
	var n := "_on" if on else ""
	_states(b, "tag", { &"normal": n, &"hover": "_hover", &"pressed": "_pressed", &"hover_pressed": "_pressed", &"disabled": "_disabled", &"focus": n })
	return b


static func _states(b: Button, kind: String, map: Dictionary) -> void:
	for st in map:
		if st == &"focus":
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		else:
			b.add_theme_stylebox_override(st, box(kind + String(map[st])))
	for k in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_hover_pressed_color"]:
		b.add_theme_color_override(k, TEXT)
	b.add_theme_color_override(&"font_disabled_color", Color(0.45, 0.4, 0.35))
