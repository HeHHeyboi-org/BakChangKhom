@tool
extends SceneHotspot
## คอมของขมบนโต๊ะร้าน — กดแล้วเปิดขมOS แบบเล่นอิสระ (ไม่มีลูกค้า ไม่คิดคะแนน/เงิน)
## ไฟล์/โปรแกรมในเครื่องแก้ได้ที่ Resources/Desktop/Free/khom_pc.tres · [Claude 9 ต.ค. 2569]
## [15 พ.ย. 2569 · 0.3.0] ย้ายไปขมOS ชุดใหม่ (desktop_window2 · DesktopMinigameV2) + แอป "งานซ่อม" (ตารางใบรับเครื่อง)

const DESKTOP_SCENE := "res://Scene/MiniGame/Desktop/desktop_window2.tscn"
const WORK_APP_SCENE := preload("res://Scene/UI/work_order_app.tscn")
const WORK_APP_NAME := "งานซ่อม"
## กว้างไม่ทับโน้ตงานมุมขวาบนของขมOS
const WORK_APP_SIZE := Vector2(470, 440)
## เปิดชิดซ้ายบน ถัดจากไอคอนเดสก์ท็อป
const WORK_APP_POS := Vector2(205, 24)
## [0.4.0 ขั้น E] แอปร้านออนไลน์ (สั่งอะไหล่ มาถึงวันเปิดร้านถัดไป)
const SHOP_APP_SCENE := preload("res://Scene/UI/online_shop_app.tscn")
const SHOP_APP_NAME := "ร้านออนไลน์"
const SHOP_APP_SIZE := Vector2(470, 450)
const SHOP_APP_POS := Vector2(205, 40)
## [0.5.0 ขั้น D] แอปสมุดลูกค้า (ความสนิท · เคยซ่อมอะไร · เรื่องที่เคยฟัง)
const BOOK_APP_SCENE := preload("res://Scene/UI/customer_book_app.tscn")
const BOOK_APP_NAME := "สมุดลูกค้า"
const BOOK_APP_SIZE := Vector2(470, 450)
const BOOK_APP_POS := Vector2(205, 56)
## [0.5.0] แอปสอบช่าง (สอบเลื่อนยศเมื่อ XP ครบ)
const EXAM_APP_SCENE := preload("res://Scene/UI/rank_exam_app.tscn")
const EXAM_APP_NAME := "สอบช่าง"
const EXAM_APP_SIZE := Vector2(430, 400)
const EXAM_APP_POS := Vector2(205, 72)
## [0.7.0 ขั้น J] แอปใบประกาศ (Achievement)
## ข้อมูลเครื่อง (DesktopTask)
@export var task: DesktopTask = preload("res://Resources/Desktop/Free/khom_pc.tres")


func _ready() -> void:
	super._ready()
	if not Engine.is_editor_hint():
		pressed.connect(open_pc)
		_tutorial_hint.call_deferred()


## [0.9.8 f · ผู้ใช้ 16 ธ.ค.] ช่วงบทสอน (เควสต์หลักยังไม่จบ) คอมของขมยังไม่ใช่ของที่ต้องกด
## — ผู้เล่นใหม่เห็นคอมแล้วกดคอม ไม่ได้กดหมุด "!" · เลยกันไว้: กดคอม = ทำเควสต์แทน (ถ้ามีหมุด) หรือปิ๊บบอกว่ายังไม่ต้องใช้
func _in_tutorial() -> bool:
	var dl := get_node_or_null(^"/root/DayLoop")
	return dl != null and dl.has_method(&"_loop_active") and not dl._loop_active() and not bool(dl.get(&"force_active"))


func _quest_marker() -> CautionMarker:
	for n in get_parent().get_children():
		if n is CautionMarker and n.visible:
			return n
	return null


func _pib_says(title: String, body: String) -> void:
	var dl := get_node_or_null(^"/root/DayLoop")
	var toast = dl.get(&"visitor_toast") if dl else null
	if toast and is_instance_valid(toast):
		toast.show_message(title, body)


func _tutorial_hint() -> void:
	await get_tree().create_timer(0.8).timeout # รอหมุดรับสถานะเควสต์ก่อน
	if not is_inside_tree() or not _in_tutorial() or Global.isDialogShown():
		return
	if _quest_marker():
		_pib_says("ปิ๊บ: กดหมุด ! สีทองได้เลย", "ทำตามหมุด ! ไปทีละขั้นนะ ของอื่นในร้านค่อยใช้ตอนเปิดร้านแล้ว")


## เปิดขมOS · คืน null ถ้าเปิดไม่ได้ (กำลังมีบท/มินิเกม)
func open_pc() -> Node:
	if Global.isDialogShown() or Global.isInMinigame():
		return null
	if _in_tutorial():
		var mk := _quest_marker()
		if mk:
			mk._on_pressed() # กดตรงคอม = ทำเควสต์ที่หมุดชี้อยู่
		else:
			_pib_says("ปิ๊บ: ยังไม่ต้องเปิดคอมนะ", "ทำตามเควสต์ในกล่องเป้าหมายมุมขวาบนก่อน แล้วค่อยมาใช้คอมของขม")
		return null
	var ps := load(DESKTOP_SCENE) as PackedScene
	if ps == null or task == null:
		push_error("shop_pc: เปิดขมOS ไม่ได้ (%s)" % DESKTOP_SCENE)
		return null
	var m := ps.instantiate()
	m.set("task", task)
	m.set("free_mode", true)
	if m.has_method(&"add_custom_app"):
		m.ready.connect(func() -> void:
			m.add_custom_app(WORK_APP_NAME, Icons.tex(&"clipboard"), WORK_APP_SCENE, WORK_APP_SIZE, WORK_APP_POS)
			m.add_custom_app(SHOP_APP_NAME, Icons.tex(&"cart"), SHOP_APP_SCENE, SHOP_APP_SIZE, SHOP_APP_POS)
			m.add_custom_app(BOOK_APP_NAME, Icons.tex(&"book"), BOOK_APP_SCENE, BOOK_APP_SIZE, BOOK_APP_POS)
			m.add_custom_app(EXAM_APP_NAME, Icons.tex(&"star"), EXAM_APP_SCENE, EXAM_APP_SIZE, EXAM_APP_POS), CONNECT_ONE_SHOT)
	Global.in_minigame = true
	SceneRouter.push_node(m)
	return m
