class_name FirstEvening
extends CanvasLayer
## [0.9.8 f · ผู้ใช้ 16 ธ.ค.] เย็นวันแรก: เลือก "เดินสำรวจต่อ" ในบทกลับบ้าน (Chapter1ReturnHome) → เดินดูหมู่บ้านก่อนนอน
##   ร้าน = ยังว่าง มีกล่องที่ลุงอำนวยขนมา + ขนมของยายบนเคาน์เตอร์ · หน้าบ้าน = กระบะขนของ + คนในหมู่บ้าน 3 คนทักทาย
##   ตลาด = ปิ๊บแนะนำแผง · ไม่บังคับ: ปุ่ม "กลับดีกว่า พรุ่งนี้ต้องเปิดร้าน" → กลับบ้าน → SleepCutscene → เควสต์หลักต่อ
##   ระหว่างนี้หมุด "!" ของเควสต์หลักซ่อนไว้ (CautionMarker.suppressed) · ฉากย้อมสีเย็น (CanvasModulate)
## เรียกจาก EventManager._on_dialog_finish (QuestStep.cutscene_after = &"sleep" + เลือก EXPLORE_CHOICE)

signal finished

const EXPLORE_CHOICE := "เดินสำรวจต่อ"
const PROPS := "res://Assets/Props/"
const DIALOG := "res://Assets/Dialog/Explore/greet_%s.txt"
## คนที่ยืนหน้าบ้าน: id (NpcBook) · ชื่อในบท (Global._CharacterMap) · จุดเท้า x,y · สูง
const VILLAGERS := [
	{ "id": &"headman", "key": "ผู้ใหญ่บ้าน", "pos": Vector2(175, 566), "h": 200.0 },
	{ "id": &"teacher", "key": "ครู", "pos": Vector2(295, 570), "h": 192.0 },
	{ "id": &"amnuay", "key": "ลุงอำนวย", "pos": Vector2(425, 574), "h": 200.0 },
]
const TRUCK_RECT := Rect2(475, 446, 300, 176) ## บนถนน ไม่บังป้ายร้าน (x 790+)
const GREET_AFFINITY := 2

static var active := false
static var _inst: FirstEvening

var _seen_shop := false
var _seen_market := false
var _greeted := { }
var _panel: PanelContainer
var _list: Label
var _home_btn: Button
var _tint: CanvasModulate
var _quest_key := Event.new()
var _props: Array[Node] = []
var _leaving := false


static func start(parent: Node) -> FirstEvening:
	var f := FirstEvening.new()
	parent.add_child(f)
	return f


func _ready() -> void:
	layer = 96
	active = true
	_inst = self
	_build_guide()
	CautionMarker.suppressed = true
	_refresh_markers.call_deferred() # หลัง EventManager เลื่อนเควสต์ไปขั้นถัดไป
	_build_panel()
	SceneRouter.location_changed.connect(_on_location)
	_on_location.call_deferred(SceneRouter.current_id)
	_toast("ปิ๊บ: เดินดูหมู่บ้านกันก่อนนอน", "ดูร้าน · ไปตลาด · ทักทายคนในหมู่บ้าน · เสร็จแล้วกด \"กลับดีกว่า\"")


func _exit_tree() -> void:
	active = false
	if _inst == self:
		_inst = null
	if is_instance_valid(_tint):
		_tint.queue_free()


func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override(&"panel", UISkin.card(Vector4(18, 14, 18, 16)))
	_panel.position = Vector2(400, 6)
	_panel.custom_minimum_size = Vector2(352, 0)
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 6)
	_panel.add_child(v)
	var t := Label.new()
	t.text = "เย็นวันแรก · สำรวจหมู่บ้าน"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override(&"font_size", 18)
	t.add_theme_color_override(&"font_color", UISkin.TEXT)
	v.add_child(t)
	_list = Label.new()
	_list.add_theme_font_size_override(&"font_size", 15)
	_list.add_theme_color_override(&"font_color", UISkin.TEXT)
	v.add_child(_list)
	_home_btn = Button.new()
	_home_btn.text = "กลับดีกว่า พรุ่งนี้ต้องเปิดร้าน"
	_home_btn.focus_mode = Control.FOCUS_NONE
	UISkin.button(_home_btn)
	_home_btn.pressed.connect(go_home)
	v.add_child(_home_btn)
	_update_list()


func _update_list() -> void:
	var lines := PackedStringArray([
		("✔ " if _seen_shop else "☐ ") + "แวะดูร้าน",
		("✔ " if _seen_market else "☐ ") + "ไปตลาด",
		("✔ " if _greeted.size() >= VILLAGERS.size() else "☐ ") + "ทักทายคนหน้าบ้าน (%d/%d)" % [_greeted.size(), VILLAGERS.size()],
	])
	_list.text = "\n".join(lines)
	var qb = EventManager.questboard
	if qb:
		qb.update_task("สำรวจหมู่บ้าน (%d/3)" % done_count(), _quest_key)


func _process(_d: float) -> void:
	if _panel and not _leaving:
		_panel.visible = not DialogScene.visible and not _shop_window_open() # [0.9.8 i] เปิดร้านค้าอยู่ = ซ่อนกล่อง ออกจากร้านแล้วขึ้นใหม่
	_update_guide()


func _shop_window_open() -> bool:
	var host := _location_node()
	var sp: Control = host.get_node_or_null(^"ShopPanel") as Control if host else null
	return sp != null and sp.visible


# ---------------------------------------------------------------- [0.9.8 i · ผู้ใช้ 17 ธ.ค.] สอนไปในตัว: ลูกศรชี้ปุ่มที่ต้องกดต่อ
## หน้าบ้าน + ยังไม่ดูร้าน = ชี้ป้ายร้าน · ยังไม่ไปตลาด/ร้าน = ชี้ปุ่มแผนที่ (ซ้ายล่าง) · เปิดแผนที่แล้ว map.gd ไฮไลต์การ์ด (map_target)
var _guide: Control
var _guide_arrow: Polygon2D
var _guide_tag: Label
var _guide_t := 0.0
var _guide_key := ""


func _build_guide() -> void:
	_guide = Control.new()
	_guide.name = "Guide"
	_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guide.visible = false
	add_child(_guide)
	var ink := Polygon2D.new()
	ink.polygon = PackedVector2Array([Vector2(-22, -30), Vector2(22, -30), Vector2(0, 4)])
	ink.color = Color(0.24, 0.13, 0.05)
	_guide.add_child(ink)
	_guide_arrow = Polygon2D.new()
	_guide_arrow.polygon = PackedVector2Array([Vector2(-15, -26), Vector2(15, -26), Vector2(0, -3)])
	_guide_arrow.color = Color(1.0, 0.78, 0.2)
	_guide.add_child(_guide_arrow)
	_guide_tag = Label.new()
	_guide_tag.add_theme_font_size_override(&"font_size", 17)
	_guide_tag.add_theme_color_override(&"font_color", Color(1, 0.97, 0.88))
	_guide_tag.add_theme_color_override(&"font_outline_color", Color(0.24, 0.13, 0.05))
	_guide_tag.add_theme_constant_override(&"outline_size", 8)
	_guide_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_guide_tag.size = Vector2(260, 26)
	_guide_tag.position = Vector2(-130, -62)
	_guide_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guide.add_child(_guide_tag)


## การ์ดที่ควรไปบนแผนที่ (-1 = ไม่ต้องชี้) — map.gd ใช้ไฮไลต์
static func map_target() -> int:
	if _inst == null or _inst._leaving:
		return -1
	if not _inst._seen_market:
		return SceneRouter.MARKET
	if not _inst._seen_shop:
		return SceneRouter.ROOM
	if _inst._greeted.size() < VILLAGERS.size():
		return SceneRouter.VILLAGE
	return -1


## ปิ๊บพูดบนแผนที่ระหว่างเย็นวันแรก
static func map_hint() -> String:
	match map_target():
		SceneRouter.MARKET:
			return "ตลาดอยู่ด้านบนตรงที่กระพริบ กดการ์ดตลาดได้เลย (ใช้แผนที่ไปที่ไหนก็ได้ในหมู่บ้าน)"
		SceneRouter.ROOM:
			return "ร้านช่างขมอยู่ในรั้วบ้านยายด้านล่าง กดการ์ดที่กระพริบได้เลย"
		SceneRouter.VILLAGE:
			return "ยังทักทายคนหน้าบ้านไม่ครบนะ กลับไปหน้าบ้านกัน"
	return ""


func _update_guide() -> void:
	if _guide == null:
		return
	var target: Control = null
	var text := ""
	var host := _location_node()
	var blocked: bool = _leaving or DialogScene.visible or MapPanel.visible or Global.isInMinigame() or _shop_window_open()
	if host and not blocked:
		var id := int(SceneRouter.current_id)
		if id == SceneRouter.VILLAGE and not _seen_shop:
			target = host.get_node_or_null(^"ShopSign") as Control
			text = "กดป้ายเพื่อเข้าร้าน"
		elif not (_seen_market and _seen_shop):
			for n in [^"MapPlaceHolder", ^"MapButton"]:
				target = host.get_node_or_null(n) as Control
				if target:
					break
			text = "กดแผนที่เพื่อไปที่อื่น"
	_guide.visible = target != null and target.is_visible_in_tree()
	if not _guide.visible:
		return
	var r := target.get_global_rect()
	_guide_t += get_process_delta_time()
	_guide.position = Vector2(r.get_center().x, r.position.y - 4 + sin(_guide_t * 5.0) * 6.0)
	_guide_tag.text = text
	if text != _guide_key: # ชี้เป้าใหม่ → ปิ๊บบอกครั้งเดียว
		_guide_key = text
		if text.begins_with("กดแผนที่"):
			_toast("ปิ๊บ: ใช้แผนที่เดินทางนะ", "ปุ่ม \"แผนที่\" มุมซ้ายล่างอยู่ทุกฉาก · กดแล้วเลือกที่ที่อยากไปได้เลย")


func done_count() -> int:
	return int(_seen_shop) + int(_seen_market) + int(_greeted.size() >= VILLAGERS.size())


# ---------------------------------------------------------------- ฉาก

func _on_location(id: int) -> void:
	for p in _props:
		if is_instance_valid(p):
			p.queue_free()
	_props.clear()
	if _leaving:
		return
	_ensure_tint()
	var host := _location_node()
	if host == null:
		return
	match id:
		SceneRouter.ROOM:
			_room_props(host)
			if not _seen_shop:
				_seen_shop = true
				_toast("ปิ๊บ: ร้านยังว่างอยู่เลย", "กล่องที่ลุงอำนวยขนมาค่อยจัดพรุ่งนี้ · ยายเอาขนมมาวางไว้ให้ด้วยนะ")
		SceneRouter.MARKET:
			if not _seen_market:
				_seen_market = true
				_toast("ปิ๊บ: ตลาดเย็นยังเปิดอยู่", "แผงฟ้าขายอะไหล่คอม · แผงชมพูขายขนม · แผงเขียวขายของใช้")
		SceneRouter.VILLAGE:
			_village_props(host)
	_update_list()
	if done_count() == 3:
		_toast("ปิ๊บ: ดูครบแล้ว!", "กลับบ้านไปนอนกันเถอะ พรุ่งนี้เปิดร้านวันแรก")


func _location_node() -> Node:
	var slot: Node = SceneRouter.get(&"location_slot")
	if slot == null:
		return null
	for n in slot.get_children():
		if not (n is CanvasModulate) and not n.is_queued_for_deletion():
			return n
	return null


## ย้อมสีเย็นเฉพาะฉากสถานที่ (location_slot เป็น CanvasLayer แยก · SceneRouter.go ลบลูกทุกตัว → ใส่ใหม่ทุกครั้ง)
func _ensure_tint() -> void:
	var slot: Node = SceneRouter.get(&"location_slot")
	if slot == null or (is_instance_valid(_tint) and _tint.get_parent() == slot and not _tint.is_queued_for_deletion()):
		return
	_tint = CanvasModulate.new()
	_tint.name = "EveningTint"
	_tint.color = Color(1.0, 0.84, 0.72)
	slot.add_child(_tint)


func _prop(host: Node, file: String, rect: Rect2, after: String = "") -> TextureRect:
	var r := TextureRect.new()
	r.texture = load(PROPS + file)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	r.position = rect.position
	r.size = rect.size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(r)
	var anchor := host.get_node_or_null(after) if after != "" else null
	if anchor:
		host.move_child(r, anchor.get_index() + 1)
	_props.append(r)
	return r


func _room_props(host: Node) -> void:
	_prop(host, "prop_boxes.png", Rect2(820, 452, 170, 150), "Stage")
	_prop(host, "prop_snack.png", Rect2(436, 318, 110, 58), "Stage")


func _village_props(host: Node) -> void:
	_prop(host, "prop_truck.png", TRUCK_RECT, "BG")
	for v in VILLAGERS:
		if not Global.hasCharacter(v.key):
			continue
		var tex: Texture2D = Global.getCharacterTexture(v.key)
		var h: float = v.h
		var w := h * tex.get_width() / float(tex.get_height())
		var b := TextureButton.new()
		b.texture_normal = tex
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT
		b.size = Vector2(w, h)
		b.position = Vector2(v.pos.x - w * 0.5, v.pos.y - h)
		b.tooltip_text = "ทักทาย%s" % FaceChip.display_name(v.key)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(_greet.bind(v))
		host.add_child(b)
		_props.append(b)
		PlaceScene.make_talkable(b, FaceChip.display_name(v.key), false)
		if not _greeted.has(v.id):
			var mark := TextureRect.new()
			mark.texture = load("res://Assets/MiniGame/caution.png")
			mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			mark.size = Vector2(44, 44)
			mark.position = Vector2(w * 0.5 - 22, -82) # [0.9.8 i] สูงกว่าป้ายชื่อ "· กดคุย" (y −30) ไม่ทับตัวหนังสือ
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(mark)


func _greet(v: Dictionary) -> void:
	if Global.isDialogShown() or Global.isInMinigame():
		return
	var path := DIALOG % String(v.id)
	if not EventManager.play_story_dialog("ทักทาย", path, "", ["ขม", v.key]):
		return
	PlaceScene.count_greet(NpcBook.by_id(v.id)) # [0.9.8 i] R01 เพื่อนบ้านคนแรก
	if not _greeted.has(v.id):
		_greeted[v.id] = true
		if NpcBook.by_id(v.id) and GameState.has_method(&"add_affinity"):
			GameState.add_affinity(v.id, GREET_AFFINITY, &"greet")
	_update_list()
	while is_inside_tree() and DialogScene.visible: # บทนอกเควสต์ไม่ส่ง on_dialog_end → รอจนกล่องบทปิด
		await get_tree().process_frame
	if active and SceneRouter.current_id == SceneRouter.VILLAGE:
		_on_location(SceneRouter.VILLAGE) # วาดใหม่ (เอาหมุดของคนที่ทักแล้วออก)
	if done_count() == 3:
		_toast("ปิ๊บ: ดูครบแล้ว!", "กลับบ้านไปนอนกันเถอะ พรุ่งนี้เปิดร้านวันแรก")


# ---------------------------------------------------------------- จบ

## กลับบ้าน → คัตซีนเข้านอน → เควสต์หลักต่อ
func go_home() -> void:
	if _leaving or Global.isDialogShown():
		return
	_leaving = true
	_panel.visible = false
	for p in _props:
		if is_instance_valid(p):
			p.queue_free()
	_props.clear()
	GameState.story_flags["day1_explore"] = done_count()
	var qb = EventManager.questboard
	if qb:
		qb.update_task("", _quest_key)
	if SceneRouter.current_id != SceneRouter.HOME:
		await SceneRouter.go(SceneRouter.HOME)
	if is_instance_valid(_tint):
		_tint.queue_free()
	var cs := SleepCutscene.play(get_tree().root)
	await cs.finished
	CautionMarker.suppressed = false
	active = false
	_refresh_markers()
	finished.emit()
	queue_free()


func _refresh_markers() -> void:
	var id = EventManager.currentEvent
	var ev = EventManager.eventMap.get(id)
	if ev:
		EventManager.sendUpdatedEvent.emit(id, ev)
		var data = ev.get_task()
		if data and EventManager.questboard:
			EventManager.questboard.update_task("" if CautionMarker.suppressed else data.quest_text_th, ev)


func _toast(title: String, body: String) -> void:
	var dl := get_node_or_null(^"/root/DayLoop")
	var t = dl.get(&"visitor_toast") if dl else null
	if t and is_instance_valid(t):
		t.show_message(title, body)
