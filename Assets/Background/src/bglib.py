# -*- coding: utf-8 -*-
"""ชุดเครื่องมือวาดพื้นหลังแบบวาดมือ (เส้นหมึกน้ำตาลเข้ม · สีแบน 2 โทน · เส้นสั่นนิด ๆ)
ใช้ร่วมกันทุกฉากใน gen_backgrounds.py — ทุกอย่างเป็นเวกเตอร์ ไม่มีภาพ AI
"""
import math, random
import cairo

W, H = 1152, 648
INK = (0.24, 0.13, 0.05)
rng = random.Random(7)
# [0.9.8 b] สไตล์นุ่มขึ้น (ผู้ใช้ขอ "เนียนตา ไม่การ์ตูนมาก"): เส้นบางลง สีเส้นตามสีวัตถุ ไล่เฉดในพื้นผิว
SOFT = True
LW_K = 0.55       # คูณความหนาเส้น
WOB_K = 0.3       # คูณความสั่นของเส้น
INK_A = 0.78      # ความทึบเส้น


def rgb(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def mix(a, b, t):
    return tuple(a[i] * (1 - t) + b[i] * t for i in range(3))


def shade(c, k):  # k<1 มืดลง (เอียงไปทางม่วงน้ำตาลนิด ๆ แบบภาพวาด)
    d = (c[0] * k * 0.96, c[1] * k * 0.92, c[2] * k * 1.0 + 0.02 * (1 - k))
    return tuple(max(0, min(1, v)) for v in d)


def light(c, k):
    return tuple(min(1, v + (1 - v) * k) for v in c)


def canvas():
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    c = cairo.Context(s)
    c.set_line_join(cairo.LINE_JOIN_ROUND)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    return s, c


def _wob(pts, amt, closed):
    """แบ่งเส้นเป็นช่วงสั้น ๆ แล้วขยับนิด ๆ ให้เหมือนลากด้วยมือ"""
    out = []
    n = len(pts)
    segs = n if closed else n - 1
    for i in range(segs):
        x0, y0 = pts[i]
        x1, y1 = pts[(i + 1) % n]
        L = math.hypot(x1 - x0, y1 - y0)
        k = max(1, int(L / 26))
        for j in range(k):
            t = j / k
            j_amt = 0 if j == 0 else amt
            out.append((x0 + (x1 - x0) * t + rng.uniform(-j_amt, j_amt),
                        y0 + (y1 - y0) * t + rng.uniform(-j_amt, j_amt)))
    if not closed:
        out.append(pts[-1])
    return out


def path(c, pts, closed=True, wob=0.7):
    if SOFT:
        wob *= WOB_K
    p = _wob(pts, wob, closed) if wob else list(pts)
    c.move_to(*p[0])
    for q in p[1:]:
        c.line_to(*q)
    if closed:
        c.close_path()


def _paint(c, fill, ink, lw, alpha):
    """เติมสี (ไล่เฉดบนลงล่างนิด ๆ) + เส้นขอบ ใช้ร่วมกันทุกรูปทรง"""
    if fill is not None:
        x0, y0, x1, y1 = c.fill_extents()
        if SOFT and y1 - y0 > 24 and alpha >= 0.99:
            g = cairo.LinearGradient(0, y0, 0, y1)
            g.add_color_stop_rgb(0, *light(fill, 0.07))
            g.add_color_stop_rgb(1, *shade(fill, 0.86))
            c.set_source(g)
        else:
            c.set_source_rgba(*fill, alpha)
        c.fill_preserve() if ink else c.fill()
    if ink:
        if SOFT:
            col = mix(INK, shade(fill, 0.5), 0.45) if fill is not None else INK
            c.set_source_rgba(*col, INK_A)
            c.set_line_width(max(1.0, lw * LW_K))
        else:
            c.set_source_rgb(*INK)
            c.set_line_width(lw)
        c.stroke()
    c.new_path()


def poly(c, pts, fill=None, ink=True, lw=3.0, wob=0.7, alpha=1.0):
    path(c, pts, True, wob)
    _paint(c, fill, ink, lw, alpha)


def rect(c, x, y, w, h, fill=None, ink=True, lw=3.0, wob=0.6, alpha=1.0):
    poly(c, [(x, y), (x + w, y), (x + w, y + h), (x, y + h)], fill, ink, lw, wob, alpha)


def line(c, pts, lw=2.0, col=INK, alpha=1.0, wob=0.5):
    path(c, pts, False, wob)
    if SOFT and col == INK:
        alpha *= 0.7
        lw = max(1.0, lw * 0.7)
    c.set_source_rgba(*col, alpha)
    c.set_line_width(lw)
    c.stroke()


def rrect(c, x, y, w, h, r, fill=None, ink=True, lw=3.0, alpha=1.0):
    c.new_path()
    c.arc(x + w - r, y + r, r, -math.pi / 2, 0)
    c.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    c.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
    c.arc(x + r, y + r, r, math.pi, 1.5 * math.pi)
    c.close_path()
    _paint(c, fill, ink, lw, alpha)


def ellipse(c, cx, cy, rx, ry, fill=None, ink=True, lw=3.0, alpha=1.0):
    c.save()
    c.translate(cx, cy)
    c.scale(rx, ry)
    c.arc(0, 0, 1, 0, 2 * math.pi)
    c.restore()
    _paint(c, fill, ink, lw, alpha)


def blob(c, cx, cy, r, fill, ink=True, lw=3.0, bumps=7, seed=0, sq=1.0):
    """ก้อนพุ่มไม้/เมฆ: วงกลมหยัก ๆ"""
    rr = random.Random(seed)
    pts = []
    n = bumps * 6
    ph = rr.uniform(0, 6.28)
    for i in range(n):
        a = i / n * 2 * math.pi
        k = 1 + 0.13 * math.sin(a * bumps + ph) + rr.uniform(-0.03, 0.03)
        pts.append((cx + math.cos(a) * r * k, cy + math.sin(a) * r * k * sq))
    poly(c, pts, fill, ink, lw, wob=0)


def vgrad(c, x, y, w, h, top, bot):
    g = cairo.LinearGradient(0, y, 0, y + h)
    g.add_color_stop_rgb(0, *top)
    g.add_color_stop_rgb(1, *bot)
    c.rectangle(x, y, w, h)
    c.set_source(g)
    c.fill()


def leaf(c, x, y, ang, L, wdt, fill, lw=2.2):
    """ใบไม้ปลายแหลม หมุนตามมุม ang (เรเดียน) จากโคน (x,y)"""
    ca, sa = math.cos(ang), math.sin(ang)
    pts = []
    for i in range(13):
        t = i / 12
        w = math.sin(t * math.pi) * wdt
        pts.append((t * L, -w))
    for i in range(12, -1, -1):
        t = i / 12
        w = math.sin(t * math.pi) * wdt * 0.8
        pts.append((t * L, w))
    P = [(x + px * ca - py * sa, y + px * sa + py * ca) for px, py in pts]
    poly(c, P, fill, True, lw, wob=0)
    line(c, [(x, y), (x + L * 0.85 * ca, y + L * 0.85 * sa)], 1.2, shade(fill, 0.6), 0.8, wob=0)


def grain(c, x, y, w, h, col, n=30, seed=1, alpha=0.18):
    """ลายไม้เป็นเส้นสั้น ๆ แนวตั้ง"""
    rr = random.Random(seed)
    for _ in range(n):
        gx = x + rr.uniform(4, w - 4)
        gy = y + rr.uniform(0, h * 0.8)
        L = rr.uniform(h * 0.08, h * 0.3)
        line(c, [(gx, gy), (gx + rr.uniform(-1.5, 1.5), gy + L)], 1.4, col, alpha, wob=0.4)


def hatch(c, pts, col=INK, alpha=0.12, gap=7, lw=1.3):
    """เงาแรเงาเส้นเฉียงแบบการ์ตูนในพื้นที่ polygon"""
    c.save()
    path(c, pts, True, 0)
    c.clip()
    xs = [p[0] for p in pts]; ys = [p[1] for p in pts]
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    c.set_source_rgba(*col, alpha)
    c.set_line_width(lw)
    d = int((x1 - x0) + (y1 - y0))
    for k in range(0, d, gap):
        c.move_to(x0 + k, y0)
        c.line_to(x0 + k - (y1 - y0), y1)
    c.stroke()
    c.restore()


def finish(s, out, warm=True):
    """ใส่เกรนกระดาษ + vignette เบา ๆ แล้วเซฟ jpg"""
    import numpy as np
    from PIL import Image
    buf = s.get_data()
    a = np.ndarray((H, W, 4), np.uint8, buf).copy()
    img = a[:, :, [2, 1, 0]].astype(np.int16)
    r = np.random.RandomState(3)
    n = r.randint(-5, 6, (H, W, 1))
    if SOFT:
        import cv2
        u8 = np.clip(img, 0, 255).astype(np.uint8)
        bl = cv2.GaussianBlur(u8, (0, 0), 1.1)
        u8 = cv2.addWeighted(u8, 0.72, bl, 0.28, 0)                 # ขอบนุ่มลง
        glow = cv2.GaussianBlur(cv2.resize(u8, (W // 4, H // 4)), (0, 0), 6)
        glow = cv2.resize(glow, (W, H))
        hi = cv2.subtract(glow, np.full_like(glow, 150))
        u8 = cv2.add(u8, (hi * 0.6).astype(np.uint8))               # แสงฟุ้งตรงที่สว่าง
        img = u8.astype(np.int16)
        n = n // 2
    img = img + n
    yy, xx = np.mgrid[0:H, 0:W]
    v = ((xx - W / 2) / (W * 0.7)) ** 2 + ((yy - H / 2) / (H * 0.75)) ** 2
    img = img * (1 - 0.16 * np.clip(v, 0, 1))[:, :, None]
    img = np.clip(img, 0, 255).astype(np.uint8)
    Image.fromarray(img).save(out, quality=92)
