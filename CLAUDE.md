# CLAUDE.md — dotfiles-Void

Project memory for Claude Code, auto-loaded every session. The rules every dotgibson repo
shares are vendored from Core and pulled in here:

@core/CLAUDE.fleet.md

This file says only what is true of this repo.

## What this repo is

The **OS-native layer for Void Linux**, community tier. The i3 desktop is opt-in
(`--desktop`). glibc edition only, on x86_64 and aarch64; `bootstrap_guard` refuses musl.
Packages come from `xbps`.

## The rules that bite

- **Rolling: update everything, then install.** `xbps-install -Syu xbps` always goes first,
  because xbps refuses any other work while its own update is waiting.
- **`up` has no cleanup step.** `xbps-remove -o` can remove the running kernel after a series
  change, so it stays a shortcut that asks.
- **Package names lie.** `jj` and `yq` are not the tools meant here (`jujutsu`, `yq-go`), and
  `tree-sitter-cli` is below the version Neovim's parsers need. Do not add it to
  `install/packages.txt`: a tool already on PATH stops the pinned download.
- **runit, not systemd.** A service is on when it is linked into
  `/etc/runit/runsvdir/default`. `/var/service` resolves only while runit runs.
- Ubuntu runners test only the links. `test/full-install.sh` in `void.yml` is the real test.

## Where things are

- `bootstrap.sh`, `install/packages.txt`, `install/desktop-packages.txt`, `os/`, `zsh/`: as in every OS repo
- `install/tool-assets.tsv`: pinned downloads for what Void lacks
- `test/`: `check-links.sh`, `check-packages.sh`, and `full-install*.sh` and
  `desktop.sh` (throwaway systems only)
- `core/`: vendored Core (read-only here)
