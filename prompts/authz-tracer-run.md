# Authz Tracer 执行 Prompt

```text
Use the authz-tracer subagent to analyze authorization enforcement for sensitive endpoints.

Prioritize endpoints involving:
- users
- admin
- billing
- orders
- projects
- tenant-scoped resources

For each endpoint, trace:
- authentication
- role checks
- owner checks
- tenant or org checks

Read audit/schemas/authz_map.schema.json first.
Write valid JSON to audit/artifacts/authz_map.json.
Use concrete file references in evidence.
Return only the most important gaps.
```
