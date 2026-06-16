#!/bin/bash
TARGET_DIR="$1"
cd "$TARGET_DIR" || {
  zenity --error --title="Directory Error" --text="Cannot access: $TARGET_DIR"
  exit 1
}
if [ ! -d .git ]; then
  zenity --error --title="Not a Git Repository" --text="This is not a Git repository."
  exit 1
fi
BRANCH=$(git rev-parse --abbrev-ref HEAD)
UPSTREAM=$(git rev-parse --abbrev-ref --symbolic-full-name "@{u}" 2>/dev/null)
if [ -z "$UPSTREAM" ]; then
  zenity --error --title="No Upstream" --text="Branch '$BRANCH' has no upstream to unpush from."
  exit 1
fi
NUM_COMMITS=$(zenity --entry --title="Undo Git Push" --text="How many commits do you want to unpush from the remote?\nThis will safely rewrite history on the remote." --entry-text="1")
if ! [[ "$NUM_COMMITS" =~ ^[0-9]+$ ]]; then
  zenity --error --title="Invalid Input" --text="Please enter a valid number of commits."
  exit 1
fi
zenity --question --title="Confirm Unpush" --text="This will remove the last $NUM_COMMITS commit(s) from remote '$UPSTREAM' using --force-with-lease.\nProceed?" || exit 0
if git push --force-with-lease origin HEAD~"$NUM_COMMITS":refs/heads/"$BRANCH"; then
  zenity --info --title="Unpush Successful" --text="Last $NUM_COMMITS commit(s) removed from remote '$UPSTREAM'."
else
  zenity --error --title="Unpush Failed" --text="Unpush failed. The remote may have moved. Try again after fetching."
  exit 1
fi
