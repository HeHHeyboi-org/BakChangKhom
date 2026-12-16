package crud

import (
	"bak-chang-khom-backend/handler"
	"bak-chang-khom-backend/score"
	"context"
	"encoding/json/v2"
	"errors"
	"fmt"
	"io"
	"net/http"
	"os"
	"time"
	"uuid"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

var limixBody = 2048 * 1_000 // NOTE: 2 MB

type SaveCRUD struct {
	coll   *mongo.Collection
	events *mongo.Collection // [0.9.7] เทียบเซฟกับ log ตอนตรวจโกง (nil = ไม่เทียบ)
	ctx    context.Context
}

func NewSaveData(coll *mongo.Collection, events *mongo.Collection, ctx context.Context) CRUD {
	return SaveCRUD{
		coll:   coll,
		events: events,
		ctx:    ctx,
	}
}

// LogFactsOf [0.9.7] สรุป log ของผู้เล่น 1 คนสำหรับ score.Check (day_end · ความสำเร็จ · ตอบถูก)
func LogFactsOf(events *mongo.Collection, ctx context.Context, playerId string) *score.LogFacts {
	if events == nil {
		return nil
	}
	f := &score.LogFacts{Achievements: map[string]bool{}}
	n, err := events.CountDocuments(ctx, bson.D{{Key: "player_id", Value: playerId}, {Key: "file", Value: "day_end"}})
	if err != nil {
		return nil
	}
	f.DayEnds = int(n)
	var ids []string
	if events.Distinct(ctx, "data.id", bson.D{{Key: "player_id", Value: playerId}, {Key: "file", Value: "achievements"}}).Decode(&ids) == nil {
		for _, id := range ids {
			f.Achievements[id] = true
		}
	}
	n, err = events.CountDocuments(ctx, bson.D{
		{Key: "player_id", Value: playerId}, {Key: "file", Value: "learn_log"},
		{Key: "data.correct", Value: bson.D{{Key: "$in", Value: bson.A{true, "true", "True", 1, "1"}}}},
	})
	if err == nil {
		f.QuizRight = int(n)
	}
	return f
}

func (s SaveCRUD) Register(router *handler.Router) {
	fmt.Println("--- saves Index ---")
	has_error := false
	name, err := s.coll.Indexes().CreateOne(s.ctx, mongo.IndexModel{
		Keys:    bson.D{{Key: "player_id", Value: 1}},
		Options: options.Index().SetUnique(true).SetName("player_id_unique"),
	})
	if err != nil {
		has_error = true
		fmt.Fprintln(os.Stderr, err)
	} else {
		fmt.Println(name)
	}

	if has_error {
		panic("Register Error")
	}
	router.GET("/save/{id}", s.get)
	router.POST("/save/{id}", s.set)
}

func (s SaveCRUD) get(w http.ResponseWriter, req *http.Request) {
	var err error
	id := req.PathValue("id")
	if id == "" {
		msg := "Request Error: expected player id"
		writeErrorResponse(w, http.StatusBadRequest, msg)
		return
	}

	_, err = uuid.Parse(id)
	if err != nil {
		msg := "Invalid uuid: 'id' must be UUID\n"
		writeErrorResponse(w, http.StatusBadRequest, msg)
		return
	}

	result := s.coll.FindOne(s.ctx, bson.D{{Key: "player_id", Value: id}})
	switch err := result.Err(); {
	case errors.Is(err, mongo.ErrNoDocuments):
		msg := "Can't find user data with id " + id
		writeErrorResponse(w, http.StatusNotFound, msg)
		return
	case err != nil:
		msg := "Save Collection Error: " + err.Error()
		writeErrorResponse(w, http.StatusInternalServerError, msg)
		return
	}

	var save Save
	if err := result.Decode(&save); err != nil {
		msg := "Decode save error: " + err.Error()
		writeErrorResponse(w, http.StatusInternalServerError, msg)
		return
	}

	writeRawJSONResponse(w, http.StatusOK, save.Raw)
}

func (s SaveCRUD) set(w http.ResponseWriter, req *http.Request) {
	id := req.PathValue("id")
	if id == "" {
		msg := "Request Error: expected player id"
		writeErrorResponse(w, http.StatusBadRequest, msg)
		return
	}

	req.Body = http.MaxBytesReader(w, req.Body, int64(limixBody))

	data, err := io.ReadAll(req.Body)
	var tooBig *http.MaxBytesError
	switch {
	case errors.As(err, &tooBig):
		msg := "the request's body must not exceed 2 MB"
		writeErrorResponse(w, http.StatusBadRequest, msg)
		return
	case err != nil:
		writeResponse(w, http.StatusBadRequest, "Read body error: "+err.Error())
		return
	}

	raw_save := string(data)
	var save_req SaveReqBody
	if err := json.Unmarshal(data, &save_req); err != nil {
		msg := "JSON Error: " + err.Error()
		writeErrorResponse(w, http.StatusBadRequest, msg)
		return
	}

	_, err = uuid.Parse(id)
	if err != nil {
		msg := "Invalid uuid: 'id' must be UUID\n"
		writeErrorResponse(w, http.StatusBadRequest, msg)
		return
	}

	saved_at, err := time.Parse(time.RFC3339, save_req.SavedAt)
	if err != nil {
		msg := "Parse time error: " + save_req.SavedAt
		writeErrorResponse(w, http.StatusBadRequest, msg)
		return
	}

	save := Save{
		PlayerId: id,
		SearchField: SearchField{
			Version:    save_req.Version,
			Chapter:    (save_req.Time.Shift-1)/4 + 1,
			Day:        (save_req.Time.Shift-1)%4 + 1,
			SaveAt:     saved_at,
			PlayTime:   save_req.Game.PlayTimeSec,
			Ending:     save_req.Game.Ending,
			Money:      save_req.Game.Money,
			Reputation: save_req.Game.Reputation,
			RankLevel:  save_req.Game.RankLevel,
		},
		Raw:      raw_save,
		UpdateAt: time.Now(),
	}
	st := score.FromRaw(data)
	save.SearchField.ApplyScore(st)                                               // [0.9.7] คะแนน + ความสำเร็จ สำหรับแอดมิน/leaderboard
	save.SearchField.ApplyFlags(score.Check(st, LogFactsOf(s.events, s.ctx, id))) // [0.9.7] ตรวจโกง

	options := options.FindOneAndReplace().SetUpsert(true)
	result := s.coll.FindOneAndReplace(s.ctx, bson.D{{Key: "player_id", Value: id}}, save, options)
	if result.Err() != nil && result.Err() != mongo.ErrNoDocuments {
		msg := "Save Collection Error: " + result.Err().Error()
		writeErrorResponse(w, http.StatusInternalServerError, msg)
		return
	}

	writeJSONResponse(w, http.StatusCreated, M{"msg": "ok"})
}

// BackfillScores [0.9.7] คิดคะแนนให้เซฟที่ยังไม่มี (เซฟก่อน 0.9.7) หรือคิดด้วยสูตรเวอร์ชันเก่า · เรียกตอนเปิดเซิร์ฟเวอร์
func BackfillScores(coll *mongo.Collection, events *mongo.Collection, ctx context.Context) (int, error) {
	cur, err := coll.Find(ctx, bson.D{{Key: "search_field.score_v", Value: bson.D{{Key: "$ne", Value: score.Version}}}},
		options.Find().SetProjection(bson.D{{Key: "player_id", Value: 1}, {Key: "raw", Value: 1}}))
	if err != nil {
		return 0, err
	}
	defer cur.Close(ctx)
	n := 0
	for cur.Next(ctx) {
		var s Save
		if err := cur.Decode(&s); err != nil {
			continue
		}
		var f SearchField
		st := score.FromRaw([]byte(s.Raw))
		f.ApplyScore(st)
		f.ApplyFlags(score.Check(st, LogFactsOf(events, ctx, s.PlayerId)))
		_, err := coll.UpdateOne(ctx, bson.D{{Key: "player_id", Value: s.PlayerId}}, bson.D{{Key: "$set", Value: bson.D{
			{Key: "search_field.score", Value: f.Score}, {Key: "search_field.score_v", Value: f.ScoreV},
			{Key: "search_field.achievements", Value: f.Achievements}, {Key: "search_field.passed", Value: f.Passed},
			{Key: "search_field.three_stars", Value: f.ThreeStars}, {Key: "search_field.quiz_right", Value: f.QuizRight},
			{Key: "search_field.quiz_total", Value: f.QuizTotal}, {Key: "search_field.months_reached", Value: f.MonthsReached},
			{Key: "search_field.unlocks", Value: f.Unlocks},
			{Key: "search_field.flags", Value: f.Flags}, {Key: "search_field.flag_hard", Value: f.FlagHard},
		}}})
		if err == nil {
			n++
		}
	}
	return n, cur.Err()
}
