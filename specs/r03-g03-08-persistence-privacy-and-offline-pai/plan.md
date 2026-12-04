# Implementation Plan: R03-G03-08 — Prism Symphony: Persistence, privacy and offline paid completion

**Branch**: `r03-g03-08-persistence-privacy-and-offline-pai` (spec directory only; work on `main`) | **Date**:
2026-12-04 | **Spec**: [spec.md](spec.md)

## Summary

This feature gives Prism Symphony its experience core: the value that the shared engine drives, digests, saves and
restores. The work has four parts.

**Reused unchanged (R03-G02-08 shared pieces).**
- The trace and kept-solution rules, and the watching cursor.
- The strict JSON readers.
- The refusal taxonomy and the rule codes.
- The JSON form of the guide settings.
- The source privacy audit.

**Lifted into VisualCore (owner ruling of 2026-12-03, research D1, additions only).**
- **VisualCoreExperience** (`PuzzleSaveParts.swift`): the save parts that Ripple Clockwork and Prism Symphony would
  otherwise copy:
  - the top object;
  - the kept list and kept entries;
  - the screening;
  - integers;
  - the action text;
  - settings;
  - `DigestBuilder.addKept`.
- **VisualCoreSimulation**: `KeptSolutions.merge(_:into:)` and `PuzzleWatching<Action, Play>`.

**Adoption by the other games.** Each game's bytes, digests, codes and tests stay unchanged.
- Ripple Clockwork adopts every lifted piece.
- Harmonic Helix adopts the pieces whose bytes are identical.

**Prism Symphony.**
- Core:
  - `PrismSymphonySolutions.swift`: the action's trace kind, the typealiases and the replay check.
  - `PrismSymphonyPlay.swift` gains the checked restore `init?(level:restoring:)`, `restoreCheck` and the public
    canonical status text with its exact parser.
- Scene:
  - `PrismSymphonySave.swift`: schema 2 and the migration 1 → 2.
  - `PrismSymphonyExperienceCore.swift`: the 14 controls, the digest `r03-g03.prism-symphony.v2`, the core-owned
    hint ladder and aided flag, watching and the outcome.
- Host and simulator tests, and the persistence stills.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency). No GLSL change.
- **Dependencies:**
  - `PrismSymphonyScene` gains `VisualCorePersistence` (`MigrationChain`, `StrictJSON`); it already has
    VisualCoreExperience and VisualCoreDiagnostics.
  - `PrismSymphonyCoreTests` gain `VisualCoreTestSupport` (the shared audit) and `VisualCoreExperience`.
  - `PrismSymphonySceneTests` gain `VisualCorePersistence`.
  - `PrismSymphonyCore` already has VisualCoreSimulation.
- **Storage:** the shared `SavedStateStore` through the engine; the game writes only its payload.
- **Testing:** Swift Testing on the host (`swift test`), and on sim-27.2 / sim-26.5 through
  `scripts/xcodebuild_package.py`. `ExperienceConformance.run` covers the shared checks.
- **Target platform:** iOS 26+ (app); macOS 15 host tests.
- **Performance goals:** save plus restore of the largest save under 1 s on the host (measured, not asserted on CI).
- **Constraints:** payload ≤ 64 KiB (largest computed: 40,896 bytes, research D10); kept solution ≤ 64 actions; no
  clock, random source or network.
- **Scale:** 100 levels; at most 100 kept solutions of at most 15 honest actions each (budgets 6 … 14).
- **Memory budget:** the core holds one catalog (shared, cached per process), one play, one trace, at most 100 kept
  solutions (≤ 6,400 actions) and one watching copy: well under 1 MiB.

## Constitution Check

| Principle | Status |
|---|---|
| One app, registered experiences (I) | Pass: no target; registration belongs to X-R03-G03. |
| Launch scope, no placeholders (II) | Pass: real rules, the real catalog, real renderer stills. |
| Money: one non-consumable, no ads (III) | Pass: the game never asks the store; the audit forbids store and ad APIs. |
| Visuals are code (IV) | Pass: stills come from the GL renderer of R03-G03-05. |
| Implementation before devices (V) | Pass: device items are tagged for after ImplementationLock-100. |
| Evidence (IX) | Pass: run-check attestations only. |
| Reuse (XIII, owner ruling 2026-12-03) | Pass: shared pieces are reused, Ripple's parts are lifted, not copied (D1). |

The lift adds shared sources but changes no existing shared behaviour, so no ADR is needed: under constitution XIII
an ADR is for changing a shared piece's behaviour. Post-design re-check: pass.

## Architecture and call flow

```text
     VisualCoreSimulation                          VisualCoreExperience
  KeptSolutions (+ merge, B), PuzzleWatching (B)   PuzzleSaveForm (codes), PuzzleSaveParts (A), GuideSettings form
          │                                                   │
          ▼                                                   ▼
  PrismSymphonyCore ──────────► PrismSymphonyScene (Save, ExperienceCore) ──► engine: SavedStateStore,
  (Solutions, Play restore, F)   (G)                                          MigrationChain, DigestBuilder
  RippleClockworkScene (D), HarmonicHelixScene (E): adopt PuzzleSaveParts / merge / PuzzleWatching
  VisualCoreTestSupport: SourcePrivacyAudit ◄── PrismSymphonyCoreTests (H)
```

**Restore:**

1. The store hands the payload to `MigrationChain`, which runs `PrismSymphonySave.migrateOneToTwo` for 1 → 2.
2. `PrismSymphonyExperienceCore.restore(payload:seed:)` calls `PrismSymphonySave.decodeReconciling`.
3. That decode uses `PuzzleSaveParts.object`, `PrismProgress.decode`, `PrismSymphonyPlay.restoreCheck`,
   `PuzzleSaveParts.screenKept` (with `PrismSolutions.verifies` and `reconcile`) and `PuzzleSaveParts.settings`.
4. The result is a core with an empty trace, ladder level 0, the saved aided flag, in play mode.

**Play:**

1. `apply(ExperienceAction)` maps the control id, checks the values are whole numbers, then checks the watching
   guard.
2. It calls `PrismSymphonyPlay.apply`.
3. On success, `ActionTrace.record` runs and the ladder resets after a turn, set, undo, redo or restart.
4. On a solving commit, `progress.recordSolve(id, unaided: !aided)` runs, and `KeptSolutions.merge` takes the trace's
   solution after its replay check.

## Package dependency graph (changes only)

- `PrismSymphonyScene` + `VisualCorePersistence`.
- `PrismSymphonyCoreTests` + `VisualCoreTestSupport`, `VisualCoreExperience`.
- `PrismSymphonySceneTests` + `VisualCorePersistence`.
- `VisualCoreExperienceTests` cover `PuzzleSaveParts`; `VisualCoreSimulationTests` cover `merge` and `PuzzleWatching`.

## Project structure and file ownership (one writer per file)

```text
Packages/VisualCore/Sources/VisualCoreExperience/PuzzleSaveParts.swift          (new, agent A)
Packages/VisualCore/Sources/VisualCoreSimulation/KeptSolutions.swift            (edit: merge, agent B)
Packages/VisualCore/Sources/VisualCoreSimulation/PuzzleWatching.swift           (new, agent B)
Packages/VisualCore/Tests/VisualCoreExperienceTests/PuzzleSavePartsTests.swift  (new, agent C)
Packages/VisualCore/Tests/VisualCoreSimulationTests/PuzzleWatchingTests.swift   (new, agent C; merge tests too)
Packages/ExperiencesRound03/RippleClockwork/Scene/RippleClockworkSave.swift     (edit, agent D)
Packages/ExperiencesRound03/RippleClockwork/Scene/RippleClockworkExperienceCore.swift (edit, agent D)
Packages/ExperiencesRound03/HarmonicHelix/Scene/HarmonicHelixSave.swift         (edit, agent E)
Packages/ExperiencesRound03/HarmonicHelix/Scene/HarmonicHelixExperienceCore.swift (edit, agent E)
Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonySolutions.swift     (new, agent F)
Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonyPlay.swift          (edit: restore, status text, agent F)
Packages/ExperiencesRound03/PrismSymphony/Scene/PrismSymphonySave.swift         (new, agent G)
Packages/ExperiencesRound03/PrismSymphony/Scene/PrismSymphonyExperienceCore.swift (new, agent G)
Packages/ExperiencesRound03/PrismSymphony/CoreTests/PrismSymphonySolutionsTests.swift (new, agent H)
Packages/ExperiencesRound03/PrismSymphony/CoreTests/PrismSymphonyPrivacyAuditTests.swift (new, agent H)
Packages/ExperiencesRound03/PrismSymphony/SceneTests/PrismSymphonySaveTests.swift (new, agent I)
Packages/ExperiencesRound03/PrismSymphony/SceneTests/PrismSymphonyExperienceCoreTests.swift (new, agent I)
Packages/ExperiencesRound03/PrismSymphony/SceneTests/Fixtures/save-fixtures.json (new, agent I)
Packages/ExperiencesRound03/PrismSymphony/ExperienceTests/PrismSymphonyPersistenceStillTests.swift (new, agent J)
docs/apps/prism-symphony/stills-persistence/<runtime>/                          (lead)
```

The lead owns:
- both `Package.swift` files;
- the API baseline;
- the package manifests of Helix and Ripple;
- docs, stills, pins and the ledger.

**Order:**
1. A and B write the shared sources while C drafts their tests in parallel.
2. The lead installs them and runs the shared host suites.
3. D and E (adoption) and F and G (Prism sources) work in parallel with H, I and J (Prism tests).
4. The lead installs, pins and runs.

## Fail-closed paths

- **Size and shape:**
  - more than 65,536 raw bytes → `tooLarge`, before parsing;
  - JSON that is not an object, extra or missing keys, or mistyped values → `damaged`;
  - a catalog failure → the engine's corrupt-save path (the shell offers Reset).
- **Play:** `PrismSymphonyPlay.restoreCheck` gives `invalidPlay` for an out-of-range value, a wrong fingerprint or an
  unparsable status, and `statusMismatch` when the status is not the commit status there. `init?(level:restoring:)`
  is nil unless the check is `valid`.
- **Kept solutions:** one that does not replay is dropped and counted (reconciling decode) or refused `badSolution`
  (strict decode).
- **Actions:**
  - a non-finite, fractional or too large value (|v| > 2³¹) → `r03-g03.not-whole`;
  - an undeclared control → the engine's refusal.
- **Watching and trace:**
  - `SolutionWatch` past its end → nil (`r03-g03.watch-end`);
  - `ActionTrace` returns nil when its moves do not account for the state's moves spent (a play restored from a
    save).

## Numeric stability

The save and the digest hold integers, booleans and fixed strings only, never floating point. Action values are
converted from the engine's `Double` only after the whole-number check: finite, |v| ≤ 2³¹ and `v == v.rounded()`.

## Compile and test plan

1. **Shared:**
   - `swift test --package-path Packages/VisualCore --filter 'PuzzleSavePartsTests|PuzzleWatchingTests|
     KeptSolutionsTests'`;
   - `check_public_api.py --update`, then `check_public_api.py`, then `check_documented_api.py --sources
     Packages/VisualCore/Sources`.
2. **Adoption:**
   - `swift test --package-path Packages/ExperiencesRound03 --filter 'RippleClockwork|HarmonicHelix'`: save fixtures,
     digests and codes unchanged;
   - `check_package_manifest.py --experience r03-g01.harmonic-helix --write` and `--experience
     r03-g02.ripple-clockwork --write`.
3. **Prism host:** `swift test --package-path Packages/ExperiencesRound03 --filter
   'PrismSymphony(Solutions|PrivacyAudit|Save|ExperienceCore)Tests'`; pin the save digests after two agreeing runs.
4. **Simulators:**
   - the Prism suites plus `PrismSymphonyPersistenceStillTests` on sim-27.2 and sim-26.5, with
     `TEST_RUNNER_VC_WRITE_STILLS` in the environment;
   - `compare_stills.py --dir docs/apps/prism-symphony/stills-persistence`.
5. **Closing:**
   - ci-local and vc-host;
   - the reference regression in two chunks;
   - the script tests alone;
   - docs;
   - the catalog check last.

There is no XcodeGen change: the app does not link Prism Symphony until X-R03-G03.
- **Simulator matrix:** sim-27.2 (interface evidence) and sim-26.5.
- **Device automation:** prepared, and disabled until ImplementationLock-100 (the device-tagged tasks only).

## Context lifecycle and CPU/renderer isolation

The experience core is pure: it lives in the Scene target and uses no GL. The persistence still test builds its own
GL host per test, renders through the R03-G03-05 lit drawing, reads back and destroys the host (checked for leaked GPU
objects). The core never touches a context. Truth (play, progress, kept solutions) never depends on the renderer.

## Pre-mortem: Chromatic logic visual complexity

**Failure imagined:** the restored mid-level still of ps-081 differs from the frame before saving.

**Likely causes:**
- The frame reads presentation state that is not saved: the camera, the selection highlight, the hint level, the
  voice-wave beat or the clue switch.
- The restored indices are in a different order from the prisms, which turns the wrong glass polygon and shifts the
  hue of every voice through it.

**Prevention:**
- Both frames are rendered from the play's settings only: a fixed tier, a fixed framing camera, beat 0, no highlight,
  clues off.
- The save writes indices in prism order.
- The test compares the play fingerprints before rendering, so a pixel difference points at the renderer, not the
  save.

**Second risk:** the chord rings glow only while they sound, so a single wrong setting can light or darken a whole
ring. The equal-fingerprint check catches this before the pixels are compared.

## Complexity tracking

None.
