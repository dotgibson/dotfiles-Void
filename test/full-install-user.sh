#!/usr/bin/env bash
# test/full-install-user.sh — the part of full-install.sh that runs as an ordinary user.
set -uo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." || exit 1
rc=0
ok() { printf '  ok   %s\n' "$*"; }
bad() {
  printf '  FAIL %s\n' "$*" >&2
  rc=1
}
check() { # check <what> <command...>
  local what="$1" out
  shift
  if out="$("$@" 2>&1)"; then ok "$what"; else bad "$what: $(tail -n 15 <<<"$out")"; fi
}
section() { printf '\n== %s\n' "$*"; }
export DOTFILES_NO_AUTOTMUX=1 TERM=xterm-256color
# Fixes that came after Core v7.25.0. Expected failures are allowed for that version only, so
# the first sync past it checks everything again.
old_core=0
if grep -qx 'core_version=7.25.0' core.lock; then old_core=1; fi

section "package names"
test/check-packages.sh || bad "check-packages"

section "bootstrap"
./bootstrap.sh || bad "bootstrap exited $?"
section "bootstrap again changes nothing"
if ./bootstrap.sh >/tmp/second.log 2>&1; then ok "second run"; else bad "second run: $(tail -n 30 /tmp/second.log)"; fi
if grep -E 'pinned download|linked:' /tmp/second.log; then bad "the second run did something again"; fi
export PATH="$HOME/.local/bin:$PATH"

section "every tool is on PATH"
for t in zsh tmux eza bat fd rg zoxide fzf delta btop tldr dust procs sd duf gron jc glow gum xh \
  doggo yq jnv jj difft ast-grep ouch lnav gping hyperfine watchexec viddy carapace git-absorb \
  shellcheck shfmt starship atuin yazi mise uv lazygit gh op sesh nvim tree-sitter gcc make unzip \
  python3 pip3 crontab xlocate curl wget jq w3m direnv gawk wl-copy xclip; do
  command -v "$t" >/dev/null || bad "missing: $t"
done
for t in jj yq jnv viddy sesh op tree-sitter shellcheck carapace; do check "$t runs" "$t" --version; done

section "the shell"
zsh -lic 'core-doctor' </dev/null 2>&1 | tail -n 60
complaint="$(zsh -lic true </dev/null 2>&1 >/dev/null)"
if [[ -z "$complaint" ]]; then ok "zsh starts without a complaint"; else bad "zsh says: $complaint"; fi
addresses="$(zsh -ic localip </dev/null 2>/dev/null)"
if [[ "$addresses" == *.*.* ]]; then ok "localip: $addresses"; else bad "localip printed: $addresses"; fi
check "xbwhat finds a file's package" zsh -ic 'eval "xbwhat /usr/bin/zsh"'

section "up"
if xbps-install -Mnu >/tmp/pending 2>&1; then ok "pending: $(wc -l </tmp/pending)"; else bad "pending exited $?: $(cat /tmp/pending)"; fi
# Core v7.25.0 does not know xbps, so there `up` refuses.
for mode in -n -y; do
  if out="$(zsh -ic "up $mode" </dev/null 2>&1)"; then
    ok "up $mode: $(tail -n 1 <<<"$out")"
  elif ((old_core)) && grep -q 'no supported package manager' <<<"$out"; then
    ok "up $mode refuses, as expected with this Core"
  else
    bad "up $mode: $(tail -n 30 <<<"$out")"
  fi
done

section "PROOF: up with the pending Core change"
curl -fsSL -o core/zsh/60-update.zsh https://raw.githubusercontent.com/dotgibson/dotfiles-core/feat/void-xbps/zsh/60-update.zsh
mkdir -p /tmp/old/repo /tmp/old/root/usr/share/x && touch /tmp/old/root/usr/share/x/y
(cd /tmp/old/repo && xbps-create -A noarch -n tree-0.1_1 -s "old tree" /tmp/old/root && xbps-rindex -a ./*.xbps)
sudo xbps-install -y -i -R /tmp/old/repo tree
xbps-query -p pkgver tree
xbps-install -Mnu
rc2=0
zsh -ic 'up -n' </dev/null; echo "up -n exit $?"
zsh -ic 'up -i' </dev/null; echo "up -i exit $?"
zsh -ic 'up -y' </dev/null; echo "up -y exit $?"
xbps-query -p pkgver tree
zsh -ic 'up -y' </dev/null; echo "up -y again exit $?"
zsh -ic 'core-doctor' </dev/null | grep -i 'package manager'

section "tmux"
check "tmux starts with the configuration" tmux new-session -d -s t
tmux show-messages | tail -n 5
check "status bar script" bash core/tmux/scripts/tmux-netinfo.sh
tmux kill-server

section "Neovim"
timeout 600 nvim --headless '+Lazy! restore' +qa >/tmp/nvim.log 2>&1 || bad "plugin install: $(tail -n 20 /tmp/nvim.log)"
timeout 120 nvim --headless README.md +qa 2>&1 | tee /tmp/nvim2.log
if grep -qE 'E[0-9]+:|Error' /tmp/nvim2.log; then bad "Neovim starts with errors"; else ok "Neovim starts"; fi

section "cron"
if [[ -L /etc/runit/runsvdir/default/cronie ]]; then ok "the service is on"; else bad "the cronie service is off"; fi
# Nothing boots in a container, so run just this service, under Void's own supervisor.
sudo mkdir -p /run/runit
sudo sh -c 'exec runsv /etc/sv/cronie >/tmp/runsv.log 2>&1' &
echo '* * * * * touch /tmp/cron-ran' | crontab - || bad "crontab refused a job"
for _ in {1..75}; do [[ -e /tmp/cron-ran ]] && break; sleep 1; done
if [[ -e /tmp/cron-ran ]]; then ok "cron runs a user's job"; else bad "cron ran nothing in 75 s: $(sudo sv status /etc/sv/cronie; cat /tmp/runsv.log)"; fi
crontab -r

section "daily job"
zsh -ic maint-install </dev/null || bad "maint-install"
if crontab -l | grep -F dotfiles-maint; then ok "scheduled in cron"; else bad "nothing in the crontab"; fi
timeout --foreground 1200 bash core/maint/dotfiles-maint.sh >/tmp/maint.log 2>&1 || bad "maint exited $?"
tail -n 80 /tmp/maint.log
if grep '✗' /tmp/maint.log; then bad "the daily job reported a failure"; else ok "daily job"; fi

exit "$rc"
