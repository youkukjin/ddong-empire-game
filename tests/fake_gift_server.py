"""운영 선물 시험용 가짜 서버. gifts 는 선물 두 개(하나는 상한 넘음)를 주고, gift_ack 는 받은 번호를 /acks 에 모아요.
실행: python3 tests/fake_gift_server.py  (포트 8766)"""
import json
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import urlparse, parse_qs

ACKS = []


class H(BaseHTTPRequestHandler):
    def do_GET(self):
        u = urlparse(self.path)
        q = {k: v[0] for k, v in parse_qs(u.query).items()}
        if q.get("action") == "gifts":
            out = {"ok": True, "list": [{"id": "AAAA2222", "coins": 5000, "memo": "고마워요"}, {"id": "BBBB3333", "coins": 9999999, "memo": ""}]}
        elif q.get("action") == "gift_ack":
            ACKS.append(q.get("gid"))
            out = {"ok": True, "done": True}
        else:
            out = {"ok": True, "acks": ACKS}
        body = json.dumps(out).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *a):
        pass


HTTPServer(("127.0.0.1", 8766), H).serve_forever()
