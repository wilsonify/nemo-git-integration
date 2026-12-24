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

if ! fb_question "Git Unstage" "Unstage selected files?"; then
  exit 0
fi

UNSTAGED=()
ERRORS=()
for file in "${SELECTED_FILES[@]}"; do
  if OUTPUT=$(git -C "$REPO_ROOT" restore --staged -- "$file" 2>&1); then
    UNSTAGED+=("$file")
  elif OUTPUT=$(git -C "$REPO_ROOT" reset -q HEAD -- "$file" 2>&1); then
    UNSTAGED+=("$file")
  else
    ERRORS+=("$file: $OUTPUT")
  fi
done

if [[ "${#ERRORS[@]}" -gt 0 ]]; then
  MSG=""
  for e in "${ERRORS[@]}"; do MSG+="$e\n"; done
  if [[ "${#UNSTAGED[@]}" -gt 0 ]]; then
    fb_warning "Unstage Incomplete" "Some files could not be unstaged:\n\n$MSG"
  else
    fb_error "Git Unstage Failed" "Could not unstage selected files:\n\n$MSG"
  fi
  exit 1
fi

if [[ "${#UNSTAGED[@]}" -gt 0 ]]; then
  MSG=""
  for f in "${UNSTAGED[@]}"; do MSG+="$f\n"; done
  fb_info "Git Unstage Successful" "Unstaged the following files:\n$MSG"
else
  fb_warning "Nothing Unstaged" "No files were successfully unstaged."
fi
