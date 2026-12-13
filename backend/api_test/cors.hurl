# CORS — เกมเวอร์ชันเว็บ (itch) ส่ง POST JSON → เบราว์เซอร์ถาม OPTIONS (preflight) ก่อน (Docs/LOGIN_0_9_6.md ข้อ 4)
# รัน: hurl --test api_test/cors.hurl (เซิร์ฟเวอร์ที่ localhost:8081)
# ต้องตั้ง ALLOW_ORIGINS=https://html-classic.itch.zone,http://localhost:8060 ใน .env (หรือ env ของโฮสต์) ก่อนเปิดเซิร์ฟเวอร์

# preflight จาก itch → 204 + header CORS ครบ
OPTIONS http://localhost:8081/register
Origin: https://html-classic.itch.zone
Access-Control-Request-Method: POST
Access-Control-Request-Headers: content-type
HTTP 204
[Asserts]
header "Access-Control-Allow-Origin" == "https://html-classic.itch.zone"
header "Access-Control-Allow-Methods" contains "POST"
header "Access-Control-Allow-Headers" contains "Content-Type"
header "Access-Control-Allow-Headers" contains "X-Game-Token"
header "Vary" contains "Origin"

# preflight ของ /log/{id} และ /save/{id} (path มีตัวแปร) ก็ต้องผ่าน
OPTIONS http://localhost:8081/log/5b0c2f5e-3a6d-4b53-9a43-0d7e4a2f1c11
Origin: https://html-classic.itch.zone
Access-Control-Request-Method: POST
HTTP 204
[Asserts]
header "Access-Control-Allow-Origin" == "https://html-classic.itch.zone"

OPTIONS http://localhost:8081/save/5b0c2f5e-3a6d-4b53-9a43-0d7e4a2f1c11
Origin: https://html-classic.itch.zone
Access-Control-Request-Method: POST
HTTP 204
[Asserts]
header "Access-Control-Allow-Origin" == "https://html-classic.itch.zone"

# Godot "Run in Browser" ในเครื่อง
OPTIONS http://localhost:8081/register
Origin: http://localhost:8060
Access-Control-Request-Method: POST
HTTP 204
[Asserts]
header "Access-Control-Allow-Origin" == "http://localhost:8060"

# เว็บอื่นที่ไม่อยู่ในรายการ → ไม่ได้ header (เบราว์เซอร์จะบล็อกเอง)
OPTIONS http://localhost:8081/register
Origin: https://evil.example
Access-Control-Request-Method: POST
HTTP 204
[Asserts]
header "Access-Control-Allow-Origin" not exists

# POST จริงจาก itch → คำตอบต้องมี header ด้วย (ไม่งั้นเบราว์เซอร์ไม่ให้เกมอ่านคำตอบ)
POST http://localhost:8081/register
Origin: https://html-classic.itch.zone
[Options]
variable: player_id={{newUuid}}
output: -
```json
{ "player_id": "{{player_id}}", "guest": false, "consent": true }
```
HTTP 201
[Asserts]
header "Access-Control-Allow-Origin" == "https://html-classic.itch.zone"

# เกมเวอร์ชัน Windows/Mac/Linux ไม่ส่ง Origin → ใช้ได้ตามปกติ ไม่มี header CORS
GET http://localhost:8081/health
HTTP 200
[Asserts]
header "Access-Control-Allow-Origin" not exists
