# -*- coding: utf-8 -*-
"""วาดพื้นหลังใหม่แบบวาดมือ (เวกเตอร์ล้วน แทนภาพ AI เดิม)
รัน: python3 gen_backgrounds.py [ชื่อฉาก ...] [--out โฟลเดอร์]
ตำแหน่งของที่ไหว (ต้นไม้ · พัดลม · แสงแดด) ต้องตรงกับ LivingScene.PRESETS ใน Scripts/Location/living_scene.gd
"""
import sys, os
from bglib import *
from props import *
from shop3d import scene_shop3d, SPOTS

FLOOR_Y = 500


def shop_base(c, variant='open'):
    sunset = variant == 'quiet'
    plank_wall(c, 0, 0, W, FLOOR_Y, seed=11)
    # คานหลังคา + ช่องลม
    beam(c, 0, 0, W, 26)
    poly(c, [(0, 26), (180, 26), (0, 120)], WOOD_D, lw=3)
    poly(c, [(W, 26), (W - 120, 26), (W, 90)], WOOD_D, lw=3)
    louver(c, 430, 60, 140, 44)
    louver(c, 600, 60, 140, 44)
    beam(c, 0, 118, 940, 18)
    floor_planks(c, FLOOR_Y)
    # หน้าต่างใหญ่ขวา (แสงเข้าจากตรงนี้)
    window(c, 962, 40, 220, 262, seed=4, sunset=sunset)
    c.save(); c.rectangle(962, 40, 220, 262); c.clip()
    tree(c, 1118, 95, 52, seed=5)                 # sway (1092,20,60,165)
    for k, bx in enumerate((975, 1020, 1070, 1120)):
        blob(c, bx, 262, 34, LEAF if k % 2 else LEAF_D, lw=2.4, seed=30 + k)   # sway (950,185,202,112)
    c.restore()
    rect(c, 962, 236, 220, 9, WOOD_L, lw=2.4)
    for i in range(9):
        rect(c, 968 + i * 26, 245, 8, 57, WOOD_L, lw=2)
    rect(c, 946, 302, 236, 20, WOOD, lw=3)
    rect(c, 946, 24, 236, 16, WOOD, lw=3)
    rect(c, 946, 40, 16, 262, WOOD, lw=3)


def shop_left(c, busy=False, empty=False):
    # ชั้นติดผนังซ้าย + ของ
    if not empty:
        tools_on_wall(c, 196, 150, 150, 104)
        for sy in (110, 210):
            shelf(c, 20, sy, 160)
        pc_tower(c, 36, 40, 38, 70); pc_tower_white(c, 92, 48, 34, 62); box(c, 138, 72, 36, 38)
        box(c, 30, 168, 56, 42, rgb('#d9a66a')); pc_tower(c, 108, 146, 34, 64, led=rgb('#ff9f5a'))
        # ตู้ชั้นกลาง
        rect(c, 372, 150, 380, 330, shade(WOOD, 0.8), lw=3)
        rect(c, 382, 160, 360, 310, shade(WALL, 0.55), ink=False)
        for sy in (228, 308, 388):
            shelf(c, 372, sy, 380, 12)
        rows = [228, 308, 388]
        kinds = [['box', 'pc', 'bin', 'box2', 'pcw', 'bin'], ['bin', 'box', 'pc', 'bin', 'box2', 'bin'], ['box2', 'pcw', 'bin', 'box', 'bin', 'pc']]
        bcol = [rgb('#3d6fa0'), rgb('#4f9a3e'), rgb('#c0423a'), rgb('#d8b23a')]
        for r, base in enumerate(rows):
            x = 390
            for i, k in enumerate(kinds[r]):
                if k == 'box':
                    box(c, x, base - 46, 50, 46, rgb('#c8935a')); x += 60
                elif k == 'box2':
                    box(c, x, base - 32, 42, 32, rgb('#d9a66a')); box(c, x + 6, base - 60, 30, 22, rgb('#c8935a'), tape=False); x += 52
                elif k == 'pc':
                    pc_tower(c, x, base - 62, 32, 62, side=False); x += 44
                elif k == 'pcw':
                    pc_tower_white(c, x, base - 58, 30, 58); x += 44
                else:
                    bin_(c, x, base - 34, 50, 34, bcol[(r + i) % 4]); x += 60
        for sx in (392, 610):
            rect(c, sx, 410, 120, 60, shade(WOOD, 0.9), lw=2.4)
            rrect(c, sx + 48, 436, 24, 6, 3, METAL, lw=1.4)
    # ชั้นเล็กมีต้นไม้ (sway 762,248,106,90)
    shelf(c, 760, 338, 112)
    small_plant(c, 770, 252, 90, 88, seed=8)
    # โต๊ะซ่อมซ้ายหน้า
    if not empty:
        desk(c, -10, 382, 540, 150)
        lamp(c, 112, 292)                               # glow (112,292)
        monitor(c, 170, 290, 120, 74)
        keyboard(c, 180, 386 - 16, 100)
        pc_tower(c, 330, 296, 52, 86, led=rgb('#7cf0a8'))
        # ชิ้นส่วนบนโต๊ะ
        rect(c, 400, 366, 70, 12, rgb('#2f6b4a'), lw=2)          # แรม/บอร์ด
        for i in range(5):
            rect(c, 404 + i * 13, 368, 8, 6, rgb('#d8b23a'), ink=False)
        ellipse(c, 488, 372, 12, 6, rgb('#b7bcc4'), lw=1.8)
        stool(c, 280, 548, 620)
    if busy:
        monitor(c, 40, 300, 110, 70, scr=rgb('#7cc9a0'))
        box(c, 560, 520, 90, 70, rgb('#c8935a'))
        box(c, 600, 470, 70, 52, rgb('#d9a66a'))
        pc_tower(c, 690, 470, 46, 92)


def shop_right(c):
    fan(c, 829, 438, 43, 590)                          # fan (829,438,43)
    potted_plant(c, 1028, 290, 124, 230, seed=12)     # sway (1030,290,122,185)


def sun_patch(c, alpha=0.18):
    poly(c, [(950, 322), (1100, 322), (1060, 640), (640, 640)], rgb('#fff1c2'), ink=False, alpha=alpha, wob=0)


def scene_shop(variant='open'):
    s, c = canvas()
    shop_base(c, variant)
    shop_left(c, busy=variant == 'busy', empty=variant == 'empty')
    shop_right(c)
    if variant != 'quiet':
        sun_patch(c)
    else:
        rect(c, 0, 0, W, H, rgb('#ff8a3a'), ink=False, alpha=0.16)
    return s



# ---------------- ฉากนอกบ้าน ----------------
def sky(c, y1, top=SKY_T, bot=SKY_B, clouds=((140, 70, 1.1), (520, 40, 0.8), (880, 90, 1.0))):
    vgrad(c, 0, 0, W, y1, top, bot)
    for i, (x, y, k) in enumerate(clouds):
        cloud(c, x, y, k, seed=i * 5)


def hills(c, y, col=rgb('#86b38f'), col2=rgb('#a7c9a0'), seed=0):
    rr = random.Random(seed)
    pts = [(-20, y + 40)]
    for i in range(9):
        pts.append((i * 150 - 20, y - rr.uniform(20, 80)))
    pts += [(W + 20, y - 30), (W + 20, y + 40)]
    poly(c, pts, col2, lw=2.2, wob=1.5)
    pts = [(-20, y + 50)]
    for i in range(7):
        pts.append((i * 200 + 60, y - rr.uniform(0, 40)))
    pts += [(W + 20, y), (W + 20, y + 50)]
    poly(c, pts, col, lw=2.4, wob=1.5)


def stilt_house(c, x, y, w, h, flip=False, seed=0):
    """บ้านไม้ใต้ถุนสูง — x,y = ซ้ายบนของตัวบ้าน"""
    wood = rgb('#8a5a35')
    for px in (x + 10, x + w * 0.5, x + w - 18):
        rect(c, px, y + h, 10, h * 0.55, shade(wood, 0.8), lw=2.4)
    rect(c, x, y, w, h, wood, lw=3)
    for i in range(int(w / 16)):
        line(c, [(x + 8 + i * 16, y + 4), (x + 8 + i * 16, y + h - 4)], 1.3, INK, 0.35, wob=0.3)
    rect(c, x + w * 0.15, y + h * 0.25, w * 0.22, h * 0.45, shade(wood, 0.45), lw=2.4)
    rect(c, x + w * 0.6, y + h * 0.25, w * 0.22, h * 0.45, shade(wood, 0.45), lw=2.4)
    rect(c, x - 8, y + h - 6, w + 16, 8, light(wood, 0.15), lw=2.4)
    roof = rgb('#a24a32')
    poly(c, [(x - 26, y + 4), (x + w * 0.5, y - h * 0.85), (x + w + 26, y + 4)], roof, lw=3)
    for i in range(1, 6):
        t = i / 6
        line(c, [(x - 26 + (w * 0.5 + 26) * t, y + 4 - (h * 0.85 + 4) * t * 0 ), (x + w * 0.5, y - h * 0.85)], 1.2, shade(roof, 0.6), 0.5, wob=0)
    hatch(c, [(x, y), (x + w * 0.3, y), (x + w * 0.3, y + h), (x, y + h)], INK, 0.12)
    # บันได
    sx = x + w - 6 if not flip else x - 30
    for k in range(5):
        line(c, [(sx, y + h + k * 14), (sx + 30, y + h + k * 14)], 3, shade(wood, 0.7), 1, wob=0)
    line(c, [(sx, y + h), (sx + (0 if flip else 30), y + h * 1.55)], 3, INK, 0.8, wob=0)


def spirit_house(c, x, y):
    rect(c, x - 5, y + 40, 10, 70, rgb('#d9c7a0'), lw=2.4)
    rect(c, x - 24, y + 30, 48, 12, rgb('#d9c7a0'), lw=2.4)
    rect(c, x - 18, y, 36, 30, rgb('#e8b93c'), lw=2.4)
    poly(c, [(x - 26, y + 2), (x, y - 26), (x + 26, y + 2)], rgb('#c0423a'), lw=2.4)
    line(c, [(x, y - 26), (x, y - 40)], 2.4, rgb('#e8b93c'), 1, wob=0)
    for dx in (-10, 10):
        ellipse(c, x + dx, y + 26, 3, 3, rgb('#ff7ab0'), ink=False)


def fence(c, x0, x1, y, h=46, col=rgb('#c49a68')):
    line(c, [(x0, y + h * 0.3), (x1, y + h * 0.3)], 5, col, 1, wob=0.5)
    line(c, [(x0, y + h * 0.7), (x1, y + h * 0.7)], 5, col, 1, wob=0.5)
    x = x0
    while x < x1:
        poly(c, [(x, y + 6), (x + 5, y), (x + 10, y + 6), (x + 10, y + h), (x, y + h)], col, lw=2)
        x += 22


def flower_bush(c, x, y, r, seed=0):
    blob(c, x, y, r, LEAF_D, lw=2.4, seed=seed)
    rr = random.Random(seed)
    for _ in range(7):
        a = rr.uniform(0, 6.28); d = rr.uniform(0, r * 0.75)
        ellipse(c, x + math.cos(a) * d, y + math.sin(a) * d * 0.8, 5, 5, rgb('#ff7ab0'), lw=1.4)


def tufts(c, y0, y1, xs=((0, 330), (830, 1152)), n=40, seed=0, col=rgb('#4f8a36')):
    rr = random.Random(seed)
    for _ in range(n):
        lo, hi = rr.choice(xs)
        x = rr.uniform(lo, hi); y = rr.uniform(y0, y1)
        k = 0.6 + (y - y0) / (y1 - y0 + 1)
        for a in (-0.5, -0.15, 0.2, 0.55):
            line(c, [(x, y), (x + math.sin(a) * 12 * k, y - 14 * k)], 1.8, col, 0.9, wob=0)


def chicken(c, x, y):
    ellipse(c, x, y, 14, 10, rgb('#f4efe3'), lw=2)
    ellipse(c, x + 12, y - 9, 6, 6, rgb('#f4efe3'), lw=2)
    poly(c, [(x + 17, y - 9), (x + 23, y - 7), (x + 17, y - 5)], rgb('#e8a33c'), lw=1.4, wob=0)
    ellipse(c, x + 12, y - 15, 3, 3, rgb('#d23c32'), ink=False)
    line(c, [(x - 3, y + 9), (x - 4, y + 18)], 1.8, INK, 1, wob=0)
    line(c, [(x + 4, y + 9), (x + 5, y + 18)], 1.8, INK, 1, wob=0)


def road(c, top_x0, top_x1, y0, col=rgb('#d9ac78')):
    poly(c, [(top_x0, y0), (top_x1, y0), (W + 120, H + 10), (-120, H + 10)], col, lw=2.6, wob=2)
    rr = random.Random(2)
    for _ in range(40):
        x = rr.uniform(0, W); y = rr.uniform(y0 + 20, H)
        line(c, [(x, y), (x + rr.uniform(6, 18), y)], 1.4, shade(col, 0.7), 0.5, wob=0)


def pole(c, x, y0, y1):
    rect(c, x - 4, y0, 8, y1 - y0, rgb('#8e8a84'), lw=2.2)
    rect(c, x - 22, y0 + 12, 44, 6, rgb('#8e8a84'), lw=2)


def scene_village():
    s, c = canvas()
    sky(c, 330)
    hills(c, 300, seed=3)
    vgrad(c, 0, 300, W, 348, rgb('#9ccc6a'), rgb('#7cb050'))
    road(c, 520, 640, 300)
    for x in (90, 1000):
        palm(c, x, 330, 190, seed=x)
    stilt_house(c, 40, 160, 260, 110, seed=1)
    stilt_house(c, 840, 180, 230, 100, flip=True, seed=2)
    tree(c, 350, 220, 60, seed=9); tree(c, 780, 240, 46, seed=11)
    pole(c, 700, 150, 330); pole(c, 430, 170, 330)
    line(c, [(430, 178), (560, 196), (700, 158)], 1.6, INK, 0.7, wob=0)
    line(c, [(430, 186), (560, 206), (700, 166)], 1.6, INK, 0.7, wob=0)
    house_far(c, 590, 264, 70, 30)
    tufts(c, 330, 600, ((0, 300), (860, 1152)), 60, 1)
    rect(c, 40, 330, 280, 16, INK, ink=False, alpha=0.12); rect(c, 820, 336, 270, 16, INK, ink=False, alpha=0.12)
    fence(c, 0, 330, 420); fence(c, 860, W, 420)
    spirit_house(c, 160, 400)
    flower_bush(c, 360, 470, 44, 1); flower_bush(c, 1060, 480, 56, 2); flower_bush(c, 790, 470, 36, 3)
    potted_plant(c, 940, 470, 90, 140, seed=5)
    chicken(c, 520, 560); chicken(c, 600, 590)
    return s


def scene_market():
    s, c = canvas()
    sky(c, 330)
    hills(c, 300, seed=5)
    vgrad(c, 0, 300, W, 348, rgb('#9ccc6a'), rgb('#7cb050'))
    road(c, 500, 660, 300)
    stilt_house(c, 30, 170, 240, 100, seed=1)
    stilt_house(c, 880, 170, 230, 100, flip=True, seed=2)
    palm(c, 330, 330, 170, seed=4); palm(c, 1110, 330, 200, seed=6)
    tree(c, 780, 250, 44, seed=13)
    tufts(c, 330, 640, ((0, 280), (900, 1152)), 50, 2)
    for i, (x, y, w, top) in enumerate(((140, 420, 220, rgb('#6b4fa0')), (500, 360, 160, rgb('#e07a3a')), (860, 420, 220, rgb('#c0423a')))):
        stall(c, x, y, w, top, seed=i)
    flower_bush(c, 60, 560, 50, 4); flower_bush(c, 1100, 580, 56, 5)
    return s


def stall(c, x, y, w, top, seed=0):
    h = w * 0.55
    for px in (x + 8, x + w - 16):
        rect(c, px, y - h * 0.9, 8, h * 0.9 + h * 0.55, WOOD_D, lw=2)
    # หลังคาผ้าลายทาง
    n = 7
    for i in range(n):
        col = top if i % 2 == 0 else CREAM
        x0 = x - 12 + i * (w + 24) / n
        poly(c, [(x0, y - h), (x0 + (w + 24) / n, y - h), (x0 + (w + 24) / n, y - h + 30), (x0, y - h + 30)], col, lw=2, wob=0.3)
        ellipse(c, x0 + (w + 24) / n / 2, y - h + 30, (w + 24) / n / 2, 8, col, lw=2)
    # โต๊ะ
    rect(c, x - 6, y, w + 12, 14, WOOD_L, lw=2.6)
    rect(c, x, y + 14, w, h * 0.45, WOOD, lw=2.6)
    rr = random.Random(seed)
    for i in range(int(w / 30)):
        k = rr.choice(['box', 'bin', 'pc'])
        bx = x + 6 + i * 30
        if k == 'box': box(c, bx, y - 22, 24, 22, tape=False)
        elif k == 'bin': bin_(c, bx, y - 18, 26, 18, rr.choice([rgb('#3d6fa0'), rgb('#4f9a3e'), rgb('#d8b23a')]))
        else: pc_tower(c, bx + 4, y - 34, 18, 34, side=False)


def scene_path_sunset():
    s, c = canvas()
    vgrad(c, 0, 0, W, 330, rgb('#f2874a'), rgb('#ffd27f'))
    ellipse(c, 576, 300, 70, 70, rgb('#fff0b0'), ink=False)
    ellipse(c, 576, 300, 100, 100, rgb('#fff0b0'), ink=False, alpha=0.25)
    for x, y, k in ((160, 90, 1.2), (860, 60, 1.0), (1000, 140, 0.8)):
        for dx, dy, r in ((0, 0, 22), (26, -8, 26), (54, 0, 20)):
            blob(c, x + dx * k, y + dy * k, r * k, rgb('#ffc28a'), ink=False, bumps=5, seed=int(x + dx))
    hills(c, 320, col=rgb('#6a5a6a'), col2=rgb('#8f7584'), seed=8)
    for x in (100, 230, 900, 1010, 1080):
        palm(c, x, 330, 140 + (x % 70), seed=x)
    vgrad(c, 0, 320, W, 328, rgb('#c9b04a'), rgb('#9a8a32'))
    # นาข้าว เป็นแถว
    rr = random.Random(4)
    for r in range(10):
        y = 334 + r * r * 3.2
        for i in range(60):
            x = rr.uniform(0, W)
            line(c, [(x, y), (x + rr.uniform(-3, 3), y - 6 - r * 1.4)], 1.4, rgb('#6f7a22'), 0.6, wob=0)
    road(c, 556, 600, 322, col=rgb('#c98e5a'))
    for x in (60, 1090):
        for k in range(8):
            leaf(c, x, 648, -math.pi / 2 + (k - 3.5) * 0.25, 120 + k * 6, 7, rgb('#5c7a2a'), lw=1.8)
    rect(c, 0, 0, W, H, rgb('#ff8a3a'), ink=False, alpha=0.08)
    return s


# ---------------- ฉากในห้อง ----------------
def room_shell(c, floor_y=480, win_l=True, win_r=True, sunset=False):
    plank_wall(c, 0, 0, W, floor_y, seed=21)
    beam(c, 0, 0, W, 26)
    louver(c, 440, 46, 120, 40); louver(c, 600, 46, 120, 40)
    beam(c, 0, 100, W, 16)
    floor_planks(c, floor_y)
    if win_l:
        window(c, 30, 150, 150, 210, seed=2, sunset=sunset)
    if win_r:
        window(c, 970, 150, 150, 210, seed=6, sunset=sunset)


def broom(c, x, floor_y):
    line(c, [(x, floor_y - 150), (x + 14, floor_y - 40)], 5, rgb('#b98a52'), 1, wob=0)
    line(c, [(x, floor_y - 150), (x + 14, floor_y - 40)], 1.6, INK, 0.7, wob=0)
    poly(c, [(x + 2, floor_y - 44), (x + 26, floor_y - 44), (x + 34, floor_y), (x - 6, floor_y)], rgb('#d9b45a'), lw=2.2)


def scene_home():
    """ในบ้านยาย — ประตูออกหน้าบ้านอยู่ขวา (ตรงปุ่ม Door ใน Home.tscn 985–1145 × 100–495)"""
    from shop3d import outside_view
    s, c = canvas()
    room_shell(c, win_r=False)
    # ช่องประตูเปิดออกหน้าบ้าน
    dx, dy, dw, dh = 1000, 118, 132, 362
    c.save(); c.rectangle(dx, dy, dw, dh); c.clip()
    outside_view(c, dx, dy, dw, dh, door=True)
    for k in range(2):
        blob(c, dx + 20 + k * 90, dy + dh * 0.62, 34, LEAF_D, lw=2, seed=70 + k)
    c.restore()
    for r in ((dx - 16, dy - 16, dw + 32, 16), (dx - 16, dy, 16, dh), (dx + dw, dy, 16, dh)):
        rect(c, *r, WOOD, lw=3)
    poly(c, [(dx, dy), (dx - 70, dy + 24), (dx - 70, dy + dh + 10), (dx, dy + dh)], shade(WALL, 0.75), lw=3)   # บานประตูเปิด
    poly(c, [(dx - 12, dy + 60), (dx - 58, dy + 78), (dx - 58, dy + 190), (dx - 12, dy + 176)], shade(WALL, 0.88), lw=2)
    # หิ้งพระ + รูปครอบครัว + ตู้ไม้
    shelf(c, 250, 200, 120)
    rect(c, 290, 150, 40, 50, rgb('#e8b93c'), lw=2.2)
    poly(c, [(284, 152), (310, 134), (336, 152)], rgb('#c0423a'), lw=2)
    rect(c, 470, 150, 96, 72, rgb('#e8dcc0'), lw=2.6); rect(c, 482, 162, 72, 48, rgb('#9cc6d6'), ink=False)
    ellipse(c, 506, 190, 9, 12, rgb('#7a5636'), ink=False); ellipse(c, 530, 188, 8, 11, rgb('#3a3f48'), ink=False)
    rect(c, 700, 260, 170, 220, rgb('#8a5530'), lw=3)                  # ตู้ไม้
    rect(c, 712, 274, 70, 196, shade(rgb('#8a5530'), 0.85), lw=2); rect(c, 788, 274, 70, 196, shade(rgb('#8a5530'), 0.85), lw=2)
    ellipse(c, 776, 372, 4, 4, rgb('#d8b23a'), lw=1.4); ellipse(c, 794, 372, 4, 4, rgb('#d8b23a'), lw=1.4)
    rect(c, 720, 236, 44, 24, rgb('#c4683e'), lw=2); ellipse(c, 820, 248, 16, 12, rgb('#f4efe3'), lw=2)
    # เสื่อ + โต๊ะเตี้ย
    poly(c, [(300, 560), (760, 560), (820, 640), (240, 640)], rgb('#d9b45a'), lw=2.6)
    for i in range(1, 12):
        line(c, [(300 + i * 38, 560), (240 + i * 48.3, 640)], 1.2, shade(rgb('#d9b45a'), 0.7), 0.7, wob=0)
    rect(c, 300, 530, 150, 14, WOOD_L, lw=2.6)
    for px in (310, 432):
        rect(c, px, 544, 9, 26, WOOD, lw=2)
    ellipse(c, 350, 524, 16, 6, rgb('#f4efe3'), lw=2); ellipse(c, 400, 522, 20, 7, rgb('#c4683e'), lw=2)
    broom(c, 930, 480)
    potted_plant(c, 196, 360, 90, 140, seed=3)
    return s


def scene_khom_room():
    s, c = canvas()
    room_shell(c, win_r=True, win_l=True)
    # โปสเตอร์ · ปฏิทิน
    rect(c, 630, 150, 60, 80, rgb('#2f4f8a'), lw=2.6); ellipse(c, 660, 180, 16, 16, rgb('#ffd27f'), ink=False)
    rect(c, 770, 160, 46, 60, CREAM, lw=2.4); rect(c, 770, 160, 46, 14, rgb('#c0423a'), lw=2)
    for i in range(3):
        for j in range(4):
            rect(c, 776 + j * 10, 180 + i * 12, 6, 6, shade(CREAM, 0.7), ink=False)
    # โต๊ะคอมเล็ก
    desk(c, 330, 380, 300, 100)
    monitor(c, 390, 290, 110, 70, on=False)
    keyboard(c, 400, 368, 80)
    pc_tower_white(c, 540, 300, 40, 80)
    fan(c, 760, 410, 34, 500)
    # ที่นอน + หมอน
    poly(c, [(80, 560), (560, 560), (600, 630), (40, 630)], rgb('#4f7fb5'), lw=2.6)
    poly(c, [(120, 560), (300, 560), (300, 630), (90, 630)], rgb('#e07a3a'), lw=2.4)
    rrect(c, 120, 540, 90, 30, 10, CREAM, lw=2.4)
    broom(c, 920, 480)
    for i in range(4):
        rect(c, 700 + i * 22, 600 - i * 8, 20, 8 + i * 8, [rgb('#3d6fa0'), rgb('#c0423a'), rgb('#d8b23a'), rgb('#4f9a3e')][i], lw=1.6)
    return s


def scene_storeroom():
    s, c = canvas()
    plank_wall(c, 0, 0, W, 480, base=shade(WALL, 0.85), seed=31)
    beam(c, 0, 0, W, 26); beam(c, 0, 100, W, 16)
    floor_planks(c, 480, base=shade(FLOOR, 0.85))
    window(c, 40, 150, 130, 180, seed=3)
    for sy in (210, 300, 390):
        shelf(c, 260, sy, 640)
    rr = random.Random(9)
    for sy in (210, 300, 390):
        x = 270
        while x < 870:
            k = rr.choice(['box', 'bin', 'box', 'pc'])
            if k == 'box':
                h = rr.choice([40, 54]); box(c, x, sy - h, 56, h, rr.choice([rgb('#c8935a'), rgb('#d9a66a')])); x += 66
            elif k == 'bin':
                bin_(c, x, sy - 34, 54, 34, rr.choice([rgb('#3d6fa0'), rgb('#4f9a3e'), rgb('#c0423a')])); x += 64
            else:
                pc_tower(c, x, sy - 66, 34, 66, side=False); x += 46
    for x, y, w, h in ((300, 420, 120, 90), (440, 440, 90, 70), (700, 420, 140, 100), (980, 420, 110, 80), (1000, 360, 80, 60)):
        box(c, x, y, w, h)
    # หลอดไฟห้อย
    line(c, [(576, 26), (576, 70)], 2, INK, 1, wob=0)
    ellipse(c, 576, 80, 12, 12, rgb('#fff3c0'), lw=2)
    ellipse(c, 576, 80, 60, 60, rgb('#fff3c0'), ink=False, alpha=0.15)
    broom(c, 200, 480)
    rect(c, 0, 0, W, H, rgb('#3a2010'), ink=False, alpha=0.12)
    return s


def scene_school():
    s, c = canvas()
    plank_wall(c, 0, 0, W, 470, base=rgb('#c9a77a'), seed=41)
    beam(c, 0, 0, W, 24)
    floor_planks(c, 470, base=rgb('#b07a48'))
    for x in (30, 200):
        window(c, x, 120, 130, 180, seed=x)
        for i in range(5):
            line(c, [(x, 120 + i * 36), (x + 130, 120 + i * 36)], 3, WOOD, 1, wob=0)
    # กระดาน
    rect(c, 480, 110, 360, 200, WOOD, lw=3)
    rect(c, 494, 124, 332, 172, rgb('#2f5a44'), lw=2.4)
    line(c, [(520, 160), (640, 160)], 2.2, CREAM, 0.8); line(c, [(520, 190), (700, 190)], 2.2, CREAM, 0.8)
    rect(c, 520, 220, 70, 46, None, lw=2); line(c, [(540, 266), (540, 280)], 2, CREAM, 0.8)
    rect(c, 480, 310, 360, 10, WOOD_L, lw=2)
    # ตู้หนังสือ + ลูกโลก
    rect(c, 900, 140, 180, 330, WOOD, lw=3)
    for sy in (210, 290, 370):
        shelf(c, 900, sy, 180, 10)
        for i in range(8):
            rect(c, 910 + i * 20, sy - 50 + (i % 3) * 6, 16, 50 - (i % 3) * 6, [rgb('#c0423a'), rgb('#3d6fa0'), rgb('#d8b23a'), rgb('#4f9a3e')][i % 4], lw=1.6)
    ellipse(c, 990, 112, 22, 22, rgb('#59a0d8'), lw=2.4)
    # โต๊ะคอมเป็นแถว
    for r, (y, x0) in enumerate(((430, 40), (530, 0))):
        desk(c, x0, y, 760, 70)
        for i in range(5):
            monitor(c, x0 + 40 + i * 140, y - 74, 90, 58, scr=rgb('#8cc6ea'))
            keyboard(c, x0 + 50 + i * 140, y - 14, 70)
    return s


def scene_office():
    s, c = canvas()
    rect(c, 0, 0, W, H, rgb('#1f2a44'), ink=False)
    # หน้าต่างกระจกกว้าง วิวเมืองกลางคืน
    vgrad(c, 0, 20, W, 330, rgb('#1b2346'), rgb('#3b3f6e'))
    rr = random.Random(5)
    x = 0
    while x < W:
        w = rr.randint(40, 90); h = rr.randint(80, 260)
        rect(c, x, 350 - h, w, h, rgb('#2a3158'), lw=2)
        for i in range(int(w / 12)):
            for j in range(int(h / 18)):
                if rr.random() < 0.45:
                    rect(c, x + 4 + i * 12, 350 - h + 6 + j * 18, 6, 9, rgb('#ffd27f'), ink=False, alpha=0.8)
        x += w + rr.randint(0, 10)
    for i in range(0, W, 192):
        rect(c, i, 20, 10, 330, rgb('#4a5060'), lw=2)
    rect(c, 0, 340, W, 14, rgb('#4a5060'), lw=2)
    rect(c, 0, 0, W, 20, rgb('#3a4050'), lw=2)
    vgrad(c, 0, 354, W, 300, rgb('#2a3350'), rgb('#3a4565'))
    for i in range(12):
        line(c, [(576 + (i - 6) * 40, 354), (576 + (i - 6) * 160, H)], 1.4, INK, 0.4, wob=0)
    # โต๊ะทำงาน
    for x0, y0, k in ((40, 420, 0.9), (380, 400, 1.0), (760, 420, 0.9)):
        w = 330 * k
        rect(c, x0, y0, w, 14, rgb('#6b5a4a'), lw=2.6)
        rect(c, x0 + 10, y0 + 14, 12, 120, rgb('#3a3a44'), lw=2); rect(c, x0 + w - 22, y0 + 14, 12, 120, rgb('#3a3a44'), lw=2)
        monitor(c, x0 + w * 0.3, y0 - 92, 130 * k, 80 * k, scr=rgb('#3d8ed8'))
        keyboard(c, x0 + w * 0.32, y0 - 10, 90)
        ellipse(c, x0 + w * 0.85, y0 - 8, 9, 8, rgb('#f4efe3'), lw=1.6)
    # เก้าอี้
    rrect(c, 520, 470, 80, 90, 14, rgb('#222630'), lw=2.6)
    rect(c, 556, 560, 8, 40, METAL, lw=1.8)
    ellipse(c, 560, 604, 44, 8, METAL, lw=2)
    potted_plant(c, 1060, 380, 90, 160, seed=7)
    return s


def scene_year_after():
    s, c = canvas()
    shop_base(c, 'open')
    shop_left(c)
    # โต๊ะยาว (มุมคอเวิร์กกิ้ง) แทนพัดลม
    for y, x0 in ((540, 560),):
        desk(c, x0, y, 420, 90, top=rgb('#d8a86a'))
        for i in range(3):
            monitor(c, x0 + 30 + i * 130, y - 70, 90, 56, scr=rgb('#8cc6ea'))
    for x in (610, 740, 870):
        stool(c, x, 610, 648)
    potted_plant(c, 1028, 290, 124, 230, seed=12)
    rect(c, 560, 150, 140, 60, rgb('#e8dcc0'), lw=2.6)          # ป้ายผ้าใหม่
    for i in range(5):
        line(c, [(574 + i * 24, 172), (590 + i * 24, 172)], 3, rgb('#c0423a'), 1, wob=0)
    for i in range(10):
        ellipse(c, 80 + i * 90, 140 + (i % 2) * 10, 6, 8, [rgb('#ff7ab0'), rgb('#ffd27f'), rgb('#7fd0ff')][i % 3], lw=1.4)
    line(c, [(80 + i * 90, 132 + (i % 2) * 10) for i in range(10)], 1.4, INK, 0.7, wob=0)
    sun_patch(c, 0.14)
    return s


def scene_city():
    """เมือง — ตึกตรงกับปุ่มใน City.tscn: ออฟฟิศ 60–360 · ร้านอะไหล่ 430–740 · คาเฟ่ 790–1120 · รถตู้ 470–690"""
    s, c = canvas()
    sky(c, 420, clouds=((150, 50, 1.0), (640, 30, 0.8), (980, 70, 1.1)))
    rr = random.Random(12)
    x = -20
    while x < W:   # ตึกไกล
        w = rr.randint(70, 130); h = rr.randint(160, 330)
        rect(c, x, 505 - h, w, h, rgb('#b9cde0'), lw=2)
        for j in range(int(h / 30)):
            line(c, [(x + 8, 505 - h + 14 + j * 30), (x + w - 8, 505 - h + 14 + j * 30)], 1.2, rgb('#9fb6cc'), 1, wob=0)
        x += w + rr.randint(-10, 20)
    # ออฟฟิศ (ตึกกระจกสูง)
    rect(c, 60, 70, 300, 435, rgb('#4f86c6'), lw=3)
    for j in range(9):
        for i in range(5):
            rect(c, 76 + i * 56, 88 + j * 42, 46, 32, rgb('#cfe6f5'), lw=1.8)
            line(c, [(80 + i * 56, 116 + j * 42), (96 + i * 56, 92 + j * 42)], 2, rgb('#ffffff'), 0.5, wob=0)
    rect(c, 160, 440, 100, 65, rgb('#2f4f7a'), lw=2.6); line(c, [(210, 440), (210, 505)], 2, INK, 0.8)
    rect(c, 120, 420, 180, 18, rgb('#24303f'), lw=2); line(c, [(140, 429), (280, 429)], 3, rgb('#59c8ff'), 1, wob=0)
    hatch(c, [(60, 70), (110, 70), (110, 505), (60, 505)], INK, 0.12)
    # ร้านอะไหล่คอม (ตึกแถว 2 ชั้น · ผ้าใบฟ้า · ตู้โชว์จอ)
    rect(c, 430, 230, 310, 275, rgb('#efe2c4'), lw=3)
    for i in range(3):
        rect(c, 450 + i * 98, 250, 76, 70, rgb('#cfe6f5'), lw=2)
    rect(c, 470, 330, 230, 30, rgb('#24303f'), lw=2.4)                              # ป้ายร้าน
    rect(c, 490, 338, 40, 14, rgb('#7cf0a8'), lw=1.4); rect(c, 540, 338, 140, 14, rgb('#59c8ff'), lw=1.4)
    for i in range(7):
        col = rgb('#2f6fae') if i % 2 == 0 else rgb('#dfeaf2')
        poly(c, [(430 + i * 44.3, 362), (474 + i * 44.3, 362), (470 + i * 44.3, 384), (434 + i * 44.3, 384)], col, lw=1.8)
    rect(c, 446, 388, 180, 117, rgb('#bfe3f2'), lw=2.4)                              # กระจกหน้าร้าน
    monitor(c, 462, 406, 66, 42, scr=rgb('#59c8ff')); monitor(c, 540, 406, 66, 42, scr=rgb('#7cc9a0'))
    pc_tower(c, 470, 470, 22, 34, side=False); pc_tower_white(c, 590, 470, 22, 34)
    rect(c, 640, 400, 84, 105, rgb('#7e4a2a'), lw=2.4); ellipse(c, 712, 456, 4, 4, rgb('#d8b23a'), lw=1.2)   # ประตูร้าน
    # คาเฟ่
    rect(c, 790, 250, 330, 255, rgb('#e8b07a'), lw=3)
    for i in range(3):
        rect(c, 812 + i * 104, 270, 80, 64, rgb('#cfe6f5'), lw=2)
    rrect(c, 860, 345, 190, 32, 8, rgb('#3d8a5a'), lw=2.4)
    ellipse(c, 892, 361, 10, 9, CREAM, lw=1.4); line(c, [(912, 361), (1030, 361)], 3, CREAM, 1, wob=0)
    for i in range(8):
        col = rgb('#3d8a5a') if i % 2 == 0 else CREAM
        poly(c, [(790 + i * 41.25, 384), (831 + i * 41.25, 384), (827 + i * 41.25, 406), (794 + i * 41.25, 406)], col, lw=1.8)
    rect(c, 806, 410, 180, 95, rgb('#f6e3c0'), lw=2.4)
    for i in range(3):
        rect(c, 816 + i * 58, 422, 46, 70, rgb('#cfe6f5'), lw=1.6)
    rect(c, 1000, 410, 96, 95, rgb('#7e4a2a'), lw=2.4)
    for tx in (840, 950):   # โต๊ะหน้าร้าน
        ellipse(c, tx, 520, 26, 7, rgb('#f4efe3'), lw=2); line(c, [(tx, 526), (tx, 540)], 3, METAL, 1, wob=0)
    # ฟุตบาท + ถนน
    rect(c, 0, 505, W, 40, rgb('#c9c3b6'), lw=2.4)
    for i in range(24):
        line(c, [(i * 50, 505), (i * 50 - 6, 545)], 1.2, INK, 0.3, wob=0)
    rect(c, 0, 545, W, 103, rgb('#5a5e66'), lw=2.4)
    for i in range(10):
        rect(c, 20 + i * 120, 600, 60, 7, rgb('#f4efe3'), ink=False)
    for x in (395, 765):
        tree(c, x, 470, 30, seed=x)
    # รถตู้ (กลับบ้าน)
    poly(c, [(478, 630), (478, 566), (500, 548), (650, 548), (682, 576), (684, 630)], rgb('#f4f4f0'), lw=3)
    poly(c, [(504, 556), (560, 556), (560, 584), (490, 584)], rgb('#9fd0ea'), lw=2)
    rect(c, 568, 556, 50, 28, rgb('#9fd0ea'), lw=2)
    poly(c, [(626, 556), (648, 556), (672, 584), (626, 584)], rgb('#9fd0ea'), lw=2)
    line(c, [(480, 600), (682, 600)], 4, rgb('#3d8a5a'), 1, wob=0)
    for wx in (515, 640):
        ellipse(c, wx, 630, 16, 16, rgb('#2a2a30'), lw=2.4); ellipse(c, wx, 630, 6, 6, rgb('#b7bcc4'), ink=False)
    return s


SCENES_EXTRA = {
    'bg_village_day': scene_village,
    'bg_market_day': scene_market,
    'bg_path_sunset': scene_path_sunset,
    'bg_home_inside': scene_home,
    'bg_khom_room': scene_khom_room,
    'bg_storeroom': scene_storeroom,
    'bg_school_room': scene_school,
    'bg_office_new': scene_office,
    'bg_year_after': scene_year_after,
    'bg_city_day': scene_city,
}



# ---------------- ตลาด (หน้าร้านเรียงแถว แบบภาพอ้างอิง) ----------------
def awning(c, x, y, w, h, col, col2=CREAM, n=6):
    sw = w / n
    for i in range(n):
        cc = col if i % 2 == 0 else col2
        poly(c, [(x + i * sw, y), (x + (i + 1) * sw, y), (x + (i + 1) * sw, y + h), (x + i * sw, y + h)], cc, lw=2.2, wob=0.3)
        c.new_path()
        c.arc(x + i * sw + sw / 2, y + h, sw / 2, 0, math.pi)
        c.set_source_rgb(*cc); c.fill_preserve(); c.set_source_rgb(*INK); c.set_line_width(2.2); c.stroke()
    rect(c, x - 6, y - 10, w + 12, 12, shade(col, 0.7), lw=2.4)


def sign_board(c, cx, y, w, col, icon):
    rrect(c, cx - w / 2, y, w, 34, 6, col, lw=2.6)
    icon(c, cx, y + 17)


def stall_frame(c, x, w, top_y, counter_y, ground, wood=rgb('#9a6a3e'), shelves=(120, 190)):
    for px in (x + 6, x + w - 18):
        rect(c, px, top_y, 12, ground - top_y, wood, lw=2.4)
    rect(c, x + 18, top_y + 30, w - 36, counter_y - top_y - 30, shade(wood, 0.55), ink=False)   # ผนังหลังร้าน
    for sy in shelves:
        shelf(c, x + 18, top_y + sy, w - 36, 10, wood)


def stall_counter(c, x, w, counter_y, ground, wood):
    rect(c, x - 8, counter_y, w + 16, 16, light(wood, 0.25), lw=2.6)
    rect(c, x, counter_y + 16, w, ground - counter_y - 16, wood, lw=2.6)
    for i in range(int(w / 40)):
        line(c, [(x + 20 + i * 40, counter_y + 22), (x + 20 + i * 40, ground - 4)], 1.4, INK, 0.3, wob=0.3)


def price_tag(c, x, y):
    rect(c, x, y, 26, 16, CREAM, lw=1.6)
    line(c, [(x + 5, y + 8), (x + 20, y + 8)], 1.6, rgb('#c0423a'), 1, wob=0)


def pc_front(c, x, y, w, h):
    """เคสคอมหันหน้าตรง: ฝาหน้าตะแกรง · ปุ่มเปิด · พอร์ต USB · ไฟ"""
    rect(c, x + 3, y + h, w - 6, 5, INK, ink=False, alpha=0.25)            # เงาใต้เคส
    rrect(c, x, y, w, h, 4, rgb('#2a2d34'), lw=2.4)
    rrect(c, x + 5, y + 6, w - 10, h * 0.62, 3, rgb('#1d1f25'), lw=1.4)
    for j in range(int(h * 0.62 / 5)):                                      # ตะแกรงระบายลม
        for i in range(int((w - 14) / 5)):
            ellipse(c, x + 9 + i * 5, y + 10 + j * 5, 1.1, 1.1, rgb('#4a4f5a'), ink=False)
    ellipse(c, x + w / 2, y + h * 0.75, 4.5, 4.5, rgb('#3a3f48'), lw=1.4)
    ellipse(c, x + w / 2, y + h * 0.75, 1.8, 1.8, rgb('#7cf0a8'), ink=False)
    for i in range(2):
        rect(c, x + w / 2 - 10 + i * 13, y + h * 0.86, 7, 3, rgb('#5a8fd0'), ink=False)
    line(c, [(x + w - 3, y + 4), (x + w - 3, y + h - 4)], 1.6, rgb('#5a5f6a'), 0.8, wob=0)


def laptop(c, x, y, w):
    h = w * 0.62
    rect(c, x - 8, y + 10, w + 16, 4, INK, ink=False, alpha=0.2)
    poly(c, [(x, y), (x + w, y), (x + w + 10, y + 10), (x - 10, y + 10)], rgb('#b7bcc4'), lw=2)
    for i in range(int(w / 9)):
        line(c, [(x + 4 + i * 9, y + 3), (x + 2 + i * 9, y + 7)], 1.2, rgb('#6a6f78'), 0.8, wob=0)
    rrect(c, x + 4, y - h, w - 8, h, 3, rgb('#30333b'), lw=2)
    g = cairo.LinearGradient(x, y - h, x + w, y)
    g.add_color_stop_rgb(0, *rgb('#a8dcf2')); g.add_color_stop_rgb(1, *rgb('#4f9fd6'))
    c.rectangle(x + 9, y - h + 5, w - 18, h - 10); c.set_source(g); c.fill()
    poly(c, [(x + 12, y - h + 8), (x + 30, y - h + 8), (x + 18, y - 6), (x + 12, y - 6)], rgb('#ffffff'), ink=False, alpha=0.25, wob=0)


def market_stall(c, x, w, top, aw1, aw2, wood, skirt, sign_col, sign_icon, back, goods, ground_items):
    """แผงตลาด 1 ร้าน: เสา · ผนังหลัง (back) · แผงขายของด้านหน้า (goods วางบนแผง) · ผ้าคลุมหน้าแผง · ของวางพื้น"""
    t0, cy, gy = top + 40, 440, 566
    for px in (x + 6, x + w - 18):
        rect(c, px, t0, 12, gy - t0, wood, lw=2.4)
    rect(c, x + 18, t0 + 10, w - 36, cy - t0 - 10, shade(wood, 0.55), ink=False)
    back(c, x + 18, t0 + 10, w - 36, cy - t0 - 10)
    # แผง (โต๊ะยื่นออกมา) + ผ้าคลุม
    rect(c, x - 14, cy, w + 28, 14, light(wood, 0.25), lw=2.6)
    poly(c, [(x - 10, cy + 14), (x + w + 10, cy + 14), (x + w + 10, gy - 6), (x - 10, gy - 6)], skirt, lw=2.4)
    for i in range(int((w + 20) / 40)):
        sx = x - 10 + i * 40 + 20
        line(c, [(sx, cy + 18), (sx, gy - 10)], 1.2, shade(skirt, 0.75), 0.6, wob=0)
    poly(c, [(x - 10, cy + 14), (x + w + 10, cy + 14), (x + w + 10, cy + 30), (x - 10, cy + 30)], shade(skirt, 0.82), ink=False)
    rect(c, x - 6, gy - 6, w + 12, 8, INK, ink=False, alpha=0.15)
    goods(c, x, w, cy)
    awning(c, x - 10, top, w + 20, 40, aw1, aw2, 7)
    sign_board(c, x + w / 2, top - 50, 170, sign_col, sign_icon)
    ground_items(c, x, w, gy)
    return (x - 20, top - 60, x + w + 20, gy + 50)


def scene_market2():
    s, c = canvas()
    vgrad(c, 0, 0, W, 520, rgb('#8cc8ec'), rgb('#e3f2f0'))
    for i, (x, y, k) in enumerate(((120, 50, 1.0), (560, 30, 0.8), (930, 70, 1.1))):
        cloud(c, x, y, k, seed=i * 3)
    faded = rgb('#b9d6d0')
    poly(c, [(500, 230), (576, 130), (652, 230)], faded, ink=False)
    poly(c, [(520, 190), (576, 100), (632, 190)], light(faded, 0.15), ink=False)
    rect(c, 572, 60, 8, 50, faded, ink=False)
    for x, w in ((60, 160), (260, 140), (760, 170), (960, 150)):
        rect(c, x, 190, w, 70, faded, ink=False)
        poly(c, [(x - 14, 194), (x + w / 2, 140), (x + w + 14, 194)], light(faded, 0.08), ink=False)
    for i in range(14):
        blob(c, 40 + i * 85, 260, 52, rgb('#8fbf7f'), ink=False, seed=i)
    rect(c, 0, 260, W, 260, rgb('#8fbf7f'), ink=False)
    rect(c, 0, 500, W, H - 500, rgb('#e6c99a'), ink=False)
    line(c, [(0, 500), (W, 500)], 2.4, INK, 0.6)
    rr = random.Random(3)
    for _ in range(50):
        x = rr.uniform(0, W); y = rr.uniform(510, H)
        line(c, [(x, y), (x + rr.uniform(8, 20), y)], 1.4, shade(rgb('#e6c99a'), 0.75), 0.6, wob=0)

    # ---- 1) ร้านอะไหล่คอม: ผนังเพ็กบอร์ดแขวนสาย/เมาส์ · แผงเป็นตู้กระจกโชว์อะไหล่ ----
    gy_ground = 566
    def back_parts(c, x, y, w, h):
        shelf(c, x, y + 74, w, 10, rgb('#5a6470'))
        monitor(c, x + 12, y + 14, 80, 50, scr=rgb('#59c8ff')); monitor(c, x + 106, y + 14, 80, 50, scr=rgb('#7cc9a0'))
        rect(c, x + 206, y + 52, 70, 22, rgb('#e8e2d6'), lw=2)                      # เราเตอร์
        for k in range(3):
            line(c, [(x + 216 + k * 22, y + 52), (x + 212 + k * 22, y + 30)], 3, rgb('#30333b'), 1, wob=0)
        pb = rgb('#c9a777')
        rect(c, x + 6, y + 100, w - 12, h - 110, pb, lw=2.4)
        for i in range(int((w - 12) / 16)):
            for j in range(int((h - 110) / 16)):
                ellipse(c, x + 14 + i * 16, y + 108 + j * 16, 1.5, 1.5, shade(pb, 0.55), ink=False)
        cols = [rgb('#222222'), rgb('#c0423a'), rgb('#e8e2d6'), rgb('#3d6fa0')]
        for i in range(4):     # สายไฟม้วนแขวน
            cx_ = x + 30 + i * 30
            c.new_path(); c.arc(cx_, y + 130, 11, 0, 2 * math.pi)
            c.set_source_rgb(*cols[i]); c.set_line_width(4); c.stroke()
            line(c, [(cx_, y + 141), (cx_ + 2, y + 170)], 3, cols[i], 1, wob=0)
        for i in range(3):     # เมาส์/หูฟังในแพ็ก
            px = x + 160 + i * 40
            rect(c, px, y + 116, 32, 46, rgb('#f4efe3'), lw=1.8)
            rect(c, px, y + 116, 32, 8, rgb('#3d6fa0'), ink=False)
            ellipse(c, px + 16, y + 144, 8, 11, [rgb('#30333b'), rgb('#c0423a'), rgb('#4f9a3e')][i], lw=1.6)

    def goods_parts(c, x, w, cy):
        # ตู้กระจกหน้าแผง (ของข้างในวางโดยเกมตามสต็อก → MARKET_SLOTS)
        gx, gw = x + 4, w - 8
        rect(c, gx, cy + 18, gw, 96, rgb('#4a525c'), lw=2.6)
        rect(c, gx + 8, cy + 26, gw - 16, 80, rgb('#bfe3f2'), lw=1.8)
        line(c, [(gx + 8, cy + 66), (gx + gw - 8, cy + 66)], 2, rgb('#4a525c'), 1, wob=0)
        step = (gw - 24) / 6
        slots = [(gx + 12 + step * (i + 0.5), base, 40) for base in (cy + 64, cy + 104) for i in range(6)]
        step2 = (w - 20) / 5
        slots += [(x + 10 + step2 * (i + 0.5), cy + 2, 58) for i in range(5)]
        slots += [(x + 40, gy_ground + 48, 64), (x + w - 50, gy_ground + 48, 64)]
        MARKET_SLOTS['parts'] = slots
        poly(c, [(gx + 14, cy + 30), (gx + 60, cy + 30), (gx + 20, cy + 100), (gx + 14, cy + 100)], rgb('#ffffff'), ink=False, alpha=0.3, wob=0)
        price_tag(c, x + w - 40, cy + 120 - 18)

    def ground_parts(c, x, w, gy):
        box(c, x + w - 70, gy - 40 + 40, 60, 40, rgb('#c8935a'))

    MARKET_SPOTS['parts'] = market_stall(c, 40, 330, 150, rgb('#2f6fae'), rgb('#dfeaf2'), rgb('#5a6470'), rgb('#3a6fa0'),
        rgb('#24303f'), lambda cc, cx, cy2: (rect(cc, cx - 60, cy2 - 9, 30, 18, rgb('#7cf0a8'), lw=1.6), rect(cc, cx - 20, cy2 - 9, 80, 18, rgb('#59c8ff'), lw=1.6)),
        back_parts, goods_parts, lambda cc, x, w, gy: None)

    # ---- 2) ร้านขนม ----
    jars = [rgb('#ffb3c7'), rgb('#ffd27f'), rgb('#b8e08a'), rgb('#ff9f5a'), rgb('#cfa3ff')]
    def back_snack(c, x, y, w, h):
        for r, sy in enumerate((y + 100, y + 190)):
            shelf(c, x, sy, w, 10, rgb('#9a6a3e'))
            for i in range(6):
                jx = x + 16 + i * 44
                rrect(c, jx, sy - 36, 32, 36, 6, light(jars[(i + r) % 5], 0.3), lw=2)
                rect(c, jx + 4, sy - 42, 24, 8, rgb('#c0423a'), lw=1.6)
                ellipse(c, jx + 16, sy - 15, 9, 7, jars[(i + r) % 5], ink=False)
        for i in range(5):   # ถุงขนมแขวน
            bx = x + 20 + i * 56
            line(c, [(bx + 14, y + 204), (bx + 14, y + 212)], 1.4, INK, 0.8, wob=0)
            rrect(c, bx, y + 212, 28, 34, 6, jars[i], lw=1.8)

    def goods_snack(c, x, w, cy):
        for i in range(5):
            ellipse(c, x + 36 + i * 62, cy - 4, 26, 7, rgb('#c49a68'), lw=2)
            for j in range(3):
                ellipse(c, x + 24 + i * 62 + j * 12, cy - 11, 7, 6, jars[(i + j) % 5], lw=1.2)
        for i in range(3):
            price_tag(c, x + 50 + i * 100, cy + 40)

    def ground_snack(c, x, w, gy):
        for bx in (x - 30, x + w - 30):
            poly(c, [(bx, gy + 8), (bx + 60, gy + 8), (bx + 52, gy + 52), (bx + 8, gy + 52)], rgb('#c49a68'), lw=2.2)
            for j in range(3):
                ellipse(c, bx + 14 + j * 16, gy + 4, 9, 9, [rgb('#e8c24a'), rgb('#e07a3a'), rgb('#4f9a3e')][j], lw=1.6)

    MARKET_SPOTS['snack'] = market_stall(c, 410, 320, 170, rgb('#e86a8a'), CREAM, rgb('#9a6a3e'), rgb('#e88aa0'),
        rgb('#f6e3c0'), lambda cc, cx, cy2: [ellipse(cc, cx - 40 + i * 40, cy2, 10, 10, col, lw=1.6) for i, col in enumerate((rgb('#e86a8a'), rgb('#ffd27f'), rgb('#7fd0ff')))],
        back_snack, goods_snack, ground_snack)

    # ---- 3) ร้านของชำ ----
    gcol = [rgb('#c0423a'), rgb('#3d6fa0'), rgb('#d8b23a'), rgb('#4f9a3e'), rgb('#e8e2d6'), rgb('#e07a3a')]
    def back_groc(c, x, y, w, h):
        for r, sy in enumerate((y + 100, y + 190)):
            shelf(c, x, sy, w, 10, rgb('#8a6a42'))
            for i in range(9):
                gx = x + 12 + i * 32
                if (i + r) % 3 == 0:
                    rect(c, gx, sy - 42, 24, 42, gcol[(i + r) % 6], lw=1.8)
                else:
                    rrect(c, gx + 2, sy - 36, 20, 36, 5, gcol[(i + r) % 6], lw=1.8)
                    rect(c, gx + 8, sy - 42, 8, 6, shade(gcol[(i + r) % 6], 0.7), lw=1.2)

    def goods_groc(c, x, w, cy):
        MARKET_SLOTS['grocery'] = [(x + 45 + i * 80, cy + 2, 60) for i in range(2)]
        for i in (2, 3):
            rrect(c, x + 14 + i * 80, cy - 34, 62, 34, 10, rgb('#efe2c4'), lw=2)
            line(c, [(x + 26 + i * 80, cy - 22), (x + 64 + i * 80, cy - 22)], 2, rgb('#c0423a'), 1, wob=0)
        for i in range(3):
            price_tag(c, x + 60 + i * 100, cy + 40)

    def ground_groc(c, x, w, gy):
        for i, bx in enumerate((x - 34, x + w - 40)):
            rect(c, bx, gy + 10, 74, 36, rgb('#c49a68'), lw=2)
            for j in range(5):
                ellipse(c, bx + 10 + j * 13, gy + 8, 7, 6, [rgb('#4f9a3e'), rgb('#e8c24a')][i], lw=1.4)

    MARKET_SPOTS['grocery'] = market_stall(c, 790, 320, 150, rgb('#4f9a3e'), rgb('#f3e7b5'), rgb('#8a6a42'), rgb('#6aa85a'),
        rgb('#f3e7b5'), lambda cc, cx, cy2: [rect(cc, cx - 50 + i * 36, cy2 - 9, 26, 18, col, lw=1.6) for i, col in enumerate((rgb('#c0423a'), rgb('#3d6fa0'), rgb('#d8b23a')))],
        back_groc, goods_groc, ground_groc)
    tufts(c, 600, 645, ((0, 1152),), 24, 9, col=rgb('#9a8a42'))
    return s


MARKET_SPOTS = {}
MARKET_SLOTS = {}

SCENES = {
    'bg_shop_open': lambda: scene_shop('open'),
    'bg_shop_busy': lambda: scene_shop('busy'),
    'bg_shop_quiet': lambda: scene_shop('quiet'),
    'bg_shop_empty': lambda: scene_shop('empty'),
}
SCENES.update(SCENES_EXTRA)
for _k in ('open', 'busy', 'quiet', 'empty'):
    SCENES['bg_shop_' + _k] = (lambda v: (lambda: scene_shop3d(v)))(_k)
SCENES['bg_year_after'] = lambda: scene_shop3d('after')
SCENES['bg_market_day'] = scene_market2
SCENES['bg_shop_room'] = lambda: scene_shop3d('open', 'room')   # ฉากร้านในเกม (ของจริงวางทับโดย StageProps)

if __name__ == '__main__':
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    out = sys.argv[sys.argv.index('--out') + 1] if '--out' in sys.argv else '.'
    if '--out' in sys.argv:
        args.remove(out)
    for name in (args or SCENES):
        finish(SCENES[name](), os.path.join(out, name + '.jpg'))
        print('ok', name)
    if not args:
        scene_shop3d('open', 'fg').write_to_png(os.path.join(out, 'fg_shop_counter.png'))   # เคาน์เตอร์ (บังขาขม)
        print('ok fg_shop_counter')
