# -*- coding: utf-8 -*-
"""ไอคอนของ (อะไหล่/ของใช้) สำหรับวางโชว์บนแผงตลาดและชั้นในร้าน — 96×96 โปร่งใส ฐานของอยู่ขอบล่าง
รัน: python3 items.py Assets/UI/Items/Stage  (โฟลเดอร์ Stage แยกจากไอคอนเดิมในหน้าต่างร้าน/คลัง — อย่าเขียนทับ Assets/UI/Items)
"""
import sys, os, math
import cairo
import bglib
from bglib import *
from props import METAL, CREAM

S = 96


def surf():
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S)
    c = cairo.Context(s)
    c.set_line_join(cairo.LINE_JOIN_ROUND); c.set_line_cap(cairo.LINE_CAP_ROUND)
    return s, c


def shadow(c, w=60):
    ellipse(c, S / 2, S - 5, w / 2, 4, INK, ink=False, alpha=0.22)


def ram(c, col=rgb('#2f6b4a'), new=False):
    shadow(c, 70)
    rect(c, 10, 50, 76, 26, col, lw=3)
    for i in range(6):
        rect(c, 15 + i * 11.5, 55, 8, 12, rgb('#d8b23a') if not new else rgb('#3a3f48'), lw=1.4)
    for i in range(14):
        line(c, [(13 + i * 5.2, 76), (13 + i * 5.2, 82)], 2, rgb('#e8c24a'), 1, wob=0)
    if new:
        rect(c, 10, 46, 76, 8, rgb('#c0423a'), lw=2)


def cable(c, col):
    shadow(c, 56)
    for k, r in enumerate((24, 19, 14)):
        c.new_path(); c.arc(S / 2, 58, r, 0, 2 * math.pi)
        c.set_source_rgba(*INK, 0.5); c.set_line_width(7); c.stroke_preserve()
        c.set_source_rgb(*col); c.set_line_width(5); c.stroke()
    rect(c, 62, 70, 16, 12, rgb('#b7bcc4'), lw=2)


def fan(c, big=False):
    shadow(c, 66)
    w = 70 if big else 58
    x0 = (S - w) / 2
    rrect(c, x0, 88 - w, w, w, 8, rgb('#2a2d34'), lw=3)
    cx, cy, r = S / 2, 88 - w / 2, w * 0.4
    ellipse(c, cx, cy, r, r, rgb('#3a3f48'), lw=2)
    for k in range(5):
        a = k * 1.2566
        pts = [(cx, cy)] + [(cx + math.cos(a + t) * r * 0.92, cy + math.sin(a + t) * r * 0.92) for t in (-0.2, 0, 0.25, 0.45)]
        poly(c, pts, rgb('#6f7682'), lw=1.4, wob=0)
    ellipse(c, cx, cy, r * 0.3, r * 0.3, rgb('#e07a3a') if big else rgb('#b7bcc4'), lw=1.8)


def battery(c):
    shadow(c, 40)
    ellipse(c, S / 2, 70, 22, 8, rgb('#9aa0aa'), lw=2.2)
    rect(c, S / 2 - 22, 62, 44, 8, rgb('#c9ced6'), ink=False)
    ellipse(c, S / 2, 62, 22, 8, rgb('#dfe3ea'), lw=2.2)
    line(c, [(S / 2 - 6, 62), (S / 2 + 6, 62)], 2, INK, 0.7, wob=0)


def switch(c):
    shadow(c, 50)
    rect(c, 26, 46, 44, 34, rgb('#30333b'), lw=3)
    ellipse(c, S / 2, 63, 10, 10, rgb('#59c8ff'), lw=2)
    for i, col in enumerate((rgb('#c0423a'), rgb('#e8e2d6'))):
        line(c, [(36 + i * 14, 80), (30 + i * 20, 90)], 3, col, 1, wob=0)


def gpu(c):
    shadow(c, 80)
    rect(c, 6, 46, 84, 34, rgb('#2a2d34'), lw=3)
    for k in (30, 66):
        ellipse(c, k, 63, 13, 13, rgb('#3a3f48'), lw=2); ellipse(c, k, 63, 4, 4, rgb('#b7bcc4'), ink=False)
    rect(c, 6, 80, 60, 6, rgb('#2f6b4a'), lw=1.6)
    for i in range(10):
        line(c, [(10 + i * 5.5, 86), (10 + i * 5.5, 90)], 1.6, rgb('#e8c24a'), 1, wob=0)


def mainboard(c):
    shadow(c, 76)
    poly(c, [(10, 84), (86, 84), (78, 40), (18, 40)], rgb('#2f6b4a'), lw=3)
    rect(c, 38, 50, 20, 14, rgb('#b7bcc4'), lw=1.6)
    for i in range(3):
        line(c, [(62 + i * 5, 46), (64 + i * 5, 76)], 3, rgb('#1d1f25'), 1, wob=0)
    for i in range(4):
        rect(c, 18 + i * 10, 70, 6, 8, rgb('#d8b23a'), ink=False)


def keyboard_(c):
    shadow(c, 84)
    poly(c, [(10, 70), (86, 70), (92, 86), (4, 86)], rgb('#30333b'), lw=3)
    for j in range(2):
        for i in range(9):
            rect(c, 12 + i * 8.2 + j * 2, 73 + j * 6, 6, 4, rgb('#6a6f78'), ink=False)


def mouse(c):
    shadow(c, 40)
    ellipse(c, S / 2, 70, 16, 20, rgb('#30333b'), lw=3)
    line(c, [(S / 2, 52), (S / 2, 64)], 2, rgb('#6a6f78'), 1, wob=0)
    c.new_path(); c.move_to(S / 2, 50); c.curve_to(S / 2, 30, 70, 40, 80, 24)
    c.set_source_rgba(*INK, 0.8); c.set_line_width(2.4); c.stroke()


def psu(c):
    shadow(c, 70)
    rect(c, 14, 44, 68, 42, rgb('#3a3f48'), lw=3)
    ellipse(c, 40, 65, 15, 15, rgb('#2a2d34'), lw=2)
    for k in range(4):
        line(c, [(28, 54 + k * 7), (52, 54 + k * 7)], 1.4, rgb('#6a6f78'), 1, wob=0)
    rect(c, 62, 52, 14, 10, rgb('#1d1f25'), lw=1.6)
    rect(c, 64, 70, 10, 8, rgb('#c0423a'), lw=1.4)


def bottle(c, body, cap, label=CREAM, tall=58):
    shadow(c, 36)
    rrect(c, 32, 88 - tall, 32, tall, 7, body, lw=3)
    rect(c, 40, 88 - tall - 12, 16, 13, cap, lw=2.4)
    rect(c, 35, 88 - tall * 0.6, 26, tall * 0.35, label, lw=1.6)


def spray(c):
    shadow(c, 36)
    rrect(c, 34, 34, 28, 54, 6, rgb('#5a8fd0'), lw=3)
    rect(c, 40, 24, 16, 12, rgb('#e8e2d6'), lw=2)
    line(c, [(56, 28), (72, 22)], 3, rgb('#e07a3a'), 1, wob=0)
    rect(c, 37, 54, 22, 18, CREAM, lw=1.4)


def tube(c):
    shadow(c, 56)
    poly(c, [(16, 74), (66, 66), (70, 80), (18, 86)], rgb('#b7bcc4'), lw=3)
    rect(c, 66, 66, 16, 14, rgb('#3a3f48'), lw=2.2)
    line(c, [(28, 76), (52, 72)], 3, rgb('#c0423a'), 1, wob=0)


def ties(c):
    shadow(c, 56)
    for k in range(5):
        line(c, [(20 + k * 3, 84 - k * 2), (76 - k * 2, 52 + k * 5)], 3.4, rgb('#efe9dc'), 1, wob=0)
    rect(c, 30, 62, 24, 14, rgb('#3d6fa0'), lw=2)


def rack(c, n=4):
    shadow(c, 70)
    for x in (18, 74):
        rect(c, x, 28, 5, 60, METAL, lw=2)
    for k in range(n):
        y = 34 + k * (52 / (n - 1))
        rect(c, 14, y, 68, 4, rgb('#9aa0aa'), lw=1.6)


def drawer(c):
    shadow(c, 70)
    rect(c, 16, 36, 64, 52, rgb('#3d6fa0'), lw=3)
    for k in range(3):
        rect(c, 22, 42 + k * 15, 52, 12, light(rgb('#3d6fa0'), 0.25), lw=1.6)
        rect(c, 42, 46 + k * 15, 12, 3, CREAM, ink=False)


def shelf_(c):
    shadow(c, 74)
    rect(c, 14, 30, 68, 58, rgb('#b07a48'), lw=3)
    for k in range(2):
        rect(c, 18, 48 + k * 18, 60, 4, rgb('#7e4a2a'), lw=1.4)


def machine(c):
    """เครื่องลูกค้า (เคสคอมหันหน้าตรง) ไว้วางบนเคาน์เตอร์"""
    ellipse(c, S / 2, S - 4, 24, 4, INK, ink=False, alpha=0.25)
    rrect(c, 26, 14, 44, 78, 4, rgb('#2a2d34'), lw=3)
    rrect(c, 31, 20, 34, 46, 3, rgb('#1d1f25'), lw=1.4)
    for j in range(8):
        for i in range(6):
            ellipse(c, 35 + i * 5, 24 + j * 5, 1.1, 1.1, rgb('#4a4f5a'), ink=False)
    ellipse(c, S / 2, 74, 4.5, 4.5, rgb('#3a3f48'), lw=1.4)
    rect(c, 34, 84, 28, 3, rgb('#5a8fd0'), ink=False)


def machine34(c, flip=False):
    """เคสลูกค้ามุม 3/4 (เห็นหน้า + ด้านข้าง + ด้านบน) วางบนโต๊ะได้เป็นธรรมชาติ · flip = เห็นด้านซ้าย (วางขวาของจอ)"""
    if flip:
        c.translate(S, 0); c.scale(-1, 1)
    ellipse(c, 50, 90, 34, 5, INK, ink=False, alpha=0.28)                     # เงาบนโต๊ะ
    fx0, fx1, top, bot, dx, dy = 18, 50, 14, 90, 28, -8
    poly(c, [(fx1, top), (fx1 + dx, top + dy), (fx1 + dx, bot + dy), (fx1, bot)], rgb('#3a3d45'), lw=2.4, wob=0)   # ด้านข้าง
    poly(c, [(fx1 + 5, top + 10), (fx1 + dx - 4, top + dy + 9), (fx1 + dx - 4, top + dy + 44), (fx1 + 5, top + 46)], rgb('#5a8fb8'), lw=1.4, wob=0, alpha=0.55)  # กระจกข้าง
    poly(c, [(fx0, top), (fx1, top), (fx1 + dx, top + dy), (fx0 + dx, top + dy)], rgb('#4a4f5a'), lw=2.2, wob=0)   # ด้านบน
    rect(c, fx0, top, fx1 - fx0, bot - top, rgb('#2a2d34'), lw=2.6, wob=0)                                        # หน้า
    rect(c, fx0 + 4, top + 6, fx1 - fx0 - 8, 40, rgb('#1d1f25'), lw=1.2, wob=0)
    for j in range(7):
        for i in range(4):
            ellipse(c, fx0 + 8 + i * 5.5, top + 11 + j * 5, 1.0, 1.0, rgb('#4a4f5a'), ink=False)
    ellipse(c, (fx0 + fx1) / 2, top + 56, 3.6, 3.6, rgb('#3a3f48'), lw=1.2)
    ellipse(c, (fx0 + fx1) / 2, top + 56, 1.4, 1.4, rgb('#7cf0a8'), ink=False)
    rect(c, fx0 + 7, top + 66, 7, 3, rgb('#5a8fd0'), ink=False); rect(c, fx0 + 17, top + 66, 7, 3, rgb('#5a8fd0'), ink=False)


def tag_note(c):
    pass


ITEMS = {
    'ram_ddr4_8gb_used': lambda c: ram(c),
    'ram_ddr4_8gb_new': lambda c: ram(c, new=True),
    'ram_ddr3_4gb_used': lambda c: ram(c, rgb('#3a5a8a')),
    'cable_sata': lambda c: cable(c, rgb('#c0423a')),
    'cable_hdmi': lambda c: cable(c, rgb('#222222')),
    'mouse_basic': mouse,
    'keyboard_basic': keyboard_,
    'cmos_cr2032': battery,
    'fp_switch': switch,
    'fan_cpu': lambda c: fan(c),
    'fan_gpu': lambda c: fan(c, big=True),
    'psu_450w': psu,
    'ipa90': lambda c: bottle(c, rgb('#dff1f7'), rgb('#3d6fa0')),
    'alcohol70': lambda c: bottle(c, rgb('#f2f6f7'), rgb('#4f9a3e'), tall=50),
    'paste_grey': tube,
    'air_can': spray,
    'cable_tie': ties,
    'gpu_used': gpu,
    'mb_used': mainboard,
    'storage_shelf': shelf_,
    'storage_drawer': drawer,
    'shelf_rack_4': lambda c: rack(c, 4),
    'shelf_rack_6': lambda c: rack(c, 6),
    'machine': machine,
    'machine_l': lambda c: machine34(c),
    'machine_r': lambda c: machine34(c, True),
}

if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else 'items'
    os.makedirs(out, exist_ok=True)
    for k, fn in ITEMS.items():
        s, c = surf()
        fn(c)
        s.write_to_png(os.path.join(out, 'item_%s.png' % k))
    print(len(ITEMS))
