#!/usr/bin/env bats

@test "layout JSON and action files are valid and consistent" {
  python3 - "$BATS_TEST_DIRNAME/.." <<'PY'
import json
import os
import re
import sys

root = sys.argv[1]
template_path = os.path.join(root, "nemo", "actions-tree.json")
actions_dir = os.path.join(root, "nemo", "actions")
raw = open(template_path, encoding="utf-8").read()
assert "position" not in raw
template = json.loads(raw)
assert isinstance(template.get("toplevel"), list)
assert len(template["toplevel"]) == 1
git_menu = template["toplevel"][0]
assert git_menu["uuid"] == "nemo-git-integration-git"
assert git_menu["type"] == "submenu"
assert git_menu["user-label"] == "Git"

action_ids = []
submenu_ids = []


def walk(nodes):
    for node in nodes:
        uuid = node["uuid"]
        if node["type"] == "action":
            assert "accelerator" in node, uuid
            action_ids.append(uuid)
        elif node["type"] == "submenu":
            assert uuid.startswith("nemo-git-integration-"), uuid
            assert node.get("user-label"), uuid
            submenu_ids.append(uuid)
            walk(node.get("children", []))


walk(template["toplevel"])
assert set(submenu_ids) == {
    "nemo-git-integration-git",
    "nemo-git-integration-changes",
    "nemo-git-integration-repository",
    "nemo-git-integration-advanced",
}
for uuid in action_ids:
    assert uuid.endswith(".nemo_action"), uuid
    assert "@untracked" not in uuid, uuid
assert len(action_ids) == len(set(action_ids))

files = sorted(f for f in os.listdir(actions_dir)
               if f.startswith("git") and f.endswith(".nemo_action"))
assert sorted(action_ids) == files, (sorted(action_ids), files)
assert len(files) == 18

all_labels = set()
file_actions = {
    "git03b-add.nemo_action", "git03c-commit.nemo_action",
    "git04a-reset.nemo_action", "git04f-unadd.nemo_action",
    "git04g-uncommit.nemo_action",
}
modes = {"repo", "not-repo", "remote", "upstream", "pull-state", "branch-state"}

for name in files:
    text = open(os.path.join(actions_dir, name), encoding="utf-8").read()

    def get(key):
        match = re.search(rf"^{key}=(.*)$", text, re.M)
        assert match, f"{name}: missing {key}"
        return match.group(1)

    label = get("Name")
    assert not label.startswith("Git "), (name, label)
    assert label not in all_labels, (name, label)
    all_labels.add(label)

    cond = get("Conditions")
    assert cond.startswith("exec "), (name, cond)
    assert cond.endswith(";"), (name, cond)
    assert "check-context.sh" in cond, (name, cond)
    assert "filename .git" not in cond, (name, cond)
    assert "__HOME__/.local/share/nemo-git-integration/lib/check-context.sh" in cond
    mode = re.search(r"check-context\.sh (\S+) ", cond)
    assert mode and mode.group(1) in modes, (name, cond)

    execline = get("Exec")
    assert execline.startswith("__HOME__/.local/share/nemo-git-integration/"), (name, execline)
    assert "nemo/nemo-git-integration" not in execline, (name, execline)
    rel = execline.split('"')[0].strip()[len("__HOME__/.local/share/nemo-git-integration/"):]
    script_path = os.path.join(root, "nemo-git-integration", rel)
    assert os.path.isfile(script_path), (name, script_path)

    selection = get("Selection")
    assert selection in {"any", "notnone"}, (name, selection)
    extensions = get("Extensions")
    assert extensions in {"dir", "any"}, (name, extensions)
    if name in file_actions:
        assert selection == "notnone", name
        assert extensions == "any", name
    else:
        assert selection == "any", name
        assert extensions == "dir", name
PY
}

@test "every script in the shared library and action groups passes syntax checks" {
  for script in \
    "$BATS_TEST_DIRNAME"/../nemo-git-integration/lib/*.sh \
    "$BATS_TEST_DIRNAME"/../nemo-git-integration/s0*/*.sh \
    "$BATS_TEST_DIRNAME"/../install.sh \
    "$BATS_TEST_DIRNAME"/../uninstall.sh; do
    bash -n "$script" || { echo "Syntax error: $script"; return 1; }
  done
}

@test "shared library files exist" {
  for lib in git-context.sh git-feedback.sh git-validation.sh check-context.sh actions_tree.py; do
    [[ -f "$BATS_TEST_DIRNAME/../nemo-git-integration/lib/$lib" ]]
  done
}
