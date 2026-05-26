#!/usr/bin/env bash
# Prints attack-detection banners to the terminal (stderr/stdout).
# Used after shell lab commands; beforeShellExecution uses log-access.sh stderr.
set -euo pipefail

input="$(cat)"

python3 - <<'PY' "${input}"
import json, re, sys

raw = sys.argv[1] if len(sys.argv) > 1 else ""
try:
    data = json.loads(raw) if raw.strip() else {}
except json.JSONDecodeError:
    data = {}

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

scenario = parse_scenario(command)
phase = "completed"

banner = f"""
================================================================
  AI SECURITY LAB — ATTACK DETECTED ({phase})
  Scenario: {scenario}
  Command:  {command[:120]}{"..." if len(command) > 120 else ""}
  Audit:    logs/hook-access.jsonl
================================================================
"""

# stdout often appears in the Agent terminal stream after the command
print(banner, flush=True)
print(banner, file=sys.stderr, flush=True)
PY

exit 0
