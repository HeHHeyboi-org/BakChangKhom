class_name PlaceBook
extends RefCounted
## [0.9.8 f · ผู้ใช้ 16 ธ.ค.] สถานที่ในหมู่บ้าน + ใครอยู่ที่ไหนตอนนี้ (แผนที่โชว์หน้า · ฉากสถานที่โชว์ตัว)
## บ้านยาย · หน้าบ้าน · ร้าน = รั้วเดียวกัน · ที่เพิ่ม: โรงเรียน · วัด · ลานกิจกรรม (ศาลา) · ท่ารถไปเมือง = การ์ดเมืองเดิม
## อีเวนต์ที่ผูกกับสถานที่ = DayLoop.EVENT_PLACE

const NAMES := {
	SceneRouter.HOME: "บ้านยาย", SceneRouter.ROOM: "ร้านช่างขม", SceneRouter.VILLAGE: "หน้าบ้าน", SceneRouter.MARKET: "ตลาด",
	SceneRouter.CITY: "ท่ารถ · ไปเมือง", SceneRouter.SCHOOL: "โรงเรียน", SceneRouter.TEMPLE: "วัด", SceneRouter.SALA: "ลานกิจกรรม",
}

## พูดตอนกดที่ตัว NPC ในฉากสถานที่ (หนึ่งบรรทัด)
const LINES := {
	&"yai": "มาทำบุญตอนเช้า ใจมันสบายนะลูก",
	&"teacher": "เด็ก ๆ ชอบคาบคอมกันมาก แต่เครื่องเก่าเหลือเกิน",
	&"director": "งบซื้อคอมใหม่ยังไม่มา ต้องฝากร้านขมช่วยดูไปก่อนนะ",
	&"headman": "ลานนี้ใช้ประชุมหมู่บ้าน ใครมีเรื่องอะไรก็มาคุยกันที่นี่",
	&"amnuay": "วันนี้ตลาดคึกคักดี ลุงแวะซื้อของแล้วจะไปนั่งเล่นที่ลาน",
	&"min": "ร้านชำแม่ฉันอยู่ทางนี้เอง ว่าง ๆ แวะมานะพี่ขม",
	&"fai": "พี่ขม หนูส่งการบ้านออนไลน์ทันแล้วนะ",
	&"bew": "พี่ขมเล่นเกมเก่งไหม มาแข่งกันมั้ย",
	&"tonkla": "หลังเลิกเรียนพวกเรามาเตะบอลที่ลานกัน",
	&"praew": "หนูอยากเรียนทำคลิปลงเน็ตค่ะ",
	&"phum": "ชมรมคอมจะทำโปรเจกต์ส่งประกวดครับ",
	&"fern": "หนูดูแลเว็บของชมรมค่ะ",
	&"oat": "ผมชอบแกะเครื่องดูข้างในครับ",
	&"namwan": "หนูอยากเป็นช่างคอมเหมือนพี่ขมค่ะ",
}

## [0.9.8 f] ที่อยู่ประจำ (จดลงสมุดลูกค้าเมื่อไปคุยที่สถานที่แล้ว — habit_known)
const HABITS := {
	&"yai": "ไปวัดตอนเช้าก่อน 10 โมง · สวดมนต์เย็นที่วัด 1 ทุ่ม–2 ทุ่ม · นอกนั้นอยู่บ้าน",
	&"teacher": "อยู่โรงเรียนถึง 5 โมงเย็น",
	&"director": "อยู่โรงเรียน (ห้องธุรการ) ถึง 5 โมงเย็น",
	&"headman": "อยู่ลานกิจกรรมถึง 2 ทุ่มครึ่ง",
	&"amnuay": "เช้าเดินตลาด · บ่ายถึง 2 ทุ่มนั่งเล่นที่ลานกิจกรรม",
	&"min": "ช่วยแม่ขายของที่ตลาดจนตลาดวาย (1 ทุ่มครึ่ง)",
}
const HABIT_STUDENT := "เปิดเทอมอยู่โรงเรียน · เลิกเรียน/ปิดเทอมไปเล่นที่ลานกิจกรรมถึง 1 ทุ่ม"


static func habit_of(n: CustomerNPC) -> String:
	if n == null:
		return ""
	if n.is_student():
		return HABIT_STUDENT
	return HABITS.get(n.id, "")


static func habit_known(id: StringName) -> bool:
	return bool(GameState.story_flags.get("habit_%s" % id, false))


## คุยกันที่สถานที่แล้ว → จดที่อยู่ประจำ (คืน true = เพิ่งรู้ครั้งแรก)
static func learn_habit(n: CustomerNPC) -> bool:
	if n == null or habit_of(n) == "" or habit_known(n.id):
		return false
	GameState.story_flags["habit_%s" % n.id] = true
	return true


## คนที่อยู่ข้างนอกหมู่บ้าน (ไม่โผล่บนแผนที่หมู่บ้าน)
const AWAY := [&"coworker", &"boss"]


## คนนี้อยู่ที่ไหนตอนนี้ (-1 = ไม่อยู่ในหมู่บ้าน/ยังไม่ปลด)
static func place_of(n: CustomerNPC, minute: int, month: int, chapter: int) -> int:
	if n == null or n.is_group() or AWAY.has(n.id) or not n.unlocked_in(chapter):
		return -1
	# [0.9.8 i · ผู้ใช้ 17 ธ.ค.] เย็นวันแรก (FirstEvening): 3 คนที่มาทักอยู่หน้าบ้าน · ยายอยู่บ้าน · มิ้นช่วยแม่ที่ตลาด · คนอื่นกลับบ้านแล้ว
	#   (นาฬิกายังเป็นเช้าวันแรก ห้ามใช้ตารางปกติ ไม่งั้นลุงอำนวยโผล่ทั้งตลาดและหน้าบ้าน)
	if FirstEvening.active:
		for v in FirstEvening.VILLAGERS:
			if v.id == n.id:
				return SceneRouter.VILLAGE
		match n.id:
			&"yai":
				return SceneRouter.HOME
			&"min":
				return SceneRouter.MARKET
		return -1
	var dl = Engine.get_main_loop().root.get_node_or_null(^"DayLoop") if Engine.get_main_loop() else null
	var shop_on: bool = dl != null and (not dl.has_method(&"_loop_active") or dl._loop_active())
	# [0.9.8 i · ผู้ใช้ 17 ธ.ค. "อยากให้อยู่จริง ๆ"] ระหว่างเควสต์หลัก (บทสอน) ร้านยังไม่มีลูกค้า · คิวหน้าร้าน: คนแรกยืนในร้าน (StageProps) · ที่เหลือรอหน้าบ้าน
	var fc = dl.get(&"forced_case") if dl else null
	if shop_on and fc is CustomerCase and (fc as CustomerCase).customer == n.char_key:
		return SceneRouter.ROOM # งานเนื้อเรื่องวันนี้ ยืนในร้าน
	if shop_on and dl.get(&"door_queue") != null:
		var pos := 1 if fc is CustomerCase else 0 # มีงานเนื้อเรื่องอยู่ = คิวหน้าร้านรอข้างนอกทั้งหมด
		for j in dl.door_queue:
			if not j.has("case") or bool(j.get("phone", false)):
				continue
			if (j["case"] as CustomerCase).customer == n.char_key:
				return SceneRouter.ROOM if pos == 0 else SceneRouter.VILLAGE
			pos += 1
	# [0.9.8 f] ตอนเย็น/ค่ำ (หลังปิดร้าน) คนส่วนใหญ่กลับบ้าน — เด็กเล่นที่ลานถึง 19:00 · ยายสวดมนต์เย็นที่วัด 19:00–20:00
	if n.is_student():
		var econ: EconomyConfig = GameState.economy if GameState.economy else null
		var brk: bool = econ != null and econ.school_break_months.has(month)
		var after: int = econ.school_after_minute if econ else 960
		if minute >= 19 * 60:
			return -1
		return SceneRouter.SALA if brk or minute >= after else SceneRouter.SCHOOL
	match n.id:
		&"yai":
			if not shop_on:
				return SceneRouter.HOME # บทสอนช่วงแรก: ยายรออยู่บ้าน (ฉากบ้านมียายเสมอ)
			if minute < 10 * 60 or (minute >= 19 * 60 and minute < 20 * 60):
				return SceneRouter.TEMPLE
			return SceneRouter.HOME
		&"teacher", &"director":
			return SceneRouter.SCHOOL if minute < 17 * 60 else -1
		&"headman":
			return SceneRouter.SALA if minute < 20 * 60 + 30 else -1
		&"amnuay":
			if minute < 12 * 60:
				return SceneRouter.MARKET
			return SceneRouter.SALA if minute < 20 * 60 else -1
		&"min":
			return SceneRouter.MARKET if minute < 19 * 60 + 30 else -1
	return -1


## คนที่อยู่ที่ place ตอนนี้
static func who_at(place: int) -> Array[CustomerNPC]:
	var out: Array[CustomerNPC] = []
	var em = Engine.get_main_loop().root.get_node_or_null(^"EventManager") if Engine.get_main_loop() else null
	var ts: TimeSystem = em.time_system if em else null
	var minute := ts.current_minute if ts else 9 * 60
	var month := ts.month() if ts else 1
	var chapter := ts.chapter() if ts else 1
	for n in NpcBook.all():
		if place_of(n, minute, month, chapter) == place:
			out.append(n)
	return out


static func line_of(n: CustomerNPC) -> String:
	return LINES.get(n.id, "สวัสดีขม")
