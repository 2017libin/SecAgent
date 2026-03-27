# IDOR Checker 执行 Prompt

```text
Use the idor-checker subagent to find horizontal privilege escalation issues.

Focus on patterns such as:
- resource fetched by req.params.id
- missing owner validation
- missing tenant scoping
- similar handlers with inconsistent checks

Read audit/schemas/idor_suspects.schema.json first.
Write valid JSON to audit/artifacts/idor_suspects.json.
Use concrete file references in evidence.
Return only top confirmed or high-confidence findings.
```
