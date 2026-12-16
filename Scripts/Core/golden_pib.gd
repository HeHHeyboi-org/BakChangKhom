class_name GoldenPib
extends RefCounted
## [0.9.8 f · ผู้ใช้ 16 ธ.ค.] Easter egg "ปิ๊บทองคำ": เศษ 10 ชิ้นซ่อนตามสถานที่บนแผนที่ → ครบ = ปิ๊บทองคำเต็มตัว 1 ตัว โชว์ที่บ้าน
##   เดือนละไม่เกิน 1 ชิ้น (12 เดือน · พลาดได้ 2 เดือน) · ชิ้นของเดือนอยู่ที่เดียวทั้งเดือน โผล่ได้ทุกเวลา จนกว่าจะเก็บ
##   ที่ซ่อนของแต่ละเดือนสุ่มจาก run_seed (ไม่ซ้ำที่ที่เคยเก็บแล้ว) · ไม่โผล่ในคัตซีน/บทสอน/เย็นวันแรก/มินิเกม
##   โบนัส: เศษแต่ละชิ้น = XP จากงานซ่อม +golden_pib_xp_bonus · ครบชุด = XP ทุกเช้า golden_pib_daily_xp
## state: GameState.story_flags["golden_pib"] = { "spots": [id ที่เก็บแล้ว], "months": [เดือนที่เก็บแล้ว] }

const TOTAL := 10
const PIECE_TEX := "res://Assets/Props/golden_pib_piece.png"
const TROPHY_TEX := "res://Assets/Props/golden_pib_trophy.png"
## ที่ซ่อน 10 จุด: id · สถานที่ · มุมซ้ายบน (พิกัดฉาก 1152×648) — ซอกเล็ก ๆ ที่สังเกตได้ถ้าตั้งใจดู
const SPOTS := [
	{ "id": &"home_cabinet", "place": 0, "pos": Vector2(706, 214) },
	{ "id": &"home_shelf", "place": 0, "pos": Vector2(318, 166) },
	{ "id": &"shop_shelf_top", "place": 1, "pos": Vector2(724, 80) },
	{ "id": &"shop_window", "place": 1, "pos": Vector2(852, 222) },
	{ "id": &"village_spirit", "place": 5, "pos": Vector2(186, 462) },
	{ "id": &"market_awning", "place": 4, "pos": Vector2(1086, 104) },
	{ "id": &"school_books", "place": 7, "pos": Vector2(1034, 100) },
	{ "id": &"temple_bodhi", "place": 8, "pos": Vector2(146, 430) },
	{ "id": &"sala_board", "place": 9, "pos": Vector2(852, 250) },
	{ "id": &"city_bush", "place": 6, "pos": Vector2(792, 452) },
]
## ที่วางปิ๊บทองคำเต็มตัวในบ้าน (ครบชุด)
const TROPHY_POS := Vector2(586, 92)
const SIZE := Vector2(40, 40)

static var _attached := false


static func _state() -> Dictionary:
	var st: Dictionary = GameState.story_flags.get("golden_pib", { })
	if not st.has("spots"):
		st = { "spots": [], "months": [] }
		GameState.story_flags["golden_pib"] = st
	return st


static func count() -> int:
	if not is_instance_valid(GameState):
		return 0
	var st: Dictionary = GameState.story_flags.get("golden_pib", { })
	return (st.get("spots", []) as Array).size()


static func complete() -> bool:
	return count() >= TOTAL


## ตัวคูณ XP จากงานซ่อม
static func xp_mult() -> float:
	var e: EconomyConfig = GameState.economy if GameState.economy else null
	return 1.0 + count() * (e.golden_pib_xp_bonus if e else 0.02)


## ชิ้นของเดือนนี้อยู่ที่ไหน ({} = เดือนนี้เก็บแล้ว/ครบแล้ว)
static func spot_this_month(month: int) -> Dictionary:
	var st := _state()
	if complete() or (st.months as Array).has(month):
		return { }
	var left: Array = SPOTS.filter(func(s: Dictionary) -> bool: return not (st.spots as Array).has(String(s.id)))
	if left.is_empty():
		return { }
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(GameState.get(&"run_seed") if GameState.get(&"run_seed") != null else 0), month, "golden_pib"])
	return left[r.randi_range(0, left.size() - 1)]


## เก็บเศษของเดือนนี้ → คืนจำนวนที่มี
static func collect(month: int, spot_id: StringName) -> int:
	var st := _state()
	if (st.months as Array).has(month) or (st.spots as Array).has(String(spot_id)):
		return count()
	(st.spots as Array).append(String(spot_id))
	(st.months as Array).append(month)
	GameState.story_flags["golden_pib"] = st
	return count()


# ---------------------------------------------------------------- วางในฉาก

## ต่อกับ SceneRouter (DayLoop เรียกครั้งเดียว)
static func attach() -> void:
	if _attached:
		return
	_attached = true
	SceneRouter.location_changed.connect(func(id) -> void: _spawn.call_deferred(int(id)))


static func _host() -> Control:
	var slot: Node = SceneRouter.get(&"location_slot")
	if slot == null:
		return null
	for n in slot.get_children():
		if n is Control and not n.is_queued_for_deletion():
			return n
	return null


static func _can_show() -> bool:
	var dl = Engine.get_main_loop().root.get_node_or_null(^"DayLoop")
	if dl == null or bool(dl.get(&"quiet")) or not dl._loop_active() or FirstEvening.active:
		return false
	return not Global.in_minigame


static func _spawn(place: int) -> void:
	var host := _host()
	if host == null:
		return
	for n in host.get_children():
		if String(n.name).begins_with("GoldenPib"):
			n.queue_free()
	if place == SceneRouter.HOME and complete():
		var t := TextureRect.new()
		t.name = "GoldenPibTrophy"
		t.texture = load(TROPHY_TEX)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.size = Vector2(110, 125)
		t.position = TROPHY_POS
		t.tooltip_text = "ปิ๊บทองคำ · เก็บเศษครบ 10 ชิ้น (XP +%d ทุกเช้า)" % (GameState.economy.golden_pib_daily_xp if GameState.economy else 30)
		host.add_child(t)
	if not _can_show():
		return
	var em = Engine.get_main_loop().root.get_node_or_null(^"EventManager")
	var ts: TimeSystem = em.time_system if em else null
	if ts == null:
		return
	var month := ts.month()
	var spot := spot_this_month(month)
	if spot.is_empty() or int(spot.place) != place:
		return
	var b := TextureButton.new()
	b.name = "GoldenPibPiece"
	b.texture_normal = load(PIECE_TEX)
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.size = SIZE
	b.position = spot.pos
	b.pivot_offset = SIZE * 0.5
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = "อะไรวิบวับ?"
	host.add_child(b)
	var tw := b.create_tween().set_loops()
	tw.tween_property(b, "modulate", Color(1.35, 1.3, 1.0), 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(b, "modulate", Color.WHITE, 0.7).set_trans(Tween.TRANS_SINE)
	b.pressed.connect(func() -> void:
		if Global.isDialogShown() or Global.isInMinigame():
			return
		var n := collect(month, spot.id)
		b.queue_free()
		if Engine.get_main_loop().root.has_node(^"Audio"):
			Audio.sfx(&"coin")
		var dl = Engine.get_main_loop().root.get_node_or_null(^"DayLoop")
		var toast = dl.get(&"visitor_toast") if dl else null
		if toast and is_instance_valid(toast):
			if n >= TOTAL:
				toast.show_message("ปิ๊บทองคำครบแล้ว! (10/10)", "วางไว้ที่บ้านแล้ว · XP ทุกเช้า +%d · XP งานซ่อม +%d%%" % [GameState.economy.golden_pib_daily_xp, roundi((xp_mult() - 1.0) * 100)])
			else:
				toast.show_message("เจอเศษปิ๊บทองคำ! (%d/%d)" % [n, TOTAL], "XP งานซ่อม +%d%% · เดือนหน้าลองหาชิ้นใหม่นะ" % roundi((xp_mult() - 1.0) * 100)))
