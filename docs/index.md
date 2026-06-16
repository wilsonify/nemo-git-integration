---
layout: home
title: Home
nav_order: 1
---

# Git Integration

Integrate Git directly into your file manager via context menus.

Supports **Nemo** (Linux/Cinnamon) and **Windows File Explorer**.

Perform common Git operations without opening a terminal or IDE.

![right-click menu](Screenshot%20from%202025-10-14%2015-15-14.png)

## Quick Start

### Linux (Nemo)

```bash
git clone https://github.com/wilsonify/nemo-git-integration.git
cd nemo-git-integration
make install
```

Right-click a folder or empty space in Nemo to access Git operations.

### Windows (File Explorer)

```powershell
git clone https://github.com/wilsonify/nemo-git-integration.git
cd nemo-git-integration
powershell -ExecutionPolicy Bypass -File windows\install.ps1
```

Right-click a folder, file, or empty space in File Explorer to access Git operations.

## Features

- **17 Git operations** from the right-click menu — Init, Clone, Branch, Status, Log, Fetch, Pull, Add, Commit, Push, Reset, Uninit, Unclone, Unpull, Unstage, Uncommit, Unpush
- **Context-aware targets** — operations appear only on the right-click target that makes sense (background, folder, or file)
- **Git status columns** in Nemo list view (Linux)
- **Security-hardened** command execution
- **Cross-platform** — Linux (Nemo) and Windows (File Explorer)

## Documentation

- [User Guide]({% link user.md %}) — Install and use from the file explorer
- [Administrator Guide]({% link admin.md %}) — System setup and configuration
- [Developer Guide]({% link developer.md %}) — Development and contributing
  - [Building & Installation (Linux)]({% link developer/building.md %})
  - [GPG Signing]({% link developer/gpg-signing.md %})
  - [Maintainer Validation]({% link developer/maintainer-validation.md %})
- [Uninstall Guide]({% link user/uninstall.md %}) — Complete uninstallation

## Requirements

### Linux
- Debian-based system (tested on Linux Mint)
- Cinnamon desktop / Nemo file manager
- Git 2.0+, Python 3.6+, Zenity

### Windows
- Windows 10 or later
- [Git for Windows](https://git-scm.com)
- PowerShell 5.1+

## License

MIT License — see [LICENSE](../LICENSE) file for details.
