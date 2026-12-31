# Changelog

All notable changes to **dotfiles-Void** are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

This covers the Void layer only. The version of Core it carries is in
[`core.lock`](core.lock), and changes to Core are in dotfiles-core's own changelog.

## [Unreleased]

### Added

- **The Void Linux layer, terminal only.** `./bootstrap.sh` updates the system, installs the
  tools from `xbps`, links the shared configuration, turns on cron and makes zsh the login
  shell. For the glibc edition on x86_64 and aarch64; it refuses the musl edition.
