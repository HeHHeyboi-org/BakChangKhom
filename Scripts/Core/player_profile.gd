extends Node
## [0.9.6] ผู้เล่นที่เข้าเกม (หน้าเข้าเกม LoginPanel) — autoload `PlayerProfile` · ดู Docs/PLAN_0_9_6.md ข้อ 2 · Docs/BACKEND_0_9_6.md
## - user_id = รหัสที่เกมสร้างให้ตอนสมัคร ("BCK-" + 5 ตัว · new_user_code) · หรือรหัสที่มีอยู่แล้ว (เช่น S01 ที่ทีมแจก) · หรือ "G-XXXXXX" ถ้าเล่นแบบผู้เยี่ยมชม · ไม่มีรหัสผ่าน · ตัวพิมพ์เล็ก/ใหญ่ถือว่าเหมือนกัน
## - player_id = UUID v4 ที่เกมสร้างเอง (backend `POST /register` รับเฉพาะ UUID) · user_id เดิมบนเครื่องเดิม = player_id เดิม
## - consent = ยินยอมส่งข้อมูลการเล่นไป backend · ไม่ยินยอม = เก็บในเครื่องอย่างเดียว ไม่เรียก backend
## - เก็บใน user://player.cfg · SERVER_URL ว่าง = ยังไม่ส่งอะไรออกนอกเครื่อง (ใส่หลังขึ้นโฮสต์ https แล้ว)

signal changed
## [0.9.7] ผลการตั้งชื่อเล่นกับ backend · ok = บันทึกแล้ว · msg = ข้อความบอกผู้เล่น (ชื่อซ้ำ ฯลฯ)
signal nickname_done(ok: bool, msg: String)

const PATH := "user://player.cfg"
## URL ของ backend (ไม่มี / ท้าย) เช่น "https://bck-xxxx.onrender.com" · ว่าง = ปิดการส่ง · เครื่องทีมตั้งชั่วคราวได้ด้วย env BCK_SERVER
const SERVER_URL := "https://bakchangkhom.onrender.com" ## [0.9.6] Render + MongoDB Atlas · Docs/DEPLOY_0_9_6.md
const ID_MIN := 2
const ID_MAX := 20
const CODE_PREFIX := "BCK-"
const CODE_LEN := 5
const CODE_CHARS := "23456789ABCDEFGHJKMNPQRSTUVWXYZ" ## ไม่มี 0 O 1 I L (อ่าน/จดผิดง่าย)
## [0.9.7] ชื่อเล่นบนกระดานคะแนน · ตรงกับ backend crud/players.go nicknameMin/Max + CleanNickname
const NICK_MIN := 2
const NICK_MAX := 16

var user_id := ""
var player_id := ""
var guest := false
var consent := true
## [0.9.6] โหมดนักพัฒนา (เมนูดีบัก F1 · ปุ่มข้าม phase F2) — เปิดได้เฉพาะ 2 dev ด้วยรหัสนักพัฒนา (เก็บแค่ค่าแฮช)
## รันจาก Godot editor (มี feature "editor") = เปิดเสมอ · เกมที่ export แล้ว = ต้องพิมพ์รหัสในหน้าเข้าเกม → "มีรหัสผู้เล่นแล้ว"
## เพิ่ม dev: sha256("bck-dev:" + รหัส) ใส่ใน DEV_HASHES · รหัสจริงห้ามใส่ในรีโป
const DEV_SALT := "bck-dev:"
const DEV_HASHES := {
	"ddc8a256e741f54f4a422461c54ec9cbc366cdb4574fa8c973d1a2534aacabf7": "PANANG",
	"b3eed79147cb04c5a43540cc44073721f7fe8e4f5cf1a8c36f6f0486b5abd9c5": "HEHHEY",
}
var dev_hash := "" ## แฮชรหัสนักพัฒนาที่ปลดล็อกบนเครื่องนี้ ("" = ไม่ใช่ dev)
var registered := false ## backend ตอบรับ /register แล้ว (ส่งครั้งเดียวต่อ player_id)
var generated := false ## user_id นี้เกมสุ่มให้ (สมัครใหม่) → ถ้า backend บอกว่ารหัสซ้ำ (409) สุ่มใหม่ได้
var nickname := "" ## [0.9.7] ชื่อบนกระดานคะแนน ("" = ไม่ขึ้นกระดาน) · ผู้เยี่ยมชมตั้งไม่ได้
var nickname_synced := true ## ส่งชื่อเล่นล่าสุดถึง backend แล้ว (false = ส่งใหม่หลัง /register สำเร็จ)
var _nick_http: HTTPRequest
var _nick_retry := false ## ได้ 404 แล้วลงทะเบียนใหม่ไปแล้ว 1 รอบ (กันวนไม่จบกับเซิร์ฟเวอร์รุ่นเก่าที่ไม่มี /nickname)
var _nick_prev := "" ## ชื่อที่ backend มีอยู่ก่อนเปลี่ยน (ชื่อใหม่ซ้ำ 409 → กลับไปใช้ชื่อนี้)
var _nick_re := RegEx.create_from_string("^[\\p{L}\\p{M}\\p{N} _.\\-]+$")
var _known := { } ## user_id → player_id ที่เคยใช้บนเครื่องนี้
var _http: HTTPRequest
var _reg_for := "" ## [0.9.7] player_id ที่ส่ง /register ไป (คำตอบมาถึงหลังเปลี่ยนผู้เล่น = ทิ้ง ไม่ให้ไปทับคนใหม่)
var _id_re := RegEx.create_from_string("^[\\p{L}\\p{M}\\p{N}_.\\-]+$")


func _ready() -> void:
	load_profile()
	if has_profile() and not registered:
		register.call_deferred()


func is_dev() -> bool:
	return OS.has_feature("editor") or DEV_HASHES.has(dev_hash)


## ชื่อ dev ที่ปลดล็อก ("" = ไม่ได้ปลดล็อกด้วยรหัส)
func dev_name() -> String:
	return String(DEV_HASHES.get(dev_hash, ""))


static func dev_hash_of(code: String) -> String:
	return (DEV_SALT + code.strip_edges().to_upper()).sha256_text()


## พิมพ์รหัสนักพัฒนา → ปลดล็อกบนเครื่องนี้ · คืน true ถ้ารหัสถูก
func unlock_dev(code: String) -> bool:
	var h := dev_hash_of(code)
	if not DEV_HASHES.has(h):
		return false
	dev_hash = h
	save_profile()
	Playlog.append("login.csv", ["user_id", "player_id", "guest", "consent", "platform"], ["DEV:" + dev_name(), player_id, guest, consent, platform()])
	changed.emit()
	return true


func lock_dev() -> void:
	dev_hash = ""
	save_profile()
	changed.emit()


func has_profile() -> bool:
	return player_id != "" and user_id != ""


## ชื่อที่โชว์บนเมนูหลัก
func display_name() -> String:
	return (("ผู้เยี่ยมชม " + user_id) if guest else user_id) + (" · DEV" if dev_name() != "" else "")


## ตรวจรหัสที่พิมพ์ · คืน "" = ใช้ได้ · ไม่งั้นคืนข้อความบอกผู้เล่น
func check_id(raw: String) -> String:
	var s := clean_id(raw)
	if s.length() < ID_MIN:
		return "พิมพ์อย่างน้อย %d ตัวอักษร" % ID_MIN
	if s.length() > ID_MAX:
		return "ยาวได้ไม่เกิน %d ตัวอักษร" % ID_MAX
	if _id_re.search(s) == null:
		return "ใช้ได้แค่ตัวอักษร ตัวเลข และ _ - ."
	if s.to_upper().begins_with("G-"):
		return "รหัสที่ขึ้นต้นด้วย G- ใช้สำหรับผู้เยี่ยมชม"
	return ""


static func clean_id(raw: String) -> String:
	return raw.strip_edges().replace(" ", "").to_upper()


## รหัสสมัครใหม่ เช่น BCK-7K2Q9 (31^5 ≈ 28 ล้านแบบ · backend ควรตั้ง unique index ที่ user_id แล้วตอบ 409 ถ้าซ้ำ)
static func new_user_code() -> String:
	var b := Crypto.new().generate_random_bytes(CODE_LEN)
	var s := CODE_PREFIX
	for i in CODE_LEN:
		s += CODE_CHARS[b[i] % CODE_CHARS.length()]
	return s


## สมัครผู้เล่นใหม่ → คืนรหัสที่สร้าง (ให้ผู้เล่นจดไว้)
func register_new(agree: bool) -> String:
	var code := new_user_code()
	while _known.has(code):
		code = new_user_code()
	_set_user(code, false, agree, true)
	return code


## เข้าเกมด้วยรหัสที่พิมพ์ · คืน false ถ้ารหัสใช้ไม่ได้
func login(raw: String, agree: bool) -> bool:
	if check_id(raw) != "":
		return false
	_set_user(clean_id(raw), false, agree, false)
	return true


## เล่นแบบผู้เยี่ยมชม · ถ้าตอนนี้เป็นผู้เยี่ยมชมอยู่แล้วใช้รหัสเดิม
func login_guest(agree: bool) -> void:
	var gid := user_id if guest and user_id != "" else ""
	if gid == "":
		for k in _known:
			if String(k).begins_with("G-"):
				gid = String(k)
				break
	if gid == "":
		gid = "G-" + new_uuid().replace("-", "").substr(0, 6).to_upper()
	_set_user(gid, true, agree, false)


func _set_user(uid: String, is_guest: bool, agree: bool, is_new: bool) -> void:
	var same := uid == user_id and player_id != ""
	user_id = uid
	guest = is_guest
	if not same:
		nickname = "" # [0.9.7] ชื่อเล่นเป็นของคนเดิม (คนใหม่ตั้งเองในหน้ากระดาน)
		nickname_synced = true
		player_id = String(_known.get(uid, ""))
		if player_id == "":
			player_id = new_uuid()
		registered = false
	if agree != consent:
		registered = false # เปลี่ยนการยินยอม → แจ้ง backend ใหม่ (ยินยอมเพิ่ม)
	consent = agree
	if not same:
		generated = is_new
	_known[uid] = player_id
	save_profile()
	Playlog.append("login.csv", ["user_id", "player_id", "guest", "consent", "platform"], [user_id, player_id, guest, consent, platform()])
	changed.emit()
	register()


## ล้างผู้เล่นปัจจุบัน (ใช้ในเทสต์) · ไม่ลบรายชื่อที่เคยใช้
func clear() -> void:
	nickname = ""
	nickname_synced = true
	user_id = ""
	player_id = ""
	guest = false
	consent = true
	registered = false
	generated = false
	save_profile()
	changed.emit()


func load_profile() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) != OK:
		return
	user_id = String(c.get_value("player", "user_id", ""))
	player_id = String(c.get_value("player", "player_id", ""))
	guest = bool(c.get_value("player", "guest", false))
	consent = bool(c.get_value("player", "consent", true))
	registered = bool(c.get_value("player", "registered", false))
	generated = bool(c.get_value("player", "generated", false))
	dev_hash = String(c.get_value("player", "dev", ""))
	_known = c.get_value("player", "known", { })
	nickname = String(c.get_value("player", "nickname", ""))
	nickname_synced = bool(c.get_value("player", "nickname_synced", true))


func save_profile() -> void:
	var c := ConfigFile.new()
	c.set_value("player", "user_id", user_id)
	c.set_value("player", "player_id", player_id)
	c.set_value("player", "guest", guest)
	c.set_value("player", "consent", consent)
	c.set_value("player", "registered", registered)
	c.set_value("player", "generated", generated)
	c.set_value("player", "dev", dev_hash)
	c.set_value("player", "known", _known)
	c.set_value("player", "nickname", nickname)
	c.set_value("player", "nickname_synced", nickname_synced)
	c.save(PATH)


## แพลตฟอร์มตามที่ backend รับ (web · windows · linux · mac)
static func platform() -> String:
	match OS.get_name():
		"Web":
			return "web"
		"Windows":
			return "windows"
		"macOS":
			return "mac"
	return "linux"


## UUID v4 จากตัวสุ่มของระบบ (Godot ไม่มีฟังก์ชันสร้าง UUID ให้)
static func new_uuid() -> String:
	var b := Crypto.new().generate_random_bytes(16)
	b[6] = (b[6] & 0x0f) | 0x40
	b[8] = (b[8] & 0x3f) | 0x80
	var h := b.hex_encode()
	return "%s-%s-%s-%s-%s" % [h.substr(0, 8), h.substr(8, 4), h.substr(12, 4), h.substr(16, 4), h.substr(20, 12)]


func server_url() -> String:
	var env := OS.get_environment("BCK_SERVER") if not OS.has_feature("web") else ""
	if env == "" and _in_test_scene():
		return "" # [0.9.6] ฉากเทสต์ไม่ยิงเซิร์ฟเวอร์จริง (ตั้ง BCK_SERVER ถ้าจะเทสต์กับเซิร์ฟเวอร์ในเครื่อง)
	return (env if env != "" else SERVER_URL).trim_suffix("/")


func _in_test_scene() -> bool:
	var cs := get_tree().current_scene if is_inside_tree() else null
	return cs != null and cs.scene_file_path.begins_with("res://Test/")


## body ของ POST /register (backend: crud/players_dto.go RegisterReqBody)
func register_body() -> Dictionary:
	return {
		"player_id": player_id,
		"user_id": user_id,
		"generated": generated,
		"dev": dev_name() != "", # [0.9.6] แอดมินกรองข้อมูล dev ออกได้
		"guest": guest,
		"consent": consent,
	}


## แจ้ง backend ว่ามีผู้เล่นนี้ · ไม่ยินยอม / ไม่มี URL / อยู่ในเทสต์ = ไม่ส่ง · ส่งไม่สำเร็จ = ลองใหม่ตอนเปิดเกมครั้งหน้า · ไม่เด้งเตือนผู้เล่น
func register() -> void:
	if not has_profile() or not consent or registered or server_url() == "" or _http != null:
		return
	_http = HTTPRequest.new()
	_http.timeout = 20.0
	add_child(_http)
	_http.request_completed.connect(_on_register_done)
	_reg_for = player_id
	var err := _http.request(server_url() + "/register", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(register_body()))
	if err != OK:
		_drop_http()


## ข้อตกลงกับ backend (Docs/BACKEND_0_9_6.md ข้อ 3):
## 201 = ผู้เล่นใหม่ · 200 = user_id นี้มีอยู่แล้ว (เข้าจากเครื่องอื่น) → body มี player_id เดิม เกมใช้ตามนั้น
## 409 = generated และ user_id ซ้ำ → สุ่มรหัสใหม่
func _on_register_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_drop_http()
	if _reg_for != player_id: # [0.9.7] เปลี่ยนผู้เล่นระหว่างรอ → คำตอบนี้เป็นของคนก่อน · ลงทะเบียนคนปัจจุบันใหม่
		register.call_deferred()
		return
	if result != HTTPRequest.RESULT_SUCCESS:
		return
	if code == 409 and generated: # รหัสที่สุ่มให้ชนกับคนอื่น → สุ่มใหม่ (player_id เดิม) แล้วส่งอีกรอบ
		_known.erase(user_id)
		user_id = new_user_code()
		_known[user_id] = player_id
		save_profile()
		changed.emit()
		register.call_deferred()
		return
	if code in [200, 201, 409]:
		var d: Variant = JSON.parse_string(body.get_string_from_utf8())
		if d is Dictionary and String(d.get("player_id", "")).length() == 36 and String(d.player_id) != player_id:
			player_id = String(d.player_id) # รหัสเดียวกัน = คนเดียวกันทุกเครื่อง
			_known[user_id] = player_id
			changed.emit()
		registered = true
		save_profile()
		var ol = get_node_or_null(^"/root/OnlineLog")
		if ol:
			ol.flush.call_deferred() # [0.9.6] ลงทะเบียนเสร็จ → ส่งคิวที่ค้าง
		if not nickname_synced:
			sync_nickname.call_deferred() # [0.9.7] ตั้งชื่อเล่นไว้ตอนยังไม่ได้ลงทะเบียน → ส่งตอนนี้


func _drop_http() -> void:
	if _http:
		_http.queue_free()
		_http = null


# ---------------------------------------------------------------- [0.9.7] ชื่อเล่น (กระดานคะแนน)


## ตัดช่องว่างหัวท้าย · ช่องว่างติดกันเหลือ 1 (เหมือน backend CleanNickname)
static func clean_nickname(raw: String) -> String:
	var parts := raw.strip_edges().split(" ", false)
	return " ".join(parts)


## ตรวจชื่อเล่น · "" = ใช้ได้ · ไม่งั้นคืนข้อความบอกผู้เล่น
func check_nickname(raw: String) -> String:
	var s := clean_nickname(raw)
	if s.length() < NICK_MIN:
		return "พิมพ์อย่างน้อย %d ตัวอักษร" % NICK_MIN
	if s.length() > NICK_MAX:
		return "ยาวได้ไม่เกิน %d ตัวอักษร" % NICK_MAX
	if _nick_re.search(s) == null:
		return "ใช้ได้แค่ตัวอักษร ตัวเลข ช่องว่าง และ _ - ."
	return ""


## ขึ้นกระดานได้ไหม · "" = ได้ · ไม่งั้นคืนเหตุผล
func leaderboard_block() -> String:
	if not has_profile():
		return "ยังไม่ได้เข้าเกม"
	if guest:
		return "ผู้เยี่ยมชมไม่ขึ้นกระดานคะแนน · กด \"เปลี่ยน\" แล้วสมัครผู้เล่นเพื่อร่วมจัดอันดับ"
	if not consent:
		return "ปิดการส่งข้อมูลการเล่นอยู่ จึงไม่ขึ้นกระดานคะแนน"
	if dev_name() != "":
		return "เครื่องนักพัฒนาไม่ขึ้นกระดานคะแนน"
	return ""


## ตั้งชื่อเล่น ("" = เอาออกจากกระดาน) · คืนข้อความผิด ("" = รับแล้ว กำลังส่ง) · ผลจริงมาทาง nickname_done
func set_nickname(raw: String) -> String:
	var s := clean_nickname(raw)
	if s != "":
		var bad := check_nickname(s)
		if bad != "":
			return bad
	if guest:
		return "ผู้เยี่ยมชมตั้งชื่อเล่นไม่ได้"
	if nickname_synced:
		_nick_prev = nickname
	nickname = s
	nickname_synced = false
	save_profile()
	changed.emit()
	sync_nickname()
	return ""


## ส่งชื่อเล่นไป backend · ยังไม่ได้ลงทะเบียน = รอส่งหลัง /register สำเร็จ
func sync_nickname() -> void:
	if nickname_synced or guest or not consent or server_url() == "" or _nick_http != null:
		if server_url() == "" and not nickname_synced:
			nickname_done.emit(false, "ยังไม่ได้ต่อเซิร์ฟเวอร์ · บันทึกชื่อไว้ในเครื่องก่อน")
		return
	if not registered:
		register()
		return
	_nick_http = HTTPRequest.new()
	_nick_http.timeout = 20.0
	add_child(_nick_http)
	_nick_http.request_completed.connect(_on_nickname_done)
	var err := _nick_http.request(server_url() + "/nickname/" + player_id, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify({ "nickname": nickname }))
	if err != OK:
		_nick_http.queue_free()
		_nick_http = null
		nickname_done.emit(false, "ส่งชื่อไม่สำเร็จ ลองใหม่อีกครั้ง")


## 200 = บันทึกแล้ว · 409 = มีคนใช้ชื่อนี้แล้ว · 404 = backend ยังไม่รู้จักผู้เล่น → ลงทะเบียนใหม่แล้วส่งอีกรอบ
func _on_nickname_done(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_nick_http.queue_free()
	_nick_http = null
	if result != HTTPRequest.RESULT_SUCCESS:
		nickname_done.emit(false, "ต่อเซิร์ฟเวอร์ไม่ได้ · จะลองส่งชื่อใหม่ครั้งหน้า")
		return
	match code:
		200:
			_nick_retry = false
			nickname_synced = true
			save_profile()
			nickname_done.emit(true, "บันทึกชื่อเล่นแล้ว" if nickname != "" else "เอาชื่อออกจากกระดานแล้ว")
		409:
			nickname = _nick_prev
			nickname_synced = true
			save_profile()
			changed.emit()
			nickname_done.emit(false, "มีคนใช้ชื่อนี้แล้ว ลองชื่ออื่น")
		404:
			if _nick_retry: # ลงทะเบียนใหม่แล้วยัง 404 = เซิร์ฟเวอร์ยังไม่มี /nickname → หยุด ส่งใหม่ตอนเปิดเกมครั้งหน้า
				_nick_retry = false
				nickname_done.emit(false, "เซิร์ฟเวอร์ยังไม่รองรับชื่อเล่น · บันทึกไว้ในเครื่องก่อน")
				return
			_nick_retry = true
			registered = false
			save_profile()
			register()
		_:
			nickname_done.emit(false, "ตั้งชื่อไม่สำเร็จ (รหัส %d)" % code)
