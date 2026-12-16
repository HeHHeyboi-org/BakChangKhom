package score

import (
	"fmt"
	"strings"
	"testing"
)

// เซฟตัวอย่างเดียวกับเกม Test/leaderboard_test.gd (คะแนนต้องได้ 945 เท่ากัน)
const sample = `{"version":11,"time":{"shift":18},"game":{"playtime_sec":5520,"satisfaction":[5,5,5,5,5,5,5,5,5,5,5,5],
 "achievements":{"A01":{"month":1,"day":1},"C01":{"month":3,"day":2},"B01":{"month":2,"day":4}},
 "part_clears":{"part_ram":4,"part_desktop":3.0,"part_gpu":2,"part_bench":1},
 "three_stars":{"1":3,"2":1},
 "learn_log":[{"correct":true},{"correct":"true"},{"correct":false},{"correct":1}],
 "month_results":[{"reached":true},{"reached":true},{"reached":false},{"reached":true}],
 "rank_level":2,"ending":"stay"}}`

func TestFromRaw(t *testing.T) {
	st := FromRaw([]byte(sample))
	// 3*50 + 10*10 + 4*15 + 3*5 + 3*40 + 2*100 + 300 = 150+100+60+15+120+200+300 = 945
	if st.Achievements != 3 || st.Passed != 10 || st.ThreeStars != 4 || st.QuizRight != 3 || st.QuizTotal != 4 || st.MonthsReached != 3 || st.RankLevel != 2 {
		t.Fatalf("stats ผิด: %+v", st)
	}
	if st.Score != 945 {
		t.Fatalf("score = %d ต้องได้ 945", st.Score)
	}
	if st.Unlocks[0].ID != "A01" || st.Unlocks[2].ID != "C01" || st.Unlocks[2].Month != 3 {
		t.Fatalf("unlocks ไม่เรียง/ไม่มีวันที่: %+v", st.Unlocks)
	}
}

func TestFailureNoBonus(t *testing.T) {
	st := FromRaw([]byte(`{"game":{"ending":"failure","rank_level":1}}`))
	if st.Score != 100 {
		t.Fatalf("failure ไม่ควรได้โบนัสจบ: %d", st.Score)
	}
}

func TestBadRaw(t *testing.T) {
	if st := FromRaw([]byte(`not json`)); st.Score != 0 || st.Unlocks == nil {
		t.Fatalf("เซฟเสียต้องได้ 0: %+v", st)
	}
}

func codes(fl []Flag) string {
	s := ""
	for _, f := range fl {
		s += f.Code + " "
	}
	return s
}

func has(fl []Flag, code string) bool {
	for _, f := range fl {
		if f.Code == code {
			return true
		}
	}
	return false
}

// [0.9.7] เซฟปกติต้องไม่มีธง
func TestCheckClean(t *testing.T) {
	fl := Check(FromRaw([]byte(sample)), &LogFacts{DayEnds: 17, Achievements: map[string]bool{"A01": true, "B01": true, "C01": true}, QuizRight: 3})
	if len(fl) != 0 {
		t.Fatalf("เซฟปกติโดนธง: %s", codes(fl))
	}
	if fl := Check(FromRaw([]byte(sample)), nil); len(fl) != 0 {
		t.Fatalf("ไม่มี log ก็ต้องไม่มีธง: %s", codes(fl))
	}
}

func TestCheckHard(t *testing.T) {
	cases := map[string]string{
		"unknown_achievement":   `{"time":{"shift":10},"game":{"playtime_sec":3600,"achievements":{"Z99":{}}}}`,
		"rank_out_of_range":     `{"time":{"shift":10},"game":{"playtime_sec":3600,"rank_level":9}}`,
		"negative_value":        `{"time":{"shift":10},"game":{"playtime_sec":3600,"part_clears":{"part_ram":-5}}}`,
		"months_over":           `{"time":{"shift":3},"game":{"playtime_sec":3600,"month_results":[{},{},{},{},{}]}}`,
		"passes_over":           `{"time":{"shift":2},"game":{"playtime_sec":36000,"part_clears":{"part_ram":500}}}`,
		"quiz_over":             `{"time":{"shift":1},"game":{"playtime_sec":36000,"learn_log":[` + strings.Repeat(`{"correct":false},`, 60) + `{"correct":false}]}}`,
		"score_vs_time":         `{"time":{"shift":40},"game":{"playtime_sec":60,"rank_level":4,"ending":"stay","achievements":{"A01":{},"A02":{},"A03":{},"A04":{}}}}`,
		"too_many_achievements": `{"time":{"shift":48},"game":{"playtime_sec":99999,"achievements":{` + manyAch(48) + `}}}`,
	}
	for code, raw := range cases {
		fl := Check(FromRaw([]byte(raw)), nil)
		if !has(fl, code) || !HasHard(fl) {
			t.Errorf("%s: ต้องโดนธง hard · ได้ %s", code, codes(fl))
		}
	}
}

func TestCheckSoft(t *testing.T) {
	// คะแนนสูงในเวลาน้อย (แต่ยังไม่ถึงขั้นเป็นไปไม่ได้)
	fl := Check(FromRaw([]byte(`{"time":{"shift":12},"game":{"playtime_sec":600,"rank_level":4,"achievements":{"A01":{},"A02":{}}}}`)), nil)
	if !has(fl, "score_vs_time_soft") || HasHard(fl) {
		t.Errorf("score_vs_time_soft: %s", codes(fl))
	}
	// ความสำเร็จไม่มี log ทั้งที่ log ครบ
	raw := `{"time":{"shift":20},"game":{"playtime_sec":20000,"achievements":{"A01":{},"A02":{},"A03":{},"A04":{},"A05":{}},"learn_log":[{"correct":true},{"correct":true},{"correct":true},{"correct":true},{"correct":true},{"correct":true},{"correct":true},{"correct":true}]}}`
	fl = Check(FromRaw([]byte(raw)), &LogFacts{DayEnds: 19, Achievements: map[string]bool{"A01": true}, QuizRight: 1})
	if !has(fl, "ach_not_logged") || !has(fl, "quiz_not_logged") || HasHard(fl) {
		t.Errorf("not_logged: %s", codes(fl))
	}
	// log ไม่ครบ (เล่นก่อนมีระบบส่ง log) → ไม่เทียบ
	fl = Check(FromRaw([]byte(raw)), &LogFacts{DayEnds: 3, Achievements: map[string]bool{}})
	if has(fl, "ach_not_logged") {
		t.Errorf("log ไม่ครบไม่ควรเทียบ: %s", codes(fl))
	}
	// เล่นเร็วผิดปกติ
	fl = Check(FromRaw([]byte(`{"time":{"shift":30},"game":{"playtime_sec":120}}`)), nil)
	if !has(fl, "too_fast") {
		t.Errorf("too_fast: %s", codes(fl))
	}
}

func manyAch(n int) string {
	ids := []string{}
	for id := range KnownAchievements {
		ids = append(ids, `"`+id+`":{}`)
	}
	for i := len(ids); i < n; i++ {
		ids = append(ids, fmt.Sprintf(`"X%02d":{}`, i))
	}
	return strings.Join(ids, ",")
}
