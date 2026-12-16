// Package score คิดคะแนนรวมจากเซฟของเกม (0.9.7) — ใช้ทั้ง POST /save · หน้าแอดมิน · /leaderboard
//
// สูตรต้องตรงกับเกม Scripts/Core/score_book.gd (ScoreBook) · เปลี่ยนสูตร = เพิ่ม Version
// แล้ว backend จะคิดคะแนนเซฟเก่าใหม่ตอนเปิดเซิร์ฟเวอร์ (main.go BackfillScores)
package score

import (
	"encoding/json"
	"sort"
	"strconv"
)

// Version ของสูตร (เก็บใน search_field.score_v) · 2 = [0.9.7] เพิ่มการตรวจโกง (flags) → เซฟเก่าถูกตรวจใหม่ตอนเปิดเซิร์ฟเวอร์
const Version = 2

// น้ำหนักคะแนน (Docs/LEADERBOARD_0_9_7.md)
const (
	PerAchievement = 50  // ความสำเร็จ 1 ใบ
	PerPass        = 10  // งานซ่อมผ่าน 1 งาน (part_clears)
	PerThreeStar   = 15  // งานสามดาว
	PerQuizRight   = 5   // ตอบคำถามสอบช่างถูก
	PerMonthGoal   = 40  // เดือนที่ทำกำไรถึงเป้า
	PerRank        = 100 // ยศ 1 ขั้น
	EndingBonus    = 300 // จบเกม (ไม่นับฉากจบร้านปิด failure)
)

// Unlock ความสำเร็จ 1 ใบ · Month/Day = วันในเกมที่ได้ (0 = ไม่รู้)
type Unlock struct {
	ID    string `json:"id" bson:"id"`
	Month int    `json:"month" bson:"month"`
	Day   int    `json:"day" bson:"day"`
}

// Stats ตัวเลขที่ใช้คิดคะแนน + คะแนนรวม
type Stats struct {
	Score         int      `json:"score"`
	Achievements  int      `json:"achievements"`
	Passed        int      `json:"passed"`
	ThreeStars    int      `json:"three_stars"`
	QuizRight     int      `json:"quiz_right"`
	QuizTotal     int      `json:"quiz_total"`
	MonthsReached int      `json:"months_reached"`
	RankLevel     int      `json:"rank_level"`
	Ending        string   `json:"ending"`
	Unlocks       []Unlock `json:"unlocks"`
	// [0.9.7] ใช้ตรวจโกง (check.go) — ไม่เข้าสูตรคะแนน
	Shift    int  `json:"shift"`     // วันเปิดร้านที่ (time.shift)
	PlayTime int  `json:"play_time"` // วินาที (game.playtime_sec)
	Jobs     int  `json:"jobs"`      // งานที่ทำ (game.satisfaction)
	Months   int  `json:"months"`    // สรุปเดือนแล้วกี่เดือน (game.month_results)
	Negative bool `json:"negative"`  // มีจำนวนติดลบ (part_clears · three_stars)
}

// FromRaw อ่านเซฟ (JSON ที่เกมส่งมา) · อ่านไม่ได้ = Stats ว่าง (คะแนน 0) ไม่ error
func FromRaw(raw []byte) Stats {
	var d struct {
		Game map[string]any `json:"game"`
		Time map[string]any `json:"time"`
	}
	st := Stats{Unlocks: []Unlock{}}
	if json.Unmarshal(raw, &d) != nil || d.Game == nil {
		return st
	}
	g := d.Game
	if m, ok := g["achievements"].(map[string]any); ok {
		for id, v := range m {
			u := Unlock{ID: id}
			if w, ok := v.(map[string]any); ok {
				u.Month, u.Day = toInt(w["month"]), toInt(w["day"])
			}
			st.Unlocks = append(st.Unlocks, u)
		}
		sort.Slice(st.Unlocks, func(i, j int) bool { return st.Unlocks[i].ID < st.Unlocks[j].ID })
	}
	st.Achievements = len(st.Unlocks)
	st.Passed = sumMap(g["part_clears"])
	st.ThreeStars = sumMap(g["three_stars"])
	st.Negative = hasNegative(g["part_clears"]) || hasNegative(g["three_stars"])
	st.Shift = toInt(d.Time["shift"])
	st.PlayTime = toInt(g["playtime_sec"])
	if rows, ok := g["satisfaction"].([]any); ok {
		st.Jobs = len(rows)
	}
	if rows, ok := g["learn_log"].([]any); ok {
		for _, r := range rows {
			if row, ok := r.(map[string]any); ok {
				st.QuizTotal++
				if toBool(row["correct"]) {
					st.QuizRight++
				}
			}
		}
	}
	if rows, ok := g["month_results"].([]any); ok {
		st.Months = len(rows)
		for _, r := range rows {
			if row, ok := r.(map[string]any); ok && toBool(row["reached"]) {
				st.MonthsReached++
			}
		}
	}
	st.RankLevel = toInt(g["rank_level"])
	st.Ending, _ = g["ending"].(string)
	st.Score = Compute(st)
	return st
}

// Compute คะแนนรวมจากตัวเลขใน Stats
func Compute(st Stats) int {
	s := st.Achievements*PerAchievement + st.Passed*PerPass + st.ThreeStars*PerThreeStar +
		st.QuizRight*PerQuizRight + st.MonthsReached*PerMonthGoal + st.RankLevel*PerRank
	if st.Ending != "" && st.Ending != "failure" {
		s += EndingBonus
	}
	if s < 0 {
		return 0
	}
	return s
}

func sumMap(v any) int {
	m, ok := v.(map[string]any)
	if !ok {
		return 0
	}
	n := 0
	for _, x := range m {
		if k := toInt(x); k > 0 {
			n += k
		}
	}
	return n
}

func hasNegative(v any) bool {
	if m, ok := v.(map[string]any); ok {
		for _, x := range m {
			if toInt(x) < 0 {
				return true
			}
		}
	}
	return false
}

// toInt เกม (Godot JSON) อาจส่งเลขเป็น 3 หรือ 3.0 หรือสตริง
func toInt(v any) int {
	switch x := v.(type) {
	case float64:
		return int(x)
	case string:
		n, _ := strconv.Atoi(x)
		return n
	case bool:
		if x {
			return 1
		}
	}
	return 0
}

func toBool(v any) bool {
	switch x := v.(type) {
	case bool:
		return x
	case float64:
		return x != 0
	case string:
		return x == "true" || x == "True" || x == "1"
	}
	return false
}
