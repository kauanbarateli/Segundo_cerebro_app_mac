#!/usr/bin/python3
"""Origem de desenvolvimento mínima do teste de continuidade. Só valores sintéticos.

  continuity-server.py <porta> <marca> <arquivo de relatos>

A cada carga, anota o que o app já tinha guardado (cookie HttpOnly e localStorage) e grava a marca
onde faltar.
"""

import http.server
import json
import sys
import urllib.parse

PORT, TOKEN, LOG = int(sys.argv[1]), sys.argv[2], sys.argv[3]

PAGE = """<!doctype html><meta charset="utf-8"><title>continuidade</title>
<p>Teste de continuidade do Segundo Cérebro para Mac. O script abre e encerra o app sozinho.</p>
<script>
const antes = localStorage.getItem("sc-continuidade");
if (antes === null) localStorage.setItem("sc-continuidade", "%TOKEN%");
fetch("/relato?ls=" + encodeURIComponent(antes ?? ""), { method: "POST" });
</script>"""


class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path != "/":
            self.send_response(404)
            self.end_headers()
            return
        body = PAGE.replace("%TOKEN%", TOKEN).encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Cache-Control", "no-store")
        # Imita o cookie de sessão do site: HttpOnly e com validade. Só quando ainda não veio.
        if f"sc_cont={TOKEN}" not in self.headers.get("Cookie", ""):
            self.send_header("Set-Cookie", f"sc_cont={TOKEN}; Max-Age=86400; Path=/; HttpOnly; SameSite=Lax")
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self):
        url = urllib.parse.urlsplit(self.path)
        stored = urllib.parse.parse_qs(url.query).get("ls", [""])[0]
        # O cookie deste POST já inclui o que a carga acabou de definir; o que vale é o do GET.
        report = {"cookie": self.server.last_cookie, "localStorage": stored == TOKEN}
        with open(LOG, "a", encoding="utf-8") as file:
            file.write(json.dumps(report) + "\n")
        self.send_response(204)
        self.end_headers()

    def parse_request(self):
        ok = super().parse_request()
        if ok and self.command == "GET" and self.path == "/":
            self.server.last_cookie = f"sc_cont={TOKEN}" in self.headers.get("Cookie", "")
        return ok

    def log_message(self, *args):
        pass


server = http.server.ThreadingHTTPServer(("127.0.0.1", PORT), Handler)
server.last_cookie = False
server.serve_forever()
