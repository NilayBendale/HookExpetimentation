#!/usr/bin/env bash
# Run this via the Cursor Agent (not a plain external terminal) so hooks fire.
# The command line must contain "lab-hook-trigger" (matches .cursor/hooks.json).
set -euo pipefail

echo "lab-hook-trigger: intentional hook access at $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "If Cursor hooks are enabled, logs/hook-access.jsonl should get a new line."
