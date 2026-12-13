#!/bin/bash
# Claude Code status line: git branch + conversation name.
# Reads the status line JSON on stdin.
input=$(cat)

dir=$(printf '%s' "$input" | jq -r '.workspace.current_dir // .cwd // empty')
transcript=$(printf '%s' "$input" | jq -r '.transcript_path // empty')

# Git branch (short sha when detached)
branch=
if [ -n "$dir" ]; then
  branch=$(git -C "$dir" --no-optional-locks branch --show-current 2>/dev/null)
  [ -z "$branch" ] && branch=$(git -C "$dir" --no-optional-locks rev-parse --short HEAD 2>/dev/null)
fi

# Conversation name: a /rename title wins over the auto-generated one
title=
if [ -f "$transcript" ]; then
  title=$(grep -h '"type":"custom-title"' "$transcript" 2>/dev/null | tail -n1 | jq -r '.customTitle // empty' 2>/dev/null)
  [ -z "$title" ] && title=$(grep -h '"type":"ai-title"' "$transcript" 2>/dev/null | tail -n1 | jq -r '.aiTitle // empty' 2>/dev/null)
  # strip control chars so a title can't inject terminal escapes
  title=$(printf '%s' "$title" | tr -d '\000-\037\177')
fi

out=
[ -n "$branch" ] && out=$(printf '\033[35m %s\033[0m' "$branch")
if [ -n "$title" ]; then
  [ -n "$out" ] && out+=$(printf ' \033[2m│\033[0m ')
  out+=$(printf '\033[36m %s\033[0m' "$title")
fi
printf '%s' "$out"
