# -*- coding: utf-8 -*-
"""ถอดกระเป๋าเป้ออกจากสไปรต์ขม (400×500) — ใช้ในฉากร้าน (ขมทำงานอยู่ ไม่ต้องสะพายเป้)
1) ตัวเป้ด้านซ้าย: ลบส่วนที่อยู่ซ้ายของเส้นขอบแขนเสื้อ แล้วเกลาขอบ + ลากเส้นขอบใหม่
2) สายเป้บนเสื้อ: ระบายด้วยสีเสื้อรอบ ๆ (inpaint เฉพาะด้านในเสื้อ)
รัน: python3 nobag.py in.png out.png
"""
import sys
import numpy as np, cv2
from PIL import Image

INK = np.array([52, 28, 14], np.uint8)
XMAX = 150


SEAMS = []   # ไม่วาดตะเข็บ (ผู้ใช้เห็นว่าเสื้อดูแปลก)


def run(src, dst, y0=250, y1=378, seams=SEAMS):
    im = np.array(Image.open(src).convert('RGBA'))
    H, W = im.shape[:2]
    hsv = cv2.cvtColor(np.ascontiguousarray(im[..., :3]), cv2.COLOR_RGB2HSV).astype(int)
    h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    solid = im[..., 3] > 120
    ink = solid & (v < 80)
    brown = solid & (h >= 4) & (h <= 22) & (s > 80) & (v >= 70) & (v < 190)
    teal = solid & (h >= 75) & (h <= 105) & (s > 60)
    content = solid & ~ink & ~brown
    band = np.zeros((H, W), bool); band[y0:y1] = True
    out = im.copy()
    # --- 1) ตัดเป้ซ้าย ---
    edited = np.zeros((H, W), bool)
    for y in range(y0, y1):
        xs = np.where(content[y, :W // 2])[0]
        if not len(xs):
            continue
        keep = min(xs[0] - 3, XMAX)
        if brown[y, :keep].any():
            out[y, :keep, 3] = 0
            edited[y, max(keep - 8, 0):keep + 8] = True
    # เส้นหมึกของเป้ที่ค้าง (ไม่อยู่ติดเสื้อ/ผิว) ทางซ้าย → ลบ
    near = cv2.dilate(content.astype(np.uint8), np.ones((11, 11), np.uint8)).astype(bool)
    stray = ink & band & ~near
    stray[:, XMAX:] = False
    stray[y0 - 4:y0 + 2] = False
    out[stray, 3] = 0
    edited |= cv2.dilate(stray.astype(np.uint8), np.ones((9, 9), np.uint8)).astype(bool)
    # --- 2) สายเป้บนเสื้อ ---
    shirt = cv2.morphologyEx((teal | brown).astype(np.uint8) & band, cv2.MORPH_CLOSE, np.ones((15, 15), np.uint8))
    shirt_in = cv2.erode(shirt, np.ones((5, 5), np.uint8)).astype(bool)
    strap = brown & band
    strap[:, :XMAX - 12] = False
    m = (cv2.dilate(strap.astype(np.uint8), np.ones((13, 13), np.uint8)).astype(bool) & shirt_in & (brown | ink | teal))
    rgb = np.ascontiguousarray(out[..., :3])
    rgb = cv2.inpaint(rgb, m.astype(np.uint8), 5, cv2.INPAINT_TELEA)
    out[m, :3] = rgb[m]
    # เศษน้ำตาลที่เหลือ → สีเสื้อ
    left = (out[..., 3] > 120) & brown & band & shirt_in
    out[left, :3] = np.median(im[teal][:, :3], axis=0).astype(np.uint8)
    # --- 3) เกลาขอบตรงที่ตัด + เส้นขอบใหม่ ---
    ed = cv2.dilate(edited.astype(np.uint8), np.ones((7, 7), np.uint8)).astype(bool)
    A = (out[..., 3] > 120).astype(np.float32)
    As = cv2.GaussianBlur(A, (0, 0), 2.2) > 0.5
    A2 = np.where(ed, As, A > 0.5)
    out[..., 3] = np.where(ed, np.where(A2, 255, 0), out[..., 3]).astype(np.uint8)
    inner = cv2.erode(A2.astype(np.uint8), np.ones((7, 7), np.uint8)).astype(bool)
    rim = A2 & ~inner & ed
    out[rim, :3] = INK
    out[rim, 3] = 255
    # --- 3b) ขอบนอกช่วงไหล่ที่หาย → เติมเส้นหมึก ---
    A3 = (out[..., 3] > 120).astype(np.uint8)
    rim3 = A3.astype(bool) & ~cv2.erode(A3, np.ones((7, 7), np.uint8)).astype(bool)
    hsv3 = cv2.cvtColor(np.ascontiguousarray(out[..., :3]), cv2.COLOR_RGB2HSV)
    ink3 = (hsv3[..., 2] < 80) & A3.astype(bool)
    has_ink = cv2.dilate(ink3.astype(np.uint8), np.ones((3, 3), np.uint8)).astype(bool)
    fix = rim3 & ~has_ink
    fix[:y0 - 2] = False; fix[y1:] = False
    fixd = cv2.dilate(fix.astype(np.uint8), np.ones((3, 3), np.uint8)).astype(bool) & rim3
    out[fixd, :3] = INK
    # --- 4) ตะเข็บแขนเสื้อ (เดิมคือขอบสายเป้) วาดเส้นบาง ๆ กลับคืน ---
    if seams:
        sh = np.median(im[teal][:, :3], axis=0)
        dark = tuple(int(c) for c in (sh * 0.55))
        for pts in seams:
            cv2.polylines(out, [np.array(pts, np.int32)], False, dark + (255,), 2, cv2.LINE_AA)
    # เศษลอย ๆ
    al = (out[..., 3] > 60).astype(np.uint8)
    n, lab, st, _ = cv2.connectedComponentsWithStats(al, 8)
    big = 1 + np.argmax(st[1:, cv2.CC_STAT_AREA])
    out[(lab != big) & (lab != 0), 3] = 0
    Image.fromarray(out).save(dst)


if __name__ == '__main__':
    run(sys.argv[1], sys.argv[2])
