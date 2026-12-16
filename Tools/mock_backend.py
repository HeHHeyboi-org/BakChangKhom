# [0.9.6] เซิร์ฟเวอร์จำลอง backend สำหรับ Test/online_log_test (python3 Tools/mock_backend.py <ไฟล์จดคำขอ> · 127.0.0.1:8097)
import http.server, json, sys
LOG=sys.argv[1]
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self,*a): pass
    def do_POST(self):
        n=int(self.headers.get('Content-Length',0)); body=self.rfile.read(n).decode()
        open(LOG,'a').write(json.dumps({"path":self.path,"body":json.loads(body) if body else None})+"\n")
        if self.path.startswith("/nickname/"):  # [0.9.7] "taken" = ชื่อซ้ำ 409
            nick=json.loads(body).get("nickname","")
            out,code=({"msg":"taken"},409) if nick=="taken" else ({"msg":"404 page not found"},404) if nick=="oldserver" else ({"msg":"ok","nickname":nick},200)
        elif self.path=="/register":
            b=json.loads(body); out={"msg":"ok","player_id":b["player_id"]}; code=201
        elif self.path.startswith("/log/"):
            out={"inserted":len(json.loads(body)["events"])}; code=200
        else:
            out={"msg":"ok"}; code=201
        d=json.dumps(out).encode(); self.send_response(code); self.send_header("Content-Type","application/json"); self.send_header("Content-Length",str(len(d))); self.end_headers(); self.wfile.write(d)
    def do_GET(self):  # [0.9.7] GET /leaderboard (ข้อมูลตายตัวสำหรับ Test/leaderboard_test)
        open(LOG,'a').write(json.dumps({"path":self.path,"body":None})+"\n")
        top=[{"rank":i+1,"nickname":n,"score":sc,"achievements":a,"rank_level":rl,"chapter":12,"ending":e} for i,(n,sc,a,rl,e) in enumerate([("ช่างเก่ง",2450,30,4,"stay"),("มินนี่",1800,22,3,""),("TestKhom",945,3,2,"stay"),("น้องฝึกงาน",320,4,1,"")])]
        d=json.dumps({"top":top,"total":4,"me":{"eligible":True,"rank":3,"nickname":"TestKhom","score":945}}).encode()
        self.send_response(200); self.send_header("Content-Type","application/json"); self.send_header("Content-Length",str(len(d))); self.end_headers(); self.wfile.write(d)
http.server.HTTPServer(("127.0.0.1",8097),H).serve_forever()
