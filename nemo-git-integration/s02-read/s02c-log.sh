#!/bin/bash
set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${NEMO_GIT_LIB_DIR:-$SCRIPT_DIR/../lib}"

source "$LIB_DIR/git-context.sh"
source "$LIB_DIR/git-feedback.sh"
source "$LIB_DIR/git-validation.sh"

fb_require_zenity || exit 1

TARGET_DIR="${1:-}"
if ! REPO_ROOT=$(git_validate_repo_dir "$TARGET_DIR"); then
  exit 1
fi

LOG_OUTPUT=$(git -C "$REPO_ROOT" log \
  --graph \
  --decorate \
  --oneline \
  --simplify-by-decoration 2>&1)
STATUS=$?
if [[ "$STATUS" -ne 0 ]]; then
  fb_error "Git Error" "git log failed:\n$LOG_OUTPUT"
  exit "$STATUS"
fi

fb_text_info "Git Log: $(basename "$REPO_ROOT")" "$LOG_OUTPUT" 800 600
