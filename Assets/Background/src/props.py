# -*- coding: utf-8 -*-
"""ของในฉาก (ผนังไม้ พื้น หน้าต่าง ชั้น คอม พัดลม ต้นไม้ ...) ใช้ซ้ำได้ทุกฉาก"""
import math, random
from bglib import *

WOOD = rgb('#9a5f34')
WOOD_D = rgb('#6e3f22')
WOOD_L = rgb('#c08050')
WALL = rgb('#8a5530')
FLOOR = rgb('#a4673a')
METAL = rgb('#3a3f48')
CREAM = rgb('#efe2c4')
LEAF = rgb('#4f9a3e')
LEAF_D = rgb('#2f6b2c')
SKY_T = rgb('#6db3e8')
SKY_B = rgb('#c9e8f5')


def plank_wall(c, x, y, w, h, base=WALL, pw=46, seed=1):
    rr = random.Random(seed)
    xx = x
    i = 0
    while xx < x + w:
        ww = min(pw + rr.randint(-6, 6), x + w - xx)
        col = shade(base, 0.92 + rr.uniform(-0.05, 0.06))
        rect(c, xx, y, ww, h, col, ink=False)
        grain(c, xx, y, ww, h, shade(base, 0.6), n=int(h / 40), seed=seed * 100 + i, alpha=0.25)
        # ขอบรับแสงซ้ายของแผ่น
        line(c, [(xx + 3, y), (xx + 3, y + h)], 2, light(col, 0.25), 0.5, wob=0.3)
        line(c, [(xx, y), (xx, y + h)], 2.4, INK, 0.75, wob=0.6)
        # หัวตะปู
        for ny in (y + 18, y + h - 18):
            ellipse(c, xx + ww / 2, ny, 2.2, 2.2, shade(base, 0.45), ink=False)
        xx += ww
        i += 1


def floor_planks(c, y0, vx=576, vy=-300, base=FLOOR, seed=3):
    vgrad(c, 0, y0, W, H - y0, shade(base, 0.85), light(base, 0.08))
    rr = random.Random(seed)
    # เส้นแผ่นไม้ลู่เข้าจุดหายลับ
    for k in range(-14, 15):
        bx = 576 + k * 92
        t = (y0 - vy) / (H + 40 - vy)
        tx = vx + (bx - vx) * t
        line(c, [(tx, y0), (bx, H + 40)], 2.0, INK, 0.45, wob=0.8)
    # รอยต่อแนวขวาง
    for r in range(4):
        yy = y0 + (H - y0) * (0.18 + r * 0.24)
        for _ in range(6):
            sx = rr.uniform(0, W)
            line(c, [(sx, yy), (sx + rr.uniform(30, 60), yy)], 1.6, INK, 0.3, wob=0.3)
    line(c, [(0, y0), (W, y0)], 3, INK, 1, wob=0.8)


def beam(c, x, y, w, h, col=WOOD_D):
    rect(c, x, y, w, h, col, lw=3)
    line(c, [(x + 4, y + 4), (x + w - 4, y + 4)], 2, light(col, 0.3), 0.6)
    line(c, [(x + 4, y + h - 4), (x + w - 4, y + h - 4)], 2, shade(col, 0.6), 0.6)


def louver(c, x, y, w, h, n=8):
    rect(c, x, y, w, h, shade(WALL, 0.45), lw=3)
    sw = w / n
    for i in range(n):
        rect(c, x + i * sw + sw * 0.3, y + 6, sw * 0.4, h - 12, CREAM, lw=1.6, wob=0.2)


def cloud(c, x, y, s=1.0, seed=0):
    for dx, dy, r in ((0, 0, 22), (24, -10, 26), (52, 0, 20), (26, 8, 20)):
        blob(c, x + dx * s, y + dy * s, r * s, rgb('#ffffff'), ink=False, bumps=5, seed=seed + dx)
    c.set_source_rgba(*INK, 0.35)


def palm(c, x, y, h, seed=0):
    rr = random.Random(seed)
    # ลำต้นโค้ง
    pts = []
    for i in range(9):
        t = i / 8
        pts.append((x + math.sin(t * 1.6) * h * 0.12, y - t * h))
    for i, (px, py) in enumerate(pts[:-1]):
        qx, qy = pts[i + 1]
        poly(c, [(px - 6, py), (px + 6, py), (qx + 5, qy), (qx - 5, qy)], rgb('#8b6a45'), lw=2, wob=0)
    tx, ty = pts[-1]
    for k in range(8):
        a = -math.pi / 2 + (k - 3.5) * 0.42 + rr.uniform(-0.1, 0.1)
        leaf(c, tx, ty, a + (math.pi if k < 4 else 0) * 0 + (0.9 if k >= 4 else -0.9) * 0.3, h * 0.42, 9,
             LEAF if k % 2 else LEAF_D, lw=2)


def tree(c, x, y, r, seed=0):
    rect(c, x - 7, y, 14, r * 1.1, rgb('#7a5636'), lw=2.4)
    for k, (dx, dy, rr) in enumerate(((0, -r * 0.3, r), (-r * 0.7, 0.1 * r, r * 0.7), (r * 0.7, 0.1 * r, r * 0.72),
                                       (0, -r * 0.95, r * 0.65))):
        blob(c, x + dx, y + dy, rr, LEAF_D if k == 0 else LEAF, lw=2.6, seed=seed + k)
    for k in range(5):
        a = k * 1.3 + seed
        ellipse(c, x + math.cos(a) * r * 0.5, y - r * 0.4 + math.sin(a) * r * 0.4, r * 0.18, r * 0.12,
                light(LEAF, 0.3), ink=False, alpha=0.8)


def house_far(c, x, y, w, h, roof=rgb('#b0533a')):
    rect(c, x, y, w, h, rgb('#a7774c'), lw=2.2)
    for i in range(int(w / 14)):
        line(c, [(x + 7 + i * 14, y + 3), (x + 7 + i * 14, y + h - 3)], 1, INK, 0.35, wob=0)
    poly(c, [(x - 12, y + 2), (x + w / 2, y - h * 0.75), (x + w + 12, y + 2)], roof, lw=2.4)
    rect(c, x + w * 0.4, y + h * 0.35, w * 0.2, h * 0.65, shade(rgb('#a7774c'), 0.5), lw=1.8)


def window_view(c, x, y, w, h, seed=0, sunset=False):
    """ทิวทัศน์นอกหน้าต่าง (ฟ้า ภูเขา บ้าน ต้นไม้) — clip อยู่ในกรอบ"""
    c.save()
    c.rectangle(x, y, w, h)
    c.clip()
    if sunset:
        vgrad(c, x, y, w, h, rgb('#f39a55'), rgb('#ffd88c'))
    else:
        vgrad(c, x, y, w, h, SKY_T, SKY_B)
    cloud(c, x + w * 0.15, y + h * 0.14, 0.9, seed)
    cloud(c, x + w * 0.6, y + h * 0.08, 0.7, seed + 9)
    hy = y + h * 0.55
    poly(c, [(x - 10, hy), (x + w * 0.3, hy - h * 0.18), (x + w * 0.55, hy - h * 0.08), (x + w * 0.85, hy - h * 0.22),
             (x + w + 10, hy - h * 0.05), (x + w + 10, hy + 40), (x - 10, hy + 40)], rgb('#7fae8c'), lw=2, wob=1)
    vgrad(c, x, hy + 20, w, h, rgb('#9ccc6a'), rgb('#7cb050'))
    house_far(c, x + w * 0.18, hy + 2, w * 0.3, h * 0.16)
    c.restore()


def window(c, x, y, w, h, seed=0, sunset=False, rail=True):
    window_view(c, x, y, w, h, seed, sunset)
    # กรอบไม้
    t = 16
    for (rx, ry, rw, rh) in ((x - t, y - t, w + 2 * t, t), (x - t, y + h, w + 2 * t, t + 4),
                              (x - t, y, t, h), (x + w, y, t, h)):
        rect(c, rx, ry, rw, rh, WOOD, lw=3)
    if rail:
        ry = y + h * 0.78
        rect(c, x, ry, w, 9, WOOD_L, lw=2.4)
        for i in range(int(w / 26) + 1):
            rect(c, x + 6 + i * 26, ry + 9, 8, y + h - ry - 9, WOOD_L, lw=2)


def shelf(c, x, y, w, d=14, col=WOOD):
    rect(c, x, y, w, d, col, lw=3)
    line(c, [(x + 3, y + 3), (x + w - 3, y + 3)], 2, light(col, 0.35), 0.7)
    # เงาใต้ชั้น
    rect(c, x + 4, y + d, w - 8, 10, INK, ink=False, alpha=0.22)
    for bx in (x + 16, x + w - 26):
        poly(c, [(bx, y + d), (bx + 10, y + d), (bx + 10, y + d + 22), (bx, y + d + 10)], shade(col, 0.7), lw=2)


def pc_tower(c, x, y, w, h, col=rgb('#2d3038'), led=rgb('#7cf0a8'), side=True):
    rect(c, x, y, w, h, col, lw=3)
    if side:
        poly(c, [(x, y), (x - w * 0.22, y + 6), (x - w * 0.22, y + h - 2), (x, y + h)], shade(col, 0.7), lw=2.6)
    rect(c, x + w * 0.15, y + h * 0.1, w * 0.7, h * 0.12, shade(col, 0.6), lw=1.6)
    for i in range(3):
        line(c, [(x + w * 0.2, y + h * (0.35 + i * 0.07)), (x + w * 0.8, y + h * (0.35 + i * 0.07))], 1.4, light(col, 0.3), 0.8, wob=0)
    ellipse(c, x + w * 0.5, y + h * 0.82, 3.2, 3.2, led, ink=False)
    line(c, [(x + w - 4, y + 4), (x + w - 4, y + h - 4)], 2, light(col, 0.25), 0.6, wob=0)


def pc_tower_white(c, x, y, w, h):
    pc_tower(c, x, y, w, h, rgb('#d9d6cf'), rgb('#59c8ff'))


def monitor(c, x, y, w, h, on=True, scr=rgb('#5fb0e8')):
    rect(c, x + w * 0.42, y + h, w * 0.16, h * 0.2, METAL, lw=2.4)
    rect(c, x + w * 0.25, y + h * 1.18, w * 0.5, h * 0.07, METAL, lw=2.4)
    rrect(c, x, y, w, h, 5, rgb('#25272d'), lw=3)
    if on:
        g = cairo.LinearGradient(x, y, x + w, y + h)
        g.add_color_stop_rgb(0, *light(scr, 0.25))
        g.add_color_stop_rgb(1, *scr)
        c.rectangle(x + 6, y + 6, w - 12, h - 12)
        c.set_source(g)
        c.fill()
        # แถบหน้าต่างบนจอ
        rect(c, x + 12, y + 12, w * 0.45, h * 0.35, CREAM, ink=False, alpha=0.85)
        rect(c, x + 12, y + 12, w * 0.45, 5, rgb('#e07a3a'), ink=False)
        poly(c, [(x + w - 30, y + 8), (x + w - 8, y + 8), (x + w - 8, y + 30)], rgb('#ffffff'), ink=False, alpha=0.25)
    else:
        rect(c, x + 6, y + 6, w - 12, h - 12, rgb('#1b1d22'), ink=False)
        poly(c, [(x + 10, y + h - 14), (x + w * 0.4, y + 10), (x + w * 0.5, y + 10), (x + 20, y + h - 14)], rgb('#ffffff'), ink=False, alpha=0.08)


def box(c, x, y, w, h, col=rgb('#c8935a'), tape=True):
    rect(c, x, y, w, h, col, lw=2.6)
    poly(c, [(x, y), (x + w, y), (x + w - 6, y - 8), (x + 6, y - 8)], light(col, 0.2), lw=2.2)
    if tape:
        rect(c, x + w * 0.42, y - 6, w * 0.16, h + 6, light(col, 0.35), ink=False, alpha=0.9)
    hatch(c, [(x, y), (x + w * 0.25, y), (x + w * 0.25, y + h), (x, y + h)], INK, 0.15)


def bin_(c, x, y, w, h, col=rgb('#3d6fa0')):
    rect(c, x, y, w, h, col, lw=2.6)
    rect(c, x + w * 0.3, y + h * 0.35, w * 0.4, h * 0.25, light(col, 0.45), lw=1.6)


def fan(c, cx, cy, r, floor_y):
    # ขาตั้ง
    rect(c, cx - 5, cy + r * 0.6, 10, floor_y - cy - r * 0.6 - 10, METAL, lw=2.4)
    ellipse(c, cx, floor_y - 8, r * 0.75, 10, METAL, lw=2.6)
    # ตะแกรง + ใบพัด
    ellipse(c, cx, cy, r, r, rgb('#d6dde3'), lw=3)
    for k in range(3):
        a = k * 2.094 + 0.4
        ca, sa = math.cos(a), math.sin(a)
        pts = [(cx, cy)]
        for i in range(9):
            t = -0.45 + i * 0.11
            rr_ = r * 0.85
            pts.append((cx + math.cos(a + t) * rr_, cy + math.sin(a + t) * rr_))
        poly(c, pts, rgb('#7fb2d6'), lw=2, wob=0)
    for k in range(10):
        a = k / 10 * 2 * math.pi
        line(c, [(cx, cy), (cx + math.cos(a) * r, cy + math.sin(a) * r)], 1.2, INK, 0.35, wob=0)
    for rr_ in (r * 0.45, r * 0.75):
        ellipse(c, cx, cy, rr_, rr_, None, lw=1.2)
    ellipse(c, cx, cy, r * 0.16, r * 0.16, rgb('#e07a3a'), lw=2.2)


def potted_plant(c, x, y, w, h, seed=0, pot=rgb('#c4683e')):
    """x,y = ซ้ายบนของพุ่ม · กระถางอยู่ล่างสุด (y+h)"""
    rr = random.Random(seed)
    px, pw, ph = x + w * 0.25, w * 0.5, h * 0.22
    py = y + h - ph
    bx, by = x + w / 2, py + 4
    for k in range(13):
        a = -math.pi / 2 + rr.uniform(-1.25, 1.25)
        L = h * rr.uniform(0.45, 0.75)
        leaf(c, bx + rr.uniform(-6, 6), by, a, L, w * 0.09 + rr.uniform(0, 4), LEAF if k % 3 else LEAF_D)
    poly(c, [(px - 4, py), (px + pw + 4, py), (px + pw - 6, py + ph), (px + 6, py + ph)], pot, lw=3)
    rect(c, px - 6, py - 4, pw + 12, 10, light(pot, 0.15), lw=2.4)
    hatch(c, [(px, py + 6), (px + pw * 0.3, py + 6), (px + pw * 0.3 - 3, py + ph), (px + 6, py + ph)], INK, 0.18)


def small_plant(c, x, y, w, h, seed=0):
    potted_plant(c, x, y, w, h, seed, pot=rgb('#e8d6b0'))


def desk(c, x, y, w, h, top=WOOD_L, legs=True, floor_y=None):
    rect(c, x, y, w, 16, top, lw=3)
    line(c, [(x + 4, y + 4), (x + w - 4, y + 4)], 2, light(top, 0.35), 0.8)
    rect(c, x + 6, y + 16, w - 12, h - 16, shade(top, 0.72), lw=3)
    # ลิ้นชัก
    n = max(1, int(w / 160))
    for i in range(n):
        dx = x + 20 + i * (w - 40) / n
        rect(c, dx, y + 26, (w - 40) / n - 14, h - 40, shade(top, 0.82), lw=2)
        rrect(c, dx + ((w - 40) / n - 14) / 2 - 12, y + 26 + (h - 40) / 2 - 3, 24, 6, 3, METAL, lw=1.4)


def keyboard(c, x, y, w):
    poly(c, [(x, y), (x + w, y), (x + w + 8, y + 14), (x - 8, y + 14)], rgb('#30333b'), lw=2.2)
    for i in range(int(w / 9)):
        line(c, [(x + 4 + i * 9, y + 4), (x + 2 + i * 9, y + 11)], 1.2, light(METAL, 0.4), 0.6, wob=0)


def lamp(c, x, y):
    """โคมตั้งโต๊ะ — x,y = จุดหลอดไฟ"""
    rect(c, x - 22, y + 82, 44, 10, METAL, lw=2.4)
    line(c, [(x, y + 82), (x - 18, y + 40), (x - 2, y + 4)], 5, METAL, 1, wob=0)
    line(c, [(x, y + 82), (x - 18, y + 40), (x - 2, y + 4)], 2.4, INK, 0.6, wob=0)
    poly(c, [(x - 22, y - 8), (x + 22, y - 8), (x + 32, y + 12), (x - 32, y + 12)], rgb('#e07a3a'), lw=2.6)
    ellipse(c, x, y + 12, 12, 5, rgb('#fff3c0'), lw=1.6)


def stool(c, x, y, floor_y, col=WOOD):
    ellipse(c, x, y, 30, 9, light(col, 0.1), lw=2.6)
    for dx in (-20, 20):
        line(c, [(x + dx, y + 6), (x + dx * 1.3, floor_y)], 6, shade(col, 0.8), 1, wob=0)
        line(c, [(x + dx, y + 6), (x + dx * 1.3, floor_y)], 2, INK, 0.7, wob=0)
    line(c, [(x - 24, y + (floor_y - y) * 0.6), (x + 24, y + (floor_y - y) * 0.6)], 4, shade(col, 0.7), 1, wob=0)


def tools_on_wall(c, x, y, w, h):
    """แผงเครื่องมือ (pegboard) + ไขควง คีม"""
    rect(c, x, y, w, h, rgb('#c9a777'), lw=3)
    for i in range(int(w / 16)):
        for j in range(int(h / 16)):
            ellipse(c, x + 8 + i * 16, y + 8 + j * 16, 1.6, 1.6, shade(rgb('#c9a777'), 0.55), ink=False)
    cols = [rgb('#e07a3a'), rgb('#3d6fa0'), rgb('#d8b23a'), rgb('#c0423a'), rgb('#4f9a3e')]
    n = int(w / 30)
    for i in range(n):
        tx = x + 18 + i * (w - 30) / max(1, n - 1)
        col = cols[i % len(cols)]
        if i % 3 == 2:  # คีม
            line(c, [(tx - 5, y + 20), (tx - 3, y + h * 0.7)], 4, col, 1, wob=0)
            line(c, [(tx + 5, y + 20), (tx + 3, y + h * 0.7)], 4, col, 1, wob=0)
            ellipse(c, tx, y + 18, 5, 5, METAL, lw=1.6)
        else:  # ไขควง
            rrect(c, tx - 5, y + 14, 10, h * 0.32, 4, col, lw=2)
            rect(c, tx - 1.5, y + 14 + h * 0.32, 3, h * 0.36, rgb('#b7bcc4'), lw=1.4)
