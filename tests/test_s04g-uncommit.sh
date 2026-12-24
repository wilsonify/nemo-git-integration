#!/usr/bin/env bats

load test_helper

setup() {
  setup_sandbox "s04-delete/s04g-uncommit.sh"
  make_repo "$TEST_DIR/repo"
  REPO_DIR="$TEST_DIR/repo"
  echo "second" > "$REPO_DIR/second.txt"
  git -C "$REPO_DIR" add second.txt
  git -C "$REPO_DIR" commit -q -m "second commit"
}

teardown() {
  teardown_sandbox
}

@test "undoes the last commit for a selected file and keeps changes staged" {
  run "$SCRIPT_PATH" "$REPO_DIR" "second.txt"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$REPO_DIR" log --oneline | wc -l)" -eq 1 ]]
  git -C "$REPO_DIR" diff --cached --name-only | grep -q "second.txt"
  [[ -f "$REPO_DIR/second.txt" ]]
  grep -q "Uncommit Successful" "$ZENITY_LOG"
}

@test "works from a repository subfolder" {
  mkdir -p "$REPO_DIR/sub"
  echo "nested" > "$REPO_DIR/sub/nested.txt"
  git -C "$REPO_DIR" add sub/nested.txt
  git -C "$REPO_DIR" commit -q -m "nested commit"
  run "$SCRIPT_PATH" "$REPO_DIR/sub" "nested.txt"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$REPO_DIR" log --oneline | wc -l)" -eq 2 ]]
}

@test "refuses when the last commit does not touch the selected file" {
  run "$SCRIPT_PATH" "$REPO_DIR" "file.txt"
  [[ "$status" -ne 0 ]]
  grep -q "No Matching Commit" "$ZENITY_LOG"
  [[ "$(git -C "$REPO_DIR" log --oneline | wc -l)" -eq 2 ]]
}

@test "refuses to undo the first commit" {
  git init -q "$TEST_DIR/first-only"
  echo "one" > "$TEST_DIR/first-only/one.txt"
  git -C "$TEST_DIR/first-only" add one.txt
  git -C "$TEST_DIR/first-only" commit -q -m "first"
  run "$SCRIPT_PATH" "$TEST_DIR/first-only" "one.txt"
  [[ "$status" -ne 0 ]]
  grep -q "Cannot Undo First Commit" "$ZENITY_LOG"
}

@test "cancels when the user declines" {
  export ZENITY_QUESTION_STATUS=1
  run "$SCRIPT_PATH" "$REPO_DIR" "second.txt"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$REPO_DIR" log --oneline | wc -l)" -eq 2 ]]
}

@test "reports Not a Git Repository outside a repo" {
  mkdir "$TEST_DIR/plain"
  run "$SCRIPT_PATH" "$TEST_DIR/plain" "second.txt"
  [[ "$status" -ne 0 ]]
  grep -q "Not a Git Repository" "$ZENITY_LOG"
}

@test "reports No Files Selected when no files are given" {
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -ne 0 ]]
  grep -q "No Files Selected" "$ZENITY_LOG"
}
