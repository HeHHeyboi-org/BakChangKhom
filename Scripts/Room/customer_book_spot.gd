@tool
class_name CustomerBookSpot extends SceneHotspot
## [0.9.8] สมุดความสัมพันธ์บนเคาน์เตอร์ร้าน (ผู้ใช้ 16 ธ.ค.) — กดแล้วเปิด "สมุดลูกค้า" (CustomerBookApp ตัวเดียวกับแอปในคอมขม)
## ความสนิท/หัวใจ/เคยซ่อม/เรื่องที่ฟัง ย้ายมาดูที่นี่ การ์ดหน้าร้านเลยเหลือแค่สิ่งที่ต้องทำ

const BOOK_APP_SCENE := preload("res://Scene/UI/customer_book_app.tscn")

var _layer: CanvasLayer


func _ready() -> void:
	super._ready()
	if not Engine.is_editor_hint() and not pressed.is_connected(open_book):
		pressed.connect(open_book)


func open_book() -> void:
	if Global.isDialogShown() or Global.isInMinigame() or (_layer and is_instance_valid(_layer)):
		return
	_layer = CanvasLayer.new()
	_layer.layer = 105
	get_tree().root.add_child(_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.05, 0.02, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			close_book())
	_layer.add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", UISkin.paper())
	panel.size = Vector2(540, 500)
	panel.position = Vector2(306, 74)
	_layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 8)
	panel.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.text = "สมุดลูกค้า · ความสัมพันธ์"
	title.add_theme_font_size_override(&"font_size", 20)
	title.add_theme_color_override(&"font_color", Color(0.35, 0.2, 0.08))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := Button.new()
	close.text = "ปิด"
	UISkin.button(close)
	close.pressed.connect(close_book)
	head.add_child(close)
	var app: Control = BOOK_APP_SCENE.instantiate()
	app.size_flags_vertical = Control.SIZE_EXPAND_FILL
	app.custom_minimum_size = Vector2(500, 420)
	box.add_child(app)


func close_book() -> void:
	if _layer and is_instance_valid(_layer):
		_layer.queue_free()
	_layer = null


func _unhandled_input(e: InputEvent) -> void:
	if _layer and e.is_action_pressed(&"ui_cancel"):
		close_book()
		get_viewport().set_input_as_handled()
