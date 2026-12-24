#!/bin/bash
# git-feedback.sh - shared Zenity dialogs for Nemo Git Integration.
# Dialog output goes to stderr so stdout stays clean for captured values.

fb_require_zenity() {
  if ! command -v zenity >/dev/null 2>&1; then
    echo "[nemo-git-integration] zenity is required. Install it with: sudo apt install zenity" >&2
    return 1
  fi
}

fb_info() {
  local title="${1:-}" text="${2:-}"
  zenity --info --title="$title" --text="$text" >&2 || true
}

fb_error() {
  local title="${1:-}" text="${2:-}"
  zenity --error --title="$title" --text="$text" >&2 || true
}

fb_warning() {
  local title="${1:-}" text="${2:-}"
  zenity --warning --title="$title" --text="$text" >&2 || true
}

fb_question() {
  local title="${1:-}" text="${2:-}"
  zenity --question --title="$title" --text="$text" >/dev/null
}

fb_entry() {
  local title="${1:-}" text="${2:-}" default="${3:-}"
  if [[ -n "$default" ]]; then
    zenity --entry --title="$title" --text="$text" --entry-text="$default"
  else
    zenity --entry --title="$title" --text="$text"
  fi
}

fb_list() {
  local title="${1:-}" text="${2:-}" column="${3:-}"
  shift 3 || true
  zenity --list --title="$title" --text="$text" --column="$column" "$@"
}

fb_text_info() {
  local title="${1:-}" text="${2:-}" width="${3:-600}" height="${4:-400}"
  zenity --text-info --title="$title" --width="$width" --height="$height" \
    --filename=<(printf '%s\n' "$text") >&2 || true
}
