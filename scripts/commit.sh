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
  zenity --error --title="No Files Selected" --text="Please select one or more files to commit."
  exit 1
fi
for FILE in "${SELECTED_FILES[@]}"; do
  if [[ "$FILE" =~ \$ ]] || [[ "$FILE" =~ \` ]] || [[ "$FILE" =~ \| ]] || [[ "$FILE" =~ \; ]] || [[ "$FILE" =~ \& ]]; then
    zenity --error --title="Invalid File Path" --text="Invalid file path detected:\n$FILE"
    exit 1
  fi
  git add "$FILE"
done
COMMIT_MSG=$(zenity --entry --title="Git Commit" --text="Enter a commit message:")
if [ -z "$COMMIT_MSG" ]; then
  zenity --warning --title="Empty Commit Message" --text="No commit message entered. Commit aborted."
  exit 1
fi
if git commit -m "$COMMIT_MSG"; then
  zenity --info --title="Commit Successful" --text="Your changes have been committed:\n\n$COMMIT_MSG"
else
  zenity --error --title="Commit Failed" --text="There was an error committing your changes."
fi
