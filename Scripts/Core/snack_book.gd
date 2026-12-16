class_name SnackBook
extends RefCounted
## [0.9.8 i · ผู้ใช้ 17 ธ.ค.] ขนมจากแผงขนมในตลาด = ของฝากให้คนในหมู่บ้าน
##   ซื้อที่แผงขนม (MarketStall.snack_stall) → เก็บใน "ถุงขนม" (GameState.story_flags["snack_bag"] · ไม่กินช่องคลัง ไม่ถูกใช้ตอนซ่อม)
##   คุยกับใครในฉากสถานที่/ตลาด/หน้าบ้าน (หรือกดยายที่บ้าน) → ถามว่าจะให้ขนมไหม (offer) · วันละครั้งต่อคน
##   ความสนิท +GIFT_AFF · ถ้าเป็นขนมที่ชอบ (FAVORITE) +FAV_AFF · ให้ผิดชิ้น คนนั้นจะบอกว่าชอบอะไร
##   ตัวนับความสำเร็จใน GameState.ach_stats: snack_bought · gift_given · gift_fav_people · gift_yai (R10–R13)

const SNACKS := {
	&"khao_ji": { "name": "ข้าวจี่", "price": 10, "desc": "ข้าวเหนียวปั้นทาไข่ ปิ้งบนเตาถ่าน ของกินเล่นบ้านเรา" },
	&"khao_tom_mat": { "name": "ข้าวต้มมัด", "price": 15, "desc": "ข้าวเหนียวไส้กล้วยห่อใบตอง นึ่งมาใหม่ ๆ" },
	&"khanom_khrok": { "name": "ขนมครก", "price": 20, "desc": "ขนมครกร้อน ๆ กรอบนอกนุ่มใน เด็ก ๆ ชอบกันทั้งนั้น" },
	&"khanom_chan": { "name": "ขนมชั้น", "price": 20, "desc": "ขนมชั้นใบเตย หอมกะทิ หวานกำลังดี" },
	&"sangkhaya": { "name": "ข้าวเหนียวสังขยา", "price": 25, "desc": "ข้าวเหนียวมูนหน้าสังขยาไข่ ของโปรดผู้ใหญ่หลายคน" },
}
## ขนมที่ชอบ (นักเรียน/ชมรม = ขนมครก ดู favorite_of)
const FAVORITE := {
	&"yai": &"khao_tom_mat", &"amnuay": &"khao_ji", &"headman": &"sangkhaya",
	&"teacher": &"khanom_chan", &"director": &"khanom_chan", &"min": &"khanom_khrok",
}
const STUDENT_FAVORITE := &"khanom_khrok"
const GIFT_AFF := 3
const FAV_AFF := 6
const ICON := "res://Assets/UI/Items/Snack/snack_%s.png"


## ของบนแผงขนม (ShopItem ที่มี meta "snack")
static func items() -> Array[ShopItem]:
	var out: Array[ShopItem] = []
	for id in SNACKS:
		var d: Dictionary = SNACKS[id]
		var it := ShopItem.new()
		it.id = id
		it.display_name = d.name
		it.price = int(d.price)
		it.description = d.desc
		var p := ICON % String(id)
		if ResourceLoader.exists(p):
			it.icon = load(p)
		it.set_meta(&"snack", true)
		out.append(it)
	return out


static func name_of(id: StringName) -> String:
	return String(SNACKS.get(id, { }).get("name", "ขนม"))


static func bag() -> Dictionary:
	if not GameState.story_flags.get("snack_bag") is Dictionary:
		GameState.story_flags["snack_bag"] = { }
	return GameState.story_flags["snack_bag"]


static func count(id: StringName) -> int:
	return int(bag().get(String(id), 0))


static func total() -> int:
	var t := 0
	for k in bag():
		t += int(bag()[k])
	return t


static func add(id: StringName, n := 1) -> void:
	bag()[String(id)] = maxi(count(id) + n, 0)


## เรียกจาก ShopPanel.buy เมื่อซื้อขนม
static func on_bought(it: ShopItem, qty: int) -> void:
	add(it.id, qty)
	GameState.ach_stats["snack_bought"] = int(GameState.ach_stats.get("snack_bought", 0)) + qty


static func favorite_of(n: CustomerNPC) -> StringName:
	if n == null:
		return &""
	if FAVORITE.has(n.id):
		return FAVORITE[n.id]
	return STUDENT_FAVORITE if n.is_student() else &""


static func _today() -> int:
	var ts = EventManager.time_system
	return ts.shift if ts else 0


static func given_today(n: CustomerNPC) -> bool:
	var g = GameState.story_flags.get("snack_given", { })
	return g is Dictionary and int(g.get(String(n.id), -1)) == _today()


## ให้ขนม 1 ชิ้น · คืน { ok, fav, delta, line }
static func give(n: CustomerNPC, snack: StringName) -> Dictionary:
	if n == null or count(snack) <= 0 or given_today(n):
		return { "ok": false }
	add(snack, -1)
	if not GameState.story_flags.get("snack_given") is Dictionary:
		GameState.story_flags["snack_given"] = { }
	GameState.story_flags["snack_given"][String(n.id)] = _today()
	var fav := favorite_of(n) == snack
	var delta := 0
	if n.has_affinity or n.is_group():
		delta = GameState.add_affinity(n.id, FAV_AFF if fav else GIFT_AFF, &"gift")
	var st: Dictionary = GameState.ach_stats
	st["gift_given"] = int(st.get("gift_given", 0)) + 1
	if fav:
		if not GameState.story_flags.get("snack_fav_people") is Dictionary:
			GameState.story_flags["snack_fav_people"] = { }
		GameState.story_flags["snack_fav_people"][String(n.id)] = true
		st["gift_fav_people"] = (GameState.story_flags["snack_fav_people"] as Dictionary).size()
		if n.id == &"yai":
			st["gift_yai"] = 1
	var line := ""
	if fav:
		line = "%s ของชอบเลย! ขอบใจมากนะขม" % name_of(snack)
	elif favorite_of(n) != &"":
		line = "ขอบใจนะขม อร่อยดี … แต่ที่ชอบที่สุดคือ%sนะ" % name_of(favorite_of(n))
	else:
		line = "ขอบใจนะขม น่ากินจัง"
	return { "ok": true, "fav": fav, "delta": delta, "line": line }


## ถามว่าจะให้ขนมไหม (ปุ่มต่อชนิดที่มีในถุงขนม + "ไม่ให้") · on_done(result) ได้ผลจาก give หรือ { ok = false }
static func offer(host: Node, n: CustomerNPC, on_done: Callable = Callable()) -> bool:
	if host == null or n == null or total() <= 0 or given_today(n):
		return false
	var layer := CanvasLayer.new()
	layer.name = "SnackOffer"
	layer.layer = 105
	host.add_child(layer)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", UISkin.card(Vector4(18, 14, 18, 16)))
	layer.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 8)
	panel.add_child(v)
	var t := Label.new()
	t.text = "ให้ขนม%sไหม?" % n.display_name
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override(&"font_size", 19)
	t.add_theme_color_override(&"font_color", UISkin.TEXT)
	v.add_child(t)
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", 8)
	row.add_theme_constant_override(&"v_separation", 8)
	row.custom_minimum_size = Vector2(420, 0)
	v.add_child(row)
	var finish := func(res: Dictionary) -> void:
		if is_instance_valid(layer):
			layer.queue_free()
		if on_done.is_valid():
			on_done.call(res)
	for id in SNACKS:
		if count(id) <= 0:
			continue
		var b := Button.new()
		b.text = "%s ×%d" % [name_of(id), count(id)]
		b.focus_mode = Control.FOCUS_NONE
		var p := ICON % String(id)
		if ResourceLoader.exists(p):
			b.icon = load(p)
			b.expand_icon = true
			b.custom_minimum_size = Vector2(0, 44)
		UISkin.tag_button(b)
		b.pressed.connect(func() -> void: finish.call(give(n, id)))
		row.add_child(b)
	var no := Button.new()
	no.text = "ไม่ให้ตอนนี้"
	no.focus_mode = Control.FOCUS_NONE
	UISkin.button(no)
	no.pressed.connect(func() -> void: finish.call({ "ok": false }))
	v.add_child(no)
	panel.reset_size()
	panel.position = Vector2((1152.0 - maxf(panel.size.x, 460.0)) * 0.5, 430.0)
	return true


## ผลการให้ → ป๊อป "♥" ผ่าน toast ของ DayLoop
static func toast_result(host: Node, n: CustomerNPC, res: Dictionary) -> void:
	if not bool(res.get("ok", false)):
		return
	var dl := host.get_node_or_null(^"/root/DayLoop")
	var toast = dl.get(&"visitor_toast") if dl else null
	if toast and is_instance_valid(toast):
		var d := int(res.get("delta", 0))
		toast.show_message("%s: %s" % [n.display_name, res.get("line", "")], ("ความสนิท ♥ +%d" % d) if d > 0 else "")
