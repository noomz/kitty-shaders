#!/bin/zsh
# Trigger lane: one tools/shoot.sh run per trigger, each with a fixture that wraps kitty's
# built-in negative shader, so a fired trigger inverts the window.  Runs in the tart guest
# (after tools/vminstall.sh):
#   tools/vm.sh 'nohup "/Volumes/My Shared Files/ks/tools/triggers.sh" > /tmp/triggers.log 2>&1 &'
# One line per run: <tag> ok|FAIL <seconds> <shot>=<md5 prefix>...  A shader run is ok when
# shoot.sh passes and the trigger fired: mid differs from pre, or from the control run's mid when
# one is named (tab: pre and mid show different tabs, so tab-none's mid is the reference).
# bell-none runs without a shader: its mid shows kitty's own visual bell, which the bell run must
# not be mistaken for.  Shots land in ~/.cache/kitty-shaders/triggers/.  Exits 1 if any run failed.
export PATH=$HOME/ks/vmdeps/bin:$PATH KS_KITTY=$HOME/ks/kitty.app/Contents/MacOS/kitty KS_VM=1
here="${0:A:h}"
fixtures="$here/fixtures"
shots="/Volumes/My Shared Files/kcache/triggers"
cd "$here/.."
rm -rf "$shots"
typeset -A mids
failed=0
run() {  # <scenario> <pipeline|none> [tag] [control tag]
    local sc=$1 pl=$2 tag=${3:-$1} ctl=${4:-} st tmp=$(mktemp -d /tmp/trigger-$1.XXXXXX)
    local start=$(perl -MTime::HiRes=time -e 'print time')
    if tools/shoot.sh "$pl" "$sc" "$tmp/out" >/dev/null 2>"$tmp/err"; then st=ok; else st="FAIL $(/usr/bin/grep -m1 -iE 'error|fail|no ' "$tmp/err")"; fi
    local pre=$(md5 -q "$tmp/out/pre.png" 2>/dev/null) mid=$(md5 -q "$tmp/out/mid.png" 2>/dev/null)
    mids[$tag]=$mid
    local ref=${ctl:+${mids[$ctl]}}; ref=${ref:-$pre}
    [ "$st" = ok ] && [ "$pl" != none ] && { [ -z "$mid" ] || [ "$mid" = "$ref" ]; } && st="FAIL not fired (mid = ${ctl:-pre})"
    [ "$st" = ok ] || failed=1
    mkdir -p "$shots/$tag"; cp "$tmp/out"/*.png "$shots/$tag/" 2>/dev/null
    echo "$tag $st $(perl -MTime::HiRes=time -e "printf '%.1f', time-$start")s $(cd "$tmp/out" 2>/dev/null && for f in *.png; do printf '%s=%s ' ${f%.png} $(md5 -q $f | cut -c1-6); done)"
    rm -rf "$tmp"
}
run user-event "$fixtures/trigger-user.pipeline"
run bell "$fixtures/trigger-bell.pipeline"
run bell none bell-none
run idle "$fixtures/trigger-idle.pipeline"
run tab none tab-none
run tab "$fixtures/trigger-tab.pipeline" tab tab-none
run click "$fixtures/trigger-click.pipeline"
echo DONE
exit $failed
