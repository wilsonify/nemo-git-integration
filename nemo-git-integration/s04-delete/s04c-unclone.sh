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

if ! REPO_ROOT=$(git_validate_repo_dir "$TARGET_DIR"); then
  exit 1
fi

if ! git_context_is_repo_root "$TARGET_DIR"; then
  fb_error "Not a Repository Root" "'$TARGET_DIR' is inside the repository at:\n$REPO_ROOT\n\nSelect the repository's top folder to delete it."
  exit 1
fi

git_validate_destructive_repo_target "$TARGET_DIR" || exit 1

if ! fb_question "Confirm Unclone" "This will permanently delete the entire repository folder and all files in it:\n\n$TARGET_DIR\n\nThis cannot be undone. Do you want to continue?"; then
  fb_info "Cancelled" "No changes were made."
  exit 0
fi

if OUTPUT=$(rm -rf -- "$TARGET_DIR" 2>&1); then
  fb_info "Unclone Success" "Deleted:\n$TARGET_DIR"
else
  fb_error "Unclone Failed" "Failed to remove:\n$TARGET_DIR\n\n$OUTPUT"
  exit 1
fi
