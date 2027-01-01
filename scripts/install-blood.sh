#!/bin/bash
# Usage: install-blood.sh FOLDER
# Downloads the Blood version this project is pinned to, checks it, and unpacks it in FOLDER. For CI.
# On your own computer, use Blood's own installer.
set -euo pipefail
out=${1:?folder}
version=0.0.29
case "$(uname -s)-$(uname -m)" in
  Linux-x86_64) name=linux-x86_64 sum=9b79537d6096747979ea1d63d92a14aacd4a041ab8e1b4c6e8e74329ab421083 ;;
  Darwin-arm64) name=macos-arm64 sum=f9d08c66232ecf20ac9b57653e9556fd1f21e956e72cae2ba7cf829e303e7e86 ;;
  *) echo "no Blood checksum for $(uname -sm)" >&2; exit 1 ;;
esac
mkdir -p "$out"
archive="$out/blood.tar.gz"
curl -fsSL --proto '=https' --retry 3 -o "$archive" "https://github.com/anomalyco/blood/releases/download/v$version/blood-$version-$name.tar.gz"
echo "$sum  $archive" | shasum -a 256 -c -
tar -xzf "$archive" -C "$out"
"$out/blood" --version
