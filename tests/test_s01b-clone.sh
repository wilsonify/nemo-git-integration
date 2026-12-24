#!/usr/bin/env bats

load test_helper

setup() {
  setup_sandbox "s01-create/s01b-clone.sh"
  make_remote_repo "$TEST_DIR/source-repo"
  mkdir -p "$TEST_DIR/clones"
}

teardown() {
  teardown_sandbox
}

@test "s01b-clone.sh clones a repository successfully" {
  export ZENITY_ENTRY="$TEST_DIR/source-repo"
  run "$SCRIPT_PATH" "$TEST_DIR/clones"
  [[ "$status" -eq 0 ]]
  [[ -d "$TEST_DIR/clones/source-repo/.git" ]]
  grep -q "Clone Success" "$ZENITY_LOG"
}

@test "s01b-clone.sh shows error when no URL is entered" {
  export ZENITY_ENTRY=""
  run "$SCRIPT_PATH" "$TEST_DIR/clones"
  [[ "$status" -eq 1 ]]
  [[ ! -d "$TEST_DIR/clones/.git" ]]
  grep -q "No URL Entered" "$ZENITY_LOG"
}

@test "s01b-clone.sh rejects an invalid URL format" {
  export ZENITY_ENTRY="not a repository url"
  run "$SCRIPT_PATH" "$TEST_DIR/clones"
  [[ "$status" -eq 1 ]]
  grep -q "Invalid URL" "$ZENITY_LOG"
}

@test "s01b-clone.sh handles clone failure" {
  export ZENITY_ENTRY="$TEST_DIR/does-not-exist"
  run "$SCRIPT_PATH" "$TEST_DIR/clones"
  [[ "$status" -ne 0 ]]
  grep -q "Clone Failed" "$ZENITY_LOG"
}

@test "s01b-clone.sh exits cleanly when the URL dialog is cancelled" {
  export ZENITY_ENTRY_STATUS=1
  run "$SCRIPT_PATH" "$TEST_DIR/clones"
  [[ "$status" -eq 0 ]]
}

@test "s01b-clone.sh shows Directory Error for an invalid destination" {
  run "$SCRIPT_PATH" "/nonexistent/destination"
  [[ "$status" -ne 0 ]]
  grep -q "Directory Error" "$ZENITY_LOG"
}
