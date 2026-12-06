# Implementation Plan: R03-G06-08 — Gradient Locksmith: Persistence, privacy and offline paid completion

**Branch**: `r03-g06-08-persistence-privacy-and-offline-pai` (spec directory only; work on `main`) | **Date**:
2026-12-06 | **Spec**: [spec.md](spec.md)

## Summary

This feature gives Gradient Locksmith its experience core: the value that the shared engine drives, digests, saves and
restores. It is the sixth round-three game to get one and the fifth on `PuzzleSession`, so the plan starts from the
thin form Color Alchemy Spires reached at R03-G05-08 and from the round-three copy check of the five earlier games'
`Save`, `ExperienceCore`, `Solutions` and play-restore code (research D1).

**Reused unchanged.** The whole puzzle family: `PuzzleSave<Game>` and `PuzzleSession<Game>` over `PuzzleGame` and
`PuzzleSessionGame`, `PuzzleExperienceCore`, `PuzzleSaveParts`, `PuzzleCoreParts`, `PuzzleSaveRefusal` and its
`check(_:)`, `PuzzleRuleCode`, `KeptSolution`, `KeptSolutions` (with `verifies` and `reconcile`), `ActionTrace`,
`PuzzleWatching`, `SolutionWatch`, `StrictJSON`, `PlayRestoreCheck`, `GuideSettings.jsonObject`, `HintLadder`,
`LevelProgress` (here `LockProgress`), `DriveTree` (`root(of:)`, `sign(of:)`) and `SourcePrivacyAudit` in test
support.

**Lifted into VisualCore (owner ruling of 2026-12-03, research D1, an addition only).**
- **L1** `BundledCatalogCache<Catalog, Failure>` (VisualCoreSimulation): the once-per-process load of a bundled
  catalog that keeps its typed failure, and the level lookup by id over the catalog's entries. Harmonic Helix, Ripple
  Clockwork, Prism Symphony, Harmonic Archipelago and Color Alchemy Spires each hold the same body in their
  `<Game>CatalogCache`; Gradient Locksmith would be the sixth copy.

**Adoption.** The five earlier games' catalog caches keep their names and members (`catalog()`, `level(_:in:)`,
`id(number:)` where they have it) and delegate their bodies to L1; no save byte, digest, refusal code, control list,
public name or test changes.

**Gradient Locksmith.**
- Core: `GradientLocksmithSolutions.swift` (trace kinds, renumbering, typealiases, replay through `KeptSolutions`) and,
  in `GradientLocksmithPlay.swift`, `restoreCheck(level:state:)` (offset range, fixed and geared wheels by the drive
  tree, moves, tick, status), `init?(level:restoring:)` and `LockStatus(canonicalText:)`.
- Scene: `GradientLocksmithSave.swift` (codes, the catalog cache on L1, `GradientLocksmithGame`, the save typealias)
  and `GradientLocksmithExperienceCore.swift` (12 controls, the digest domain, a `PuzzleExperienceCore`).
- Host and simulator tests, the save fixtures and the persistence stills.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency, typed throws). No GLSL change.
- **Dependencies:**
  - `GradientLocksmithScene` gains `VisualCorePersistence`; it already has VisualCoreExperience,
    VisualCoreSimulation and VisualCoreDiagnostics (R03-G06-07).
  - `GradientLocksmithCore` already has `VisualCoreSimulation` (`KeptSolutions`, `PlayRestoreCheck`, `DriveTree` via
    VisualCoreMath).
  - `GradientLocksmithCoreTests` gain `VisualCoreTestSupport` (the shared audit) and `VisualCoreExperience` (the
    restore verdict's refusal); `GradientLocksmithSceneTests` gain `VisualCorePersistence` (they already link
    `VisualCoreExperience` since R03-G06-07).
- **Storage:** the shared `SavedStateStore` through the engine; the game writes only its payload.
- **Testing:** Swift Testing on the host (`swift test`), and on sim-27.2 / sim-26.5 through
  `scripts/xcodebuild_package.py`. `ExperienceConformance.run` covers the shared checks.
- **Target platform:** iOS 26+ (app); macOS 15 host tests.
- **Performance goals:** save plus restore of the largest save under 1 s on the host (measured, not asserted on CI).
- **Constraints:** payload ≤ 64 KiB (largest estimated near 59 KB, research D8: the test measures it exactly); kept
  solution ≤ 64 actions; no clock, random source or network.
- **Scale:** 100 levels; at most 100 kept solutions of at most 15 honest actions each (budgets 5 … 14, 740 in all).
- **Memory budget:** one catalog (cached per process), one play, one trace, at most 100 kept solutions (≤ 6,400
  actions) and one watching copy: well under 1 MiB.

## Constitution Check

| Principle | Status |
|---|---|
| One app, registered experiences (I) | Pass: no target; registration belongs to X-R03-G06. |
| Launch scope, no placeholders (II) | Pass: real rules, the real catalog, real renderer stills. |
| Money: one non-consumable, no ads (III) | Pass: the game never asks the store; the audit forbids store and ad APIs. |
| Visuals are code (IV) | Pass: stills come from the GL renderer of R03-G06-05. |
| Implementation before devices (V) | Pass: device items are tagged for after ImplementationLock-100. |
| Evidence (IX) | Pass: run-check attestations only. |
| Reuse (XIII, owner ruling 2026-12-03) | Pass: the family is reused; the five catalog-cache copies are lifted. |

L1 adds a shared source and moves identical code behind it; no shared behaviour changes, so no ADR is needed
(constitution XIII asks for one only when a shared piece's behaviour changes). Post-design re-check: pass.

## Architecture and call flow

```text
     VisualCoreSimulation                               VisualCoreExperience
  BundledCatalogCache (new: A), KeptSolutions,      PuzzleSave, PuzzleSession, PuzzleCoreParts,
  PlayRestoreCheck, PuzzleWatching                  PuzzleExperienceCore, PuzzleSaveRefusal.check
          │                                                       │
          ▼                                                       ▼
  GradientLocksmithCore ──────────► GradientLocksmithScene (Save, ExperienceCore: F) ──► engine: SavedStateStore,
  (Solutions, Play restore: E)                                                          MigrationChain, Digest
  HarmonicHelix, RippleClockwork, PrismSymphony (C); HarmonicArchipelago, ColorAlchemySpires (D): Save caches on L1
  VisualCoreTestSupport: SourcePrivacyAudit ◄── GradientLocksmithCoreTests (G)
```

**Restore:** the store hands the payload to `MigrationChain` (1 → 2 by `PuzzleSave.migrateOneToTwo`); the defaulted
`restore(payload:seed:)` calls `PuzzleSession.restore`, which calls `GradientLocksmithSave.decodeReconciling`; that
uses `GradientLocksmithGame.state(from:level:)` (offset and status parsing, then `restoreCheck` and
`PuzzleSaveRefusal.check`) and `LockSolutions.reconcile`. The result is a core with an empty trace, ladder level 0,
the saved aided flag, in play mode; the presentation (selection, pending turn, camera) starts fresh (clarification
2026-12-06 Q2).

**Play:** the defaulted `apply` calls `PuzzleSession.apply(_:controls:playAction:)`: declared controls, whole
numbers, the watching guard, then `GradientLocksmithGame.perform` (the play's `apply`), the trace, the ladder reset,
and on a solving commit `recordSolve(id, unaided: !aided)` and `KeptSolutions.merge`.

## Package dependency graph (changes only)

- `GradientLocksmithScene` + `VisualCorePersistence`.
- `GradientLocksmithCoreTests` + `VisualCoreTestSupport`, `VisualCoreExperience`.
- `GradientLocksmithSceneTests` + `VisualCorePersistence`.
- `VisualCoreSimulationTests` covers L1.

## Project structure and file ownership (one writer per file)

```text
Packages/VisualCore/Sources/VisualCoreSimulation/BundledCatalogCache.swift            (new, agent A)
Packages/VisualCore/Tests/VisualCoreSimulationTests/BundledCatalogCacheTests.swift    (new, agent B)
Packages/ExperiencesRound03/HarmonicHelix/Scene/HarmonicHelixSave.swift               (edit: cache on L1, agent C)
Packages/ExperiencesRound03/RippleClockwork/Scene/RippleClockworkSave.swift           (edit: cache on L1, agent C)
Packages/ExperiencesRound03/PrismSymphony/Scene/PrismSymphonySave.swift               (edit: cache on L1, agent C)
Packages/ExperiencesRound03/HarmonicArchipelago/Scene/HarmonicArchipelagoSave.swift   (edit: cache on L1, agent D)
Packages/ExperiencesRound03/ColorAlchemySpires/Scene/ColorAlchemySpiresSave.swift     (edit: cache on L1, agent D)
Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithSolutions.swift   (new, agent E)
Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithPlay.swift        (edit: restore, parser, E)
Packages/ExperiencesRound03/GradientLocksmith/Scene/GradientLocksmithSave.swift       (new, agent F)
Packages/ExperiencesRound03/GradientLocksmith/Scene/GradientLocksmithExperienceCore.swift (new, agent F)
Packages/ExperiencesRound03/GradientLocksmith/CoreTests/GradientLocksmithSolutionsTests.swift (new, agent G)
Packages/ExperiencesRound03/GradientLocksmith/CoreTests/GradientLocksmithPlayRestoreTests.swift (new, agent G)
Packages/ExperiencesRound03/GradientLocksmith/CoreTests/GradientLocksmithPrivacyAuditTests.swift (new, agent G)
Packages/ExperiencesRound03/GradientLocksmith/SceneTests/GradientLocksmithSaveTests.swift (new, agent H)
Packages/ExperiencesRound03/GradientLocksmith/SceneTests/GradientLocksmithExperienceCoreTests.swift (new, H)
Packages/ExperiencesRound03/GradientLocksmith/SceneTests/Fixtures/save-fixtures.json   (new, agent H)
Packages/ExperiencesRound03/GradientLocksmith/ExperienceTests/GradientLocksmithPersistenceStillTests.swift (new, I)
docs/apps/gradient-locksmith/stills-persistence/<runtime>/                             (lead)
```

The lead owns `Packages/ExperiencesRound03/Package.swift`, the API baseline, the package manifests of the adopting
games, docs, stills, pins and the ledger.

**Order:**
1. A writes L1 while B drafts its tests; the lead installs them and runs the shared host suite.
2. C and D (adoption) and E and F (Locksmith sources) work in parallel with G, H and I (Locksmith tests).
3. The lead installs, runs the adopters' unchanged suites, pins the Locksmith digests after two agreeing runs, then
   runs the simulators.

## Fail-closed paths

- **Size and shape:** more than 65,536 raw bytes → `tooLarge`, before parsing; JSON that is not an object, extra or
  missing keys, or mistyped values (offsets that are not an array of integers) → `damaged`; a catalog failure → the
  engine's corrupt-save path (the shell offers Reset).
- **Play:** `GradientLocksmithPlay.restoreCheck` gives `invalidPlay` for a level fingerprint that differs, an offset
  count other than the wheel count, an offset outside 0 … S − 1, a fixed wheel away from its start, a geared wheel out
  of step with its chain root (research D3), moves outside 0 … budget, a negative tick or an unparsable status; and
  `statusMismatch` when the status is neither `playing` nor the commit status there. `init?(level:restoring:)` is nil
  unless `valid`.
- **Kept solutions:** one that does not replay is dropped and counted (reconciling decode) or refused `badSolution`
  (strict decode).
- **Actions:** a non-finite, fractional or too large value → `r03-g06.not-whole`; an undeclared control or a value
  outside its declared range → the engine's refusal; a wheel the level lacks or one that cannot turn → the play's own
  refusal (`r03-g06.unknownControl`, `r03-g06.fixedWheel`, `r03-g06.gearedWheel`, `r03-g06.badDirection`).
- **Watching and trace:** past the end → `r03-g06.watch-end`; `ActionTrace` returns nil when its moves do not account
  for the state's moves spent (a play restored from a save), so a solve right after a restore keeps no solution until
  a new trace exists.

## Numeric stability

The save and the digest hold integers, booleans and fixed strings only, never floating point. Action values are
converted from the engine's `Double` only after the shared whole-number check (finite, |v| ≤ 2³¹, integral). Offsets
are stored reduced into 0 … S − 1; the geared check reduces with a non-negative modulo (`((x % S) + S) % S`), so a
negative difference cannot produce a negative residue. The save stores offsets, never hues: the hue a spoke shows is
derived as the wheel's hue at sector (spoke − offset) mod S, so no Z₁₂ arithmetic is stored.

## Compile and test plan

1. **Shared:** `swift test --package-path Packages/VisualCore --filter 'BundledCatalogCacheTests'`;
   `check_public_api.py --update`, then `check_public_api.py`, then `check_documented_api.py --sources
   Packages/VisualCore/Sources`.
2. **Adoption:** `swift test --package-path Packages/ExperiencesRound03 --filter
   'HarmonicHelix|RippleClockwork|PrismSymphony|HarmonicArchipelago|ColorAlchemySpires'` in chunks (fixtures,
   digests, codes and control lists unchanged); `check_package_manifest.py --experience <id> --write` for each
   adopting game that has a manifest.
3. **Locksmith host:** `swift test --package-path Packages/ExperiencesRound03 --filter
   'GradientLocksmith(Solutions|PlayRestore|PrivacyAudit|Play|Save|ExperienceCore)Tests'`; pin the save digests after
   two agreeing runs.
4. **Simulators:** the Locksmith suites plus `GradientLocksmithPersistenceStillTests` on sim-27.2 and sim-26.5 with
   `TEST_RUNNER_VC_WRITE_STILLS` in the environment; `compare_stills.py --dir
   docs/apps/gradient-locksmith/stills-persistence`.
5. **Closing:** ci-local and vc-host; the reference regression in two chunks; the script tests alone; docs; the
   catalog check last.

There is no XcodeGen change: the app does not link Gradient Locksmith until X-R03-G06.
- **Simulator matrix:** sim-27.2 (interface evidence) and sim-26.5.
- **Device automation:** prepared, and disabled until ImplementationLock-100 (the device-tagged tasks only).
- **Deterministic fixture format:** `SceneTests/Fixtures/save-fixtures.json`, schema 1, with `saves` (name, the
  actions that build the core, the pinned digest and payload SHA-256), `migrations` (name, schema 1 progress object,
  expected level) and `malformed` (name, payload text or a recipe, expected refusal code), as Spires'.

## Context lifecycle and CPU/renderer isolation

The experience core is pure: it lives in the Scene target and uses no GL. The persistence still test builds its own
GL host per test, renders through the R03-G06-05 lit drawing, reads back and destroys the host (checked for leaked GPU
objects). Truth (play, progress, kept solutions) never depends on the renderer.

## Pre-mortem: Chromatic logic visual complexity

**Failure imagined:** the restored gl-081 still differs from the frame before saving.

**Likely causes:**
- The frame reads presentation state that is not saved: the camera orbit, a pending drag preview, the selection
  highlight, the celebration factor, the beat or the clue switch.
- A geared wheel is restored from its own stored offset while the drawing derives it from the driver (or the other
  way round): on gl-081 wheels 2 and 5 are geared, so one step of disagreement rotates a whole ring of hue blocks and
  every pin on its two seams changes from lit to dim.
- An offset stored unreduced (S or −1) draws the same ring but fingerprints differently, so the digests disagree while
  the pixels agree, hiding a save bug behind a passing still.

**Prevention:**
- Both frames are rendered from the play's state only: the highest tier, the authored first view, beat 0, no
  selection or preview, celebration 0, clues off.
- The save stores every wheel's offset, reduced; the restore check proves each geared offset equals the one its root
  implies, so stored and derived offsets cannot disagree.
- The test compares the play fingerprints (which cover the offsets in wheel order and the status) before rendering,
  so a pixel difference points at the renderer, not the save.

**Second risk:** neighbouring hue steps are 30° apart on the wheel, so a ring one sector off shows a subtle shift
rather than an obvious one; the byte-for-byte still comparison and the equal fingerprints catch it where the eye
would not.

## Analysis amendments (2026-12-06)

- F1 (analysis): `GradientLocksmithSceneTests` already links `VisualCoreExperience` (R03-G06-07); the plan and T-002
  now add only `VisualCorePersistence` to it.
- U1 (analysis): the adopters get host evidence only (T-008: their suites with every pinned save digest, fixture,
  code and control list, plus the package manifest check). L1 changes only the body of an internal Scene enum that no
  presenter or shader reads, so a simulator pass would test nothing the host suites do not; the X gates' follow-through
  runs cover the app.
- Verified unchanged (read in code): `GradientLocksmithPlay.committedStatus` is public and static;
  `GradientLocksmithLevel.drives` and `sectors` are public; `DriveTree.root(of:)` and `sign(of:)` are public, the sign
  relative to the root; a fixed wheel never drives (GradientLocksmithLevel.swift header), so every chain root is free;
  `PuzzleSession` sets the aided flag when the ladder reaches its top (three `hint.next`); `PuzzleSaveParts.integers`
  and `CurriculumText.canonicalInteger` exist.
- Stale assumption to verify at T-020: a `static func commit(tick:)` beside the enum case `commit(control:tick:)`
  compiles (different argument labels). If the compiler refuses it, the case keeps its name and the requirement is
  met by an extension in the test-free Solutions file with the same behaviour; the stored JSON does not change.
- Identity: the unique mechanic of this feature is the drive-tree reachability check of a restored lock (research D3);
  the shader signature is unchanged (no GLSL change, the R03-G06-05/07 lit programs draw the stills).

## Implementation amendments (2026-12-06)

- I1 (implement, agent F): the control list has 12 ids, not 13: `lock.turn` plus the shared 11-control tail of
  `PuzzleCoreParts.tailControls` (Spires has 13 because it has two game controls). Research D6 always listed 12; the
  count in research D6, this plan, the contract and T-013 is corrected.
- I2 (implement, agent F): the 1 → 2 migration needs no game code: `PuzzleSave.migrateOneToTwo` already falls back to
  `LevelProgress<LockLevelRules>.id(of: 1)` ("gl-001"); T-016 is met by the shared step, proven by T-015's tests.

## Complexity tracking

None.
