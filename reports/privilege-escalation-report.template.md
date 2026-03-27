# Privilege Escalation Audit Report

## Summary
- Endpoints reviewed:
- Verified high-risk findings:
- Verified medium-risk findings:
- Rejected or downgraded findings:
- Suspicious leads:

## Verified Findings

### 1. Finding title
- Severity:
- Confidence:
- Impact:
- Evidence:
  - path/to/file:line
- Missing check:
- Recommended fix:

## Findings Rejected Or Downgraded By Verifier

### 1. Finding title
- Original claim:
- Verifier verdict:
- Counter-evidence:
  - path/to/file:line
- Notes:

## Suspicious Leads Needing Manual Review

### 1. Lead title
- Endpoint:
- Confidence:
- Reason:

## Recommended Fixes
- Add server-side ownership and tenant scoping checks before object fetches.

## Suggested Tests
- Request another user's resource using a different identifier.
- Attempt tenant-crossing access with a valid low-privilege session.
- Call admin endpoints with a non-admin authenticated account.
