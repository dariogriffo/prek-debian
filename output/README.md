<div align="center">

# prek

**A fast Git hook manager, a drop-in alternative to pre-commit.**

![GitHub Release](https://img.shields.io/github/v/release/j178/prek?display_name=tag)
![GitHub License](https://img.shields.io/github/license/j178/prek)

</div>

## About

prek runs the hooks a project defines (formatters, linters, secret
scanners or any command) before each commit, on demand, or in CI. It reads
existing `.pre-commit-config.yaml` files unchanged, as well as its own
`prek.toml`, so it replaces pre-commit without touching a project's setup.
It is a single Rust binary with no Python runtime, runs hooks in parallel,
handles monorepos with nested configurations and ships common hooks built
in (`prek util list-builtins`).

Quick start in a repository that already has a pre-commit configuration:

```sh
prek install          # install the Git hook
prek run --all-files  # run every hook once
```

**Where things go.** Hook repositories and the toolchains they need (Python
through uv, Node.js, Go, Rust and others) are downloaded on first use into
your cache, `~/.cache/prek` (set `PREK_HOME` to move it; `prek cache clean`
empties it). Nothing is installed system-wide. Fetching hooks needs network
access.

**pre-commit.** This package installs only the `prek` command. It does not
provide a `pre-commit` command, so it can sit next to Debian's `pre-commit`
package.

**Updates.** `prek self update` only works for upstream's standalone
installer and refuses to run here: updates come through apt.

Bash, zsh and fish completions are included.

**[Read the documentation](https://prek.j178.dev/)**
