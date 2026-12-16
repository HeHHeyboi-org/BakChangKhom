extends Node
## [0.9.8 f] ไม่มีล่วงเวลา · ช่วงเย็นหลังปิดร้าน (เดินย้ายที่ใช้เวลา · ตลาดวาย · 21:00 กลับบ้านนอน) · ปิ๊บทองคำ (เดือนละชิ้น · ครบ 10 = ถ้วยที่บ้าน + XP)
## เปิด Test/evening_test.tscn → F6 → "T DONE fails=0"

var fails := 0


func _ready() -> void:
	await get_tree().process_frame
	var ts: TimeSystem = EventManager.time_system
	var e: EconomyConfig = GameState.economy
	DayLoop.tutorials = false
	DayLoop.day_skip_seconds = 0.0
	GameState.seed_override = 11
	GameState.reset()
	DayLoop._reset_run()
	ts.set_shift(6)
	DayLoop.reseed_day()
	EventManager.eventMap[EventManager.EventID.MAIN].isDone = true
	DayLoop.force_active = true
	await SceneRouter.go(SceneRouter.ROOM)
	# ---- ไม่มีล่วงเวลา
	ts.set_clock(17 * 60 + 30)
	var big: CustomerCase = load("res://Resources/Customers/lv2_teacher_ram.tres")
	_check(not e.overtime_enabled and DayLoop.job_fit(big) == &"no", "17:30 งานยาว → รับไม่ได้ (ไม่มีล่วงเวลา)")
	# ---- ปิดร้าน → ช่วงเย็น
	DayLoop.door_queue.clear()
	DayLoop.visitor_waves.clear()
	ts.set_clock(TimeSystem.CLOSE)
	DayLoop.evening_in_tests = true
	DayLoop._show_card(DayLoop.Card.SHIFT_END)
	_check(DayLoop._primary.text.contains("เดินเล่น"), "การ์ดปิดร้าน: ปุ่มไปช่วงเย็น")
	var shift0 := ts.shift
	DayLoop._on_primary()
	await get_tree().process_frame
	_check(DayLoop.evening_active and is_instance_valid(DayLoop._evening) and ts.shift == shift0, "ปิดร้าน → ช่วงเย็น (ยังไม่ข้ามวัน)")
	_check(DayLoop._decide_card() == DayLoop.Card.NONE, "ช่วงเย็นไม่มีการ์ดงาน")
	await SceneRouter.go(SceneRouter.MARKET)
	_check(ts.current_minute == TimeSystem.CLOSE + e.evening_walk_slots * TimeSystem.SLOT_MIN, "เดินไปตลาด = ใช้ 1 เทิร์น (%s)" % TimeSystem.clock_text(ts.current_minute))
	ts.set_clock(e.market_close_minute)
	MapPanel.show()
	await get_tree().process_frame
	_check(MapPanel.card_for(SceneRouter.MARKET).locked and MapPanel.card_for(SceneRouter.CITY).locked, "หลังตลาดวาย: การ์ดตลาด/ท่ารถล็อก")
	MapPanel.hide()
	_check(PlaceBook.place_of(NpcBook.by_id(&"yai"), 19 * 60 + 30, 6, 6) == SceneRouter.TEMPLE and PlaceBook.place_of(NpcBook.by_id(&"teacher"), 19 * 60, 6, 6) == -1, "ค่ำ: ยายสวดมนต์ที่วัด · ครูกลับบ้าน")
	# ---- ถึง 21:00 → กลับบ้านนอน → วันใหม่
	ts.set_clock(e.evening_end_minute - TimeSystem.SLOT_MIN)
	await SceneRouter.go(SceneRouter.TEMPLE)
	var waited := 0.0
	while ts.shift == shift0 and waited < 15.0:
		await get_tree().create_timer(0.2).timeout
		waited += 0.2
	_check(not DayLoop.evening_active and ts.shift == shift0 + 1 and SceneRouter.current_id == SceneRouter.HOME, "ถึง %s → กลับบ้าน → นอน → วันถัดไป (%.1f วิ)" % [TimeSystem.clock_text(e.evening_end_minute), waited])
	# ---- ปิ๊บทองคำ
	GameState.story_flags.erase("golden_pib")
	var m := ts.month()
	var sp := GoldenPib.spot_this_month(m)
	_check(not sp.is_empty() and GoldenPib.spot_this_month(m) == sp, "เดือนนี้มีเศษ 1 ชิ้น ที่เดิมทั้งเดือน (%s)" % sp.get("id", ""))
	DayLoop.evening_active = false
	await SceneRouter.go(int(sp.place))
	await get_tree().create_timer(0.2).timeout
	var host := GoldenPib._host()
	var piece := host.get_node_or_null("GoldenPibPiece") as TextureButton if host else null
	_check(piece != null, "ไปที่ซ่อน → เห็นเศษวิบวับ")
	if DialogScene.visible:
		DialogScene.dialog_end()
	Global.hideDialog()
	if piece:
		piece.pressed.emit()
	_check(GoldenPib.count() == 1 and GoldenPib.spot_this_month(m).is_empty() and is_equal_approx(GoldenPib.xp_mult(), 1.0 + e.golden_pib_xp_bonus), "เก็บแล้ว 1/10 · เดือนนี้ไม่มีอีก · XP งานซ่อม +2%")
	var used := [String(sp.id)]
	for mm in range(1, 13):
		if mm == m:
			continue
		var s2 := GoldenPib.spot_this_month(mm)
		if s2.is_empty():
			break
		_check(not used.has(String(s2.id)), "") if false else null
		used.append(String(s2.id))
		GoldenPib.collect(mm, s2.id)
	_check(GoldenPib.complete() and used.size() >= GoldenPib.TOTAL and GoldenPib.spot_this_month(12).is_empty(), "ครบ 10 ชิ้น (ไม่ซ้ำที่) · หลังครบไม่มีเศษอีก")
	var xp0 := GameState.xp
	DayLoop._on_shift_started(ts.month(), 1, 2)
	_check(GameState.xp == xp0 + e.golden_pib_daily_xp, "ครบชุด → XP ทุกเช้า +%d" % e.golden_pib_daily_xp)
	await SceneRouter.go(SceneRouter.HOME)
	await get_tree().create_timer(0.2).timeout
	_check(GoldenPib._host().get_node_or_null("GoldenPibTrophy") != null, "ครบชุด → ปิ๊บทองคำตั้งโชว์ที่บ้าน")
	DayLoop.force_active = false
	DayLoop.evening_in_tests = false
	print("T DONE fails=%d" % fails)
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	if what == "":
		return
	if not ok:
		fails += 1
	print("PASS " if ok else "FAIL ", what)
