# [0.9.7] ชื่อเล่น + กระดานคะแนน + คะแนนในหน้าแอดมิน (Docs/LEADERBOARD_0_9_7.md)
# รัน: hurl --test --variable run=$(date +%S%N | cut -c1-6) api_test/leaderboard.hurl   (run = ตัวเลขสุ่มท้ายชื่อเล่น ไม่ให้ชนรอบก่อน)
# เปิดเซิร์ฟเวอร์ด้วย LEADERBOARD_TTL_SEC=0 (ไม่ cache) และ ADMIN_KEY=test-admin-key · ใช้ DB แยก เช่น DB_NAME=bak_chang_khom_test

# ---- ผู้เล่น A (คะแนนสูง) · B (คะแนนต่ำ) · G (ผู้เยี่ยมชม)
POST http://localhost:8081/register
[Options]
variable: a_id={{newUuid}}
```json
{ "player_id": "{{a_id}}", "guest": false, "consent": true }
```
HTTP 201

POST http://localhost:8081/register
[Options]
variable: b_id={{newUuid}}
```json
{ "player_id": "{{b_id}}", "guest": false, "consent": true }
```
HTTP 201

POST http://localhost:8081/register
[Options]
variable: g_id={{newUuid}}
```json
{ "player_id": "{{g_id}}", "guest": true, "consent": true }
```
HTTP 201

# ---- ชื่อเล่น
# สั้นไป → 400
POST http://localhost:8081/nickname/{{a_id}}
```json
{ "nickname": "ก" }
```
HTTP 400

# มีอักขระต้องห้าม → 400
POST http://localhost:8081/nickname/{{a_id}}
```json
{ "nickname": "<b>x</b>" }
```
HTTP 400

# ยังไม่ /register → 404
POST http://localhost:8081/nickname/{{newUuid}}
```json
{ "nickname": "ใครก็ได้" }
```
HTTP 404

# ผู้เยี่ยมชม → 403
POST http://localhost:8081/nickname/{{g_id}}
```json
{ "nickname": "แขกมา" }
```
HTTP 403

# ยาวเกิน 16 ตัว → 400
POST http://localhost:8081/nickname/{{a_id}}
```json
{ "nickname": "ช่างซ่อมคอมที่เก่งที่สุด" }
```
HTTP 400

# ภาษาไทย · ช่องว่างหัวท้ายถูกตัด → 200
POST http://localhost:8081/nickname/{{a_id}}
```json
{ "nickname": "  ขม{{run}}  " }
```
HTTP 200
[Asserts]
jsonpath "$.nickname" == "ขม{{run}}"

# ชื่อเดียวกันตัวพิมพ์ต่าง + ช่องว่าง → ถือว่าซ้ำ 409
POST http://localhost:8081/nickname/{{b_id}}
```json
{ "nickname": "ข ม{{run}}" }
```
HTTP 409

POST http://localhost:8081/nickname/{{b_id}}
```json
{ "nickname": "B{{run}}" }
```
HTTP 200

# ---- เซฟ: A ได้ 945 คะแนน (เหมือน backend/score/score_test.go) · B ได้ 110
POST http://localhost:8081/save/{{a_id}}
```json
{"version":11,"saved_at":"2027-01-04T10:00:00+07:00","time":{"shift":18,"worked":17},"game":{
 "playtime_sec":5520,"money":12450,"reputation":46,"rank_level":2,"ending":"stay",
 "achievements":{"A01":{"month":1,"day":1},"C01":{"month":3,"day":2},"B01":{"month":2,"day":4}},
 "part_clears":{"part_ram":4,"part_desktop":3.0,"part_gpu":2,"part_bench":1},
 "three_stars":{"1":3,"2":1},
 "learn_log":[{"correct":true},{"correct":"true"},{"correct":false},{"correct":1}],
 "month_results":[{"reached":true},{"reached":true},{"reached":false},{"reached":true}]}}
```
HTTP 201

POST http://localhost:8081/save/{{b_id}}
```json
{"version":11,"saved_at":"2027-01-04T10:00:00+07:00","time":{"shift":2,"worked":1},"game":{
 "playtime_sec":600,"money":500,"reputation":5,"rank_level":0,"ending":"",
 "achievements":{"A01":{"month":1,"day":1}},"part_clears":{"part_ram":1},"three_stars":{},
 "learn_log":[{"correct":true}, {"correct":true}],"month_results":[{"reached":true}]}}
```
HTTP 201

POST http://localhost:8081/save/{{g_id}}
```json
{"version":11,"saved_at":"2027-01-04T10:00:00+07:00","time":{"shift":40,"worked":39},"game":{
 "playtime_sec":9000,"money":99999,"reputation":99,"rank_level":4,"ending":"city",
 "achievements":{"A01":{"month":1,"day":1},"A02":{"month":1,"day":1}}}}
```
HTTP 201

# ---- กระดาน: A อยู่เหนือ B · ผู้เยี่ยมชมไม่ขึ้น · ไม่มี player_id หลุดออกมา
GET http://localhost:8081/leaderboard?limit=50&me={{a_id}}
HTTP 200
[Asserts]
jsonpath "$.me.eligible" == true
jsonpath "$.me.score" == 945
jsonpath "$.me.nickname" == "ขม{{run}}"
jsonpath "$.top[?(@.nickname == 'ขม{{run}}')].score" == 945
jsonpath "$.top[?(@.nickname == 'ขม{{run}}')].achievements" == 3
jsonpath "$.top[?(@.nickname == 'B{{run}}')].score" == 110
jsonpath "$.top[*].player_id" not exists
body not contains "{{a_id}}"
body not contains "{{g_id}}"
[Captures]
rank_a: jsonpath "$.me.rank"

GET http://localhost:8081/leaderboard?limit=50&me={{b_id}}
HTTP 200
[Asserts]
jsonpath "$.me.rank" > {{rank_a}}

# ผู้เยี่ยมชมถามอันดับตัวเอง → ไม่ขึ้นกระดาน เหตุผล guest
GET http://localhost:8081/leaderboard?me={{g_id}}
HTTP 200
[Asserts]
jsonpath "$.me.eligible" == false
jsonpath "$.me.reason" == "guest"
jsonpath "$.me.score" == 800

# limit เกิน 50 → ได้ไม่เกิน 50
GET http://localhost:8081/leaderboard?limit=999
HTTP 200
[Asserts]
jsonpath "$.top" count <= 50

# ลบชื่อเล่น → หลุดจากกระดาน (reason no_nickname)
POST http://localhost:8081/nickname/{{b_id}}
```json
{ "nickname": "" }
```
HTTP 200

GET http://localhost:8081/leaderboard?me={{b_id}}
HTTP 200
[Asserts]
jsonpath "$.me.eligible" == false
jsonpath "$.me.reason" == "no_nickname"

# ---- หน้าแอดมิน: คะแนน + ความสำเร็จ
GET http://localhost:8081/admin/api/player/{{a_id}}
X-Admin-Key: test-admin-key
HTTP 200
[Asserts]
jsonpath "$.score.score" == 945
jsonpath "$.score.achievements" == 3
jsonpath "$.score.unlocks[0].id" == "A01"
jsonpath "$.save_meta.score" == 945
jsonpath "$.save_meta.score_v" == 2

GET http://localhost:8081/admin/api/summary
X-Admin-Key: test-admin-key
HTTP 200
[Asserts]
jsonpath "$.ach_total" >= 41
jsonpath "$.ach_counts.A01" >= 3
jsonpath "$.players[?(@.player_id == '{{a_id}}')].score" == 945
jsonpath "$.players[?(@.player_id == '{{a_id}}')].nickname" == "ขม{{run}}"
jsonpath "$.totals.with_nickname" >= 1

GET http://localhost:8081/admin/achievements.json
HTTP 200
[Asserts]
jsonpath "$[0].id" == "A01"
