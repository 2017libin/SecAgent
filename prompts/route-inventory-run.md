# Route Inventory 执行 Prompt

```text
Use the route-inventory subagent to enumerate all API endpoints.

Focus on:
- method
- path
- handler
- middlewares
- router composition

Search mainly in:
- src/routes
- src/controllers
- src/api

Read audit/schemas/routes.schema.json first.
Write valid JSON to audit/artifacts/routes.json.
Use only the schema fields.
Return only a concise summary with endpoint counts by module.
```
