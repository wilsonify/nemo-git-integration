#!/usr/bin/env bash
set -euo pipefail

HOME_DIR="${HOME}"

ACTION_FILES=(
  "git01a-init.nemo_action" "git01b-clone.nemo_action" "git01c-branch.nemo_action"
  "git02a-status.nemo_action" "git02c-log.nemo_action" "git02d-fetch.nemo_action"
  "git03a-pull.nemo_action" "git03b-add.nemo_action" "git03c-commit.nemo_action"
  "git03d-push.nemo_action" "git04a-reset.nemo_action" "git04b-uninit.nemo_action"
  "git04c-unclone.nemo_action" "git04e-unpull.nemo_action" "git04f-unadd.nemo_action"
  "git04g-uncommit.nemo_action" "git04h-unpush.nemo_action"
)

ICON_FILES=(
  "add-file.png" "construction.png" "create.png"
  "happy-file.png" "important-file.png" "winking-file.png"
)

log() { echo "[INFO] $*"; }

remove_user_local() {
  log "Removing nemo-git-integration..."

  for action in "${ACTION_FILES[@]}"; do
    rm -f "$HOME_DIR/.local/share/nemo/actions/$action"
  done

  rm -rf "$HOME_DIR/.local/share/nemo/nemo-git-integration"
  rm -f "$HOME_DIR/.local/share/nemo-python/extensions/nemo_git_status.py"
  rm -rf "$HOME_DIR/.local/share/nemo-python/extensions/__pycache__"
  rm -f "$HOME_DIR/.config/nemo/actions/actions-tree.json"

  for icon in "${ICON_FILES[@]}"; do
    rm -f "$HOME_DIR/.local/share/icons/$icon"
  done

  rm -rf "$HOME_DIR/.cache/nemo"

  nemo -q 2>/dev/null || true
  log "Uninstall complete!"
}

case "${1:-}" in
  --help|-h)
    echo "Usage: $0"
    echo "Uninstalls nemo-git-integration from the current user's home directory."
    exit 0
    ;;
  --verify)
    exit 0
    ;;
  "")
    remove_user_local
    ;;
  *)
    echo "Unknown option: $1"
    echo "Usage: $0"
    exit 1
    ;;
esac
