# Security Policy

This repo ships configuration only: a package list, shell, tmux and git settings for Void Linux,
and a `bootstrap.sh` that installs and links them. It runs no service and stores no
credentials. The shared code under `core/` is vendored; report problems there to
[`dotfiles-core`](https://github.com/dotgibson/dotfiles-core).

## Reporting a vulnerability

Use [private vulnerability reporting](https://github.com/dotgibson/dotfiles-Void/security/advisories/new)
rather than a public issue. If that is unavailable, open a public issue that asks for a private
contact and says nothing about the problem itself.

## What is in scope

- anything that lets unprivileged input influence what `bootstrap.sh` runs with `sudo`
- a way past the SHA-256 check on the downloads in `install/tool-assets.tsv`
- a path where bootstrap overwrites or deletes your files without its `.pre-dotfiles` backup
- a committed secret

Only `main` and the latest tag are supported.
