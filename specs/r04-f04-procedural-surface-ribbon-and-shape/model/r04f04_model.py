#!/usr/bin/env python3
"""Independent model of the R04-F04 lift proposals (stdlib only; read-only; nothing here is built in VisualCore).

Not a port of Swift code: it restates the documented formulas of the proposals in spec.md with IEEE-754 binary64
arithmetic in the same evaluation order the proposal text fixes, and hashes with the documented `Mesh.digest` layout
(little-endian counts as UInt64, binary64 values with -0 written as +0, indices as UInt32, SHA-256 hex).

Anchor: the model reproduces the committed `Mesh.cube().digest` (MeshCompatibilityTests) before predicting anything.

Lifts modelled:
  L1 Mesh.framed / Mesh.aligned  rigid frame placement with a uniform scale  -> full mesh digests
  L2 PolytopeMeshes.points/edges converted vertices and unique edges          -> point and edge hashes
  L3 Mesh.tickRibbon             tick-coded texture v of a trail ribbon       -> texture-coordinate stream digest
  L4 Mesh.loft                   side wall between two loops                 -> full mesh digests
"""
import hashlib
import itertools
import math
import struct
from fractions import Fraction

CUBE_ANCHOR = "b480169715d578c85a67d1817629ad16c2448101954d4f3e606fc2a32899e682"


def f64(d):
    return struct.pack("<d", 0.0 if d == 0 else d)


def mesh_digest(positions, normals, uvs, indices):
    out = b"".join(struct.pack("<Q", n) for n in (len(positions), len(normals), len(uvs), len(indices)))
    for p in positions:
        out += f64(p[0]) + f64(p[1]) + f64(p[2])
    for n in normals:
        out += f64(n[0]) + f64(n[1]) + f64(n[2])
    for t in uvs:
        out += f64(t[0]) + f64(t[1])
    for i in indices:
        out += struct.pack("<I", i)
    return hashlib.sha256(out).hexdigest()


def uv_stream_digest(uvs):
    out = struct.pack("<Q", len(uvs))
    for t in uvs:
        out += f64(t[0]) + f64(t[1])
    return hashlib.sha256(out).hexdigest()


# Vec3 operations in the order of VisualCoreMath/Vectors.swift
def add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def mul(a, s):
    return (a[0] * s, a[1] * s, a[2] * s)


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def length(a):
    return math.sqrt(dot(a, a))


def normalized(a):
    l = length(a)
    return (a[0] / l, a[1] / l, a[2] / l) if l > 0 else (0.0, 0.0, 0.0)


def cube():
    faces = [((1, 0, 0), (0, 0, -1), (0, 1, 0)), ((-1, 0, 0), (0, 0, 1), (0, 1, 0)),
             ((0, 1, 0), (1, 0, 0), (0, 0, -1)), ((0, -1, 0), (1, 0, 0), (0, 0, 1)),
             ((0, 0, 1), (1, 0, 0), (0, 1, 0)), ((0, 0, -1), (-1, 0, 0), (0, 1, 0))]
    P, N, T, I = [], [], [], []
    for n, u, v in faces:
        n = tuple(float(c) for c in n); u = tuple(float(c) for c in u); v = tuple(float(c) for c in v)
        base = len(P)
        for su, sv in ((-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (-0.5, 0.5)):
            P.append(add(add(mul(n, 0.5), mul(u, su)), mul(v, sv)))
            N.append(n)
            T.append((su + 0.5, sv + 0.5))
        I += [base, base + 1, base + 2, base, base + 2, base + 3]
    return P, N, T, I


# ---------------------------------------------------------------- L1
def orthonormal_frame(d):
    ax, ay, az = abs(d[0]), abs(d[1]), abs(d[2])
    if ax <= ay and ax <= az:
        helper = (1.0, 0.0, 0.0)
    elif ay <= az:
        helper = (0.0, 1.0, 0.0)
    else:
        helper = (0.0, 0.0, 1.0)
    e1 = normalized(cross(d, helper))
    e2 = cross(e1, d)
    return e1, e2


def framed(mesh, origin, x, y, z, scale=1.0):
    P, N, T, I = mesh
    P2 = [add(add(add(origin, mul(x, scale * p[0])), mul(y, scale * p[1])), mul(z, scale * p[2])) for p in P]
    N2 = [add(add(mul(x, n[0]), mul(y, n[1])), mul(z, n[2])) for n in N]
    return P2, N2, list(T), list(I)


def aligned(mesh, direction, origin, scale=1.0):
    d = normalized(direction)
    e1, e2 = orthonormal_frame(d)
    return framed(mesh, origin, e1, d, e2, scale)


# ---------------------------------------------------------------- L2 (exact polytopes by plane-triple enumeration)
def det3(a, b, c):
    return (a[0] * (b[1] * c[2] - b[2] * c[1]) - a[1] * (b[0] * c[2] - b[2] * c[0])
            + a[2] * (b[0] * c[1] - b[1] * c[0]))


def reduce_point(x, y, z, w):
    if w < 0:
        x, y, z, w = -x, -y, -z, -w
    g = math.gcd(math.gcd(abs(x), abs(y)), math.gcd(abs(z), w))
    return (x // g, y // g, z // g, w // g)


def reduce_plane(p):
    a, b, c, d = p
    g = math.gcd(math.gcd(abs(a), abs(b)), math.gcd(abs(c), abs(d)))
    return (a // g, b // g, c // g, d // g)


def side(p, v):
    return p[0] * v[0] + p[1] * v[1] + p[2] * v[2] - p[3] * v[3]


def canonical(planes):
    planes = sorted(set(reduce_plane(p) for p in planes))
    found = set()
    for p1, p2, p3 in itertools.combinations(planes, 3):
        w = det3(p1[:3], p2[:3], p3[:3])
        if w == 0:
            continue
        ds = (p1[3], p2[3], p3[3])
        x = det3((ds[0], p1[1], p1[2]), (ds[1], p2[1], p2[2]), (ds[2], p3[1], p3[2]))
        y = det3((p1[0], ds[0], p1[2]), (p2[0], ds[1], p2[2]), (p3[0], ds[2], p3[2]))
        z = det3((p1[0], p1[1], ds[0]), (p2[0], p2[1], ds[1]), (p3[0], p3[1], ds[2]))
        v = reduce_point(x, y, z, w)
        if all(side(p, v) <= 0 for p in planes):
            found.add(v)
    vlist = sorted(found, key=lambda v: (Fraction(v[0], v[3]), Fraction(v[1], v[3]), Fraction(v[2], v[3])))
    faces = []
    for p in planes:
        on = [i for i, v in enumerate(vlist) if side(p, v) == 0]
        if len(on) >= 3:
            faces.append((p, on))
    faces.sort(key=lambda f: f[0])
    return vlist, faces


def box_planes(lo, hi):
    return [(1, 0, 0, hi[0]), (-1, 0, 0, -lo[0]), (0, 1, 0, hi[1]), (0, -1, 0, -lo[1]),
            (0, 0, 1, hi[2]), (0, 0, -1, -lo[2])]


def points_of(vlist):
    return [(float(v[0]) / float(v[3]), float(v[1]) / float(v[3]), float(v[2]) / float(v[3])) for v in vlist]


def edges_of(vlist, faces):
    """Unique edges: vertex pairs on two common facets (for a 3-polytope these are exactly its edges)."""
    on = [set(i for i in idx) for _, idx in faces]
    pairs = set()
    for i, j in itertools.combinations(range(len(vlist)), 2):
        if sum(1 for s in on if i in s and j in s) >= 2:
            pairs.add((i, j))
    return sorted(pairs)


def points_hash(points):
    out = struct.pack("<Q", len(points))
    for p in points:
        out += f64(p[0]) + f64(p[1]) + f64(p[2])
    return hashlib.sha256(out).hexdigest()


def edges_hash(edges):
    out = struct.pack("<q", len(edges))
    for i, j in edges:
        out += struct.pack("<qq", i, j)
    return hashlib.sha256(out).hexdigest()


# ---------------------------------------------------------------- L3 (texture v of a tick-coded trail)
def tick_runs(positions):
    extent = 0.0
    for p in positions:
        extent = max(extent, abs(p[0]), abs(p[1]), abs(p[2]))
    tol = 1e-9 * (1 + extent)
    runs = []  # (kept position, first tick, last tick)
    for t, p in enumerate(positions):
        if runs and all(abs(runs[-1][0][k] - p[k]) <= tol for k in range(3)):
            runs[-1][2] = t
        else:
            runs.append([p, t, t])
    return runs


def tick_ribbon_uvs(positions):
    T = len(positions)
    runs = tick_runs(positions)
    uvs = []
    for _, _, last in runs:
        v = float(last) / float(T - 1)
        uvs.append((0.0, v))
        uvs.append((1.0, v))
    return runs, uvs


# ---------------------------------------------------------------- L4 (loft)
def loft(lower, upper, closed):
    n = len(lower)
    quads = n if closed else n - 1
    perim = [0.0]
    for k in range(quads):
        perim.append(perim[k] + length(sub(lower[(k + 1) % n], lower[k])))
    total = perim[quads]
    P, N, T, I = [], [], [], []
    for k in range(quads):
        a, b = lower[k], lower[(k + 1) % n]
        c, d = upper[(k + 1) % n], upper[k]
        nrm = normalized(cross(sub(b, a), sub(d, a)))
        u0 = perim[k] / total
        u1 = 1.0 if k + 1 == quads else perim[k + 1] / total
        base = len(P)
        for p, t in ((a, (u0, 0.0)), (b, (u1, 0.0)), (c, (u1, 1.0)), (d, (u0, 1.0))):
            P.append(p); N.append(nrm); T.append(t)
        I += [base, base + 1, base + 2, base, base + 2, base + 3]
    return P, N, T, I


def main():
    c = cube()
    anchor = mesh_digest(*c)
    assert anchor == CUBE_ANCHOR, anchor
    print("anchor Mesh.cube().digest", anchor, "(equals the committed pin)")

    results = []
    # L1
    f1 = aligned(c, (1.0, 2.0, 2.0), (1.0, 2.0, 3.0))
    f2 = framed(c, (-1.0, 0.5, 4.0), (0.0, 0.0, 1.0), (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), 2.5)
    f3 = aligned(c, (0.0, 0.0, 3.0), (0.0, 0.0, 0.0), 0.75)
    f0 = framed(c, (0.0, 0.0, 0.0), (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0), 1.0)
    assert mesh_digest(*f0) == CUBE_ANCHOR  # the identity frame changes nothing
    for name, m in (("L1-aligned-122", f1), ("L1-framed-cyclic-2.5", f2), ("L1-aligned-z-0.75", f3)):
        d = mesh_digest(*m)
        results.append((name, d))
        print(name, d)
    # L2
    p1 = box_planes((0, 0, 0), (4, 4, 4)) + [(2, 1, 1, 7)]
    oct_planes = box_planes((-2, -2, -2), (2, 2, 2))
    for sx in (1, -1):
        for sy in (1, -1):
            for sz in (1, -1):
                oct_planes.append((sx, sy, sz, 2))
    unit = box_planes((0, 0, 0), (1, 1, 1))
    for name, planes in (("L2-wedge", p1), ("L2-octahedron", oct_planes), ("L2-unit-cube", unit)):
        vl, fc = canonical(planes)
        pts = points_of(vl)
        ed = edges_of(vl, fc)
        ph, eh = points_hash(pts), edges_hash(ed)
        results.append((name + "-points", ph)); results.append((name + "-edges", eh))
        print(name, "V", len(vl), "F", len(fc), "E", len(ed), "points", ph, "edges", eh)
    # L3
    trail = [(0.0, 0.0, 0.0), (1.0, 0.0, 0.0), (1.0, 0.0, 0.0), (1.0, 0.0, 0.0),
             (2.0, 1.0, 0.0), (3.0, 1.0, 0.0), (3.0, 1.0, 0.0), (4.0, 2.0, 1.0)]
    runs, uvs = tick_ribbon_uvs(trail)
    d = uv_stream_digest(uvs)
    results.append(("L3-dwell-trail-uvs", d))
    print("L3-dwell-trail runs", [(r[1], r[2]) for r in runs], "v", [round(t[1], 6) for t in uvs[::2]], "uvs", d)
    # L4
    lower = [(-1.0, 0.0, -1.0), (-1.0, 0.0, 1.0), (1.0, 0.0, 1.0), (1.0, 0.0, -1.0)]
    upper = [(-0.5, 2.0, -0.5), (-0.5, 2.0, 0.5), (0.5, 2.0, 0.5), (0.5, 2.0, -0.5)]
    fr = loft(lower, upper, True)
    # outward check: every quad normal points away from the axis
    for k in range(4):
        centre = mul(add(add(fr[0][4 * k], fr[0][4 * k + 1]), add(fr[0][4 * k + 2], fr[0][4 * k + 3])), 0.25)
        assert dot(fr[1][4 * k], (centre[0], 0.0, centre[2])) > 0, "loft fixture must face outward"
    band_l = [(0.0, 0.0, 0.0), (1.0, 0.0, 0.0), (2.0, 0.0, 0.5)]
    band_u = [(0.0, 1.0, 0.0), (1.0, 1.0, 0.0), (2.0, 1.0, 0.5)]
    op = loft(band_l, band_u, False)
    for name, m in (("L4-frustum-closed", fr), ("L4-band-open", op)):
        d = mesh_digest(*m)
        results.append((name, d))
        print(name, "vertices", len(m[0]), "indices", len(m[3]), d)
    blob = "".join(h for _, h in results).encode()
    print("prediction digest", hashlib.sha256(blob).hexdigest())


if __name__ == "__main__":
    main()
