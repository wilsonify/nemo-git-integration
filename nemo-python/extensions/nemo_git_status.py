import logging
import os
import re
import subprocess
import time
from typing import Dict, Optional
from urllib.parse import urlparse, unquote

from gi.repository import Nemo, GObject

CACHE_TTL = 3
GIT_TIMEOUT = 3

logging.basicConfig(level=logging.WARNING, format="%(asctime)s [%(levelname)s] %(name)s: %(message)s")
logger = logging.getLogger(__name__)


def _is_safe_path(path: str) -> bool:
    if not path or not isinstance(path, str):
        return False
    if any(char in path for char in ['$', '`', '|', ';', '&']):
        return False
    try:
        resolved = os.path.abspath(path)
        if any(char in resolved for char in ['$', '`', '|', ';', '&']):
            return False
        return True
    except (ValueError, OSError):
        return False


def _run_git_command(repo_root: str, args: list) -> Optional[str]:
    cmd = ["git", "-C", repo_root] + args
    try:
        return subprocess.check_output(cmd, stderr=subprocess.DEVNULL, text=True, timeout=GIT_TIMEOUT)
    except (subprocess.TimeoutExpired, subprocess.SubprocessError) as e:
        logger.debug(f"Git command failed: {e}")
        return None


def parse_porcelain_status(lines) -> Dict[str, str]:
    if not lines:
        return {}
    status_map = {}
    for raw in lines:
        if not raw:
            continue
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        first_char = line[0] if line else ''
        if first_char == "?" and len(line) > 2:
            path = line[2:].lstrip()
            if path:
                status_map[path] = "untracked"
        elif first_char in ("1", "2", "u"):
            parts = line.split()
            if len(parts) >= 2:
                path = parts[-1]
                if path:
                    status_map[path] = "dirty"
        elif first_char in ("M", "A", "D", "R", "C") and len(line) > 2:
            path = line[2:].strip()
            if path:
                status_map[path] = "dirty"
    return status_map


def parse_untracked(line):
    if line.startswith("??"):
        path = line[2:].lstrip()
        return path, "untracked"
    return None, None


def parse_porcelain_v2(line):
    if line and line[0] in ("1", "2", "u"):
        parts = line.split()
        if len(parts) >= 2:
            return parts[-1], "dirty"
    return None, None


def parse_porcelain_v1(line):
    if not line or line.startswith("??"):
        return None, None
    if len(line) > 2:
        code = line[0]
        path = line[2:].strip()
        if code in ("M", "A", "D", "R", "C"):
            return path, "dirty"
        if code == "?":
            return path, "untracked"
    return None, None


def resolve_repo_root(path: str) -> Optional[str]:
    if not path or not _is_safe_path(path):
        return None
    try:
        if os.path.isfile(path):
            path = os.path.dirname(path)
        cur = os.path.abspath(path)
        while cur:
            git_dir = os.path.join(cur, ".git")
            if os.path.isdir(git_dir):
                return cur
            parent = os.path.dirname(cur)
            if parent == cur:
                break
            cur = parent
    except (OSError, ValueError):
        pass
    return None


def uri_to_path(uri: str) -> Optional[str]:
    if not uri or not isinstance(uri, str):
        return None
    uri = uri.strip()
    if not uri.lower().startswith("file:"):
        return None
    try:
        parsed = urlparse(uri)
        if parsed.scheme.lower() != "file":
            return None
        path = parsed.path or ""
        if not path:
            return None
        decoded = unquote(path)
        if os.name == "nt" and decoded.startswith("/"):
            if len(decoded) > 2 and decoded[1] == ":":
                decoded = decoded[1:]
        if not _is_safe_path(decoded):
            return None
        return decoded
    except (ValueError, OSError, Exception) as e:
        logger.debug(f"URI parsing failed: {e}")
        return None


def should_skip(path: str) -> bool:
    return bool(re.search(r"(^|/)\.git(/|$)", path.replace("\\", "/")))


class GitCache:
    def __init__(self, max_size=100):
        self._data = {}
        self._max_size = max_size
        self._hits = 0
        self._misses = 0

    def get(self, repo_root: str) -> Optional[dict]:
        if not repo_root:
            return None
        item = self._data.get(repo_root)
        if item:
            timestamp, data = item
            if (time.time() - timestamp) < CACHE_TTL:
                self._hits += 1
                return data
            del self._data[repo_root]
        self._misses += 1
        return None

    def set(self, repo_root: str, data: dict):
        if not repo_root or not data:
            return
        if len(self._data) >= self._max_size:
            self._data.clear()
        self._data[repo_root] = (time.time(), data)

    def clear(self):
        self._data.clear()
        self._hits = 0
        self._misses = 0

    def get_stats(self) -> dict:
        total = self._hits + self._misses
        hit_rate = self._hits / total if total > 0 else 0
        return {"size": len(self._data), "hits": self._hits, "misses": self._misses, "hit_rate": hit_rate}


cache = GitCache()


def run_git(repo_root: str) -> Optional[dict]:
    if not repo_root or not _is_safe_path(repo_root) or not os.path.isdir(repo_root):
        return None
    try:
        branch = _run_git_command(repo_root, ["rev-parse", "--abbrev-ref", "HEAD"])
        if branch is None:
            return None
        branch = branch.strip()
        if branch == "HEAD":
            commit_hash = _run_git_command(repo_root, ["rev-parse", "--short", "HEAD"])
            branch = f"detached@{commit_hash.strip()}" if commit_hash else "detached"
        origin = _run_git_command(repo_root, ["remote", "get-url", "origin"])
        origin = origin.strip() if origin else ""
        status_output = _run_git_command(repo_root, ["status", "--porcelain=v2", "--branch"])
        status_lines = status_output.splitlines() if status_output else []
        return {
            "git_branch": branch,
            "git_repo": origin,
            "file_status_map": parse_porcelain_status(status_lines),
        }
    except (subprocess.SubprocessError, OSError, ValueError) as e:
        logger.debug(f"Git command failed for {repo_root}: {e}")
        return None


def get_overall_repo_status(file_status_map: dict) -> str:
    has_dirty = False
    has_untracked = False
    for status in file_status_map.values():
        if status == "dirty":
            has_dirty = True
            break
        elif status == "untracked":
            has_untracked = True
    if has_dirty:
        return "dirty"
    elif has_untracked:
        return "untracked"
    else:
        return "clean"


def get_file_git_info(path: str) -> dict:
    if not path or not isinstance(path, str) or should_skip(path):
        return {"git_repo": "", "git_branch": "", "git_status": ""}
    repo_root = resolve_repo_root(path)
    if not repo_root:
        return {"git_repo": "", "git_branch": "", "git_status": ""}
    cached = cache.get(repo_root)
    if not cached:
        info = run_git(repo_root)
        if not info:
            return {"git_repo": "", "git_branch": "", "git_status": ""}
        cache.set(repo_root, info)
    else:
        info = cached
    try:
        if os.path.abspath(path) == os.path.abspath(repo_root):
            status = get_overall_repo_status(info["file_status_map"])
        else:
            rel_path = os.path.relpath(path, repo_root)
            status = info["file_status_map"].get(rel_path, "clean")
    except (ValueError, OSError):
        status = "clean"
    return {
        "git_repo": info.get("git_repo", ""),
        "git_branch": info.get("git_branch", ""),
        "git_status": status,
    }


class NemoGitIntegration(GObject.GObject, Nemo.ColumnProvider, Nemo.InfoProvider, Nemo.NameAndDescProvider):
    def __init__(self):
        super().__init__()
        logger.info("Nemo Git Integration initialized")

    @staticmethod
    def get_name_and_desc():
        return ["nemo-git-integration:::Provides Git status columns in Nemo"]

    @staticmethod
    def get_columns():
        return (
            Nemo.Column(name="NemoGitIntegration::git_repo", attribute="git_repo", label="Git Repo", description="Remote repository URL"),
            Nemo.Column(name="NemoGitIntegration::git_branch", attribute="git_branch", label="Git Branch", description="Current branch"),
            Nemo.Column(name="NemoGitIntegration::git_status", attribute="git_status", label="Git Status", description="Working tree state"),
        )

    def update_file_info_full(self, provider, handle, closure, file):
        try:
            uri = file.get_activation_uri()
            if not uri:
                return Nemo.OperationResult.COMPLETE
            path = uri_to_path(uri)
            if not path:
                return Nemo.OperationResult.COMPLETE
            info = get_file_git_info(path)
            repo = info.get("git_repo", "")
            if repo and len(repo) > 50:
                repo = repo[:47] + "..."
            file.add_string_attribute("git_repo", repo)
            file.add_string_attribute("git_branch", info.get("git_branch", "")[:20])
            file.add_string_attribute("git_status", info.get("git_status", ""))
        except Exception as e:
            logger.debug(f"Error updating file info: {e}")
        return Nemo.OperationResult.COMPLETE
