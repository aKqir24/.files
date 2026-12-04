# ~/.bashrc

# ================================================== #
#						Settings			   		 #
# ================================================== #
[[ $- != *i* ]] && return

case $- in
    *i*) ;;
      *) return;;
esac

HISTCONTROL=ignoreboth
shopt -s histappend
HISTSIZE=1000
HISTFILESIZE=2000
shopt -s checkwinsize

# ================================================== #
#						Features					 #
# ================================================== #
case "$TERM" in
    xterm-color|*-256color) color_prompt=yes;;
esac

if ! shopt -oq posix; then
  if [ -f /usr/share/bash-completion/bash_completion ]; then
    . /usr/share/bash-completion/bash_completion
  elif [ -f /etc/bash_completion ]; then
    . /etc/bash_completion
  fi
fi

if [ -x /usr/bin/tput ] && tput setaf 1 >&/dev/null; then
	color_prompt=yes
else
	color_prompt=
fi
# ================================================= #
#					  Aliases						#
# ================================================= #
alias ll='ls -l' 
alias la='ls -A'
alias l='ls -CF'
alias cls='clear'
alias src='source'
alias sudo='sudo -E'
alias ls='ls --color=auto'
alias dir='dir --color=auto'
alias vdir='vdir --color=auto' 
alias grep='grep --color=auto'
alias fgrep='fgrep --color=auto' 
alias egrep='egrep --color=auto'
alias apt-upgrade='sudo apt upgrade'
alias pkexec="bash $SCRIPTS_FOLDER/root_dialog.sh"

# ================================================= #
#					  Inegration
# ================================================= #
eval "$(starship init bash)"
eval "$(fzf --bash)"

# pnpm
export PNPM_HOME="/home/aKqir24/.local/share/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME/bin:"*) ;;
  *) export PATH="$PNPM_HOME/bin:$PATH" ;;
esac
# pnpm end
