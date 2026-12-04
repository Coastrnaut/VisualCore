# Implementation Plan: R03-G04-08 — Harmonic Archipelago: Persistence, privacy and offline paid completion

**Branch**: `r03-g04-08-persistence-privacy-and-offline-pai` (spec directory only; work on `main`) | **Date**:
2026-12-04 | **Spec**: [spec.md](spec.md)

## Summary

This feature gives Harmonic Archipelago its experience core: the value that the shared engine drives, digests, saves
and restores. It is the fourth game to get one, so the plan starts from what the first three would otherwise share by
copy. The work has four parts.

**Reused unchanged (R03-G02-08 and R03-G03-08 shared pieces).**
- `TraceableAction`, `ActionTrace`, `KeptSolution`, `KeptSolutions` (64-action bound, `merge(_:into:)`),
  `SolutionWatch` and `PuzzleWatching`.
- `StrictJSON`, `PuzzleCodePrefix`, `PuzzleSaveRefusal`, `PuzzleRuleCode`, `GuideSettings.jsonObject`.
- `PuzzleSaveParts` (object, kept list and entries, screening, integers, action text, settings) and
  `DigestBuilder.addKept`.
- `SourcePrivacyAudit` in test support; `HintLadder`; `LevelProgress` (here `ArchipelagoProgress`).

**Lifted into VisualCore (owner ruling of 2026-12-03, research D1, additions only).** The parts that Ripple Clockwork
and Prism Symphony both hold as identical private copies, and that Archipelago would copy a third time:
- `PuzzleSaveParts` (edit) gains the progress object, the checked progress value and the kept entry's structural
  check, generic over `LevelProgress<Rules>`.
- `PuzzleCoreParts.swift` (new, VisualCoreExperience): the whole-number check (|v| ≤ 2³¹), the rule refusal, the
  outcome codes, the shared tail of the control list (`play.*`, `level.open`, `hint.next`, `watch.*`, `settings.*`)
  and the guide-setting update.

**Adoption by the other games.** Prism Symphony and Ripple Clockwork adopt every lifted piece; Harmonic Helix adopts
the pieces whose behaviour is identical (the progress object, the rule refusal, the outcome codes, the control tail
without `hint.next`, the guide-setting update), and keeps its own whole-number check and progress value (research D1).
Each game's save bytes, digests, refusal codes, control lists and tests stay unchanged.

**Harmonic Archipelago.**
- Core:
  - `HarmonicArchipelagoSolutions.swift`: the action's trace kind, the typealiases and the replay check.
  - `HarmonicArchipelagoPlay.swift` gains the checked restore `init?(level:restoring:)`, `restoreCheck` and the exact
    parser `ArchipelagoStatus(canonicalText:)`.
- Scene:
  - `HarmonicArchipelagoSave.swift`: schema 2 and the migration 1 → 2.
  - `HarmonicArchipelagoExperienceCore.swift`: the 15 controls, the digest `r03-g04.harmonic-archipelago.v2`, the
    core-owned hint ladder and aided flag, watching and the outcome.
- Host and simulator tests, and the persistence stills.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency). No GLSL change.
- **Dependencies:**
  - `HarmonicArchipelagoScene` gains `VisualCorePersistence` (`MigrationChain`, `StrictJSON`); it already has
    VisualCoreExperience, VisualCoreSimulation and VisualCoreDiagnostics.
  - `HarmonicArchipelagoCoreTests` gain `VisualCoreTestSupport` (the shared audit) and `VisualCoreExperience`.
  - `HarmonicArchipelagoSceneTests` gain `VisualCorePersistence`.
  - `HarmonicArchipelagoCore` already has VisualCoreSimulation.
- **Storage:** the shared `SavedStateStore` through the engine; the game writes only its payload.
- **Testing:** Swift Testing on the host (`swift test`), and on sim-27.2 / sim-26.5 through
  `scripts/xcodebuild_package.py`. `ExperienceConformance.run` covers the shared checks.
- **Target platform:** iOS 26+ (app); macOS 15 host tests.
- **Performance goals:** save plus restore of the largest save under 1 s on the host (measured, not asserted on CI).
- **Constraints:** payload ≤ 64 KiB (largest computed: about 45 KB, research D10); kept solution ≤ 64 actions; no
  clock, random source or network.
- **Scale:** 100 levels; at most 100 kept solutions of at most 15 honest actions each (budgets 5 … 14, 769 in all).
- **Memory budget:** the core holds one catalog (shared, cached per process), one play, one trace, at most 100 kept
  solutions (≤ 6,400 actions) and one watching copy: well under 1 MiB.

## Constitution Check

| Principle | Status |
|---|---|
| One app, registered experiences (I) | Pass: no target; registration belongs to X-R03-G04. |
| Launch scope, no placeholders (II) | Pass: real rules, the real catalog, real renderer stills. |
| Money: one non-consumable, no ads (III) | Pass: the game never asks the store; the audit forbids store and ad APIs. |
| Visuals are code (IV) | Pass: stills come from the GL renderer of R03-G04-05. |
| Implementation before devices (V) | Pass: device items are tagged for after ImplementationLock-100. |
| Evidence (IX) | Pass: run-check attestations only. |
| Reuse (XIII, owner ruling 2026-12-03) | Pass: shared pieces reused; the copies Ripple and Prism share are lifted. |

The lift adds shared sources but changes no existing shared behaviour, so no ADR is needed: under constitution XIII
an ADR is for changing a shared piece's behaviour. Post-design re-check: pass.

## Architecture and call flow

```text
     VisualCoreSimulation                       VisualCoreExperience
  KeptSolutions, PuzzleWatching, LevelProgress  PuzzleSaveForm, PuzzleSaveParts (+ progress, kept check: A),
          │                                     PuzzleCoreParts (new: A), GuideSettings form
          ▼                                                   ▼
  HarmonicArchipelagoCore ────────► HarmonicArchipelagoScene (Save, ExperienceCore) ──► engine: SavedStateStore,
  (Solutions, Play restore: E)       (F)                                               MigrationChain, DigestBuilder
  PrismSymphonyScene, RippleClockworkScene (C), HarmonicHelixScene (D): adopt the lifted parts
  VisualCoreTestSupport: SourcePrivacyAudit ◄── HarmonicArchipelagoCoreTests (G)
```

**Restore:**

1. The store hands the payload to `MigrationChain`, which runs `HarmonicArchipelagoSave.migrateOneToTwo` for 1 → 2.
2. `HarmonicArchipelagoExperienceCore.restore(payload:seed:)` calls `HarmonicArchipelagoSave.decodeReconciling`.
3. That decode uses `PuzzleSaveParts.object`, `PuzzleSaveParts.progressValue`, `HarmonicArchipelagoPlay.restoreCheck`,
   `PuzzleSaveParts.keptEntries`, `PuzzleSaveParts.screenKept` (with `PuzzleSaveParts.keptIsValid`,
   `ArchipelagoSolutions.verifies` and `reconcile`) and `PuzzleSaveParts.settings`.
4. The result is a core with an empty trace, ladder level 0, the saved aided flag, in play mode.

**Play:**

1. `apply(ExperienceAction)` validates against the declared controls, converts values with `PuzzleCoreParts.whole`,
   then checks the watching guard.
2. It calls `HarmonicArchipelagoPlay.apply`.
3. On success, `ActionTrace.record` runs and the ladder resets after a tune, set, undo, redo or restart.
4. On a solving commit, `progress.recordSolve(id, unaided: !aided)` runs, and `KeptSolutions.merge` takes the trace's
   solution after its replay check.

## Package dependency graph (changes only)

- `HarmonicArchipelagoScene` + `VisualCorePersistence`.
- `HarmonicArchipelagoCoreTests` + `VisualCoreTestSupport`, `VisualCoreExperience`.
- `HarmonicArchipelagoSceneTests` + `VisualCorePersistence`.
- `VisualCoreExperienceTests` cover the `PuzzleSaveParts` additions and `PuzzleCoreParts`.

## Project structure and file ownership (one writer per file)

```text
Packages/VisualCore/Sources/VisualCoreExperience/PuzzleSaveParts.swift          (edit: progress, kept check, agent A)
Packages/VisualCore/Sources/VisualCoreExperience/PuzzleCoreParts.swift          (new, agent A)
Packages/VisualCore/Tests/VisualCoreExperienceTests/PuzzleCorePartsTests.swift  (new, agent B; progress tests too)
Packages/ExperiencesRound03/PrismSymphony/Scene/PrismSymphonySave.swift         (edit, agent C)
Packages/ExperiencesRound03/PrismSymphony/Scene/PrismSymphonyExperienceCore.swift (edit, agent C)
Packages/ExperiencesRound03/RippleClockwork/Scene/RippleClockworkSave.swift     (edit, agent C)
Packages/ExperiencesRound03/RippleClockwork/Scene/RippleClockworkExperienceCore.swift (edit, agent C)
Packages/ExperiencesRound03/HarmonicHelix/Scene/HarmonicHelixSave.swift         (edit, agent D)
Packages/ExperiencesRound03/HarmonicHelix/Scene/HarmonicHelixExperienceCore.swift (edit, agent D)
Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoSolutions.swift (new, agent E)
Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoPlay.swift (edit: restore, status parser, E)
Packages/ExperiencesRound03/HarmonicArchipelago/Scene/HarmonicArchipelagoSave.swift (new, agent F)
Packages/ExperiencesRound03/HarmonicArchipelago/Scene/HarmonicArchipelagoExperienceCore.swift (new, agent F)
Packages/ExperiencesRound03/HarmonicArchipelago/CoreTests/HarmonicArchipelagoSolutionsTests.swift (new, agent G)
Packages/ExperiencesRound03/HarmonicArchipelago/CoreTests/HarmonicArchipelagoPrivacyAuditTests.swift (new, agent G)
Packages/ExperiencesRound03/HarmonicArchipelago/SceneTests/HarmonicArchipelagoSaveTests.swift (new, agent H)
Packages/ExperiencesRound03/HarmonicArchipelago/SceneTests/HarmonicArchipelagoExperienceCoreTests.swift (new, H)
Packages/ExperiencesRound03/HarmonicArchipelago/SceneTests/Fixtures/save-fixtures.json (new, agent H)
Packages/ExperiencesRound03/HarmonicArchipelago/ExperienceTests/HarmonicArchipelagoPersistenceStillTests.swift (new, I)
docs/apps/harmonic-archipelago/stills-persistence/<runtime>/                    (lead)
```

The lead owns:
- `Packages/ExperiencesRound03/Package.swift`;
- the API baseline;
- the package manifests of Helix, Ripple and Prism;
- docs, stills, pins and the ledger.

**Order:**
1. A writes the shared sources while B drafts their tests in parallel.
2. The lead installs them and runs the shared host suites.
3. C and D (adoption) and E and F (Archipelago sources) work in parallel with G, H and I (Archipelago tests).
4. The lead installs, pins and runs.

## Fail-closed paths

- **Size and shape:**
  - more than 65,536 raw bytes → `tooLarge`, before parsing;
  - JSON that is not an object, extra or missing keys, or mistyped values → `damaged`;
  - a catalog failure → the engine's corrupt-save path (the shell offers Reset).
- **Play:** `HarmonicArchipelagoPlay.restoreCheck` gives `invalidPlay` for a wrong count of modes or steps, an index
  or step out of its island's range, moves spent outside 0 … budget, a negative last tick or an unparsable status, and
  `statusMismatch` when the status is not the commit status there. `init?(level:restoring:)` is nil unless the check
  is `valid`.
- **Kept solutions:** one that does not replay is dropped and counted (reconciling decode) or refused `badSolution`
  (strict decode).
- **Actions:**
  - a non-finite, fractional or too large value (|v| > 2³¹) → `r03-g04.not-whole`;
  - an undeclared control or a value outside its declared range → the engine's refusal.
- **Watching and trace:**
  - `SolutionWatch` past its end → nil (`r03-g04.watch-end`);
  - `ActionTrace` returns nil when its moves do not account for the state's moves spent (a play restored from a
    save).

## Numeric stability

The save and the digest hold integers, booleans and fixed strings only, never floating point. Action values are
converted from the engine's `Double` only after the whole-number check: finite, |v| ≤ 2³¹ and `v == v.rounded()`.
The play's own amplitudes and phases (Q16 integers) are not saved: the level id names them.

## Compile and test plan

1. **Shared:**
   - `swift test --package-path Packages/VisualCore --filter 'PuzzleCorePartsTests|PuzzleSavePartsTests'`;
   - `check_public_api.py --update`, then `check_public_api.py`, then `check_documented_api.py --sources
     Packages/VisualCore/Sources`.
2. **Adoption:**
   - `swift test --package-path Packages/ExperiencesRound03 --filter 'PrismSymphony|RippleClockwork|HarmonicHelix'`:
     save fixtures, digests, codes and control lists unchanged;
   - `check_package_manifest.py --experience <id> --write` for the three games.
3. **Archipelago host:** `swift test --package-path Packages/ExperiencesRound03 --filter
   'HarmonicArchipelago(Solutions|PrivacyAudit|Play|Save|ExperienceCore)Tests'`; pin the save digests after two
   agreeing runs.
4. **Simulators:**
   - the Archipelago suites plus `HarmonicArchipelagoPersistenceStillTests` on sim-27.2 and sim-26.5, with
     `TEST_RUNNER_VC_WRITE_STILLS` in the environment;
   - `compare_stills.py --dir docs/apps/harmonic-archipelago/stills-persistence`.
5. **Closing:**
   - ci-local and vc-host;
   - the reference regression in two chunks;
   - the script tests alone;
   - docs;
   - the catalog check last.

There is no XcodeGen change: the app does not link Harmonic Archipelago until X-R03-G04.
- **Simulator matrix:** sim-27.2 (interface evidence) and sim-26.5.
- **Device automation:** prepared, and disabled until ImplementationLock-100 (the device-tagged tasks only).
- **Deterministic fixture format:** `SceneTests/Fixtures/save-fixtures.json`, schema 1, with `saves` (name, the
  actions that build the core, the pinned digest and payload SHA-256), `migrations` (name, schema 1 progress object,
  expected level) and `malformed` (name, payload text or a recipe, expected refusal code), as Prism's.

## Context lifecycle and CPU/renderer isolation

The experience core is pure: it lives in the Scene target and uses no GL. The persistence still test builds its own
GL host per test, renders through the R03-G04-05 lit drawing, reads back and destroys the host (checked for leaked GPU
objects). The core never touches a context. Truth (play, progress, kept solutions) never depends on the renderer.

## Pre-mortem: Wave mathematics visual complexity

**Failure imagined:** the restored mid-level still of ha-081 differs from the frame before saving.

**Likely causes:**
- The frame reads presentation state that is not saved: the camera, the selection lift, the hint level, the
  membrane's travelling-wave tick or the clue switch.
- The restored `modes` and `steps` are swapped or out of island order, which changes a membrane's standing mode or
  phase; the sum u(t) = Σ A_i sin(ω_i t + φ_i) then moves every bridge sample through it, and a bridge that held may
  touch a volume.

**Prevention:**
- Both frames are rendered from the play's settings only: a fixed tier, the framing camera, membrane tick 0, no
  selection, clues off.
- The save writes `modes` and `steps` as two arrays in island order, the play's own split.
- The test compares the play fingerprints before rendering, so a pixel difference points at the renderer, not the
  save.

**Second risk:** a bridge's emissive glow follows its verdict, so one wrong phase step can darken a whole membrane.
The equal-fingerprint check catches this before the pixels are compared.

## Analysis amendments (2026-12-04)

- A1: SC-007 named ha-041 "with crossing bridges"; its bridges (0–1, 0–2, 2–3) teach clearance, so the spec now says
  "with three bridges and a clearance" (catalog checked, research §0).
- A2: T-011's state list now follows US1's independent test (a tuned phase, a set mode).
- A3: T-015 reads the six R03-G04-07 progress objects from the `migrations` section of `save-fixtures.json`; the
  scene test bundle cannot read the core test bundle's fixture.

## Implement amendments (2026-12-04)

- I1: Archipelago's status text needs the same canonical decimal parser as Prism's play; instead of a second copy it
  is lifted as `CurriculumText.canonicalInteger(_:)` into `VisualCoreSimulation`, and Prism's private function now
  forwards to it (owner reuse rule of 2026-12-03; Prism's tests unchanged, adopt-host exit 0).
- I2: the scene save tests' setting search names its helper `ArchipelagoSearchControl`; `ArchipelagoControl` is
  already the scene's public picking type.
- I3 (convergence round 1): the save flow and the experience-core session are lifted as `PuzzleSave<Game>` and
  `PuzzleSession<Game>` (VisualCoreExperience, over `PuzzleGame` and `PuzzleSessionGame`); Prism Symphony, Ripple
  Clockwork and Harmonic Archipelago become thin conformances with every save byte, digest and refusal code
  unchanged. Harmonic Helix keeps its own: its play object and digest have no aided flag and its progress is
  re-serialised with sorted keys only, so adoption would change its bytes and digests. Each game keeps its small
  catalog cache, because a generic type cannot hold a per-game stored static.

## Complexity tracking

None.
