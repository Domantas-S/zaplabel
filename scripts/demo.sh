#!/bin/bash
# Builds the public demo, a folder of plain files for any web host, in target/demo. Run build.sh first.
set -euo pipefail
cd "$(dirname "$0")/.."
blood build zap.server.demo.main -o target/zaplabel-demo
rm -rf target/demo
target/zaplabel-demo build demo target/demo
