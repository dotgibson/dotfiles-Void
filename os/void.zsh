# os/void.zsh — the Void Linux interactive layer, linked to $ZDOTDIR/80-os.zsh and loaded
# after Core. Void-only bits: PATH, clipboard names, xbps and runit shortcuts.
[[ $- == *i* ]] || return 0

# ── PATH: user-local bins first (Core's `clip` scripts and cargo tools land here) ─
[[ -d "$HOME/.local/bin" && ":$PATH:" != *":$HOME/.local/bin:"* ]] && export PATH="$HOME/.local/bin${PATH:+:$PATH}"
[[ -d "$HOME/.cargo/bin" && ":$PATH:" != *":$HOME/.cargo/bin:"* ]] && export PATH="$HOME/.cargo/bin${PATH:+:$PATH}"

# ── clipboard: the muscle-memory names, over Core's cross-OS scripts ──────────
command -v clip       >/dev/null && alias pbcopy='clip'
command -v clip-paste >/dev/null && alias pbpaste='clip-paste'

# ── conveniences ──────────────────────────────────────────────────────────────
# This checkout, wherever it was cloned: the layer is sourced through a symlink into it.
_void_repo="${${(%):-%N}:A:h:h}"
if [[ -d "$_void_repo/os" && -f "$_void_repo/bootstrap.sh" ]]; then
  alias dotsync="cd ${(q)_void_repo}"
else
  alias dotsync='cd "$HOME/dotfiles-Void"'   # the documented clone path
fi
unset _void_repo
command -v op >/dev/null 2>&1 && alias opsignin='eval "$(op signin)"'
alias localip='ip -brief -4 addr show scope global'

# ── xbps ──────────────────────────────────────────────────────────────────────
# Update everything before installing something new: Void is rolling, and a package built
# against newer libraries than yours will not install.
alias xbu='sudo xbps-install -Syu xbps && sudo xbps-install -Su'
alias xbout='xbps-install -Mnu'        # what would be updated; needs no root
alias xbi='sudo xbps-install -S'
alias xbs='xbps-query -Rs'
alias xbqs='xbps-query -s'             # search installed
alias xbr='sudo xbps-remove -R'        # and the dependencies nothing else needs
alias xbwhat='xbps-query -o'           # which installed package owns a file
alias xbfiles='xbps-query -f'          # what a package installed
alias xbinfo='xbps-query -S'
alias xborphans='sudo xbps-remove -o'  # shows the list and asks. Reboot first after a kernel update.
alias xbclean='sudo xbps-remove -O'    # old downloads
alias xbkernels='vkpurge list'         # old kernels: sudo vkpurge rm <version>

# ── runit ─────────────────────────────────────────────────────────────────────
alias svs='sudo sv status /var/service/*'
# Turn a service on or off, now and at every boot.
svon() {
  [[ -n "$1" && -d "/etc/sv/$1" ]] || { print -u2 "usage: svon <service>   (one of: ls /etc/sv)"; return 1; }
  [[ -L "/var/service/$1" ]] || sudo ln -s "/etc/sv/$1" /var/service/
}
svoff() {
  [[ -n "$1" && -L "/var/service/$1" ]] || { print -u2 "usage: svoff <service>   (one of: ls /var/service)"; return 1; }
  sudo rm "/var/service/$1"
}

# ── auto-start/attach tmux for interactive terminals ──────────────────────────
# Skipped inside tmux, in VS Code's terminal, without a TTY, and under the fleet's one
# opt-out, DOTFILES_NO_AUTOTMUX.
if command -v tmux >/dev/null 2>&1 \
   && [[ -z "$TMUX" && -z "${DOTFILES_NO_AUTOTMUX:-}" && -t 1 && "$TERM_PROGRAM" != "vscode" ]]; then
  # Core sets detach-on-destroy off globally; back on for this session, or closing it drops
  # you into another one instead of ending the login.
  _void_tmux_s="${DOTFILES_TMUX_SESSION:-main}"
  tmux attach -t "$_void_tmux_s" \; set-option -t "$_void_tmux_s" detach-on-destroy on 2>/dev/null \
    || tmux new-session -s "$_void_tmux_s" \; set-option -t "$_void_tmux_s" detach-on-destroy on
  unset _void_tmux_s
fi
