#!/usr/bin/env bash
# test/check-packages.sh — is install/packages.txt well-formed, and does every name in it
# still exist in the Void repository? Installs nothing.
#
# The duplicate check runs anywhere. Resolution needs xbps, so it runs on Void only: the
# void workflow runs it in a container.
#
# Exit codes: 0 fine (or not Void) · 1 could not check · 2 a name failed.
set -uo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." || exit 1
# shellcheck source=core/lib/ux.sh
source core/lib/ux.sh || exit 1
# shellcheck source=core/lib/bootstrap-lib.sh
source core/lib/bootstrap-lib.sh || exit 1

manifest="${1:-install/packages.txt}"
# The same parser bootstrap.sh uses, so this checks the names that would be installed.
pkgs=()
blib_read_pkgs_into pkgs "$manifest" || exit 1
((${#pkgs[@]})) || {
  echo "$manifest parsed to zero package names" >&2
  exit 1
}
echo "$manifest: ${#pkgs[@]} names"

rc=0
dupes="$(printf '%s\n' "${pkgs[@]}" | sort | uniq -d)"
if [[ -n "$dupes" ]]; then
  printf 'listed twice:\n%s\n' "$dupes" >&2
  rc=2
fi

if ! grep -qE '^ID="?void"?$' /etc/os-release 2>/dev/null; then
  echo "not Void: names not looked up (the void workflow does that)"
  exit "$rc"
fi

# An empty catalogue would call every name missing. That is not an answer.
if [[ -z "$(xbps-query -R -p pkgver xbps 2>/dev/null)" ]]; then
  echo "xbps has no catalogue yet: run 'sudo xbps-install -S' first" >&2
  exit 1
fi
missing=()
for p in "${pkgs[@]}"; do
  [[ -n "$(xbps-query -R -p pkgver "$p" 2>/dev/null)" ]] || missing+=("$p")
done
if ((${#missing[@]})); then
  printf 'not in the Void repository (renamed, dropped, or not built for this CPU):\n' >&2
  printf '    %s\n' "${missing[@]}" >&2
  echo "Look for a new name with 'xbps-query -Rs', or at https://github.com/void-linux/void-packages" >&2
  exit 2
fi
echo "all names resolve"
exit "$rc"
