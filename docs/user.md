---
layout: default
title: User Guide
nav_order: 2
has_children: true
---

# User Guide

This guide explains how to use **Git Integration** from your file explorer.  
Supports **Nemo** (Linux/Cinnamon) and **Windows File Explorer**.

---

## Installation

### Linux (Nemo)

```bash
git clone https://github.com/wilsonify/nemo-git-integration.git
cd nemo-git-integration
make install
# Restart Nemo
nemo -q && nemo &
```

### Windows (File Explorer)

```powershell
git clone https://github.com/wilsonify/nemo-git-integration.git
cd nemo-git-integration
powershell -ExecutionPolicy Bypass -File windows\install.ps1
```

Context menu entries appear immediately — no restart needed.

---

## Right-Click Targets

Operations are registered on the specific right-click target that makes sense.
Right-click the right place to see the actions you need.

### Empty Space (Background)

Right-click **empty space** in a folder to see repository-level operations:

| Operation | What it does |
|-----------|-------------|
| **Git Init** | Initialize a folder as a Git repository |
| **Git Clone** | Clone a remote repository (asks for URL) |
| **Git Status** | Show working tree state |
| **Git Log** | View recent commit history |
| **Git Fetch** | Sync with remote without merging |
| **Git Pull** | Pull remote changes into current branch |
| **Git Push** | Push commits to remote |
| **Git Uninit** | Remove `.git` directory |
| **Git Unpull** | Undo the last pull |
| **Git Unpush** | Undo the last push |

### Folder (Directory)

Right-click **a folder** to see operations that act on a specific directory:

| Operation | What it does |
|-----------|-------------|
| **Git Init** | Initialize the selected folder as a repo |
| **Git Clone** | Clone into the selected folder |
| **Git Status** | Show working tree state |
| **Git Log** | View recent commit history |
| **Git Fetch** | Sync with remote without merging |
| **Git Pull** | Pull remote changes |
| **Git Push** | Push commits to remote |
| **Git Branch** | Create or switch branches |
| **Git Add** | Stage all files in the folder |
| **Git Commit** | Commit staged changes |
| **Git Reset** | Discard local changes in the folder |
| **Git Uninit** | Remove `.git` directory |
| **Git Unclone** | Delete the cloned repository |
| **Git Unpull** | Undo the last pull |
| **Git Unpush** | Undo the last push |
| **Git Unstage** | Unstage all files in the folder |
| **Git Uncommit** | Undo the last commit |

### File

Right-click **a file** to see file-level operations:

| Operation | What it does |
|-----------|-------------|
| **Git Add** | Stage the selected file |
| **Git Commit** | Commit staged changes |
| **Git Reset** | Discard changes to the selected file |
| **Git Unstage** | Unstage the selected file |
| **Git Uncommit** | Undo the last commit |

---

## Tips

- **Linux:** Zenity dialogs are used for confirmations and inputs.  
- **Linux:** Git status columns appear in Nemo list view when the Python extension is enabled (Edit → Plugins → Nemo Git Integration).  
- **Windows:** Dialogs use native Windows Forms (MessageBox, input boxes, list boxes).  
- **Windows:** Registry entries are per-user by default; use `install.ps1 -SystemWide` (as admin) for all users.

## More Resources

- [Uninstall Guide](user/uninstall.md) — Complete uninstallation instructions
- [Developer Guide](developer.md) — For modifying the scripts
- [Administrator Guide](admin.md) — For system setup and configuration
