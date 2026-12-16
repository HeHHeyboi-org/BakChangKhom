extends Node
## [0.9.8 i] ขนมจากแผงขนม = ของฝาก · ความสนิท · วันละครั้งต่อคน · ความสำเร็จ R10–R13
## เปิด Test/snack_test.tscn → F6 → "T DONE fails=0"

var fails := 0


func _ready() -> void:
	await get_tree().process_frame
	DayLoop.tutorials = false
	DayLoop.quiet = true # ไม่เขียนโปรไฟล์ความสำเร็จของผู้เล่น
	GameState.seed_override = 7
	GameState.reset()
	DayLoop._reset_run()
	EventManager.time_system.set_shift(5)
	var A = get_node(^"/root/Achievements")
	A.auto_check = false
	# ---- แผงขนมมีของขาย 5 อย่าง · ซื้อแล้วเข้าถุงขนม ไม่กินช่องคลัง
	var items := SnackBook.items()
	_check(items.size() == 5 and items.all(func(it: ShopItem) -> bool: return it.has_meta(&"snack") and it.price > 0), "แผงขนมมีขนม 5 อย่าง")
	var slots0: int = GameState.used_slots()
	var khao_ji: ShopItem = items.filter(func(it: ShopItem) -> bool: return it.id == &"khao_ji")[0]
	var chan: ShopItem = items.filter(func(it: ShopItem) -> bool: return it.id == &"khanom_chan")[0]
	var money0: int = GameState.money
	GameState.add_money(-khao_ji.price * 2, &"buy", "test")
	SnackBook.on_bought(khao_ji, 2)
	SnackBook.on_bought(chan, 1)
	_check(SnackBook.count(&"khao_ji") == 2 and SnackBook.total() == 3 and GameState.used_slots() == slots0, "ซื้อแล้วอยู่ในถุงขนม (3 ชิ้น) · คลังไม่เปลี่ยน")
	_check(GameState.money == money0 - khao_ji.price * 2, "หักเงินตามราคา")
	# ---- ให้ของที่ชอบ (ลุงอำนวย = ข้าวจี่) = +FAV_AFF · วันเดียวกันให้ซ้ำไม่ได้
	var am := NpcBook.by_id(&"amnuay")
	var a0: int = GameState.affinity(&"amnuay")
	var r := SnackBook.give(am, &"khao_ji")
	_check(bool(r.ok) and bool(r.fav) and GameState.affinity(&"amnuay") > a0 and SnackBook.count(&"khao_ji") == 1, "ให้ข้าวจี่ลุงอำนวย = ของชอบ ♥ +%d" % int(r.delta))
	_check(not bool(SnackBook.give(am, &"khao_ji").ok) and SnackBook.count(&"khao_ji") == 1, "วันเดียวกันให้ซ้ำไม่ได้ (ขนมไม่หาย)")
	# ---- ให้ผิดชิ้น = เพิ่มน้อยกว่า + บอกว่าชอบอะไร
	var hm := NpcBook.by_id(&"headman")
	var h0: int = GameState.affinity(&"headman")
	var r2 := SnackBook.give(hm, &"khanom_chan")
	_check(bool(r2.ok) and not bool(r2.fav) and GameState.affinity(&"headman") - h0 <= SnackBook.GIFT_AFF * 2 and String(r2.line).contains("สังขยา"), "ให้ผิดชิ้น → บอกว่าชอบข้าวเหนียวสังขยา")
	# ---- วันใหม่ให้ได้อีก · ยาย (ไม่มีค่าความสนิท) ก็รับได้
	EventManager.time_system.set_shift(6)
	_check(bool(SnackBook.give(am, &"khao_ji").ok), "วันใหม่ให้ลุงอำนวยได้อีก")
	SnackBook.add(&"khao_tom_mat", 1)
	var ry := SnackBook.give(NpcBook.by_id(&"yai"), &"khao_tom_mat")
	_check(bool(ry.ok) and bool(ry.fav) and int(GameState.ach_stats.get("gift_yai", 0)) == 1, "ข้าวต้มมัดให้ยาย = ของชอบ")
	# ---- ความสำเร็จ
	A.check_all()
	_check(A.has(&"R10"), "R10 ของฝากชิ้นแรก")
	_check(A.has(&"R13"), "R13 หลานรักยาย (ใบลับ)")
	_check(not A.has(&"R12") and int(GameState.ach_stats.get("snack_bought", 0)) == 3, "R12 ยังไม่ได้ (ซื้อ 3/20)")
	for id in [&"R10", &"R11", &"R12", &"R13"]:
		var a: Achievement = A.all().filter(func(x: Achievement) -> bool: return x.id == id)[0] if A.all().any(func(x: Achievement) -> bool: return x.id == id) else null
		_check(a != null and a.category == Achievement.Category.PEOPLE and a.check == &"ach_stat", "%s อยู่หมวดลูกค้าและชุมชน" % id)
	# ---- ถุงขนมอยู่ใน story_flags → เข้าเซฟ
	_check(GameState.story_flags.has("snack_bag"), "ถุงขนมอยู่ใน story_flags (เข้าเซฟ)")
	DayLoop.quiet = false
	print("T DONE fails=%d" % fails)
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
	print("PASS " if ok else "FAIL ", what)
