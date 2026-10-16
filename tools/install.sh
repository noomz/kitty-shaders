#!/bin/sh
# Symlink every shaders/*.slang and shaders/*.pipeline into the kitty config shaders dir.
# Safe to rerun. Refuses to replace a regular file.
set -eu
src="$(cd "$(dirname "$0")/../shaders" && pwd)"
dest="${KITTY_CONFIG_DIRECTORY:-${XDG_CONFIG_HOME:-$HOME/.config}/kitty}/shaders"
mkdir -p "$dest"
status=0
for f in "$src"/*.slang "$src"/*.pipeline; do
    [ -e "$f" ] || continue
    target="$dest/$(basename "$f")"
    if [ -e "$target" ] && [ ! -L "$target" ]; then
        echo "refusing to overwrite regular file: $target" >&2
        status=1
        continue
    fi
    ln -sfn "$f" "$target"
    echo "linked $target"
done
exit $status
