package crud

import (
	"time"
)

// NOTE: เก็บลง collection `players` (1 document = ผู้เล่น 1 คน)
// user_id = รหัสที่ผู้เล่นเห็น (BCK-XXXXX · S01 · G-XXXXXX) · ไม่มีในเอกสารเก่า / เกมเวอร์ชันเก่า → ไม่เขียนฟิลด์ (omitempty)
type Player struct {
	PlayerId  string    `bson:"player_id" json:"player_id"`
	UserId    string    `bson:"user_id,omitempty" json:"user_id"`
	Guest     bool      `bson:"guest" json:"guest"`
	Dev       bool      `bson:"dev" json:"dev"`
	FirstSeen time.Time `bson:"first_seen" json:"first_seen"`
	Consent   bool      `bson:"consent" json:"consent"`
	// [0.9.7] ชื่อเล่นบน leaderboard (POST /nickname/{player_id}) · ไม่มี = ไม่ขึ้นกระดาน
	Nickname    string `bson:"nickname,omitempty" json:"nickname"`
	NicknameKey string `bson:"nickname_key,omitempty" json:"-"` // ตัวพิมพ์เล็ก ไม่มีช่องว่าง → กันชื่อซ้ำ
	// [0.9.7] แอดมินกำหนดการขึ้นกระดาน: "" = อัตโนมัติ (ธง hard = ไม่ขึ้น) · "hide" = ซ่อน · "show" = แสดงแม้มีธง
	Board     string `bson:"board,omitempty" json:"board"`
	BoardNote string `bson:"board_note,omitempty" json:"board_note"`
}

// NOTE: Request Struct ของ POST /nickname/{player_id}
type NicknameReqBody struct {
	Nickname string `json:"nickname"`
}

// NOTE: Request Struct (เกม: Scripts/Core/player_profile.gd register_body())
type RegisterReqBody struct {
	PlayerId  string `json:"player_id"`
	UserId    string `json:"user_id"`
	Generated bool   `json:"generated"` // true = เกมสุ่มรหัสให้ตอนสมัคร (ชน = 409 ให้เกมสุ่มใหม่)
	Guest     bool   `json:"guest"`
	Dev       bool   `json:"dev"` // เครื่องนักพัฒนา (แอดมินกรองออกได้)
	Consent   bool   `json:"consent"`
}
