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

STATUS_OUTPUT=$(git -C "$REPO_ROOT" status 2>&1)
STATUS=$?
if [[ "$STATUS" -ne 0 ]]; then
  fb_error "Git Error" "git status failed:\n$STATUS_OUTPUT"
  exit "$STATUS"
fi

fb_text_info "Git Status: $(basename "$REPO_ROOT")" "$STATUS_OUTPUT" 600 400
