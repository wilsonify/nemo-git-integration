---
layout: default
title: Uninstall and Cleanup
parent: User Guide
nav_order: 1
---

# Uninstall and Cleanup Guide

This guide provides detailed instructions for completely removing nemo-git-integration from your system.

## Table of Contents

1. [Overview](#overview)
2. [Quick Uninstall](#quick-uninstall)
3. [Comprehensive Cleanup](#comprehensive-cleanup)
4. [Verification](#verification)
5. [Troubleshooting](#troubleshooting)
6. [Manual Cleanup](#manual-cleanup)
7. [Forcing Nemo to Reload](#forcing-nemo-to-reload)

## Overview

The nemo-git-integration package can be installed in two ways:

- **System-wide** (via `.deb` package): Files installed to `/usr/share/`, `/etc/xdg/`
- **User-local** (via `install.sh`): Files installed to `~/.local/`, `~/.config/`

Complete removal requires:

1. Removing installed files
2. Clearing Nemo caches
3. Forcing Nemo to reload configuration

## Quick Uninstall

### For User-Local Installation

```bash
./uninstall.sh
```

This will:

- Remove all `.nemo_action` files
- Remove script directories
- Remove Python extensions
- Remove configuration files
- Clear Nemo cache
- Restart Nemo

### For System-Wide Installation (Debian Package)

```bash
sudo apt-get purge nemo-git-integration
```

Or:

```bash
sudo dpkg --purge nemo-git-integration
```

The `purge` operation ensures complete removal including configuration files.

## Comprehensive Cleanup

If the standard uninstall leaves residual files, use the comprehensive cleanup script:

### Clean User-Local Installation Only

```bash
./uninstall.sh
```

### Clean System-Wide Installation Only

```bash
sudo ./uninstall.sh --system
```

### Clean Both User-Local and System-Wide

```bash
./uninstall.sh --all
```

Note: This requires `sudo` for system-wide cleanup.

## Verification

After uninstalling, verify complete removal:

```bash
./uninstall.sh --verify
```

This script checks:

- System-wide locations (`/usr/share/`, `/etc/xdg/`)
- User-local locations (`~/.local/`, `~/.config/`)
- Running Nemo processes

### Expected Output

If successful:

```txt
✓ All nemo-git-integration files successfully removed!
```

If files remain:

```txt
✗ Found N remaining file(s) or directory(ies).
```

## Troubleshooting

### Git Menu Items Still Appear After Uninstall

**Cause**: Nemo caches action files and doesn't automatically reload.

**Solutions** (try in order):

1. **Clear cache and restart Nemo:**

   ```bash
   rm -rf ~/.cache/nemo
   nemo -q
   sleep 2
   nemo &
   ```

2. **Log out and log back in:**
   This ensures all Nemo processes are terminated and caches are cleared.

3. **Reboot the system:**
   If the above doesn't work, a full reboot ensures complete cleanup.

### Permission Denied Errors

**Cause**: Trying to remove system files without root privileges.

**Solution**:

```bash
sudo ./uninstall.sh --all --system
```

### Nemo Won't Restart

**Cause**: Display environment not available or Nemo already running.

**Solution**:

```bash
# Kill all Nemo processes
killall nemo
# Wait a moment
sleep 2
# Restart Nemo
DISPLAY=:0 nemo &
```

### Files Still Present After Cleanup

**Cause**: Files installed in non-standard locations or by other tools.

**Solution**: See [Manual Cleanup](#manual-cleanup) section.

## Manual Cleanup

If automated scripts don't remove everything, manually check and remove files:

### Linux

```bash
# Remove action files
rm -f ~/.local/share/nemo/actions/git_*.nemo_action

# Remove scripts
rm -rf ~/.local/share/nemo/scripts

# Remove Python extension
rm -f ~/.local/share/nemo-python/extensions/nemo_git_status.py
rm -rf ~/.local/share/nemo-python/extensions/__pycache__

# Remove configuration
rm -f ~/.config/nemo/actions/actions-tree.json

# Clear Nemo cache
rm -rf ~/.cache/nemo
```

### Windows

```powershell
# Remove registry entries (current user)
powershell -ExecutionPolicy Bypass -File windows\uninstall.ps1

# For system-wide install (requires admin)
powershell -ExecutionPolicy Bypass -File windows\uninstall.ps1 -SystemWide
```

## Forcing Nemo to Reload

Nemo caches configuration and action files. To force a complete reload:

### Method 1: Restart Nemo (Quickest)

```bash
nemo -q          # Quit Nemo
sleep 2          # Wait for complete shutdown
nemo &           # Restart in background
```

### Method 2: Clear Cache and Restart

```bash
rm -rf ~/.cache/nemo    # Remove cache
nemo -q                 # Quit Nemo
sleep 2                 # Wait
nemo &                  # Restart
```

### Method 3: Log Out and Log Back In

This is the most thorough method:

1. Save all work
2. Log out of your session
3. Log back in
4. Nemo will start fresh with no cached data

### Method 4: Reboot (Most Thorough)

For complete certainty:

```bash
sudo reboot
```

### Method 5: Using Desktop Environment Tools

If using Cinnamon:

1. Open System Settings
2. Go to "Extensions" or "Nemo Settings"
3. Disable/Enable or restart Nemo from there

## Validation Checklist for Maintainers

Use this checklist to confirm complete removal:

- [ ] Run `./uninstall.sh --verify` - all checks pass
- [ ] Right-click a folder in Nemo - no Git menu items appear
- [ ] Check `~/.local/share/nemo/actions/` - no `git*.nemo_action` files
- [ ] Check `/usr/share/nemo/actions/` - no `git*.nemo_action` files
- [ ] Check `~/.cache/nemo/` - directory doesn't exist or is empty
- [ ] No `nemo_git_status.py` in `~/.local/share/nemo-python/extensions/`
- [ ] No `nemo_git_status.py` in `/usr/share/nemo-python/extensions/`
- [ ] Nemo restarts without errors
- [ ] No nemo-git-integration package in `dpkg -l | grep nemo-git`

## Advanced: Infrastructure-as-Code Testing

For automated testing in CI/CD:

```bash
#!/bin/bash
# Test complete uninstall

# Install the package
./install.sh

# Verify installation
test -f ~/.local/share/nemo/actions/git01a-init.nemo_action

# Uninstall
./uninstall.sh

# Verify removal
./uninstall.sh --verify
EXIT_CODE=$?

# Exit with verification result
exit $EXIT_CODE
```

## File Locations Reference

### Linux (Nemo)

| Type | Location |
| ---- | -------- |
| Action files | `~/.local/share/nemo/actions/*.nemo_action` |
| Shell scripts | `~/.local/share/nemo/scripts/*.sh` |
| Python extension | `~/.local/share/nemo-python/extensions/nemo_git_status.py` |
| Configuration | `~/.config/nemo/actions/actions-tree.json` |
| Icons | `~/.local/share/icons/*.png` |
| Cache | `~/.cache/nemo/` |

### Linux (System-Wide)

| Type | Location |
| ---- | -------- |
| Action files | `/usr/share/nemo/actions/*.nemo_action` |
| Shell scripts | `/usr/share/nemo-git-integration/scripts/*.sh` |
| Python extension | `/usr/share/nemo-python/extensions/nemo_git_status.py` |
| Configuration | `/etc/xdg/nemo/actions/actions-tree.json` |
| Icons | `/usr/share/icons/hicolor/scalable/apps/*.png` |

### Windows (File Explorer)

| Type | Location |
| ---- | -------- |
| PowerShell scripts | `windows/scripts/*.ps1` (from repo) |
| Module | `windows/lib/git-helpers.psm1` (from repo) |
| Registry (current user) | `HKCU\Software\Classes\*\shell\git_*` (files) |
| Registry (current user) | `HKCU\Software\Classes\Directory\shell\git_*` (folders) |
| Registry (current user) | `HKCU\Software\Classes\Directory\Background\shell\git_*` (empty space) |

## Getting Help

If you continue to experience issues after following this guide:

1. Check the [GitHub Issues](https://github.com/wilsonify/nemo-git-integration/issues)
2. Run `./uninstall.sh --verify` and include output in your issue report
3. Provide Nemo version: `nemo --version`
4. Provide OS information: `lsb_release -a`

## See Also

- [README.md](../README.md) - Installation and usage
- [debian/postrm](../debian/postrm) - Debian package removal script
- [uninstall.sh](../uninstall.sh) - Uninstall script (supports --system, --all, --verify flags)
