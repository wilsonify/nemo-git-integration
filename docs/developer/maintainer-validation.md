---
layout: default
title: Maintainer Validation
parent: Developer Guide
nav_order: 3
---

# Maintainer Validation Checklist

This document describes how maintainers validate the menu, installer,
uninstaller, layout helper, and migration changes.

## What Changed

- Menu: one top-level **Git** submenu in `nemo/actions-tree.json` with daily
  actions, **Changes**, **Repository**, and **Advanced** nested submenus, plus
  the new `git04d-unbranch.nemo_action`. Action IDs use `.nemo_action` (no
  `@untracked`). Submenu IDs start with `nemo-git-integration-`.
- Visibility: `Conditions=exec .../lib/check-context.sh MODE %F;` replaces the
  invalid `filename .git` condition.
- Scripts: all use `nemo-git-integration/lib/` helpers, resolve the repository
  root via Git (subfolders, worktrees), quote paths, and show real Git errors.
- Installer: per-user path `~/.local/share/nemo-git-integration`, layout merged
  into `~/.config/nemo/actions-tree.json` by `lib/actions_tree.py` with backups,
  atomic writes, lock, manifest, `--dry-run`, `--verify`, `--restart`, `--ref`,
  `--sha256`, legacy migration, no `jq`, no icons, no forced Nemo close.
- Uninstaller: removes only project files, layout subtree, state, legacy
  leftovers; keeps other actions/layout entries and `~/.cache/nemo`; supports
  piped execution, `--system`, `--all`, `--verify`, `--help`.
- Packaging/CI: `debian/rules` installs the library and layout template and
  drops `/etc/xdg` layout and icons; `debian/control` drops `jq`; `debian/postrm`
  is safe; CI removes `jq`, runs the new tests, and releases include the source
  archive, `SHA256SUMS`, and signed checksums.

## Automated Checks

```bash
# Syntax and JSON
for f in install.sh uninstall.sh nemo-git-integration/lib/*.sh nemo-git-integration/s0*/*.sh; do
  bash -n "$f"
done
python3 -m json.tool nemo/actions-tree.json >/dev/null

# Python layout helper tests
python3 -m pytest nemo-python/tests/test_actions_tree.py -v

# Bats suites (Linux, with git/zenity/python3/bats installed)
bats tests/test_*.sh
# or: make test-all
```

Bats files cover: init, clone, branch, fetch, pull, add, commit, push, reset,
uninit, unclone, unbranch, unpull, unadd, uncommit, unpush, context checks,
static layout/action consistency, install, uninstall, and legacy upgrade.

## Manual Validation on Linux Mint

Test with Nemo 6.2 (minimum for submenus) and the current Mint Nemo version.

### 1. Fresh inspect-and-run install

```bash
curl -fsSLO https://raw.githubusercontent.com/wilsonify/nemo-git-integration/main/install.sh
less install.sh
bash install.sh
./install.sh --verify
```

Check:

- `~/.config/nemo/actions-tree.json` exists and contains `nemo-git-integration-git`;
- `~/.config/nemo/actions/actions-tree.json` does not exist;
- actions are in `~/.local/share/nemo/actions/`; scripts are in
  `~/.local/share/nemo-git-integration/`; manifest exists;
- right-click shows one **Git** submenu with the grouped layout (Nemo 6.2+);
- restart Nemo (`nemo -q; nemo &`) and confirm the status columns work when
  `nemo-python` is installed, and a clear warning appears when it is missing.

### 2. One-liner and tagged install

```bash
curl -fsSL https://raw.githubusercontent.com/wilsonify/nemo-git-integration/main/install.sh | bash
curl -fsSL https://raw.githubusercontent.com/wilsonify/nemo-git-integration/main/install.sh | bash -s -- --ref vX.Y.Z
```

Tagged install must verify `nemo-git-integration-<tag>-src.tar.gz` against
`SHA256SUMS` and fail on mismatch. Expected files must exist after extraction.

### 3. Menu context checks

In Nemo, verify visibility in each context:

- Ordinary folder outside a repo: only Initialize Repository… and Clone Repository… appear.
- Repo root, repo subfolder, linked worktree: repo actions appear; file actions need selection.
- Repo without remote: Pull/Push/Undo Last Push hidden; Fetch hidden.
- Repo with remote but no upstream: Fetch visible; Pull and Undo Last Push hidden; Push visible and offers to set upstream.
- After branch switch/create: Undo Branch Switch appears; after pull: Undo Last Pull appears.
- Clean, modified, staged, unstaged, and untracked repos: file actions behave as expected.
- Empty submenus hide automatically.

### 4. Destructive confirmations

- **Remove Git Metadata…** confirmation shows the full repo path and says files stay; only `.git` is removed.
- **Delete Repository Folder…** acts on the selected/open folder directly (no extra picker), shows the full path, says the entire folder is deleted; selecting a subfolder is refused.
- **Discard Changes…**, **Undo Last Commit…**, **Undo Last Push…**, **Undo Last Pull**, **Undo Branch Switch** each show the exact effect and repo path.
- Running a destructive script from a place where the menu would hide it is still refused.

### 5. Upgrade from the current broken install

Start from the old layout/scripts/actions, then run the new installer. Check:

- `~/.local/share/nemo/nemo-git-integration` removed;
- old `~/.config/nemo/actions/actions-tree.json` removed only if ours;
- old `@untracked` IDs gone; an existing modern layout keeps its user entries and gets one timestamped backup;
- reinstall is a no-op with no duplicate submenu;
- malformed layout JSON is refused before any change;
- `--dry-run` lists changes and writes nothing;
- `~/.cache/nemo` is untouched.

### 6. Uninstall

```bash
./uninstall.sh
./uninstall.sh --verify
```

Also test piped uninstall, and (on a disposable system) `sudo ./uninstall.sh --system`.
Check that other actions/layout entries and `~/.cache/nemo` remain and that
`~/.cache/nemo_git_*` state is removed. Nemo must not be killed by uninstall.

### 7. Package build and purge

```bash
make deb
sudo dpkg -i ../nemo-git-integration_*_all.deb
sudo apt-get install -f -y
test -d /usr/share/nemo-git-integration/lib
test -f /usr/share/nemo-git-integration/actions-tree.json
sudo dpkg --purge nemo-git-integration
```

Confirm `/etc/xdg/nemo/actions/actions-tree.json` and icons are not installed,
and other users' caches are not cleared.

## Known Limitations

- Submenus require Nemo 6.2+; older versions show a flat menu (installer warns).
- Status columns require `nemo-python`; install continues with a warning if missing.
- `--restart` only works in a graphical session where Nemo is running.
- `uninstall.sh --system` / `--all` system cleanup needs root.
