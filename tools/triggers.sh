#!/bin/zsh
# Trigger lane: one tools/shoot.sh run per trigger, each with a fixture that wraps kitty's
# built-in negative shader, so a fired trigger inverts the window.  Runs in the tart guest
# (after tools/vminstall.sh):
#   tools/vm.sh 'nohup "/Volumes/My Shared Files/ks/tools/triggers.sh" > /tmp/triggers.log 2>&1 &'
# One line per run: <tag> ok|FAIL <seconds> <shot>=<md5 prefix>...  A shader run is ok when
# shoot.sh passes and the trigger fired: mid is more than 0.3 brighter than pre and than the
# control run's mid when one is named.  Hashes cannot judge this: kitty's own bell flash and
# cursor differ from run to run.  The controls run without a shader: tab-none because pre and mid show different
# tabs, bell-none because its mid shows kitty's own visual bell.  Shots land in ~/.cache/kitty-shaders/triggers/.  Exits 1 if any run failed.
export PATH=$HOME/ks/vmdeps/bin:$PATH KS_KITTY=$HOME/ks/kitty.app/Contents/MacOS/kitty KS_VM=1
here="${0:A:h}"
fixtures="$here/fixtures"
shots="/Volumes/My Shared Files/kcache/triggers"
cd "$here/.."
rm -rf "$shots"
typeset -A mids
failed=0
lum() {  # mean brightness 0..1 of a PNG, from a 64-pixel BMP made by sips
    local dir=$(mktemp -d -t ks-lum) bmp
    bmp=$dir/x.bmp
    sips -s format bmp -Z 64 "$1" --out "$bmp" >/dev/null || { rm -rf "$dir"; return 1; }
    perl -e 'local $/; open my $f, "<:raw", $ARGV[0] or die; my $d = <$f>;
        my ($off, $w, $h, $bpp) = (unpack("V", substr($d, 10, 4)), unpack("l<", substr($d, 18, 4)),
            abs(unpack("l<", substr($d, 22, 4))), unpack("v", substr($d, 28, 2)));
        my $bp = $bpp / 8; my $row = int(($w * $bpp + 31) / 32) * 4; my ($s, $n) = (0, 0);
        for my $y (0 .. $h - 1) { for my $x (0 .. $w - 1) {
            my ($b, $g, $r) = unpack("C3", substr($d, $off + $y * $row + $x * $bp, 3));
            $s += ($r + $g + $b) / 765; $n++ } }
        printf "%.3f", $s / $n' "$bmp"
    rm -rf "$dir"
}
run() {  # <scenario> <pipeline|none> [tag] [control tag]
    local sc=$1 pl=$2 tag=${3:-$1} ctl=${4:-} st tmp=$(mktemp -d /tmp/trigger-$1.XXXXXX)
    local start=$(perl -MTime::HiRes=time -e 'print time')
    if tools/shoot.sh "$pl" "$sc" "$tmp/out" >/dev/null 2>"$tmp/err"; then st=ok; else st="FAIL $(/usr/bin/grep -m1 -iE 'error|fail|no |not |lost ' "$tmp/err")"; fi
    local pre=$(lum "$tmp/out/pre.png" 2>/dev/null) mid=$(lum "$tmp/out/mid.png" 2>/dev/null)
    mids[$tag]=$mid
    # The reference is the brighter of pre and the control's mid, so a window inverted from the
    # start does not pass as fired.
    local ref=$pre c=${ctl:+${mids[$ctl]:-}}
    if [ -n "$ctl" ]; then
        if [ -z "$c" ]; then ref=''; elif (( c > ref )); then ref=$c; fi
    fi
    [ "$st" = ok ] && [ "$pl" != none ] && [ -z "$ref" -o -z "$pre" ] && st="FAIL no reference (pre or control ${ctl:-none} has no shot)"
    # The fixtures invert a dark window, so a fired mid is far brighter than its reference
    # (about 0.9 against 0.05, or 0.4 for kitty's own bell flash).
    [ "$st" = ok ] && [ "$pl" != none ] && { [ -z "$mid" ] || (( mid - ref <= 0.3 )); } && st="FAIL not fired (mid $mid, ${ctl:-pre} $ref)"
    [ "$st" = ok ] || failed=1
    mkdir -p "$shots/$tag"; cp "$tmp/out"/*.png "$shots/$tag/" 2>/dev/null
    echo "$tag $st $(perl -MTime::HiRes=time -e "printf '%.1f', time-$start")s $(cd "$tmp/out" 2>/dev/null && for f in *.png; do printf '%s=%s ' ${f%.png} $(md5 -q $f | cut -c1-6); done)"
    rm -rf "$tmp"
}
run user-event "$fixtures/trigger-user.pipeline"
run bell none bell-none
run bell "$fixtures/trigger-bell.pipeline" bell bell-none
run idle "$fixtures/trigger-idle.pipeline"
run tab none tab-none
run tab "$fixtures/trigger-tab.pipeline" tab tab-none
run click "$fixtures/trigger-click.pipeline"
echo DONE
exit $failed
