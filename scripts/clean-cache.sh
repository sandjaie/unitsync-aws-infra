#!/usr/bin/env bash
# Remove local OpenTofu/Terragrunt cache directories and optional artifacts.
#
# Usage:
#   ./scripts/clean-cache.sh              # interactive cleanup
#   ./scripts/clean-cache.sh -y           # skip confirmation
#   ./scripts/clean-cache.sh --dry-run    # show what would be removed
#   ./scripts/clean-cache.sh --include-locks -y
#
# By default this removes:
#   - .terraform/ directories
#   - .terragrunt-cache/ directories
#   - crash.log and crash.*.log files
#   - *.tfplan files
#
# With --include-locks it also removes .terraform.lock.hcl files except
# bootstrap/.terraform.lock.hcl, which is committed to the repo.

set -euo pipefail

usage() {
  cat <<'EOF'
Usage: clean-cache.sh [options]

Options:
  -y, --yes            Remove files without prompting
  -n, --dry-run        Print paths that would be removed
      --include-locks  Also remove .terraform.lock.hcl (keeps bootstrap lock file)
  -h, --help           Show this help
EOF
}

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "${script_dir}/.." && pwd)"

dry_run=0
assume_yes=0
include_locks=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    -y | --yes)
      assume_yes=1
      shift
      ;;
    -n | --dry-run)
      dry_run=1
      shift
      ;;
    --include-locks)
      include_locks=1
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

declare -a targets=()

collect_targets() {
  while IFS= read -r path; do
    targets+=("$path")
  done < <(
    find "${repo_root}" \
      \( -path "${repo_root}/.git/*" -o -path "${repo_root}/.git" \) -prune -o \
      \( -type d \( -name .terraform -o -name .terragrunt-cache \) -print \) -o \
      \( -type f \( -name 'crash.log' -o -name 'crash.*.log' -o -name '*.tfplan' \) -print \)
  )

  if [[ "${include_locks}" -eq 1 ]]; then
    while IFS= read -r path; do
      targets+=("$path")
    done < <(
      find "${repo_root}" \
        \( -path "${repo_root}/.git/*" -o -path "${repo_root}/.git" \) -prune -o \
        -type f -name .terraform.lock.hcl ! -path "${repo_root}/bootstrap/.terraform.lock.hcl" -print
    )
  fi
}

remove_target() {
  local path="$1"
  if [[ "${dry_run}" -eq 1 ]]; then
    printf 'would remove: %s\n' "${path#"${repo_root}/"}"
    return 0
  fi

  rm -rf "${path}"
  printf 'removed: %s\n' "${path#"${repo_root}/"}"
}

collect_targets

if [[ "${#targets[@]}" -eq 0 ]]; then
  echo "No cache artifacts found under ${repo_root}."
  exit 0
fi

echo "Found ${#targets[@]} cache artifact(s) under ${repo_root}:"
printf '  - %s\n' "${targets[@]#"${repo_root}/"}"

if [[ "${dry_run}" -eq 1 ]]; then
  echo
  echo "Dry run only. Re-run without --dry-run to delete."
  exit 0
fi

if [[ "${assume_yes}" -ne 1 ]]; then
  echo
  read -r -p "Remove these files and directories? [y/N] " reply
  case "${reply}" in
    y | Y | yes | YES) ;;
    *)
      echo "Aborted."
      exit 0
      ;;
  esac
fi

echo
for path in "${targets[@]}"; do
  remove_target "${path}"
done

echo
echo "Cache cleanup complete."
