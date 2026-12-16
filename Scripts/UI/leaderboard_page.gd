class_name LeaderboardPage
extends Control
## [0.9.7] หน้า "กระดานคะแนน" บนเมนูหลัก (ปุ่มดาวกลมมุมขวาบน) — Docs/LEADERBOARD_0_9_7.md
## อันดับจาก backend GET /leaderboard?limit=20&me=<player_id> · คะแนนของฉันคิดในเครื่องด้วย ScoreBook (สูตรเดียวกับเซิร์ฟเวอร์)
## ตั้ง/เปลี่ยนชื่อเล่นได้ในหน้านี้ (PlayerProfile.set_nickname) · ผู้เยี่ยมชม/ไม่ยินยอม/เครื่อง dev ไม่ขึ้นกระดาน
## apply(d) แยกจากการโหลด → เทสต์ใส่ข้อมูลเองได้ (Test/leaderboard_test)

signal closed

const LIMIT := 20
const C_BG := Color(0.99, 0.95, 0.86)
const C_BORDER := Color(0.42, 0.25, 0.09)
const C_HEAD := Color(0.5, 0.25, 0.05)
const C_TEXT := Color(0.17, 0.1, 0.05)
const C_MUTED := Color(0.3, 0.18, 0.08)
const C_ERR := Color(0.75, 0.15, 0.1)
const C_OK := Color(0.1, 0.42, 0.14)
const C_ME := Color(1, 0.88, 0.62)
const MEDAL := [Color(0.85, 0.62, 0.05), Color(0.55, 0.57, 0.6), Color(0.72, 0.42, 0.18)]
const RANKS := ["ช่างมือใหม่", "ช่างฝึกหัด", "ช่างประจำหมู่บ้าน", "ช่างเชี่ยวชาญ", "ช่างมือโปร"]
const REASONS := {
	"no_nickname": "ยังไม่ได้ตั้งชื่อเล่น · ตั้งชื่อแล้วจะขึ้นกระดาน",
	"no_save": "ยังไม่มีเซฟบนเซิร์ฟเวอร์ · เล่นสักวันแล้วกลับมาดู",
	"pending": "เพิ่งอัปเดต · กระดานจะคิดอันดับใหม่ในไม่กี่วินาที",
	"no_player": "เซิร์ฟเวอร์ยังไม่รู้จักผู้เล่นนี้ · ลองใหม่อีกครั้ง",
	"guest": "ผู้เยี่ยมชมไม่ขึ้นกระดานคะแนน",
	"dev": "เครื่องนักพัฒนาไม่ขึ้นกระดานคะแนน",
	"review": "คะแนนอยู่ระหว่างตรวจสอบ · ถ้าเล่นจริงแจ้งทีมงานได้เลย", # [0.9.7] เซิร์ฟเวอร์พบค่าที่เป็นไปไม่ได้ในเซฟ
	"hidden": "ทีมงานซ่อนคะแนนนี้จากกระดาน · สงสัยแจ้งทีมงานได้",
}

var local := { } ## ScoreBook.compute(เซฟในเครื่อง)
var data := { } ## คำตอบล่าสุดจาก /leaderboard
var rows_box: VBoxContainer
var status_l: Label
var my_score: Label
var my_rank: Label
var nick_l: Label
var nick_btn: Button
var nick_row: HBoxContainer
var nick_edit: LineEdit
var nick_save: Button
var nick_hint: Label
var _http: HTTPRequest


func _init() -> void:
	name = "LeaderboardPage"


func _ready() -> void:
	local = ScoreBook.compute(ProgressPage.read_save())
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
	sb.set_content_margin_all(20)
	sb.shadow_color = Color(0.15, 0.08, 0.02, 0.45)
	sb.shadow_size = 8
	page.add_theme_stylebox_override(&"panel", sb)
	page.custom_minimum_size = Vector2(760, 0)
	center.add_child(page)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 8)
	page.add_child(box)
	box.add_child(_label("กระดานคะแนน", 28, C_HEAD, true))
	box.add_child(_label("คะแนนรวม = " + ScoreBook.rule_text(), 13, C_MUTED, true))
	box.add_child(_build_me())
	box.add_child(_header_row())
	var sc := ScrollContainer.new()
	sc.name = "Scroll"
	sc.custom_minimum_size = Vector2(0, 250)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(sc)
	rows_box = VBoxContainer.new()
	rows_box.name = "Rows"
	rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows_box.add_theme_constant_override(&"separation", 4)
	sc.add_child(rows_box)
	status_l = _label("", 15, C_MUTED, true)
	status_l.name = "Status"
	box.add_child(status_l)
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override(&"separation", 12)
	box.add_child(bottom)
	var reload := _button("โหลดใหม่", 150)
	reload.name = "Reload"
	reload.pressed.connect(fetch)
	bottom.add_child(reload)
	var close_btn := _button("กลับ", 180)
	close_btn.name = "Close"
	close_btn.pressed.connect(close)
	bottom.add_child(close_btn)
	PlayerProfile.nickname_done.connect(_on_nickname_done)
	_refresh_me()
	fetch()


func _exit_tree() -> void:
	if PlayerProfile.nickname_done.is_connected(_on_nickname_done):
		PlayerProfile.nickname_done.disconnect(_on_nickname_done)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		if nick_row.visible:
			nick_row.hide()
		else:
			close()


func close() -> void:
	closed.emit()
	queue_free()


# ---------------------------------------------------------------- โหลดจากเซิร์ฟเวอร์


func fetch() -> void:
	var url := PlayerProfile.server_url()
	if url == "":
		_show_status("ยังไม่ได้ต่อเซิร์ฟเวอร์ · โชว์คะแนนในเครื่องอย่างเดียว", C_MUTED)
		return
	if _http:
		return
	_show_status("กำลังโหลดอันดับ…", C_MUTED)
	_http = HTTPRequest.new()
	_http.timeout = 20.0
	add_child(_http)
	_http.request_completed.connect(_on_fetched)
	var me := ("&me=" + PlayerProfile.player_id) if PlayerProfile.has_profile() else ""
	if _http.request("%s/leaderboard?limit=%d%s" % [url, LIMIT, me]) != OK:
		_drop_http()
		_show_status("ต่อเซิร์ฟเวอร์ไม่ได้ · ลองกด \"โหลดใหม่\"", C_ERR)


func _on_fetched(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_drop_http()
	var d: Variant = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and code == 200 else null
	if not d is Dictionary:
		_show_status("ต่อเซิร์ฟเวอร์ไม่ได้ · ลองกด \"โหลดใหม่\"" if result != HTTPRequest.RESULT_SUCCESS else "เซิร์ฟเวอร์ตอบผิดพลาด (%d)" % code, C_ERR)
		return
	apply(d)


func _drop_http() -> void:
	if _http:
		_http.queue_free()
		_http = null


## ใส่ข้อมูลกระดาน (คำตอบของ /leaderboard) → วาดแถว + อันดับของฉัน
func apply(d: Dictionary) -> void:
	data = d
	for c in rows_box.get_children():
		c.queue_free()
	var top: Array = d.get("top", []) if d.get("top") is Array else []
	var me: Dictionary = d.get("me", { }) if d.get("me") is Dictionary else { }
	for r in top:
		if r is Dictionary:
			var mine := bool(me.get("eligible", false)) and int(r.get("rank", 0)) == int(me.get("rank", -1))
			rows_box.add_child(_row(r, mine))
	if top.is_empty():
		rows_box.add_child(_label("ยังไม่มีใครขึ้นกระดาน · เป็นคนแรกเลย!", 17, C_MUTED, true))
	var total := int(d.get("total", top.size()))
	_show_status("ทั้งหมด %d คน" % total if total > 0 else "", C_MUTED)
	_refresh_me()


# ---------------------------------------------------------------- ส่วนของฉัน


func _build_me() -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "Me"
	var cs := StyleBoxFlat.new()
	cs.bg_color = Color.WHITE
	cs.border_color = Color(0.7, 0.34, 0.06)
	cs.set_border_width_all(2)
	cs.set_corner_radius_all(10)
	cs.set_content_margin_all(12)
	p.add_theme_stylebox_override(&"panel", cs)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 4)
	p.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 16)
	v.add_child(top)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 170 # ป้ายในกล่องที่ไม่มีความกว้าง + autowrap = ตัดทีละตัวอักษร
	left.add_theme_constant_override(&"separation", 0)
	top.add_child(left)
	var my_head := _label("คะแนนของฉัน", 14, C_MUTED, false)
	my_head.autowrap_mode = TextServer.AUTOWRAP_OFF
	left.add_child(my_head)
	my_score = _label("0", 34, C_HEAD, false)
	my_score.name = "MyScore"
	my_score.autowrap_mode = TextServer.AUTOWRAP_OFF
	left.add_child(my_score)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override(&"separation", 2)
	top.add_child(right)
	my_rank = _label("", 18, C_TEXT, false)
	my_rank.name = "MyRank"
	right.add_child(my_rank)
	var nrow := HBoxContainer.new()
	nrow.add_theme_constant_override(&"separation", 10)
	right.add_child(nrow)
	nick_l = _label("", 15, C_MUTED, false)
	nick_l.name = "NickLabel"
	nick_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nrow.add_child(nick_l)
	nick_btn = _button("ตั้งชื่อเล่น", 140)
	nick_btn.name = "NickButton"
	nick_btn.custom_minimum_size.y = 34
	nick_btn.pressed.connect(_open_editor)
	nrow.add_child(nick_btn)
	# แถวแก้ชื่อ (ซ่อนไว้)
	nick_row = HBoxContainer.new()
	nick_row.name = "NickRow"
	nick_row.add_theme_constant_override(&"separation", 8)
	nick_row.hide()
	v.add_child(nick_row)
	nick_edit = LineEdit.new()
	nick_edit.name = "NickEdit"
	nick_edit.placeholder_text = "ชื่อเล่น %d–%d ตัว" % [PlayerProfile.NICK_MIN, PlayerProfile.NICK_MAX]
	nick_edit.max_length = PlayerProfile.NICK_MAX + 4
	nick_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nick_edit.add_theme_font_size_override(&"font_size", 18)
	for st in [&"normal", &"focus"]:
		var es := StyleBoxFlat.new()
		es.bg_color = Color.WHITE
		es.border_color = Color(0.7, 0.34, 0.06) if st == &"focus" else C_BORDER
		es.set_border_width_all(2)
		es.set_corner_radius_all(8)
		es.set_content_margin_all(6)
		nick_edit.add_theme_stylebox_override(st, es)
	nick_edit.add_theme_color_override(&"font_color", C_TEXT)
	nick_edit.add_theme_color_override(&"font_placeholder_color", Color(0.5, 0.42, 0.36))
	nick_edit.add_theme_color_override(&"caret_color", C_HEAD)
	nick_edit.text_changed.connect(func(_t: String) -> void: _check_edit())
	nick_edit.text_submitted.connect(func(_t: String) -> void: _save_nick())
	nick_row.add_child(nick_edit)
	nick_save = _button("บันทึก", 110)
	nick_save.name = "NickSave"
	nick_save.custom_minimum_size.y = 36
	nick_save.pressed.connect(_save_nick)
	nick_row.add_child(nick_save)
	var cancel := _button("ยกเลิก", 100)
	cancel.custom_minimum_size.y = 36
	cancel.pressed.connect(nick_row.hide)
	nick_row.add_child(cancel)
	nick_hint = _label("", 14, C_MUTED, false)
	nick_hint.name = "NickHint"
	v.add_child(nick_hint)
	return p


func _refresh_me() -> void:
	var me: Dictionary = data.get("me", { }) if data.get("me") is Dictionary else { }
	var score := int(me.score) if me.has("score") else int(local.score) # เซิร์ฟเวอร์ตอบแล้ว = คะแนนเดียวกับบนกระดาน · ยังไม่ตอบ/ออฟไลน์ = คิดจากเซฟในเครื่อง
	my_score.text = _comma(score)
	var block := PlayerProfile.leaderboard_block()
	if block != "":
		my_rank.text = block
		my_rank.add_theme_color_override(&"font_color", C_MUTED)
	elif bool(me.get("eligible", false)):
		my_rank.text = "อันดับที่ %d จาก %d คน" % [int(me.rank), int(data.get("total", 0))]
		my_rank.add_theme_color_override(&"font_color", C_HEAD)
	elif me.has("reason"):
		my_rank.text = String(REASONS.get(String(me.reason), "ยังไม่ขึ้นกระดาน"))
		my_rank.add_theme_color_override(&"font_color", C_MUTED)
	else:
		my_rank.text = "ตั้งชื่อเล่นแล้วจะขึ้นกระดาน" if PlayerProfile.nickname == "" else "กำลังโหลดอันดับ…"
		my_rank.add_theme_color_override(&"font_color", C_MUTED)
	var can_name := block == "" or (PlayerProfile.has_profile() and not PlayerProfile.guest)
	nick_btn.visible = can_name
	nick_l.text = ("ชื่อบนกระดาน: " + PlayerProfile.nickname) if PlayerProfile.nickname != "" else "ยังไม่ได้ตั้งชื่อเล่น"
	nick_btn.text = "เปลี่ยนชื่อ" if PlayerProfile.nickname != "" else "ตั้งชื่อเล่น"
	if not can_name:
		nick_l.text = ""


func _open_editor() -> void:
	nick_row.visible = not nick_row.visible
	if nick_row.visible:
		nick_edit.text = PlayerProfile.nickname
		_check_edit()
		nick_edit.grab_focus.call_deferred()
		nick_edit.caret_column = nick_edit.text.length()


func _check_edit() -> void:
	var raw := nick_edit.text
	var empty := PlayerProfile.clean_nickname(raw) == ""
	var msg := "" if empty else PlayerProfile.check_nickname(raw)
	nick_save.disabled = msg != "" or (empty and PlayerProfile.nickname == "")
	if empty:
		_hint("เว้นว่างแล้วกดบันทึก = เอาชื่อออกจากกระดาน" if PlayerProfile.nickname != "" else "ตัวอักษร ตัวเลข ช่องว่าง _ - . ยาว %d–%d ตัว · ห้ามซ้ำกับคนอื่น" % [PlayerProfile.NICK_MIN, PlayerProfile.NICK_MAX], C_MUTED)
	elif msg != "":
		_hint(msg, C_ERR)
	else:
		_hint("✓ ใช้ได้ (ไม่ใส่ชื่อจริง)", C_OK)


func _save_nick() -> void:
	if nick_save.disabled:
		return
	var err := PlayerProfile.set_nickname(nick_edit.text)
	if err != "":
		_hint(err, C_ERR)
		return
	nick_row.hide()
	_hint("กำลังบันทึกชื่อ…", C_MUTED)
	_refresh_me()


func _on_nickname_done(ok: bool, msg: String) -> void:
	_hint(msg, C_OK if ok else C_ERR)
	_refresh_me()
	if ok:
		fetch()


func _hint(t: String, col: Color) -> void:
	nick_hint.text = t
	nick_hint.add_theme_color_override(&"font_color", col)


func _show_status(t: String, col: Color) -> void:
	status_l.text = t
	status_l.add_theme_color_override(&"font_color", col)


# ---------------------------------------------------------------- แถว


func _header_row() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 8)
	for c in [["อันดับ", 70, false], ["ชื่อเล่น", 0, false], ["ยศ", 150, false], ["ความสำเร็จ", 100, true], ["คะแนน", 110, true]]:
		var l := _label(c[0], 14, C_MUTED, false)
		_size_cell(l, c[1], c[2])
		h.add_child(l)
	return h


func _row(r: Dictionary, mine: bool) -> PanelContainer:
	var p := PanelContainer.new()
	var cs := StyleBoxFlat.new()
	cs.bg_color = C_ME if mine else Color(1, 1, 1, 0.7)
	cs.border_color = Color(0.7, 0.34, 0.06) if mine else Color(0.85, 0.75, 0.6)
	cs.set_border_width_all(2 if mine else 1)
	cs.set_corner_radius_all(8)
	cs.content_margin_left = 10
	cs.content_margin_right = 10
	cs.content_margin_top = 4
	cs.content_margin_bottom = 4
	p.add_theme_stylebox_override(&"panel", cs)
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 8)
	p.add_child(h)
	var rank := int(r.get("rank", 0))
	var rl := _label("#%d" % rank, 20, MEDAL[rank - 1] if rank >= 1 and rank <= 3 else C_TEXT, false)
	_size_cell(rl, 60, false)
	h.add_child(rl)
	var name_l := _label(String(r.get("nickname", "?")) + ("  (ฉัน)" if mine else ""), 19, C_TEXT, false)
	name_l.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_size_cell(name_l, 0, false)
	h.add_child(name_l)
	var rk := _label(RANKS[clampi(int(r.get("rank_level", 0)), 0, RANKS.size() - 1)] + (" ✓" if String(r.get("ending", "")) != "" else ""), 15, C_MUTED, false)
	_size_cell(rk, 150, false)
	h.add_child(rk)
	var ach := _label("%d ใบ" % int(r.get("achievements", 0)), 16, C_TEXT, false)
	_size_cell(ach, 100, true)
	h.add_child(ach)
	var sc := _label(_comma(int(r.get("score", 0))), 20, C_HEAD, false)
	_size_cell(sc, 110, true)
	h.add_child(sc)
	return p


func _size_cell(l: Label, w: int, right: bool) -> void:
	if w > 0:
		l.custom_minimum_size.x = w
	else:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
	if right:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _label(t: String, sz: int, col: Color, center: bool) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _button(t: String, w: int) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(w, 40)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override(&"font_size", 17)
	return b


static func _comma(n: int) -> String:
	return ProgressPage._comma(n)
