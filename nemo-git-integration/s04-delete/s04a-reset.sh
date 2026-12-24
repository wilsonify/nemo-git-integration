#!/bin/bash
set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${NEMO_GIT_LIB_DIR:-$SCRIPT_DIR/../lib}"

source "$LIB_DIR/git-context.sh"
source "$LIB_DIR/git-feedback.sh"
source "$LIB_DIR/git-validation.sh"

fb_require_zenity || exit 1

TARGET_DIR="${1:-}"
shift || true
SELECTED_FILES=()
for file in "$@"; do
  SELECTED_FILES+=("$(git_context_abs_path "$TARGET_DIR" "$file")")
done

if ! REPO_ROOT=$(git_validate_repo_dir "$TARGET_DIR"); then
  exit 1
fi
git_validate_selected_files "${#SELECTED_FILES[@]}" || exit 1

if ! fb_question "Confirm Reset" "Discard local changes in the selected files?\n\nRepository: $REPO_ROOT\n\nThis cannot be undone."; then
  fb_info "Reset Cancelled" "No changes were made."
  exit 0
fi

RESTORED=()
ERRORS=()
for FILE in "${SELECTED_FILES[@]}"; do
  if OUTPUT=$(git -C "$REPO_ROOT" restore --source=HEAD --staged --worktree -- "$FILE" 2>&1); then
    RESTORED+=("$FILE")
  elif OUTPUT=$(git -C "$REPO_ROOT" restore --staged -- "$FILE" 2>&1); then
    RESTORED+=("$FILE (unstaged; file kept)")
  else
    ERRORS+=("$FILE: $OUTPUT")
  fi
done

if [[ "${#ERRORS[@]}" -eq 0 ]]; then
  BRANCH=$(git_context_branch "$REPO_ROOT" 2>/dev/null || printf 'unknown')
  fb_info "Restore Complete" "Restored the selected files in '$REPO_ROOT' to their last committed state.\nBranch: '$BRANCH'"
else
  MSG=""
  for e in "${ERRORS[@]}"; do MSG+="$e\n"; done
  fb_error "Restore Incomplete" "Some files could not be restored:\n\n$MSG"
  exit 1
fi
