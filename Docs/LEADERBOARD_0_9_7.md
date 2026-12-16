# กระดานคะแนน + คะแนนในหน้าแอดมิน — 0.9.7 (16 ธ.ค. 2569)

> ที่มา: อยากให้แอดมินเห็นคะแนน/ความสำเร็จของผู้เล่น และให้หน้าเกมมี leaderboard
> ตัดสินใจ (16 ธ.ค.): จัดอันดับด้วย **คะแนนรวม** · โชว์ **ชื่อเล่น** ที่ผู้เล่นตั้งเอง (ไม่ตั้ง = ไม่ขึ้นกระดาน) · **ผู้เยี่ยมชมไม่ขึ้นกระดาน**

## 1. สูตรคะแนน (ที่เดียวกันทั้งเกมและ backend)
| ส่วน | คะแนน |
|---|---|
| ความสำเร็จ 1 ใบ (`game.achievements`) | 50 |
| งานซ่อมผ่าน 1 งาน (ผลรวม `game.part_clears`) | 10 |
| งานสามดาว (ผลรวม `game.three_stars`) | 15 |
| ตอบคำถามสอบช่างถูก (`game.learn_log[].correct`) | 5 |
| เดือนที่กำไรถึงเป้า (`game.month_results[].reached`) | 40 |
| ยศ 1 ขั้น (`game.rank_level`) | 100 |
| จบเกม (`game.ending` ≠ "" และ ≠ "failure") | +300 |

- backend: `backend/score/score.go` (`score.FromRaw` · `Version = 2` ตั้งแต่เพิ่มตรวจโกง) · เกม: `Scripts/Core/score_book.gd` (`ScoreBook.compute`)
- **เปลี่ยนสูตร = แก้ทั้งสองไฟล์ + เพิ่ม Version** → เปิดเซิร์ฟเวอร์แล้วเซฟเก่าถูกคิดใหม่เอง (`crud.BackfillScores`)
- เซฟตัวอย่างเดียวกันต้องได้ **945** ทั้งสองฝั่ง: `go test ./score/` และ `Test/leaderboard_test`
- คะแนนคิดจากเซฟที่เกมส่งมา (`POST /save`) → กันโกงด้วยเซฟเข้ารหัส + เซิร์ฟเวอร์ตรวจค่าที่เป็นไปไม่ได้ + แอดมินซ่อนได้ (`Docs/ANTICHEAT_0_9_7.md`) · กันได้ไม่ 100% เหมาะกับโครงงาน/ห้องเรียน ไม่ใช่การแข่งขันชิงรางวัล

## 2. Backend
| Endpoint | ใช้ทำอะไร |
|---|---|
| `POST /save/{player_id}` | เดิม + คิดคะแนนเก็บใน `search_field` (`score` · `score_v` · `achievements` · `passed` · `three_stars` · `quiz_right` · `quiz_total` · `months_reached` · `unlocks[{id, month, day}]`) |
| `POST /nickname/{player_id}` | body `{"nickname": "..."}` · 2–16 ตัว (ตัวอักษรทุกภาษา ตัวเลข ช่องว่าง `_ - .`) · ช่องว่างซ้อนเหลือ 1 · `""` = เอาชื่อออก · **200** ตั้งแล้ว · **400** ชื่อใช้ไม่ได้ · **403** ผู้เยี่ยมชม · **404** ยังไม่ `/register` · **409** ชื่อซ้ำ (เทียบตัวเล็ก ไม่สนช่องว่าง · unique index `nickname_key`) |
| `GET /leaderboard?limit=20&me=<player_id>` | `{top:[{rank, nickname, score, achievements, rank_level, chapter, ending}], total, updated_at, me:{eligible, reason, rank, nickname, score}}` · limit สูงสุด 50 · **ไม่เผย player_id / user_id** |

- ขึ้นกระดาน = มีชื่อเล่น · ไม่ใช่ผู้เยี่ยมชม · ไม่ใช่เครื่อง dev · ยินยอมส่งข้อมูล · มีเซฟ · ไม่มีธงโกงแบบ hard (หรือแอดมินกด "ให้แสดง") · แอดมินไม่ได้ซ่อน
- เรียง: คะแนน → ความสำเร็จมากกว่า → ใครเซฟก่อน
- กระดานคิดใหม่ทุก 20 วิ (cache ในหน่วยความจำ) · env `LEADERBOARD_TTL_SEC` (0 = ไม่ cache ใช้ตอนเทสต์) · คะแนนใน `me` อ่านจากเซฟล่าสุดเสมอ
- `me.reason`: `no_nickname` · `no_save` · `guest` · `dev` · `no_player` · `pending` (เพิ่งตั้งชื่อ รอกระดานคิดใหม่) · `review` (ค่าที่เป็นไปไม่ได้) · `hidden` (แอดมินซ่อน) — ดู `Docs/ANTICHEAT_0_9_7.md`
- env ใหม่ `DB_NAME` (ว่าง = `bak_chang_khom`) → ใช้แยกฐานข้อมูลตอน stress test (`Docs/STRESS_TEST_0_9_7.md`)

## 3. หน้าแอดมิน `/admin`
- การ์ดใหม่: **คะแนนเฉลี่ย** (สูงสุด) · **ความสำเร็จเฉลี่ย** n/47 ต่อคน
- แผง **"ความสำเร็จ · กี่คนได้ใบไหน"**: ทุกใบ (ชื่อ · id · หมวด · ลับ) + แถบ % ของผู้เล่นที่มีเซฟ
- ตารางผู้เล่น: คอลัมน์ **ชื่อเล่น · คะแนน · ความสำเร็จ n/47 · งานผ่าน · ★3** (กดหัวคอลัมน์เรียงได้ · ค้นหาด้วยชื่อเล่นได้) · ป้าย dev
- กดผู้เล่น: **คะแนนแยกส่วน** (จำนวน × น้ำหนัก) + **ความสำเร็จรายใบ** (ได้แล้วเป็นสีเขียว + วันในเกมที่ได้)
- CSV เพิ่มคอลัมน์ nickname · dev · score · achievements · passed · three_stars · quiz_right · quiz_total · months_reached
- รายชื่อความสำเร็จ: `backend/score/achievements.json` (ฝังในไบนารี · ใช้ตรวจโกงด้วย · `GET /admin/achievements.json`) — **เพิ่ม/แก้ความสำเร็จในเกมแล้วรัน `python3 Tools/gen_achievements_json.py`**

## 4. เกม
- เมนูหลัก: ปุ่มกลม **ดาว** (ซ้ายของปุ่มปฏิทิน) → `LeaderboardPage` (`Scripts/UI/leaderboard_page.gd`, `start_scene.open_leaderboard()`) · ป้ายผู้เล่นเลื่อนซ้าย 72px
- หน้ากระดาน: วิธีคิดคะแนน · คะแนนของฉัน + อันดับ (หรือเหตุผลที่ยังไม่ขึ้น) · ตั้ง/เปลี่ยน/ลบชื่อเล่น · 20 อันดับแรก (แถวของฉันไฮไลต์) · ปุ่มโหลดใหม่ · ออฟไลน์ = โชว์คะแนนในเครื่อง
- หน้าสมัครใหม่ (โชว์รหัส) มีช่องชื่อเล่น **ไม่บังคับ**
- `PlayerProfile`: `nickname` · `nickname_synced` (เก็บใน `player.cfg`) · `check_nickname` · `set_nickname` · `sync_nickname` · `leaderboard_block()` · สัญญาณ `nickname_done(ok, msg)`
  - ตั้งชื่อตอนยังไม่ได้ลงทะเบียน → ส่งหลัง `/register` สำเร็จ · 409 → กลับไปใช้ชื่อเดิม · 404 → ลงทะเบียนใหม่ 1 รอบแล้วหยุด (เซิร์ฟเวอร์รุ่นเก่า)
  - เปลี่ยนผู้เล่น → ชื่อเล่นคนเดิมไม่ติดมา
- **แก้บั๊ก 0.9.6:** คำตอบ `/register` ที่มาถึงหลังเปลี่ยนผู้เล่น (เช่น กดผู้เยี่ยมชมแล้วรีบเปลี่ยนเป็นรหัสตัวเอง) เคยทับ player_id ของคนใหม่และทำให้คนใหม่ไม่ถูกลงทะเบียน → ตอนนี้ทิ้งคำตอบนั้นแล้วลงทะเบียนคนปัจจุบันใหม่ (`_reg_for`)

## 5. เทสต์
- backend: `go test ./score/` · `hurl --test --variable run=$(date +%S%N | cut -c1-6) api_test/leaderboard.hurl api_test/anticheat.hurl` (เปิดเซิร์ฟเวอร์ด้วย `LEADERBOARD_TTL_SEC=0 ADMIN_KEY=test-admin-key` + DB แยก) · ของเดิม register/save_data/log/admin/cors ผ่านครบ
- เกม: `Test/leaderboard_test` (31 ข้อ · มีเซิร์ฟเวอร์จำลอง `python3 Tools/mock_backend.py <log>` + env `BCK_SERVER=http://127.0.0.1:8097` `MOCK_LOG=<log>` จะเทสต์ส่วนเน็ตด้วย) · `login_test` เพิ่มเช็คคำตอบ /register ของคนก่อน

## 6. ขึ้นโฮสต์
1. deploy backend ใหม่ก่อน (Render build จาก Dockerfile เดิม ไม่ต้องตั้ง env เพิ่ม) → ตอนเปิดจะคิดคะแนนเซฟเก่าทั้งหมดให้ (log: `Backfill scores: n`)
2. ค่อยปล่อยเกมเวอร์ชันใหม่ · ถ้าเกมใหม่เจอเซิร์ฟเวอร์เก่า: หน้ากระดานขึ้น "เซิร์ฟเวอร์ตอบผิดพลาด (404)" และชื่อเล่นเก็บไว้ในเครื่องก่อน ไม่พัง
