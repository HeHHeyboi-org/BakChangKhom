# -*- coding: utf-8 -*-
"""[0.9.8 f] ฉากสถานที่ใหม่บนแผนที่: วัด (bg_temple_day.jpg) · ลานกิจกรรม/ศาลา (bg_sala_day.jpg)
รัน: python3 gen_places.py [โฟลเดอร์ออก] · โรงเรียนใช้ bg_school_room.jpg เดิม (gen_backgrounds.py scene_school)
พื้นที่ยืนของ NPC (PlaceScene.SLOTS): เท้าราว y 560–600 · เว้นกลางจอ x 420–740 ไว้ให้หมุดอีเวนต์
"""
import sys, math, random
from bglib import *
from props import *
from gen_backgrounds import sky, hills, tufts, flower_bush, fence, pole, tree as _t

GOLD = rgb('#e0b040')
ROOF = rgb('#c0503a')
ROOF2 = rgb('#2f6b8f')


def ground(c, y0, top, bot):
    vgrad(c, 0, y0, W, H - y0, top, bot)


def tiered_roof(c, cx, y, w, h, tiers=3):
    """หลังคาโบสถ์ซ้อนชั้น — y = ชายคาล่าง"""
    for i in range(tiers):
        ww = w * (1 - i * 0.22)
        yy = y - i * h * 0.42
        top = yy - h * 0.62
        col = ROOF if i % 2 == 0 else ROOF2
        poly(c, [(cx - ww / 2, yy), (cx + ww / 2, yy), (cx + ww * 0.16, top), (cx - ww * 0.16, top)], col, lw=3)
        # ช่อฟ้า / หางหงส์
        for s in (-1, 1):
            line(c, [(cx + s * ww / 2, yy), (cx + s * (ww / 2 + 14), yy - 22)], 4, GOLD, 1, wob=0)
    ty = y - (tiers - 1) * h * 0.42 - h * 0.62
    poly(c, [(cx - 10, ty), (cx + 10, ty), (cx, ty - 46)], GOLD, lw=2.4)


def chedi(c, x, y, h):
    """เจดีย์ขาว — x,y = ฐานกลาง"""
    rect(c, x - h * 0.32, y - h * 0.16, h * 0.64, h * 0.16, rgb('#efe8dc'), lw=2.6)
    poly(c, [(x - h * 0.26, y - h * 0.16), (x + h * 0.26, y - h * 0.16), (x + h * 0.2, y - h * 0.32), (x - h * 0.2, y - h * 0.32)], rgb('#f6f1e6'), lw=2.4)
    ellipse(c, x, y - h * 0.42, h * 0.2, h * 0.14, rgb('#f6f1e6'), lw=2.4)
    poly(c, [(x - h * 0.06, y - h * 0.52), (x + h * 0.06, y - h * 0.52), (x, y - h)], GOLD, lw=2.2)


def scene_temple():
    s, c = canvas()
    sky(c, 360, clouds=((120, 60, 1.0), (760, 50, 0.8), (1010, 96, 0.9)))
    hills(c, 330, seed=8)
    ground(c, 330, rgb('#a8cf78'), rgb('#8dbb5e'))
    # ลานวัด (ทราย/หินแกรนิต)
    poly(c, [(0, 470), (W, 470), (W, H), (0, H)], rgb('#e6d3ae'), lw=0, ink=False)
    vgrad(c, 0, 440, W, 40, rgb('#a8cf78'), rgb('#e6d3ae'))
    for i in range(12):
        line(c, [(i * 110 - 40, 470), (i * 130 - 200, H)], 1.2, rgb('#cdb68c'), 0.6, wob=0)
    # โบสถ์
    bx, by = 690, 430
    rect(c, bx - 230, by - 10, 460, 40, rgb('#efe8dc'), lw=3)          # ฐาน
    rect(c, bx - 200, by - 150, 400, 140, rgb('#f8f3e8'), lw=3)        # ผนัง
    for i in range(5):
        x = bx - 180 + i * 90
        rect(c, x, by - 150, 18, 140, rgb('#efe2cc'), lw=2)            # เสา
    for x in (bx - 132, bx + 42):
        poly(c, [(x, by - 10), (x + 90, by - 10), (x + 90, by - 96), (x + 45, by - 122), (x, by - 96)], rgb('#8a3b22'), lw=2.6)  # ซุ้มประตู
        poly(c, [(x + 10, by - 10), (x + 80, by - 10), (x + 80, by - 92), (x + 45, by - 112), (x + 10, by - 92)], GOLD, ink=False, alpha=0.35)
    tiered_roof(c, bx, by - 150, 520, 150)
    for s_ in (-1, 1):                                                    # บันได + สิงห์
        rect(c, bx + s_ * 60 - 40, by + 30, 80, 14, rgb('#efe8dc'), lw=2)
    chedi(c, 330, 440, 190)
    # ต้นโพธิ์ + ผ้าสามสี
    rect(c, 110, 300, 26, 170, rgb('#7a5132'), lw=3)
    for k, (dx, dy, r) in enumerate(((-30, -40, 70), (40, -60, 76), (0, -110, 70), (-70, -100, 52), (80, -120, 50))):
        blob(c, 123 + dx, 300 + dy, r, LEAF if k % 2 else LEAF_D, lw=2.4, seed=50 + k)
    for i, col in enumerate((rgb('#e05050'), rgb('#f0c94a'), rgb('#4f9ad8'))):
        rect(c, 110, 380 + i * 9, 26, 9, col, lw=1.4)
    # ธงกระดาษ (บุญ) ขึงเหนือลาน
    for row, y0 in enumerate((210, 240)):
        pts = [(0, y0), (W * 0.25, y0 + 26), (W * 0.5, y0 + 6), (W * 0.75, y0 + 26), (W, y0)]
        line(c, pts, 1.4, INK, 0.7, wob=0)
        for i in range(24):
            t = i / 24
            x = t * W
            yy = y0 + 18 * abs(math.sin(t * math.pi * 2)) + 4
            col = [rgb('#e05050'), rgb('#f0c94a'), rgb('#4f9ad8'), rgb('#6db04f'), rgb('#e07a3a')][(i + row) % 5]
            poly(c, [(x, yy), (x + 18, yy), (x + 9, yy + 20)], col, lw=1.2)
    # ม้านั่งไม้ + ระฆัง
    rect(c, 940, 520, 170, 14, WOOD_L, lw=2.4); rect(c, 950, 534, 10, 40, WOOD, lw=2); rect(c, 1090, 534, 10, 40, WOOD, lw=2)
    rect(c, 1040, 300, 10, 160, rgb('#7a5132'), lw=2.4); rect(c, 1000, 300, 90, 10, rgb('#7a5132'), lw=2.4)
    poly(c, [(1030, 312), (1060, 312), (1068, 352), (1022, 352)], GOLD, lw=2.4)
    tufts(c, 330, 470, ((0, 220), (920, 1152)), 40, 4)
    flower_bush(c, 520, 470, 30, 7); flower_bush(c, 880, 470, 28, 8)
    return s


def scene_sala():
    s, c = canvas()
    sky(c, 340, clouds=((180, 70, 1.0), (640, 40, 0.8), (980, 80, 1.1)))
    hills(c, 320, seed=12)
    ground(c, 320, rgb('#a8cf78'), rgb('#8dbb5e'))
    # ลานคอนกรีต
    poly(c, [(0, 478), (W, 478), (W, H), (0, H)], rgb('#d9d4c8'), lw=0, ink=False)
    for i in range(1, 6):
        line(c, [(0, 478 + i * 30), (W, 478 + i * 30)], 1.2, rgb('#c2bcae'), 0.7, wob=0)
    for i in range(14):
        line(c, [(i * 96, 478), (i * 110 - 60, H)], 1.2, rgb('#c2bcae'), 0.7, wob=0)
    # ศาลาประชาคม (เปิดโล่ง)
    x0, x1, yb, yt = 170, 990, 470, 210
    rect(c, x0 - 20, yb, x1 - x0 + 40, 18, rgb('#cfc9bb'), lw=2.6)                 # พื้นยก
    poly(c, [(x0 - 60, yt), (x1 + 60, yt), (x1 - 40, yt - 110), (x0 + 40, yt - 110)], rgb('#b04a38'), lw=3)  # หลังคาจั่ว
    for i in range(10):
        line(c, [(x0 - 40 + i * 92, yt - 4), (x0 + 50 + i * 80, yt - 106)], 1.4, shade(rgb('#b04a38'), 0.8), 0.8, wob=0)
    poly(c, [(560, yt - 110), (600, yt - 110), (580, yt - 150)], rgb('#b04a38'), lw=2.4)
    rect(c, x0 - 60, yt, x1 - x0 + 120, 16, WOOD, lw=2.6)                         # ชายคา
    for i in range(6):
        x = x0 + i * (x1 - x0) / 5
        rect(c, x - 10, yt + 16, 20, yb - yt - 16, rgb('#efe8dc'), lw=2.6)      # เสา
    # ด้านในร่ม + จอโปรเจกเตอร์ + กระดาน
    rect(c, x0 + 10, yt + 16, x1 - x0 - 20, yb - yt - 16, INK, ink=False, alpha=0.10)
    rect(c, 470, 250, 220, 130, rgb('#f6f4ee'), lw=2.6)                         # จอ
    line(c, [(580, 236), (580, 250)], 2, INK, 0.8, wob=0)
    rect(c, 490, 270, 110, 10, rgb('#59a0d8'), ink=False, alpha=0.7)
    rect(c, 490, 290, 160, 8, rgb('#cfd6dd'), ink=False); rect(c, 490, 306, 140, 8, rgb('#cfd6dd'), ink=False)
    rect(c, 740, 290, 150, 90, WOOD_L, lw=2.4); rect(c, 750, 300, 130, 70, rgb('#f6f4ee'), lw=1.6)  # บอร์ดประกาศ
    for i, col in enumerate((rgb('#fff3c4'), rgb('#ffd6d6'), rgb('#d6ecff'))):
        rect(c, 760 + i * 40, 310, 30, 34, col, lw=1.4)
    # โต๊ะพับ + โน้ตบุ๊ก + เก้าอี้พลาสติก
    rect(c, 430, 400, 300, 12, rgb('#e9e4d6'), lw=2.4)
    for x in (440, 720):
        line(c, [(x, 412), (x, 470)], 3, METAL, 1, wob=0)
    for x in (470, 560, 650):
        poly(c, [(x, 398), (x + 56, 398), (x + 60, 360), (x + 4, 360)], rgb('#3a3f48'), lw=2)
        rect(c, x + 8, 364, 46, 30, rgb('#8cc6ea'), ink=False)
    for row in range(2):
        for i in range(6):
            x = 230 + i * 120 + row * 40
            y = 420 + row * 22
            if 400 < x < 760 and row == 0:
                continue
            col = [rgb('#c0423a'), rgb('#3d6fa0'), rgb('#4f9a3e')][(i + row) % 3]
            rect(c, x, y, 36, 8, col, lw=1.6); rect(c, x + 2, y - 30, 32, 30, col, lw=1.6)
            line(c, [(x + 4, y + 8), (x + 2, y + 30)], 2, col, 1, wob=0); line(c, [(x + 32, y + 8), (x + 34, y + 30)], 2, col, 1, wob=0)
    # เสาลำโพงเสียงตามสาย + ธงชาติ
    pole(c, 1080, 150, 478)
    for k in (-1, 1):
        poly(c, [(1080, 170), (1080 + k * 34, 156), (1080 + k * 40, 184)], rgb('#9aa0a8'), lw=2)
    rect(c, 70, 160, 6, 318, rgb('#b7bcc4'), lw=2)
    for i, col in enumerate((rgb('#c0423a'), rgb('#f6f4ee'), rgb('#2f4f8f'), rgb('#f6f4ee'), rgb('#c0423a'))):
        h = 12 if i != 2 else 20
        y = 164 + [0, 12, 24, 44, 56][i]
        rect(c, 76, y, 80, h, col, lw=1.2)
    _t(c, 1120, 380, 60, seed=21)
    tufts(c, 320, 478, ((0, 160), (1000, 1152)), 30, 9)
    return s


if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else 'out'
    finish(scene_temple(), out + '/bg_temple_day.jpg')
    finish(scene_sala(), out + '/bg_sala_day.jpg')
