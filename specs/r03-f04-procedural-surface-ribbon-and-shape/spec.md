# Feature Specification: R03-F04 — Procedural surface, ribbon and shape compiler improvements (Round 3)

**Feature Branch**: `r03-f04-procedural-surface-ribbon-and-shape` (spec directory only; work stays on `main`)

**Created**: 2026-12-01

**Status**: Draft

**Ledger gate**: R03-F04 (migration ledger, shared round feature) · FR-R03F04-###, SC-R03F04-###, T-R03F04-###

**Input**: the archived R3-F04 `/speckit-specify` prompt (docs/archive/planning/rounds/round3.md) with the canonical
overrides of the invocation.

Canonical overrides:
- **Disposition (Auto-Creator.md section 13.5, row Rnn-F04):** extend the Round 2 mesh, ribbon and surface compilers
  (R02-F05, R02-F08). The row names "(new) VisualCoreGeometry" as the home; the audit below shows the Round 2 compilers
  live in VisualCoreScenes, so the extensions go there and **no new module is created** (a new module would split one
  compiler family across two modules).
- **Superseded source items:** "no IAP" (one USD 1.99 non-consumable, UA-F08); a completed earlier device campaign as
  prerequisite (devices only after ImplementationLock-100). **Device-only items:** none (geometry is CPU code checked on
  the host and simulators; drawn frames of these meshes belong to the games' own gates). **Owner-only:** none.
- **Who the users are:** the engineer writing the 25 Round 3 games, who needs each family's geometry built from code,
  validated and owned explicitly, with the game's logic snapshot independent of the mesh; and the player, who sees the
  same geometry for the same state on every device.
- **Round 3 geometry by family** (catalog `design.geometry`): Wave mathematics (12 games) — parallel-transport ribbons
  and membranes from harmonic curves; Chromatic logic (7) — translucent solids and emissive edge tubes; Temporal puzzles
  (3) — motion trails and ghost snapshots; Crystal solids (3) — bevelled prisms and faceted solids.
- **What exists today (read-only audit of 2026-12-01, names verified):** VisualCoreScenes has `Mesh` (positions,
  normals, uvs, indices), `MeshBuilder`, `MeshBudget`, `MeshValidation` (`MeshProblem`, `MeshSummary`), `MeshDigest`,
  `MeshNormals`, `MeshBounds`, `CurveSamples`/`CurveSampler`, `CurveFrames.parallelTransport`, `CurveMeshes.ribbon`,
  `CurveMeshes.tube`, `CurveMeshes.merged`, `MeshShapes` (surface, revolution, extrusion, tube, bevelled box),
  `HeightField.mesh`, `ConvexSolid` (floating-point convex cuts) and SDF meshing. VisualCoreMath gained (R03-F03)
  `HarmonicPath` (integer samples) and `ExactPolytope` (exact convex solids).
- **Missing for Round 3:** (1) a mesh of an `ExactPolytope` (faceted, flat normals, one face per plane); (2) a chamfered
  polytope (bevelled edges) built exactly; (3) an edge-tube batch for a solid (each unique edge once, merged within the
  budget); (4) `CurveSamples` from `HarmonicPath` samples (fixed-point to world units). **Reused without new code:**
  membranes (`MeshShapes.surface`, `HeightField.mesh`), motion trails (`CurveMeshes.ribbon` over a position history),
  ghost snapshots (the existing meshes drawn at earlier states), translucent solids (existing meshes with blend state).

## Clarifications

### Session 2026-12-01

- Q: Which texture coordinates does a faceted polytope mesh carry, given that `MeshValidation` requires one per vertex?
  → A: Per face, the vertex positions projected onto the plane that drops the axis with the largest normal component
  (planar mapping), then shifted by the polytope's bounding-box minimum and divided by its largest extent, so every
  coordinate lies in 0…1 as `MeshValidation` requires (world units failed validation on boxes larger than 1;
  implementation note N2); deterministic, aspect-preserving and seam-free within a face. Rejected: zero coordinates
  (useless for shading) and a global box projection (stretched on slanted faces).
- Q: How is an exact rational vertex turned into a `Double` coordinate? → A: Once, as `Double(x) / Double(w)` from the
  reduced `Int128` values (|x| < 2⁶³, w < 2⁴⁸ after R03-F03's bounds), so the error is at most one rounding of each
  conversion plus one of the division; meshes are built only from these converted points.
- Q: What does the chamfer plane look like when the two face normals have different lengths? → A: Exactly
  `(n₁ + n₂)·x ≤ d₁ + d₂ − depth` with the faces' gcd-reduced integer normals; it lies between the two faces but is the
  true bisector only when |n₁| = |n₂| (axis-aligned and symmetric solids). Edges are processed in the polytope's
  canonical edge order, and a polytope whose existing cuts plus edges exceed the 64-cut limit is refused with
  `PolytopeError.tooManyCuts`. Rejected: real-valued bisectors (they need irrational normals and lose exactness).
- Q: Do edge tubes have caps or joints at the vertices? → A: No caps and no joint spheres; tubes are open cylinders of
  the given `sides`, meeting at the vertices, which reads correctly under emissive additive drawing. Rejected: caps
  (internal faces that double the brightness where tubes meet).
- Q: What does the harmonic scale mean? → A: World units per amplitude unit: a Q30 sample value v becomes
  `Double(v) / 2³⁰ × scale`; consecutive equal positions are merged by `CurveSamples`, which refuses fewer than 2
  distinct positions. Rejected: world units per raw Q30 unit (the numbers would be unreadable).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A crystal solid becomes a valid faceted mesh (Priority: P1)

The engineer writing Aurora Geode turns an exactly clipped solid into a mesh with one flat-shaded face per plane, so the
renderer can draw it and the mesh passes validation.

**Independent Test**: the meshes of a cube, a tetrahedron and a 64-cut solid pass `MeshValidation` with no problem,
have the expected triangle counts (sum of face vertex counts − 2 per face) and a committed `MeshDigest`.

**Acceptance Scenarios**:
1. **Given** an `ExactPolytope`, **When** it is meshed, **Then** each face gives a fan of triangles with the face's
   outward normal on all its vertices, and the mesh is closed and outward-wound.
2. **Given** an empty polytope, **Then** the result is an empty mesh, not an error.

### User Story 2 - A bevelled prism is built exactly (Priority: P1)

The engineer asks for a chamfered version of a solid (every edge cut by a plane between its two faces at a given depth)
and gets an exact solid, so the bevel never leaves slivers.

**Independent Test**: chamfering the integer box [0, 4]³ by depth 1 gives 18 faces (6 + 12) and 32 vertices (checked by
an exact brute-force count over all plane triples); the mesh validates; out-of-range depth is refused.

### User Story 3 - A solid's edges become glowing tubes (Priority: P2)

The engineer writing a Chromatic logic game asks for emissive tubes along every edge of a solid; each unique edge
appears once and the merged mesh stays within the mesh budget.

**Independent Test**: a cube gives 12 tubes merged into one mesh with 12 × sides × 2 triangles (no caps), within
budget; a solid whose tubes would exceed the budget is refused.

### User Story 4 - A harmonic curve becomes a ribbon (Priority: P2)

The engineer writing Harmonic Helix turns `HarmonicPath` samples into `CurveSamples` with a stated scale and builds the
existing parallel-transport ribbon from them.

**Independent Test**: a fixed path's samples convert to world units with the stated scale; the ribbon built from them
validates and its digest equals a committed constant on the host and both simulators.

### User Story 5 - The audit names reuse for every family (Priority: P2)

The engineer sees which existing compiler serves each family and which new function was added.

**Independent Test**: the audit lists the four families with the types they use; every named type exists.

### Edge Cases

- A face with exactly 3 vertices gives 1 triangle; collinear face vertices are impossible in an exact polytope.
- A chamfer depth that removes a whole face or makes the solid empty is refused, not silently returned.
- Edge tubes on an empty or degenerate solid give an empty mesh.
- Harmonic samples whose world coordinates exceed the curve sampler's limits are refused by `CurveSamples`.
- No user interface; accessibility not applicable (stated).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03F04-001**: A function MUST turn an `ExactPolytope` into a `Mesh` with one fan of triangles per face, flat
  outward normals per face, counter-clockwise winding seen from outside, and coordinates converted from exact rationals
  to `Double` once.
- **FR-R03F04-002**: The polytope mesh MUST pass `MeshValidation` with no problem for every non-empty input and MUST be
  empty for an empty polytope.
- **FR-R03F04-003**: A function MUST chamfer an `ExactPolytope` exactly by cutting every edge with the half-space whose
  normal is the sum of the edge's two face normals, at a stated integer depth, using `ExactPolytope.clipped(by:)`.
- **FR-R03F04-004**: A chamfer depth outside its stated range, or one that removes a face or empties the solid, MUST be
  refused with a typed error.
- **FR-R03F04-005**: A function MUST build one tube per unique edge of a polytope and merge them with
  `CurveMeshes.merged` within a `MeshBudget`.
- **FR-R03F04-006**: An edge-tube request whose merged mesh would exceed the budget MUST be refused with the budget
  error.
- **FR-R03F04-007**: A function MUST convert `HarmonicSample` values to `CurveSamples` with a stated world scale (world
  units per Q30 unit) and refuse a non-positive or non-finite scale.
- **FR-R03F04-008**: Every new public declaration MUST document its input range, its exactness or tolerance and its
  cost, and MUST be in the API baseline.
- **FR-R03F04-009**: The new functions MUST be pure (no GPU, UIKit or time) and live in VisualCoreScenes.
- **FR-R03F04-010**: Each new output MUST have a committed `MeshDigest` in a test that passes on the host and both
  simulators.
- **FR-R03F04-011**: The audit document MUST map the four families to the existing and new compilers.
- **FR-R03F04-012**: The reference regression MUST pass in two chunks after the change.

### Input schema

- Polytope mesh: an `ExactPolytope` (any, including empty).
- Chamfer: an `ExactPolytope` and an integer `depth` 1…2¹⁵; existing cuts plus edges ≤ 64.
- Edge tubes: an `ExactPolytope`, `radius` finite > 0, `sides` 3…32, a `MeshBudget`.
- Harmonic curve: `[HarmonicSample]` (≥ 2), `scale` finite > 0, `closed` flag.
- Impossible states (refused): depth 0 or negative, a chamfer that empties the solid or removes a face, radius ≤ 0,
  sides outside 3…32, fewer than 2 samples, scale ≤ 0.

### Key Entities

- **Faceted mesh**: a `Mesh` whose vertices are duplicated per face with that face's normal.
- **Chamfered polytope**: an `ExactPolytope` with one extra face per original edge.
- **Edge-tube batch**: one merged `Mesh` of tubes along unique edges.

## Success Criteria *(mandatory)*

- **SC-R03F04-001**: Polytope meshes of 3 of 3 fixed solids validate with 0 problems and match their triangle counts.
- **SC-R03F04-002**: The chamfered box [0, 4]³ (depth 1) has 18 faces and 32 vertices; its mesh validates.
- **SC-R03F04-003**: The cube's edge tubes give 12 tubes (no duplicate edge) in one mesh within the budget; an
  over-budget request is refused.
- **SC-R03F04-004**: The harmonic ribbon validates and its digest equals the committed constant on 3 of 3 platforms.
- **SC-R03F04-005**: Each of at least 8 refusal cases throws its typed error.
- **SC-R03F04-006**: Committed digests of the polytope mesh, the chamfered mesh, the edge tubes and the harmonic ribbon
  pass on the host and both simulators (4 digests × 3 platforms).
- **SC-R03F04-007**: The API check shows only added lines and 0 undocumented declarations; the reference regression
  passes 7 of 7.
- **SC-R03F04-008**: The audit names 4 of 4 families and every named type exists.

## Replay, invalid actions, UI and limits

- **Replay strategy:** all four functions are deterministic for the same input (exact geometry, then one conversion to
  `Double`); `MeshDigest` values are committed and compared on three platforms. Logic snapshots stay independent: the
  games serialize the `ExactPolytope`/`HarmonicPath` state, never the mesh.
- **Invalid action:** out-of-range input returns a typed error and no partial mesh.
- **UI behaviour:** none.
- **Limits:** meshes respect `MeshBudget` (the existing default); each function's test runs in under 1 s on the host.

## Counterexamples

1. A float chamfer of a cube corner leaves a 10⁻⁹-wide sliver triangle that fails validation: the exact chamfer has
   none.
2. Building one tube per face edge draws each cube edge twice (24 tubes, overlapping glow): the unique-edge rule gives
   12.
3. Averaged vertex normals on a faceted crystal make its facets look smooth: per-face duplicated vertices keep them
   flat.

## Rejection as a duplicate

No new module and no second ribbon, tube, surface or height-field compiler; membranes, trails, ghosts and translucent
solids reuse the existing compilers. Only the four missing functions are added.

## Exit gates

Every Spec Kit step with its skill; host tests and the VisualCore package tests on iOS 27.2 and 26.5 pass with run-check
evidence; the API baseline is updated; the reference regression passes in two chunks; the gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreScenes/PolytopeMeshes.swift` (polytope mesh, chamfer, edge tubes) and
  `Packages/VisualCore/Tests/VisualCoreScenesTests/PolytopeMeshesTests.swift`
- `Packages/VisualCore/Sources/VisualCoreScenes/HarmonicCurves.swift` and
  `Packages/VisualCore/Tests/VisualCoreScenesTests/HarmonicCurvesTests.swift`
- `docs/architecture/geometry-audit-round3.md`

## Assumptions

- VisualCoreScenes already depends on VisualCoreMath, so using `ExactPolytope` and `HarmonicPath` adds no dependency.
- Source provenance: the archived R3-F04 prompt, the catalog's `design.geometry`, Auto-Creator.md section 13.5,
  features 205 (R02-F05) and 208 (R02-F08), and R03-F03.
