#!/usr/bin/env bats

load test_helper

setup() {
  setup_sandbox "s04-delete/s04h-unpush.sh"
  git init -q --bare "$TEST_DIR/remote.git"
  make_remote_repo "$TEST_DIR/repo"
  git -C "$TEST_DIR/repo" remote add origin "$TEST_DIR/remote.git"
  git -C "$TEST_DIR/repo" push -q -u origin main
  echo "two" > "$TEST_DIR/repo/two.txt"
  git -C "$TEST_DIR/repo" add two.txt
  git -C "$TEST_DIR/repo" commit -q -m "two"
  git -C "$TEST_DIR/repo" push -q
  echo "three" > "$TEST_DIR/repo/three.txt"
  git -C "$TEST_DIR/repo" add three.txt
  git -C "$TEST_DIR/repo" commit -q -m "three"
  git -C "$TEST_DIR/repo" push -q
  REPO_DIR="$TEST_DIR/repo"
  export ZENITY_ENTRY="1"
}

teardown() {
  teardown_sandbox
}

@test "removes the last commit from the remote and keeps the local commit" {
  LOCAL_HEAD=$(git -C "$REPO_DIR" rev-parse HEAD)
  EXPECTED_REMOTE=$(git -C "$REPO_DIR" rev-parse HEAD~1)

  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$(git --git-dir="$TEST_DIR/remote.git" rev-parse refs/heads/main)" = "$EXPECTED_REMOTE" ]]
  [[ "$(git -C "$REPO_DIR" rev-parse HEAD)" = "$LOCAL_HEAD" ]]
  grep -q "Unpush Successful" "$ZENITY_LOG"
  grep -q "Confirm Unpush" "$ZENITY_LOG"
}

@test "uses the upstream remote name instead of hardcoded origin" {
  git init -q --bare "$TEST_DIR/upstream.git"
  git -C "$REPO_DIR" remote rename origin upstream
  git -C "$REPO_DIR" remote set-url upstream "$TEST_DIR/upstream.git"
  git -C "$REPO_DIR" push -q -u upstream main
  EXPECTED_REMOTE=$(git -C "$REPO_DIR" rev-parse HEAD~1)

  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$(git --git-dir="$TEST_DIR/upstream.git" rev-parse refs/heads/main)" = "$EXPECTED_REMOTE" ]]
}

@test "rejects invalid commit counts" {
  export ZENITY_ENTRY="abc"
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 1 ]]
  grep -q "Invalid Input" "$ZENITY_LOG"

  export ZENITY_ENTRY="0"
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 1 ]]

  export ZENITY_ENTRY="99"
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 1 ]]
}

@test "fails without an upstream" {
  git init -q "$TEST_DIR/local-only"
  echo x > "$TEST_DIR/local-only/a.txt"
  git -C "$TEST_DIR/local-only" add a.txt
  git -C "$TEST_DIR/local-only" commit -q -m init
  run "$SCRIPT_PATH" "$TEST_DIR/local-only"
  [[ "$status" -eq 1 ]]
  grep -q "No Upstream" "$ZENITY_LOG"
}

@test "rejects a detached HEAD" {
  git -C "$REPO_DIR" checkout -q --detach HEAD
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 1 ]]
  grep -q "Detached HEAD" "$ZENITY_LOG"
}

@test "fails when the remote has moved (force-with-lease)" {
  git clone -q "$TEST_DIR/remote.git" "$TEST_DIR/other"
  git -C "$TEST_DIR/other" config user.name "Other"
  git -C "$TEST_DIR/other" config user.email "other@example.com"
  echo "other" > "$TEST_DIR/other/other.txt"
  git -C "$TEST_DIR/other" add other.txt
  git -C "$TEST_DIR/other" commit -q -m "other"
  git -C "$TEST_DIR/other" push -q

  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -ne 0 ]]
  grep -q "Unpush Failed" "$ZENITY_LOG"
}

@test "cancels when the user declines confirmation" {
  export ZENITY_QUESTION_STATUS=1
  REMOTE_HEAD=$(git --git-dir="$TEST_DIR/remote.git" rev-parse refs/heads/main)
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$(git --git-dir="$TEST_DIR/remote.git" rev-parse refs/heads/main)" = "$REMOTE_HEAD" ]]
}
