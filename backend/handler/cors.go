package handler

import (
	"net/http"
	"strings"
)

// CORS อนุญาตเฉพาะ origin ที่อยู่ในรายการ (ตั้งจาก env ALLOW_ORIGINS คั่นด้วย ,)
// เช่น ALLOW_ORIGINS=https://html-classic.itch.zone,http://localhost:8060 · ว่าง = ไม่อนุญาต origin ไหนเลย
// เกมเวอร์ชันเว็บ (itch) ส่ง POST JSON → เบราว์เซอร์ถาม OPTIONS (preflight) ก่อนเสมอ · Docs/LOGIN_0_9_6.md ข้อ 4
func CORS(next http.Handler, origins []string) http.Handler {
	allowed := make([]string, 0, len(origins))
	for _, o := range origins {
		if o = strings.TrimSpace(o); o != "" {
			allowed = append(allowed, strings.TrimRight(o, "/"))
		}
	}
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		origin := r.Header.Get("Origin")
		if origin != "" {
			for _, o := range allowed {
				if o == "*" || strings.EqualFold(o, origin) {
					w.Header().Set("Access-Control-Allow-Origin", origin)
					w.Header().Add("Vary", "Origin")
					w.Header().Set("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
					w.Header().Set("Access-Control-Allow-Headers", "Content-Type, X-Game-Token")
					w.Header().Set("Access-Control-Max-Age", "86400")
					break
				}
			}
		}
		if r.Method == http.MethodOptions { // preflight → ตอบเลย ไม่ต้องเข้า handler (ServeMux จะตอบ 405)
			w.WriteHeader(http.StatusNoContent)
			return
		}
		next.ServeHTTP(w, r)
	})
}
