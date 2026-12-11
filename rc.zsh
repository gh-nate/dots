# Copyright (c) 2026 gh-nate
# SPDX-License-Identifier: MIT

alias gr='grep -nI'
grd() {
	if [[ -f pyproject.toml ]]; then
		gr \
			--exclude='*.lock' \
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
if command -v go > /dev/null; then export GOPROXY=direct; fi
if command -v less > /dev/null; then
	export LESSHISTFILE=-
	export PAGER=less
fi
HAS_PYTHON=
for cmd in python3 uv; do
	if command -v "$cmd" > /dev/null; then
		HAS_PYTHON=1
		break
	fi
done
if [[ "$HAS_PYTHON" ]]; then export PYTHON_HISTORY=/dev/null; fi

typeset -U path PATH
if [[ -d ~/.local/bin ]]; then path=($HOME/.local/bin $path); fi

export PATH

# wiki.call-cc.org/faq#how-can-i-install-chicken-eggs-to-a-non-default-location
if command -v chicken-install > /dev/null; then
	if [[ "$SHLVL" -eq 1 ]]; then
		CANON_REPOSITORY_PATH="$(chicken-install -repository)"
		export CHICKEN_INSTALL_PREFIX="$HOME/.local/share/chicken/eggs"
		export CHICKEN_INSTALL_REPOSITORY="$CHICKEN_INSTALL_PREFIX/chicken/$(basename "$CANON_REPOSITORY_PATH")"
		export CHICKEN_REPOSITORY_PATH="$CANON_REPOSITORY_PATH:$CHICKEN_INSTALL_REPOSITORY"
	fi
fi

setopt interactive_comments
setopt print_exit_value

# learn.microsoft.com/en-us/windows/terminal/tutorials/new-tab-same-directory
if command -v wslpath > /dev/null; then
	keep_current_path() {
		printf "\e]9;9;%s\e\\" "$(wslpath -w "$PWD")"
	}
	precmd_functions+=(keep_current_path)
fi

PS1='%B%~%b %# '

unset HISTFILE

if [[ -r ~/.zshrc_local ]]; then . ~/.zshrc_local; fi
