package crud

import (
	"bak-chang-khom-backend/handler"
	"context"
	"encoding/json/v2"
	"errors"
	"fmt"
	"io"
	"net/http"
	"os"
	"strings"
	"time"
	"unicode/utf8"
	"uuid"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

const limitRegisterBody = 4 * 1024 // NOTE: 4 KB (body มีไม่กี่ฟิลด์)

// NOTE: ความยาว user_id (นับตัวอักษร ไม่ใช่ byte เพราะรหัสเป็นภาษาไทยได้) · ตรงกับ PlayerProfile.ID_MIN / ID_MAX ในเกม
const (
	userIdMin = 2
	userIdMax = 20
)

type PlayerCRUD struct {
	coll *mongo.Collection
	ctx  context.Context
}

func NewPlayerData(coll *mongo.Collection, ctx context.Context) CRUD {
	return PlayerCRUD{
		coll: coll,
		ctx:  ctx,
	}
}

func (p PlayerCRUD) Register(router *handler.Router) {
	fmt.Println("--- players Index ---")
	name, err := p.coll.Indexes().CreateOne(p.ctx, mongo.IndexModel{
		Keys:    bson.D{{Key: "player_id", Value: 1}},
		Options: options.Index().SetUnique(true).SetName("player_id_unique"),
	})
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		panic("Register Error")
	}
	fmt.Println(name)

	// [0.9.6] user_id ห้ามซ้ำ · partial = นับเฉพาะเอกสารที่มี user_id (เอกสารเก่าไม่มีฟิลด์นี้)
	name, err = p.coll.Indexes().CreateOne(p.ctx, mongo.IndexModel{
		Keys: bson.D{{Key: "user_id", Value: 1}},
		Options: options.Index().SetUnique(true).SetName("user_id_unique").
			SetPartialFilterExpression(bson.D{{Key: "user_id", Value: bson.D{{Key: "$type", Value: "string"}}}}),
	})
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		panic("Register Error")
	}
	fmt.Println(name)

	router.POST("/register", p.register)
}

func (p PlayerCRUD) register(w http.ResponseWriter, req *http.Request) {
	req.Body = http.MaxBytesReader(w, req.Body, limitRegisterBody)

	data, err := io.ReadAll(req.Body)
	var tooBig *http.MaxBytesError
	switch {
	case errors.As(err, &tooBig):
		writeErrorResponse(w, http.StatusBadRequest, "Player CRUD: the request's body must not exceed 4 KB")
		return
	case err != nil:
		writeErrorResponse(w, http.StatusBadRequest, "Player CRUD: Read body error: "+err.Error())
		return
	}

	var body RegisterReqBody
	if err := json.Unmarshal(data, &body); err != nil {
		writeErrorResponse(w, http.StatusBadRequest, "JSON Error: "+err.Error())
		return
	}

	if _, err := uuid.Parse(body.PlayerId); err != nil {
		writeErrorResponse(w, http.StatusBadRequest, "Player CRUD: invalid uuid 'player_id' must be UUID")
		return
	}
	// NOTE: ไม่ยินยอม = เก็บในเครื่องอย่างเดียว ไม่ควรส่งมา → ไม่เก็บข้อมูล
	if !body.Consent {
		writeErrorResponse(w, http.StatusBadRequest, "Player CRUD error: consent is required")
		return
	}

	body.UserId = strings.TrimSpace(body.UserId)
	if n := utf8.RuneCountInString(body.UserId); body.UserId != "" && (n < userIdMin || n > userIdMax) {
		writeErrorResponse(w, http.StatusBadRequest, fmt.Sprintf("Player CRUD: 'user_id' must be %d-%d characters", userIdMin, userIdMax))
		return
	}

	// [0.9.6] user_id มีเจ้าของแล้ว (player_id อื่น) → เข้าจากเครื่องอื่น = คนเดิม · สุ่มชน = 409 (Docs/LOGIN_0_9_6.md ข้อ 3)
	if body.UserId != "" {
		if done := p.answerOwner(w, body); done {
			return
		}
	}

	// NOTE: upsert → ไม่พบ = insert ใหม่ · พบแล้ว = อัปเดตแค่ last_seen
	now := time.Now()
	player := Player{
		PlayerId:  body.PlayerId,
		UserId:    body.UserId,
		Guest:     body.Guest,
		Dev:       body.Dev,
		FirstSeen: now,
		Consent:   body.Consent,
	}
	filter := bson.D{{Key: "player_id", Value: body.PlayerId}}
	update := bson.D{
		{Key: "$setOnInsert", Value: player},
		{Key: "$set", Value: bson.D{{Key: "last_seen", Value: now}}},
	}
	_, err = p.coll.UpdateOne(p.ctx, filter, update, options.UpdateOne().SetUpsert(true))
	if mongo.IsDuplicateKeyError(err) && body.UserId != "" {
		// NOTE: อีกเครื่องเพิ่งสมัคร user_id นี้พร้อมกัน → ตอบแบบมีเจ้าของแล้ว
		if done := p.answerOwner(w, body); done {
			return
		}
	}
	if err != nil {
		writeErrorResponse(w, http.StatusInternalServerError, "Player Collection Error: "+err.Error())
		return
	}

	// NOTE: เอกสารเก่าที่ยังไม่มี user_id (สมัครจากเกมเวอร์ชันก่อน) → เติมให้ · มีอยู่แล้วไม่ทับ
	if body.UserId != "" {
		_, err = p.coll.UpdateOne(p.ctx,
			bson.D{{Key: "player_id", Value: body.PlayerId}, {Key: "user_id", Value: bson.D{{Key: "$exists", Value: false}}}},
			bson.D{{Key: "$set", Value: bson.D{{Key: "user_id", Value: body.UserId}}}})
		if err != nil && !mongo.IsDuplicateKeyError(err) {
			writeErrorResponse(w, http.StatusInternalServerError, "Player Collection Error: "+err.Error())
			return
		}
	}

	writeJSONResponse(w, http.StatusCreated, M{"msg": "ok", "player_id": body.PlayerId})
}

// answerOwner หาเจ้าของ user_id · ไม่มีเจ้าของ หรือเจ้าของคือ player_id นี้เอง = false (ทำต่อ) · ตอบไปแล้ว = true
func (p PlayerCRUD) answerOwner(w http.ResponseWriter, body RegisterReqBody) bool {
	var owner Player
	err := p.coll.FindOne(p.ctx, bson.D{{Key: "user_id", Value: body.UserId}}).Decode(&owner)
	switch {
	case errors.Is(err, mongo.ErrNoDocuments):
		return false
	case err != nil:
		writeErrorResponse(w, http.StatusInternalServerError, "Player Collection Error: "+err.Error())
		return true
	case owner.PlayerId == body.PlayerId:
		return false
	case body.Generated:
		// NOTE: เกมสุ่มรหัสใหม่แล้วส่งอีกครั้ง
		writeErrorResponse(w, http.StatusConflict, "Player CRUD: user_id already taken")
		return true
	}
	_, err = p.coll.UpdateOne(p.ctx, bson.D{{Key: "player_id", Value: owner.PlayerId}},
		bson.D{{Key: "$set", Value: bson.D{{Key: "last_seen", Value: time.Now()}}}})
	if err != nil {
		writeErrorResponse(w, http.StatusInternalServerError, "Player Collection Error: "+err.Error())
		return true
	}
	// NOTE: เกมเปลี่ยนมาใช้ player_id นี้ (เซฟ/log ต่อจากเครื่องเดิม)
	writeJSONResponse(w, http.StatusOK, M{"msg": "ok", "player_id": owner.PlayerId})
	return true
}
