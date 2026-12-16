"""[0.9.8 i] ไอคอนขนม 5 ชิ้น (แผงขนมในตลาด · SnackBook) — pycairo · 128×128 · เส้นหมึกหนาแบบไอคอนอื่นในเกม
รัน: python3 gen_snacks.py  → ../snack_<id>.png"""
import cairo, math, os
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
INK = (0.24, 0.13, 0.05)
S = 128

def new():
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S)
    c = cairo.Context(surf); c.set_line_join(cairo.LINE_JOIN_ROUND); c.set_line_cap(cairo.LINE_CAP_ROUND)
    return surf, c

def fill_stroke(c, rgb, w=5):
    c.set_source_rgb(*rgb); c.fill_preserve(); c.set_source_rgb(*INK); c.set_line_width(w); c.stroke()

def rrect(c, x, y, w, h, r):
    c.new_sub_path(); c.arc(x+w-r, y+r, r, -math.pi/2, 0); c.arc(x+w-r, y+h-r, r, 0, math.pi/2)
    c.arc(x+r, y+h-r, r, math.pi/2, math.pi); c.arc(x+r, y+r, r, math.pi, 1.5*math.pi); c.close_path()

def leaf_plate(c, y=96):
    c.save(); c.translate(64, y); c.scale(1, 0.32); c.arc(0, 0, 54, 0, 2*math.pi); c.restore()
    fill_stroke(c, (0.42, 0.66, 0.30), 4)

def khao_ji():
    s, c = new(); leaf_plate(c)
    for cx in (44, 84):
        c.save(); c.translate(cx, 70); c.scale(1, 0.72); c.arc(0, 0, 24, 0, 2*math.pi); c.restore()
        fill_stroke(c, (0.93, 0.74, 0.35))
        c.set_source_rgba(0.55, 0.30, 0.10, 0.8); c.set_line_width(3)
        for dx in (-10, 0, 10):
            c.move_to(cx+dx-4, 62); c.line_to(cx+dx+4, 76); c.stroke()
    c.set_source_rgb(*INK); c.set_line_width(4); c.move_to(64, 22); c.line_to(64, 104); c.stroke()  # ไม้เสียบ
    return s

def khao_tom_mat():
    s, c = new(); leaf_plate(c)
    rrect(c, 26, 40, 76, 50, 22); fill_stroke(c, (0.36, 0.58, 0.26))
    c.set_source_rgb(0.85, 0.80, 0.55); c.set_line_width(5)
    for x in (48, 80):
        c.move_to(x, 38); c.line_to(x, 92); c.stroke()
    c.set_source_rgb(*INK); c.set_line_width(2)
    for x in (48, 80):
        c.move_to(x-3, 38); c.line_to(x-3, 92); c.move_to(x+3, 38); c.line_to(x+3, 92); c.stroke()
    return s

def khanom_khrok():
    s, c = new(); leaf_plate(c, 98)
    for (cx, cy) in ((40, 78), (64, 70), (88, 78), (52, 90), (76, 90)):
        c.arc(cx, cy, 15, 0, 2*math.pi); fill_stroke(c, (0.96, 0.86, 0.62), 4)
        c.arc(cx, cy, 8, 0, 2*math.pi); c.set_source_rgb(0.98, 0.95, 0.85); c.fill()
        c.arc(cx+2, cy-3, 2.5, 0, 2*math.pi); c.set_source_rgb(0.35, 0.62, 0.30); c.fill()
    return s

def khanom_chan():
    s, c = new(); leaf_plate(c)
    x, y, w, h = 30, 36, 68, 54
    layers = 6
    for i in range(layers):
        col = (0.36, 0.70, 0.36) if i % 2 == 0 else (0.92, 0.95, 0.82)
        c.rectangle(x, y + i*h/layers, w, h/layers); c.set_source_rgb(*col); c.fill()
    rrect(c, x, y, w, h, 6); c.set_source_rgb(*INK); c.set_line_width(5); c.stroke()
    return s

def sangkhaya():
    s, c = new(); leaf_plate(c)
    rrect(c, 28, 54, 72, 34, 10); fill_stroke(c, (0.97, 0.96, 0.90))
    c.set_source_rgba(0.6, 0.55, 0.45, 0.6); c.set_line_width(2)
    for i in range(7):
        c.arc(36 + i*9, 74, 2.5, 0, 2*math.pi); c.stroke()
    rrect(c, 28, 38, 72, 22, 9); fill_stroke(c, (0.85, 0.60, 0.25))
    return s

for name, fn in [("khao_ji", khao_ji), ("khao_tom_mat", khao_tom_mat), ("khanom_khrok", khanom_khrok), ("khanom_chan", khanom_chan), ("sangkhaya", sangkhaya)]:
    fn().write_to_png(os.path.join(OUT, f"snack_{name}.png"))
print("ok")
