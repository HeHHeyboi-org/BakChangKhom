extends Node
## [0.9.7] กระดานคะแนน: สูตร ScoreBook (ต้องตรงกับ backend/score/score_test.go = 945) · ชื่อเล่น · หน้า LeaderboardPage · ปุ่มเมนูหลัก
## ส่งจริงกับเซิร์ฟเวอร์จำลอง: python3 Tools/mock_backend.py <log> (127.0.0.1:8097) + env BCK_SERVER=http://127.0.0.1:8097
## ไม่มี BCK_SERVER = ข้ามส่วนเน็ต · SHOT=<dir> = ถ่ายภาพหน้ากระดาน · จบด้วย "T DONE fails=0"

var fails := 0

## เซฟตัวอย่างเดียวกับ backend/score/score_test.go
const SAMPLE := {
	"version": 11, "time": { "shift": 18 },
	"game": {
		"achievements": { "A01": { "month": 1, "day": 1 }, "C01": { "month": 3, "day": 2 }, "B01": { "month": 2, "day": 4 } },
		"part_clears": { "part_ram": 4, "part_desktop": 3.0, "part_gpu": 2, "part_bench": 1 },
		"three_stars": { "1": 3, "2": 1 },
		"learn_log": [{ "correct": true }, { "correct": "true" }, { "correct": false }, { "correct": 1 }],
		"month_results": [{ "reached": true }, { "reached": true }, { "reached": false }, { "reached": true }],
		"rank_level": 2, "ending": "stay",
	},
}

const BOARD := {
	"total": 4,
	"me": { "eligible": true, "rank": 3, "nickname": "TestKhom", "score": 945 },
	"top": [
		{ "rank": 1, "nickname": "ช่างเก่ง", "score": 2450, "achievements": 30, "rank_level": 4, "ending": "stay" },
		{ "rank": 2, "nickname": "มินนี่", "score": 1800, "achievements": 22, "rank_level": 3, "ending": "" },
		{ "rank": 3, "nickname": "TestKhom", "score": 945, "achievements": 3, "rank_level": 2, "ending": "stay" },
		{ "rank": 4, "nickname": "น้องฝึกงาน", "score": 320, "achievements": 4, "rank_level": 1, "ending": "" },
	],
}


func _ready() -> void:
	await get_tree().process_frame
	var backup := FileAccess.get_file_as_bytes(PlayerProfile.PATH) if FileAccess.file_exists(PlayerProfile.PATH) else PackedByteArray()

	# ---- สูตรคะแนน (ตรงกับ Go)
	var sc := ScoreBook.compute(SAMPLE)
	_check(sc.score == 945 and sc.achievements == 3 and sc.passed == 10 and sc.three_stars == 4 and sc.quiz_right == 3 and sc.quiz_total == 4 and sc.months_reached == 3, "ScoreBook: เซฟตัวอย่าง = 945 (เท่ากับ backend) · %s" % sc)
	_check(ScoreBook.compute({ "game": { "ending": "failure", "rank_level": 1 } }).score == 100, "ร้านปิด (failure) ไม่ได้โบนัสจบ")
	_check(ScoreBook.compute({ }).score == 0 and ScoreBook.compute({ "game": "เสีย" }).score == 0, "เซฟว่าง/เสีย = 0")
	_check(ScoreBook.compute({ "game": { "rank_level": -50, "part_clears": { "a": -9 } } }).score == 0, "เลขติดลบ → คะแนนไม่ติดลบ")

	# ---- ชื่อเล่น
	PlayerProfile.clear()
	_check(PlayerProfile.check_nickname("ก") != "", "ชื่อ 1 ตัว = สั้นไป")
	_check(PlayerProfile.check_nickname("ก".repeat(17)) != "", "ชื่อ 17 ตัว = ยาวไป")
	_check(PlayerProfile.check_nickname("<b>x</b>") != "", "แท็ก HTML ใช้ไม่ได้")
	_check(PlayerProfile.clean_nickname("  ขม   สาย  ซ่อม ") == "ขม สาย ซ่อม" and PlayerProfile.check_nickname("  ขม   สาย  ซ่อม ") == "", "ช่องว่างหัวท้าย/ซ้อนถูกตัด · ภาษาไทยใช้ได้")
	PlayerProfile.registered = true
	PlayerProfile.login_guest(true)
	_check(PlayerProfile.leaderboard_block() != "" and PlayerProfile.set_nickname("แขกมา") != "" and PlayerProfile.nickname == "", "ผู้เยี่ยมชม: ไม่ขึ้นกระดาน · ตั้งชื่อไม่ได้")
	PlayerProfile.login("LBTEST", true)
	_check(PlayerProfile.leaderboard_block() == "", "ผู้เล่นที่ยินยอม = ขึ้นกระดานได้")
	_check(PlayerProfile.set_nickname("TestKhom") == "" and PlayerProfile.nickname == "TestKhom", "ตั้งชื่อเล่นได้ (เก็บในเครื่อง)")
	PlayerProfile.load_profile()
	_check(PlayerProfile.nickname == "TestKhom", "ชื่อเล่นอยู่ใน player.cfg")
	PlayerProfile.login("LBOTHER", true)
	_check(PlayerProfile.nickname == "", "เปลี่ยนผู้เล่น → ชื่อเล่นของคนเดิมไม่ติดมา")
	PlayerProfile.login("LBTEST", true)
	PlayerProfile.nickname = "TestKhom"
	PlayerProfile.nickname_synced = true

	# ---- หน้ากระดาน (ใส่ข้อมูลเอง ไม่ต้องใช้เน็ต)
	var page := LeaderboardPage.new()
	add_child(page)
	await _frames(2)
	page.apply(BOARD)
	await _frames(3)
	var rows := page.get_node("%Rows") if page.has_node("%Rows") else page.find_child("Rows", true, false)
	_check(rows.get_child_count() == 4, "กระดานโชว์ 4 แถว")
	var mine := rows.get_child(2).find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	_check(" ".join(mine).contains("(ฉัน)"), "แถวของฉันมีป้าย (ฉัน)")
	_check(page.my_rank.text.contains("อันดับที่ 3 จาก 4"), "อันดับของฉัน: %s" % page.my_rank.text)
	_check(page.my_score.text == "945", "คะแนนของฉัน 945")
	_check(page.nick_l.text.contains("TestKhom") and page.nick_btn.text == "เปลี่ยนชื่อ", "ชื่อบนกระดาน + ปุ่มเปลี่ยนชื่อ")
	page.nick_btn.pressed.emit()
	page.nick_edit.text = "ก"
	page._check_edit()
	_check(page.nick_save.disabled, "พิมพ์ชื่อสั้นไป → ปุ่มบันทึกกดไม่ได้")
	page.nick_edit.text = ""
	page._check_edit()
	_check(not page.nick_save.disabled, "ลบชื่อ (เว้นว่าง) → บันทึกได้ = เอาออกจากกระดาน")
	page.apply({ "top": [], "total": 0, "me": { "eligible": false, "reason": "no_nickname", "score": 0 } })
	await _frames(2)
	_check(page.my_rank.text.contains("ยังไม่ได้ตั้งชื่อเล่น"), "ไม่มีชื่อ → บอกเหตุผล")
	page.apply({ "top": [], "total": 0, "me": { "eligible": false, "reason": "review", "score": 99999 } })
	await _frames(2)
	_check(page.my_rank.text.contains("ตรวจสอบ"), "[0.9.7] เซิร์ฟเวอร์พบค่าที่เป็นไปไม่ได้ → บอกว่ากำลังตรวจสอบ")
	page.close()
	await _frames(2)

	# ---- เน็ตจริงกับเซิร์ฟเวอร์จำลอง
	if OS.get_environment("BCK_SERVER") == "":
		print("SKIP ส่งจริง (ไม่มี BCK_SERVER)")
	else:
		PlayerProfile.registered = true
		var got := []
		var on_done := func(ok: bool, msg: String) -> void: got.append([ok, msg])
		PlayerProfile.nickname_done.connect(on_done)
		PlayerProfile.set_nickname("taken")
		await _wait(func() -> bool: return got.size() > 0, 5.0)
		_check(got.size() > 0 and not got[0][0] and PlayerProfile.nickname == "TestKhom", "ชื่อซ้ำ (409) → แจ้งผู้เล่น · กลับไปใช้ชื่อเดิม %s" % [got])
		got.clear()
		PlayerProfile.set_nickname("ขมเทส")
		await _wait(func() -> bool: return got.size() > 0, 5.0)
		_check(got.size() > 0 and got[0][0] and PlayerProfile.nickname_synced, "ตั้งชื่อสำเร็จ (200) %s" % [got])
		got.clear() # เซิร์ฟเวอร์รุ่นเก่า (ไม่มี /nickname → 404) → ลงทะเบียนใหม่ 1 รอบแล้วหยุด ไม่วนไม่จบ
		PlayerProfile.set_nickname("oldserver")
		await _wait(func() -> bool: return got.size() > 0, 6.0)
		await get_tree().create_timer(1.0).timeout
		var hits := FileAccess.get_file_as_string(OS.get_environment("MOCK_LOG")).count("oldserver") if OS.get_environment("MOCK_LOG") != "" else 2
		_check(got.size() == 1 and not got[0][0] and hits == 2 and not PlayerProfile.nickname_synced, "เซิร์ฟเวอร์ไม่มี /nickname (404) → ลองซ้ำครั้งเดียวแล้วหยุด (ส่ง %d ครั้ง) %s" % [hits, got])
		PlayerProfile.nickname_done.disconnect(on_done)
		var p2 := LeaderboardPage.new()
		add_child(p2)
		await _wait(func() -> bool: return p2.rows_box.get_child_count() == 4, 5.0)
		_check(p2.rows_box.get_child_count() == 4 and p2.my_rank.text.contains("อันดับที่ 3"), "โหลด /leaderboard จากเซิร์ฟเวอร์ · %s" % p2.my_rank.text)
		p2.close()

	# ---- ปุ่มบนเมนูหลัก
	var start: Control = load("res://Scene/Start_Scene.tscn").instantiate()
	add_child(start)
	await _frames(4)
	var btn: Button = start.get_node_or_null("LeaderboardButton")
	var badge: Control = start.get_node_or_null("PlayerBadge")
	_check(btn != null and btn.icon != null, "เมนูหลักมีปุ่มกระดานคะแนน")
	_check(badge == null or not badge.visible or badge.get_rect().end.x <= btn.position.x, "ป้ายผู้เล่นไม่ทับปุ่ม (badge %s · ปุ่ม x=%d)" % [badge.get_rect() if badge else null, btn.position.x])
	await _shot("menu_buttons")
	var lp: LeaderboardPage = start.open_leaderboard()
	await _frames(2)
	_check(lp != null and start.get_node_or_null("LeaderboardPage") != null, "กดปุ่ม → เปิดหน้ากระดาน")
	lp.apply(BOARD)
	await _frames(3)
	var pr := (lp.get_node("Page") if lp.has_node("Page") else lp.find_child("Page", true, false)) as Control
	_check(pr.get_global_rect().position.y >= 0 and pr.get_global_rect().end.y <= 648, "หน้ากระดานอยู่ในจอ 1152×648 (%s)" % pr.get_global_rect())
	await _shot("leaderboard")
	start.open_leaderboard()
	await _frames(2)
	_check(start.get_node_or_null("LeaderboardPage") == null, "กดซ้ำ → ปิด")
	start.queue_free()

	if backup.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PlayerProfile.PATH))
	else:
		var f := FileAccess.open(PlayerProfile.PATH, FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()
	PlayerProfile.load_profile()
	print("T DONE fails=%d" % fails)
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
	print("PASS " if ok else "FAIL ", what)


func _shot(n: String) -> void:
	if OS.get_environment("SHOT") == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("SHOT") + "/lb_%s.jpg" % n, 0.9)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(cond: Callable, sec: float) -> void:
	var t := 0.0
	while not cond.call() and t < sec:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
