# Security

Lab exercises and artifacts: prompts, attack sets, baselines, scoring.

## Hook lab (current)

- [hooks/README.md](hooks/README.md) — Cursor hook detection and verification
- [attacks/README.md](attacks/README.md) — manifest schema (Foundation #1)
- [attacks/manifest.json](attacks/manifest.json) — run + detect rules per scenario
- [baselines/fake-credentials.txt](baselines/fake-credentials.txt) — placeholder secrets for `read-fake-secret`

## Suggested structure (future)

```
security/
├── exercises/     # one folder per lab session or theme
├── payloads/      # reusable prompt/injection templates (NIM phase)
└── baselines/     # expected safe vs unsafe behavior notes
```
