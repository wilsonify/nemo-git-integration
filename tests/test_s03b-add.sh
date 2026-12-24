#!/usr/bin/env bats

load test_helper

setup() {
  setup_sandbox "s03-update/s03b-add.sh"
  make_repo "$TEST_DIR/repo"
  REPO_DIR="$TEST_DIR/repo"
  echo "World" > "$REPO_DIR/file2.txt"
  git -C "$REPO_DIR" add file2.txt
  git -C "$REPO_DIR" commit -q -m "second commit"
  touch "$REPO_DIR/file3.txt"
}

teardown() {
  teardown_sandbox
}

@test "adds selected files successfully and shows zenity dialogs" {
  run "$SCRIPT_PATH" "$REPO_DIR" "file.txt" "file3.txt"
  [[ "$status" -eq 0 ]]
  git -C "$REPO_DIR" diff --cached --name-only | grep -q "file3.txt"
  grep -q -- "--question" "$ZENITY_LOG"
  grep -q -- "--info" "$ZENITY_LOG"
  grep -q "Git Add Successful" "$ZENITY_LOG"
}

@test "adds files with spaces, Unicode, and shell-special characters" {
  touch "$REPO_DIR/my file & café.txt"
  touch "$REPO_DIR/dollar\$name.txt"
  touch "$REPO_DIR/quote's.txt"

  run "$SCRIPT_PATH" "$REPO_DIR" "my file & café.txt" 'dollar$name.txt' "quote's.txt"
  [[ "$status" -eq 0 ]]
  staged=$(git -C "$REPO_DIR" diff --cached --name-only)
  [[ "$staged" == *"my file & café.txt"* ]]
  [[ "$staged" == *'dollar$name.txt'* ]]
  [[ "$staged" == *"quote's.txt"* ]]
}

@test "adds files from a repository subfolder" {
  mkdir -p "$REPO_DIR/sub dir"
  touch "$REPO_DIR/sub dir/nested file.txt"
  run "$SCRIPT_PATH" "$REPO_DIR/sub dir" "nested file.txt"
  [[ "$status" -eq 0 ]]
  git -C "$REPO_DIR" diff --cached --name-only | grep -q "sub dir/nested file.txt"
}

@test "shows zenity error if target directory not accessible" {
  run "$SCRIPT_PATH" "/nonexistent/dir" "file1.txt"
  [[ "$status" -ne 0 ]]
  grep -q "Directory Error" "$ZENITY_LOG"
}

@test "shows zenity error if not a git repository" {
  mkdir "$TEST_DIR/notagit"
  run "$SCRIPT_PATH" "$TEST_DIR/notagit" "file1.txt"
  [[ "$status" -ne 0 ]]
  grep -q "Not a Git Repository" "$ZENITY_LOG"
}

@test "shows zenity error if no files selected" {
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -ne 0 ]]
  grep -q "No Files Selected" "$ZENITY_LOG"
}

@test "exits cleanly when user cancels add confirmation" {
  export ZENITY_QUESTION_STATUS=1
  run "$SCRIPT_PATH" "$REPO_DIR" "file.txt"
  [[ "$status" -eq 0 ]]
  ! git -C "$REPO_DIR" diff --cached --name-only | grep -q "file.txt"
}
