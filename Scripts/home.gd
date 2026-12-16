extends Control
## ฉากบ้านยาย (Home.tscn) และหน้าบ้าน (Village.tscn) ใช้สคริปต์นี้ร่วมกัน
## [0.9.8 i · ผู้ใช้ 17 ธ.ค.] ยายอยู่บ้านจริงตามตาราง PlaceBook: ตอนยายไปวัด (เช้าก่อน 10 โมง · 1 ทุ่ม–2 ทุ่ม) ฉากบ้านไม่มียาย
##   ยกเว้นเควสต์หลักรอคุยกับยายอยู่ (หมุด "!" บนตัวยาย) → ยายอยู่เสมอ · ระหว่างบทสอน PlaceBook ให้ยายอยู่บ้านอยู่แล้ว

const CHECK_EVERY := 0.5

var _grandma: Control
var _marker: Control
var _t := 0.0


func _ready() -> void:
	_grandma = get_node_or_null(^"Grandma") as Control
	_marker = get_node_or_null(^"Grandma/caution") as Control
	if _grandma:
		_update_grandma.call_deferred()


func _process(delta: float) -> void:
	if _grandma == null:
		return
	_t += delta
	if _t >= CHECK_EVERY:
		_t = 0.0
		_update_grandma()


func _update_grandma() -> void:
	_grandma.visible = grandma_home() or (_marker != null and _marker.visible)


## ยายอยู่บ้านตอนนี้ไหม (ตาม PlaceBook)
static func grandma_home() -> bool:
	var yai := NpcBook.by_id(&"yai")
	if yai == null:
		return true
	var ts: TimeSystem = EventManager.time_system
	if ts == null:
		return true
	return PlaceBook.place_of(yai, ts.current_minute, ts.month(), ts.chapter()) == SceneRouter.HOME
