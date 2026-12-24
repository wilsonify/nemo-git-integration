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

BRANCH=$(git_context_branch "$REPO_ROOT") || BRANCH="current"
if ! UPSTREAM=$(git_context_upstream "$REPO_ROOT"); then
  fb_error "No Upstream" "Branch '$BRANCH' has no upstream branch.\nPush it first (Git > Push) to set an upstream."
  exit 1
fi

STASH_BEFORE=false
if ! git_context_is_clean "$REPO_ROOT"; then
  if ! fb_question "Uncommitted Changes" "You have local changes. Stash before pulling?"; then
    exit 0
  fi
  STASH_BEFORE=true
fi

FETCH_MSG=$(git -C "$REPO_ROOT" fetch 2>&1)
STATUS=$?
if [[ "$STATUS" -ne 0 ]]; then
  fb_error "Git Fetch Failed" "$FETCH_MSG"
  exit "$STATUS"
fi

if [[ "$STASH_BEFORE" = true ]]; then
  STASH_MSG=$(git -C "$REPO_ROOT" stash push -u 2>&1)
  STATUS=$?
  if [[ "$STATUS" -ne 0 ]]; then
    fb_error "Stash Failed" "$STASH_MSG"
    exit "$STATUS"
  fi
fi

STATE_DIR="$HOME/.cache/nemo_git_pull_state"
mkdir -p "$STATE_DIR"
git -C "$REPO_ROOT" rev-parse HEAD > "$STATE_DIR/head_before_pull"
printf '%s\n' "$STASH_BEFORE" > "$STATE_DIR/was_stashed"

PULL_MSG=$(git -C "$REPO_ROOT" pull --rebase 2>&1)
PULL_STATUS=$?

if [[ "$STASH_BEFORE" = true ]]; then
  if ! STASH_POP_MSG=$(git -C "$REPO_ROOT" stash pop 2>&1); then
    fb_warning "Stash Restore Failed" "The pull ran, but restoring stashed changes failed.\nYour changes are still in the Git stash.\n\n$STASH_POP_MSG"
  fi
fi

if [[ "$PULL_STATUS" -eq 0 ]]; then
  fb_info "Git Pull Successful" "Pulled into '$BRANCH' from '$UPSTREAM'.\nRepository: $REPO_ROOT\n\n$PULL_MSG"
else
  fb_error "Git Pull Error" "Pull into '$BRANCH' failed:\n\n$PULL_MSG"
  exit "$PULL_STATUS"
fi
