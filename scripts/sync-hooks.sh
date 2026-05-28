#!/usr/bin/env bash
# Sync .cursor/hooks.json shell matchers from security/attacks/manifest.json
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
python3 "${ROOT}/scripts/lib/manifest.py" sync-hooks
