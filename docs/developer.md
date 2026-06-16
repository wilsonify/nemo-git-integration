---
layout: default
title: Developer Guide
nav_order: 4
has_children: true
---

# Developer Guide

This project provides Git context menu integration for **Nemo** (Linux) and **Windows File Explorer**.

This guide is for developers who want to understand, modify, and test the code.

---

## 1. Project Structure

```txt
.
├── actions/               # .nemo_action files (Linux) - one per Git operation
├── scripts/               # Shell scripts (Linux) - zenity-based Git dialogs
├── windows/               # Windows implementation
│   ├── scripts/           # PowerShell scripts - one per Git operation
│   ├── lib/               # PowerShell module (git-helpers.psm1)
│   ├── install.ps1        # Windows installer (generates .reg + reg import)
│   └── uninstall.ps1      # Windows uninstaller (removes registry keys)
├── config/                # Nemo action tree config
├── icons/                 # PNG icons for context menus
├── nemo-python/           # Python Nemo extension (status columns)
│   └── extensions/        # nemo_git_status.py
├── tests/                 # BATS tests (Linux) and Python tests
├── docs/                  # Jekyll documentation site
├── makefile               # Linux install/uninstall/test targets
├── install.sh             # Linux user-local install script
├── uninstall.sh           # Linux uninstall script
├── LICENSE
└── README.md
```

## 2. Development Quick Start

### Linux

```bash
git clone https://github.com/wilsonify/nemo-git-integration.git
cd nemo-git-integration
sudo apt-get install -y git zenity nemo-python bats
make install
export PYTHONPATH=$PWD/extensions
make test-all
```

### Windows

```powershell
git clone https://github.com/wilsonify/nemo-git-integration.git
cd nemo-git-integration
# Install context menu entries
powershell -ExecutionPolicy Bypass -File windows\install.ps1
# Test - right-click a file/folder to see Git operations
# Uninstall
powershell -ExecutionPolicy Bypass -File windows\uninstall.ps1
```

## 3. How It Works

### Linux (Nemo Actions)

Each `.nemo_action` file in `actions/` defines a context menu entry that runs the corresponding shell script in `scripts/`. The `.nemo_action` files use placeholders (%P for directory, %F for selected files) and `Selection` filters (`d` for directories, `f` for files, `s` for single, `m` for multiple).

Shell scripts use **Zenity** for dialogs (input boxes, confirmation, file selection).

### Windows (Registry + PowerShell)

The `install.ps1` generates a `.reg` file and imports it via `reg import`, creating Explorer context menu entries under:
- `*\shell\git_*` - appears when right-clicking files
- `Directory\shell\git_*` - appears when right-clicking folders
- `Directory\Background\shell\git_*` - appears when right-clicking empty space

Each entry runs a PowerShell script in `windows/scripts/` that uses `System.Windows.Forms` for native Windows dialogs.

## 4. Adding a New Operation

### Linux

1. Create `scripts/<name>.sh` with a Zenity dialog
2. Create `actions/<name>.nemo_action` with the appropriate `Selection` and `Exec` line
3. Add a test in `tests/`
4. Run `make install && make test`

### Windows

1. Create `windows/scripts/<name>.ps1` with WinForms dialogs
2. Add the entry to `windows/install.ps1` menu definition array
3. Add the key path to `windows/uninstall.ps1` keys list
4. Run `windows\install.ps1 && windows\uninstall.ps1` to test

## 5. Script Details

### Linux Shell Scripts

- Location: `scripts/*.sh`
- Dependencies: `git`, `zenity`, standard Unix tools
- First argument: directory path (%P), subsequent: selected files (%F)
- Use `zenity --entry` for input, `zenity --question` for confirmations, `zenity --error` for errors
- Test with a mock `zenity` script in `$PATH`

### Windows PowerShell Scripts

- Location: `windows/scripts/*.ps1`
- Dependencies: `git`, PowerShell 5.1+
- First argument: directory path (%V for background, %1 for folder/file), second: selected items (%*)
- Shared module: `windows/lib/git-helpers.psm1` provides `Show-GuiInput`, `Show-GuiList`, `Show-GuiYesNo`, `Show-GuiError`, `Get-GitDirectory`, `Test-GitRepo`, `Get-ShortFolderName`
- Tests: use Pester (see `tests/windows/`)

## 6. Testing

```bash
make test-all                # Shell + Python
make test                    # Shell (BATS)
make test-python             # All Python tests
```

Windows tests use Pester (run from repo root):

```powershell
Invoke-Pester -Path tests/
```

## 7. Debugging

### Linux

```bash
NEMO_DEBUG=Actions,Window nemo --debug
export ZENITY_LOG=~/zenity_debug.log
```

### Windows

```powershell
# Run a script directly to see output
powershell -NoProfile -ExecutionPolicy Bypass -File windows\scripts\status.ps1 "C:\path\to\repo"
# Check registry entries
Get-ChildItem "HKCU:\Software\Classes\Directory\Background\shell\" | Where-Object { $_.PSChildName -like 'git_*' }
```

## 8. Action Syntax Reference (Nemo)

| Placeholder | Meaning |
|-------------|---------|
| `%P` | Full path to the containing directory |
| `%F` | Full path to the selected file(s) |
| `%N` | Filename without path |

| Selection Filter | Meaning |
|------------------|---------|
| `s` | Single selection only |
| `m` | Multiple selection allowed |
| `a` | Any selection (one or more) |
| `f` | Files selected |
| `d` | Directories selected |

Script arguments mapping: `$1` = %P (directory), `$@` = %F (selected files).

## 9. Contributing

1. Open an Issue to discuss proposed changes.
2. Fork the repository.
3. Create a feature branch.
4. Implement and test your changes.
5. Commit and push your branch.
6. Submit a Pull Request.

## More Resources

- [Building & Installation](developer/building.md)
- [GPG Signing](developer/gpg-signing.md)
- [Maintainer Validation](developer/maintainer-validation.md)
- [Public Key](developer/public-key.asc)
