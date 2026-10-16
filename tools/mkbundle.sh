#!/bin/sh
# Make the private kitty bundle the harness runs: a copy of an installed kitty.app
# with the shader programs from a kitty source build, so the harness never touches
# the copy the operator runs.  Usage: tools/mkbundle.sh [kitty.app] [kitty source dir]
set -eu
app="${1:-/Applications/kitty.app}"
src="${2:-$HOME/Projects/Opensources/kitty}"
dest="$HOME/.cache/kitty-shaders/kitty.app"
mkdir -p "$(dirname "$dest")"
rm -rf "$dest"
cp -R "$app" "$dest"
if [ -d "$src/shaders" ]; then
    rm -rf "$dest/Contents/Resources/kitty/shaders"
    cp -R "$src/shaders" "$dest/Contents/Resources/kitty/shaders"
fi
"$dest/Contents/MacOS/kitty" --version
