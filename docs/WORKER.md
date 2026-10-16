# Worker brief: add one shader

You build one shader for kitty-shaders. Your task row in
`docs/plans/collection-plan.md` names the shader, its look, its triggers and its source. This
file is the rest of what you need. The root reviews your diff and runs the live and perf lanes;
you do not.

## Read first

- `~/Projects/Opensources/kitty/docs/custom-shaders.rst`: how pipelines and shaders work.
- `~/Projects/Opensources/kitty/kitty/shaders/custom/types.slang`: the inputs your shader gets.
- `~/Projects/Opensources/kitty/kitty/shaders/custom/cursor-trail-particles.slang` and
  `cursor-trail-pixiedust.pipeline`: the `var` option pattern.
- The built-in shader nearest to yours, if your row names one (for example `tab-change.slang`
  or `focus-highlight.slang`).

## File fence

Touch only these files, in your own worktree, on your branch `ks-<n>-<name>`:

- `shaders/<name>.slang`
- `shaders/<name>.pipeline`, and `shaders/<name>-<preset>.pipeline` for each preset your row names

Do not edit `README.md`, `tools/`, `docs/`, `previews/` or `LICENSE`. If you think one of them
must change, say so in your report.

## Header comment

Start `shaders/<name>.slang` with this header, before the `import` line. `tools/catalog.py`
builds the README catalog from it and rejects a header that breaks these rules.

```
#language slang 2026
// Copyright (C) 2026 kitty-shaders contributors
// Distributed under terms of the GPLv3 license.
//
// Name: cursor-trail-comet
// Look: A thin tapered tail in the cursor color that fades fast.
// Requires: cursor_trail 1
// Option: TAIL_LENGTH (float, default 0.4): tail length as a fraction of the jump
// Option: FADE_MS (int, default 150): how fast the tail fades
// Source: Inspired by sahaj-b cursor_tail (MIT)
```

- `Name`, `Look` and `Source` appear exactly once. `Name` equals the file name without `.slang`.
- `Look` is one sentence that says what the user sees.
- `Requires` is one line per `kitty.conf` line the shader needs, for example
  `visual_bell_duration 0.5` for a bell shader, since kitty fires `bell-in-window` only when the
  visual bell is on. Leave it out when the shader needs nothing.
- `Option` is one line per tunable: name, type, default, and what it changes.
- `Source` is the credit from your row, as written there.

## Options

Expose every tunable as a `var` line in the pipeline, never as an edit to the `.slang` file:

```
startgroup
    animation_start cursor-trail-move
    animation_stop cursor-trail-stop
    var float TAIL_LENGTH 0.4
    shaders cursor-trail-comet
endgroup
```

A preset is another pipeline with different `var` values.

## Event shaders stop

A shader that reacts to an event (cursor move, click, bell, tab change, focus, user event,
idle) must stop animating when its effect ends: give its group an `animation_stop` and let the
effect reach zero by then. The perf lane fails a shader whose kitty keeps using CPU after the
effect, measured against kitty with no shader.

## Before you report

Run this in your worktree and keep the output:

```sh
PATH=$HOME/.local/bin:$PATH ~/.cache/kitty-shaders/kitty.app/Contents/MacOS/kitty +launch tools/check.py shaders/<name>*.pipeline
```

That kitty is the harness bundle from `tools/mkbundle.sh`; `slangc` is in `~/.local/bin`.

Every line must read `PASS`. It compiles with kitty's own Slang build, warnings as errors.
Commit your files on your branch, then report:

- the files you changed
- the `tools/check.py` output
- what each preset changes, in one line each
- anything in this brief you could not follow, and why
