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

LAST_COMMIT_HASH=$(git -C "$REPO_ROOT" log -1 --pretty=format:%H 2>/dev/null)
if [[ -z "$LAST_COMMIT_HASH" ]]; then
  fb_error "No Commits" "This repository has no commits to undo."
  exit 1
fi
if ! git -C "$REPO_ROOT" rev-parse --verify --quiet "${LAST_COMMIT_HASH}~1" >/dev/null; then
  fb_error "Cannot Undo First Commit" "The last commit is the first commit.\nUse Unstage Selected and Discard Changes instead."
  exit 1
fi
LAST_COMMIT_MSG=$(git -C "$REPO_ROOT" log -1 --pretty=format:%s 2>/dev/null)

MATCH=false
for FILE in "${SELECTED_FILES[@]}"; do
  REL_PATH=$(git_context_rel_path "$REPO_ROOT" "$FILE") || continue
  if git -C "$REPO_ROOT" diff-tree --no-commit-id --name-only -r "$LAST_COMMIT_HASH" -- "$REL_PATH" | grep -q .; then
    MATCH=true
    break
  fi
done

if [[ "$MATCH" != true ]]; then
  fb_error "No Matching Commit" "The last commit does not include the selected files. Cannot uncommit safely."
  exit 1
fi

if ! fb_question "Confirm Undo Commit" "Undo the last commit in '$REPO_ROOT'?\n\nCommit message:\n$LAST_COMMIT_MSG\n\nYour changes will stay staged."; then
  exit 0
fi

OUTPUT=$(git -C "$REPO_ROOT" reset --soft HEAD~1 2>&1)
STATUS=$?
if [[ "$STATUS" -eq 0 ]]; then
  BRANCH=$(git_context_branch "$REPO_ROOT" 2>/dev/null || printf 'unknown')
  fb_info "Uncommit Successful" "Last commit has been undone on '$BRANCH'.\nYour changes are now staged."
else
  fb_error "Uncommit Failed" "Failed to undo the last commit:\n\n$OUTPUT"
  exit "$STATUS"
fi
