# -*- coding: utf-8 -*-
"""มุมมองแบบห้องตัดหน้า (diorama 3/4) — ฉากร้านและฉากในห้อง
พิกัดโลก: X -1..1 (ซ้าย-ขวา) · Y 0 = พื้น ขึ้นข้างบน · Z 0 = ขอบหน้าจอ 1 = ผนังหลัง
"""
from bglib import *
from props import WOOD

VPX, VPY, CAM = 576.0, 15.0, 675.0
BACK_S = 0.6
CEIL = 633.0


ZOFF = 0.0   # เลื่อนวัตถุทั้งชิ้นเข้าลึก (ใช้ตอนวาดโต๊ะคอมหลังเคาน์เตอร์)


def S(z):
    return 1 - (1 - BACK_S) * (z + ZOFF)


def P(X, Y, Z):
    s = S(Z)
    return (VPX + X * 576 * s, VPY + (CAM - Y) * s)


def quad(c, pts3, fill, lw=3.0, ink=True, alpha=1.0, wob=0.6):
    poly(c, [P(*p) for p in pts3], fill, ink, lw, wob, alpha)


def box3(c, X0, X1, Y0, Y1, Z0, Z1, col, top=None, lw=3.0, front=None, side=None):
    """กล่อง 3 มิติ วาดหน้า/ด้านข้าง/ด้านบนที่มองเห็น"""
    top = top or light(col, 0.18)
    front = front or col
    side = side or shade(col, 0.72)
    cx = (X0 + X1) / 2
    # ด้านข้างที่หันเข้าหากลางจอ
    if cx < 0:
        quad(c, [(X1, Y0, Z0), (X1, Y0, Z1), (X1, Y1, Z1), (X1, Y1, Z0)], side, lw)
    elif X0 > 0:
        quad(c, [(X0, Y0, Z0), (X0, Y0, Z1), (X0, Y1, Z1), (X0, Y1, Z0)], side, lw)
    # ด้านบน (เห็นเมื่ออยู่ใต้ระดับตา)
    if Y1 < CAM:
        quad(c, [(X0, Y1, Z0), (X1, Y1, Z0), (X1, Y1, Z1), (X0, Y1, Z1)], top, lw)
    quad(c, [(X0, Y0, Z0), (X1, Y0, Z0), (X1, Y1, Z0), (X0, Y1, Z0)], front, lw)


def bbox(X0, X1, Y0, Y1, Z0, Z1):
    pts = [P(x, y, z) for x in (X0, X1) for y in (Y0, Y1) for z in (Z0, Z1)]
    xs = [p[0] for p in pts]; ys = [p[1] for p in pts]
    return (min(xs), min(ys), max(xs), max(ys))


def floor_grid(c, col, n_lines=14, rows=7):
    quad(c, [(-1, 0, 0), (1, 0, 0), (1, 0, 1), (-1, 0, 1)], col, lw=3, wob=0.4)
    for k in range(n_lines + 1):
        X = -1 + 2 * k / n_lines
        line(c, [P(X, 0, 0), P(X, 0, 1)], 1.8, INK, 0.4, wob=0.6)
    rr = random.Random(5)
    for r in range(1, rows):
        Z = r / rows
        for k in range(n_lines):
            if rr.random() < 0.45:
                X = -1 + 2 * k / n_lines
                line(c, [P(X, 0, Z), P(X + 2 / n_lines, 0, Z)], 1.4, INK, 0.3, wob=0.3)


def side_wall_planks(c, X, col, n=16, seed=0):
    rr = random.Random(seed)
    for k in range(n):
        Z0, Z1 = k / n, (k + 1) / n
        cc = shade(col, 0.9 + rr.uniform(-0.05, 0.06))
        quad(c, [(X, 0, Z0), (X, 0, Z1), (X, CEIL, Z1), (X, CEIL, Z0)], cc, lw=2.2, wob=0.4)


def wall_quad_view(c, X, Z0, Z1, Y0, Y1, draw_view, frame=WOOD):
    """หน้าต่าง/ประตูบนผนังข้าง: clip เป็นสี่เหลี่ยมเอียง แล้วให้ draw_view วาดวิวข้างนอก (พิกัดจอ)"""
    pts = [P(X, Y0, Z0), P(X, Y0, Z1), P(X, Y1, Z1), P(X, Y1, Z0)]
    c.save()
    path(c, pts, True, 0)
    c.clip()
    xs = [p[0] for p in pts]; ys = [p[1] for p in pts]
    draw_view(c, min(xs), min(ys), max(xs) - min(xs), max(ys) - min(ys))
    c.restore()
    t = 0.035
    for (a0, a1, b0, b1) in ((Z0 - t, Z1 + t, Y1, Y1 + 26), (Z0 - t, Z1 + t, Y0 - 26, Y0),
                              (Z0 - t, Z0, Y0, Y1), (Z1, Z1 + t, Y0, Y1)):
        quad(c, [(X, b0, a0), (X, b0, a1), (X, b1, a1), (X, b1, a0)], frame, lw=2.6, wob=0.3)
