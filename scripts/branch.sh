#!/bin/bash
cd "$1" || exit 1
PREV_BRANCH=$(git rev-parse --abbrev-ref HEAD)
BRANCH_NAME=$(
    (git branch -a | sed -e "s/^..//" -e "s/remotes.origin.//" -e "s/*//" -e "/HEAD detached/d" | sort -u && echo "[New Branch]") | \
    zenity --list --editable --text "Select an existing branch or type a new branch name:" --title "Git Create/Switch Branch" --column "Branches"
)
if [ -n "$BRANCH_NAME" ]; then
    if [ "$BRANCH_NAME" = "[New Branch]" ]; then
        BRANCH_NAME=$(zenity --entry --text "Enter the new branch name" --title "Git Create Branch")
        git checkout -b "$BRANCH_NAME"
    else
      git checkout "$BRANCH_NAME"
    fi
    echo "$PREV_BRANCH" > ~/.cache/nemo_git_prev_branch
    echo "$BRANCH_NAME" > ~/.cache/nemo_git_current_branch
fi
