#!/usr/bin/env bash
# dotfiles-Void/bootstrap.sh
# ──────────────────────────────────────────────────────────────────────────────
# Provision a Void Linux box from binary packages and wire up the dotfiles. Idempotent, safe
# to re-run. This is the OS-NATIVE layer; Core (zsh/tmux/nvim/git) is vendored under core/.
#
# SHAPE: this file DECLARES what it is and DEFINES the hooks that are Void's, then hands
# over to Core's bootstrap driver, blib_main (core/lib/bootstrap-lib.sh): the flag loop, the
# escalator, the sudo keepalive, the Core symlinks, the os/ overlays, the ~/.zshrc loader,
# the login shell and the closing report all run from that one definition.
#
# BEFORE THE FIRST RUN: a new Void system has no git. README.md ("Getting Started") has the
# command.
# ──────────────────────────────────────────────────────────────────────────────
# `-E` so the ERR trap below fires inside functions too.
set -eEuo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"

# ── what this bootstrap IS (read by blib_main) ────────────────────────────────
# shellcheck disable=SC2034  # read by the vendored driver, which shellcheck cannot see
BOOTSTRAP_NAME="Void"
# shellcheck disable=SC2034
BOOTSTRAP_OS=void
# A package that did not install is exit 1: a skipped name is a rename or a drop.
# shellcheck disable=SC2034
BOOTSTRAP_STRICT_DEFAULT=1
# shellcheck disable=SC2034
BLIB_STRICT_WHY="a package that did not install is exit 1 here, always"

# shellcheck disable=SC2329  # the hooks below are called by the vendored driver
bootstrap_usage() {
  cat <<'USAGE'
bootstrap.sh — provision a Void Linux box and wire up dotfiles.

  ./bootstrap.sh                 full: packages + cron + symlinks + zsh as the login shell
  ./bootstrap.sh --links-only    just (re)create symlinks (no xbps)
  ./bootstrap.sh --dry-run       preview EVERYTHING, change nothing

For the glibc edition of Void, on x86_64 and aarch64.

Exit codes: 0 wired and every install completed · 1 wired, but something did not
  install (listed above the exit line) · 2 usage.
USAGE
}

# ── vendored core/ present? (inline: can't source a lib out of core/ before this) ─
for _req in core/zsh/loader.zsh core/lib/ux.sh core/lib/bootstrap-lib.sh; do
  [[ -e "$DOTFILES/$_req" ]] || {
    echo "vendored core/ missing or incomplete (need $_req) — run make sync in dotfiles-core" >&2
    exit 1
  }
done
unset _req
# shellcheck source=core/lib/ux.sh
source "$DOTFILES/core/lib/ux.sh"
# shellcheck source=core/lib/bootstrap-lib.sh
source "$DOTFILES/core/lib/bootstrap-lib.sh"

# Fail loud and located. The BASH_SUBSHELL guard matters: `-E` carries the trap into
# substitutions, where a `read` returning 1 at EOF is normal. A `return N` is the driver
# handing its verdict up, and it has already said why.
_bootstrap_err() {
  local rc="$1" line="$2" cmd="$3"
  ((BASH_SUBSHELL > 0)) && return 0
  [[ "$cmd" == return* ]] && return 0
  blib_warn "bootstrap FAILED (exit $rc) at ${BASH_SOURCE[0]}:${line}: ${cmd}"
  exit "$rc"
}
trap '_bootstrap_err "$?" "$LINENO" "$BASH_COMMAND"' ERR

# ── guard ─────────────────────────────────────────────────────────────────────
# Only a run that would INSTALL needs Void. Links and previews are allowed anywhere, so
# `make test` proves the wiring on any Linux runner.
# shellcheck disable=SC2329
bootstrap_guard() {
  local why="" arch
  if ! grep -qE '^ID="?void"?$' /etc/os-release 2>/dev/null; then
    why="This bootstrap targets Void Linux, and /etc/os-release does not say ID=void."
  else
    arch="$(xbps-uhelper arch)"
    case "$arch" in
    x86_64 | aarch64) ;;
    *-musl) why="This is Void's musl edition ($arch). Only the glibc edition is supported: several of the tools have no musl build." ;;
    *) why="Only 64-bit Intel/AMD (x86_64) and ARM (aarch64) are supported; this is $arch." ;;
    esac
  fi
  [[ -n "$why" ]] || return 0
  if ((BLIB_LINKS_ONLY)) || _blib_dry; then
    blib_warn "$why Going on, because this run installs nothing."
    return 0
  fi
  echo "$why" >&2
  exit 1
}

# ── the package list ──────────────────────────────────────────────────────────
# blib_read_pkgs_into, not mapfile over a process substitution: that would lose the read's
# exit status and turn a missing list into an empty one.
PKGS=()
_void_packages() {
  blib_read_pkgs_into PKGS "$DOTFILES/install/packages.txt" || exit 1
  ((${#PKGS[@]})) || {
    blib_warn "no packages parsed from $DOTFILES/install/packages.txt — refusing to continue"
    exit 1
  }
}

# _void_install <name>… — install what is missing. xbps reports a package that is already there
# as an error, and installs nothing at all when one name is unknown: hence the check first, and
# the retry one by one, which records what is missing.
_void_install() {
  local p
  local -a want=()
  for p in "$@"; do
    xbps-query "$p" >/dev/null 2>&1 || want+=("$p")
  done
  if ((${#want[@]} == 0)) || blib_priv xbps-install -y "${want[@]}"; then
    blib_ok "packages installed ($# requested, ${#want[@]} new)"
    return 0
  fi
  blib_say "bulk install hit a snag — retrying package by package"
  for p in "${want[@]}"; do
    blib_priv xbps-install -y "$p" ||
      blib_note_fail "package '$p' — did not install; it may be renamed or dropped: xbps-query -Rs $p"
  done
}

# What Void does not package. Each is a pinned, SHA-256-checked download into ~/.local/bin,
# and one already on PATH is left alone. Nothing upgrades them but a new pin.
_void_downloads() {
  blib_install_tool_assets viddy jnv
  BLIB_TOOL_ASSETS="$DOTFILES/install/tool-assets.tsv" blib_install_tool_assets tree-sitter sesh op shellcheck
}

# ── cron, for the daily job ───────────────────────────────────────────────────
# A Void service runs once it is linked into the runlevel. The runlevel's own directory, not
# /var/service: that one only resolves while runit is running (not in a chroot).
_void_cron_service() {
  local runlevel=/etc/runit/runsvdir/default s
  if [[ ! -d "$runlevel" ]]; then
    _blib_dry || blib_warn "no runit on this system — cron is installed but not started"
    return 0
  fi
  for s in cronie crond dcron fcron; do
    [[ -L "$runlevel/$s" ]] || continue
    blib_ok "cron is already on ($s)"
    return 0
  done
  if _blib_dry; then
    blib_say "would turn on the cronie service"
  elif blib_priv ln -s /etc/sv/cronie "$runlevel/"; then
    blib_ok "cron is on (the cronie service)"
  else
    blib_note_fail "cron — could not turn it on; retry: ${BLIB_SU:+$BLIB_SU }ln -s /etc/sv/cronie /var/service/"
  fi
}

# shellcheck disable=SC2329
bootstrap_check() {
  _blib_dry || return 0
  _void_packages
  blib_say "would run: xbps-install -Syu, then install ${#PKGS[@]} packages from install/packages.txt"
  blib_say "would install: ${PKGS[*]}"
  _void_downloads
  _void_cron_service
}

# shellcheck disable=SC2329
bootstrap_provision() {
  _void_packages
  # Everything first, new packages second: Void is rolling, and a package built against newer
  # libraries than the installed ones is refused. xbps itself goes before the rest, or it
  # refuses too.
  blib_say "full system update"
  blib_priv xbps-install -Syu xbps
  blib_priv xbps-install -yu

  blib_say "packages (${#PKGS[@]} from install/packages.txt)"
  _void_install "${PKGS[@]}"

  _void_downloads
  _void_cron_service
}

# ── the desktop (opt-in: ./bootstrap.sh --desktop) ────────────────────────────
# Declaring this is what turns Core's --desktop on: the packages here, then Core installs the
# fonts, enables the services and links the configs. Only on a Core whose desktop knows runit;
# on an older one the flag stays unknown instead of leaving half a desktop.
if grep -q runit "$DOTFILES/core/lib/desktop-lib.sh" 2>/dev/null; then
  # shellcheck disable=SC2329
  bootstrap_desktop() {
    local -a pkgs=()
    blib_read_pkgs_into pkgs "$DOTFILES/install/desktop-packages.txt" || {
      blib_note_fail "desktop: install/desktop-packages.txt is not readable — no desktop packages installed"
      return 0
    }
    blib_say "desktop packages (${#pkgs[@]} from install/desktop-packages.txt)"
    _void_install "${pkgs[@]}"
    blib_build_xrdp
  }
fi

# ── this repo's own links ─────────────────────────────────────────────────────
# shellcheck disable=SC2329
bootstrap_wire_post_loader() {
  blib_link "$DOTFILES/zsh/zshenv.zsh" "$HOME/.zshenv"
  blib_link "$DOTFILES/zsh/zprofile.zsh" "$CONFIG/zsh/.zprofile"
  # Void installs yq-go's command as `yq-go`. Core and every other machine call it `yq`.
  if [[ -x /usr/bin/yq-go ]]; then
    blib_link /usr/bin/yq-go "$HOME/.local/bin/yq"
  fi
}

# shellcheck disable=SC2329
bootstrap_closing() { # <degraded 0|1>
  # shellcheck disable=SC2034  # read by the driver's closing line
  BLIB_NEXT_HINT="open a new shell or: exec zsh — then verify with:  core-doctor"
  return 0
}

blib_main "$@"
