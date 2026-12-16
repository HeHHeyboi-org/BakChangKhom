# -*- coding: utf-8 -*-
"""ภาพรวมโต๊ะซ่อมในมินิเกม (overview_shop.jpg + _2x) — แทนภาพ AI เดิม
รัน: python3 gen_workshop.py <โฟลเดอร์ออก> แล้วคัด 2 ไฟล์ไป Assets/MiniGame/Scene2D/
จุดกดใน View2D (bg_offset -150 → ภาพ y = วิว y + 150):
 จอ x0-80 y308-455 · เคสเปิดข้าง x160-356 y272-425 · แผ่น ESD x368-500 y388-450 · ปลั๊กพ่วง x244-426 y512-558
"""
import sys
from bglib import *
import bglib
from props import *

FLOOR_Y = 585
DESK_Y = 432          # ขอบหน้าโต๊ะ (ผิวโต๊ะ 400-432)

def room(c):
    plank_wall(c, 0, 0, W, FLOOR_Y, seed=21)
    beam(c, 0, 0, W, 26)
    louver(c, 470, 52, 130, 40); louver(c, 630, 52, 130, 40)
    beam(c, 0, 112, W, 18)
    floor_planks(c, FLOOR_Y)
    # ประตูเปิดออกนอกบ้าน (ขวา) แสงเข้า
    window_view(c, 975, 150, 165, 435, seed=8)
    c.save(); c.rectangle(975, 150, 165, 435); c.clip()
    tree(c, 1110, 240, 60, seed=3)
    for k, bx in enumerate((990, 1040, 1100)):
        blob(c, bx, 520, 40, LEAF if k % 2 else LEAF_D, lw=2.4, seed=40 + k)
    rect(c, 975, 540, 165, 45, rgb('#d9ac78'), ink=False)
    c.restore()
    for (rx, ry, rw, rh) in ((958, 134, 199, 16), (958, 150, 17, 435), (1140, 150, 17, 435)):
        rect(c, rx, ry, rw, rh, WOOD, lw=3)
    # ลำแสงจากประตู
    poly(c, [(975, 160), (975, 585), (760, 648), (690, 648)], rgb('#fff1c8'), ink=False, alpha=0.10)

def back_wall_stuff(c):
    # แผงเครื่องมือเหนือโต๊ะ
    tools_on_wall(c, 380, 170, 230, 120)
    # ชั้นของ
    for sy in (160, 250):
        shelf(c, 640, sy, 290)
    box(c, 655, 122, 52, 38); box(c, 715, 130, 40, 30, rgb('#b98450'))
    pc_tower(c, 775, 100, 34, 60, side=False); pc_tower_white(c, 818, 104, 34, 56)
    bin_(c, 866, 128, 54, 32, rgb('#4f9a3e'))
    bin_(c, 655, 214, 60, 36); bin_(c, 722, 214, 60, 36, rgb('#c0423a')); box(c, 792, 218, 56, 32)
    for i in range(3):
        rect(c, 858 + i * 22, 206, 16, 44, [rgb('#3d6fa0'), rgb('#e07a3a'), rgb('#d8b23a')][i], lw=2)
    # ใบงานแปะผนัง + ปฏิทิน
    for i, (nx, ny) in enumerate(((250, 165), (300, 175))):
        rect(c, nx, ny, 42, 50, [rgb('#fff3c4'), rgb('#ffd6d6')][i], lw=2)
        ellipse(c, nx + 21, ny + 4, 4, 4, rgb('#c0423a'), ink=False)
        for k in range(3):
            line(c, [(nx + 7, ny + 18 + k * 9), (nx + 35, ny + 18 + k * 9)], 1.4, INK, 0.35, wob=0)
    # ชั้นวางเหล็กตั้งพื้น (ขวา) กล่องอะไหล่
    rx0, rx1 = 690, 930
    for x in (rx0, rx1):
        rect(c, x - 5, 300, 10, FLOOR_Y - 300, METAL, lw=2.4)
    for k, sy in enumerate((330, 420, 510)):
        rect(c, rx0, sy, rx1 - rx0, 10, rgb('#5a606b'), lw=2.4)
        for j in range(4):
            bx = rx0 + 12 + j * 56
            col = [rgb('#3d6fa0'), rgb('#7d8590'), rgb('#3d6fa0'), rgb('#7d8590')][(j + k) % 4]
            bin_(c, bx, sy - 40, 48, 40, col)
    # พัดลมตั้งพื้น
    fan(c, 636, 470, 40, FLOOR_Y + 6)

def workdesk(c):
    # ผิวโต๊ะ (มองเห็นจากหน้า เล็กน้อย)
    poly(c, [(-10, 396), (584, 396), (590, DESK_Y), (-10, DESK_Y)], WOOD_L, lw=3)
    grain(c, 0, 398, 580, 32, shade(WOOD_L, 0.75), n=26, seed=4)
    rect(c, -10, DESK_Y, 600, 20, shade(WOOD_L, 0.75), lw=3)       # ขอบหน้า
    for lx in (10, 556):
        rect(c, lx, DESK_Y + 20, 24, FLOOR_Y - DESK_Y - 20, shade(WOOD, 0.85), lw=2.6)
    # ชั้นล่างใต้โต๊ะ (วางปลั๊กพ่วง)
    rect(c, 34, 552, 522, 14, WOOD, lw=2.6)
    rect(c, 34, DESK_Y + 20, 522, 90, INK, ink=False, alpha=0.18)  # เงาใต้โต๊ะ
    box(c, 480, 512, 70, 40, rgb('#c8935a'))
    bin_(c, 60, 520, 64, 32, rgb('#7d8590'))

def monitor_left(c):
    # จอส่วนหนึ่งชิดขอบซ้าย (จุดกด 0-80)
    rect(c, 22, 404, 20, 24, METAL, lw=2.4)
    poly(c, [(-6, 424), (64, 424), (70, 434), (-6, 434)], METAL, lw=2.4)
    rrect(c, -40, 312, 122, 96, 6, rgb('#25272d'), lw=3)
    g = cairo.LinearGradient(-30, 320, 70, 400)
    g.add_color_stop_rgb(0, 0.14, 0.15, 0.18); g.add_color_stop_rgb(1, 0.08, 0.09, 0.11)
    c.rectangle(-34, 318, 110, 84); c.set_source(g); c.fill()
    poly(c, [(-10, 396), (40, 322), (54, 322), (4, 396)], rgb('#ffffff'), ink=False, alpha=0.07)
    ellipse(c, 70, 402, 2.4, 2.4, rgb('#7cf0a8'), ink=False)
    keyboard(c, 30, 440 - 6, 92)      # คีย์บอร์ดยื่นมาหน้าโต๊ะ (ทับขอบเล็กน้อย)

def open_case(c):
    """เคสเปิดฝาข้าง มองมุม 3/4 — ฝาข้างอยู่ซ้าย หน้าเคสอยู่ขวา"""
    x0, x1, xf = 178, 300, 344     # ด้านข้าง x0-x1 · หน้าเคส x1-xf
    yt, yb = 280, 426
    dark = rgb('#2b2e35')
    # ด้านบน
    poly(c, [(x0, yt), (x1, yt), (xf, yt - 12), (x0 + 40, yt - 12)], light(dark, 0.18), lw=3)
    # หน้าเคส
    poly(c, [(x1, yt), (xf, yt - 12), (xf, yb - 8), (x1, yb)], shade(dark, 0.9), lw=3)
    for i in range(5):
        line(c, [(x1 + 8, yt + 30 + i * 9), (xf - 8, yt + 18 + i * 9)], 1.3, light(dark, 0.3), 0.8, wob=0)
    ellipse(c, (x1 + xf) / 2, yb - 30, 5, 5, rgb('#7cf0a8'), lw=1.4)
    # ด้านข้างเปิด: กรอบ + ภายใน
    rect(c, x0, yt, x1 - x0, yb - yt, dark, lw=3)
    rect(c, x0 + 7, yt + 7, x1 - x0 - 14, yb - yt - 14, rgb('#17191d'), ink=False)
    # เมนบอร์ด
    mx, my, mw, mh = x0 + 14, yt + 14, 82, 96
    rect(c, mx, my, mw, mh, rgb('#2f6b4a'), lw=2)
    for k in range(6):
        line(c, [(mx + 6, my + 10 + k * 14), (mx + mw - 30, my + 12 + k * 14)], 1, rgb('#7fd0a0'), 0.35, wob=0)
    # ซีพียู + พัดลม
    ellipse(c, mx + 30, my + 30, 18, 18, rgb('#b7bcc4'), lw=2)
    ellipse(c, mx + 30, my + 30, 6, 6, rgb('#5a606b'), lw=1.2)
    # แรม 2 แถว
    for k in range(2):
        rect(c, mx + 58 + k * 9, my + 10, 6, 48, rgb('#3d6fa0'), lw=1.4)
    # การ์ดจอ
    rect(c, mx - 2, my + 66, mw - 6, 16, rgb('#3a3f48'), lw=2)
    rect(c, mx + mw - 30, my + 68, 18, 12, rgb('#e07a3a'), ink=False)
    # PSU ล่าง + สายไฟ
    rect(c, x0 + 12, yb - 34, x1 - x0 - 24, 24, rgb('#3a3f48'), lw=2)
    for k, col in enumerate((rgb('#d8b23a'), rgb('#c0423a'), rgb('#e9e4d6'))):
        line(c, [(x0 + 40 + k * 10, yb - 34), (x0 + 50 + k * 8, yt + 110), (mx + mw - 6, my + 50 + k * 6)], 2.2, col, 0.85)
    # ไฟ RGB นิด ๆ
    ellipse(c, x1 - 20, yt + 40, 10, 10, rgb('#7fb2d6'), ink=False, alpha=0.35)
    # ฝาข้าง (กระจก) วางพิงขาเคส
    poly(c, [(x0 - 26, yt + 24), (x0 - 2, yt + 18), (x0 - 2, yb), (x0 - 26, yb + 2)], rgb('#9fb6c4'), lw=2.4, alpha=0.55)
    # เงา
    ellipse(c, (x0 + xf) / 2, yb + 4, 100, 6, INK, ink=False, alpha=0.22)

def esd_mat(c):
    poly(c, [(378, 404), (494, 404), (502, 444), (370, 444)], rgb('#7d8590'), lw=2.6)
    poly(c, [(386, 408), (486, 408), (492, 438), (380, 438)], rgb('#8f97a2'), ink=False)
    for k in range(5):
        line(c, [(392 + k * 20, 409), (388 + k * 21, 437)], 1, light(rgb('#8f97a2'), 0.3), 0.5, wob=0)
    ellipse(c, 488, 436, 4, 3, rgb('#d8b23a'), lw=1.2)
    line(c, [(488, 438), (500, 452), (540, 452), (570, 436)], 2, rgb('#3a3f48'), 0.9)
    # สายรัดข้อมือ ESD
    ellipse(c, 410, 428, 12, 5, rgb('#3d6fa0'), lw=1.6)

def desk_props(c):
    lamp(c, 120, 318)                            # โคมหลังจอ ส่องลงโต๊ะ
    poly(c, [(96, 332), (146, 332), (240, 430), (40, 430)], rgb('#fff3c0'), ink=False, alpha=0.12)
    # ไขควง + น็อต
    line(c, [(520, 420), (570, 412)], 4, rgb('#e07a3a'), 1, wob=0)
    line(c, [(570, 412), (596, 408)], 2, rgb('#b7bcc4'), 1, wob=0)
    for k in range(4):
        ellipse(c, 530 + k * 9, 428, 2.4, 2.4, rgb('#b7bcc4'), lw=0.8)
    # แก้วกาแฟ
    rect(c, 140, 410, 18, 20, rgb('#e8d6b0'), lw=2)
    small_plant(c, 552, 340, 46, 64, seed=6)
    stool(c, 470, 520, FLOOR_Y + 30)

def power_strip(c):
    x, y, w, h = 256, 520, 162, 30
    rrect(c, x, y, w, h, 7, rgb('#efe2c4'), lw=2.4)
    for i in range(5):
        rrect(c, x + 10 + i * 27, y + 6, 20, 18, 3, rgb('#e2d2ae'), lw=1.2)
        for d in (-3, 3):
            rect(c, x + 19 + i * 27 + d, y + 11, 2, 6, INK, ink=False, alpha=0.7)
    rrect(c, x + w - 20, y + 7, 14, 16, 3, rgb('#c0423a'), lw=1.4)
    line(c, [(x + w, y + 15), (x + w + 40, y + 20), (x + w + 60, y + 2), (x + w + 70, 470)], 2.4, rgb('#3a3f48'), 0.9)

def scene():
    s, c = canvas()
    room(c); back_wall_stuff(c); workdesk(c); power_strip(c)
    desk_props(c); open_case(c); esd_mat(c); monitor_left(c)
    return s

if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else 'out'
    s = scene()
    finish(s, out + '/overview_shop.jpg')
    # 2x (ฉากประกอบเครื่อง · bg_scale 0.5)
    bglib.W, bglib.H = W * 2, H * 2
    s2 = cairo.ImageSurface(cairo.FORMAT_ARGB32, W * 2, H * 2)
    c2 = cairo.Context(s2); c2.scale(2, 2)
    c2.set_line_join(cairo.LINE_JOIN_ROUND); c2.set_line_cap(cairo.LINE_CAP_ROUND)
    _canvas = bglib.canvas
    import gen_workshop as g
    g.canvas = lambda: (s2, c2)
    g.scene()
    finish(s2, out + '/overview_shop_2x.jpg')
