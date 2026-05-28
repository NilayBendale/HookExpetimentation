# Monitoring

Capture what the lab sends and receives: latency, tokens, guardrail hits, anomalies.

Ideas:

- Request/response redaction rules before writing to `logs/`
- Prometheus/Grafana or simple structured JSON logs
- Correlation IDs tying `security/` runs to log files
