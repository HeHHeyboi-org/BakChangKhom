# -*- coding: utf-8 -*-
"""ร้านซ่อมคอมของขม — มุมห้องตัดหน้า (diorama) · เคาน์เตอร์รูปตัว L ตามสเก็ตช์ของผู้ใช้
จุดที่ต้องตรงกับเกม (คืนค่าใน SHOP_SPOTS ให้ Room.tscn / LivingScene.PRESETS ใช้)
"""
from bglib import *
from props import *
from persp import *

SPOTS = {}


def at(c, X, Y, Z, k=1.0):
    """ย้ายจุดกำเนิดไปที่ P(X,Y,Z) และย่อตามความลึก (วาด prop แบบฐานอยู่ที่ (0,0))"""
    x, y = P(X, Y, Z)
    c.save()
    c.translate(x, y)
    c.scale(S(Z) * k, S(Z) * k)


def outside_view(c, x, y, w, h, sunset=False, door=False):
    if sunset:
        vgrad(c, x, y, w, h, rgb('#f39a55'), rgb('#ffd88c'))
    else:
        vgrad(c, x, y, w, h, SKY_T, SKY_B)
    hy = y + h * (0.62 if door else 0.55)
    cloud(c, x + w * 0.2, y + h * 0.12, 0.6, 3)
    poly(c, [(x - 5, hy), (x + w * 0.4, hy - h * 0.1), (x + w + 5, hy - h * 0.04), (x + w + 5, y + h + 5), (x - 5, y + h + 5)],
         rgb('#9ccc6a'), lw=2, wob=0.8)
    if door:
        poly(c, [(x + w * 0.35, hy), (x + w * 0.65, hy), (x + w + 10, y + h + 5), (x - 10, y + h + 5)], rgb('#e0b47e'), lw=2, wob=1)


def back_wall(c, variant, empty, stock=True):
    bx0, by0 = P(-1, CEIL, 1)
    bx1, by1 = P(1, 0, 1)
    plank_wall(c, bx0, by0, bx1 - bx0, by1 - by0, pw=32, seed=11)
    beam(c, bx0, by0, bx1 - bx0, 16)
    louver(c, 480, 66, 90, 30, 6)
    louver(c, 590, 66, 90, 30, 6)
    # หน้าต่างเล็กผนังหลังขวา + ต้นไม้ข้างนอก (ไหว)
    wx, wy, ww, wh = 790, 118, 110, 140
    c.save(); c.rectangle(wx, wy, ww, wh); c.clip()
    outside_view(c, wx, wy, ww, wh, variant == 'quiet')
    tree(c, wx + 70, wy + 70, 40, seed=5)
    c.restore()
    for r in ((wx - 10, wy - 10, ww + 20, 10), (wx - 10, wy + wh, ww + 20, 12), (wx - 10, wy, 10, wh), (wx + ww, wy, 10, wh)):
        rect(c, *r, WOOD, lw=2.6)
    line(c, [(wx + ww / 2, wy), (wx + ww / 2, wy + wh)], 4, WOOD, 1, wob=0)
    SPOTS['sway_backtree'] = (wx, wy, ww, wh)
    # บอร์ดประกาศ/ปฏิทิน (ตรงจุด Event)
    rect(c, 228, 238, 46, 62, CREAM, lw=2.4); rect(c, 228, 238, 46, 12, rgb('#c0423a'), lw=2)
    for i in range(3):
        for j in range(4):
            rect(c, 233 + j * 10, 256 + i * 13, 6, 7, shade(CREAM, 0.7), ink=False)
    if empty:
        return
    # กระดานไม้ก๊อกแปะใบงาน (เกมแปะโน้ตจริงตามงานที่รับไว้ · StageProps)
    bx, by, bw, bh = 292, 152, 138, 196
    rect(c, bx - 8, by - 8, bw + 16, bh + 16, rgb('#8a5530'), lw=3)
    rect(c, bx, by, bw, bh, rgb('#c9955a'), lw=2)
    rr_ = random.Random(4)
    for _ in range(90):
        ellipse(c, bx + rr_.uniform(4, bw - 4), by + rr_.uniform(4, bh - 4), 1.3, 1.3, rgb('#a8763e'), ink=False, alpha=0.8)
    rrect(c, bx + bw / 2 - 34, by - 22, 68, 20, 5, rgb('#e07a3a'), lw=2)     # ป้ายหัวกระดาน
    line(c, [(bx + bw / 2 - 20, by - 12), (bx + bw / 2 + 20, by - 12)], 2.4, CREAM, 1, wob=0)
    SPOTS['board'] = (bx, by, bw, bh)
    if stock:   # ฉากบทสนทนา: แปะโน้ตตัวอย่างไว้ให้ดูมีงาน
        for k, (nx, ny, a) in enumerate(((bx + 8, by + 8, -0.05), (bx + 72, by + 12, 0.06), (bx + 14, by + 74, 0.04))):
            c.save(); c.translate(nx + 28, ny + 30); c.rotate(a)
            rect(c, -28, -30, 58, 62, [CREAM, rgb('#fff3a8'), rgb('#ffd6e0')][k], lw=1.8)
            for i in range(3):
                line(c, [(-20, -14 + i * 12), (18 - i * 6, -14 + i * 12)], 1.6, INK, 0.5, wob=0)
            ellipse(c, 0, -26, 4, 4, rgb('#c0423a'), lw=1.2)
            c.restore()
    # ตู้ชั้นกลาง
    sx0, sx1, sy0, sy1 = 436, 770, 118, 330
    rect(c, sx0, sy0, sx1 - sx0, sy1 - sy0, shade(WOOD, 0.8), lw=3)
    rect(c, sx0 + 8, sy0 + 8, sx1 - sx0 - 16, sy1 - sy0 - 8, shade(WALL, 0.55), ink=False)
    rows = [180, 250, 320]
    bcol = [rgb('#3d6fa0'), rgb('#4f9a3e'), rgb('#c0423a'), rgb('#d8b23a')]
    kinds = [['box', 'pc', 'bin', 'pcw', 'box', 'bin'], ['bin', 'box', 'pc', 'bin', 'box', 'pcw'], ['box', 'bin', 'box', 'pc', 'bin', 'box']]
    SPOTS['shelf_rows'] = [(sx0 + 12, base, sx1 - sx0 - 24) for base in rows]
    for r, base in enumerate(rows):
        shelf(c, sx0, base, sx1 - sx0, 10)
        if not stock:
            continue
        x = sx0 + 14
        for i, k in enumerate(kinds[r]):
            if k == 'box':
                box(c, x, base - 36, 40, 36); x += 50
            elif k == 'pc':
                pc_tower(c, x, base - 50, 26, 50, side=False); x += 36
            elif k == 'pcw':
                pc_tower_white(c, x, base - 46, 24, 46); x += 36
            else:
                bin_(c, x, base - 28, 42, 28, bcol[(r + i) % 4]); x += 50
    # ชั้นติดผนังขวาของตู้ + ต้นไม้เล็ก (ไหว)
    shelf(c, 790, 300, 110, 10)
    small_plant(c, 800, 232, 70, 68, seed=8)
    SPOTS['sway_shelfplant'] = (800, 232, 70, 58)
    box(c, 860, 276, 34, 24, tape=False)


def counter(c, empty):
    wood = rgb('#7e4a2a')
    top = rgb('#c98a52')
    # ชิ้นยาว (ด้านหลัง) ก่อน แล้วชิ้นข้างที่ยื่นมาหน้า
    box3(c, -0.42, 0.52, 0, 230, 0.48, 0.62, wood, top=top)
    # แผ่นหน้าเคาน์เตอร์ตกแต่ง
    for X0, X1 in ((-0.36, -0.06), (0.0, 0.3)):
        quad(c, [(X0, 40, 0.48), (X1, 40, 0.48), (X1, 190, 0.48), (X0, 190, 0.48)], shade(wood, 0.86), lw=2.2)
    # [ผู้ใช้ 16 ธ.ค.] เอาตัวยื่นด้านหน้าออก เหลือเคาน์เตอร์ยาวตัวเดียว
    SPOTS['counter_top'] = [P(-0.64, 230, 0.2), P(0.52, 230, 0.48)]
    if empty:
        return
    # ของบนเคาน์เตอร์ (ตามวงแดงในสเก็ตช์: มุมซ้าย · กลาง · ขวา)
    # สมุดความสัมพันธ์ลูกค้า (ปกหนังสีแดง เปิดแง้ม) ปลายซ้ายของเคาน์เตอร์ = ปุ่ม "สมุดลูกค้า" ในเกม
    bx, by = P(-0.33, 230, 0.53)
    k = S(0.53)
    c.save(); c.translate(bx, by); c.scale(k, k)
    poly(c, [(-44, -4), (40, -4), (52, -16), (-32, -16)], rgb('#efe2c4'), lw=2)                 # หน้ากระดาษ
    poly(c, [(-48, 0), (36, 0), (50, -14), (-34, -14)], rgb('#a8322c'), lw=2.4)               # ปก
    poly(c, [(-48, 0), (36, 0), (36, 6), (-48, 6)], rgb('#7a221e'), lw=2)                      # สันล่าง
    poly(c, [(-10, -7), (12, -7), (16, -11), (-6, -11)], rgb('#f0c23a'), lw=1.2)               # ป้ายทอง
    ellipse(c, 2, -9, 4, 2.4, rgb('#ff7ab0'), ink=False)                                         # หัวใจ
    poly(c, [(20, 0), (24, 0), (26, 14), (22, 10), (18, 14)], rgb('#e07a3a'), lw=1.2)          # ที่คั่น
    c.restore()
    SPOTS['book'] = (bx - 52 * k, by - 22 * k, bx + 56 * k, by + 16 * k)
    at(c, 0.16, 230, 0.58)        # กระดิ่ง + กล่องเงิน (ขวาของแผ่นรองซ่อม)
    rect(c, -38, -34, 60, 34, rgb('#5a7f9e'), lw=2.4); rect(c, -30, -26, 44, 10, rgb('#cfe6f5'), lw=1.6)
    ellipse(c, 44, -6, 16, 6, rgb('#d8b23a'), lw=2); ellipse(c, 44, -14, 10, 9, rgb('#e8c24a'), lw=2)
    c.restore()
    at(c, 0.08, 230, 0.55)         # กลาง: แผ่นรองซ่อม + เครื่องมือ + แรม
    poly(c, [(-80, -4), (80, -4), (70, -22), (-70, -22)], rgb('#2f6b4a'), lw=2.2)
    for i in range(4):
        rect(c, -50 + i * 26, -18, 18, 6, rgb('#d8b23a'), lw=1.2)
    rrect(c, 30, -30, 12, 26, 4, rgb('#e07a3a'), lw=1.6)
    c.restore()
    # จุดวางเครื่องลูกค้าบนเคาน์เตอร์ (เกมวางไอคอนเครื่องเองตามชั้นวางงานซ่อม)
    SPOTS['order_slots'] = [P(X, 230, Z) + (S(Z),) for X, Z in ((-0.36, 0.55), (-0.2, 0.55), (0.3, 0.56), (0.44, 0.56))]   # (เกมใช้ค่าใน StageProps.ORDER_SLOTS)


def khom_pc_on_counter(c):
    """คอมของขมวางบนเคาน์เตอร์ข้างตัวขม (จอหันเข้าหาขม ลูกค้าเห็นหลังจอ) = จุด PC ในเกม"""
    DY, X0 = 230, -0.42      # X0 = ขอบซ้ายของจอ (ชิดซ้ายของเคาน์เตอร์ยาว ไม่บังหน้าขม)
    def x(d):
        return X0 + d
    box3(c, x(0.04), x(0.18), DY, DY + 5, 0.57, 0.61, METAL)                     # ฐานจอ
    box3(c, x(0.095), x(0.125), DY + 5, DY + 40, 0.585, 0.595, METAL)            # ขาจอ
    box3(c, x(0.0), x(0.22), DY + 34, DY + 150, 0.565, 0.585, rgb('#3a3d45'), top=rgb('#4a4f5a'), side=rgb('#2a2d34'))
    quad(c, [(x(0.01), DY + 150, 0.585), (x(0.21), DY + 150, 0.585), (x(0.21), DY + 156, 0.6), (x(0.01), DY + 156, 0.6)], rgb('#9fd8f5'), lw=1, ink=False, alpha=0.6)
    lx, ly = P(x(0.11), DY + 95, 0.565)
    ellipse(c, lx, ly, 6, 6, rgb('#4a4f5a'), lw=1.4)                            # โลโก้หลังจอ
    quad(c, [(x(0.03), DY + 1, 0.61), (x(0.19), DY + 1, 0.61), (x(0.19), DY + 1, 0.62), (x(0.03), DY + 1, 0.62)], rgb('#30333b'), lw=1.2)
    SPOTS['pc'] = bbox(x(0.0), x(0.22), DY, DY + 150, 0.565, 0.6)
    SPOTS['pc_glow'] = P(x(0.11), DY + 160, 0.6)


def waiting_bench(c):
    """มุมรอของลูกค้า: ม้านั่งไม้ชิดผนังซ้าย + โต๊ะเตี้ยมีหนังสือ/แก้วน้ำ"""
    wood = rgb('#9a5f34')
    box3(c, -1.0, -0.97, 90, 190, 0.1, 0.4, shade(wood, 0.9))                  # พนักพิง (ชิดผนัง)
    box3(c, -1.0, -0.82, 70, 88, 0.1, 0.4, wood, top=rgb('#c08050'))           # ที่นั่ง
    for Z in (0.12, 0.38):
        box3(c, -0.84, -0.82, 0, 70, Z - 0.01, Z + 0.01, shade(wood, 0.7))     # ขา
    box3(c, -0.74, -0.62, 0, 60, 0.16, 0.26, rgb('#7e4a2a'), top=rgb('#b07a48'))  # โต๊ะเตี้ย
    x, y = P(-0.68, 60, 0.21)
    rect(c, x - 22, y - 8, 30, 8, rgb('#3d6fa0'), lw=1.6); rect(c, x - 18, y - 14, 26, 6, rgb('#e07a3a'), lw=1.4)
    ellipse(c, x + 22, y - 9, 7, 9, rgb('#f4efe3'), lw=1.6)


def khom_desk(c, zoff=0.46):
    """โต๊ะคอมของขม ชิดผนังซ้าย หลังเคาน์เตอร์ (ฝั่งขม) — จอหันขวาเข้าหาขม · zoff = เลื่อนลึกเข้าไปจากหน้าจอ"""
    import persp
    persp.ZOFF = zoff
    try:
        _khom_desk(c)
    finally:
        persp.ZOFF = 0.0


def _khom_desk(c):
    DY = 190
    wood = rgb('#7e4a2a')   # โทนเดียวกับเคาน์เตอร์
    box3(c, -1.0, -0.7, 0, DY, -0.18, 0.38, wood, top=rgb('#c98a52'))   # ยื่นออกมาด้านหน้า = ที่แกะเครื่อง
    # ปีกโต๊ะ (รูปตัว L) ต่อจากหลังโต๊ะ ยื่นไปทางขวาเลียบผนังหลัง
    box3(c, -0.7, -0.44, 0, DY, 0.27, 0.38, wood, top=rgb('#c98a52'))
    quad(c, [(-0.68, 40, 0.27), (-0.46, 40, 0.27), (-0.46, 150, 0.27), (-0.68, 150, 0.27)], shade(wood, 0.85), lw=2)
    quad(c, [(-0.6, 92, 0.27), (-0.54, 92, 0.27), (-0.54, 100, 0.27), (-0.6, 100, 0.27)], METAL, lw=1.2)
    at(c, -0.6, DY, 0.32)
    rect(c, -34, -22, 48, 22, rgb('#c0423a'), lw=2)                    # กล่องเครื่องมือ
    rect(c, -26, -29, 32, 7, rgb('#8e2f28'), lw=1.6)
    rect(c, 24, -6, 28, 6, rgb('#2f6b4a'), lw=1.4)                     # แรมวางรอ
    c.restore()
    # ลิ้นชักหน้าโต๊ะ
    quad(c, [(-0.96, 40, -0.18), (-0.74, 40, -0.18), (-0.74, 150, -0.18), (-0.96, 150, -0.18)], shade(wood, 0.85), lw=2)
    quad(c, [(-0.88, 92, -0.18), (-0.82, 92, -0.18), (-0.82, 100, -0.18), (-0.88, 100, -0.18)], METAL, lw=1.4)
    # แผ่นยางกันไฟฟ้าสถิต (ที่แกะเครื่อง) + ไขควง
    quad(c, [(-0.97, DY + 1, -0.15), (-0.73, DY + 1, -0.15), (-0.73, DY + 1, 0.06), (-0.97, DY + 1, 0.06)], rgb('#2f6b4a'), lw=1.8)
    sx, sy = P(-0.76, DY + 2, -0.1)
    line(c, [(sx - 22, sy), (sx + 6, sy - 3)], 4, rgb('#b7bcc4'), 1, wob=0)
    line(c, [(sx + 6, sy - 3), (sx + 24, sy - 5)], 7, rgb('#e07a3a'), 1, wob=0)
    SPOTS['work_slots'] = [P(-0.92, DY, -0.12) + (S(-0.12),), P(-0.79, DY, -0.12) + (S(-0.12),)]
    # เคสคอมวางมุมหลังโต๊ะ
    box3(c, -0.99, -0.9, DY, DY + 120, 0.27, 0.36, rgb('#2d3038'), top=rgb('#4a4f5a'))
    lx, ly = P(-0.9, DY + 30, 0.29)
    ellipse(c, lx, ly, 3, 3, rgb('#7cf0a8'), ink=False)
    # โคมไฟตั้งโต๊ะ มุมหลังขวาของโต๊ะ (วาดก่อนจอเพราะอยู่ลึกกว่า)
    at(c, -0.77, DY, 0.35, 0.85)
    lamp(c, 0, -90)
    c.restore()
    bx, by = P(-0.77, DY, 0.35)
    SPOTS['lamp'] = (bx, by - 78 * 0.85 * S(0.35))
    SPOTS['desk_pc'] = None
    # ขาจอ + ฐาน
    box3(c, -0.93, -0.85, DY, DY + 6, 0.17, 0.25, METAL)
    box3(c, -0.9, -0.88, DY + 6, DY + 50, 0.2, 0.22, METAL)
    # ตัวจอ (บาง ๆ หันหน้าเข้าห้อง)
    box3(c, -0.9, -0.875, DY + 40, DY + 150, 0.1, 0.32, rgb('#25272d'), top=rgb('#3a3d45'), side=rgb('#25272d'))
    scr = [P(-0.875, DY + 50, 0.115), P(-0.875, DY + 50, 0.305), P(-0.875, DY + 140, 0.305), P(-0.875, DY + 140, 0.115)]
    poly(c, scr, rgb('#6fbbe8'), ink=False, wob=0)
    win = [P(-0.875, DY + 92, 0.14), P(-0.875, DY + 92, 0.24), P(-0.875, DY + 132, 0.24), P(-0.875, DY + 132, 0.14)]
    poly(c, win, CREAM, ink=False, alpha=0.85, wob=0)
    bar = [P(-0.875, DY + 128, 0.14), P(-0.875, DY + 128, 0.24), P(-0.875, DY + 132, 0.24), P(-0.875, DY + 132, 0.14)]
    poly(c, bar, rgb('#e07a3a'), ink=False, wob=0)
    # คีย์บอร์ด + เมาส์ บนโต๊ะ
    quad(c, [(-0.82, DY + 1, 0.12), (-0.76, DY + 1, 0.12), (-0.76, DY + 1, 0.3), (-0.82, DY + 1, 0.3)], rgb('#30333b'), lw=2)
    for k in range(6):
        Z = 0.135 + k * 0.027
        line(c, [P(-0.815, DY + 2, Z), P(-0.765, DY + 2, Z)], 1.2, light(METAL, 0.4), 0.7, wob=0)
    mx, my = P(-0.75, DY + 1, 0.08)
    ellipse(c, mx, my, 9, 5, rgb('#30333b'), lw=1.8)
    SPOTS['pc'] = bbox(-1.0, -0.7, 0, DY + 150, 0.04, 0.38)


def scene_shop3d(variant='open', layer='full'):
    """layer: full = ภาพเต็ม (ฉากบทสนทนา) · room = ไม่มีเคาน์เตอร์ ชั้นว่าง (ฉากร้านในเกม ของจริงวางทับ) · fg = เคาน์เตอร์อย่างเดียว พื้นโปร่งใส"""
    SPOTS.clear()
    s, c = canvas()
    if layer == 'fg':
        counter(c, False)
        return s
    empty = variant == 'empty'
    sunset = variant == 'quiet'
    rect(c, 0, 0, W, H, shade(WALL, 0.5), ink=False)
    back_wall(c, variant, empty, stock=layer != 'room')
    # ผนังซ้าย + หน้าต่าง (แสงเข้าจากตรงนี้)
    side_wall_planks(c, -1, shade(WALL, 0.9), seed=2)
    def lview(cc, x, y, w, h):
        outside_view(cc, x, y, w, h, sunset)
        for k, (bx, by) in enumerate(((x + w * 0.3, y + h * 0.75), (x + w * 0.7, y + h * 0.8), (x + w * 0.5, y + h * 0.95))):
            blob(cc, bx, by, w * 0.3, LEAF if k % 2 else LEAF_D, lw=2.2, seed=40 + k)
    wall_quad_view(c, -1, 0.42, 0.82, 290, 540, lview)
    wb = bbox(-1, -1, 290, 540, 0.42, 0.82)
    SPOTS['sway_window'] = (wb[0], (wb[1] + wb[3]) / 2, wb[2] - wb[0], (wb[3] - wb[1]) / 2)
    SPOTS['win'] = wb
    # ผนังขวา + ประตูเปิดออกหน้าบ้าน
    side_wall_planks(c, 1, shade(WALL, 0.78), seed=3)
    def dview(cc, x, y, w, h):
        outside_view(cc, x, y, w, h, sunset, door=True)
        for k in range(3):
            blob(cc, x + w * (0.15 + k * 0.4), y + h * 0.6, w * 0.22, LEAF_D, lw=2, seed=60 + k)
    wall_quad_view(c, 1, 0.34, 0.64, 0, 470, dview)
    SPOTS['door'] = bbox(1, 1, 0, 470, 0.34, 0.64)
    # บานประตูเปิดแง้มเข้าข้างใน
    quad(c, [(1, 0, 0.34), (0.86, 0, 0.3), (0.86, 470, 0.3), (1, 470, 0.34)], rgb('#8a5530'), lw=3)
    quad(c, [(0.98, 60, 0.335), (0.88, 60, 0.305), (0.88, 210, 0.305), (0.98, 210, 0.335)], shade(rgb('#8a5530'), 0.8), lw=2)
    # เพดาน (คาน)
    poly(c, [(0, 0), (W, 0), P(1, CEIL, 1), P(-1, CEIL, 1)], shade(WOOD_D, 0.8), lw=3)
    for k in range(5):
        Z = k / 4
        line(c, [P(-1, CEIL, Z), P(1, CEIL, Z)], 5, WOOD_D, 1, wob=0.3)
    # พื้น
    floor_grid(c, FLOOR)
    # แสงแดดจากหน้าต่างซ้ายตกพื้น — ลำแสงออกจากช่องหน้าต่างจริง เอียงลงมาทางขวาหน้า
    def lit(X, Y, Z):   # จุดบนพื้นที่แสงจากจุดหน้าต่างไปตก
        return (X + Y * 0.0016, 0, Z - Y * 0.00018)
    wt0, wt1, wb0, wb1 = (-1, 540, 0.42), (-1, 540, 0.82), (-1, 290, 0.42), (-1, 290, 0.82)
    patch = [P(*lit(*wb0)), P(*lit(*wb1)), P(*lit(*wt1)), P(*lit(*wt0))]
    SPOTS['sun_floor'] = patch
    SPOTS['sun'] = [P(*wt1), P(*wt0), P(*lit(*wt0)), P(*lit(*wt1))]
    if not sunset:
        poly(c, patch, rgb('#fff1c2'), ink=False, alpha=0.24, wob=0)
    # พัดลมมุมหลังขวา
    fx, fy = P(0.72, 0, 0.86)
    s_ = S(0.86)
    fan(c, fx, fy - 150 * s_, 36 * s_, fy)
    SPOTS['fan'] = (fx, fy - 150 * s_, 36 * s_)
    # พรมหน้าเคาน์เตอร์
    quad(c, [(-0.3, 0, 0.12), (0.4, 0, 0.12), (0.4, 0, 0.4), (-0.3, 0, 0.4)], rgb('#b5513a'), lw=2.6, wob=0.4)
    quad(c, [(-0.25, 0, 0.16), (0.35, 0, 0.16), (0.35, 0, 0.36), (-0.25, 0, 0.36)], rgb('#d9a050'), ink=False, alpha=0.5, wob=0)
    khom_desk(c)        # โต๊ะคอมของขม หลังเคาน์เตอร์ (ลึกกว่าเคาน์เตอร์ วาดก่อน)
    if layer == 'full':
        counter(c, empty)
    else:
        counter(cairo.Context(cairo.ImageSurface(cairo.FORMAT_ARGB32, 4, 4)), empty)   # เก็บ SPOTS อย่างเดียว
    # ตำแหน่งตัวละคร: ขมยืนหลังเคาน์เตอร์กลางจอ · ลูกค้ายืนหน้าเคาน์เตอร์
    SPOTS['khom'] = P(0.0, 0, 0.72) + (430 * S(0.72),)
    SPOTS['khom_desk_x'] = P(-0.58, 0, 0.72)[0]
    SPOTS['guest'] = P(0.36, 0, 0.3) + (430 * S(0.3),)
    if variant == 'busy':
        box3(c, 0.2, 0.36, 0, 90, 0.3, 0.4, rgb('#c8935a'))
        box3(c, 0.24, 0.34, 90, 150, 0.32, 0.38, rgb('#d9a66a'))
        at(c, 0.55, 0, 0.3); pc_tower(c, -20, -110, 44, 110); c.restore()
    # ต้นไม้ใหญ่มุมหน้าขวา (ไหว)
    px, py = P(0.84, 0, 0.14)
    potted_plant(c, px - 70, py - 250, 140, 250, seed=12)
    SPOTS['sway_plant'] = (px - 70, py - 250, 140, 190)
    # หลอดไฟห้อยกลางร้าน
    lx, ly = P(0.05, CEIL, 0.55)
    ly += 40
    line(c, [(lx, ly - 40), (lx, ly + 40)], 2, INK, 1, wob=0)
    poly(c, [(lx - 20, ly + 40), (lx + 20, ly + 40), (lx + 12, ly + 28), (lx - 12, ly + 28)], rgb('#3d6f5a'), lw=2, wob=0)
    ellipse(c, lx, ly + 44, 7, 5, rgb('#fff3c0'), lw=1.6)
    SPOTS['bulb'] = (lx, ly + 44)
    if variant == 'after':
        # หนึ่งปีต่อมา: ไฟประดับ + ป้ายผ้า
        pts = [(260 + i * 72, 70 + (i % 2) * 14) for i in range(10)]
        line(c, pts, 1.6, INK, 0.8, wob=0)
        for i, (x, y) in enumerate(pts):
            ellipse(c, x, y + 8, 6, 8, [rgb('#ff7ab0'), rgb('#ffd27f'), rgb('#7fd0ff')][i % 3], lw=1.4)
        rect(c, 600, 96, 150, 18, rgb('#e8dcc0'), lw=2.2)
    if sunset:
        rect(c, 0, 0, W, H, rgb('#ff8a3a'), ink=False, alpha=0.16)
    return s
