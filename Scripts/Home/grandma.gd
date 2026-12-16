extends TextureButton

@onready var notify = $"caution"


func _on_pressed() -> void:
	if notify.visible and not DialogScene.visible: # [10 ต.ค.] กดซ้ำระหว่างบทเปิดอยู่ = ไม่เปิดบทซ้อน
		var id = EventManager.EventID.MAIN
		EventManager.trigger_step(id, EventManager.eventMap[id])
	elif not DialogScene.visible: # [0.9.8 i] ไม่มีเควสต์กับยาย → ให้ขนมยายได้ (วันละครั้ง)
		var yai := NpcBook.by_id(&"yai")
		SnackBook.offer(get_parent(), yai, func(res: Dictionary) -> void: SnackBook.toast_result(self, yai, res))
