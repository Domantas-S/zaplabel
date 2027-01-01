#!/bin/bash
# Builds the app, and the browser tests with `build.sh e2e`, into target/.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p target
# Side by side, because the WebAssembly part is slow and uses one core.
blood build zap.wasm.bw_call -o target/app.wasm --emit cdylib --target wasm32-unknown-unknown --opt z --lto full &
blood build zap.server.main -o target/zaplabel
if [[ ${1:-} == e2e ]]; then blood build zap.e2e.main -o target/zaplabel-e2e; fi
wait $!
