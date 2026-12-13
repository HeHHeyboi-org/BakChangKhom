# รัน: hurl --test api_test/register.hurl
# player_id สุ่มใหม่ทุกรอบ (newUuid) → ทุกรอบครั้งแรกคือ insert ใหม่จริง · ครั้งที่สองของรอบเดียวกันคือ id ซ้ำ
# ครั้งแรก → 201 insert ใหม่
POST http://localhost:8081/register
[Options]
variable: player_id={{newUuid}}
output: -
```json
{
  "player_id": "{{player_id}}",
  "guest": false,
  "consent": true
}
```
HTTP 201
[Asserts]
jsonpath "$.msg" == "ok"

# id เดิมอีกครั้ง → 201 (เรียกซ้ำปลอดภัย · ไม่สร้างใหม่ · ไม่แก้ document เดิม · ไม่ชน unique index · last_seen อัปเดตจาก /log)
POST http://localhost:8081/register
[Options]
output: -
```json
{
  "player_id": "{{player_id}}",
  "guest": false,
  "consent": true
}
```
HTTP 201
[Asserts]
jsonpath "$.msg" == "ok"

# id ไม่ใช่ UUID → 400
POST http://localhost:8081/register
[Options]
output: -
```json
{ "player_id": "S01", "guest": false, "consent": true }
```
HTTP 400

# ไม่ยินยอม → 400
POST http://localhost:8081/register
[Options]
output: -
```json
{ "player_id": "{{player_id}}", "guest": true, "consent": false }
```
HTTP 400

# JSON พัง → 400
POST http://localhost:8081/register
[Options]
output: -
```
not json
```
HTTP 400

# ---------------------------------------------------------------------------
# [0.9.6] user_id (รหัสที่ผู้เล่นเห็น) · Docs/LOGIN_0_9_6.md ข้อ 3 · เกม: PlayerProfile._on_register_done
# user_id = "T-" + 8 ตัวแรกของ UUID สุ่ม → รันซ้ำได้ ไม่ชนรอบก่อน

# สมัครใหม่พร้อม user_id (เกมสุ่มให้) → 201 + player_id ที่ส่งมา
POST http://localhost:8081/register
[Options]
variable: owner_id={{newUuid}}
```json
{ "player_id": "{{owner_id}}", "user_id": "", "generated": true, "guest": false, "dev": false, "consent": true }
```
HTTP 201
[Captures]
uid: jsonpath "$.player_id" regex "^([0-9a-f]{8})"

POST http://localhost:8081/register
```json
{ "player_id": "{{owner_id}}", "user_id": "T-{{uid}}", "generated": true, "guest": false, "dev": false, "consent": true }
```
HTTP 201
[Asserts]
jsonpath "$.msg" == "ok"
jsonpath "$.player_id" == "{{owner_id}}"

# เครื่องเดิมส่งซ้ำ (player_id เดิม) → 201 + player_id เดิม
POST http://localhost:8081/register
```json
{ "player_id": "{{owner_id}}", "user_id": "T-{{uid}}", "generated": false, "consent": true }
```
HTTP 201
[Asserts]
jsonpath "$.player_id" == "{{owner_id}}"

# รหัสเดิมเข้าจากเครื่องอื่น (player_id ใหม่ · generated=false) → 200 + player_id ของเจ้าของ · ไม่สร้างผู้เล่นใหม่
POST http://localhost:8081/register
[Options]
variable: other_id={{newUuid}}
```json
{ "player_id": "{{other_id}}", "user_id": "T-{{uid}}", "generated": false, "consent": true }
```
HTTP 200
[Asserts]
jsonpath "$.player_id" == "{{owner_id}}"

# เครื่องอื่นนั้นยังไม่ถูกสร้าง → ส่ง log ด้วย player_id ของมันเองต้อง 404
POST http://localhost:8081/log/{{other_id}}
```json
{ "session_id": "s", "version": "t", "platform": "web",
  "events": [ { "file": "x", "timestamp": "2026-12-13T20:00:00+07:00", "chapter": 1, "day": 1, "data": {} } ] }
```
HTTP 404

# สุ่มชนรหัสคนอื่น (player_id ใหม่ · generated=true) → 409 (เกมสุ่มรหัสใหม่แล้วส่งอีกครั้ง)
POST http://localhost:8081/register
[Options]
variable: third_id={{newUuid}}
```json
{ "player_id": "{{third_id}}", "user_id": "T-{{uid}}", "generated": true, "consent": true }
```
HTTP 409

# user_id ยาวเกิน 20 ตัว → 400
POST http://localhost:8081/register
```json
{ "player_id": "{{third_id}}", "user_id": "ABCDEFGHIJKLMNOPQRSTU", "generated": false, "consent": true }
```
HTTP 400

# user_id สั้นกว่า 2 ตัว → 400
POST http://localhost:8081/register
```json
{ "player_id": "{{third_id}}", "user_id": "X", "generated": false, "consent": true }
```
HTTP 400

# รหัสภาษาไทย 20 ตัว (นับเป็นตัวอักษร ไม่ใช่ byte) → 201
POST http://localhost:8081/register
```json
{ "player_id": "{{third_id}}", "user_id": "ทดสอบ{{uid}}กขคฃคฅฆ", "generated": false, "consent": true }
```
HTTP 201

# เอกสารเก่าที่ไม่มี user_id (เกมเวอร์ชันก่อน) → ส่งใหม่พร้อม user_id = เติมให้
POST http://localhost:8081/register
[Options]
variable: old_id={{newUuid}}
```json
{ "player_id": "{{old_id}}", "guest": false, "consent": true }
```
HTTP 201

POST http://localhost:8081/register
```json
{ "player_id": "{{old_id}}", "user_id": "O-{{uid}}", "generated": false, "consent": true }
```
HTTP 201

# ตอนนี้ O-xxxx เป็นของ old_id แล้ว → เข้าจากเครื่องอื่นต้องได้ old_id
POST http://localhost:8081/register
[Options]
variable: fourth_id={{newUuid}}
```json
{ "player_id": "{{fourth_id}}", "user_id": "O-{{uid}}", "generated": false, "consent": true }
```
HTTP 200
[Asserts]
jsonpath "$.player_id" == "{{old_id}}"
