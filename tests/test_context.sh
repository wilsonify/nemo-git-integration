#!/usr/bin/env bats

load test_helper

setup() {
  ORIG_HOME="$HOME"
  TEST_DIR=$(mktemp -d)
  TEST_HOME=$(mktemp -d)
  export HOME="$TEST_HOME"
  export ZENITY_LOG="$TEST_DIR/zenity_log.txt"
  mkdir -p "$TEST_DIR/bin" "$HOME/.cache"
  export PATH="$TEST_DIR/bin:$PATH"
  write_zenity_mock
  git config --global init.defaultBranch main
  git config --global user.name "CI Runner"
  git config --global user.email "ci@example.com"
  git config --global core.quotePath false
  LIB="$BATS_TEST_DIRNAME/../nemo-git-integration/lib"
  CHECK="$LIB/check-context.sh"
  chmod +x "$CHECK"
}

teardown() {
  export HOME="$ORIG_HOME"
  rm -rf "$TEST_DIR" "$TEST_HOME"
}

@test "ordinary folder is not-repo and not repo" {
  mkdir -p "$TEST_DIR/plain"
  run "$CHECK" not-repo "$TEST_DIR/plain"
  [[ "$status" -eq 0 ]]
  run "$CHECK" repo "$TEST_DIR/plain"
  [[ "$status" -ne 0 ]]
}

@test "repo root and subfolder are repo; bare state modes are hidden" {
  make_repo "$TEST_DIR/repo"
  run "$CHECK" repo "$TEST_DIR/repo"
  [[ "$status" -eq 0 ]]
  run "$CHECK" not-repo "$TEST_DIR/repo"
  [[ "$status" -ne 0 ]]

  mkdir -p "$TEST_DIR/repo/sub"
  run "$CHECK" repo "$TEST_DIR/repo/sub"
  [[ "$status" -eq 0 ]]

  run "$CHECK" remote "$TEST_DIR/repo"
  [[ "$status" -ne 0 ]]
  run "$CHECK" upstream "$TEST_DIR/repo"
  [[ "$status" -ne 0 ]]
  run "$CHECK" pull-state "$TEST_DIR/repo"
  [[ "$status" -ne 0 ]]
  run "$CHECK" branch-state "$TEST_DIR/repo"
  [[ "$status" -ne 0 ]]
}

@test "linked worktree and its subfolder are repo" {
  make_repo "$TEST_DIR/main"
  git -C "$TEST_DIR/main" worktree add -q -b wt-branch "$TEST_DIR/wt"
  run "$CHECK" repo "$TEST_DIR/wt"
  [[ "$status" -eq 0 ]]
  mkdir -p "$TEST_DIR/wt/sub"
  run "$CHECK" repo "$TEST_DIR/wt/sub"
  [[ "$status" -eq 0 ]]
  run "$CHECK" upstream "$TEST_DIR/wt/sub"
  [[ "$status" -ne 0 ]]
}

@test "repo with remote but no upstream shows remote only" {
  make_repo "$TEST_DIR/repo"
  git init -q --bare "$TEST_DIR/remote.git"
  git -C "$TEST_DIR/repo" remote add origin "$TEST_DIR/remote.git"
  run "$CHECK" remote "$TEST_DIR/repo"
  [[ "$status" -eq 0 ]]
  run "$CHECK" upstream "$TEST_DIR/repo"
  [[ "$status" -ne 0 ]]
}

@test "repo with upstream shows remote and upstream" {
  make_repo "$TEST_DIR/repo"
  git init -q --bare "$TEST_DIR/remote.git"
  git -C "$TEST_DIR/repo" remote add origin "$TEST_DIR/remote.git"
  git -C "$TEST_DIR/repo" push -q -u origin main
  run "$CHECK" remote "$TEST_DIR/repo"
  [[ "$status" -eq 0 ]]
  run "$CHECK" upstream "$TEST_DIR/repo"
  [[ "$status" -eq 0 ]]
}

@test "pull-state mode needs saved state inside a repo" {
  make_repo "$TEST_DIR/repo"
  mkdir -p "$HOME/.cache/nemo_git_pull_state"
  touch "$HOME/.cache/nemo_git_pull_state/head_before_pull"
  run "$CHECK" pull-state "$TEST_DIR/repo"
  [[ "$status" -eq 0 ]]
  mkdir -p "$TEST_DIR/plain"
  run "$CHECK" pull-state "$TEST_DIR/plain"
  [[ "$status" -ne 0 ]]
}

@test "branch-state mode needs both saved branch files inside a repo" {
  make_repo "$TEST_DIR/repo"
  touch "$HOME/.cache/nemo_git_prev_branch"
  run "$CHECK" branch-state "$TEST_DIR/repo"
  [[ "$status" -ne 0 ]]
  touch "$HOME/.cache/nemo_git_current_branch"
  run "$CHECK" branch-state "$TEST_DIR/repo"
  [[ "$status" -eq 0 ]]
  mkdir -p "$TEST_DIR/plain"
  run "$CHECK" branch-state "$TEST_DIR/plain"
  [[ "$status" -ne 0 ]]
}

@test "context distinguishes staged, unstaged, untracked, and clean state" {
  make_repo "$TEST_DIR/repo"
  repo="$TEST_DIR/repo"

  run bash -c 'source "$1/git-context.sh"; git_context_is_clean "$2"' _ "$LIB" "$repo"
  [[ "$status" -eq 0 ]]

  echo "new" > "$repo/new file.txt"
  run bash -c 'source "$1/git-context.sh"; git_context_has_untracked "$2"' _ "$LIB" "$repo"
  [[ "$status" -eq 0 ]]
  run bash -c 'source "$1/git-context.sh"; git_context_is_clean "$2"' _ "$LIB" "$repo"
  [[ "$status" -ne 0 ]]

  git -C "$repo" add "new file.txt"
  run bash -c 'source "$1/git-context.sh"; git_context_has_staged "$2"' _ "$LIB" "$repo"
  [[ "$status" -eq 0 ]]
  run bash -c 'source "$1/git-context.sh"; git_context_has_unstaged "$2"' _ "$LIB" "$repo"
  [[ "$status" -ne 0 ]]

  echo "edit" >> "$repo/file.txt"
  run bash -c 'source "$1/git-context.sh"; git_context_has_unstaged "$2"' _ "$LIB" "$repo"
  [[ "$status" -eq 0 ]]
}

@test "paths with spaces and Unicode resolve as repositories" {
  REPO_DIR="$TEST_DIR/repo café & co"
  make_repo "$REPO_DIR"
  run "$CHECK" repo "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  mkdir -p "$REPO_DIR/sub dir"
  run "$CHECK" repo "$REPO_DIR/sub dir"
  [[ "$status" -eq 0 ]]
  mkdir -p "$TEST_DIR/plain café"
  run "$CHECK" not-repo "$TEST_DIR/plain café"
  [[ "$status" -eq 0 ]]
}

@test "stage works for special filenames in a path with spaces and Unicode" {
  REPO_DIR="$TEST_DIR/repo café & co"
  make_repo "$REPO_DIR"
  touch "$REPO_DIR/my file & café.txt"
  touch "$REPO_DIR/dollar\$name.txt"
  export NEMO_GIT_LIB_DIR="$LIB"
  run bash "$BATS_TEST_DIRNAME/../nemo-git-integration/s03-update/s03b-add.sh" \
    "$REPO_DIR" "my file & café.txt" 'dollar$name.txt'
  [[ "$status" -eq 0 ]]
  staged=$(git -C "$REPO_DIR" diff --cached --name-only)
  [[ "$staged" == *"my file & café.txt"* ]]
  [[ "$staged" == *'dollar$name.txt'* ]]
}

@test "missing zenity fails with a clear message" {
  make_repo "$TEST_DIR/repo"
  FARM="$TEST_DIR/farm"
  mkdir -p "$FARM"
  ln -s "$(command -v dirname)" "$FARM/dirname"
  run env NEMO_GIT_LIB_DIR="$LIB" PATH="$FARM" /bin/bash \
    "$BATS_TEST_DIRNAME/../nemo-git-integration/s02-read/s02a-status.sh" "$TEST_DIR/repo"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"zenity is required"* ]]
}

@test "destructive scripts validate even when the menu would hide the action" {
  export NEMO_GIT_LIB_DIR="$LIB"
  mkdir -p "$TEST_DIR/plain"
  run bash "$BATS_TEST_DIRNAME/../nemo-git-integration/s04-delete/s04b-uninit.sh" "$TEST_DIR/plain"
  [[ "$status" -ne 0 ]]
  grep -q "Not a Git Repository" "$ZENITY_LOG"

  make_repo "$TEST_DIR/repo"
  run bash "$BATS_TEST_DIRNAME/../nemo-git-integration/s04-delete/s04e-unpull.sh" "$TEST_DIR/repo"
  [[ "$status" -eq 1 ]]
  grep -q "State Missing" "$ZENITY_LOG"
}
