#!/bin/bash
# git-context.sh - read-only Git repository helpers.
# This file never changes repository state.

git_context_target_dir() {
  local path="${1:-}"
  [[ -n "$path" ]] || return 1
  if [[ -d "$path" ]]; then
    (cd "$path" 2>/dev/null && pwd -P)
  elif [[ -f "$path" ]]; then
    (cd "$(dirname "$path")" 2>/dev/null && pwd -P)
  else
    return 1
  fi
}

git_context_repo_root() {
  local dir root
  dir=$(git_context_target_dir "${1:-}") || return 1
  root=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null) || return 1
  [[ -n "$root" ]] || return 1
  printf '%s\n' "$root"
}

git_context_is_repo() {
  local dir
  dir=$(git_context_target_dir "${1:-}") || return 1
  [[ "$(git -C "$dir" rev-parse --is-inside-work-tree 2>/dev/null)" = "true" ]]
}

git_context_branch() {
  local repo="${1:-}" branch commit
  branch=$(git -C "$repo" rev-parse --abbrev-ref HEAD 2>/dev/null) || return 1
  if [[ "$branch" = "HEAD" ]]; then
    commit=$(git -C "$repo" rev-parse --short HEAD 2>/dev/null) || commit="unknown"
    branch="detached@$commit"
  fi
  printf '%s\n' "$branch"
}

git_context_is_detached() {
  local repo="${1:-}"
  git -C "$repo" symbolic-ref --quiet --short HEAD >/dev/null 2>&1 && return 1
  return 0
}

git_context_remotes() {
  git -C "${1:-}" remote 2>/dev/null
}

git_context_has_remote() {
  [[ -n "$(git_context_remotes "${1:-}")" ]]
}

git_context_upstream() {
  local repo="${1:-}" upstream
  upstream=$(git -C "$repo" rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null) || return 1
  [[ -n "$upstream" ]] || return 1
  printf '%s\n' "$upstream"
}

git_context_has_staged() {
  git -C "${1:-}" status --porcelain=v1 2>/dev/null \
    | awk 'substr($0,1,2)!="??" && substr($0,1,1)!=" " {found=1} END{exit !found}'
}

git_context_has_unstaged() {
  git -C "${1:-}" status --porcelain=v1 2>/dev/null \
    | awk 'substr($0,1,2)!="??" && substr($0,2,1)!=" " {found=1} END{exit !found}'
}

git_context_has_untracked() {
  local repo="${1:-}"
  [[ -n "$(git -C "$repo" ls-files --others --exclude-standard 2>/dev/null | head -n 1)" ]]
}

git_context_is_clean() {
  local repo="${1:-}"
  [[ -z "$(git -C "$repo" status --porcelain 2>/dev/null)" ]]
}

# Print an absolute path, resolving relative paths against a base folder.
git_context_abs_path() {
  local base="${1:-}" path="${2:-}"
  if [[ "$path" = /* ]]; then
    printf '%s\n' "$path"
  else
    printf '%s\n' "${base%/}/$path"
  fi
}

# Print the path relative to the repository root.
git_context_rel_path() {
  local repo="${1:-}" path="${2:-}" repo_real path_real
  repo_real=$(realpath -m -- "$repo" 2>/dev/null || (cd "$repo" 2>/dev/null && pwd -P)) || return 1
  path_real=$(realpath -m -- "$path" 2>/dev/null) || return 1
  case "$path_real" in
    "$repo_real"/*) printf '%s\n' "${path_real#"$repo_real"/}" ;;
    *) return 1 ;;
  esac
}

git_context_is_repo_root() {
  local dir repo_root dir_real root_real
  dir=$(git_context_target_dir "${1:-}") || return 1
  repo_root=$(git_context_repo_root "$dir") || return 1
  dir_real=$(realpath -m -- "$dir" 2>/dev/null || printf '%s\n' "$dir")
  root_real=$(realpath -m -- "$repo_root" 2>/dev/null || printf '%s\n' "$repo_root")
  [[ "$dir_real" = "$root_real" ]]
}

git_context_git_dir() {
  git -C "${1:-}" rev-parse --absolute-git-dir 2>/dev/null
}

# True only for a normal repository with a real .git directory at its root.
git_context_is_standard_repo() {
  local repo="${1:-}" repo_real git_dir git_dir_real expected
  repo_real=$(realpath -m -- "$repo" 2>/dev/null) || return 1
  git_dir=$(git_context_git_dir "$repo") || return 1
  git_dir_real=$(realpath -m -- "$git_dir" 2>/dev/null) || return 1
  expected="${repo_real%/}/.git"
  [[ "$git_dir_real" = "$expected" ]] && [[ -d "$expected" ]]
}
