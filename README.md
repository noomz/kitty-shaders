# kitty-shaders

Custom shaders for the [kitty](https://sw.kovidgoyal.net/kitty/) terminal: cursor trails, click,
bell, tab and focus effects, and ambient looks. Each shader is a Slang file plus one or more
pipeline files that set when it runs and its options.

## Install

You need a kitty build with custom shader support (see `docs/custom-shaders.rst` in kitty).

```sh
git clone <this repo> ~/kitty-shaders
~/kitty-shaders/tools/install.sh
```

`install.sh` symlinks every `.slang` and `.pipeline` file in `shaders/` into `~/.config/kitty/shaders/`
(or `$KITTY_CONFIG_DIRECTORY/shaders/`, or `$XDG_CONFIG_HOME/kitty/shaders/`). It is safe to rerun. It does not replace a regular file of the same name; move your own file first.

Then name a pipeline in `kitty.conf` and reload the config:

```
custom_shaders cursor-trail-comet
```

Some shaders need other `kitty.conf` lines too. The catalog lists them under each shader.
Change a shader's options with the `var` lines in its pipeline file, or copy the pipeline under
a new name and edit the copy.

## Catalog

<!-- catalog:start -->

### bell-glitch

The bell pane briefly splits into red and cyan text layers that jitter and fade, on top of kitty's own visual bell flash.

![bell-glitch](previews/bell-glitch/bell-glitch-mid.png)

Pipelines: `bell-glitch`

Needs in kitty.conf:

- `visual_bell_duration 0.5`

Options (`var` lines in the pipeline):

- OFFSET_PX (float, default 6.0): maximum horizontal offset of each color layer in pixels
- BAND_HEIGHT_PX (float, default 24.0): height of the horizontal jitter bands in pixels
- JITTER_STEPS (int, default 14): number of jitter changes during the animation
- STRENGTH (float, default 0.9): blend strength of the split color layers from zero to one

Source: Original design

### bell-shake

The pane that rang the bell flashes an amber border and shakes sideways for half a second, on top of kitty's own visual bell flash.

![bell-shake](previews/bell-shake/bell-shake-mid.png)

Pipelines: `bell-shake`

Needs in kitty.conf:

- `visual_bell_duration 0.5`

Options (`var` lines in the pipeline):

- SHAKE_PX (float, default 10.0): peak sideways shake of the pane content in pixels
- SHAKE_CYCLES (float, default 4.0): number of back-and-forth swings during the effect
- BORDER_PX (float, default 4.0): width of the amber border in pixels
- BORDER_ALPHA (float, default 0.9): peak opacity of the amber border

Source: Original design

### click-sonar

A thin sonar ring ripples out from each mouse click and fades away.

![click-sonar](previews/click-sonar/click-sonar-mid.png)

Pipelines: `click-sonar`

Options (`var` lines in the pipeline):

- RING_RADIUS (float, default 100.0): how far the ring expands, in pixels
- RING_WIDTH (float, default 8.0): distance from the ring's center line to where it fades out, in pixels, so the ring is twice this wide
- AMPLITUDE (float, default 0.8): how strongly the ring tints the pixels it crosses

Source: Original design

### cursor-trail-comet

A thin tapered tail behind the cursor that fades fast, in the cursor color or the text color where the cursor color would be hard to see.

![cursor-trail-comet](previews/cursor-trail-comet/cursor-trail-comet-mid.png)

Pipelines: `cursor-trail-comet`

Needs in kitty.conf:

- `cursor_trail 1`

Options (`var` lines in the pipeline):

- TAIL_LENGTH (float, default 0.4): tail length as a fraction of the jump
- FADE_MS (int, default 150): how fast the tail fades, at most 200

Source: Inspired by sahaj-b cursor_tail (MIT)

### cursor-trail-nyan

Six rainbow bands stream behind the cursor along its jump, wiggle in two-frame steps and pull into the cursor.

![cursor-trail-nyan](previews/cursor-trail-nyan/cursor-trail-nyan-mid.png)

Pipelines: `cursor-trail-nyan`, `cursor-trail-nyan-hyper`, `cursor-trail-nyan-ribbon`

Needs in kitty.conf:

- `cursor_trail 1`

Options (`var` lines in the pipeline):

- LIFETIME_MS (int, default 500): how long a ribbon takes to pull into the cursor and vanish, at most 550
- BAND_WIDTH (float, default 1.0): total ribbon width in cursor heights
- STEP_WIGGLE (float, default 0.1): size of the two-frame step wiggle in cursor heights, 0 for none
- SINE_WIGGLE (float, default 0.0): size of a smooth sine wiggle in cursor heights, 0 for none
- TAPER (float, default 0.0): how much the ribbon thins toward its tail, 0 to 1
- HUE_CYCLE (float, default 0.0): hue rotations per second, 0 keeps the six fixed colors
- STARS (int, default 0): sparkling stars thrown off each jump, 0 to 16
- OPACITY (float, default 1.0): how opaque the ribbon is, 0 to 1

Source: Original design

### cursor-trail-sonic-boom

An expanding ring bursts around the cell where a long cursor jump lands.

![cursor-trail-sonic-boom](previews/cursor-trail-sonic-boom/cursor-trail-sonic-boom-mid.png)

Pipelines: `cursor-trail-sonic-boom`

Needs in kitty.conf:

- `cursor_trail 1`

Options (`var` lines in the pipeline):

- MIN_CELLS (float, default 4): jumps shorter than this many cells draw no ring
- RADIUS (float, default 12): how far the ring expands, in cell heights
- THICKNESS (float, default 2.5): ring thickness in pixels

Source: Inspired by sahaj-b sonic_boom (MIT)

### cursor-trail-sparks

Orange sparks spray from the moving cursor and fall with gravity, leaving brief afterglows.

![cursor-trail-sparks](previews/cursor-trail-sparks/cursor-trail-sparks-mid.png)

Pipelines: `cursor-trail-sparks`

Needs in kitty.conf:

- `cursor_trail 1`

Options (`var` lines in the pipeline):

- SPARK_COUNT (int, default 24): maximum sparks per move, limited to 6 through 64
- LIFETIME (float, default 0.65): spark lifetime in seconds, limited to 0.05 through 0.8
- SPEED (float, default 8.0): launch speed in cursor heights per second
- GRAVITY (float, default 28.0): downward acceleration in cursor heights per second squared
- SPARK_SIZE (float, default 0.14): spark radius as a fraction of cursor height
- AFTERGLOW_MS (float, default 65.0): afterglow decay time in milliseconds, limited to 1 through 80
- OPACITY (float, default 0.9): spark opacity from zero to one
- SPARK_COLOR (float3, default float3(1.0, 0.18, 0.015)): spark color in linear RGB

Source: Original design

### cursor-trail-sweep

A flat block spans the jump and shrinks into the cursor until it vanishes, in the cursor color or the text color where the cursor color would be hard to see.

![cursor-trail-sweep](previews/cursor-trail-sweep/cursor-trail-sweep-mid.png)

Pipelines: `cursor-trail-sweep`

Needs in kitty.conf:

- `cursor_trail 1`

Options (`var` lines in the pipeline):

- DURATION (float, default 0.3): seconds for the block to shrink into the cursor; clamped to 0.05 through 0.4
- OPACITY (float, default 0.8): maximum opacity of the block
- COVERAGE (float, default 1.0): fraction of the jump the block spans at the start, 1.0 for the whole jump

Source: Inspired by sahaj-b cursor_sweep (MIT)

### cursor-trail-warp

The cursor stretches and skews along each jump, then snaps back to its normal shape.

![cursor-trail-warp](previews/cursor-trail-warp/cursor-trail-warp-mid.png)

Pipelines: `cursor-trail-warp`

Needs in kitty.conf:

- `cursor_trail 1`

Options (`var` lines in the pipeline):

- STRETCH (float, default 0.35): extra cursor length as a fraction of the remaining jump
- MAX_STRETCH (float, default 6.0): maximum extra length, in cursor extents measured along the motion
- SKEW (float, default 0.65): shear along the motion, from -1 to 1
- OPACITY (float, default 0.85): opacity of the stretched part, from 0 to 1

Source: Inspired by sahaj-b cursor_warp (MIT)

### dither-1bit

The whole screen reduced to the terminal's two colors, separated by an ordered Bayer dither pattern.

![dither-1bit](previews/dither-1bit/dither-1bit-mid.png)

Pipelines: `dither-1bit`

Options (`var` lines in the pipeline):

- MATRIX_SIZE (int, default 8): edge length of the Bayer matrix, 4 or 8
- GAMMA (float, default 1.0): tone curve applied before thresholding; below 1 favors the text color

Source: Bayer matrix (public domain)

### focus-mode

The whole window desaturates to grayscale until toggled back.

![focus-mode](previews/focus-mode/focus-mode-mid.png)

Pipelines: `focus-mode`

Needs in kitty.conf:

- `map ctrl+shift+f12 shader_event focus-mode`

Options (`var` lines in the pipeline):

- STRENGTH (float, default 1.0): desaturation strength, 1.0 is full grayscale

Source: Ideas from Microsoft Terminal Grayscale.hlsl (MIT)

### focus-vignette

Unfocused panes dim and the focused pane gets a soft vignette, eased as focus moves.

![focus-vignette](previews/focus-vignette/focus-vignette-mid.png)

Pipelines: `focus-vignette`

Options (`var` lines in the pipeline):

- INACTIVE_DIM (float, default 0.45): brightness kept on unfocused panes
- VIGNETTE_STRENGTH (float, default 0.4): how far the focused pane's edges darken
- VIGNETTE_INNER (float, default 0.35): fraction of the pane that stays clear of the vignette

Source: Original design

### idle-starfield

Idle text fades into white stars racing outward across a dark field.

![idle-starfield](previews/idle-starfield/idle-starfield-mid.png)

Pipelines: `idle-starfield`

Needs in kitty.conf:

- `cursor_stop_blinking_after 15`
- `cursor_blink_interval 0.5`

Options (`var` lines in the pipeline):

- FADE_MS (int, default 700): milliseconds for text to fade away
- SPEED (float, default 0.3): star flight cycles per second, clamped to 0.01 through 2
- STAR_SIZE (float, default 1.2): star radius in pixels, clamped to 0.5 through 4
- STREAK_LENGTH (float, default 0.15): radial trail fraction, clamped to 0 through 0.4

Source: Original design

### phosphor

Text that scrolls or changes leaves faint green ghost copies that fade out like an old phosphor screen, cursor included.

![phosphor](previews/phosphor/phosphor-mid.png)

Pipelines: `phosphor`

Needs in kitty.conf:

- `cursor_blink_interval 0`

Options (`var` lines in the pipeline):

- FADE_MS (int, default 600): how long a ghost takes to fade out
- GHOST_STRENGTH (float, default 0.5): how strongly the ghost tints the screen

Source: Original design

### slow-gradient

A faint tint on the empty background, dark on dark schemes and light on light ones, whose hue drifts slowly through the color wheel over minutes.

![slow-gradient](previews/slow-gradient/slow-gradient-mid.png)

Pipelines: `slow-gradient`

Options (`var` lines in the pipeline):

- STRENGTH (float, default 0.35): how strongly the tint colors the empty background
- HUE_SECONDS (int, default 240): seconds for one full trip through the hues
- LIGHTNESS (float, default 0.1): how far the tint departs from black on dark schemes or white on light ones, scaled up 4.5 times on light schemes, where values above 0.13 add nothing
- SPAN (float, default 0.12): fraction of the hue wheel spanned from top of screen to bottom

Source: Original design

### snow

Soft flakes, white on a dark scheme and gray on a light one, drift down behind the text, always on.

![snow](previews/snow/snow-mid.png)

Pipelines: `snow`

Options (`var` lines in the pipeline):

- FLAKE_COUNT (int, default 40): about this many flakes on screen at once, from 1 to 96 (values outside are clamped)
- SPEED (float, default 0.10): fall speed of the nearer flakes in window heights per second; the farther layer falls at 0.6 of it
- SIZE (float, default 1.6): flake radius in pixels, scaled up in windows taller than 1080 pixels
- DRIFT (float, default 0.015): horizontal sway in window widths, capped so a flake stays inside its cell (about 0.08 in a 1920x1080 window)
- OPACITY (float, default 0.6): flake opacity

Source: Original design

### tab-slide

The new tab slides over the old tab away from the tab bar with a straight seam.

![tab-slide](previews/tab-slide/tab-slide-mid.png)

Pipelines: `tab-slide`

Options (`var` lines in the pipeline):

- EASE_POWER (float, default 2.0): ease-out strength, with 1.0 giving constant speed

Source: Original design

### vhs

Red and cyan fringes bleed beside glyphs beneath a rolling tracking band and occasional picture jumps.

![vhs](previews/vhs/vhs-mid.png)

Pipelines: `vhs`

Options (`var` lines in the pipeline):

- CHROMA_PX (float, default 1.5): horizontal separation of red and cyan in pixels
- CHROMA_STRENGTH (float, default 0.7): blend of separated channels with the original text
- TRACKING_WIDTH (float, default 0.08): tracking band width as a fraction of screen height
- TRACKING_SPEED (float, default 0.12): downward tracking band travel in screen heights per second
- TRACKING_PX (float, default 3.0): horizontal tracking distortion in pixels
- TRACKING_STRENGTH (float, default 0.08): tracking band contrast on light and dark backgrounds
- JUMP_PX (float, default 5.0): vertical picture jump height in pixels
- JUMP_INTERVAL (int, default 8): seconds between picture jumps
- JUMP_DURATION (float, default 0.15): picture jump duration in seconds

Source: Ideas from Microsoft Terminal Retro.hlsl (MIT)

<!-- catalog:end -->

## Development

- `~/.cache/kitty-shaders/kitty.app/Contents/MacOS/kitty +launch tools/check.py shaders/*.pipeline` compiles every pipeline with kitty's own
  Slang build, with warnings as errors. It needs at least one pipeline, or the glob stays
  literal and the check fails.
- `tools/catalog.py` rewrites the catalog above from each shader's header comment.
- `tools/shoot.sh <pipeline> <scenario> <out-dir>` runs a throwaway kitty, drives a scenario and
  saves screenshots. Live tests run in a tart macOS VM; see `tools/vminstall.sh`.
- `docs/WORKER.md` is the brief for anyone adding a shader.

## License

GPL-3.0, the same as kitty, because the shaders import kitty's `kitty_custom_shader_types`
module. See `LICENSE`.
