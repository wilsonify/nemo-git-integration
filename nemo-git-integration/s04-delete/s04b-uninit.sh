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

if ! git_context_is_standard_repo "$REPO_ROOT"; then
  fb_error "Not Supported" "This folder uses a Git worktree or submodule, or is not the repository root.\n\nRemoving its Git metadata here is not supported.\nRepository root: $REPO_ROOT"
  exit 1
fi

if ! fb_question "Confirm Uninit" "This will permanently delete the .git folder in:\n\n$REPO_ROOT\n\nAll Git history will be lost. Your files will stay.\n\nDo you want to continue?"; then
  fb_info "Uninit Cancelled" "No changes were made."
  exit 0
fi

if OUTPUT=$(rm -rf -- "$REPO_ROOT/.git" 2>&1); then
  fb_info "Git Uninit Success" "Removed .git directory. This folder is no longer a Git repository.\n\n$REPO_ROOT"
else
  fb_error "Git Uninit Failed" "Could not remove the .git directory:\n\n$OUTPUT"
  exit 1
fi
