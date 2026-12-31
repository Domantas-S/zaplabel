#!/bin/bash
# Runs `blood check` after a .blood file is edited. Exit 2 sends errors to Claude.
f=$(jq -r '.tool_input.file_path // ""')
[[ "$f" == *.blood ]] || exit 0
cd "$CLAUDE_PROJECT_DIR" && [[ -f workspace.blood ]] || exit 0
out=$(blood check 2>&1) || { echo "$out" >&2; exit 2; }
