#!/bin/sh
# The VNC server only puts what is pasted in the old cut buffer of X, which
# browsers do not read: autocutsel copies it to the clipboard. It ends with the
# display, which comes and goes with the browser.
for selection in CLIPBOARD PRIMARY; do
  while :; do
    for socket in /tmp/.X11-unix/X*; do
      [ -e "$socket" ] && DISPLAY=":${socket##*X}" autocutsel -selection "$selection"
    done
    sleep 1
  done >/dev/null 2>&1 &
done
# The virtual display is larger than the window of any device: the screen shows
# the window in front, and follows its size.
if [ "${ENABLE_VNC:-0}" = 1 ]; then
  shown=
  while sleep 1; do
    server=$(pgrep -x x11vnc | head -1)
    [ -n "$server" ] || continue
    for socket in /tmp/.X11-unix/X*; do
      display=":${socket##*X}"
      size=$(xwininfo -display "$display" -root -children | sed -nE '/"Navigator"/{s/.* ([0-9]+x[0-9]+\+[0-9]+\+[0-9]+) .*/\1/p;q}')
      if [ -n "$size" ] && [ "$shown" != "$server $size" ]; then
        x11vnc -display "$display" -R "clip:$size" && shown="$server $size"
      fi
    done
  done >/dev/null 2>&1 &
fi
# In place of this shell, so that it gets the signal to stop and saves the
# session of the account.
# tini reaps the VNC server that ends with the browser: until then, its watcher
# takes it for a live one and starts no other.
exec tini -- node --max-old-space-size=128 server.js
