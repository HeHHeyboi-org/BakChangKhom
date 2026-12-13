// Package admin หน้าสรุปผลสำหรับอาจารย์/ทีม (0.9.6) — ดู Docs/ADMIN_0_9_6.md
//
//	GET /admin                       หน้าเว็บ (index.html ฝังในไบนารี) · ใส่รหัสแอดมินในหน้าเว็บ
//	GET /admin/api/summary           ภาพรวมทุกคน  (header X-Admin-Key ต้องตรง env ADMIN_KEY)
//	GET /admin/api/player/{id}       เซฟล่าสุด + event ล่าสุด 200 แถวของผู้เล่น 1 คน (id = player_id หรือ user_id)
//
// ADMIN_KEY ว่าง = ปิด API แอดมินทั้งหมด (ตอบ 503) · อ่านอย่างเดียว ไม่เขียนอะไรลง Mongo
package admin

import (
	"context"
	"crypto/subtle"
	_ "embed"
	"encoding/json"
	"net/http"
	"sort"
	"time"

	"bak-chang-khom-backend/handler"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

//go:embed index.html
var indexHTML []byte

// ไม่มีความเคลื่อนไหวเกินนี้ = ถือว่า "เลิกเล่น" (ใช้นับจุดที่ผู้เล่นหยุด)
const idleAfter = 7 * 24 * time.Hour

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
	Consent   bool      `bson:"consent"`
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
	} `bson:"search_field"`
	UpdateAt time.Time `bson:"update_at"`
}

// PlayerRow 1 แถวในตารางหน้าแอดมิน
type PlayerRow struct {
	PlayerId   string    `json:"player_id"`
	UserId     string    `json:"user_id"`
	Guest      bool      `json:"guest"`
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
	Events     int64     `json:"events"`
}

type Summary struct {
	GeneratedAt time.Time        `json:"generated_at"`
	Totals      map[string]int   `json:"totals"`
	Chapters    [13]int          `json:"chapters"` // [1..12] = จำนวนคนที่ยังไม่จบเกมและอยู่บทนั้นตอนนี้ (0 ไม่ใช้)
	StoppedAt   [13]int          `json:"stopped_at"`
	Endings     map[string]int   `json:"endings"`
	Platforms   map[string]int   `json:"platforms"`
	EventFiles  map[string]int64 `json:"event_files"`
	Quiz        map[string]int64 `json:"quiz"` // right · total (จาก events file = learn_log)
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
		Totals:      map[string]int{},
		Endings:     map[string]int{},
		Platforms:   map[string]int{},
		EventFiles:  a.groupCount(ctx, "file", bson.D{}),
		Quiz:        map[string]int64{"right": 0, "total": 0},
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
			PlayerId: p.PlayerId, UserId: p.UserId, Guest: p.Guest, Platform: es.Platform, Version: es.Version,
			FirstSeen: p.FirstSeen, LastSeen: p.LastSeen, Events: es.N,
		}
		if s, ok := saves[p.PlayerId]; ok {
			row.HasSave = true
			row.Chapter, row.Day, row.PlayTime = s.Search.Chapter, s.Search.Day, s.Search.PlayTime
			row.Money, row.Reputation, row.RankLevel, row.Ending = s.Search.Money, s.Search.Reputation, s.Search.RankLevel, s.Search.Ending
			if s.UpdateAt.After(row.LastSeen) {
				row.LastSeen = s.UpdateAt
			}
		}
		row.Idle = row.Ending == "" && !row.LastSeen.IsZero() && now.Sub(row.LastSeen) > idleAfter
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

func writeJSON(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(v)
}
