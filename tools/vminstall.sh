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
[ "$cache/winfind" -nt "$here/winfind.swift" ] || swiftc -O -o "$cache/winfind" "$here/winfind.swift"
[ "$cache/glshim.dylib" -nt "$here/glshim.c" ] || clang -dynamiclib -framework IOKit -framework CoreFoundation -o "$cache/glshim.dylib" "$here/glshim.c"
tar -C "$cache" -cf - kitty.app glshim.dylib | "$here/vm.sh" 'set -e
    rm -rf ~/ks/kitty.app
    tar -C ~/ks -xf -
    ln -sfn ~/ks/vmdeps/bin/slangc ~/ks/kitty.app/Contents/MacOS/slangc'
tar -C "$cache" -cf - winfind | "$here/vm.sh" 'mkdir -p ~/.cache/kitty-shaders && tar -C ~/.cache/kitty-shaders -xf -'
"$here/vm.sh" '~/ks/kitty.app/Contents/MacOS/kitty --version'
