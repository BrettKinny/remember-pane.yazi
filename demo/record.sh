#!/usr/bin/env bash
# Record a demo GIF of remember-pane using a real terminal: foot +
# gpu-screen-recorder (monitor capture) + wtype (keystrokes) + ffmpeg.
#
# Usage: demo/record.sh [output.gif]
#
# The demo uses its own YAZI_CONFIG_HOME and state file under demo/state, so
# your real ~/.local/state/yazi/remember-pane is never touched.
#
# NOTE: wtype types into the FOCUSED window. Keep hands off the keyboard and
# mouse (focus changes, key presses) until the recording finishes.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="${1:-$HERE/demo.gif}"
REC="$(mktemp -u /tmp/remember-pane-rec.XXXXXX.mp4)"
FPS=15
SCALE_W=1100
TITLE=remember-pane-demo

need() { command -v "$1" >/dev/null 2>&1 || { echo "record.sh: missing required command: $1" >&2; exit 1; }; }
for c in foot gpu-screen-recorder wtype ffmpeg hyprctl jq ps script; do need "$c"; done

# Fresh sample tree and isolated state for this run.
"$HERE/gen-samples.sh"
rm -rf "$HERE/state"

# Remember the pointer position so the recording can restore it.
CURSOR_POS="$(hyprctl cursorpos 2>/dev/null || true)"
CUR_X="$(awk -F',' '{gsub(/[^0-9]/,"",$1); print $1}' <<<"$CURSOR_POS")"
CUR_Y="$(awk -F',' '{gsub(/[^0-9]/,"",$2); print $2}' <<<"$CURSOR_POS")"
move_cursor() {
	hyprctl repl "hl.dispatch(hl.dsp.cursor.move({ x = $1, y = $2 }))" >/dev/null 2>&1 || true
}

# foot refuses to start without a session TTY, so launch it under `script`.
launch() {
	script -qfc "$HERE/run-foot.sh" /dev/null >/dev/null 2>&1 &
	LAUNCH_PID=$!
}

foot_pid() { ps -o pid=,args= -C foot | grep -F "$TITLE" | awk '{print $1}' | head -1; }

cleanup() {
	[ -n "${FPID:-}" ] && kill "$FPID" 2>/dev/null || true
	[ -n "${LAUNCH_PID:-}" ] && kill "$LAUNCH_PID" 2>/dev/null || true
	[ -n "${GSR_PID:-}" ] && kill "$GSR_PID" 2>/dev/null || true
	[ -n "${CUR_X:-}" ] && [ -n "${CUR_Y:-}" ] && move_cursor "$CUR_X" "$CUR_Y"
	rm -f "${REC:-}"
	rm -rf "$HERE/state"
}
trap cleanup EXIT

# ---------------------------------------------------------------- countdown --
cat <<EOF

  Recording is starting in 5 seconds.
  wtype sends keystrokes to the FOCUSED window: keep hands off the keyboard
  and mouse until the script says it is done.

EOF
for i in 5 4 3 2 1; do echo "  $i..."; sleep 1; done

# ------------------------------------------------------------------- launch --
launch
FPID=""
for _ in $(seq 1 20); do
	FPID="$(foot_pid)"
	[ -n "$FPID" ] && break
	sleep 0.5
done
[ -n "$FPID" ] || { echo "record.sh: foot window never appeared" >&2; exit 1; }

# let the shell prompt settle before we capture geometry
sleep 1

CLIENT="$(hyprctl clients -j | jq -c --argjson pid "$FPID" '.[] | select(.pid==$pid) | {address, at, size}')"
[ -n "$CLIENT" ] || { echo "record.sh: could not find window for pid $FPID" >&2; exit 1; }
ADDR="$(jq -r .address <<<"$CLIENT")"
GEO="$(jq -r '"\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"' <<<"$CLIENT")"
echo "recording window: $GEO"

# ------------------------------------------------------------ keystrokes --
# wtype types into whatever has focus, so refuse to type unless that is the
# demo window: otherwise the keys land in the user's own windows.
# hyprctl dispatch args are parsed as Lua on this machine, so focus through repl.
focus_demo() {
	hyprctl repl "local w = hl.get_window('address:$ADDR'); if w then hl.dispatch(hl.dsp.focus({ window = w })) end" >/dev/null 2>&1 || true
}
focused() { [ "$(hyprctl activewindow -j | jq -r .pid)" = "$FPID" ]; }
key() {
	sleep "$1"; shift
	focus_demo
	sleep 0.05
	focused || { echo "record.sh: demo window lost focus; not typing (recording aborted)" >&2; exit 1; }
	wtype "$@"
}
focus_demo
sleep 0.1
focused || { echo "record.sh: demo window isn't focused; not typing. Click it and re-run." >&2; exit 1; }

# Open yazi before recording so the GIF starts on the three-pane view and ends
# on it too (the final Ctrl+B restores the same view, so the loop is seamless).
key 0.2 "yazi"
key 0.15 -k Return
sleep 1.8

# ----------------------------------------------------------------- record --
# desktop notifications would be captured on screen; clear any leftovers
command -v omarchy-notification-dismiss >/dev/null 2>&1 &&
	omarchy-notification-dismiss 'remember-pane demo recording' || true

# Park the pointer outside the demo window so it can't appear in the crop.
move_cursor 5 5

MON="$(gpu-screen-recorder --list-monitors | head -1 | cut -d'|' -f1)"
gpu-screen-recorder -w "$MON" -f "$FPS" -k h264 -o "$REC" -cursor no >/dev/null 2>&1 &
GSR_PID=$!
sleep 1   # let the encoder warm up; ffmpeg trims this second below

# 1. All three panes visible (already open before recording started).
sleep 0.9
# 2. Ctrl+B hides the parent pane.
key 0.1 -M ctrl -k b -m ctrl
sleep 1.5
# 3. Quit yazi, then start it again from the visible shell prompt.
key 0.25 -k q
sleep 0.6
key 0.3 "yazi"
sleep 0.55
key 0.15 -k Return
sleep 1.6
sleep 1.3
# 4. Ctrl+B brings the parent pane back.
key 0.1 -M ctrl -k b -m ctrl
sleep 1.7

kill "$GSR_PID" 2>/dev/null || true
wait "$GSR_PID" 2>/dev/null || true

# ---------------------------------------------------------------- convert --
X="${GEO%%,*}"; Y="${GEO#*,}"; Y="${Y%% *}"
W="${GEO##* }"; W="${W%x*}"; H="${GEO##*x}"
# -ss 1.0 drops the encoder warm-up second before the first keystroke.
ffmpeg -y -loglevel error -ss 1.0 -i "$REC" \
	-vf "crop=$W:$H:$X:$Y,scale=$SCALE_W:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=128:stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=3:diff_mode=rectangle" \
	-loop 0 "$OUT"
rm -f "$REC"

echo "done: $OUT"
