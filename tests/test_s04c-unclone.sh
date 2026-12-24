#!/usr/bin/env bats

load test_helper

setup() {
  setup_sandbox "s04-delete/s04c-unclone.sh"
  make_repo "$TEST_DIR/example-repo"
  REPO_DIR="$TEST_DIR/example-repo"
}

teardown() {
  teardown_sandbox
}

@test "deletes the selected repository folder directly without a picker" {
  [[ -d "$REPO_DIR/.git" ]]
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  [[ ! -d "$REPO_DIR" ]]
  grep -q -- "--question" "$ZENITY_LOG"
  grep -q "Unclone Success" "$ZENITY_LOG"
  ! grep -q -- "--file-selection" "$ZENITY_LOG"
}

@test "shows Directory Error if target directory is not accessible" {
  run "$SCRIPT_PATH" "/nonexistent/path"
  [[ "$status" -ne 0 ]]
  grep -q "Directory Error" "$ZENITY_LOG"
}

@test "refuses a repository subfolder" {
  mkdir -p "$REPO_DIR/sub"
  run "$SCRIPT_PATH" "$REPO_DIR/sub"
  [[ "$status" -ne 0 ]]
  grep -q "Not a Repository Root" "$ZENITY_LOG"
  [[ -d "$REPO_DIR" ]]
}

@test "warns if target directory is not a git repo" {
  mkdir "$TEST_DIR/not-a-repo"
  run "$SCRIPT_PATH" "$TEST_DIR/not-a-repo"
  [[ "$status" -ne 0 ]]
  grep -q "Not a Git Repository" "$ZENITY_LOG"
  [[ -d "$TEST_DIR/not-a-repo" ]]
}

@test "cancels if user declines deletion confirmation" {
  export ZENITY_QUESTION_STATUS=1
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  [[ -d "$REPO_DIR" ]]
  grep -q "Cancelled" "$ZENITY_LOG"
}

@test "confirmation shows the full path and says the entire folder is deleted" {
  export ZENITY_QUESTION_STATUS=1
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  grep -q "$REPO_DIR" "$ZENITY_LOG"
  grep -q "entire repository folder" "$ZENITY_LOG"
}

@test "shows error if deletion fails" {
  cat > "$TEST_DIR/bin/rm" <<'EOF'
#!/bin/bash
echo "[rm Mock] $@" >> "$ZENITY_LOG"
exit 1
EOF
  chmod +x "$TEST_DIR/bin/rm"
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -ne 0 ]]
  grep -q "Unclone Failed" "$ZENITY_LOG"
}

@test "refuses to delete the home folder" {
  FAKE_HOME="$TEST_DIR/home-repo"
  make_repo "$FAKE_HOME"
  HOME="$FAKE_HOME" run "$SCRIPT_PATH" "$FAKE_HOME"
  [[ "$status" -ne 0 ]]
  [[ -d "$FAKE_HOME/.git" ]]
  grep -q "Refused" "$ZENITY_LOG"
}
