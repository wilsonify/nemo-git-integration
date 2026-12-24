#!/usr/bin/env bash
#
# uninstall.sh - Remove Nemo Git Integration for the current user.
#
# Usage:
#   ./uninstall.sh              Remove user-local installation (default)
#   ./uninstall.sh --system     Remove system-wide files (requires root)
#   ./uninstall.sh --all        Remove both user-local and system-wide files
#   ./uninstall.sh --verify     Check that all files are removed
#   ./uninstall.sh --help       Show help
#
# This script removes only files owned by this project. Other Nemo actions
# and other entries in actions-tree.json are preserved.

set -uo pipefail

SUBMENU_UUID="nemo-git-integration-git"
MODE="user"
VERIFY_MODE=0
LOCK_DIR=""
LOCK_HELD=0

KNOWN_ACTIONS=(
  git01a-init.nemo_action git01b-clone.nemo_action git01c-branch.nemo_action
  git02a-status.nemo_action git02c-log.nemo_action git02d-fetch.nemo_action
  git03a-pull.nemo_action git03b-add.nemo_action git03c-commit.nemo_action
  git03d-push.nemo_action git04a-reset.nemo_action git04b-uninit.nemo_action
  git04c-unclone.nemo_action git04d-unbranch.nemo_action git04e-unpull.nemo_action
  git04f-unadd.nemo_action git04g-uncommit.nemo_action git04h-unpush.nemo_action
)
LEGACY_ICONS=(
  add-file.png construction.png create.png
  happy-file.png important-file.png winking-file.png
)

HOME_DIR="${HOME:-}"
if [[ -z "$HOME_DIR" ]]; then
  echo "[ERROR] HOME is not set." >&2
  exit 1
fi

# When run with sudo, clean the invoking user's home for --all and user checks.
if [[ "$(id -u)" -eq 0 ]] && [[ -n "${SUDO_USER:-}" ]] && [[ "$SUDO_USER" != "root" ]]; then
  SUDO_HOME=$(getent passwd "$SUDO_USER" 2>/dev/null | cut -d: -f6)
  if [[ -n "$SUDO_HOME" ]] && [[ -d "$SUDO_HOME" ]]; then
    HOME_DIR="$SUDO_HOME"
  fi
fi

SCRIPTS_DIR="$HOME_DIR/.local/share/nemo-git-integration"
LEGACY_SCRIPTS_DIR="$HOME_DIR/.local/share/nemo/nemo-git-integration"
ACTIONS_DIR="$HOME_DIR/.local/share/nemo/actions"
LAYOUT_FILE="$HOME_DIR/.config/nemo/actions-tree.json"
LEGACY_LAYOUT="$HOME_DIR/.config/nemo/actions/actions-tree.json"
EXT_DIR="$HOME_DIR/.local/share/nemo-python/extensions"
EXT_FILE="$EXT_DIR/nemo_git_status.py"
MANIFEST_FILE="$SCRIPTS_DIR/manifest.txt"

SCRIPT_PATH="${BASH_SOURCE[0]:-}"
SCRIPT_DIR=""
if [[ -n "$SCRIPT_PATH" ]] && [[ -f "$SCRIPT_PATH" ]]; then
  SCRIPT_DIR="$(cd "$(dirname "$SCRIPT_PATH")" && pwd)"
fi

# Color codes
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
NC='\033[0m'

log_info() { echo -e "${GREEN}[INFO]${NC} $*"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*"; }

cleanup() {
  if [[ "$LOCK_HELD" -eq 1 ]] && [[ -n "$LOCK_DIR" ]]; then
    rmdir "$LOCK_DIR" 2>/dev/null || true
  fi
}
trap cleanup EXIT

while [[ $# -gt 0 ]]; do
  case "$1" in
    --system)
      MODE="system"
      shift
      ;;
    --all)
      MODE="all"
      shift
      ;;
    --verify)
      VERIFY_MODE=1
      shift
      ;;
    --help|-h)
      cat <<'EOF'
Usage: ./uninstall.sh [OPTIONS]

Options:
  (no args)   Remove user-local installation (default)
  --system    Remove system-wide files (requires root)
  --all       Remove both user-local and system-wide files
  --verify    Check that all files are removed, without changing anything
  --help, -h  Show this help

Examples:
  ./uninstall.sh
  ./uninstall.sh --verify
  sudo ./uninstall.sh --system
  ./uninstall.sh --all

Remote uninstall (when installed with the curl installer):
  curl -fsSL https://raw.githubusercontent.com/wilsonify/nemo-git-integration/main/uninstall.sh | bash
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      echo "Use --help for usage information" >&2
      exit 1
      ;;
  esac
done

acquire_lock() {
  local lock_path="$1"
  # --all takes a user lock first, then a system lock; release the first.
  if [[ "$LOCK_HELD" -eq 1 ]] && [[ -n "$LOCK_DIR" ]]; then
    rmdir "$LOCK_DIR" 2>/dev/null || true
    LOCK_HELD=0
    LOCK_DIR=""
  fi
  mkdir -p "$(dirname "$lock_path")" 2>/dev/null || true
  if ! mkdir "$lock_path" 2>/dev/null; then
    log_error "Another install or uninstall is running. If not, remove: $lock_path"
    exit 1
  fi
  LOCK_DIR="$lock_path"
  LOCK_HELD=1
}

is_our_legacy_layout() {
  [[ -f "${1:-}" ]] && grep -Eq 'git01a-init@untracked|git02a-status@untracked|nemo-git-integration-git' "$1" 2>/dev/null
}

find_layout_helper() {
  local candidate
  if [[ -n "$SCRIPT_DIR" ]]; then
    candidate="$SCRIPT_DIR/nemo-git-integration/lib/actions_tree.py"
    if [[ -f "$candidate" ]]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  fi
  candidate="$SCRIPTS_DIR/lib/actions_tree.py"
  if [[ -f "$candidate" ]]; then
    printf '%s\n' "$candidate"
    return 0
  fi
  return 1
}

layout_action_args() {
  local name
  for name in "${KNOWN_ACTIONS[@]}"; do
    LAYOUT_ARGS+=(--action-uuid "$name")
  done
  if [[ -f "$MANIFEST_FILE" ]]; then
    local line
    while IFS= read -r line; do
      case "$line" in
        action=*) LAYOUT_ARGS+=(--action-uuid "$(basename "${line#action=}")") ;;
      esac
    done < "$MANIFEST_FILE"
  fi
}

remove_layout_entries() {
  local helper result
  if [[ ! -f "$LAYOUT_FILE" ]]; then
    return 0
  fi
  if ! helper=$(find_layout_helper); then
    log_warn "Layout helper not found. Remove the Git submenu from $LAYOUT_FILE manually."
    return 1
  fi
  if ! command -v python3 >/dev/null 2>&1; then
    log_warn "python3 not found. Remove the Git submenu from $LAYOUT_FILE manually."
    return 1
  fi
  LAYOUT_ARGS=(remove --layout "$LAYOUT_FILE" --submenu-uuid "$SUBMENU_UUID")
  layout_action_args
  if ! result=$(python3 "$helper" "${LAYOUT_ARGS[@]}" 2>&1); then
    log_warn "Could not update $LAYOUT_FILE: $result"
    log_warn "The file was left unchanged."
    return 1
  fi
  log_info "Layout: $result"
  return 0
}

remove_user_local() {
  log_info "Removing user-local installation..."
  acquire_lock "$HOME_DIR/.cache/nemo-git-integration.lock"

  local removed_count=0 errors=0
  remove_layout_entries || errors=1

  local action
  for action in "${KNOWN_ACTIONS[@]}"; do
    if [[ -f "$ACTIONS_DIR/$action" ]]; then
      rm -f -- "$ACTIONS_DIR/$action"
      removed_count=$((removed_count + 1))
    fi
  done
  if [[ -f "$MANIFEST_FILE" ]]; then
    local line
    while IFS= read -r line; do
      case "$line" in
        action=*)
          local manifest_action="${line#action=}"
          if [[ -f "$manifest_action" ]]; then
            rm -f -- "$manifest_action"
            removed_count=$((removed_count + 1))
          fi
          ;;
      esac
    done < "$MANIFEST_FILE"
  fi

  if [[ -d "$SCRIPTS_DIR" ]]; then
    rm -rf -- "$SCRIPTS_DIR"
    removed_count=$((removed_count + 1))
    log_info "Removed scripts folder"
  fi
  if [[ -d "$LEGACY_SCRIPTS_DIR" ]]; then
    rm -rf -- "$LEGACY_SCRIPTS_DIR"
    removed_count=$((removed_count + 1))
    log_info "Removed legacy scripts folder"
  fi

  if [[ -f "$EXT_FILE" ]]; then
    rm -f -- "$EXT_FILE"
    removed_count=$((removed_count + 1))
  fi
  local pyc
  for pyc in "$EXT_DIR"/__pycache__/nemo_git_status.*.pyc; do
    if [[ -e "$pyc" ]]; then
      rm -f -- "$pyc"
      removed_count=$((removed_count + 1))
    fi
  done
  rmdir "$EXT_DIR/__pycache__" 2>/dev/null || true

  if is_our_legacy_layout "$LEGACY_LAYOUT"; then
    rm -f -- "$LEGACY_LAYOUT"
    removed_count=$((removed_count + 1))
    log_info "Removed legacy layout file"
  fi

  local icon
  for icon in "${LEGACY_ICONS[@]}"; do
    if [[ -f "$HOME_DIR/.local/share/icons/$icon" ]]; then
      rm -f -- "$HOME_DIR/.local/share/icons/$icon"
      removed_count=$((removed_count + 1))
    fi
  done

  # Project state files only. ~/.cache/nemo is not touched.
  local state
  for state in nemo_git_prev_branch nemo_git_current_branch nemo_git_branch_created; do
    if [[ -f "$HOME_DIR/.cache/$state" ]]; then
      rm -f -- "$HOME_DIR/.cache/$state"
      removed_count=$((removed_count + 1))
    fi
  done
  if [[ -d "$HOME_DIR/.cache/nemo_git_pull_state" ]]; then
    rm -rf -- "$HOME_DIR/.cache/nemo_git_pull_state"
    removed_count=$((removed_count + 1))
  fi

  log_info "User-local cleanup: removed $removed_count item(s)"
  return "$errors"
}

remove_system_wide() {
  log_info "Removing system-wide installation..."
  if [[ "$(id -u)" -ne 0 ]]; then
    log_error "System cleanup requires root privileges."
    log_error "Please run: sudo $0 --system"
    exit 1
  fi
  acquire_lock "/tmp/nemo-git-integration-system.lock"

  local removed_count=0 action icon pyc
  for action in "${KNOWN_ACTIONS[@]}"; do
    if [[ -f "/usr/share/nemo/actions/$action" ]]; then
      rm -f -- "/usr/share/nemo/actions/$action"
      removed_count=$((removed_count + 1))
    fi
  done

  if [[ -d "/usr/share/nemo-git-integration" ]]; then
    rm -rf -- /usr/share/nemo-git-integration
    removed_count=$((removed_count + 1))
    log_info "Removed system scripts folder"
  fi

  if [[ -f "/usr/share/nemo-python/extensions/nemo_git_status.py" ]]; then
    rm -f -- /usr/share/nemo-python/extensions/nemo_git_status.py
    removed_count=$((removed_count + 1))
  fi
  for pyc in /usr/share/nemo-python/extensions/__pycache__/nemo_git_status.*.pyc; do
    if [[ -e "$pyc" ]]; then
      rm -f -- "$pyc"
      removed_count=$((removed_count + 1))
    fi
  done
  rmdir /usr/share/nemo-python/extensions/__pycache__ 2>/dev/null || true

  if is_our_legacy_layout "/etc/xdg/nemo/actions/actions-tree.json"; then
    rm -f -- /etc/xdg/nemo/actions/actions-tree.json
    removed_count=$((removed_count + 1))
    log_info "Removed legacy system layout file"
  fi

  for icon in "${LEGACY_ICONS[@]}"; do
    if [[ -f "/usr/share/icons/hicolor/scalable/apps/$icon" ]]; then
      rm -f -- "/usr/share/icons/hicolor/scalable/apps/$icon"
      removed_count=$((removed_count + 1))
    fi
  done

  if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -f /usr/share/icons/hicolor 2>/dev/null || true
  fi

  log_info "System-wide cleanup: removed $removed_count item(s)"
}

# ---------------------------------------------------------------------------
# Verification
# ---------------------------------------------------------------------------

found_files=0
total_checks=0

check_file() {
  local file="$1" description="${2:-$1}"
  total_checks=$((total_checks + 1))
  if [[ -e "$file" ]]; then
    log_error "Found: $description"
    found_files=$((found_files + 1))
    return 1
  fi
  return 0
}

check_directory() {
  local dir="$1" description="${2:-$1}"
  total_checks=$((total_checks + 1))
  if [[ -d "$dir" ]]; then
    log_error "Found: $description"
    found_files=$((found_files + 1))
    return 1
  fi
  return 0
}

check_user_layout() {
  [[ -f "$LAYOUT_FILE" ]] || return 0
  local helper result
  total_checks=$((total_checks + 1))
  if ! helper=$(find_layout_helper) || ! command -v python3 >/dev/null 2>&1; then
    log_error "Found: User config file ($LAYOUT_FILE; helper not available to inspect it)"
    found_files=$((found_files + 1))
    return 0
  fi
  LAYOUT_ARGS=(--layout "$LAYOUT_FILE" --submenu-uuid "$SUBMENU_UUID" --dry-run)
  layout_action_args
  result=$(python3 "$helper" remove "${LAYOUT_ARGS[@]}" 2>/dev/null || true)
  case "$result" in
    would-update*)
      log_error "Found: User config file ($LAYOUT_FILE contains the Git submenu)"
      found_files=$((found_files + 1))
      ;;
    unchanged*|missing*)
      ;;
    *)
      log_error "Found: User config file ($LAYOUT_FILE could not be verified; check it manually)"
      found_files=$((found_files + 1))
      ;;
  esac
}

verify_system_wide() {
  log_info "Checking system-wide installation locations..."
  local action icon
  for action in "${KNOWN_ACTIONS[@]}"; do
    check_file "/usr/share/nemo/actions/$action" "System action: $action"
  done
  check_directory "/usr/share/nemo-git-integration" "System scripts directory"
  check_file "/usr/share/nemo-python/extensions/nemo_git_status.py" "System Python extension"
  if is_our_legacy_layout "/etc/xdg/nemo/actions/actions-tree.json"; then
    check_file "/etc/xdg/nemo/actions/actions-tree.json" "Legacy system layout file"
  fi
  for icon in "${LEGACY_ICONS[@]}"; do
    check_file "/usr/share/icons/hicolor/scalable/apps/$icon" "System icon: $icon"
  done
}

verify_user_local() {
  log_info "Checking user-local installation locations..."
  local action icon state
  for action in "${KNOWN_ACTIONS[@]}"; do
    check_file "$ACTIONS_DIR/$action" "User action: $action"
  done
  check_directory "$SCRIPTS_DIR" "User scripts directory"
  check_directory "$LEGACY_SCRIPTS_DIR" "Legacy user scripts directory"
  check_file "$EXT_FILE" "User Python extension"
  check_user_layout
  if is_our_legacy_layout "$LEGACY_LAYOUT"; then
    check_file "$LEGACY_LAYOUT" "Legacy user layout file"
  fi
  for icon in "${LEGACY_ICONS[@]}"; do
    check_file "$HOME_DIR/.local/share/icons/$icon" "User icon: $icon"
  done
  for state in nemo_git_prev_branch nemo_git_current_branch nemo_git_branch_created; do
    check_file "$HOME_DIR/.cache/$state" "User state file: $state"
  done
  check_directory "$HOME_DIR/.cache/nemo_git_pull_state" "User pull state directory"
}

check_nemo_running() {
  log_info "Checking for running Nemo processes..."
  if command -v pgrep >/dev/null 2>&1 && pgrep -x nemo >/dev/null 2>&1; then
    log_warn "Nemo is still running. Restart it to reload actions: nemo -q; nemo &"
  else
    log_info "No Nemo processes found."
  fi
}

display_verification_summary() {
  echo ""
  echo "=========================================="
  echo "Verification Summary"
  echo "=========================================="
  echo "Total checks performed: $total_checks"
  echo "Files/directories found: $found_files"
  echo ""
  if [[ "$found_files" -eq 0 ]]; then
    log_info "All nemo-git-integration files successfully removed!"
    return 0
  fi
  log_error "Found $found_files remaining file(s) or directory(ies)."
  log_info "Run './uninstall.sh' to remove user files (and 'sudo ./uninstall.sh --system' for system files)."
  return 1
}

run_verification() {
  echo "=========================================="
  echo "Nemo Git Integration - Removal Verification"
  echo "=========================================="
  echo ""
  verify_system_wide
  verify_user_local
  check_nemo_running
  display_verification_summary
}

run_uninstall() {
  echo "=========================================="
  echo "Nemo Git Integration - Uninstall"
  echo "=========================================="
  echo ""
  local status=0
  case "$MODE" in
    user)
      remove_user_local || status=1
      ;;
    system)
      remove_system_wide
      ;;
    all)
      remove_user_local || status=1
      remove_system_wide
      ;;
  esac
  echo ""
  echo "=========================================="
  echo "Uninstall Complete"
  echo "=========================================="
  echo ""
  log_info "To verify complete removal, run: ./uninstall.sh --verify"
  log_info "Restart Nemo to reload actions and extensions: nemo -q; nemo &"
  return "$status"
}

if [[ "$VERIFY_MODE" -eq 1 ]]; then
  run_verification
  exit $?
else
  run_uninstall
  exit $?
fi
