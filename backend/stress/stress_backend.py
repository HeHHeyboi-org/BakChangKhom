#!/usr/bin/env python3
"""[0.9.7] Stress test หลังบ้าน — ผู้เล่นปลอมจำนวนมากยิงพร้อมกัน + ยิงข้อมูลเพี้ยน (ตามที่เพื่อนแนะนำ: ใช้ DB แยก ไม่ปนข้อมูลจริง)

ใช้แค่ Python มาตรฐาน (ไม่ต้อง pip) · ดู Docs/STRESS_TEST_0_9_7.md

ขั้นตอน:
  1) เปิด backend ด้วย DB แยก:   DB_NAME=bak_chang_khom_stress  (ห้ามใช้ bak_chang_khom ตัวจริง)
  2) python3 backend/stress/stress_backend.py --players 200 --concurrency 40 --rounds 5
  3) ดูผล: เวลาตอบ p50/p95/p99 ต่อ endpoint · error · การเช็คความถูกต้อง (PASS/FAIL)
  4) เสร็จแล้วลบ DB stress ทิ้งได้ (Atlas → Browse Collections → Drop database)

ความปลอดภัย:
  - ยิงได้เฉพาะ localhost / 127.0.0.1 · จะยิงเซิร์ฟเวอร์อื่นต้องใส่ --allow-remote
    และเมื่อใส่ --allow-remote ผู้เล่นปลอมทุกคนจะถูกส่งเป็น dev=true (แอดมินกรองออก · ไม่ขึ้นกระดาน)
  - ผู้เล่นปลอมทุกคนใช้ user_id ขึ้นต้น "ST-" และชื่อเล่นขึ้นต้น "st"
"""
import argparse
import concurrent.futures as cf
import json
import os
import random
import statistics
import string
import sys
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
import uuid
from datetime import datetime, timedelta, timezone

TZ = timezone(timedelta(hours=7))
# [0.9.7] id ความสำเร็จจริง (backend/score/achievements.json) · id ปลอม = ธงโกง
try:
    ACH_IDS = [a["id"] for a in json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "score", "achievements.json"), encoding="utf-8"))]
except OSError:
    ACH_IDS = [f"A{i:02d}" for i in range(1, 14)] + [f"B{i:02d}" for i in range(1, 9)]
PARTS = ["part_ram", "part_desktop", "part_gpu", "part_bench", "part_mainboard", "part_psu"]

RUN = "".join(random.choices(string.ascii_lowercase, k=3))
lock = threading.Lock()
lat = {}  # endpoint -> [ms]
codes = {}  # endpoint -> {status: n}
checks = []  # (ok, text)


def check(ok, text):
    with lock:
        checks.append((bool(ok), text))


def call(base, method, path, body=None, name=None, raw=None, timeout=30):
    """ยิง 1 request · คืน (status, json|None) · status 0 = ต่อไม่ได้/timeout"""
    name = name or path.split("/")[1].split("?")[0]
    data = raw if raw is not None else (json.dumps(body).encode() if body is not None else None)
    req = urllib.request.Request(base + path, data=data, method=method)
    if data is not None:
        req.add_header("Content-Type", "application/json")
    t0 = time.perf_counter()
    status, out = 0, None
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            status = r.status
            txt = r.read()
    except urllib.error.HTTPError as e:
        status = e.code
        txt = e.read()
    except Exception:
        txt = b""
    ms = (time.perf_counter() - t0) * 1000
    try:
        out = json.loads(txt) if txt else None
    except ValueError:
        out = None
    with lock:
        lat.setdefault(name, []).append(ms)
        codes.setdefault(name, {}).setdefault(status, 0)
        codes[name][status] += 1
    return status, out


def fake_save(progress):
    """เซฟปลอมตามความคืบหน้า 0..1 · คืน (body, คะแนนที่คาด)"""
    shift = max(1, int(progress * 48))
    ach = random.sample(ACH_IDS, k=min(len(ACH_IDS), int(progress * 25 + random.random() * 3)))
    clears = {p: random.randint(0, int(progress * 8) + 1) for p in PARTS}
    stars = {str(i): random.randint(0, 3) for i in range(1, 4)}
    learn = [{"correct": random.random() < 0.7} for _ in range(int(progress * 20))]
    months = [{"reached": random.random() < 0.6} for _ in range((shift - 1) // 4)]
    rank = min(4, int(progress * 5))
    ending = random.choice(["stay", "coworking", "city", "failure"]) if progress >= 1 else ""
    expect = (len(ach) * 50 + sum(clears.values()) * 10 + sum(stars.values()) * 15 + sum(r["correct"] for r in learn) * 5
              + sum(m["reached"] for m in months) * 40 + rank * 100 + (300 if ending not in ("", "failure") else 0))
    body = {
        "version": 11, "saved_at": datetime.now(TZ).isoformat(timespec="seconds"),
        "time": {"shift": shift, "worked": shift - 1},
        "game": {
            "playtime_sec": int(progress * 36000), "money": random.randint(0, 50000), "reputation": random.randint(0, 100),
            "rank_level": rank, "ending": ending,
            "achievements": {a: {"month": random.randint(1, 12), "day": random.randint(1, 4)} for a in ach},
            "part_clears": clears, "three_stars": stars, "learn_log": learn, "month_results": months,
            "padding": "x" * random.randint(1000, 60000),  # เซฟจริงมีข้อมูลเยอะ (log ร้าน ฯลฯ)
        },
    }
    return body, expect


def cheat_save():
    """[0.9.7] เซฟที่ถูกแก้: ยศ 9 · ความสำเร็จปลอม · ซ่อมผ่าน 900 งานใน 3 วัน · เล่น 1 นาที"""
    return {
        "version": 12, "saved_at": datetime.now(TZ).isoformat(timespec="seconds"), "time": {"shift": 3, "worked": 2},
        "game": {"playtime_sec": 60, "money": 9999999, "reputation": 100, "rank_level": random.choice([4, 9]), "ending": "",
                 "achievements": {**{a: {"month": 1, "day": 1} for a in ACH_IDS[:10]}, "HACK1": {"month": 1, "day": 1}},
                 "part_clears": {"part_ram": 900}, "three_stars": {"1": 500}},
    }


def fake_events(n):
    now = datetime.now(TZ)
    files = ["session", "day_end", "learn_log", "scenario_log", "missions", "events"]
    return [{"file": random.choice(files), "timestamp": (now - timedelta(seconds=i)).isoformat(timespec="seconds"),
             "chapter": random.randint(1, 12), "day": random.randint(1, 4),
             "data": {"k": random.randint(0, 999), "note": "ทดสอบ " + "".join(random.choices(string.ascii_letters, k=20))}}
            for i in range(n)]


def player_flow(base, idx, rounds, dev, guest, cheat=False):
    pid = str(uuid.uuid4())
    uid = "ST-" + uuid.uuid4().hex[:8].upper()
    s, _ = call(base, "POST", "/register", {"player_id": pid, "user_id": uid, "generated": True, "guest": guest, "dev": dev, "consent": True})
    if s not in (200, 201):
        return None
    nick = None
    if not guest:
        nick = f"st{RUN}{idx:05d}"  # รันซ้ำใน DB เดิมได้ ไม่ชนชื่อรอบก่อน
        s, out = call(base, "POST", f"/nickname/{pid}", {"nickname": nick})
        if s != 200:
            nick = None
    expect = 0
    session = str(uuid.uuid4())
    for r in range(rounds):
        call(base, "POST", f"/log/{pid}", {"session_id": session, "version": "0.9.7-stress", "platform": random.choice(["web", "windows"]),
                                          "events": fake_events(random.randint(1, 50))})
        if cheat:
            body, expect = cheat_save(), -1
        else:
            body, expect = fake_save(min(1.0, (r + 1) / rounds * random.uniform(0.5, 1.0)))
        s, _ = call(base, "POST", f"/save/{pid}", body)
        call(base, "GET", f"/leaderboard?limit=20&me={pid}")
    return {"pid": pid, "nick": nick, "expect": expect, "guest": guest, "dev": dev, "cheat": cheat}


def chaos(base):
    """ข้อมูลเพี้ยน/โจมตีง่าย ๆ — เซิร์ฟเวอร์ต้องไม่ล่ม และต้องตอบ 4xx ไม่ใช่ 5xx"""
    pid = str(uuid.uuid4())
    call(base, "POST", "/register", {"player_id": pid, "consent": True})
    cases = [
        ("POST", "/register", None, b"{not json", "register: JSON เสีย"),
        ("POST", "/register", {"player_id": "not-a-uuid", "consent": True}, None, "register: uuid ผิด"),
        ("POST", "/register", {"player_id": str(uuid.uuid4()), "user_id": "x" * 500, "consent": True}, None, "register: user_id ยาว"),
        ("POST", "/register", None, b"{" + b'"a":' * 10 + b"1" + b"}" * 10, "register: JSON ซ้อนผิด"),
        ("POST", f"/save/{pid}", None, b"{" + b" " * (3 * 1024 * 1024) + b"}", "save: body 3 MB"),
        ("POST", f"/save/{pid}", {"version": 11, "saved_at": "เมื่อวาน", "game": {}}, None, "save: saved_at ผิด"),
        ("POST", f"/save/{pid}", {"version": 11, "saved_at": "2027-01-01T00:00:00+07:00", "game": {"achievements": "เยอะมาก", "part_clears": [1, 2], "learn_log": {"a": 1}, "rank_level": "สูงสุด"}}, None, "save: ชนิดข้อมูลเพี้ยน (ต้องตอบ 4xx ไม่ล่ม)"),
        ("POST", f"/save/{pid}", {"version": 11, "saved_at": "2027-01-01T00:00:00+07:00", "game": {"part_clears": {"a": -99999999}, "rank_level": -50}}, None, "save: เลขติดลบ (คะแนนต้องไม่ติดลบ)"),
        ("POST", f"/log/{pid}", {"session_id": "s", "version": "v", "platform": "web", "events": fake_events(51)}, None, "log: 51 event (เกินโควตา)"),
        ("POST", f"/log/{pid}", {"session_id": "s", "version": "v", "platform": "ps5", "events": fake_events(1)}, None, "log: platform แปลก"),
        ("POST", f"/nickname/{pid}", {"nickname": "<script>alert(1)</script>"}, None, "nickname: แท็ก HTML"),
        ("POST", f"/nickname/{pid}", {"nickname": "a\u0000b‮cd"}, None, "nickname: อักขระควบคุม/กลับทิศ"),
        ("POST", f"/nickname/{pid}", {"nickname": "ก" * 17}, None, "nickname: 17 ตัว"),
        ("POST", "/nickname/../../admin", {"nickname": "ab"}, None, "nickname: path แปลก"),
        ("GET", "/leaderboard?limit=-5&me=" + urllib.parse.quote("' OR 1=1 --{$gt:''}"), None, None, "leaderboard: query แปลก (injection)"),
        ("GET", "/leaderboard?limit=99999999999999999999", None, None, "leaderboard: limit ล้น"),
        ("GET", "/admin/api/summary", None, None, "admin: ไม่มีรหัส (ต้อง 401/503)"),
    ]
    for method, path, body, raw, text in cases:
        s, out = call(base, method, path, body, name="chaos", raw=raw)
        check(0 < s < 500, f"chaos · {text} → {s}")
    s, out = call(base, "GET", f"/leaderboard?me={pid}", name="chaos")
    check(s == 200 and out and out["me"]["score"] >= 0, f"chaos · คะแนนหลังส่งเลขติดลบไม่ติดลบ → {out and out['me']['score']}")

    # แข่งตั้งชื่อเดียวกันพร้อมกัน 20 คน → ต้องได้ 200 แค่ 1 คน ที่เหลือ 409
    ids = [str(uuid.uuid4()) for _ in range(20)]
    for i in ids:
        call(base, "POST", "/register", {"player_id": i, "consent": True}, name="chaos")
    name = "race" + uuid.uuid4().hex[:6]
    with cf.ThreadPoolExecutor(20) as ex:
        res = list(ex.map(lambda i: call(base, "POST", f"/nickname/{i}", {"nickname": name}, name="race")[0], ids))
    check(res.count(200) == 1 and res.count(409) == 19, f"race · ตั้งชื่อเดียวกันพร้อมกัน 20 คน → 200×{res.count(200)} 409×{res.count(409)}")

    # สมัคร user_id (สุ่มให้) เดียวกันพร้อมกัน 20 เครื่อง → 201 แค่ 1 ที่เหลือ 409
    uid = "ST-RACE" + uuid.uuid4().hex[:5].upper()
    with cf.ThreadPoolExecutor(20) as ex:
        res = list(ex.map(lambda _: call(base, "POST", "/register", {"player_id": str(uuid.uuid4()), "user_id": uid, "generated": True, "consent": True}, name="race")[0], range(20)))
    check(res.count(201) == 1 and res.count(409) == 19, f"race · สมัครรหัสเดียวกันพร้อมกัน 20 เครื่อง → 201×{res.count(201)} 409×{res.count(409)}")


def pct(a, p):
    a = sorted(a)
    return a[min(len(a) - 1, int(len(a) * p / 100))] if a else 0


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--url", default="http://127.0.0.1:8081")
    ap.add_argument("--players", type=int, default=100)
    ap.add_argument("--concurrency", type=int, default=30)
    ap.add_argument("--rounds", type=int, default=4, help="จำนวนรอบ log+save+leaderboard ต่อผู้เล่น")
    ap.add_argument("--guests", type=float, default=0.15, help="สัดส่วนผู้เยี่ยมชม")
    ap.add_argument("--cheaters", type=float, default=0.05, help="[0.9.7] สัดส่วนคนแก้เซฟโกงคะแนน (ต้องไม่ขึ้นกระดาน)")
    ap.add_argument("--allow-remote", action="store_true", help="ยอมยิงเซิร์ฟเวอร์ที่ไม่ใช่ localhost (ผู้เล่นปลอมจะเป็น dev=true)")
    ap.add_argument("--no-chaos", action="store_true")
    ap.add_argument("--ttl", type=int, default=20, help="วินาทีที่กระดาน cache ไว้ (LEADERBOARD_TTL_SEC) · รอให้หมดก่อนเช็คกระดาน")
    ap.add_argument("--json", help="บันทึกผลเป็นไฟล์ JSON")
    a = ap.parse_args()

    base = a.url.rstrip("/")
    host = urllib.parse.urlparse(base).hostname
    remote = host not in ("127.0.0.1", "localhost", "::1")
    if remote and not a.allow_remote:
        sys.exit(f"ไม่ยิง {host}: ใช้กับเซิร์ฟเวอร์ในเครื่องที่เปิดด้วย DB_NAME แยก · ถ้าตั้งใจจริงใส่ --allow-remote")
    s, _ = call(base, "GET", "/health")
    if s != 200:
        sys.exit(f"ต่อ {base}/health ไม่ได้ ({s}) — เปิด backend ก่อน")
    lat.clear(); codes.clear()

    print(f"ยิง {base} · ผู้เล่น {a.players} คน · พร้อมกัน {a.concurrency} · {a.rounds} รอบ/คน · ผู้เยี่ยมชม {a.guests:.0%}")
    t0 = time.perf_counter()
    with cf.ThreadPoolExecutor(a.concurrency) as ex:
        futs = []
        for i in range(a.players):
            guest = random.random() < a.guests
            futs.append(ex.submit(player_flow, base, i, a.rounds, remote, guest, (not guest) and random.random() < a.cheaters))
        players = [f.result() for f in futs]
    wall = time.perf_counter() - t0
    ok_players = [p for p in players if p]
    check(len(ok_players) == a.players, f"สมัครครบ {len(ok_players)}/{a.players} คน")

    # ความถูกต้องของกระดาน · รอ cache หมดก่อน แล้วขอ limit 50 เช็คเฉพาะที่เห็น
    if a.ttl > 0:
        print(f"รอกระดานคิดใหม่ {a.ttl + 1} วิ…")
        time.sleep(a.ttl + 1)
    s, lb = call(base, "GET", "/leaderboard?limit=50", name="verify")
    if s == 200 and lb:
        top = lb["top"]
        check(all(top[i]["score"] >= top[i + 1]["score"] for i in range(len(top) - 1)), f"กระดานเรียงคะแนนมาก→น้อย ({len(top)} แถว)")
        check(all("player_id" not in r for r in top), "กระดานไม่เผย player_id")
        guest_nicks = {p["nick"] for p in ok_players if p["guest"]}
        check(not any(r["nickname"] in guest_nicks for r in top), "ผู้เยี่ยมชมไม่ขึ้นกระดาน")
        cheat_nicks = {p["nick"] for p in ok_players if p["cheat"]}
        check(not any(r["nickname"] in cheat_nicks for r in top), f"คนโกง ({len(cheat_nicks)} คน) ไม่ขึ้นกระดาน")
        exp = {p["nick"]: p["expect"] for p in ok_players if p["nick"] and not p["cheat"]}
        seen = [r for r in top if r["nickname"] in exp]
        bad = [r for r in seen if r["score"] != exp[r["nickname"]]]
        check(not bad, f"คะแนนบนกระดานตรงกับสูตร {len(seen) - len(bad)}/{len(seen)} คน" + (f" เช่น {bad[0]}" if bad else ""))
    # [0.9.7] คนโกงทุกคน → reason review · คนเล่นปกติต้องไม่โดนซ่อนผิด ๆ (false positive)
    cheats = [p for p in ok_players if p["cheat"]]
    caught = sum(1 for p in cheats if (call(base, "GET", f"/leaderboard?me={p['pid']}", name="verify")[1] or {}).get("me", {}).get("reason") == "review")
    check(caught == len(cheats), f"จับคนโกงได้ {caught}/{len(cheats)} คน (reason = review)")
    honest = [p for p in ok_players if not p["cheat"] and not p["guest"] and p["nick"]]
    wrongly = [p for p in honest if (call(base, "GET", f"/leaderboard?me={p['pid']}", name="verify")[1] or {}).get("me", {}).get("reason") == "review"]
    check(not wrongly, f"คนเล่นปกติไม่โดนซ่อนผิด {len(honest) - len(wrongly)}/{len(honest)} คน")
    sample = random.sample([p for p in ok_players if not p["cheat"]], min(20, len(ok_players)))
    wrong = 0
    for p in sample:
        s, out = call(base, "GET", f"/leaderboard?me={p['pid']}", name="verify")
        if not (s == 200 and out["me"]["score"] == p["expect"]):
            wrong += 1
    check(wrong == 0, f"คะแนนของฉัน (me) ตรงสูตร {len(sample) - wrong}/{len(sample)} คน")

    if not a.no_chaos:
        chaos(base)
    s, _ = call(base, "GET", "/health", name="verify")
    check(s == 200, "เซิร์ฟเวอร์ยังไม่ล่มหลังจบ")

    total = sum(len(v) for k, v in lat.items() if k not in ("chaos", "race", "verify"))
    print(f"\nเวลาทั้งหมด {wall:.1f} วิ · {total} request · {total / wall:.0f} req/วิ\n")
    print(f"{'endpoint':<12}{'จำนวน':>7}{'p50':>8}{'p95':>8}{'p99':>8}{'max':>8}  สถานะ")
    report = {"url": base, "players": a.players, "concurrency": a.concurrency, "rounds": a.rounds, "seconds": wall, "endpoints": {}, "checks": []}
    for k in sorted(lat):
        v = lat[k]
        cs = " ".join(f"{c}×{n}" for c, n in sorted(codes[k].items()))
        print(f"{k:<12}{len(v):>7}{pct(v, 50):>8.0f}{pct(v, 95):>8.0f}{pct(v, 99):>8.0f}{max(v):>8.0f}  {cs}")
        report["endpoints"][k] = {"n": len(v), "p50": pct(v, 50), "p95": pct(v, 95), "p99": pct(v, 99), "max": max(v), "mean": statistics.mean(v), "codes": codes[k]}
    print("\n(ms)\n")
    fails = 0
    for ok, text in checks:
        print(("PASS " if ok else "FAIL ") + text)
        fails += 0 if ok else 1
        report["checks"].append({"ok": ok, "text": text})
    errs5 = sum(n for k in codes for c, n in codes[k].items() if c >= 500 or c == 0)
    print(f"\n5xx/ต่อไม่ได้ ทั้งหมด {errs5} · เช็คไม่ผ่าน {fails}")
    if a.json:
        json.dump(report, open(a.json, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    sys.exit(1 if fails or errs5 else 0)


if __name__ == "__main__":
    main()
