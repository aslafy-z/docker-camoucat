#!/usr/bin/env bash
# Checks an image: the browser reads a page, clicks on coordinates and pastes
# through its screen, a closed browser leaves no process behind, and a profile
# outlives a stop.
set -euo pipefail
cd "$(dirname "$0")"
image=$1
version=$(sed -nE 's/^ARG CAMOUCAT_VERSION=([0-9]+)\..*/\1/p' ../Dockerfile)

id=$(docker run -d --shm-size 1g -p 127.0.0.1::9377 -e CAMOFOX_API_KEY=test "$image")
trap 'code=$?; [ $code = 0 ] || docker logs --tail 40 "$id"; docker rm -fv "$id" >/dev/null; exit $code' EXIT
address() { api=http://$(docker port "$id" 9377/tcp); }
post() { curl -sSf --max-time 60 -H 'Authorization: Bearer test' -H 'Content-Type: application/json' "$api$1" -d "$2"; }
retry() { for _ in $(seq 60); do "$@" >/dev/null 2>&1 && return; sleep 0.5; done; echo "timed out: $*" >&2; return 1; }
open() { tab=$(post /tabs '{"userId":"test","sessionKey":"test","url":"https://example.com/"}' | jq -er .tabId); }
evaluate() { post "/tabs/$tab/evaluate" "$(jq -nc --arg e "$1" '{userId: "test", expression: $e}')" | jq -r .result; }

address
retry curl -sf "$api/health"
open
agent=$(evaluate navigator.userAgent)
[[ $agent == *"Firefox/$version."* ]] || { echo "not Firefox $version: $agent" >&2; exit 1; }
echo "ok: $agent"
evaluate 'localStorage.setItem("kept", "yes"); 1' >/dev/null

# A display of its own, and its VNC server, on demand. It closes the tabs.
screen() {
  post /sessions/test/toggle-display '{"headless":"virtual"}' | jq -e .vncUrl >/dev/null
  open
  evaluate 'document.body.innerHTML = "<input id=p style=position:fixed;inset:0;width:100vw;height:100vh>"; 1' >/dev/null
  window=$(evaluate '`${outerWidth}x${outerHeight}`')
}
display() { docker exec "$id" sh -c 'ls /tmp/.X11-unix' | sed -n 's/^X//p' | head -1; }
fits() { [ "$(docker exec "$id" x11vnc -display ":$(display)" -Q clip 2>/dev/null | grep -oE '[0-9]+x[0-9]+' | head -1)" = "$window" ]; }
paste_in() { docker exec -i "$id" python3 - "$1" "$((5900 + $(display)))" < paste.py; }

screen
post "/tabs/$tab/click" '{"userId":"test","coordinates":{"x":200,"y":200}}' >/dev/null
[ "$(evaluate 'document.activeElement.id')" = p ] || { echo "the click missed" >&2; exit 1; }
echo "ok: click on coordinates"
retry fits
shown=$(paste_in 'pasted #1')
pasted=$(evaluate 'document.getElementById("p").value')
[ "$pasted" = 'pasted #1' ] || { echo "paste gave: $pasted" >&2; exit 1; }
echo "ok: paste"
[ "$shown" = "$window" ] || { echo "the screen is $shown, the window $window" >&2; exit 1; }
echo "ok: the screen is the window, $window"

curl -sSf -X DELETE -H 'Authorization: Bearer test' "$api/sessions/test" >/dev/null
dead() { docker exec "$id" ps -eo stat=,comm= | grep '^Z' || true; }
clean() { [ -z "$(dead)" ]; }
retry clean || { dead; exit 1; }
echo "ok: no dead process once the browser is closed"

open
screen
retry fits
[ "$(paste_in x)" = "$window" ] || { echo "the screen did not come back" >&2; exit 1; }
echo "ok: the screen comes back with the browser"

docker stop -t 60 "$id" >/dev/null
docker start "$id" >/dev/null
address
retry curl -sf "$api/health"
open
[ "$(evaluate 'localStorage.getItem("kept")')" = yes ] || { echo "the profile was not kept" >&2; exit 1; }
echo "ok: the profile outlives a stop"
