class_name CharacterSprite extends Sprite2D
## รูปตัวละครในกล่องบทพูด · [0.9.8] มีชีวิตขึ้น (Docs/LIVING_SCENE_0_9_8.md):
## - หายใจตอนยืนเฉย (โยกขึ้นลงเบา ๆ · แต่ละคนจังหวะไม่ตรงกัน)
## - เริ่มพูด = ค่อย ๆ สว่าง + เด้งนิดหนึ่ง · หยุดพูด = ค่อย ๆ มืดลง (เดิมตัดทันที)
## - ลงเงาบนตัวละคร (cel shading จากรูปเดิม · char_shade.gdshader): ฝั่งที่ห่างจากแสงมืดลง + แสงขอบอุ่นฝั่งที่หันเข้าหาแสง
## - เงาตกหลังตัวละคร (รูปเดียวกัน ทาน้ำตาลเข้ม เบลอ · char_shadow.gdshader) ให้ตัวละครลอยจากฉาก
## ทิศแสงของแต่ละฉาก: CharacterSprite.light_dir (ค่าเริ่ม = แสงมาจากขวาบน เช่นประตูร้าน)
## LivingScene.motion_enabled = false → ไม่โยก/ไม่เด้ง (สว่าง/มืดทันทีแบบเดิม) · เงายังอยู่

const DIM := Color(0.3, 0.3, 0.3) ## สีคนที่ไม่ได้พูด (= ขาว darkened 0.7 แบบเดิม)
const LIT := Color(1, 1, 1)
const FADE_SEC := 0.3
const SHADOW_SHADER := preload("res://Assets/Shaders/char_shadow.gdshader")
const SHADE_SHADER := preload("res://Assets/Shaders/char_shade.gdshader")
const SHADOW_OFFSET := Vector2(-26, 14) ## พิกเซลของภาพตัวละคร (ตกฝั่งตรงข้ามแสง)

static var light_dir := Vector2(1.0, -0.55) ## ทิศที่แสงมา (ขวาบน) · ฉากอื่นตั้งก่อนเปิดบทพูดได้
const BREATH_PX := 2.0 ## โยกขึ้นลง (พิกเซลของภาพ)
const BREATH_SPEED := 2.1
const BOUNCE_PX := 12.0

var hl = false
var _t := 0.0
var _bounce := 0.0 ## ระยะเด้งตอนนี้ (tween ลดลงเป็น 0)
var _tw: Tween
var _btw: Tween
var _shadow: Sprite2D


func _init(t, n: String):
	self.texture = t
	self.self_modulate = DIM
	self.name = n
	self.set_meta("destroy", true)
	_t = randf() * TAU # คนละจังหวะ


func _ready() -> void:
	var sm := ShaderMaterial.new()
	sm.shader = SHADE_SHADER
	material = sm
	_shadow = Sprite2D.new()
	_shadow.name = "Shadow"
	_shadow.show_behind_parent = true
	var m := ShaderMaterial.new()
	m.shader = SHADOW_SHADER
	_shadow.material = m
	m.set_shader_parameter(&"shadow_color", Color(0.1, 0.05, 0.02, 0.55))
	m.set_shader_parameter(&"blur_px", 9.0)
	_shadow.position = Vector2(SHADOW_OFFSET.x * signf(light_dir.x), SHADOW_OFFSET.y)
	add_child(_shadow)
	_sync_shadow()


func _process(delta: float) -> void:
	if not LivingScene.motion_enabled:
		offset.y = 0.0
	else:
		_t += delta * BREATH_SPEED
		offset.y = sin(_t) * BREATH_PX - _bounce
	_sync_shadow()


## เงาใช้รูป/การกลับด้าน/การโยกเดียวกับตัวละคร (เปลี่ยนอารมณ์ = เปลี่ยนรูป)
func _sync_shadow() -> void:
	if _shadow == null:
		return
	if _shadow.texture != texture:
		_shadow.texture = texture
	_shadow.flip_h = flip_h
	_shadow.offset = offset
	_shadow.centered = centered
	var sm := material as ShaderMaterial
	if sm:
		sm.set_shader_parameter(&"flip", 1.0 if flip_h else 0.0)
		sm.set_shader_parameter(&"light_dir", light_dir)


func highlight():
	if hl:
		return
	hl = true
	_fade_to(LIT)
	if LivingScene.motion_enabled and is_inside_tree():
		if _btw:
			_btw.kill()
		_btw = create_tween()
		_btw.tween_property(self, "_bounce", BOUNCE_PX, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_btw.tween_property(self, "_bounce", 0.0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func fade():
	hl = false
	_fade_to(DIM)


func _fade_to(c: Color) -> void:
	if _tw:
		_tw.kill()
	if not LivingScene.motion_enabled or not is_inside_tree():
		self_modulate = c
		return
	_tw = create_tween()
	_tw.tween_property(self, "self_modulate", c, FADE_SEC).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
