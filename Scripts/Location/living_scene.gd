class_name LivingScene
extends Control
## [0.9.8] ฉากมีชีวิต (ระดับ 1) บนภาพพื้นหลังเดิม — Docs/LIVING_SCENE_0_9_8.md
## วางเป็นลูกของฉาก (เหนือ BG ใต้ปุ่ม/hotspot) แล้วกำหนดค่าใน Inspector · พิกัดทั้งหมด = พิกเซลของภาพ 1152×648
## - ใบไม้/ต้นไม้ไหว (sway_rects + sway_params) และพัดลมหมุน (fan) → shader living_bg.gdshader บน background
## - ลำแสงแดด (sun_quad) · ฝุ่นลอยในแสง (dust_amount) · แสงเรืองจากโคมไฟ (glows)
## ปิดได้ด้วย LivingScene.motion_enabled = false (เช่นตั้งค่า "ลดการเคลื่อนไหว") · เทสต์/บอทไม่ได้รับผล
## ค่าของแต่ละภาพอยู่ใน PRESETS (ใช้ทั้งในฉากและในกล่องบทพูดที่ใช้ภาพเดียวกัน) · ไม่ได้ตั้งค่าเอง = ใช้ preset ของภาพพื้นหลัง

const SHADER := preload("res://Assets/Shaders/living_bg.gdshader")
## ภาพพื้นหลัง → ค่าฉากมีชีวิต (พิกเซลของภาพ 1152×648) · เพิ่มฉากใหม่ = เพิ่มรายการที่นี่
const PRESETS := {
	"res://Assets/Background/bg_shop_open.jpg": { # [0.9.8] ร้านมุมห้องตัดหน้า (Assets/Background/src/shop3d.py)
		"sway_rects": [Rect2(963, 402, 140, 190), Rect2(800, 232, 70, 58), Rect2(790, 118, 110, 140), Rect2(97, 220, 92, 115)],
		"sway_params": [Vector4(3.2, 1.1, 0, 592), Vector4(2.2, 1.3, 1.7, 290), Vector4(2.2, 0.9, 2.2, 258), Vector4(1.7, 0.8, 3.1, 335)],
		"fan": Vector3(848, 359, 24),
		"sun_quad": [Vector2(189, 106), Vector2(97, 127), Vector2(508, 603), Vector2(520, 495)],
		"sun_alpha": 0.14,
		"glows": [Vector3(276, 298, 45), Vector3(598, 136, 40)],
	},
}


static func has_preset(bg_path: String) -> bool:
	return PRESETS.has(bg_path)

static var motion_enabled := true

@export var background: NodePath = ^"../BG"
## กรอบที่ไหว (x, y, กว้าง, สูง) · คู่กับ sway_params
@export var sway_rects: Array[Rect2] = []
## แรง (px) · ความเร็ว · เฟส · y ของโคน (px) — โคนนิ่ง ปลายไหว
@export var sway_params: Array[Vector4] = []
## พัดลม: จุดกลาง x, y · รัศมี (0 = ไม่มี)
@export var fan := Vector3.ZERO
@export var fan_speed := 9.0
## ลำแสง 4 จุด (บนซ้าย บนขวา ล่างขวา ล่างซ้าย) · ว่าง = ไม่มี
@export var sun_quad := PackedVector2Array()
@export var sun_color := Color(1.0, 0.86, 0.55)
@export var sun_alpha := 0.16
@export var dust_amount := 36
## แสงเรือง: x, y, รัศมี
@export var glows: Array[Vector3] = []
@export var glow_color := Color(1.0, 0.8, 0.45, 0.32)

var _sun: Polygon2D
var _glows: Array[Sprite2D] = []
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if sway_rects.is_empty() and fan.z <= 0.0 and sun_quad.is_empty():
		_use_preset()
	_setup_shader()
	if sun_quad.size() == 4:
		_build_sun()
		if dust_amount > 0:
			_build_dust()
	for g in glows:
		_build_glow(g)
	set_process(motion_enabled)


func _use_preset() -> void:
	var bg := get_node_or_null(background)
	var tex: Texture2D = bg.get(&"texture") if bg else null
	if tex == null:
		return
	# [0.9.8] ฉากร้านในเกม (bg_shop_room = ไม่มีเคาน์เตอร์ ของจริงวางทับ) ใช้ค่าเดียวกับ bg_shop_open
	var key := tex.resource_path.replace("bg_shop_room.jpg", "bg_shop_open.jpg")
	if not PRESETS.has(key):
		return
	var p: Dictionary = PRESETS[key]
	sway_rects.assign(p.get("sway_rects", []))
	sway_params.assign(p.get("sway_params", []))
	fan = p.get("fan", Vector3.ZERO)
	sun_quad = PackedVector2Array(p.get("sun_quad", []))
	sun_alpha = p.get("sun_alpha", sun_alpha)
	glows.assign(p.get("glows", []))


## ถอดฉากมีชีวิตออก (คืนภาพพื้นหลังเป็นแบบนิ่ง)
func remove() -> void:
	var bg := get_node_or_null(background) as CanvasItem
	if bg and bg.material is ShaderMaterial and (bg.material as ShaderMaterial).shader == SHADER:
		bg.material = null
	queue_free()


func _setup_shader() -> void:
	var bg := get_node_or_null(background) as CanvasItem
	if bg == null:
		return
	var m := ShaderMaterial.new()
	m.shader = SHADER
	var rects := PackedVector4Array()
	var params := PackedVector4Array()
	for i in 6:
		if i < mini(sway_rects.size(), sway_params.size()):
			var r := sway_rects[i]
			rects.append(Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
			params.append(sway_params[i])
		else:
			rects.append(Vector4.ZERO)
			params.append(Vector4.ZERO)
	m.set_shader_parameter(&"sway_n", mini(sway_rects.size(), sway_params.size()))
	m.set_shader_parameter(&"sway_rect", rects)
	m.set_shader_parameter(&"sway_param", params)
	m.set_shader_parameter(&"fan", fan)
	m.set_shader_parameter(&"fan_speed", fan_speed)
	m.set_shader_parameter(&"motion", 1.0 if motion_enabled else 0.0)
	bg.material = m


func _add_blend() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


func _build_sun() -> void:
	_sun = Polygon2D.new()
	_sun.name = "SunShaft"
	_sun.polygon = sun_quad
	var top := Color(sun_color, sun_alpha)
	var bottom := Color(sun_color, sun_alpha * 0.25)
	_sun.vertex_colors = PackedColorArray([top, top, bottom, bottom])
	_sun.material = _add_blend()
	add_child(_sun)


func _build_dust() -> void:
	var p := CPUParticles2D.new()
	p.name = "Dust"
	p.amount = dust_amount
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINTS
	p.emission_points = _points_in_quad(sun_quad, 240)
	p.direction = Vector2(-0.3, -1)
	p.spread = 180.0
	p.gravity = Vector2(0, -1.5)
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 7.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	p.texture = _dot_texture(8)
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 0.95, 0.8, 0.0))
	ramp.set_color(1, Color(1, 0.95, 0.8, 0.0))
	ramp.add_point(0.3, Color(1, 0.95, 0.8, 0.75))
	ramp.add_point(0.7, Color(1, 0.95, 0.8, 0.6))
	p.color_ramp = ramp
	p.material = _add_blend()
	p.emitting = motion_enabled
	add_child(p)


func _build_glow(g: Vector3) -> void:
	var s := Sprite2D.new()
	s.name = "Glow"
	var tex := GradientTexture2D.new()
	tex.width = int(g.z * 2)
	tex.height = int(g.z * 2)
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	gr.add_point(0.35, Color(1, 1, 1, 0.45))
	tex.gradient = gr
	s.texture = tex
	s.position = Vector2(g.x, g.y)
	s.modulate = glow_color
	s.material = _add_blend()
	add_child(s)
	_glows.append(s)


func _process(delta: float) -> void:
	_t += delta
	if _sun:
		# แสงหายใจช้า ๆ + ระยิบนิด ๆ (เมฆบัง)
		_sun.modulate.a = 0.82 + 0.12 * sin(_t * 0.5) + 0.06 * sin(_t * 1.7 + 1.3)
	for i in _glows.size():
		_glows[i].modulate.a = glow_color.a * (0.9 + 0.06 * sin(_t * 2.1 + i) + 0.04 * sin(_t * 7.3 + i * 2.0))


## สุ่มจุดในสี่เหลี่ยมคางหมู (4 จุด) สำหรับฝุ่น
static func _points_in_quad(q: PackedVector2Array, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2570
	for i in n:
		var u := rng.randf()
		var v := rng.randf()
		var top := q[0].lerp(q[1], u)
		var bottom := q[3].lerp(q[2], u)
		out.append(top.lerp(bottom, v))
	return out


static func _dot_texture(size: int) -> Texture2D:
	var tex := GradientTexture2D.new()
	tex.width = size
	tex.height = size
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	tex.gradient = gr
	return tex
