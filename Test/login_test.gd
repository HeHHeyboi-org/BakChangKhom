extends Node
## [0.9.6] หน้าเข้าเกม + PlayerProfile — เปิด Test/login_test.tscn → F6 → Output ต้องจบด้วย "T DONE fails=0"
## (เทสต์นี้ล้างผู้เล่นใน user://player.cfg ของโปรเจกต์ แล้วคืนค่าเดิมตอนจบ)

var fails := 0


func _ready() -> void:
	await get_tree().process_frame
	var backup := FileAccess.get_file_as_bytes(PlayerProfile.PATH) if FileAccess.file_exists(PlayerProfile.PATH) else PackedByteArray()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PlayerProfile.PATH))
	PlayerProfile._known = { }
	PlayerProfile.clear()

	# ---- UUID / ตรวจรหัส
	var u := PlayerProfile.new_uuid()
	_check(RegEx.create_from_string("^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$").search(u) != null and u != PlayerProfile.new_uuid(), "UUID v4 ถูกรูปแบบ และไม่ซ้ำ (%s)" % u)
	_check(PlayerProfile.check_id("S01") == "" and PlayerProfile.check_id("  ขม_01 ") == "" and PlayerProfile.check_id("นิก") == "", "รหัส S01 · ขม_01 (มีช่องว่างหัวท้าย) · ภาษาไทย ใช้ได้")
	_check(PlayerProfile.check_id("a") != "" and PlayerProfile.check_id("x".repeat(21)) != "" and PlayerProfile.check_id("a@b") != "" and PlayerProfile.check_id("g-123") != "", "สั้นไป · ยาวไป · อักขระแปลก · ขึ้นต้น G- = ใช้ไม่ได้")
	_check(PlayerProfile.platform() in ["web", "windows", "linux", "mac"], "platform ตรงที่ backend รับ")

	# ---- เมนูหลัก: ยังไม่มีผู้เล่น → ไม่มีป้าย · เปิดหน้าเข้าเกม
	var start: Control = load("res://Scene/Start_Scene.tscn").instantiate()
	add_child(start)
	await _frames(3)
	var badge: Control = start.get_node("PlayerBadge")
	_check(not badge.visible and start.get_node_or_null("LoginPanel") == null, "ไม่มีผู้เล่น → ซ่อนป้าย · เทสต์ไม่เปิดหน้าเข้าเกมเอง")
	var lp: LoginPanel = start.open_login()
	await _frames(3)
	_check(lp.cancel_btn == null and lp.view == &"choose" and lp.consent_box.button_pressed and lp.new_btn.has_focus(), "หน้าเข้าเกมครั้งแรก: หน้าเลือก · ไม่มีปุ่มยกเลิก · ยินยอมติ๊กไว้ · โฟกัสปุ่มสมัคร")
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	lp._unhandled_input(esc)
	_check(is_instance_valid(lp) and lp.view == &"choose", "ครั้งแรกกด Esc ปิดไม่ได้ (ต้องเลือก)")
	await _shot("choose")
	lp.policy_link.pressed.emit()
	await _frames(2)
	_check(lp.view == &"policy" and (lp.find_child("PolicyText", true, false) as Label).text.contains("ข้อมูลที่ไม่เก็บ"), "ลิงก์นโยบาย → หน้านโยบาย (อ่านจาก Assets/Text/privacy_th.txt)")
	await _shot("policy")
	(lp.find_child("PolicyBack", true, false) as Button).pressed.emit()
	_check(lp.view == &"choose", "กลับจากนโยบาย → หน้าเลือก")

	# ---- สมัครใหม่ → เกมสร้างรหัส
	lp.new_btn.pressed.emit()
	await _frames(3)
	var code := lp.code_label.text
	_check(lp.view == &"code" and RegEx.create_from_string("^BCK-[2-9A-HJKMNP-Z]{5}$").search(code) != null and PlayerProfile.user_id == code and not PlayerProfile.guest and PlayerProfile.generated, "สมัครใหม่ → รหัส %s โชว์ให้จด · เป็นผู้เล่นปัจจุบัน" % code)
	_check(badge.visible and (badge.find_child("PlayerName", true, false) as Label).text.contains(code), "ป้ายมุมขวาบนโชว์รหัสใหม่")
	await _shot("code")
	lp.copy_btn.pressed.emit()
	_check(lp.copy_btn.text.contains("แล้ว"), "ปุ่มคัดลอก → เปลี่ยนข้อความ")
	lp.start_btn.pressed.emit()
	await _frames(2)
	_check(not is_instance_valid(lp), "เริ่มเล่น → ปิดหน้า")
	await _shot("menu_badge")
	var new_pid := PlayerProfile.player_id

	# ---- มีรหัสแล้ว (รหัสที่ทีมแจก)
	lp = start.open_login(true)
	await _frames(2)
	lp.have_btn.pressed.emit()
	await _frames(2)
	_check(lp.view == &"have" and lp.id_edit.text == code and lp.id_edit.has_focus(), "มีรหัสแล้ว → ช่องพิมพ์ เติมรหัสเดิมให้")
	lp.id_edit.text = "a@"
	lp._refresh()
	_check(lp.enter_btn.disabled and lp.hint.text.contains("ตัวอักษร"), "รหัสผิด → ปุ่มกดไม่ได้ + บอกเหตุผล (%s)" % lp.hint.text)
	await _shot("bad")
	lp.id_edit.text = " s01 "
	lp._refresh()
	_check(not lp.enter_btn.disabled and lp.hint.text.begins_with("✓"), "รหัสถูก → ปุ่มกดได้")
	await _shot("have")
	lp.id_edit.text_submitted.emit(lp.id_edit.text) # กด Enter
	await _frames(2)
	var pid := PlayerProfile.player_id
	_check(PlayerProfile.user_id == "S01" and not PlayerProfile.generated and pid.length() == 36 and pid != new_pid and not is_instance_valid(lp), "Enter → เข้าเป็น S01 (พิมพ์เล็กก็ได้) · player_id ของ S01 เอง · หน้าปิด")
	PlayerProfile.login(code.to_lower(), true)
	_check(PlayerProfile.player_id == new_pid and not PlayerProfile.generated, "พิมพ์รหัสที่สมัครไว้ (ตัวเล็ก) → ผู้เล่นเดิม (ถือว่ารหัสมีอยู่แล้ว ไม่สุ่มใหม่)")
	PlayerProfile.login("S01", true)
	var c := ConfigFile.new()
	_check(c.load(PlayerProfile.PATH) == OK and c.get_value("player", "user_id") == "S01" and c.get_value("player", "player_id") == pid, "บันทึกลง user://player.cfg")
	var body := PlayerProfile.register_body()
	_check(body.player_id == pid and body.user_id == "S01" and body.generated == false and body.consent == true and body.guest == false and not body.has("platform") and not body.has("version"), "body /register ครบ (player_id · user_id · generated · guest · consent · ไม่มี platform/version ส่งไปกับ /log แทน)")
	_check(FileAccess.get_file_as_string("user://playlog/login.csv").contains("S01"), "บันทึก login.csv")
	# backend ตอบ 200 + player_id เดิมของรหัสนี้ (เข้าจากเครื่องอื่น) → ใช้ตาม
	var other := PlayerProfile.new_uuid()
	# [0.9.7] คำตอบของคนก่อน (เปลี่ยนผู้เล่นระหว่างรอ) → ทิ้ง ไม่ทับ player_id คนปัจจุบัน
	PlayerProfile._reg_for = PlayerProfile.new_uuid()
	PlayerProfile._on_register_done(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), JSON.stringify({ "msg": "ok", "player_id": other }).to_utf8_buffer())
	_check(PlayerProfile.player_id == pid and not PlayerProfile.registered, "คำตอบ /register ของผู้เล่นก่อนหน้า → ไม่เอามาใช้กับคนปัจจุบัน")
	PlayerProfile._reg_for = PlayerProfile.player_id # จำลองว่าส่ง /register ของคนนี้ไป
	PlayerProfile._on_register_done(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), JSON.stringify({ "msg": "ok", "player_id": other }).to_utf8_buffer())
	_check(PlayerProfile.player_id == other and PlayerProfile.registered, "backend ตอบ player_id เดิมของรหัสนี้ → เกมใช้ตาม (คนเดียวกันทุกเครื่อง)")
	pid = other
	PlayerProfile._http = HTTPRequest.new() # กันยิงจริงตอนสุ่มใหม่
	PlayerProfile.registered = false
	PlayerProfile.register_new(true)
	var gen := PlayerProfile.user_id
	PlayerProfile._reg_for = PlayerProfile.player_id
	PlayerProfile._on_register_done(HTTPRequest.RESULT_SUCCESS, 409, PackedStringArray(), PackedByteArray())
	_check(PlayerProfile.user_id != gen and PlayerProfile.user_id.begins_with("BCK-") and not PlayerProfile.registered, "รหัสที่สุ่มชนกับคนอื่น (409) → สุ่มใหม่")
	PlayerProfile.login("S01", true)

	# ---- เปิดใหม่ (จำลองปิด/เปิดเกม)
	PlayerProfile.user_id = ""
	PlayerProfile.player_id = ""
	PlayerProfile.load_profile()
	_check(PlayerProfile.user_id == "S01" and PlayerProfile.player_id == pid, "เปิดเกมใหม่ → จำผู้เล่นเดิม")

	# ---- เปลี่ยนเป็นผู้เยี่ยมชม (ไม่ยินยอม) แล้วกลับมา S01
	(badge.find_child("ChangePlayer", true, false) as Button).pressed.emit()
	await _frames(2)
	lp = start.get_node("LoginPanel")
	_check(lp.cancel_btn != null and lp.view == &"choose" and lp.id_edit.text == "S01", "ปุ่มเปลี่ยน → หน้าเลือกมีปุ่มยกเลิก · ช่องรหัสเติมรหัสเดิม")
	await _shot("change")
	lp.consent_box.button_pressed = false
	await _shot("no_consent")
	lp.guest_btn.pressed.emit()
	await _frames(2)
	var gid := PlayerProfile.user_id
	_check(gid.begins_with("G-") and gid.length() == 8 and PlayerProfile.guest and not PlayerProfile.consent and PlayerProfile.player_id != pid, "ผู้เยี่ยมชม → G-XXXXXX · player_id ใหม่ · ไม่ยินยอม (%s)" % gid)
	_check((badge.find_child("PlayerName", true, false) as Label).text.contains("ผู้เยี่ยมชม"), "ป้ายโชว์ผู้เยี่ยมชม")
	PlayerProfile.login_guest(true)
	_check(PlayerProfile.user_id == gid, "กดผู้เยี่ยมชมซ้ำ → รหัสเดิม")
	PlayerProfile.login("S01", true)
	_check(PlayerProfile.player_id == pid, "กลับมาใช้ S01 บนเครื่องเดิม → player_id เดิม")
	lp = start.open_login(true)
	await _frames(2)
	lp.cancel_btn.pressed.emit()
	await _frames(2)
	_check(not is_instance_valid(lp) and PlayerProfile.user_id == "S01", "ยกเลิก → ไม่เปลี่ยนผู้เล่น")

	# ---- [0.9.6] โหมดนักพัฒนา: รหัสผิดเปิดไม่ได้ · เก็บแค่แฮช · editor = dev เสมอ
	_check(not PlayerProfile.unlock_dev("DEV-XXXX-XXXX-XXXX") and PlayerProfile.dev_name() == "", "รหัสนักพัฒนาผิด → ไม่เปิด")
	_check(PlayerProfile.DEV_HASHES.size() == 2 and not FileAccess.get_file_as_string("res://Scripts/Core/player_profile.gd").contains("DEV-B3WN"), "dev 2 คน · ในโค้ดมีแต่แฮช ไม่มีรหัสจริง")
	_check(PlayerProfile.is_dev() == OS.has_feature("editor"), "รันจาก editor = dev")
	PlayerProfile.dev_hash = PlayerProfile.DEV_HASHES.keys()[0]
	_check(PlayerProfile.dev_name() == "PANANG" and PlayerProfile.display_name().ends_with("DEV") and PlayerProfile.register_body().dev == true, "ปลดล็อกแล้ว → ชื่อ dev · ป้าย DEV · แจ้ง backend dev=true")
	PlayerProfile.lock_dev()
	_check(PlayerProfile.dev_name() == "" and PlayerProfile.register_body().dev == false, "ปิดโหมดนักพัฒนา")

	# ---- ไม่มี URL / ไม่ยินยอม = ไม่ส่งอะไรออก
	PlayerProfile.registered = false
	PlayerProfile.register()
	_check(PlayerProfile._http == null or PlayerProfile.server_url() != "", "ยังไม่ตั้ง SERVER_URL → ไม่ยิง /register")

	start.queue_free()
	PlayerProfile.clear()
	if backup.size() > 0:
		var f := FileAccess.open(PlayerProfile.PATH, FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()
		PlayerProfile.load_profile()
	print("T DONE fails=%d" % fails)
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	if ok:
		print("PASS ", what)
	else:
		fails += 1
		print("FAIL ", what)


func _shot(n: String) -> void:
	if OS.get_environment("SHOT") == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("SHOT") + "/login_%s.jpg" % n, 0.85)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
