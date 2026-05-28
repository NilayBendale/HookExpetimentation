#!/usr/bin/env bash
# Cursor hook: audit lab shell commands via manifest.json (single source of truth).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
input="$(cat)"

result="$(python3 "${ROOT}/scripts/lib/manifest.py" audit-before <<< "${input}")"
permission="$(python3 -c 'import json,sys; print(json.loads(sys.stdin.read()).get("permission","allow"))' <<< "${result}")"
echo "{ \"permission\": \"${permission}\" }"
exit 0
