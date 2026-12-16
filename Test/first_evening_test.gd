extends Node
## [0.9.8 f] เย็นวันแรก: เลือก "เดินสำรวจต่อ" → FirstEvening (ซ่อนหมุดเควสต์ · ฉาก/คนทักทาย · กลับบ้าน → คัตซีนเข้านอน) · เลือกนอน → คัตซีนทันที
## เปิด Test/first_evening_test.tscn → F6 → "T DONE fails=0"

var fails := 0


func _ready() -> void:
	await get_tree().process_frame
	GameState.reset()
	DayLoop._reset_run()
	DayLoop.tutorials = false
	EventManager.time_system.set_shift(1)
	await SceneRouter.go(SceneRouter.HOME)
	var ev = EventManager.eventMap[EventManager.EventID.MAIN]
	# ---- เลือกนอน → คัตซีนทันที
	ev.currentTask = 0
	ev.get_task().isDone = true
	DialogScene.last_choice = "เข้านอนพักผ่อน"
	EventManager._on_dialog_finish()
	await get_tree().process_frame
	_check(_count(SleepCutscene) == 1 and _count(FirstEvening) == 0 and ev.currentTask == 1, "เลือกเข้านอน → คัตซีนเข้านอน · เควสต์ไปขั้นถัดไป")
	for c in get_tree().root.get_children():
		if c is SleepCutscene:
			c._t = 1.0
			c.skip()
	await get_tree().create_timer(0.6).timeout
	_check(_count(SleepCutscene) == 0, "กดข้ามคัตซีนได้")
	# ---- เลือกเดินสำรวจ
	ev.currentTask = 0
	ev.get_task().isDone = true
	DialogScene.last_choice = "เดินสำรวจต่อ  "
	EventManager._on_dialog_finish()
	await get_tree().process_frame
	var fe: FirstEvening = _first(FirstEvening)
	_check(fe != null and FirstEvening.active and CautionMarker.suppressed and _count(SleepCutscene) == 0, "เลือกเดินสำรวจ → เย็นวันแรก (ยังไม่นอน · ซ่อนหมุดเควสต์)")
	await SceneRouter.go(SceneRouter.VILLAGE)
	await get_tree().create_timer(0.3).timeout
	var vis := get_tree().root.find_children("caution", "", true, false).filter(func(m): return m.visible and not m.get_parent() is TextureButton)
	_check(vis.is_empty(), "หน้าบ้าน: หมุดเควสต์หลักไม่ขึ้นระหว่างสำรวจ")
	_check(fe._props.size() == 1 + FirstEvening.VILLAGERS.size(), "หน้าบ้าน: กระบะ + คน %d คน" % FirstEvening.VILLAGERS.size())
	for v in FirstEvening.VILLAGERS:
		var before := GameState.affinity(v.id)
		fe._greet(v)
		await get_tree().process_frame
		_check(DialogScene.visible and GameState.affinity(v.id) == before + FirstEvening.GREET_AFFINITY, "ทักทาย %s → บทพูด + ความสนิท +%d" % [v.key, FirstEvening.GREET_AFFINITY])
		DialogScene.dialog_end()
		await get_tree().create_timer(0.1).timeout
	await SceneRouter.go(SceneRouter.ROOM)
	await get_tree().create_timer(0.2).timeout
	_check(fe._seen_shop and fe._props.size() == 2, "ร้าน: กล่อง + ขนมของยาย")
	await SceneRouter.go(SceneRouter.MARKET)
	await get_tree().create_timer(0.2).timeout
	_check(fe.done_count() == 3, "ครบ 3 ข้อ (ร้าน · ตลาด · ทักทาย)")
	fe.go_home()
	await fe.finished
	_check(not CautionMarker.suppressed and not FirstEvening.active and SceneRouter.current_id == SceneRouter.HOME and ev.currentTask == 1, "กลับดีกว่า → กลับบ้าน → คัตซีนเข้านอน → หมุดเควสต์กลับมา")
	_check(int(GameState.story_flags.get("day1_explore", -1)) == 3, "จำว่าสำรวจครบ (story_flags.day1_explore)")
	print("T DONE fails=%d" % fails)
	get_tree().quit()


func _count(t) -> int:
	return get_tree().root.get_children().filter(func(n): return is_instance_of(n, t)).size()


func _first(t) -> Node:
	for n in get_tree().root.get_children():
		if is_instance_of(n, t):
			return n
	return null


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
	print("PASS " if ok else "FAIL ", what)
