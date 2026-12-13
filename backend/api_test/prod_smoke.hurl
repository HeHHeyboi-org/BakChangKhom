# เทสต์สั้นกับเซิร์ฟเวอร์จริง (Render + Atlas) — Docs/DEPLOY_0_9_6.md ข้อ 6
# รัน: hurl --test --variable host=https://bakchangkhom.onrender.com api_test/prod_smoke.hurl
# เซิร์ฟเวอร์ฟรีอาจหลับ → request แรกรอได้ถึง ~1 นาที (ตั้ง retry ไว้แล้ว)
# ⚠ เขียนข้อมูลทดสอบลงฐานจริง 1 ผู้เล่น (1 player · 1 event · 1 save) → ลบใน Compass ทีหลัง
#   หาได้จาก players ที่ guest = true และ events ที่ version = "prod-smoke"

# 1) เซิร์ฟเวอร์ตื่นและตอบ
GET {{host}}/health
[Options]
retry: 6
retry-interval: 10000
HTTP 200
[Asserts]
body contains "ok"

# 2) CORS: เกมบน itch ถาม preflight ก่อน POST
OPTIONS {{host}}/register
Origin: https://html-classic.itch.zone
Access-Control-Request-Method: POST
Access-Control-Request-Headers: content-type
HTTP 204
[Asserts]
header "Access-Control-Allow-Origin" == "https://html-classic.itch.zone"
header "Access-Control-Allow-Headers" contains "Content-Type"

# เว็บอื่นต้องไม่ได้ header
OPTIONS {{host}}/register
Origin: https://evil.example
Access-Control-Request-Method: POST
HTTP 204
[Asserts]
header "Access-Control-Allow-Origin" not exists

# 3) register → log → save → อ่านเซฟคืน (ต่อ Atlas ได้จริง)
POST {{host}}/register
Origin: https://html-classic.itch.zone
[Options]
variable: player_id={{newUuid}}
```json
{ "player_id": "{{player_id}}", "guest": true, "consent": true }
```
HTTP 201
[Asserts]
header "Access-Control-Allow-Origin" == "https://html-classic.itch.zone"

POST {{host}}/log/{{player_id}}
Origin: https://html-classic.itch.zone
```json
{ "session_id": "prod-smoke", "version": "prod-smoke", "platform": "web",
  "events": [ { "file": "session", "timestamp": "2026-12-13T22:00:00+07:00", "chapter": 1, "day": 1, "data": { "kind": "smoke" } } ] }
```
HTTP 201
[Asserts]
jsonpath "$.inserted" == 1

POST {{host}}/save/{{player_id}}
```json
{ "version": 12, "saved_at": "2026-12-13T15:00:00Z", "game": { "money": 1 }, "time": { "shift": 1 } }
```
HTTP 201

GET {{host}}/save/{{player_id}}
HTTP 200
[Asserts]
jsonpath "$.game.money" == 1

# 4) หน้าแอดมิน: มีหน้าเว็บ · API ไม่มี key = 401
GET {{host}}/admin
HTTP 200

GET {{host}}/admin/api/summary
HTTP 401
