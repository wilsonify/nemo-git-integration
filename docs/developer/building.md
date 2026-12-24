---
layout: default
title: Building and Installing
parent: Developer Guide
nav_order: 1
---

# Building and Installing

This document explains how to install the Nemo Git Integration for a user or
build the Debian package.

## User Installation (Recommended, No Root)

Requirements: `git`, `zenity`, and `python3`. `nemo-python` is optional for the
status columns and only produces a warning when missing.

### Inspect, then run

```bash
curl -fsSLO https://raw.githubusercontent.com/wilsonify/nemo-git-integration/main/install.sh
less install.sh
bash install.sh
```

### Trusted one-liner

```bash
curl -fsSL https://raw.githubusercontent.com/wilsonify/nemo-git-integration/main/install.sh | bash
```

Piped installs download the source archive into a fresh temp folder, check
archive paths and expected files, and install. Release tags verify the archive
with `SHA256SUMS`:

```bash
curl -fsSL https://raw.githubusercontent.com/wilsonify/nemo-git-integration/main/install.sh | bash -s -- --ref v1.1.0
```

### From a source checkout

```bash
git clone https://github.com/wilsonify/nemo-git-integration.git
cd nemo-git-integration
make            # same as make install
```

### Installer options

| Option | Effect |
| ------ | ------ |
| `--dry-run`, `-n` | List planned changes; write nothing |
| `--verify` | Check manifest files, `Exec` targets, layout, Nemo version, `nemo-python` |
| `--restart` | Restart Nemo after install (default: print a hint) |
| `--ref REF` | Release tag to download instead of `main` from GitHub Releases, verified with `SHA256SUMS` |
| `--sha256 HEX` | Expected SHA-256 for the downloaded branch archive |
| `--version` | Print installer version from `debian/changelog` |
| `--help`, `-h` | Show help |

Installer details:

- Lock: `~/.cache/nemo-git-integration.lock` (`mkdir` lock).
- Scripts: `~/.local/share/nemo-git-integration/` (shared library in `lib/`,
  layout template `actions-tree.json`).
- Actions: `~/.local/share/nemo/actions/` (18 files, `__HOME__` expanded with `sed`).
- Extension: `~/.local/share/nemo-python/extensions/nemo_git_status.py`.
- Layout: merged into `~/.config/nemo/actions-tree.json` via `lib/actions_tree.py`.
- Manifest: `~/.local/share/nemo-git-integration/manifest.txt`.
- Migration: removes `~/.local/share/nemo/nemo-git-integration`, the legacy
  wrong-path `~/.config/nemo/actions/actions-tree.json` (only when it contains
  this project's IDs), legacy actions, and legacy icons.
- Malformed layout JSON: refused before any change, left untouched.
- `--restart` only restarts Nemo when `DISPLAY` is set and Nemo is running.

Restart Nemo once after installing: `nemo -q; nemo &`.

## Debian Package

Build dependencies:

```bash
make dev-deps
# or: sudo apt-get install -y dpkg-dev debhelper devscripts fakeroot lintian
make deb
sudo dpkg -i ../nemo-git-integration_*_all.deb
sudo apt-get install -f
```

Runtime dependencies (`debian/control`): `nemo (>= 3.0)`, `git`, `zenity`,
`python3`, coreutils, sed, findutils. Recommended: `nemo-python`.
`jq` is not used. Grouped submenus require Nemo 6.2+; the package still works
flat on older Nemo.

Package contents:

| Location | Contents |
| -------- | -------- |
| `/usr/share/nemo/actions/` | Action files (all 18, including `git04d-unbranch.nemo_action`) |
| `/usr/share/nemo-git-integration/` | Scripts, `lib/` (including `actions_tree.py`), `actions-tree.json` template |
| `/usr/share/nemo-python/extensions/` | `nemo_git_status.py` |

No `/etc/xdg/nemo/actions/actions-tree.json` and no icons are installed.

## Build Commands

| Command | Description |
| ------- | ----------- |
| `make` / `make install` | Install user-local |
| `make uninstall` | Remove user-local installation |
| `make test` | Run Bats tests |
| `make test-python` | Run pytest suite |
| `make test-all` | Run both |
| `make deb` | Build unsigned .deb |
| `make deb-signed` | Build signed .deb |
| `make deb-install` | Build and install .deb |
| `make deb-remove` | Remove installed package |
| `make lint-deb` | Run lintian |
| `make clean-deb` | Clean build artifacts |
| `make release` | Tests, deb, lintian |

## Release Artifacts

On a `v*` tag, CI builds the `.deb`, creates
`nemo-git-integration-<tag>-src.tar.gz` with `git archive`, writes `SHA256SUMS`
for both artifacts, signs them with GPG, and uploads the `.deb`, `.tar.gz`,
`SHA256SUMS`, `.asc`, and `SHA256SUMS.gpg` to the release. Tagged installs use
the source archive and `SHA256SUMS`.

## Uninstalling

```bash
./uninstall.sh                # user-local
./uninstall.sh --verify       # check removal
sudo ./uninstall.sh --system  # system-wide
sudo ./uninstall.sh --all     # both
```

Piped uninstall:

```bash
curl -fsSL https://raw.githubusercontent.com/wilsonify/nemo-git-integration/main/uninstall.sh | bash
```

Package removal: `sudo apt-get purge nemo-git-integration`. The `postrm` script
removes only this project's system files and the legacy system layout when it
belongs to this project. It never clears `~/.cache/nemo` and does not restart Nemo.

## Troubleshooting

- Restart Nemo after install: `nemo -q; nemo &`
- Check an install: `./install.sh --verify`
- Check layout directly:
  `python3 nemo-git-integration/lib/actions_tree.py verify --layout ~/.config/nemo/actions-tree.json --template nemo/actions-tree.json --actions-dir nemo/actions`
- Search for old paths: there should be no `~/.config/nemo/actions/actions-tree.json`
  and no actions pointing to `~/.local/share/nemo/nemo-git-integration`.
