# 순위표 시험용 가짜 서버: python3 tests/fake_rank_server.py (포트 8767). 서명을 확인하고 기록을 메모리에 모아요.
import hashlib, json
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import urlparse, parse_qs
DB = {}
class H(BaseHTTPRequestHandler):
    def do_GET(self):
        q = {k: v[0] for k, v in parse_qs(urlparse(self.path).query).items()}
        a = q.get("action")
        if a == "submit":
            raw = "|".join(["ddong-rank-v1", q["dev"], q["stage"], q["hard"], q["ms"]])
            ok = hashlib.sha256(raw.encode()).hexdigest()[:16] == q.get("sig")
            if ok:
                DB[(q["stage"], q["hard"], q["dev"])] = (q["nick"], int(q["ms"]), q["hero"])
            out = {"ok": ok}
        elif a == "top":
            rows = sorted([(v[1], k[2], v[0], v[2]) for k, v in DB.items() if k[:2] == (q["stage"], q["hard"])], reverse=True)
            top = [{"rank": i + 1, "name": r[2], "score": r[0], "hero": r[3], "country": "KR"} for i, r in enumerate(rows)]
            me = next((t for t, r in zip(top, rows) if r[1] == q["dev"]), None)
            out = {"ok": True, "days_left": 9, "total": len(top), "top": top, "me": me}
        elif a == "reward":
            out = {"ok": True, "found": True, "season": "2026-12-07", "tier": "top10", "pct": 7.5}
        else:
            out = {"ok": False}
        b = json.dumps(out).encode(); self.send_response(200); self.send_header("Content-Type", "application/json"); self.send_header("Content-Length", str(len(b))); self.end_headers()
        self.wfile.write(b)
    def log_message(self, *a): pass
HTTPServer(("127.0.0.1", 8767), H).serve_forever()
