---
layout: default
title: Administrator Guide
nav_order: 3
---

# Administrator Guide

This guide covers system setup, paths, and configuration for **Nemo Git Integration**.

---

## System Requirements

- **Operating System:** Debian-based Linux (tested on Linux Mint Debian Edition)
- **Desktop:** Cinnamon
- **File Manager:** Nemo 6.2 or newer for grouped submenus. Older Nemo versions show a flat menu; the installer warns.
- **Dependencies:**
  - `git` – version control
  - `zenity` – graphical dialogs
  - `python3` – layout helper (standard library only)
  - `nemo-python` – optional; needed for the Git status columns. The installer warns and continues if it is missing.

Install dependencies:

```bash
sudo apt install -y git zenity python3 nemo-python
```

`jq` is no longer required. Unused icon files are no longer installed.

## Per-User Installation (Recommended)

```bash
curl -fsSLO https://raw.githubusercontent.com/wilsonify/nemo-git-integration/main/install.sh
less install.sh
bash install.sh
```

Or from a checkout: `make install` (same as `make`).

Options:

```bash
./install.sh --dry-run    # show planned changes, write nothing
./install.sh --verify     # check manifest files, Exec targets, layout, Nemo version
./install.sh --restart    # restart Nemo after install (opt-in)
./install.sh --ref vX.Y.Z # download a release tag and verify SHA256SUMS
```

The installer:

- Uses a lock (`~/.cache/nemo-git-integration.lock`) so two runs cannot overlap.
- Downloads the source archive into a fresh temp folder when run via `curl | bash`, checks archive paths, and verifies SHA-256 for tagged installs (or with `--sha256`).
- Merges the Git submenu into `~/.config/nemo/actions-tree.json` with a timestamped backup (`.bak.YYYYmmdd-HHMMSS`), preserving other entries and file permissions. Malformed JSON is refused and left untouched.
- Migrates the old broken install: removes `~/.local/share/nemo/nemo-git-integration`, the ignored `~/.config/nemo/actions/actions-tree.json` (only when it belongs to this project), legacy actions, and legacy icons.
- Writes `~/.local/share/nemo-git-integration/manifest.txt` with the version and file list.
- Does not close Nemo unless `--restart` is given.

## Installed Paths (Per-User)

| Type | Path |
| ---- | ---- |
| Scripts and helper | `~/.local/share/nemo-git-integration/` (`s01-create` … `s04-delete`, `lib/`, `actions-tree.json`) |
| Action files | `~/.local/share/nemo/actions/git*.nemo_action` |
| Menu layout | `~/.config/nemo/actions-tree.json` |
| Python extension | `~/.local/share/nemo-python/extensions/nemo_git_status.py` |
| Install manifest | `~/.local/share/nemo-git-integration/manifest.txt` |
| Undo state | `~/.cache/nemo_git_prev_branch`, `~/.cache/nemo_git_current_branch`, `~/.cache/nemo_git_branch_created`, `~/.cache/nemo_git_pull_state/` |

The old wrong-path layout `~/.config/nemo/actions/actions-tree.json` is not read by Nemo.

## System-Wide Installation (.deb)

```bash
make deb
sudo dpkg -i ../nemo-git-integration_*_all.deb
sudo apt-get install -f
```

Package paths: `/usr/share/nemo/actions/`, `/usr/share/nemo-git-integration/`
(scripts, `lib/`, `actions-tree.json` template), `/usr/share/nemo-python/extensions/`.
The package does not install a `/etc/xdg/nemo/actions/actions-tree.json` layout.

## Verify Installation

```bash
./install.sh --verify
```

This checks the manifest files, all 18 action files, every action's `Exec`
target, JSON validity and Git submenu entries in the layout, leftover legacy
paths, the Nemo version, and `nemo-python` availability.

Enable or disable the extension in Nemo: **Edit → Plugins**. You should see
**Nemo Git Integration** (`nemo_git_status`).

![extension enabled](img2.png)

Restart Nemo after installing:

```bash
nemo -q
nemo &
```

## Configuration

Git identity for commits:

```bash
git config --global user.name "Name"
git config --global user.email "name@example.com"
```

Per-repo:

```bash
cd /path/to/repo
git config user.name "Repo Admin"
git config user.email "repo@example.com"
```

Branch and pull undo state is stored in `~/.cache/nemo_git_*`. The installer and
uninstaller only touch those files, never the rest of `~/.cache/nemo`.

## Uninstall

```bash
./uninstall.sh                 # user-local files and layout entries
./uninstall.sh --verify        # check that removal is complete
sudo ./uninstall.sh --system   # system-wide files (root required)
sudo ./uninstall.sh --all      # both user and system
curl -fsSL https://raw.githubusercontent.com/wilsonify/nemo-git-integration/main/uninstall.sh | bash
```

Uninstall removes only this project's action files, scripts, extension, layout
entries, state files, and legacy leftovers. Other user actions and layout
entries are preserved. `~/.cache/nemo` is never deleted. Nemo is not killed;
restart it yourself.

## Troubleshooting

| Issue | Resolution |
| ----- | ---------- |
| No Git submenu in Nemo | Run `./install.sh --verify`; confirm Nemo 6.2+; restart Nemo |
| Menu is flat, not grouped | Nemo is older than 6.2 |
| Status columns missing | Install `nemo-python` (`sudo apt install -y nemo-python`) and restart Nemo |
| Scripts not found | Check `~/.local/share/nemo-git-integration/` and `./install.sh --verify` |
| Git commands fail | Check Git user identity and repository permissions |
| Zenity dialogs fail | Ensure `zenity` is installed and in `$PATH` |
| Install refuses layout | Fix or move the malformed `~/.config/nemo/actions-tree.json`; a backup is not written on failure |

## More Resources

- [Building & Installation](developer/building.md) - Build and packaging instructions
- [User Guide](user.md) - End-user installation and usage
- [Uninstall Guide](user/uninstall.md)
