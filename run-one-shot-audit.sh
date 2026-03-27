#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="${1:-}"

if [[ -z "${REPO_DIR}" ]]; then
  echo "Usage: bash ${SCRIPT_DIR}/run-one-shot-audit.sh /path/to/repo" >&2
  exit 1
fi

if [[ ! -d "${REPO_DIR}" ]]; then
  echo "Repository directory not found: ${REPO_DIR}" >&2
  exit 1
fi

if ! command -v claude >/dev/null 2>&1; then
  echo "claude command not found in PATH" >&2
  exit 1
fi

if ! command -v python3 >/dev/null 2>&1; then
  echo "python3 command not found in PATH" >&2
  exit 1
fi

MODEL="${MODEL:-sonnet}"
EFFORT="${EFFORT:-medium}"
PERMISSION_MODE="${CLAUDE_PERMISSION_MODE:-acceptEdits}"
PROMPT_VERSION="${PROMPT_VERSION:-v2-hardened}"
MAX_BUDGET_USD="${MAX_BUDGET_USD:-}"
STAGE_MAX_BUDGET_USD="${STAGE_MAX_BUDGET_USD:-}"

ROUTE_ALLOWED_TOOLS="${ROUTE_ALLOWED_TOOLS:-Read,Grep,Glob,Bash}"
AUTHZ_ALLOWED_TOOLS="${AUTHZ_ALLOWED_TOOLS:-Read,Grep,Glob}"
IDOR_ALLOWED_TOOLS="${IDOR_ALLOWED_TOOLS:-Read,Grep,Glob}"
VERIFY_ALLOWED_TOOLS="${VERIFY_ALLOWED_TOOLS:-Read,Grep,Glob}"
REPORT_ALLOWED_TOOLS="${REPORT_ALLOWED_TOOLS:-Read,Glob}"

TOTAL_STAGE_COUNT=5
if [[ -n "${STAGE_MAX_BUDGET_USD}" ]]; then
  EFFECTIVE_STAGE_BUDGET_USD="${STAGE_MAX_BUDGET_USD}"
elif [[ -n "${MAX_BUDGET_USD}" ]]; then
  EFFECTIVE_STAGE_BUDGET_USD="$(python3 -c 'import sys; total=float(sys.argv[1]); count=int(sys.argv[2]); print(f"{max(total / count, 0.01):.2f}")' "${MAX_BUDGET_USD}" "${TOTAL_STAGE_COUNT}")"
else
  EFFECTIVE_STAGE_BUDGET_USD=""
fi

mkdir -p "${REPO_DIR}/.claude/agents"
mkdir -p "${REPO_DIR}/audit/artifacts" "${REPO_DIR}/audit/reports" "${REPO_DIR}/audit/logs" "${REPO_DIR}/audit/schemas"
cp "${SCRIPT_DIR}"/agents/*.md "${REPO_DIR}/.claude/agents/"
cp "${SCRIPT_DIR}"/schemas/*.json "${REPO_DIR}/audit/schemas/"
cp "${SCRIPT_DIR}/reports/privilege-escalation-report.template.md" "${REPO_DIR}/audit/reports/privilege-escalation-report.template.md"

cd "${REPO_DIR}"

MAIN_LOG="audit/reports/one-shot-run.log"
exec > >(tee "${MAIN_LOG}") 2>&1

MANIFEST_PATH="audit/artifacts/scan_manifest.json"
MANIFEST_SCHEMA_PATH="audit/schemas/scan_manifest.schema.json"
ROUTES_SCHEMA_PATH="audit/schemas/routes.schema.json"
AUTHZ_SCHEMA_PATH="audit/schemas/authz_map.schema.json"
IDOR_SCHEMA_PATH="audit/schemas/idor_suspects.schema.json"
VERIFIED_SCHEMA_PATH="audit/schemas/verified_findings.schema.json"
REPORT_TEMPLATE_PATH="audit/reports/privilege-escalation-report.template.md"

if git -C "${REPO_DIR}" rev-parse HEAD >/dev/null 2>&1; then
  REPO_COMMIT="$(git -C "${REPO_DIR}" rev-parse HEAD)"
else
  REPO_COMMIT="no-git-commit"
fi

validate_manifest() {
  python3 "${SCRIPT_DIR}/scripts/validate_json_artifact.py" "${MANIFEST_SCHEMA_PATH}" "${MANIFEST_PATH}" >/dev/null
}

init_manifest() {
  python3 "${SCRIPT_DIR}/scripts/manage_scan_manifest.py" init "${MANIFEST_PATH}" \
    --repo-root "${REPO_DIR}" \
    --repo-commit "${REPO_COMMIT}" \
    --model "${MODEL}" \
    --effort "${EFFORT}" \
    --permission-mode "${PERMISSION_MODE}" \
    --prompt-version "${PROMPT_VERSION}"
  validate_manifest
}

record_stage() {
  local stage_name="$1"
  local prompt_file="$2"
  local artifact_path="$3"
  local schema_path="$4"
  local log_path="$5"
  local allowed_tools="$6"
  local status="$7"
  local attempt="$8"
  local validation_errors_text="$9"
  local notes_text="${10}"

  local cmd=(
    python3 "${SCRIPT_DIR}/scripts/manage_scan_manifest.py" stage "${MANIFEST_PATH}"
    --name "${stage_name}"
    --prompt-file "${prompt_file}"
    --artifact-path "${artifact_path}"
    --schema-path "${schema_path}"
    --log-path "${log_path}"
    --allowed-tools "${allowed_tools}"
    --status "${status}"
    --attempt "${attempt}"
  )

  while IFS= read -r line; do
    [[ -n "${line}" ]] && cmd+=(--validation-error "${line}")
  done <<< "${validation_errors_text}"

  while IFS= read -r line; do
    [[ -n "${line}" ]] && cmd+=(--note "${line}")
  done <<< "${notes_text}"

  "${cmd[@]}"
  validate_manifest
}

finalize_manifest() {
  local status="$1"
  local notes_text="$2"
  local cmd=(
    python3 "${SCRIPT_DIR}/scripts/manage_scan_manifest.py" finalize "${MANIFEST_PATH}"
    --status "${status}"
  )

  while IFS= read -r line; do
    [[ -n "${line}" ]] && cmd+=(--note "${line}")
  done <<< "${notes_text}"

  "${cmd[@]}"
  validate_manifest
}

fail_run() {
  local message="$1"
  echo "ERROR: ${message}" >&2
  if [[ -f "${MANIFEST_PATH}" ]]; then
    finalize_manifest "failed" "${message}"
  fi
  exit 1
}

run_claude_prompt() {
  local prompt_content="$1"
  local allowed_tools="$2"
  local log_path="$3"

  local cmd=(
    claude
    -p
    "${prompt_content}"
    --model
    "${MODEL}"
    --effort
    "${EFFORT}"
    --allowedTools
    "${allowed_tools}"
    --permission-mode
    "${PERMISSION_MODE}"
    --output-format
    text
    --no-session-persistence
  )

  if [[ -n "${EFFECTIVE_STAGE_BUDGET_USD}" ]]; then
    cmd+=(
      --max-budget-usd
      "${EFFECTIVE_STAGE_BUDGET_USD}"
    )
  fi

  "${cmd[@]}" | tee "${log_path}"
}

validate_output() {
  local validator_kind="$1"
  local artifact_path="$2"
  local schema_path="$3"
  local validation_log="$4"

  if [[ "${validator_kind}" == "json" ]]; then
    if python3 "${SCRIPT_DIR}/scripts/validate_json_artifact.py" "${schema_path}" "${artifact_path}" >"${validation_log}" 2>&1; then
      cat "${validation_log}"
      return 0
    fi
  else
    if python3 "${SCRIPT_DIR}/scripts/validate_report.py" "${artifact_path}" "${schema_path}" >"${validation_log}" 2>&1; then
      cat "${validation_log}"
      return 0
    fi
  fi

  cat "${validation_log}" >&2
  return 1
}

build_repair_prompt() {
  local stage_name="$1"
  local original_prompt="$2"
  local artifact_path="$3"
  local schema_path="$4"
  local validation_errors="$5"

  cat <<EOF
Repair the artifact for the ${stage_name} stage.

Original stage instructions:
${original_prompt}

Target artifact:
- ${artifact_path}

Schema or output contract:
- ${schema_path}

Validation errors:
${validation_errors}

Rules:
- Do not rescan the entire repository unless the artifact is unusable.
- Preserve valid evidence already present whenever possible.
- If the artifact is beyond repair, rewrite only the target artifact within the stage's original scope.
- Overwrite only the target artifact.
- Return only a concise summary of what you repaired and any remaining uncertainty.
EOF
}

run_stage() {
  local stage_name="$1"
  local prompt_file="$2"
  local artifact_path="$3"
  local schema_path="$4"
  local allowed_tools="$5"
  local validator_kind="$6"

  local prompt_content
  local stage_log="audit/logs/${stage_name}.log"
  local repair_log="audit/logs/${stage_name}.repair.log"
  local validation_log="audit/logs/${stage_name}.validation.log"
  local validation_errors
  local repair_prompt

  prompt_content="$(<"${prompt_file}")"

  echo
  echo "==> Stage: ${stage_name}"
  echo "Prompt: ${prompt_file}"
  echo "Artifact: ${artifact_path}"
  echo "Allowed tools: ${allowed_tools}"

  if ! run_claude_prompt "${prompt_content}" "${allowed_tools}" "${stage_log}"; then
    record_stage \
      "${stage_name}" \
      "${prompt_file}" \
      "${artifact_path}" \
      "${schema_path}" \
      "${stage_log}" \
      "${allowed_tools}" \
      "failed" \
      "1" \
      "" \
      "claude execution failed before validation"
    fail_run "Stage ${stage_name} failed during execution. See ${stage_log}"
  fi

  if validate_output "${validator_kind}" "${artifact_path}" "${schema_path}" "${validation_log}"; then
    record_stage \
      "${stage_name}" \
      "${prompt_file}" \
      "${artifact_path}" \
      "${schema_path}" \
      "${stage_log}" \
      "${allowed_tools}" \
      "passed" \
      "1" \
      "" \
      "artifact validated on first attempt"
    return 0
  fi

  validation_errors="$(<"${validation_log}")"
  repair_prompt="$(build_repair_prompt "${stage_name}" "${prompt_content}" "${artifact_path}" "${schema_path}" "${validation_errors}")"

  echo "Validation failed for ${stage_name}. Running one repair pass."
  if ! run_claude_prompt "${repair_prompt}" "${allowed_tools}" "${repair_log}"; then
    record_stage \
      "${stage_name}" \
      "${prompt_file}" \
      "${artifact_path}" \
      "${schema_path}" \
      "${repair_log}" \
      "${allowed_tools}" \
      "failed" \
      "2" \
      "${validation_errors}" \
      $'repair execution failed\ninitial attempt log: audit/logs/'"${stage_name}"$'.log'
    fail_run "Stage ${stage_name} failed during repair execution. See ${repair_log}"
  fi

  if validate_output "${validator_kind}" "${artifact_path}" "${schema_path}" "${validation_log}"; then
    record_stage \
      "${stage_name}" \
      "${prompt_file}" \
      "${artifact_path}" \
      "${schema_path}" \
      "${repair_log}" \
      "${allowed_tools}" \
      "repaired" \
      "2" \
      "${validation_errors}" \
      $'artifact repaired after validation failure\ninitial attempt log: audit/logs/'"${stage_name}"$'.log'
    return 0
  fi

  validation_errors="$(<"${validation_log}")"
  record_stage \
    "${stage_name}" \
    "${prompt_file}" \
    "${artifact_path}" \
    "${schema_path}" \
    "${repair_log}" \
    "${allowed_tools}" \
    "failed" \
    "2" \
    "${validation_errors}" \
    $'artifact remained invalid after repair\ninitial attempt log: audit/logs/'"${stage_name}"$'.log'
  fail_run "Stage ${stage_name} failed validation twice. See ${validation_log}"
}

echo "Running staged privilege-escalation audit in ${REPO_DIR}"
echo "Model: ${MODEL}"
echo "Effort: ${EFFORT}"
echo "Permission mode: ${PERMISSION_MODE}"
echo "Prompt version: ${PROMPT_VERSION}"
if [[ -n "${EFFECTIVE_STAGE_BUDGET_USD}" ]]; then
  echo "Per-stage budget cap: ${EFFECTIVE_STAGE_BUDGET_USD} USD"
fi

init_manifest

run_stage "route-inventory" "${SCRIPT_DIR}/prompts/route-inventory-run.md" "audit/artifacts/routes.json" "${ROUTES_SCHEMA_PATH}" "${ROUTE_ALLOWED_TOOLS}" "json"
run_stage "authz-tracer" "${SCRIPT_DIR}/prompts/authz-tracer-run.md" "audit/artifacts/authz_map.json" "${AUTHZ_SCHEMA_PATH}" "${AUTHZ_ALLOWED_TOOLS}" "json"
run_stage "idor-checker" "${SCRIPT_DIR}/prompts/idor-checker-run.md" "audit/artifacts/idor_suspects.json" "${IDOR_SCHEMA_PATH}" "${IDOR_ALLOWED_TOOLS}" "json"
run_stage "finding-verifier" "${SCRIPT_DIR}/prompts/finding-verifier-run.md" "audit/artifacts/verified_findings.json" "${VERIFIED_SCHEMA_PATH}" "${VERIFY_ALLOWED_TOOLS}" "json"
run_stage "report-normalizer" "${SCRIPT_DIR}/prompts/report-normalizer-run.md" "audit/reports/privilege-escalation-report.md" "${REPORT_TEMPLATE_PATH}" "${REPORT_ALLOWED_TOOLS}" "report"

finalize_manifest "completed" "all stages completed and validated"

echo
echo "Artifacts:"
echo "  ${REPO_DIR}/audit/artifacts/routes.json"
echo "  ${REPO_DIR}/audit/artifacts/authz_map.json"
echo "  ${REPO_DIR}/audit/artifacts/idor_suspects.json"
echo "  ${REPO_DIR}/audit/artifacts/verified_findings.json"
echo "  ${REPO_DIR}/audit/artifacts/scan_manifest.json"
echo "Schemas:"
echo "  ${REPO_DIR}/audit/schemas/routes.schema.json"
echo "  ${REPO_DIR}/audit/schemas/authz_map.schema.json"
echo "  ${REPO_DIR}/audit/schemas/idor_suspects.schema.json"
echo "  ${REPO_DIR}/audit/schemas/verified_findings.schema.json"
echo "  ${REPO_DIR}/audit/schemas/scan_manifest.schema.json"
echo "Report:"
echo "  ${REPO_DIR}/audit/reports/privilege-escalation-report.md"
echo "  ${REPO_DIR}/audit/reports/privilege-escalation-report.template.md"
echo "Logs:"
echo "  ${REPO_DIR}/audit/reports/one-shot-run.log"
echo "  ${REPO_DIR}/audit/logs/"
