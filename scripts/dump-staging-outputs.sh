#!/usr/bin/env bash
# Dump Terragrunt outputs for shared registry and staging stacks.
#
# Usage:
#   ./scripts/dump-staging-outputs.sh              # JSON array (default)
#   ./scripts/dump-staging-outputs.sh --flat       # key=value lines per stack
#   ./scripts/dump-staging-outputs.sh --json       # explicit JSON (same as default)
#
# Profiles default to UnitSync Identity Center admin roles. Override if needed:
#   SHARED_PROFILE=unitsync-shared-admin STAGING_PROFILE=unitsync-staging-admin \
#     ./scripts/dump-staging-outputs.sh
#
# Log in before running:
#   aws sso login --profile unitsync-shared-admin
#   aws sso login --profile unitsync-staging-admin

set -euo pipefail

usage() {
  cat <<'EOF'
Usage: dump-staging-outputs.sh [options]

Options:
      --json   Emit a JSON array of {stack, profile, outputs} (default)
      --flat   Emit key=value lines grouped by stack (applied stacks only)
  -h, --help   Show this help

Environment:
  SHARED_PROFILE   AWS profile for envs/shared/registry (default: unitsync-shared-admin)
  STAGING_PROFILE  AWS profile for envs/staging/* (default: unitsync-staging-admin)
EOF
}

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "${script_dir}/.." && pwd)"

shared_profile="${SHARED_PROFILE:-unitsync-shared-admin}"
staging_profile="${STAGING_PROFILE:-unitsync-staging-admin}"

format="json"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --json)
      format="json"
      shift
      ;;
    --flat)
      format="flat"
      shift
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if ! command -v terragrunt >/dev/null 2>&1; then
  echo "terragrunt is required but not found in PATH" >&2
  exit 1
fi

if [[ "${format}" == "json" ]] && ! command -v jq >/dev/null 2>&1; then
  echo "jq is required for --json output but not found in PATH" >&2
  exit 1
fi

# Speed up repeated runs after the first init per stack.
export TG_PROVIDER_CACHE=1
export TG_DEPENDENCY_FETCH_OUTPUT_FROM_STATE=1

declare -a entries=(
  "${shared_profile}:envs/shared/registry"
  "${staging_profile}:envs/staging/network"
  "${staging_profile}:envs/staging/certificates"
  "${staging_profile}:envs/staging/postgres"
  "${staging_profile}:envs/staging/cache"
  "${staging_profile}:envs/staging/storage"
  "${staging_profile}:envs/staging/messaging"
  "${staging_profile}:envs/staging/app-config"
  "${staging_profile}:envs/staging/ingress"
  "${staging_profile}:envs/staging/backend-service"
  "${staging_profile}:envs/staging/frontend-cac"
  "${staging_profile}:envs/staging/frontend-platform"
  "${staging_profile}:envs/staging/frontend-docs"
  "${staging_profile}:envs/staging/observability"
)

dump_stack_json() {
  local profile="$1"
  local stack="$2"
  local out err_file

  err_file="$(mktemp)"
  if ! out="$(
    cd "${repo_root}/${stack}"
    AWS_PROFILE="${profile}" terragrunt output -json 2>"${err_file}"
  )"; then
    jq -n \
      --arg stack "${stack}" \
      --arg profile "${profile}" \
      --arg error "$(tr '\n' ';' <"${err_file}")" \
      '{stack: $stack, profile: $profile, outputs: null, error: $error}'
    rm -f "${err_file}"
    return 0
  fi
  rm -f "${err_file}"

  jq -n \
    --arg stack "${stack}" \
    --arg profile "${profile}" \
    --argjson outputs "${out}" \
    '{stack: $stack, profile: $profile, outputs: $outputs}'
}

dump_stack_flat() {
  local profile="$1"
  local stack="$2"
  local out err_file

  printf '# %s (%s)\n' "${stack}" "${profile}"

  # Keep stdout (the JSON) and stderr (Terragrunt's INFO/warning logs, e.g.
  # from TG_PROVIDER_CACHE's cache-server banner) separate. Merging them
  # with 2>&1 corrupts the JSON and makes every stack look "not applied".
  err_file="$(mktemp)"
  if ! out="$(
    cd "${repo_root}/${stack}"
    AWS_PROFILE="${profile}" terragrunt output -json 2>"${err_file}"
  )"; then
    printf 'ERROR=%s\n\n' "$(tr '\n' ';' <"${err_file}")"
    rm -f "${err_file}"
    return 0
  fi
  rm -f "${err_file}"

  if ! jq -e 'length > 0' >/dev/null 2>&1 <<<"${out}"; then
    printf 'ERROR=stack not applied (no outputs)\n\n'
    return 0
  fi

  jq -r 'to_entries[] | "\(.key)=\(.value.value)"' <<<"${out}"
  printf '\n'
}

if [[ "${format}" == "flat" ]]; then
  for entry in "${entries[@]}"; do
    IFS=: read -r profile stack <<<"${entry}"
    dump_stack_flat "${profile}" "${stack}"
  done
  exit 0
fi

json_lines=()
for entry in "${entries[@]}"; do
  IFS=: read -r profile stack <<<"${entry}"
  json_lines+=("$(dump_stack_json "${profile}" "${stack}")")
done

printf '%s\n' "${json_lines[@]}" | jq -s .
