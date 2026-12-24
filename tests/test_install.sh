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
  LAYOUT="$HOME/.config/nemo/actions-tree.json"
  LEGACY_LAYOUT="$HOME/.config/nemo/actions/actions-tree.json"
}

teardown() {
  export HOME="$ORIG_HOME"
  rm -rf "$TEST_DIR" "$TEST_HOME"
}

@test "fresh install writes files to the correct paths" {
  run bash "$INSTALL"
  [[ "$status" -eq 0 ]]
  [[ -f "$LAYOUT" ]]
  [[ ! -e "$LEGACY_LAYOUT" ]]
  [[ -x "$SCRIPTS_DIR/s01-create/s01a-init.sh" ]]
  [[ -x "$SCRIPTS_DIR/lib/check-context.sh" ]]
  [[ -f "$SCRIPTS_DIR/lib/actions_tree.py" ]]
  [[ -f "$SCRIPTS_DIR/actions-tree.json" ]]
  [[ -f "$SCRIPTS_DIR/manifest.txt" ]]
  [[ -f "$ACTIONS_DIR/git01a-init.nemo_action" ]]
  [[ -f "$ACTIONS_DIR/git04d-unbranch.nemo_action" ]]
  [[ -f "$HOME/.local/share/nemo-python/extensions/nemo_git_status.py" ]]
  grep -q '^version=' "$SCRIPTS_DIR/manifest.txt"
  grep -q '"uuid": "git01a-init.nemo_action"' "$LAYOUT"
  ! grep -q '@untracked' "$LAYOUT"
}

@test "installed layout uses only current action IDs" {
  run bash "$INSTALL"
  [[ "$status" -eq 0 ]]
  python3 - "$LAYOUT" <<'PY'
import json, sys
doc = json.load(open(sys.argv[1]))
ids = []
def walk(nodes):
    for node in nodes:
        if node.get("type") == "action":
            ids.append(node["uuid"])
        elif node.get("type") == "submenu":
            walk(node.get("children", []))
walk(doc["toplevel"])
assert ids, "no actions found"
for uuid in ids:
    assert uuid.endswith(".nemo_action"), uuid
    assert "@untracked" not in uuid, uuid
PY
}

@test "every installed action Exec target exists and is executable" {
  run bash "$INSTALL"
  [[ "$status" -eq 0 ]]
  for action in "$ACTIONS_DIR"/git*.nemo_action; do
    exec_line=$(grep -m1 '^Exec=' "$action")
    path="${exec_line#Exec=}"
    path="${path%% *}"
    path="${path%\"}"
    [[ -x "$path" ]] || { echo "Missing Exec target: $path"; return 1; }
  done
}

@test "install preserves existing user layout entries and creates a backup" {
  mkdir -p "$(dirname "$LAYOUT")"
  cat > "$LAYOUT" <<'EOF'
{
  "toplevel": [
    {
      "uuid": "user-action.nemo_action",
      "type": "action",
      "user-label": null,
      "user-icon": null,
      "accelerator": null
    }
  ]
}
EOF
  run bash "$INSTALL"
  [[ "$status" -eq 0 ]]
  grep -q '"uuid": "user-action.nemo_action"' "$LAYOUT"
  grep -q '"uuid": "nemo-git-integration-git"' "$LAYOUT"
  backup_count=$(find "$(dirname "$LAYOUT")" -maxdepth 1 -name 'actions-tree.json.bak.*' | wc -l)
  [[ "$backup_count" -eq 1 ]]
}

@test "reinstall is idempotent and creates no duplicates" {
  run bash "$INSTALL"
  [[ "$status" -eq 0 ]]
  first=$(cat "$LAYOUT")
  run bash "$INSTALL"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$LAYOUT")" = "$first" ]]
  [[ "$(grep -c '"uuid": "nemo-git-integration-git"' "$LAYOUT")" -eq 1 ]]
  [[ "$(grep -c '"uuid": "git01a-init.nemo_action"' "$LAYOUT")" -eq 1 ]]
  backup_count=$(find "$(dirname "$LAYOUT")" -maxdepth 1 -name 'actions-tree.json.bak.*' | wc -l)
  [[ "$backup_count" -eq 0 ]]
}

@test "malformed existing layout is refused and left untouched" {
  mkdir -p "$(dirname "$LAYOUT")"
  printf '{not valid json\n' > "$LAYOUT"
  before=$(cat "$LAYOUT")
  run bash "$INSTALL"
  [[ "$status" -ne 0 ]]
  [[ "$(cat "$LAYOUT")" = "$before" ]]
  [[ ! -d "$SCRIPTS_DIR" ]]
  [[ ! -d "$ACTIONS_DIR" ]]
  [[ "$(find "$(dirname "$LAYOUT")" -maxdepth 1 -name 'actions-tree.json.bak.*' | wc -l)" -eq 0 ]]
}

@test "dry-run lists changes and creates nothing" {
  run bash "$INSTALL" --dry-run
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"dry-run"* ]]
  [[ ! -d "$SCRIPTS_DIR" ]]
  [[ ! -d "$ACTIONS_DIR" ]]
  [[ ! -f "$LAYOUT" ]]
}

@test "dry-run does not modify an existing layout" {
  mkdir -p "$(dirname "$LAYOUT")"
  printf '{"toplevel": []}\n' > "$LAYOUT"
  run bash "$INSTALL" --dry-run
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$LAYOUT")" = '{"toplevel": []}' ]]
  [[ "$(find "$(dirname "$LAYOUT")" -maxdepth 1 -name 'actions-tree.json.bak.*' | wc -l)" -eq 0 ]]
}

@test "install migrates legacy install and keeps cache" {
  mkdir -p "$HOME/.local/share/nemo/nemo-git-integration/s01-create"
  touch "$HOME/.local/share/nemo/nemo-git-integration/s01-create/old.sh"
  mkdir -p "$HOME/.config/nemo/actions" "$HOME/.local/share/icons" "$HOME/.local/share/nemo/actions"
  cat > "$LEGACY_LAYOUT" <<'EOF'
{"toplevel": [{"uuid": "git01a-init@untracked", "type": "action"}]}
EOF
  touch "$HOME/.local/share/nemo/actions/git01a-init.nemo_action"
  touch "$HOME/.local/share/icons/add-file.png"
  mkdir -p "$HOME/.cache/nemo"
  echo keep > "$HOME/.cache/nemo/keep.txt"

  run bash "$INSTALL"
  [[ "$status" -eq 0 ]]
  [[ ! -d "$HOME/.local/share/nemo/nemo-git-integration" ]]
  [[ ! -f "$LEGACY_LAYOUT" ]]
  [[ ! -f "$HOME/.local/share/icons/add-file.png" ]]
  [[ -f "$HOME/.cache/nemo/keep.txt" ]]
  [[ -f "$LAYOUT" ]]
  grep -q '^Exec=.*\.local/share/nemo-git-integration/' "$ACTIONS_DIR/git01a-init.nemo_action"

  run bash "$INSTALL" --verify
  [[ "$status" -eq 0 ]]
}

@test "verify fails before installation" {
  run bash "$INSTALL" --verify
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Manifest not found"* ]]
}

@test "verify succeeds after install and fails when a script is missing" {
  run bash "$INSTALL"
  [[ "$status" -eq 0 ]]
  run bash "$INSTALL" --verify
  [[ "$status" -eq 0 ]]

  rm -f "$SCRIPTS_DIR/s02-read/s02a-status.sh"
  run bash "$INSTALL" --verify
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Missing file"* || "$output" == *"Exec target"* ]]
}

@test "version matches debian/changelog" {
  expected=$(head -n 1 "$BATS_TEST_DIRNAME/../debian/changelog" | sed -n 's/.*(\([^)]*\)).*/\1/p')
  run bash "$INSTALL" --version
  [[ "$status" -eq 0 ]]
  [[ "$output" = "$expected" ]]
}

@test "help shows installer options" {
  run bash "$INSTALL" --help
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Usage:"* ]]
  [[ "$output" == *"--dry-run"* ]]
  [[ "$output" == *"--verify"* ]]
  [[ "$output" == *"--restart"* ]]
  [[ "$output" == *"--ref"* ]]
}

@test "rejects unknown options" {
  run bash "$INSTALL" --unknown-option
  [[ "$status" -ne 0 ]]
}

@test "fresh install then uninstall verifies clean" {
  run bash "$INSTALL"
  [[ "$status" -eq 0 ]]
  run bash "$INSTALL" --verify
  [[ "$status" -eq 0 ]]

  run bash "$UNINSTALL"
  [[ "$status" -eq 0 ]]
  [[ ! -f "$LAYOUT" ]]
  [[ ! -d "$SCRIPTS_DIR" ]]
  [[ ! -f "$ACTIONS_DIR/git01a-init.nemo_action" ]]

  run bash "$UNINSTALL" --verify
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"All nemo-git-integration files successfully removed"* ]]
}

@test "missing zenity stops install with the apt install line" {
  FARM="$TEST_DIR/farm"
  mkdir -p "$FARM"
  ln -s "$(command -v git)" "$FARM/git"
  ln -s "$(command -v python3)" "$FARM/python3"
  ln -s "$(command -v dirname)" "$FARM/dirname"
  run env PATH="$FARM" /bin/bash "$INSTALL"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Missing required commands"* ]]
  [[ "$output" == *"sudo apt install -y zenity"* ]]
  [[ ! -d "$SCRIPTS_DIR" ]]
}
