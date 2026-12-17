class_name StageProps extends Control
## [0.9.8] ของจริงและตัวละครในฉาก (แบบ Volcano Princess)
## - SHOP: ของในคลัง (GameState.inventory) วางบนชั้นหลังร้าน · ใช้/ขายแล้วหายไป
##         เครื่องลูกค้าบนชั้นวางงานซ่อม (DayLoop.shelf) วางบนเคาน์เตอร์
##         ขมยืนหลังเคาน์เตอร์กลางจอ · ลูกค้าคนแรกหน้าร้าน (DayLoop.door_front) ยืนหน้าเคาน์เตอร์
## - MARKET: ของบนแผงตามสต็อก (GameState.stock_left) · ซื้อแล้วหายไป หมดแล้วขึ้นป้าย "หมด" · ขมยืนกลางจอ
## ตำแหน่งทั้งหมดมาจาก Assets/Background/src (shop3d.SPOTS · MARKET_SLOTS) — วาดฉากใหม่แล้วต้องแก้ค่าที่นี่ด้วย
## ทุกโหนดลูก mouse_filter = IGNORE (ไม่บังปุ่มในฉาก)

enum Mode { SHOP, MARKET }

@export var mode := Mode.SHOP
## MARKET: แผงที่จะวางของ (ลำดับตรงกับ MARKET_SLOTS ด้านล่าง)
@export var stall_paths: Array[NodePath] = []

const ITEM_PATH := "res://Assets/UI/Items/Stage/item_%s.png"   # ไอคอนของวางในฉาก (แยกจากไอคอนเดิมของหน้าต่างร้าน/คลัง)
const KHOM_TEX := preload("res://Assets/CharacterSprite/char_khom_idle.png")
## ในร้านขมไม่สะพายเป้ (ถอดด้วย Assets/Background/src/nobag.py)
const KHOM_SHOP_TEX := "res://Assets/CharacterSprite/char_khom_shop.png"
const COUNTER_FG := "res://Assets/Background/fg_shop_counter.png"

## ชั้นหลังร้าน: (x ซ้าย, y ฐานชั้น, ความกว้าง) × 3 แถว · 6 ช่องต่อแถว
const SHELF_ROWS := [Vector3(448, 180, 310), Vector3(448, 250, 310), Vector3(448, 320, 310)]
const SHELF_COLS := 6
const SHELF_ICON := 50.0
## จุดวางเครื่องลูกค้าบนเคาน์เตอร์: (x กลาง, y ฐาน, ขนาด)
const ORDER_SLOTS := [Vector3(118, 436, 102), Vector3(183, 436, 102), Vector3(682, 362, 100), Vector3(772, 362, 100)]   # แผ่นยางแกะเครื่องบนโต๊ะ ×2 · เคาน์เตอร์ขวา ×2 (ปลายซ้ายเคาน์เตอร์ = สมุดลูกค้า)
## ตัวละคร: (x กลาง, y เท้า, ความสูง)
const SHOP_KHOM := Vector3(576, 501, 350)
## (ตำแหน่ง x ของขมเปลี่ยนเมื่อมีเรื่องทำ — ดู _khom_goal)
const SHOP_GUEST := Vector3(770, 612, 400)
## ลูกค้าเดินเข้า-ออกที่ประตูขวา (x กลางตัว)
const GUEST_DOOR_X := 1040.0
const MARKET_KHOM := Vector3(576, 650, 250)
## แผงตลาด: (x กลาง, y ฐาน, ขนาด) ต่อช่อง — แผงที่ 1 = อะไหล่ · แผงที่ 2 = ของชำ
const MARKET_SLOTS := [
	[Vector3(81, 504, 40), Vector3(131, 504, 40), Vector3(180, 504, 40), Vector3(230, 504, 40), Vector3(280, 504, 40), Vector3(329, 504, 40),
	 Vector3(81, 544, 40), Vector3(131, 544, 40), Vector3(180, 544, 40), Vector3(230, 544, 40), Vector3(280, 544, 40), Vector3(329, 544, 40),
	 Vector3(81, 442, 58), Vector3(143, 442, 58), Vector3(205, 442, 58), Vector3(267, 442, 58), Vector3(329, 442, 58),
	 Vector3(80, 614, 64), Vector3(320, 614, 64)],
	[Vector3(835, 442, 60), Vector3(915, 442, 60)],
]
## กระดานใบงาน (ไม้ก๊อกบนผนังหลัง): แปะโน้ต 2 คอลัมน์ × 3 แถว
const BOARD := Rect2(292, 152, 138, 196)
const NOTE_SIZE := Vector2(60, 56)
## จุดที่ขมไปยืน (x) — ไม่เดินเล่น ขยับเฉพาะตอนมีเรื่องทำ (ดู _khom_goal)
const SHOP_PC_X := 300.0   # ยืนที่มุมโต๊ะคอมตัว L (ผ่านช่องเดินข้างเคาน์เตอร์)
const SHOP_SERVE_X := 500.0   # ยืนข้างลูกค้า ไม่โดนลูกค้าบัง
const WALK_SPEED := 85.0
## [0.9.8 i] ท่าเดินของขม: โยกกี่องศา · ก้าวเร็วแค่ไหน (เรเดียน/วิ — 1 รอบ sin = 2 ก้าว) · ยกตัวกี่ px ต่อก้าว
const SWAY_DEG := 3.5
const STEP_RATE := 9.0
const STEP_LIFT := 4.0
## โชว์ซ้อนกันได้กี่ชิ้นต่อช่อง
const MAX_COPIES := 3

var _shelf: Control
var _orders: Control
var _notes: Control
var _khom: TextureRect
var _guest: TextureRect
var _guest_key := ""
var _sig := ""
var _t := 0.0
var _tex_cache := { }
## การเดินของขม
var _khom_base := Vector3.ZERO
var _khom_x := 0.0
var _khom_target := 0.0
var _market_goal := -1.0
var _step_t := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if mode == Mode.SHOP:
		_shelf = _layer("Shelf")
		_notes = _layer("Notes")
		_khom = _person("Khom", load(KHOM_SHOP_TEX) if ResourceLoader.exists(KHOM_SHOP_TEX) else KHOM_TEX)
		if ResourceLoader.exists(COUNTER_FG):
			var fg := TextureRect.new()
			fg.name = "CounterFG"
			fg.texture = load(COUNTER_FG)
			fg.set_anchors_preset(Control.PRESET_FULL_RECT)
			fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(fg)
		_orders = _layer("Orders")
		_guest = _person("Guest", null)
		_guest.modulate.a = 0.0
		_khom_base = SHOP_KHOM
	else:
		_shelf = _layer("Goods")
		_khom = _person("Khom", KHOM_TEX)
		_khom_base = MARKET_KHOM
	_khom_x = _khom_base.x
	_khom_target = _khom_x
	_place(_khom, _khom_base)
	if mode == Mode.MARKET:
		for st in _stalls():
			if st.has_signal(&"pressed"):
				st.pressed.connect(_on_stall_pressed.bind(st))
	if GameState.has_signal(&"inventory_changed"):
		GameState.inventory_changed.connect(_refresh)
	_refresh()


func _layer(n: String) -> Control:
	var c := Control.new()
	c.name = n
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


func _person(n: String, tex: Texture2D) -> TextureRect:
	var r := TextureRect.new()
	r.name = n
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


## วางตัวละคร: v = (x กลาง, y เท้า, สูง) · รูป 400×500
func _place(r: TextureRect, v: Vector3) -> void:
	var h := v.z
	var w := h * 0.8
	r.size = Vector2(w, h)
	r.position = Vector2(v.x - w * 0.5, v.y - h)
	r.pivot_offset = Vector2(w * 0.5, h)


func _process(delta: float) -> void:
	_t += delta
	if _khom:
		_walk_khom(delta)
	# ข้อมูลเปลี่ยนเมื่อไรค่อยวาดใหม่ (เช็คทุก 0.5 วิ)
	if fmod(_t, 0.5) < delta:
		_refresh()


## [0.9.8 f · ผู้ใช้ 16 ธ.ค.] ขมไม่เดินเล่นเอง — ขยับเฉพาะตอนมีเรื่องทำ
##  ร้าน: รับงาน/คุยกับลูกค้า/ส่งผล = ไปยืนหน้าเคาน์เตอร์ (SHOP_SERVE_X) · เข้ามินิเกมซ่อม = ย้ายไปที่โต๊ะคอม (SHOP_PC_X)
##        เสร็จแล้วยืนอยู่ตรงนั้น จนกว่าจะมีงานถัดไป
##  ตลาด: กดแผงไหน = เดินไปหน้าแผงนั้น
func _walk_khom(delta: float) -> void:
	var goal := _khom_goal()
	if goal >= 0.0:
		_khom_target = goal
	var dx := _khom_target - _khom_x
	var walking := absf(dx) >= 1.0
	if walking:
		_khom_x += signf(dx) * minf(absf(dx), WALK_SPEED * delta)
		_khom.flip_h = dx < 0.0
	elif mode == Mode.SHOP:
		if is_equal_approx(_khom_x, SHOP_SERVE_X):
			_khom.flip_h = false   # หันหาลูกค้า (ยืนด้านขวาหน้าเคาน์เตอร์)
		elif is_equal_approx(_khom_x, SHOP_PC_X):
			_khom.flip_h = true    # หันเข้าโต๊ะคอม
	# [0.9.8 i · ผู้ใช้ 17 ธ.ค.] ตอนเดิน = โยกซ้าย-ขวาเบา ๆ (หมุนรอบปลายเท้า) + ยกตัวนิดหน่อยทุกก้าว
	#   ไม่ใช้ scale เลย → ชุดไม่ยืด/ไม่หด · หยุดเดินแล้วค่อย ๆ กลับมาตั้งตรง · คนอื่นในฉากไม่ขยับ
	var lift := 0.0
	if walking:
		_step_t += delta * STEP_RATE
		_khom.rotation = deg_to_rad(SWAY_DEG) * sin(_step_t)
		lift = absf(sin(_step_t)) * STEP_LIFT
	else:
		_step_t = 0.0
		_khom.rotation = lerpf(_khom.rotation, 0.0, minf(1.0, delta * 10.0))
	_khom.position = Vector2(_khom_x - _khom.size.x * 0.5, _khom_base.y - _khom.size.y - lift)


## จุดที่ขมควรไป (-1 = อยู่ที่เดิม)
func _khom_goal() -> float:
	if mode == Mode.MARKET:
		return _market_goal
	var dl := get_node_or_null(^"/root/DayLoop")
	if dl == null or not _shop_open(dl):
		return -1.0
	if Global.in_minigame:
		_khom_x = SHOP_PC_X   # ฉากร้านถูกบังด้วยมินิเกม — วางไว้ที่โต๊ะคอมเลย กลับมาจะเห็นขมนั่งซ่อมอยู่
		return SHOP_PC_X
	if bool(dl.get(&"_work_order_open")) or bool(dl.get(&"_result_pending")) or (bool(dl.get(&"_working")) and _guest_key != ""):
		return SHOP_SERVE_X
	return -1.0


func _on_stall_pressed(stall: Control) -> void:
	var r := stall.get_global_rect()
	_market_goal = clampf(r.get_center().x, 140.0, 1012.0)


func _refresh() -> void:
	if not is_inside_tree():
		return
	var sig := _signature()
	if sig == _sig:
		return
	_sig = sig
	if mode == Mode.SHOP:
		_draw_inventory()
		_draw_orders()
		_draw_notes()
		_update_guest()
	else:
		_draw_market()


## ลายเซ็นของสถานะ — เปลี่ยนเมื่อไรค่อยสร้างโหนดใหม่
func _signature() -> String:
	var parts := PackedStringArray()
	if mode == Mode.SHOP:
		for e in GameState.inventory:
			parts.append("%s:%s" % [e.get("id", ""), e.get("qty", 1)])
		parts.append("o%d" % _order_count())
		for n in _note_data():
			parts.append("%s|%s|%s" % [n.name, n.when, n.kind])
		parts.append("g" + _guest_name())
	else:
		for st in _stalls():
			for it in st.items:
				if it is ItemDef:
					parts.append("%s:%d:%s" % [it.id, GameState.stock_left(it), GameState.upgrades.has(it.id)])
	return ",".join(parts)


func _icon(id: StringName) -> Texture2D:
	var k := String(id)
	if not _tex_cache.has(k):
		var p := ITEM_PATH % k
		_tex_cache[k] = load(p) if ResourceLoader.exists(p) else null
	return _tex_cache[k]


## วางไอคอน 1–3 ชิ้นซ้อนกัน ฐานอยู่ที่ (x, y) · count 0 = ป้าย "หมด"
func _put(parent: Control, tex: Texture2D, x: float, y: float, sz: float, count: int) -> void:
	if tex == null:
		return
	if count == 0:
		var l := Label.new()
		l.text = "หมด"
		l.add_theme_font_size_override(&"font_size", 13)
		l.add_theme_color_override(&"font_color", Color(0.75, 0.2, 0.15))
		l.add_theme_color_override(&"font_outline_color", Color(1, 0.96, 0.88))
		l.add_theme_constant_override(&"outline_size", 4)
		l.position = Vector2(x - 14, y - sz * 0.5)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(l)
		return
	var n := mini(count, MAX_COPIES)
	for i in n:
		var r := TextureRect.new()
		r.texture = tex
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.size = Vector2(sz, sz)
		var off := (i - (n - 1) * 0.5) * sz * 0.22
		r.position = Vector2(x - sz * 0.5 + off, y - sz - i * 2.0)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(r)


func _clear(c: Control) -> void:
	for ch in c.get_children():
		ch.queue_free()


# ---------- ร้านของเรา ----------
func _draw_inventory() -> void:
	_clear(_shelf)
	var order: Array[StringName] = []
	var counts := { }
	for e in GameState.inventory:
		var id: StringName = StringName(e.get("id", ""))
		if id == &"":
			continue
		var it: ItemDef = GameState.item_of(e)
		var n := 1 if (it and it.kind == ItemDef.Kind.SUPPLY) else int(e.get("qty", 1))
		if not counts.has(id):
			order.append(id)
			counts[id] = 0
		counts[id] = int(counts[id]) + n if not (it and it.kind == ItemDef.Kind.SUPPLY) else 1
	var slot := 0
	for id in order:
		if slot >= SHELF_ROWS.size() * SHELF_COLS:
			break
		var row: Vector3 = SHELF_ROWS[floori(slot / float(SHELF_COLS))]
		var col := slot % SHELF_COLS
		var cw := row.z / SHELF_COLS
		_put(_shelf, _icon(id), row.x + cw * (col + 0.5), row.y + 2, SHELF_ICON, int(counts[id]))
		slot += 1


func _order_count() -> int:
	var dl := get_node_or_null(^"/root/DayLoop")
	if dl == null or dl.get(&"shelf") == null:
		return 0
	var n := 0
	for o in dl.shelf.orders:
		if o.state == RepairShelf.State.WAITING or o.state == RepairShelf.State.DONE:
			n += 1
	return n


func _draw_orders() -> void:
	_clear(_orders)
	var n := mini(_order_count(), ORDER_SLOTS.size())
	for i in n:
		var v: Vector3 = ORDER_SLOTS[i]
		# เคสมุม 3/4: วางซ้ายของกลางจอ = เห็นด้านขวา · ขวาของกลางจอ = เห็นด้านซ้าย (ตามมุมกล้อง)
		_put(_orders, _icon(&"machine_l" if v.x < 576.0 else &"machine_r"), v.x, v.y + 2, v.z, 1)


## ใบงานบนกระดาน: งานบนชั้นวาง (รอซ่อม/เสร็จรอรับ) ก่อน แล้วต่อด้วยคนที่รอหน้าร้าน
func _note_data() -> Array:
	var out := []
	var dl := get_node_or_null(^"/root/DayLoop")
	if dl == null:
		return out
	var today := GameState.current_shift()
	if dl.get(&"shelf") != null:
		var list: Array = dl.shelf.orders.filter(func(o) -> bool: return o.state == RepairShelf.State.WAITING or o.state == RepairShelf.State.DONE)
		list.sort_custom(func(a, b) -> bool: return a.due < b.due)
		for o in list:
			var when := "นัดวันนี้" if o.due == today else ("เลยนัด!" if o.due < today else "นัด " + DayLoop.shift_date_text(o.due))
			var kind := &"done" if o.state == RepairShelf.State.DONE else (&"late" if o.due < today else &"job")
			out.append({ "name": DayLoop.npc_name(o.case), "when": "ซ่อมเสร็จ รอรับ" if kind == &"done" else when, "kind": kind,
				"tip": "%s\nเครื่อง: %s\nอาการ: %s" % [DayLoop.npc_name(o.case), o.case.device, o.case.symptom] })
	if dl.get(&"door_queue") != null and _shop_open(dl):
		for j in dl.door_queue:
			if j.has("case") and not DayLoop.is_pickup(j):
				var c: CustomerCase = j["case"]
				out.append({ "name": DayLoop.npc_name(c), "when": "โทรมา" if bool(j.get("phone", false)) else "รอหน้าร้าน", "kind": &"door",
					"tip": "%s\nอาการ: %s" % [DayLoop.npc_name(c), c.symptom] })
	return out


func _draw_notes() -> void:
	_clear(_notes)
	var data := _note_data()
	var cols := { &"job": Color(0.99, 0.96, 0.86), &"done": Color(0.84, 0.95, 0.78), &"late": Color(1.0, 0.86, 0.8), &"door": Color(1.0, 0.92, 0.6) }
	var font := load("res://Assets/Fonts/main_font.tres") as Font
	for i in mini(data.size(), 6):
		var n: Dictionary = data[i]
		var p := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = cols.get(n.kind, cols[&"job"])
		sb.border_color = Color(0.24, 0.13, 0.05, 0.6)
		sb.set_border_width_all(1)
		sb.shadow_color = Color(0.15, 0.08, 0.02, 0.35)
		sb.shadow_size = 2
		sb.shadow_offset = Vector2(1, 2)
		p.add_theme_stylebox_override(&"panel", sb)
		p.size = NOTE_SIZE
		p.position = BOARD.position + Vector2(6 + (i % 2) * 68, 8 + floori(i / 2.0) * 62)
		p.pivot_offset = NOTE_SIZE * 0.5
		p.rotation = deg_to_rad([-4.0, 3.0, 2.0, -3.0, -2.0, 4.0][i])
		p.tooltip_text = String(n.tip)
		p.mouse_filter = Control.MOUSE_FILTER_PASS
		_notes.add_child(p)
		var pin := Panel.new()
		var ps := StyleBoxFlat.new()
		ps.bg_color = Color(0.78, 0.22, 0.18) if n.kind != &"done" else Color(0.25, 0.55, 0.3)
		ps.set_corner_radius_all(5)
		pin.add_theme_stylebox_override(&"panel", ps)
		pin.size = Vector2(10, 10)
		pin.position = Vector2(NOTE_SIZE.x * 0.5 - 5, -3)
		pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(pin)
		var l := Label.new()
		l.text = "%s\n%s" % [n.name, n.when]
		if font:
			l.add_theme_font_override(&"font", font)
		l.add_theme_font_size_override(&"font_size", 11)
		l.add_theme_constant_override(&"line_spacing", -3)
		l.add_theme_color_override(&"font_color", Color(0.78, 0.15, 0.1) if n.kind == &"late" else Color(0.24, 0.13, 0.05))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.clip_text = true
		l.position = Vector2(3, 8)
		l.size = NOTE_SIZE - Vector2(6, 10)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(l)
	if data.size() > 6:
		var more := Label.new()
		more.text = "+%d" % (data.size() - 6)
		more.add_theme_font_size_override(&"font_size", 14)
		more.add_theme_color_override(&"font_color", Color(0.24, 0.13, 0.05))
		more.position = BOARD.position + Vector2(BOARD.size.x - 30, BOARD.size.y - 22)
		more.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_notes.add_child(more)


## [0.9.8 f] ร้านเปิดรับลูกค้าแล้วหรือยัง — ระหว่างเควสต์หลัก (บทสอน) ไม่มีลูกค้าเดินเข้าร้าน/ใบงานคนหน้าร้าน
## (DayLoop วางคิวรอบลูกค้าไว้ตั้งแต่เริ่มวัน แต่การ์ดยังไม่ขึ้นจนเควสต์หลักจบ · ฉากก็ต้องไม่โชว์คนเหล่านั้น)
func _shop_open(dl: Node) -> bool:
	return not dl.has_method(&"_loop_active") or dl._loop_active()


func _guest_name() -> String:
	var dl := get_node_or_null(^"/root/DayLoop")
	if dl == null or not dl.has_method(&"door_front") or not _shop_open(dl):
		return ""
	# [0.9.8 i · ผู้ใช้ 17 ธ.ค.] งานเนื้อเรื่อง (forced) มาก่อนคิวหน้าร้าน — คนที่ยืนหน้าเคาน์เตอร์ต้องเป็นลูกค้าของงานนั้น
	var fc = dl.get(&"forced_case")
	if fc is CustomerCase and Global.hasCharacter((fc as CustomerCase).customer):
		return (fc as CustomerCase).customer
	var j: Dictionary = dl.door_front()
	if j.is_empty() or bool(j.get("phone", false)) or not j.has("case"):
		return ""
	var c: CustomerCase = j["case"]
	return c.customer if c and Global.hasCharacter(c.customer) else ""


func _update_guest() -> void:
	var key := _guest_name()
	if key == _guest_key:
		return
	_guest_key = key
	# [0.9.8] ลูกค้าเดินเข้า/ออกทางประตูขวา หันตามทางที่เดิน (flip ซ้าย-ขวาอย่างเดียว ไม่เด้ง) · ถึงแล้วหันหาขม
	var w := SHOP_GUEST.z * 0.8
	var stand := SHOP_GUEST.x - w * 0.5
	var door := GUEST_DOOR_X - w * 0.5
	var tw := create_tween()
	if _guest.texture != null:
		tw.tween_callback(func() -> void: _guest.flip_h = false) # หันขวา = เดินออกประตู
		tw.tween_property(_guest, ^"position:x", door, 0.8).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(_guest, ^"modulate:a", 0.0, 0.8).set_delay(0.3)
	if key != "":
		tw.tween_callback(func() -> void:
			_guest.texture = Global.getCharacterTexture(key)
			_place(_guest, SHOP_GUEST)
			_guest.position.x = door
			_guest.flip_h = true) # เดินเข้ามาทางซ้าย
		tw.tween_property(_guest, ^"modulate:a", 1.0, 0.3)
		tw.parallel().tween_property(_guest, ^"position:x", stand, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.25)
		tw.tween_callback(func() -> void: _guest.flip_h = true) # หันหาขม (ขมยืนทางซ้าย)
	else:
		tw.tween_callback(func() -> void: _guest.texture = null)


# ---------- ตลาด ----------
func _stalls() -> Array:
	var out := []
	for p in stall_paths:
		var n := get_node_or_null(p)
		if n and n.get(&"items") != null:
			out.append(n)
	return out


func _draw_market() -> void:
	_clear(_shelf)
	var stalls := _stalls()
	for si in mini(stalls.size(), MARKET_SLOTS.size()):
		var slots: Array = MARKET_SLOTS[si]
		var k := 0
		for it in stalls[si].items:
			if not (it is ItemDef) or k >= slots.size():
				continue
			var v: Vector3 = slots[k]
			k += 1
			var count := 0
			if it.kind == ItemDef.Kind.UPGRADE:
				if GameState.upgrades.has(it.id):
					continue # ซื้อไปแล้ว ไม่วางโชว์ (ไม่ขึ้นป้ายหมด)
				count = 1
			else:
				var left := GameState.stock_left(it)
				count = MAX_COPIES if left < 0 else left
			_put(_shelf, _icon(it.id), v.x, v.y, v.z, count)
