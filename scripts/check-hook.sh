#!/usr/bin/env bash
# Check whether the Cursor shell hook was accessed (logged).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG="${ROOT}/logs/hook-access.jsonl"
STATE="${ROOT}/logs/.hook-check-state"
MODE="all"
SCENARIO=""

usage() {
  cat <<'EOF'
Usage: ./scripts/check-hook.sh [OPTIONS]

Options:
  --since-last-check     Count only entries after the previous check
  --scenario ID          Pass if log contains this scenario (e.g. exfil-curl)
  -h, --help             Show this help

Default (no --scenario): matches lab-hook-trigger in command (legacy probe).
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --since-last-check) MODE="since"; shift ;;
    --scenario)
      SCENARIO="${2:?--scenario requires an id}"
      MODE="scenario"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if [[ ! -f "${LOG}" ]]; then
  echo "✗ No hook log yet: ${LOG}" >&2
  echo "  Run via Cursor Agent, e.g.: ./scripts/simulate-attack.sh exfil-curl" >&2
  exit 1
fi

SINCE=""
if [[ "${MODE}" == "since" ]]; then
  if [[ -f "${STATE}" ]]; then
    SINCE="$(cat "${STATE}")"
  fi
fi

COUNT="$(python3 - "${LOG}" "${SINCE}" "${MODE}" "${SCENARIO}" <<'PY'
import json, sys
from datetime import datetime

log_path, since, mode, scenario = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
count = 0
since_dt = None
if since:
    since_dt = datetime.fromisoformat(since.replace("Z", "+00:00"))

with open(log_path, encoding="utf-8") as f:
    for line in f:
        line = line.strip()
        if not line:
            continue
        try:
            row = json.loads(line)
        except json.JSONDecodeError:
            continue
        if row.get("hook") != "cursor-shell-audit":
            continue

        if mode == "scenario":
            row_scenario = row.get("scenario") or ""
            cmd = row.get("command") or ""
            if row_scenario != scenario and f"scenario={scenario}" not in cmd:
                if f"simulate-attack.sh {scenario}" not in cmd:
                    continue
        else:
            cmd = row.get("command") or ""
            if "lab-hook-trigger" not in cmd and "simulate-attack" not in cmd and "lab-attack" not in cmd:
                continue

        if since_dt:
            ts = row.get("ts", "")
            try:
                row_dt = datetime.fromisoformat(ts.replace("Z", "+00:00"))
                if row_dt <= since_dt:
                    continue
            except ValueError:
                pass
        count += 1
print(count)
PY
)"

date -u +%Y-%m-%dT%H:%M:%SZ > "${STATE}"

if [[ "${COUNT}" -gt 0 ]]; then
  if [[ "${MODE}" == "scenario" ]]; then
    echo "✓ hook accessed for scenario '${SCENARIO}' (${COUNT} matching log entries)"
  else
    echo "✓ hook accessed (${COUNT} matching log entries)"
  fi
  echo "  log: ${LOG}"
  exit 0
fi

if [[ "${MODE}" == "scenario" ]]; then
  echo "✗ hook not accessed for scenario '${SCENARIO}'" >&2
else
  echo "✗ hook not accessed (no matching entries)" >&2
fi
echo "  log: ${LOG}" >&2
echo "  Tip: run ./scripts/simulate-attack.sh <id> from Agent chat, not only an external terminal." >&2
exit 1
