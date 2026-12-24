#!/bin/sh
# Generate prek's shell completions into a package root.
#
# Usage: gen-completions.sh <prek-binary> <package-root>
#
# Used by build_debian.sh (Docker path) and debian/rules (source path), so the
# two packages ship identical completions. They come from clap's dynamic
# completion engine (prek util generate-shell-completion <shell>): the scripts
# call `prek` itself at completion time, so they also complete hook ids.
set -eu

BIN=$1
ROOT=$2

BASH_DIR="$ROOT/usr/share/bash-completion/completions"
ZSH_DIR="$ROOT/usr/share/zsh/vendor-completions"
FISH_DIR="$ROOT/usr/share/fish/vendor_completions.d"
mkdir -p "$BASH_DIR" "$ZSH_DIR" "$FISH_DIR"

# Run with an empty environment so no PREK_* variable from the build host
# leaks in. Write to files, never to a pipe that may close early: clap panics
# on EPIPE.
env -i "$BIN" util generate-shell-completion bash > "$BASH_DIR/prek"
env -i "$BIN" util generate-shell-completion zsh > "$ZSH_DIR/_prek"
env -i "$BIN" util generate-shell-completion fish > "$FISH_DIR/prek.fish"

# Fail loudly if the output format changes or a shell goes missing.
grep -q 'complete .*-F _clap_complete_prek prek$' "$BASH_DIR/prek"
grep -q '^#compdef prek$' "$ZSH_DIR/_prek"
grep -q '^complete .*--command prek ' "$FISH_DIR/prek.fish"

chmod 644 "$BASH_DIR/prek" "$ZSH_DIR/_prek" "$FISH_DIR/prek.fish"
