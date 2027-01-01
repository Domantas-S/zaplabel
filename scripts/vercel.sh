#!/bin/bash
# Usage: vercel.sh install | build
# Builds the website on Vercel, whose machines run Amazon Linux 2023. vercel.json calls this.
set -euo pipefail
cd "$(dirname "$0")/.."
tools=/tmp/blood
export PATH="$tools:/usr/lib64/llvm20/bin:$PATH" BLOOD_TOOLCHAIN=local
case ${1:-} in
  install)
    dnf install -y -q clang20 lld20 perl-Digest-SHA
    scripts/install-blood.sh "$tools"
    ;;
  build) scripts/build.sh && scripts/site.sh ;;
  *) echo "usage: scripts/vercel.sh install | build" >&2; exit 2 ;;
esac
