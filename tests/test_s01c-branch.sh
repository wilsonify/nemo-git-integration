#!/usr/bin/env bats

load test_helper

setup() {
  setup_sandbox "s01-create/s01c-branch.sh"
  make_repo "$TEST_DIR/repo"
  REPO_DIR="$TEST_DIR/repo"
}

teardown() {
  teardown_sandbox
}

@test "s01c-branch.sh creates a new branch and saves state" {
  export ZENITY_LIST="[New Branch]"
  export ZENITY_ENTRY="feature/test-branch"

  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$REPO_DIR" rev-parse --abbrev-ref HEAD)" = "feature/test-branch" ]]
  [[ "$(cat "$HOME/.cache/nemo_git_current_branch")" = "feature/test-branch" ]]
  [[ "$(cat "$HOME/.cache/nemo_git_prev_branch")" = "main" ]]
  [[ "$(cat "$HOME/.cache/nemo_git_branch_created")" = "true" ]]
  grep -q "Branch Created" "$ZENITY_LOG"
}

@test "s01c-branch.sh switches to an existing branch" {
  git -C "$REPO_DIR" checkout -q -b feature/other
  git -C "$REPO_DIR" checkout -q main
  export ZENITY_LIST="feature/other"

  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$REPO_DIR" rev-parse --abbrev-ref HEAD)" = "feature/other" ]]
  [[ "$(cat "$HOME/.cache/nemo_git_current_branch")" = "feature/other" ]]
  [[ "$(cat "$HOME/.cache/nemo_git_prev_branch")" = "main" ]]
  [[ "$(cat "$HOME/.cache/nemo_git_branch_created")" = "false" ]]
  grep -q "Branch Switched" "$ZENITY_LOG"
}

@test "s01c-branch.sh works from a repository subfolder" {
  mkdir -p "$REPO_DIR/sub"
  export ZENITY_LIST="[New Branch]"
  export ZENITY_ENTRY="from-subfolder"

  run "$SCRIPT_PATH" "$REPO_DIR/sub"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$REPO_DIR" rev-parse --abbrev-ref HEAD)" = "from-subfolder" ]]
}

@test "s01c-branch.sh exits cleanly when cancelled" {
  export ZENITY_LIST_STATUS=1
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$REPO_DIR" rev-parse --abbrev-ref HEAD)" = "main" ]]
  [[ ! -f "$HOME/.cache/nemo_git_prev_branch" ]]
}

@test "s01c-branch.sh reports a failure for an unknown branch" {
  export ZENITY_LIST="no-such-branch"
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -ne 0 ]]
  grep -q "Git Branch Failed" "$ZENITY_LOG"
}

@test "s01c-branch.sh shows Not a Git Repository outside a repo" {
  mkdir -p "$TEST_DIR/plain"
  run "$SCRIPT_PATH" "$TEST_DIR/plain"
  [[ "$status" -ne 0 ]]
  grep -q "Not a Git Repository" "$ZENITY_LOG"
}
