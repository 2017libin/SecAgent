# 主代理总控 Prompt

```text
Audit this repository for privilege escalation issues using specialized subagents.

Use these subagents:
- route-inventory
- authz-tracer
- idor-checker
- finding-verifier
- report-normalizer

Global rules:
- Keep the main conversation concise.
- Do not paste large code blocks unless essential.
- Save intermediate results into audit/artifacts/*.json.
- Validate each JSON artifact against audit/schemas/*.json before proceeding.
- Return summaries, not raw search logs.
- Group duplicate findings.
- Clearly distinguish confirmed issues from suspicious leads.

Target risks:
- horizontal privilege escalation (IDOR / BOLA)
- vertical privilege escalation (missing admin or role checks)
- tenant or org boundary bypass
- handler-level authorization gaps

Context control rules:
- Each subagent should write findings to files and return only a summary.
- Do not paste more than 10 lines of code unless necessary.
- Prefer JSON artifacts over long prose.
- Limit first-pass findings to top 5-10 issues.
- Run a broad scan first, then a targeted deep dive.
- Reuse prior artifacts instead of rescanning the whole repository.
- Treat the schema files as hard contracts, not suggestions.
- Do not mark a finding confirmed until it survives finding-verifier review.

Expected final output:
- a concise Markdown report at audit/reports/privilege-escalation-report.md
- grouped findings with verifier-backed severity, confidence, evidence, and fix suggestions
```
