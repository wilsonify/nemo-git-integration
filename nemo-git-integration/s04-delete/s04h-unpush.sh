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

if git_context_is_detached "$REPO_ROOT"; then
  fb_error "Detached HEAD" "HEAD is detached. Check out a branch before undoing a push."
  exit 1
fi
BRANCH=$(git -C "$REPO_ROOT" rev-parse --abbrev-ref HEAD 2>/dev/null)
if [[ -z "$BRANCH" ]] || [[ "$BRANCH" = "HEAD" ]]; then
  fb_error "Detached HEAD" "HEAD is detached. Check out a branch before undoing a push."
  exit 1
fi

if ! UPSTREAM=$(git_context_upstream "$REPO_ROOT"); then
  fb_error "No Upstream" "Branch '$BRANCH' has no upstream to unpush from."
  exit 1
fi

REMOTE="${UPSTREAM%%/*}"
REMOTE_BRANCH="${UPSTREAM#*/}"
if [[ -z "$REMOTE" ]] || [[ -z "$REMOTE_BRANCH" ]]; then
  fb_error "No Upstream" "Could not read the upstream remote for branch '$BRANCH'."
  exit 1
fi

if ! NUM_COMMITS=$(fb_entry "Undo Git Push" "How many commits do you want to unpush from '$UPSTREAM'?\nThis rewrites history on the remote with --force-with-lease." "1"); then
  exit 0
fi
NUM_COMMITS="${NUM_COMMITS//$'\r'/}"
if [[ ! "$NUM_COMMITS" =~ ^[1-9][0-9]*$ ]]; then
  fb_error "Invalid Input" "Please enter a valid number of commits (1 or more)."
  exit 1
fi

if ! git -C "$REPO_ROOT" rev-parse --verify --quiet "HEAD~${NUM_COMMITS}^{commit}" >/dev/null; then
  fb_error "Invalid Input" "This repository does not have $NUM_COMMITS commit(s) before HEAD."
  exit 1
fi

if ! fb_question "Confirm Unpush" "Repository: $REPO_ROOT\n\nThis will remove the last $NUM_COMMITS commit(s) from remote branch '$UPSTREAM' using --force-with-lease.\n\nProceed?"; then
  exit 0
fi

OUTPUT=$(git -C "$REPO_ROOT" push --force-with-lease "$REMOTE" "HEAD~${NUM_COMMITS}:refs/heads/${REMOTE_BRANCH}" 2>&1)
STATUS=$?
if [[ "$STATUS" -eq 0 ]]; then
  fb_info "Unpush Successful" "Last $NUM_COMMITS commit(s) removed from remote '$UPSTREAM'."
else
  fb_error "Unpush Failed" "Unpush to '$UPSTREAM' failed:\n\n$OUTPUT\n\nThe remote may have moved. Fetch and try again."
  exit "$STATUS"
fi
