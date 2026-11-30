# Copyright (c) 2026 gh-nate
# SPDX-License-Identifier: MIT

alias gr='grep -nI'
grd() {
	if [[ -f pyproject.toml ]]; then
		gr \
			--exclude-dir='.g[io]t' \
			--exclude-dir=.venv \
			--exclude-dir=__pycache__ \
			--exclude-dir='.*_cache' \
			-r "$@" .
	else
		gr -r --exclude-dir='.g[io]t' "$@" .
	fi
}
alias ll='ls -hAlp'

autoload -U compinit
compinit

bindkey -e

if [[ -f "/etc/debian_version" ]]; then
	export EDITOR=vi
else
	export EDITOR=vim
fi
export LESSHISTFILE=-
export PAGER=less
export PYTHON_HISTORY=/dev/null

typeset -U path PATH
if [[ -d ~/.local/bin ]]; then path=($HOME/.local/bin $path); fi

export PATH

setopt interactive_comments
setopt print_exit_value

PS1='%B%~%b %# '

unset HISTFILE

if [[ -r ~/.zshrc_local ]]; then . ~/.zshrc_local; fi
