"""Tests for the stdlib-only Nemo actions-tree.json layout helper."""

import importlib.util
import json
import os
import stat
import sys
import tempfile
from pathlib import Path

import pytest

REPO_ROOT = Path(__file__).resolve().parents[2]
HELPER_PATH = REPO_ROOT / "nemo-git-integration" / "lib" / "actions_tree.py"
TEMPLATE_PATH = REPO_ROOT / "nemo" / "actions-tree.json"
ACTIONS_DIR = REPO_ROOT / "nemo" / "actions"


def load_helper():
    spec = importlib.util.spec_from_file_location("actions_tree", HELPER_PATH)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


actions_tree = load_helper()


def action_node(uuid):
    return {
        "uuid": uuid,
        "type": "action",
        "user-label": None,
        "user-icon": None,
        "accelerator": None,
    }


def make_template(actions_dir):
    actions_dir.mkdir(parents=True, exist_ok=True)
    for name in ("git01a-init.nemo_action", "git02a-status.nemo_action", "nested.nemo_action"):
        (actions_dir / name).write_text("[Nemo Action]\n", encoding="utf-8")
    return {
        "toplevel": [
            {
                "uuid": "nemo-git-integration-git",
                "type": "submenu",
                "user-label": "Git",
                "user-icon": "git",
                "children": [
                    action_node("git01a-init.nemo_action"),
                    action_node("git02a-status.nemo_action"),
                    {
                        "uuid": "nemo-git-integration-changes",
                        "type": "submenu",
                        "user-label": "Changes",
                        "user-icon": None,
                        "children": [action_node("nested.nemo_action")],
                    },
                ],
            }
        ]
    }


@pytest.fixture
def workspace(tmp_path):
    actions_dir = tmp_path / "actions"
    template = make_template(actions_dir)
    template_path = tmp_path / "template.json"
    template_path.write_text(json.dumps(template, indent=2), encoding="utf-8")
    layout_path = tmp_path / "config" / "actions-tree.json"
    return {
        "tmp": tmp_path,
        "actions_dir": actions_dir,
        "template": template,
        "template_path": template_path,
        "layout_path": layout_path,
    }


def read_layout(workspace):
    return json.loads(workspace["layout_path"].read_text(encoding="utf-8"))


def backup_files(workspace):
    parent = workspace["layout_path"].parent
    if not parent.exists():
        return []
    return sorted(parent.glob("actions-tree.json.bak.*"))


def test_merge_creates_layout_from_template(workspace):
    result = actions_tree.merge_layout(
        workspace["layout_path"], workspace["template_path"], workspace["actions_dir"]
    )
    assert result.startswith("updated ")
    assert read_layout(workspace) == workspace["template"]
    assert backup_files(workspace) == []


def test_merge_preserves_user_entries_and_puts_ours_first(workspace):
    layout = workspace["layout_path"]
    layout.parent.mkdir(parents=True)
    user_doc = {
        "toplevel": [
            action_node("user-action.nemo_action"),
            {
                "uuid": "user-submenu",
                "type": "submenu",
                "user-label": "Mine",
                "children": [action_node("user-child.nemo_action")],
            },
        ]
    }
    layout.write_text(json.dumps(user_doc), encoding="utf-8")

    result = actions_tree.merge_layout(layout, workspace["template_path"], workspace["actions_dir"])
    assert result.startswith("updated ")
    doc = read_layout(workspace)
    uuids = [node["uuid"] for node in doc["toplevel"]]
    assert uuids == ["nemo-git-integration-git", "user-action.nemo_action", "user-submenu"]
    assert len(backup_files(workspace)) == 1
    assert json.loads(backup_files(workspace)[0].read_text(encoding="utf-8")) == user_doc


def test_merge_is_idempotent_and_creates_no_extra_backup(workspace):
    layout = workspace["layout_path"]
    actions_tree.merge_layout(layout, workspace["template_path"], workspace["actions_dir"])
    first = layout.read_text(encoding="utf-8")
    backups_before = backup_files(workspace)

    result = actions_tree.merge_layout(layout, workspace["template_path"], workspace["actions_dir"])
    assert result.startswith("unchanged ")
    assert layout.read_text(encoding="utf-8") == first
    assert backup_files(workspace) == backups_before


def test_merge_cleans_legacy_untracked_entries_and_old_git_submenu(workspace):
    layout = workspace["layout_path"]
    layout.parent.mkdir(parents=True)
    legacy_doc = {
        "toplevel": [
            {
                "uuid": "Git",
                "type": "submenu",
                "user-label": "Git",
                "children": [
                    action_node("git01a-init@untracked"),
                    action_node("git02a-status@untracked"),
                ],
            },
            {
                "uuid": "user-submenu",
                "type": "submenu",
                "user-label": "Mine",
                "children": [action_node("git01a-init@untracked"), action_node("keep.nemo_action")],
            },
            action_node("git02a-status@untracked"),
        ]
    }
    layout.write_text(json.dumps(legacy_doc), encoding="utf-8")

    actions_tree.merge_layout(layout, workspace["template_path"], workspace["actions_dir"])
    doc = read_layout(workspace)
    uuids = [node["uuid"] for node in doc["toplevel"]]
    assert "Git" not in uuids
    assert "git02a-status@untracked" not in uuids
    assert uuids[0] == "nemo-git-integration-git"
    user_submenu = next(node for node in doc["toplevel"] if node["uuid"] == "user-submenu")
    assert [child["uuid"] for child in user_submenu["children"]] == ["keep.nemo_action"]


def test_merge_refuses_malformed_json_and_leaves_it_untouched(workspace):
    layout = workspace["layout_path"]
    layout.parent.mkdir(parents=True)
    layout.write_text("{broken json", encoding="utf-8")
    with pytest.raises(actions_tree.LayoutError):
        actions_tree.merge_layout(layout, workspace["template_path"], workspace["actions_dir"])
    assert layout.read_text(encoding="utf-8") == "{broken json"
    assert backup_files(workspace) == []


def test_merge_dry_run_writes_nothing(workspace):
    layout = workspace["layout_path"]
    result = actions_tree.merge_layout(
        layout, workspace["template_path"], workspace["actions_dir"], dry_run=True
    )
    assert result.startswith("would-update ")
    assert not layout.exists()
    assert backup_files(workspace) == []


def test_merge_dry_run_reports_unchanged(workspace):
    layout = workspace["layout_path"]
    actions_tree.merge_layout(layout, workspace["template_path"], workspace["actions_dir"])
    before = layout.read_text(encoding="utf-8")
    result = actions_tree.merge_layout(
        layout, workspace["template_path"], workspace["actions_dir"], dry_run=True
    )
    assert result.startswith("unchanged ")
    assert layout.read_text(encoding="utf-8") == before


@pytest.mark.skipif(sys.platform.startswith("win"), reason="POSIX permissions")
def test_merge_preserves_file_permissions(workspace):
    layout = workspace["layout_path"]
    layout.parent.mkdir(parents=True)
    layout.write_text('{"toplevel": []}', encoding="utf-8")
    os.chmod(layout, 0o600)
    actions_tree.merge_layout(layout, workspace["template_path"], workspace["actions_dir"])
    assert stat.S_IMODE(os.stat(layout).st_mode) == 0o600


def test_merge_leaves_no_temp_files(workspace):
    layout = workspace["layout_path"]
    actions_tree.merge_layout(layout, workspace["template_path"], workspace["actions_dir"])
    leftovers = [p.name for p in layout.parent.iterdir() if p.name.startswith(".actions-tree")]
    assert leftovers == []


def test_backup_names_do_not_collide(workspace):
    layout = workspace["layout_path"]
    layout.parent.mkdir(parents=True)
    layout.write_text('{"toplevel": []}', encoding="utf-8")
    first = actions_tree.timestamped_backup(layout)
    second = actions_tree.timestamped_backup(layout)
    assert first != second
    assert first.exists() and second.exists()


def test_merge_rejects_actions_missing_from_actions_dir(workspace):
    (workspace["actions_dir"] / "nested.nemo_action").unlink()
    with pytest.raises(actions_tree.LayoutError):
        actions_tree.merge_layout(
            workspace["layout_path"], workspace["template_path"], workspace["actions_dir"]
        )
    assert not workspace["layout_path"].exists()


def test_template_validation_rules(workspace):
    bad_action = {"toplevel": [action_node("no-suffix")]}
    with pytest.raises(actions_tree.LayoutError):
        actions_tree.validate_template(bad_action)
    bad_submenu = {
        "toplevel": [
            {
                "uuid": "Paste",
                "type": "submenu",
                "user-label": "Paste",
                "children": [action_node("git01a-init.nemo_action")],
            }
        ]
    }
    with pytest.raises(actions_tree.LayoutError):
        actions_tree.validate_template(bad_submenu)
    bad_type = {"toplevel": [{"uuid": "x", "type": "unknown"}]}
    with pytest.raises(actions_tree.LayoutError):
        actions_tree.validate_template(bad_type)


def test_remove_deletes_only_ours_and_keeps_user_entries(workspace):
    layout = workspace["layout_path"]
    layout.parent.mkdir(parents=True)
    doc = {
        "toplevel": [
            action_node("user-action.nemo_action"),
            workspace["template"]["toplevel"][0],
        ]
    }
    layout.write_text(json.dumps(doc), encoding="utf-8")
    result = actions_tree.remove_layout(
        layout,
        ["nemo-git-integration-git"],
        ["git01a-init.nemo_action", "git02a-status.nemo_action", "nested.nemo_action"],
    )
    assert result.startswith("updated ")
    new_doc = read_layout(workspace)
    assert new_doc == {"toplevel": [action_node("user-action.nemo_action")]}
    assert len(backup_files(workspace)) == 1


def test_remove_deletes_file_when_nothing_else_remains_and_makes_backup(workspace):
    layout = workspace["layout_path"]
    actions_tree.merge_layout(layout, workspace["template_path"], workspace["actions_dir"])
    before = layout.read_text(encoding="utf-8")
    result = actions_tree.remove_layout(
        layout,
        ["nemo-git-integration-git"],
        ["git01a-init.nemo_action", "git02a-status.nemo_action", "nested.nemo_action"],
    )
    assert result.startswith("deleted ")
    assert not layout.exists()
    backups = backup_files(workspace)
    assert len(backups) == 1
    assert backups[0].read_text(encoding="utf-8") == before


def test_remove_preserves_extra_top_level_keys(workspace):
    layout = workspace["layout_path"]
    actions_tree.merge_layout(layout, workspace["template_path"], workspace["actions_dir"])
    doc = read_layout(workspace)
    doc["version"] = 1
    layout.write_text(json.dumps(doc), encoding="utf-8")
    result = actions_tree.remove_layout(
        layout,
        ["nemo-git-integration-git"],
        ["git01a-init.nemo_action", "git02a-status.nemo_action", "nested.nemo_action"],
    )
    assert result.startswith("updated ")
    assert read_layout(workspace) == {"toplevel": [], "version": 1}
    assert len(backup_files(workspace)) == 1


def test_remove_reports_missing_and_unchanged(workspace):
    layout = workspace["layout_path"]
    assert actions_tree.remove_layout(layout, [], ["git01a-init.nemo_action"]).startswith("missing ")
    layout.parent.mkdir(parents=True)
    layout.write_text(json.dumps({"toplevel": [action_node("keep.nemo_action")]}), encoding="utf-8")
    result = actions_tree.remove_layout(layout, [], ["git01a-init.nemo_action"])
    assert result.startswith("unchanged ")


def test_remove_dry_run_writes_nothing(workspace):
    layout = workspace["layout_path"]
    actions_tree.merge_layout(layout, workspace["template_path"], workspace["actions_dir"])
    before = layout.read_text(encoding="utf-8")
    result = actions_tree.remove_layout(
        layout,
        ["nemo-git-integration-git"],
        ["git01a-init.nemo_action", "git02a-status.nemo_action", "nested.nemo_action"],
        dry_run=True,
    )
    assert result.startswith("would-update ")
    assert layout.read_text(encoding="utf-8") == before


def test_remove_rejects_malformed_json(workspace):
    layout = workspace["layout_path"]
    layout.parent.mkdir(parents=True)
    layout.write_text("{broken", encoding="utf-8")
    with pytest.raises(actions_tree.LayoutError):
        actions_tree.remove_layout(layout, [], ["git01a-init.nemo_action"])
    assert layout.read_text(encoding="utf-8") == "{broken"


def test_verify_ok_after_merge(workspace):
    layout = workspace["layout_path"]
    actions_tree.merge_layout(layout, workspace["template_path"], workspace["actions_dir"])
    assert actions_tree.verify_layout(layout, workspace["template_path"], workspace["actions_dir"]) == []


def test_verify_reports_missing_action_and_submenu(workspace):
    layout = workspace["layout_path"]
    actions_tree.merge_layout(layout, workspace["template_path"], workspace["actions_dir"])
    doc = read_layout(workspace)
    git_menu = doc["toplevel"][0]
    git_menu["children"] = [git_menu["children"][0]]
    layout.write_text(json.dumps(doc), encoding="utf-8")
    errors = actions_tree.verify_layout(layout, workspace["template_path"], workspace["actions_dir"])
    assert any("Missing action in layout: git02a-status.nemo_action" in e for e in errors), errors
    assert any("Missing submenu in layout: nemo-git-integration-changes" in e for e in errors), errors
    assert any("nested.nemo_action" in e for e in errors), errors


def test_verify_flags_old_untracked_id(workspace):
    layout = workspace["layout_path"]
    actions_tree.merge_layout(layout, workspace["template_path"], workspace["actions_dir"])
    text = layout.read_text(encoding="utf-8")
    layout.write_text(text.replace("git01a-init.nemo_action", "git01a-init@untracked"), encoding="utf-8")
    errors = actions_tree.verify_layout(layout, workspace["template_path"], workspace["actions_dir"])
    assert any("@untracked" in e for e in errors), errors
    assert any("Missing action in layout: git01a-init.nemo_action" in e for e in errors), errors


def test_verify_rejects_misplaced_actions_and_dummy_children(workspace):
    layout = workspace["layout_path"]
    real_actions = [
        action_node("git01a-init.nemo_action"),
        action_node("git02a-status.nemo_action"),
        action_node("nested.nemo_action"),
    ]
    fake_menu = {
        "uuid": "nemo-git-integration-git",
        "type": "submenu",
        "user-label": "Git",
        "children": [
            action_node("dummy.nemo_action"),
            {
                "uuid": "nemo-git-integration-dummy",
                "type": "submenu",
                "user-label": "Dummy",
                "children": [action_node("dummy-child.nemo_action")],
            },
        ],
    }
    layout.parent.mkdir(parents=True)
    layout.write_text(json.dumps({"toplevel": [fake_menu, *real_actions]}), encoding="utf-8")
    errors = actions_tree.verify_layout(layout, workspace["template_path"], workspace["actions_dir"])
    assert errors
    assert any("wrong place" in e for e in errors), errors
    assert any("Unexpected entry" in e and "dummy.nemo_action" in e for e in errors), errors
    assert any("nemo-git-integration-dummy" in e for e in errors), errors


def test_verify_rejects_duplicate_actions(workspace):
    layout = workspace["layout_path"]
    actions_tree.merge_layout(layout, workspace["template_path"], workspace["actions_dir"])
    doc = read_layout(workspace)
    doc["toplevel"].append(action_node("git01a-init.nemo_action"))
    layout.write_text(json.dumps(doc), encoding="utf-8")
    errors = actions_tree.verify_layout(layout, workspace["template_path"], workspace["actions_dir"])
    assert any("Duplicate action in layout: git01a-init.nemo_action" in e for e in errors), errors


def test_verify_rejects_missing_top_level_git_submenu(workspace):
    layout = workspace["layout_path"]
    layout.parent.mkdir(parents=True)
    layout.write_text(json.dumps({"toplevel": [action_node("user.nemo_action")]}), encoding="utf-8")
    errors = actions_tree.verify_layout(layout, workspace["template_path"], workspace["actions_dir"])
    assert any("Missing submenu in layout: nemo-git-integration-git" in e for e in errors), errors


def test_merge_extra_action_uuid_removes_stale_nodes(workspace):
    layout = workspace["layout_path"]
    layout.parent.mkdir(parents=True)
    stale = {
        "toplevel": [
            {
                "uuid": "nemo-git-integration-git",
                "type": "submenu",
                "user-label": "Git",
                "children": [
                    action_node("old-action.nemo_action"),
                    action_node("git01a-init.nemo_action"),
                ],
            }
        ]
    }
    layout.write_text(json.dumps(stale), encoding="utf-8")
    actions_tree.merge_layout(
        layout,
        workspace["template_path"],
        workspace["actions_dir"],
        extra_action_uuids=["old-action.nemo_action"],
    )
    text = layout.read_text(encoding="utf-8")
    assert "old-action" not in text
    assert actions_tree.verify_layout(layout, workspace["template_path"], workspace["actions_dir"]) == []


def test_verify_missing_layout_raises(workspace):
    with pytest.raises(actions_tree.LayoutError):
        actions_tree.verify_layout(
            workspace["layout_path"], workspace["template_path"], workspace["actions_dir"]
        )


def test_cli_merge_remove_verify_exit_codes(workspace):
    layout = workspace["layout_path"]
    base = [str(layout), "--template", str(workspace["template_path"])]
    assert actions_tree.main(["merge", "--layout", base[0], "--template", base[2], "--actions-dir", str(workspace["actions_dir"])]) == 0
    assert actions_tree.main(["verify", "--layout", base[0], "--template", base[2], "--actions-dir", str(workspace["actions_dir"])]) == 0
    assert actions_tree.main([
        "remove", "--layout", base[0], "--submenu-uuid", "nemo-git-integration-git",
        "--action-uuid", "git01a-init.nemo_action", "--action-uuid", "git02a-status.nemo_action",
        "--action-uuid", "nested.nemo_action",
    ]) == 0
    assert not layout.exists()


def test_cli_malformed_layout_returns_error(workspace, capsys):
    layout = workspace["layout_path"]
    layout.parent.mkdir(parents=True)
    layout.write_text("{bad", encoding="utf-8")
    code = actions_tree.main([
        "merge", "--layout", str(layout), "--template", str(workspace["template_path"]),
        "--actions-dir", str(workspace["actions_dir"]),
    ])
    assert code == 2
    captured = capsys.readouterr()
    assert "Malformed JSON" in captured.err


def outside_path(tmp_path, name="actions-tree.json"):
    return Path(tmp_path.anchor) / "nemo-sonar-outside-test" / name


def test_safe_path_rejects_paths_outside_allowed_directories(tmp_path):
    with pytest.raises(actions_tree.LayoutError, match="outside the allowed directories"):
        actions_tree.safe_path(outside_path(tmp_path))


def test_safe_path_rejects_home_files_outside_nemo_directories():
    target = Path.home() / ".bashrc"
    temp_root = os.path.realpath(tempfile.gettempdir())
    if os.path.realpath(target).startswith(temp_root + os.sep):
        pytest.skip("HOME is inside the temporary test directory")
    with pytest.raises(actions_tree.LayoutError, match="outside the allowed directories"):
        actions_tree.safe_path(target)


def test_layout_operations_reject_paths_outside_allowed_directories(workspace, tmp_path):
    outside = outside_path(tmp_path)
    with pytest.raises(actions_tree.LayoutError):
        actions_tree.load_json_file(outside)
    with pytest.raises(actions_tree.LayoutError):
        actions_tree.atomic_write(outside, "{}")
    with pytest.raises(actions_tree.LayoutError):
        actions_tree.merge_layout(outside, workspace["template_path"], workspace["actions_dir"])
    with pytest.raises(actions_tree.LayoutError):
        actions_tree.remove_layout(outside, [], ["git01a-init.nemo_action"])
    with pytest.raises(actions_tree.LayoutError):
        actions_tree.verify_layout(outside, workspace["template_path"], workspace["actions_dir"])
    assert not outside.exists()
    assert not outside.parent.exists()


def test_validate_template_rejects_action_uuid_with_path_separator(workspace):
    template = json.loads(json.dumps(workspace["template"]))
    template["toplevel"][0]["children"].append(action_node("../evil.nemo_action"))
    with pytest.raises(actions_tree.LayoutError, match="file name"):
        actions_tree.validate_template(template, workspace["actions_dir"])
    template["toplevel"][0]["children"][-1] = action_node("sub\\evil.nemo_action")
    with pytest.raises(actions_tree.LayoutError, match="file name"):
        actions_tree.validate_template(template, workspace["actions_dir"])


def test_cli_rejects_layout_outside_allowed_directories(workspace, tmp_path, capsys):
    outside = outside_path(tmp_path)
    code = actions_tree.main([
        "merge", "--layout", str(outside), "--template", str(workspace["template_path"]),
        "--actions-dir", str(workspace["actions_dir"]),
    ])
    assert code == 2
    assert "outside the allowed directories" in capsys.readouterr().err
    assert not outside.exists()


def test_real_template_is_valid_and_matches_action_files():
    template = json.loads(TEMPLATE_PATH.read_text(encoding="utf-8"))
    action_uuids, submenu_uuids = actions_tree.validate_template(template, ACTIONS_DIR)
    files = sorted(p.name for p in ACTIONS_DIR.glob("git*.nemo_action"))
    assert sorted(action_uuids) == files
    assert len(action_uuids) == 18
    assert "nemo-git-integration-git" in submenu_uuids
    assert all(uuid.startswith("nemo-git-integration-") for uuid in submenu_uuids)
