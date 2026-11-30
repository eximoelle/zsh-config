#!/bin/zsh

#
# Интеграция WezTerm
#

# Подключаем штатную shell integration только внутри WezTerm. Она дает:
# - prompt-зоны для навигации по выводу
# - актуальный cwd для новых вкладок/окон
# - pane user vars для последующей настройки status/tab title
if [[ $TERM_PROGRAM != WezTerm && -z ${WEZTERM_PANE-} ]]; then
  return 0
fi

local wezterm_shell='/Applications/WezTerm.app/Contents/Resources/wezterm.sh'
[[ -r $wezterm_shell ]] ||
    return 0

# Убираем лишний вызов `hostname` на каждый prompt: для локальной машины
# значения из zsh достаточно.
: ${WEZTERM_HOSTNAME:=$HOST}

source "$wezterm_shell"

# `wezterm.sh` может намеренно завершиться, например при TERM=dumb. Не
# регистрируем свой hook, пока его API для pane user vars не доступно.
(( $+functions[__wezterm_set_user_var] )) || return 0

# WezTerm выводит это значение в status bar, вне терминальной сетки. Так ветка
# остается видимой, но не добавляет выравнивающие пробелы к копируемому тексту.
wezterm_git_context_precmd() {
  emulate -L zsh

  local branch=''
  branch=$(command git symbolic-ref --quiet --short HEAD 2>/dev/null) ||
      branch=$(command git describe --always --dirty 2>/dev/null) || branch=''

  __wezterm_set_user_var WEZTERM_GIT "$branch"
}

precmd_functions+=(wezterm_git_context_precmd)
