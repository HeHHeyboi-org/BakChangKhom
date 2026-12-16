extends Node2D
@export var _CharacterMap: Dictionary

var dialogShown = false
var in_minigame = false
var on_start = true
var cur_pib: PibHint = null


func getCharacterTexture(t_name: String):
	return _CharacterMap.get(sheltered_key(t_name))


## รูปตัวละครสำหรับฉาก place (ถอดหมวกในที่ร่ม)
func texture_at(t_name: String, place: int) -> Texture2D:
	return _CharacterMap.get(sheltered_key(t_name, place))


## [0.9.8 f · ผู้ใช้ 16 ธ.ค.] อยู่ในที่ร่ม (บ้าน · ร้าน · โรงเรียน · ลานกิจกรรม) = ถอดหมวกถือไว้
## มีรูป "ชื่อ:nohat" (หรือ "ชื่อ:อารมณ์_nohat") → ใช้รูปนั้น · ข้างนอก (หน้าบ้าน · ตลาด · วัด) = รูปเดิม
const SHELTERED := [0, 1, 7, 9] # SceneRouter.HOME · ROOM · SCHOOL · SALA


## place = สถานที่ที่จะโชว์ (-1 = ที่ที่อยู่ตอนนี้ · ฉากที่กำลังสร้างส่ง place เอง เพราะ current_id ยังไม่เปลี่ยน)
func sheltered_key(t_name: String, place := -1) -> String:
	var sr := get_node_or_null(^"/root/SceneRouter")
	if place < 0:
		place = int(sr.current_id) if sr else -1
	if not SHELTERED.has(place):
		return t_name
	var parts := t_name.split(":", true, 1)
	var k := "%s:%snohat" % [parts[0], (parts[1] + "_") if parts.size() > 1 else ""]
	return k if _CharacterMap.has(k) else t_name


## มีรูปตัวละครชื่อนี้ไหม (ชื่อ หรือ "ชื่อ:อารมณ์" เช่น "ขม:happy")
func hasCharacter(t_name: String) -> bool:
	return _CharacterMap.has(t_name)


func getCharacterSprite(char_name: String) -> CharacterSprite:
	var texture = _CharacterMap[sheltered_key(char_name)]
	var new_char = CharacterSprite.new(texture, char_name)
	return new_char


func isDialogShown() -> bool:
	return dialogShown


func isInMinigame() -> bool:
	return in_minigame


func hideDialog():
	dialogShown = false


func showDialog():
	dialogShown = true


## [0.9.8] ตอนปิดเกม: ล้างแคช static ที่ถือ Resource ไว้ (NpcBook ฯลฯ) → ไม่มี "resources still in use / leaked at exit"
func _exit_tree() -> void:
	NpcBook._all.clear()
	NpcBook._by_key.clear()
	NpcBook._by_id.clear()
	RequestBook._all.clear()
	RequestBook._by_id.clear()
	ScenarioBook._by_part.clear()
	ScenarioBook._by_id.clear()
	EventDirector._all.clear()
	RankExam._bank.clear()
	CityBook._tickets.clear()
	DecorBook._all.clear()
	DayLoop._sellers.clear()
