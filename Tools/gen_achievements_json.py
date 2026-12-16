# [0.9.7] สร้าง backend/score/achievements.json จาก Resources/Achievement/*.tres
# ใช้ตรวจโกง (id ที่ไม่มีในเกม = ธง) + ชื่อในหน้าแอดมิน · รันใหม่ทุกครั้งที่เพิ่ม/แก้ความสำเร็จ: python3 Tools/gen_achievements_json.py
import glob, json, os, re

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
CATS = ["ซ่อมฮาร์ดแวร์", "ร้านและการเงิน", "ลูกค้าและชุมชน", "อีเวนต์ในหมู่บ้าน", "เรื่องราวและฉากจบ"]
out = []
for p in sorted(glob.glob(os.path.join(ROOT, "Resources", "Achievement", "*.tres"))):
    s = open(p, encoding="utf-8").read()
    def g(k, d=""):
        m = re.search(r'^%s = &?"?(.*?)"?$' % k, s, re.M)
        return m.group(1) if m else d
    out.append({"id": g("id"), "title": g("title"), "category": CATS[int(g("category", "0"))], "hidden": g("hidden", "false") == "true"})
dst = os.path.join(ROOT, "backend", "score", "achievements.json")
json.dump(out, open(dst, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(f"{len(out)} ใบ → {os.path.relpath(dst, ROOT)}")
