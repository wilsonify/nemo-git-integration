#!/usr/bin/env bats

load test_helper

setup() {
  setup_sandbox "s04-delete/s04b-uninit.sh"
  make_repo "$TEST_DIR/repo"
  REPO_DIR="$TEST_DIR/repo"
}

teardown() {
  teardown_sandbox
}

@test "successfully removes .git and keeps files" {
  [[ -d "$REPO_DIR/.git" ]]
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  [[ ! -d "$REPO_DIR/.git" ]]
  [[ -f "$REPO_DIR/file.txt" ]]
  grep -q -- "--question" "$ZENITY_LOG"
  grep -q "Git Uninit Success" "$ZENITY_LOG"
}

@test "confirmation text explains that files stay" {
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  grep -q "Your files will stay" "$ZENITY_LOG"
  grep -q "$REPO_DIR" "$ZENITY_LOG"
}

@test "fails if directory is not accessible" {
  run "$SCRIPT_PATH" "/nonexistent/dir"
  [[ "$status" -ne 0 ]]
  grep -q "Directory Error" "$ZENITY_LOG"
}

@test "reports Not a Git Repository for a plain folder" {
  mkdir "$TEST_DIR/notagit"
  run "$SCRIPT_PATH" "$TEST_DIR/notagit"
  [[ "$status" -ne 0 ]]
  grep -q "Not a Git Repository" "$ZENITY_LOG"
}

@test "aborts cleanly when user cancels uninit" {
  export ZENITY_QUESTION_STATUS=1
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  [[ -d "$REPO_DIR/.git" ]]
  grep -q "Uninit Cancelled" "$ZENITY_LOG"
}

@test "shows error if .git removal fails" {
  cat > "$TEST_DIR/bin/rm" <<'EOF'
#!/bin/bash
echo "[rm Mock] $@" >> "$ZENITY_LOG"
exit 1
EOF
  chmod +x "$TEST_DIR/bin/rm"
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -ne 0 ]]
  grep -q "Git Uninit Failed" "$ZENITY_LOG"
}

@test "refuses to remove metadata for a linked worktree" {
  git -C "$REPO_DIR" worktree add -q -b wt-branch "$TEST_DIR/wt"
  run "$SCRIPT_PATH" "$TEST_DIR/wt"
  [[ "$status" -ne 0 ]]
  grep -q "Not Supported" "$ZENITY_LOG"
  [[ -d "$REPO_DIR/.git" ]]
}

@test "uses the repository root when run from a subfolder" {
  mkdir -p "$REPO_DIR/sub"
  run "$SCRIPT_PATH" "$REPO_DIR/sub"
  [[ "$status" -eq 0 ]]
  [[ ! -d "$REPO_DIR/.git" ]]
  [[ -f "$REPO_DIR/file.txt" ]]
  grep -q "$REPO_DIR" "$ZENITY_LOG"
}
