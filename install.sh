#!/usr/bin/env bash
set -euo pipefail

HOME_DIR="${HOME}"
ICONS_DIR="${HOME_DIR}/.local/share/icons"
NEMO_ACTIONS_DIR="${HOME_DIR}/.local/share/nemo/actions"
SCRIPTS_DIR="${HOME_DIR}/.local/share/nemo/nemo-git-integration/scripts"
CONFIG_DIR="${HOME_DIR}/.config/nemo/actions"
PYTHON_EXT_DIR="${HOME_DIR}/.local/share/nemo-python/extensions"

log() { echo "[INFO] $*"; }

require_cmds() {
  for cmd in cp mkdir sed find; do
    command -v "$cmd" >/dev/null || { echo "[ERROR] Missing required command: $cmd"; exit 1; }
  done
}

install_files() {
  mkdir -p "$ICONS_DIR" "$NEMO_ACTIONS_DIR" "$SCRIPTS_DIR" "$CONFIG_DIR" "$PYTHON_EXT_DIR"

  cp -r ./icons/* "$ICONS_DIR/"
  cp -r ./actions/* "$NEMO_ACTIONS_DIR/"
  cp -r ./scripts/* "$SCRIPTS_DIR/"
  cp -r ./config/* "$CONFIG_DIR/"
  cp ./nemo-python/extensions/nemo_git_status.py "$PYTHON_EXT_DIR/"

  find "$NEMO_ACTIONS_DIR" -name '*.nemo_action' -exec sed -i "s|__HOME__|$HOME_DIR|g" {} +

  log "Installed nemo-git-integration files."

  nemo -q 2>/dev/null || true
  nohup nemo >/dev/null 2>&1 &
  log "Installation complete!"
}

main() {
  require_cmds
  install_files
}

main "$@"
