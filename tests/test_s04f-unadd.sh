#!/usr/bin/env bats

load test_helper

setup() {
  setup_sandbox "s04-delete/s04f-unadd.sh"
  make_repo "$TEST_DIR/repo"
  REPO_DIR="$TEST_DIR/repo"
  echo "changed" >> "$REPO_DIR/file.txt"
  git -C "$REPO_DIR" add file.txt
}

teardown() {
  teardown_sandbox
}

@test "unstages a staged file and keeps its changes" {
  run "$SCRIPT_PATH" "$REPO_DIR" "file.txt"
  [[ "$status" -eq 0 ]]
  [[ -z "$(git -C "$REPO_DIR" diff --cached --name-only)" ]]
  grep -q "changed" "$REPO_DIR/file.txt"
  grep -q "Git Unstage Successful" "$ZENITY_LOG"
}

@test "works from a repository subfolder" {
  mkdir -p "$REPO_DIR/sub"
  echo "nested" > "$REPO_DIR/sub/nested.txt"
  git -C "$REPO_DIR" add sub/nested.txt
  run "$SCRIPT_PATH" "$REPO_DIR/sub" "nested.txt"
  [[ "$status" -eq 0 ]]
  ! git -C "$REPO_DIR" diff --cached --name-only | grep -q "nested.txt"
}

@test "cancels when the user declines" {
  export ZENITY_QUESTION_STATUS=1
  run "$SCRIPT_PATH" "$REPO_DIR" "file.txt"
  [[ "$status" -eq 0 ]]
  git -C "$REPO_DIR" diff --cached --name-only | grep -q "file.txt"
}

@test "reports Not a Git Repository outside a repo" {
  mkdir "$TEST_DIR/plain"
  run "$SCRIPT_PATH" "$TEST_DIR/plain" "file.txt"
  [[ "$status" -ne 0 ]]
  grep -q "Not a Git Repository" "$ZENITY_LOG"
}

@test "reports No Files Selected when no files are given" {
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -ne 0 ]]
  grep -q "No Files Selected" "$ZENITY_LOG"
}
