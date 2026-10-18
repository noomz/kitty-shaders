# Worker brief: add one shader

You build one shader for kitty-shaders. Your task row in
`docs/plans/collection-plan.md` names the shader, its look, its triggers and its source. This
file is the rest of what you need. The root reviews your diff and runs the live and perf lanes;
you do not.

## Read first

Paths are in your kitty source checkout.

- `docs/custom-shaders.rst`: how pipelines and shaders work.
- `kitty/shaders/custom/types.slang`: the inputs your shader gets.
- `kitty/shaders/custom/cursor-trail-particles.slang` and
  `kitty/shaders/custom/cursor-trail-pixiedust.pipeline`: the `var` option pattern.
- The built-in shader nearest to yours: `tab-change.slang` for tab-slide, `focus-highlight.slang`
  and `dim-inactive-windows.pipeline` for focus-vignette and focus-mode, `pond-ripple` for
  click-sonar, `northern-lights.pipeline` for any shader that keeps a `persist` history, and any
  other your row names.

## File fence

Touch only these files, in your own worktree, on your branch `ks-<n>-<name>`:

- `shaders/<name>.slang`
- `shaders/<name>.pipeline`, and one pipeline per preset, named as your row lists it (for
  example `shaders/cursor-trail-nyan-ribbon.pipeline`)

Do not edit `README.md`, `tools/`, `docs/`, `previews/` or `LICENSE`. If you think one of them
must change, say so in your report.

## Header comment

Start `shaders/<name>.slang` with this header, before the `import` line. `tools/catalog.py`
builds the README catalog from it and rejects a header that breaks these rules. To check your
header without editing `README.md`, run `tools/catalog.py --check`: on your branch it always
exits 1, and the message tells you which case you are in. `README.md catalog is out of date`
means your header parsed; any other message names what is wrong with it.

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
  visual bell is on. A `user-idle` shader needs `cursor_stop_blinking_after` above 0 (the idle
  threshold; kitty's default is 15 seconds), so name the value your row assumes. It also needs a
  blinking cursor, so list `cursor_blink_interval 0.5`: with `cursor_blink_interval 0`, kitty
  schedules no wakeup for the threshold while the shader is inactive, so `user-idle` fires late
  or never. (kitty's default, -1, blinks at the system rate and works.) A shader fired by a user event needs its key mapping, for
  example `map ctrl+shift+f12 shader_event focus-mode`; the pipeline names it with the `user:`
  prefix, as in `animation_toggle user:focus-mode`. Leave it out when the shader needs nothing.
- `Option` is one line per tunable: name, type, default, and what it changes.
- `Source` is the credit from your row, as written there.
- The header is a fixed form. Before `import`, every line must be one of the template's: the
  `#language` line, the `// Copyright` and `// Distributed under` lines, an empty `//`, or a key
  line spelled exactly as above (`// Key: value`, one space after `//` and after the colon, and a
  value). `tools/catalog.py` rejects any other line there, so put every note below `import`.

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

Every `var` name must also be a top-level `static const` of the same name and type in the
`.slang` file, with the default as its value:

```
static const float TAIL_LENGTH = 0.4;
```

kitty replaces only those declarations. A `var` with no matching `static const` is silently
ignored, and `tools/check.py` does not catch it. A `var` of another type retypes the const, which
can silently change the math; `tools/check.py` catches only some of those. So check each name and
type by eye, and keep them identical. See `MODE` in
`cursor-trail-particles.slang` and `var int MODE 2` in `cursor-trail-pixiedust.pipeline`.

A preset is another pipeline with different `var` values.

Put each `var` inside the group that reads it, never at the top level. Users chain shaders
(`custom_shaders a b c`), and kitty joins the pipelines into one (`merge_pipelines` in
`kitty/shaders/slang.py`), so a top-level `var` reaches every group of every chained shader.

## Event shaders stop

A shader that reacts to a cursor move, click, bell or tab change must stop animating when its
effect ends: give its group an `animation_stop` and let the effect reach zero by then. Focus,
toggle (user event), idle and ambient shaders follow the rules below instead. The perf lane
fails a shader whose kitty keeps using CPU after the effect, measured against kitty with no
shader.

A stop event ends the group at once: kitty does not draw it after that. When the effect keeps
moving after its event (sparks that fall, a ring that bursts after the cursor lands, a fade),
use a duration instead, `animation_stop <ms>`, with `animation_step 16` for smooth motion, as
`cursor-trail-pixiedust.pipeline` does. A new start event restarts the timer.

kitty uses a shader's `pointer_map()` only for a group that covers the whole screen, writes the
default output and stays on until an event turns it off (`group_moves_content` in
`kitty/shaders/slang.py`). In a group with a duration it has no effect, so a short shake or warp
does not need one.

Focus moves between panes fire `window-focus-in` and `window-focus-out` in the same tick, and a
`window-focus-out` or `os-window-focus-out` stop blocks a start in that tick (for other events
the start wins). So a group
with `animation_start window-focus-in` and `animation_stop window-focus-out` runs at most until
the first pane switch. Build a focus shader from two groups:

- a steady look: one always-on group with `animation_step 0`, as
  `dim-inactive-windows.pipeline` does; it redraws only when focus or content changes;
- an eased change, if your row asks for one: `animation_start window-focus-in`,
  `animation_stop <ms>`, `animation_step 16`.

## Several groups, one shader

Groups run in order. A group with the default output draws over the output of the one before;
a group that writes a named texture leaves the frame unchanged for the next group. So in the focus
shape the eased group must add only the change, not repeat the steady dim, or the dim doubles
during the ease and pops back at the end.

A shader that needs several groups (a `textures ... persist` history for sparks, tab-slide or
phosphor) still uses one `.slang` file: every group names it in `shaders`, and every group sets
a `var int PASS` that the shader branches on. Since every group sets it, give
the `static const int PASS` the last group's value. Do not branch on `t.group`: it is the group's index
in the chained pipeline, so it shifts when another shader is listed first (sparks after nyan
tinted the whole screen orange). kitty has one `persist` per window, shared by the whole chain,
so two shaders that keep a `persist` history cannot run together.
kitty's rules for named textures, from `kitty/shaders.c` and `kitty/shaders/slang.py`:

- Declare every named texture on the top-level `textures` line. `tools/check.py` does not catch
  a missing one.
- The last group in the pipeline cannot write a named texture (`check.py` fails it).
- A group that samples its own output texture silently reads the backbuffer instead.
- In each frame, the last *active* group draws to the screen, whatever its `output_texture`
  says. A texture writer followed only by groups that are inactive at that moment draws to the
  screen and writes nothing. Follow a writer with `attach` groups, which are active whenever the
  group before them is, as kitty's `northern-lights.pipeline` does.
- An `attach` group's own `animation_step` counts toward kitty's redraw rate, and it defaults to
  50 ms. Give each attach group the same `animation_step` as its writer: after an
  `animation_step 0` writer, a default attach group redraws at 20 fps for as long as the writer
  is active, and the perf lane fails.
- `persist` keeps its last frame between activations (kitty recreates it only when the window
  grows); `a` and `b` are shared by every OS window, so do not count on them between frames.
  An effect that restarts (sparks on the next jump) must fade its history to zero before its
  stop, or the old frame shows again on the next start.
- A group with `animation_start` is inactive before its event, so it cannot record the frames
  before it.

This brief prescribes no multi-group shape: design yours from these rules and kitty's built-in
pipelines, and say in your report how its groups order their reads and writes. The root's live
lane proves it.

## Toggle, idle and ambient shaders

A toggle group (`animation_toggle`) is an exception to the stop rule. It has no `animation_start` and no
`animation_stop`: it stays on until the second toggle, and an `animation_stop` would end it early.
If the toggled look does not move (focus-mode's grayscale), add `animation_step 0`, so kitty
redraws only when content changes instead of every 50 ms.

An idle shader (`animation_start user-idle`, `animation_stop user-activity`) runs for as long as
the user is idle. With no duration in `animation_stop`, `animation_progress` stays 0, so a fade-in
cannot use it. Give it a long duration instead, `animation_stop user-activity|3600000` (an hour,
so input still ends it first), and fade with
`saturate(t.animation_progress * 3600000.0 / FADE_MS)`. Its perf run passes `KS_OPTS="-o cursor_stop_blinking_after=15" KS_IDLE_MS=16000`:
the shader fires at 15 s, the scenario's last pointer move ends it, and the 10-second measurement
ends before the next 15-second threshold, so the rule measures that the effect stopped.

An ambient shader (always on, such as snow, slow-gradient, vhs, dither or phosphor) has no
`animation_start` or `animation_toggle`, so it runs on every frame step. Its perf budget is at
most 8 CPU points over kitty with no shader. Use `animation_step 0` only for a look that does not
change between frames (dither-1bit), and a step longer than 50 ms for a slow one (slow-gradient).
A look with afterimages or motion (phosphor's fading ghosts, snow, vhs) needs a nonzero step.

## Before you report

Run this in your worktree and keep the output:

```sh
~/.cache/kitty-shaders/kitty.app/Contents/MacOS/kitty +launch tools/check.py shaders/<name>*.pipeline
```

This command replaces the bare `kitty +launch tools/check.py` in your row: a bare `kitty` can
be an installed build whose `shaders/` do not match its Python. The bundle comes from
`tools/mkbundle.sh`. kitty runs `$SLANGC` or the `slangc` on `PATH`, which must be the version in
the bundle's `Contents/Resources/kitty/shaders/slangc.version`.

Every line must read `PASS`. It compiles with kitty's own Slang build, warnings as errors.
Commit your files on your branch, then report:

- the files you changed
- the `tools/check.py` output
- what each preset changes, in one line each
- anything in this brief you could not follow, and why
