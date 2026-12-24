---
layout: default
title: Uninstall and Cleanup
parent: User Guide
nav_order: 1
---

# Uninstall and Cleanup Guide

This guide explains how to remove nemo-git-integration from your system.

## Quick Uninstall

### User-local installation

```bash
./uninstall.sh
```

If you installed with the curl installer and have no checkout:

```bash
curl -fsSL https://raw.githubusercontent.com/wilsonify/nemo-git-integration/main/uninstall.sh | bash
```

Uninstall removes only files owned by this project:

- Action files in `~/.local/share/nemo/actions/` (the 18 `git*.nemo_action` files and any listed in the manifest)
- The Git submenu and its actions from `~/.config/nemo/actions-tree.json` (other entries stay; the file is deleted only if nothing else remains)
- Scripts in `~/.local/share/nemo-git-integration/` and the legacy `~/.local/share/nemo/nemo-git-integration/`
- `~/.local/share/nemo-python/extensions/nemo_git_status.py` and its `__pycache__/*.pyc` files
- Undo state: `~/.cache/nemo_git_prev_branch`, `nemo_git_current_branch`, `nemo_git_branch_created`, and `~/.cache/nemo_git_pull_state/`
- Legacy leftovers: the old wrong-path `~/.config/nemo/actions/actions-tree.json` (only when it belongs to this project) and legacy icon files

It does **not** delete `~/.cache/nemo`, other Nemo actions, other layout entries,
or close Nemo. If the layout file is malformed, uninstall leaves it untouched and
exits non-zero after removing the other files.

### System-wide installation (Debian package)

```bash
sudo apt-get purge nemo-git-integration
```

Or:

```bash
sudo dpkg --purge nemo-git-integration
```

### System-wide files installed by script

```bash
sudo ./uninstall.sh --system
```

This removes system actions in `/usr/share/nemo/actions/`, `/usr/share/nemo-git-integration/`,
`/usr/share/nemo-python/extensions/nemo_git_status.py`, the legacy
`/etc/xdg/nemo/actions/actions-tree.json` (only if ours), and legacy icons.

### Both user and system

```bash
sudo ./uninstall.sh --all
```

Root is required for system-wide cleanup. If run without root, user files are
removed and system cleanup reports that root is required.

Flags: `--system`, `--all`, `--verify`, `--help`.

## Verification

```bash
./uninstall.sh --verify
```

This checks system-wide and user-local locations, the layout entries (via the
layout helper when available), legacy paths, and running Nemo processes.

Expected clean output includes:

```txt
Total checks performed: N
Files/directories found: 0

[INFO] All nemo-git-integration files successfully removed!
```

If files remain, it lists `Found: ...` lines and exits non-zero.

## Restart Nemo

Uninstall does not restart Nemo. To reload actions and extensions:

```bash
nemo -q
nemo &
```

There is no need to delete `~/.cache/nemo`; it is preserved on purpose.
If the menu still shows old entries, log out and back in or reboot.

## Troubleshooting

### Git menu items still appear after uninstall

1. Restart Nemo: `nemo -q; nemo &`
2. Run `./uninstall.sh --verify` and check for remaining entries.
3. If needed, log out and back in.

### Permission denied errors

System cleanup needs root:

```bash
sudo ./uninstall.sh --system
```

### Files still present after cleanup

Check the paths below and remove only this project's files.

## Manual Cleanup

### System-wide locations

```bash
sudo rm -f /usr/share/nemo/actions/git*.nemo_action
sudo rm -rf /usr/share/nemo-git-integration
sudo rm -f /usr/share/nemo-python/extensions/nemo_git_status.py
sudo rm -f /usr/share/nemo-python/extensions/__pycache__/nemo_git_status.*.pyc
# Only if it belongs to nemo-git-integration:
sudo rm -f /etc/xdg/nemo/actions/actions-tree.json
sudo rm -f /usr/share/icons/hicolor/scalable/apps/{add-file,construction,create,happy-file,important-file,winking-file}.png
sudo gtk-update-icon-cache -f /usr/share/icons/hicolor
```

### User-local locations

```bash
rm -f ~/.local/share/nemo/actions/git*.nemo_action
rm -rf ~/.local/share/nemo-git-integration
rm -rf ~/.local/share/nemo/nemo-git-integration
rm -f ~/.local/share/nemo-python/extensions/nemo_git_status.py
rm -f ~/.local/share/nemo-python/extensions/__pycache__/nemo_git_status.*.pyc
rm -rf ~/.cache/nemo_git_pull_state
rm -f ~/.cache/nemo_git_prev_branch ~/.cache/nemo_git_current_branch ~/.cache/nemo_git_branch_created
rm -f ~/.local/share/icons/{add-file,construction,create,happy-file,important-file,winking-file}.png
# Remove only the Git submenu from ~/.config/nemo/actions-tree.json; keep other entries.
# Legacy file, only if it exists and belongs to this project:
rm -f ~/.config/nemo/actions/actions-tree.json
```

Do not delete `~/.cache/nemo`.

## File Locations Reference

### User-local installation paths

| Type | Location |
| ---- | -------- |
| Action files | `~/.local/share/nemo/actions/git*.nemo_action` |
| Scripts and helper | `~/.local/share/nemo-git-integration/` (`s0*`, `lib/`, `actions-tree.json`, `manifest.txt`) |
| Python extension | `~/.local/share/nemo-python/extensions/nemo_git_status.py` |
| Menu layout | `~/.config/nemo/actions-tree.json` (user file, merged by installer) |
| Layout backups | `~/.config/nemo/actions-tree.json.bak.YYYYmmdd-HHMMSS` |
| Undo state | `~/.cache/nemo_git_*` |
| Legacy scripts (removed) | `~/.local/share/nemo/nemo-git-integration/` |
| Legacy layout (removed only if ours) | `~/.config/nemo/actions/actions-tree.json` |
| Nemo cache (kept) | `~/.cache/nemo/` |

### System-wide installation paths

| Type | Location |
| ---- | -------- |
| Action files | `/usr/share/nemo/actions/git*.nemo_action` |
| Scripts and helper | `/usr/share/nemo-git-integration/` |
| Python extension | `/usr/share/nemo-python/extensions/nemo_git_status.py` |
| Legacy layout (removed only if ours) | `/etc/xdg/nemo/actions/actions-tree.json` |

## Validation Checklist for Maintainers

- [ ] `./uninstall.sh --verify` passes
- [ ] Right-click a folder in Nemo - no Git menu appears
- [ ] `~/.local/share/nemo/actions/` has no `git*.nemo_action` files
- [ ] `~/.local/share/nemo-git-integration/` is gone
- [ ] `~/.config/nemo/actions-tree.json` keeps your other entries
- [ ] No `nemo_git_status.py` in user or system extension folders
- [ ] `~/.cache/nemo/` still exists with its other contents
- [ ] Other Nemo actions still work after restarting Nemo

## Getting Help

1. Check the [GitHub Issues](https://github.com/wilsonify/nemo-git-integration/issues)
2. Run `./uninstall.sh --verify` and include the output
3. Include `nemo --version` and `lsb_release -a`

## See Also

- [README.md](../../README.md) - Installation and usage
- [debian/postrm](../../debian/postrm) - Package removal script
- [uninstall.sh](../../uninstall.sh) - Uninstall script (`--system`, `--all`, `--verify`, `--help`)
