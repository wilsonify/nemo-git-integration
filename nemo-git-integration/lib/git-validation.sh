#!/bin/bash
# git-validation.sh - shared target and precondition checks.
# Destructive scripts call these checks themselves; menu visibility is not a
# safety boundary.

git_validate_directory() {
  local dir="${1:-}"
  if [[ -z "$dir" ]] || [[ ! -d "$dir" ]]; then
    fb_error "Directory Error" "Cannot access directory:\n${dir:-<empty>}"
    return 1
  fi
}

git_validate_writable_directory() {
  local dir="${1:-}"
  if [[ -z "$dir" ]] || [[ ! -d "$dir" ]] || [[ ! -w "$dir" ]]; then
    fb_error "Invalid Destination" "Destination folder is not valid or writable:\n${dir:-<empty>}"
    return 1
  fi
}

git_validate_directory_path() {
  local path="${1:-}"
  if [[ -z "$path" ]] || { [[ ! -d "$path" ]] && [[ ! -f "$path" ]]; }; then
    fb_error "Directory Error" "Cannot access directory:\n${path:-<empty>}"
    return 1
  fi
}

# Print the repository root for a directory or file path.
git_validate_repo_dir() {
  local path="${1:-}" root
  git_validate_directory_path "$path" || return 1
  if ! root=$(git_context_repo_root "$path"); then
    fb_error "Not a Git Repository" "'$path' is not inside a Git repository."
    return 1
  fi
  printf '%s\n' "$root"
}

git_validate_selected_files() {
  local count="${1:-0}"
  if [[ "$count" -eq 0 ]]; then
    fb_error "No Files Selected" "Please select one or more files."
    return 1
  fi
}

git_validate_destructive_repo_target() {
  local target="${1:-}" home_real
  if [[ -z "$target" ]] || [[ "$target" = "/" ]]; then
    fb_error "Refused" "Refusing to delete a protected folder:\n${target:-<empty>}"
    return 1
  fi
  home_real=$(cd "$HOME" 2>/dev/null && pwd -P)
  if [[ -n "$home_real" ]] && [[ "$target" = "$home_real" ]]; then
    fb_error "Refused" "Refusing to delete your home folder:\n$target"
    return 1
  fi
  return 0
}
