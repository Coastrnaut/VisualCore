#!/usr/bin/env python3
"""Independent model of the R04-F03 kernel proposals (stdlib only, exact integers and fractions).

Not a port of any Swift code: polytopes are built by brute-force plane-triple enumeration (not by incremental
clipping), mask distances by brute force (not by a distance transform), refraction by exact integer algebra with a
50-digit decimal reference. Canonical bytes follow R03-F03 clarification 5 and research N3 (little-endian Int64
fields, SHA-256 hex); the layout is cross-checked by reproducing the committed R03-F03 64-cut hash.

Kernels modelled (proposals, nothing here is built in VisualCore):
  K1 PolytopeContact   exact contact class of two exact polytopes (disjoint, vertex, edge, face, overlap)
  K2 PolytopePlacement exact placement of an exact polytope by one of the 24 proper lattice rotations and an
                       integer translation
  K3 MaskHausdorff     exact squared Hausdorff distance between the boundaries of two coverage masks (cell units)
  K4 LatticeRefraction exact Snell refraction / total internal reflection verdict and reflection on integer
                       directions, rounded direction with a stated angle bound
Also: the reuse path for volume (exact volume versus the Double fan sum of the existing ConvexSolid path).
"""
import hashlib
import itertools
import math
import struct
from decimal import Decimal, getcontext
from fractions import Fraction

getcontext().prec = 60


def le64(values):
    return b"".join(struct.pack("<q", v) for v in values)


def sha(data):
    return hashlib.sha256(data).hexdigest()


# ---------------------------------------------------------------- exact polytopes (brute force)

A_LIMIT = 1 << 15
D_LIMIT = 1 << 30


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


def box_planes(lo, hi):
    return [(1, 0, 0, hi[0]), (-1, 0, 0, -lo[0]), (0, 1, 0, hi[1]), (0, -1, 0, -lo[1]),
            (0, 0, 1, hi[2]), (0, 0, -1, -lo[2])]


def side(p, v):
    a, b, c, d = p
    x, y, z, w = v
    return a * x + b * y + c * z - d * w


def enumerate_vertices(planes):
    planes = sorted(set(reduce_plane(p) for p in planes))
    found = set()
    for p1, p2, p3 in itertools.combinations(planes, 3):
        n1, n2, n3 = p1[:3], p2[:3], p3[:3]
        w = det3(n1, n2, n3)
        if w == 0:
            continue
        ds = (p1[3], p2[3], p3[3])
        x = det3((ds[0], n1[1], n1[2]), (ds[1], n2[1], n2[2]), (ds[2], n3[1], n3[2]))
        y = det3((n1[0], ds[0], n1[2]), (n2[0], ds[1], n2[2]), (n3[0], ds[2], n3[2]))
        z = det3((n1[0], n1[1], ds[0]), (n2[0], n2[1], ds[1]), (n3[0], n3[1], ds[2]))
        v = reduce_point(x, y, z, w)
        if v in found:
            continue
        if all(side(p, v) <= 0 for p in planes):
            found.add(v)
    return planes, found


def canonical(planes):
    planes, verts = enumerate_vertices(planes)
    vlist = sorted(verts, key=lambda v: (Fraction(v[0], v[3]), Fraction(v[1], v[3]), Fraction(v[2], v[3])))
    faces = []
    for p in planes:
        on = [i for i, v in enumerate(vlist) if side(p, v) == 0]
        if len(on) >= 3:
            faces.append((p, on))
    faces.sort(key=lambda f: f[0])
    return vlist, faces


def canonical_bytes(vlist, faces):
    out = le64([len(vlist), len(faces)])
    for v in vlist:
        for c in v:
            assert -(1 << 63) <= c < (1 << 63)
        out += le64(v)
    for p, _ in faces:
        out += le64(p)
    return out


# ---------------------------------------------------------------- exact and Double volume (reuse-path evidence)

def ordered_face(vlist, plane, idx):
    a, b, c, _ = plane
    drop = max(range(3), key=lambda k: (abs((a, b, c)[k]), -k))
    keep = [k for k in range(3) if k != drop]
    pts = [tuple(Fraction(vlist[i][k], vlist[i][3]) for k in range(3)) for i in idx]
    cx = sum(p[keep[0]] for p in pts) / len(pts)
    cy = sum(p[keep[1]] for p in pts) / len(pts)
    order = sorted(range(len(idx)), key=lambda j: math.atan2(float(pts[j][keep[1]] - cy), float(pts[j][keep[0]] - cx)))
    ring = [idx[j] for j in order]
    # orient counter-clockwise around the outward normal
    P = [tuple(Fraction(vlist[i][k], vlist[i][3]) for k in range(3)) for i in ring]
    nx = ny = nz = Fraction(0)
    for i in range(len(P)):
        p, q = P[i], P[(i + 1) % len(P)]
        nx += (p[1] - q[1]) * (p[2] + q[2])
        ny += (p[2] - q[2]) * (p[0] + q[0])
        nz += (p[0] - q[0]) * (p[1] + q[1])
    if nx * a + ny * b + nz * c < 0:
        ring.reverse()
    return ring


def volumes(vlist, faces):
    """Exact volume (Fraction) and the Double fan sum sum p0.(p1 x p2)/6 that the existing mesh path computes."""
    exact = Fraction(0)
    dbl = 0.0
    F = [tuple(Fraction(v[k], v[3]) for k in range(3)) for v in vlist]
    Dv = [tuple(float(v[k]) / float(v[3]) for k in range(3)) for v in vlist]
    for plane, idx in faces:
        ring = ordered_face(vlist, plane, idx)
        for i in range(1, len(ring) - 1):
            a, b, c = ring[0], ring[i], ring[i + 1]
            exact += det3(F[a], F[b], F[c]) / 6
            p0, p1, p2 = Dv[a], Dv[b], Dv[c]
            cr = (p1[1] * p2[2] - p1[2] * p2[1], p1[2] * p2[0] - p1[0] * p2[2], p1[0] * p2[1] - p1[1] * p2[0])
            dbl += (p0[0] * cr[0] + p0[1] * cr[1] + p0[2] * cr[2]) / 6
    return exact, dbl


# ---------------------------------------------------------------- K1 contact

CLASS_NAMES = ["disjoint", "vertex", "edge", "face", "overlap"]


def contact(planes_p, planes_q):
    vlist, faces = canonical(planes_p + planes_q)
    if not vlist:
        cls = 0
    elif len(vlist) == 1:
        cls = 1
    elif len(vlist) == 2:
        cls = 2
    else:
        fp = set(p for p, _ in faces)
        flat = any((-p[0], -p[1], -p[2], -p[3]) in fp for p in fp)
        cls = 3 if flat else 4
    return cls, vlist, faces


def octahedron(t):
    tx, ty, tz = t
    planes = box_planes((tx - 2, ty - 2, tz - 2), (tx + 2, ty + 2, tz + 2))
    for sx, sy, sz in itertools.product((1, -1), repeat=3):
        planes.append((sx, sy, sz, 2 + sx * tx + sy * ty + sz * tz))
    return planes


def k1():
    cube = box_planes((0, 0, 0), (2, 2, 2))
    half_lo = cube + [(1, 1, 0, 2)]
    half_hi = cube + [(-1, -1, 0, -2)]
    cases = [
        ("cube-face", cube, box_planes((2, 0, 0), (4, 2, 2)), 3),
        ("cube-edge", cube, box_planes((2, 2, 0), (4, 4, 2)), 2),
        ("cube-vertex", cube, box_planes((2, 2, 2), (4, 4, 4)), 1),
        ("cube-overlap", cube, box_planes((1, 0, 0), (3, 2, 2)), 4),
        ("cube-disjoint", cube, box_planes((3, 0, 0), (5, 2, 2)), 0),
        ("octa-vertex", octahedron((0, 0, 0)), octahedron((4, 0, 0)), 1),
        ("octa-edge", octahedron((0, 0, 0)), octahedron((2, 2, 0)), 2),
        ("octa-overlap", octahedron((0, 0, 0)), octahedron((1, 0, 0)), 4),
        ("diagonal-halves", half_lo, half_hi, 3),
        ("octa-tip-on-cube", octahedron((0, 0, 0)), box_planes((2, -1, -1), (4, 1, 1)), 1),
    ]
    out = b""
    lines = []
    ok = True
    for name, p, q, expect in cases:
        cls, vl, fc = contact(p, q)
        cls2, _, _ = contact(q, p)
        sym = cls == cls2
        ok &= (cls == expect) and sym
        blob = le64([cls]) + canonical_bytes(vl, fc)
        out += blob
        lines.append(f"  {name:20s} class={CLASS_NAMES[cls]:8s} expected={CLASS_NAMES[expect]:8s} "
                     f"symmetric={sym} vertices={len(vl)} faces={len(fc)} hash={sha(blob)[:16]}")
    return sha(out), lines, ok, len(cases)


# ---------------------------------------------------------------- K2 placement

def proper_rotations():
    rots = []
    for perm in ["012", "021", "102", "120", "201", "210"]:
        pi = [int(ch) for ch in perm]
        inv = sum(1 for i in range(3) for j in range(i + 1, 3) if pi[i] > pi[j])
        for m in range(8):
            rev = [(m >> 2) & 1, (m >> 1) & 1, m & 1]
            sign = (-1) ** inv
            for r in rev:
                sign *= -1 if r else 1
            if sign == 1:
                rots.append((pi, [(-1 if r else 1) for r in rev]))
    return rots


def rotate(rot, v3):
    pi, s = rot
    return tuple(s[j] * v3[pi[j]] for j in range(3))


def place_planes(planes, rot, t):
    out = []
    for a, b, c, d in planes:
        n = rotate(rot, (a, b, c))
        dd = d + n[0] * t[0] + n[1] * t[1] + n[2] * t[2]
        if max(abs(n[0]), abs(n[1]), abs(n[2])) > A_LIMIT or abs(dd) > D_LIMIT:
            raise ValueError("coefficient")
        out.append((n[0], n[1], n[2], dd))
    return out


def k2():
    rots = proper_rotations()
    assert len(rots) == 24
    piece = box_planes((0, 0, 0), (4, 2, 1)) + [(1, 1, 1, 5), (1, 0, -1, 3)]
    t = (1, -2, 3)
    base_v, base_f = canonical(piece)
    base_exact, _ = volumes(base_v, base_f)
    out = b""
    ok = True
    distinct = set()
    for k, rot in enumerate(rots):
        pv, pf = canonical(place_planes(piece, rot, t))
        # cross-check: map the vertices directly (v' = R v + t w) and compare with the re-enumerated set
        direct = set()
        for x, y, z, w in base_v:
            r = rotate(rot, (x, y, z))
            direct.add(reduce_point(r[0] + t[0] * w, r[1] + t[1] * w, r[2] + t[2] * w, w))
        ok &= direct == set(pv)
        ex, _ = volumes(pv, pf)
        ok &= ex == base_exact
        blob = canonical_bytes(pv, pf)
        distinct.add(blob)
        out += le64([k]) + blob
    # closure: composition of two proper rotations is a proper rotation in the list
    rset = set((tuple(p), tuple(s)) for p, s in rots)
    for r1 in rots:
        for r2 in rots:
            m = [rotate(r1, rotate(r2, e)) for e in ((1, 0, 0), (0, 1, 0), (0, 0, 1))]
            found = any(all(rotate(r, e) == m[i] for i, e in enumerate(((1, 0, 0), (0, 1, 0), (0, 0, 1))))
                        for r in rots)
            ok &= found
    refusal = False
    try:
        place_planes(piece, rots[0], (0, 0, D_LIMIT))
    except ValueError:
        refusal = True
    ok &= refusal
    lines = [f"  piece: {len(base_v)} vertices, {len(base_f)} faces, exact volume {base_exact}",
             f"  24 proper rotations, translation {t}: direct vertex map equals re-enumeration and volume kept: {ok}",
             f"  distinct placed solids: {len(distinct)} of 24; offset beyond 2^30 refused: {refusal}"]
    return sha(out), lines, ok, base_exact


# ---------------------------------------------------------------- K3 mask Hausdorff

def mask(w, h, pred):
    return {(x, y) for y in range(h) for x in range(w) if pred(x, y)}


def boundary(m, w, h):
    out = set()
    for (x, y) in m:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if not (0 <= nx < w and 0 <= ny < h) or (nx, ny) not in m:
                out.add((x, y))
                break
    return out


def directed(ba, bb):
    best = 0
    bl = list(bb)
    for (x, y) in ba:
        mn = min((x - u) * (x - u) + (y - v) * (y - v) for (u, v) in bl)
        best = max(best, mn)
    return best


def hausdorff(a, b, w, h):
    ba, bb = boundary(a, w, h), boundary(b, w, h)
    if not ba and not bb:
        return 0, 0
    if not ba or not bb:
        return None
    return directed(ba, bb), directed(bb, ba)


def k3():
    W = H = 64
    disc = mask(W, H, lambda x, y: (2 * x + 1 - 64) ** 2 + (2 * y + 1 - 64) ** 2 <= 40 ** 2)
    square = mask(W, H, lambda x, y: 12 <= x < 52 and 12 <= y < 52)
    rect = mask(W, H, lambda x, y: 10 <= x < 54 and 20 <= y < 44)
    spike = rect | {(31, y) for y in range(44, 64)}
    empty = set()
    cases = [("disc-square", disc, square), ("disc-disc", disc, disc), ("rect-spike", rect, spike),
             ("empty-disc", empty, disc), ("empty-empty", empty, empty)]
    out = b""
    lines = []
    for name, a, b in cases:
        r = hausdorff(a, b, W, H)
        inter, union = len(a & b), len(a | b)
        iou = 1.0 if union == 0 else inter / union
        if r is None:
            out += le64([W, H, -1, -1])
            lines.append(f"  {name:12s} undefined (one boundary empty) iou={iou:.4f}")
        else:
            out += le64([W, H, r[0], r[1]])
            hs = max(r)
            lines.append(f"  {name:12s} dAB^2={r[0]} dBA^2={r[1]} H^2={hs} H={math.sqrt(hs):.4f} cells "
                         f"iou={iou:.4f}")
    return sha(out), lines


# ---------------------------------------------------------------- K4 refraction

DIR_LIMIT = 1 << 15
SCALE = 1 << 15
GUARD = 20  # extra binary digits carried for the square root: T is computed times 2^GUARD


def isqrt_nearest(k):
    f = math.isqrt(k)
    return f + 1 if 4 * k >= (2 * f + 1) ** 2 else f


def round_div(num, den):
    s = -1 if num < 0 else 1
    return s * ((2 * abs(num) + den) // (2 * den))


def refract(d, n, p, q):
    for v in d + n:
        if abs(v) > DIR_LIMIT:
            return ("refused", "component")
    if not (1 <= p <= 1024 and 1 <= q <= 1024):
        return ("refused", "ratio")
    D = sum(c * c for c in d)
    N = sum(c * c for c in n)
    if D == 0 or N == 0:
        return ("refused", "zero")
    s = sum(a * b for a, b in zip(d, n))
    if s >= 0:
        return ("refused", "notIncoming")
    K = q * q * D * N - p * p * (D * N - s * s)
    R = tuple(N * d[i] - 2 * s * n[i] for i in range(3))
    if K < 0:
        return ("tir", None, None, R, K)
    assert K < (1 << 84) and (K << (2 * GUARD)) < (1 << 126)
    r = isqrt_nearest(K << (2 * GUARD))
    T = tuple(((p * N * d[i] - p * s * n[i]) << GUARD) - r * n[i] for i in range(3))
    for c in T:
        assert abs(c) < (1 << 80)
    M = max(abs(c) for c in T)
    Q = tuple(round_div(c * SCALE, M) for c in T)
    return ("refracted", T, Q, R, K)


def D0(x, y, z):
    return x * x + y * y + z * z


def exact_direction(d, n, p, q):
    D = Decimal(sum(c * c for c in d))
    N = Decimal(sum(c * c for c in n))
    s = Decimal(sum(a * b for a, b in zip(d, n)))
    K = Decimal(q * q) * D * N - Decimal(p * p) * (D * N - s * s)
    rk = K.sqrt()
    return [Decimal(p) * N * Decimal(d[i]) - (Decimal(p) * s + rk) * Decimal(n[i]) for i in range(3)], D, N


def angle_between(u, v):
    dot = sum(a * b for a, b in zip(u, v))
    nu = sum(a * a for a in u).sqrt()
    nv = sum(a * a for a in v).sqrt()
    c = dot / (nu * nv)
    if c > 1:
        c = Decimal(1)
    cross = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]]
    sn = sum(a * a for a in cross).sqrt() / (nu * nv)
    return float(sn)  # sin of the angle; equals the angle to first order (all angles here are below 1e-4)


def k4():
    cases = [
        ("straight", (1, -1, 0), (0, 1, 0), 1, 1),
        ("air-to-glass-45", (1, -1, 0), (0, 1, 0), 2, 3),
        ("glass-to-air-45-tir", (1, -1, 0), (0, 1, 0), 3, 2),
        ("glass-to-air-skew", (2, -3, 1), (0, 1, 0), 3, 2),
        ("critical-exact", (3, -4, 0), (0, 1, 0), 5, 3),
        ("air-to-diamond-tilted", (-3, -1, -4), (1, 2, 2), 50, 121),
        ("large-components", (32768, -20000, 12345), (-7, 32768, 3), 1000, 1021),
        ("normal-incidence", (0, -5, 0), (0, 1, 0), 2, 3),
    ]
    refusals = [
        ("outgoing", (1, 1, 0), (0, 1, 0), 2, 3, "notIncoming"),
        ("grazing-input", (1, 0, 0), (0, 1, 0), 2, 3, "notIncoming"),
        ("zero-direction", (0, 0, 0), (0, 1, 0), 2, 3, "zero"),
        ("zero-normal", (1, -1, 0), (0, 0, 0), 2, 3, "zero"),
        ("ratio-zero", (1, -1, 0), (0, 1, 0), 0, 3, "ratio"),
        ("ratio-large", (1, -1, 0), (0, 1, 0), 2, 1025, "ratio"),
        ("component", (32769, -1, 0), (0, 1, 0), 2, 3, "component"),
    ]
    out = b""
    lines = []
    worst_ratio = 0.0
    ok = True
    for name, d, n, p, q in cases:
        res = refract(d, n, p, q)
        if res[0] == "tir":
            out += le64([1, 0, 0, 0]) + le64(res[3])
            lines.append(f"  {name:22s} TIR K={res[4]} reflection={res[3]}")
            continue
        _, T, Q, R, K = res
        exact, D, N = exact_direction(d, n, p, q)
        err = angle_between([Decimal(c) for c in Q], exact)
        bound = 1.0 / ((2 << GUARD) * q * math.sqrt(float(D) * float(N))) + math.sqrt(3) / (1 << 16)
        bound *= 1.0001
        worst_ratio = max(worst_ratio, err / bound)
        ok &= err <= bound
        out += le64([0]) + le64(Q) + le64(R)
        lines.append(f"  {name:22s} K={K} Q={Q} R={R} angleErr={err:.3e} bound={bound:.3e}")
    for name, d, n, p, q, why in refusals:
        res = refract(d, n, p, q)
        good = res[0] == "refused" and res[1] == why
        ok &= good
        lines.append(f"  refusal {name:16s} -> {res[1]} ({'ok' if good else 'WRONG'})")
    # exhaustive TIR-verdict check against a 50-digit reference on a small integer grid
    mism = 0
    total = 0
    worst_grid = 0.0
    for dx in range(-4, 5):
        for dz in range(-4, 5):
            for dy in range(-4, 0):
                for p, q in ((3, 2), (5, 3), (2, 1), (121, 50)):
                    total += 1
                    res = refract((dx, dy, dz), (0, 1, 0), p, q)
                    if res[0] == "refracted":
                        ex, _, _ = exact_direction((dx, dy, dz), (0, 1, 0), p, q)
                        e = angle_between([Decimal(c) for c in res[2]], ex)
                        b = 1.0001 * (1.0 / ((2 << GUARD) * q * math.sqrt(float(D0(dx, dy, dz))))
                                      + math.sqrt(3) / (1 << 16))
                        worst_grid = max(worst_grid, e / b)
                    D = Decimal(dx * dx + dy * dy + dz * dz)
                    sin2 = (D - Decimal(dy * dy)) / D
                    eta2 = Decimal(p * p) / Decimal(q * q)
                    ref_tir = eta2 * sin2 > 1
                    if (res[0] == "tir") != ref_tir:
                        mism += 1
    ok &= mism == 0 and worst_grid <= 1.0
    lines.append(f"  TIR verdict grid: {total} cases, {mism} disagreements with the 50-digit reference; "
                 f"worst angle error / bound on the refracted grid cases: {worst_grid:.4f}")
    lines.append(f"  worst measured/bound ratio: {worst_ratio:.4f}")
    return sha(out), lines, ok, total


# ---------------------------------------------------------------- R03 layout cross-check and volume reuse

def r03_cut_hash():
    planes = box_planes((-100, -100, -100), (100, 100, 100))
    for k in range(64):
        a, b, c = (k * 7) % 11 - 5, (k * 5) % 13 - 6, (k * 3) % 7 - 3
        if a == b == c == 0:
            continue
        planes.append((a, b, c, 60 + k))
    vl, fc = canonical(planes)
    return sha(canonical_bytes(vl, fc)), vl, fc


def volume_reuse():
    rows = []
    worst = 0.0
    solids = [("icy-piece", box_planes((0, 0, 0), (4, 2, 1)) + [(1, 1, 1, 5), (1, 0, -1, 3)]),
              ("octahedron", octahedron((0, 0, 0))),
              ("skew-cuts", box_planes((-50, -40, -30), (50, 40, 30)) + [(3, 7, -11, 41), (-13, 5, 2, 37),
                                                                       (9, -4, 17, 53)])]
    for name, pl in solids:
        vl, fc = canonical(pl)
        ex, db = volumes(vl, fc)
        rel = abs(float(ex) - db) / float(ex)
        worst = max(worst, rel)
        rows.append(f"  {name:12s} exact={ex} ({float(ex):.12g}) double={db!r} relErr={rel:.2e}")
    return rows, worst


def main():
    print("R04-F03 model predictions (proposals; nothing here is built)")
    r03, vl, fc = r03_cut_hash()
    r03_ok = r03 == "4f221f446940fcfe3bb5e3360116d0e24efbb5dce63c8ccb57b565e4989a29f9"
    print(f"layout cross-check: R03-F03 64-cut hash {r03} vertices={len(vl)} faces={len(fc)} "
          f"equals committed: {r03_ok}")
    h1, l1, ok1, n1 = k1()
    print(f"K1 PolytopeContact: {n1} fixtures, all classes as expected and symmetric: {ok1}")
    print("\n".join(l1))
    print(f"K1 hash {h1}")
    h2, l2, ok2, _ = k2()
    print("K2 PolytopePlacement:")
    print("\n".join(l2))
    print(f"K2 hash {h2}")
    h3, l3 = k3()
    print("K3 MaskHausdorff (64 x 64 cells, cell units):")
    print("\n".join(l3))
    print(f"K3 hash {h3}")
    h4, l4, ok4, _ = k4()
    print(f"K4 LatticeRefraction: all bounds, refusals and verdicts hold: {ok4}")
    print("\n".join(l4))
    print(f"K4 hash {h4}")
    rows, worst = volume_reuse()
    print("Volume reuse path (exact fan sum versus the Double fan sum of the existing mesh path):")
    print("\n".join(rows))
    print(f"  worst relative error {worst:.2e}")
    text = f"K1={h1}\nK2={h2}\nK3={h3}\nK4={h4}\n"
    digest = sha(text.encode())
    print(f"prediction digest (SHA-256 of 'K1=..\\nK2=..\\nK3=..\\nK4=..\\n'): {digest}")
    assert r03_ok and ok1 and ok2 and ok4


if __name__ == "__main__":
    main()
