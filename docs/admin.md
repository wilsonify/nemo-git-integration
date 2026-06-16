---
layout: default
title: Administrator Guide
nav_order: 3
---

# Administrator Guide

This guide covers administrative tasks, system setup, and configuration.

---

## Linux (Nemo)

### System Requirements

- **OS:** Debian-based (tested on Linux Mint Debian Edition)
- **Desktop:** Cinnamon
- **File Manager:** Nemo (>= 5.6.4)
- **Dependencies:** `git`, `zenity`, `nemo-python`

```bash
sudo apt-get update
sudo apt-get install -y git zenity nemo-python
```

### Install

```bash
make install
```

### Verify Installation

```bash
# Action files
ls ~/.local/share/nemo/actions/git_*.nemo_action

# Python extension
ls ~/.local/share/nemo-python/extensions/nemo_git_status.py
```

In Nemo: **Edit -> Plugins** -> enable **Nemo Git Integration**.

Restart Nemo:

```bash
nemo -q && nemo &
```

### Uninstall

```bash
make uninstall
nemo -q && nemo &
```

---

## Windows (File Explorer)

### System Requirements

- Windows 10 or later
- [Git for Windows](https://git-scm.com) (adds `git.exe` to PATH)
- PowerShell 5.1+

### Install (Current User)

No admin rights needed.

```powershell
powershell -ExecutionPolicy Bypass -File windows\install.ps1
```

Context menu entries appear immediately.

### Install (All Users / System-Wide)

Requires admin (writes to `HKCR:\`).

```powershell
powershell -ExecutionPolicy Bypass -File windows\install.ps1 -SystemWide
```

### Registry Entries

Entries are created under:

| Scope | Registry path |
|-------|--------------|
| Current user | `HKCU\Software\Classes\Directory\Background\shell\git_*` |
| Current user | `HKCU\Software\Classes\Directory\shell\git_*` |
| Current user | `HKCU\Software\Classes\*\shell\git_*` |
| All users | `HKCR\Directory\Background\shell\git_*` |
| All users | `HKCR\Directory\shell\git_*` |
| All users | `HKCR\*\shell\git_*` |

### Uninstall

```powershell
# Current user
powershell -ExecutionPolicy Bypass -File windows\uninstall.ps1

# System-Wide (requires admin)
powershell -ExecutionPolicy Bypass -File windows\uninstall.ps1 -SystemWide
```

---

## Configuration

### Git User Identity

Scripts that commit require a configured Git identity:

```bash
git config --global user.name "Your Name"
git config --global user.email "your@email.com"
```

### Logging & Cache

- **Linux:** Branch state cached in `~/.cache/nemo_git_*`. Zenity logs: `export ZENITY_LOG=~/zenity_debug.log`
- **Windows:** No persistent cache; all dialogs via Windows Forms.

---

## Troubleshooting

| Issue | Resolution |
|-------|-----------|
| **Linux:** Scripts not visible in Nemo | Verify `nemo-python` installed; check `~/.local/share/nemo/actions/` exists; restart Nemo |
| **Linux:** Git commands fail | Check `git config` identity and file permissions |
| **Linux:** No status columns | Enable extension in **Edit -> Plugins** |
| **Windows:** No context menu | Run `install.ps1` again; check `$LASTEXITCODE` -eq 0 |
| **Windows:** "Operation completed successfully" error | Harmless -- stderr from `reg import`; exit code 0 means success |
| **Windows:** Git not recognized | Install [Git for Windows](https://git-scm.com) and restart PowerShell |
| **Both:** CI tests fail | Ensure Git user/email are set in CI environment |

## More Resources

- [Building & Installation](developer/building.md) -- Full build and packaging instructions
- [User Guide](user.md) -- End-user installation and usage
