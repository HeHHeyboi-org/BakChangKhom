# [0.9.8] สถานะออนไลน์: POST /heartbeat/{player_id} → players.last_ping · หน้าแอดมินนับ "ออนไลน์ตอนนี้"
# รัน: hurl --test --variable host=http://localhost:8081 --variable admin_key=<ADMIN_KEY> --variable run=$(date +%S%N | cut -c1-6) --variable pid=$(python3 -c 'import uuid;print(uuid.uuid4())') api_test/heartbeat.hurl

# ยังไม่ได้ register → 404
POST {{host}}/heartbeat/{{pid}}
HTTP 404

# id ไม่ใช่ UUID → 400
POST {{host}}/heartbeat/not-a-uuid
HTTP 400

POST {{host}}/register
Content-Type: application/json
{"player_id": "{{pid}}", "user_id": "HB{{run}}", "guest": false, "consent": true, "generated": false}
HTTP 201

POST {{host}}/heartbeat/{{pid}}
HTTP 200
[Asserts]
jsonpath "$.msg" == "ok"

# แอดมินเห็นว่าออนไลน์
GET {{host}}/admin/api/summary
X-Admin-Key: {{admin_key}}
HTTP 200
[Asserts]
jsonpath "$.totals.online" >= 1
jsonpath "$.players[?(@.online == true)].player_id" includes "{{pid}}"

# CORS preflight จากหน้าเกมบน itch
OPTIONS {{host}}/heartbeat/{{pid}}
Origin: https://html-classic.itch.zone
Access-Control-Request-Method: POST
HTTP 204
