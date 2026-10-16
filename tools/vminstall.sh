#!/bin/sh
# Install the harness into the running tart VM: the private kitty bundle from tools/mkbundle.sh
# (as ~/ks/kitty.app), the GL shim (~/ks/glshim.dylib) and the winfind binary (the guest has
# no Swift compiler or C compiler).  Copies go over ssh with tar because the shared folder
# breaks the bundle's symlinks.
#   tools/vminstall.sh
# Then run lanes in the guest with KS_VM=1, e.g.:
#   tools/vm.sh 'export PATH=$HOME/ks/vmdeps/bin:$PATH KS_KITTY=$HOME/ks/kitty.app/Contents/MacOS/kitty KS_VM=1
#                cd "/Volumes/My Shared Files/ks" && tools/shoot.sh <pipeline> <scenario> /tmp/out'
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
cache="$HOME/.cache/kitty-shaders"
[ -d "$cache/kitty.app" ] || { echo "no $cache/kitty.app, run tools/mkbundle.sh" >&2; exit 1; }
if ! [ "$cache/winfind" -nt "$here/winfind.swift" ]; then
    if xcode-select -p >/dev/null 2>&1; then swiftc -O -o "$cache/winfind" "$here/winfind.swift"
    elif ! [ -x "$cache/winfind" ]; then echo "no $cache/winfind and no swiftc" >&2; exit 1; fi
fi
[ "$cache/glshim.dylib" -nt "$here/glshim.c" ] || clang -dynamiclib -framework IOKit -framework CoreFoundation -o "$cache/glshim.dylib" "$here/glshim.c"
# Tar into a file first: sh has no pipefail, so a failed tar in a pipe would go unnoticed.
tarball="$(mktemp -t ks-vminstall)"
trap 'rm -f "$tarball"' EXIT
tar -C "$cache" -cf "$tarball" kitty.app glshim.dylib
"$here/vm.sh" 'set -e
    [ -x ~/ks/vmdeps/bin/slangc ] || { echo "no ~/ks/vmdeps/bin/slangc in the guest" >&2; exit 1; }
    mkdir -p ~/ks
    rm -rf ~/ks/kitty.app
    tar -C ~/ks -xf -
    ln -sfn ~/ks/vmdeps/bin/slangc ~/ks/kitty.app/Contents/MacOS/slangc' <"$tarball"
tar -C "$cache" -cf "$tarball" winfind
"$here/vm.sh" 'mkdir -p ~/.cache/kitty-shaders && tar -C ~/.cache/kitty-shaders -xf -' <"$tarball"
# Remote tar exits 0 on empty input, so compare what landed with what was sent.
sums='shasum ~/ks/glshim.dylib ~/.cache/kitty-shaders/winfind ~/ks/kitty.app/Contents/MacOS/kitty | cut -d" " -f1'
want="$(cd "$cache" && shasum glshim.dylib winfind kitty.app/Contents/MacOS/kitty | cut -d" " -f1)"
got="$("$here/vm.sh" "$sums" </dev/null)"
[ "$got" = "$want" ] || { echo "guest files differ from the host's after shipping" >&2; exit 1; }
"$here/vm.sh" '~/ks/kitty.app/Contents/MacOS/kitty --version' </dev/null
