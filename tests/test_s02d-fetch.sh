#!/usr/bin/env bats

load test_helper

setup() {
  setup_sandbox "s02-read/s02d-fetch.sh"
  git init -q --bare "$TEST_DIR/remote.git"
  make_remote_repo "$TEST_DIR/repo"
  git -C "$TEST_DIR/repo" remote add origin "$TEST_DIR/remote.git"
  REPO_DIR="$TEST_DIR/repo"
}

teardown() {
  teardown_sandbox
}

@test "fetches from the only remote automatically" {
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  grep -q "Fetch Complete" "$ZENITY_LOG"
}

@test "fetches from a repository subfolder" {
  mkdir -p "$REPO_DIR/sub"
  run "$SCRIPT_PATH" "$REPO_DIR/sub"
  [[ "$status" -eq 0 ]]
  grep -q "Fetch Complete" "$ZENITY_LOG"
}

@test "fails when there is no remote" {
  git init -q "$TEST_DIR/no-remote"
  run "$SCRIPT_PATH" "$TEST_DIR/no-remote"
  [[ "$status" -eq 1 ]]
  grep -q "No Remotes" "$ZENITY_LOG"
}

@test "asks which remote to use when several exist" {
  git -C "$REPO_DIR" remote add backup "$TEST_DIR/remote.git"
  export ZENITY_LIST="origin"

  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  grep -q -- "--list" "$ZENITY_LOG"
  grep -q "Fetch Complete" "$ZENITY_LOG"
}

@test "cancels cleanly when remote selection is cancelled" {
  git -C "$REPO_DIR" remote add backup "$TEST_DIR/remote.git"
  export ZENITY_LIST_STATUS=1

  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  grep -q "Cancelled" "$ZENITY_LOG"
}

@test "reports the real git error when fetch fails" {
  rm -rf "$TEST_DIR/remote.git"
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -ne 0 ]]
  grep -q "Git Fetch Error" "$ZENITY_LOG"
}

@test "reports Not a Git Repository outside a repo" {
  mkdir "$TEST_DIR/plain"
  run "$SCRIPT_PATH" "$TEST_DIR/plain"
  [[ "$status" -ne 0 ]]
  grep -q "Not a Git Repository" "$ZENITY_LOG"
}
