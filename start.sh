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
# In place of this shell, so that it gets the signal to stop and saves the
# session of the account.
exec node --max-old-space-size=128 server.js
