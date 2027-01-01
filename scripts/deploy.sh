#!/bin/bash
# Usage: deploy.sh NAME [--new]
# Puts target/site online at https://NAME.netlify.app. Run build.sh and site.sh first.
# --new creates the Netlify site, so it is only needed the first time.
# Needs a Netlify personal access token in NETLIFY_AUTH_TOKEN, and curl, jq and zip.
set -euo pipefail
cd "$(dirname "$0")/.."
name=${1:-} new=${2:-}
if [[ ! $name =~ ^[a-z0-9][a-z0-9-]*$ || ( -n $new && $new != --new ) ]]; then
  echo "usage: scripts/deploy.sh NAME [--new]   (NAME uses a-z, 0-9 and -)" >&2; exit 2
fi
[[ -n ${NETLIFY_AUTH_TOKEN:-} ]] || { echo "NETLIFY_AUTH_TOKEN is not set" >&2; exit 2; }
for f in index.html assets/app.wasm _headers; do
  [[ -f target/site/$f ]] || { echo "target/site/$f is missing. Run scripts/build.sh && scripts/site.sh first." >&2; exit 1; }
done

api=https://api.netlify.com/api/v1
url=https://$name.netlify.app
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Prints the HTTP status and leaves the answer in $tmp/answer. The token goes in through a file
# descriptor, because other users of the computer can read a program's arguments.
call() {
  curl -sS --proto '=https' -o "$tmp/answer" -w '%{http_code}' \
    --config <(printf 'header = "Authorization: Bearer %s"\n' "$NETLIFY_AUTH_TOKEN") "$@"
}
fail() {
  [[ $2 != 401 ]] || { echo "Netlify did not accept the token in NETLIFY_AUTH_TOKEN (HTTP 401)" >&2; exit 1; }
  echo "$1 (HTTP $2)" >&2
  jq -r '.message // .errors // empty' "$tmp/answer" >&2 2>/dev/null || true
  exit 1
}

if [[ $new == --new ]]; then
  status=$(call -H 'Content-Type: application/json' -d "{\"name\":\"$name\"}" "$api/sites")
  [[ $status == 201 ]] || fail "Could not create $name. The name may be taken" "$status"
else
  status=$(call "$api/sites/$name.netlify.app")
  [[ $status == 200 ]] || fail "Could not find $name in your account. Add --new to create it" "$status"
fi
site=$(jq -er .id "$tmp/answer")

(cd target/site && zip -qr -X "$tmp/site.zip" .)
echo "Uploading $(du -h "$tmp/site.zip" | cut -f1) to $url"
status=$(call -H 'Content-Type: application/zip' --data-binary "@$tmp/site.zip" "$api/sites/$site/deploys")
[[ $status == 200 || $status == 201 ]] || fail "The upload failed" "$status"
deploy=$(jq -er .id "$tmp/answer")

for ((i = 0; i < 60; i++)); do
  status=$(call "$api/deploys/$deploy")
  [[ $status == 200 ]] || fail "Could not ask how the deploy is going" "$status"
  state=$(jq -r .state "$tmp/answer")
  [[ $state != ready ]] || break
  [[ $state != error ]] || fail "Netlify could not publish it" "$status"
  sleep 2
done
[[ $state == ready ]] || { echo "Still \"$state\" after two minutes. Look at the site's Deploys page on Netlify." >&2; exit 1; }
echo "Online: $url"

# What the site needs from the host.
bad=0
check() { if grep -qi "$2" "$tmp/head"; then echo "  ok   $1"; else echo "  BAD  $1"; bad=1; fi; }
look() { curl -sS --proto '=https' -o /dev/null -D "$tmp/head" "$@" || true; }
look "$url/"
check "the page opens" '^HTTP/[0-9.]* 200'
check "security headers are sent" '^content-security-policy:.*wasm-unsafe-eval'
look "$url/demo/messages/"
check "the demo opens" '^HTTP/[0-9.]* 200'
look --compressed "$url/assets/app.wasm"
check "the app has the right type" '^content-type: application/wasm'
check "the app is sent compressed" '^content-encoding:'
film=$(cd target/site && find . -name '*.mp4' | head -1)
look -r 0-99 "$url/${film#./}"
check "video can be played from any point" '^HTTP/[0-9.]* 206'
exit "$bad"
