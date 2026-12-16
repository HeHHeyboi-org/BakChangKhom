class_name EveningMode
extends CanvasLayer
## [0.9.8 f · ผู้ใช้ 16 ธ.ค.] ช่วงเย็นหลังปิดร้าน (ไม่มีล่วงเวลา): การ์ดเล็กบนจอ "เวลาส่วนตัว · อีก n เทิร์นถึงเวลานอน" + ปุ่ม "กลับบ้านนอนเลย"
## ฉากค่อย ๆ มืดตามเวลา (CanvasModulate ใน SceneRouter.location_slot) · กฎเวลา/เดินอยู่ใน DayLoop (begin_evening · _evening_walk · finish_evening)

signal go_to_bed(forced: bool)

const DUSK := Color(1.0, 0.84, 0.72)
const NIGHT := Color(0.56, 0.6, 0.86)

var _panel: PanelContainer
var _left: Label
var _tint: CanvasModulate


func _ready() -> void:
	layer = 96
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override(&"panel", UISkin.card(Vector4(18, 12, 18, 14)))
	_panel.position = Vector2(404, 6)
	_panel.custom_minimum_size = Vector2(344, 0)
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 4)
	_panel.add_child(v)
	var t := Label.new()
	t.text = "เลิกงานแล้ว · เวลาส่วนตัวตอนเย็น"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override(&"font_size", 17)
	t.add_theme_color_override(&"font_color", UISkin.TEXT)
	v.add_child(t)
	_left = Label.new()
	_left.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_left.add_theme_font_size_override(&"font_size", 14)
	_left.add_theme_color_override(&"font_color", UISkin.TEXT)
	v.add_child(_left)
	var b := Button.new()
	b.text = "กลับบ้านนอนเลย"
	b.focus_mode = Control.FOCUS_NONE
	UISkin.button(b)
	b.pressed.connect(func() -> void:
		if not Global.isDialogShown() and not Global.isInMinigame():
			go_to_bed.emit(false))
	v.add_child(b)


func _process(_d: float) -> void:
	var ts: TimeSystem = EventManager.time_system
	if ts == null:
		return
	var e: EconomyConfig = GameState.economy
	var end := e.evening_end_minute if e else 21 * 60
	var left := maxi(floori((end - ts.current_minute) / float(TimeSystem.SLOT_MIN)), 0)
	_left.text = "อีก %d เทิร์นถึงเวลานอน (%s) · เดินย้ายที่ใช้ 1 เทิร์น" % [left, TimeSystem.clock_text(end)]
	_panel.visible = not DialogScene.visible
	# ฉากมืดตามเวลา
	var slot: Node = SceneRouter.get(&"location_slot")
	if slot and (not is_instance_valid(_tint) or _tint.get_parent() != slot):
		_tint = CanvasModulate.new()
		_tint.name = "EveningTint"
		slot.add_child(_tint)
	if is_instance_valid(_tint):
		var k := clampf(float(ts.current_minute - TimeSystem.CLOSE) / float(maxi(end - TimeSystem.CLOSE, 1)), 0.0, 1.0)
		_tint.color = DUSK.lerp(NIGHT, k)


func close() -> void:
	if is_instance_valid(_tint):
		_tint.queue_free()
	queue_free()
