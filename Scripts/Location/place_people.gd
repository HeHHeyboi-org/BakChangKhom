class_name PlacePeople
extends Control
## [0.9.8 i · ผู้ใช้ 17 ธ.ค. "คนบนแมปไปแล้วไม่เจอ อยากให้อยู่จริง ๆ"]
## คนที่ PlaceBook บอกว่าอยู่ที่นี่ตอนนี้ (หน้าบนแผนที่) ยืนในฉากจริง — ใส่ในฉากที่ไม่ใช่ PlaceScene (ตลาด · หน้าบ้าน)
## กดที่ตัว = พูดหนึ่งบรรทัด + ทักครั้งแรกของวัน ♥ +1 + จดที่อยู่ประจำ (PlaceScene.greet) · ไฮไลต์แบบเดียวกับ PlaceScene.make_talkable
## ตั้ง place + slots ใน Inspector (x = กลางตัว · y = ปลายเท้า · z = ความสูง) · DayLoop._refresh_place เรียก refresh ผ่านกลุ่ม place_people

## สถานที่ (SceneRouter.LocationID)
@export var place := 4
## ช่องยืน — ฝั่งขวาของจอ (x > 576) หันหน้าเข้ากลาง
@export var slots: Array[Vector3] = [Vector3(760, 636, 215), Vector3(1060, 640, 210), Vector3(420, 636, 210)]

var _crowd: Control
var _bubble: PanelContainer
var _bubble_label: Label
var _bubble_t := 0.0


func _ready() -> void:
	add_to_group(&"place_people")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crowd = Control.new()
	_crowd.name = "Crowd"
	_crowd.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crowd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_crowd)
	_build_bubble()
	refresh()


func _process(delta: float) -> void:
	if _bubble.visible:
		_bubble_t -= delta
		if _bubble_t <= 0.0:
			_bubble.visible = false


## วาดคนใหม่ตามเวลาตอนนี้
func refresh() -> void:
	if _crowd == null:
		return
	for c in _crowd.get_children():
		c.queue_free()
	if FirstEvening.active and place == SceneRouter.VILLAGE:
		return # เย็นวันแรก FirstEvening วาดคนหน้าบ้านเอง (กดทักทายได้)
	var who := PlaceBook.who_at(place)
	for i in mini(who.size(), slots.size()):
		_person(who[i], slots[i])


## จำนวนคนที่ยืนอยู่ตอนนี้ (ใช้ในเทส)
func count() -> int:
	var k := 0
	for c in _crowd.get_children():
		if not c.is_queued_for_deletion():
			k += 1
	return k


func _person(n: CustomerNPC, slot: Vector3) -> void:
	if not Global.hasCharacter(n.char_key):
		return
	var tex: Texture2D = Global.texture_at(n.char_key, place)
	var h := slot.z
	var w := h * tex.get_width() / float(tex.get_height())
	var b := TextureButton.new()
	b.name = String(n.id)
	b.texture_normal = tex
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT
	b.size = Vector2(w, h)
	b.position = Vector2(slot.x - w * 0.5, slot.y - h)
	b.flip_h = slot.x > 576.0
	b.tooltip_text = n.display_name
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(_talk.bind(n, b))
	_crowd.add_child(b)
	var st: Dictionary = GameState.event_state
	var ts = EventManager.time_system
	PlaceScene.make_talkable(b, n.display_name, int(st.get("greet_%s" % n.id, -1)) != (ts.shift if ts else 0))


func _talk(n: CustomerNPC, b: Control) -> void:
	if Global.isDialogShown() or Global.isInMinigame():
		return
	_bubble_label.text = "%s: %s" % [n.display_name, PlaceBook.line_of(n)]
	_bubble.visible = true
	_bubble_t = 3.2
	_place_bubble.call_deferred(b)
	PlaceScene.greet(n, self)
	SnackBook.offer(self, n, func(res: Dictionary) -> void:
		if bool(res.get("ok", false)):
			_bubble_label.text = "%s: %s" % [n.display_name, res.line]
			_bubble.visible = true
			_bubble_t = 3.6
			_place_bubble.call_deferred(b)
			SnackBook.toast_result(self, n, res))


func _place_bubble(b: Control) -> void:
	if not is_instance_valid(b):
		return
	_bubble.reset_size()
	_bubble.position = Vector2(clampf(b.position.x + b.size.x * 0.5 - 170, 10, 1152 - 350), maxf(b.position.y - _bubble.size.y - 34, 96))


func _build_bubble() -> void:
	_bubble = PanelContainer.new()
	_bubble.name = "Bubble"
	_bubble.add_theme_stylebox_override(&"panel", UISkin.paper(Vector4(16, 10, 16, 12)))
	_bubble.custom_minimum_size = Vector2(340, 0)
	_bubble.visible = false
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble_label = Label.new()
	_bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble_label.custom_minimum_size = Vector2(300, 0)
	_bubble_label.add_theme_font_size_override(&"font_size", 17)
	_bubble_label.add_theme_color_override(&"font_color", UISkin.TEXT)
	_bubble.add_child(_bubble_label)
	add_child(_bubble)
