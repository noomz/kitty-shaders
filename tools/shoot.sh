#!/bin/bash
# Launch a throwaway kitty with one pipeline, drive a named scenario, save screenshots.
#
#   tools/shoot.sh <pipeline|none> <scenario> <out-dir>
#
# <pipeline> is a path to a .pipeline file or the name of a pipeline shipped with kitty.
# Shots land in <out-dir> as <name>.png at the window's native (Retina) resolution.
# Exits 1 when kitty logs that it could not build or load the shader (it then runs without it).
# Environment:
#   KS_OPTS         extra kitty options, e.g. "-o background=#fafafa -o foreground=#202020"
#   KS_VIDEO        record the window to this .mov while the scenario's actions repeat (setup runs once)
#   KS_VIDEO_SECS   video length in seconds (default 15)
#   KS_CPU_SECS     after the scenario, sample kitty CPU every second for this long into <out-dir>/cpu.txt:
#                   one line per second, the CPU percent used in that second (from the cumulative CPU
#                   time, not ps's decaying %cpu average)
#   KS_KITTY        kitty binary (default: the private bundle made by tools/mkbundle.sh)
#   KS_VM           set to 1 in the tart guest: kitty starts with ~/ks/glshim.dylib inserted (see tools/glshim.c),
#                   which gives it the guest's GPU instead of Apple's software OpenGL renderer.
#   KS_IDLE_MS      idle* scenarios: how long to idle before the mid shot (default 3000)
#   KS_POSITION     window position as XxY, e.g. 0x400; parallel lanes need non-overlapping windows
#                   (0x0 and 0x400: macOS pushes a window at y=0 below the menu bar), because
#                   kitty does not render a covered window and pointer input goes to the top
#                   window. idle* scenarios need their kitty in front
#                   throughout, so they run alone, never beside another lane.
#   KS_WORKSPACE    AeroSpace workspace to float the window on (default: visible workspace on monitor 1).
#                   Without AeroSpace (the tart VM) the window stays where macOS puts it.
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
# Rebuild when winfind.swift is newer. The guest has no Swift toolchain (its swiftc only opens an install
# dialog): there a stale binary is an error, fixed by rerunning tools/vminstall.sh on the host.
if ! [ "$winfind" -nt "$here/winfind.swift" ]; then
    if xcode-select -p >/dev/null 2>&1; then
        # Build beside it and rename, so a parallel lane never runs a half-written binary.
        swiftc -O -o "$winfind.$$" "$here/winfind.swift" && mv "$winfind.$$" "$winfind"
    else echo "$winfind is missing or older than winfind.swift: run tools/vminstall.sh on the host" >&2; exit 1; fi
fi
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
sc_cursor-trail-sparks() { # 40-column jump; specks must be gone 1200 ms after cursor-trail-stop
    send 'go 3 2'; ms 800; shot pre
    send 'go 3 42'; ms 30; shot mid
    ms 1800; shot settle
}
sc_cursor-trail-sonic-boom() {  # 1-column move, then a 40-column jump
    send 'go 3 2'; ms 1000; shot pre
    send 'go 3 3'; ms 120; shot small
    ms 1000; send 'go 3 43'; ms 120; shot mid
    ms 1200; shot settle
}
sc_click() {            # left click at the window center
    ms 300; shot pre
    osinput "c:$(abs "$(center)")"; ms 100; shot mid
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
sc_tab() {              # switch from tab 1 to tab 2; pre waits out the 1500 ms tab-change animation
    newtab
    rc focus-tab --match index:0 >/dev/null; ms 2000; shot pre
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
sc_idle() {             # pointer moves so pre is not idle, idle past the threshold, then pointer moves
    wiggle; ms 300; shot pre
    ms "${KS_IDLE_MS:-3000}"; shot mid
    # An unfocused kitty schedules no blink wakeup, so user-idle never fires: run idle lanes alone.
    [ "$(front_pid)" = "$kpid" ] || { echo "idle: kitty $kpid lost focus to another app; run idle lanes alone" >&2; exit 1; }
    wiggle; ms 500; shot settle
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
# A private shader cache: kitty names custom shader modules by position (m_0_0), and a live kitty whose
# compile fails reuses the module an earlier pipeline left in the shared cache, so it draws the wrong shader.
export KITTY_CACHE_DIRECTORY="/tmp/$lane-cache"
opts=(--config NONE -o allow_remote_control=yes -o cursor_trail=1 -o cursor_blink_interval=0
      -o remember_window_size=no -o initial_window_width=640 -o initial_window_height=360
      -o hide_window_decorations=titlebar-only -o enabled_layouts=horizontal -o confirm_os_window_close=0)
if [ "$pipeline" != none ]; then
    if [ -f "$pipeline" ]; then
        pipeline="$(cd "$(dirname "$pipeline")" && pwd)/$(basename "$pipeline")"
    else
        # Not a file: kitty looks for <config>/shaders/<n>.pipeline, then a built-in pipeline; a bare
        # shader name is <config>/<n>.slang, then a built-in shader (kitty/shaders/slang.py).
        n="${pipeline%.pipeline}" found=''
        builtin="$(dirname "$kitty")/../Resources/kitty/kitty/shaders/custom"
        conf="${KITTY_CONFIG_DIRECTORY:-${XDG_CONFIG_HOME:-$HOME/.config}/kitty}"
        candidates=("$conf/shaders/$n.pipeline" "$builtin/$n.pipeline")
        [ "$n" = "$pipeline" ] && candidates+=("$conf/$n.slang" "$builtin/$n.slang")
        case "$pipeline" in */*) ;; *)
            for f in "${candidates[@]}"; do [ -f "$f" ] && found=1; done ;;
        esac
        [ -n "$found" ] || { echo "no pipeline $pipeline: not a file and not a built-in" >&2; exit 1; }
    fi
    # kitty shlex-splits custom_shaders, so quote the path (the guest's shared folder has spaces).
    opts+=(-o "custom_shaders=$(printf '%q' "$pipeline")")
fi
[ -n "${KS_POSITION:-}" ] && opts+=(--position "$KS_POSITION")
# Options a trigger needs before it fires at all.
case "$scenario" in
    # bell-in-window fires only when the visual bell is on (kitty/screen.c).
    bell*) opts+=(-o visual_bell_duration=0.5) ;;
    # user-idle waits on cursor_stop_blinking_after; with blinking off it fired late or not at all.
    idle*) opts+=(-o cursor_blink_interval=0.5 -o cursor_stop_blinking_after=2) ;;
esac
# shellcheck disable=SC2206
[ -n "${KS_OPTS:-}" ] && opts+=($KS_OPTS)

has_aerospace=''; command -v aerospace >/dev/null && has_aerospace=1
operator_window=''
[ -n "$has_aerospace" ] && operator_window="$(aerospace list-windows --focused --format '%{window-id}' 2>/dev/null || true)"
kpid='' vpid='' wid='' locked=''
lockfile=/tmp/ks-osinput.lock
lock() {  # host-wide: OS-level input goes to the focused window, which a parallel lane may own
    # shlock creates the file atomically and takes it over when its owner pid is dead.
    for _ in $(seq 400); do
        shlock -p $$ -f "$lockfile" && { locked=1; return 0; }
        sleep 0.05
    done
    echo "timed out waiting for $lockfile" >&2; exit 1
}
unlock() {
    [ -n "$locked" ] || return 0
    locked=''
    [ "$(cat "$lockfile" 2>/dev/null)" = $$ ] && rm -f "$lockfile"
    return 0
}
cleanup() {
    unlock
    [ -n "$vpid" ] && kill "$vpid" 2>/dev/null || true
    if [ -n "$kpid" ]; then
        kill "$kpid" 2>/dev/null || true
        for _ in $(seq 20); do kill -0 "$kpid" 2>/dev/null || break; sleep 0.1; done
        kill -9 "$kpid" 2>/dev/null || true
    fi
    rm -rf "$KITTY_CACHE_DIRECTORY"
    [ -n "$operator_window" ] && aerospace focus --window-id "$operator_window" 2>/dev/null || true
}
trap cleanup EXIT
trap 'exit 1' INT TERM HUP

# The shim goes on kitty's own command line: macOS drops DYLD_* variables when it starts a
# SIP-protected program such as bash or sh, so an exported value never reaches kitty.
shim=()
[ -n "${KS_VM:-}" ] && shim=(env DYLD_INSERT_LIBRARIES="$HOME/ks/glshim.dylib")
${shim[@]+"${shim[@]}"} "$kitty" "${opts[@]}" --listen-on "$sock" --title "$lane" sh "$here/stage.sh" 1 >"$out/kitty.log" 2>&1 &
kpid=$!

rc() { "$kitten" @ --to "$sock" "$@"; }
# Up to 30 s: with a private cache, kitty compiles every shader before it answers.
for _ in $(seq 300); do rc ls >/dev/null 2>&1 && break; sleep 0.1; done
rc ls >/dev/null || { echo "kitty did not answer on $sock" >&2; cat "$out/kitty.log" >&2; exit 1; }

found=''
for _ in $(seq 50); do found="$("$winfind" "$kpid")" && break; sleep 0.1; done
[ -n "$found" ] || { echo "no window for pid $kpid" >&2; exit 1; }
wid="${found%% *}"
if [ -n "$has_aerospace" ]; then
    ws="${KS_WORKSPACE:-$(aerospace list-workspaces --monitor 1 --visible)}"
    aerospace move-node-to-workspace "$ws" --window-id "$wid"
    aerospace layout floating --window-id "$wid" 2>/dev/null || true
    aerospace focus --window-id "$wid"
fi
# --no-response: in the tart guest kitty sometimes never answers a resize, so the call times out after 10 s.
rc resize-os-window --no-response --unit pixels --width 640 --height 360
for _ in $(seq 50); do
    bounds="$("$winfind" "$kpid" || true)"; bounds="${bounds#* }"
    case "$bounds" in *" 640 360") break ;; esac; sleep 0.1
done
case "$bounds" in *" 640 360") ;; *) echo "window did not resize to 640x360, bounds: $bounds" >&2; exit 1 ;; esac
sleep 0.3

send() { rc send-text --match "${2:-state:active}" "$1\r"; }
shot() { screencapture -x -o -l"$wid" "$out/$1.png"; echo "$out/$1.png"; }
ms() { sleep "$(echo "scale=3; $1/1000" | bc)"; }
center() { read -r x y w h <<<"$bounds"; echo "$(( x + w / 2 )),$(( y + h / 2 ))"; }
# cliclick reads a leading - as a relative move; = makes a negative coordinate (a display left of or
# above the main one) absolute.
abs() { echo "=${1%,*},=${1#*,}"; }
# Pointer input only: in the guest it reaches the window under the pointer without focus, which macOS
# may refuse to hand a lane while another lane's kitty is in front. On the host AeroSpace focuses first.
# Lanes must not overlap (KS_POSITION).
osinput() {  # cliclick <pointer commands...>, under the lock so parallel lanes' moves do not interleave
    lock
    [ -n "$has_aerospace" ] && aerospace focus --window-id "$wid"
    # Every pointer command lands near the window center: refuse unless this kitty is on top there,
    # so a covered lane never clicks another lane or the operator's own app.
    local top; top="$("$winfind" --at "$(center)" || true)"
    [ "$top" = "$kpid" ] || { echo "kitty $kpid is not the top window at $(center) (top: $top)" >&2; exit 1; }
    cliclick "$@"
    unlock
}
front_pid() { lsappinfo info -only pid "$(lsappinfo front)" | sed -n 's/.*pid = \([0-9]*\).*/\1/p'; }
wiggle() {  # two pointer moves inside the window: kitty counts mouse movement as user activity
    local p; p="$(center)"
    osinput "m:$(abs "$p")" "m:$(abs "$(( ${p%,*} + 20 )),${p#*,}")"
}
# Setup steps run once, so KS_VIDEO's reruns do not add a window each pass.
have_split='' have_tab=''
split() {
    [ -n "$have_split" ] && return 0; have_split=1
    rc launch --cwd=current sh "$here/stage.sh" 2 >/dev/null
    ms 400
}
newtab() {
    [ -n "$have_tab" ] && return 0; have_tab=1
    rc launch --type=tab --cwd=current sh "$here/stage.sh" 2 >/dev/null
    ms 300
}

if [ -n "${KS_VIDEO:-}" ]; then
    read -r x y w h <<<"$bounds"
    secs="${KS_VIDEO_SECS:-15}"
    screencapture -x -v -V "$secs" -R"$x,$y,$w,$h" "$KS_VIDEO" &
    vpid=$!
    end=$(( $(date +%s) + secs ))
    while [ "$(date +%s)" -lt "$end" ]; do "sc_$scenario" >/dev/null; send fill; done
    wait "$vpid"; vpid=''
    echo "$KS_VIDEO"
else
    "sc_$scenario"
fi

# kitty logs a shader it cannot build or load, then runs without it: fail instead of passing silently.
if /usr/bin/grep -E 'Failed to (read|build|load) custom shader|Failed to build minimal shader pipeline' "$out/kitty.log" >&2; then
    echo "kitty disabled the shader, see $out/kitty.log" >&2; exit 1
fi

if [ -n "${KS_CPU_SECS:-}" ]; then
    cputime() { ps -o time= -p "$kpid" | awk -F: '{ s = 0; for (i = 1; i <= NF; i++) s = s * 60 + $i; print s }'; }
    now() { perl -MTime::HiRes=time -e 'printf "%.3f", time'; }
    : >"$out/cpu.txt"
    t0=$(now) c0=$(cputime)
    for _ in $(seq "$KS_CPU_SECS"); do
        sleep 1; t1=$(now) c1=$(cputime)
        awk -v c="$c1" -v d="$c0" -v t="$t1" -v u="$t0" 'BEGIN { printf "%.1f\n", 100 * (c - d) / (t - u) }' >>"$out/cpu.txt"
        t0=$t1 c0=$c1
    done
    echo "$out/cpu.txt"
fi
