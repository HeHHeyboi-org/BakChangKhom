"""[0.9.8] เปลี่ยนกล่อง StyleBoxFlat (ครีม/ไม้เรียบ) ในฉากเกมเป็นผิวสไตล์ B (StyleBoxTexture 9-slice) — Docs/UI_SKIN_0_9_8.md
python3 Assets/UI/Skin/src/apply_skin.py          (จากโฟลเดอร์โปรเจกต์ · รันซ้ำได้: ตัวที่แปลงแล้วข้าม)
- ระบุเป็นราย (ไฟล์, id) ใน MAP · ไม่แตะ ขมOS/แอปในคอม (Desktop · *_app) และมินิเกมซ่อม
- ระยะขอบเนื้อหา = ค่าเดิมของกล่อง (content_margin หรือความหนาขอบ) แต่ไม่น้อยกว่าขั้นต่ำของผิว (ตัวอักษรไม่ทับกรอบไม้)
"""
import os, re, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "..")
RES = "res://Assets/UI/Skin/"
# ผิว → (ภาพ, ระยะ 9-slice ซ้าย บน ขวา ล่าง, ขอบเนื้อหาขั้นต่ำ, tile)
SKIN = {
    "frame": ("skin_frame.png", (36, 36, 36, 42), (0, 0, 0, 0), True),
    "card": ("skin_card.png", (18, 16, 18, 20), (13, 11, 13, 14), True),
    "paper": ("skin_paper.png", (16, 14, 16, 18), (9, 7, 9, 9), True),
    "name": ("skin_name.png", (20, 12, 20, 16), (26, 2, 26, 8), False),
    "btn": ("skin_btn.png", (14, 12, 14, 16), (10, 3, 10, 6), False),
    "btn_hover": ("skin_btn_hover.png", (14, 12, 14, 16), (10, 3, 10, 6), False),
    "btn_pressed": ("skin_btn_pressed.png", (14, 12, 14, 16), (10, 5, 10, 4), False),
    "btn_disabled": ("skin_btn_disabled.png", (14, 12, 14, 16), (10, 3, 10, 6), False),
    "tag": ("skin_tag.png", (14, 12, 14, 16), (10, 3, 10, 6), False),
    "tag_hover": ("skin_tag_hover.png", (14, 12, 14, 16), (10, 3, 10, 6), False),
    "tag_pressed": ("skin_tag_pressed.png", (14, 12, 14, 16), (10, 5, 10, 4), False),
    "tag_on": ("skin_tag_on.png", (14, 12, 14, 16), (10, 3, 10, 6), False),
    "tag_disabled": ("skin_tag_disabled.png", (14, 12, 14, 16), (10, 3, 10, 6), False),
}
MAP = {
    "Scene/Dialog_Scene.tscn": {**{k: "frame" for k in ("StyleBoxFlat_p7wtc", "StyleBoxFlat_pf8gr", "StyleBoxFlat_ycqtm", "StyleBoxFlat_wcj4s", "StyleBoxFlat_sfeuh", "StyleBoxFlat_mslf0", "StyleBoxFlat_68vdo")},
                                "SB_name": "name", "SB_skip": "btn", "SB_skip_hover": "btn_hover", "SB_skip_off": "btn_disabled"},
    "Scene/DialogChoice.tscn": {"SB_n": "tag", "SB_h": "tag_hover", "SB_p": "tag_pressed", "SB_f": "tag_hover"},
    "Scene/quest_board.tscn": {"StyleBoxFlat_card": "card", "StyleBoxFlat_toggle": "btn", "StyleBoxFlat_toggle_hover": "btn_hover"},
    "Scene/time_system.tscn": {"StyleBoxFlat_nyd0s": "card", "SB_rankup": "card"},
    "Scene/map.tscn": {"SB_title": "btn", "SB_speech": "paper"},
    "Scene/Location/City.tscn": {"SB_map": "btn", "SB_map_hover": "btn_hover", "SB_say": "paper", "SB_tab": "tag", "SB_tab_hover": "tag_hover", "SB_tab_on": "tag_on"},
    "Scene/Location/Market.tscn": {"SB_map": "btn", "SB_map_hover": "btn_hover", "SB_say": "paper", "SB_tab": "tag", "SB_tab_hover": "tag_hover", "SB_tab_on": "tag_on"},
    "Scene/Location/Home.tscn": {"SB_map": "btn", "SB_map_hover": "btn_hover"},
    "Scene/Location/Village.tscn": {"SB_map": "btn", "SB_map_hover": "btn_hover"},
    "Scene/UI/beep_table.tscn": {"SB_panel": "card"},
    "Scene/UI/calendar_page.tscn": {"SB_paper": "paper"},
    "Scene/UI/day_skip.tscn": {"SB_bubble": "paper"},
    "Scene/UI/door_card.tscn": {"SB_card": "card"},
    "Scene/UI/item_slot.tscn": {"SB_normal": "tag", "SB_hover": "tag_hover", "SB_pressed": "tag_pressed", "SB_disabled": "tag_disabled"},
    "Scene/UI/job_reminder.tscn": {"SB_btn": "tag", "SB_btn_hover": "tag_hover", "SB_card": "card"},
    "Scene/UI/map_card.tscn": {"SB_frame": "card"},
    # month_goal_bar: แถบเตี้ย 24px ใช้ขอบหมึกแบบ StyleBoxFlat เหมือนแถบยศ (ไม่ใส่กรอบไม้)
    "Scene/UI/month_summary.tscn": {"SB_card": "card"},
    "Scene/UI/perk_picker.tscn": {"SB_card": "card", "SB_btn": "tag", "SB_btn_hover": "tag_hover"},
    "Scene/UI/repair_shelf.tscn": {"SB_btn": "btn", "SB_btn_hover": "btn_hover", "SB_window": "card"},
    "Scene/UI/storage_panel.tscn": {"SB_btn": "btn", "SB_btn_hover": "btn_hover", "SB_panel": "card", "SB_tab": "tag", "SB_tab_hover": "tag_hover", "SB_tab_on": "tag_on"},
    "Scene/UI/vendor_panel.tscn": {"SB_btn": "btn", "SB_btn_hover": "btn_hover", "SB_window": "card"},
    "Scene/UI/visitor_toast.tscn": {"SB_toast": "card"},
    "Scene/UI/work_order_card.tscn": {"SB_paper": "card", "SB_ok": "btn", "SB_ok_hover": "btn_hover", "SB_ok_off": "btn_disabled", "SB_back": "tag", "SB_back_hover": "tag_hover"},
}
SIDES = ("left", "top", "right", "bottom")


def margins(body):
    out = []
    for s in SIDES:
        m = re.search(r"^content_margin_%s = ([\d.]+)" % s, body, re.M)
        if m:
            out.append(float(m.group(1)))
        else:
            b = re.search(r"^border_width_%s = (\d+)" % s, body, re.M)
            out.append(float(b.group(1)) if b else 0.0)
    return out


def convert(path, ids):
    s = open(path, encoding="utf-8").read()
    need = set()
    n = 0
    for sid, skin in ids.items():
        m = re.search(r'\[sub_resource type="StyleBoxFlat" id="%s"\]\n(.*?)(?=\n\[|\Z)' % re.escape(sid), s, re.S)
        if not m:
            continue  # แปลงแล้ว / ไม่มี
        png, tm, cm_min, tile = SKIN[skin]
        old = margins(m.group(1))
        cm = [max(o, mn) for o, mn in zip(old, cm_min)] if skin != "frame" else old
        if skin == "name":
            cm = list(cm_min)
        tex_id = "skin_" + png[5:-4]
        need.add((png, tex_id))
        body = [f'[sub_resource type="StyleBoxTexture" id="{sid}"]']
        body += [f"content_margin_{k} = {v}" for k, v in zip(SIDES, cm)]
        body.append(f'texture = ExtResource("{tex_id}")')
        body += [f"texture_margin_{k} = {float(v)}" for k, v in zip(SIDES, tm)]
        if tile:
            body += ["axis_stretch_horizontal = 2", "axis_stretch_vertical = 2"]
        s = s[: m.start()] + "\n".join(body) + "\n" + s[m.end():]
        n += 1
    for png, tex_id in sorted(need):
        if f'id="{tex_id}"' in s:
            continue
        line = f'[ext_resource type="Texture2D" path="{RES}{png}" id="{tex_id}"]'
        last = list(re.finditer(r"^\[ext_resource .*\]$", s, re.M))
        if last:
            i = last[-1].end()
            s = s[:i] + "\n" + line + s[i:]
        else:
            i = s.index("\n") + 1
            s = s[:i] + "\n" + line + "\n" + s[i:]
    open(path, "w", encoding="utf-8").write(s)
    return n


total = 0
for rel, ids in MAP.items():
    p = os.path.join(ROOT, rel)
    k = convert(p, ids)
    total += k
    print(f"{rel}: {k}")
print("รวม", total)
