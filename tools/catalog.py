#!/usr/bin/env python3
# Rewrite the catalog block of README.md from the header comment of every shaders/*.slang.
#   tools/catalog.py          rewrite README.md
#   tools/catalog.py --check  exit 1 when README.md is out of date or a header is malformed
# The header format is in docs/WORKER.md: "// Key: value" lines, where Name, Look and Source
# appear once, and Requires and Option may repeat.
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
START, END = '<!-- catalog:start -->', '<!-- catalog:end -->'
SINGLE = ('Name', 'Look', 'Source')
REPEATED = ('Requires', 'Option')
HEADER_LINE = re.compile(r'^// (%s): (\S.*?)[ \t]*$' % '|'.join(SINGLE + REPEATED))
# Every other line before `import` must be one of these: the header is a fixed grammar, so a
# near-miss key or a stray note is an error instead of a silently dropped line.
OTHER_LINES = re.compile(r'^(|#language slang [0-9]+|//|// Copyright \(C\) [0-9]{4} kitty-shaders contributors|'
                         r'// Distributed under terms of the GPLv3 license\.)$')


def parse_header(path: Path) -> dict:
    fields: dict = {k: [] for k in SINGLE + REPEATED}
    malformed = []
    try:
        text = path.read_text(encoding='utf-8-sig')
    except UnicodeDecodeError as e:
        raise ValueError(f'{path.relative_to(ROOT)}: not UTF-8 ({e})') from None
    lines = text.replace('\r\n', '\n').replace('\r', '\n').split('\n')
    end = next((i for i, line in enumerate(lines) if line.startswith('import ')), None)
    if end is None:
        raise ValueError(f'{path.relative_to(ROOT)}: no line starting with "import " (at column 0) ends the header')
    for line in lines[:end]:
        if m := HEADER_LINE.match(line):
            fields[m.group(1)].append(m.group(2))
        elif not OTHER_LINES.match(line.rstrip(" \t")):
            malformed.append(f'unexpected line before import: {line!r} (header lines are '
                             f'"// <{"|".join(SINGLE + REPEATED)}>: value"; move notes below the import line)')
    problems = malformed + [f'{k} must appear exactly once' for k in SINGLE if len(fields[k]) != 1]
    if fields['Name'] and fields['Name'][0] != path.stem:
        problems.append(f'Name {fields["Name"][0]!r} does not match the file name {path.stem!r}')
    if problems:
        raise ValueError(f'{path.relative_to(ROOT)}: ' + '; '.join(problems))
    return {k: (v[0] if k in SINGLE else v) for k, v in fields.items()}


def pipelines_using(name: str) -> list[str]:
    found = []
    for p in sorted((ROOT / 'shaders').glob('*.pipeline'), key=lambda p: p.stem):
        for line in p.read_text().splitlines():
            words = line.split()
            if words[:1] == ['shaders'] and name in words[1:]:
                found.append(p.stem)
                break
    return found


def entry(h: dict) -> str:
    name = h['Name']
    out = [f'### {name}', '', h['Look'], '']
    preview = ROOT / 'previews' / name / f'{name}-mid.png'
    if preview.exists():
        out += [f'![{name}](previews/{name}/{name}-mid.png)', '']
    out.append('Pipelines: ' + (', '.join(f'`{p}`' for p in pipelines_using(name)) or 'none'))
    out.append('')
    if h['Requires']:
        out += ['Needs in kitty.conf:', ''] + [f'- `{r}`' for r in h['Requires']] + ['']
    if h['Option']:
        out += ['Options (`var` lines in the pipeline):', ''] + [f'- {o}' for o in h['Option']] + ['']
    out += [f'Source: {h["Source"]}', '']
    return '\n'.join(out)


def render() -> str:
    headers = [parse_header(p) for p in sorted((ROOT / 'shaders').glob('*.slang'))]
    body = '\n'.join(entry(h) for h in headers) if headers else 'No shaders yet.\n'
    return f'{START}\n\n{body}\n{END}'


def main(args: list[str]) -> int:
    if args not in ([], ['--check']):
        print('usage: tools/catalog.py [--check]', file=sys.stderr)
        return 2
    readme = ROOT / 'README.md'
    text = readme.read_text()
    if START not in text or END not in text:
        print(f'README.md has no {START} ... {END} block', file=sys.stderr)
        return 1
    try:
        block = render()
    except ValueError as e:
        print(e, file=sys.stderr)
        return 1
    new = text[:text.index(START)] + block + text[text.index(END) + len(END):]
    if args == ['--check']:
        if new != text:
            print('README.md catalog is out of date: run tools/catalog.py', file=sys.stderr)
            return 1
        return 0
    readme.write_text(new)
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
