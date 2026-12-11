# Research: R03-G08-04 — Phase Prism: procedural geometry scene compiler

All facts below were read from the committed source on 2026-12-10 (HEAD 07ff5fe3b). Everything not yet built is a
proposal until the implement step proves it.

## D0 — Reuse audit and copy check

- **Decision:** reuse, unchanged, `Mesh.band`, `Mesh.sphere`, `Mesh.capsule` (MeshPlacement.swift),
  `Mesh.bevelledBox` (MeshShapes.swift), `Mesh.merged`, `Mesh.translated(by:)`, `Mesh.validate`, `Mesh.digest`,
  `MeshBounds.sphere(enclosing:)`, `SphereFraming.authoredCamera`, `SceneMeshBuild.closed`,
  `SceneRowPlan.firstFitting`, `FamilyBudget.round3(.waveMathematics, tier:)`, `ProjectedCoverage` and
  `PartMeshDrawing`. No VisualCore source changes in this feature.
- **Copy check (spec clarification 5):** the round-three scene compilers were searched for rows of spheres and bar
  cages. Bessel Fountain places its mode beads on a circle and its level beads in a column with an inline loop over
  `Mesh.sphere` (BesselFountainSceneCompiler.swift:391); Gradient Locksmith, Color Alchemy Spires, Harmonic
  Archipelago and Ripple Clockwork call `Mesh.sphere`/`Mesh.capsule` once per item at positions their own rules
  compute. Each is a two-line loop over a shared primitive whose positions are the game's own rule; a shared "row of
  spheres" would wrap a loop without carrying logic, and no other game builds a four-bar cage. Nothing is lifted.
- **Rationale:** the owner ruling of 2026-12-03 lifts logic a second game would copy; here the shared primitives
  already carry it, and no VisualCore change keeps the API baseline and the reference regression untouched.
- **Alternatives:** `Mesh.sphereRow(start:step:count:)` in VisualCoreScenes and an adoption in Bessel Fountain
  (rejected: a loop of two lines, and a change to a completed game for no saved logic).

## D1 — World layout (spec clarification 1, amended at plan)

- Lane l at x = l − (lanes − 1) ÷ 2; facet row k at y = 0.90 (layers ÷ 2 − k), k = 0 the entry row; packet p at
  z = 0.44 (p − (P − 1) ÷ 2); the back plane at z = −0.80.
- **Plan amendment:** clarify proposed packet spacing 0.36 and rings 0.19 … 0.23. Two packets' rings on one facet
  then overlap in depth (0.23 + 0.23 > 0.36), and within one merged part the validation welds equal positions, so two
  shapes may not share a point (lesson of R03-G03-04 … R03-G07-04). Spacing 0.44 with rings 0.17 … 0.20 leaves 0.04
  between neighbouring rings and keeps the largest light bead (0.16) inside its ring. The hub moved from z + 0.14 to
  z + 0.16 so the sphere's back (z − 0.70) clears the body's front face (z − 0.72). The spec was corrected in place.
- **Clearances:** guide half-width 0.06 versus body half-length 0.35 at lane spacing 1.00 (0.09 gap); arm marks
  bottom at body top + 0.01; harmonic marks bottom at emitter top + 0.035; cage bars 0.22 from the facet versus the
  largest bead 0.16.

## D2 — Part meshes (spec clarification 2)

Frame, chamber (body, arm marks, hub or lock, pointer), source (emitter, harmonic marks, collar), light, rings and
cages as in the spec. Every oriented piece is a capsule (any axis) or a piece of revolution about +y, since no shared
builder rotates a mesh. Pointer direction for dial d: up (0, 1, 0), right (1, 0, 0), down, left; the capsule runs
from the hub centre 0.16 along it.

## D3 — Light size

r(n, k) = 0.05 + 0.11 √(n ÷ 4^k) for n > 0. √(n ÷ 4^k) = √n ÷ 2^k is computed as `Double(n).squareRoot() /
Double(1 << k)`: an IEEE square root and a division by a power of two, both correctly rounded on every platform, so
the radius is bit-equal on host and simulators.

## D4 — Records and digest (spec clarification 4)

Records are integers read from `PhasePrismCrystal`; the digest is `StableHash.sha256Hex` of the UTF-8 lines of the
header "pp-scene 1", "<tier> <detail row>" and one line per part "<kind> <index> <mesh digest> <records>", records
written as decimal integers separated by commas. The mesh digest is the shared `Mesh.digest` (exact bit patterns).

**Implement-log I2 (2026-12-10):** the digest ends with a line "judgement <text>", so a `certifiedImpossible` level
does not digest like its physical twin; the frame's line has no records (it ends after the mesh digest and a space);
a source's records are "packet,harmonic". The lock cube's bevel is 0.03, as the guides'. The rules-maximum test
fixture has 6 adjustable chambers of its 24 (8 or more with three packets over [1, 2, 3, 4] exceed the core's
1,000,000-setting cap).

## D5 — Detail rows and estimate (spec clarification 3)

| Tier | Sphere s | Band s | Capsule s | Bevel s |
|---|---|---|---|---|
| 0 | 6 | 48 | 4 | 3 |
| 1 | 5 | 36 | 3 | 2 |
| 2 | 4 | 24 | 3 | 2 |
| 3 | 3 | 16 | 2 | 1 |

A sphere has 4s² + 1 vertices (145 at s = 6, 37 at s = 3; the poles are single vertices, implement-log I1); a
band 5 (s + 1) (245 at 48, 85 at 16). The rules
maximum at tier 0 is estimated at about 61,000 vertices and about 19,000 at tier 3 (spec); the curriculum's largest
(6 lanes, 8 layers, 9 chambers, 3 packets) well below. The probe (T-R03G0804-002) prints the exact counts of the
largest curriculum level and of a rules-maximum level per tier before the rows are fixed.

**Probe outcome (2026-12-10, run-check `probe`):** rules maximum 60,318 / 40,278 / 29,478 / 16,074 vertices on rows
0 … 3 (below 262,144 at row 0 and 52,428 at row 3, strictly falling); the largest curriculum scene is pp-093 with
20,458 / 13,218 / 10,434 / 5,478. A merged chamber (1,034), source (970), three rings (735) and a cage (296) validate
closed. The rows stand.

## D6 — Validation order

`compile(level, setting, tier)`: tier in 0 … 3 (`.tier`), then `PhasePrismPuzzle(level:).isBoard(setting)`
(`.setting` with the first failing reason: "phase count", "harmonic count", "fixed chamber <i>", "dial <i>",
"harmonic <p>"), then the meshes. Nothing is built before both pass.

## D7 — Cache

`PrismSceneCache(level:)` keeps per detail row the frame, rings and cages, per (row, chamber, dial) the chamber part,
per (row, packet, harmonic) the source part; light parts are rebuilt per snapshot (they depend on the whole setting).
At most 24 × 4 chamber parts and 3 × 4 source parts per row.

## D8 — Stills (spec clarification 5)

As Bessel Fountain (R03-G07-04): 256 × 256, `SphereFraming.authoredCamera` of the bounds, the shared Lambert
`MeshRenderer` through `PartMeshDrawing`, `RenderHost.renderOffscreen`, PNG via the shared still encoder,
`ProjectedCoverage` bounds (≥ 95 % within 1 px, ≤ 2 % stray), `PROBE still <id> <runtime> sha256=<hex>`, PNGs only
under `VC_WRITE_STILLS`.

## D9 — Bounds

x within ±(2.5 + 0.22), y within about ±4.1 (8 layers: row 0 at 3.60 plus four harmonic marks), z −0.86 … 0.66: a
bounding radius below 5, inside the 7 assumed by the shared framing.

## D10 — CI after the push (T-R03G0804-020, 2026-12-10)

The `ci` run 48695308445 on 0e1db6c9e (the R03-G08-03 record) completed with every job green (app-build, checks,
host tests, both halves of round two and round three, simulator-build). The R03-G08-04 commits went out at
56563e95a; their `ci` run 48702447084 was queued at the record and is read at the next gate before any further push.
The local half-b run took 530 s (about 26.5 min at CI's threefold slowdown), below the 36-minute split mark.
