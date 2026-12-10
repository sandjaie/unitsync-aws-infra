#!/usr/bin/env bash
# Soft-pause / resume UnitSync environment runtime cost drivers (ECS + RDS).
#
# Spec: docs/superpowers/specs/2026-07-18-staging-cost-pause-design.md
#
# Usage:
#   aws sso login --profile unitsync-staging-admin
#   ./scripts/env-cost-pause.sh status --env staging
#   ./scripts/env-cost-pause.sh down --env staging
#   ./scripts/env-cost-pause.sh up --env staging
#
# Interactive menus appear when command/--env are omitted and stdout is a TTY.

set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "${script_dir}/.." && pwd)"

# --------------------------------------------------------------------------- #
# Defaults / globals
# --------------------------------------------------------------------------- #

COMMAND=""
ENV_NAME=""
PROFILE_OVERRIDE=""
ASSUME_YES=0
USE_COLOR=1

REGION="ap-south-1"
ECS_WAIT_TIMEOUT_SEC=600
RDS_WAIT_TIMEOUT_SEC=1800
POLL_INTERVAL_SEC=5

# Populated by resolve_env
ACCOUNT_ID=""
DEFAULT_PROFILE=""
NAME_PREFIX=""
ECS_CLUSTER=""
ECS_SERVICE=""
RDS_INSTANCE=""
PAUSE_SUPPORTED=0
REFUSE_REASON=""

# --------------------------------------------------------------------------- #
# Help
# --------------------------------------------------------------------------- #

usage() {
  cat <<'EOF'
UnitSync soft cost pause — pause/resume ECS + RDS for unused environments.

Usage:
  ./scripts/env-cost-pause.sh <command> [options]
  ./scripts/env-cost-pause.sh              # interactive (TTY)

Commands:
  down      Scale ECS to 0 and stop RDS
  up        Start RDS and scale ECS to 1
  status    Show current runtime state
  help      Show this help

Options:
  --env <name>       staging (v1). production/shared/management refused.
  --profile <name>   Override AWS profile for the env
  --yes, -y          Skip confirmation prompts
  --no-color         Disable ANSI colors
  -h, --help         Show this help

Environment:
  STAGING_PROFILE    Override default profile for --env staging
  NO_COLOR           Disable colors when set

Auth:
  aws sso login --profile unitsync-staging-admin
  Commands run as: AWS_PROFILE=<profile> aws ...

Caveats:
  - Does not stop ALB or ElastiCache billing.
  - Stopped RDS auto-restarts after 7 days; re-run down if still idle.
  - Pause is outside Terraform; terragrunt apply on backend-service
    restores desired_count >= 1.
  - Staging in-process workers/cron are offline while paused.
EOF
}

# --------------------------------------------------------------------------- #
# TTY / color / UI
# --------------------------------------------------------------------------- #

is_tty() {
  [[ -t 1 ]]
}

is_stdin_tty() {
  [[ -t 0 ]]
}

init_color() {
  if [[ -n "${NO_COLOR:-}" ]] || [[ "${USE_COLOR}" -eq 0 ]] || ! is_tty; then
    USE_COLOR=0
    C_RESET=""
    C_BOLD=""
    C_DIM=""
    C_RED=""
    C_GREEN=""
    C_YELLOW=""
    C_CYAN=""
    return
  fi
  C_RESET=$'\033[0m'
  C_BOLD=$'\033[1m'
  C_DIM=$'\033[2m'
  C_RED=$'\033[31m'
  C_GREEN=$'\033[32m'
  C_YELLOW=$'\033[33m'
  C_CYAN=$'\033[36m'
}

c_bold() { printf '%s%s%s' "${C_BOLD}" "$*" "${C_RESET}"; }
c_dim() { printf '%s%s%s' "${C_DIM}" "$*" "${C_RESET}"; }
c_red() { printf '%s%s%s' "${C_RED}" "$*" "${C_RESET}"; }
c_green() { printf '%s%s%s' "${C_GREEN}" "$*" "${C_RESET}"; }
c_yellow() { printf '%s%s%s' "${C_YELLOW}" "$*" "${C_RESET}"; }
c_cyan() { printf '%s%s%s' "${C_CYAN}" "$*" "${C_RESET}"; }

hr() {
  printf '%s\n' "$(c_dim "────────────────────────────────────────────────────────")"
}

header() {
  local title="$1"
  hr
  printf ' %s\n' "$(c_bold "${title}")"
  hr
}

die() {
  printf '%s %s\n' "$(c_red "ERROR")" "$*" >&2
  exit 1
}

info() {
  printf '%s %s\n' "$(c_cyan "→")" "$*"
}

ok() {
  printf '%s %s\n' "$(c_green "✓")" "$*"
}

warn() {
  printf '%s %s\n' "$(c_yellow "!")" "$*"
}

# --------------------------------------------------------------------------- #
# Env registry
# --------------------------------------------------------------------------- #

resolve_env() {
  local env="$1"
  case "${env}" in
    staging | stg)
      ENV_NAME="staging"
      ACCOUNT_ID="${UNITSYNC_STAGING_ACCOUNT_ID:?Set UNITSYNC_STAGING_ACCOUNT_ID before selecting this environment}"
      DEFAULT_PROFILE="${STAGING_PROFILE:-unitsync-staging-admin}"
      NAME_PREFIX="us-stg-ap-south-1"
      ECS_CLUSTER="${NAME_PREFIX}-ecs-cluster-main-reg-01"
      ECS_SERVICE="${NAME_PREFIX}-ecs-service-backend-api-reg-01"
      RDS_INSTANCE="${NAME_PREFIX}-rds-postgres-core-reg-01"
      PAUSE_SUPPORTED=1
      REFUSE_REASON=""
      ;;
    production | prod)
      ENV_NAME="production"
      ACCOUNT_ID="${UNITSYNC_PRODUCTION_ACCOUNT_ID:?Set UNITSYNC_PRODUCTION_ACCOUNT_ID before selecting this environment}"
      DEFAULT_PROFILE="unitsync-production-admin"
      PAUSE_SUPPORTED=0
      REFUSE_REASON="production pause is refused in v1 (safety)"
      ;;
    shared)
      ENV_NAME="shared"
      ACCOUNT_ID="${UNITSYNC_SHARED_ACCOUNT_ID:?Set UNITSYNC_SHARED_ACCOUNT_ID before selecting this environment}"
      DEFAULT_PROFILE="unitsync-shared-admin"
      PAUSE_SUPPORTED=0
      REFUSE_REASON="shared has no ECS/RDS workload to pause"
      ;;
    management | mgmt)
      ENV_NAME="management"
      ACCOUNT_ID="${UNITSYNC_MANAGEMENT_ACCOUNT_ID:?Set UNITSYNC_MANAGEMENT_ACCOUNT_ID before selecting this environment}"
      DEFAULT_PROFILE="unitsync-management-admin"
      PAUSE_SUPPORTED=0
      REFUSE_REASON="management has no application runtime to pause"
      ;;
    *)
      die "Unknown environment '${env}'. Use: staging"
      ;;
  esac
}

resolved_profile() {
  if [[ -n "${PROFILE_OVERRIDE}" ]]; then
    printf '%s' "${PROFILE_OVERRIDE}"
    return
  fi
  # STAGING_PROFILE is applied inside resolve_env for staging defaults.
  printf '%s' "${DEFAULT_PROFILE}"
}

# --------------------------------------------------------------------------- #
# AWS helpers
# --------------------------------------------------------------------------- #

aws_cli() {
  local profile
  profile="$(resolved_profile)"
  AWS_PROFILE="${profile}" aws --region "${REGION}" "$@"
}

ensure_auth() {
  local profile identity account arn
  profile="$(resolved_profile)"

  if ! identity="$(aws_cli sts get-caller-identity --output text --query 'Account' 2>/dev/null)"; then
    warn "SSO session missing or expired for profile $(c_bold "${profile}")."
    printf '\n'
    printf 'Run:\n'
    printf '  %s\n' "$(c_bold "aws sso login --profile ${profile}")"
    printf '\n'
    if is_stdin_tty && is_tty; then
      local answer
      printf 'Login now? [Y/n] '
      read -r answer || true
      answer="${answer:-Y}"
      case "${answer}" in
        Y | y | yes | YES)
          AWS_PROFILE="${profile}" aws sso login --profile "${profile}"
          ;;
        *)
          die "Re-run after: aws sso login --profile ${profile}"
          ;;
      esac
      if ! identity="$(aws_cli sts get-caller-identity --output text --query 'Account' 2>/dev/null)"; then
        die "Still unauthenticated for profile ${profile}"
      fi
    else
      die "Re-run after: aws sso login --profile ${profile}"
    fi
  fi

  account="${identity}"
  if [[ "${account}" != "${ACCOUNT_ID}" ]]; then
    arn="$(aws_cli sts get-caller-identity --output text --query 'Arn' 2>/dev/null || true)"
    die "Profile ${profile} is account ${account}, expected ${ACCOUNT_ID} for ${ENV_NAME}. Identity: ${arn}"
  fi
  ok "Authenticated as $(c_dim "${account}") via $(c_bold "${profile}")"
}

# --------------------------------------------------------------------------- #
# Resource state
# --------------------------------------------------------------------------- #

ecs_counts() {
  # prints: desired running pending
  local out
  if ! out="$(
    aws_cli ecs describe-services \
      --cluster "${ECS_CLUSTER}" \
      --services "${ECS_SERVICE}" \
      --query 'services[0].[desiredCount,runningCount,pendingCount]' \
      --output text 2>/dev/null
  )"; then
    printf 'missing missing missing'
    return
  fi
  if [[ -z "${out}" || "${out}" == "None" || "${out}" == *"None"* ]]; then
    printf 'missing missing missing'
    return
  fi
  # shellcheck disable=SC2086
  set -- ${out}
  printf '%s %s %s' "${1:-missing}" "${2:-missing}" "${3:-missing}"
}

rds_status() {
  local out
  if ! out="$(
    aws_cli rds describe-db-instances \
      --db-instance-identifier "${RDS_INSTANCE}" \
      --query 'DBInstances[0].DBInstanceStatus' \
      --output text 2>/dev/null
  )"; then
    printf 'missing'
    return
  fi
  if [[ -z "${out}" || "${out}" == "None" ]]; then
    printf 'missing'
    return
  fi
  printf '%s' "${out}"
}

compute_mode() {
  local desired="$1" running="$2" rds="$3"

  if [[ "${desired}" == "missing" || "${rds}" == "missing" ]]; then
    printf 'UNKNOWN'
    return
  fi

  case "${rds}" in
    starting | stopping | creating | modifying | backing-up | configuring-enhanced-monitoring | storage-optimization | storage-full)
      printf 'TRANSITIONING'
      return
      ;;
  esac

  if [[ "${desired}" == "0" && "${running}" == "0" && "${rds}" == "stopped" ]]; then
    printf 'PAUSED'
    return
  fi

  if [[ "${desired}" != "0" && "${running}" != "0" && "${rds}" == "available" ]]; then
    printf 'RUNNING'
    return
  fi

  if [[ "${desired}" != "0" && "${running}" == "0" ]] || [[ "${rds}" == "starting" || "${rds}" == "stopping" ]]; then
    printf 'TRANSITIONING'
    return
  fi

  printf 'PARTIAL'
}

color_mode() {
  local mode="$1"
  case "${mode}" in
    RUNNING) c_green "${mode}" ;;
    PAUSED) c_yellow "${mode}" ;;
    TRANSITIONING) c_yellow "${mode}" ;;
    PARTIAL) c_yellow "${mode}" ;;
    *) c_red "${mode}" ;;
  esac
}

short_name() {
  # keep last meaningful suffix for table width
  local name="$1"
  local max="${2:-36}"
  if ((${#name} <= max)); then
    printf '%s' "${name}"
    return
  fi
  printf '…%s' "${name:$((${#name} - max + 1))}"
}

print_status_panel() {
  local desired running pending rds mode profile
  read -r desired running pending <<<"$(ecs_counts)"
  rds="$(rds_status)"
  mode="$(compute_mode "${desired}" "${running}" "${rds}")"
  profile="$(resolved_profile)"

  header "UnitSync cost pause · ${ENV_NAME}"
  printf ' %-10s %s\n' "Account" "${ACCOUNT_ID}"
  printf ' %-10s %s\n' "Profile" "${profile}"
  printf ' %-10s %s\n' "Region" "${REGION}"
  printf ' %-10s %s\n' "Mode" "$(color_mode "${mode}")"
  printf '\n'
  printf ' %-34s  %s\n' "Resource" "State"
  printf ' %s  %s\n' "$(c_dim "──────────────────────────────────")" "$(c_dim "────────────────")"
  printf ' %-34s  %s\n' \
    "ECS $(short_name "${ECS_SERVICE}" 30)" \
    "desired=${desired}  running=${running}  pending=${pending}"
  printf ' %-34s  %s\n' \
    "RDS $(short_name "${RDS_INSTANCE}" 30)" \
    "${rds}"
  printf '\n'
  printf ' %s %s\n' "$(c_dim "Still billing:")" "$(c_dim "ALB · ElastiCache · CloudFront · S3")"
  if [[ "${mode}" == "PAUSED" || "${mode}" == "PARTIAL" ]]; then
    printf ' %s\n' "$(c_dim "RDS auto-starts after 7 days when stopped. Re-run down if still idle.")"
    printf ' %s\n' "$(c_dim "terragrunt apply on backend-service restores ECS desired_count >= 1.")"
  fi
  hr
}

progress_line() {
  local msg="$1"
  if is_tty; then
    printf '\r%s %-70s' "$(c_cyan "…")" "${msg}"
  else
    printf '%s %s\n' "$(c_cyan "…")" "${msg}"
  fi
}

clear_progress_line() {
  if is_tty; then
    printf '\r%-72s\r' ""
  fi
}

wait_ecs_running() {
  local want_min="$1"
  local want_desired="$2"
  local elapsed=0
  local desired running pending

  while ((elapsed < ECS_WAIT_TIMEOUT_SEC)); do
    read -r desired running pending <<<"$(ecs_counts)"
    progress_line "ECS desired=${desired} running=${running} pending=${pending} (${elapsed}s)"
    if [[ "${desired}" != "missing" && "${desired}" == "${want_desired}" ]]; then
      if ((want_min == 0)); then
        if [[ "${running}" == "0" ]]; then
          clear_progress_line
          ok "ECS scaled to 0"
          return 0
        fi
      else
        if [[ "${running}" != "missing" && "${running}" -ge "${want_min}" ]]; then
          clear_progress_line
          ok "ECS running=${running}"
          return 0
        fi
      fi
    fi
    sleep "${POLL_INTERVAL_SEC}"
    elapsed=$((elapsed + POLL_INTERVAL_SEC))
  done
  clear_progress_line
  warn "Timed out waiting for ECS (desired=${want_desired}, running>=${want_min}). Check console and retry."
  return 1
}

wait_rds_status() {
  local want="$1"
  local elapsed=0
  local status

  while ((elapsed < RDS_WAIT_TIMEOUT_SEC)); do
    status="$(rds_status)"
    progress_line "RDS status=${status} (${elapsed}s)"
    if [[ "${status}" == "${want}" ]]; then
      clear_progress_line
      ok "RDS is ${want}"
      return 0
    fi
    if [[ "${status}" == "missing" ]]; then
      clear_progress_line
      die "RDS instance not found: ${RDS_INSTANCE}"
    fi
    sleep "${POLL_INTERVAL_SEC}"
    elapsed=$((elapsed + POLL_INTERVAL_SEC))
  done
  clear_progress_line
  warn "Timed out waiting for RDS to become ${want}. Check console and retry status/up."
  return 1
}

# --------------------------------------------------------------------------- #
# Interactive
# --------------------------------------------------------------------------- #

prompt_command() {
  printf '\n%s\n' "$(c_bold "What do you want to do?")"
  printf '  1) down    — pause ECS + RDS\n'
  printf '  2) up      — resume RDS + ECS\n'
  printf '  3) status  — show state\n'
  printf '  4) quit\n'
  printf 'Choice [3]: '
  local choice
  read -r choice || true
  choice="${choice:-3}"
  case "${choice}" in
    1 | down | d) COMMAND="down" ;;
    2 | up | u) COMMAND="up" ;;
    3 | status | s) COMMAND="status" ;;
    4 | quit | q) exit 0 ;;
    *) die "Invalid choice: ${choice}" ;;
  esac
}

prompt_env() {
  printf '\n%s\n' "$(c_bold "Environment")"
  printf '  1) staging     — supported\n'
  printf '  2) production  — %s\n' "$(c_dim "refused in v1")"
  printf '  3) shared      — %s\n' "$(c_dim "n/a")"
  printf '  4) management  — %s\n' "$(c_dim "n/a")"
  printf 'Choice [1]: '
  local choice
  read -r choice || true
  choice="${choice:-1}"
  case "${choice}" in
    1 | staging | stg) ENV_NAME="staging" ;;
    2 | production | prod) ENV_NAME="production" ;;
    3 | shared) ENV_NAME="shared" ;;
    4 | management | mgmt) ENV_NAME="management" ;;
    *) die "Invalid choice: ${choice}" ;;
  esac
}

confirm_action() {
  local action="$1"
  local default_no="$2"
  local prompt answer

  print_status_panel
  printf '\n'
  case "${action}" in
    down)
      info "Will set ECS desired=0, then stop RDS ${RDS_INSTANCE}"
      warn "ALB and ElastiCache keep billing."
      ;;
    up)
      info "Will start RDS (may take several minutes), then set ECS desired=1"
      ;;
  esac
  printf '\n'

  if [[ "${ASSUME_YES}" -eq 1 ]]; then
    return 0
  fi
  if ! is_stdin_tty; then
    die "Confirmation required but stdin is not a TTY. Re-run with --yes."
  fi

  if [[ "${default_no}" -eq 1 ]]; then
    prompt="Proceed with $(c_bold "$(printf '%s' "${action}" | tr '[:lower:]' '[:upper:]')")? [y/N] "
  else
    prompt="Proceed with $(c_bold "$(printf '%s' "${action}" | tr '[:lower:]' '[:upper:]')")? [Y/n] "
  fi
  printf '%s' "${prompt}"
  read -r answer || true
  if [[ "${default_no}" -eq 1 ]]; then
    case "${answer}" in
      y | Y | yes | YES) return 0 ;;
      *) die "Aborted." ;;
    esac
  else
    answer="${answer:-Y}"
    case "${answer}" in
      y | Y | yes | YES) return 0 ;;
      *) die "Aborted." ;;
    esac
  fi
}

# --------------------------------------------------------------------------- #
# Commands
# --------------------------------------------------------------------------- #

cmd_status() {
  ensure_auth
  print_status_panel
}

cmd_down() {
  ensure_auth
  confirm_action "down" 1

  local desired running pending rds
  read -r desired running pending <<<"$(ecs_counts)"
  rds="$(rds_status)"

  if [[ "${desired}" == "missing" ]]; then
    die "ECS service not found: ${ECS_SERVICE} (cluster ${ECS_CLUSTER})"
  fi
  if [[ "${rds}" == "missing" ]]; then
    die "RDS instance not found: ${RDS_INSTANCE}"
  fi

  if [[ "${desired}" != "0" ]]; then
    info "Scaling ECS service to desired count 0…"
    aws_cli ecs update-service \
      --cluster "${ECS_CLUSTER}" \
      --service "${ECS_SERVICE}" \
      --desired-count 0 \
      --output text \
      --query 'service.serviceName' >/dev/null
    if ! wait_ecs_running 0 0; then
      print_status_panel
      die "ECS did not drain to 0 within timeout; RDS left unchanged. Retry down."
    fi
  else
    ok "ECS already desired=0"
  fi

  # Re-read RDS in case it changed while waiting on ECS.
  rds="$(rds_status)"
  case "${rds}" in
    available)
      info "Stopping RDS…"
      aws_cli rds stop-db-instance \
        --db-instance-identifier "${RDS_INSTANCE}" \
        --output text \
        --query 'DBInstance.DBInstanceStatus' >/dev/null
      if ! wait_rds_status "stopped"; then
        print_status_panel
        die "RDS did not reach stopped within timeout. Retry status/down."
      fi
      ;;
    stopped)
      ok "RDS already stopped"
      ;;
    stopping)
      info "RDS already stopping; waiting…"
      if ! wait_rds_status "stopped"; then
        print_status_panel
        die "RDS did not reach stopped within timeout. Retry status/down."
      fi
      ;;
    *)
      print_status_panel
      die "RDS status is '${rds}'; cannot stop yet. Wait and retry down."
      ;;
  esac

  printf '\n'
  print_status_panel
  ok "Down complete (soft pause)."
}

cmd_up() {
  ensure_auth
  confirm_action "up" 0

  local desired running pending rds
  read -r desired running pending <<<"$(ecs_counts)"
  rds="$(rds_status)"

  if [[ "${desired}" == "missing" ]]; then
    die "ECS service not found: ${ECS_SERVICE} (cluster ${ECS_CLUSTER})"
  fi
  if [[ "${rds}" == "missing" ]]; then
    die "RDS instance not found: ${RDS_INSTANCE}"
  fi

  case "${rds}" in
    stopped)
      info "Starting RDS…"
      aws_cli rds start-db-instance \
        --db-instance-identifier "${RDS_INSTANCE}" \
        --output text \
        --query 'DBInstance.DBInstanceStatus' >/dev/null
      wait_rds_status "available" || die "RDS did not become available; ECS left unchanged."
      ;;
    available)
      ok "RDS already available"
      ;;
    starting)
      info "RDS already starting; waiting…"
      wait_rds_status "available" || die "RDS did not become available; ECS left unchanged."
      ;;
    *)
      die "RDS status is '${rds}'; cannot start yet. Wait and re-run up."
      ;;
  esac

  if [[ "${desired}" != "1" ]]; then
    info "Scaling ECS service to desired count 1…"
    aws_cli ecs update-service \
      --cluster "${ECS_CLUSTER}" \
      --service "${ECS_SERVICE}" \
      --desired-count 1 \
      --output text \
      --query 'service.serviceName' >/dev/null
  else
    ok "ECS already desired=1"
  fi
  if ! wait_ecs_running 1 1; then
    print_status_panel
    die "ECS did not reach running>=1 within timeout. RDS is up; retry up or check the service."
  fi

  printf '\n'
  print_status_panel
  ok "Up complete. ALB/ElastiCache were never paused."
}

refuse_if_unsupported() {
  if [[ "${PAUSE_SUPPORTED}" -eq 1 ]]; then
    return 0
  fi
  header "UnitSync cost pause · ${ENV_NAME}"
  printf ' %s\n' "$(c_red "Refused")"
  printf ' %s\n' "${REFUSE_REASON}"
  printf '\n'
  printf ' Soft pause is supported for: %s\n' "$(c_bold "staging")"
  hr
  exit 1
}

# --------------------------------------------------------------------------- #
# Args
# --------------------------------------------------------------------------- #

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      down | up | status | help)
        COMMAND="$1"
        shift
        ;;
      --env)
        [[ $# -ge 2 ]] || die "--env requires a value"
        ENV_NAME="$2"
        shift 2
        ;;
      --profile)
        [[ $# -ge 2 ]] || die "--profile requires a value"
        PROFILE_OVERRIDE="$2"
        shift 2
        ;;
      --yes | -y)
        ASSUME_YES=1
        shift
        ;;
      --no-color)
        USE_COLOR=0
        shift
        ;;
      -h | --help)
        COMMAND="help"
        shift
        ;;
      *)
        die "Unknown argument: $1 (try --help)"
        ;;
    esac
  done
}

main() {
  parse_args "$@"
  init_color

  if [[ "${COMMAND}" == "help" ]]; then
    usage
    exit 0
  fi

  # Interactive fill-ins
  if [[ -z "${COMMAND}" ]]; then
    if is_stdin_tty && is_tty; then
      prompt_command
    else
      die "Command required (down|up|status). Use --help."
    fi
  fi

  if [[ -z "${ENV_NAME}" ]]; then
    if is_stdin_tty && is_tty && [[ "${ASSUME_YES}" -eq 0 ]]; then
      prompt_env
    else
      die "--env is required in non-interactive mode (e.g. --env staging)"
    fi
  fi

  resolve_env "${ENV_NAME}"
  refuse_if_unsupported

  case "${COMMAND}" in
    status) cmd_status ;;
    down) cmd_down ;;
    up) cmd_up ;;
    *) die "Unknown command: ${COMMAND}" ;;
  esac
}

main "$@"
