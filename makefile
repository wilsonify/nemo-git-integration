# Makefile
# Nemo Git Integration Build System

VERSION := $(shell head -1 debian/changelog | grep -oP '\(\K[^)]+' | cut -d- -f1)
PACKAGE_NAME := nemo-git-integration
DEB_FILE := $(PACKAGE_NAME)_$(VERSION)_all.deb

# =============================================================================
# User Installation (local, per-user)
# =============================================================================

all: uninstall install

install:
	@echo "Installing nemo-git-integration..."
	@./install.sh || { echo "Installation failed"; exit 1; }

uninstall:
	@echo "Uninstalling nemo-git-integration..."
	@./uninstall.sh || { echo "Uninstallation failed"; exit 1; }

# =============================================================================
# Development Setup
# =============================================================================

dev:
	python -m pip install --upgrade pip pytest

dev-deps:
	sudo apt-get update
	sudo apt-get install -y dpkg-dev debhelper devscripts fakeroot lintian bats

# =============================================================================
# Testing
# =============================================================================

test:
	@echo "Running shell script tests..."
	bats tests/*.sh

test-python:
	@echo "Running Python tests..."
	@./run_python_tests.py all

test-all: test test-python

# =============================================================================
# Debian Package Building
# =============================================================================

.PHONY: deb
deb: clean-deb
	dpkg-buildpackage -us -uc -b
	@echo "Package built: ../$(DEB_FILE)"

.PHONY: deb-install
deb-install: deb
	sudo dpkg -i ../$(DEB_FILE) || sudo apt-get install -f -y

.PHONY: deb-remove
deb-remove:
	sudo dpkg -r $(PACKAGE_NAME)

.PHONY: deb-purge
deb-purge:
	sudo dpkg -P $(PACKAGE_NAME)

# =============================================================================
# Cleaning
# =============================================================================

.PHONY: clean
clean: clean-deb
	rm -rf __pycache__ .pytest_cache
	find . -name '*.pyc' -delete
	find . -name '__pycache__' -type d -exec rm -rf {} + 2>/dev/null || true

.PHONY: clean-deb
clean-deb:
	rm -rf debian/.debhelper debian/nemo-git-integration debian/debhelper-build-stamp
	rm -f debian/files debian/*.substvars debian/*.debhelper.log
	rm -f ../$(PACKAGE_NAME)_*.deb ../$(PACKAGE_NAME)_*.changes ../$(PACKAGE_NAME)_*.buildinfo
	dh_clean 2>/dev/null || true

# =============================================================================
# Help
# =============================================================================

.PHONY: help
help:
	@echo "Nemo Git Integration - Build System"
	@echo ""
	@echo "User Installation:"
	@echo "  make install       - Install locally for current user"
	@echo "  make uninstall     - Remove local installation"
	@echo ""
	@echo "Debian Package:"
	@echo "  make deb           - Build unsigned .deb package"
	@echo "  make deb-install   - Build and install .deb package"
	@echo "  make deb-remove    - Remove installed .deb package"
	@echo "  make deb-purge     - Purge installed .deb package"
	@echo ""
	@echo "Development:"
	@echo "  make dev           - Setup Python dev environment"
	@echo "  make dev-deps      - Install Debian build dependencies"
	@echo ""
	@echo "Testing:"
	@echo "  make test          - Run shell script tests (bats)"
	@echo "  make test-python   - Run all Python tests"
	@echo "  make test-all      - Run all tests"
	@echo ""
	@echo "Cleaning:"
	@echo "  make clean         - Clean all build artifacts"
	@echo "  make clean-deb     - Clean Debian build artifacts"

.PHONY: all install uninstall dev dev-deps test test-python test-all help clean clean-deb deb deb-install deb-remove deb-purge
