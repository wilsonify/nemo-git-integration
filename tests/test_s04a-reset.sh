#!/usr/bin/env bats

load test_helper

setup() {
  setup_sandbox "s04-delete/s04a-reset.sh"
  make_repo "$TEST_DIR/repo"
  REPO_DIR="$TEST_DIR/repo"
  echo "edited" > "$REPO_DIR/file.txt"
}

teardown() {
  teardown_sandbox
}

@test "restores modified tracked files" {
  run "$SCRIPT_PATH" "$REPO_DIR" "file.txt"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$REPO_DIR/file.txt")" = "initial" ]]
  grep -q -- "--question" "$ZENITY_LOG"
  grep -q "Restore Complete" "$ZENITY_LOG"
}

@test "restores modified files from a repository subfolder" {
  mkdir -p "$REPO_DIR/sub"
  echo "sub original" > "$REPO_DIR/sub/nested.txt"
  git -C "$REPO_DIR" add sub/nested.txt
  git -C "$REPO_DIR" commit -q -m "add nested"
  echo "sub edited" > "$REPO_DIR/sub/nested.txt"

  run "$SCRIPT_PATH" "$REPO_DIR/sub" "nested.txt"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$REPO_DIR/sub/nested.txt")" = "sub original" ]]
}

@test "restores a file with spaces and Unicode in its name" {
  echo "orig" > "$REPO_DIR/my file & café.txt"
  git -C "$REPO_DIR" add "my file & café.txt"
  git -C "$REPO_DIR" commit -q -m "special"
  echo "changed" > "$REPO_DIR/my file & café.txt"

  run "$SCRIPT_PATH" "$REPO_DIR" "my file & café.txt"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$REPO_DIR/my file & café.txt")" = "orig" ]]
}

@test "shows zenity error if target directory is missing" {
  run "$SCRIPT_PATH" "/nonexistent/dir" "file.txt"
  [[ "$status" -ne 0 ]]
  grep -q "Directory Error" "$ZENITY_LOG"
}

@test "shows error if directory is not a git repo" {
  mkdir "$TEST_DIR/notagit"
  run "$SCRIPT_PATH" "$TEST_DIR/notagit" "file.txt"
  [[ "$status" -ne 0 ]]
  grep -q "Not a Git Repository" "$ZENITY_LOG"
}

@test "shows error if no files selected" {
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -ne 0 ]]
  grep -q "No Files Selected" "$ZENITY_LOG"
}

@test "cancels reset when user declines confirmation" {
  export ZENITY_QUESTION_STATUS=1
  echo "changed again" > "$REPO_DIR/file.txt"
  run "$SCRIPT_PATH" "$REPO_DIR" "file.txt"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$REPO_DIR/file.txt")" = "changed again" ]]
  grep -q "Reset Cancelled" "$ZENITY_LOG"
}

@test "reports an error for an untracked file that cannot be restored" {
  echo "new" > "$REPO_DIR/untracked.txt"
  run "$SCRIPT_PATH" "$REPO_DIR" "untracked.txt"
  [[ "$status" -ne 0 ]]
  grep -q "Restore Incomplete" "$ZENITY_LOG"
}
