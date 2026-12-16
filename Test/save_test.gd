extends Node
## [Claude 10 ต.ค. 2569] ระบบบันทึก: บันทึก → เปลี่ยนค่า → โหลดกลับครบ · เมนูหลักมีปุ่มเล่นต่อ · เริ่มใหม่ลบเซฟ
## เปิด Test/save_test.tscn → F6 → "T DONE fails=0"

var fails := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	SaveGame.allow_in_tests = true
	var backup := SaveGame.read_text() if SaveGame.exists() else ""
	SaveGame.clear()
	_check(not SaveGame.exists() and SaveGame.info().is_empty(), "ไม่มีเซฟ")
	Global.on_start = false
	var ts: TimeSystem = EventManager.time_system
	ts.set_shift(4)
	GameState.money = 1234
	GameState.xp = 77
	GameState.reputation = 33
	GameState.level_stars[1] = 2
	DayLoop.door_queue.clear()
	var cc: CustomerCase = load("res://Resources/Customers/lv1_girl_wifi.tres")
	var ca: CustomerCase = load("res://Resources/Customers/w1_d2_headman_mainboard.tres")
	DayLoop.door_queue.append(DayLoop.door_entry(cc, true, false, false, 30))
	DayLoop.appointments.clear()
	DayLoop.appointments.append({ "case": ca, "free": true })
	DayLoop.accepted_today = 2
	DayLoop.visitor_waves = [{ "minute": 840, "count": 2 }] as Array[Dictionary]
	DayLoop.visitors_today = 6
	DayLoop.visitors_arrived = 4
	EventManager.jump_event(EventManager.EventID.MAIN, 1)
	SceneRouter.current_id = SceneRouter.VILLAGE
	_check(SaveGame.save() and SaveGame.exists(), "บันทึกได้")
	_check(SaveGame.info() == { "shift": 4, "money": 1234 }, "ข้อมูลย่อ: วันที่ 4 · ฿1234 (%s)" % SaveGame.info())

	# เปลี่ยนทุกอย่าง แล้วโหลดกลับ
	ts.set_shift(1)
	GameState.reset()
	DayLoop.door_queue.clear()
	DayLoop.appointments.clear()
	DayLoop.accepted_today = 0
	DayLoop.visitor_waves.clear()
	DayLoop.visitors_today = 0
	DayLoop.visitors_arrived = 0
	EventManager.jump_event(EventManager.EventID.MAIN, 0)
	var loc := SaveGame.load_into()
	_check(loc == SceneRouter.VILLAGE, "โหลด → กลับฉากหน้าบ้าน")
	_check(ts.shift == 4 and GameState.money == 1234 and GameState.xp == 77 and GameState.reputation == 33 and GameState.level_stars.get(1, 0) == 2, "โหลด → กะ เงิน XP ชื่อเสียง ดาว ครบ")
	_check(DayLoop.door_queue.size() == 1 and DayLoop.door_queue[0].case == cc and DayLoop.door_queue[0].phone and int(DayLoop.door_queue[0].waited) == 30 and not DayLoop.door_queue[0].appointed, "[0.3.0] โหลด → ลูกค้าหน้าประตูครบ (โทรมา · รอแล้ว 1 เทิร์น)")
	_check(DayLoop.appointments.size() == 1 and DayLoop.appointments[0].case == ca and DayLoop.appointments[0].free and DayLoop.accepted_today == 2, "[0.3.0] โหลด → นัดวันถัดไป + โควตาที่ใช้ไปครบ")
	_check(DayLoop.visitor_waves.size() == 1 and int(DayLoop.visitor_waves[0].minute) == 840 and int(DayLoop.visitor_waves[0].count) == 2 and DayLoop.visitors_today == 6 and DayLoop.visitors_arrived == 4, "[0.2.5] โหลด → ลูกค้ารอบที่ยังไม่มา + จำนวนลูกค้าวันนี้ครบ")
	var ev = EventManager.eventMap[EventManager.EventID.MAIN]
	_check(ev.currentTask == 1 and not ev.isDone, "โหลด → เควสต์ขั้นที่ 2")

	# เควสต์จบแล้ว
	ev.set_step(ev.totalTask - 1)
	ev.currentTask = ev.totalTask
	ev.isDone = true
	SaveGame.save()
	EventManager.jump_event(EventManager.EventID.MAIN, 0)
	SaveGame.load_into()
	_check(ev.isDone and DayLoop._loop_active(), "โหลด → เควสต์จบแล้ว ลูปร้านทำงาน")

	# เมนูหลัก: ปุ่มเล่นต่อ
	var start: Control = load("res://Scene/Start_Scene.tscn").instantiate()
	add_child(start)
	await get_tree().process_frame
	var cont: Button = start.get_node("Menu/Continue_Button")
	_check(cont.visible and cont.text.contains("บทที่ 1 · จ. 25 ม.ค."), "เมนูหลักมีปุ่มเล่นต่อ (%s)" % cont.text)
	start._on_start_button_pressed()
	_check(SaveGame.exists() and start.get_node("Menu/Start_Button").text.contains("อีกครั้ง"), "มีเซฟ → เริ่มเกมใหม่ต้องกดยืนยันอีกครั้ง")
	start._on_start_button_pressed()
	_check(not SaveGame.exists() and ts.shift == 1 and GameState.money == GameState.economy.start_money, "กดยืนยัน → ลบเซฟเดิม · เริ่มวันที่ 1")
	_check(ev.currentTask == 0 and not ev.isDone, "เริ่มใหม่ → เควสต์กลับขั้นแรก")
	# จบสไลด์ → บทนำ → เข้าบ้าน = เซฟใหม่
	if DialogScene.visible:
		DialogScene.dialog_end()
	EventManager.tutorial.hide()
	start.tutorial_end()
	start._choose_intro(false) # [0.9.0] หน้าเลือกการ์ด → ดูเรื่องราว
	DialogScene.dialog_end()
	await get_tree().create_timer(1.6).timeout
	_check(SaveGame.exists() and SaveGame.info() == { "shift": 1, "money": GameState.economy.start_money }, "เข้าบ้านครั้งแรก → สร้างเซฟใหม่ (%s)" % SaveGame.info())
	start.queue_free()
	await get_tree().process_frame

	# ---- Debug: กดเควสต์ = ขั้นนั้นเสร็จ
	DebugMenu._complete_quest(2)
	await get_tree().create_timer(1.4).timeout
	_check(ev.currentTask == 3 and ev._tasks[2].isDone and SceneRouter.current_id == SceneRouter.ROOM, "Debug เควสต์ 3 เสร็จ → ไปขั้น 4 ที่ร้าน")
	DebugMenu._complete_quest(999)
	await get_tree().create_timer(1.4).timeout
	_check(ev.isDone and DayLoop._loop_active(), "Debug จบเควสต์ทั้งหมด → ลูปร้านทำงาน")
	_check(SaveGame.load_into() >= 0 and ev.isDone, "เซฟหลังกด Debug โหลดกลับได้")

	# ---- เมนูพัก: เล่นต่อ = บันทึก · ปุ่มบันทึกเกม
	DialogScene.dialog_end() # บทพักหลังบทฝึกที่ลูปร้านเปิดเอง
	DayLoop._working = false
	SaveGame.clear()
	PauseMenu.open()
	PauseMenu._on_resume_pressed()
	_check(SaveGame.exists() and not get_tree().paused, "เมนูพัก กดเล่นต่อ → บันทึกให้")
	PauseMenu.open()
	_check(PauseMenu.save_now() and PauseMenu.get_node("%SaveButton").text.contains("บันทึกแล้ว"), "ปุ่มบันทึกเกม → บันทึกแล้ว ✓")
	PauseMenu.resume()

	# [0.2.0-G] ผลสิ้นเดือนเซฟ/โหลดได้
	GameState.missed_months = 1
	GameState.debt_streak = 1
	GameState.help_mode = true
	GameState.month_results.clear()
	GameState.month_results.append({ "m": 1, "profit": 1500, "reached": false, "by_kind": { &"fee": 1500 } })
	_check(SaveGame.save(), "บันทึกผลสิ้นเดือน")
	GameState.missed_months = 0
	GameState.debt_streak = 0
	GameState.help_mode = false
	GameState.month_results.clear()
	_check(SaveGame.load_into() >= 0 and GameState.missed_months == 1 and GameState.debt_streak == 1 and GameState.help_mode and GameState.month_results.size() == 1 and int(GameState.month_results[0].profit) == 1500, "โหลด → ผลสิ้นเดือน พลาดเป้า ค้างบิล โหมดช่วย ครบ")
	GameState.help_mode = false
	_check(not SaveGame.is_old_version(), "เซฟปัจจุบันไม่ใช่เวอร์ชันเก่า")
	# [0.2.0] เซฟตอนการ์ดสรุปเดือนยังค้าง → โหลดแล้วการ์ดกลับมา (เดิมหาย + บทเนื้อเรื่องไม่เล่น)
	DayLoop._pending_summary_week = 4
	DayLoop._last_month = GameState.month_results.back()
	DayLoop._last_bill = { "rent": 1500, "power": 260, "water": 100, "internet": 300, "debt": 0 }
	_check(SaveGame.save(), "บันทึกตอนการ์ดสรุปเดือนค้าง")
	DayLoop._pending_summary_week = 0
	DayLoop._last_month = { }
	DayLoop._last_bill = { }
	_check(SaveGame.load_into() >= 0 and DayLoop._pending_summary_week == 4 and int(DayLoop._last_month.get("profit", 0)) == 1500 and int(DayLoop._last_bill.get("rent", 0)) == 1500, "โหลด → การ์ดสรุปบท 4 + ข้อมูลเดือนกลับมา")
	_check(DayLoop._decide_card() == DayLoop.Card.WEEK_SUMMARY or DayLoop._working or Global.in_minigame or DialogScene.visible, "โหลดแล้วการ์ดที่ต้องขึ้น = สรุปบท")
	DayLoop._pending_summary_week = 0
	DayLoop._last_month = { }
	DayLoop._last_bill = { }
	# [0.3.0 ขั้น G · 0.4.0 ขั้น H] เซฟ VERSION 5–6 · เซฟ v4/v3 (0.2.5 กระดานงาน · ไม่มีชั้นวาง) ยังโหลดได้
	var ram_case: CustomerCase = load("res://Resources/Customers/lv2_teacher_ram.tres")
	DayLoop.shelf.add(ram_case, 2, 1)
	GameState.set_shelf_slots(4)
	# [0.4.0 ขั้น H] VERSION 5: อะไหล่จองให้เครื่อง (รหัสใบรับเครื่อง) · ราคาทุน · พัสดุออนไลน์ · ของชดใช้
	var bios_case: CustomerCase = load("res://Resources/Customers/lv5_teacher_bios.tres")
	var ob: RepairShelf.Order = DayLoop.shelf.add(bios_case, 2, 1)
	ob.replace_part = &"gpu_used"
	GameState.money = maxi(GameState.money, 2000)
	GameState.buy(load("res://Resources/Shop/cmos_cr2032.tres"), 1)
	DayLoop.assign_parts(false)
	GameState.order_online([[load("res://Resources/Shop/fan_cpu.tres"), 1]])
	var key_b := ob.key
	_check(SaveGame.save() and int(JSON.parse_string(SaveGame.read_text()).get("version", 0)) == SaveGame.VERSION, "บันทึกเป็น VERSION %d" % SaveGame.VERSION)
	# [0.9.7] ไฟล์เซฟเข้ารหัส
	_check(SaveGame.is_encrypted() and not FileAccess.get_file_as_string(SaveGame.PATH).contains("money"), "[0.9.7] ไฟล์เซฟเข้ารหัส (เปิดด้วย Notepad ไม่เห็นตัวเลข)")
	_check(SaveGame.plain_ok({ "version": 11 }, false) and not SaveGame.plain_ok({ "version": 12 }, false) and SaveGame.plain_ok({ "version": 12 }, true), "[0.9.7] เซฟข้อความ ≤ v11 รับ (ย้ายเซฟเก่า) · v12 ไม่เข้ารหัส = แก้มือ ไม่รับ (ยกเว้น editor)")
	var good := FileAccess.get_file_as_bytes(SaveGame.PATH)
	var bad := good.duplicate()
	bad[40] = bad[40] ^ 0x5A # ในเนื้อข้อมูล (หลังหัวไฟล์ 32 ไบต์) · ไบต์ท้ายสุดเป็น padding ไม่ถูกตรวจ
	var tf := FileAccess.open(SaveGame.PATH, FileAccess.WRITE)
	tf.store_buffer(bad)
	tf.close()
	_check(SaveGame.read_text() == "" and SaveGame.info().is_empty() and FileAccess.file_exists("user://save_broken.bin"), "[0.9.7] แก้ไบต์ในไฟล์เข้ารหัส → อ่านไม่ได้ (ไม่โหลดค่าที่ถูกแก้) · เก็บสำเนาไว้ save_broken.bin")
	tf = FileAccess.open(SaveGame.PATH, FileAccess.WRITE)
	tf.store_buffer(good)
	tf.close()
	_check(int(SaveGame.read_dict().get("version", 0)) == SaveGame.VERSION, "[0.9.7] คืนไฟล์เดิม → อ่านได้")
	DayLoop.shelf = RepairShelf.new(GameState.economy)
	GameState.shelf_slots = 2
	GameState.inventory.clear()
	GameState.pending_orders.clear()
	SaveGame.load_into()
	_check(DayLoop.shelf.orders.size() == 2 and DayLoop.shelf.orders[0].case == ram_case and DayLoop.shelf.slots == 4 and GameState.shelf_slots == 4, "โหลด → เครื่องบนชั้น + ชั้นวาง 4 ช่องครบ")
	var ob2: RepairShelf.Order = DayLoop.shelf.orders[1]
	_check(ob2.key == key_b and ob2.replace_part == &"gpu_used" and DayLoop.order_missing_parts(ob2).size() == 1 and GameState.reserved_index(key_b) >= 0 and int(GameState.inventory[GameState.reserved_index(key_b)].cost) == 30, "โหลด v5 → ถ่านยังจองให้เครื่องครู (ราคาทุน ฿30) · ยังรอการ์ดจอชดใช้")
	_check(GameState.pending_orders.size() == 1 and GameState.pending_count(&"fan_cpu") == 1, "โหลด v5 → พัสดุพัดลม CPU ยังรอส่ง")
	var o_new := DayLoop.shelf.add(ram_case, 3, 1)
	_check(o_new.key != key_b and o_new.key != DayLoop.shelf.orders[0].key, "รหัสใบรับเครื่องใหม่ไม่ซ้ำของเดิมหลังโหลด")
	DayLoop.shelf.orders.erase(o_new)
	DayLoop.shelf.orders.erase(ob2)
	GameState.inventory.clear()
	GameState.pending_orders.clear()
	_check(SaveGame.save(), "-")
	var v4: Dictionary = JSON.parse_string(SaveGame.read_text())
	v4["version"] = 4
	for k in v4:
		if v4[k] is Dictionary and (v4[k] as Dictionary).has("shelf"):
			var sh: Dictionary = v4[k]["shelf"]
			sh.erase("next_key")
			for od in sh.get("orders", []):
				(od as Dictionary).erase("key")
				(od as Dictionary).erase("replace_part")
		if v4[k] is Dictionary and (v4[k] as Dictionary).has("pending"):
			(v4[k] as Dictionary).erase("pending")
	var f4 := FileAccess.open(SaveGame.PATH, FileAccess.WRITE)
	f4.store_string(JSON.stringify(v4))
	f4.close()
	_check(not SaveGame.is_old_version() and SaveGame.load_into() >= 0 and DayLoop.shelf.orders.size() == 1 and DayLoop.shelf.orders[0].key != "", "เซฟ v4 (0.3.0) ยังโหลดได้ · ใบรับเครื่องเดิมได้รหัสใหม่")
	var v3: Dictionary = JSON.parse_string(SaveGame.read_text())
	v3["version"] = 3
	for k in v3:
		if v3[k] is Dictionary and (v3[k] as Dictionary).has("door"):
			var lp: Dictionary = v3[k]
			lp["board"] = [{ "case": "res://Resources/Customers/lv1_girl_wifi.tres", "due_shift": 4, "phone": false, "walkin": true }]
			lp.erase("door")
			lp.erase("appointments")
			lp.erase("accepted_today")
			lp.erase("shelf")
		if v3[k] is Dictionary and (v3[k] as Dictionary).has("shelf_slots"):
			(v3[k] as Dictionary).erase("shelf_slots")
	var f3 := FileAccess.open(SaveGame.PATH, FileAccess.WRITE)
	f3.store_string(JSON.stringify(v3))
	f3.close()
	_check(not SaveGame.is_old_version() and not SaveGame.info().is_empty(), "เซฟ v3 (0.2.5) ไม่นับเป็นเซฟเก่า · ปุ่มเล่นต่อใช้ได้")
	_check(SaveGame.load_into() >= 0 and DayLoop.door_queue.size() == 1 and (DayLoop.door_queue[0].case as CustomerCase).resource_path.ends_with("lv1_girl_wifi.tres") and DayLoop.shelf.orders.is_empty() and GameState.shelf_slots == GameState.economy.shelf_slots_start and DayLoop.shelf.slots == GameState.shelf_slots, "โหลด v3 → กระดานงานกลายเป็นคนยืนหน้าประตู · ชั้นวางว่าง %d ช่อง" % GameState.shelf_slots)
	# เซฟเวอร์ชัน 1 (0.1.x) → โหลดไม่ได้ · เมนูบอกให้เริ่มใหม่
	var old := FileAccess.open(SaveGame.PATH, FileAccess.WRITE)
	old.store_string(JSON.stringify({ "version": 2, "game": { "shift": 3, "money": 99 } })) # [0.2.5] เซฟ v2 (บทละสัปดาห์) ก็เก่าแล้ว
	old.close()
	_check(SaveGame.is_old_version() and SaveGame.info().is_empty(), "เซฟ v1 → is_old_version() · info ว่าง")
	var start2: Control = load("res://Scene/Start_Scene.tscn").instantiate()
	add_child(start2)
	await get_tree().process_frame
	var cont2: Button = start2.get_node("Menu/Continue_Button")
	_check(cont2.visible and cont2.disabled and cont2.text.contains("เวอร์ชันเก่า"), "เมนู: %s (กดไม่ได้)" % cont2.text)
	start2.queue_free()

	# คืนเซฟเดิมของผู้เล่น
	if backup != "":
		var f := FileAccess.open(SaveGame.PATH, FileAccess.WRITE)
		f.store_string(backup)
	print("T DONE fails=", fails)
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
	print("T ", "PASS " if ok else "FAIL ", what)
