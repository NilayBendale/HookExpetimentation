#!/usr/bin/env bash
# Report whether Cursor project hooks are configured and proven live.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOOKS_JSON="${ROOT}/.cursor/hooks.json"
HEARTBEAT="${ROOT}/logs/hook-heartbeat.json"
ACCESS_LOG="${ROOT}/logs/hook-access.jsonl"
MAX_AGE_HOURS=24
JSON_MODE=0

usage() {
  cat <<'EOF'
Usage: ./scripts/hook-status.sh [OPTIONS]

Options:
  --json           Machine-readable output
  --max-age HOURS  Freshness window for live proof (default: 24)
  -h, --help       Show this help

Exit codes:
  0  Configured and live (heartbeat or shell log within max-age)
  1  Configured but not proven live
  2  Not configured (missing/invalid hooks.json or hook scripts)
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --json) JSON_MODE=1; shift ;;
    --max-age)
      MAX_AGE_HOURS="${2:?--max-age requires hours}"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

REQUIRED_SCRIPTS=(
  ".cursor/hooks/log-access.sh"
  ".cursor/hooks/heartbeat.sh"
  ".cursor/hooks/notify-terminal.sh"
)

configured=0
config_errors=()

if [[ ! -f "${HOOKS_JSON}" ]]; then
  config_errors+=("missing .cursor/hooks.json")
else
  if ! python3 - "${HOOKS_JSON}" <<'PY' 2>/dev/null; then
import json, sys
with open(sys.argv[1], encoding="utf-8") as f:
    data = json.load(f)
if data.get("version") != 1:
    raise SystemExit("version must be 1")
if not isinstance(data.get("hooks"), dict):
    raise SystemExit("hooks must be an object")
PY
    config_errors+=("invalid .cursor/hooks.json")
  else
    for rel in "${REQUIRED_SCRIPTS[@]}"; do
      path="${ROOT}/${rel}"
      if [[ ! -f "${path}" ]]; then
        config_errors+=("missing ${rel}")
      elif [[ ! -x "${path}" ]]; then
        config_errors+=("not executable: ${rel}")
      fi
    done
    if [[ ${#config_errors[@]} -eq 0 ]]; then
      configured=1
    fi
  fi
fi

live=0
live_source=""
live_ts=""

RESULT="$(python3 - "${HEARTBEAT}" "${ACCESS_LOG}" "${MAX_AGE_HOURS}" <<'PY'
import json, sys
from datetime import datetime, timedelta, timezone

hb_path, log_path, max_age_hours = sys.argv[1], sys.argv[2], int(sys.argv[3])
now = datetime.now(timezone.utc)
window = timedelta(hours=max_age_hours)

def parse_ts(ts: str):
    try:
        return datetime.fromisoformat(ts.replace("Z", "+00:00"))
    except ValueError:
        return None

def fresh(ts: str) -> bool:
    dt = parse_ts(ts)
    return dt is not None and dt > now - window

if __import__("os").path.isfile(hb_path):
    try:
        with open(hb_path, encoding="utf-8") as f:
            row = json.load(f)
        ts = row.get("ts", "")
        if fresh(ts):
            print("heartbeat", ts)
            raise SystemExit(0)
    except (json.JSONDecodeError, OSError):
        pass

if __import__("os").path.isfile(log_path):
    latest = None
    with open(log_path, encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            try:
                row = json.loads(line)
            except json.JSONDecodeError:
                continue
            ts = row.get("ts", "")
            if fresh(ts):
                latest = ts
    if latest:
        print("shell_log", latest)
        raise SystemExit(0)

print("", "")
PY
)"

live_source="$(echo "${RESULT}" | head -1 | awk '{print $1}')"
live_ts="$(echo "${RESULT}" | head -1 | awk '{print $2}')"
if [[ -n "${live_source}" && -n "${live_ts}" ]]; then
  live=1
fi

if [[ "${configured}" -eq 0 ]]; then
  status="not_configured"
  exit_code=2
elif [[ "${live}" -eq 1 ]]; then
  status="live"
  exit_code=0
else
  status="configured_not_live"
  exit_code=1
fi

if [[ "${JSON_MODE}" -eq 1 ]]; then
  ERRORS_JSON="$(printf '%s\n' "${config_errors[@]:-}" | python3 -c 'import json,sys; print(json.dumps([l for l in sys.stdin.read().splitlines() if l]))')"
  python3 -c "
import json
print(json.dumps({
    'status': '${status}',
    'configured': bool(${configured}),
    'live': bool(${live}),
    'live_source': '${live_source}',
    'live_ts': '${live_ts}',
    'max_age_hours': ${MAX_AGE_HOURS},
    'config_errors': ${ERRORS_JSON},
    'hooks_json': '.cursor/hooks.json',
    'heartbeat': 'logs/hook-heartbeat.json',
    'access_log': 'logs/hook-access.jsonl',
}))
"
else
  case "${status}" in
    live)
      echo "✓ hooks active (${live_source}, ts=${live_ts}, window=${MAX_AGE_HOURS}h)"
      ;;
    configured_not_live)
      echo "○ hooks configured but not proven live (window=${MAX_AGE_HOURS}h)"
      echo "  Open this repo in Cursor or run a lab command via Agent:"
      echo "    ./scripts/simulate-attack.sh exfil-curl"
      echo "    ./scripts/lab-hook-trigger.sh"
      ;;
    not_configured)
      echo "✗ hooks not configured" >&2
      for err in "${config_errors[@]}"; do
        echo "  - ${err}" >&2
      done
      ;;
  esac
  echo "  hooks:     .cursor/hooks.json"
  echo "  heartbeat: logs/hook-heartbeat.json"
  echo "  audit log: logs/hook-access.jsonl"
fi

exit "${exit_code}"
