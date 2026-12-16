package crud

import (
	"time"

	"bak-chang-khom-backend/score"
)

type Save struct {
	PlayerId    string      `bson:"player_id" json:"player_id"`
	SearchField SearchField `bson:"search_field" json:"search_field"`
	Raw         string      `bson:"raw" json:"raw"`
	UpdateAt    time.Time   `bson:"update_at" json:"update_at"`
}

type SearchField struct {
	Version    int       `bson:"version" json:"version"`
	Chapter    int       `bson:"chapter" json:"chapter"`
	Day        int       `bson:"day" json:"day"`
	SaveAt     time.Time `bson:"save_at" json:"save_at"`
	PlayTime   int       `bson:"play_time" json:"play_time"`
	Ending     string    `bson:"ending" json:"ending"`
	Money      int       `bson:"money" json:"money"`
	Reputation int       `bson:"reputation" json:"reputation"`
	RankLevel  int       `bson:"rank_level" json:"rank_level"`
	// [0.9.7] คะแนน/ความสำเร็จ คิดจาก raw ตอนรับเซฟ (package score) · score_v = เวอร์ชันสูตร (0 = เซฟเก่ายังไม่ได้คิด)
	Score         int            `bson:"score" json:"score"`
	ScoreV        int            `bson:"score_v" json:"score_v"`
	Achievements  int            `bson:"achievements" json:"achievements"`
	Passed        int            `bson:"passed" json:"passed"`
	ThreeStars    int            `bson:"three_stars" json:"three_stars"`
	QuizRight     int            `bson:"quiz_right" json:"quiz_right"`
	QuizTotal     int            `bson:"quiz_total" json:"quiz_total"`
	MonthsReached int            `bson:"months_reached" json:"months_reached"`
	Unlocks       []score.Unlock `bson:"unlocks" json:"unlocks"`
	// [0.9.7] ตรวจโกง (score.Check) · flag_hard = มีข้อที่เป็นไปไม่ได้ → ไม่ขึ้นกระดาน (เว้นแต่แอดมินกดแสดง)
	Flags    []score.Flag `bson:"flags" json:"flags"`
	FlagHard bool         `bson:"flag_hard" json:"flag_hard"`
}

// ApplyFlags ใส่ผลตรวจโกงลง search_field
func (f *SearchField) ApplyFlags(fl []score.Flag) {
	f.Flags, f.FlagHard = fl, score.HasHard(fl)
}

// ApplyScore ใส่ผลของ score.FromRaw ลง search_field
func (f *SearchField) ApplyScore(st score.Stats) {
	f.Score, f.ScoreV = st.Score, score.Version
	f.Achievements, f.Passed, f.ThreeStars = st.Achievements, st.Passed, st.ThreeStars
	f.QuizRight, f.QuizTotal, f.MonthsReached = st.QuizRight, st.QuizTotal, st.MonthsReached
	f.Unlocks = st.Unlocks
}

// NOTE: Request Struct
type SaveReqBody struct {
	Version int    `json:"version"`
	SavedAt string `json:"saved_at"`
	Game    struct {
		PlayTimeSec int    `json:"playtime_sec"`
		Ending      string `json:"ending"`
		Money       int    `json:"money"`
		Reputation  int    `json:"reputation"`
		RankLevel   int    `json:"rank_level"`
	} `json:"game"`
	Time struct {
		Shift  int `json:"shift"`
		Worked int `json:"worked"`
	} `json:"time"`
}
