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

if ! fb_question "Git Add" "Add selected files to staging?"; then
  exit 0
fi

STAGED=()
ERRORS=()
for file in "${SELECTED_FILES[@]}"; do
  if OUTPUT=$(git -C "$REPO_ROOT" add -- "$file" 2>&1); then
    STAGED+=("$file")
  else
    ERRORS+=("$file: $OUTPUT")
  fi
done

if [[ "${#ERRORS[@]}" -gt 0 ]]; then
  MSG=""
  for e in "${ERRORS[@]}"; do MSG+="$e\n"; done
  if [[ "${#STAGED[@]}" -gt 0 ]]; then
    fb_warning "Add Incomplete" "Some files could not be added:\n\n$MSG"
  else
    fb_error "Git Add Failed" "Could not add selected files:\n\n$MSG"
  fi
  exit 1
fi

if [[ "${#STAGED[@]}" -gt 0 ]]; then
  MSG=""
  for f in "${STAGED[@]}"; do MSG+="$f\n"; done
  BRANCH=$(git_context_branch "$REPO_ROOT" 2>/dev/null || printf 'unknown')
  fb_info "Git Add Successful" "Repository: $REPO_ROOT\nBranch: '$BRANCH'\nStaged the following files:\n$MSG"
else
  fb_warning "Nothing Added" "No files were successfully added."
fi
