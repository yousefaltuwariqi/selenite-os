[[ $- != *i* ]] && return
alias ls='ls --color=auto' ll='ls -lah --color=auto' grep='grep --color=auto'
PS1='\[\e[38;5;158m\]\w\[\e[0m\] \[\e[38;5;245m\]\$\[\e[0m\] '
[ -r /usr/share/bash-completion/bash_completion ] && . /usr/share/bash-completion/bash_completion
