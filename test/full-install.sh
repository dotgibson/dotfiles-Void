#!/bin/sh
# test/full-install.sh — install everything on a throwaway Void system and check it.
# Run as root by .github/workflows/void.yml. It creates a user and changes sudoers, so never
# run it on a machine you keep; it refuses unless CI says it is one.
set -eu
grep -q '^ID="*void' /etc/os-release || { echo "Void only" >&2; exit 1; }
[ "${GITHUB_ACTIONS:-${CI:-}}" = true ] || { echo "throwaway machines only (CI is not set)" >&2; exit 1; }
[ "$(id -u)" = 0 ] || { echo "needs root" >&2; exit 1; }

# README.md's command for a new machine, then a user like the one Void's installer makes.
xbps-install -Syu xbps
xbps-install -Syu git
command -v sudo >/dev/null || xbps-install -y sudo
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
