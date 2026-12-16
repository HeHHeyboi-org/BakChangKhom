extends Node
## [0.9.8 f] สถานที่ใหม่ (โรงเรียน · วัด · ลานกิจกรรม) + คนประจำที่ + อีเวนต์ผูกสถานที่ (ไปทำที่นั่นแล้วกลับร้าน) + แผนที่ 8 การ์ด
## เปิด Test/place_test.tscn → F6 → "T DONE fails=0"

var fails := 0


func _ready() -> void:
	await get_tree().process_frame
	var ts: TimeSystem = EventManager.time_system
	DayLoop.tutorials = false
	DayLoop.day_skip_seconds = 0.0
	GameState.seed_override = 7
	GameState.reset()
	DayLoop._reset_run()
	ts.set_shift(22)
	DayLoop.reseed_day()
	EventManager.eventMap[EventManager.EventID.MAIN].isDone = true
	for id in [SceneRouter.SCHOOL, SceneRouter.TEMPLE, SceneRouter.SALA]:
		_check(ResourceLoader.exists(SceneRouter.LOCATIONS[id]), "มีฉาก %s" % PlaceBook.NAMES[id])
	# ---- ใครอยู่ที่ไหน
	var yai := NpcBook.by_id(&"yai")
	var tea := NpcBook.by_id(&"teacher")
	# [0.9.8 i] ระหว่างบทสอน (เควสต์หลักยังไม่จบ) ยายอยู่บ้านเสมอ — ฉากบ้านมียายให้คุย
	EventManager.eventMap[EventManager.EventID.MAIN].isDone = false
	_check(PlaceBook.place_of(yai, 8 * 60 + 30, 6, 6) == SceneRouter.HOME, "บทสอน: ยายอยู่บ้าน (ไม่ไปวัด)")
	EventManager.eventMap[EventManager.EventID.MAIN].isDone = true
	_check(PlaceBook.place_of(yai, 8 * 60 + 30, 6, 6) == SceneRouter.TEMPLE and PlaceBook.place_of(yai, 14 * 60, 6, 6) == SceneRouter.HOME, "ยาย: เช้าไปวัด · บ่ายอยู่บ้าน")
	_check(PlaceBook.place_of(tea, 9 * 60, 6, 6) == SceneRouter.SCHOOL, "ครูอยู่โรงเรียน")
	var fai := NpcBook.by_id(&"fai")
	_check(PlaceBook.place_of(fai, 10 * 60, 6, 6) == SceneRouter.SCHOOL and PlaceBook.place_of(fai, 16 * 60 + 30, 6, 6) == SceneRouter.SALA and PlaceBook.place_of(fai, 10 * 60, 4, 4) == SceneRouter.SALA, "นักเรียน: เปิดเทอมอยู่โรงเรียน · เลิกเรียน/ปิดเทอมไปลาน")
	_check(PlaceBook.place_of(NpcBook.by_id(&"phum"), 10 * 60, 6, 6) == -1, "ชมรมคอม (ปลดบท 9) ยังไม่โผล่")
	# ---- แผนที่
	await SceneRouter.go(SceneRouter.ROOM)
	DayLoop.force_active = true
	ts.set_clock(9 * 60)
	MapPanel.show()
	await get_tree().process_frame
	_check(MapPanel.card_for(SceneRouter.SCHOOL) != null and MapPanel.card_for(SceneRouter.TEMPLE) != null and MapPanel.card_for(SceneRouter.SALA) != null and MapPanel._cards().size() == 8, "แผนที่มี 8 การ์ด (เพิ่มโรงเรียน · วัด · ลานกิจกรรม)")
	MapPanel.hide()
	# ---- [0.9.8 i] ตลาด: คนที่แผนที่บอกว่าอยู่ (ลุงอำนวยตอนเช้า · มิ้น) ยืนอยู่ในฉากจริง
	var expect := PlaceBook.who_at(SceneRouter.MARKET).size()
	await SceneRouter.go(SceneRouter.MARKET)
	await get_tree().process_frame
	var crowd: PlacePeople = null
	for c in SceneRouter.location_slot.get_children():
		if not c.is_queued_for_deletion() and c.get_node_or_null(^"People") is PlacePeople:
			crowd = c.get_node(^"People") as PlacePeople
	_check(expect >= 1 and crowd != null and crowd.count() == mini(PlaceBook.who_at(SceneRouter.MARKET).size(), crowd.slots.size()), "ตลาดมีคนยืนจริงตามแผนที่ (%d คน)" % (crowd.count() if crowd else -1))
	await SceneRouter.go(SceneRouter.ROOM)
	ts.set_clock(9 * 60)
	# ---- เดินไปวัดเอง = เสียเวลาเท่าไปตลาด · ในฉากมีคน
	var t0 := ts.current_minute
	await SceneRouter.go(SceneRouter.TEMPLE)
	await get_tree().process_frame
	_check(ts.current_minute == t0 + GameState.economy.market_walk_slots * TimeSystem.SLOT_MIN, "เดินไปวัดตอนร้านเปิด → ใช้เวลา %d เทิร์น" % GameState.economy.market_walk_slots)
	var scene := SceneRouter.location_slot.get_child(0) as PlaceScene
	_check(scene != null and scene.get_node("People").get_child_count() >= 1, "ฉากวัดมีคนที่อยู่ตอนนี้ (ยายตอนเช้า)")
	await SceneRouter.go(SceneRouter.ROOM)
	# ---- อีเวนต์บุญบั้งไฟ: ตอบไปในร้าน → เดินไปวัด → ตอบคำถามที่วัด → กลับร้าน
	DayLoop.event_cards.clear()
	DayLoop.event_cards.append({ "id": &"cal_rocket", "minute": 23 * 60 })
	_check(DayLoop.place_event(SceneRouter.TEMPLE) != null, "บุญบั้งไฟผูกกับวัด (หมุดบนแผนที่/ในฉาก)")
	DayLoop.event_cards.clear()
	var ev := EventDirector.by_id(&"cal_rocket")
	DayLoop.event_open(ev)
	DayLoop._on_card_picked(ev.choices[0])
	await DayLoop._on_request_card_done()
	_check(SceneRouter.current_id == SceneRouter.TEMPLE, "เลือกไปออกบูธ → ไปที่วัด")
	var guard := 0
	while not DayLoop.event_state.is_empty() and guard < 20:
		guard += 1
		var ch: Array = DayLoop.event_state.choices if int(DayLoop.event_state.step) == 0 else Array((DayLoop.event_state.quiz as Array)[int(DayLoop.event_state.step) - 1].choices)
		if not bool(DayLoop.event_state.answered):
			DayLoop._on_card_picked(ch[0])
		await DayLoop._on_request_card_done()
		await get_tree().process_frame
	var waited := 0.0
	while (SceneRouter.current_id != SceneRouter.ROOM or DayLoop._working) and waited < 12.0:
		await get_tree().create_timer(0.2).timeout
		waited += 0.2
	_check(SceneRouter.current_id == SceneRouter.ROOM and DayLoop.booth_today, "ตอบครบ → กลับร้าน (ออกบูธแล้ว)")
	# ---- ฉากลานกิจกรรมเปิดได้ · หมุดอีเวนต์ในฉากเปิดการ์ดได้
	DayLoop._working = false
	DayLoop.event_state = { }
	DayLoop.event_cards.append({ "id": &"act_sala", "minute": 23 * 60 })
	DayLoop._event_travel = true
	await SceneRouter.go(SceneRouter.SALA)
	DayLoop._event_travel = false
	await get_tree().process_frame
	var sala: PlaceScene = null
	for c in SceneRouter.location_slot.get_children():
		if c is PlaceScene and not c.is_queued_for_deletion():
			sala = c
	_check(sala != null and sala._event_btn != null, "ลานกิจกรรม: มีหมุดคลาสคอมผู้สูงอายุ")
	sala._open_event()
	_check(not DayLoop.event_state.is_empty() and (DayLoop.event_state.ev as ShopEvent).id == &"act_sala", "กดหมุดในฉาก → เปิดการ์ดอีเวนต์")
	DayLoop._on_card_picked(EventDirector.by_id(&"act_sala").choices[1])
	await DayLoop._on_request_card_done()
	await get_tree().create_timer(0.3).timeout
	_check(DayLoop.event_state.is_empty() and SceneRouter.current_id == SceneRouter.SALA, "ปฏิเสธ → อยู่ที่เดิม ไม่เดินกลับ")
	# ---- ถอดหมวกในที่ร่ม · คุยแล้วจดที่อยู่ประจำลงสมุด
	_check(Global.texture_at("ลุงอำนวย", SceneRouter.SALA) != Global.texture_at("ลุงอำนวย", SceneRouter.VILLAGE) and Global.texture_at("ลุงอำนวย:happy", SceneRouter.ROOM).resource_path.contains("nohat"), "ลุงอำนวย: ในที่ร่ม (ลาน/ร้าน) ถือหมวก · ข้างนอกใส่หมวก")
	_check(Global.texture_at("ครู", SceneRouter.SALA) == Global.texture_at("ครู", SceneRouter.VILLAGE), "คนที่ไม่มีรูปถอดหมวก = รูปเดิม")
	var am := NpcBook.by_id(&"amnuay")
	GameState.story_flags.erase("habit_amnuay")
	var row: Dictionary = DayLoop.customer_book_view().rows.filter(func(r): return r.id == "amnuay")[0] if GameState.met(&"amnuay") or GameState.npc_affinity.has(&"amnuay") else { "habit": "???" }
	_check(not PlaceBook.habit_known(&"amnuay") and String(row.get("habit", "???")).contains("???"), "ยังไม่ได้คุย → สมุดยังไม่รู้ที่อยู่ประจำ")
	if DialogScene.visible:
		DialogScene.dialog_end()
	Global.hideDialog()
	Global.in_minigame = false
	sala._talk(am, sala)
	await get_tree().process_frame
	row = DayLoop.customer_book_view().rows.filter(func(r): return r.id == "amnuay")[0]
	_check(PlaceBook.habit_known(&"amnuay") and String(row.get("habit", "")).contains("ตลาด"), "คุยที่ลาน → สมุดลูกค้าจด \"%s\"" % row.get("habit", ""))
	DayLoop.force_active = false
	print("T DONE fails=%d" % fails)
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
	print("PASS " if ok else "FAIL ", what)
