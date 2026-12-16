class_name ScoreBook
extends RefCounted
## [0.9.7] คะแนนรวมสำหรับกระดานคะแนน (LeaderboardPage) — สูตรเดียวกับ backend/score/score.go
## เปลี่ยนสูตรต้องแก้ทั้งสองที่ + VERSION · เซิร์ฟเวอร์คิดคะแนนเองจากเซฟที่ส่งไป (เกมแค่โชว์คะแนนในเครื่องตอนออฟไลน์)
## Test/leaderboard_test ใช้เซฟตัวอย่างเดียวกับ backend/score/score_test.go (ต้องได้ 945)

const VERSION := 1
const PER_ACHIEVEMENT := 50 ## ความสำเร็จ 1 ใบ
const PER_PASS := 10 ## งานซ่อมผ่าน 1 งาน (part_clears)
const PER_THREE_STAR := 15 ## งานสามดาว
const PER_QUIZ_RIGHT := 5 ## ตอบคำถามสอบช่างถูก
const PER_MONTH_GOAL := 40 ## เดือนที่ทำกำไรถึงเป้า
const PER_RANK := 100 ## ยศ 1 ขั้น
const ENDING_BONUS := 300 ## จบเกม (ไม่นับร้านปิด failure)


## d = เซฟทั้งก้อน (save.json) · คืน { score, achievements, passed, three_stars, quiz_right, quiz_total, months_reached, rank_level, ending }
static func compute(d: Dictionary) -> Dictionary:
	var g: Dictionary = d.get("game", { }) if d.get("game") is Dictionary else { }
	var out := {
		"achievements": (g.get("achievements") as Dictionary).size() if g.get("achievements") is Dictionary else 0,
		"passed": _sum(g.get("part_clears")),
		"three_stars": _sum(g.get("three_stars")),
		"quiz_right": 0, "quiz_total": 0, "months_reached": 0,
		"rank_level": int(g.get("rank_level", 0)) if typeof(g.get("rank_level", 0)) in [TYPE_INT, TYPE_FLOAT] else 0, # ไม่ตัดติดลบ (ตรงกับ Go) · ตัดที่คะแนนรวม
		"ending": String(g.get("ending", "")) if g.get("ending") is String else "",
	}
	if g.get("learn_log") is Array:
		for row in g.learn_log:
			if row is Dictionary:
				out.quiz_total += 1
				out.quiz_right += 1 if _truthy(row.get("correct", false)) else 0
	if g.get("month_results") is Array:
		for row in g.month_results:
			if row is Dictionary and _truthy(row.get("reached", false)):
				out.months_reached += 1
	var s: int = out.achievements * PER_ACHIEVEMENT + out.passed * PER_PASS + out.three_stars * PER_THREE_STAR \
		+ out.quiz_right * PER_QUIZ_RIGHT + out.months_reached * PER_MONTH_GOAL + out.rank_level * PER_RANK
	if out.ending != "" and out.ending != "failure":
		s += ENDING_BONUS
	out["score"] = maxi(s, 0)
	return out


## ข้อความอธิบายวิธีคิดคะแนน (โชว์ในหน้ากระดาน)
static func rule_text() -> String:
	return "ความสำเร็จ ×%d · งานผ่าน ×%d · สามดาว ×%d · ตอบถูก ×%d · เดือนถึงเป้า ×%d · ยศ ×%d · จบเกม +%d" % [
		PER_ACHIEVEMENT, PER_PASS, PER_THREE_STAR, PER_QUIZ_RIGHT, PER_MONTH_GOAL, PER_RANK, ENDING_BONUS]


static func _sum(v: Variant) -> int:
	var n := 0
	if v is Dictionary:
		for k in v:
			var x: Variant = v[k]
			if typeof(x) in [TYPE_INT, TYPE_FLOAT] and int(x) > 0:
				n += int(x)
	return n


static func _truthy(v: Variant) -> bool:
	match typeof(v):
		TYPE_BOOL:
			return v
		TYPE_INT, TYPE_FLOAT:
			return v != 0
		TYPE_STRING:
			return v in ["true", "True", "1"]
	return false
