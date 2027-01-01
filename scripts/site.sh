#!/bin/bash
# Builds the website, a folder of plain files for any web host, in target/site. Run build.sh first.
set -euo pipefail
cd "$(dirname "$0")/.."
blood build zap.server.site.main -o target/zaplabel-site
rm -rf target/site
target/zaplabel-site build site target/site
