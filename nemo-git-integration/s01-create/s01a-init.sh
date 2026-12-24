#!/bin/bash
set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${NEMO_GIT_LIB_DIR:-$SCRIPT_DIR/../lib}"

source "$LIB_DIR/git-context.sh"
source "$LIB_DIR/git-feedback.sh"
source "$LIB_DIR/git-validation.sh"

fb_require_zenity || exit 1

TARGET_DIR="${1:-}"
git_validate_directory "$TARGET_DIR" || exit 1
TARGET_DIR="$(cd "$TARGET_DIR" && pwd -P)" || exit 1

if git_context_is_repo "$TARGET_DIR"; then
  ROOT=$(git_context_repo_root "$TARGET_DIR" || printf '%s' "$TARGET_DIR")
  fb_error "Already a Git Repository" "'$TARGET_DIR' is already inside the Git repository:\n$ROOT"
  exit 1
fi

OUTPUT=$(git -C "$TARGET_DIR" init 2>&1)
STATUS=$?
if [[ "$STATUS" -eq 0 ]]; then
  fb_info "Git Init Success" "Initialized empty Git repository in:\n$TARGET_DIR/.git"
else
  fb_error "Git Init Failed" "Could not initialize Git repository in:\n$TARGET_DIR\n\n$OUTPUT"
  exit "$STATUS"
fi
