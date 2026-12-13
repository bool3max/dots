#!/bin/bash
# Claude Code status line: git branch + conversation name.
# Reads the status line JSON on stdin.
input=$(cat)

dir=$(printf '%s' "$input" | jq -r '.workspace.current_dir // .cwd // empty')
transcript=$(printf '%s' "$input" | jq -r '.transcript_path // empty')
ctx=$(printf '%s' "$input" | jq -r '
  def fmt:
    if . < 1000 then tostring
    elif . < 10000 then ((. / 100 | round) / 10 | tostring) + "k"
    elif . < 1000000 then (. / 1000 | round | tostring) + "k"
    else ((. / 100000 | round) / 10 | tostring) + "M"
    end;
  .context_window
  | if (.total_input_tokens // 0) > 0 and (.context_window_size // 0) > 0
    then "\(.total_input_tokens | fmt) / \(.context_window_size | fmt)"
    else empty end' 2>/dev/null)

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
[ -n "$branch" ] && out=$(printf '\033[35m\357\204\246 %s\033[0m' "$branch")   # U+F126 fa-code-branch
if [ -n "$title" ]; then
  [ -n "$out" ] && out+=$(printf ' \033[2m│\033[0m ')
  out+=$(printf '\033[36m\356\262\202 %s\033[0m' "$title")                     # U+EC82 cod-claude
  [ -n "$ctx" ] && out+=$(printf ' \033[2;36m(%s)\033[0m' "$ctx")
fi
printf '%s' "$out"
