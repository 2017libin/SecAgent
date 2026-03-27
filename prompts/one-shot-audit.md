Run a one-shot unattended privilege escalation audit for this repository.

Use the installed subagents and execute the audit in this order:
1. route-inventory
2. authz-tracer
3. idor-checker
4. finding-verifier
5. report-normalizer

Goals:
- identify horizontal privilege escalation issues
- identify vertical privilege escalation issues
- identify tenant or org boundary bypass
- identify handler-level authorization gaps

Process requirements:
- do not ask clarifying questions unless the task is impossible to continue
- make reasonable assumptions and continue
- keep the main thread concise
- prefer structured artifacts over long prose
- avoid pasting large code blocks
- reuse previous artifacts instead of rescanning the whole repository when possible
- treat audit/schemas/*.json as hard contracts
- fail closed if an artifact cannot be repaired to match its contract

Required artifact files:
- audit/artifacts/routes.json
- audit/artifacts/authz_map.json
- audit/artifacts/idor_suspects.json
- audit/artifacts/verified_findings.json
- audit/artifacts/scan_manifest.json
- audit/reports/privilege-escalation-report.md

Execution requirements:
- use route-inventory to enumerate routes and middleware
- use authz-tracer to inspect authentication, role checks, owner checks, and tenant checks
- use idor-checker to inspect user-controlled identifiers and direct object access
- use finding-verifier to challenge the strongest findings before anything is marked confirmed
- use report-normalizer to deduplicate findings and write the final report
- validate each JSON artifact against its schema before moving to the next stage
- if validation fails, repair the artifact before continuing

Final response requirements:
- return a concise summary
- include the report path
- include the artifact paths
- include the top verifier-backed findings
- clearly separate verified findings from suspicious leads
