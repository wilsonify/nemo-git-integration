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
cd "$REPO_ROOT" || {
  fb_error "Directory Error" "Cannot access directory:\n$REPO_ROOT"
  exit 1
}

PREV_FILE="$HOME/.cache/nemo_git_prev_branch"
CUR_FILE="$HOME/.cache/nemo_git_current_branch"
CREATED_FILE="$HOME/.cache/nemo_git_branch_created"

if [[ ! -f "$PREV_FILE" ]] || [[ ! -f "$CUR_FILE" ]]; then
  fb_error "Unbranch Error" "No branch state found to undo."
  exit 1
fi

PREV_BRANCH=$(cat "$PREV_FILE")
CUR_BRANCH=$(cat "$CUR_FILE")
if [[ -z "$PREV_BRANCH" ]] || [[ -z "$CUR_BRANCH" ]]; then
  fb_error "Unbranch Error" "Saved branch state is incomplete."
  exit 1
fi

CURRENT_BRANCH=$(git -C "$REPO_ROOT" rev-parse --abbrev-ref HEAD 2>/dev/null)
if [[ "$CURRENT_BRANCH" != "$CUR_BRANCH" ]]; then
  fb_warning "Branch Mismatch" "Current branch is $CURRENT_BRANCH, expected $CUR_BRANCH. Cannot safely undo."
  exit 1
fi

if ! fb_question "Confirm Undo Branch Switch" "Switch '$REPO_ROOT' back from '$CUR_BRANCH' to '$PREV_BRANCH'?"; then
  exit 0
fi

CREATED="false"
[[ -f "$CREATED_FILE" ]] && CREATED=$(cat "$CREATED_FILE")

OUTPUT=$(git -C "$REPO_ROOT" checkout "$PREV_BRANCH" 2>&1)
STATUS=$?
if [[ "$STATUS" -ne 0 ]]; then
  fb_error "Unbranch Error" "Failed to switch back to '$PREV_BRANCH':\n\n$OUTPUT"
  exit "$STATUS"
fi

if [[ "$CREATED" = "true" ]]; then
  if DEL_OUTPUT=$(git -C "$REPO_ROOT" branch -D "$CUR_BRANCH" 2>&1); then
    fb_info "Unbranch" "Repository: $REPO_ROOT\nDeleted newly created branch '$CUR_BRANCH' and switched back to '$PREV_BRANCH'."
  else
    fb_error "Unbranch Error" "Switched to '$PREV_BRANCH', but could not delete branch '$CUR_BRANCH':\n\n$DEL_OUTPUT"
    exit 1
  fi
else
  fb_info "Unbranch" "Repository: $REPO_ROOT\nSwitched back to previous branch '$PREV_BRANCH'."
fi

rm -f "$PREV_FILE" "$CUR_FILE" "$CREATED_FILE"
