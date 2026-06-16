#!/bin/bash
DEST="$1"
if [ -z "$DEST" ] || [ ! -d "$DEST" ] || [ ! -w "$DEST" ]; then
  zenity --error --title="Invalid Destination" --text="Destination folder is not valid or writable:\n$DEST"
  exit 1
fi
REPO_URL=$(zenity --entry --title="Git Clone" --text="Enter the Git repository URL:")
if [ -z "$REPO_URL" ]; then
  zenity --error --title="No URL Entered" --text="You must enter a repository URL."
  exit 1
fi
if [[ ! "$REPO_URL" =~ ^(https?|git|ssh):// ]] && [[ ! "$REPO_URL" =~ ^git@ ]] && [[ ! "$REPO_URL" =~ ^/ ]]; then
  zenity --error --title="Invalid URL" --text="Invalid repository URL format:\n$REPO_URL"
  exit 1
fi
REPO_NAME=$(basename -s .git "$REPO_URL" | tr -cd 'a-zA-Z0-9._-')
if [ -z "$REPO_NAME" ]; then
  REPO_NAME="repository"
fi
CLONE_PATH="$DEST/$REPO_NAME"
if [ -e "$CLONE_PATH" ]; then
  zenity --error --title="Clone Target Exists" --text="The folder already exists:\n$CLONE_PATH"
  exit 1
fi
OUTPUT=$(git clone "$REPO_URL" "$CLONE_PATH" 2>&1)
EXIT_CODE=$?
if [ $EXIT_CODE -eq 0 ]; then
  zenity --info --title="Clone Success" --text="Repository cloned successfully to:\n$CLONE_PATH"
else
  zenity --error --title="Clone Failed" --text="Git reported an error:\n$OUTPUT"
fi
