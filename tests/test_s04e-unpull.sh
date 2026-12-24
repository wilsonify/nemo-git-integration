#!/usr/bin/env bats

load test_helper

setup() {
  setup_sandbox "s04-delete/s04e-unpull.sh"
  make_repo "$TEST_DIR/repo"
  REPO_DIR="$TEST_DIR/repo"
  export HOME="$TEST_HOME"
}

teardown() {
  teardown_sandbox
}

@test "fails if target dir is inaccessible" {
  run "$SCRIPT_PATH" "$TEST_DIR/nonexistent"
  [[ "$status" -eq 1 ]]
  grep -q "Directory Error" "$ZENITY_LOG"
}

@test "fails if target is not a git repo" {
  mkdir -p "$TEST_DIR/not_a_git"
  run "$SCRIPT_PATH" "$TEST_DIR/not_a_git"
  [[ "$status" -eq 1 ]]
  grep -q "Not a Git Repository" "$ZENITY_LOG"
}

@test "fails if state directory missing" {
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 1 ]]
  grep -q "State Missing" "$ZENITY_LOG"
}

@test "fails if pull HEAD state file missing" {
  mkdir -p "$HOME/.cache/nemo_git_pull_state"
  echo "true" > "$HOME/.cache/nemo_git_pull_state/was_stashed"
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 1 ]]
  grep -q "Missing saved HEAD commit hash" "$ZENITY_LOG"
}

@test "fails if saved HEAD hash is not a commit in this repo" {
  mkdir -p "$HOME/.cache/nemo_git_pull_state"
  echo "0000000000000000000000000000000000000000" > "$HOME/.cache/nemo_git_pull_state/head_before_pull"
  echo "false" > "$HOME/.cache/nemo_git_pull_state/was_stashed"
  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 1 ]]
  grep -q "State Missing" "$ZENITY_LOG"
}

@test "exits cleanly if no pull to undo (HEAD matches)" {
  mkdir -p "$HOME/.cache/nemo_git_pull_state"
  git -C "$REPO_DIR" rev-parse HEAD > "$HOME/.cache/nemo_git_pull_state/head_before_pull"
  echo "false" > "$HOME/.cache/nemo_git_pull_state/was_stashed"

  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  grep -q "Nothing to Undo" "$ZENITY_LOG"
  [[ ! -d "$HOME/.cache/nemo_git_pull_state" ]]
}

@test "successful reset without stash" {
  mkdir -p "$HOME/.cache/nemo_git_pull_state"
  ORIGINAL_HEAD=$(git -C "$REPO_DIR" rev-parse HEAD)
  echo "$ORIGINAL_HEAD" > "$HOME/.cache/nemo_git_pull_state/head_before_pull"
  echo "false" > "$HOME/.cache/nemo_git_pull_state/was_stashed"

  echo "change" >> "$REPO_DIR/file.txt"
  git -C "$REPO_DIR" add file.txt
  git -C "$REPO_DIR" commit -q -m "change"

  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$REPO_DIR" rev-parse HEAD)" = "$ORIGINAL_HEAD" ]]
  [[ ! -d "$HOME/.cache/nemo_git_pull_state" ]]
  grep -q "Unpull Success" "$ZENITY_LOG"
}

@test "successful reset from a repository subfolder" {
  mkdir -p "$HOME/.cache/nemo_git_pull_state" "$REPO_DIR/sub"
  ORIGINAL_HEAD=$(git -C "$REPO_DIR" rev-parse HEAD)
  echo "$ORIGINAL_HEAD" > "$HOME/.cache/nemo_git_pull_state/head_before_pull"
  echo "false" > "$HOME/.cache/nemo_git_pull_state/was_stashed"
  echo "change" >> "$REPO_DIR/file.txt"
  git -C "$REPO_DIR" commit -q -am "change"

  run "$SCRIPT_PATH" "$REPO_DIR/sub"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$REPO_DIR" rev-parse HEAD)" = "$ORIGINAL_HEAD" ]]
}

@test "restores stashed changes after reset" {
  mkdir -p "$HOME/.cache/nemo_git_pull_state"
  ORIGINAL_HEAD=$(git -C "$REPO_DIR" rev-parse HEAD)
  echo "$ORIGINAL_HEAD" > "$HOME/.cache/nemo_git_pull_state/head_before_pull"
  echo "true" > "$HOME/.cache/nemo_git_pull_state/was_stashed"
  echo "stashed change" >> "$REPO_DIR/file.txt"
  git -C "$REPO_DIR" stash push -q -u
  echo "pulled change" > "$REPO_DIR/pulled.txt"
  git -C "$REPO_DIR" add pulled.txt
  git -C "$REPO_DIR" commit -q -m "pulled"

  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$REPO_DIR" rev-parse HEAD)" = "$ORIGINAL_HEAD" ]]
  grep -q "stashed change" "$REPO_DIR/file.txt"
  [[ ! -f "$REPO_DIR/pulled.txt" ]]
  grep -q "Unpull Success" "$ZENITY_LOG"
}

@test "cancels when user declines confirmation" {
  mkdir -p "$HOME/.cache/nemo_git_pull_state"
  ORIGINAL_HEAD=$(git -C "$REPO_DIR" rev-parse HEAD)
  echo "$ORIGINAL_HEAD" > "$HOME/.cache/nemo_git_pull_state/head_before_pull"
  echo "false" > "$HOME/.cache/nemo_git_pull_state/was_stashed"
  echo "change" >> "$REPO_DIR/file.txt"
  git -C "$REPO_DIR" commit -q -am "change"
  NEW_HEAD=$(git -C "$REPO_DIR" rev-parse HEAD)
  export ZENITY_QUESTION_STATUS=1

  run "$SCRIPT_PATH" "$REPO_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$REPO_DIR" rev-parse HEAD)" = "$NEW_HEAD" ]]
  [[ -d "$HOME/.cache/nemo_git_pull_state" ]]
}
