class_name MonthSummary
extends Control
## [0.2.0-E] หน้าสรุปสิ้นเดือน (Scene/UI/month_summary.tscn ใน DayLoop/SummaryLayer)
## ตารางรายรับ | รายจ่าย (บิลแตกย่อย) · ลงทุน · กำไรเทียบเป้า · พลาดเป้า/ค้างบิล · ปิ๊บบอกสาเหตุ
## โครง/สี/ขนาดอยู่ใน .tscn — สคริปต์แค่เติมแถวในตาราง

signal continue_pressed

@export_group("แถวในตาราง")
@export var row_font := 15
@export var sub_font := 12
@export var text_color := Color(0.25, 0.17, 0.1)
@export var sub_color := Color(0.45, 0.38, 0.3)
@export var empty_text := "—"
@export_group("ผล")
@export var good_color := Color(0.18, 0.55, 0.25)
@export var warn_color := Color(0.85, 0.5, 0.1)
@export var bad_color := Color(0.75, 0.2, 0.15)
@export var mark_on := "●"
@export var mark_off := "○"

const INCOME_KINDS := [&"fee", &"part_fee", &"tip", &"sell", &"other"]
const EXPENSE_KINDS := [&"bill", &"buy", &"ot_power", &"damage", &"other"]

@onready var _title: Label = %Title
@onready var _sub: Label = %Sub
@onready var _income_grid: GridContainer = %IncomeGrid
@onready var _expense_grid: GridContainer = %ExpenseGrid
@onready var _income_total: Label = %IncomeTotal
@onready var _expense_total: Label = %ExpenseTotal
@onready var _invest: Label = %Invest
@onready var _profit: Label = %Profit
@onready var _result: Label = %Result
@onready var _bar: ProgressBar = %ProfitBar
@onready var _target: Label = %Target
@onready var _strikes: Label = %Strikes
@onready var _hint: Label = %Hint
@onready var _continue: Button = %Continue
## [0.2.5] กราฟกำไร 12 เดือน
@onready var _chart: ProfitChart = get_node_or_null(^"%ProfitChart") as ProfitChart

## [0.9.8 f · ผู้ใช้ 16 ธ.ค.] สรุปเดือนเป็นเรื่องราว: ผลเทียบเป้า → คนที่มาร้านเดือนนี้ (รูปหน้า + ♥) → ปิ๊บ
##   ตารางรายรับ/รายจ่าย · ลงทุน · กราฟ 12 เดือน พับไว้ใต้ปุ่ม "ดูบัญชีละเอียด"
const PEOPLE_MAX := 10
var _people: HFlowContainer
var _people_head: Label
var _details_btn: Button
var _details: Array[Control] = []
var _details_open := false
var _people_box: Control


func _ready() -> void:
	visible = false
	# [0.9.8 f] ผิวสไตล์ B: กรอบไม้ + กระดาษ · ปุ่มไม้ (เดิมปุ่มเทาของ Godot)
	var card := get_node_or_null(^"Card") as PanelContainer
	if card:
		card.add_theme_stylebox_override(&"panel", UISkin.card(Vector4(26, 20, 26, 22)))
	UISkin.button(_continue)
	_continue.pressed.connect(func() -> void: continue_pressed.emit())
	_build_story_layout()


func _build_story_layout() -> void:
	var vb := get_node_or_null(^"Card/VBox") as VBoxContainer
	if vb == null:
		return
	var result_box := vb.get_node_or_null(^"ResultBox") as Control
	if result_box:
		vb.move_child(result_box, _sub.get_index() + 1)
	# คนที่มาร้านเดือนนี้
	var box := PanelContainer.new()
	box.name = "PeopleBox"
	var tbl := vb.get_node_or_null(^"Tables/IncomeTable") as PanelContainer
	if tbl and tbl.has_theme_stylebox_override(&"panel"):
		box.add_theme_stylebox_override(&"panel", tbl.get_theme_stylebox(&"panel"))
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override(&"separation", 6)
	box.add_child(inner)
	_people_head = Label.new()
	_people_head.add_theme_font_size_override(&"font_size", 17)
	_people_head.add_theme_color_override(&"font_color", Color(0.35, 0.2, 0.08))
	inner.add_child(_people_head)
	_people = HFlowContainer.new()
	_people.add_theme_constant_override(&"h_separation", 8)
	_people.add_theme_constant_override(&"v_separation", 6)
	inner.add_child(_people)
	vb.add_child(box)
	vb.move_child(box, (result_box.get_index() if result_box else _sub.get_index()) + 1)
	var pib := vb.get_node_or_null(^"PibRow")
	if pib:
		vb.move_child(pib, box.get_index() + 1)
	# ปุ่มดูบัญชีละเอียด
	_details_btn = Button.new()
	_details_btn.name = "DetailsButton"
	_details_btn.focus_mode = Control.FOCUS_NONE
	_details_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_details_btn.custom_minimum_size = Vector2(220, 0)
	UISkin.tag_button(_details_btn)
	_details_btn.pressed.connect(func() -> void: set_details(not _details_open))
	vb.add_child(_details_btn)
	vb.move_child(_details_btn, (pib.get_index() if pib else box.get_index()) + 1)
	for n in [^"Tables", ^"Invest", ^"ChartBox"]:
		var c := vb.get_node_or_null(n) as Control
		if c:
			_details.append(c)
			vb.move_child(c, -1)
	vb.move_child(_continue, -1)
	_people_box = box
	set_details(false)


## เปิด/พับตารางบัญชี + กราฟ
func set_details(on: bool) -> void:
	_details_open = on
	if _details_btn:
		_details_btn.text = "พับบัญชี ▴" if on else "ดูบัญชีละเอียด ▾"
	for c in _details:
		c.visible = on and (c != _invest or _invest.text != "")
	if _people_box: # เปิดบัญชี = สลับหน้า (ไม่ให้การ์ดสูงเกินจอ)
		_people_box.visible = not on


## คนที่มาร้านเดือน m: [{ id, key, name, visits, delta }] เรียงคนมาบ่อย/สนิทขึ้นก่อน
static func month_people(m: int) -> Array:
	var by := { }
	for id in GameState.npc_history:
		for h in GameState.npc_history[id]:
			if int(h.get("ch", 0)) == m:
				var e: Dictionary = by.get(String(id), { "visits": 0, "delta": 0 })
				e.visits += 1
				by[String(id)] = e
	for a in GameState.affinity_log:
		if int(a.get("ch", 0)) == m:
			var id := String(a.get("id", ""))
			var e: Dictionary = by.get(id, { "visits": 0, "delta": 0 })
			e.delta += int(a.get("delta", 0))
			by[id] = e
	var out := []
	for id in by:
		var npc := NpcBook.by_id(StringName(id))
		if npc == null:
			continue
		out.append({ "id": id, "key": npc.char_key, "name": npc.display_name, "visits": int(by[id].visits), "delta": int(by[id].delta) })
	out.sort_custom(func(a, b) -> bool: return a.visits > b.visits if a.visits != b.visits else a.delta > b.delta)
	return out


func _fill_people(m: int) -> void:
	for c in _people.get_children():
		c.queue_free()
	var list := month_people(m)
	if list.is_empty():
		_people_head.text = "เดือนนี้ยังไม่มีลูกค้าประจำแวะมา"
		_people.visible = false
		return
	_people.visible = true
	_people_head.text = "คนที่มาร้านเดือนนี้ · ลูกค้าประจำของเดือน: %s" % list[0].name
	for i in mini(list.size(), PEOPLE_MAX):
		var p: Dictionary = list[i]
		var d := int(p.delta)
		var mood: StringName = &"happy" if d > 0 else (&"sad" if d < 0 else &"ok")
		var line := "%s%d · มา %d ครั้ง" % ["+" if d >= 0 else "", d, int(p.visits)] if int(p.visits) > 0 else "%s%d" % ["+" if d >= 0 else "", d]
		_people.add_child(FaceChip.make(String(p.key), String(p.name), mood, line, 60, false, &"heart"))
	if list.size() > PEOPLE_MAX:
		var more := Label.new()
		more.text = "+%d คน" % (list.size() - PEOPLE_MAX)
		more.add_theme_color_override(&"font_color", sub_color)
		_people.add_child(more)


## rep = GameState.month_report/close_month · bill = GameState.pay_month_bill
func show_report(title: String, sub: String, rep: Dictionary, bill: Dictionary, button_text: String) -> void:
	var econ: EconomyConfig = GameState.economy if GameState.economy else EconomyConfig.new()
	var by: Dictionary = rep.get("by_kind", { })
	_title.text = title
	_sub.text = sub
	_sub.visible = sub != ""
	# รายรับ
	_clear(_income_grid)
	for k in INCOME_KINDS:
		if int(by.get(k, 0)) > 0:
			_row(_income_grid, GameState.MONEY_KINDS[k], int(by[k]))
	if _income_grid.get_child_count() == 0:
		_row(_income_grid, empty_text, 0, true)
	_income_total.text = _baht(int(rep.get("income", 0)))
	# รายจ่าย (บิลแตกเป็นแถวย่อย)
	_clear(_expense_grid)
	for k in EXPENSE_KINDS:
		var is_bill: bool = k == &"bill" and not bill.is_empty()
		if int(by.get(k, 0)) >= 0 and not is_bill:
			continue
		# บิลแสดงเสมอ (แม้จ่ายได้ ฿0) พร้อมรายการย่อย + ยอดที่ยังค้าง
		_row(_expense_grid, ("บิลรายเดือน (จ่ายแล้ว)" if is_bill else GameState.MONEY_KINDS[k]), -int(by.get(k, 0)))
		if is_bill:
			for part in [["ค่าเช่าที่", "rent"], ["ค่าไฟ", "power"], ["ค่าน้ำ", "water"], ["ค่าเน็ต", "internet"], ["ยอดค้างเดิม", "prev_debt"], ["ค่าปรับค้างชำระ", "late_fee"]]:
				if int(bill.get(part[1], 0)) > 0:
					_row(_expense_grid, "   " + part[0], int(bill[part[1]]), true)
			if int(bill.get("debt", 0)) > 0:
				_row(_expense_grid, "   ยังค้างจ่าย (ยกไปเดือนหน้า)", int(bill.debt), true, bad_color)
	if _expense_grid.get_child_count() == 0:
		_row(_expense_grid, empty_text, 0, true)
	_expense_total.text = _baht(int(rep.get("expense", 0)))
	var inv := int(rep.get("invest", 0))
	# [0.4.0] มูลค่าของในคลัง = เงินที่จมอยู่ในอะไหล่ (ซื้อแล้วยังไม่ได้ใช้ · ได้คืนตอนลูกค้าจ่ายค่าอะไหล่)
	var stock := GameState.inventory_value()
	var notes := PackedStringArray()
	if inv > 0:
		notes.append("ลงทุนกับร้าน %s (ไม่นับในกำไร)" % _baht(inv))
	if stock > 0:
		notes.append("ของในคลังมูลค่า %s (ซื้อไว้ยังไม่ได้ใช้)" % _baht(stock))
	# [0.5.0] ลูกค้าประจำที่สนิทขึ้น/ห่างลงเดือนนี้
	var aff := GameState.affinity_summary(int(rep.get("m", 0)))
	if aff != "":
		notes.append("ความสนิทเดือนนี้: " + aff)
	_invest.visible = not notes.is_empty()
	_invest.text = "\n".join(notes)
	# กำไรเทียบเป้า
	var profit := int(rep.get("profit", 0))
	var target := maxi(int(rep.get("target", 1)), 1)
	_profit.text = _baht(profit)
	_target.text = "เป้า %s" % _baht(target)
	_bar.max_value = target
	_bar.value = clampi(profit, 0, target)
	var col := bad_color
	if bool(rep.get("over", false)):
		_result.text = "เกินเป้า!"
		col = good_color
	elif bool(rep.get("reached", false)):
		_result.text = "ถึงเป้าแล้ว!"
		col = good_color
	elif not bool(rep.get("counted", true)):
		_result.text = "ยังไม่ถึงเป้า (ช่วงเรียนรู้ ยังไม่นับ)"
		col = warn_color
	else:
		_result.text = "ไม่ถึงเป้า"
	if bool(rep.get("shop_closed", false)):
		_result.text = "ร้านไปต่อไม่ไหวแล้ว…"
		col = bad_color
	_result.add_theme_color_override("font_color", col)
	_profit.add_theme_color_override("font_color", col if profit < target else good_color)
	var fill := _bar.get_theme_stylebox("fill").duplicate() as StyleBoxFlat
	if fill:
		fill.bg_color = col
		_bar.add_theme_stylebox_override("fill", fill)
	var debt := int(rep.get("debt", 0))
	_strikes.text = "พลาดเป้าติดกัน %s%s" % [
		_marks(int(rep.get("missed_months", 0)), econ.fail_missed_months),
		("  ·  ค้างบิล %s %s" % [_baht(debt), _marks(int(rep.get("debt_streak", 0)), econ.fail_debt_months)]) if debt > 0 else "",
	]
	_hint.text = String(rep.get("hint", ""))
	if _chart:
		# เดือนที่ปิดแล้ว (GameState.month_results) · รายงานนี้อาจยังไม่อยู่ในรายการ (เรียกจาก month_report)
		var all: Array = GameState.month_results.duplicate()
		if not all.any(func(x: Dictionary) -> bool: return int(x.get("m", 0)) == int(rep.get("m", 0))):
			all.append(rep)
		_chart.set_data(all, int(rep.get("m", 0)))
	_continue.text = button_text
	if _people:
		_fill_people(int(rep.get("m", 0)))
		set_details(false)
	visible = true


func _row(grid: GridContainer, label: String, amount: int, small := false, color := Color(0, 0, 0, 0)) -> void:
	var l := Label.new()
	l.text = label
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var a := Label.new()
	a.text = _baht(amount) if label != empty_text else ""
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for n: Label in [l, a]:
		n.add_theme_font_size_override("font_size", sub_font if small else row_font)
		n.add_theme_color_override("font_color", color if color.a > 0 else (sub_color if small else text_color))
		grid.add_child(n)


func _clear(grid: GridContainer) -> void:
	for c in grid.get_children():
		grid.remove_child(c)
		c.queue_free()


func _marks(n: int, of: int) -> String:
	return mark_on.repeat(clampi(n, 0, of)) + mark_off.repeat(maxi(of - n, 0))


static func _baht(n: int) -> String:
	return MonthGoalBar._baht(n)
