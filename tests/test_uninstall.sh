#!/usr/bin/env bats

setup() {
  mkdir -p "$HOME/.config/nemo/actions"
  mkdir -p "$HOME/.local/share/nemo/actions"
  mkdir -p "$HOME/.local/share/nemo/nemo-git-integration/scripts"
  mkdir -p "$HOME/.local/share/nemo-python/extensions"
  mkdir -p "$HOME/.local/share/icons"
  mkdir -p "$HOME/.cache/nemo"
}

teardown() {
  rm -rf "$HOME/.config/nemo" 2>/dev/null || true
  rm -rf "$HOME/.local/share/nemo" 2>/dev/null || true
  rm -rf "$HOME/.local/share/nemo-python" 2>/dev/null || true
  rm -rf "$HOME/.local/share/icons" 2>/dev/null || true
  rm -rf "$HOME/.cache/nemo" 2>/dev/null || true
}

@test "uninstall removes layout file" {
  touch "$HOME/.config/nemo/actions/actions-tree.json"
  run ./uninstall.sh
  [ "$status" -eq 0 ]
  [ ! -f "$HOME/.config/nemo/actions/actions-tree.json" ]
}

@test "uninstall removes extension file" {
  touch "$HOME/.local/share/nemo-python/extensions/nemo_git_status.py"
  mkdir -p "$HOME/.local/share/nemo-python/extensions/__pycache__"
  touch "$HOME/.local/share/nemo-python/extensions/__pycache__/nemo_git_status.pyc"

  run ./uninstall.sh
  [ "$status" -eq 0 ]
  [ ! -f "$HOME/.local/share/nemo-python/extensions/nemo_git_status.py" ]
  [ ! -d "$HOME/.local/share/nemo-python/extensions/__pycache__" ]
}

@test "uninstall removes action files" {
  touch "$HOME/.local/share/nemo/actions/git01a-init.nemo_action"
  touch "$HOME/.local/share/nemo/actions/git02a-status.nemo_action"

  run ./uninstall.sh
  [ "$status" -eq 0 ]
  [ ! -f "$HOME/.local/share/nemo/actions/git01a-init.nemo_action" ]
  [ ! -f "$HOME/.local/share/nemo/actions/git02a-status.nemo_action" ]
}

@test "uninstall removes script directory" {
  touch "$HOME/.local/share/nemo/nemo-git-integration/scripts/test.sh"

  run ./uninstall.sh
  [ "$status" -eq 0 ]
  [ ! -d "$HOME/.local/share/nemo/nemo-git-integration" ]
}

@test "uninstall removes icon files" {
  touch "$HOME/.local/share/icons/add-file.png"
  touch "$HOME/.local/share/icons/construction.png"

  run ./uninstall.sh
  [ "$status" -eq 0 ]
  [ ! -f "$HOME/.local/share/icons/add-file.png" ]
  [ ! -f "$HOME/.local/share/icons/construction.png" ]
}

@test "uninstall clears Nemo cache" {
  touch "$HOME/.cache/nemo/test-cache"

  run ./uninstall.sh
  [ "$status" -eq 0 ]
  [ ! -d "$HOME/.cache/nemo" ]
}

@test "uninstall is idempotent" {
  run ./uninstall.sh
  [ "$status" -eq 0 ]

  run ./uninstall.sh
  [ "$status" -eq 0 ]
}

@test "uninstall handles missing files gracefully" {
  run ./uninstall.sh
  [ "$status" -eq 0 ]
}

@test "uninstall --help shows usage" {
  run ./uninstall.sh --help
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Usage:" ]]
}

@test "uninstall -h shows usage" {
  run ./uninstall.sh -h
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Usage:" ]]
}

@test "uninstall rejects unknown options" {
  run ./uninstall.sh --unknown-option
  [ "$status" -eq 1 ]
  [[ "$output" =~ "Unknown option" ]]
}
