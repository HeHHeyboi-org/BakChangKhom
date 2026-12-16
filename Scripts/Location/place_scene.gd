class_name PlaceScene
extends Control
## [0.9.8 f · ผู้ใช้ 16 ธ.ค.] ฉากสถานที่ในหมู่บ้าน (โรงเรียน · วัด · ลานกิจกรรม) — เข้าได้จากแผนที่
##   คนที่อยู่ที่นี่ตอนนี้ (PlaceBook.who_at) ยืนตามช่อง slots · กดที่ตัว = พูดหนึ่งบรรทัด (ทักครั้งแรกของวัน ♥ +1)
##   อีเวนต์ของวันนี้ที่ผูกกับที่นี่ (DayLoop.EVENT_PLACE) = หมุด "!" กลางฉาก → เปิดการ์ดอีเวนต์
##   ปุ่ม "แผนที่" มุมซ้ายล่าง · ฉากสร้างจากโค้ดทั้งหมด (.tscn ตั้งแค่ place · background · slots)

@export var place := 7
@export var background: Texture2D
## ช่องยืนของ NPC: x = กลางตัว · y = ปลายเท้า · z = ความสูง
@export var slots: Array[Vector3] = [Vector3(180, 610, 300), Vector3(330, 616, 290), Vector3(860, 612, 300), Vector3(1000, 618, 290), Vector3(1110, 620, 280)]
## จุดหมุดอีเวนต์ (กลางฉาก)
@export var event_pos := Vector2(576, 420)

const GREET_AFFINITY := 1

var _people: Control
var _bubble: PanelContainer
var _bubble_label: Label
var _bubble_t := 0.0
var _event_btn: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new()
	bg.name = "BG"
	bg.texture = background
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_people = Control.new()
	_people.name = "People"
	_people.set_anchors_preset(Control.PRESET_FULL_RECT)
	_people.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_people)
	_build_bubble()
	var map_btn := Button.new()
	map_btn.name = "MapButton"
	map_btn.text = "แผนที่"
	map_btn.focus_mode = Control.FOCUS_NONE
	map_btn.position = Vector2(18, 582)
	map_btn.size = Vector2(140, 50)
	map_btn.add_theme_font_size_override(&"font_size", 20)
	UISkin.button(map_btn)
	map_btn.pressed.connect(func() -> void:
		if not Global.isDialogShown():
			MapPanel.show())
	add_child(map_btn)
	refresh()
	var who := PlaceBook.who_at(place)
	var dl := get_node_or_null(^"/root/DayLoop")
	var toast = dl.get(&"visitor_toast") if dl else null
	if toast and is_instance_valid(toast) and not Engine.is_editor_hint():
		var names := PackedStringArray()
		for n in who:
			names.append(n.display_name)
		toast.show_message(PlaceBook.NAMES.get(place, ""), ("ตอนนี้มี " + " · ".join(names)) if not names.is_empty() else "ตอนนี้ไม่มีใครอยู่")


func _process(delta: float) -> void:
	if _bubble.visible:
		_bubble_t -= delta
		if _bubble_t <= 0.0:
			_bubble.visible = false
	if _event_btn:
		_event_btn.position.y = event_pos.y - 40 + sin(Time.get_ticks_msec() / 300.0) * 6.0


## วาดคนกับหมุดอีเวนต์ใหม่
func refresh() -> void:
	for c in _people.get_children():
		c.queue_free()
	var who := PlaceBook.who_at(place)
	for i in mini(who.size(), slots.size()):
		_person(who[i], slots[i])
	_event_btn = null
	var dl := get_node_or_null(^"/root/DayLoop")
	var ev: ShopEvent = dl.place_event(place) if dl and dl.has_method(&"place_event") else null
	if ev:
		_event_btn = Button.new()
		_event_btn.name = "EventMark"
		_event_btn.flat = true
		_event_btn.icon = load("res://Assets/MiniGame/caution.png")
		_event_btn.expand_icon = true
		_event_btn.size = Vector2(80, 80)
		_event_btn.position = event_pos - Vector2(40, 40)
		_event_btn.tooltip_text = ev.title
		_event_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_event_btn.pressed.connect(_open_event)
		_people.add_child(_event_btn)
		var tag := Label.new()
		tag.text = ev.title
		tag.add_theme_font_size_override(&"font_size", 18)
		tag.add_theme_color_override(&"font_color", Color(1, 0.97, 0.88))
		tag.add_theme_color_override(&"font_outline_color", Color(0.2, 0.1, 0.04))
		tag.add_theme_constant_override(&"outline_size", 8)
		tag.position = Vector2(-120, 82)
		tag.size = Vector2(320, 30)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_event_btn.add_child(tag)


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
	_people.add_child(b)
	var st: Dictionary = GameState.event_state
	var ts = EventManager.time_system
	make_talkable(b, n.display_name, int(st.get("greet_%s" % n.id, -1)) != (ts.shift if ts else 0))


## [0.9.8 f · ผู้ใช้ 16 ธ.ค. "ให้ highlight ให้ชัด"] ตัวละครที่กดคุยได้: ชี้เมาส์ = ขอบเรืองทอง + ป้ายชื่อ "กดคุย" + ขยายนิดหน่อย
## new_talk = ยังไม่ได้คุยวันนี้ → มีฟองคำพูด "…" ลอยเหนือหัว (ใช้กับคนหน้าบ้านเย็นวันแรกด้วย)
static func make_talkable(b: TextureButton, display: String, new_talk := true) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://Assets/Shaders/talk_outline.gdshader")
	b.material = mat
	b.pivot_offset = Vector2(b.size.x * 0.5, b.size.y)
	var tag := Label.new()
	tag.name = "Tag"
	tag.text = "%s · กดคุย" % display
	tag.add_theme_font_size_override(&"font_size", 16)
	tag.add_theme_color_override(&"font_color", Color(1, 0.97, 0.88))
	tag.add_theme_color_override(&"font_outline_color", Color(0.22, 0.11, 0.04))
	tag.add_theme_constant_override(&"outline_size", 8)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.size = Vector2(220, 26)
	tag.position = Vector2(b.size.x * 0.5 - 110, -30)
	tag.visible = false
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.z_index = 5 # [0.9.8 i] อยู่บนหมุด "!" / ฟอง "…" เสมอ
	b.add_child(tag)
	if new_talk:
		var bub := PanelContainer.new()
		bub.name = "TalkBubble"
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 0.98, 0.92)
		sb.border_color = Color(0.24, 0.13, 0.05)
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(14)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		bub.add_theme_stylebox_override(&"panel", sb)
		var dots := Label.new()
		dots.text = "…"
		dots.add_theme_font_size_override(&"font_size", 22)
		dots.add_theme_color_override(&"font_color", Color(0.24, 0.13, 0.05))
		bub.add_child(dots)
		bub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bub.position = Vector2(b.size.x * 0.62, -8)
		b.add_child(bub)
		var tw := bub.create_tween().set_loops()
		tw.tween_property(bub, "position:y", -16.0, 0.6).set_trans(Tween.TRANS_SINE)
		tw.tween_property(bub, "position:y", -8.0, 0.6).set_trans(Tween.TRANS_SINE)
	b.mouse_entered.connect(func() -> void:
		mat.set_shader_parameter(&"on", 1.0)
		tag.visible = true
		b.create_tween().tween_property(b, "scale", Vector2.ONE * 1.04, 0.1))
	b.mouse_exited.connect(func() -> void:
		mat.set_shader_parameter(&"on", 0.0)
		tag.visible = false
		b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.1))
	b.pressed.connect(func() -> void:
		var bb := b.get_node_or_null(^"TalkBubble")
		if bb:
			bb.queue_free())


func _talk(n: CustomerNPC, b: Control) -> void:
	if Global.isDialogShown() or Global.isInMinigame():
		return
	_bubble_label.text = "%s: %s" % [n.display_name, PlaceBook.line_of(n)]
	_bubble.reset_size()
	_place_bubble.call_deferred(b)
	_bubble.visible = true
	_bubble_t = 3.2
	greet(n, self)
	# [0.9.8 i] มีขนมในถุง → ถามว่าจะให้ไหม
	SnackBook.offer(self, n, func(res: Dictionary) -> void:
		if bool(res.get("ok", false)):
			_bubble_label.text = "%s: %s" % [n.display_name, res.line]
			_bubble.visible = true
			_bubble_t = 3.6
			_place_bubble.call_deferred(b)
			SnackBook.toast_result(self, n, res))


## [0.9.8 i] ผลของการคุย (ใช้ร่วมกับ PlacePeople): ทักครั้งแรกของวัน ♥ +1 · จดที่อยู่ประจำลงสมุด
static func greet(n: CustomerNPC, host: Node) -> void:
	count_greet(n)
	# ทักครั้งแรกของวัน = ความสนิท +1
	var st: Dictionary = GameState.event_state
	var key := "greet_%s" % n.id
	var ts = EventManager.time_system
	var today: int = ts.shift if ts else 0
	if n.has_affinity and int(st.get(key, -1)) != today:
		st[key] = today
		GameState.add_affinity(n.id, GREET_AFFINITY, &"greet")
	# [0.9.8 f] คุยแล้วรู้ว่าคนนี้มักอยู่ที่ไหน → จดลงสมุดลูกค้า
	if PlaceBook.learn_habit(n):
		var dl := host.get_node_or_null(^"/root/DayLoop")
		var toast = dl.get(&"visitor_toast") if dl else null
		if toast and is_instance_valid(toast):
			toast.show_message("จดลงสมุดลูกค้าแล้ว", "%s · %s" % [n.display_name, PlaceBook.habit_of(n)])


## [0.9.8 i] นับการทักคนในหมู่บ้าน (ไม่นับยาย) → ความสำเร็จ R01 "เพื่อนบ้านคนแรก"
static func count_greet(n: CustomerNPC) -> void:
	if n == null or n.id == &"yai":
		return
	GameState.ach_stats["greeted"] = int(GameState.ach_stats.get("greeted", 0)) + 1


## วางฟองคำพูดเหนือหัว (หลังรู้ความสูงจริงของข้อความ)
func _place_bubble(b: Control) -> void:
	if not is_instance_valid(b):
		return
	_bubble.reset_size()
	_bubble.position = Vector2(clampf(b.position.x + b.size.x * 0.5 - 170, 10, 1152 - 350), maxf(b.position.y - _bubble.size.y - 34, 96))


func _open_event() -> void:
	var dl := get_node_or_null(^"/root/DayLoop")
	if dl and dl.has_method(&"place_event_open") and dl.place_event_open(place):
		if _event_btn:
			_event_btn.queue_free()
			_event_btn = null


func _build_bubble() -> void:
	_bubble = PanelContainer.new()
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
