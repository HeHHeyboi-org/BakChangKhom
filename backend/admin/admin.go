// Package admin หน้าสรุปผลสำหรับอาจารย์/ทีม (0.9.6) — ดู Docs/ADMIN_0_9_6.md
//
//	GET /admin                       หน้าเว็บ (index.html ฝังในไบนารี) · ใส่รหัสแอดมินในหน้าเว็บ
//	GET /admin/api/summary           ภาพรวมทุกคน  (header X-Admin-Key ต้องตรง env ADMIN_KEY)
//	GET /admin/api/player/{id}       เซฟล่าสุด + event ล่าสุด 200 แถวของผู้เล่น 1 คน (id = player_id หรือ user_id)
//	POST /admin/api/player/{id}/board  [0.9.7] {"mode": "hide"|"show"|"auto", "note": "..."} ซ่อน/แสดงบนกระดานคะแนน
//
// ADMIN_KEY ว่าง = ปิด API แอดมินทั้งหมด (ตอบ 503) · เขียนลง Mongo เฉพาะ /board (ฟิลด์ board · board_note ของ players)
package admin

import (
	"context"
	"crypto/subtle"
	_ "embed"
	"encoding/json"
	"net/http"
	"sort"
	"time"

	"bak-chang-khom-backend/crud"
	"bak-chang-khom-backend/handler"
	"bak-chang-khom-backend/score"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

//go:embed index.html
var indexHTML []byte

// [0.9.7] รายชื่อความสำเร็จ (id · ชื่อ · หมวด) อยู่ที่ backend/score/achievements.json (ใช้ตรวจโกงด้วย)
var achievementsJSON = score.AchievementsJSON

// ไม่มีความเคลื่อนไหวเกินนี้ = ถือว่า "เลิกเล่น" (ใช้นับจุดที่ผู้เล่นหยุด)
const idleAfter = 7 * 24 * time.Hour

// [0.9.8] ping ล่าสุด (POST /heartbeat ทุก 60 วิ) ภายในเวลานี้ = "ออนไลน์ตอนนี้"
const OnlineWindow = 150 * time.Second

type Admin struct {
	db  *mongo.Database
	key string
}

func Register(router *handler.Router, db *mongo.Database, key string) {
	a := Admin{db: db, key: key}
	router.GET("/admin", a.page)
	router.GET("/admin/", a.page)
	router.GET("/admin/api/summary", a.guard(a.summary))
	router.GET("/admin/api/player/{id}", a.guard(a.player))
	router.POST("/admin/api/player/{id}/board", a.guard(a.board))
	router.GET("/admin/achievements.json", func(w http.ResponseWriter, _ *http.Request) {
		w.Header().Set("Content-Type", "application/json; charset=utf-8")
		_, _ = w.Write(achievementsJSON)
	})
}

func (a Admin) page(w http.ResponseWriter, _ *http.Request) {
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	w.Header().Set("Cache-Control", "no-store")
	_, _ = w.Write(indexHTML)
}

func (a Admin) guard(next http.HandlerFunc) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		if a.key == "" {
			writeJSON(w, http.StatusServiceUnavailable, map[string]string{"error": "ยังไม่ได้ตั้ง ADMIN_KEY บนเซิร์ฟเวอร์"})
			return
		}
		got := r.Header.Get("X-Admin-Key")
		if subtle.ConstantTimeCompare([]byte(got), []byte(a.key)) != 1 {
			writeJSON(w, http.StatusUnauthorized, map[string]string{"error": "รหัสแอดมินไม่ถูกต้อง"})
			return
		}
		w.Header().Set("Cache-Control", "no-store")
		next(w, r)
	}
}

// ---------------------------------------------------------------- ข้อมูลจาก Mongo

type playerDoc struct {
	PlayerId  string    `bson:"player_id"`
	UserId    string    `bson:"user_id,omitempty"` // /register เก็บตั้งแต่ 13 ธ.ค. (Docs/LOGIN_0_9_6.md ข้อ 3) · ผู้เล่นเก่า / เกมเวอร์ชันเก่า = ""
	Guest     bool      `bson:"guest"`
	FirstSeen time.Time `bson:"first_seen"`
	LastSeen  time.Time `bson:"last_seen"`
	LastPing  time.Time `bson:"last_ping,omitempty"` // [0.9.8] heartbeat ล่าสุด
	Consent   bool      `bson:"consent"`
	Nickname  string    `bson:"nickname,omitempty"` // [0.9.7] ชื่อบน leaderboard
	Dev       bool      `bson:"dev"`
	Board     string    `bson:"board,omitempty"` // [0.9.7] "" อัตโนมัติ · hide · show
	BoardNote string    `bson:"board_note,omitempty"`
}

// สรุป event ต่อผู้เล่น: จำนวน · platform/version ล่าสุด (backend เก็บ platform/version ไว้ที่ event)
type eventStat struct {
	N        int64
	Platform string
	Version  string
}

type saveDoc struct {
	PlayerId string `bson:"player_id"`
	Search   struct {
		Version    int       `bson:"version"`
		Chapter    int       `bson:"chapter"`
		Day        int       `bson:"day"`
		SaveAt     time.Time `bson:"save_at"`
		PlayTime   int       `bson:"play_time"`
		Ending     string    `bson:"ending"`
		Money      int       `bson:"money"`
		Reputation int       `bson:"reputation"`
		RankLevel  int       `bson:"rank_level"`
		// [0.9.7] คิดจาก raw ตอนรับเซฟ (package score)
		Score         int            `bson:"score"`
		Achievements  int            `bson:"achievements"`
		Passed        int            `bson:"passed"`
		ThreeStars    int            `bson:"three_stars"`
		QuizRight     int            `bson:"quiz_right"`
		QuizTotal     int            `bson:"quiz_total"`
		MonthsReached int            `bson:"months_reached"`
		Unlocks       []score.Unlock `bson:"unlocks"`
		Flags         []score.Flag   `bson:"flags"` // [0.9.7] ตรวจโกง
		FlagHard      bool           `bson:"flag_hard"`
	} `bson:"search_field"`
	UpdateAt time.Time `bson:"update_at"`
}

// PlayerRow 1 แถวในตารางหน้าแอดมิน
type PlayerRow struct {
	PlayerId   string    `json:"player_id"`
	UserId     string    `json:"user_id"`
	Nickname   string    `json:"nickname"`
	Guest      bool      `json:"guest"`
	Dev        bool      `json:"dev"`
	Platform   string    `json:"platform"`
	Version    string    `json:"version"`
	FirstSeen  time.Time `json:"first_seen"`
	LastSeen   time.Time `json:"last_seen"`
	HasSave    bool      `json:"has_save"`
	Chapter    int       `json:"chapter"`
	Day        int       `json:"day"`
	PlayTime   int       `json:"play_time"`
	Money      int       `json:"money"`
	Reputation int       `json:"reputation"`
	RankLevel  int       `json:"rank_level"`
	Ending     string    `json:"ending"`
	Idle       bool      `json:"idle"` // ไม่มีความเคลื่อนไหวเกิน 7 วัน และยังไม่จบเกม
	Online     bool      `json:"online"` // [0.9.8] เปิดเกมอยู่ตอนนี้ (heartbeat ภายใน OnlineWindow)
	LastPing   time.Time `json:"last_ping"`
	Events     int64     `json:"events"`
	// [0.9.7] คะแนน + ความสำเร็จ
	Score         int `json:"score"`
	Achievements  int `json:"achievements"`
	Passed        int `json:"passed"`
	ThreeStars    int `json:"three_stars"`
	QuizRight     int `json:"quiz_right"`
	QuizTotal     int `json:"quiz_total"`
	MonthsReached int `json:"months_reached"`
	// [0.9.7] ตรวจโกง + การขึ้นกระดาน
	Flags     []score.Flag `json:"flags"`
	FlagHard  bool         `json:"flag_hard"`
	Board     string       `json:"board"`
	BoardNote string       `json:"board_note"`
	OnBoard   bool         `json:"on_board"` // ขึ้นกระดานจริงไหม (ชื่อเล่น · ไม่ใช่ผู้เยี่ยมชม/dev · ยินยอม · มีเซฟ · ไม่ถูกซ่อน)
}

type Summary struct {
	GeneratedAt time.Time        `json:"generated_at"`
	Totals      map[string]int   `json:"totals"`
	Chapters    [13]int          `json:"chapters"` // [1..12] = จำนวนคนที่ยังไม่จบเกมและอยู่บทนั้นตอนนี้ (0 ไม่ใช้)
	StoppedAt   [13]int          `json:"stopped_at"`
	Endings     map[string]int   `json:"endings"`
	Platforms   map[string]int   `json:"platforms"`
	EventFiles  map[string]int64 `json:"event_files"`
	Quiz        map[string]int64 `json:"quiz"`       // right · total (จาก events file = learn_log)
	AchCounts   map[string]int   `json:"ach_counts"` // [0.9.7] id ความสำเร็จ → จำนวนคนที่ได้
	AchTotal    int              `json:"ach_total"`  // [0.9.7] จำนวนความสำเร็จทั้งหมดในเกม
	Players     []PlayerRow      `json:"players"`
}

func (a Admin) summary(w http.ResponseWriter, r *http.Request) {
	ctx, cancel := context.WithTimeout(r.Context(), 12*time.Second)
	defer cancel()

	var players []playerDoc
	if cur, err := a.db.Collection("players").Find(ctx, bson.D{}); err == nil {
		_ = cur.All(ctx, &players)
	} else {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": err.Error()})
		return
	}
	saves := map[string]saveDoc{}
	opt := options.Find().SetProjection(bson.D{{Key: "raw", Value: 0}}) // ไม่ดึงเซฟทั้งก้อน (ใหญ่)
	if cur, err := a.db.Collection("saves").Find(ctx, bson.D{}, opt); err == nil {
		var list []saveDoc
		_ = cur.All(ctx, &list)
		for _, s := range list {
			saves[s.PlayerId] = s
		}
	}
	evStats := a.eventStats(ctx)
	sum := Summary{
		GeneratedAt: time.Now(),
		Totals:      map[string]int{"online": 0},
		Endings:     map[string]int{},
		Platforms:   map[string]int{},
		EventFiles:  a.groupCount(ctx, "file", bson.D{}),
		Quiz:        map[string]int64{"right": 0, "total": 0},
		AchCounts:   map[string]int{},
		AchTotal:    achTotal(),
		Players:     []PlayerRow{},
	}
	sum.Quiz["total"] = sum.EventFiles["learn_log"]
	if sum.Quiz["total"] > 0 {
		// learn_log.csv มีคอลัมน์ correct (true/false) → เก็บใน data.correct (ค่าจาก CSV อาจเป็นสตริง)
		n, _ := a.db.Collection("events").CountDocuments(ctx, bson.D{
			{Key: "file", Value: "learn_log"},
			{Key: "data.correct", Value: bson.D{{Key: "$in", Value: bson.A{true, "true", "True", 1, "1"}}}},
		})
		sum.Quiz["right"] = n
	}
	seen := map[string]bool{}
	now := time.Now()
	add := func(p playerDoc) {
		es := evStats[p.PlayerId]
		row := PlayerRow{
			PlayerId: p.PlayerId, UserId: p.UserId, Nickname: p.Nickname, Guest: p.Guest, Dev: p.Dev, Platform: es.Platform, Version: es.Version,
			Board: p.Board, BoardNote: p.BoardNote, Flags: []score.Flag{},
			FirstSeen: p.FirstSeen, LastSeen: p.LastSeen, Events: es.N,
		}
		if s, ok := saves[p.PlayerId]; ok {
			row.HasSave = true
			row.Chapter, row.Day, row.PlayTime = s.Search.Chapter, s.Search.Day, s.Search.PlayTime
			row.Money, row.Reputation, row.RankLevel, row.Ending = s.Search.Money, s.Search.Reputation, s.Search.RankLevel, s.Search.Ending
			row.Score, row.Achievements, row.Passed, row.ThreeStars = s.Search.Score, s.Search.Achievements, s.Search.Passed, s.Search.ThreeStars
			row.QuizRight, row.QuizTotal, row.MonthsReached = s.Search.QuizRight, s.Search.QuizTotal, s.Search.MonthsReached
			for _, u := range s.Search.Unlocks {
				sum.AchCounts[u.ID]++
			}
			if s.Search.Flags != nil {
				row.Flags = s.Search.Flags
			}
			row.FlagHard = s.Search.FlagHard
			if s.UpdateAt.After(row.LastSeen) {
				row.LastSeen = s.UpdateAt
			}
		}
		row.Idle = row.Ending == "" && !row.LastSeen.IsZero() && now.Sub(row.LastSeen) > idleAfter
		row.LastPing = p.LastPing
		row.Online = !p.LastPing.IsZero() && now.Sub(p.LastPing) <= OnlineWindow
		row.OnBoard = row.HasSave && row.Nickname != "" && !row.Guest && !row.Dev && p.Consent && row.Board != "hide" && (!row.FlagHard || row.Board == "show")
		sum.Players = append(sum.Players, row)
	}
	for _, p := range players {
		seen[p.PlayerId] = true
		add(p)
	}
	for id, s := range saves { // มีเซฟแต่ไม่ได้ /register (เวอร์ชันเก่า)
		if !seen[id] {
			add(playerDoc{PlayerId: id, LastSeen: s.UpdateAt, FirstSeen: s.UpdateAt})
		}
	}
	sort.Slice(sum.Players, func(i, j int) bool { return sum.Players[i].LastSeen.After(sum.Players[j].LastSeen) })

	t := sum.Totals
	for _, p := range sum.Players {
		t["players"]++
		if p.Guest {
			t["guests"]++
		}
		if p.HasSave {
			t["with_save"]++
		}
		if p.Ending != "" {
			t["finished"]++
			sum.Endings[p.Ending]++
		}
		if !p.LastSeen.IsZero() && now.Sub(p.LastSeen) <= idleAfter {
			t["active_7d"]++
		}
		if p.Idle {
			t["stopped"]++
		}
		if p.Online {
			t["online"]++
		}
		if p.Platform != "" {
			sum.Platforms[p.Platform]++
		}
		if p.Ending == "" && p.Chapter >= 1 && p.Chapter <= 12 {
			sum.Chapters[p.Chapter]++
			if p.Idle {
				sum.StoppedAt[p.Chapter]++
			}
		}
		t["play_time"] += p.PlayTime
		t["score_sum"] += p.Score
		if len(p.Flags) > 0 {
			t["flagged"]++
		}
		if p.FlagHard {
			t["flag_hard"]++
		}
		if p.Board == "hide" {
			t["hidden"]++
		}
		if p.OnBoard {
			t["on_board"]++
		}
		if p.Nickname != "" {
			t["with_nickname"]++
		}
	}
	writeJSON(w, http.StatusOK, sum)
}

// eventStats ต่อผู้เล่น: จำนวน event + platform/version ของ event ล่าสุด
func (a Admin) eventStats(ctx context.Context) map[string]eventStat {
	out := map[string]eventStat{}
	pipe := mongo.Pipeline{
		{{Key: "$sort", Value: bson.D{{Key: "timestamp", Value: 1}}}},
		{{Key: "$group", Value: bson.D{
			{Key: "_id", Value: "$player_id"},
			{Key: "n", Value: bson.D{{Key: "$sum", Value: 1}}},
			{Key: "platform", Value: bson.D{{Key: "$last", Value: "$platform"}}},
			{Key: "version", Value: bson.D{{Key: "$last", Value: "$version"}}},
		}}},
	}
	cur, err := a.db.Collection("events").Aggregate(ctx, pipe)
	if err != nil {
		return out
	}
	var rows []struct {
		ID       string `bson:"_id"`
		N        int64  `bson:"n"`
		Platform string `bson:"platform"`
		Version  string `bson:"version"`
	}
	if cur.All(ctx, &rows) != nil {
		return out
	}
	for _, r := range rows {
		out[r.ID] = eventStat{N: r.N, Platform: r.Platform, Version: r.Version}
	}
	return out
}

// groupCount นับเอกสารใน events แยกตามฟิลด์ (ไม่มี collection/ว่าง = map ว่าง)
func (a Admin) groupCount(ctx context.Context, field string, match bson.D) map[string]int64 {
	out := map[string]int64{}
	pipe := mongo.Pipeline{
		{{Key: "$match", Value: match}},
		{{Key: "$group", Value: bson.D{{Key: "_id", Value: "$" + field}, {Key: "n", Value: bson.D{{Key: "$sum", Value: 1}}}}}},
	}
	cur, err := a.db.Collection("events").Aggregate(ctx, pipe)
	if err != nil {
		return out
	}
	var rows []struct {
		ID any   `bson:"_id"`
		N  int64 `bson:"n"`
	}
	if cur.All(ctx, &rows) != nil {
		return out
	}
	for _, r := range rows {
		if s, ok := r.ID.(string); ok {
			out[s] = r.N
		}
	}
	return out
}

func (a Admin) player(w http.ResponseWriter, r *http.Request) {
	ctx, cancel := context.WithTimeout(r.Context(), 12*time.Second)
	defer cancel()
	id := r.PathValue("id")
	var p bson.M
	err := a.db.Collection("players").FindOne(ctx, bson.D{{Key: "$or", Value: bson.A{
		bson.D{{Key: "player_id", Value: id}}, bson.D{{Key: "user_id", Value: id}},
	}}}).Decode(&p)
	if err == nil {
		if pid, ok := p["player_id"].(string); ok {
			id = pid
		}
	}
	out := map[string]any{"player_id": id, "player": p}
	var s bson.M
	if a.db.Collection("saves").FindOne(ctx, bson.D{{Key: "player_id", Value: id}}).Decode(&s) == nil {
		if raw, ok := s["raw"].(string); ok {
			var parsed any
			if json.Unmarshal([]byte(raw), &parsed) == nil {
				out["save"] = parsed
			}
		}
		out["save_meta"] = s["search_field"]
		if raw, ok := s["raw"].(string); ok {
			st := score.FromRaw([]byte(raw)) // [0.9.7] คะแนนแยกส่วน + ความสำเร็จรายใบ (วันในเกม)
			out["score"] = st
			out["flags"] = score.Check(st, crud.LogFactsOf(a.db.Collection("events"), ctx, id)) // ตรวจสดตอนเปิดดู (log ล่าสุด)
		}
	}
	opt := options.Find().SetSort(bson.D{{Key: "timestamp", Value: -1}}).SetLimit(200)
	if cur, err := a.db.Collection("events").Find(ctx, bson.D{{Key: "player_id", Value: id}}, opt); err == nil {
		var evs []bson.M
		_ = cur.All(ctx, &evs)
		out["events"] = evs
	}
	if p == nil && out["save"] == nil {
		writeJSON(w, http.StatusNotFound, map[string]string{"error": "ไม่พบผู้เล่น " + id})
		return
	}
	writeJSON(w, http.StatusOK, out)
}

// board [0.9.7] แอดมินซ่อน/แสดงผู้เล่นบนกระดานคะแนน · mode auto = ให้ระบบตัดสินจากธง
func (a Admin) board(w http.ResponseWriter, r *http.Request) {
	ctx, cancel := context.WithTimeout(r.Context(), 8*time.Second)
	defer cancel()
	var body struct {
		Mode string `json:"mode"`
		Note string `json:"note"`
	}
	if json.NewDecoder(http.MaxBytesReader(w, r.Body, 2048)).Decode(&body) != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "JSON ไม่ถูกต้อง"})
		return
	}
	var set bson.D
	switch body.Mode {
	case "hide", "show":
		set = bson.D{{Key: "$set", Value: bson.D{{Key: "board", Value: body.Mode}, {Key: "board_note", Value: body.Note}, {Key: "board_at", Value: time.Now()}}}}
	case "auto":
		set = bson.D{{Key: "$unset", Value: bson.D{{Key: "board", Value: ""}, {Key: "board_note", Value: ""}}}, {Key: "$set", Value: bson.D{{Key: "board_at", Value: time.Now()}}}}
	default:
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "mode ต้องเป็น hide · show · auto"})
		return
	}
	res, err := a.db.Collection("players").UpdateOne(ctx, bson.D{{Key: "player_id", Value: r.PathValue("id")}}, set)
	if err != nil {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": err.Error()})
		return
	}
	if res.MatchedCount == 0 {
		writeJSON(w, http.StatusNotFound, map[string]string{"error": "ไม่พบผู้เล่น (ต้อง /register แล้ว)"})
		return
	}
	crud.InvalidateLeaderboard()
	writeJSON(w, http.StatusOK, map[string]string{"msg": "ok", "mode": body.Mode})
}

// achTotal จำนวนความสำเร็จใน achievements.json
func achTotal() int {
	return len(score.KnownAchievements)
}

func writeJSON(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(v)
}
