#!/usr/bin/env bash
#
# install.sh - Install Nemo Git Integration for the current user.
#
# Usage:
#   ./install.sh                  Install from this source checkout
#   ./install.sh --dry-run        Show what would change
#   ./install.sh --verify         Check the installed files and layout
#   ./install.sh --restart        Restart Nemo after installing
#   curl -fsSL <raw install.sh> | bash
#
# No root access is needed. Existing Nemo actions and layout entries are kept.

set -uo pipefail

REPO_SLUG="wilsonify/nemo-git-integration"
DEFAULT_REF="main"
SUBMENU_UUID="nemo-git-integration-git"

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

SCRIPTS_DIR="$HOME_DIR/.local/share/nemo-git-integration"
LEGACY_SCRIPTS_DIR="$HOME_DIR/.local/share/nemo/nemo-git-integration"
ACTIONS_DIR="$HOME_DIR/.local/share/nemo/actions"
CONFIG_DIR="$HOME_DIR/.config/nemo"
LAYOUT_FILE="$CONFIG_DIR/actions-tree.json"
LEGACY_LAYOUT="$HOME_DIR/.config/nemo/actions/actions-tree.json"
EXT_DIR="$HOME_DIR/.local/share/nemo-python/extensions"
EXT_FILE="$EXT_DIR/nemo_git_status.py"
MANIFEST_FILE="$SCRIPTS_DIR/manifest.txt"
LOCK_DIR="$HOME_DIR/.cache/nemo-git-integration.lock"

SCRIPT_PATH="${BASH_SOURCE[0]:-}"
SCRIPT_DIR=""
if [[ -n "$SCRIPT_PATH" ]] && [[ -f "$SCRIPT_PATH" ]]; then
  SCRIPT_DIR="$(cd "$(dirname "$SCRIPT_PATH")" && pwd)"
fi

SOURCE_DIR=""
TMP_DIR=""
LOCK_HELD=0
REF="$DEFAULT_REF"
SHA256="${NEMO_GIT_INTEGRATION_SHA256:-}"
DRY_RUN=0
VERIFY_MODE=0
DO_RESTART=0
HELP=0
VERSION_ONLY=0
CHANGES=()

log() { echo "[INFO] $*"; }
warn() { echo "[WARN] $*" >&2; }
error() { echo "[ERROR] $*" >&2; exit 1; }

cleanup() {
  if [[ "$LOCK_HELD" -eq 1 ]]; then
    rmdir "$LOCK_DIR" 2>/dev/null || true
  fi
  if [[ -n "$TMP_DIR" ]] && [[ -d "$TMP_DIR" ]]; then
    rm -rf -- "$TMP_DIR"
  fi
}
trap cleanup EXIT

usage() {
  cat <<'EOF'
Usage: ./install.sh [OPTIONS]

Install Nemo Git Integration for the current user (no root needed).

Options:
  (no args)        Install or upgrade from this checkout. When run from a
                   download pipe, fetch the source archive first.
  --dry-run, -n    List planned changes without changing any file.
  --verify         Check installed files, action paths, and the layout.
  --restart        Restart Nemo after installing (default: print a hint).
  --ref REF        Release tag to download instead of main (default: main).
                   Downloaded from GitHub Releases and verified with SHA256SUMS.
  --sha256 HEX     Expected SHA-256 of the downloaded branch archive.
  --version        Print the installer version.
  --help, -h       Show this help.

Examples:
  ./install.sh
  ./install.sh --dry-run
  ./install.sh --verify
  curl -fsSLO https://raw.githubusercontent.com/wilsonify/nemo-git-integration/main/install.sh
  less install.sh
  bash install.sh
EOF
}

acquire_lock() {
  mkdir -p "$HOME_DIR/.cache"
  if ! mkdir "$LOCK_DIR" 2>/dev/null; then
    error "Another install or uninstall is already running. If not, remove: $LOCK_DIR"
  fi
  LOCK_HELD=1
}

source_ready() {
  local dir="${1:-}"
  [[ -n "$dir" ]] && [[ -f "$dir/nemo/actions-tree.json" ]] \
    && [[ -d "$dir/nemo-git-integration/lib" ]] \
    && [[ -d "$dir/nemo/actions" ]] \
    && [[ -f "$dir/nemo-python/extensions/nemo_git_status.py" ]]
}

download_url() {
  local url="$1" dest="$2"
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL --retry 2 --connect-timeout 20 -o "$dest" "$url"
  elif command -v wget >/dev/null 2>&1; then
    wget -q -O "$dest" "$url"
  else
    error "curl or wget is required to download the source files."
  fi
}

resolve_source() {
  if source_ready "$SCRIPT_DIR"; then
    SOURCE_DIR="$SCRIPT_DIR"
    return 0
  fi
  local cmd
  for cmd in tar sha256sum; do
    command -v "$cmd" >/dev/null 2>&1 || error "Missing required command for download: $cmd"
  done
  TMP_DIR="$(mktemp -d)" || error "Could not create a temporary folder."
  local extract="$TMP_DIR/extract"
  mkdir -p "$extract"
  local archive="" asset="" base expected actual

  if [[ "$REF" != "$DEFAULT_REF" ]]; then
    asset="nemo-git-integration-${REF}-src.tar.gz"
    base="https://github.com/${REPO_SLUG}/releases/download/${REF}"
    log "Downloading release source archive for $REF..."
    download_url "$base/$asset" "$TMP_DIR/$asset" || error "Could not download $base/$asset"
    download_url "$base/SHA256SUMS" "$TMP_DIR/SHA256SUMS" || error "Could not download SHA256SUMS for $REF"
    expected=$(awk -v f="$asset" '$2==f || $2=="*"f {print $1; exit}' "$TMP_DIR/SHA256SUMS")
    [[ -n "$expected" ]] || error "SHA256SUMS does not list $asset"
    actual=$(sha256sum "$TMP_DIR/$asset" | awk '{print $1}')
    [[ "$expected" = "$actual" ]] || error "Checksum mismatch for $asset. Installation stopped."
    log "Checksum verified for $asset."
    archive="$TMP_DIR/$asset"
  else
    archive="$TMP_DIR/source.tar.gz"
    log "Downloading source archive for branch '$REF'..."
    download_url "https://codeload.github.com/${REPO_SLUG}/tar.gz/refs/heads/${REF}" "$archive" \
      || error "Could not download the source archive."
    if [[ -n "$SHA256" ]]; then
      actual=$(sha256sum "$archive" | awk '{print $1}')
      [[ "$SHA256" = "$actual" ]] || error "Checksum mismatch for the downloaded archive. Installation stopped."
      log "Checksum verified."
    else
      warn "No checksum was provided for branch '$REF'. Use --ref <release-tag> or --sha256 <hash> to verify."
    fi
  fi

  if tar -tzf "$archive" | grep -Eq '(^/|(^|/)\.\.(/|$))'; then
    error "Downloaded archive contains unsafe paths."
  fi
  if tar -tvzf "$archive" | grep -q '^l'; then
    error "Downloaded archive contains symbolic links."
  fi
  tar -xzf "$archive" -C "$extract" --no-same-owner --no-same-permissions \
    || error "Could not extract the downloaded archive."

  local dir
  for dir in "$extract"/*/; do
    if [[ -d "$dir" ]]; then
      SOURCE_DIR="${dir%/}"
      break
    fi
  done
  source_ready "$SOURCE_DIR" || error "Downloaded archive does not contain the expected files."
}

read_version() {
  local version=""
  if [[ -n "${1:-}" ]] && [[ -f "$1/debian/changelog" ]]; then
    version=$(head -n 1 "$1/debian/changelog" | sed -n 's/.*(\([^)]*\)).*/\1/p')
  fi
  [[ -n "$version" ]] || version="unknown"
  printf '%s\n' "$version"
}

check_nemo_version() {
  local version major minor
  version=$(nemo --version 2>/dev/null | head -n 1 | grep -oE '[0-9]+(\.[0-9]+)+' | head -n 1) || true
  if [[ -z "$version" ]]; then
    warn "Could not read the Nemo version. Grouped submenus need Nemo 6.2 or newer."
    return 0
  fi
  major="${version%%.*}"
  minor="${version#*.}"
  minor="${minor%%.*}"
  if [[ "$major" -lt 6 ]] || { [[ "$major" -eq 6 ]] && [[ "$minor" -lt 2 ]]; }; then
    warn "Nemo $version detected. Grouped submenus need Nemo 6.2 or newer; actions stay in a flat menu."
  fi
}

nemo_python_available() {
  if command -v dpkg-query >/dev/null 2>&1; then
    if dpkg-query -W -f='${Status}' nemo-python 2>/dev/null | grep -q "install ok installed"; then
      return 0
    fi
  fi
  python3 - <<'PY' >/dev/null 2>&1
import gi
gi.require_version('Nemo', '3.0')
from gi.repository import Nemo  # noqa: F401
PY
}

check_commands() {
  local cmd missing=()
  for cmd in git zenity python3; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
      missing+=("$cmd")
    fi
  done
  if [[ "${#missing[@]}" -gt 0 ]]; then
    echo "[ERROR] Missing required commands: ${missing[*]}" >&2
    echo "Install them with: sudo apt install -y ${missing[*]}" >&2
    exit 1
  fi
  for cmd in cp rm mkdir sed find awk; do
    command -v "$cmd" >/dev/null 2>&1 || error "Missing required command: $cmd"
  done
  if ! command -v nemo >/dev/null 2>&1; then
    warn "Nemo was not found in PATH. Files will be installed, but the menu appears only in Nemo."
  else
    check_nemo_version
  fi
  if ! nemo_python_available; then
    warn "nemo-python was not found. The Git Status columns need it. Install with: sudo apt install -y nemo-python"
  fi
}

is_our_legacy_layout() {
  [[ -f "${1:-}" ]] && grep -Eq 'git01a-init@untracked|git02a-status@untracked|nemo-git-integration-git' "$1" 2>/dev/null
}

restart_nemo() {
  if [[ -z "${DISPLAY:-}" ]]; then
    warn "No graphical session detected; restart Nemo yourself to load the extension."
    return 0
  fi
  if command -v nemo >/dev/null 2>&1 && pgrep -x nemo >/dev/null 2>&1; then
    log "Restarting Nemo..."
    nemo -q >/dev/null 2>&1 || true
    sleep 1
    nohup nemo >/dev/null 2>&1 &
    log "Nemo restarted."
  else
    log "Nemo is not running; it will load the extension on next start."
  fi
}

install_files() {
  local source="$SOURCE_DIR" version preflight
  version=$(read_version "$source")
  local old_manifest_actions=()
  if [[ -f "$MANIFEST_FILE" ]]; then
    local line
    while IFS= read -r line; do
      case "$line" in
        action=*) old_manifest_actions+=("${line#action=}") ;;
      esac
    done < "$MANIFEST_FILE"
  fi

  # Stale action files from a previous manifest that are no longer shipped.
  # Their layout entries are stripped by the merge via --extra-action-uuid.
  local old extra_args=()
  for old in "${old_manifest_actions[@]}"; do
    extra_args+=(--extra-action-uuid "$(basename "$old")")
  done
  local extra_uuid_args=()
  if [[ "${#extra_args[@]}" -gt 0 ]]; then
    extra_uuid_args=("${extra_args[@]}")
  fi

  # Preflight: validate layout merge before changing any file.
  if ! preflight=$(python3 "$source/nemo-git-integration/lib/actions_tree.py" merge \
      --layout "$LAYOUT_FILE" --template "$source/nemo/actions-tree.json" \
      --actions-dir "$source/nemo/actions" --dry-run \
      ${extra_uuid_args[@]+"${extra_uuid_args[@]}"} 2>&1); then
    echo "$preflight" >&2
    error "Cannot update $LAYOUT_FILE. No files were changed."
  fi

  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[dry-run] Nemo Git Integration $version"
    echo "[dry-run] Would install scripts to $SCRIPTS_DIR"
    echo "[dry-run] Would install ${#KNOWN_ACTIONS[@]} actions to $ACTIONS_DIR"
    echo "[dry-run] Would install extension to $EXT_FILE"
    echo "[dry-run] Layout: $preflight"
    if [[ "$preflight" == would-update* ]] && [[ -f "$LAYOUT_FILE" ]]; then
      echo "[dry-run] Would back up existing layout before updating it"
    fi
    if [[ -d "$LEGACY_SCRIPTS_DIR" ]]; then
      echo "[dry-run] Would remove legacy scripts: $LEGACY_SCRIPTS_DIR"
    fi
    if is_our_legacy_layout "$LEGACY_LAYOUT"; then
      echo "[dry-run] Would remove legacy layout: $LEGACY_LAYOUT"
    fi
    local icon
    for icon in "${LEGACY_ICONS[@]}"; do
      if [[ -f "$HOME_DIR/.local/share/icons/$icon" ]]; then
        echo "[dry-run] Would remove legacy icon: $HOME_DIR/.local/share/icons/$icon"
      fi
    done
    for old in "${old_manifest_actions[@]}"; do
      if [[ -f "$old" ]] && [[ ! -f "$source/nemo/actions/$(basename "$old")" ]]; then
        echo "[dry-run] Would remove stale action: $old"
      fi
    done
    echo "[dry-run] Would write manifest: $MANIFEST_FILE"
    return 0
  fi

  acquire_lock

  # Migration from the old user install.
  if [[ -d "$LEGACY_SCRIPTS_DIR" ]]; then
    rm -rf -- "$LEGACY_SCRIPTS_DIR" || error "Could not remove legacy scripts folder: $LEGACY_SCRIPTS_DIR"
    CHANGES+=("removed legacy scripts folder")
  fi
  if [[ -f "$LEGACY_LAYOUT" ]]; then
    if is_our_legacy_layout "$LEGACY_LAYOUT"; then
      rm -f -- "$LEGACY_LAYOUT" || error "Could not remove legacy layout file: $LEGACY_LAYOUT"
      CHANGES+=("removed legacy layout file")
    else
      warn "Left unrecognized file in place: $LEGACY_LAYOUT"
    fi
  fi
  local icon
  for icon in "${LEGACY_ICONS[@]}"; do
    if [[ -f "$HOME_DIR/.local/share/icons/$icon" ]]; then
      rm -f -- "$HOME_DIR/.local/share/icons/$icon" || error "Could not remove legacy icon: $HOME_DIR/.local/share/icons/$icon"
    fi
  done

  # Remove action files from a previous manifest that are no longer shipped.
  for old in "${old_manifest_actions[@]}"; do
    if [[ -f "$old" ]] && [[ ! -f "$source/nemo/actions/$(basename "$old")" ]]; then
      rm -f -- "$old" || error "Could not remove stale action: $old"
    fi
  done

  # Scripts and layout template.
  rm -rf -- "$SCRIPTS_DIR" || error "Could not remove old scripts folder: $SCRIPTS_DIR"
  mkdir -p "$SCRIPTS_DIR" || error "Could not create scripts folder: $SCRIPTS_DIR"
  cp -R "$source/nemo-git-integration/." "$SCRIPTS_DIR/" || error "Could not copy scripts to: $SCRIPTS_DIR"
  cp "$source/nemo/actions-tree.json" "$SCRIPTS_DIR/actions-tree.json" || error "Could not copy layout template."
  find "$SCRIPTS_DIR" -type f -name '*.sh' -exec chmod 755 {} + || error "Could not make scripts executable."
  find "$SCRIPTS_DIR/lib" -type f ! -name '*.py' -exec chmod 755 {} + || error "Could not make library files executable."
  chmod 644 "$SCRIPTS_DIR/lib/actions_tree.py" || error "Could not set helper permissions."
  CHANGES+=("installed scripts to $SCRIPTS_DIR")

  # Action files, with __HOME__ expanded.
  mkdir -p "$ACTIONS_DIR" || error "Could not create actions folder: $ACTIONS_DIR"
  local action_file name
  for action_file in "$source"/nemo/actions/*.nemo_action; do
    name=$(basename "$action_file")
    sed "s|__HOME__|$HOME_DIR|g" "$action_file" > "$ACTIONS_DIR/$name" || error "Could not write action file: $ACTIONS_DIR/$name"
    chmod 644 "$ACTIONS_DIR/$name" || error "Could not set permissions on action file: $ACTIONS_DIR/$name"
  done
  CHANGES+=("installed actions to $ACTIONS_DIR")

  # Python column extension.
  mkdir -p "$EXT_DIR" || error "Could not create extension folder: $EXT_DIR"
  cp "$source/nemo-python/extensions/nemo_git_status.py" "$EXT_FILE" || error "Could not install extension: $EXT_FILE"
  chmod 644 "$EXT_FILE" || error "Could not set extension permissions: $EXT_FILE"
  CHANGES+=("installed status columns extension")

  # Merge layout into Nemo's user actions-tree.json.
  local layout_result
  if ! layout_result=$(python3 "$SCRIPTS_DIR/lib/actions_tree.py" merge \
      --layout "$LAYOUT_FILE" --template "$SCRIPTS_DIR/actions-tree.json" \
      --actions-dir "$ACTIONS_DIR" \
      ${extra_uuid_args[@]+"${extra_uuid_args[@]}"} 2>&1); then
    echo "$layout_result" >&2
    error "Failed to update $LAYOUT_FILE."
  fi
  CHANGES+=("layout: $layout_result")

  # Manifest with version and installed files.
  local installed_at action_name
  installed_at=$(date -u +%Y-%m-%dT%H:%M:%SZ)

  write_manifest() {
    echo "# nemo-git-integration install manifest"
    echo "version=$version"
    echo "installed_at=$installed_at"
    echo "submenu_uuid=$SUBMENU_UUID"
    echo "template=$SCRIPTS_DIR/actions-tree.json"
    echo "file=$EXT_FILE"
    for action_name in "${KNOWN_ACTIONS[@]}"; do
      if [[ -f "$ACTIONS_DIR/$action_name" ]]; then
        echo "action=$ACTIONS_DIR/$action_name"
      fi
    done
    find "$SCRIPTS_DIR" -type f ! -name 'manifest.txt' ! -name 'manifest.txt.tmp' | sort \
      | while IFS= read -r f; do echo "script=$f"; done
  }

  if ! ( set -eo pipefail; write_manifest ) > "$MANIFEST_FILE.tmp"; then
    rm -f -- "$MANIFEST_FILE.tmp"
    error "Could not write manifest: $MANIFEST_FILE"
  fi
  if ! mv -- "$MANIFEST_FILE.tmp" "$MANIFEST_FILE"; then
    rm -f -- "$MANIFEST_FILE.tmp"
    error "Could not write manifest: $MANIFEST_FILE"
  fi
  CHANGES+=("wrote manifest ($version)")

  echo "[INFO] Installed Nemo Git Integration $version"
  local change
  for change in "${CHANGES[@]}"; do
    echo "  - $change"
  done
  echo "[INFO] Right-click a folder, file, or empty space in Nemo and open the Git submenu."
  if [[ "$DO_RESTART" -eq 1 ]]; then
    restart_nemo
  else
    echo "[INFO] Restart Nemo once to load the Git Status columns: nemo -q; nemo &"
  fi
}

verify_install() {
  local failures=0 version="unknown" line version_line
  if ! command -v python3 >/dev/null 2>&1; then
    echo "[FAIL] python3 is required for --verify." >&2
    return 1
  fi
  if [[ ! -f "$MANIFEST_FILE" ]]; then
    echo "[FAIL] Manifest not found: $MANIFEST_FILE" >&2
    echo "[FAIL] Nemo Git Integration is not installed for this user."
    return 1
  fi
  version_line=$(grep -m1 '^version=' "$MANIFEST_FILE" 2>/dev/null || true)
  version="${version_line#version=}"
  [[ -n "$version" ]] || version="unknown"
  echo "Nemo Git Integration $version (installed for $HOME_DIR)"
  echo "Layout file: $LAYOUT_FILE"

  local missing=0 total=0
  while IFS= read -r line; do
    case "$line" in
      script=*|action=*|file=*|template=*)
        local path="${line#*=}"
        total=$((total + 1))
        if [[ ! -f "$path" ]]; then
          echo "[FAIL] Missing file: $path" >&2
          failures=$((failures + 1))
          missing=$((missing + 1))
        elif [[ "$path" == *.sh ]] && [[ ! -x "$path" ]]; then
          echo "[FAIL] Script is not executable: $path" >&2
          failures=$((failures + 1))
        fi
        ;;
    esac
  done < "$MANIFEST_FILE"
  if [[ "$missing" -eq 0 ]]; then
    echo "[OK] Manifest files exist ($total checked)"
  fi

  local action_file missing_actions=0
  for action_file in "${KNOWN_ACTIONS[@]}"; do
    if [[ ! -f "$ACTIONS_DIR/$action_file" ]]; then
      echo "[FAIL] Missing action: $action_file" >&2
      failures=$((failures + 1))
      missing_actions=$((missing_actions + 1))
    fi
  done
  if [[ "$missing_actions" -eq 0 ]]; then
    echo "[OK] All ${#KNOWN_ACTIONS[@]} action files exist"
  fi

  local exec_line exec_path exec_ok=0
  for action_file in "${KNOWN_ACTIONS[@]}"; do
    [[ -f "$ACTIONS_DIR/$action_file" ]] || continue
    exec_line=$(grep -m1 '^Exec=' "$ACTIONS_DIR/$action_file" || true)
    exec_path="${exec_line#Exec=}"
    exec_path="${exec_path#\"}"
    exec_path="${exec_path%% *}"
    exec_path="${exec_path%\"}"
    if [[ -z "$exec_path" ]] || [[ ! -x "$exec_path" ]]; then
      echo "[FAIL] Exec target missing or not executable for $action_file: $exec_path" >&2
      failures=$((failures + 1))
    else
      exec_ok=$((exec_ok + 1))
    fi
  done
  if [[ "$exec_ok" -eq "${#KNOWN_ACTIONS[@]}" ]]; then
    echo "[OK] All action Exec targets resolve"
  fi

  local layout_errors
  if layout_errors=$(python3 "$SCRIPTS_DIR/lib/actions_tree.py" verify \
      --layout "$LAYOUT_FILE" --template "$SCRIPTS_DIR/actions-tree.json" \
      --actions-dir "$ACTIONS_DIR" 2>&1); then
    echo "[OK] Layout is valid and contains the Git submenu"
  else
    echo "[FAIL] Layout check failed:" >&2
    echo "$layout_errors" >&2
    failures=$((failures + 1))
  fi

  if [[ -d "$LEGACY_SCRIPTS_DIR" ]]; then
    echo "[FAIL] Legacy scripts folder still exists: $LEGACY_SCRIPTS_DIR" >&2
    failures=$((failures + 1))
  fi
  if is_our_legacy_layout "$LEGACY_LAYOUT"; then
    echo "[FAIL] Legacy layout file still exists: $LEGACY_LAYOUT" >&2
    failures=$((failures + 1))
  fi

  if command -v nemo >/dev/null 2>&1; then check_nemo_version; fi
  if ! nemo_python_available; then
    echo "[WARN] nemo-python is missing; status columns stay hidden until it is installed."
  fi

  if [[ "$failures" -eq 0 ]]; then
    echo "[OK] Installation verified."
    return 0
  fi
  echo "[FAIL] $failures problem(s) found." >&2
  return 1
}

main() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --help|-h) HELP=1 ;;
      --version) VERSION_ONLY=1 ;;
      --dry-run|-n) DRY_RUN=1 ;;
      --verify) VERIFY_MODE=1 ;;
      --restart) DO_RESTART=1 ;;
      --ref)
        shift
        [[ $# -gt 0 ]] || error "--ref needs a value"
        REF="$1"
        ;;
      --sha256)
        shift
        [[ $# -gt 0 ]] || error "--sha256 needs a value"
        SHA256="$1"
        ;;
      *) error "Unknown option: $1 (use --help)" ;;
    esac
    shift
  done

  if [[ "$HELP" -eq 1 ]]; then
    usage
    exit 0
  fi
  if [[ "$VERSION_ONLY" -eq 1 ]]; then
    if source_ready "$SCRIPT_DIR"; then
      read_version "$SCRIPT_DIR"
    else
      echo "unknown"
    fi
    exit 0
  fi
  if [[ "$VERIFY_MODE" -eq 1 ]]; then
    verify_install
    exit $?
  fi

  resolve_source
  check_commands
  install_files
}

main "$@"
