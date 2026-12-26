#!/usr/bin/env bats

# Shared helpers for Bats tests. Loaded with: load test_helper

write_zenity_mock() {
  mkdir -p "$TEST_DIR/bin"
  cat > "$TEST_DIR/bin/zenity" <<'EOF'
#!/bin/bash
echo "[Zenity] $*" >> "$ZENITY_LOG"
if [[ "$*" == *"--entry"* ]]; then
  [ -n "${ZENITY_ENTRY:-}" ] && printf '%s\n' "$ZENITY_ENTRY"
  exit "${ZENITY_ENTRY_STATUS:-0}"
elif [[ "$*" == *"--list"* ]]; then
  [ -n "${ZENITY_LIST:-}" ] && printf '%s\n' "$ZENITY_LIST"
  exit "${ZENITY_LIST_STATUS:-0}"
elif [[ "$*" == *"--question"* ]]; then
  exit "${ZENITY_QUESTION_STATUS:-0}"
fi
exit 0
EOF
  chmod +x "$TEST_DIR/bin/zenity"
}

# Setup a sandbox where <sandbox>/scripts/<script> resolves ../lib.
# TEST_DIR is a separate workspace for repositories, so it never contains the
# sandbox. HOME is isolated per test so ~/.cache state never leaks.
setup_sandbox() {
  local script_rel="$1"
  TEST_DIR=$(mktemp -d)
  SANDBOX_DIR=$(mktemp -d)
  TEST_HOME=$(mktemp -d)
  mkdir -p "$SANDBOX_DIR/scripts" "$SANDBOX_DIR/lib" "$TEST_HOME/.cache"
  cp "$BATS_TEST_DIRNAME/../nemo-git-integration/lib/"*.sh "$SANDBOX_DIR/lib/"
  SCRIPT_PATH="$SANDBOX_DIR/scripts/$(basename "$script_rel")"
  cp "$BATS_TEST_DIRNAME/../nemo-git-integration/$script_rel" "$SCRIPT_PATH"
  chmod +x "$SCRIPT_PATH" "$SANDBOX_DIR/lib/check-context.sh"
  export HOME="$TEST_HOME"
  export ZENITY_LOG="$TEST_DIR/zenity_log.txt"
  export PATH="$TEST_DIR/bin:$PATH"
  write_zenity_mock
  git config --global init.defaultBranch main
  git config --global user.name "CI Runner"
  git config --global user.email "ci@example.com"
  git config --global core.quotePath false
}

teardown_sandbox() {
  # Tests may mock rm on PATH; use the system rm so teardown still cleans up.
  command -p rm -rf "$TEST_DIR" "$SANDBOX_DIR" "$TEST_HOME"
}

make_repo() {
  local dir="$1"
  mkdir -p "$dir"
  git -C "$dir" init -q
  echo "initial" > "$dir/file.txt"
  git -C "$dir" add file.txt
  git -C "$dir" commit -q -m "initial commit"
  git -C "$dir" branch -M main 2>/dev/null || true
}

make_remote_repo() {
  make_repo "$1"
}
