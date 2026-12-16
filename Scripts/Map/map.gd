extends CanvasLayer
## แผนที่หมู่บ้าน (autoload MapPanel) — กดรูปสถานที่แล้วไปเลย ไม่ต้องเดิน
## โครง (ดู Scene/map.tscn): Root → Dim · Board (รูปแผนที่) · Title · Cards (MapCard ×5) · Speech (คำพูดปิ๊บ) · Pib · BottomBar (อยู่ที่ไหน + ปิด)
## เพิ่ม/ย้ายสถานที่: ลาก MapCard ใน Cards แล้วตั้งค่าใน Inspector ได้เลย
## [Claude 10 ต.ค. 2569] ทำใหม่ตามภาพร่าง (5 ช่องแผนที่ · ข้อความ + ตัวละครมุมขวาล่าง · แถบล่าง)

## ปิ๊บพูดตอนเปิดแผนที่ (ยังไม่ได้ชี้การ์ดไหน)
@export_multiline var default_hint := "จะไปไหนดีขม? ชี้ที่รูปเพื่อดูว่าที่นั่นมีอะไร แล้วกดเพื่อไปได้เลย"

@onready var cards: Control = $Root/Cards
@onready var speech: Label = $Root/Speech/Text
@onready var here_label: Label = $Root/BottomBar/Here
@onready var close_button: Button = $Root/BottomBar/Close


func _ready() -> void:
	visible = false
	for c in _cards():
		c.pressed.connect(_on_card_pressed.bind(c))
		c.card_hovered.connect(_on_card_hovered)
	close_button.pressed.connect(hide)
	visibility_changed.connect(_refresh)


func _cards() -> Array[MapCard]:
	var out: Array[MapCard] = []
	for c in cards.get_children():
		if c is MapCard:
			out.append(c)
	return out


func card_for(id: int) -> MapCard:
	for c in _cards():
		if c.location == id:
			return c
	return null


func _refresh() -> void:
	if not visible:
		return
	var cur := int(SceneRouter.current_id)
	for c in _cards():
		c.is_here = c.location == cur
		c.scale = c.base_scale
	_refresh_city()
	_refresh_market()
	_refresh_extras()
	_show_confirm(false)
	var here := card_for(cur)
	here_label.text = "ตอนนี้อยู่: %s" % (here.title if here else "-")
	speech.text = _hint()


## [0.9.8 i] เย็นวันแรก: ปิ๊บบอกว่าควรกดการ์ดไหน (สอนใช้แผนที่ไปในตัว)
func _hint() -> String:
	var h := FirstEvening.map_hint() if FirstEvening.active else ""
	return h if h != "" else default_hint


## [0.9.8 f] ช่วงเย็น: ตลาดวายหลัง market_close_minute · เข้าเมืองไม่ได้
func _refresh_market() -> void:
	var m := card_for(SceneRouter.MARKET)
	if m == null:
		return
	var ts: TimeSystem = EventManager.time_system
	var e: EconomyConfig = GameState.economy
	var closed: bool = ts != null and e != null and DayLoop.evening_active and ts.current_minute >= e.market_close_minute
	m.locked = closed
	m.locked_text = "ตลาดวายแล้ว" if closed else "เร็ว ๆ นี้"
	if DayLoop.evening_active:
		var city := card_for(SceneRouter.CITY)
		if city:
			city.locked = true
			city.locked_text = "รถเข้าเมืองหมดแล้ว"


## [0.9.5] การ์ดเมือง: ปลดหลังบท 11 · ล็อกพร้อมเหตุผลเมื่อวันนี้ไปไม่ได้ (DayLoop.city_state)
func _refresh_city() -> void:
	var city := card_for(SceneRouter.CITY)
	if city == null:
		return
	var st: StringName = DayLoop.city_state()
	city.locked = not (st == &"ok" or st == &"here")
	city.locked_text = DayLoop.city_state_text(st) if city.locked else "เร็ว ๆ นี้"


func _on_card_hovered(card: MapCard, on: bool) -> void:
	if not on:
		speech.text = _hint()
		return
	if card.locked:
		speech.text = "%s — %s" % [card.title, card.locked_text]
	elif card.is_here:
		speech.text = "เราอยู่%sแล้วนะ" % card.title
	else:
		speech.text = card.hint if card.hint != "" else "ไป%sกัน" % card.title
	# [0.9.8 f] ใครอยู่ที่นี่ + อีเวนต์วันนี้
	var who := PlaceBook.who_at(card.location)
	if not who.is_empty():
		speech.text += "\nตอนนี้มี " + " · ".join(who.map(func(n: CustomerNPC) -> String: return n.display_name))
	var ev: ShopEvent = DayLoop.place_event(card.location)
	if ev:
		speech.text += "\n! วันนี้มี: " + ev.title


func _on_card_pressed(card: MapCard) -> void:
	if card.locked:
		speech.text = "%s ยังไปไม่ได้นะ (%s)" % [card.title, card.locked_text]
		return
	if card.is_here:
		hide()
		return
	if Global.isDialogShown() or Global.isInMinigame():
		return
	if card.location == SceneRouter.CITY: # [0.9.5] ไปเมือง = ใช้ทั้งวัน → ถามก่อน
		speech.text = "ไปเมืองแล้วร้านปิดทั้งวันนะ แน่ใจไหม?"
		_show_confirm(true)
		return
	showmap(card.location)


# ---------------------------------------------------------------- [0.9.8 f] รั้วบ้านยาย·ร้านขม · ป้ายบ้าน NPC · หน้าคนที่อยู่แต่ละที่ · หมุดอีเวนต์
## ป้ายชื่อบ้าน (ตำแหน่งตรงกับบ้านเล็กใน gen_village_map.py HOUSES)
const HOUSE_TAGS := [[Vector2(150, 285), "บ้านครู"], [Vector2(470, 268), "บ้านลุงอำนวย"], [Vector2(905, 410), "บ้านผู้ใหญ่บ้าน"], [Vector2(1010, 300), "ร้านชำแม่มิ้น"]]
const COMPOUND_TAG := Vector2(306, 372)
const FACE_PX := 30
const FACES_MAX := 4
var _extras: Control


func _refresh_extras() -> void:
	if _extras == null:
		_extras = Control.new()
		_extras.name = "Extras"
		_extras.set_anchors_preset(Control.PRESET_FULL_RECT)
		_extras.mouse_filter = Control.MOUSE_FILTER_IGNORE
		$Root.add_child(_extras)
		$Root.move_child(_extras, cards.get_index() + 1)
	for c in _extras.get_children():
		c.queue_free()
	_tag("บ้านยาย · ร้านช่างขม", COMPOUND_TAG, 18, true)
	for t in HOUSE_TAGS:
		_tag(t[1], t[0] + Vector2(0, 22), 13, false)
	for card in _cards():
		var at: Vector2 = card.position + Vector2(card.size.x * card.base_scale.x, 0)
		var who := PlaceBook.who_at(card.location)
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", -6)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in mini(who.size(), FACES_MAX):
			row.add_child(_face(who[i]))
		if who.size() > FACES_MAX:
			var more := Label.new()
			more.text = " +%d" % (who.size() - FACES_MAX)
			more.add_theme_font_size_override(&"font_size", 14)
			more.add_theme_color_override(&"font_color", Color(1, 0.97, 0.88))
			more.add_theme_color_override(&"font_outline_color", Color(0.2, 0.1, 0.04))
			more.add_theme_constant_override(&"outline_size", 6)
			row.add_child(more)
		_extras.add_child(row)
		row.reset_size()
		row.position = at + Vector2(-row.get_combined_minimum_size().x - 4, -FACE_PX * 0.55)
		if DayLoop.place_event(card.location):
			var mk := TextureRect.new()
			mk.texture = load("res://Assets/MiniGame/caution.png")
			mk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			mk.size = Vector2(44, 44)
			mk.position = card.position + Vector2(-14, -22)
			mk.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_extras.add_child(mk)
	_guide_card()


## [0.9.8 i] กรอบทองกระพริบรอบการ์ดที่ควรไป (เย็นวันแรก)
func _guide_card() -> void:
	if not FirstEvening.active:
		return
	var card := card_for(FirstEvening.map_target())
	if card == null:
		return
	var ring := Panel.new()
	ring.name = "GuideRing"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.85, 0.3, 0.0)
	sb.border_color = Color(1.0, 0.8, 0.2)
	sb.set_border_width_all(6)
	sb.set_corner_radius_all(16)
	ring.add_theme_stylebox_override(&"panel", sb)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vis := card.size * card.base_scale # การ์ดย่อรอบจุดกลาง (pivot_offset = size/2)
	ring.position = card.position + (card.size - vis) * 0.5 - Vector2(8, 8)
	ring.size = vis + Vector2(16, 16)
	_extras.add_child(ring)
	var tw := ring.create_tween().set_loops()
	tw.tween_property(ring, "modulate:a", 0.25, 0.5)
	tw.tween_property(ring, "modulate:a", 1.0, 0.5)
	var tag := Label.new()
	tag.text = "ไปตรงนี้"
	tag.add_theme_font_size_override(&"font_size", 18)
	tag.add_theme_color_override(&"font_color", Color(1, 0.97, 0.88))
	tag.add_theme_color_override(&"font_outline_color", Color(0.24, 0.13, 0.05))
	tag.add_theme_constant_override(&"outline_size", 8)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_extras.add_child(tag)
	tag.reset_size()
	tag.position = Vector2(ring.position.x + ring.size.x * 0.5 - tag.get_combined_minimum_size().x * 0.5, ring.position.y + ring.size.y + 2)


func _face(n: CustomerNPC) -> Control:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.99, 0.94, 0.82)
	sb.border_color = Color(0.24, 0.13, 0.05)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(FACE_PX)
	sb.set_content_margin_all(1)
	p.add_theme_stylebox_override(&"panel", sb)
	p.clip_contents = true
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := TextureRect.new()
	r.texture = FaceChip.portrait(n.char_key)
	r.custom_minimum_size = Vector2(FACE_PX, FACE_PX)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(r)
	p.tooltip_text = n.display_name
	return p


func _tag(text: String, at: Vector2, px: int, big: bool) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", px)
	l.add_theme_color_override(&"font_color", Color(1, 0.97, 0.88) if big else Color(0.2, 0.12, 0.05))
	l.add_theme_color_override(&"font_outline_color", Color(0.25, 0.13, 0.05) if big else Color(1, 0.97, 0.88))
	l.add_theme_constant_override(&"outline_size", 8 if big else 5)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_extras.add_child(l)
	l.reset_size()
	l.position = at - Vector2(l.get_combined_minimum_size().x * 0.5, 0)


# ---------------------------------------------------------------- [0.9.5] ยืนยันไปเมือง (สร้างจากโค้ด)
var _confirm: PanelContainer
var _confirm_text: Label


func _show_confirm(on: bool) -> void:
	if not on:
		if _confirm:
			_confirm.hide()
		return
	if _confirm == null:
		_build_confirm()
	_confirm_text.text = DayLoop.city_confirm_text()
	_confirm.show()


func _build_confirm() -> void:
	_confirm = PanelContainer.new()
	_confirm.name = "CityConfirm"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.98, 0.92, 0.98)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(16)
	sb.border_color = Color(0.23, 0.16, 0.11)
	sb.set_border_width_all(4)
	_confirm.add_theme_stylebox_override("panel", sb)
	_confirm.custom_minimum_size = Vector2(520, 0)
	_confirm.position = Vector2(316, 200)
	$Root.add_child(_confirm)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_confirm.add_child(box)
	var head := Label.new()
	head.text = "เข้าเมืองวันนี้?"
	head.add_theme_font_size_override("font_size", 26)
	head.add_theme_color_override("font_color", Color(0.45, 0.22, 0.05))
	box.add_child(head)
	_confirm_text = Label.new()
	_confirm_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm_text.add_theme_font_size_override("font_size", 18)
	_confirm_text.add_theme_color_override("font_color", Color(0.23, 0.16, 0.11))
	box.add_child(_confirm_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var go := Button.new()
	go.name = "Go"
	go.text = "ไปเมือง"
	go.custom_minimum_size = Vector2(180, 44)
	go.add_theme_font_size_override("font_size", 20)
	go.pressed.connect(_on_city_confirmed)
	row.add_child(go)
	var no := Button.new()
	no.name = "No"
	no.text = "ไม่ไปดีกว่า"
	no.custom_minimum_size = Vector2(180, 44)
	no.add_theme_font_size_override("font_size", 20)
	no.pressed.connect(func() -> void:
		_show_confirm(false)
		speech.text = default_hint)
	row.add_child(no)


func _on_city_confirmed() -> void:
	_show_confirm(false)
	if not DayLoop.city_trip():
		_refresh_city()
		speech.text = "วันนี้ไปเมืองไม่ได้แล้ว (%s)" % DayLoop.city_state_text(DayLoop.city_state())
		return
	showmap(SceneRouter.CITY)


## ปิดแผนที่แล้วไปฉาก id (SceneRouter.LocationID)
func showmap(id: SceneRouter.LocationID) -> void:
	hide()
	SceneRouter.go(id)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		hide()
		get_viewport().set_input_as_handled()
