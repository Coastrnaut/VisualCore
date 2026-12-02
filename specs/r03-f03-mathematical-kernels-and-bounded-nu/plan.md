# Implementation Plan: R03-F03 — Mathematical kernels and bounded numeric solvers (Round 3)

**Branch**: `r03-f03-mathematical-kernels-and-bounded-nu` (spec directory only; work on `main`) | **Date**: 2026-12-01 |
**Spec**: [spec.md](spec.md)

**Input**: `specs/r03-f03-mathematical-kernels-and-bounded-nu/spec.md` (five clarifications, binding).

## Summary

Add three pure kernels to VisualCoreMath — an integer CORDIC harmonic kernel, 3D swept-segment distances with an error
bound and a three-valued verdict, and an exact convex polytope clipper on integer half-spaces with `Int128`
predicates — each with golden hashes, refusal cases and documented bounds; reuse the existing timeline and integer
modulo for the other two Round 3 abstractions; write the audit. Audit: [research.md](research.md) §0.

## Technical Context

**Language/Version**: Swift 6 (strict concurrency), swift-testing.
**Primary Dependencies**: VisualCoreMath only (`Vec3`, `StableHash`); no new dependency.
**Storage**: none.
**Testing**: host `swift test --package-path Packages/VisualCore --filter VisualCoreMathTests`; the same tests on the
iOS 27.2 and 26.5 simulators (scheme `VisualCore-Package`).
**Target Platform**: iOS 26+, macOS 15+ host.
**Performance Goals**: 4,096 path samples < 0.5 s; 64 cuts < 0.5 s; each kernel's tests < 2 s on the host.
**Constraints**: pure, deterministic, no libm in the harmonic kernel; no overflow (stated bounds); no new module.
**Scale/Scope**: 3 source files, 3 test files, 1 audit document.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No renderer change. | PASS |
| II App-neutral public API | New public types are general math, documented, in the baseline. | PASS |
| II-a Preserve the reference | `External/projectm-ios` untouched; reference regression in two chunks. | PASS |
| III GPU lifecycle and threads | No GPU code; types are `Sendable` values. | PASS |
| IV Host-testable, test-first | Pure, host-tested first, then on both simulators. | PASS |
| V Implementation before devices | No device item. | PASS |
| VI Evidence over assertion | Bounds proven by tests; hashes compared on 3 platforms. | PASS |
| VII Native, accessible UI | No UI. | PASS |
| VIII Public APIs, privacy | Foundation and Swift standard library only. | PASS |
| IX Bounded untrusted input | Every out-of-range input refused with a typed error. | PASS |
| X Licensing and provenance | Original code; CORDIC constants computed and documented. | PASS |
| XI One app | No target change. | PASS |
| XII One purchase, no advertising | Unaffected. | PASS |
| XIII Code-driven visuals | Not applicable (math). | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture

```text
Round 3 game cores ──▶ VisualCoreMath.HarmonicKernel / HarmonicPath ──▶ StableHash (replay hash)
                   ──▶ VisualCoreMath.SegmentDistance (waypoints, forbidden rods) ──▶ ContactVerdict
                   ──▶ VisualCoreMath.ExactPolytope (crystal cuts) ──▶ StableHash
                   ──▶ VisualCoreSimulation.FixedStepRunner / integer modulo (reused)
renderer (later features) reads snapshots only; it never decides game truth (CPU and renderer isolation)
```

Dependency direction unchanged: VisualCoreMath depends on Foundation only.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/HarmonicKernel.swift          new  Harmonic, HarmonicKernel, HarmonicPath, HarmonicError
Packages/VisualCore/Sources/VisualCoreMath/SegmentDistance.swift         new  Segment3, SegmentDistance, ContactVerdict, SegmentError
Packages/VisualCore/Sources/VisualCoreMath/ExactPolytope.swift           new  HalfSpace, RationalPoint, ExactPolytope, PolytopeError
Packages/VisualCore/Tests/VisualCoreMathTests/HarmonicKernelTests.swift  new
Packages/VisualCore/Tests/VisualCoreMathTests/SegmentDistanceTests.swift new
Packages/VisualCore/Tests/VisualCoreMathTests/ExactPolytopeTests.swift   new
docs/architecture/math-audit-round3.md                                   new  the audit
docs/api/visualcore-public-api.txt                                       modify (check_public_api.py --update)
docs/catalog/shared-feature-map.json, Auto-Creator.md, docs/automatedtesting.md, README.md  modify
```

Interfaces: [contracts/math-api.md](contracts/math-api.md) (with its as-built section). Data:
[data-model.md](data-model.md). Implementation notes N1–N3 in [research.md](research.md) record where the built
kernels refine the clarifications (CORDIC precision, segment parallel threshold, polytope hash header).

## Fail-closed paths

Each kernel validates its whole input before computing and throws a typed error naming the field; no partial result
is returned. Polytope intermediate values are proven in range by the coefficient bounds; a canonical vertex that does
not fit `Int64` after the GCD reduction makes `hash()` throw rather than truncate.

## Numeric stability

CORDIC: quadrant reduction keeps the rotation angle in [−π/4, π/4]; 30 iterations; the gain applied as a Q30
reciprocal; error ≤ 2⁻²⁶ full scale. Segment: the clamped closest-point solution with the parallel branch below the
stated threshold; bound `64 · 2⁻⁵³ · (S + L)²`. Polytope: exact signs; no tolerance.

## Tests by layer and commands

- Host: `swift test --package-path Packages/VisualCore --filter VisualCoreMathTests` (evidence `host-math`, then
  `host-full` for the whole package).
- Simulators: `scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination
  sim-27.2|sim-26.5 --action test --only-testing VisualCoreMathTests` (evidence `math-27`, `math-26`): the golden
  hashes are the same constants as on the host, so passing on all three proves SC-R03F03-001 and 004.
- No app or UI tests; XcodeGen unchanged; device automation not applicable.

Evidence names: `baseline-host`, `host-math`, `math-27`, `math-26`, `host-full`, `public-api`, `documented-api`,
`reference-1`, `reference-2`, `script-tests`, `docs`.

## Rollback

Revert the commits; the new files are additive.

## Parallel work and ownership

Agent A: HarmonicKernel and its tests. Agent B: SegmentDistance and its tests. Agent C: ExactPolytope and its tests.
The lead: the audit, the API baseline, documents, every run and commit.

## Complexity Tracking

None.
