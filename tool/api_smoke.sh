#!/usr/bin/env bash
# Smoke test against the configured server in env/dev.json.
# Prints ONLY JSON shapes (keys and types), never values, tokens, or PINs.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
env_file="${1:-$root/env/dev.json}"

if [ ! -f "$env_file" ]; then
  echo "Missing $env_file. Copy env/dev.example.json to env/dev.json and fill in the values." >&2
  exit 1
fi

python3 - "$env_file" <<'PY'
import datetime
import json
import sys
import urllib.error
import urllib.request

env_path = sys.argv[1]
with open(env_path, "r", encoding="utf-8") as f:
    env = json.load(f)

base_url = (env.get("API_BASE_URL") or "").strip().rstrip("/")
device_id = (env.get("DEVICE_ID") or "").strip()
pin = (env.get("TEST_PIN") or "").strip()

if not base_url or not device_id or not pin:
    sys.stderr.write("API_BASE_URL, DEVICE_ID, and TEST_PIN must all be non-empty.\n")
    sys.exit(1)

USER_AGENT = "ARSITA-Smoke/1.0"


def describe_shape(val):
    if val is None:
        return "null"
    if isinstance(val, bool):
        return "bool"
    if isinstance(val, int):
        return "int"
    if isinstance(val, float):
        return "float"
    if isinstance(val, str):
        return "string"
    if isinstance(val, list):
        if not val:
            return []
        return [describe_shape(val[0])]
    if isinstance(val, dict):
        return {k: describe_shape(v) for k, v in sorted(val.items())}
    return type(val).__name__


def request(method, path, body=None, token=None):
    url = f"{base_url}{path}"
    headers = {
        "User-Agent": USER_AGENT,
        "Accept": "application/json",
    }
    if token is not None:
        headers["Authorization"] = f"Bearer {token}"
        headers["X-Device-Id"] = device_id
    data = None
    if body is not None:
        headers["Content-Type"] = "application/json"
        data = json.dumps(body).encode("utf-8")
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=10) as resp:
            raw = resp.read().decode("utf-8")
            date_hdr = resp.headers.get("Date")
            return resp.status, date_hdr is not None, json.loads(raw)
    except urllib.error.HTTPError as e:
        raw = e.read().decode("utf-8", errors="replace")
        try:
            parsed = json.loads(raw)
        except Exception:
            parsed = {"raw_non_json_length": len(raw)}
        return e.code, False, parsed


def show(label, status, has_date, payload):
    print(f"{label} -> HTTP {status} (Date header: {has_date})")
    print(json.dumps(describe_shape(payload), indent=2))


status, has_date, health = request("GET", "/health")
show("GET /health", status, has_date, health)

status, has_date, ready = request("GET", "/ready")
show("GET /ready", status, has_date, ready)

status, has_date, login = request(
    "POST",
    "/v1/login",
    body={"pin": pin, "device_id": device_id},
)
show("POST /v1/login", status, has_date, login)

if status != 200 or not isinstance(login, dict) or not login.get("token"):
    sys.stderr.write("Login failed; aborting remaining checks.\n")
    sys.exit(1)

token = login["token"]
today = datetime.date.today()
from_date = (today - datetime.timedelta(days=14)).isoformat()
to_date = (today + datetime.timedelta(days=14)).isoformat()

try:
    endpoints = [
        ("GET /v1/session", "/v1/session"),
        ("GET /v1/me", "/v1/me"),
        ("GET /v1/schedule", f"/v1/schedule?from={from_date}&to={to_date}"),
        ("GET /v1/schedule/today", "/v1/schedule/today"),
        ("GET /v1/locations", "/v1/locations"),
        (
            "GET /v1/attendance/summary",
            f"/v1/attendance/summary?from={from_date}&to={to_date}",
        ),
        (
            "GET /v1/attendance/history",
            f"/v1/attendance/history?from={from_date}&to={to_date}&page=1&per_page=20",
        ),
        ("GET /v1/leave/types", "/v1/leave/types"),
        ("GET /v1/leave", "/v1/leave"),
    ]
    for label, path in endpoints:
        st, hd, payload = request("GET", path, token=token)
        show(label, st, hd, payload)
finally:
    st, hd, out = request("DELETE", "/v1/session", token=token)
    show("DELETE /v1/session", st, hd, out)
PY
