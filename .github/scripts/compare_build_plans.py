#!/usr/bin/env python3
"""List updated ports by diffing the vcpkg install plans of two CI logs.

Usage:
  compare_build_plans.py BASE HEAD

BASE and HEAD are log files or directories of *.log files, one per platform
(e.g. downloaded GitHub Actions job logs). Output is a Markdown list:
  * <port> <old-version> -> <new-version>
with '-.-.-' for added or removed ports.
"""
from __future__ import annotations

import argparse
import re
from pathlib import Path

TIMESTAMP_RE = re.compile(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?Z\s?')
# e.g. "  * qtbase[core]:x64-windows@6.12.1#1 -- overlay/ports/qtbase"
ROW_RE = re.compile(r'^\s*(?:\*\s+)?(?P<spec>\S+):[^@\s]+@(?P<ver>\S+)(?:\s+--\s+.*)?\s*$')
START = 'The following packages will be built and installed'


def parse_plan(path: Path, versions: dict[str, str]) -> None:
    in_plan = False
    with open(path, encoding='utf-8', errors='replace') as f:
        for raw in f:
            line = TIMESTAMP_RE.sub('', raw)
            if not in_plan:
                in_plan = START in line
                continue
            m = ROW_RE.match(line)
            if m:
                name, ver = m['spec'].split('[', 1)[0], m['ver']
                if versions.setdefault(name, ver) != ver:
                    raise ValueError(f'{path}: conflicting versions for {name}: {versions[name]} vs {ver}')
            elif versions and line.strip():
                break
    if not in_plan:
        raise ValueError(f'{path}: install plan not found')


def load(arg: Path) -> dict[str, str]:
    files = sorted(arg.glob('*.log')) if arg.is_dir() else [arg]
    if not files:
        raise ValueError(f'no logs found: {arg}')
    versions = {}
    for path in files:
        parse_plan(path, versions)
    return versions


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('base', type=Path, help='base log file or directory of *.log files')
    ap.add_argument('head', type=Path, help='head log file or directory of *.log files')
    args = ap.parse_args()

    base, head = load(args.base), load(args.head)
    for name in sorted(base.keys() | head.keys()):
        old, new = base.get(name, '-.-.-'), head.get(name, '-.-.-')
        if old != new:
            print(f'* {name} {old} -> {new}')


if __name__ == '__main__':
    main()
