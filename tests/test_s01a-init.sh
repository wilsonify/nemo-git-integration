#!/usr/bin/env bats

setup() {
  TEST_DIR=$(mktemp -d)
  SOURCE_DIR="${BATS_TEST_DIRNAME}/../scripts"
  SCRIPT_NAME="init.sh"
  SCRIPT_PATH="$SOURCE_DIR/$SCRIPT_NAME"

  cp "$SCRIPT_PATH" "$TEST_DIR/$SCRIPT_NAME"
  chmod +x "$TEST_DIR/$SCRIPT_NAME"

  export PATH="$TEST_DIR:$PATH"
  cat > "$TEST_DIR/zenity" <<'EOF'
#!/bin/bash
echo "[Zenity Mock] $@" >&2
exit 0
EOF
  chmod +x "$TEST_DIR/zenity"
}

teardown() {
  rm -rf "$TEST_DIR"
}

@test "init.sh initializes a git repository successfully" {
  run "$TEST_DIR/$SCRIPT_NAME" "$TEST_DIR"

  [ "$status" -eq 0 ]
  [ -d "$TEST_DIR/.git" ]

  git -C "$TEST_DIR" rev-parse --is-inside-work-tree | grep -q "true"
}

@test "init.sh fails on invalid path" {
  INVALID_DIR="/nonexistent/path/to/repo"
  run "$TEST_DIR/$SCRIPT_NAME" "$INVALID_DIR"

  [ "$status" -ne 0 ]
  [ ! -d "$INVALID_DIR/.git" ]
}
