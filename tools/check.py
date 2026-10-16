#!/usr/bin/env python3
# Compile kitty custom shader pipelines headlessly. Run as: kitty +launch tools/check.py <pipeline>...
# Uses kitty's own pipeline parser and slangc build, which compile with -warnings-as-errors all.
import os
import sys
import tempfile

from kitty.shaders.slang import build_custom_shader_pipeline_glsl, parse_pipeline


def check(path: str, cache_dir: str) -> str | None:
    try:
        build_custom_shader_pipeline_glsl(parse_pipeline(os.path.abspath(path)), cache_dir)
    except Exception as e:
        return str(e) or type(e).__name__
    return None


def main(paths: list[str]) -> int:
    if not paths:
        print('usage: kitty +launch tools/check.py <pipeline>...', file=sys.stderr)
        return 2
    failed = 0
    with tempfile.TemporaryDirectory(prefix='ks-check-') as cache_dir:
        for path in paths:
            err = check(path, cache_dir)
            if err is None:
                print(f'PASS {path}')
            else:
                failed += 1
                print(f'FAIL {path}\n{err}')
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
