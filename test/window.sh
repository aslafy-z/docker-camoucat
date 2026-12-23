#!/usr/bin/env bash
# Checks that the health probe opens no window over the one a person uses. It
# runs after two to three minutes without a page load.
set -euo pipefail
image=$1

id=$(docker run -d --shm-size 1g -p 127.0.0.1::9377 -e ENABLE_VNC=1 -e CAMOFOX_CRASH_REPORT_ENABLED=false "$image")
trap 'code=$?; [ $code = 0 ] || docker logs --tail 40 "$id"; docker rm -f "$id" >/dev/null; exit $code' EXIT
api=http://$(docker port "$id" 9377/tcp)
for _ in $(seq 60); do curl -sf "$api/health" >/dev/null && break; sleep 0.5; done
curl -sSf --max-time 60 -H 'Content-Type: application/json' "$api/tabs" -d '{"userId":"test","sessionKey":"test","url":"https://example.com/"}' >/dev/null
windows() { docker exec -e DISPLAY=:0 "$id" xwininfo -root -tree | grep -c '"Navigator"'; }

[ "$(windows)" = 1 ] || { echo "expected one window, got $(windows)" >&2; exit 1; }
sleep 190
[ "$(windows)" = 1 ] || { echo "the health probe opened a window" >&2; exit 1; }
if docker logs "$id" 2>&1 | grep -q 'health probe failed'; then echo "the health probe failed" >&2; exit 1; fi
echo "ok: no window from the health probe"
