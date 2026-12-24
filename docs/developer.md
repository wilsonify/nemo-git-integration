---
layout: default
title: Developer Guide
nav_order: 4
has_children: true
---

# Developer Guide

This extension is designed for the **Nemo File Manager**. It provides a **Git**
context submenu and optional Git status columns in the **List View**.

This guide is for developers who want to understand, modify, and test the
actions, shared library, layout helper, and Python extension.

## Contributing

1. Open an Issue to discuss proposed changes.
1. Fork the repository.
1. Create a feature branch.
1. Implement and test your changes.
1. Commit and push your branch.
1. Submit a Pull Request.

## More Resources

- [Building & Installation](developer/building.md)
- [GPG Signing](developer/gpg-signing.md)
- [Maintainer Validation](developer/maintainer-validation.md)
- [Public Key](developer/public-key.asc)

---

## 1. Project Structure

```txt
.
├── install.sh                    # Per-user installer (download, migrate, merge, manifest)
├── uninstall.sh                  # User/system uninstaller and --verify
├── nemo/
│   ├── actions-tree.json         # Canonical Git submenu layout template
│   └── actions/                  # 18 .nemo_action files
├── nemo-git-integration/
│   ├── lib/
│   │   ├── git-context.sh        # Read-only repo/branch/remote/state helpers
│   │   ├── git-feedback.sh       # Shared Zenity dialogs
│   │   ├── git-validation.sh     # Target and precondition checks
│   │   ├── check-context.sh      # Nemo Conditions=exec helper
│   │   └── actions_tree.py       # Stdlib layout merge/remove/verify helper
│   ├── s01-create/               # init, clone, branch
│   ├── s02-read/                 # status, log, fetch
│   ├── s03-update/               # pull, add, commit, push
│   └── s04-delete/               # reset, uninit, unclone, unbranch, unpull, unadd, uncommit, unpush
├── nemo-python/
│   ├── extensions/nemo_git_status.py
│   └── tests/                    # pytest suite, including test_actions_tree.py
├── tests/                        # Bats tests (test_helper.bash + test_*.sh)
├── debian/                       # Debian packaging
├── makefile
└── README.md
```

## 2. Development Quick Start

```bash
git clone https://github.com/wilsonify/nemo-git-integration.git
cd nemo-git-integration
sudo apt install -y git zenity python3 nemo-python bats
make install
make test-all
```

`make` defaults to `install`. `make test` runs `bats tests/test_*.sh`.

## 3. Script Conventions

Scripts are grouped by CRUD-like category:

| Folder | Purpose | Scripts |
| ------ | ------- | ------- |
| `s01-create` | Create | init, clone, branch |
| `s02-read` | Read | status, log, fetch |
| `s03-update` | Update | pull, add, commit, push |
| `s04-delete` | Delete / undo | reset, uninit, unclone, unbranch, unpull, unadd, uncommit, unpush |

Every script starts by sourcing the shared library relative to itself:

```bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${NEMO_GIT_LIB_DIR:-$SCRIPT_DIR/../lib}"
source "$LIB_DIR/git-context.sh"
source "$LIB_DIR/git-feedback.sh"
source "$LIB_DIR/git-validation.sh"
fb_require_zenity || exit 1
```

- `git-context.sh` is read-only. It resolves the repository root from a folder,
  file, subfolder, worktree, or submodule, and reads branch, detached HEAD,
  remotes, upstream, and staged/unstaged/untracked state.
- `git-validation.sh` checks targets and preconditions. Destructive scripts call
  it themselves; menu visibility is not a safety boundary.
- `git-feedback.sh` holds all Zenity calls. Dialog output goes to stderr so
  stdout stays clean for captured values.
- Quote all arguments. Paths with spaces, Unicode, `&`, `'`, and `$` are supported.

Pass an absolute or repo-relative path to `git -C "$REPO_ROOT" ... -- "$file"`.
Local tests can set `NEMO_GIT_LIB_DIR` to run a script without copying the library.

## 4. Menu Layout and Action Files

- Canonical layout: `nemo/actions-tree.json`. It contains one top-level
  **Git** submenu (`nemo-git-integration-git`) with nested `Changes`,
  `Repository`, and `Advanced` submenus.
- Action IDs must be `<filename>.nemo_action`; old `@untracked` IDs are invalid
  and crash Nemo 6.8.4/6.8.5.
- Submenu UUIDs must start with `nemo-git-integration-` so they never collide
  with Nemo's built-in names such as Paste or Copy.
- Action nodes have `accelerator` (null) and no ignored `position`.
- Action files expand `__HOME__` during install (`debian/rules` rewrites it to
  `/usr/share/nemo-git-integration` for system installs).
- `Conditions=exec __HOME__/.local/share/nemo-git-integration/lib/check-context.sh MODE %F;`
  uses `check-context.sh` modes: `repo`, `not-repo`, `remote`, `upstream`,
  `pull-state`, `branch-state`.
- Folder actions use `Selection=any`, `Extensions=dir`. File actions use
  `Selection=notnone`, `Extensions=any`. Labels have no "Git " prefix.

`actions_tree.py` CLI (stdlib only):

```bash
python3 nemo-git-integration/lib/actions_tree.py merge \
  --layout ~/.config/nemo/actions-tree.json \
  --template nemo/actions-tree.json --actions-dir nemo/actions [--dry-run]
python3 nemo-git-integration/lib/actions_tree.py remove \
  --layout ~/.config/nemo/actions-tree.json --submenu-uuid nemo-git-integration-git \
  --action-uuid git01a-init.nemo_action ... [--dry-run]
python3 nemo-git-integration/lib/actions_tree.py verify \
  --layout ~/.config/nemo/actions-tree.json \
  --template nemo/actions-tree.json --actions-dir nemo/actions
```

Merge preserves user entries, strips old `@untracked` nodes and old Git
submenus (including stale actions passed with `--extra-action-uuid`), writes
atomically, keeps file mode, creates a timestamped backup on change
(`actions-tree.json.bak.YYYYmmdd-HHMMSS`), and refuses malformed JSON without
writing. Verify checks the exact template hierarchy, duplicates, and misplaced
entries. Remove backs up the layout before rewriting or deleting it and
preserves unrelated top-level keys; it deletes the file only when nothing else
remains.

## 5. Testing

```bash
make test                    # Bats tests (tests/test_*.sh)
make test-python             # pytest suite (includes test_actions_tree.py)
make test-all                # both
bash -n install.sh uninstall.sh nemo-git-integration/lib/*.sh nemo-git-integration/s0*/*.sh
python3 -m json.tool nemo/actions-tree.json
```

Bats tests use `tests/test_helper.bash` (`setup_sandbox`) to copy the shared
library into `<sandbox>/lib` and the script under test into
`<sandbox>/scripts/`, with an isolated `HOME` and a mock `zenity`. The Python
helper tests live in `nemo-python/tests/test_actions_tree.py` and need only pytest.

Integration suite scenarios: ordinary folder, repo root, repo subfolder,
worktree, no remote, remote without upstream, upstream, saved undo state,
staged/unstaged/untracked files, filenames with spaces/Unicode/shell-special
characters, missing `zenity`, direct destructive validation, legacy upgrade,
fresh install/uninstall, and `--verify`.

Actual Nemo UI behavior is checked manually on Linux Mint for Nemo 6.2
(minimum for submenus) and the current Mint version.

### 5.1 Zenity mock example

```bash
export PATH="$TEST_DIR/bin:$PATH"
cat > "$TEST_DIR/bin/zenity" <<'EOF'
#!/bin/bash
echo "[Zenity] $*" >> "$ZENITY_LOG"
exit 0
EOF
chmod +x "$TEST_DIR/bin/zenity"
```

### 5.2 Caching

Undo state is stored in `~/.cache/nemo_git_*`:
`nemo_git_prev_branch`, `nemo_git_current_branch`, `nemo_git_branch_created`,
and `nemo_git_pull_state/`. Tests isolate `HOME`.

## 6. Python Extension

The Python-based Nemo extension adds Git-related columns (repository, branch,
status). It needs `nemo-python`. Key interfaces:

```python
from gi.repository import Nemo, GObject
# Nemo.ColumnProvider, Nemo.InfoProvider, Nemo.NameAndDescProvider
```

Reference: [Nemo source code](https://github.com/linuxmint/nemo/tree/master/libnemo-extension)

## 7. Debugging

`NEMO_DEBUG=Actions,Window nemo --debug`

Useful Nemo paths:

- User layout read by Nemo: `~/.config/nemo/actions-tree.json`
- User actions: `~/.local/share/nemo/actions/`
- Installed scripts: `~/.local/share/nemo-git-integration/`
- Install log: `~/.local/share/nemo-git-integration/manifest.txt`

Action placeholders:

- `%F`: full path(s) to selected file(s)/folder(s) (or the open folder on the background)
- `%P`: full path to the current folder
- `%N`: selected filename without path

`Selection` values in Nemo action files: `any` (background or selection) and
`notnone` (at least one item selected), plus legacy letters (`s`, `m`, `a`,
`f`, `d`). This project uses `any` for folder actions and `notnone` for file actions.
