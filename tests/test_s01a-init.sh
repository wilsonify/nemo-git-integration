#!/usr/bin/env bats

load test_helper

setup() {
  setup_sandbox "s01-create/s01a-init.sh"
  mkdir -p "$TEST_DIR/target"
}

teardown() {
  teardown_sandbox
}

@test "s01a-init.sh initializes a git repository successfully" {
  run "$SCRIPT_PATH" "$TEST_DIR/target"
  [[ "$status" -eq 0 ]]
  [[ -d "$TEST_DIR/target/.git" ]]
  [[ "$(git -C "$TEST_DIR/target" rev-parse --is-inside-work-tree)" = "true" ]]
  grep -q "Git Init Success" "$ZENITY_LOG"
}

@test "s01a-init.sh fails on invalid path" {
  run "$SCRIPT_PATH" "/nonexistent/path/to/repo"
  [[ "$status" -ne 0 ]]
  grep -q "Directory Error" "$ZENITY_LOG"
}

@test "s01a-init.sh rejects a folder that is already a repository" {
  git -C "$TEST_DIR/target" init -q
  run "$SCRIPT_PATH" "$TEST_DIR/target"
  [[ "$status" -eq 1 ]]
  grep -q "Already a Git Repository" "$ZENITY_LOG"
}

@test "s01a-init.sh rejects a subfolder inside an existing repository" {
  make_repo "$TEST_DIR/repo"
  mkdir -p "$TEST_DIR/repo/nested"
  run "$SCRIPT_PATH" "$TEST_DIR/repo/nested"
  [[ "$status" -eq 1 ]]
  grep -q "Already a Git Repository" "$ZENITY_LOG"
  [[ ! -d "$TEST_DIR/repo/nested/.git" ]]
}
