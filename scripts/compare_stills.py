#!/usr/bin/env python3
"""Compares the stills of two runtimes pixel by pixel: every channel within 2/255.

R03-G01-05 T-017 introduced it for the lit stills; R03-G01-06 T-020 generalized it to any two folders.

Usage:
    python3 scripts/compare_stills.py                       # the lit stills, ios27 against ios26
    python3 scripts/compare_stills.py --dir docs/apps/harmonic-helix/stills-input
    python3 scripts/compare_stills.py --a FOLDER --b FOLDER [--ids NAME ...] [--limit 2]

With `--dir`, the folders are `<dir>/ios27` and `<dir>/ios26`. Without `--ids`, every PNG of folder a is compared,
and both folders must hold the same file names. Pure Python (zlib); exit 0 when the worst difference is within the
limit, 1 otherwise, 2 on missing or mismatched files. A folder that holds a SHA256SUMS file (R03-G03-06) must list
every compared PNG with its digest, or the exit is 1.
"""
import argparse
import hashlib
import os
import struct
import sys
import zlib

LIT = "docs/apps/harmonic-helix/stills-lit"


def decode(path):
    """Returns (width, height, bytes) of an 8-bit RGB or RGBA PNG, every filter undone."""
    data = open(path, "rb").read()
    i, idat, width, height, depth, colour = 8, b"", 0, 0, 0, 0
    while i < len(data):
        n = struct.unpack(">I", data[i:i + 4])[0]
        kind, chunk = data[i + 4:i + 8], data[i + 8:i + 8 + n]
        i += 12 + n
        if kind == b"IHDR":
            width, height, depth, colour = struct.unpack(">IIBB", chunk[:10])
        elif kind == b"IDAT":
            idat += chunk
    if depth != 8 or colour not in (2, 6):
        raise ValueError(f"{path}: only 8-bit RGB or RGBA PNGs are supported")
    bpp = 4 if colour == 6 else 3
    raw, stride = zlib.decompress(idat), width * bpp
    out, prev, o = bytearray(), bytearray(stride), 0
    for _ in range(height):
        f = raw[o]
        o += 1
        row = bytearray(raw[o:o + stride])
        o += stride
        for x in range(stride):
            a = row[x - bpp] if x >= bpp else 0
            c = prev[x - bpp] if x >= bpp else 0
            up = prev[x]
            if f == 1:
                row[x] = (row[x] + a) & 255
            elif f == 2:
                row[x] = (row[x] + up) & 255
            elif f == 3:
                row[x] = (row[x] + (a + up) // 2) & 255
            elif f == 4:
                pa, pb, pc = abs(up - c), abs(a - c), abs(a + up - 2 * c)
                pr = a if pa <= pb and pa <= pc else (up if pb <= pc else c)
                row[x] = (row[x] + pr) & 255
        out += row
        prev = row
    return width, height, out


def sha256(path):
    return hashlib.sha256(open(path, "rb").read()).hexdigest()


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--dir", help="a folder holding ios27/ and ios26/")
    parser.add_argument("--a", help="the first folder (default: the lit stills, ios27)")
    parser.add_argument("--b", help="the second folder (default: the lit stills, ios26)")
    parser.add_argument("--ids", nargs="*", help="file names without .png (default: every PNG of folder a)")
    parser.add_argument("--limit", type=int, default=2, help="largest allowed channel difference (default 2)")
    args = parser.parse_args(argv)
    base = args.dir or LIT
    a_dir = args.a or os.path.join(base, "ios27")
    b_dir = args.b or os.path.join(base, "ios26")
    names = args.ids or sorted(n[:-4] for n in os.listdir(a_dir) if n.endswith(".png"))
    if not args.ids:
        b_names = sorted(n[:-4] for n in os.listdir(b_dir) if n.endswith(".png"))
        if names != b_names:
            print(f"file names differ: {sorted(set(names) ^ set(b_names))}")
            return 2
    if not names:
        print("no stills found")
        return 2
    worst = 0
    for name in names:
        a, b = os.path.join(a_dir, name + ".png"), os.path.join(b_dir, name + ".png")
        if not (os.path.isfile(a) and os.path.isfile(b)):
            print(f"{name}: missing in one folder")
            return 2
        wa, ha, pa = decode(a)
        wb, hb, pb = decode(b)
        if (wa, ha) != (wb, hb) or len(pa) != len(pb):
            print(f"{name}: sizes differ ({wa}x{ha} against {wb}x{hb})")
            return 2
        diff = max(abs(x - y) for x, y in zip(pa, pb))
        worst = max(worst, diff)
        print(f"{name} a={sha256(a)} b={sha256(b)} maxdiff={diff}/255")
    print(f"worst {worst}/255 limit {args.limit}/255 over {len(names)} stills")
    sums_ok = check_sums(a_dir, names) and check_sums(b_dir, names)
    return 0 if worst <= args.limit and sums_ok else 1


def check_sums(folder, names):
    """When `folder` holds SHA256SUMS, every compared PNG must be listed with its digest (R03-G03-06)."""
    path = os.path.join(folder, "SHA256SUMS")
    if not os.path.isfile(path):
        return True
    listed = {}
    for line in open(path, encoding="utf-8"):
        parts = line.split()
        if len(parts) == 2:
            listed[parts[1]] = parts[0]
    ok = True
    for name in names:
        file = name + ".png"
        digest = sha256(os.path.join(folder, file))
        if listed.get(file) != digest:
            print(f"{folder}/SHA256SUMS: {file} {'missing' if file not in listed else 'differs'}")
            ok = False
    print(f"{folder}/SHA256SUMS: {'ok' if ok else 'FAILED'} ({len(names)} stills)")
    return ok


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
