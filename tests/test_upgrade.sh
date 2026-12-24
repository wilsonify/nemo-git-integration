#!/usr/bin/env bats

load test_helper

setup() {
  ORIG_HOME="$HOME"
  TEST_DIR=$(mktemp -d)
  TEST_HOME=$(mktemp -d)
  export HOME="$TEST_HOME"
  export ZENITY_LOG="$TEST_DIR/zenity_log.txt"
  mkdir -p "$TEST_DIR/bin" "$HOME/.cache"
  export PATH="$TEST_DIR/bin:$PATH"
  write_zenity_mock
  INSTALL="$BATS_TEST_DIRNAME/../install.sh"
  UNINSTALL="$BATS_TEST_DIRNAME/../uninstall.sh"
  ACTIONS_DIR="$HOME/.local/share/nemo/actions"
  SCRIPTS_DIR="$HOME/.local/share/nemo-git-integration"
  LEGACY_SCRIPTS_DIR="$HOME/.local/share/nemo/nemo-git-integration"
  LAYOUT="$HOME/.config/nemo/actions-tree.json"
  LEGACY_LAYOUT="$HOME/.config/nemo/actions/actions-tree.json"
}

teardown() {
  export HOME="$ORIG_HOME"
  rm -rf "$TEST_DIR" "$TEST_HOME"
}

create_broken_legacy_install() {
  mkdir -p "$LEGACY_SCRIPTS_DIR/s01-create" "$ACTIONS_DIR" "$HOME/.local/share/icons" "$HOME/.cache/nemo"
  cat > "$LEGACY_SCRIPTS_DIR/s01-create/s01a-init.sh" <<'EOF'
#!/bin/bash
echo "old broken script"
EOF
  chmod +x "$LEGACY_SCRIPTS_DIR/s01-create/s01a-init.sh"
  mkdir -p "$(dirname "$LEGACY_LAYOUT")"
  cat > "$LEGACY_LAYOUT" <<'EOF'
{"toplevel": [
  {"uuid": "git01a-init@untracked", "type": "action", "position": 1},
  {"uuid": "git02a-status@untracked", "type": "action", "position": 2}
]}
EOF
  cat > "$ACTIONS_DIR/git01a-init.nemo_action" <<'EOF'
[Nemo Action]
Name=Git Init
Exec=~/.local/share/nemo/nemo-git-integration/s01-create/s01a-init.sh "%F"
Conditions=filename .git;
EOF
  touch "$HOME/.local/share/icons/add-file.png"
  echo "keep" > "$HOME/.cache/nemo/keep.txt"
}

@test "upgrade from broken legacy install, verify, uninstall, verify" {
  create_broken_legacy_install

  run bash "$INSTALL"
  [[ "$status" -eq 0 ]]
  [[ ! -d "$LEGACY_SCRIPTS_DIR" ]]
  [[ ! -f "$LEGACY_LAYOUT" ]]
  [[ ! -f "$HOME/.local/share/icons/add-file.png" ]]
  [[ -f "$LAYOUT" ]]
  [[ -f "$SCRIPTS_DIR/manifest.txt" ]]
  [[ -f "$ACTIONS_DIR/git04d-unbranch.nemo_action" ]]
  grep -q "$SCRIPTS_DIR/s01-create/s01a-init.sh" "$ACTIONS_DIR/git01a-init.nemo_action"
  ! grep -q '@untracked' "$LAYOUT"

  run bash "$INSTALL" --verify
  [[ "$status" -eq 0 ]]

  run bash "$UNINSTALL"
  [[ "$status" -eq 0 ]]
  [[ ! -f "$LAYOUT" ]]
  [[ ! -d "$SCRIPTS_DIR" ]]
  [[ ! -f "$ACTIONS_DIR/git01a-init.nemo_action" ]]
  [[ ! -f "$HOME/.local/share/nemo-python/extensions/nemo_git_status.py" ]]
  [[ -f "$HOME/.cache/nemo/keep.txt" ]]
  [[ ! -f "$HOME/.cache/nemo_git_prev_branch" ]]

  run bash "$UNINSTALL" --verify
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"All nemo-git-integration files successfully removed"* ]]
}

@test "upgrade preserves modern user layout entries" {
  mkdir -p "$(dirname "$LAYOUT")"
  cat > "$LAYOUT" <<'EOF'
{
  "toplevel": [
    {"uuid": "my-user-action.nemo_action", "type": "action", "user-label": null, "user-icon": null, "accelerator": null}
  ]
}
EOF
  create_broken_legacy_install

  run bash "$INSTALL"
  [[ "$status" -eq 0 ]]
  grep -q '"uuid": "my-user-action.nemo_action"' "$LAYOUT"
  grep -q '"uuid": "nemo-git-integration-git"' "$LAYOUT"
  [[ "$(find "$(dirname "$LAYOUT")" -maxdepth 1 -name 'actions-tree.json.bak.*' | wc -l)" -eq 1 ]]

  run bash "$INSTALL" --verify
  [[ "$status" -eq 0 ]]
}

@test "reinstall after upgrade stays valid" {
  create_broken_legacy_install
  run bash "$INSTALL"
  [[ "$status" -eq 0 ]]
  run bash "$INSTALL"
  [[ "$status" -eq 0 ]]
  [[ "$(grep -c '"uuid": "nemo-git-integration-git"' "$LAYOUT")" -eq 1 ]]
  [[ "$(grep -c '"uuid": "git01a-init.nemo_action"' "$LAYOUT")" -eq 1 ]]
  run bash "$INSTALL" --verify
  [[ "$status" -eq 0 ]]
}
