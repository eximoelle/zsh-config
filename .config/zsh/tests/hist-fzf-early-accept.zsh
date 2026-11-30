#!/bin/zsh

emulate -L zsh -o errexit -o nounset -o pipefail -o no_aliases

# Arrange
local test_tmp=''
test_tmp=$(mktemp -d "${TMPDIR:-/tmp}/hist-fzf-early-accept-test.XXXXXX")
trap 'command rm -rf -- "$test_tmp"' EXIT

HISTFILE="$test_tmp/history"
HISTSIZE=12000
SAVEHIST=12000
builtin fc -p "$HISTFILE" "$HISTSIZE" "$SAVEHIST"

local -i i=0
for (( i = 1; i <= 10000; i++ )); do
  print -s -- "echo item-$i"
done

_zsh_highlight_highlighter_main_paint() {
  region_highlight=()
}

fzf() {
  local first=''
  IFS= read -r -d $'\0' first
  print -r -- ''
  print -r -- $'10000\techo item-10000'
  return 0
}

zle() {
  return 0
}

BUFFER=''
CURSOR=0

# Act
fpath=("${0:A:h:h}/functions/auto" $fpath)
autoload -Uz hist-fzf-widget
hist-fzf-widget

# Assert
if [[ $BUFFER != 'echo item-10000' ]]; then
  print -u2 -- "Expected an early fzf selection to be loaded, got: ${(qqq)BUFFER}"
  return 1
fi
