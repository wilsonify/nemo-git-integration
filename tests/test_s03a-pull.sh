#!/usr/bin/env bats

load test_helper

setup() {
  setup_sandbox "s03-update/s03a-pull.sh"
  git init -q --bare "$TEST_DIR/remote.git"
  make_remote_repo "$TEST_DIR/repo"
  git -C "$TEST_DIR/repo" remote add origin "$TEST_DIR/remote.git"
  git -C "$TEST_DIR/repo" push -q -u origin main
  git clone -q "$TEST_DIR/remote.git" "$TEST_DIR/other"
  git -C "$TEST_DIR/other" config user.name "Other"
  git -C "$TEST_DIR/other" config user.email "other@example.com"
  echo "remote change" >> "$TEST_DIR/other/file.txt"
  git -C "$TEST_DIR/other" commit -q -am "remote change"
  git -C "$TEST_DIR/other" push -q
  REPO_DIR="$TEST_DIR/repo"
}

teardown() {
  teardown_sandbox
}

@test "s03a-pull.sh pulls latest changes with rebase" {
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  grep -q "remote change" "$REPO_DIR/file.txt"
  grep -q "Git Pull Successful" "$ZENITY_LOG"
}

@test "s03a-pull.sh stashes and restores local changes around a pull" {
  echo "local edit" >> "$REPO_DIR/file.txt"
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  grep -q "Uncommitted Changes" "$ZENITY_LOG"
  grep -q "Git Pull Successful" "$ZENITY_LOG"
  grep -q "remote change" "$REPO_DIR/file.txt"
  grep -q "local edit" "$REPO_DIR/file.txt"
  [[ -f "$HOME/.cache/nemo_git_pull_state/head_before_pull" ]]
}

@test "s03a-pull.sh works from a repository subfolder" {
  mkdir -p "$REPO_DIR/sub"
  run "$SCRIPT_PATH" "$REPO_DIR/sub"
  [[ "$status" -eq 0 ]]
  grep -q "remote change" "$REPO_DIR/file.txt"
}

@test "s03a-pull.sh fails without an upstream" {
  git init -q "$TEST_DIR/local-only"
  echo x > "$TEST_DIR/local-only/a.txt"
  git -C "$TEST_DIR/local-only" add a.txt
  git -C "$TEST_DIR/local-only" commit -q -m init
  run "$SCRIPT_PATH" "$TEST_DIR/local-only"
  [[ "$status" -eq 1 ]]
  grep -q "No Upstream" "$ZENITY_LOG"
}

@test "s03a-pull.sh cancels when the user declines stashing" {
  echo "local edit" >> "$REPO_DIR/file.txt"
  export ZENITY_QUESTION_STATUS=1
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  ! grep -q "remote change" "$REPO_DIR/file.txt"
  grep -q "local edit" "$REPO_DIR/file.txt"
  [[ ! -d "$HOME/.cache/nemo_git_pull_state" ]]
}

@test "s03a-pull.sh reports a non-repository folder" {
  mkdir -p "$TEST_DIR/plain"
  run "$SCRIPT_PATH" "$TEST_DIR/plain"
  [[ "$status" -ne 0 ]]
  grep -q "Not a Git Repository" "$ZENITY_LOG"
}
