package score

// [0.9.7] ตรวจคะแนนที่ "เป็นไปไม่ได้/น่าสงสัย" — Docs/ANTICHEAT_0_9_7.md
//
// เกมคิดผลในเครื่องผู้เล่น จึงกันโกงได้ไม่ 100% · ที่นี่ทำให้โกงยากขึ้น:
//   - Hard = เป็นไปไม่ได้ตามกติกาเกม → ซ่อนจากกระดานอัตโนมัติ (แอดมินกด "แสดง" คืนได้)
//   - Soft = น่าสงสัย → ยังขึ้นกระดาน แต่หน้าแอดมินมี ⚠ ให้คนตัดสิน
// เทียบกับ log (/log) ทำเฉพาะคนที่ log ครบพอ (day_end ≥ LogCoverage ของวันที่เล่น) — คนที่เล่นก่อนมีระบบส่ง log จะไม่โดนธงผิด ๆ

import (
	_ "embed"
	"encoding/json"
	"fmt"
	"sort"
	"strings"
)

//go:embed achievements.json
var AchievementsJSON []byte

// KnownAchievements id ความสำเร็จที่มีในเกม (จาก achievements.json)
var KnownAchievements = func() map[string]bool {
	var list []struct {
		ID string `json:"id"`
	}
	out := map[string]bool{}
	if json.Unmarshal(AchievementsJSON, &list) == nil {
		for _, a := range list {
			out[a.ID] = true
		}
	}
	return out
}()

// เพดาน (เผื่อไว้กว้าง ๆ ให้คนเล่นจริงไม่โดน)
const (
	MaxRank          = 4   // ยศสูงสุด (ช่างมือโปร)
	MaxPassPerDay    = 16  // วันละ 16 เทิร์น → ผ่านงานได้ไม่เกินนี้ต่อวัน
	MaxQuizPerDay    = 30  // สอบช่างวันละครั้ง + คำถามอีเวนต์
	HardScorePerMin  = 50  // คะแนนต่อนาทีที่เล่นจริง เกินนี้ = เป็นไปไม่ได้ (คนเล่นปกติ ~3–6)
	SoftScorePerMin  = 20  // เกินนี้ = น่าสงสัย
	ScoreFreeAllow   = 200 // คะแนนที่ได้ช่วงแรกโดยไม่นับเวลา
	SoftSecPerDay    = 20  // เล่นวันละไม่ถึง 20 วินาที (เกิน 8 วัน) = เร็วผิดปกติ
	LogCoverage      = 0.7 // มี day_end log ≥ 70% ของวันที่เล่น → ถึงจะเทียบ log
	LogMissingAllow  = 2   // ความสำเร็จที่ยังไม่มี log ได้ไม่เกินนี้ (log ส่งช้ากว่าเซฟได้)
	QuizMissingAllow = 3
)

// Flag ธง 1 ข้อ · Code ใช้แปลเป็นข้อความในหน้าแอดมิน
type Flag struct {
	Code   string `json:"code" bson:"code"`
	Hard   bool   `json:"hard" bson:"hard"`
	Detail string `json:"detail" bson:"detail"`
}

// LogFacts สิ่งที่ backend รู้จาก /log ของผู้เล่นคนนี้
type LogFacts struct {
	DayEnds      int             // จำนวนแถว day_end
	Achievements map[string]bool // id ความสำเร็จที่มี log
	QuizRight    int             // learn_log ที่ correct = true
}

// Check ตรวจ Stats (จาก FromRaw) · logs = nil → ไม่เทียบ log
func Check(st Stats, logs *LogFacts) []Flag {
	fl := []Flag{}
	add := func(code string, hard bool, f string, a ...any) {
		fl = append(fl, Flag{Code: code, Hard: hard, Detail: fmt.Sprintf(f, a...)})
	}
	days := max(st.Shift, 1)

	// ---- Hard: ขัดกับกติกาเกม
	var unknown []string
	for _, u := range st.Unlocks {
		if len(KnownAchievements) > 0 && !KnownAchievements[u.ID] {
			unknown = append(unknown, u.ID)
		}
	}
	if len(unknown) > 0 {
		add("unknown_achievement", true, "ความสำเร็จที่ไม่มีในเกม: %s", strings.Join(unknown, ", "))
	}
	if n := len(KnownAchievements); n > 0 && st.Achievements > n {
		add("too_many_achievements", true, "%d ใบ (เกมมี %d)", st.Achievements, n)
	}
	if st.RankLevel < 0 || st.RankLevel > MaxRank {
		add("rank_out_of_range", true, "ยศ %d (มี 0–%d)", st.RankLevel, MaxRank)
	}
	if st.Negative {
		add("negative_value", true, "มีจำนวนติดลบในเซฟ")
	}
	if st.Months > 12 || st.Months > days/4+1 {
		add("months_over", true, "สรุปเดือน %d เดือน แต่เพิ่งเล่นถึงวันที่ %d", st.Months, days)
	}
	if st.Passed > days*MaxPassPerDay+10 {
		add("passes_over", true, "ซ่อมผ่าน %d งานใน %d วัน", st.Passed, days)
	}
	if st.QuizTotal > days*MaxQuizPerDay+10 {
		add("quiz_over", true, "ตอบคำถาม %d ข้อใน %d วัน", st.QuizTotal, days)
	}
	mins := float64(st.PlayTime) / 60
	gain := float64(st.Score - ScoreFreeAllow)
	if gain > mins*HardScorePerMin {
		add("score_vs_time", true, "คะแนน %d แต่เล่นจริง %.0f นาที", st.Score, mins)
	} else if gain > mins*SoftScorePerMin {
		add("score_vs_time_soft", false, "คะแนน %d ในเวลาเล่น %.0f นาที (สูงผิดปกติ)", st.Score, mins)
	}

	// ---- Soft: น่าสงสัย
	if st.ThreeStars > st.Passed+st.Jobs {
		add("three_stars_over", false, "สามดาว %d งาน มากกว่างานที่ทำ", st.ThreeStars)
	}
	if days > 8 && st.PlayTime < days*SoftSecPerDay {
		add("too_fast", false, "เล่นถึงวันที่ %d ในเวลา %d วินาที", days, st.PlayTime)
	}
	if logs != nil && float64(logs.DayEnds) >= LogCoverage*float64(max(days-1, 1)) && days > 2 {
		var missing []string
		for _, u := range st.Unlocks {
			if !logs.Achievements[u.ID] {
				missing = append(missing, u.ID)
			}
		}
		sort.Strings(missing)
		if len(missing) > LogMissingAllow {
			add("ach_not_logged", false, "ความสำเร็จในเซฟที่ไม่เคยส่ง log: %s", strings.Join(missing, ", "))
		}
		if st.QuizRight > logs.QuizRight+QuizMissingAllow {
			add("quiz_not_logged", false, "ตอบถูกในเซฟ %d ข้อ แต่ log มี %d ข้อ", st.QuizRight, logs.QuizRight)
		}
	}
	return fl
}

// HasHard มีธง Hard ไหม
func HasHard(fl []Flag) bool {
	for _, f := range fl {
		if f.Hard {
			return true
		}
	}
	return false
}
