# Research: R03-G01-09 — Harmonic Helix: Unit, integration, simulator and shader regression

**Date**: 2026-12-03 · **Spec**: [spec.md](spec.md) · **Plan**: [plan.md](plan.md)

## §0 Public APIs checked in code (read-only, 2026-12-03)

- `HarmonicHelixSolver.solve(_:start:budget:) throws(HarmonicHelixSolverError) -> HelixSolveResult` (target, turns,
  moves, solvingSettings, work); `HelixCurriculum.load()`, `entries` (level, moves, turns, target, …) and `digest`.
- `HarmonicHelixExperienceCore` (R03-G01-08): 12 controls, `save`, `watchText`. It has no `qualityTiers` yet, so it
  uses the contract default of 1.
- `HelixLookTable.standard.tiers` (4 looks, tiers 0 … 3); `HarmonicHelixLitDrawing(snapshot:look:camera:)`;
  `releaseGPU()` (also on memory warnings); the GL host's `resources.stats.leaked`; `StillImageEncoder.pngData`.
- `HarmonicHelixShaders` (Experience, iOS only): `header`, `vertex`, `shadingFunction` and the fragment source.
- `ProcessMemory.footprint()` (VisualCoreRendering).
- Round-two pattern: `AuroraLoomRegressionMemoryTests` (isolated footprint bound, GPU checks always),
  `scripts/aurora_loom_regression.py` (parts, summary lines, `--dry-run`, `--skip-simulator`).

No VisualCore or VisualCoreRendering change. No ADR.

## D1 Named alteration checker

- **Decision:** `HelixRegression.check(catalog:)` in Core returns `[HelixRegressionFailure]`, each with an id and a
  part: `witness` (replay does not solve in the recorded moves), `fewest` (the solver gives another minimum), `budget`
  (below the fewest moves), `target` (the target does not solve), `digest` (the curriculum digest differs from the
  pinned one). The test edits in-memory copies, one per kind.
- **Alternatives:** editing the resource on disk (unsafe); one failing `#expect` per level (no name for the part).

## D2 Alteration kinds and where each is caught

| Kind | Caught by |
|---|---|
| level geometry, budget, witness turn, target, curriculum digest | `HelixRegression.check` (host) |
| save byte, kept solution | R03-G01-08 strict decode (host), reused |
| golden frame | the pinned manifest (simulator) |
| shader source | pinned SHA-256 per GLSL string (simulator) |

## D3 Golden set

- **Decision:** `HelixGolden.frames`: hh-001, hh-021, hh-041, hh-061 and hh-081 at their targets, tiers 0 … 3, plus
  the hero frame hh-100 at its target at tier 0. That is 21 frames of 256 × 256 at spin tick 0 with the R03-G01-05
  camera. Each frame's key is `<id>-t<tier>` or `hero`.
- **Alternatives:** CPU descriptions only (the shader is what regresses); every level (too slow).

## D4 Manifest and regeneration

- **Decision:** `golden-frames.json` is `{"schema": 1, "frames": {"<key>": "<sha256>"}}` with sorted keys. With
  `VC_WRITE_GOLDENS=1` (passed as `TEST_RUNNER_VC_WRITE_GOLDENS`), the test writes it to the source folder found from
  `#filePath` and then fails on purpose ("regenerated; commit and rerun"). Without the switch it only reads it.
- **Alternatives:** automatic regeneration on a mismatch (hides regressions).

## D5 Session

- **Decision:** the 12 checkpoints of clarification 3. The input view is driven through its internal handlers, as in
  `HarmonicHelixInputTests` (package tests have no app, so `sendActions` does not dispatch). Each checkpoint records
  the core digest hex, the SHA-256 of a 128 × 128 lit frame and the status accessibility value.
- **Alternatives:** an app UI test (the app links the game only at X-R03-G01).

## D6 Quality tiers

- **Decision:** `qualityTiers = HelixLookTable.standard.tiers.count` (4). `setQualityTier` clamps to 0 … 3 and leaves
  the digest unchanged. `qualityTier` is readable; a `qualityProfile` of 4 uniform levels follows the default. The
  conformance run already checks tier independence.
- **Alternatives:** 1 tier (counterexample 3).

## D7 Memory cycles

- **Decision:** the AuroraLoom pattern with `HarmonicHelixGeometryDrawing`. Each cycle draws 3 frames at tier 0, posts
  a memory warning, draws 1 frame and closes. The live GPU object count must be 0 after each warning and each close.
  The footprint bound (16 MB from cycle 1) applies only when `HARMONIC_HELIX_MEMORY_ISOLATED=1`.

## D8 Regression command

- **Decision:** `scripts/harmonic_helix_regression.py` has five parts: host (`swift test --filter`
  `HarmonicHelixRegression|HarmonicHelixGolden|HarmonicHelixPrivacyAudit`), sim27 (golden, session, memory on
  sim-27.2, with stills into `docs/apps/harmonic-helix/stills-golden/ios27`), sim26 (the same on sim-26.5), memory
  (the memory suite alone with the isolation variable) and stills (`compare_stills.py`). It has `--only <part>`,
  `--dry-run` and `--skip-simulator`, prints one summary line per part and a total, and exits 0 only when every part
  ran and passed. A part that did not run is reported as not run, never as passed.
