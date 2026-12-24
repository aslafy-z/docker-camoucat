#!/usr/bin/env bash
# Checks an image: the browser reads a page, paste works through the screen,
# and a stop saves the session.
set -euo pipefail
cd "$(dirname "$0")"
image=$1
version=$(sed -nE 's/^ARG CAMOUCAT_VERSION=([0-9]+)\..*/\1/p' ../Dockerfile)

id=$(docker run -d --shm-size 1g -p 127.0.0.1::9377 -e ENABLE_VNC=1 -e CAMOFOX_CRASH_REPORT_ENABLED=false -e CAMOFOX_ADMIN_KEY=test "$image")
trap 'code=$?; [ $code = 0 ] || docker logs --tail 40 "$id"; docker rm -f "$id" >/dev/null; exit $code' EXIT
api=http://$(docker port "$id" 9377/tcp)
post() { curl -sSf --max-time 60 -H 'Content-Type: application/json' "$api$1" -d "$2"; }
retry() { for _ in $(seq 60); do "$@" >/dev/null 2>&1 && return; sleep 0.5; done; echo "timed out: $*" >&2; return 1; }
screen() { curl -sf "$api/vnc/status" | grep -q '"running":true'; }

retry curl -sf "$api/health"
open() { tab=$(post /tabs '{"userId":"test","sessionKey":"test","url":"https://example.com/"}' | jq -er .tabId); }
open
evaluate() { post "/tabs/$tab/evaluate" "$(jq -nc --arg e "$1" '{userId: "test", expression: $e}')" | jq -r .result; }

agent=$(evaluate navigator.userAgent)
[[ $agent == *"Firefox/$version."* ]] || { echo "not Firefox $version: $agent" >&2; exit 1; }
echo "ok: $agent"

evaluate 'document.body.innerHTML = "<input id=p style=position:fixed;inset:0;width:100vw;height:100vh>"; 1' >/dev/null
retry screen
sleep 2
shown=$(docker exec -i "$id" python3 - 'pasted #1' < paste.py)
pasted=$(evaluate 'document.getElementById("p").value')
[ "$pasted" = 'pasted #1' ] || { echo "paste gave: $pasted" >&2; exit 1; }
echo "ok: paste"
window=$(evaluate '`${outerWidth}x${outerHeight}`')
[ "$shown" = "$window" ] || { echo "the screen is $shown, the window $window" >&2; exit 1; }
echo "ok: the screen is the window, $window"

# The browser stops when nobody uses it, and its display with it.
curl -sSf -X POST -H 'X-Admin-Key: test' "$api/stop" >/dev/null
open
again() { docker exec -i "$id" python3 - x < paste.py > "$shot" && [ "$(cat "$shot")" = "$(evaluate '`${outerWidth}x${outerHeight}`')" ]; }
shot=$(mktemp)
retry again
rm "$shot"
echo "ok: the screen comes back with the browser"

docker stop -t 60 "$id" >/dev/null
docker logs "$id" 2>&1 | grep -q 'storage state persisted' || { echo "the session was not saved" >&2; exit 1; }
echo "ok: session saved on stop"
