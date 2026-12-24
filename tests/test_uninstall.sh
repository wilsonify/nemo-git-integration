#!/usr/bin/env bats

load test_helper

setup() {
  ORIG_HOME="$HOME"
  TEST_DIR=$(mktemp -d)
  TEST_HOME=$(mktemp -d)
  export HOME="$TEST_HOME"
  mkdir -p "$HOME/.config/nemo" "$HOME/.local/share/nemo/actions" \
           "$HOME/.local/share/nemo-python/extensions" "$HOME/.local/share/icons" \
           "$HOME/.cache/nemo"
  UNINSTALL="$BATS_TEST_DIRNAME/../uninstall.sh"
  ACTIONS_DIR="$HOME/.local/share/nemo/actions"
  SCRIPTS_DIR="$HOME/.local/share/nemo-git-integration"
  LEGACY_SCRIPTS_DIR="$HOME/.local/share/nemo/nemo-git-integration"
  LAYOUT="$HOME/.config/nemo/actions-tree.json"
  LEGACY_LAYOUT="$HOME/.config/nemo/actions/actions-tree.json"
  EXT_DIR="$HOME/.local/share/nemo-python/extensions"
}

teardown() {
  export HOME="$ORIG_HOME"
  rm -rf "$TEST_DIR" "$TEST_HOME"
}

write_layout_with_ours() {
  mkdir -p "$(dirname "$LAYOUT")"
  python3 - "$BATS_TEST_DIRNAME/../nemo/actions-tree.json" "$LAYOUT" <<'PY'
import json, sys
template = json.load(open(sys.argv[1]))
user_action = {"uuid": "user-action.nemo_action", "type": "action", "user-label": None, "user-icon": None, "accelerator": None}
user_submenu = {"uuid": "user-submenu", "type": "submenu", "user-label": "Mine", "user-icon": None, "children": [
    {"uuid": "another.nemo_action", "type": "action", "user-label": None, "user-icon": None, "accelerator": None}
]}
doc = {"toplevel": [user_action, *template["toplevel"], user_submenu]}
json.dump(doc, open(sys.argv[2], "w"), indent=2)
PY
}

write_legacy_layout() {
  mkdir -p "$(dirname "$LEGACY_LAYOUT")"
  cat > "$LEGACY_LAYOUT" <<'EOF'
{"toplevel": [{"uuid": "git01a-init@untracked", "type": "action"}]}
EOF
}

# ========================================
# Uninstall behavior
# ========================================

@test "uninstall removes project files and keeps other actions and cache" {
  touch "$ACTIONS_DIR/git01a-init.nemo_action" "$ACTIONS_DIR/custom.nemo_action"
  mkdir -p "$SCRIPTS_DIR/s01-create" "$LEGACY_SCRIPTS_DIR/s01-create"
  touch "$SCRIPTS_DIR/s01-create/s01a-init.sh" "$LEGACY_SCRIPTS_DIR/s01-create/old.sh"
  touch "$EXT_DIR/nemo_git_status.py"
  mkdir -p "$EXT_DIR/__pycache__"
  touch "$EXT_DIR/__pycache__/nemo_git_status.cpython-311.pyc"
  touch "$HOME/.local/share/icons/add-file.png" "$HOME/.local/share/icons/custom.png"
  touch "$HOME/.cache/nemo_git_prev_branch" "$HOME/.cache/nemo_git_current_branch" \
        "$HOME/.cache/nemo_git_branch_created"
  mkdir -p "$HOME/.cache/nemo_git_pull_state"
  touch "$HOME/.cache/nemo_git_pull_state/head_before_pull"
  echo keep > "$HOME/.cache/nemo/keep.txt"

  run bash "$UNINSTALL"
  [[ "$status" -eq 0 ]]
  [[ ! -f "$ACTIONS_DIR/git01a-init.nemo_action" ]]
  [[ -f "$ACTIONS_DIR/custom.nemo_action" ]]
  [[ ! -d "$SCRIPTS_DIR" ]]
  [[ ! -d "$LEGACY_SCRIPTS_DIR" ]]
  [[ ! -f "$EXT_DIR/nemo_git_status.py" ]]
  [[ ! -d "$EXT_DIR/__pycache__" ]]
  [[ ! -f "$HOME/.local/share/icons/add-file.png" ]]
  [[ -f "$HOME/.local/share/icons/custom.png" ]]
  [[ ! -f "$HOME/.cache/nemo_git_prev_branch" ]]
  [[ ! -f "$HOME/.cache/nemo_git_current_branch" ]]
  [[ ! -f "$HOME/.cache/nemo_git_branch_created" ]]
  [[ ! -d "$HOME/.cache/nemo_git_pull_state" ]]
  [[ -f "$HOME/.cache/nemo/keep.txt" ]]
}

@test "uninstall removes the Git submenu but keeps user layout entries" {
  write_layout_with_ours
  run bash "$UNINSTALL"
  [[ "$status" -eq 0 ]]
  [[ -f "$LAYOUT" ]]
  python3 - "$LAYOUT" <<'PY'
import json, sys
doc = json.load(open(sys.argv[1]))
uuids = []
def walk(nodes):
    for node in nodes:
        uuids.append(node.get("uuid"))
        walk(node.get("children", []))
walk(doc["toplevel"])
assert "user-action.nemo_action" in uuids
assert "user-submenu" in uuids
assert "another.nemo_action" in uuids
assert "nemo-git-integration-git" not in uuids
assert not any(str(u).startswith("git0") for u in uuids), uuids
PY
  [[ "$(find "$(dirname "$LAYOUT")" -maxdepth 1 -name 'actions-tree.json.bak.*' | wc -l)" -eq 1 ]]
}

@test "uninstall deletes the layout file when only our submenu is present" {
  mkdir -p "$(dirname "$LAYOUT")"
  cp "$BATS_TEST_DIRNAME/../nemo/actions-tree.json" "$LAYOUT"
  run bash "$UNINSTALL"
  [[ "$status" -eq 0 ]]
  [[ ! -f "$LAYOUT" ]]
}

@test "uninstall leaves malformed layout untouched and reports failure" {
  mkdir -p "$(dirname "$LAYOUT")"
  printf '{broken json\n' > "$LAYOUT"
  touch "$ACTIONS_DIR/git01a-init.nemo_action"
  run bash "$UNINSTALL"
  [[ "$status" -ne 0 ]]
  [[ "$(cat "$LAYOUT")" = '{broken json' ]]
  [[ ! -f "$ACTIONS_DIR/git01a-init.nemo_action" ]]
}

@test "uninstall removes the legacy wrong-path layout only when it is ours" {
  write_legacy_layout
  run bash "$UNINSTALL"
  [[ "$status" -eq 0 ]]
  [[ ! -f "$LEGACY_LAYOUT" ]]

  mkdir -p "$(dirname "$LEGACY_LAYOUT")"
  printf '{"toplevel": []}\n' > "$LEGACY_LAYOUT"
  run bash "$UNINSTALL"
  [[ "$status" -eq 0 ]]
  [[ -f "$LEGACY_LAYOUT" ]]
}

@test "uninstall is idempotent" {
  run bash "$UNINSTALL"
  [[ "$status" -eq 0 ]]
  run bash "$UNINSTALL"
  [[ "$status" -eq 0 ]]
}

@test "uninstall handles missing files gracefully" {
  run bash "$UNINSTALL"
  [[ "$status" -eq 0 ]]
}

@test "piped uninstall finds the installed helper and updates the layout" {
  write_layout_with_ours
  mkdir -p "$SCRIPTS_DIR/lib"
  cp "$BATS_TEST_DIRNAME/../nemo-git-integration/lib/actions_tree.py" "$SCRIPTS_DIR/lib/"
  run bash -c "bash < '$UNINSTALL'"
  [[ "$status" -eq 0 ]]
  [[ -f "$LAYOUT" ]]
  grep -q '"uuid": "user-action.nemo_action"' "$LAYOUT"
  ! grep -q '"uuid": "nemo-git-integration-git"' "$LAYOUT"
  [[ ! -d "$SCRIPTS_DIR" ]]
}

# ========================================
# Help and options
# ========================================

@test "uninstall --help shows usage" {
  run bash "$UNINSTALL" --help
  [[ "$status" -eq 0 ]]
  [[ "$output" =~ "Usage:" ]]
  [[ "$output" =~ "--system" ]]
  [[ "$output" =~ "--all" ]]
  [[ "$output" =~ "--verify" ]]
}

@test "uninstall -h shows usage" {
  run bash "$UNINSTALL" -h
  [[ "$status" -eq 0 ]]
  [[ "$output" =~ "Usage:" ]]
}

@test "uninstall rejects unknown options" {
  run bash "$UNINSTALL" --unknown-option
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "Unknown option" ]]
}

# ========================================
# Verification
# ========================================

@test "uninstall --verify detects no files when clean" {
  CLEAN_HOME=$(mktemp -d)
  mkdir -p "$CLEAN_HOME/.cache"
  HOME="$CLEAN_HOME" run bash "$UNINSTALL" --verify
  [[ "$status" -eq 0 ]]
  [[ "$output" =~ "All nemo-git-integration files successfully removed" ]]
  rm -rf "$CLEAN_HOME"
}

@test "uninstall --verify detects user action files" {
  touch "$ACTIONS_DIR/git01a-init.nemo_action"
  run bash "$UNINSTALL" --verify
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "User action: git01a-init.nemo_action" ]]
}

@test "uninstall --verify detects user scripts directory" {
  mkdir -p "$SCRIPTS_DIR"
  run bash "$UNINSTALL" --verify
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "User scripts directory" ]]
}

@test "uninstall --verify detects legacy scripts directory" {
  mkdir -p "$LEGACY_SCRIPTS_DIR"
  run bash "$UNINSTALL" --verify
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "Legacy user scripts directory" ]]
}

@test "uninstall --verify detects Python extension" {
  touch "$EXT_DIR/nemo_git_status.py"
  run bash "$UNINSTALL" --verify
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "User Python extension" ]]
}

@test "uninstall --verify detects layout entries" {
  write_layout_with_ours
  run bash "$UNINSTALL" --verify
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "User config file" ]]
}

@test "uninstall --verify fails when layout is malformed" {
  mkdir -p "$(dirname "$LAYOUT")"
  printf '{broken\n' > "$LAYOUT"
  run bash "$UNINSTALL" --verify
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "User config file" ]]
}

@test "uninstall --verify detects legacy layout file" {
  write_legacy_layout
  run bash "$UNINSTALL" --verify
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "Legacy user layout file" ]]
}

@test "uninstall --verify detects icon files" {
  touch "$HOME/.local/share/icons/add-file.png"
  run bash "$UNINSTALL" --verify
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "User icon: add-file.png" ]]
}

@test "uninstall --verify detects state files" {
  touch "$HOME/.cache/nemo_git_prev_branch"
  run bash "$UNINSTALL" --verify
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "User state file: nemo_git_prev_branch" ]]
}

@test "uninstall --verify counts multiple files correctly" {
  TEST_HOME2=$(mktemp -d)
  mkdir -p "$TEST_HOME2/.local/share/nemo/actions" "$TEST_HOME2/.local/share/icons" "$TEST_HOME2/.cache"
  touch "$TEST_HOME2/.local/share/nemo/actions/git01a-init.nemo_action"
  touch "$TEST_HOME2/.local/share/nemo/actions/git02a-status.nemo_action"
  touch "$TEST_HOME2/.local/share/icons/add-file.png"

  HOME="$TEST_HOME2" run bash "$UNINSTALL" --verify
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "Files/directories found: 3" ]]
  rm -rf "$TEST_HOME2"
}

@test "uninstall then verify shows clean" {
  write_layout_with_ours
  touch "$ACTIONS_DIR/git01a-init.nemo_action"
  touch "$HOME/.local/share/icons/add-file.png"
  mkdir -p "$SCRIPTS_DIR"
  touch "$HOME/.cache/nemo_git_prev_branch"

  run bash "$UNINSTALL"
  [[ "$status" -eq 0 ]]
  run bash "$UNINSTALL" --verify
  [[ "$status" -eq 0 ]]
  [[ "$output" =~ "All nemo-git-integration files successfully removed" ]]
}
