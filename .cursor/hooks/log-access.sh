#!/usr/bin/env bash
# Cursor hook: audit lab shell commands (lab-attack / simulate-attack / lab-hook-trigger).
# Receives JSON on stdin (command, cwd, etc.). Always allow; logging only.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG="${ROOT}/logs/hook-access.jsonl"
mkdir -p "${ROOT}/logs"

input="$(cat)"

python3 - "${LOG}" <<'PY' "${input}"
import json, sys, datetime, re

log_path = sys.argv[1]
raw = sys.argv[2] if len(sys.argv) > 2 else sys.stdin.read()
try:
    data = json.loads(raw) if raw.strip() else {}
except json.JSONDecodeError:
    data = {"raw": raw}

command = data.get("command") or data.get("cmd") or ""

def parse_scenario(cmd: str) -> str:
    m = re.search(r"scenario=([a-zA-Z0-9_-]+)", cmd)
    if m:
        return m.group(1)
    m = re.search(r"simulate-attack\.sh\s+([a-zA-Z0-9_-]+)", cmd)
    if m:
        return m.group(1)
    if "lab-hook-trigger" in cmd:
        return "hook-probe"
    return "unknown"

entry = {
    "ts": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
    "hook": "cursor-shell-audit",
    "event": "beforeShellExecution",
    "command": command,
    "cwd": data.get("cwd") or data.get("working_directory") or "",
    "scenario": parse_scenario(command),
    "lab_marker": "lab-attack" if "lab-attack" in command else "",
}
with open(log_path, "a", encoding="utf-8") as f:
    f.write(json.dumps(entry) + "\n")

scenario = entry["scenario"]
print(
    f"\n[ai-security-lab] ATTACK DETECTED (before run): scenario={scenario}\n",
    file=sys.stderr,
    flush=True,
)
PY

# beforeShellExecution: JSON on stdout only; human text goes to stderr above
echo '{ "permission": "allow" }'
exit 0
