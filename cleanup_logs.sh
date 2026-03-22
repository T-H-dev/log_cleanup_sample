#!/usr/bin/env bash
set -euo pipefail

show_usage() {
  cat <<'USAGE'
Usage:
  ./cleanup_logs.sh [--apply] [--target-dir DIR]

Options:
  --apply            Actually delete matched files.
  --target-dir DIR   Directory to scan. Default: /var/log
  -h, --help         Show this help.

Behavior:
  - Default is dry-run (list only)
  - Shows disk usage before and after
  - Prints matched files clearly
USAGE
}

APPLY=false
TARGET_DIR="/var/log"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --apply)
      APPLY=true
      shift
      ;;
    --target-dir)
      if [[ $# -lt 2 ]]; then
        echo "Error: --target-dir requires a value" >&2
        exit 1
      fi
      TARGET_DIR="$2"
      shift 2
      ;;
    -h|--help)
      show_usage
      exit 0
      ;;
    *)
      echo "Error: unknown option: $1" >&2
      show_usage >&2
      exit 1
      ;;
  esac
done

if [[ ! -d "$TARGET_DIR" ]]; then
  echo "Error: directory not found: $TARGET_DIR" >&2
  exit 1
fi

patterns=(
  "boot.log-????????"
  "btmp-*"
  "cron-*"
  "maillog-*"
  "messages-*"
  "secure-*"
  "spooler-*"
  "wtmp-*"
  "yum.log-*"
)

shopt -s nullglob
matches=()
for pattern in "${patterns[@]}"; do
  for file in "$TARGET_DIR"/$pattern; do
    matches+=("$file")
  done
done
shopt -u nullglob

echo "Starting log cleanup check..."
echo "Target directory: $TARGET_DIR"

echo
printf 'Disk usage before:\n'
df -h "$TARGET_DIR" || true

echo
if (( ${#matches[@]} == 0 )); then
  echo "No matched files found."
  exit 0
fi

echo "Matched files (${#matches[@]}):"
printf '  %s\n' "${matches[@]}"

echo
if [[ "$APPLY" == false ]]; then
  echo "Dry-run mode: no files were deleted."
  echo "To delete the files, run with --apply"
  exit 0
fi

echo "Apply mode: deleting matched files..."
rm -v -- "${matches[@]}"

echo
printf 'Disk usage after:\n'
df -h "$TARGET_DIR" || true

echo
echo "Cleanup completed."
