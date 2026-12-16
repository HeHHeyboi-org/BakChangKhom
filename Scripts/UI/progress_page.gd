class_name ProgressPage
extends Control
## [0.9.6] หน้า "ความก้าวหน้าของฉัน" บนเมนูหลัก (ปุ่มปฏิทินกลมมุมขวาบน) — อ่านจากเซฟในเครื่อง (user://save.json) ไม่ต้องต่อเน็ต
## เล่นถึงไหนในปี · เวลาเล่น · งานซ่อม/ผ่าน/สามดาว · คำถามความรู้ · เป้าเดือน · ยศ · ซ่อมแต่ละส่วน · ความสำเร็จ (ทุกเซฟ)
## summarize(d) แยกจาก UI → เทสต์เรียกได้ · หน้าสรุปของทีม/อาจารย์อยู่บนเว็บ backend (/admin)

signal closed

const C_BG := Color(1, 0.97, 0.9)
const C_BORDER := Color(0.6, 0.42, 0.2)
const C_HEAD := Color(0.45, 0.22, 0.05)
const C_TEXT := Color(0.25, 0.16, 0.1)
const C_MUTED := Color(0.5, 0.4, 0.32)
const C_BAR := Color(0.85, 0.5, 0.15)
const PART_NAMES := {
	"part_ram": "แรม", "part_mainboard": "เมนบอร์ด", "part_gpu": "การ์ดจอ", "part_front_panel": "ปุ่มหน้าเครื่อง",
	"part_bios": "ไบออส", "part_desktop": "แก้ในเครื่อง", "part_bench": "หลังเครื่อง",
}
const ENDING_NAMES := { "stay": "อยู่ดูแลร้านที่บ้าน", "coworking": "ร้าน + งานออนไลน์", "city": "กลับไปทำงานในเมือง", "failure": "ร้านปิด" }

var data := { }


## สรุปตัวเลขจากเซฟ (Dictionary จาก save.json) · เซฟว่าง = { started = false }
static func summarize(d: Dictionary) -> Dictionary:
	if d.is_empty() or not d.has("game"):
		return { "started": false }
	var g: Dictionary = d.get("game", { })
	var shift := clampi(int(d.get("time", { }).get("shift", 1)), 1, TimeSystem.TOTAL_SHIFTS)
	var clears: Dictionary = g.get("part_clears", { })
	var passed := 0
	for k in clears:
		passed += int(clears[k])
	var stars3 := 0
	var ts: Dictionary = g.get("three_stars", { })
	for k in ts:
		stars3 += int(ts[k])
	var q_total := 0
	var q_right := 0
	for row in g.get("learn_log", []):
		if row is Dictionary:
			q_total += 1
			q_right += 1 if bool(row.get("correct", false)) else 0
	var months: Array = g.get("month_results", [])
	var reached := 0
	for m in months:
		if m is Dictionary and bool(m.get("reached", false)):
			reached += 1
	var parts: Array = []
	for k in PART_NAMES:
		parts.append({ "id": k, "name": PART_NAMES[k], "count": int(clears.get(k, 0)) })
	var ranks := PackedStringArray(["ช่างมือใหม่", "ช่างฝึกหัด", "ช่างประจำหมู่บ้าน", "ช่างเชี่ยวชาญ", "ช่างมือโปร"])
	var rl := int(g.get("rank_level", 0))
	return {
		"started": true,
		"shift": shift,
		"total_shifts": TimeSystem.TOTAL_SHIFTS,
		"where": TimeSystem.shift_label(shift),
		"chapter": floori((shift - 1) / float(TimeSystem.SHIFTS_PER_WEEK)) + 1,
		"playtime_sec": int(g.get("playtime_sec", 0)),
		"jobs": (g.get("satisfaction", []) as Array).size(),
		"passed": passed,
		"three_stars": stars3,
		"quiz_total": q_total,
		"quiz_right": q_right,
		"months_done": months.size(),
		"months_reached": reached,
		"money": int(g.get("money", 0)),
		"reputation": int(g.get("reputation", 0)),
		"rank": ranks[clampi(rl, 0, ranks.size() - 1)],
		"parts": parts,
		"ending": String(g.get("ending", "")),
		"city_visits": int(g.get("city", { }).get("visits", 0)) if g.get("city") is Dictionary else 0,
	}


static func read_save() -> Dictionary:
	return SaveGame.read_dict() # [0.9.7] เซฟเข้ารหัส


static func time_text(sec: int) -> String:
	var h := sec / 3600
	var m := (sec % 3600) / 60
	return ("%d ชม. %d นาที" % [h, m]) if h > 0 else ("%d นาที" % m)


func _init() -> void:
	name = "ProgressPage"


func _ready() -> void:
	data = summarize(read_save())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			close())
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var page := PanelContainer.new()
	page.name = "Page"
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_BG
	sb.border_color = C_BORDER
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(22)
	page.add_theme_stylebox_override(&"panel", sb)
	page.custom_minimum_size = Vector2(760, 0)
	center.add_child(page)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 12)
	page.add_child(box)
	var who := PlayerProfile.display_name() if PlayerProfile.has_profile() else "ผู้เล่น"
	box.add_child(_label("ความก้าวหน้าของ %s" % who, 26, C_HEAD, true))
	if not bool(data.started):
		box.add_child(_label("ยังไม่มีเซฟในเครื่องนี้ · กด \"เริ่มเกม\" แล้วกลับมาดูได้เลย", 18, C_TEXT, true))
	else:
		_build_stats(box)
	var close_btn := Button.new()
	close_btn.name = "Close"
	close_btn.text = "กลับ"
	close_btn.custom_minimum_size = Vector2(180, 40)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.add_theme_font_size_override(&"font_size", 18)
	close_btn.pressed.connect(close)
	box.add_child(close_btn)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()
	queue_free()


func _build_stats(box: VBoxContainer) -> void:
	# แถบปี
	var done_text := "จบเกมแล้ว · ฉากจบ: %s" % ENDING_NAMES.get(data.ending, data.ending) if data.ending != "" else "ตอนนี้อยู่ที่ %s" % data.where
	box.add_child(_label(done_text, 18, C_TEXT, true))
	var bar := ProgressBar.new()
	bar.name = "YearBar"
	bar.min_value = 0
	bar.max_value = int(data.total_shifts)
	bar.value = int(data.total_shifts) if data.ending != "" else int(data.shift) - 1
	bar.custom_minimum_size = Vector2(0, 22)
	bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.9, 0.85, 0.75)
	bg.set_corner_radius_all(11)
	var fg := StyleBoxFlat.new()
	fg.bg_color = C_BAR
	fg.set_corner_radius_all(11)
	bar.add_theme_stylebox_override(&"background", bg)
	bar.add_theme_stylebox_override(&"fill", fg)
	box.add_child(bar)
	box.add_child(_label("เปิดร้านไปแล้ว %d จาก %d วัน (12 เดือน)" % [bar.value, data.total_shifts], 14, C_MUTED, true))
	# การ์ดตัวเลข 3 × 2
	var grid := GridContainer.new()
	grid.name = "Stats"
	grid.columns = 3
	grid.add_theme_constant_override(&"h_separation", 10)
	grid.add_theme_constant_override(&"v_separation", 10)
	box.add_child(grid)
	var pass_rate := ("ผ่าน %d%%" % roundi(100.0 * data.passed / data.jobs)) if int(data.jobs) > 0 else "ยังไม่มีงาน"
	var quiz := ("%d/%d ข้อ" % [data.quiz_right, data.quiz_total]) if int(data.quiz_total) > 0 else "-"
	var quiz_sub := ("ถูก %d%%" % roundi(100.0 * data.quiz_right / data.quiz_total)) if int(data.quiz_total) > 0 else "ยังไม่ได้สอบช่าง"
	for c in [
		["เวลาเล่น", time_text(int(data.playtime_sec)), ""],
		["งานซ่อม", "%d งาน" % data.jobs, pass_rate],
		["ได้สามดาว", "%d งาน" % data.three_stars, "คะแนน 95 ขึ้นไป"],
		["คำถามความรู้", quiz, quiz_sub],
		["เป้าเดือน", "%d/%d เดือน" % [data.months_reached, data.months_done], "ถึงเป้า"],
		["ยศ", String(data.rank), "เงิน ฿%s · ชื่อเสียง %d" % [_comma(int(data.money)), data.reputation]],
	]:
		grid.add_child(_card(c[0], c[1], c[2]))
	# ซ่อมแต่ละส่วน
	box.add_child(_label("ซ่อมผ่านแต่ละส่วน", 17, C_HEAD, false))
	var row := HBoxContainer.new()
	row.name = "Parts"
	row.add_theme_constant_override(&"separation", 6)
	box.add_child(row)
	for p in data.parts:
		var chip := PanelContainer.new()
		var cs := StyleBoxFlat.new()
		cs.bg_color = Color(1, 0.9, 0.7) if int(p.count) > 0 else Color(0.93, 0.9, 0.85)
		cs.set_corner_radius_all(10)
		cs.set_content_margin_all(6)
		chip.add_theme_stylebox_override(&"panel", cs)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.add_child(_label("%s\n%d" % [p.name, p.count], 14, C_TEXT if int(p.count) > 0 else C_MUTED, true))
		row.add_child(chip)
	var ach := Achievements.view(true) if get_node_or_null(^"/root/Achievements") else { }
	if not ach.is_empty():
		box.add_child(_label("ความสำเร็จ (รวมทุกเซฟ) %d/%d · กดปุ่มถ้วยเพื่อดูรายการ" % [ach.got, ach.total], 15, C_MUTED, true))


func _card(head: String, value: String, sub: String) -> PanelContainer:
	var p := PanelContainer.new()
	var cs := StyleBoxFlat.new()
	cs.bg_color = Color.WHITE
	cs.border_color = Color(0.85, 0.72, 0.5)
	cs.set_border_width_all(2)
	cs.set_corner_radius_all(10)
	cs.set_content_margin_all(10)
	p.add_theme_stylebox_override(&"panel", cs)
	p.custom_minimum_size = Vector2(228, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 0)
	p.add_child(v)
	v.add_child(_label(head, 14, C_MUTED, false))
	var val := _label(value, 24, C_HEAD, false)
	val.name = "Value"
	v.add_child(val)
	if sub != "":
		v.add_child(_label(sub, 13, C_MUTED, false))
	return p


static func _comma(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


func _label(t: String, sz: int, col: Color, center: bool) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
