---
layout: home
title: Home
nav_order: 1
---

# Nemo Git Integration

Integrate Git directly into the Nemo file explorer with one tidy **Git** submenu.

Perform common Git operations without opening a terminal or IDE.

Tested primarily on Linux Mint Debian Edition. Grouped submenus need Nemo 6.2 or newer.

![right-click menu](Screenshot%20from%202025-10-14%2015-15-14.png)

## Get Started

### Install for the current user (recommended, no root)

```bash
sudo apt install -y git zenity python3
curl -fsSLO https://raw.githubusercontent.com/wilsonify/nemo-git-integration/main/install.sh
less install.sh
bash install.sh
```

Or the trusted one-liner:

```bash
curl -fsSL https://raw.githubusercontent.com/wilsonify/nemo-git-integration/main/install.sh | bash
```

Then restart Nemo once: `nemo -q; nemo &`.

From a source checkout:

```bash
git clone https://github.com/wilsonify/nemo-git-integration.git
cd nemo-git-integration
make install
```

## Features

- One top-level **Git** submenu with daily actions first
- Context-aware visibility (repository, remote, upstream, saved undo state)
- Safe destructive actions with full-path confirmations
- Git status columns in list view (needs `nemo-python`)
- Layout merge keeps your existing Nemo actions and layout entries
- Install manifest, `--verify`, `--dry-run`, and timestamped layout backups
- Managed uninstall that keeps `~/.cache/nemo` and other actions

## Documentation

- [User Guide]({% link user.md %}) - Installation and usage
- [Administrator Guide]({% link admin.md %}) - System administration
- [Developer Guide]({% link developer.md %}) - Development and contributing
  - [Building & Installation]({% link developer/building.md %}) - Build and test suite
  - [GPG Signing]({% link developer/gpg-signing.md %}) - GPG signing process
  - [Maintainer Validation]({% link developer/maintainer-validation.md %}) - Maintainer validation
- [Uninstall Guide]({% link user/uninstall.md %}) - Complete uninstallation instructions

## Requirements

- Linux Mint or Debian-based system
- Cinnamon desktop environment
- Nemo 6.2+ for grouped submenus (older Nemo shows a flat menu)
- Git 2.0+
- `zenity`
- Python 3 (used by the layout helper)
- `nemo-python` for the status columns (optional, installer warns if missing)

## License

MIT License - see [LICENSE](../LICENSE) file for details.
