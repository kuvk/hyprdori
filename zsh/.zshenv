# ssh and TTY logins have no Hyprland environment to set these (environment.lua)
export ZDOTDIR=${ZDOTDIR:-$HOME/.config/zsh}
# Go's and cargo's folders under ~/.local/share, not ~/go and ~/.cargo
export GOPATH=${GOPATH:-${XDG_DATA_HOME:-$HOME/.local/share}/go}
export CARGO_HOME=${CARGO_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/cargo}
