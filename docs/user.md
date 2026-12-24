---
layout: default
title: User Guide
nav_order: 2
has_children: true
---

# User Guide

This guide explains how to use **Nemo Git Integration** as an end-user.
It assumes you have **Nemo** (the Cinnamon file manager) installed.

---

## Install

Requirements: `git`, `zenity`, and `python3`. `nemo-python` is optional and adds
the Git status columns.

Inspect the installer, then run it:

```bash
curl -fsSLO https://raw.githubusercontent.com/wilsonify/nemo-git-integration/main/install.sh
less install.sh
bash install.sh
```

Or use the trusted one-liner:

```bash
curl -fsSL https://raw.githubusercontent.com/wilsonify/nemo-git-integration/main/install.sh | bash
```

Pin a release tag to verify the source archive against `SHA256SUMS`:

```bash
curl -fsSL https://raw.githubusercontent.com/wilsonify/nemo-git-integration/main/install.sh | bash -s -- --ref v1.1.0
```

Useful options: `--dry-run`, `--verify`, `--restart`, `--help`.
The installer does not close Nemo. Restart it once to load the status columns:

```bash
nemo -q; nemo &
```

If Nemo is older than 6.2, the menu stays flat; everything else still works.

---

## The Git Menu

Right-click a folder, file, or empty space in Nemo and open the **Git** submenu.
Empty submenus hide automatically.

### Daily actions

- **Status** – Show the working tree status.
- **Log** – Show the commit history graph.
- **Pull** – Pull from the upstream branch. If you have local changes, it asks before stashing them and restores them after the pull.
- **Push** – Push commits. If the branch has no upstream, it offers to set one.
- **Add to Git** – Stage the selected files.
- **Commit…** – Stage the selected files and commit them with your message.
- **Branch…** – Switch to an existing branch or create a new one.

### Changes

- **Discard Changes…** – Discard local changes in the selected files.
- **Unstage Selected** – Remove the selected files from the staging area.
- **Undo Last Commit…** – Undo the last commit if it touched the selected files; changes stay staged.

### Repository

- **Initialize Repository…** – Create a repository in a folder outside a repository.
- **Clone Repository…** – Clone a repository into the current folder.
- **Remove Git Metadata…** – Delete only the `.git` folder. Your files stay.
- **Delete Repository Folder…** – Delete the whole repository folder. This cannot be undone.

### Advanced

- **Fetch…** – Fetch from a remote without merging.
- **Undo Last Pull** – Reset to the commit saved before the last pull (restores stashed changes if any).
- **Undo Last Push…** – Remove the last commit(s) from the remote branch using `--force-with-lease`.
- **Undo Branch Switch** – Switch back to the previous branch and delete a branch you just created.

---

## What Shows and Where

- **Repository actions** appear inside a repository, including subfolders and linked worktrees. Initialize and Clone appear only outside a repository.
- **Pull**, **Undo Last Push…** need an upstream. **Push** and **Fetch…** need a configured remote.
- **Undo Last Pull** and **Undo Branch Switch** appear only after the matching action saved state in `~/.cache/nemo_git_*`.
- **File actions** (Add, Commit, Discard, Unstage, Undo Commit) need selected files.
- **Folder actions** work on the background or a selected folder.

Repository actions use the repository root, so they work from subfolders too.
Menu visibility is only a convenience: each destructive script validates its
target again and asks for confirmation showing the full repository path and
exact effect.

---

## Tips

- Zenity dialogs are used for confirmations, entries, errors, and results. Errors show the real Git output.
- Columns show Git status in the Nemo list view. They need `nemo-python`; the installer warns if it is missing.
- Run `./install.sh --verify` (or `install.sh --verify` from a checkout) to check files, action paths, the layout, and the Nemo version.

## More Resources

- [Uninstall Guide](user/uninstall.md) - Uninstallation instructions
- [Developer Guide](developer.md) - For modifying the scripts
- [Administrator Guide](admin.md) - For system setup and configuration
