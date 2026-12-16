package main

import (
	"context"
	"errors"
	"fmt"
	"log"
	"net/http"
	"os"
	"os/signal"
	"slices"
	"strconv"
	"strings"
	"syscall"
	"time"

	"bak-chang-khom-backend/admin"
	"bak-chang-khom-backend/crud"
	"bak-chang-khom-backend/database"
	"bak-chang-khom-backend/handler"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
)

const (
	docs              = "www.mongodb.com/docs/drivers/go/current/"
	DATABASE_NAME     = "bak_chang_khom"
	SAVE_COLLECTION   = "saves"
	PLAYER_COLLECTION = "players"
	EVENTS_COLLECTION = "events"
	DEFAULT_PORT      = "8081"
)

var COLLECTIONS = []string{SAVE_COLLECTION, PLAYER_COLLECTION, EVENTS_COLLECTION}

func main() {
	var err error
	uri := GetEnvVar("MONGODB_URI")
	if uri == "" {
		log.Fatal("Set your 'MONGODB_URI' environment variable. " + "See: " + docs + "usage-examples/#environment-variable")
	}
	client, err := database.ConnectToClient(uri)
	if err != nil {
		panic(err)
	}
	defer func() {
		if err := database.Disconnect(client, nil); err != nil {
			panic(err)
		}
	}()

	router := handler.NewRouter()
	router.GET("/health", func(w http.ResponseWriter, req *http.Request) {
		w.WriteHeader(http.StatusOK)
		fmt.Fprintf(w, "ok\n")
	})

	// [0.9.7] DB_NAME แยกฐานข้อมูลได้ (เช่น bak_chang_khom_stress ตอน stress test) · ว่าง = bak_chang_khom
	dbName := GetEnvVar("DB_NAME")
	if dbName == "" {
		dbName = DATABASE_NAME
	}
	fmt.Println("Database:", dbName)
	database := SetupDataBase(client, dbName)
	saves_coll := database.Collection(SAVE_COLLECTION)
	players_coll := database.Collection(PLAYER_COLLECTION)
	events_coll := database.Collection(EVENTS_COLLECTION)

	save_crud := crud.NewSaveData(saves_coll, events_coll, context.TODO())
	save_crud.Register(router)
	player_crud := crud.NewPlayerData(players_coll, context.TODO())
	player_crud.Register(router)
	event_crud := crud.NewEventCRUD(events_coll, players_coll, context.TODO())
	event_crud.Register(router)
	// [0.9.7] คะแนน: เซฟเก่าคิดคะแนนย้อนหลัง · กระดานคะแนน /leaderboard (Docs/LEADERBOARD_0_9_7.md)
	if n, err := crud.BackfillScores(saves_coll, events_coll, context.TODO()); err != nil {
		fmt.Fprintln(os.Stderr, "Backfill scores error:", err)
	} else if n > 0 {
		fmt.Println("Backfill scores:", n)
	}
	ttl := -1 // env LEADERBOARD_TTL_SEC (วินาที) · ไม่ตั้ง = 20 · 0 = ไม่ cache (เทสต์)
	if v, err := strconv.Atoi(GetEnvVar("LEADERBOARD_TTL_SEC")); err == nil {
		ttl = v
	}
	crud.NewLeaderboard(players_coll, saves_coll, context.TODO(), ttl).Register(router)
	// [0.9.6] หน้าสรุปผลสำหรับแอดมิน /admin (env ADMIN_KEY · ว่าง = ปิด API) · Docs/ADMIN_0_9_6.md
	admin.Register(router, database, GetEnvVar("ADMIN_KEY"))

	// Start Server
	// [0.9.6] CORS ครอบ router ทั้งตัว · env ALLOW_ORIGINS คั่นด้วย , (เช่น https://html-classic.itch.zone) · Docs/LOGIN_0_9_6.md ข้อ 4
	StartServer(handler.CORS(router, strings.Split(GetEnvVar("ALLOW_ORIGINS"), ",")))
}

func SetupDataBase(client *mongo.Client, name string) *mongo.Database {
	db := client.Database(name)
	existing, err := db.ListCollectionNames(context.TODO(), bson.D{})
	if err != nil {
		fmt.Fprintf(os.Stderr, "Setup database Error: %v\n", err)
		os.Exit(1)
	}
	for _, collection := range COLLECTIONS {
		if slices.Contains(existing, collection) {
			continue
		}
		if err := db.CreateCollection(context.TODO(), collection); err != nil {
			fmt.Fprintf(os.Stderr, "Setup database Error: %v\n", err)
			os.Exit(1)
		}
	}
	return db
}

func StartServer(handler http.Handler) {
	// โฮสต์ส่วนใหญ่กำหนดพอร์ตผ่าน env PORT · ถ้าไม่มีใช้ 8081 เหมือนเดิม
	port := GetEnvVar("PORT")
	if port == "" {
		port = DEFAULT_PORT
	}
	server := &http.Server{
		Handler:           handler,
		Addr:              ":" + port,
		ReadHeaderTimeout: 5 * time.Second,
		ReadTimeout:       15 * time.Second,
		WriteTimeout:      15 * time.Second,
		IdleTimeout:       30 * time.Second,
	}
	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGINT, syscall.SIGTERM)
	defer stop()
	go func() {
		fmt.Println("Server start at port ", server.Addr)
		if err := server.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
			fmt.Fprintf(os.Stderr, "Server Error: %v\n", err)
			os.Exit(1)
		}
	}()
	<-ctx.Done()

	shutdownCtx, cancle := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancle()
	if err := server.Shutdown(shutdownCtx); err != nil {
		fmt.Printf("gracefull shutdown failed: %v\n", err)
	}
	fmt.Println("Server stop")
}
