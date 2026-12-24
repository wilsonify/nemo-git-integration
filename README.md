nemo-git-integration
=====

Integrate Git directly into the Nemo file explorer with one tidy **Git** submenu.

Run common Git operations without opening a terminal or IDE. Grouped submenus need
**Nemo 6.2 or newer**. Tested primarily on Linux Mint Debian Edition.

User Installation (No Root)
----------------------------

Requirements: `git`, `zenity`, and `python3`. Install them if needed:

```bash
sudo apt install -y git zenity python3
```

`nemo-python` is optional; it adds the Git status columns. The installer warns
when it is missing. `jq` is not required.

### Inspect, then run (recommended)

```bash
curl -fsSLO https://raw.githubusercontent.com/wilsonify/nemo-git-integration/main/install.sh
less install.sh
bash install.sh
```

### Trusted one-liner

```bash
curl -fsSL https://raw.githubusercontent.com/wilsonify/nemo-git-integration/main/install.sh | bash
```

The installer downloads the source archive to a temporary folder, checks the
expected files, merges the Git submenu into `~/.config/nemo/actions-tree.json`
(keeping your other entries and making a timestamped backup), and writes an
install manifest. Re-running it is safe and creates no duplicates.

Release tags verify the source archive with `SHA256SUMS`:

```bash
curl -fsSL https://raw.githubusercontent.com/wilsonify/nemo-git-integration/main/install.sh | bash -s -- --ref v1.1.0
```

Useful flags:

```bash
./install.sh --dry-run    # list planned changes, change nothing
./install.sh --verify     # check files, Exec targets, layout, and Nemo version
./install.sh --restart    # restart Nemo after installing (opt-in)
./install.sh --help
```

Restart Nemo once after installing to load the Git Status columns:

```bash
nemo -q; nemo &
```

For a source checkout, use `make` or `make install`.

Uninstall
---------

```bash
curl -fsSL https://raw.githubusercontent.com/wilsonify/nemo-git-integration/main/uninstall.sh | bash
```

Or from a checkout: `./uninstall.sh`, then `./uninstall.sh --verify`.
Uninstall removes only this project's files, layout entries, and
`~/.cache/nemo_git_*` state. It keeps your other actions and `~/.cache/nemo`.
See [UNINSTALL](docs/user/uninstall.md).

Debian Package
--------------

```bash
wget https://github.com/wilsonify/nemo-git-integration/releases/latest/download/nemo-git-integration_1.0.0-1_all.deb
sudo dpkg -i nemo-git-integration_*_all.deb
sudo apt-get install -f
```

Build from source: `make dev-deps`, `make deb`, `make deb-install`.
The per-user installer is the main recommended method.

Menu
----

Right-click a folder, a file, or empty space in Nemo and open **Git**:

- **Status**, **Log**, **Pull**, **Push**, **Add to Git**, **Commit…**, **Branch…**
- **Changes** ▸ Discard Changes…, Unstage Selected, Undo Last Commit…
- **Repository** ▸ Initialize Repository…, Clone Repository…, Remove Git Metadata…, Delete Repository Folder…
- **Advanced** ▸ Fetch…, Undo Last Pull, Undo Last Push…, Undo Branch Switch

Actions appear only when they apply: repository actions need a repository,
Initialize/Clone need a folder outside a repository, Pull/Push need an upstream
or remote, and undo actions need their saved state. Empty submenus hide.
Destructive actions always ask for confirmation and show the full repository path.

[Documentation](https://wilsonify.github.io/nemo-git-integration/)

- [User Guide](docs/user.md)
- [Uninstall Guide](docs/user/uninstall.md)
- [Admin Guide](docs/admin.md)
- [Developer Guide](docs/developer.md)
- [Building and Installing](docs/developer/building.md)

How to Contribute
-----------------

[Developer Documentation](https://wilsonify.github.io/nemo-git-integration/developer.html)
