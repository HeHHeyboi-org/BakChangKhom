# ขึ้น backend ใช้จริง (Render + MongoDB Atlas) — 0.9.6 · 13 ธ.ค. 2569

> อ่านคู่กับ `Docs/API_TEST_0_9_6.md` (ผลทดสอบ) · `Docs/BACKEND_0_9_6.md` · `Docs/LOGIN_0_9_6.md` ข้อ 4 (CORS)
> โค้ดที่ต้องมีก่อนขึ้นอยู่ใน `backend/` แล้ว: `handler/cors.go` · `Dockerfile` · `.dockerignore` · `api_test/cors.hurl`

## 1. ติดตั้งในเครื่อง (Windows)
| โปรแกรม | ใช้ทำอะไร | ติดตั้ง |
|---|---|---|
| Go 1.27.x | รัน/build backend (`go.mod` = 1.27.4 · ต่ำกว่านี้ build ไม่ผ่าน) | `winget install GoLang.Go` |
| MongoDB Community Server | ฐานข้อมูลทดสอบในเครื่อง (ติดตั้งเป็น service ชื่อ `MongoDB`) | `winget install MongoDB.Server` |
| MongoDB Compass | เปิดดู `players` · `events` · `saves` (ในเครื่องและ Atlas) | `winget install MongoDB.Compass.Community` |
| Hurl 6.0+ | รัน `backend/api_test/*.hurl` (ใช้ `newUuid`) | `winget install Orange-OpenSource.Hurl` |
| Docker Desktop (ไม่บังคับ) | ลอง `docker build` ก่อนขึ้น Render | `winget install Docker.DockerDesktop` |

ติดตั้งแล้วเปิด Command Prompt ใหม่ · เช็ก `go version` · `hurl --version` · `sc query MongoDB` (ต้อง `RUNNING` · ไม่ขึ้น → `net start MongoDB` แบบ administrator)

## 2. รันและทดสอบในเครื่อง
1. สร้าง `backend/.env` (อยู่ใน `.gitignore` · **ห้าม commit**)
   ```
   MONGODB_URI=mongodb://127.0.0.1:27017
   ADMIN_KEY=test-admin-key
   ALLOW_ORIGINS=https://html-classic.itch.zone,http://localhost:8060
   ```
2. หน้าต่างที่ 1 (เปิดค้างไว้): `cd /d D:\LAB\BakChangKhom\backend` → `go run .` → รอ `Server start at port :8081`
3. หน้าต่างที่ 2: `cd /d D:\LAB\BakChangKhom\backend` → `hurl --test --glob "api_test/*.hurl"`
   - ต้องได้ `Succeeded files: 5 (100.0%)` (38 request)
   - cmd ไม่ขยาย `*` เอง → ต้องใช้ `--glob "..."` (หรือใส่ชื่อไฟล์ครบ)
   - หน้าต่างที่ 1 จะขึ้น error หลายบรรทัด = เคสที่เทสต์ตั้งใจส่งข้อมูลผิด ไม่ใช่บั๊ก
   - `cors.hurl` ไม่ผ่าน = ลืมใส่ `ALLOW_ORIGINS` หรือแก้ `.env` แล้วไม่ได้เปิดเซิร์ฟเวอร์ใหม่

## 3. ฐานข้อมูลจริง (MongoDB Atlas)
1. สมัคร Atlas → สร้าง cluster **M0 (ฟรี)** · region Singapore
2. Database Access → สร้าง user ให้เซิร์ฟเวอร์ (`readWrite`) · ถ้าจะให้อาจารย์ดูข้อมูลสร้างอีก user (`read`)
3. Network Access → **Allow access from anywhere** (`0.0.0.0/0`) เพราะ IP ของ Render เปลี่ยนได้
4. Connect → Drivers → คัดลอก `mongodb+srv://<user>:<password>@...` → ใช้เป็น `MONGODB_URI` (ห้ามแปะในแชต/commit)
5. ฐาน `bak_chang_khom` และ collection ทั้ง 3 เซิร์ฟเวอร์สร้างเองตอนเปิดครั้งแรก

## 4. โฮสต์ (Render · แพ็กเกจฟรี)
New → Web Service → เชื่อม GitHub repo `BakChangKhom`

| ช่อง | ค่า |
|---|---|
| Branch | `Test/Beta_version1` |
| Root Directory | `backend` |
| Language | Docker (ใช้ `backend/Dockerfile`) |
| Instance Type | Free |
| Health Check Path | `/health` |
| Environment | `MONGODB_URI` = จาก Atlas · `ADMIN_KEY` = ข้อความสุ่มยาว ๆ · `ALLOW_ORIGINS` = `https://html-classic.itch.zone` |

- `PORT` ไม่ต้องใส่ (Render ใส่ให้ · เซิร์ฟเวอร์อ่าน env `PORT` อยู่แล้ว)
- แพ็กเกจฟรีหลับเมื่อไม่มีคำขอ 15 นาที · คำขอแรกรอตื่นราว 1 นาที → เกมไม่เสียข้อมูล (เก็บคิว `user://outbox.json` แล้วลองใหม่ทุก 60 วิ)
- push ขึ้นสาขาที่ตั้งไว้ = Render build/deploy ใหม่ให้เอง
- ได้ URL แบบ `https://<ชื่อ>.onrender.com` → เปิด `<URL>/health` ต้องเห็น `ok`

## 5. ฝั่งเกม
1. ใส่ URL ใน `PlayerProfile.SERVER_URL` (`Scripts/Core/player_profile.gd`) · ไม่มี `/` ท้าย
2. export ใหม่ (Web + Windows) → อัปโหลดเวอร์ชันเว็บขึ้น itch แบบ draft ก่อน
3. ทดสอบเวอร์ชันเว็บในเครื่อง (Godot Run in Browser = `http://localhost:8060`) → ต้องเพิ่ม origin นี้ใน `ALLOW_ORIGINS` ของ Render ชั่วคราว

## 6. ทดสอบหลังขึ้นจริง
1. `curl https://<URL>/health` → `ok`
2. `curl -i -X OPTIONS https://<URL>/register -H "Origin: https://html-classic.itch.zone" -H "Access-Control-Request-Method: POST"` → `204` + `Access-Control-Allow-Origin`
3. hurl กับ URL จริง: ไฟล์ใน `api_test/` เขียน `http://localhost:8081` ตายตัว → แทนที่ในสำเนาก่อนรัน (หรือเปลี่ยนเป็น `{{host}}` แล้วรัน `--variable host=https://<URL>`) · **รันกับฐานจริงจะทิ้งผู้เล่น/event ทดสอบไว้** → ลบใน Compass ทีหลัง หรือเทสต์ก่อนเปิดให้คนเล่น
4. เล่นเวอร์ชันเว็บบน itch (draft) → เปิด `https://<URL>/admin` ใส่ `ADMIN_KEY` → ต้องเห็นผู้เล่น + event

## 7. ยังไม่ได้ทำ (ไม่ขวางการขึ้น แต่ควรทำ)
- [ ] `/register` รับ `user_id` · `generated` · `dev` (HANDOFF_0_9_6 ข้อ 2) — ไม่ทำ = รหัสเดิมเข้าจากเครื่องอื่นกลายเป็นผู้เล่นใหม่ · แอดมินเห็นรหัสว่าง · **ควรทำก่อนมีผู้เล่นจริง**
- [ ] จำกัดอัตรา (เช่น 60 คำขอ/นาที/IP → 429 · IP จริงอยู่ใน `X-Forwarded-For` เพราะ Render อยู่หลัง proxy)
- [ ] `GAME_TOKEN` (ทำพร้อมฝั่งเกม · CORS อนุญาต header `X-Game-Token` ไว้แล้ว)

## 8. ข้อห้าม
- ห้าม commit `backend/.env` · connection string · `ADMIN_KEY` จริง
- ห้ามใช้ `ALLOW_ORIGINS=*` ตอนขึ้นจริง
- backend ที่เกมบน itch เรียกต้องเป็น **https** (หน้า https เรียก http ไม่ได้ · Render ให้ https อยู่แล้ว)
