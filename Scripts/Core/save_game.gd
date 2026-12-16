class_name SaveGame extends RefCounted
## บันทึกเกมอัตโนมัติ (ไฟล์เดียว user://save.json) · [Claude 10 ต.ค. 2569]
## เก็บ: เงิน/XP/ชื่อเสียง/ดาวต่อระดับ (GameState) · กะ + ชม.งาน (TimeSystem) · กระดานงาน + สถานะเดโม (DayLoop)
##       ขั้นเควสต์หลัก (EventManager) · ฉากที่อยู่ (SceneRouter)
## บันทึกเมื่อ: เปลี่ยนฉาก · เริ่มกะใหม่ · ส่งงานลูกค้าเสร็จ · กลับเมนูหลัก (DayLoop.autosave)
## โหลด: ปุ่ม "เล่นต่อ" ในเมนูหลัก · เริ่มเกมใหม่ = ลบเซฟเดิม

const PATH := "user://save.json"
## [0.2.0-G] 2 = เวลาแบบสัปดาห์ + ledger + ผลสิ้นเดือน · เซฟ 1 (0.1.x) ใช้ไม่ได้ → เมนูบอกให้เริ่มใหม่
## [0.2.5] 3 = 1 บท = 1 เดือน (48 วัน) — เซฟ v2 (1 บท = 1 สัปดาห์ · 36 วัน) เลขกะ/บทไม่ตรงกัน → ให้เริ่มใหม่
## [0.3.0] VERSION 4 = หน้าประตู (door · appointments · accepted_today) · ชั้นวาง (shelf · shelf_slots) · ลูกค้ามารับ (door[].pickup)
## [0.4.0] VERSION 5 = อะไหล่ผูกกับงาน: ราคาทุนในคลัง (items[].cost) · พัสดุออนไลน์ (inventory.pending) · ใบรับเครื่องมีรหัส/ของชดใช้ (shelf.orders[].key · replace_part) · สต็อกตลาดรอบ 2 สัปดาห์ (inventory.week = รอบ)
## [0.5.0] VERSION 6 = ลูกค้าประจำ: ความสนิท · ประวัติเครื่อง · มาร้านล่าสุด · เรื่องส่วนตัวที่ฟังแล้ว (game.npc)
## [0.6.0] VERSION 7 = งานกลางเก็บเป็น { path · npc · device } (door · appointments · shelf.orders[].case) · helper_used_today
## [0.7.0] VERSION 8 = seed รายวัน (run_seed) · ความจำกันซ้ำ · อีเวนต์ (event_state · event_log · อีเวนต์วันนี้/การ์ด/ไฟดับ) · ร้านลดราคา + บัญชีดำ · ใบประกาศ (achievements · ach_stats)
## [0.8.0] VERSION 9 = ของขวัญสิ้นปี (gifts_received) · ตัวเลือกบทต้นเดือน/ทางแยกอยู่ใน story_flags (มีแล้ว)
## [0.9.0] VERSION 10 = เวลาเล่นสะสม (playtime_sec)
## [0.9.5] VERSION 11 = เมือง (game.city · GameState.CITY_DEFAULT)
## [0.9.7] VERSION 12 = ไฟล์เซฟเข้ารหัส (กันแก้คะแนนด้วย Notepad) · เซฟข้อความเดิม (≤ 11) โหลดได้ครั้งเดียวแล้วบันทึกเป็นแบบเข้ารหัส
##         ไฟล์ข้อความที่อ้างว่าเป็น v12 ขึ้นไป = ถูกแก้มือ → ไม่รับ (ยกเว้นรันจาก editor/เทสต์) · Docs/ANTICHEAT_0_9_7.md
const VERSION := 12
const LAST_PLAIN_VERSION := 11
## รหัสเข้ารหัสไฟล์เซฟ — ฝังในเกม จึงไม่ใช่ความลับจริง (คนแกะไฟล์เกมได้ก็หาเจอ) · กันคนทั่วไปเปิดไฟล์แก้ตัวเลข · ตรวจจริงอยู่ที่ backend
const SAVE_PASS := "bck-save:ร้านบักช่างขม:2570"
## เซฟเก่าที่ยังโหลดได้ (v3 = 0.2.5: กระดานงาน "board" → แปลงเป็นคนยืนหน้าประตู · ไม่มีชั้นวาง = ชั้นว่าง)
const MIN_VERSION := 3
## เทสต์อื่น (ซีนใน res://Test/) ไม่บันทึกทับเซฟของผู้เล่น · save_test ตั้งเป็น true
static var allow_in_tests := false


static func exists() -> bool:
	return FileAccess.file_exists(PATH)


static func clear() -> void:
	if exists():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


## ข้อมูลย่อสำหรับปุ่มเล่นต่อ { shift, money, rank } · ไม่มีเซฟ = {}
## [0.2.0-G] มีเซฟแต่เป็นเวอร์ชันเก่า (โหลดไม่ได้)
static func is_old_version() -> bool:
	if not exists():
		return false
	var d = JSON.parse_string(read_text())
	return d is Dictionary and not _version_ok(d)


## Dictionary ที่มี StringName/ค่าแปลก → ค่าธรรมดาสำหรับ JSON
static func _plain(v: Variant) -> Variant:
	if v is Dictionary:
		var out := { }
		for k in v:
			out[String(k)] = _plain(v[k])
		return out
	if v is StringName:
		return String(v)
	return v


static func info() -> Dictionary:
	var d := _read()
	if d.is_empty():
		return { }
	return { "shift": int(d.get("time", { }).get("shift", 1)), "money": int(d.get("game", { }).get("money", 0)) }



static func save() -> bool:
	var cur := (Engine.get_main_loop() as SceneTree).current_scene
	if not allow_in_tests and cur and cur.scene_file_path.begins_with("res://Test/"):
		return false
	var ts: TimeSystem = EventManager.time_system
	var ev = EventManager.eventMap.get(EventManager.EventID.MAIN)
	# [0.3.0] หน้าประตู (คิว · นัด · โควตา · ลูกค้ามารับ) + ชั้นวาง — VERSION 4
	var door := []
	for j in DayLoop.door_queue:
		var c: CustomerCase = j.get("case")
		var ref: Variant = CustomerCase.to_ref(c) # [0.6.0] งานกลาง = { path · npc · device }
		if ref is Dictionary or String(ref) != "":
			var d := { "case": ref, "phone": bool(j.get("phone", false)), "appointed": bool(j.get("appointed", false)), "free": bool(j.get("free", false)), "waited": int(j.get("waited", 0)) }
			if DayLoop.is_pickup(j): # [0.3.0 ขั้น E] ลูกค้ามารับเครื่อง (ใบรับเครื่องที่ปิดแล้ว + ค่าที่คิดไว้ตอนมาถึง)
				var p: Dictionary = j["pickup"]
				d["pickup"] = { "order": (p["order"] as RepairShelf.Order).to_dict(), "late": p["late"], "mult": p["mult"], "sat_delta": p["sat_delta"], "on_time": p["on_time"] }
			door.append(d)
	var appts := []
	for a in DayLoop.appointments:
		var c: CustomerCase = a.get("case")
		var aref: Variant = CustomerCase.to_ref(c)
		if aref is Dictionary or String(aref) != "":
			appts.append({ "case": aref, "free": bool(a.get("free", false)) })
	var stars := { }
	for k in GameState.level_stars:
		stars[str(k)] = GameState.level_stars[k]
	var clears := { }
	for k in GameState.part_clears:
		clears[String(k)] = GameState.part_clears[k]
	var d := {
		"version": VERSION,
		"saved_at": Time.get_datetime_string_from_system(),
		"game": {
			"money": GameState.money, "xp": GameState.xp, "reputation": GameState.reputation,
			"satisfaction": Array(GameState.satisfaction_history), "part_clears": clears, "story_flags": GameState.story_flags,
			"level_stars": stars, "debt": GameState.debt, "village_fund": GameState.village_fund, "ending": String(GameState.ending),
			"month_results": GameState.month_results.map(func(r: Dictionary) -> Dictionary: return _plain(r)), # [0.2.0-G]
			"missed_months": GameState.missed_months, "debt_streak": GameState.debt_streak, "shop_closed": GameState.shop_closed, "help_mode": GameState.help_mode,
			"ledger": GameState.ledger.map(func(e: Dictionary) -> Dictionary: return { "ch": e.ch, "day": e.day, "kind": String(e.kind), "amount": e.amount, "note": e.note }), # [0.2.0-C]
			"npc": _npc_save(), # [0.5.0]
			"rank_level": GameState.rank_level, "learn_log": GameState.learn_log, # [0.5.0 ขั้น F–G]
			"scenario_log": GameState.scenario_log, "request_log": GameState.request_log, "group_fair": GameState.group_fair_count, # [0.6.0]
			"run_seed": GameState.run_seed, # [0.7.0]
			"event_state": GameState.event_state, "event_log": GameState.event_log, "seller_blacklist": GameState.seller_blacklist,
			"achievements": GameState.achievements, "ach_stats": GameState.ach_stats, "ach_pinned": GameState.ach_pinned, "gifts_received": GameState.gifts_received,
			"playtime_sec": roundi(GameState.playtime_sec), # [0.9.0]
			"city": GameState.city.duplicate(true), # [0.9.5]
			"exam_attempts": _keys_str(GameState.exam_attempts), "exam_day": GameState.exam_last_shift,
			"perks": _keys_str(GameState.perks), "three_stars": _keys_str(GameState.level_three_stars), # [0.5.0 ขั้น I–J]
		},
		"time": { "shift": ts.shift if ts else 1, "worked": ts.worked_minutes_month if ts else 0 },
		"loop": {
			"door": door, "appointments": appts, "accepted_today": DayLoop.accepted_today, "helper_used": DayLoop.helper_used_today, # [0.6.0]
			"shelf": DayLoop.shelf.to_save() if DayLoop.shelf else { }, "vendor": DayLoop.vendor, "ot_this_week": DayLoop.ot_this_week, "parts_seen": DayLoop._parts_seen.keys().map(func(k): return String(k)),
			"break_done": DayLoop._break_done, "demo_over": DayLoop.demo_over, "demo_ack": DayLoop._demo_ack,
			"week_start_money": DayLoop.week_start_money, "force_active": DayLoop.force_active,
			# [0.2.0] การ์ดสรุปบท/เดือนที่ยังไม่ได้กด (บันทึกอัตโนมัติตอนเริ่มกะใหม่เกิดก่อนผู้เล่นกด "ไปต่อ")
			"pending_summary": DayLoop._pending_summary_week, "summary_month_end": not DayLoop._last_month.is_empty(),
			"last_bill": _plain(DayLoop._last_bill),
			# [0.2.5] ลูกค้าทยอยมา
			"waves": DayLoop.visitor_waves.duplicate(true), "visitors_today": DayLoop.visitors_today, "visitors_arrived": DayLoop.visitors_arrived,
			# [0.7.0 ขั้น A] ความจำกันซ้ำ (งาน · สถานการณ์ · คำขอ) — ไม่งั้นโหลดเซฟแล้วสุ่มได้ผลต่าง
			"recent": DayLoop._recent.map(func(c: CustomerCase) -> String: return c.resource_path).filter(func(x: String) -> bool: return x != ""),
			"scenario_recent": DayLoop.scenario_recent.duplicate(true), "recent_requests": DayLoop._recent_requests.map(func(x) -> String: return String(x)),
			# [0.7.0] อีเวนต์ของวันนี้ (โหลดกลางวันแล้วไม่หาย)
			"events_today": DayLoop.today_events.map(func(e: ShopEvent) -> String: return String(e.id)), "event_cards": DayLoop.event_cards.map(func(c: Dictionary) -> Dictionary: return { "id": String(c.id), "minute": int(c.minute) }),
			"outage": [DayLoop.outage.x, DayLoop.outage.y], "booth": DayLoop.booth_today, "contract": DayLoop.contract_today, "fake_sale": DayLoop.fake_sale_today, "deals": DayLoop.deals_today,
		},
		"quest": { "task": ev.currentTask if ev else 0, "done": ev.isDone if ev else false },
		# [13 ต.ค.] คลังของ (STORAGE_SHOP_ECO)
		"inventory": {
			"slots": GameState.storage_slots, "shelf_slots": GameState.shelf_slots, "items": GameState.inventory, "bought": GameState.shop_bought,
			"week": GameState.shop_week, "upgrades": GameState.upgrades.keys().map(func(k): return String(k)),
			"pending": GameState.pending_orders,
		},
		"location": int(SceneRouter.current_id),
	}
	if not write_text(JSON.stringify(d, "\t")): # [0.9.7] เข้ารหัส
		return false
	var ol = (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"OnlineLog")
	if ol: # [0.9.6] สำรองเซฟขึ้น backend (/save)
		ol.push_save(d)
	return true


## โหลดค่าเข้าเกม · คืน location id ที่ต้องไป (-1 = โหลดไม่ได้)
static func load_into() -> int:
	var d := _read()
	if d.is_empty():
		return -1
	var g: Dictionary = d.get("game", { })
	GameState.reset()
	GameState.money = int(g.get("money", GameState.money))
	GameState.xp = int(g.get("xp", 0))
	GameState.reputation = int(g.get("reputation", GameState.reputation))
	GameState.satisfaction_history.clear()
	for v in g.get("satisfaction", []):
		GameState.satisfaction_history.append(int(v))
	for k in g.get("part_clears", { }):
		GameState.part_clears[StringName(k)] = int(g.part_clears[k])
	GameState.story_flags = g.get("story_flags", { })
	for k in g.get("level_stars", { }):
		GameState.level_stars[int(k)] = int(g.level_stars[k])
	GameState.debt = int(g.get("debt", 0))
	GameState.village_fund = int(g.get("village_fund", 0))
	GameState.ending = StringName(g.get("ending", ""))
	GameState.month_results.clear()
	for r in g.get("month_results", []):
		if r is Dictionary:
			GameState.month_results.append(r)
	GameState.missed_months = int(g.get("missed_months", 0))
	GameState.debt_streak = int(g.get("debt_streak", 0))
	GameState.shop_closed = bool(g.get("shop_closed", false))
	GameState.help_mode = bool(g.get("help_mode", false))
	GameState.ledger.clear()
	for e in g.get("ledger", []):
		if e is Dictionary:
			GameState.ledger.append({ "ch": int(e.get("ch", 0)), "day": int(e.get("day", 0)), "kind": StringName(e.get("kind", "other")), "amount": int(e.get("amount", 0)), "note": String(e.get("note", "")) })
	_npc_load(g.get("npc", { })) # [0.5.0] เซฟ v3–v5 ไม่มี = ค่าเริ่มของแต่ละคน
	# [0.5.0 ขั้น F] เซฟเก่าไม่มียศที่สอบ → ใช้ยศตาม XP (ไม่ต้องสอบย้อนหลัง)
	GameState.rank_level = int(g.get("rank_level", GameState.xp_rank()))
	GameState.group_fair_count = int(g.get("group_fair", 0))
	if int(g.get("run_seed", 0)) != 0: # [0.7.0] เซฟเก่าไม่มี = ใช้ค่าที่สุ่มใน reset()
		GameState.run_seed = int(g.run_seed)
	GameState.event_state = g.get("event_state", { })
	GameState.event_log.clear()
	for r in g.get("event_log", []):
		if r is Dictionary:
			GameState.event_log.append(r)
	GameState.seller_blacklist = g.get("seller_blacklist", { })
	GameState.achievements = g.get("achievements", { })
	GameState.ach_stats = g.get("ach_stats", { })
	GameState.ach_pinned = g.get("ach_pinned", [])
	GameState.gifts_received = g.get("gifts_received", { })
	GameState.playtime_sec = float(g.get("playtime_sec", 0)) # [0.9.0] เซฟ v3–v9 ไม่มี = 0
	# [0.9.5] เมือง · เซฟ v3–v10 ไม่มี = ยังไม่เคยไป (ค่าที่ไม่มีในเซฟใช้ค่าเริ่ม)
	GameState.city = GameState.CITY_DEFAULT.duplicate(true)
	var cty: Dictionary = g.get("city", { })
	for k in cty:
		GameState.city[String(k)] = cty[k]
	for k in ["visits", "last_shift", "arrive_shift", "office_shift", "cafe_shift", "office_right", "office_total", "ledger_from"]:
		GameState.city[k] = int(GameState.city[k])
	GameState.city["months"] = (GameState.city.months as Array).map(func(x) -> int: return int(x))
	GameState.city["seen_tickets"] = (GameState.city.seen_tickets as Array).map(func(x) -> String: return String(x))
	DayLoop.reseed_day()
	GameState.request_log.clear()
	for r in g.get("request_log", []):
		if r is Dictionary:
			GameState.request_log.append(r)
	GameState.scenario_log.clear()
	for r in g.get("scenario_log", []):
		if r is Dictionary:
			GameState.scenario_log.append(r)
	for r in g.get("learn_log", []):
		if r is Dictionary:
			GameState.learn_log.append(r)
	GameState.exam_last_shift = int(g.get("exam_day", -1))
	var att: Dictionary = g.get("exam_attempts", { })
	for k in att:
		GameState.exam_attempts[int(k)] = int(att[k])
	var pk: Dictionary = g.get("perks", { })
	for k in pk:
		GameState.perks[int(k)] = StringName(pk[k])
	var ts3: Dictionary = g.get("three_stars", { })
	for k in ts3:
		GameState.level_three_stars[int(k)] = int(ts3[k])
	var inv: Dictionary = d.get("inventory", { })
	GameState.storage_slots = int(inv.get("slots", GameState.STORAGE_START))
	for e in inv.get("items", []):
		if e is Dictionary and ResourceLoader.exists(String(e.get("path", ""))):
			GameState.inventory.append({
				"id": StringName(e.get("id", "")), "path": String(e.path), "qty": int(e.get("qty", 1)),
				"condition": String(e.get("condition", "")), "reserved_for": String(e.get("reserved_for", "")),
				"cost": int(e.get("cost", 0)),
			})
	# [0.4.0] ของที่สั่งออนไลน์ยังไม่มาถึง (เซฟ v4 ไม่มี = ว่าง)
	GameState.pending_orders.clear()
	for o in inv.get("pending", []):
		if o is Dictionary and ResourceLoader.exists(String(o.get("path", ""))):
			GameState.pending_orders.append({
				"id": StringName(o.get("id", "")), "path": String(o.path), "qty": int(o.get("qty", 1)),
				"cost": int(o.get("cost", 0)), "slots": int(o.get("slots", 0)), "arrive": int(o.get("arrive", 0)),
			})
	for k in inv.get("bought", { }):
		GameState.shop_bought[StringName(k)] = int(inv.bought[k])
	GameState.shop_week = int(inv.get("week", 0))
	for k in inv.get("upgrades", []):
		GameState.upgrades[StringName(k)] = true
	GameState.set_shelf_slots(maxi(int(inv.get("shelf_slots", GameState.economy.shelf_slots_start)), GameState.economy.shelf_slots_start))
	GameState.inventory_changed.emit()
	GameState.money_changed.emit(GameState.money, 0)
	GameState.reputation_changed.emit(GameState.reputation, 0)

	var t: Dictionary = d.get("time", { })
	var ts: TimeSystem = EventManager.time_system
	if ts:
		ts.set_shift(int(t.get("shift", 1)))
		ts.worked_minutes_month = int(t.get("worked", 0))

	var l: Dictionary = d.get("loop", { })
	DayLoop.door_queue.clear()
	for j in l.get("door", l.get("board", [])): # เซฟก่อน 0.3.0 มี "board" (กระดานงาน) → ยืนหน้าประตูแทน
		if j.has("pickup"):
			var pd: Dictionary = j["pickup"]
			var o := RepairShelf.Order.from_dict(pd.get("order", { }))
			if o:
				DayLoop.door_queue.append(DayLoop.pickup_entry({ "order": o, "late": int(pd.get("late", 0)), "mult": float(pd.get("mult", 1.0)), "sat_delta": int(pd.get("sat_delta", 0)), "on_time": bool(pd.get("on_time", true)) }))
			continue
		var jc := CustomerCase.from_ref(j.get("case", ""))
		if jc == null:
			continue
		DayLoop.door_queue.append(DayLoop.door_entry(jc, bool(j.get("phone", false)), bool(j.get("appointed", false)), bool(j.get("free", false)), int(j.get("waited", 0))))
	DayLoop.appointments.clear()
	for a in l.get("appointments", []):
		var ac := CustomerCase.from_ref(a.get("case", ""))
		if ac:
			DayLoop.appointments.append({ "case": ac, "free": bool(a.get("free", false)) })
	DayLoop.accepted_today = int(l.get("accepted_today", 0))
	DayLoop.helper_used_today = int(l.get("helper_used", 0)) # [0.6.0] เซฟ v6 ไม่มี = 0
	# [0.3.0 ขั้น D] ชั้นวางเครื่อง (ใบรับเครื่องที่ยังไม่ปิด) · เซฟ v3 ไม่มี = ชั้นว่าง
	DayLoop.shelf = RepairShelf.new(GameState.economy)
	DayLoop.shelf.load_save(l.get("shelf", { }))
	DayLoop._last_location = -1 # โหลดเซฟที่ตลาด → ไม่คิดเวลาเดินไปตลาด
	# [0.4.0 ขั้น J] รถขายของวันนี้
	DayLoop.vendor = l.get("vendor", { }) if l.get("vendor") is Dictionary else { }
	for k in ["arrive", "leave"]:
		if DayLoop.vendor.has(k):
			DayLoop.vendor[k] = int(DayLoop.vendor[k])
	DayLoop.last_shelf = { }
	DayLoop._door_tick = -1
	# [0.2.5] ลูกค้ารอบที่ยังไม่มา + จำนวนลูกค้าวันนี้
	DayLoop.visitor_waves.clear()
	for w in l.get("waves", []):
		DayLoop.visitor_waves.append({ "minute": int(w.get("minute", 0)), "count": int(w.get("count", 0)) })
	DayLoop.visitors_today = int(l.get("visitors_today", 0))
	DayLoop.visitors_arrived = int(l.get("visitors_arrived", 0))
	# [0.7.0 ขั้น A] ความจำกันซ้ำ
	DayLoop._recent.clear()
	for pth in l.get("recent", []):
		var rc: Resource = load(String(pth)) if ResourceLoader.exists(String(pth)) else null
		if rc is CustomerCase:
			DayLoop._recent.append(rc)
	DayLoop.scenario_recent.clear()
	var sr: Dictionary = l.get("scenario_recent", { })
	for k in sr:
		DayLoop.scenario_recent[StringName(k)] = (sr[k] as Array).map(func(x) -> StringName: return StringName(x))
	DayLoop._recent_requests.clear()
	for x in l.get("recent_requests", []):
		DayLoop._recent_requests.append(StringName(x))
	# [0.7.0] อีเวนต์ของวันนี้
	DayLoop.today_events.clear()
	for id in l.get("events_today", []):
		var ev := EventDirector.by_id(StringName(id))
		if ev:
			DayLoop.today_events.append(ev)
	DayLoop.event_cards.clear()
	for c in l.get("event_cards", []):
		if c is Dictionary:
			DayLoop.event_cards.append({ "id": StringName(c.get("id", "")), "minute": int(c.get("minute", 0)) })
	var ou: Array = l.get("outage", [-1, -1])
	DayLoop.outage = Vector2i(int(ou[0]), int(ou[1])) if ou.size() >= 2 else Vector2i(-1, -1)
	DayLoop.booth_today = bool(l.get("booth", false))
	DayLoop.contract_today = bool(l.get("contract", false))
	DayLoop.fake_sale_today = bool(l.get("fake_sale", false))
	DayLoop.deals_today.clear()
	for dl in l.get("deals", []):
		if dl is Dictionary:
			DayLoop.deals_today.append(dl)
	ScenarioBook.bias = DayLoop.HEAT_SCENARIOS.duplicate() if DayLoop.event_has(&"cal_summer") else { }
	ScenarioBook.flood_open = bool(GameState.story_flags.get("after_storm", false))
	DayLoop.ot_this_week = int(l.get("ot_this_week", 0))
	DayLoop._parts_seen.clear()
	for k in l.get("parts_seen", []):
		DayLoop._parts_seen[StringName(k)] = true
	DayLoop._break_done = bool(l.get("break_done", false))
	DayLoop.demo_over = bool(l.get("demo_over", false))
	DayLoop._demo_ack = bool(l.get("demo_ack", false))
	DayLoop.week_start_money = int(l.get("week_start_money", GameState.money))
	DayLoop.shift_start_money = GameState.money
	DayLoop.force_active = bool(l.get("force_active", false))
	# [0.2.0] โหลดตอนการ์ดสรุปยังค้าง → ขึ้นการ์ดสรุปอีกครั้ง แล้วเล่นบทเนื้อเรื่องต่อได้ (เดิมหายทั้งการ์ดและบทเนื้อเรื่อง)
	DayLoop._pending_summary_week = int(l.get("pending_summary", 0))
	DayLoop._last_bill = l.get("last_bill", { }) if l.get("last_bill") is Dictionary else { }
	DayLoop._last_month = GameState.month_results.back() if bool(l.get("summary_month_end", false)) and not GameState.month_results.is_empty() else { }
	DayLoop._game_over = GameState.shop_closed
	DayLoop._board_dirty = true
	if DayLoop._demo_ack:
		DayLoop._show_demo_banner(true)

	var q: Dictionary = d.get("quest", { })
	var ev = EventManager.eventMap.get(EventManager.EventID.MAIN)
	if ev:
		EventManager.currentEvent = EventManager.EventID.MAIN
		if bool(q.get("done", false)):
			EventManager.finish_event(EventManager.EventID.MAIN)
		else:
			EventManager.jump_event(EventManager.EventID.MAIN, int(q.get("task", 0)))
		# [13 ต.ค.] เซฟเก่าที่เลยบทสอนประกอบคอมไปแล้ว แต่ยังไม่เคยได้ของติดตัว
		if bool(q.get("done", false)) or int(q.get("task", 0)) >= GameState.STARTER_KIT_AFTER_STEP:
			GameState.ensure_starter_kit()
	var loc := int(d.get("location", SceneRouter.HOME))
	return loc if SceneRouter.LOCATIONS.has(loc) else SceneRouter.HOME


static func _read() -> Dictionary:
	var d := read_dict()
	if d.is_empty() or not _version_ok(d):
		return { }
	return d


# ---------------------------------------------------------------- [0.9.7] ไฟล์เข้ารหัส


## ไฟล์บนดิสก์เป็นแบบเข้ารหัสไหม (Godot ขึ้นต้นไฟล์ด้วย "GDEC")
static func is_encrypted() -> bool:
	if not exists():
		return false
	var head := FileAccess.get_file_as_bytes(PATH).slice(0, 4)
	return head == "GDEC".to_utf8_buffer()


## ข้อความ JSON ของเซฟ (ถอดรหัสให้) · ไม่มี/เปิดไม่ได้/ข้อความที่ไม่ยอมรับ = ""
static func read_text() -> String:
	if not exists():
		return ""
	if is_encrypted():
		var f := FileAccess.open_encrypted_with_pass(PATH, FileAccess.READ, SAVE_PASS)
		if f == null: # ไฟล์ถูกแก้/เสีย (ตรวจ MD5 ไม่ผ่าน) → เก็บสำเนาไว้ดู ไม่ลบ
			push_warning("SaveGame: ถอดรหัสเซฟไม่ได้ (%d)" % FileAccess.get_open_error())
			var bad := FileAccess.get_file_as_bytes(PATH)
			var b := FileAccess.open("user://save_broken.bin", FileAccess.WRITE)
			if b:
				b.store_buffer(bad)
			return ""
		return f.get_as_text()
	var txt := FileAccess.get_file_as_string(PATH)
	var d: Variant = JSON.parse_string(txt)
	if d is Dictionary and not plain_ok(d, OS.has_feature("editor")):
		push_warning("SaveGame: เซฟแบบข้อความเวอร์ชัน %d ไม่รับ (ต้องเข้ารหัส)" % int(d.get("version", 0)))
		return ""
	return txt


## เซฟแบบข้อความ (ไม่เข้ารหัส) ใช้ได้ไหม · เซฟเก่าก่อน 0.9.7 (≤ 11) ได้ · v12 ขึ้นไปได้เฉพาะ editor/เทสต์
static func plain_ok(d: Dictionary, editor: bool) -> bool:
	return editor or int(d.get("version", 0)) <= LAST_PLAIN_VERSION


## เซฟทั้งก้อนเป็น Dictionary (ไม่ตรวจเวอร์ชัน) · ไม่มี = {}
static func read_dict() -> Dictionary:
	var v: Variant = JSON.parse_string(read_text()) if exists() else null
	return v if v is Dictionary else { }


## เขียนเซฟแบบเข้ารหัส
static func write_text(txt: String) -> bool:
	var f := FileAccess.open_encrypted_with_pass(PATH, FileAccess.WRITE, SAVE_PASS)
	if f == null:
		push_warning("SaveGame: เขียนไฟล์ไม่ได้ (%d)" % FileAccess.get_open_error())
		return false
	f.store_string(txt)
	return true


static func _version_ok(d: Dictionary) -> bool:
	var v := int(d.get("version", 0))
	return v >= MIN_VERSION and v <= VERSION


## [0.5.0] ลูกค้าประจำ → JSON
static func _npc_save() -> Dictionary:
	var aff := { }
	for k in GameState.npc_affinity:
		aff[String(k)] = GameState.npc_affinity[k]
	var hist := { }
	for k in GameState.npc_history:
		hist[String(k)] = GameState.npc_history[k]
	var last := { }
	for k in GameState.npc_last_visit:
		last[String(k)] = GameState.npc_last_visit[k]
	var seen := { }
	for k in GameState.npc_stories_seen:
		seen[String(k)] = GameState.npc_stories_seen[k]
	return { "affinity": aff, "history": hist, "last_visit": last, "stories": seen, "log": GameState.affinity_log }


static func _npc_load(n: Dictionary) -> void:
	var aff: Dictionary = n.get("affinity", { })
	for k in aff:
		GameState.npc_affinity[StringName(k)] = int(aff[k])
	var hist: Dictionary = n.get("history", { })
	for k in hist:
		var arr := []
		for h in hist[k]:
			if h is Dictionary:
				arr.append({ "ch": int(h.get("ch", 0)), "day": int(h.get("day", 0)), "text": String(h.get("text", "")) })
		GameState.npc_history[StringName(k)] = arr
	var last: Dictionary = n.get("last_visit", { })
	for k in last:
		GameState.npc_last_visit[StringName(k)] = int(last[k])
	var seen: Dictionary = n.get("stories", { })
	for k in seen:
		GameState.npc_stories_seen[StringName(k)] = Array(seen[k]).map(func(v): return int(v))
	for r in n.get("log", []):
		if r is Dictionary:
			GameState.affinity_log.append({ "ch": int(r.get("ch", 0)), "id": String(r.get("id", "")), "delta": int(r.get("delta", 0)) })


static func _keys_str(d: Dictionary) -> Dictionary:
	var out := { }
	for k in d:
		out[str(k)] = d[k]
	return out
