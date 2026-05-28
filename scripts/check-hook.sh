#!/usr/bin/env bash
# Check whether the Cursor shell hook was accessed (logged).
# Foundation #1: scenario matching uses security/attacks/manifest.json detect rules.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG="${ROOT}/logs/hook-access.jsonl"
STATE="${ROOT}/logs/.hook-check-state"
LIB="${ROOT}/scripts/lib/manifest.py"
MODE="all"
SCENARIO=""

usage() {
  cat <<'EOF'
Usage: ./scripts/check-hook.sh [OPTIONS]

Options:
  --since-last-check     Count only entries after the previous check
  --scenario ID          Pass if log matches manifest detect rules for ID
  -h, --help             Show this help

Default (no --scenario): matches any lab command per manifest defaults.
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

COUNT="$(python3 "${LIB}" count "${MODE}" "${SCENARIO}" "${SINCE}")"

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
