class_name FaceChip
extends RefCounted
## [0.9.8 f] รูปหน้าลูกค้าเล็ก ๆ สำหรับหน้าสรุป (ปิดร้าน · สิ้นเดือน) — ผู้ใช้ 16 ธ.ค. "มีรูป NPC แบบยิ้มแทนตัวหนังสือ"
## รูปครึ่งบนของตัวละคร (Global._CharacterMap · มีรูป "ชื่อ:happy" ใช้ตอนพอใจ) + ป้ายหน้า (icon_face_*) ที่มุม
## + ชื่อ + บรรทัดสั้น (ดาว/เงิน หรือ ♥) · ไม่มีรูป = วงกลมตัวอักษรแรกของชื่อ

const MOOD_COL := { &"happy": Color(0.36, 0.62, 0.25), &"ok": Color(0.82, 0.62, 0.2), &"sad": Color(0.5, 0.52, 0.56), &"": Color(0.55, 0.38, 0.2) }
const TEXT := Color(0.2, 0.12, 0.06)
const SUB := Color(0.42, 0.3, 0.18)


## mood: &"happy" · &"ok" · &"sad" · &"" (ไม่ติดป้าย) · faded = คนที่เดินกลับ (จางลง)
static func make(char_key: String, display: String, mood: StringName, line: String, px := 64, faded := false, line_icon: StringName = &"") -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 1)
	col.custom_minimum_size = Vector2(px + 18, 0)
	var frame := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.99, 0.94, 0.82)
	sb.border_color = MOOD_COL.get(mood, MOOD_COL[&""])
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(2)
	frame.add_theme_stylebox_override(&"panel", sb)
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.clip_contents = true
	col.add_child(frame)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(px, px)
	frame.add_child(holder)
	var tex := portrait(char_key, mood == &"happy")
	if tex:
		var pic := TextureRect.new()
		pic.texture = tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		holder.add_child(pic)
	else:
		var ini := Label.new()
		ini.text = display.left(1) if display != "" else "?"
		ini.add_theme_font_size_override(&"font_size", int(px * 0.5))
		ini.add_theme_color_override(&"font_color", SUB)
		ini.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ini.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ini.set_anchors_preset(Control.PRESET_FULL_RECT)
		holder.add_child(ini)
	if mood != &"":
		var badge := TextureRect.new()
		badge.texture = Icons.sized(StringName("face_" + String(mood)), 24)
		badge.position = Vector2(px - 24, px - 24)
		badge.size = Vector2(24, 24)
		holder.add_child(badge)
	var name_l := Label.new()
	name_l.text = display
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.add_theme_font_size_override(&"font_size", 13)
	name_l.add_theme_color_override(&"font_color", TEXT)
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_l.custom_minimum_size = Vector2(px + 18, 0)
	col.add_child(name_l)
	if line != "":
		var l := Label.new()
		l.text = line
		l.add_theme_font_size_override(&"font_size", 12)
		l.add_theme_color_override(&"font_color", SUB)
		if line_icon != &"":
			var h := Icons.row(line_icon, l, 13)
			h.alignment = BoxContainer.ALIGNMENT_CENTER
			col.add_child(h)
		else:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col.add_child(l)
	if faded:
		col.modulate = Color(1, 1, 1, 0.5)
	return col


## รูปครึ่งบน (หัว + ไหล่) ของตัวละคร · happy = ใช้ "ชื่อ:happy" ถ้ามี
static func portrait(char_key: String, happy := false) -> Texture2D:
	var ml := Engine.get_main_loop() as SceneTree
	var g: Node = ml.root.get_node_or_null(^"Global") if ml else null
	if g == null or char_key == "":
		return null
	var key := char_key
	if happy and g.hasCharacter(char_key + ":happy"):
		key = char_key + ":happy"
	if not g.hasCharacter(key):
		return null
	var t := g.get(&"_CharacterMap")[key] as Texture2D
	if t == null:
		return null
	var w := float(t.get_width())
	var a := AtlasTexture.new()
	a.atlas = t
	a.region = Rect2(w * 0.14, 0, w * 0.72, w * 0.72)
	return a


## อารมณ์จากความพอใจ 0–100
static func mood_of(sat: float) -> StringName:
	if sat >= 70.0:
		return &"happy"
	if sat >= 40.0:
		return &"ok"
	return &"sad"


## ชื่อที่โชว์ (ลูกค้าประจำ = ชื่อใน NpcBook · ขาจร = ชื่อในเคส)
static func display_name(char_key: String) -> String:
	var n := NpcBook.of_name(char_key)
	return n.display_name if n else char_key
