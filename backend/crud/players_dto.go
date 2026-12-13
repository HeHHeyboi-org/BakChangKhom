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
