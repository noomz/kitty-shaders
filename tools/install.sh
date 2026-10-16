#!/bin/sh
# Symlink every shaders/*.slang and shaders/*.pipeline into the kitty config shaders dir.
# Safe to rerun. Refuses to replace a regular file or a link that points outside shaders/.
set -eu
src="$(CDPATH= cd -- "$(dirname "$0")/../shaders" && pwd)"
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
    if [ -L "$target" ]; then
        # Compare physical paths, so /tmp vs /private/tmp, relative links and ../ tricks resolve.
        link="$(readlink "$target")"
        case "$link" in /*) ;; *) link="$dest/$link" ;; esac
        linkdir="$(CDPATH= cd -- "$(dirname "$link")" 2>/dev/null && pwd -P || true)"
        case "$linkdir" in
            "$(CDPATH= cd -- "$src" && pwd -P)") ;;
            *)
                echo "refusing to overwrite foreign symlink: $target" >&2
                status=1
                continue
                ;;
        esac
    fi
    ln -sfn "$f" "$target"
    echo "linked $target"
done
exit $status
