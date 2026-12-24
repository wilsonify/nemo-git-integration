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

mapfile -t REMOTES < <(git_context_remotes "$REPO_ROOT")
if [[ "${#REMOTES[@]}" -eq 0 ]]; then
  fb_error "No Remotes" "No Git remotes found in this repository."
  exit 1
fi

if [[ "${#REMOTES[@]}" -eq 1 ]]; then
  REMOTE="${REMOTES[0]}"
else
  if ! REMOTE=$(fb_list "Select Remote" "Choose the remote to fetch from:" "Remote" "${REMOTES[@]}"); then
    fb_info "Cancelled" "No remote selected. Fetch aborted."
    exit 0
  fi
  if [[ -z "$REMOTE" ]]; then
    fb_info "Cancelled" "No remote selected. Fetch aborted."
    exit 0
  fi
fi

OUTPUT=$(git -C "$REPO_ROOT" fetch "$REMOTE" 2>&1)
STATUS=$?
if [[ "$STATUS" -eq 0 ]]; then
  fb_info "Fetch Complete" "Fetched from '$REMOTE' successfully."
else
  fb_error "Git Fetch Error" "Failed to fetch from '$REMOTE':\n$OUTPUT"
  exit "$STATUS"
fi
