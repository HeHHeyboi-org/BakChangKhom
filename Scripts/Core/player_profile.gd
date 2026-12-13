extends Node
## [0.9.6] ผู้เล่นที่เข้าเกม (หน้าเข้าเกม LoginPanel) — autoload `PlayerProfile` · ดู Docs/PLAN_0_9_6.md ข้อ 2 · Docs/BACKEND_0_9_6.md
## - user_id = รหัสที่เกมสร้างให้ตอนสมัคร ("BCK-" + 5 ตัว · new_user_code) · หรือรหัสที่มีอยู่แล้ว (เช่น S01 ที่ทีมแจก) · หรือ "G-XXXXXX" ถ้าเล่นแบบผู้เยี่ยมชม · ไม่มีรหัสผ่าน · ตัวพิมพ์เล็ก/ใหญ่ถือว่าเหมือนกัน
## - player_id = UUID v4 ที่เกมสร้างเอง (backend `POST /register` รับเฉพาะ UUID) · user_id เดิมบนเครื่องเดิม = player_id เดิม
## - consent = ยินยอมส่งข้อมูลการเล่นไป backend · ไม่ยินยอม = เก็บในเครื่องอย่างเดียว ไม่เรียก backend
## - เก็บใน user://player.cfg · SERVER_URL ว่าง = ยังไม่ส่งอะไรออกนอกเครื่อง (ใส่หลังขึ้นโฮสต์ https แล้ว)

signal changed

const PATH := "user://player.cfg"
## URL ของ backend (ไม่มี / ท้าย) เช่น "https://bck-xxxx.onrender.com" · ว่าง = ปิดการส่ง · เครื่องทีมตั้งชั่วคราวได้ด้วย env BCK_SERVER
const SERVER_URL := "https://bakchangkhom.onrender.com" ## [0.9.6] Render + MongoDB Atlas · Docs/DEPLOY_0_9_6.md
const ID_MIN := 2
const ID_MAX := 20
const CODE_PREFIX := "BCK-"
const CODE_LEN := 5
const CODE_CHARS := "23456789ABCDEFGHJKMNPQRSTUVWXYZ" ## ไม่มี 0 O 1 I L (อ่าน/จดผิดง่าย)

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
var _known := { } ## user_id → player_id ที่เคยใช้บนเครื่องนี้
var _http: HTTPRequest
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
	var err := _http.request(server_url() + "/register", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(register_body()))
	if err != OK:
		_drop_http()


## ข้อตกลงกับ backend (Docs/BACKEND_0_9_6.md ข้อ 3):
## 201 = ผู้เล่นใหม่ · 200 = user_id นี้มีอยู่แล้ว (เข้าจากเครื่องอื่น) → body มี player_id เดิม เกมใช้ตามนั้น
## 409 = generated และ user_id ซ้ำ → สุ่มรหัสใหม่
func _on_register_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_drop_http()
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


func _drop_http() -> void:
	if _http:
		_http.queue_free()
		_http = null
