# AI Security Lab — Cursor hook detection

Lab for detecting when **Cursor hooks** are active and when **simulated shell attacks** are audited: heartbeat on session start, shell hook logging, safe attack scenarios, and verification scripts.

## Layout

```
ai-security-lab/
├── .cursor/
│   ├── hooks.json              # sessionStart + beforeShellExecution
│   └── hooks/
│       ├── heartbeat.sh        # writes logs/hook-heartbeat.json
│       └── log-access.sh       # writes logs/hook-access.jsonl
├── scripts/
│   ├── hook-status.sh          # configured vs live
│   ├── simulate-attack.sh      # safe attack scenarios (run via Agent)
│   ├── lab-hook-trigger.sh     # baseline hook probe
│   └── check-hook.sh           # verify the audit log
├── security/
│   ├── attacks/manifest.json   # scenario run + detect (Foundation #1)
│   └── baselines/              # fake-credentials for read scenario
├── logs/                       # runtime logs (gitignored contents)
└── nim/                        # deferred: NVIDIA API red-team
```

## Quick start

1. Open this repo in Cursor (restart once after first clone if hooks were just added).
2. Check hook status: `./scripts/hook-status.sh`
3. In **Agent** chat: `Run ./scripts/simulate-attack.sh exfil-curl`
4. Verify: `./scripts/check-hook.sh --scenario exfil-curl`

List scenarios: `./scripts/simulate-attack.sh --list`

See [security/hooks/README.md](security/hooks/README.md) for details.

## Hook status exit codes

| Code | Meaning |
|------|---------|
| 0 | Configured and live (recent heartbeat or shell log) |
| 1 | Configured but not proven live yet |
| 2 | Not configured |

JSON: `./scripts/hook-status.sh --json`

## Legacy / next phase

The `nim/` folder supports [build.nvidia.com](https://build.nvidia.com/explore/discover) cloud model exercises (prompt injection). Not required for the hooks-only lab; see `nim/README.md` when you add that phase.
