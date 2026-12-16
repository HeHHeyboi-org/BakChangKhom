@tool
class_name MarketStall extends SceneHotspot
## แผงในตลาด — ชี้แล้วเรืองแสง + ป้ายชื่อ (label_text) · กดแล้วเปิดหน้าต่างร้านค้า (ShopPanel) แสดง items
## [Claude 10 ต.ค. 2569] ใช้ใน Scene/Location/Market.tscn · ต่อไปเปลี่ยนเป็นเปิดร้านค้า/อัปเกรดได้ที่ _on_pressed

## คำทักของร้าน (ขึ้นบนหน้าต่างร้านค้า)
@export_multiline var message := "ร้านนี้ยังไม่มีของขายนะ"
## [10 ต.ค.] ของที่ขาย (ShopItem · Resources/Shop/) — ว่าง = หน้าต่างบอก "ยังไม่มีของขาย จะเพิ่มในอนาคต"
@export var items: Array[ShopItem] = []
## [0.9.8 i] ข้อความกลางหน้าต่างเมื่อแผงไม่มีของให้ขมซื้อ (ว่าง = ข้อความกลางของ ShopPanel)
@export_multiline var empty_text := ""
## [0.9.8 i] แผงขนม: ของขาย = ขนมจาก SnackBook (ของฝากให้คนในหมู่บ้าน) · ไม่ต้องใส่ items เอง
@export var snack_stall := false


func _ready() -> void:
	super._ready()
	if not Engine.is_editor_hint() and not pressed.is_connected(_on_pressed):
		pressed.connect(_on_pressed)


func _on_pressed() -> void:
	if Global.isDialogShown() or Global.isInMinigame():
		return
	var m := owner
	if snack_stall and items.is_empty():
		items = SnackBook.items()
	# [0.9.8 i · ผู้ใช้ 17 ธ.ค.] แผงที่ไม่มีของให้ขมซื้อ (ร้านขนม) = แม่ค้าทักแล้วจบ ไม่เปิดหน้าต่างร้านค้าว่าง ๆ
	if items.is_empty() and m and m.has_method(&"say"):
		var lines := message.split("\n", false)
		m.say(lines[randi() % lines.size()] if not lines.is_empty() else empty_text)
		return
	if m and m.has_method(&"open_shop"):
		m.open_shop(label_text, items, message, empty_text)
	elif m and m.has_method(&"say"):
		m.say(message)
