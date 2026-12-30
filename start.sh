#!/bin/sh
# Each browser that has a screen gets a display of its own, which comes and goes
# with it: one watcher per display.
# A null sink gives the browser a stereo audio device at 48 kHz: without one,
# Turnstile withholds its token in a container.
mkdir -p /tmp/pulse
pulseaudio -n --daemonize=yes --exit-idle-time=-1 \
  --load="module-native-protocol-unix auth-anonymous=1 socket=/tmp/pulse/native" \
  --load="module-null-sink sink_name=dummy rate=48000 channels=2" 2>/dev/null || true

watch_display() {
  export DISPLAY=":$1"
  # The VNC server only puts what is pasted in the old cut buffer of X, which
  # browsers do not read: autocutsel copies it to the clipboard. Both end with
  # the display.
  autocutsel -selection CLIPBOARD &
  autocutsel -selection PRIMARY &
  # The screen shows the window in front, and follows its size.
  shown=
  while sleep 1 && [ -e "/tmp/.X11-unix/X$1" ]; do
    server=$(pgrep -f "^x11vnc -display $DISPLAY " | head -1)
    [ -n "$server" ] || continue
    size=$(xwininfo -root -children | sed -nE '/"Navigator"/{s/.* ([0-9]+x[0-9]+\+[0-9]+\+[0-9]+) .*/\1/p;q}')
    if [ -n "$size" ] && [ "$shown" != "$server $size" ]; then
      x11vnc -display "$DISPLAY" -R "clip:$size" && shown="$server $size"
    fi
  done
  wait
}
watched=" "
while sleep 1; do
  for socket in /tmp/.X11-unix/X*; do
    [ -e "$socket" ] || continue
    n=${socket##*X}
    case $watched in *" $n:"*) continue ;; esac
    watch_display "$n" &
    watched="$watched$n:$! "
  done
  # A display that ended leaves its number free for another one.
  for entry in $watched; do
    kill -0 "${entry#*:}" || watched=$(echo "$watched" | sed "s/ $entry / /")
  done
done >/dev/null 2>&1 &
# In place of this shell, so that it gets the signal to stop. tini reaps the
# processes that each closed browser leaves behind, which Node does not.
exec tini -- "$@"
