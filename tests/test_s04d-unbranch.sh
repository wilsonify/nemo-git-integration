#!/usr/bin/env bats

load test_helper

setup() {
  setup_sandbox "s04-delete/s04d-unbranch.sh"
  make_repo "$TEST_DIR/repo"
  REPO_DIR="$TEST_DIR/repo"
}

teardown() {
  teardown_sandbox
}

@test "deletes a newly created branch and switches back" {
  git -C "$REPO_DIR" checkout -q -b feature
  echo "new stuff" >> "$REPO_DIR/file.txt"
  git -C "$REPO_DIR" commit -q -am "change"
  echo "main" > "$HOME/.cache/nemo_git_prev_branch"
  echo "feature" > "$HOME/.cache/nemo_git_current_branch"
  echo "true" > "$HOME/.cache/nemo_git_branch_created"

  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$REPO_DIR" rev-parse --abbrev-ref HEAD)" = "main" ]]
  [[ -z "$(git -C "$REPO_DIR" branch --list feature)" ]]
  [[ ! -f "$HOME/.cache/nemo_git_prev_branch" ]]
  [[ ! -f "$HOME/.cache/nemo_git_current_branch" ]]
  [[ ! -f "$HOME/.cache/nemo_git_branch_created" ]]
  grep -q "Unbranch" "$ZENITY_LOG"
}

@test "switches back to an existing branch without deleting" {
  git -C "$REPO_DIR" checkout -q -b dev
  echo "main" > "$HOME/.cache/nemo_git_prev_branch"
  echo "dev" > "$HOME/.cache/nemo_git_current_branch"
  echo "false" > "$HOME/.cache/nemo_git_branch_created"

  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$REPO_DIR" rev-parse --abbrev-ref HEAD)" = "main" ]]
  [[ -n "$(git -C "$REPO_DIR" branch --list dev)" ]]
}

@test "fails if branch state files are missing" {
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 1 ]]
  grep -q "Unbranch Error" "$ZENITY_LOG"
}

@test "fails if current branch differs from recorded branch" {
  git -C "$REPO_DIR" checkout -q -b experimental
  echo "dev" > "$HOME/.cache/nemo_git_prev_branch"
  echo "feature" > "$HOME/.cache/nemo_git_current_branch"
  echo "true" > "$HOME/.cache/nemo_git_branch_created"

  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 1 ]]
  grep -q "Branch Mismatch" "$ZENITY_LOG"
  [[ "$(git -C "$REPO_DIR" rev-parse --abbrev-ref HEAD)" = "experimental" ]]
}

@test "cancels cleanly when user declines confirmation" {
  git -C "$REPO_DIR" checkout -q -b feature
  echo "main" > "$HOME/.cache/nemo_git_prev_branch"
  echo "feature" > "$HOME/.cache/nemo_git_current_branch"
  echo "true" > "$HOME/.cache/nemo_git_branch_created"
  export ZENITY_QUESTION_STATUS=1

  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$REPO_DIR" rev-parse --abbrev-ref HEAD)" = "feature" ]]
  [[ -f "$HOME/.cache/nemo_git_prev_branch" ]]
}

@test "works from a repository subfolder" {
  git -C "$REPO_DIR" checkout -q -b feature
  mkdir -p "$REPO_DIR/sub"
  echo "main" > "$HOME/.cache/nemo_git_prev_branch"
  echo "feature" > "$HOME/.cache/nemo_git_current_branch"
  echo "true" > "$HOME/.cache/nemo_git_branch_created"

  run "$SCRIPT_PATH" "$REPO_DIR/sub"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$REPO_DIR" rev-parse --abbrev-ref HEAD)" = "main" ]]
  [[ -z "$(git -C "$REPO_DIR" branch --list feature)" ]]
}
