#!/usr/bin/env python3
"""Manage the Nemo Git Integration submenu in Nemo's actions-tree.json.

Uses only the Python standard library. The layout file is Nemo's user file at
~/.config/nemo/actions-tree.json. Existing user entries are always preserved.
"""

import argparse
import json
import os
import shutil
import stat
import sys
import tempfile
import time
from pathlib import Path

SUBMENU_UUID = "nemo-git-integration-git"
SUBMENU_PREFIX = "nemo-git-integration-"
ACTION_SUFFIX = ".nemo_action"


class LayoutError(Exception):
    """Invalid layout or template content."""


def allowed_base_dirs():
    """Return the directories where layout operations are permitted.

    Only Nemo's configuration and install directories, the install root of
    this helper, and the system temporary directory (used by tests and
    sandboxed installs) are allowed.
    """
    install_root = Path(__file__).resolve().parent.parent
    home = Path.home()
    candidates = [
        home / ".config" / "nemo",
        home / ".local" / "share" / "nemo-git-integration",
        home / ".local" / "share" / "nemo",
        install_root,
        install_root.parent / "nemo",
        Path(tempfile.gettempdir()),
    ]
    sudo_user = os.environ.get("SUDO_USER")
    if os.name == "posix" and sudo_user:
        try:
            import pwd

            candidates.append(Path(pwd.getpwnam(sudo_user).pw_dir) / ".config" / "nemo")
        except (ImportError, KeyError):
            pass
    bases = []
    for candidate in candidates:
        resolved = os.path.realpath(candidate)
        if resolved and resolved not in bases:
            bases.append(resolved)
    return tuple(bases)


def safe_path(raw_path):
    """Canonicalize a path and require it inside an allowed directory."""
    resolved = os.path.realpath(os.fspath(raw_path))
    for base_dir in allowed_base_dirs():
        if resolved == base_dir or resolved.startswith(base_dir + os.sep):
            return Path(resolved)
    raise LayoutError(f"Path is outside the allowed directories: {raw_path}")


def load_json_file(path, missing_ok=True):
    path = safe_path(path)
    if not path.exists():
        if missing_ok:
            return None
        raise LayoutError(f"Layout file not found: {path}")
    try:
        with path.open("r", encoding="utf-8") as handle:
            data = json.load(handle)
    except json.JSONDecodeError as exc:
        raise LayoutError(f"Malformed JSON in {path}: {exc}") from exc
    except OSError as exc:
        raise LayoutError(f"Cannot read {path}: {exc}") from exc
    if not isinstance(data, dict) or not isinstance(data.get("toplevel"), list):
        raise LayoutError(f"Invalid layout in {path}: missing 'toplevel' list")
    return data


def action_base(uuid):
    name = str(uuid)
    if name.endswith(ACTION_SUFFIX):
        name = name[: -len(ACTION_SUFFIX)]
    if name.endswith("@untracked"):
        name = name[: -len("@untracked")]
    return name


def validate_template(template, actions_dir=None):
    if actions_dir is not None:
        actions_dir = safe_path(actions_dir)
    if not isinstance(template, dict) or not isinstance(template.get("toplevel"), list):
        raise LayoutError("Template must contain a 'toplevel' list")
    action_uuids = []
    submenu_uuids = []

    def check_node(node, depth):
        if not isinstance(node, dict):
            raise LayoutError("Template node must be an object")
        uuid = node.get("uuid")
        node_type = node.get("type")
        if not isinstance(uuid, str) or not uuid:
            raise LayoutError("Template node is missing 'uuid'")
        if node_type not in ("action", "submenu", "separator"):
            raise LayoutError(f"Template node '{uuid}' has invalid type")
        if node_type == "action":
            if not uuid.endswith(ACTION_SUFFIX):
                raise LayoutError(f"Action UUID must end with {ACTION_SUFFIX}: {uuid}")
            if "/" in uuid or "\\" in uuid or uuid in (".", ".."):
                raise LayoutError(f"Action UUID must be a file name: {uuid}")
            action_uuids.append(uuid)
            if actions_dir is not None and not (Path(actions_dir) / uuid).is_file():
                raise LayoutError(f"Action file not found: {Path(actions_dir) / uuid}")
        elif node_type == "submenu":
            if not uuid.startswith(SUBMENU_PREFIX):
                raise LayoutError(f"Submenu UUID must start with {SUBMENU_PREFIX}: {uuid}")
            submenu_uuids.append(uuid)
            children = node.get("children")
            if not isinstance(children, list) or not children:
                raise LayoutError(f"Submenu '{uuid}' needs a non-empty 'children' list")
            if depth > 3:
                raise LayoutError("Template submenu nesting is too deep")
            if "user-label" in node and not node["user-label"]:
                raise LayoutError(f"Submenu '{uuid}' needs a 'user-label'")
            for child in children:
                check_node(child, depth + 1)

    for node in template["toplevel"]:
        check_node(node, 0)
    if len(set(action_uuids)) != len(action_uuids):
        raise LayoutError("Template lists an action more than once")
    if len(set(submenu_uuids)) != len(submenu_uuids):
        raise LayoutError("Template lists a submenu more than once")
    return action_uuids, submenu_uuids


def clean_tree(nodes, our_bases, our_submenus):
    """Remove our old nodes and references. Returns (new_nodes, changed)."""
    result = []
    changed = False
    for node in nodes:
        if not isinstance(node, dict):
            result.append(node)
            continue
        uuid = node.get("uuid")
        node_type = node.get("type")
        if node_type == "action" and isinstance(uuid, str) and action_base(uuid) in our_bases:
            changed = True
            continue
        if node_type == "submenu":
            if uuid in our_submenus:
                changed = True
                continue
            children = node.get("children")
            if isinstance(children, list):
                new_children, child_changed = clean_tree(children, our_bases, our_submenus)
                if child_changed:
                    changed = True
                    if not new_children:
                        continue
                    node = dict(node)
                    node["children"] = new_children
        result.append(node)
    return result, changed


def serialize(doc):
    return json.dumps(doc, indent=2, ensure_ascii=False) + "\n"


def timestamped_backup(path):
    path = safe_path(path)
    base = f"{path.name}.bak.{time.strftime('%Y%m%d-%H%M%S')}"
    backup = path.with_name(base)
    counter = 1
    while backup.exists():
        backup = path.with_name(f"{base}-{counter}")
        counter += 1
    shutil.copy2(path, backup)
    os.chmod(backup, stat.S_IMODE(os.stat(path).st_mode))
    return backup


def atomic_write(path, data, mode=0o644):
    path = safe_path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp_name = tempfile.mkstemp(prefix=f".{path.name}.", dir=str(path.parent))
    try:
        with os.fdopen(fd, "w", encoding="utf-8", newline="\n") as handle:
            handle.write(data)
        os.chmod(tmp_name, mode)
        os.replace(tmp_name, path)
    except BaseException:
        try:
            os.unlink(tmp_name)
        except OSError:
            pass
        raise


def merge_layout(layout_path, template_path, actions_dir=None, dry_run=False, extra_action_uuids=None):
    layout_path = safe_path(layout_path)
    template_path = safe_path(template_path)
    template = load_json_file(template_path, missing_ok=False)
    action_uuids, submenu_uuids = validate_template(template, actions_dir)
    our_bases = {action_base(uuid) for uuid in action_uuids}
    if extra_action_uuids:
        our_bases |= {action_base(uuid) for uuid in extra_action_uuids}
    our_submenus = set(submenu_uuids) | {SUBMENU_UUID}
    existing = load_json_file(layout_path, missing_ok=True)
    existed = existing is not None
    base_doc = dict(existing) if existed else {"toplevel": []}
    remaining, _ = clean_tree(list(base_doc.get("toplevel", [])), our_bases, our_submenus)
    new_doc = dict(base_doc)
    new_doc["toplevel"] = list(template["toplevel"]) + remaining

    if existed and new_doc == existing:
        return f"unchanged {layout_path}"
    if dry_run:
        return f"would-update {layout_path}"

    mode = 0o644
    if existed:
        mode = stat.S_IMODE(os.stat(layout_path).st_mode)
        timestamped_backup(layout_path)
    atomic_write(layout_path, serialize(new_doc), mode)
    return f"updated {layout_path}"


def remove_layout(layout_path, submenu_uuids, action_uuids, dry_run=False):
    our_bases = {action_base(uuid) for uuid in action_uuids}
    our_submenus = set(submenu_uuids) | {SUBMENU_UUID}
    layout_path = safe_path(layout_path)
    existing = load_json_file(layout_path, missing_ok=True)
    if existing is None:
        return f"missing {layout_path}"
    base_doc = dict(existing)
    remaining, changed = clean_tree(list(base_doc.get("toplevel", [])), our_bases, our_submenus)
    if not changed:
        return f"unchanged {layout_path}"
    if dry_run:
        return f"would-update {layout_path}"
    mode = stat.S_IMODE(os.stat(layout_path).st_mode)
    if not remaining and set(base_doc.keys()) <= {"toplevel"}:
        timestamped_backup(layout_path)
        layout_path.unlink()
        return f"deleted {layout_path}"
    new_doc = dict(base_doc)
    new_doc["toplevel"] = remaining
    timestamped_backup(layout_path)
    atomic_write(layout_path, serialize(new_doc), mode)
    return f"updated {layout_path}"


def verify_layout(layout_path, template_path, actions_dir=None):
    layout_path = safe_path(layout_path)
    template_path = safe_path(template_path)
    template = load_json_file(template_path, missing_ok=False)
    action_uuids, submenu_uuids = validate_template(template, actions_dir)
    existing = load_json_file(layout_path, missing_ok=False)
    errors = []
    seen = set()

    def add(message):
        if message not in seen:
            seen.add(message)
            errors.append(message)

    counts = {}

    def walk(nodes):
        for node in nodes:
            if not isinstance(node, dict):
                continue
            uuid = node.get("uuid")
            node_type = node.get("type", "unknown")
            if isinstance(uuid, str):
                counts[(node_type, uuid)] = counts.get((node_type, uuid), 0) + 1
                if node_type == "action" and "@untracked" in uuid:
                    add(f"Old action ID found in layout: {uuid}")
            children = node.get("children")
            if isinstance(children, list):
                walk(children)

    walk(existing.get("toplevel", []))

    for uuid in action_uuids:
        total = counts.get(("action", uuid), 0) + counts.get(("submenu", uuid), 0)
        if total == 0:
            add(f"Missing action in layout: {uuid}")
        elif counts.get(("action", uuid), 0) > 1:
            add(f"Duplicate action in layout: {uuid}")
        elif counts.get(("action", uuid), 0) == 0:
            add(f"Wrong type for action in layout: {uuid}")
    for uuid in submenu_uuids:
        total = counts.get(("submenu", uuid), 0) + counts.get(("action", uuid), 0)
        if total == 0:
            add(f"Missing submenu in layout: {uuid}")
        elif counts.get(("submenu", uuid), 0) > 1:
            add(f"Duplicate submenu in layout: {uuid}")
        elif counts.get(("submenu", uuid), 0) == 0:
            add(f"Wrong type for submenu in layout: {uuid}")

    def check_node(expected_node, siblings, parent_label):
        uuid = expected_node["uuid"]
        node_type = expected_node["type"]
        matches = [n for n in siblings if isinstance(n, dict) and n.get("uuid") == uuid]
        if not matches:
            if counts.get((node_type, uuid), 0) > 0:
                add(f"{node_type.capitalize()} in wrong place in layout: {uuid} (expected under '{parent_label}')")
            return
        for match in matches:
            if match.get("type") != node_type:
                add(f"Wrong type for {node_type} in layout: {uuid}")
        if len(matches) > 1:
            add(f"Duplicate {node_type} in layout: {uuid}")
        if node_type != "submenu":
            return
        match = matches[0]
        children = match.get("children")
        if not isinstance(children, list):
            children = []
        expected_children = expected_node.get("children", [])
        expected_ids = [child["uuid"] for child in expected_children]
        for child in expected_children:
            check_node(child, children, uuid)
        actual_ids = [child.get("uuid") for child in children if isinstance(child, dict)]
        for child in children:
            if isinstance(child, dict) and child.get("uuid") not in expected_ids:
                add(f"Unexpected entry in layout under '{uuid}': {child.get('uuid')}")
        if sorted(actual_ids) == sorted(expected_ids) and len(actual_ids) == len(expected_ids) and actual_ids != expected_ids:
            add(f"Layout order differs under '{uuid}'")

    for top_level_expected in template["toplevel"]:
        check_node(top_level_expected, existing.get("toplevel", []), "top level")
    return errors


def build_parser():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)

    merge = sub.add_parser("merge", help="Merge the Git submenu into a layout")
    merge.add_argument("--layout", required=True)
    merge.add_argument("--template", required=True)
    merge.add_argument("--actions-dir")
    merge.add_argument("--extra-action-uuid", action="append", default=[])
    merge.add_argument("--dry-run", action="store_true")

    remove = sub.add_parser("remove", help="Remove the Git submenu from a layout")
    remove.add_argument("--layout", required=True)
    remove.add_argument("--submenu-uuid", action="append", default=[])
    remove.add_argument("--action-uuid", action="append", default=[])
    remove.add_argument("--dry-run", action="store_true")

    verify = sub.add_parser("verify", help="Verify the Git submenu in a layout")
    verify.add_argument("--layout", required=True)
    verify.add_argument("--template", required=True)
    verify.add_argument("--actions-dir")
    return parser


def main(argv=None):
    args = build_parser().parse_args(argv)
    try:
        if args.command == "merge":
            print(merge_layout(args.layout, args.template, args.actions_dir, args.dry_run, args.extra_action_uuid))
        elif args.command == "remove":
            if not args.action_uuid:
                raise LayoutError("At least one --action-uuid is required")
            print(remove_layout(args.layout, args.submenu_uuid, args.action_uuid, args.dry_run))
        elif args.command == "verify":
            errors = verify_layout(args.layout, args.template, args.actions_dir)
            if errors:
                for error in errors:
                    print(f"error: {error}", file=sys.stderr)
                return 1
            print(f"ok {args.layout}")
    except LayoutError as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
