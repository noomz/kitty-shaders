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

No shaders yet.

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
