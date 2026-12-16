extends Node
## [0.9.6] OnlineLog: register → /log (คิว · ชุดละ ≤50) → /save · ไม่ยินยอม = ไม่ส่ง
## ต้องมีเซิร์ฟเวอร์จำลอง: python3 srv.py <log> (127.0.0.1:8097) แล้วรันด้วย env BCK_SERVER=http://127.0.0.1:8097
## ไม่มี BCK_SERVER = ทดสอบเฉพาะส่วนคิว (ไม่ยิงจริง) · จบด้วย "T DONE fails=0"

var fails := 0


func _ready() -> void:
	await get_tree().process_frame
	var backup := FileAccess.get_file_as_bytes(PlayerProfile.PATH) if FileAccess.file_exists(PlayerProfile.PATH) else PackedByteArray()
	OnlineLog.allow_in_tests = true
	OnlineLog.queue.clear()
	PlayerProfile.clear()
	Playlog.append("session.csv", ["kind"], ["x"])
	_check(OnlineLog.queue.is_empty(), "ยังไม่มีผู้เล่น → ไม่เข้าคิว")
	PlayerProfile.login("S77", false)
	Playlog.append("session.csv", ["kind"], ["x"])
	_check(OnlineLog.queue.is_empty(), "ไม่ยินยอม → ไม่เข้าคิว")
	PlayerProfile.registered = true # กันยิง /register ระหว่างตั้งค่า
	PlayerProfile.login("S77", true)
	for i in 60:
		Playlog.append("repair.csv", ["part", "score"], ["part_ram", i])
	var rep := OnlineLog.queue.filter(func(r: Dictionary) -> bool: return r.file == "repair")
	_check(rep.size() == 60 and rep[0].data.score == 0 and OnlineLog.queue.size() > OnlineLog.MAX_BATCH, "ยินยอม → แถว repair 60 แถวเข้าคิว (file · data ตามคอลัมน์) + แถว login")
	var srv := OS.get_environment("BCK_SERVER")
	if srv == "":
		print("SKIP ส่งจริง (ไม่มี BCK_SERVER)")
	else:
		PlayerProfile.registered = false
		PlayerProfile.register()
		await _wait(func() -> bool: return PlayerProfile.registered, 5.0)
		_check(PlayerProfile.registered, "/register ผ่าน")
		await _wait(func() -> bool: return OnlineLog.queue.is_empty(), 6.0)
		_check(OnlineLog.queue.is_empty(), "ส่ง /log เป็นชุด (≤ 50) ต่อกันจนคิวว่าง")
		OnlineLog._save_t = OnlineLog.SAVE_EVERY
		OnlineLog.push_save({ "version": 11, "saved_at": "2026-12-07T16:00:00", "game": { "money": 1 }, "time": { "shift": 18 } })
		_check(String(OnlineLog.pending_save.saved_at).length() > 19, "saved_at เติมโซนเวลา (%s)" % OnlineLog.pending_save.saved_at)
		OnlineLog.flush()
		await _wait(func() -> bool: return OnlineLog.pending_save.is_empty(), 5.0)
		_check(OnlineLog.pending_save.is_empty(), "/save ส่งแล้ว")
		# [0.9.8] สถานะออนไลน์
		OnlineLog.last_ping_code = 0
		_check(OnlineLog.heartbeat(true), "ส่ง /heartbeat ได้")
		await _wait(func() -> bool: return OnlineLog.last_ping_code != 0, 5.0)
		_check(OnlineLog.last_ping_code >= 200 and OnlineLog.last_ping_code < 300, "/heartbeat ตอบ 2xx (%d)" % OnlineLog.last_ping_code)
	OnlineLog.queue.clear()
	OnlineLog._store()
	OnlineLog.allow_in_tests = false
	PlayerProfile.clear()
	if backup.size() > 0:
		var f := FileAccess.open(PlayerProfile.PATH, FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()
		PlayerProfile.load_profile()
	print("T DONE fails=%d" % fails)
	get_tree().quit()


func _wait(cond: Callable, sec: float) -> void:
	var t := 0.0
	while t < sec and not cond.call():
		await get_tree().create_timer(0.1).timeout
		t += 0.1


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
	print("PASS " if ok else "FAIL ", what)
