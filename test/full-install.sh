#!/bin/sh
# test/full-install.sh — install everything on a throwaway Void system and check it.
# Run as root by .github/workflows/void.yml. It creates a user and changes sudoers, so never
# run it on a machine you keep; it refuses unless CI says it is one.
set -eu
grep -q '^ID="*void' /etc/os-release || { echo "Void only" >&2; exit 1; }
[ "${GITHUB_ACTIONS:-${CI:-}}" = true ] || { echo "throwaway machines only (CI is not set)" >&2; exit 1; }
[ "$(id -u)" = 0 ] || { echo "needs root" >&2; exit 1; }

# The image is smaller than an installed Void (no bash, no sudo), so fill it up to the base
# system first. Then README.md's commands, and a user like the one Void's installer makes.
xbps-install -Syu xbps
xbps-install -yu
xbps-install -y base-container-full
# An installed Void also has the language that /etc/locale.conf names.
sed -i 's/^#en_US.UTF-8/en_US.UTF-8/' /etc/default/libc-locales
xbps-install -y glibc-locales
xbps-install -Syu git
echo '%wheel ALL=(ALL:ALL) NOPASSWD: ALL' >/etc/sudoers.d/wheel
useradd -m -G wheel -s /bin/bash tester

# A copy the user owns, as a clone would be.
cp -R "$(pwd)" /home/tester/dotfiles-Void
chown -R tester /home/tester/dotfiles-Void
su -l tester -c 'cd ~/dotfiles-Void && bash test/full-install-user.sh'
shell="$(getent passwd tester | cut -d: -f7)"
case "$shell" in
*/zsh) echo "zsh is the login shell" ;;
*) echo "FAIL: zsh is not the login shell: $shell" >&2; exit 1 ;;
esac

# The desktop, once the vendored Core has runit's part of it (bootstrap.sh says when).
if su -l tester -c 'cd ~/dotfiles-Void && ./bootstrap.sh --help' | grep -q -- '^  --desktop'; then
  # Its services need runit. Nothing boots in a container, so start what Void starts at the end
  # of a boot, without the console logins and device events a container does not have.
  rm -f /etc/runit/runsvdir/default/agetty-* /etc/runit/runsvdir/default/udevd
  /etc/runit/2 >/tmp/runit.log 2>&1 &
  su -l tester -c 'cd ~/dotfiles-Void && test/check-packages.sh install/desktop-packages.txt && ./bootstrap.sh --desktop && ./bootstrap.sh --desktop' || {
    echo '--- the services said:'; cat /tmp/runit.log
    exit 1
  }
  sh test/desktop.sh "$(pwd)/desktop-pictures"
else
  echo "no desktop yet: this Core does not have runit's part"
fi
