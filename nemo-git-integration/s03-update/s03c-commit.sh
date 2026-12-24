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

STAGE_ERRORS=()
for FILE in "${SELECTED_FILES[@]}"; do
  if ! OUTPUT=$(git -C "$REPO_ROOT" add -- "$FILE" 2>&1); then
    STAGE_ERRORS+=("$FILE: $OUTPUT")
  fi
done
if [[ "${#STAGE_ERRORS[@]}" -gt 0 ]]; then
  MSG=""
  for e in "${STAGE_ERRORS[@]}"; do MSG+="$e\n"; done
  fb_error "Commit Failed" "Could not stage files for commit:\n\n$MSG"
  exit 1
fi

if ! COMMIT_MSG=$(fb_entry "Git Commit" "Enter a commit message:"); then
  fb_warning "Empty Commit Message" "No commit message entered. Commit aborted."
  exit 1
fi
COMMIT_MSG="${COMMIT_MSG//$'\r'/}"
COMMIT_MSG="${COMMIT_MSG//$'\n'/ }"
if [[ -z "$COMMIT_MSG" ]]; then
  fb_warning "Empty Commit Message" "No commit message entered. Commit aborted."
  exit 1
fi

OUTPUT=$(git -C "$REPO_ROOT" commit -m "$COMMIT_MSG" 2>&1)
STATUS=$?
if [[ "$STATUS" -eq 0 ]]; then
  HASH=$(git -C "$REPO_ROOT" rev-parse --short HEAD 2>/dev/null || printf 'unknown')
  BRANCH=$(git_context_branch "$REPO_ROOT" 2>/dev/null || printf 'unknown')
  fb_info "Commit Successful" "Repository: $REPO_ROOT\nBranch: '$BRANCH'\nCommitted ($HASH):\n\n$COMMIT_MSG"
else
  fb_error "Commit Failed" "There was an error committing your changes:\n\n$OUTPUT"
  exit "$STATUS"
fi
