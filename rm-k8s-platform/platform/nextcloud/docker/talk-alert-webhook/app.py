#!/usr/bin/env python3
"""Alertmanager -> Nextcloud Talk webhook bridge."""

import base64
import json
import os
import sys
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, HTTPServer

NEXTCLOUD_URL = os.environ.get("NEXTCLOUD_URL", "http://nextcloud.nextcloud.svc.cluster.local").rstrip("/")
ROOM_TOKEN = os.environ["TALK_ROOM_TOKEN"]
BOT_USER = os.environ["TALK_BOT_USER"]
BOT_PASS = os.environ["TALK_BOT_PASSWORD"]
PORT = int(os.environ.get("PORT", "8080"))


def post_talk_message(message: str) -> None:
    url = f"{NEXTCLOUD_URL}/ocs/v2.php/apps/spreed/api/v1/chat/{ROOM_TOKEN}"
    payload = json.dumps({"message": message}).encode("utf-8")
    creds = base64.b64encode(f"{BOT_USER}:{BOT_PASS}".encode("utf-8")).decode("ascii")
    req = urllib.request.Request(
        url,
        data=payload,
        method="POST",
        headers={
            "Authorization": f"Basic {creds}",
            "OCS-APIRequest": "true",
            "Accept": "application/json",
            "Content-Type": "application/json",
        },
    )
    with urllib.request.urlopen(req, timeout=10) as resp:
        resp.read()


def format_alertmanager_payload(data: dict) -> str:
    status = data.get("status", "firing").upper()
    icon = "🚨" if status == "FIRING" else "✅"
    alerts = data.get("alerts", [])
    lines = [f"{icon} **Alertmanager [{status}]** ({len(alerts)} alert(s))"]
    for alert in alerts[:10]:
        labels = alert.get("labels", {})
        ann = alert.get("annotations", {})
        name = labels.get("alertname", "UnknownAlert")
        sev = labels.get("severity", "info").upper()
        inst = labels.get("instance", labels.get("namespace", "-"))
        summary = ann.get("summary") or ann.get("description") or "No summary"
        lines.append(f"- **[{sev}] {name}** (`{inst}`): {summary}")
    lines.append("Grafana: https://grafana.lab.rm.se/alerting/list | Alertmanager: https://alertmanager.lab.rm.se")
    return "\n".join(lines)


class Handler(BaseHTTPRequestHandler):
    def do_GET(self) -> None:
        if self.path == "/healthz":
            self.send_response(200)
            self.end_headers()
            self.wfile.write(b"ok\n")
            return
        self.send_response(404)
        self.end_headers()

    def do_POST(self) -> None:
        if self.path != "/webhook":
            self.send_response(404)
            self.end_headers()
            return
        length = int(self.headers.get("Content-Length", "0"))
        body = self.rfile.read(length)
        try:
            data = json.loads(body.decode("utf-8"))
            msg = format_alertmanager_payload(data)
            post_talk_message(msg)
            self.send_response(200)
            self.end_headers()
            self.wfile.write(b'{"status":"delivered"}\n')
        except (urllib.error.URLError, json.JSONDecodeError, KeyError, ValueError) as exc:
            print(f"webhook delivery error: {exc}", file=sys.stderr, flush=True)
            self.send_response(502)
            self.end_headers()
            self.wfile.write(json.dumps({"error": str(exc)}).encode("utf-8"))

    def log_message(self, fmt: str, *args: object) -> None:
        print(fmt % args, flush=True)


if __name__ == "__main__":
    HTTPServer(("0.0.0.0", PORT), Handler).serve_forever()
