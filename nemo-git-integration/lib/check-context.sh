#!/bin/bash
# check-context.sh - Nemo action visibility check.
# Usage: check-context.sh MODE PATH [PATH...]
# Exit 0 to show the action, non-zero to hide it. This script is read-only.

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/git-context.sh"

MODE="${1:-}"
shift || true
TARGET="${1:-${PWD}}"

case "$MODE" in
  repo)
    git_context_is_repo "$TARGET"
    ;;
  not-repo)
    ! git_context_is_repo "$TARGET"
    ;;
  remote)
    ROOT=$(git_context_repo_root "$TARGET") || exit 1
    git_context_has_remote "$ROOT"
    ;;
  upstream)
    ROOT=$(git_context_repo_root "$TARGET") || exit 1
    git_context_upstream "$ROOT" >/dev/null
    ;;
  pull-state)
    ROOT=$(git_context_repo_root "$TARGET") || exit 1
    [[ -f "$HOME/.cache/nemo_git_pull_state/head_before_pull" ]]
    ;;
  branch-state)
    ROOT=$(git_context_repo_root "$TARGET") || exit 1
    [[ -f "$HOME/.cache/nemo_git_prev_branch" ]] && [[ -f "$HOME/.cache/nemo_git_current_branch" ]]
    ;;
  *)
    exit 1
    ;;
esac
