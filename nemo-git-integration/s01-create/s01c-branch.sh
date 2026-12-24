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

PREV_BRANCH=$(git_context_branch "$REPO_ROOT") || PREV_BRANCH="HEAD"

mapfile -t BRANCHES < <(
  {
    git -C "$REPO_ROOT" -c color.ui=false branch -a 2>/dev/null \
      | sed -e 's/^..//' -e 's|^remotes/origin/||' -e '/^HEAD detached/d' \
      | sort -u
    echo "[New Branch]"
  } | awk '!seen[$0]++'
)

if ! BRANCH_NAME=$(zenity --list --editable \
  --title="Git Create/Switch Branch" \
  --text="Select an existing branch or type a new branch name:" \
  --column "Branches" "${BRANCHES[@]}"); then
  exit 0
fi
BRANCH_NAME="${BRANCH_NAME//$'\r'/}"
[[ -n "$BRANCH_NAME" ]] || exit 0

if [[ "$BRANCH_NAME" = "[New Branch]" ]]; then
  if ! BRANCH_NAME=$(fb_entry "Git Create Branch" "Enter the new branch name"); then
    exit 0
  fi
  BRANCH_NAME="${BRANCH_NAME//$'\r'/}"
  [[ -n "$BRANCH_NAME" ]] || exit 0
  OUTPUT=$(git -C "$REPO_ROOT" checkout -b "$BRANCH_NAME" 2>&1)
  STATUS=$?
  CREATED="true"
  if [[ "$STATUS" -ne 0 ]]; then
    fb_error "Git Branch Failed" "Could not create branch '$BRANCH_NAME':\n\n$OUTPUT"
    exit "$STATUS"
  fi
  SUCCESS_TITLE="Branch Created"
  SUCCESS_TEXT="Repository: $REPO_ROOT\nCreated and switched to branch '$BRANCH_NAME'.\nPrevious branch: $PREV_BRANCH"
else
  OUTPUT=$(git -C "$REPO_ROOT" checkout "$BRANCH_NAME" 2>&1)
  STATUS=$?
  CREATED="false"
  if [[ "$STATUS" -ne 0 ]]; then
    fb_error "Git Branch Failed" "Could not switch to branch '$BRANCH_NAME':\n\n$OUTPUT"
    exit "$STATUS"
  fi
  SUCCESS_TITLE="Branch Switched"
  SUCCESS_TEXT="Repository: $REPO_ROOT\nSwitched to branch '$BRANCH_NAME'.\nPrevious branch: $PREV_BRANCH"
fi

mkdir -p "$HOME/.cache"
printf '%s\n' "$PREV_BRANCH" > "$HOME/.cache/nemo_git_prev_branch"
printf '%s\n' "$BRANCH_NAME" > "$HOME/.cache/nemo_git_current_branch"
printf '%s\n' "$CREATED" > "$HOME/.cache/nemo_git_branch_created"
fb_info "$SUCCESS_TITLE" "$SUCCESS_TEXT"
