# Finding Verifier 执行 Prompt

```text
Use the finding-verifier subagent to adversarially review the strongest privilege-escalation candidates.

Read:
- audit/artifacts/authz_map.json
- audit/artifacts/idor_suspects.json
- audit/schemas/verified_findings.schema.json

For each candidate:
- look for missing context or counter-evidence
- downgrade or reject weak findings
- keep "confirmed" only for findings that still hold after review

Write valid JSON to audit/artifacts/verified_findings.json.
Return only the surviving findings and any important downgrades.
```
