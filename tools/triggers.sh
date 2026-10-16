#!/bin/zsh
# Trigger lane: one tools/shoot.sh run per trigger, each with a fixture that wraps kitty's
# built-in negative shader, so a fired trigger inverts the window.  Runs in the tart guest
# (after tools/vminstall.sh):
#   tools/vm.sh 'nohup "/Volumes/My Shared Files/ks/tools/triggers.sh" > /tmp/triggers.log 2>&1 &'
# One line per run: <scenario> ok|FAIL <seconds> <shot>=<md5 prefix>...  A trigger fired when
# mid differs from pre.  bell-none runs without a shader: its mid shows kitty's own visual bell,
# which the bell run must not be mistaken for.  Shots land in ~/.cache/kitty-shaders/triggers/.
export PATH=$HOME/ks/vmdeps/bin:$PATH KS_KITTY=$HOME/ks/kitty.app/Contents/MacOS/kitty KS_VM=1
here="${0:A:h}"
fixtures="$here/fixtures"
shots="/Volumes/My Shared Files/kcache/triggers"
cd "$here/.."
rm -rf "$shots"
run() {  # <scenario> <pipeline|none> [tag]
    local sc=$1 pl=$2 tag=${3:-$1} st tmp=/tmp/trigger-$tag
    local start=$(perl -MTime::HiRes=time -e 'print time')
    if tools/shoot.sh "$pl" "$sc" "$tmp" >/dev/null 2>"$tmp.err"; then st=ok; else st="FAIL $(/usr/bin/grep -m1 -i error "$tmp.err")"; fi
    mkdir -p "$shots/$tag"; cp "$tmp"/*.png "$shots/$tag/" 2>/dev/null
    echo "$tag $st $(perl -MTime::HiRes=time -e "printf '%.1f', time-$start")s $(cd "$tmp" 2>/dev/null && for f in *.png; do printf '%s=%s ' ${f%.png} $(md5 -q $f | cut -c1-6); done)"
    rm -rf "$tmp" "$tmp.err"
}
run user-event "$fixtures/trigger-user.pipeline"
run bell "$fixtures/trigger-bell.pipeline"
run bell none bell-none
run idle "$fixtures/trigger-idle.pipeline"
run tab "$fixtures/trigger-tab.pipeline"
run click "$fixtures/trigger-click.pipeline"
echo DONE
