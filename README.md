<!-- Back to top link -->
<a id="readme-top"></a>

<!-- Project Shields -->
<div align="center"><nobr>

[![dotgibson][dotgibson-shield]][dotgibson-url]<!--
-->[![CI][ci-shield]][ci-url]<!--
-->![Last Commit][lastcommit-shield]<!--
-->[![Contributors][contributors-shield]][contributors-url]<!--
-->[![Forks][forks-shield]][forks-url]<!--
-->[![Stargazers][stars-shield]][stars-url]<!--
-->[![Issues][issues-shield]][issues-url]<!--
-->[![MIT License][license-shield]][license-url]

</nobr></div>

# dotfiles-Void

The Void machine repo. Vendors [Core](../dotfiles-core) under `core/`
and adds the Void-native layer (`os/void.zsh`, package manager, paths).

## The capability declaration

`os/void.capabilities` tells Core how THIS archive updates: the package-manager
verbs, the scheduler, and which tools are opt-in here. Core's `up`, its maintenance
runner and `core-doctor` all dispatch through it, so it is the file that stops Core
from carrying Void knowledge it has no business having.

**The scaffold shipped Fedora's values.** Replace them —
`core/PORTING-MATRIX.md` §"Package-manager commands" tabulates every archive, and
`core/examples/os.capabilities.example` documents every key. Then:

```bash
core/scripts/check-capabilities.sh os/void.capabilities
```

In this schema an **omission is a statement**: no `PKG_ASSUME_YES` means never
auto-confirm, no `PKG_UPGRADE_PARTIAL` means `up -i` refuses, and no
`MAINT_UNATTENDED_UPGRADE` means the scheduled runner will not apply system upgrades
here. Leave a key out to mean those things; do not add one to be helpful.

## Install

```bash
./bootstrap.sh
```

## Gates

`make help` lists every target. The seven that exist in every repo vendoring Core —
`help`, `lint`, `check`, `dry-run`, `packages-check`, `core-verify`, `test` — are
the fleet's Makefile vocabulary (dotfiles-core's `VENDORING.md` — the source repo, it is
not vendored into `core/` — § "The `make` vocabulary, and the
test floor"); keep those names and add your own beside them. `make test` runs `test/`,
which `.github/workflows/test.yml` also runs on **default-branch pushes and pull
requests** (its filter is `branches: [main, master]` — a feature-branch push with no PR
open runs nothing); `make lint` runs the
blocking legs of Core's reusable lint gate with whatever tools are on PATH — a leg whose
tool is not installed says so and skips — while `.github/workflows/lint.yml` calls the
gate itself, with pinned tool versions and its advisory legs, and is the verdict.
`packages-check` is a stub until this repo has an `install/packages.txt`.

## Update Core

Core is fanned out **from Core**, not pulled from here. A raw `git subtree pull` moves
`core/` but not `core.lock`, and `core-integrity` then reports this tree as TAMPERED.

Normally a sync arrives as a PR from Core's fan-out and you just merge it. To run one
by hand, from a `dotfiles-core` checkout:

```bash
./scripts/sync-core.sh dotfiles-Void   # materializes core/ AND stamps core.lock
```

Then, in this repo:

```bash
./bootstrap.sh          # re-link any new/changed Core files
```

<!-- Markdown Links & Images -->
[dotgibson-shield]: https://img.shields.io/github/v/release/dotgibson/dotfiles-core?style=plastic&label=dotgibson&labelColor=181717&logo=data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAIAAAD8GO2jAAAF1klEQVR4nLSWbUxT7RnHr9PT09MXSltaoC9QXkqR16Iwhb0Iw8VYYE7jPri5aBaZzpmFZbpolpn4QeMyM%2BM%2B7MVt0Q9LNJIlxCzqxGWS6aKAig51vBQKIi3QltpCS0%2Fbc879pD1N3%2Bnz4fG5Pl2977v%2F331d131f5%2BZrddWQZAgAgy9uCRlefICzT6GeIsP%2FXF15kahmu9JglGmLRQoRQdIQWgu77BuWGe%2Fo%2BOqym8odApaWomTT1%2Bl2HqirahaTuJ9kQMggkgYhDRGfRiQDZBi9fuf52%2BD7l1b3ZhRcmq%2FMnBHmibuO7fvWoTalVoDjQRwL8RGgEOtzB0MbtBDnkRjGR0AgTK%2BQfNukr1LKXlhXKZpJSxTKGoFSq9vf16tQ8%2FiEh094Vu0L449mLGMup20DRWuFYVCiFm%2BvU36nTbOlMB%2BnCDxIOBzhvv6nFpc3TS0dUKDRHzh1Jk9O8wlPYN326Oa%2FJobnN8shAOxqKjrdXa8WSnGKWPewR%2FuHLG5P8oKUFJHi%2FH19F6UKEQ%2BnbJap27%2B%2BtWR15VAHgLkV%2F%2F0xW6OuQCfNE4PgmyX6f0xZKYbJDuj43lmtoYqHU%2FaZdwNXr4eoUG51zqgw%2B%2FCtrbm0UCeRynBhqVj2YC4RNC%2FuqStbKkydAODzeO7%2B6QYTpnOIYgB729R729RY9DAGafb0wDOHLwAA5vKK1mJNFoCpsxeLLn%2Fy91uU359719%2FfVXL%2BSM35IzU9rcXciCcQujz0imOfbGhOB0jkGo2hFQBW7Quzr0Zzq6vyBT%2FuKY%2BHErfBmQWLK1Lhr6l1OkleCqC0poPb%2FuTwv3OrA8DPDhgkokgLmLX77o86kqcGJmaj5xjr1JWlAAr1Js75MDEGAAI%2B1mvWX%2F1JY29XmYDPS5ZoNsrM24si1xSh3%2FRbGBYlz%2F73g41ztqliqYv1onyVHgDocMjjXASAKycavlqnZBHa2ajcasjv%2B8MbAPhRV9nI5MezB41crIPPHWOW9Gtl9XhDDCMCokIqSwGQ4shvyucFhEQCnqlSdm9k%2BdKt6XM%2FqO7aof7t8YbIIW5SHdpVIhUTAOAP0L8bmM3MHgJwByidQCgnhSmAqOEYnQ8AgRBr%2FuUzKsgggIs3pyVCfkeTCgAmFtaNOgm39C%2F3511r2W8JYvIAJbIaAwQ3vKAEoVgRaTQIBYKxqxgMs6euvdUXiQDgeHd5rV7K1fb2kC2rOgaYghQBMJ5grI3HUGuuhQiNIOWq8sy%2FLTgCKplgT0ZtCyprWw7%2FvKCyNr6yQqYg8cim59a9KQDnwv84R1%2F99UwAzsMya4vxeOYLN7YePGG%2BcAPjxXS%2BoavknFfOlRTAh8nHKNqLa1v2ZwK6dxQZtHk5ahu3%2FcYmLsoh%2B%2FsUgN%2BztDQzEvkYFBurGnan%2FS1%2B1P98L1FbxLIPzh193X%2FtwbmjiGUBYHd5nVFRCABPlxdtfh%2B3LHGKxof%2Bqo90C6yj58yi9Tm1kWjr94ZXsGhTuDuynAx2z0245yY4X06Kf9HWFd0N%2BuPbsUR64%2B3a57Erig2qIoOIlJSUNE69GWTZRFufXvRNL%2Fo2ywyJE1fMP6xWqHBEP5yfvP7%2FbAAAsFufG01mkVCqkGvLyrbNTD2mw9kfDckmE0oudx9rUZfhiF5Zd%2F%2F00QDF0NkBTJhanB3e0riHJIRKhXarqWfdu%2Bx0WnOot1ftuNR90lhQzEO0L7B2YvCm3b%2BWNI%2ByffSLq757%2BPcquYaIvBtgdcXycuzO9MzTFdccd9IwDNMVlDaXbzPXtxsVhQRDEQzl8i6d%2Buf12Y%2BONDVMo6vOfHWJxHLz3l811u8WAEZABCNAAHSI8n8k2HABKRJjLJ8JECxFMAE%2BHXhiGb7yn35vcCNDKVsEcSuv%2BEpn%2B7Etla0CwAQIOBLBhrkt85kAnwm8mX95e%2FTOa9vUZiIxQI43r0Kura9uN5SYNMoyuVDGZ2nK73C65iy28Rezo44152bSKYAvz3ifVA1lDn0WAAD%2F%2F%2FWvXexgMwqgAAAAAElFTkSuQmCC
[dotgibson-url]: https://github.com/dotgibson/dotfiles-core/releases/latest
[ci-shield]: https://img.shields.io/github/check-runs/dotgibson/dotfiles-Void/main?style=plastic&logo=githubactions&logoColor=white&label=CI
[ci-url]: https://github.com/dotgibson/dotfiles-Void/actions/workflows/lint.yml
[lastcommit-shield]: https://img.shields.io/github/last-commit/dotgibson/dotfiles-Void?branch=main&style=plastic&logo=git&logoColor=white
[contributors-shield]: https://img.shields.io/github/contributors/dotgibson/dotfiles-Void.svg?style=plastic&logo=github
[contributors-url]: https://github.com/dotgibson/dotfiles-Void/graphs/contributors
[forks-shield]: https://img.shields.io/github/forks/dotgibson/dotfiles-Void.svg?style=plastic&logo=github
[forks-url]: https://github.com/dotgibson/dotfiles-Void/network/members
[stars-shield]: https://img.shields.io/github/stars/dotgibson/dotfiles-Void.svg?style=plastic&logo=github
[stars-url]: https://github.com/dotgibson/dotfiles-Void/stargazers
[issues-shield]: https://img.shields.io/github/issues/dotgibson/dotfiles-Void?style=plastic&logo=github
[issues-url]: https://github.com/dotgibson/dotfiles-Void/issues
[license-shield]: https://img.shields.io/github/license/dotgibson/dotfiles-Void.svg?style=plastic
[license-url]: https://github.com/dotgibson/dotfiles-Void/blob/main/LICENSE
