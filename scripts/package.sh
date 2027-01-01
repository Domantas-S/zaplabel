#!/bin/bash
# Builds the app and packs it for download: target/release/zaplabel-VERSION-SYSTEM.tar.gz and its checksum.
set -euo pipefail
cd "$(dirname "$0")/.."
# By default, Blood builds for processors from about 2013 on. This runs on any.
export BLOOD_CPU=generic
scripts/build.sh
version=$(target/zaplabel --version | awk '{ print $NF }')
case "$(uname -s)-$(uname -m)" in
  Linux-x86_64) system=linux-x86_64 ;;
  Darwin-arm64) system=macos-arm64 ;;
  *) echo "no release for $(uname -sm)" >&2; exit 1 ;;
esac
name="zaplabel-$version-$system"
mkdir -p target/release
work=$(mktemp -d)
trap 'rm -rf "${work:?}"' EXIT
mkdir -p "$work/$name/samples"
cp target/zaplabel target/app.wasm README.md LICENSE "$work/$name/"
cp -R public "$work/$name/public"
# Only files in the repository, so nobody's labels are packed by accident.
git ls-files fixtures/messages fixtures/interviews fixtures/suggestions | while read -r f; do
  mkdir -p "$work/$name/samples/$(basename "$(dirname "$f")")"
  cp "$f" "$work/$name/samples/$(basename "$(dirname "$f")")/"
done
chmod -R u=rwX,go=rX "$work/$name"
tar -czf "target/release/$name.tar.gz" -C "$work" "$name"
(cd target/release && shasum -a 256 "$name.tar.gz" > "$name.tar.gz.sha256")
echo "target/release/$name.tar.gz"
