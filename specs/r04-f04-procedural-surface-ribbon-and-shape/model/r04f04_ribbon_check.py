#!/usr/bin/env python3
"""Second, independent check of the L3 full mesh digest and the refusal rules the plan adds (stdlib only; read-only).

Restates the documented rules of `CurveSamples`, `CurveFrames.parallelTransport` (double reflection, Wang, Juettler,
Zheng and Liu 2008) and `Mesh.ribbon` in IEEE-754 binary64 in the evaluation order their documentation and source fix,
then replaces texture v by tick / (T - 1) as proposed. It uses only +, -, *, / and the square root, all correctly
rounded on every platform, so equal bits are expected everywhere if the Swift build does not contract a * b + c.

Imports the frozen specify model for its vector operations and digest layout; that model and its prediction digest
06aa1fcd... stay unchanged. Usage: python3 r04f04_ribbon_check.py (from any folder).
"""
import hashlib
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from r04f04_model import add, cross, dot, length, loft, mesh_digest, mul, normalized, sub, tick_ribbon_uvs, tick_runs

TRAIL = [(0.0, 0.0, 0.0), (1.0, 0.0, 0.0), (1.0, 0.0, 0.0), (1.0, 0.0, 0.0),
         (2.0, 1.0, 0.0), (3.0, 1.0, 0.0), (3.0, 1.0, 0.0), (4.0, 2.0, 1.0)]


def tangents(p):
    out = []
    for i in range(len(p)):
        back = sub(p[i], p[i - 1]) if i > 0 else None
        ahead = sub(p[i + 1], p[i]) if i + 1 < len(p) else None
        if back is not None and ahead is not None:
            s = add(normalized(back), normalized(ahead))
            out.append(normalized(s) if length(s) >= 1e-6 else normalized(ahead))
        else:
            out.append(normalized(ahead if ahead is not None else back))
    return out


def least_parallel(t):
    axes = [(1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0)]
    best = axes[0]
    for a in axes[1:]:
        if abs(dot(a, t)) < abs(dot(best, t)):
            best = a
    return normalized(sub(best, mul(t, dot(best, t))))


def carry(r, t, x0, x1, t1):
    v1 = sub(x1, x0)
    c1 = dot(v1, v1)
    r1 = r
    if c1 > 0:
        rl = sub(r, mul(v1, 2 / c1 * dot(v1, r)))
        tl = sub(t, mul(v1, 2 / c1 * dot(v1, t)))
        v2 = sub(t1, tl)
        c2 = dot(v2, v2)
        r1 = sub(rl, mul(v2, 2 / c2 * dot(v2, rl))) if c2 > 1e-20 else rl
    o = sub(r1, mul(t1, dot(t1, r1)))
    if length(o) > 1e-12:
        return normalized(o)
    kept = sub(r, mul(t1, dot(t1, r)))
    return normalized(kept) if length(kept) > 1e-12 else least_parallel(t1)


def tick_ribbon(positions, widths, initial=None):
    runs, uvs = tick_ribbon_uvs(positions)
    p = [r[0] for r in runs]
    t = tangents(p)
    first = least_parallel(t[0])
    if initial is not None:
        o = sub(initial, mul(t[0], dot(t[0], initial)))
        if length(initial) > 0 and length(o) > 1e-9 * length(initial):
            first = normalized(o)
    n = [first]
    for i in range(1, len(p)):
        n.append(carry(n[i - 1], t[i - 1], p[i - 1], p[i], t[i]))
    positions_out, normals_out, indices = [], [], []
    for i, run in enumerate(runs):
        b = normalized(cross(t[i], n[i]))
        half = widths[run[2]] / 2
        positions_out += [sub(p[i], mul(b, half)), add(p[i], mul(b, half))]
        normals_out += [n[i], n[i]]
    for i in range(len(p) - 1):
        l0 = 2 * i
        indices += [l0, l0 + 1, l0 + 2, l0 + 1, l0 + 3, l0 + 2]
    return positions_out, normals_out, uvs, indices


def main():
    ticks = len(TRAIL)
    cases = [("L3-dwell-trail-full (width 0.25, default normal)", [0.25] * ticks, None),
             ("L3-dwell-trail-z (width 0.25, normal +z)", [0.25] * ticks, (0.0, 0.0, 1.0)),
             ("L3-dwell-trail-widths (0.1 ... 0.8 per tick, normal +z)",
              [0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8], (0.0, 0.0, 1.0))]
    digests = []
    print("runs", [(r[1], r[2]) for r in tick_runs(TRAIL)])
    for name, widths, initial in cases:
        mesh = tick_ribbon(TRAIL, widths, initial)
        digests.append(mesh_digest(*mesh))
        print(name, "vertices", len(mesh[0]), "indices", len(mesh[3]), digests[-1])
    # The apex case: the documented quad normal is not zero although the upper loop is one point, so a rule that
    # checks only that normal accepts a pyramid whose second triangles (a, c, d) have no area.
    base = [(-1.0, 0.0, -1.0), (-1.0, 0.0, 1.0), (1.0, 0.0, 1.0), (1.0, 0.0, -1.0)]
    apex = [(0.0, 2.0, 0.0)] * 4
    pos, nrm, _, _ = loft(base, apex, True)
    seconds = [length(cross(sub(pos[4 * k + 2], pos[4 * k]), sub(pos[4 * k + 3], pos[4 * k]))) for k in range(4)]
    print("apex loft normal lengths", [round(length(nrm[4 * k]), 6) for k in range(4)], "second triangles", seconds)
    print("ribbon check digest", hashlib.sha256("".join(digests).encode()).hexdigest())


if __name__ == "__main__":
    main()
