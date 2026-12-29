#!/usr/bin/env roc-stable
app [main!] {
	cli: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst",
	roc: "nightly-2026-11-27-f79ae91",
}

import cli.Cmd
import cli.OsStr

## Run the playground against the host compiler.
main! = |args| Cmd.call!("sh", ["-c", launch, "playground"].map(OsStr.from_str).concat(args))

# The published signals tool depends on basic-cli 0.28.1. Resolve its
# platform to the same release as playground/signals.roc.
launch =
	\\set -eu
	\\cd playground
	\\case "$1" in
	\\    expects) exec roc test main.roc ;;
	\\    check-build|build) set -- build --no-prerender ;;
	\\    serve|test) ;;
	\\    *) exit 2 ;;
	\\esac
	\\exec roc run --replace-dep "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst" "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" signals.roc "$@"
