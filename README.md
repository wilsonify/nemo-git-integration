nemo-git-integration
====================

Integrate Git directly into your file manager via context menus.

Supports **Nemo** (Linux/Cinnamon) and **Windows File Explorer**.

Perform common Git operations without opening a terminal or IDE. Right-click a file, folder, or empty space to access 17 Git actions.

---

## Quick Start

### Linux (Nemo)

```bash
git clone https://github.com/wilsonify/nemo-git-integration.git
cd nemo-git-integration
make install
# Restart Nemo
nemo -q && nemo &
```

Right-click a folder or empty space in Nemo to see Git operations.

### Windows (File Explorer)

```powershell
git clone https://github.com/wilsonify/nemo-git-integration.git
cd nemo-git-integration
powershell -ExecutionPolicy Bypass -File windows\install.ps1
```

Right-click a file, folder, or empty space in File Explorer to see Git operations. Entries appear immediately — no restart needed.

---

## Documentation

Full documentation is in the [docs](docs/) directory (Jekyll site):

- [Index / Home](docs/index.md) — Cross-platform overview
- [User Guide](docs/user.md) — Installation and usage from the file explorer
- [Administrator Guide](docs/admin.md) — System setup and configuration
- [Developer Guide](docs/developer.md) — Project structure, adding operations, testing
- [Uninstall Guide](docs/user/uninstall.md) — Complete removal instructions

---

## Available Operations

Each operation is available on the right-click target that makes sense:

| Operation | Empty Space | Folder | File | What it does |
|-----------|:-----------:|:------:|:----:|-------------|
| Init | yes | yes | | Create a new Git repository |
| Clone | yes | yes | | Clone a remote repository |
| Branch | | yes | | Create or switch branches |
| Status | yes | yes | | View working tree state |
| Log | yes | yes | | View commit history |
| Fetch | yes | yes | | Fetch from remote |
| Pull | yes | yes | | Pull with rebase |
| Add | | yes | yes | Stage files |
| Commit | | yes | yes | Commit staged files |
| Push | yes | yes | | Push to remote |
| Reset | | yes | yes | Discard local changes |
| Uninit | yes | yes | | Remove .git directory |
| Unclone | | yes | | Delete cloned repo |
| Unpull | yes | yes | | Undo a pull |
| Unstage | | yes | yes | Unstage files |
| Uncommit | | yes | yes | Undo last commit |
| Unpush | yes | yes | | Undo last push |

---

## Requirements

### Linux
- Debian-based system (tested on Linux Mint)
- Cinnamon desktop / Nemo file manager
- Git, Python 3.6+, Zenity

### Windows
- Windows 10 or later
- [Git for Windows](https://git-scm.com)
- PowerShell 5.1+

---

## License

MIT License
