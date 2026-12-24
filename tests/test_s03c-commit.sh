#!/usr/bin/env bats

load test_helper

setup() {
  setup_sandbox "s03-update/s03c-commit.sh"
  make_repo "$TEST_DIR/repo"
  REPO_DIR="$TEST_DIR/repo"
  echo "update" >> "$REPO_DIR/file.txt"
  echo "B" > "$REPO_DIR/newfile.txt"
  export ZENITY_ENTRY="Test commit message"
}

teardown() {
  teardown_sandbox
}

@test "commits selected files successfully" {
  run "$SCRIPT_PATH" "$REPO_DIR" "file.txt" "newfile.txt"
  [[ "$status" -eq 0 ]]
  git -C "$REPO_DIR" log --oneline -n 1 | grep -q "Test commit message"
  grep -q -- "--entry" "$ZENITY_LOG"
  grep -q "Commit Successful" "$ZENITY_LOG"
}

@test "commits files from a subfolder" {
  mkdir -p "$REPO_DIR/sub"
  echo "nested" > "$REPO_DIR/sub/nested.txt"
  export ZENITY_ENTRY="Nested commit"
  run "$SCRIPT_PATH" "$REPO_DIR/sub" "nested.txt"
  [[ "$status" -eq 0 ]]
  git -C "$REPO_DIR" show --name-only --format=%s HEAD | grep -q "Nested commit"
  git -C "$REPO_DIR" show --name-only --format= HEAD | grep -q "sub/nested.txt"
}

@test "commits a file with spaces, Unicode, and special characters" {
  echo "data" > "$REPO_DIR/my file & café.txt"
  export ZENITY_ENTRY="Special file commit"
  run "$SCRIPT_PATH" "$REPO_DIR" "my file & café.txt"
  [[ "$status" -eq 0 ]]
  git -C "$REPO_DIR" show --name-only --format= HEAD | grep -q "my file & café.txt"
}

@test "shows zenity error if target directory not accessible" {
  run "$SCRIPT_PATH" "/nonexistent/dir" "tracked.txt"
  [[ "$status" -ne 0 ]]
  grep -q "Directory Error" "$ZENITY_LOG"
}

@test "shows zenity error if not a git repository" {
  mkdir "$TEST_DIR/notagit"
  run "$SCRIPT_PATH" "$TEST_DIR/notagit" "tracked.txt"
  [[ "$status" -ne 0 ]]
  grep -q "Not a Git Repository" "$ZENITY_LOG"
}

@test "shows zenity error if no files selected" {
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -ne 0 ]]
  grep -q "No Files Selected" "$ZENITY_LOG"
}

@test "aborts on empty commit message" {
  export ZENITY_ENTRY=""
  run "$SCRIPT_PATH" "$REPO_DIR" "file.txt"
  [[ "$status" -ne 0 ]]
  grep -q "Empty Commit Message" "$ZENITY_LOG"
}

@test "aborts cleanly when the entry dialog is cancelled" {
  export ZENITY_ENTRY_STATUS=1
  run "$SCRIPT_PATH" "$REPO_DIR" "file.txt"
  [[ "$status" -ne 0 ]]
  grep -q "Empty Commit Message" "$ZENITY_LOG"
}

@test "handles git commit failure gracefully" {
  rm -rf "$REPO_DIR/.git"
  run "$SCRIPT_PATH" "$REPO_DIR" "file.txt"
  [[ "$status" -ne 0 ]]
  grep -q "Not a Git Repository" "$ZENITY_LOG"
}
