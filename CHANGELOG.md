# Changelog

All notable changes to **dotfiles-Void** are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

This covers the Void layer only. The version of Core it carries is in
[`core.lock`](core.lock), and changes to Core are in dotfiles-core's own changelog.

## [Unreleased]

### Added

- **The Void Linux layer.** `./bootstrap.sh` updates the system, installs the
  tools from `xbps`, links the shared configuration, turns on cron and makes zsh the login
  shell. For the glibc edition on x86_64 and aarch64; it refuses the musl edition.
- **The desktop** (`./bootstrap.sh --desktop`, `install/desktop-packages.txt`): i3, the
  three-island bar and a translucent terminal, reached over RDP, with Void's logo as the
  wallpaper. xrdp is built from pinned source, because Void has no package for it. The flag
  appears with the next Core release. The `void` workflow signs in over RDP and checks the
  bar, the wallpaper, a terminal, and locking and unlocking.

### Changed

- Running `./bootstrap.sh` again installs only what is missing, so `xbps` no longer prints an
  error for every package that is already there.

### Fixed

- **The prompt's ❖ and ✘, and the ✨ in Core's update line, no longer show as empty boxes** on
  the desktop. The terminal font lacks them, so two fallback fonts are installed too. Run
  `./bootstrap.sh --desktop` again to get them.
- **Typed letters no longer double inside tmux** (`p` showed as `ppwd`). Void does not install
  the description of tmux's terminal, so zsh could not move the cursor back to draw its
  suggestion. `ncurses-term` is now in the package list; run `./bootstrap.sh` again to get it.
