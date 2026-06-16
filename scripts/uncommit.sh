#!/bin/bash
TARGET_DIR="$1"
shift
SELECTED_FILES=("$@")
cd "$TARGET_DIR" || {
  zenity --error --title="Directory Error" --text="Cannot access: $TARGET_DIR"
  exit 1
}
if [ ! -d ".git" ]; then
  zenity --error --title="Not a Git Repository" --text="This directory is not a Git repository."
  exit 1
fi
if [ ${#SELECTED_FILES[@]} -eq 0 ]; then
  zenity --error --title="No Files Selected" --text="Please select one or more files to uncommit."
  exit 1
fi
LAST_COMMIT_HASH=$(git log -1 --pretty=format:%H)
LAST_COMMIT_MSG=$(git log -1 --pretty=format:%s)
FILES_IN_COMMIT=$(git diff-tree --no-commit-id --name-only -r "$LAST_COMMIT_HASH")
MATCH=false
for file in "${SELECTED_FILES[@]}"; do
  if echo "$FILES_IN_COMMIT" | grep -Fxq "$file"; then
    MATCH=true
    break
  fi
done
if ! $MATCH; then
  zenity --error --title="No Matching Commit" --text="The last commit does not include the selected files. Cannot uncommit safely."
  exit 1
fi
zenity --question --title="Confirm Undo Commit" --text="Undo the last commit?\n\nCommit message:\n$LAST_COMMIT_MSG" || exit 0
if git reset --soft HEAD~1; then
  zenity --info --title="Uncommit Successful" --text="Last commit has been undone.\nYour changes are now staged."
else
  zenity --error --title="Uncommit Failed" --text="Failed to undo the last commit."
  exit 1
fi
