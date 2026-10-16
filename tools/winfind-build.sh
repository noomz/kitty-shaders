#!/bin/sh
# Build tools/winfind.swift into <out> when <out> is missing or older than the source.
#   tools/winfind-build.sh <out>
# Builds beside <out> and renames, so a parallel lane never runs a half-written binary.
# Without a Swift toolchain (the tart guest: its swiftc only opens an install dialog) a stale
# binary is an error, fixed by rerunning tools/vminstall.sh on the host.
set -eu
src="$(dirname "$0")/winfind.swift"
out="$1"
[ "$out" -nt "$src" ] && exit 0
if ! xcode-select -p >/dev/null 2>&1; then
    echo "$out is missing or older than winfind.swift and there is no Swift toolchain: run tools/vminstall.sh on the host" >&2
    exit 1
fi
swiftc -O -o "$out.$$" "$src" || { rm -f "$out.$$"; echo "winfind build failed: $src" >&2; exit 1; }
mv "$out.$$" "$out"
