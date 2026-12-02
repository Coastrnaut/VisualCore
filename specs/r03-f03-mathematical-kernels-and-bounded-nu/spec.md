# Feature Specification: R03-F03 — Mathematical kernels and bounded numeric solvers (Round 3)

**Feature Branch**: `r03-f03-mathematical-kernels-and-bounded-nu` (spec directory only; work stays on `main`)

**Created**: 2026-12-01

**Status**: Draft

**Ledger gate**: R03-F03 (migration ledger, shared round feature) · FR-R03F03-###, SC-R03F03-###, T-R03F03-###

**Input**: the archived R3-F03 `/speckit-specify` prompt (docs/archive/planning/rounds/round3.md) with the canonical
overrides of the invocation.

Canonical overrides:
- **Disposition (Auto-Creator.md section 13.5, row Rnn-F03):** extend. Only the family-specific math that is genuinely
  missing, with error bounds and replay hashes, goes into the existing pure module VisualCoreMath; everything Round 3
  needs that already exists is reused and named here.
- **Superseded source items:** "no IAP" (one USD 1.99 non-consumable, UA-F08); a completed earlier device campaign as
  prerequisite (devices only after ImplementationLock-100). **Device-only items:** none (pure CPU math, proven on the
  host and the simulators). **Owner-only:** none.
- **Who the users are:** the engineer writing the 25 Round 3 games, whose rule kernels must give the same state and the
  same replay hash on every device and OS version; the verification runner, which compares those hashes; and the player,
  who gets the same level and the same verdict from the same seed and moves.
- **Round 3 abstractions** (catalog `design.core_abstraction`, 25 games): harmonic field (the 12 Wave mathematics games,
  among them Harmonic Helix, Ripple Clockwork and Harmonic Archipelago), spectral constraint grid (the 7 Chromatic logic
  games, among them Prism Symphony and Color Alchemy Spires), fixed-step timeline (the 3 Temporal puzzles) and convex
  solid graph (the 3 Crystal solids).
- **What exists today (read-only audit of 2026-12-01, names verified):** VisualCoreMath has vectors and matrices
  (`Vec2`, `Vec3`, `Mat4`, `Quat`), `Plane3` (signed distance, plane–plane line), `Ray3` intersections (box, sphere,
  triangle), `NumericHygiene` (finite fallback, angle normalisation, `wrapped`, `quantized`), `StableHash` (SHA-256),
  `ShaderHash`, `PointGroup` and `WallpaperLattice` symmetry, orbit and camera math. VisualCoreSimulation has
  `FixedStepClock`, `FixedStepRunner`, `SeededRandom`, puzzle catalogs and certificate checking (R02-F03, R02-F23,
  R02-F24). Missing for Round 3: (1) a harmonic sum whose value does not depend on the platform's `sin`, so that a
  replay hash is identical everywhere; (2) closest distances between a swept 3D segment and a point or another segment,
  with a stated error bound, for "visit waypoints, avoid volumes"; (3) exact clipping of a convex solid by half-spaces
  with integer planes, so zero-area faces and near-coplanar planes are decided exactly. A Round 2 game (Faceted Forge)
  has its own polytope code inside its experience; experiences never depend on each other, so it is not reused directly.
- **Reused, no new code:** Z₁₂ hue arithmetic of the spectral grid (plain integer modulo, `NumericHygiene.wrapped` for
  real values); the fixed-step timeline and its periodic state hashes (`FixedStepRunner`, `StableHash`, the experience
  engine's integer steps and digests).

## Clarifications

### Session 2026-12-01

- Q: How does the harmonic kernel get sine values without the platform's `sin`? → A: Integer CORDIC in `Int64` on a
  circle of 65,536 phase units, with its 30 arctangent constants and its gain committed as integer literals; a test
  compares every result with `Double` `sin` within the stated bound. Rejected: a 16,385-entry committed table (large
  source, slow type checks) and `sin` rounded to fixed point (borderline roundings may still differ between libraries).
- Q: Which fixed-point format do the harmonic values use? → A: Sine and cosine in Q30 (`Int64`); a harmonic sum is
  `Σ amplitude × sin` in Q30 units of the amplitude, at most 8 × 2¹⁵ × 2³⁰ = 2⁴⁸, so it never overflows `Int64`;
  phases add in `Int64` and wrap modulo 65,536 before use. The error bound is stated per sum as
  `count × |amplitude|max × 2⁻²⁶` in amplitude units.
- Q: Is the segment kernel exact or floating-point? → A: Floating-point (`Double`), with the bound
  `ε = 64 × 2⁻⁵³ × (S + L)²` on the squared distance, where S is the largest coordinate magnitude and L the longer
  segment's length; the verdict is "uncertain" when `|d² − r²| ≤ ε`. A segment shorter than `√ε` is a point; segments
  whose direction cross product is below `ε` take the parallel branch. Rejected: exact rationals for segments (the
  inputs are sampled real paths, not lattice points).
- Q: How are polytope vertices represented exactly? → A: Each vertex is the triple of planes that meet there; its
  coordinates are three numerators and one denominator from 3 × 3 determinants in `Int128` (available on iOS 26 and
  macOS 15), never rounded. Predicates (which side of a plane a vertex lies) are signs of 4 × 4 determinants in
  `Int128`; with |a|, |b|, |c| ≤ 2¹⁵ and |d| ≤ 2³⁰ every product stays below 2⁸² and cannot overflow. Rejected:
  epsilon-scaled float predicates (the design's own risk list names zero-area faces they cannot decide).
- Q: What is the canonical byte layout that the hashes cover? → A: Little-endian fixed-width integers in a stated order:
  harmonic samples as (x, y, z) `Int64` triples in tick order; a polytope as its vertices sorted by their exact
  coordinates (compared as rationals), each written as four `Int64` after dividing out the greatest common divisor of
  numerators and denominator (and refused if that does not fit `Int64`), followed by faces as sorted plane coefficients.
  `StableHash.sha256Hex` hashes the bytes.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A harmonic curve gives the same samples on every device (Priority: P1)

An engineer writing Harmonic Helix sums three harmonics with integer frequency ratios and quantised phases and samples
the 3D path; the samples and their hash are the same on every runtime, and each sample's distance from the true real
value is within a stated bound.

**Independent Test**: golden vectors of samples and one SHA-256 of a 4,096-sample path match on the host and on both
simulator runtimes; every sample is within the stated bound of a double-precision reference.

**Acceptance Scenarios**:
1. **Given** amplitudes, integer frequencies and integer phases, **When** the path is sampled at integer ticks, **Then**
   the samples equal the golden vectors bit for bit and the hash matches.
2. **Given** a phase or frequency outside the allowed range, **Then** the input is refused with a typed error naming
   the field, and nothing is sampled.

### User Story 2 - A swept path can be tested against waypoints and forbidden volumes (Priority: P1)

The engineer asks how close the segment between two consecutive samples comes to a waypoint (a point with a radius) or
to a forbidden rod (another segment with a radius), and gets a distance with a known error bound, so a "touch" or a
"collision" verdict is never decided inside the error band without saying so.

**Independent Test**: distances match closed-form cases (parallel, crossing, skew, degenerate zero-length segments) and
a reference; verdicts inside the error band are reported as "uncertain", never as true or false.

### User Story 3 - A convex crystal is clipped exactly (Priority: P1)

The engineer writing Aurora Geode cuts a convex solid with integer-coefficient half-spaces; the result (vertices, faces,
empty or not, zero-area faces removed) is decided exactly, so the same cut gives the same solid and the same hash on
every device.

**Independent Test**: clipping a cube by known planes gives the expected vertex and face counts; coplanar, touching and
fully-removing planes give the expected exact results; a 64-cut sequence gives the same hash on the host and both
runtimes.

### User Story 4 - Every new kernel states its bounds and refuses bad input (Priority: P2)

Each kernel documents its input ranges, its error bound (or exactness) and its cost bound, and refuses out-of-range
input with a typed error instead of returning a wrong value.

**Independent Test**: for each kernel, one test per refusal case; the documentation names the bound each test proves.

### User Story 5 - The audit names what Round 3 reuses (Priority: P2)

The engineer can see, for each Round 3 abstraction, which existing type to use and which new kernel was added, so no
game writes its own copy.

**Independent Test**: the audit document lists the four abstractions with their existing types and the three new
kernels, and every type it names exists.

### Edge Cases

- Phase wrap: a phase at the end of the circle wraps to 0 exactly; summed phases never overflow (64-bit arithmetic with
  a stated maximum).
- Singular derivative and grazing: a zero-length segment is a point, handled exactly; parallel segments use the
  closed-form parallel case.
- Polytope degeneracies: a plane through a vertex, a plane equal to a face, a plane that removes everything (empty
  result, not an error), a plane that removes nothing (the same solid).
- Coordinates beyond the exact range are refused before any arithmetic.
- No user interface; accessibility not applicable (stated).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03F03-001**: A harmonic kernel MUST sum up to 8 harmonics with integer frequencies and integer phases on a
  circle of fixed integer resolution and return fixed-point values that do not depend on the platform's trigonometric
  functions.
- **FR-R03F03-002**: The harmonic kernel MUST state its error bound against the real-valued sum and a test MUST prove it
  on a fixed set of inputs.
- **FR-R03F03-003**: The harmonic kernel MUST sample a 3D path (three harmonic sums) at integer ticks and return the
  samples and a SHA-256 of their canonical bytes.
- **FR-R03F03-004**: Out-of-range harmonic input (frequency, phase, amplitude, harmonic count) MUST be refused with a
  typed error naming the field.
- **FR-R03F03-005**: A segment kernel MUST return the closest distance between a 3D segment and a point and between two
  3D segments, including degenerate (zero-length) and parallel segments.
- **FR-R03F03-006**: The segment kernel MUST state its error bound and return a three-valued verdict (inside, outside,
  uncertain) for a distance compared with a radius.
- **FR-R03F03-007**: A polytope kernel MUST clip a convex solid by half-spaces with integer coefficients exactly (no
  floating-point decision) and return its vertices as exact rational points and its faces.
- **FR-R03F03-008**: The polytope kernel MUST remove zero-area faces and duplicate vertices, report an empty result, and
  give a canonical hash of the solid.
- **FR-R03F03-009**: The polytope kernel MUST refuse coefficients beyond its exact range with a typed error.
- **FR-R03F03-010**: Every new public declaration MUST carry documentation that names its input ranges, its error bound
  or exactness and its cost bound, and MUST be in the API baseline.
- **FR-R03F03-011**: The audit document MUST map each of the four Round 3 abstractions to the existing types it reuses
  and to the new kernels.
- **FR-R03F03-012**: The new code MUST be pure (no UIKit, GPU or time source), in VisualCoreMath, and the reference
  regression MUST pass in two chunks.

### Input schema

- Harmonic: `count` 1…8; `amplitude` integer −2¹⁵…2¹⁵; `frequency` integer 0…1,024; `phase` integer 0…(N−1) on a
  circle of N = 65,536 units; ticks 0…2³¹ − 1.
- Segment: endpoints as `Vec3` with finite coordinates of magnitude ≤ 10⁶; radius finite ≥ 0.
- Polytope: half-space `a·x + b·y + c·z ≤ d` with integers |a|, |b|, |c| ≤ 2¹⁵ and |d| ≤ 2³⁰; at most 64 cuts and the
  starting solid an axis-aligned integer box.
- Impossible states (refused): a harmonic count of 0 or above 8, a phase ≥ N, a negative radius, a non-finite
  coordinate, a half-space with a = b = c = 0, coefficients beyond range.

### Key Entities

- **Harmonic** (amplitude, frequency, phase); **HarmonicPath** (three harmonic sums, one per axis).
- **Segment verdict**: inside, outside, uncertain, with the distance and the bound.
- **Exact polytope**: rational vertices, faces as ordered vertex indices with their plane, canonical hash.

## Success Criteria *(mandatory)*

- **SC-R03F03-001**: The 4,096-sample path hash is identical on 3 of 3 platforms (host, iOS 27.2, iOS 26.5).
- **SC-R03F03-002**: All samples of the error-bound test lie within the stated bound (0 violations in at least 10,000
  sample points from fixed inputs).
- **SC-R03F03-003**: The segment kernel matches 8 of 8 closed-form cases within its bound and gives "uncertain" in 2 of
  2 cases placed inside the error band.
- **SC-R03F03-004**: The polytope kernel gives the expected exact results in 6 of 6 degenerate cases and the same 64-cut
  hash on 3 of 3 platforms.
- **SC-R03F03-005**: Every refusal case (at least 12 across the three kernels) is refused with its typed error.
- **SC-R03F03-006**: The API check shows only added lines, 0 undocumented declarations; the reference regression passes
  7 of 7.
- **SC-R03F03-007**: The audit document names 4 of 4 abstractions and every named type exists.
- **SC-R03F03-008**: Each kernel's tests run in under 2 seconds on the host.

## Replay, invalid actions, UI and limits

- **Replay strategy:** all three kernels are integer or exact; their outputs are hashed with `StableHash` over a stated
  canonical byte layout; golden hashes are committed and compared on the host and both simulators.
- **Invalid action:** out-of-range input returns a typed error and no partial result.
- **UI behaviour:** none.
- **Limits:** harmonic sampling ≤ 1 µs per sample on the host is a goal measured in tests only as a bound of 4,096
  samples in under 0.5 s; polytope clipping of 64 cuts in under 0.5 s on the host.

## Counterexamples (real cases the kernels must get right)

1. A harmonic phase sum computed with the platform's `sin` differs in the last bit between two OS versions, changing a
   replay hash: the integer kernel's hash is the same everywhere (SC-R03F03-001).
2. Two nearly parallel segments whose float closest-point solution divides by a tiny determinant gives a wrong distance:
   the kernel takes the parallel branch below a stated threshold and stays within its bound.
3. A cutting plane through a cube vertex creates a zero-area face in a float clipper and an unmanifold mesh: the exact
   kernel removes it and the face count is the expected one.

## Rejection as a duplicate

A kernel is not added if an existing VisualCoreMath or VisualCoreSimulation type already provides it with tests; the Z₁₂
hue arithmetic and the timeline hashing are reused for that reason. The polytope kernel is new to the shared modules;
Faceted Forge's private code stays where it is.

## Exit gates

Every Spec Kit step with its skill; host tests and the package tests on iOS 27.2 and 26.5 pass with run-check evidence;
the API baseline is updated; the reference regression passes in two chunks; the gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreMath/HarmonicKernel.swift` and
  `Tests/VisualCoreMathTests/HarmonicKernelTests.swift`
- `Packages/VisualCore/Sources/VisualCoreMath/SegmentDistance.swift` and
  `Tests/VisualCoreMathTests/SegmentDistanceTests.swift`
- `Packages/VisualCore/Sources/VisualCoreMath/ExactPolytope.swift` and
  `Tests/VisualCoreMathTests/ExactPolytopeTests.swift`
- `docs/architecture/math-audit-round3.md`

## Assumptions

- Host and simulator are enough for pure integer and exact math; there is no device-only property.
- Source provenance: the archived R3-F03 prompt, the catalog's `design` fields, Auto-Creator.md section 13.5, features
  203 (R02-F03), R02-F23 and R02-F24 (prior completions).
