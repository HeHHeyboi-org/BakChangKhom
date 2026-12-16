# -*- coding: utf-8 -*-
"""[0.9.8 f] แผนที่หมู่บ้านแบบใหม่ (Assets/Map/map_bg.jpg · รันในโฟลเดอร์นี้: python3 gen_village_map.py <out>) — วาดเวกเตอร์สไตล์เดียวกับฉาก (bglib)
ตำแหน่งการ์ดต้องตรงกับ Scene/map.tscn (CARDS ด้านล่าง = มุมซ้ายบน · การ์ดย่อ 0.82 = 172×123)
บ้านยาย·ร้านขม = รั้วเดียวกันมุมซ้ายล่าง (บ้าน · หน้าบ้าน · ร้าน) · ป้ายชื่อบ้าน NPC ใส่เป็น Label ใน map.gd (ฟอนต์ไทย)
"""
import sys, math, random
from bglib import *
from props import *

CW, CH = 172, 123
CARDS = {
    "school": (52, 84), "temple": (292, 70), "market": (540, 84), "city": (930, 90), "sala": (720, 250),
    "home": (40, 408), "village": (226, 408), "shop": (412, 408),
}
COMPOUND = (22, 380, 588, 172)  # x y w h
HOUSES = [(150, 285, "#b0533a"), (470, 268, "#8a5a35"), (905, 410, "#b0533a"), (1010, 300, "#8a5a35")]


def ctr(k):
    x, y = CARDS[k]
    return (x + CW / 2, y + CH / 2)


def road(c, pts, w=26):
    for lw, col, a in ((w + 6, INK, 0.5), (w, rgb('#d9b27a'), 1.0)):
        c.set_line_width(lw * LW_K / 0.55 if False else lw)
        c.set_source_rgba(*col, a)
        c.move_to(*pts[0])
        for i in range(1, len(pts) - 1, 2):
            c.curve_to(*pts[i], *pts[i], *pts[i + 1])
        if len(pts) % 2 == 0:
            c.line_to(*pts[-1])
        c.stroke()
    c.set_line_width(2)
    c.set_source_rgba(1, 0.95, 0.85, 0.35)
    c.set_dash([8, 10])
    c.move_to(*pts[0])
    for i in range(1, len(pts) - 1, 2):
        c.curve_to(*pts[i], *pts[i], *pts[i + 1])
    c.stroke()
    c.set_dash([])


def tree_dot(c, x, y, r, seed):
    ellipse(c, x + 3, y + r * 0.7, r * 0.9, r * 0.35, INK, ink=False, alpha=0.18)
    blob(c, x, y, r, LEAF if seed % 3 else LEAF_D, lw=2, seed=seed)


def hut(c, x, y, roof):
    rect(c, x - 18, y - 4, 36, 24, rgb('#c08a58'), lw=2.2)
    poly(c, [(x - 24, y - 2), (x + 24, y - 2), (x, y - 22)], rgb(roof), lw=2.2)
    rect(c, x - 4, y + 6, 8, 14, rgb('#6e3f22'), lw=1.4)


def field(c, x, y, cols, rows):
    for i in range(cols):
        for j in range(rows):
            rect(c, x + i * 34, y + j * 24, 30, 20, rgb('#c9dc8a') if (i + j) % 2 else rgb('#b8d27a'), lw=1.6)


def scene_map():
    s, c = canvas()
    vgrad(c, 0, 0, W, H, rgb('#9fcf6f'), rgb('#86bd5c'))
    rr = random.Random(5)
    for i in range(380):
        x, y = rr.uniform(0, W), rr.uniform(40, H)
        ellipse(c, x, y, rr.uniform(4, 10), rr.uniform(2, 5), rgb('#7fb556') if i % 2 else rgb('#b0d880'), ink=False, alpha=0.5)
    # ภูเขาด้านบน
    vgrad(c, 0, 0, W, 60, rgb('#bfe3f5'), rgb('#d9efe0'))
    pts = [(0, 64)] + [(i * 96, 22 + (i % 3) * 10 + (8 if i % 2 else 0)) for i in range(13)] + [(W, 64)]
    poly(c, pts, rgb('#7fa98a'), lw=2.2)
    for i in range(13):
        poly(c, [(i * 96 - 14, 30 + (i % 3) * 10), (i * 96, 22 + (i % 3) * 10), (i * 96 + 14, 30 + (i % 3) * 10)], rgb('#f4f4f0'), ink=False)
    # แม่น้ำ (ซ้ายบน → ล่างกลาง ระหว่างรั้วบ้านกับลานกิจกรรม)
    rv = [(0, 250), (90, 262), (210, 300), (330, 338), (520, 350), (620, 372), (660, 470), (700, 560), (720, H)]
    for lw, col in ((40, rgb('#3f86c4')), (32, rgb('#6fb3e6'))):
        c.set_line_width(lw); c.set_source_rgb(*col)
        c.move_to(*rv[0])
        for p in rv[1:]:
            c.line_to(*p)
        c.stroke()
    for i in range(10):
        x = 40 + i * 70
        line(c, [(x, 268 + i * 9), (x + 20, 272 + i * 9)], 2, rgb('#dff1fb'), 0.8, wob=0)
    # ทุ่งนา
    field(c, 1000, 470, 4, 3); field(c, 610, 600, 3, 2); field(c, 240, 230, 2, 2)
    # ถนน: แยกกลางหมู่บ้าน
    J = (520, 300)
    road(c, [ctr("village"), (320, 330), J])
    road(c, [J, (300, 240), ctr("temple")])
    road(c, [J, (240, 220), ctr("school")])
    road(c, [J, (600, 240), ctr("market")])
    road(c, [J, (700, 320), ctr("sala")])
    road(c, [ctr("sala"), (900, 220), ctr("city")])
    # ทางหลวงออกเมือง (ขวา)
    c.set_line_width(30); c.set_source_rgb(*rgb('#8e939b')); c.move_to(*ctr("city")); c.line_to(W, 150); c.stroke()
    c.set_line_width(2); c.set_source_rgb(1, 1, 1); c.set_dash([10, 10]); c.move_to(*ctr("city")); c.line_to(W, 150); c.stroke(); c.set_dash([])
    # สะพาน
    for (bx, by, ang) in ((338, 340, 0.35),):
        c.save(); c.translate(bx, by); c.rotate(ang)
        rect(c, -26, -18, 52, 36, rgb('#a0703f'), lw=2.4)
        for k in range(5):
            line(c, [(-22 + k * 11, -18), (-22 + k * 11, 18)], 1.4, INK, 0.5, wob=0)
        c.restore()
    # รั้วบ้านยาย·ร้านขม
    x, y, w, h = COMPOUND
    rrect(c, x, y, w, h, 16, rgb('#c9e39a'), lw=3, alpha=0.9)
    for i in range(int(w / 18)):
        rect(c, x + 6 + i * 18, y - 8, 8, 14, rgb('#d9b27a'), lw=1.6)
    line(c, [(x, y), (x + w, y)], 3, rgb('#a0703f'), 1, wob=0)
    # บ้านเล็ก (บ้าน NPC) + ต้นไม้
    for hx, hy, roof in HOUSES:
        hut(c, hx, hy, roof)
    occupied = [(*CARDS[k], CW, CH) for k in CARDS] + [COMPOUND, (640, 450, 520, 200)]
    for i in range(70):
        x, y = rr.uniform(10, W - 10), rr.uniform(70, H - 10)
        if any(ox - 16 < x < ox + ow + 16 and oy - 16 < y < oy + oh + 16 for ox, oy, ow, oh in occupied):
            continue
        if any(abs(x - hx) < 40 and abs(y - hy) < 34 for hx, hy, _ in HOUSES):
            continue
        tree_dot(c, x, y, rr.uniform(9, 16), i)
    # กรอบไม้รอบแผนที่
    for (x, y, w, h) in ((0, 0, W, 12), (0, H - 12, W, 12), (0, 0, 12, H), (W - 12, 0, 12, H)):
        rect(c, x, y, w, h, WOOD, lw=2.4)
    return s


if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else 'out'
    finish(scene_map(), out + '/map_bg.jpg')
