#
# ~/.bashrc
#

# Custom launchers (colin, nfsu2, mc-java, xwayland-warmup)
export PATH="$HOME/.local/bin:$PATH"

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='ls --color=auto'
alias grep='grep --color=auto'
PS1='[\u@\h \W]\$ '

# MOONLIT-EMBER-PROMPT: lean two-line prompt, zero subprocesses (fast on old CPUs)
__cd_git() { git branch --show-current 2>/dev/null; }
__cd_ps1() {
  local b; b=$(__cd_git)
  PS1='\[\e[38;2;203;134;97m\]\u\[\e[0m\]@\[\e[38;2;126;155;168m\]\h\[\e[0m\] \[\e[38;2;217;203;183m\]\w\[\e[0m\]'
  [ -n "$b" ] && PS1+=' \[\e[38;2;141;161;143m\]('$b')\[\e[0m\]'
  PS1+='\n\[\e[38;2;203;134;97m\]❯\[\e[0m\] '
}
PROMPT_COMMAND=__cd_ps1
export EDITOR=micro
export PAGER=less
alias ll='ls -lah --color=auto'
alias ..='cd ..'
alias update='sudo pacman -Syu'
alias reload-sway='swaymsg reload'
