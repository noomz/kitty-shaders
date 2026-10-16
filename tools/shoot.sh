#!/bin/bash
# Launch a throwaway kitty with one pipeline, drive a named scenario, save screenshots.
#
#   tools/shoot.sh <pipeline|none> <scenario> <out-dir>
#
# <pipeline> is a path to a .pipeline file or the name of a pipeline shipped with kitty.
# Shots land in <out-dir> as <name>.png at the window's native (Retina) resolution.
# Environment:
#   KS_OPTS         extra kitty options, e.g. "-o background=#fafafa -o foreground=#202020"
#   KS_VIDEO        record the window to this .mov while the scenario repeats
#   KS_VIDEO_SECS   video length in seconds (default 15)
#   KS_CPU_SECS     after the scenario, sample kitty CPU every second for this long into <out-dir>/cpu.txt
#   KS_KITTY        kitty binary (default: the private bundle made by tools/mkbundle.sh)
#   KS_WORKSPACE    AeroSpace workspace to float the window on (default: visible workspace on monitor 1)
# The window must stay visible: kitty does not render an occluded window.
set -euo pipefail

scenarios() { declare -F | sed -n 's/^declare -f sc_//p' | tr '\n' ' '; }
usage() { echo "usage: $0 <pipeline|none> <scenario> <out-dir>" >&2; echo "scenarios: $(scenarios)" >&2; exit 2; }
[ $# -eq 3 ] || usage
pipeline=$1 scenario=$2 out=$3

here="$(cd "$(dirname "$0")" && pwd)"
cache="$HOME/.cache/kitty-shaders"
kitty="${KS_KITTY:-$cache/kitty.app/Contents/MacOS/kitty}"
kitten="$(dirname "$kitty")/kitten"
[ -x "$kitty" ] || { echo "no kitty at $kitty, run tools/mkbundle.sh" >&2; exit 1; }
winfind="$cache/winfind"
[ -x "$winfind" ] || swiftc -O -o "$winfind" "$here/winfind.swift"
export PATH="$HOME/.local/bin:$PATH"
mkdir -p "$out"
out="$(cd "$out" && pwd)"

# Each scenario takes shots named pre, mid and settle where they apply.
sc_cursor-jump() {      # 40-column horizontal jump
    send 'go 3 2'; ms 800; shot pre
    send 'go 3 42'; ms 30; shot mid
    ms 1200; shot settle
}
sc_cursor-trail-nyan() { # 40-column jump, then an 8-row jump
    send 'go 3 2'; ms 800; shot pre
    send 'go 3 42'; ms 30; shot mid
    ms 600; send 'go 11 42'; ms 30; shot mid2
    ms 1000; shot settle
}
sc_cursor-trail-comet() { sc_cursor-jump; }
sc_cursor-trail-sweep() { sc_cursor-jump; }
sc_cursor-trail-warp() { sc_cursor-jump; }
sc_cursor-trail-sparks() { sc_cursor-jump; }
sc_cursor-trail-sonic-boom() {  # 1-column move, then a 40-column jump
    send 'go 3 2'; ms 1000; shot pre
    send 'go 3 3'; ms 120; shot small
    ms 1000; send 'go 3 43'; ms 120; shot mid
    ms 1200; shot settle
}
sc_click() {            # left click at the window center
    ms 300; shot pre
    center_click; ms 100; shot mid
    ms 1500; shot settle
}
sc_click-sonar() { sc_click; }
sc_bell() {             # BEL in the left of two panes
    split; rc focus-window --match id:1 >/dev/null; ms 800; shot pre
    send bell id:1; ms 60; shot mid
    ms 900; shot settle
}
sc_bell-shake() { sc_bell; }
sc_bell-glitch() { sc_bell; }
sc_tab() {              # switch from tab 1 to tab 2
    rc launch --type=tab --cwd=current sh "$here/stage.sh" 2 >/dev/null
    ms 300; rc focus-tab --match index:0 >/dev/null; ms 900; shot pre
    rc focus-tab --match index:1 >/dev/null; ms 120; shot mid
    ms 900; shot settle
}
sc_tab-slide() { sc_tab; }
sc_focus-vignette() {   # two panes, focus moves left to right
    split; rc focus-window --match id:1 >/dev/null; ms 900; shot pre
    rc focus-window --match id:2 >/dev/null; ms 900; shot mid
    shot settle; ms 500; shot settle2
}
sc_user-event() {       # shader_event sent twice
    ms 500; shot pre
    rc action shader_event focus-mode >/dev/null; ms 300; shot mid
    rc action shader_event focus-mode >/dev/null; ms 300; shot settle
}
sc_focus-mode() { sc_user-event; }
sc_idle() {             # idle past the threshold, then one key press
    ms 300; shot pre
    ms "${KS_IDLE_MS:-3000}"; shot mid
    osascript -e 'tell application "System Events" to keystroke "x"'; ms 500; shot settle
}
sc_idle-starfield() { sc_idle; }
sc_ambient() {          # no input, two shots 300 ms apart
    ms 1000; shot mid; ms 300; shot settle
}
sc_snow() { sc_ambient; }
sc_vhs() { sc_ambient; }
sc_slow-gradient() { ms 1000; shot mid; ms 20000; shot settle; }
sc_dither-1bit() { ms 1000; shot mid; ms 500; shot settle; }
sc_phosphor() {         # 40-line scroll
    ms 500; shot pre
    send 'scroll 40'; ms 400; shot mid
    ms 1600; shot settle
}

declare -F "sc_$scenario" >/dev/null || usage

lane="ks-$$-$RANDOM"
sock="unix:/tmp/$lane"
opts=(--config NONE -o allow_remote_control=yes -o cursor_trail=1 -o cursor_blink_interval=0
      -o remember_window_size=no -o initial_window_width=640 -o initial_window_height=360
      -o hide_window_decorations=titlebar-only -o enabled_layouts=horizontal -o confirm_os_window_close=0)
if [ "$pipeline" != none ]; then
    [ -f "$pipeline" ] && pipeline="$(cd "$(dirname "$pipeline")" && pwd)/$(basename "$pipeline")"
    opts+=(-o "custom_shaders=$pipeline")
fi
# shellcheck disable=SC2206
[ -n "${KS_OPTS:-}" ] && opts+=($KS_OPTS)

operator_window="$(aerospace list-windows --focused --format '%{window-id}' 2>/dev/null || true)"
kpid=''
cleanup() {
    [ -n "$kpid" ] && kill "$kpid" 2>/dev/null || true
    [ -n "$operator_window" ] && aerospace focus --window-id "$operator_window" 2>/dev/null || true
}
trap cleanup EXIT

"$kitty" "${opts[@]}" --listen-on "$sock" --title "$lane" sh "$here/stage.sh" 1 >"$out/kitty.log" 2>&1 &
kpid=$!

rc() { "$kitten" @ --to "$sock" "$@"; }
for _ in $(seq 100); do rc ls >/dev/null 2>&1 && break; sleep 0.1; done
rc ls >/dev/null || { echo "kitty did not answer on $sock" >&2; cat "$out/kitty.log" >&2; exit 1; }

wid=''
for _ in $(seq 50); do
    wid="$(aerospace list-windows --all --format '%{window-id} %{app-pid}' | awk -v p="$kpid" '$2 == p { print $1; exit }')"
    [ -n "$wid" ] && break; sleep 0.1
done
[ -n "$wid" ] || { echo "no window for pid $kpid" >&2; exit 1; }
ws="${KS_WORKSPACE:-$(aerospace list-workspaces --monitor 1 --visible)}"
aerospace move-node-to-workspace "$ws" --window-id "$wid"
aerospace layout floating --window-id "$wid" 2>/dev/null || true
aerospace focus --window-id "$wid"
rc resize-os-window --unit pixels --width 640 --height 360 >/dev/null
sleep 0.5
bounds="$("$winfind" "$wid")"

send() { rc send-text --match "${2:-state:active}" "$1\r"; }
shot() { screencapture -x -o -l"$wid" "$out/$1.png"; echo "$out/$1.png"; }
ms() { sleep "$(echo "scale=3; $1/1000" | bc)"; }
center_click() {
    read -r x y w h <<<"$bounds"
    cliclick "c:$(( x + w / 2 )),$(( y + h / 2 ))"
}
split() {
    rc launch --cwd=current sh "$here/stage.sh" 2 >/dev/null
    ms 400
}

if [ -n "${KS_VIDEO:-}" ]; then
    read -r x y w h <<<"$bounds"
    secs="${KS_VIDEO_SECS:-15}"
    screencapture -x -v -V "$secs" -R"$x,$y,$w,$h" "$KS_VIDEO" &
    vpid=$!
    end=$(( $(date +%s) + secs ))
    while [ "$(date +%s)" -lt "$end" ]; do "sc_$scenario" >/dev/null; send fill; done
    wait "$vpid"
    echo "$KS_VIDEO"
else
    "sc_$scenario"
fi

if [ -n "${KS_CPU_SECS:-}" ]; then
    : >"$out/cpu.txt"
    for _ in $(seq "$KS_CPU_SECS"); do sleep 1; ps -o %cpu= -p "$kpid" >>"$out/cpu.txt"; done
    echo "$out/cpu.txt"
fi
