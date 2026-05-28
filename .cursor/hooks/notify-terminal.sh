#!/usr/bin/env bash
# Terminal banner after lab shell commands — uses manifest.json classifier.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
input="$(cat)"

python3 "${ROOT}/scripts/lib/manifest.py" notify-after <<< "${input}"
exit 0
