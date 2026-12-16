"""[0.9.8] ผิว UI สไตล์ B (กรอบไม้ + กระดาษ · เส้นขอบหนาแบบเส้นตัวละคร · เงาแข็ง) — Docs/UI_SKIN_0_9_8.md
สร้าง Assets/UI/Skin/*.png + sb_*.tres (StyleBoxTexture 9-slice) · รัน: pip install pycairo numpy pillow แล้ว
python3 Assets/UI/Skin/src/gen_ui_skin.py      (จากโฟลเดอร์โปรเจกต์)
แก้สี/ความหนา/ความโยกที่ค่าคงที่ด้านบน แล้วรันใหม่ · ภาพสุ่มด้วย seed คงที่ (รันซ้ำได้ภาพเดิม)
"""
import math, random, sys, os
import cairo
import numpy as np
from PIL import Image, ImageFilter

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
RES = "res://Assets/UI/Skin/"
os.makedirs(OUT, exist_ok=True)

INK = (0.24, 0.13, 0.05)        # เส้นขอบ (โทนเดียวกับเส้นตัวละคร)
SHADOW = (0.15, 0.08, 0.02, 0.42)
PAPER = (0.99, 0.95, 0.86)
PAPER_EDGE = (0.93, 0.84, 0.66)
RIBBON = (0.70, 0.34, 0.06)
RIBBON_DARK = (0.50, 0.22, 0.03)
WOOD = (0.62, 0.38, 0.17)
WOOD_DARK = (0.42, 0.24, 0.09)
WOOD_LIGHT = (0.76, 0.52, 0.27)


def wobble_rect(w, h, r, amp, seed, step=6):
    """จุดรอบสี่เหลี่ยมมุมมน โยกนิด ๆ แบบวาดมือ (คลื่นยาว ไม่สั่นถี่ → ยืดแบบ 9-slice ไม่เพี้ยน)"""
    rnd = random.Random(seed)
    ph = [rnd.uniform(0, 6.28) for _ in range(6)]
    pts = []
    def add(x, y, t):
        d = amp * (0.6 * math.sin(t * 0.045 + ph[0]) + 0.4 * math.sin(t * 0.11 + ph[1]))
        pts.append((x, y, d))
    t = 0
    # เดินตามขอบตามเข็ม: บน ขวา ล่าง ซ้าย + มุมโค้ง
    segs = []
    def line(x0, y0, x1, y1):
        n = max(2, int(math.hypot(x1 - x0, y1 - y0) / step))
        return [(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n) for i in range(n)]
    def arc(cx, cy, a0, a1):
        n = 8
        return [(cx + r * math.cos(a0 + (a1 - a0) * i / n), cy + r * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n)]
    path = (line(r, 0, w - r, 0) + arc(w - r, r, -math.pi / 2, 0) + line(w, r, w, h - r) + arc(w - r, h - r, 0, math.pi / 2)
            + line(w - r, h, r, h) + arc(r, h - r, math.pi / 2, math.pi) + line(0, h - r, 0, r) + arc(r, r, math.pi, 1.5 * math.pi))
    cx, cy = w / 2, h / 2
    out = []
    for i, (x, y) in enumerate(path):
        t += step
        d = amp * (0.6 * math.sin(t * 0.045 + ph[0]) + 0.4 * math.sin(t * 0.11 + ph[1]))
        # ดันออก/เข้าแนวตั้งฉาก (ประมาณจากทิศไปจุดกลาง)
        nx, ny = x - cx, y - cy
        l = math.hypot(nx, ny) or 1
        out.append((x + nx / l * d, y + ny / l * d))
    return out


def poly(cr, pts, ox=0, oy=0):
    cr.move_to(pts[0][0] + ox, pts[0][1] + oy)
    for x, y in pts[1:]:
        cr.line_to(x + ox, y + oy)
    cr.close_path()


def noise_tex(w, h, base, amp, seed, fibers=0, blur=0.6):
    """ลายเนื้อกระดาษ: noise ละเอียด + เส้นใยจาง ๆ → RGBA uint8"""
    rng = np.random.default_rng(seed)
    n = rng.normal(0, 1, (h, w)).astype(np.float32)
    img = Image.fromarray(((n * 0.5 + 0.5).clip(0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(blur))
    n = (np.asarray(img).astype(np.float32) / 255 - 0.5) * 2
    big = Image.fromarray(((rng.normal(0, 1, (h // 16 + 2, w // 16 + 2)) * 0.5 + 0.5).clip(0, 1) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
    n2 = (np.asarray(big).astype(np.float32) / 255 - 0.5) * 2
    rgb = np.zeros((h, w, 3), np.float32)
    for c in range(3):
        rgb[..., c] = base[c] + n * amp + n2 * amp * 0.8
    out = (rgb.clip(0, 1) * 255).astype(np.uint8)
    im = Image.fromarray(out, "RGB").convert("RGBA")
    if fibers:
        cr_s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
        cr = cairo.Context(cr_s)
        rnd = random.Random(seed)
        for _ in range(fibers):
            x, y = rnd.uniform(0, w), rnd.uniform(0, h)
            a = rnd.uniform(0, 6.28)
            L = rnd.uniform(4, 14)
            cr.set_source_rgba(0.45, 0.32, 0.18, rnd.uniform(0.05, 0.13))
            cr.set_line_width(0.7)
            cr.move_to(x, y)
            cr.curve_to(x + L * 0.3 * math.cos(a + 0.5), y + L * 0.3 * math.sin(a + 0.5), x + L * 0.7 * math.cos(a - 0.4), y + L * 0.7 * math.sin(a - 0.4), x + L * math.cos(a), y + L * math.sin(a))
            cr.stroke()
        f = Image.frombuffer("RGBA", (w, h), cr_s.get_data(), "raw", "BGRA", 0, 1)
        im = Image.alpha_composite(im, f)
    return im


def wood_tex(w, h, seed, vertical=False):
    """ลายไม้: แผ่นไม้แนวนอน มีเสี้ยนโค้ง ปุ่มไม้ สีต่างกันทีละแผ่น"""
    rnd = random.Random(seed)
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    cr = cairo.Context(s)
    plank = 22
    y = 0
    while y < h:
        k = rnd.uniform(-0.05, 0.05)
        cr.set_source_rgb(WOOD[0] + k, WOOD[1] + k * 0.8, WOOD[2] + k * 0.5)
        cr.rectangle(0, y, w, plank)
        cr.fill()
        for g in range(7):
            gy = y + rnd.uniform(2, plank - 2)
            cr.set_source_rgba(*WOOD_DARK, rnd.uniform(0.18, 0.4))
            cr.set_line_width(rnd.uniform(0.6, 1.4))
            cr.move_to(0, gy)
            ph = rnd.uniform(0, 6.28)
            for x in range(0, w + 8, 8):
                cr.line_to(x, gy + 1.6 * math.sin(x * 0.03 + ph))
            cr.stroke()
        cr.set_source_rgba(*WOOD_LIGHT, 0.35)
        cr.set_line_width(1.2)
        cr.move_to(0, y + 1.5)
        cr.line_to(w, y + 1.5)
        cr.stroke()
        cr.set_source_rgba(*WOOD_DARK, 0.85)
        cr.set_line_width(2)
        cr.move_to(0, y + plank)
        cr.line_to(w, y + plank)
        cr.stroke()
        if rnd.random() < 0.6:
            kx = rnd.uniform(20, w - 20)
            cr.set_source_rgba(*WOOD_DARK, 0.55)
            cr.save(); cr.translate(kx, y + plank / 2); cr.scale(5, 2.6); cr.arc(0, 0, 1, 0, 6.28); cr.restore(); cr.fill()
        y += plank
    return Image.frombuffer("RGBA", (w, h), s.get_data(), "raw", "BGRA", 0, 1).copy()


def to_surface(im):
    a = np.asarray(im.convert("RGBA")).copy()
    bgra = a[..., [2, 1, 0, 3]].copy()
    # cairo ใช้ premultiplied
    al = bgra[..., 3:4].astype(np.float32) / 255
    bgra[..., :3] = (bgra[..., :3] * al).astype(np.uint8)
    h, w = a.shape[:2]
    s = cairo.ImageSurface.create_for_data(bytearray(bgra.tobytes()), cairo.FORMAT_ARGB32, w, h)
    return s


def save(s, name):
    s.write_to_png(os.path.join(OUT, name))


def panel_paper(name, w, h, r, pad, seed, tape=False, border=5, sh=6):
    """แบบ A: กระดาษ + เส้นวาดมือ + เงาแข็ง (+ เทปกาวมุมบน)"""
    W, H = w + pad * 2, h + pad * 2 + sh
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    cr = cairo.Context(s)
    pts = wobble_rect(w, h, r, 1.6, seed)
    # เงาแข็ง
    poly(cr, pts, pad, pad + sh); cr.set_source_rgba(*SHADOW); cr.fill()
    # เนื้อกระดาษ
    paper = to_surface(noise_tex(W, H, PAPER, 0.018, seed, fibers=W * H // 900))
    poly(cr, pts, pad, pad); cr.save(); cr.clip(); cr.set_source_surface(paper, 0, 0); cr.paint()
    # ขอบกระดาษเก่าเข้มขึ้นนิด ๆ
    g = cairo.RadialGradient(W / 2, H / 2, min(W, H) * 0.2, W / 2, H / 2, max(W, H) * 0.75)
    g.add_color_stop_rgba(0, *PAPER_EDGE, 0)
    g.add_color_stop_rgba(1, *PAPER_EDGE, 0.55)
    cr.set_source(g); cr.paint(); cr.restore()
    # เส้นดินสอด้านใน (เส้นคู่แบบสเก็ตช์)
    inner = wobble_rect(w - 16, h - 16, max(4, r - 6), 1.0, seed + 7)
    poly(cr, inner, pad + 8, pad + 8); cr.set_source_rgba(*INK, 0.18); cr.set_line_width(1.4); cr.stroke()
    # เส้นขอบหลัก
    poly(cr, pts, pad, pad); cr.set_source_rgb(*INK); cr.set_line_width(border); cr.set_line_join(cairo.LINE_JOIN_ROUND); cr.stroke()
    if tape:
        for tx, ang in ((pad + 22, -0.35), (pad + w - 22, 0.35)):
            cr.save(); cr.translate(tx, pad + 3); cr.rotate(ang)
            tw, th = 32, 12
            cr.move_to(-tw / 2, -th / 2)
            for i in range(6):
                cr.line_to(-tw / 2 + tw * (i + 1) / 6, -th / 2 + (1.5 if i % 2 else -1.5))
            cr.line_to(tw / 2, th / 2)
            for i in range(6):
                cr.line_to(tw / 2 - tw * (i + 1) / 6, th / 2 + (1.5 if i % 2 else -1.5))
            cr.close_path()
            cr.set_source_rgba(0.93, 0.86, 0.64, 0.82); cr.fill_preserve()
            cr.set_source_rgba(*INK, 0.25); cr.set_line_width(1); cr.stroke()
            cr.restore()
    save(s, name)
    return pad, pad + 6


def panel_wood(name, w, h, r, pad, seed, frame=16, nails=True, sh=6):
    """แบบ B: กรอบไม้ + กระดาษด้านใน + ตะปูมุม"""
    W, H = w + pad * 2, h + pad * 2 + sh
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    cr = cairo.Context(s)
    pts = wobble_rect(w, h, r, 1.3, seed)
    poly(cr, pts, pad, pad + sh); cr.set_source_rgba(*SHADOW); cr.fill()
    wood = to_surface(wood_tex(W, H, seed))
    poly(cr, pts, pad, pad); cr.save(); cr.clip(); cr.set_source_surface(wood, 0, 0); cr.paint(); cr.restore()
    inner = wobble_rect(w - frame * 2, h - frame * 2, max(3, r - frame + 4), 0.8, seed + 3)
    # ร่องเงาในกรอบ
    poly(cr, inner, pad + frame, pad + frame + 2); cr.set_source_rgba(0.12, 0.06, 0.02, 0.5); cr.fill()
    paper = to_surface(noise_tex(W, H, PAPER, 0.015, seed + 1, fibers=W * H // 1100))
    poly(cr, inner, pad + frame, pad + frame); cr.save(); cr.clip(); cr.set_source_surface(paper, 0, 0); cr.paint(); cr.restore()
    poly(cr, inner, pad + frame, pad + frame); cr.set_source_rgb(*INK); cr.set_line_width(2.5); cr.stroke()
    poly(cr, pts, pad, pad); cr.set_source_rgb(*INK); cr.set_line_width(5); cr.set_line_join(cairo.LINE_JOIN_ROUND); cr.stroke()
    if nails:
        for nx, ny in ((pad + frame / 2 + 1, pad + frame / 2 + 1), (pad + w - frame / 2 - 1, pad + frame / 2 + 1),
                       (pad + frame / 2 + 1, pad + h - frame / 2 - 1), (pad + w - frame / 2 - 1, pad + h - frame / 2 - 1)):
            cr.arc(nx, ny, 2.6 if frame < 10 else 3.2, 0, 6.28); cr.set_source_rgb(0.35, 0.33, 0.3); cr.fill_preserve()
            cr.set_source_rgb(*INK); cr.set_line_width(1.2); cr.stroke()
            cr.arc(nx - 1, ny - 1, 1, 0, 6.28); cr.set_source_rgba(1, 1, 1, 0.6); cr.fill()
    save(s, name)


def ribbon(name, w, h, seed, color, dark, notch=12, stitch=True):
    """ป้ายชื่อแบบริบบิ้นผ้า (ปลายเว้า V) · 9-slice แนวนอน"""
    pad = 6
    W, H = w + pad * 2, h + pad * 2 + 4
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    cr = cairo.Context(s)
    def shape(ox, oy):
        cr.move_to(ox, oy); cr.line_to(ox + w, oy); cr.line_to(ox + w - notch, oy + h / 2); cr.line_to(ox + w, oy + h)
        cr.line_to(ox, oy + h); cr.line_to(ox + notch, oy + h / 2); cr.close_path()
    shape(pad, pad + 4); cr.set_source_rgba(*SHADOW); cr.fill()
    shape(pad, pad)
    g = cairo.LinearGradient(0, pad, 0, pad + h)
    g.add_color_stop_rgb(0, *[min(1, c + 0.06) for c in color]); g.add_color_stop_rgb(1, *dark)
    cr.set_source(g); cr.fill_preserve()
    cr.set_source_rgb(*INK); cr.set_line_width(3.5); cr.set_line_join(cairo.LINE_JOIN_ROUND); cr.stroke()
    if stitch:
        cr.set_dash([5, 4]); cr.set_source_rgba(1, 0.93, 0.78, 0.75); cr.set_line_width(1.4)
        cr.move_to(pad + notch, pad + 5); cr.line_to(pad + w - notch, pad + 5); cr.stroke()
        cr.move_to(pad + notch, pad + h - 5); cr.line_to(pad + w - notch, pad + h - 5); cr.stroke()
        cr.set_dash([])
    save(s, name)


def plaque(name, w, h, seed):
    """ป้ายไม้เข้ม (ป้ายชื่อแบบ B) + ตะปู 2 ข้าง"""
    pad = 6
    W, H = w + pad * 2, h + pad * 2 + 4
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    cr = cairo.Context(s)
    pts = wobble_rect(w, h, 8, 0.9, seed)
    poly(cr, pts, pad, pad + 4); cr.set_source_rgba(*SHADOW); cr.fill()
    wood = wood_tex(W, H, seed)
    wood = Image.fromarray((np.asarray(wood).astype(np.float32) * np.array([0.62, 0.55, 0.5, 1])).clip(0, 255).astype(np.uint8), "RGBA")
    poly(cr, pts, pad, pad); cr.save(); cr.clip(); cr.set_source_surface(to_surface(wood), 0, 0); cr.paint(); cr.restore()
    poly(cr, pts, pad, pad); cr.set_source_rgb(*INK); cr.set_line_width(3.5); cr.stroke()
    for nx in (pad + 9, pad + w - 9):
        cr.arc(nx, pad + h / 2, 2.8, 0, 6.28); cr.set_source_rgb(0.72, 0.68, 0.6); cr.fill_preserve()
        cr.set_source_rgb(*INK); cr.set_line_width(1); cr.stroke()
    save(s, name)


def tag_button(name, w, h, seed, fill, wood=False):
    pad = 5
    W, H = w + pad * 2, h + pad * 2 + 4
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    cr = cairo.Context(s)
    pts = wobble_rect(w, h, h / 2 - 2, 0.8, seed)
    poly(cr, pts, pad, pad + 4); cr.set_source_rgba(*SHADOW); cr.fill()
    if wood:
        poly(cr, pts, pad, pad); cr.save(); cr.clip(); cr.set_source_surface(to_surface(wood_tex(W, H, seed)), 0, 0); cr.paint()
        cr.set_source_rgba(1, 0.9, 0.7, 0.25 if fill else 0); cr.paint(); cr.restore()
    else:
        poly(cr, pts, pad, pad); cr.set_source_rgb(*fill); cr.fill()
    poly(cr, pts, pad, pad); cr.set_source_rgb(*INK); cr.set_line_width(3); cr.stroke()
    save(s, name)


WOOD_BTN = (0.80, 0.60, 0.36)      # ปุ่มไม้สีอ่อน (ตัวอักษรเข้มอ่านได้ · โทนเดียวกับปุ่มเดิม 0.77,0.56,0.34)


def wood_button(name, w, h, seed, tint=0.0, sh=4, down=0, alpha=1.0):
    """ปุ่มแผ่นไม้: ลายไม้จาง ๆ บนสีอ่อน · tint > 0 = สว่าง (hover) · down = กดลง (เงาสั้นลง)"""
    pad = 4
    W, H = w + pad * 2, h + pad * 2 + sh
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    cr = cairo.Context(s)
    pts = wobble_rect(w, h, min(12, h / 2 - 2), 0.8, seed)
    if sh - down > 0:
        poly(cr, pts, pad, pad + sh); cr.set_source_rgba(*SHADOW[:3], SHADOW[3] * alpha); cr.fill()
    oy = pad + down
    wood = wood_tex(W, H, seed)
    a = np.asarray(wood).astype(np.float32)
    base = np.array([*WOOD_BTN, 1]) * 255
    a = base * 0.72 + a * 0.28  # ลายไม้จาง ๆ
    a[..., :3] = a[..., :3] + tint * 255
    a[..., 3] = 255
    wood = Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA")
    poly(cr, pts, pad, oy); cr.save(); cr.clip(); cr.set_source_surface(to_surface(wood), 0, 0); cr.paint()
    cr.set_source_rgba(1, 1, 1, 0.18); cr.rectangle(0, oy, W, 5); cr.fill(); cr.restore()  # ขอบบนสว่าง
    if alpha < 1:
        poly(cr, pts, pad, oy); cr.set_source_rgba(0.92, 0.9, 0.86, 1 - alpha); cr.fill()
    poly(cr, pts, pad, oy); cr.set_source_rgba(*INK, alpha); cr.set_line_width(3); cr.set_line_join(cairo.LINE_JOIN_ROUND); cr.stroke()
    save(s, name)


def paper_tag(name, w, h, seed, fill=PAPER, sh=4, down=0, border=3, ink_a=1.0):
    """ป้าย/ปุ่มกระดาษ (ปุ่มรอง · ตัวเลือก · ช่องของ) · เส้นหมึก + เงาแข็ง"""
    pad = 4
    W, H = w + pad * 2, h + pad * 2 + sh
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    cr = cairo.Context(s)
    pts = wobble_rect(w, h, min(12, h / 2 - 2), 0.8, seed)
    if sh - down > 0:
        poly(cr, pts, pad, pad + sh); cr.set_source_rgba(*SHADOW); cr.fill()
    oy = pad + down
    paper = to_surface(noise_tex(W, H, fill, 0.014, seed, fibers=W * H // 1400))
    poly(cr, pts, pad, oy); cr.save(); cr.clip(); cr.set_source_surface(paper, 0, 0); cr.paint(); cr.restore()
    poly(cr, pts, pad, oy); cr.set_source_rgba(*INK, ink_a); cr.set_line_width(border); cr.set_line_join(cairo.LINE_JOIN_ROUND); cr.stroke()
    save(s, name)


def tres(name, png, tm, cm=None, tile=True):
    """เขียน StyleBoxTexture (.tres) · tm/cm = (ซ้าย บน ขวา ล่าง)"""
    l = ['[gd_resource type="StyleBoxTexture" format=3]', '',
         f'[ext_resource type="Texture2D" path="{RES}{png}" id="1"]', '', '[resource]']
    if cm:
        for k, v in zip(("left", "top", "right", "bottom"), cm):
            l.append(f"content_margin_{k} = {float(v)}")
    l.append('texture = ExtResource("1")')
    for k, v in zip(("left", "top", "right", "bottom"), tm):
        l.append(f"texture_margin_{k} = {float(v)}")
    if tile:
        l += ["axis_stretch_horizontal = 2", "axis_stretch_vertical = 2"]
    open(os.path.join(OUT, name), "w", encoding="utf-8").write("\n".join(l) + "\n")


# ---- ชิ้นส่วน (ขนาดภาพต้นฉบับใหญ่พอให้ลายซ้ำน้อยตอนยืด)
panel_wood("skin_frame.png", 420, 190, 14, 10, 12, frame=16)                     # กล่องบทพูด / หน้าต่างใหญ่
panel_wood("skin_card.png", 260, 150, 10, 4, 22, frame=7, nails=True, sh=4)      # หน้าต่าง/แผงทั่วไป
paper_tag("skin_paper.png", 220, 120, 51, border=3)                                # กระดาษ (กล่องคำพูด ปฏิทิน)
plaque("skin_name.png", 150, 40, 32)                                               # ป้ายชื่อคนพูด (ตัวอักษรขาว)
wood_button("skin_btn.png", 140, 40, 42)
wood_button("skin_btn_hover.png", 140, 40, 42, tint=0.08)
wood_button("skin_btn_pressed.png", 140, 40, 42, tint=-0.04, down=3)
wood_button("skin_btn_disabled.png", 140, 40, 42, alpha=0.45, sh=2)
paper_tag("skin_tag.png", 140, 40, 61)
paper_tag("skin_tag_hover.png", 140, 40, 61, fill=(1, 0.88, 0.62))
paper_tag("skin_tag_pressed.png", 140, 40, 61, fill=(0.98, 0.78, 0.45), down=3)
paper_tag("skin_tag_on.png", 140, 40, 61, fill=(0.93, 0.62, 0.3))                  # แท็บ/ตัวเลือกที่เลือกอยู่
paper_tag("skin_tag_disabled.png", 140, 40, 61, fill=(0.92, 0.9, 0.86), sh=2, ink_a=0.4)

# ---- StyleBoxTexture (ระยะ 9-slice ตรงกับภาพ · content margin = ค่าเริ่มต้นเวลาใช้ในโค้ด)
tres("sb_frame.tres", "skin_frame.png", (36, 36, 36, 42), (40, 32, 40, 36))
tres("sb_card.tres", "skin_card.png", (18, 16, 18, 20), (18, 14, 18, 16))
tres("sb_paper.tres", "skin_paper.png", (16, 14, 16, 18), (14, 10, 14, 12))
tres("sb_name.tres", "skin_name.png", (20, 12, 20, 16), (28, 2, 28, 8), tile=False)
for st in ("", "_hover", "_pressed", "_disabled"):
    tres(f"sb_btn{st}.tres", f"skin_btn{st}.png", (14, 12, 14, 16), (14, 6 + (2 if st == "_pressed" else 0), 14, 8 - (2 if st == "_pressed" else 0)), tile=False)
for st in ("", "_hover", "_pressed", "_on", "_disabled"):
    tres(f"sb_tag{st}.tres", f"skin_tag{st}.png", (14, 12, 14, 16), (14, 6 + (2 if st == "_pressed" else 0), 14, 8 - (2 if st == "_pressed" else 0)), tile=False)
print("ok", len([f for f in os.listdir(OUT) if f.startswith(("skin_", "sb_"))]), "ไฟล์")
