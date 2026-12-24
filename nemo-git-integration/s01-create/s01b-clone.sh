#!/bin/bash
set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${NEMO_GIT_LIB_DIR:-$SCRIPT_DIR/../lib}"

source "$LIB_DIR/git-context.sh"
source "$LIB_DIR/git-feedback.sh"
source "$LIB_DIR/git-validation.sh"

fb_require_zenity || exit 1

DEST="${1:-}"
git_validate_writable_directory "$DEST" || exit 1
DEST="$(cd "$DEST" && pwd -P)" || exit 1

if ! REPO_URL=$(fb_entry "Git Clone" "Enter the Git repository URL:"); then
  exit 0
fi
if [[ -z "$REPO_URL" ]]; then
  fb_error "No URL Entered" "You must enter a repository URL."
  exit 1
fi
if [[ ! "$REPO_URL" =~ ^(https?|git|ssh):// ]] && [[ ! "$REPO_URL" =~ ^git@ ]] && [[ ! "$REPO_URL" =~ ^/ ]]; then
  fb_error "Invalid URL" "Invalid repository URL format:\n$REPO_URL"
  exit 1
fi

REPO_NAME=$(basename -s .git "$REPO_URL" | tr -cd 'a-zA-Z0-9._-')
[[ -n "$REPO_NAME" ]] || REPO_NAME="repository"
CLONE_PATH="$DEST/$REPO_NAME"

if [[ -e "$CLONE_PATH" ]]; then
  fb_error "Clone Target Exists" "The folder already exists:\n$CLONE_PATH"
  exit 1
fi

OUTPUT=$(git clone -- "$REPO_URL" "$CLONE_PATH" 2>&1)
STATUS=$?
if [[ "$STATUS" -eq 0 ]]; then
  fb_info "Clone Success" "Repository cloned successfully to:\n$CLONE_PATH"
else
  fb_error "Clone Failed" "Git reported an error:\n$OUTPUT"
  exit "$STATUS"
fi
