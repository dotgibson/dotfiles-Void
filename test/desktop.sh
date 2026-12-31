#!/bin/sh
# test/desktop.sh — sign in to the installed desktop over RDP, as a person would, and check it.
# Run as root by test/full-install.sh after `./bootstrap.sh --desktop`, on a throwaway machine
# only: it gives the test user a password. Pictures go to $1.
# shellcheck disable=SC2329  # called through wait_for
# shellcheck disable=SC2016  # single quotes: expanded in the session, not here
# shellcheck disable=SC2009  # the listing is for a person to read
set -u
grep -q '^ID="*void' /etc/os-release && [ "${GITHUB_ACTIONS:-${CI:-}}" = true ] || { echo "throwaway Void systems only" >&2; exit 1; }
shots="$1"
rc=0
ok() { echo "  ok   $*"; }
bad() { echo "  FAIL $*" >&2; rc=1; }
wait_for() { # wait_for <seconds> <command…>
  n=$1; shift
  while [ "$n" -gt 0 ]; do "$@" >/dev/null 2>&1 && return 0; sleep 1; n=$((n - 1)); done
  return 1
}
# In the RDP session: user tester, first display xrdp hands out.
user() { su -l tester -c "export DISPLAY=:10; $1"; }
running() { pgrep -u tester -x "$1"; }
shot() { user "import -window root /tmp/$1.png" && cp "/tmp/$1.png" "$shots/"; }
no_locker() { ! running i3lock; }

mkdir -p "$shots"
xbps-install -y xorg-server-xvfb freerdp3 ImageMagick procps-ng >/tmp/desktop-tools.log 2>&1 || { tail -n 20 /tmp/desktop-tools.log; exit 1; }
password=probe-only
echo "tester:$password" | chpasswd

for s in dbus elogind xrdp-sesman xrdp; do
  if sv status "/run/runit/runsvdir/current/$s" | grep '^run:'; then ok "$s runs"; else bad "$s does not run"; fi
done

Xvfb :99 -screen 0 1440x900x24 >/tmp/xvfb.log 2>&1 &
sleep 2
client="$(command -v xfreerdp3 || command -v xfreerdp)"
DISPLAY=:99 "$client" /v:127.0.0.1 /u:tester "/p:$password" /cert:ignore /size:1440x900 >/tmp/rdp.log 2>&1 &

if wait_for 60 running i3; then ok "an RDP login opens i3"; else bad "no i3 after an RDP login"; fi
for p in polybar picom xfce4-panel; do
  if wait_for 40 running "$p"; then ok "$p runs"; else bad "$p is not running"; fi
done
sleep 10
shot desktop

# Every OS in the fleet shows its own wallpaper: here Void's logo, so compare the middle of the
# screen with the picture drawn from it.
magick /home/tester/.cache/dotfiles/wallpaper-void-*.png -resize '1440x900^' -gravity center -extent 1440x900 +gravity -crop 340x340+550+280 +repage /tmp/wall.png
magick /tmp/desktop.png -crop 340x340+550+280 +repage /tmp/screen.png
diff="$(magick compare -metric RMSE /tmp/screen.png /tmp/wall.png null: 2>&1 | sed 's/.*(\(.*\)).*/\1/')"
if awk -v d="$diff" 'BEGIN { exit !(d ~ /^[0-9]/ && d + 0 < 0.05) }'; then ok "Void's logo is the wallpaper"; else bad "the desktop does not show Void's logo (difference: $diff)"; fi

# elogind made this a real session: its own runtime directory, and leave to shut the machine
# down. Over RDP the answer is "challenge", so the power menu asks for the password.
if tr '\0' '\n' <"/proc/$(pgrep -u tester -x i3)/environ" | grep -qx 'XDG_RUNTIME_DIR=/run/user/.*'; then ok "the session has its runtime directory"; else bad "elogind gave the session no runtime directory"; fi
can="$(user 'dbus-send --system --print-reply=literal --dest=org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager.CanPowerOff' 2>&1)"
case "$can" in *yes* | *challenge*) ok "elogind lets the user shut down, or asks:$can" ;; *) bad "elogind says about shutting down: $can" ;; esac

user 'cd ~/.config/polybar/scripts; for m in cpu memory disk battery; do ./load.sh $m; done; ./net.sh; sleep 2; ./load.sh cpu; ./net.sh' | tee /tmp/bar.txt
if [ "$(grep -c '%{F#.*[0-9]' /tmp/bar.txt)" -ge 4 ] && grep -q '↓.*↑' /tmp/bar.txt; then ok "the bar's readouts"; else bad "the bar's readouts"; fi

# Symbols Core prints that the Nerd Font lacks: without a fallback font they are empty boxes.
for c in 2756 2718 2728; do
  if [ -n "$(user "fc-list ':charset=$c' family")" ]; then ok "a font has U+$c"; else bad "no font has U+$c"; fi
done

user 'i3-msg exec ~/.config/i3/term' >/dev/null
if wait_for 30 running alacritty; then ok "the terminal opens"; else bad "the terminal does not open"; fi
sleep 8
user "tmux send-keys -t desktop 'printf \"\\342\\235\\226 \\342\\234\\230 \\342\\234\\250\\\\n\"' Enter" # draws them, for the picture
sleep 2
shot terminal
if user 'tmux -u capture-pane -p -t desktop' | grep -q '??'; then bad "the prompt's symbols show as question marks"; else ok "the prompt draws its symbols"; fi

# Locking must also unlock: a wrong set-up here locks people out of their own session.
# From inside the session, as the bar does it: elogind only locks for a process of its session.
user 'i3-msg exec "~/.config/polybar/scripts/power-menu.sh lock"' >/dev/null
if wait_for 15 running i3lock; then
  sleep 2
  user "xdotool type --delay 80 $password; xdotool key Return"
  if wait_for 15 no_locker; then ok "the lock opens with the password"; else bad "the lock does not open with the password"; fi
else
  bad "the lock item starts no locker"
fi

if [ "$rc" != 0 ]; then
  for f in /tmp/rdp.log /var/log/xrdp.log /var/log/xrdp-sesman.log /home/tester/.xsession-errors /home/tester/.xorgxrdp.10.log; do
    [ -r "$f" ] && { echo "--- $f"; tail -n 40 "$f"; }
  done
  ps -eww -o user,pid,comm,args | grep -E 'xrdp|Xorg|i3|polybar|picom|xfce' | head -30
fi
kill %2 %1 2>/dev/null
exit "$rc"
