#!/bin/zsh

emulate -L zsh -o errexit -o nounset -o pipefail -o no_aliases

# Arrange
local test_tmp=''
test_tmp=$(mktemp -d "${TMPDIR:-/tmp}/hist-fzf-test.XXXXXX")
trap 'command rm -rf -- "$test_tmp"' EXIT

export CAPTURE_FILE="$test_tmp/capture"
export CAPTURE_ARGS_FILE="$test_tmp/capture-args"
export HIGHLIGHT_CALL_FILE="$test_tmp/highlight-call"
local expected_file="$test_tmp/expected"
local plain_capture_file="$test_tmp/plain-capture"
local command_text=$'for item in item-{1,2}; do\n  echo "$item"\ndone'

HISTFILE="$test_tmp/history"
HISTSIZE=100
SAVEHIST=100
builtin fc -p "$HISTFILE" "$HISTSIZE" "$SAVEHIST"
print -s -- "$command_text"

fzf() {
  print -rl -- "$@" >| "$CAPTURE_ARGS_FILE"
  command cat >| "$CAPTURE_FILE"
  return 1
}

_zsh_highlight_highlighter_main_paint() {
  print -r -- "$BUFFER" >>| "$HIGHLIGHT_CALL_FILE"
  region_highlight=(
    '0 3 fg=yellow, memo=zsh-syntax-highlighting'
  )
}

printf '1\tfor item in item-{1,2}; do\n\t  echo "$item"\n\tdone\0' >| "$expected_file"

# Act
fpath=("${0:A:h:h}/functions/auto" $fpath)
autoload -Uz hist-fzf-widget
hist-fzf-widget

# Assert
if ! command grep -Fx -- '--ansi' "$CAPTURE_ARGS_FILE" > /dev/null; then
  print -u2 -- 'Expected the history picker to enable ANSI color processing.'
  return 1
fi

if [[ ! -s "$HIGHLIGHT_CALL_FILE" ]]; then
  print -u2 -- 'Expected the history picker to reuse zsh-syntax-highlighting.'
  return 1
fi

if ! LC_ALL=C command grep -Fq $'\e[33mfor' "$CAPTURE_FILE"; then
  print -u2 -- 'Expected fzf to receive the style returned by zsh-syntax-highlighting.'
  return 1
fi

if LC_ALL=C command grep -Fq $'\e[33m\e[33m' "$CAPTURE_FILE"; then
  print -u2 -- 'Expected each zsh-syntax-highlighting style to be emitted once.'
  return 1
fi

if ! LC_ALL=C command grep -Fq $'\e[' "$CAPTURE_FILE"; then
  print -u2 -- 'Expected fzf to receive syntax-highlighted history.'
  return 1
fi

command perl -pe 's/\e\[[0-9;]*m//g' "$CAPTURE_FILE" >| "$plain_capture_file"
if ! command cmp -s "$expected_file" "$plain_capture_file"; then
  print -u2 -- 'Expected color removal to preserve the NUL-delimited multiline history entry.'
  print -u2 -- 'Actual bytes:'
  command od -An -tx1c "$plain_capture_file" >&2
  return 1
fi
