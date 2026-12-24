#!/bin/bash
set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${NEMO_GIT_LIB_DIR:-$SCRIPT_DIR/../lib}"

source "$LIB_DIR/git-context.sh"
source "$LIB_DIR/git-feedback.sh"
source "$LIB_DIR/git-validation.sh"

fb_require_zenity || exit 1

TARGET_DIR="${1:-}"
STATE_DIR="$HOME/.cache/nemo_git_pull_state"

if ! REPO_ROOT=$(git_validate_repo_dir "$TARGET_DIR"); then
  exit 1
fi
cd "$REPO_ROOT" || {
  fb_error "Directory Error" "Cannot access directory:\n$REPO_ROOT"
  exit 1
}

if [[ ! -d "$STATE_DIR" ]]; then
  fb_error "State Missing" "No pull state found to undo."
  exit 1
fi

PULL_HEAD_FILE="$STATE_DIR/head_before_pull"
STASHED_FILE="$STATE_DIR/was_stashed"

if [[ ! -f "$PULL_HEAD_FILE" ]]; then
  fb_error "State Missing" "Missing saved HEAD commit hash."
  exit 1
fi

ORIGINAL_HEAD=$(cat "$PULL_HEAD_FILE")
if ! git -C "$REPO_ROOT" cat-file -e "${ORIGINAL_HEAD}^{commit}" 2>/dev/null; then
  fb_error "State Missing" "Saved HEAD commit '$ORIGINAL_HEAD' was not found in this repository."
  exit 1
fi

WAS_STASHED="false"
[[ -f "$STASHED_FILE" ]] && WAS_STASHED=$(cat "$STASHED_FILE")

CURRENT_HEAD=$(git -C "$REPO_ROOT" rev-parse HEAD 2>/dev/null)
if [[ "$CURRENT_HEAD" = "$ORIGINAL_HEAD" ]]; then
  fb_info "Nothing to Undo" "Current HEAD matches saved state; no pull to undo."
  rm -rf -- "$STATE_DIR"
  exit 0
fi

if ! fb_question "Confirm Undo Pull" "Reset '$REPO_ROOT' back to commit $ORIGINAL_HEAD?\n\nCommits brought by the last pull will be removed."; then
  fb_info "Cancelled" "No changes were made."
  exit 0
fi

OUTPUT=$(git -C "$REPO_ROOT" reset --hard "$ORIGINAL_HEAD" 2>&1)
STATUS=$?
if [[ "$STATUS" -ne 0 ]]; then
  fb_error "Reset Failed" "Failed to reset to $ORIGINAL_HEAD:\n\n$OUTPUT"
  exit "$STATUS"
fi

if [[ "$WAS_STASHED" = "true" ]]; then
  if STASH_OUT=$(git -C "$REPO_ROOT" stash apply 2>&1); then
    fb_info "Unpull Success" "Repository: $REPO_ROOT\nReset to pre-pull state and restored stash."
  else
    fb_warning "Unpull Warning" "Reset succeeded but failed to apply stash:\n\n$STASH_OUT"
  fi
else
  fb_info "Unpull Success" "Repository: $REPO_ROOT\nReset to pre-pull state."
fi

rm -rf -- "$STATE_DIR"
