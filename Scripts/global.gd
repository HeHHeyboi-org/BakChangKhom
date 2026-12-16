extends Node2D
@export var _CharacterMap: Dictionary

var dialogShown = false
var in_minigame = false
var on_start = true
var cur_pib: PibHint = null


func getCharacterTexture(t_name: String):
	return _CharacterMap.get(t_name)


## มีรูปตัวละครชื่อนี้ไหม (ชื่อ หรือ "ชื่อ:อารมณ์" เช่น "ขม:happy")
func hasCharacter(t_name: String) -> bool:
	return _CharacterMap.has(t_name)


func getCharacterSprite(char_name: String) -> CharacterSprite:
	var texture = _CharacterMap[char_name]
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
