package crud

import (
	"bak-chang-khom-backend/handler"
	"context"
	"encoding/json/v2"
	"fmt"
	"net/http"
	"os"
	"slices"
	"time"
	"uuid"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

type EventCRUD struct {
	event_coll  *mongo.Collection
	player_coll *mongo.Collection
	ctx         context.Context
}

func NewEventCRUD(event_coll, player_coll *mongo.Collection, ctx context.Context) CRUD {
	return EventCRUD{
		event_coll:  event_coll,
		player_coll: player_coll,
		ctx:         ctx,
	}
}

// Register implements [CRUD].
func (e EventCRUD) Register(router *handler.Router) {
	fmt.Println("--- events Index ---")
	event_index := mongo.IndexModel{
		Keys: bson.D{
			{Key: "player_id", Value: 1},
			{Key: "timestamp", Value: 1},
		},
		Options: options.Index().SetName("event_index"),
	}

	file_index := mongo.IndexModel{
		Keys: bson.D{
			{Key: "file", Value: 1},
		},
		Options: options.Index().SetName("file_index"),
	}
	// [0.9.7] ตรวจโกงตอนรับเซฟนับ log ของผู้เล่นทีละไฟล์ (day_end · achievements · learn_log) → index (player_id, file)
	player_file_index := mongo.IndexModel{
		Keys:    bson.D{{Key: "player_id", Value: 1}, {Key: "file", Value: 1}},
		Options: options.Index().SetName("player_file_index"),
	}
	names, err := e.event_coll.Indexes().CreateMany(e.ctx, []mongo.IndexModel{event_index, file_index, player_file_index})
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		panic("Register Error")
	}
	for _, name := range names {
		fmt.Println(name)
	}

	router.POST("/log/{id}", e.log)
}

const maxEventDataLog = 50
const maxByteReader = 256 * 1_000

func (e EventCRUD) log(w http.ResponseWriter, req *http.Request) {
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
	req.Body = http.MaxBytesReader(w, req.Body, maxByteReader)

	var body EventReq
	if err := json.UnmarshalRead(req.Body, &body); err != nil {
		writeErrorResponse(w, http.StatusBadRequest, "JSON Error: "+err.Error())
		return
	}

	if body.Version == "" {
		writeErrorResponse(w, http.StatusBadRequest, "Event CRUD: Version Must not be empty")
		return
	}

	if !slices.Contains(platform, body.Platform) {
		writeErrorResponse(w, http.StatusBadRequest, "Event CRUD: Unknow Platform")
		return
	}
	if len(body.Events) <= 0 {
		writeErrorResponse(w, http.StatusBadRequest, "Event CRUD: Expected atleast 1 event")
		return
	}

	if len(body.Events) > maxEventDataLog {
		writeErrorResponse(w, http.StatusBadRequest, fmt.Sprint("Event CRUD: Receive event's data more than ", maxEventDataLog))
		return
	}

	// NOTE: timestamp ต้องเป็น RFC 3339 มี timezone (เช่น 2026-12-03T20:15:00+07:00) → parse เป็น time.Time เก็บเป็น BSON date
	timestamps := make([]time.Time, len(body.Events))
	for i, event_data := range body.Events {
		timestamps[i], err = time.Parse(time.RFC3339, event_data.Timestamp)
		if err != nil {
			msg := fmt.Sprintf("Event CRUD: events[%d].timestamp must be RFC 3339 with timezone (e.g. 2026-12-03T20:15:00+07:00), got %q", i, event_data.Timestamp)
			writeErrorResponse(w, http.StatusBadRequest, msg)
			return
		}
	}

	// NOTE: หา player และอัปเดต last_seen ในคำสั่งเดียว (ไม่พบ = ErrNoDocuments · ไม่ upsert)
	filter := bson.D{{Key: "player_id", Value: id}}
	update := bson.D{{Key: "$set", Value: bson.D{{Key: "last_seen", Value: time.Now()}}}}
	result := e.player_coll.FindOneAndUpdate(e.ctx, filter, update)
	switch err := result.Err(); err {
	case mongo.ErrNoDocuments:
		msg := fmt.Sprintf("Event CRUD: Player with id '%s' doesn't exist\n", id)
		writeErrorResponse(w, http.StatusNotFound, msg)
		return
	default:
		writeErrorResponse(w, http.StatusInternalServerError, "Event's collection error: "+err.Error())
		return
	case nil:
		break
	}

	var events []Event
	for i, event_data := range body.Events {
		event := Event{
			PlayerId:   id,
			SessionId:  body.SessionId,
			Version:    body.Version,
			Platform:   body.Platform,
			File:       event_data.File,
			Timestamp:  timestamps[i],
			Data:       event_data.Data,
			ReceivedAt: time.Now(),
			Chapter:    event_data.Chapter,
			Day:        event_data.Day,
		}

		events = append(events, event)
	}

	insert_result, insert_error := e.event_coll.InsertMany(e.ctx, events[:])
	if insert_error != nil {
		fmt.Println("Event's Collection error: ", insert_error.Error())
		writeJSONResponse(w, http.StatusInternalServerError, M{
			"error": insert_error.Error(),
		})
		return
	}

	writeJSONResponse(w, http.StatusCreated, M{"inserted": len(insert_result.InsertedIDs)})
}
