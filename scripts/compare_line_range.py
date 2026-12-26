#!/usr/bin/env python3
"""Compare one line range of a file at a git revision with the same range in the working tree (R03-G20-02).

`python3 scripts/compare_line_range.py <revision> <path> <first> <last>` prints the lines `first` ... `last`
(1-based, inclusive) of `<path>` in the working tree and exits 0 when they equal the same lines of `<path>` at
`<revision>`; otherwise it prints both ranges and exits 1. A bad range, a missing file or an unknown revision exits 2.
Used where an evidence command must keep a block of a migrated file byte-identical (an argument list, no shell).
"""
import subprocess
import sys
from pathlib import Path


def line_range(text: str, first: int, last: int) -> list[str]:
    """The lines `first` ... `last` (1-based, inclusive) of `text`; fewer when the text is shorter."""
    return text.split("\n")[first - 1:last]


def main(argv: list[str]) -> int:
    if len(argv) != 4:
        print("usage: compare_line_range.py <revision> <path> <first> <last>", file=sys.stderr)
        return 2
    revision, path, first_text, last_text = argv
    try:
        first, last = int(first_text), int(last_text)
    except ValueError:
        print("first and last must be whole numbers", file=sys.stderr)
        return 2
    if first < 1 or last < first:
        print(f"bad range {first}...{last}", file=sys.stderr)
        return 2
    shown = subprocess.run(["git", "show", f"{revision}:{path}"], capture_output=True, text=True)
    if shown.returncode != 0 or not Path(path).is_file():
        print(f"cannot read {path} at {revision} and in the working tree", file=sys.stderr)
        return 2
    old = line_range(shown.stdout, first, last)
    new = line_range(Path(path).read_text(encoding="utf-8"), first, last)
    if len(old) != last - first + 1 or len(new) != last - first + 1:
        print(f"range {first}...{last} runs past the end of a file", file=sys.stderr)
        return 2
    print("\n".join(new))
    if old == new:
        print(f"lines {first}...{last} of {path} equal {revision}")
        return 0
    print(f"lines {first}...{last} of {path} differ from {revision}:")
    print("\n".join(old))
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
