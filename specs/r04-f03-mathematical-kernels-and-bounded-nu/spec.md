# Feature Specification: R04-F03 — Mathematical kernels and bounded numeric solvers (Round 4)

**Feature Branch**: `r04-f03-mathematical-kernels-and-bounded-nu` (spec directory only; work stays on `main`)

**Created**: 2026-12-26

**Status**: Draft

**Ledger gate**: R04-F03 (migration ledger, shared round feature) · FR-R04F03-###, SC-R04F03-###, T-R04F03-###

**Input**: the archived R4-F03 `/speckit-specify` prompt (docs/archive/planning/rounds/round4.md:332) with the canonical
overrides of the invocation.

Canonical overrides:
- **Disposition (Auto-Creator.md section 13, row Rnn-F03):** extend. Only family-shared math that is genuinely missing,
  each kernel exact or with a stated error bound and a replay hash, is added to the existing pure modules. Everything
  else Round 4 needs is reused and named in the audit. A need of one game only stays in that game's feature.
- **Superseded source items:**
  - "no IAP": the one USD 1.99 non-consumable of UA-F08 is the only purchase.
  - The prerequisite of a completed earlier device campaign: devices are tested only after ImplementationLock-100.
  - One app target per game: there is one app (ADR-0009).
- **Device-only items:** none (pure CPU math, proven on the host and the two simulator runtimes). **Owner-only:** none.
- **Who the users are:**
  - The engineer who writes the 25 Round 4 games. Their rule kernels must give the same state, the same verdict and
    the same replay hash on every device and OS version.
  - The verification runner, which compares those hashes across the host and both simulators.
  - The player, who gets the same level and the same verdict from the same seed and the same moves.
- **Consumers named by the source:** Icy Polyhedron, Crystal Phase Shift, Diamond Pulse, Octahedral Orchard and Echo
  Harmonics. **Coverage:** all 25 Round 4 games in their 8 families (catalog field `family`): Crystal solids 7,
  Temporal puzzles 5, Shadow construction 5, Chromatic logic 3, Wave optics 2, Wave mathematics 1, Spatial puzzles 1,
  Acoustic geometry 1.
- **Audit summary (read-only audit of 2026-12-26, every name opened and read):** 51 math needs were taken from the
  catalog `design` fields of R04-G01 … R04-G25 and mapped to `public` declarations of VisualCoreMath,
  VisualCoreSimulation and VisualCoreScenes. Result:

  | Verdict | Needs | Examples |
  |---|---|---|
  | reuse | 35 | `ExactPolytope`, `HalfSpace.firstExits`, `HarmonicKernel`, `SegmentDistance`, `FixedStepRunner`, `SnapshotRing`, `TimeExpandedGraph`, `ShadowProjector`, `CoverageMask`, `MaskComparison`, `HueStep`, `PuzzleValidator`, `RouteSearch`, `KeplerSolver`, `LatticeSymmetry` |
  | adapter (existing declarations composed, no new kernel) | 2 | volume: `PolytopeMeshes.mesh` → `ConvexSolid(mesh:)` → `volume`; sun direction: `HarmonicKernel.sinCos` → `ShadowLight.directional` |
  | genuinely missing, family-shared | 5 needs, 4 kernels | K1 contact of two exact solids; K2 exact lattice placement of a solid; K3 boundary Hausdorff distance of two masks; K4 exact refraction and reflection |
  | one game only (stays in the game) | 4 | rope threading (G20), rolling (G06), pearl gravity (G08), arrival order (G23) |
  | portrayal only (render features) | 5 | bevel meshes, instanced lattices, trails, shadow stencil, dispersion |

  The full need-by-need table with file and line of every declaration becomes
  `docs/architecture/math-audit-round4.md`.
- **The four proposed kernels (not yet built):**
  - **K1 `PolytopeContact`** (Crystal solids, 7 games: "adjacency topology match", "invalid component collisions").
    No shared code decides exactly whether two solids are apart, touch at a vertex, an edge or a face, or overlap.
  - **K2 `PolytopePlacement`** (Crystal solids, 7 games: "rotate pieces"; the kernel's name, served by
    `ExactPolytope.placed(…)` and `LatticeSymmetry.properRotations`, not by a new type; checklist F3).
    `LatticeSymmetry` maps the cells of a box; nothing moves an `ExactPolytope` by a lattice rotation and an integer
    translation.
  - **K3 `MaskHausdorff`** (Shadow construction, 5 games: "compare raster IoU and Hausdorff boundary").
    `MaskComparison` gives IoU only.
  - **K4 `LatticeRefraction`** (Wave optics, 2 games: "Snell n₁ sin θ₁ = n₂ sin θ₂", "reflection/refraction
    validation"; also used by Diamond Pulse, Prism Terrace and Prism Pathways). No shared code refracts or reflects a
    3D ray (`Ray2.reflected` is 2D).

## Clarifications

### Session 2026-12-26

Resolved by the lead under the owner's standing delegation, recommended option first; the model and its prediction
digest (`0f2b5cce…`) are unchanged by every answer.

- Q: Should Round 4 get an exact rational volume kernel, or use the existing adapter? → A: The adapter
  (`PolytopeMeshes.mesh` → `ConvexSolid(mesh:)` → `volume`); no new volume kernel. Rejected: an exact rational volume,
  which would need an internal multi-word integer for one convenience value no rule decides on (FR-R04F03-010).
- Q: What plane limit should K1's intersection accept? → A: 140 planes on an internal path; 64 stays
  `ExactPolytope`'s own cut limit. Rejected: 64, which would refuse the intersection of two valid solids although the
  R03-F03 overflow proof holds for any number of planes (FR-R04F03-002).
- Q: In which units does K3 report distances? → A: Cell units only; a caller multiplies by its cell size. Rejected:
  plane units too, which add a rounding path and a second hash for no game need (FR-R04F03-005).
- Q: Which module holds K3? → A: VisualCoreScenes beside `MaskComparison`, where `CoverageMask` lives. Rejected:
  VisualCoreMath, which must not depend on VisualCoreScenes (FR-R04F03-011).
- Q: Should K4 also return the unscaled `Int128` direction? → A: No; only the 2¹⁵-scaled lattice direction and the
  exact verdicts, and no `Int128` in any public signature. Rejected: the unscaled direction, which exposes an
  intermediate type with no caller (FR-R04F03-007, FR-R04F03-011).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Two crystal pieces touch or collide, decided exactly (Priority: P1)

An engineer writing Octahedral Orchard asks whether two octahedra share a face (a valid canopy joint), meet only at an
edge or a vertex, overlap (an invalid collision) or are apart. The answer and the shared region are exact, so the same
pieces give the same verdict and the same hash on every device.

**Why this priority**: all 7 Crystal solids games judge adjacency and collisions; a wrong "touch" verdict breaks a
level's solution certificate.

**Independent Test**: 10 fixed pairs (cubes and octahedra placed face to face, edge to edge, vertex to vertex,
overlapping, apart, and two halves of a cube split by a diagonal plane) give the expected class in both argument
orders; the hash of the 10 results equals the model prediction on the host and both simulator runtimes.

**Acceptance Scenarios**:
1. **Given** two exact solids, **When** contact is asked, **Then** exactly one of disjoint, vertex, edge, face or
   overlap is returned, together with the exact shared region, and swapping the arguments gives the same class and
   region.
2. **Given** a cube split by the plane x + y = 2 into two halves, **When** contact is asked, **Then** the class is
   face (the shared diagonal rectangle), never overlap or disjoint.

---

### User Story 2 - A crystal piece turned into any lattice orientation stays exact (Priority: P1)

An engineer writing Lattice Bloom turns a cut crystal piece by a quarter turn about any axis and moves it by whole
lattice steps. The placed piece is exact: the same vertices, faces, volume and hash as if it had been built in place.

**Why this priority**: every Crystal solids game rotates pieces; a floating-point turn moves vertices off the lattice
and changes replay hashes.

**Independent Test**: one cut piece placed by all 24 proper rotations with one translation; each placement equals
the direct exact map of its vertices, keeps the exact volume 19/3 and the 24 results hash to the model prediction.

**Acceptance Scenarios**:
1. **Given** a solid, a rotation index 0 … 23 and an integer translation, **When** it is placed, **Then** the result
   is the canonical exact solid of the moved set.
2. **Given** a mirror symmetry or a placement that leaves the exact range, **Then** it is refused with a typed error
   and nothing is returned.

---

### User Story 3 - A shadow match is judged by its outline as well as its area (Priority: P1)

An engineer writing Longlight Labyrinth compares the cast shadow with the target route. Area overlap alone (IoU)
accepts a shadow that misses a thin part of the route; the boundary distance between the two masks catches it.

**Why this priority**: all 5 Shadow construction games name "IoU and Hausdorff boundary" as their win test.

**Independent Test**: five 64 × 64 fixture pairs give the predicted squared distances (61; 0; 400; undefined; 0) and
the predicted hash on the host and both runtimes.

**Acceptance Scenarios**:
1. **Given** two masks of the same region and size, **When** the boundary distance is asked, **Then** both directed
   squared distances and their maximum are returned as exact integers in cell units.
2. **Given** masks of a different region or size, **Then** the request is refused with the existing typed error for
   mismatched masks.

---

### User Story 4 - Light bends or reflects the same way on every device (Priority: P2)

An engineer writing Refraction Foundry sends a beam with an integer direction into a facet with an integer normal and a
rational index ratio. Whether the beam refracts or is totally reflected is decided exactly, including the critical
angle itself; the refracted direction is a lattice direction within a stated angle of the true one; the mirror
direction is exact.

**Why this priority**: 2 Wave optics games depend on it and 3 more games use it for beams; it follows the crystal and
shadow stories because fewer games depend on it.

**Independent Test**: 8 fixtures and 7 refusals give the predicted outputs; on a grid of 1,296 cases the total
internal reflection verdict equals a 50-digit reference in every case; every refracted direction is within the bound.

**Acceptance Scenarios**:
1. **Given** direction d, normal n against it and ratio p/q, **When** refraction is asked, **Then** the result is
   either "total internal reflection" or a lattice direction, and the reflection is returned in both cases.
2. **Given** a direction leaving the surface, a zero vector, a ratio outside 1 … 1,024 or a component beyond 2¹⁵,
   **Then** the input is refused with a typed error naming the field.

---

### User Story 5 - The audit tells each Round 4 game what to reuse (Priority: P2)

The engineer opens one audit document and finds, for each of the 51 needs of the 25 Round 4 games, the existing
declaration to call (with file and line), the adapter path, the new kernel, or the statement that the need belongs to
one game.

**Why this priority**: it prevents copies (owner reuse ruling 2026-12-03) but builds no runtime behaviour.

**Independent Test**: the audit lists 51 needs in 8 families; a check confirms that every declaration it names exists
in the sources at commit time.

**Acceptance Scenarios**:
1. **Given** a Round 4 family, **When** the engineer reads the audit, **Then** every catalog need of the family has a
   verdict (reuse, adapter, new kernel, game-specific or portrayal).
2. **Given** the volume need of the Crystal solids, **Then** the audit names the adapter path and its measured error.

---

### Edge Cases

- K1: one solid empty (disjoint); identical solids (overlap, region equal to the solid); a solid that only touches the
  other's face at one vertex (the octahedron tip on a cube face: vertex); a flat (zero-volume) solid as input is
  accepted and classified by the same rule.
- K2: rotation index 0 with translation 0 returns an equal solid; an empty solid stays empty; the placed box must stay
  within ±2¹⁵ and every offset within ±2³⁰, else refused (no wrap, no clamp).
- K3: both boundaries empty gives 0; exactly one empty gives "undefined" (a typed outcome, not 0 and not infinity); a
  one-cell mask is its own boundary; cells on the mask edge count as boundary.
- K4: normal incidence (sin θ = 0) passes straight through; grazing input (d·n = 0) is refused; the exact critical
  angle (K = 0) gives the direction along the surface; very large components (2¹⁵) stay exact.
- No user interface; accessibility is not applicable (stated).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R04F03-001**: A contact kernel (K1) MUST classify two exact polytopes as disjoint, vertex, edge, face or overlap
  exactly (no tolerance), from the canonical form of their intersection: 0, 1 or 2 vertices for the first three; 3 or
  more with a pair of opposite face planes for face; otherwise overlap. The class and region MUST NOT depend on the
  argument order.
- **FR-R04F03-002**: K1 MUST return the intersection as a canonical `ExactPolytope` value and MUST accept every pair of
  solids that `ExactPolytope` itself accepts (up to 140 planes on an internal intersection path, clarification Q2: the
  64-cut limit stays `ExactPolytope`'s own cost limit and the overflow proof holds for any number of planes).
- **FR-R04F03-003**: A placement kernel (K2) MUST move an exact polytope by one of the 24 proper lattice rotations
  (signed permutation matrices of determinant +1, indexed 0 … 23 in the order of `LatticeSymmetry.symmetries(of:)` for
  a cube, improper elements removed) and an integer translation, exactly, returning the canonical solid.
- **FR-R04F03-004**: K2 MUST refuse a mirror (improper) symmetry, an index outside 0 … 23 and a placement whose box
  leaves ±2¹⁵ or whose offsets leave ±2³⁰, each with a typed error and no partial result.
- **FR-R04F03-005**: A boundary-distance kernel (K3) MUST return, for two coverage masks of the same region and size,
  the exact directed squared Hausdorff distances between their boundary cells in both directions and their maximum, in
  cell units only (clarification Q3; a caller scales to plane units), with the outcomes "both empty: 0" and "one
  empty: undefined".
- **FR-R04F03-006**: K3 MUST refuse masks of different region or size with the existing mismatched-masks error, and
  MUST run in time proportional to width × height (no pairwise search) up to the mask limit of 2,048 × 2,048.
- **FR-R04F03-007**: A refraction kernel (K4) MUST decide total internal reflection and the critical angle exactly in
  integer arithmetic, MUST return the exact mirror direction, and MUST return the refracted direction as a lattice
  direction whose largest component is 2¹⁵ (the only direction returned; no unscaled value, clarification Q5),
  within the stated angle bound of the true direction.
- **FR-R04F03-008**: K4 MUST refuse a direction not entering the surface (d·n ≥ 0), a zero direction or normal, a
  ratio term outside 1 … 1,024 and a component beyond ±2¹⁵, each with a typed error naming the field.
- **FR-R04F03-009**: Every kernel MUST be deterministic and MUST have a replay hash: SHA-256 (`StableHash.sha256Hex`)
  over a stated canonical byte layout of little-endian `Int64` values, using R03-F03's polytope layout (clarification
  5, research N3) where a solid is hashed. Golden hashes MUST equal the model predictions on all three platforms.
- **FR-R04F03-010**: Every other Round 4 need MUST be served by the existing declarations the audit names; volume
  MUST use the adapter path (`PolytopeMeshes.mesh` → `ConvexSolid(mesh:)` → `volume`), clarification Q1; no
  kernel duplicating an existing declaration may be added.
- **FR-R04F03-011**: Every new public declaration MUST carry `///` documentation naming its input range, its exactness
  or error bound and its cost bound, MUST be in the API baseline, and MUST be pure (no UIKit, GPU or time source): K1,
  K2 and K4 in VisualCoreMath, K3 in VisualCoreScenes beside `MaskComparison` (clarification Q4). No `Int128` appears
  in a public signature (clarification Q5).
- **FR-R04F03-012**: The audit document MUST map all 51 needs of the 25 Round 4 games to a verdict and to existing
  declarations by file and line, and the VisualCore README MUST list the new kernels.

### Input schema

- **K1**: two `ExactPolytope` values (box within ±2¹⁵, half-spaces |a|, |b|, |c| ≤ 2¹⁵, |d| ≤ 2³⁰, ≤ 64 cuts each).
- **K2**: an `ExactPolytope`; a rotation index 0 … 23 (or a `LatticeSymmetry` that is proper); a translation of three
  integers such that every translated box coordinate stays within ±2¹⁵ and every offset d + n·t within ±2³⁰.
- **K3**: two `CoverageMask` values with equal `min`, `max`, `width`, `height` (1 … 2,048 each).
- **K4**: direction d and normal n as three integers each, |component| ≤ 2¹⁵, both non-zero, d·n < 0; ratio
  η = p/q = n₁/n₂ with integers p, q in 1 … 1,024.
- **Impossible states (refused before any arithmetic):** an improper or out-of-range rotation; a placement beyond the
  exact range; masks of different shape; a zero vector, an outgoing or grazing direction, a ratio term of 0 or above
  1,024, a component beyond 2¹⁵. Cannot occur by construction: a non-canonical polytope, a contact class outside the
  five, a refracted lattice direction whose largest component is not exactly 2¹⁵.

### Nonfunctional guardrails

- Exact integer arithmetic for every decision; `Int128` intermediates with stated bounds (K4: K < 2⁸⁴,
  K·2⁴⁰ < 2¹²⁴, |T| < 2⁸⁰, |R| < 2⁴⁸; K1 and K2 inherit R03-F03's bound of 2¹¹¹).
- No platform trigonometric or transcendental function in any kernel; one integer square root (exact, round to
  nearest) in K4.
- Values only (`Sendable`); no allocation beyond the result and one working buffer; no global state.
- Tests are short (each suite under 2 s on the host as a measurement, not an assertion); fixed golden inputs, no random
  generation; plain loops and explicit types (CI type-check rule).
- Public Apple APIs only; no new module, package or dependency.

### Key Entities

- **Contact class**: disjoint, vertex, edge, face, overlap; with the exact intersection polytope.
- **Lattice rotation**: one of 24 signed permutations of determinant +1, indexed 0 … 23; index 0 is the identity.
- **Boundary distance**: directed squared distances A→B and B→A and their maximum (integers, cell units), or
  undefined.
- **Refraction result**: total internal reflection, or a refracted lattice direction; always the exact reflection.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R04F03-001**: K1 gives the expected class for 10 of 10 fixture pairs in both argument orders, and the fixture
  hash is identical on 3 of 3 platforms (host, iOS 27.2, iOS 26.5) and equal to the model prediction
  `1318680e4cbd7eadae18716832858536d957ee9c20676773c45bc2293159bf90`.
- **SC-R04F03-002**: K2 places one piece by 24 of 24 rotations equal to the direct vertex map with the exact volume
  19/3 kept; the hash equals `d5bc8cb9ce88190e80e4a860006f6480e2ab2481b594ad5c320fe5d1e84f38a4` on 3 of 3 platforms.
- **SC-R04F03-003**: K3 gives the predicted values for 5 of 5 fixture pairs (squared maxima 61, 0, 400, undefined, 0)
  and the hash `0fc25e237c541774cc4c0cd666d37135f1283668bec993c84b9380d5c64df11f` on 3 of 3 platforms.
- **SC-R04F03-004**: K4 agrees with a 50-digit reference on the total internal reflection verdict in 1,296 of 1,296
  grid cases, keeps every refracted direction within its bound (0 violations), and gives the hash
  `bc34a3407f872dd5d18b445fb4c4b2e8058ad48204a80e52805894cf4e43562a` on 3 of 3 platforms.
- **SC-R04F03-005**: Every refusal case (at least 13: K2 4, K3 2, K4 7; K1 has none, because every pair of
  valid solids fits its plane limit) is refused with its typed error and no partial result.
- **SC-R04F03-006**: The API check shows only added lines and 0 undocumented declarations; the seven-step reference
  regression passes 7 of 7 in two chunks.
- **SC-R04F03-007**: The audit lists 51 of 51 needs in 8 of 8 families, and 100 % of the declarations it names exist.
- **SC-R04F03-008**: Each kernel's suite finishes in under 2 s on the host, and K3 on two 2,048 × 2,048 masks in under
  1 s on the host (measured and recorded; not asserted in tests).

The four hashes are model predictions (proposals): an independent stdlib Python model computed them; it reproduces
R03-F03's committed 64-cut hash `4f221f44…89a29f9`, which shows that its canonical bytes are the as-built layout. The
prediction digest over the four hashes is `0f2b5cce50bda032e7582e29ec239a3dc89c85260a65c95f79e6b5419e8dc607`.

## Replay, invalid actions, UI and limits

- **Replay strategy:** all decisions are exact integers; outputs are hashed with `StableHash` over these layouts
  (every value a little-endian `Int64`):
  - K1, per pair: the class code (0 disjoint, 1 vertex, 2 edge, 3 face, 4 overlap), then the intersection's canonical
    polytope bytes; the fixture hash covers the 10 pairs in order.
  - K2, per rotation k = 0 … 23: k, then the placed solid's canonical polytope bytes.
  - K3, per pair: width, height, directed squared A→B, directed squared B→A (−1, −1 for undefined).
  - K4, per case: verdict (0 refracted, 1 total internal reflection), the lattice direction (0, 0, 0 for total
    internal reflection), the reflection.
  Golden hashes are committed and compared on the host and both simulators.
- **Response to invalid input:** a typed error naming the field; no partial result; no clamp, wrap or fallback.
- **UI behaviour:** none. **Accessibility:** not applicable (no user interface).
- **Screenshots:** not applicable. The kernels draw nothing and produce no pixels; a GL screenshot would not show
  whether a verdict is exact. The code-only art acceptance with screenshots captured from the GL renderer belongs to
  the render features (R04-F04 … F06) and to each game's presentation gates. This feature's evidence is numeric:
  golden values and hashes on three platforms.
- **Limits:** K1 ≤ 140 planes on the intersection path; K2 one solid per call; K3 ≤ 2,048 × 2,048 cells, O(width ×
  height); K4 O(1). The K4 angle bound is 1 / (2²¹ · q · √(|d|²·|n|²)) + √3 · 2⁻¹⁶ radians (first order); the model
  measured at most 0.59 of it.

## Counterexamples (real cases the kernels must get right)

1. **Area hides a missing route.** A 44 × 24 rectangle and the same rectangle with a one-cell spike 20 cells long have
   IoU 0.9814, so a 0.98 IoU threshold accepts the pair, yet the boundary distance is 20 cells (squared 400). K3
   reports it (SC-R04F03-003, model fixture "rect-spike").
2. **The critical angle in floating point.** For d = (3, −4, 0), n = (0, 1, 0) and η = 5/3, sin θ · η is exactly 1,
   but the usual `Double` formula k = 1 − η²(1 − cos² θ) gives 2.22 × 10⁻¹⁶, so the beam "refracts" along a direction
   that depends on rounding. K4 computes K = 0 exactly and returns the surface direction (32768, 0, 0).
3. **A float quarter turn leaves the lattice.** cos(π/2) in `Double` is 6.12 × 10⁻¹⁷, not 0, so turning a piece by a
   float rotation moves lattice vertices off the lattice and changes the canonical hash. K2 turns by signed
   permutations and keeps every vertex exact.

## Rejection as a duplicate

A kernel is not added, and the feature is reduced to the audit and the reuse adapters, when an existing VisualCore
declaration with tests already provides its contract: K1 if any shared type decides exact contact of two
`ExactPolytope` values; K2 if any shared type places an `ExactPolytope` by a lattice rotation; K3 if any shared type
gives a boundary distance of two `CoverageMask` values; K4 if any shared type refracts an integer 3D direction. The
2026-12-26 audit found none of the four. Volume is not added for this reason (the adapter path exists). Game code is
never reused across games directly (experiences never depend on each other); a need of one game stays in it.

## Exit gates

- Every Spec Kit step with its skill (specify, clarify, plan, checklist, tasks, analyze, implement, converge in rounds
  until nothing is appended).
- Host `swift test` of VisualCoreMathTests and VisualCoreScenesTests, then the package tests on the iOS 27.2 and 26.5
  simulators, each with run-check evidence; the golden hashes equal on all three.
- API baseline updated (`check_public_api.py --update`), 0 undocumented declarations.
- Seven-step ProjectM reference regression in two chunks.
- `docs/architecture/math-audit-round4.md`, VisualCore README, `docs/automatedtesting.md` and the repository README
  updated; the gate sealed and recorded.
- No install, launch or test on a physical device before ImplementationLock-100.

## Traceability to prior completions

- R03-F03 (`ExactPolytope`, `HalfSpace`, `HarmonicKernel`, `SegmentDistance`; canonical bytes and overflow proof):
  K1 and K2 extend it; its 64-cut hash is the layout anchor of the model.
- R03-F04 (`PolytopeMeshes`): the volume adapter and the bevel meshes.
- Feature 212 / R02-F12 (`ConvexSolid`, `volume`) and feature 213 / R02-F13 (`ShadowProjector`, `CoverageMask`,
  `MaskComparison`): the volume adapter and K3.
- R03-G23-01 (`HalfSpace.firstExits`) and R03-G17-03 (`LatticeSymmetry`): K4's output feeds the first; K2's rotation
  order follows the second.
- Feature 203 / R02-F03, R02-F23, R02-F24: determinism, timelines and certificates that the other families reuse.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreMath/ExactPolytope+Contact.swift` and
  `Packages/VisualCore/Tests/VisualCoreMathTests/PolytopeContactTests.swift` (K1)
- `Packages/VisualCore/Sources/VisualCoreMath/ExactPolytope+Placement.swift` and
  `Packages/VisualCore/Tests/VisualCoreMathTests/PolytopePlacementTests.swift` (K2)
- `Packages/VisualCore/Sources/VisualCoreScenes/CoverageMask+Hausdorff.swift` and
  `Packages/VisualCore/Tests/VisualCoreScenesTests/MaskHausdorffTests.swift` (K3)
- `Packages/VisualCore/Sources/VisualCoreMath/LatticeRefraction.swift` and
  `Packages/VisualCore/Tests/VisualCoreMathTests/LatticeRefractionTests.swift` (K4)
- `docs/architecture/math-audit-round4.md` (the audit)
- `specs/r04-f03-mathematical-kernels-and-bounded-nu/model/r04f03_model.py` (the independent model, kept with the
  spec, checklist F2)
- Modified: `Packages/VisualCore/Sources/VisualCoreMath/ExactPolytope.swift` (internal access to its planes and
  rebuild path, `cut(by:)` split out of `clipped(by:)`, and `canonicalBytes()` for the shared hash layout; R03-F03's
  hashes unchanged; checklist F1), `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md`,
  `docs/automatedtesting.md`, `README.md`, `docs/catalog/shared-feature-map.json`.

## Assumptions

- Host and simulators are enough for pure integer math; there is no device-only property.
- The R03-F03 overflow proof covers K1's intersection for any number of planes because every vertex lies in the first
  solid's box (proposal, to be restated in the source header).
- Games use square mask cells, so cell units are the natural unit for K3 (clarification Q3).
- Source provenance: the archived R4-F03 prompt (round4.md:332), the catalog `design` fields of R04-G01 … G25,
  Auto-Creator.md section 13, the constitution (principles II, IV, VI, IX) and the prior completions above.
