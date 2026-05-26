#!/usr/bin/env bash
# Cursor hook: writes sessionStart heartbeat so hook-status can prove hooks loaded.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
HB="${ROOT}/logs/hook-heartbeat.json"
mkdir -p "${ROOT}/logs"

input="$(cat)"

python3 - "${HB}" "${ROOT}" <<'PY' "${input}"
import json, sys, datetime, os

hb_path = sys.argv[1]
project_root = sys.argv[2]
raw = sys.argv[3] if len(sys.argv) > 3 else ""
try:
    data = json.loads(raw) if raw.strip() else {}
except json.JSONDecodeError:
    data = {"raw": raw}

entry = {
    "ts": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
    "event": "sessionStart",
    "hook": "cursor-session-heartbeat",
    "project": project_root,
    "cwd": data.get("cwd") or data.get("working_directory") or "",
}
with open(hb_path, "w", encoding="utf-8") as f:
    json.dump(entry, f)
    f.write("\n")
PY

exit 0
