# [0.9.7] ตรวจโกงคะแนน + แอดมินซ่อน/แสดงบนกระดาน (Docs/ANTICHEAT_0_9_7.md)
# รัน: hurl --test --variable run=$(date +%S%N | cut -c1-6) api_test/anticheat.hurl
# เปิดเซิร์ฟเวอร์ด้วย LEADERBOARD_TTL_SEC=0 · ADMIN_KEY=test-admin-key · DB แยก

# ---- คนโกง: แก้เซฟให้ยศ 9 · ความสำเร็จปลอม · คะแนนสูงในเวลา 1 นาที
POST http://localhost:8081/register
[Options]
variable: c_id={{newUuid}}
```json
{ "player_id": "{{c_id}}", "guest": false, "consent": true }
```
HTTP 201

POST http://localhost:8081/nickname/{{c_id}}
```json
{ "nickname": "โกง{{run}}" }
```
HTTP 200

POST http://localhost:8081/save/{{c_id}}
```json
{"version":12,"saved_at":"2027-01-04T10:00:00+07:00","time":{"shift":5,"worked":4},"game":{
 "playtime_sec":60,"money":999999,"reputation":100,"rank_level":9,"ending":"",
 "achievements":{"A01":{"month":1,"day":1},"ZZ9":{"month":1,"day":1}},
 "part_clears":{"part_ram":900}}}
```
HTTP 201

# ไม่ขึ้นกระดาน · เหตุผล review · คะแนนยังโชว์ให้เจ้าตัว
GET http://localhost:8081/leaderboard?limit=50&me={{c_id}}
HTTP 200
[Asserts]
jsonpath "$.me.eligible" == false
jsonpath "$.me.reason" == "review"
jsonpath "$.top[?(@.nickname == 'โกง{{run}}')]" not exists

# แอดมินเห็นธง
GET http://localhost:8081/admin/api/player/{{c_id}}
X-Admin-Key: test-admin-key
HTTP 200
[Asserts]
jsonpath "$.save_meta.flag_hard" == true
jsonpath "$.save_meta.flags[*].code" includes "rank_out_of_range"
jsonpath "$.save_meta.flags[*].code" includes "unknown_achievement"
jsonpath "$.save_meta.flags[*].code" includes "passes_over"
jsonpath "$.save_meta.flags[*].code" includes "score_vs_time"
jsonpath "$.flags[*].code" includes "rank_out_of_range"

GET http://localhost:8081/admin/api/summary
X-Admin-Key: test-admin-key
HTTP 200
[Asserts]
jsonpath "$.players[?(@.player_id == '{{c_id}}')].flag_hard" == true
jsonpath "$.players[?(@.player_id == '{{c_id}}')].on_board" == false
jsonpath "$.totals.flag_hard" >= 1

# ---- ปุ่มแอดมิน: ไม่มีรหัส = 401 · mode ผิด = 400 · ไม่มีผู้เล่น = 404
POST http://localhost:8081/admin/api/player/{{c_id}}/board
```json
{ "mode": "show" }
```
HTTP 401

POST http://localhost:8081/admin/api/player/{{c_id}}/board
X-Admin-Key: test-admin-key
```json
{ "mode": "delete" }
```
HTTP 400

POST http://localhost:8081/admin/api/player/{{newUuid}}/board
X-Admin-Key: test-admin-key
```json
{ "mode": "hide" }
```
HTTP 404

# แอดมินตรวจแล้วกด "แสดง" → ขึ้นกระดาน (กระดานคิดใหม่ทันที)
POST http://localhost:8081/admin/api/player/{{c_id}}/board
X-Admin-Key: test-admin-key
```json
{ "mode": "show", "note": "ตรวจแล้ว" }
```
HTTP 200

GET http://localhost:8081/leaderboard?limit=50&me={{c_id}}
HTTP 200
[Asserts]
jsonpath "$.me.eligible" == true
jsonpath "$.top[?(@.nickname == 'โกง{{run}}')].score" exists

# กด "ซ่อน" → หลุดจากกระดาน เหตุผล hidden
POST http://localhost:8081/admin/api/player/{{c_id}}/board
X-Admin-Key: test-admin-key
```json
{ "mode": "hide", "note": "แก้เซฟ" }
```
HTTP 200

GET http://localhost:8081/leaderboard?limit=50&me={{c_id}}
HTTP 200
[Asserts]
jsonpath "$.me.eligible" == false
jsonpath "$.me.reason" == "hidden"
jsonpath "$.top[?(@.nickname == 'โกง{{run}}')]" not exists

GET http://localhost:8081/admin/api/summary
X-Admin-Key: test-admin-key
HTTP 200
[Asserts]
jsonpath "$.players[?(@.player_id == '{{c_id}}')].board" == "hide"
jsonpath "$.players[?(@.player_id == '{{c_id}}')].board_note" == "แก้เซฟ"

# "อัตโนมัติ" → กลับไปให้ระบบตัดสิน (ยังมีธง hard = review)
POST http://localhost:8081/admin/api/player/{{c_id}}/board
X-Admin-Key: test-admin-key
```json
{ "mode": "auto" }
```
HTTP 200

GET http://localhost:8081/leaderboard?me={{c_id}}
HTTP 200
[Asserts]
jsonpath "$.me.reason" == "review"

# ---- เทียบกับ log: เล่น 10 วันมี day_end ครบ แต่ความสำเร็จในเซฟ 5 ใบมี log แค่ 1 ใบ → ธง soft (ยังขึ้นกระดาน)
POST http://localhost:8081/register
[Options]
variable: s_id={{newUuid}}
```json
{ "player_id": "{{s_id}}", "guest": false, "consent": true }
```
HTTP 201

POST http://localhost:8081/nickname/{{s_id}}
```json
{ "nickname": "สงสัย{{run}}" }
```
HTTP 200

POST http://localhost:8081/log/{{s_id}}
```json
{"session_id":"s1","version":"0.9.7","platform":"windows","events":[
 {"file":"day_end","timestamp":"2027-01-04T18:30:00+07:00","chapter":1,"day":1,"data":{"shift":1}},
 {"file":"day_end","timestamp":"2027-01-11T18:30:00+07:00","chapter":1,"day":2,"data":{"shift":2}},
 {"file":"day_end","timestamp":"2027-01-18T18:30:00+07:00","chapter":1,"day":3,"data":{"shift":3}},
 {"file":"day_end","timestamp":"2027-01-25T18:30:00+07:00","chapter":1,"day":4,"data":{"shift":4}},
 {"file":"day_end","timestamp":"2027-02-04T18:30:00+07:00","chapter":2,"day":1,"data":{"shift":5}},
 {"file":"day_end","timestamp":"2027-02-11T18:30:00+07:00","chapter":2,"day":2,"data":{"shift":6}},
 {"file":"day_end","timestamp":"2027-02-18T18:30:00+07:00","chapter":2,"day":3,"data":{"shift":7}},
 {"file":"day_end","timestamp":"2027-02-25T18:30:00+07:00","chapter":2,"day":4,"data":{"shift":8}},
 {"file":"day_end","timestamp":"2027-03-04T18:30:00+07:00","chapter":3,"day":1,"data":{"shift":9}},
 {"file":"achievements","timestamp":"2027-01-04T10:00:00+07:00","chapter":1,"day":1,"data":{"chapter":1,"day":1,"id":"A01","title":"งานแรกของร้าน"}}
]}
```
HTTP 201

POST http://localhost:8081/save/{{s_id}}
```json
{"version":12,"saved_at":"2027-03-11T10:00:00+07:00","time":{"shift":10,"worked":9},"game":{
 "playtime_sec":7200,"money":5000,"reputation":30,"rank_level":1,"ending":"",
 "achievements":{"A01":{"month":1,"day":1},"A02":{"month":1,"day":2},"A03":{"month":2,"day":1},"A04":{"month":2,"day":3},"A05":{"month":3,"day":1}},
 "part_clears":{"part_ram":6}}}
```
HTTP 201

GET http://localhost:8081/admin/api/player/{{s_id}}
X-Admin-Key: test-admin-key
HTTP 200
[Asserts]
jsonpath "$.save_meta.flag_hard" == false
jsonpath "$.save_meta.flags" count == 1
jsonpath "$.save_meta.flags[0].code" == "ach_not_logged"
jsonpath "$.save_meta.flags[0].detail" contains "A02"

GET http://localhost:8081/leaderboard?limit=50&me={{s_id}}
HTTP 200
[Asserts]
jsonpath "$.me.eligible" == true
