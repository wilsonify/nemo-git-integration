#!/usr/bin/env bats

load test_helper

setup() {
  setup_sandbox "s03-update/s03d-push.sh"
  git init -q --bare "$TEST_DIR/remote.git"
  make_remote_repo "$TEST_DIR/repo"
  git -C "$TEST_DIR/repo" remote add origin "$TEST_DIR/remote.git"
  REPO_DIR="$TEST_DIR/repo"
}

teardown() {
  teardown_sandbox
}

@test "pushes to the existing upstream" {
  git -C "$REPO_DIR" push -q -u origin main
  echo "new" > "$REPO_DIR/new.txt"
  git -C "$REPO_DIR" add new.txt
  git -C "$REPO_DIR" commit -q -m "new"

  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$(git --git-dir="$TEST_DIR/remote.git" rev-parse refs/heads/main)" = "$(git -C "$REPO_DIR" rev-parse HEAD)" ]]
  grep -q "Push Successful" "$ZENITY_LOG"
}

@test "sets the upstream when the branch has none" {
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$REPO_DIR" rev-parse --abbrev-ref '@{u}')" = "origin/main" ]]
  grep -q "Set Upstream?" "$ZENITY_LOG"
  grep -q "Push Successful" "$ZENITY_LOG"
}

@test "cancels when the user declines setting upstream" {
  export ZENITY_QUESTION_STATUS=1
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  grep -q "Push Cancelled" "$ZENITY_LOG"
  [[ -z "$(git -C "$REPO_DIR" rev-parse --abbrev-ref '@{u}' 2>/dev/null || true)" ]]
}

@test "fails when no remote is configured" {
  git -C "$REPO_DIR" remote remove origin
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 1 ]]
  grep -q "No Remote" "$ZENITY_LOG"
}

@test "rejects a detached HEAD" {
  git -C "$REPO_DIR" checkout -q --detach HEAD
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 1 ]]
  grep -q "Detached HEAD" "$ZENITY_LOG"
}

@test "shows the real git error when push fails" {
  git -C "$REPO_DIR" push -q -u origin main
  rm -rf "$TEST_DIR/remote.git"
  echo "new" > "$REPO_DIR/new.txt"
  git -C "$REPO_DIR" add new.txt
  git -C "$REPO_DIR" commit -q -m "new"

  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -ne 0 ]]
  grep -q "Push Failed" "$ZENITY_LOG"
}

@test "works from a repository subfolder" {
  git -C "$REPO_DIR" push -q -u origin main
  mkdir -p "$REPO_DIR/sub"
  run "$SCRIPT_PATH" "$REPO_DIR/sub"
  [[ "$status" -eq 0 ]]
  grep -q "Push Successful" "$ZENITY_LOG"
}
