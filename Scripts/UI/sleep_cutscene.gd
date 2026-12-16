class_name SleepCutscene
extends CanvasLayer
## [0.9.8 f · ผู้ใช้ 16 ธ.ค.] คัตซีนเข้านอน: จอมืด → ห้องขมตอนกลางคืน (ขมนอนห่มผ้า · Zzz · พระจันทร์) → เช้าวันรุ่งขึ้น → กลับเข้าเกม
## ใช้หลังบทพูดคืนแรกที่บ้าน (QuestStep.cutscene_after = &"sleep") · คลิก/กดปุ่มใดก็ได้ = ข้าม
## ภาพ: Assets/Background/bg_khom_room_night.jpg / _dawn.jpg (สร้างจาก bg_khom_room.jpg — ดู Docs/CHANGELOG_0_9_8.md §f)

signal finished

const NIGHT := "res://Assets/Background/bg_khom_room_night.jpg"
const DAWN := "res://Assets/Background/bg_khom_room_dawn.jpg"
const HEAD := Vector2(176, 520) ## Zzz ลอยจากหัวขม
const NIGHT_TEXT := "คืนแรกที่บ้านยาย…"
const DAWN_TEXT := "เช้าวันรุ่งขึ้น"

var _night: TextureRect
var _dawn: TextureRect
var _black: ColorRect
var _caption: Label
var _zzz: Array[Label] = []
var _t := 0.0
var _tw: Tween
var _done := false


## short = คืนปกติ (ทุกคืนหลังช่วงเย็น · ~2.5 วิ ไม่มีฟ้าสาง) · ยาว = คืนแรกที่บ้าน
static func play(parent: Node, short := false) -> SleepCutscene:
	var c := SleepCutscene.new()
	c.short = short
	parent.add_child(c)
	return c


var short := false


func _ready() -> void:
	layer = 118
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.gui_input.connect(_on_input)
	add_child(root)
	_night = _bg(NIGHT, root)
	_dawn = _bg(DAWN, root)
	_dawn.modulate.a = 0.0
	for i in 3:
		var z := Label.new()
		z.text = "Z"
		z.add_theme_font_size_override(&"font_size", 22 + i * 8)
		z.add_theme_color_override(&"font_color", Color(0.92, 0.95, 1.0))
		z.add_theme_color_override(&"font_outline_color", Color(0.1, 0.12, 0.3))
		z.add_theme_constant_override(&"outline_size", 6)
		root.add_child(z)
		_zzz.append(z)
	_caption = Label.new()
	_caption.position = Vector2(0, 112)
	_caption.size = Vector2(1152, 50)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.add_theme_font_size_override(&"font_size", 36)
	_caption.add_theme_color_override(&"font_color", Color(1, 0.97, 0.88))
	_caption.add_theme_color_override(&"font_outline_color", Color(0.12, 0.07, 0.03))
	_caption.add_theme_constant_override(&"outline_size", 10)
	_caption.text = NIGHT_TEXT if not short else "ฝันดีนะขม…"
	_caption.modulate.a = 0.0
	root.add_child(_caption)
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.modulate.a = 0.0
	root.add_child(_black)
	_tw = create_tween()
	if short:
		_tw.tween_property(_black, "modulate:a", 1.0, 0.4)
		_tw.tween_property(_black, "modulate:a", 0.0, 0.5)
		_tw.parallel().tween_property(_caption, "modulate:a", 1.0, 0.5)
		_tw.tween_interval(1.0)
		_tw.tween_property(_black, "modulate:a", 1.0, 0.4)
		_tw.tween_callback(_finish)
		return
	_tw.tween_property(_black, "modulate:a", 1.0, 0.5)              # เข้านอน = จอมืด
	_tw.tween_property(_black, "modulate:a", 0.0, 0.7)              # ห้องตอนกลางคืน
	_tw.parallel().tween_property(_caption, "modulate:a", 1.0, 0.7)
	_tw.tween_interval(1.9)
	_tw.tween_property(_caption, "modulate:a", 0.0, 0.3)
	_tw.tween_property(_dawn, "modulate:a", 1.0, 1.0)               # ฟ้าสาง
	_tw.tween_callback(func() -> void: _caption.text = DAWN_TEXT)
	_tw.tween_property(_caption, "modulate:a", 1.0, 0.4)
	_tw.tween_interval(1.2)
	_tw.tween_property(_black, "modulate:a", 1.0, 0.45)             # ตื่น → กลับเข้าเกม
	_tw.tween_callback(func() -> void:
		_night.visible = false
		_dawn.visible = false
		_caption.visible = false
		for z in _zzz:
			z.visible = false)
	_tw.tween_property(_black, "modulate:a", 0.0, 0.45)
	_tw.tween_callback(_finish)


func _bg(path: String, root: Control) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load(path) if ResourceLoader.exists(path) else null
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(r)
	return r


## Zzz ลอยขึ้นทีละตัว จางลงตอนฟ้าสาง
func _process(delta: float) -> void:
	_t += delta
	var fade := 1.0 - _dawn.modulate.a
	for i in _zzz.size():
		var k := fmod(_t * 0.45 + i / 3.0, 1.0)
		var z := _zzz[i]
		z.position = HEAD + Vector2(18 + k * 46 + sin(_t * 2.0 + i) * 6, -20 - k * 90)
		z.modulate.a = sin(k * PI) * fade * (1.0 - _black.modulate.a)


func _on_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.pressed) or (e is InputEventKey and e.pressed):
		skip()


func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and not e.echo:
		skip()
		get_viewport().set_input_as_handled()


## ข้ามไปตอนจบ (จางกลับเข้าเกมเร็ว ๆ)
func skip() -> void:
	if _done or _t < 0.4: # กันคลิกที่ปิดบทพูดหลุดมาข้ามคัตซีนทันที
		return
	if _tw:
		_tw.kill()
	_night.visible = false
	_dawn.visible = false
	_caption.visible = false
	for z in _zzz:
		z.visible = false
	_black.modulate.a = 1.0
	_tw = create_tween()
	_tw.tween_property(_black, "modulate:a", 0.0, 0.35)
	_tw.tween_callback(_finish)


func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit()
	queue_free()
