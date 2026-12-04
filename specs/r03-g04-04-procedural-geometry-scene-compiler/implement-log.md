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
