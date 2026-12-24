![GitHub Downloads (all assets, all releases)](https://img.shields.io/github/downloads/dariogriffo/prek-debian/total)
![GitHub Downloads (all assets, latest release)](https://img.shields.io/github/downloads/dariogriffo/prek-debian/latest/total)
![GitHub Release](https://img.shields.io/github/v/release/dariogriffo/prek-debian)
![GitHub Release Date](https://img.shields.io/github/release-date/dariogriffo/prek-debian)

<h1>
   <p align="center">
     <a href="https://prek.j178.dev/"><img src="https://github.com/dariogriffo/prek-debian/blob/main/prek-logo.png" alt="prek Logo" width="320" style="margin-right: 20px"></a>
     <a href="https://www.debian.org/"><img src="https://github.com/dariogriffo/prek-debian/blob/main/debian-logo.png" alt="Debian Logo" width="104" style="margin-left: 20px"></a>
     <br>prek for Debian
   </p>
</h1>
<p align="center">
 prek is a fast Git hook manager written in Rust: a drop-in alternative to pre-commit that reads your existing .pre-commit-config.yaml.
</p>

# prek for Debian

This repository contains build scripts to produce the _unofficial_ Debian packages
(.deb) for [prek](https://github.com/j178/prek/) hosted at [deb.griffo.io](https://deb.griffo.io)

Currently supported distros are:
- Debian Bookworm (v12), Trixie (v13), Forky (v14), Sid
- Ubuntu Jammy (22.04), Noble (24.04), Questing (25.10), Resolute (26.04), Stonking (26.10)

Supported architectures:
- amd64 (x86_64) - All distributions
- arm64 (aarch64) - All distributions
- ppc64el (powerpc64le) - All distributions
- riscv64 (riscv64gc) - All distributions except Debian Bookworm (no riscv64 port)

Upstream publishes no i386, armel, armhf or s390x Linux binaries, so those
architectures are not available.

The binaries are upstream's own glibc builds, repackaged unchanged (each
download is checked against the sha256 digest GitHub records for the release
asset). They only need `libc6` (glibc 2.16 on amd64, 2.17 on ppc64el, 2.28 on
arm64, 2.30 on riscv64, so every supported distribution) and `libgcc-s1`, plus
`git`, which prek drives for everything it does. Bash, zsh and fish
completions are generated from the binary and included, and upstream's
`THIRD_PARTY_NOTICES` is installed in `/usr/share/doc/prek`.

> ℹ️ **Hook environments live in your cache.** prek downloads hook
> repositories and the toolchains they need (Python through uv, Node.js, Go,
> Rust and others) on first use into `~/.cache/prek` (`PREK_HOME` moves it,
> `prek cache clean` empties it). Nothing is installed system-wide, and
> fetching hooks needs network access.

> ℹ️ **No `pre-commit` command.** The package installs only `/usr/bin/prek`.
> It does not provide `pre-commit`, so it can be installed next to Debian's
> and Ubuntu's own `pre-commit` package without a file conflict.

> ℹ️ **Updates come through apt.** `prek self update` only works for
> upstream's standalone installer (it needs that installer's receipt for the
> running binary); run from `/usr/bin` it refuses with an error and changes
> nothing.

This is an unofficial community project to provide a package that's easy to
install on Debian. If you're looking for the prek source code, see
[prek](https://github.com/j178/prek/).

## Install/Update

📖 **Step-by-step install guide:** [Debian](https://deb.griffo.io/install-latest-prek-in-debian.html) · [Ubuntu](https://deb.griffo.io/install-latest-prek-in-ubuntu.html)

### The Debian way

> ⚠️ **apt access requires a yearly subscription**
> ([deb.griffo.io](https://deb.griffo.io)). To use this tool for free, download
> the .deb from the [Releases](https://github.com/dariogriffo/prek-debian/releases) page
> and install it manually (see below).

```sh
sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://deb.griffo.io/EA0F721D231FDD3A0A17B9AC7808B4DD62C41256.asc | sudo gpg --dearmor --yes -o /etc/apt/keyrings/deb.griffo.io.gpg
echo "deb [signed-by=/etc/apt/keyrings/deb.griffo.io.gpg] https://deb.griffo.io/apt $(lsb_release -sc 2>/dev/null) main" | sudo tee /etc/apt/sources.list.d/deb.griffo.io.list
sudo apt update
sudo apt install -y prek
```

### Manual Installation

1. Download the .deb package for your architecture from
   the [Releases](https://github.com/dariogriffo/prek-debian/releases) page.
2. Install the downloaded .deb package.

```sh
sudo apt install ./<filename>.deb
```
## Updating

To update to a new version, just follow any of the installation methods above. There's no need to uninstall the old version; it will be updated correctly.

## Building

### Build for single architecture
```sh
./build.sh <prek_version> <build_version> <architecture>
# Example: ./build.sh 0.6.2 1 arm64
```

### Build for all architectures
```sh
./build.sh <prek_version> <build_version> all
# Example: ./build.sh 0.6.2 1 all
```

## Roadmap

- [x] Produce a .deb package on GitHub Releases
- [x] Set up a debian mirror for easier updates
- [x] Multi-architecture support (amd64, arm64, ppc64el, riscv64)

## Disclaimer

- This repo is not open for issues related to prek. This repo is only for _unofficial_ Debian packaging.
