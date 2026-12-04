# Implement log: R03-G04-04

## Implementation amendments (2026-12-04, `/speckit-implement`)

- **I1** (T-002): SwiftPM refuses a target without sources, so the Package.swift edit is built and committed together
  with the first installed sources of each new target, not on its own.
- **I2** (T-003, contract and research D8): the shared shapes are `extension Mesh` in `MeshShapes.swift`; there is no
  `MeshShapes` type. The strip is `Mesh.strip(path:width:thickness:up:sides:caps:budget:)`; the documents were
  corrected. Each ring has sides + 1 vertices (the seam is duplicated, as in `Mesh.tube`).
- **I3** (T-003, reuse rule): instead of a private copy, the strip uses the shape helpers of `MeshShapes.swift`
  (`checkBudget`, `angleTable`, `distinct`, `scale`, `nearlyEqual` for `Vec3`), made internal; behaviour unchanged.
- **I4** (T-003): a path that folds straight back (A, B, A) has a zero central difference and is refused as
  `.invalidInput` ("folds back"), in addition to the refusals of research D8.
- **I5** (T-009, T-010; analyze A3 reversed): the first host sweep (`host-scene`, exit 1) found two curriculum levels,
  ha-078 and ha-086, that each list one spherical volume twice; the level validation allows it and the judge treats
  the copies as one. Refusing them would have refused valid levels, so an equal repeat of a stone or volume is drawn
  once, and the edge test checks that the part equals the part of the level without the repeat. `host-scene-2`
  passes.
- **I6** (T-013): the five digests agreed between `host-scene` and `host-scene-2` (the repeat fix touches no pinned
  level) and are pinned; `host-scene-r3` passes with them, 15 tests in 12.8 s.
- **I7** (T-018): `ci-local` (the whole ExperiencesRound03 host run) took 487 s, near the 540 s run limit; the next
  gate that adds host tests to this package should split it by test target.
- **I8** (T-018): the largest curriculum scene (ha-092, 4,387 vertices at tier 0) compiles in 6.1 ms in a release
  build (`compile-time`) and 54.7 ms in debug; SC-R03G0404-008 asks for under 50 ms, measured in release.
