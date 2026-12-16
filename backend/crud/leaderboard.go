package crud

import (
	"bak-chang-khom-backend/handler"
	"context"
	"net/http"
	"sort"
	"strconv"
	"sync"
	"sync/atomic"
	"time"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// [0.9.7] GET /leaderboard?limit=20&me=<player_id> — กระดานคะแนนในเกม (Docs/LEADERBOARD_0_9_7.md)
// ขึ้นกระดาน = มีชื่อเล่น · ไม่ใช่ผู้เยี่ยมชม · ไม่ใช่เครื่อง dev · ยินยอมส่งข้อมูล · มีเซฟ
// คิดอันดับใหม่ทุก leaderboardTTL (กันคนเปิดหน้าพร้อมกันเยอะ ๆ แล้วยิง Mongo ทุกครั้ง)
const (
	leaderboardTTL   = 20 * time.Second
	leaderboardMax   = 50
	leaderboardLimit = 20
)

// boardDirty [0.9.7] แอดมินเปลี่ยนการซ่อน/แสดง → กระดานคิดใหม่ทันที ไม่รอ TTL
var boardDirty atomic.Bool

// InvalidateLeaderboard ให้กระดานคิดใหม่ในคำขอถัดไป
func InvalidateLeaderboard() { boardDirty.Store(true) }

type LeaderRow struct {
	Rank         int    `json:"rank"`
	Nickname     string `json:"nickname"`
	Score        int    `json:"score"`
	Achievements int    `json:"achievements"`
	RankLevel    int    `json:"rank_level"`
	Chapter      int    `json:"chapter"`
	Ending       string `json:"ending"`
	playerId     string
	updateAt     time.Time
}

// Me อันดับของคนที่ขอ (me=player_id) · eligible=false → reason บอกว่าทำไมไม่ขึ้นกระดาน
type LeaderMe struct {
	Eligible bool   `json:"eligible"`
	Reason   string `json:"reason,omitempty"` // no_player · guest · dev · no_nickname · no_save · hidden (แอดมินซ่อน) · review (ระบบพบค่าที่เป็นไปไม่ได้)
	Rank     int    `json:"rank"`
	Nickname string `json:"nickname"`
	Score    int    `json:"score"`
}

type LeaderboardCRUD struct {
	players *mongo.Collection
	saves   *mongo.Collection
	ctx     context.Context

	ttl   time.Duration
	mu    *sync.Mutex
	rows  *[]LeaderRow
	built *time.Time
}

// NewLeaderboard ttlSec < 0 = ใช้ค่าเริ่มต้น (leaderboardTTL) · 0 = คิดใหม่ทุกครั้ง (ใช้ในเทสต์ api_test/leaderboard.hurl)
func NewLeaderboard(players, saves *mongo.Collection, ctx context.Context, ttlSec int) CRUD {
	ttl := leaderboardTTL
	if ttlSec >= 0 {
		ttl = time.Duration(ttlSec) * time.Second
	}
	return LeaderboardCRUD{players: players, saves: saves, ctx: ctx, ttl: ttl, mu: &sync.Mutex{}, rows: &[]LeaderRow{}, built: &time.Time{}}
}

func (l LeaderboardCRUD) Register(router *handler.Router) {
	// เรียงคะแนนใน Mongo ได้เร็ว (กระดานดึงเฉพาะคนที่มีชื่อเล่น แต่ index นี้ช่วยตอนคนเยอะ)
	_, _ = l.saves.Indexes().CreateOne(l.ctx, mongo.IndexModel{
		Keys:    bson.D{{Key: "search_field.score", Value: -1}},
		Options: options.Index().SetName("score_desc"),
	})
	router.GET("/leaderboard", l.get)
}

func (l LeaderboardCRUD) get(w http.ResponseWriter, req *http.Request) {
	limit := leaderboardLimit
	if n, err := strconv.Atoi(req.URL.Query().Get("limit")); err == nil && n > 0 {
		limit = min(n, leaderboardMax)
	}
	rows, err := l.ranked(req.Context())
	if err != nil {
		writeErrorResponse(w, http.StatusInternalServerError, "Leaderboard Error: "+err.Error())
		return
	}
	top := rows[:min(limit, len(rows))]
	out := M{"top": top, "total": len(rows), "updated_at": *l.built}
	if me := req.URL.Query().Get("me"); me != "" {
		out["me"] = l.me(req.Context(), me, rows)
	}
	w.Header().Set("Cache-Control", "public, max-age=15")
	writeJSONResponse(w, http.StatusOK, out)
}

// ranked รายชื่อทุกคนที่ขึ้นกระดาน เรียงแล้ว (ใช้ cache ถ้ายังไม่เกิน TTL)
func (l LeaderboardCRUD) ranked(ctx context.Context) ([]LeaderRow, error) {
	l.mu.Lock()
	defer l.mu.Unlock()
	if l.ttl > 0 && time.Since(*l.built) < l.ttl && !boardDirty.Load() {
		return *l.rows, nil
	}
	ctx, cancel := context.WithTimeout(ctx, 10*time.Second)
	defer cancel()

	names := map[string]string{}
	cur, err := l.players.Find(ctx, bson.D{
		{Key: "nickname", Value: bson.D{{Key: "$type", Value: "string"}}},
		{Key: "guest", Value: false},
		{Key: "dev", Value: bson.D{{Key: "$ne", Value: true}}},
		{Key: "consent", Value: true},
		{Key: "board", Value: bson.D{{Key: "$ne", Value: "hide"}}},
	}, options.Find().SetProjection(bson.D{{Key: "player_id", Value: 1}, {Key: "nickname", Value: 1}, {Key: "board", Value: 1}}))
	if err != nil {
		return nil, err
	}
	var ps []Player
	if err := cur.All(ctx, &ps); err != nil {
		return nil, err
	}
	ids := bson.A{}
	shown := map[string]bool{} // แอดมินกด "แสดง" = ขึ้นกระดานแม้มีธง hard
	for _, p := range ps {
		names[p.PlayerId] = p.Nickname
		shown[p.PlayerId] = p.Board == "show"
		ids = append(ids, p.PlayerId)
	}
	rows := []LeaderRow{}
	if len(ids) > 0 {
		cur, err = l.saves.Find(ctx, bson.D{{Key: "player_id", Value: bson.D{{Key: "$in", Value: ids}}}},
			options.Find().SetProjection(bson.D{{Key: "raw", Value: 0}, {Key: "search_field.unlocks", Value: 0}}))
		if err != nil {
			return nil, err
		}
		var ss []Save
		if err := cur.All(ctx, &ss); err != nil {
			return nil, err
		}
		for _, s := range ss {
			f := s.SearchField
			if f.FlagHard && !shown[s.PlayerId] {
				continue // [0.9.7] ค่าที่เป็นไปไม่ได้ → ไม่ขึ้นกระดานจนกว่าแอดมินตรวจ
			}
			rows = append(rows, LeaderRow{Nickname: names[s.PlayerId], Score: f.Score, Achievements: f.Achievements,
				RankLevel: f.RankLevel, Chapter: f.Chapter, Ending: f.Ending, playerId: s.PlayerId, updateAt: s.UpdateAt})
		}
	}
	// คะแนนมาก่อน · เท่ากัน = ความสำเร็จมากกว่า · ยังเท่า = ใครทำได้ก่อน (เซฟล่าสุดเก่ากว่า)
	sort.SliceStable(rows, func(i, j int) bool {
		a, b := rows[i], rows[j]
		if a.Score != b.Score {
			return a.Score > b.Score
		}
		if a.Achievements != b.Achievements {
			return a.Achievements > b.Achievements
		}
		return a.updateAt.Before(b.updateAt)
	})
	for i := range rows {
		rows[i].Rank = i + 1
	}
	*l.rows = rows
	*l.built = time.Now()
	boardDirty.Store(false)
	return rows, nil
}

func (l LeaderboardCRUD) me(ctx context.Context, id string, rows []LeaderRow) LeaderMe {
	for _, r := range rows {
		if r.playerId == id {
			// อันดับจากกระดานที่ cache ไว้ · คะแนนอ่านจากเซฟล่าสุด (เพิ่งเซฟ = เห็นคะแนนใหม่ทันที)
			me := LeaderMe{Eligible: true, Rank: r.Rank, Nickname: r.Nickname, Score: r.Score}
			var s Save
			if l.saves.FindOne(ctx, bson.D{{Key: "player_id", Value: id}},
				options.FindOne().SetProjection(bson.D{{Key: "search_field.score", Value: 1}})).Decode(&s) == nil {
				me.Score = s.SearchField.Score
			}
			return me
		}
	}
	var p Player
	if l.players.FindOne(ctx, bson.D{{Key: "player_id", Value: id}}).Decode(&p) != nil {
		return LeaderMe{Reason: "no_player"}
	}
	me := LeaderMe{Nickname: p.Nickname}
	var s Save
	hasSave := l.saves.FindOne(ctx, bson.D{{Key: "player_id", Value: id}},
		options.FindOne().SetProjection(bson.D{{Key: "raw", Value: 0}})).Decode(&s) == nil
	if hasSave {
		me.Score = s.SearchField.Score
	}
	switch {
	case p.Board == "hide":
		me.Reason = "hidden"
	case hasSave && s.SearchField.FlagHard && p.Board != "show":
		me.Reason = "review"
	case p.Guest:
		me.Reason = "guest"
	case p.Dev:
		me.Reason = "dev"
	case p.Nickname == "":
		me.Reason = "no_nickname"
	case !hasSave:
		me.Reason = "no_save"
	default:
		me.Reason = "pending" // เพิ่งตั้งชื่อ/เซฟ · รอกระดานคิดใหม่ (ไม่เกิน leaderboardTTL)
	}
	return me
}
