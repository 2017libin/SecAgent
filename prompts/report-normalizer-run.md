# Report Normalizer 执行 Prompt

```text
Use the report-normalizer subagent to consolidate the privilege escalation audit.

Read:
- audit/artifacts/routes.json
- audit/artifacts/authz_map.json
- audit/artifacts/idor_suspects.json
- audit/artifacts/verified_findings.json
- audit/artifacts/scan_manifest.json

Produce:
- audit/reports/privilege-escalation-report.md

Classify findings into:
- verified findings
- findings rejected or downgraded by verifier
- suspicious but unconfirmed

Follow the report structure in audit/reports/privilege-escalation-report.template.md.
```
