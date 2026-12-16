class_name LoginPanel
extends Control
## [0.9.6] หน้าเข้าเกม — บังคับขึ้นบนเมนูหลักเมื่อยังไม่มีผู้เล่น (ปิดไม่ได้จนกว่าจะเลือก) หรือเปิดจากปุ่ม "เปลี่ยน" ที่ป้ายผู้เล่น (ยกเลิกได้)
## หน้าเลือก: สมัครผู้เล่นใหม่ (เกมสร้างรหัส BCK-XXXXX → หน้าโชว์รหัส ให้จด/คัดลอก) · มีรหัสแล้ว (พิมพ์รหัส) · เล่นแบบผู้เยี่ยมชม
## ติ๊กยินยอมส่งข้อมูล (ค่าเริ่ม = ยินยอม) + ลิงก์นโยบาย (Assets/Text/privacy_th.txt)
## สร้างจากโค้ดทั้งหมด สีเดียวกับแผงอื่นในเมนูหลัก (ครีม + ขอบน้ำตาล)

signal done

const POLICY_FILE := "res://Assets/Text/privacy_th.txt"
const C_BG := Color(1, 0.97, 0.9)
const C_BORDER := Color(0.6, 0.42, 0.2)
const C_HEAD := Color(0.45, 0.22, 0.05)
const C_TEXT := Color(0.25, 0.16, 0.1)
const C_MUTED := Color(0.5, 0.4, 0.32)
const C_ERR := Color(0.75, 0.15, 0.1)
const C_OK := Color(0.2, 0.5, 0.2)

var views := { } ## &"choose" · &"have" · &"code" · &"policy" → VBoxContainer
var view := &"choose"
var _back_to := &"choose"
var new_btn: Button
var have_btn: Button
var guest_btn: Button
var consent_box: CheckBox
var policy_link: LinkButton
var cancel_btn: Button
var id_edit: LineEdit
var hint: Label
var enter_btn: Button
var code_label: Label
var copy_btn: Button
var start_btn: Button
var nick_edit: LineEdit ## [0.9.7] ชื่อเล่นบนกระดานคะแนน (ไม่บังคับ) ในหน้าโชว์รหัสหลังสมัคร
var nick_hint: Label
var can_cancel := false


func _init(cancellable := false) -> void:
	can_cancel = cancellable
	name = "LoginPanel"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var page := PanelContainer.new()
	page.name = "Page"
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_BG
	sb.border_color = C_BORDER
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(24)
	sb.shadow_color = Color(0, 0, 0, 0.3)
	sb.shadow_size = 8
	page.add_theme_stylebox_override(&"panel", sb)
	page.custom_minimum_size = Vector2(520, 0)
	center.add_child(page)
	var stack := VBoxContainer.new()
	page.add_child(stack)
	for k in [&"choose", &"have", &"code", &"policy"]:
		var v := VBoxContainer.new()
		v.name = "View_" + String(k)
		v.add_theme_constant_override(&"separation", 10)
		stack.add_child(v)
		views[k] = v
	_build_choose(views[&"choose"])
	_build_have(views[&"have"])
	_build_code(views[&"code"])
	_build_policy(views[&"policy"])
	show_view(&"choose")


# ---------------------------------------------------------------- หน้าเลือก


func _build_choose(box: VBoxContainer) -> void:
	box.add_child(_label("ยินดีต้อนรับสู่ร้านบักช่างขม", 28, C_HEAD, true))
	box.add_child(_label("เลือกวิธีเข้าเกม เพื่อบันทึกความก้าวหน้าของคุณ", 17, C_TEXT, true))
	new_btn = _button("สมัครผู้เล่นใหม่", true)
	new_btn.name = "NewButton"
	new_btn.pressed.connect(_on_new)
	box.add_child(new_btn)
	box.add_child(_label("เกมจะสร้างรหัสผู้เล่นให้ ใช้เล่นต่อบนเครื่องอื่นได้", 14, C_MUTED, true))
	have_btn = _button("มีรหัสผู้เล่นแล้ว", false)
	have_btn.name = "HaveButton"
	have_btn.pressed.connect(show_view.bind(&"have"))
	box.add_child(have_btn)
	box.add_child(_or_row())
	guest_btn = _button("เล่นแบบผู้เยี่ยมชม", false)
	guest_btn.name = "GuestButton"
	guest_btn.pressed.connect(_on_guest)
	box.add_child(guest_btn)
	box.add_child(_label("ไม่ต้องสมัคร · บันทึกไว้ในเครื่องนี้เท่านั้น", 14, C_MUTED, true))

	var sep := HSeparator.new()
	box.add_child(sep)
	consent_box = CheckBox.new()
	consent_box.name = "Consent"
	consent_box.button_pressed = PlayerProfile.consent
	consent_box.text = "ยินยอมให้ส่งข้อมูลการเล่น (ด่านที่เล่นถึง · ผลการซ่อม) เพื่อใช้ในโครงงาน"
	consent_box.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	consent_box.add_theme_font_size_override(&"font_size", 15)
	for k in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		consent_box.add_theme_color_override(k, C_TEXT)
	for st in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus"]: # ธีมเมนูใส่กรอบไม้ให้ทุกปุ่ม → เอาออก
		consent_box.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	box.add_child(consent_box)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 6)
	var note := _label("ไม่เก็บชื่อจริงหรือข้อมูลติดต่อ ·", 13, C_MUTED, false)
	note.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(note)
	policy_link = LinkButton.new()
	policy_link.name = "PolicyLink"
	policy_link.text = "อ่านนโยบายการเก็บข้อมูล"
	policy_link.underline = LinkButton.UNDERLINE_MODE_ALWAYS
	policy_link.add_theme_font_size_override(&"font_size", 13)
	policy_link.add_theme_color_override(&"font_color", Color(0.15, 0.35, 0.7))
	policy_link.add_theme_color_override(&"font_hover_color", Color(0.1, 0.25, 0.55))
	policy_link.pressed.connect(func() -> void:
		_back_to = view
		show_view(&"policy"))
	row.add_child(policy_link)
	box.add_child(row)
	if can_cancel:
		cancel_btn = _flat("ยกเลิก")
		cancel_btn.name = "CancelButton"
		cancel_btn.pressed.connect(_close)
		box.add_child(cancel_btn)


# ---------------------------------------------------------------- มีรหัสแล้ว


func _build_have(box: VBoxContainer) -> void:
	box.add_child(_label("เข้าเกมด้วยรหัสผู้เล่น", 26, C_HEAD, true))
	box.add_child(_label("พิมพ์รหัสที่ได้ตอนสมัคร (เช่น BCK-7K2Q9) หรือรหัสที่ทีมแจกให้", 16, C_TEXT, true))
	id_edit = LineEdit.new()
	id_edit.name = "IdEdit"
	id_edit.placeholder_text = "รหัสผู้เล่น"
	id_edit.max_length = PlayerProfile.ID_MAX
	id_edit.custom_minimum_size = Vector2(0, 50)
	id_edit.add_theme_font_size_override(&"font_size", 24)
	id_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	for st in [&"normal", &"focus", &"read_only"]: # ธีมเมนูเป็นช่องเทาเข้ม → ช่องขาวขอบน้ำตาลให้เข้ากับแผง
		var es := StyleBoxFlat.new()
		es.bg_color = Color.WHITE
		es.border_color = Color(0.95, 0.62, 0.15) if st == &"focus" else C_BORDER
		es.set_border_width_all(3 if st == &"focus" else 2)
		es.set_corner_radius_all(8)
		es.set_content_margin_all(8)
		id_edit.add_theme_stylebox_override(st, es)
	id_edit.add_theme_color_override(&"font_color", C_TEXT)
	id_edit.add_theme_color_override(&"font_placeholder_color", Color(0.6, 0.52, 0.45))
	id_edit.add_theme_color_override(&"caret_color", C_HEAD)
	id_edit.add_theme_color_override(&"selection_color", Color(1, 0.8, 0.45))
	if PlayerProfile.has_profile() and not PlayerProfile.guest:
		id_edit.text = PlayerProfile.user_id
	id_edit.text_changed.connect(func(_t: String) -> void: _refresh())
	id_edit.text_submitted.connect(func(_t: String) -> void: _on_enter())
	box.add_child(id_edit)
	hint = _label(" ", 15, C_MUTED, true)
	hint.name = "Hint"
	box.add_child(hint)
	enter_btn = _button("เข้าเกม", true)
	enter_btn.name = "EnterButton"
	enter_btn.pressed.connect(_on_enter)
	box.add_child(enter_btn)
	var back := _flat("← กลับ")
	back.name = "BackButton"
	back.pressed.connect(show_view.bind(&"choose"))
	box.add_child(back)


# ---------------------------------------------------------------- โชว์รหัสหลังสมัคร


func _build_code(box: VBoxContainer) -> void:
	box.add_child(_label("สมัครเรียบร้อย!", 28, C_HEAD, true))
	box.add_child(_label("รหัสผู้เล่นของคุณคือ", 17, C_TEXT, true))
	var card := PanelContainer.new()
	var cs := StyleBoxFlat.new()
	cs.bg_color = Color.WHITE
	cs.border_color = Color(0.95, 0.62, 0.15)
	cs.set_border_width_all(3)
	cs.set_corner_radius_all(10)
	cs.set_content_margin_all(12)
	card.add_theme_stylebox_override(&"panel", cs)
	code_label = _label("", 44, C_HEAD, true)
	code_label.name = "CodeLabel"
	card.add_child(code_label)
	box.add_child(card)
	box.add_child(_label("จดหรือถ่ายรูปรหัสนี้เก็บไว้\nใช้กด \"มีรหัสผู้เล่นแล้ว\" เพื่อเล่นต่อบนเครื่องอื่น", 16, C_TEXT, true))
	# [0.9.7] ชื่อเล่นบนกระดานคะแนน (ไม่ใส่ก็ได้ · ตั้งทีหลังในหน้ากระดานคะแนน)
	nick_edit = LineEdit.new()
	nick_edit.name = "NickEdit"
	nick_edit.placeholder_text = "ชื่อเล่นบนกระดานคะแนน (ไม่ใส่ก็ได้)"
	nick_edit.max_length = PlayerProfile.NICK_MAX + 4
	nick_edit.custom_minimum_size = Vector2(0, 42)
	nick_edit.add_theme_font_size_override(&"font_size", 18)
	nick_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	for st in [&"normal", &"focus"]:
		var es := StyleBoxFlat.new()
		es.bg_color = Color.WHITE
		es.border_color = Color(0.95, 0.62, 0.15) if st == &"focus" else C_BORDER
		es.set_border_width_all(2)
		es.set_corner_radius_all(8)
		es.set_content_margin_all(6)
		nick_edit.add_theme_stylebox_override(st, es)
	nick_edit.add_theme_color_override(&"font_color", C_TEXT)
	nick_edit.add_theme_color_override(&"font_placeholder_color", Color(0.5, 0.42, 0.36))
	nick_edit.text_changed.connect(func(t: String) -> void:
		var msg := "" if PlayerProfile.clean_nickname(t) == "" else PlayerProfile.check_nickname(t)
		nick_hint.text = msg if msg != "" else "ห้ามซ้ำกับคนอื่น · ไม่ต้องใช้ชื่อจริง"
		nick_hint.add_theme_color_override(&"font_color", C_ERR if msg != "" else C_MUTED)
		start_btn.disabled = msg != "")
	nick_edit.text_submitted.connect(func(_t: String) -> void:
		if not start_btn.disabled:
			_on_start())
	box.add_child(nick_edit)
	nick_hint = _label("ห้ามซ้ำกับคนอื่น · ไม่ต้องใช้ชื่อจริง", 13, C_MUTED, true)
	nick_hint.name = "NickHint"
	box.add_child(nick_hint)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	copy_btn = _button("คัดลอกรหัส", false)
	copy_btn.name = "CopyButton"
	copy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy_btn.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(code_label.text)
		copy_btn.text = "คัดลอกแล้ว ✓")
	row.add_child(copy_btn)
	start_btn = _button("เริ่มเล่น", true)
	start_btn.name = "StartButton"
	start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_btn.pressed.connect(_on_start)
	row.add_child(start_btn)
	box.add_child(row)


# ---------------------------------------------------------------- นโยบาย


func _build_policy(box: VBoxContainer) -> void:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 420)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(sc)
	var t := _label(policy_text(), 15, C_TEXT, false)
	t.name = "PolicyText"
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(t)
	var back := _button("กลับ", false)
	back.name = "PolicyBack"
	back.pressed.connect(func() -> void: show_view(_back_to))
	box.add_child(back)


static func policy_text() -> String:
	var s := FileAccess.get_file_as_string(POLICY_FILE)
	return s if s != "" else "นโยบายการเก็บข้อมูล: เก็บเฉพาะรหัสผู้เล่นและผลการเล่น เพื่อใช้ในโครงงาน ไม่เก็บชื่อจริงหรือข้อมูลติดต่อ"


# ---------------------------------------------------------------- การทำงาน


func show_view(k: StringName) -> void:
	view = k
	for v in views:
		(views[v] as Control).visible = v == k
	match k:
		&"choose":
			new_btn.grab_focus.call_deferred()
		&"have":
			_refresh()
			id_edit.grab_focus.call_deferred()
			id_edit.caret_column = id_edit.text.length()
		&"code":
			start_btn.grab_focus.call_deferred()


func _unhandled_input(e: InputEvent) -> void:
	if not e.is_action_pressed(&"ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if view == &"policy":
		show_view(_back_to)
	elif view == &"have":
		show_view(&"choose")
	elif view == &"choose" and can_cancel:
		_close()


func _refresh() -> void:
	var raw := id_edit.text
	if PlayerProfile.DEV_HASHES.has(PlayerProfile.dev_hash_of(raw)):
		enter_btn.disabled = false
		hint.text = "รหัสนักพัฒนา → เปิดโหมดดีบัก (F1)"
		hint.add_theme_color_override(&"font_color", C_OK)
		return
	var empty := PlayerProfile.clean_id(raw) == ""
	var msg := "" if empty else PlayerProfile.check_id(raw)
	enter_btn.disabled = empty or msg != ""
	if empty:
		hint.text = "ตัวอักษร ตัวเลข หรือ _ - . ยาว %d–%d ตัว" % [PlayerProfile.ID_MIN, PlayerProfile.ID_MAX]
		hint.add_theme_color_override(&"font_color", C_MUTED)
	elif msg != "":
		hint.text = msg
		hint.add_theme_color_override(&"font_color", C_ERR)
	else:
		hint.text = "✓ รหัสใช้ได้"
		hint.add_theme_color_override(&"font_color", C_OK)


func _on_new() -> void:
	code_label.text = PlayerProfile.register_new(consent_box.button_pressed)
	copy_btn.text = "คัดลอกรหัส"
	show_view(&"code")


## [0.9.7] เริ่มเล่นหลังสมัคร · ใส่ชื่อเล่นไว้ = ตั้งชื่อ (ส่งหลังลงทะเบียนเสร็จ)
func _on_start() -> void:
	if nick_edit and PlayerProfile.clean_nickname(nick_edit.text) != "":
		PlayerProfile.set_nickname(nick_edit.text)
	_close()


func _on_enter() -> void:
	if enter_btn.disabled:
		return
	if PlayerProfile.unlock_dev(id_edit.text): # [0.9.6] รหัสนักพัฒนา ไม่ใช่รหัสผู้เล่น → เปิดโหมด dev แล้วให้เลือกเข้าเกมต่อ
		id_edit.text = PlayerProfile.user_id if PlayerProfile.has_profile() and not PlayerProfile.guest else ""
		hint.text = "เปิดโหมดนักพัฒนาแล้ว (%s) · ใส่รหัสผู้เล่นหรือกลับไปเลือกต่อ" % PlayerProfile.dev_name()
		hint.add_theme_color_override(&"font_color", C_OK)
		if PlayerProfile.has_profile() and can_cancel:
			_close()
		return
	if PlayerProfile.login(id_edit.text, consent_box.button_pressed):
		_close()


func _on_guest() -> void:
	PlayerProfile.login_guest(consent_box.button_pressed)
	_close()


func _close() -> void:
	done.emit()
	queue_free()


# ---------------------------------------------------------------- ชิ้นส่วน


func _or_row() -> HBoxContainer:
	var or_row := HBoxContainer.new()
	or_row.add_theme_constant_override(&"separation", 10)
	for i in 3:
		if i == 1:
			var orl := _label("หรือ", 15, C_MUTED, false)
			orl.autowrap_mode = TextServer.AUTOWRAP_OFF
			or_row.add_child(orl)
		else:
			var line := HSeparator.new()
			line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			or_row.add_child(line)
	return or_row


func _label(t: String, sz: int, col: Color, center: bool) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _flat(t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.flat = true
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override(&"font_size", 15)
	for st in [&"normal", &"hover", &"pressed", &"focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.add_theme_color_override(&"font_color", C_MUTED)
	b.add_theme_color_override(&"font_hover_color", C_HEAD)
	return b


func _button(t: String, primary: bool) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, 48)
	b.add_theme_font_size_override(&"font_size", 20)
	for st in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		var rs := StyleBoxFlat.new()
		if primary:
			rs.bg_color = {&"normal": Color(0.85, 0.5, 0.15), &"hover": Color(0.92, 0.58, 0.2), &"pressed": Color(0.72, 0.4, 0.1), &"disabled": Color(0.8, 0.74, 0.66), &"focus": Color(0, 0, 0, 0)}[st]
		else:
			rs.bg_color = {&"normal": Color(1, 0.95, 0.82), &"hover": Color(1, 0.86, 0.55), &"pressed": Color(0.95, 0.8, 0.5), &"disabled": Color(0.9, 0.88, 0.84), &"focus": Color(0, 0, 0, 0)}[st]
		rs.border_color = Color(0.45, 0.28, 0.12) if st != &"focus" else Color(0.95, 0.7, 0.2)
		rs.set_border_width_all(3)
		rs.draw_center = st != &"focus"
		rs.set_corner_radius_all(10)
		b.add_theme_stylebox_override(st, rs)
	var fc := Color.WHITE if primary else Color(0.35, 0.2, 0.08)
	for k in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
		b.add_theme_color_override(k, fc)
	b.add_theme_color_override(&"font_disabled_color", Color(1, 1, 1, 0.8) if primary else Color(0.6, 0.55, 0.5))
	return b
