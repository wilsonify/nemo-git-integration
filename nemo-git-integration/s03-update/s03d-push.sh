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
  fb_error "Detached HEAD" "HEAD is detached. Check out a branch before pushing."
  exit 1
fi
CURRENT_BRANCH=$(git -C "$REPO_ROOT" rev-parse --abbrev-ref HEAD 2>/dev/null)
if [[ -z "$CURRENT_BRANCH" ]] || [[ "$CURRENT_BRANCH" = "HEAD" ]]; then
  fb_error "Detached HEAD" "HEAD is detached. Check out a branch before pushing."
  exit 1
fi

UPSTREAM_SET=$(git_context_upstream "$REPO_ROOT" || true)

if [[ -z "$UPSTREAM_SET" ]]; then
  mapfile -t REMOTES < <(git_context_remotes "$REPO_ROOT")
  if [[ "${#REMOTES[@]}" -eq 0 ]]; then
    fb_error "No Remote" "No remote configured. Please add a remote before pushing."
    exit 1
  fi
  if [[ "${#REMOTES[@]}" -eq 1 ]]; then
    REMOTE="${REMOTES[0]}"
  else
    if ! REMOTE=$(fb_list "Select Remote" "Choose the remote to push to:" "Remote" "${REMOTES[@]}"); then
      exit 0
    fi
    [[ -n "$REMOTE" ]] || exit 0
  fi

  if ! fb_question "Set Upstream?" "Upstream is not set for branch '$CURRENT_BRANCH'.\nDo you want to push to '$REMOTE' and set the upstream?"; then
    fb_info "Push Cancelled" "Push was cancelled."
    exit 0
  fi

  OUTPUT=$(git -C "$REPO_ROOT" push --set-upstream "$REMOTE" "$CURRENT_BRANCH" 2>&1)
  STATUS=$?
  if [[ "$STATUS" -eq 0 ]]; then
    fb_info "Push Successful" "Repository: $REPO_ROOT\nBranch '$CURRENT_BRANCH' pushed to '$REMOTE' and upstream set."
  else
    fb_error "Push Failed" "Failed to push branch '$CURRENT_BRANCH' to '$REMOTE':\n\n$OUTPUT"
    exit "$STATUS"
  fi
else
  OUTPUT=$(git -C "$REPO_ROOT" push 2>&1)
  STATUS=$?
  if [[ "$STATUS" -eq 0 ]]; then
    fb_info "Push Successful" "Repository: $REPO_ROOT\nBranch '$CURRENT_BRANCH' pushed to '$UPSTREAM_SET'."
  else
    fb_error "Push Failed" "Failed to push '$CURRENT_BRANCH' to '$UPSTREAM_SET':\n\n$OUTPUT"
    exit "$STATUS"
  fi
fi
