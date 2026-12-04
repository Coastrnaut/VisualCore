# Research: R03-G03-09 — Prism Symphony: Unit, integration, simulator and shader regression

**Date**: 2026-12-04 · **Spec**: [spec.md](spec.md) · **Plan**: [plan.md](plan.md)

## §0 Public APIs checked in code (read-only, 2026-12-04)

- `PrismSymphonySolver.solve(_:start:budget:) throws(PrismSolverError) -> PrismSolverResult`, `defaultBudget`
  1,000,000, `maxBudget` 100,000,000; `PrismWitness` (target, turns, fewestSets, solvingSettings, work, `isUnique`).
- `PrismCurriculum` (schema 1; 100 `PrismCurriculumEntry`: index, band, level, target, turns `[PrismMove]`,
  turnCount, fewestSets, solvingSettings, contrast, idea, note, palette) and its `digest` (SHA-256 of the id, then per
  entry the level fingerprint, turn count and target indices). `PrismSymphonyLevel.budget` counts moves (turns and
  sets, `PrismSymphonyPlay`'s `budgetExhausted`).
- `PrismSymphonyExperienceCore` (R03-G03-08): 13 controls, `qualityTiers` 4, digest domain
  `r03-g03.prism-symphony.v2`, actions `prism.turn`, `prism.set`, `play.undo|redo|restart|commit`, `level.open`,
  `hint.next`, `watch.start|step|stop`, `settings.tutorial|clues`; save schema 2; `watchState`.
- `PrismLookTable.standard` (tiers 0 … 3); `PrismPartClass` voice 0, prism 1, ring 2, link 3.
- `PrismSymphonyShaders.vertex`, `expanded(_:named:)`, `expandedFragment(partClass:)`, `vertexName`,
  `fragmentName(partClass:)` (internal; the tests use `@testable import`).
- `PrismSymphonyLitDrawing` (`gpuParts`, `releaseGPU()`, `setBeat`, glow through `EffectScene`) and
  `PrismSymphonyGeometryDrawing` (`gpuParts`, `releaseGPU()`); `PrismSymphonyInputView` (accessibility elements with
  values).
- `PrismSymphonyLookParityTests`: `toleranceBytes` 2 (the R03-G03-05 bound), cases mostly at tier 0.
- Ripple R03-G02-09: `RippleRegression.check(catalog:digest:)` and `check(entry:)`, `pinnedCurriculumDigest`,
  `ClockGolden.frames`, the golden-frame, session and memory suites, `scripts/ripple_clockwork_regression.py`
  (settings for `scripts/experience_regression.py`) and its class in `scripts/test_scripts.py`.

## D1 Parity bound (spec amendment at plan)

- **Decision:** the parity grids use the R03-G03-05 bound in code, 2/255 per channel; the spec's "1/255" (FR-005,
  SC-003, story 2) was a specify slip and is corrected to 2/255.
- **Alternatives:** tightening to 1/255 (changes an accepted R03-G03-05 bound without a failing case).

## D2 Alteration kinds and where each is caught

| Kind | Caught by | Named part |
|---|---|---|
| level geometry (a removed neighbour pair) | `PrismRegression.check` (host) | `unique` or `fewest` |
| budget (ps-037 8 → 2) | same | `budget`, `witness` |
| witness target (one prism index changed) | same | `target`, `witness` |
| junction chord (kind changed) | same | `witness` and re-solve parts |
| curriculum digest | same, level `catalog` | `digest` |
| save byte, kept solution | R03-G03-08 strict restore (Scene host), reused | the restore's rejection |
| golden frame | `GoldenManifest.mismatches` (simulator) | frame key |
| shader source | `ShaderSourcePins.mismatches` on 5 expanded sources (simulator) | shader name |

Each host alteration test expects the named failure present and no failure of any other level.

## D3 Witness replay

- **Decision:** open the entry's level in a fresh `PrismSymphonyExperienceCore`, then one `prism.set` (prism, target
  index) per prism whose target differs from its start, at ticks 0, 1, 2, …, then `play.commit`; the outcome must be
  `solved` with exactly `fewestSets` sets spent. Pure Core replay through `PrismSymphonyPlay` in the checker (host),
  the core replay in the Scene test.

## D4 Golden set

- **Decision:** spec clarification 1; frames drawn at the target setting with the R03-G03-05 framing of
  `PrismSymphonyLitStillTests` at 256 × 256, beat 0, no glow pass.

## D5 Manifest, pins and regeneration

- **Decision:** the shared `GoldenManifest` text (sorted keys, two-space indent, one LF) written only with
  `VC_WRITE_GOLDENS=1` to the source fixture, then the test fails on purpose; the 5 shader pins start as `RECORD`
  and are filled from the iOS 27.2 run.

## D6 Session

- **Decision:** spec clarification 3; the input view is driven through its internal handlers as in
  `PrismSymphonyInputTests`; transcript through the shared `SessionTranscript`.

## D7 Quality tiers

- **Decision:** `qualityTiers` is 4 since R03-G03-08; this feature adds the test that a tier change leaves the
  digest unchanged and that each tier has its own goldens and parity grids.

## D8 Memory cycles and the command

- **Decision:** spec clarification 5 through `RenderMemoryCycle.run` and `FootprintCycles.drifts`; the command's
  settings mirror Ripple's (three simulator runs per runtime: golden frames alone with `TEST_RUNNER_VC_WRITE_STILLS`
  naming `docs/apps/prism-symphony/stills-golden/ios27|ios26`; every other suite except memory; the memory part with
  `TEST_RUNNER_PRISM_SYMPHONY_MEMORY_ISOLATED=1`); no package part until R03-G03-10.

## D9 Read-only comparison of Ripple's and Helix's regression code, and what is lifted

The two games hold these game-independent pieces twice (Prism would make a third copy):

Pieces (Ripple lines / Helix lines → decision):

- per-level checker skeleton (catalog digest, then per entry, sorted, each part at most once): Core regression
  42-79 / 48-85 → **lift** `RegressionCheck` (VisualCoreExperience);
- fixture load, shader pins (`RECORD`), the `VC_WRITE_GOLDENS` switch, the stills folder: golden-frame tests
  82-114 / 71-116 → **lift** `RegressionFixtures` (VisualCoreTestSupport);
- pinned transcript load and write: session tests 338-353 / 323-338 → **lift** (same file);
- save byte flip and first quote: golden tests 56-67 / 55-66 → **lift** (same file);
- parity-grid worst error per cell: golden-frame tests 271-291 / 257-276 → **lift** `ParityGrid.worstError`
  (VisualCoreTestSupport);
- footprint loop (read, readings, isolated guard, drifts): memory tests 83-102 / 89-108 → **lift**
  `FootprintCycles.run` (VisualCoreTestSupport, async, returns messages);
- golden render loop (host, offscreen frame, RGBA SHA-256, PNG, destroy, leaks): golden-frame tests 187-250 /
  181-239 → **lift** `GoldenFrameRender` (VisualCoreRendering, iOS; digests and problems, no Testing);
- session `drain` / `apply` / `act`, the `replay` / `solved` bodies and `moved` → **keep per game**: they call game
  types; the shared skeleton takes them as closures.

- **Decision:** the six lifts above, each with `///` docs, host tests (the iOS one through the games' simulator runs),
  the API baseline and the documented-API check. Ripple and Helix adopt them in their regression code and tests
  with every fixture, pin, digest, probe and script output byte-identical; the session finish blocks keep their
  own behaviour (Ripple records a failure after writing, Helix returns), passed as a flag.
- **Alternatives:** no lift (a third copy, owner ruling 2026-12-03); a generic session driver (game-typed actions and
  views; a larger change than this gate needs, recorded for the round-four regression).
