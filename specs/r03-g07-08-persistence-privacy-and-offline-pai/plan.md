# Implementation Plan: R03-G07-08 — Bessel Fountain: Persistence, privacy and offline paid completion

**Branch**: `r03-g07-08-persistence-privacy-and-offline-pai` (spec directory only; work on `main`) | **Date**:
2026-12-06 | **Spec**: [spec.md](spec.md)

## Summary

This feature gives Bessel Fountain its experience core: the value that the shared engine drives, digests, saves and
restores. It is the seventh round-three game to get one and the sixth on `PuzzleSession`, so the plan starts from the
thin form Gradient Locksmith reached at R03-G06-08 and from the round-three copy check of the six earlier games'
`Save`, `ExperienceCore`, `Solutions` and play-restore code (research D1).

**Reused unchanged.** The whole puzzle family: `PuzzleSave<Game>` and `PuzzleSession<Game>` over `PuzzleGame` and
`PuzzleSessionGame`, `PuzzleExperienceCore`, `PuzzleSaveParts`, `PuzzleCoreParts`, `PuzzleSaveRefusal` and its
`check(_:)`, `PuzzleRuleCode`, `KeptSolution`, `KeptSolutions` (with `verifies` and `reconcile`), `ActionTrace`,
`PuzzleWatching`, `SolutionWatch`, `StrictJSON`, `PlayRestoreCheck`, `BundledCatalogCache`,
`GuideSettings.jsonObject`, `HintLadder`, `LevelProgress` (here `FountainProgress`) and `SourcePrivacyAudit` in test
support.

**Changed in VisualCore (spec Session Q5, research D1, an extension only).**
- **L1** the per-game save limit: `PuzzleGame.maxSaveBytes` (a requirement with a protocol-extension default of
  65,536), and `PuzzleSave.maxBytes` returns it. A Bessel Fountain step carries its dial, so the largest honest save
  (about 73 KB, research D8) is above the shared 65,536; Fountain declares 131,072. The six earlier games declare
  nothing: no byte, digest, code, boundary or test of theirs changes.

**Copy check (research D1).** The remaining exact-text clones across the six earlier games are the
`PuzzleSessionGame` forwarding members, the `TraceableAction` header and the `verifies` closures, each bound to the
game's own status and action enums; a shared form needs a per-game conformance of the same size. They stay per game,
as decided at R03-G06-08. No other lift.

**Bessel Fountain.**
- Core: `BesselFountainSolutions.swift` (trace kinds, renumbering, typealiases, replay through `KeptSolutions`) and,
  in `BesselFountainPlay.swift`, `restoreCheck(level:state:)` (the setting check of research D3, moves, tick,
  status), `init?(level:restoring:)` and `FountainStatus(canonicalText:)`.
- Scene: `BesselFountainSave.swift` (codes, the catalog cache on `BundledCatalogCache`, `BesselFountainGame` with
  `maxSaveBytes` 131,072, the save typealias) and `BesselFountainExperienceCore.swift` (12 controls, the digest
  domain, a `PuzzleExperienceCore`).
- Host and simulator tests, the save fixtures and the persistence stills.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency, typed throws). No GLSL change.
- **Dependencies:**
  - `BesselFountainScene` gains `VisualCorePersistence`; it already has VisualCoreExperience, VisualCoreSimulation
    and VisualCoreDiagnostics (R03-G07-05, R03-G07-07).
  - `BesselFountainCore` already has `VisualCoreSimulation` (`KeptSolutions`, `PlayRestoreCheck`).
  - `BesselFountainCoreTests` gain `VisualCoreTestSupport` (the shared audit) and `VisualCoreExperience` (the restore
    verdict's refusal); `BesselFountainSceneTests` gain `VisualCorePersistence` (they already link
    `VisualCoreExperience` and `VisualCoreTestSupport`).
- **Storage:** the shared `SavedStateStore` through the engine; the game writes only its payload.
- **Testing:** Swift Testing on the host (`swift test`), and on sim-27.2 / sim-26.5 through
  `scripts/xcodebuild_package.py`. `ExperienceConformance.run` covers the shared checks.
- **Target platform:** iOS 26+ (app); macOS 15 host tests.
- **Performance goals:** save plus restore of the largest save under 1 s on the host (measured, not asserted on CI).
- **Constraints:** payload ≤ 131,072 bytes (largest honest near 73 KB, research D8: the test measures it exactly);
  kept solution ≤ 64 actions; no clock, random source or network.
- **Scale:** 100 levels; at most 100 kept solutions of at most 15 honest actions each (budgets 5 … 14, 741 in all).
- **Memory budget:** one catalog (cached per process), one play, one trace, at most 100 kept solutions (≤ 6,400
  actions) and one watching copy: well under 1 MiB.

## Constitution Check

| Principle | Status |
|---|---|
| One app, registered experiences (I) | Pass: no target; registration belongs to X-R03-G07. |
| Launch scope, no placeholders (II) | Pass: real rules, the real catalog, real renderer stills. |
| Money: one non-consumable, no ads (III) | Pass: the game never asks the store; the audit forbids store and ad APIs. |
| Visuals are code (IV) | Pass: stills come from the GL renderer of R03-G07-05. |
| Implementation before devices (V) | Pass: device items are tagged for after ImplementationLock-100. |
| Evidence (IX) | Pass: run-check attestations only. |
| Reuse (XIII, owner ruling 2026-12-03) | Pass: the family is reused; the limit is a shared extension, not a copy. |

L1 adds a requirement with a default to a shared protocol; the default keeps today's behaviour for every existing
conformer, so no shared behaviour changes and no ADR is needed (constitution XIII asks for one only when a shared
piece's behaviour changes). Post-design re-check: pass.

## Architecture and call flow

```text
     VisualCoreSimulation                               VisualCoreExperience
  BundledCatalogCache, KeptSolutions,               PuzzleSave (+ maxSaveBytes: A), PuzzleSession,
  PlayRestoreCheck, PuzzleWatching                  PuzzleCoreParts, PuzzleExperienceCore, PuzzleSaveRefusal
          │                                                       │
          ▼                                                       ▼
  BesselFountainCore ──────────► BesselFountainScene (Save, ExperienceCore: D) ──► engine: SavedStateStore,
  (Solutions, Play restore: C)                                                     MigrationChain, Digest
  VisualCoreTestSupport: SourcePrivacyAudit ◄── BesselFountainCoreTests (E)
```

**Restore:** the store hands the payload to `MigrationChain` (1 → 2 by `PuzzleSave.migrateOneToTwo`); the defaulted
`restore(payload:seed:)` calls `PuzzleSession.restore`, which calls `BesselFountainSave.decodeReconciling`; that
checks the size against `BesselFountainGame.maxSaveBytes`, then uses `BesselFountainGame.state(from:level:)` (setting
and status parsing, then `restoreCheck` and `PuzzleSaveRefusal.check`) and `FountainSolutions.reconcile`. The result
is a core with an empty trace, ladder level 0, the saved aided flag, in play mode; the presentation (selection,
pending step, camera, ripple) starts fresh (spec Session Q2).

**Play:** the defaulted `apply` calls `PuzzleSession.apply(_:controls:playAction:)`: declared controls, whole
numbers, the watching guard, then `BesselFountainGame.perform` (the play's `apply`), the trace, the ladder reset,
and on a solving commit `recordSolve(id, unaided: !aided)` and `KeptSolutions.merge`.

## Package dependency graph (changes only)

- `BesselFountainScene` + `VisualCorePersistence`.
- `BesselFountainCoreTests` + `VisualCoreTestSupport`, `VisualCoreExperience`.
- `BesselFountainSceneTests` + `VisualCorePersistence`.
- `VisualCoreExperienceTests` covers L1.

## Project structure and file ownership (one writer per file)

```text
Packages/VisualCore/Sources/VisualCoreExperience/PuzzleSave.swift                     (edit: L1, lead)
Packages/VisualCore/Tests/VisualCoreExperienceTests/PuzzleSaveLimitTests.swift        (new, agent B)
Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainSolutions.swift         (new, agent C)
Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainPlay.swift              (edit: restore, parser, C)
Packages/ExperiencesRound03/BesselFountain/Scene/BesselFountainSave.swift             (new, agent D)
Packages/ExperiencesRound03/BesselFountain/Scene/BesselFountainExperienceCore.swift   (new, agent D)
Packages/ExperiencesRound03/BesselFountain/CoreTests/BesselFountainSolutionsTests.swift (new, agent E)
Packages/ExperiencesRound03/BesselFountain/CoreTests/BesselFountainPlayRestoreTests.swift (new, agent E)
Packages/ExperiencesRound03/BesselFountain/CoreTests/BesselFountainPrivacyAuditTests.swift (new, agent E)
Packages/ExperiencesRound03/BesselFountain/SceneTests/BesselFountainSaveTests.swift   (new, agent F)
Packages/ExperiencesRound03/BesselFountain/SceneTests/BesselFountainExperienceCoreTests.swift (new, agent F)
Packages/ExperiencesRound03/BesselFountain/SceneTests/Fixtures/save-fixtures.json     (new, agent F)
Packages/ExperiencesRound03/BesselFountain/ExperienceTests/BesselFountainPersistenceStillTests.swift (new, G)
docs/apps/bessel-fountain/stills-persistence/<runtime>/                               (lead)
```

The lead owns `PuzzleSave.swift` (a few lines), `Packages/ExperiencesRound03/Package.swift`, the API baseline, docs,
stills, pins and the ledger.

**Order:**
1. The lead writes L1 while B drafts its tests; the lead installs them and runs the shared host suite and the six
   earlier games' save suites.
2. C and D (Fountain sources) work in parallel with E, F and G (Fountain tests).
3. The lead installs, runs the Fountain host suites, pins the Fountain digests after two agreeing runs, records the
   lid-contact level found, then runs the simulators.

## Fail-closed paths

- **Size and shape:** more than 131,072 raw bytes → `tooLarge`, before parsing; JSON that is not an object, extra or
  missing keys, or mistyped values (a setting that is not an array of two-integer arrays) → `damaged`; a catalog
  failure → the engine's corrupt-save path (the shell offers Reset).
- **Play:** `BesselFountainPlay.restoreCheck` gives `invalidPlay` for a level fingerprint that differs, a term count
  other than the slot count, a fixed slot away from its start term, an amplitude slot at another mode, a full slot's
  mode outside its list, a level beyond ±L, Σ |level| above P, moves outside 0 … budget, a negative tick or an
  unparsable status; and `statusMismatch` when the status is neither `playing` nor the commit status there.
  `init?(level:restoring:)` is nil unless `valid`.
- **Kept solutions:** one that does not replay is dropped and counted (reconciling decode) or refused `badSolution`
  (strict decode).
- **Actions:** a non-finite, fractional or too large value → `r03-g07.not-whole`; an undeclared control or a value
  outside its declared range → the engine's refusal; a slot the level lacks or a dial that cannot turn → the play's
  own refusal (`r03-g07.unknownControl`, `r03-g07.fixedSlot`, `r03-g07.modeLocked`, `r03-g07.badDirection`,
  `r03-g07.levelLimit`, `r03-g07.pumpOverrun`).
- **Watching and trace:** past the end → `r03-g07.watch-end`; `ActionTrace` returns nil when its moves do not account
  for the state's moves spent (a play restored from a save), so a solve right after a restore keeps no solution until
  a new trace exists.

## Numeric stability

The save and the digest hold integers, booleans and fixed strings only, never floating point. Action values are
converted from the engine's `Double` only after the shared whole-number check (finite, |v| ≤ 2³¹, integral); the dial
value 0 or 1 maps to `FountainDial.mode` or `.level`. The pump sum is at most 4 · 3 = 12 and is computed with `abs` on
values already range-checked to ±L, so no overflow is possible. The heights of the judgement are the R03-G07-01
integer table (`DrumModes`), so the status a commit gives is bit-identical on every platform.

## Compile and test plan

1. **Shared:** `swift test --package-path Packages/VisualCore --filter 'PuzzleSaveLimitTests|PuzzleSaveTests|
   PuzzleSavePartsTests'`; `check_public_api.py --update`, then `check_public_api.py`, then `check_documented_api.py
   --sources Packages/VisualCore/Sources`.
2. **Earlier games unchanged:** `swift test --package-path Packages/ExperiencesRound03 --filter
   '(HarmonicHelix|RippleClockwork|PrismSymphony|HarmonicArchipelago|ColorAlchemySpires|GradientLocksmith)
   (Save|ExperienceCore)Tests'` in chunks (fixtures, digests, codes, `tooLarge` boundaries unchanged).
3. **Fountain host:** `swift test --package-path Packages/ExperiencesRound03 --filter
   'BesselFountain(Solutions|PlayRestore|PrivacyAudit|Play|Save|ExperienceCore)Tests'`; pin the save digests after
   two agreeing runs.
4. **Simulators:** the Fountain suites plus `BesselFountainPersistenceStillTests` on sim-27.2 and sim-26.5 with
   `TEST_RUNNER_VC_WRITE_STILLS` in the environment; `compare_stills.py --dir
   docs/apps/bessel-fountain/stills-persistence`.
5. **Closing:** ci-local and vc-host; the reference regression in two chunks; the script tests alone; docs; the
   catalog check last.

There is no XcodeGen change: the app does not link Bessel Fountain until X-R03-G07.
- **Simulator matrix:** sim-27.2 (interface evidence) and sim-26.5.
- **Device automation:** prepared, and disabled until ImplementationLock-100 (the device-tagged tasks only).
- **Deterministic fixture format:** `SceneTests/Fixtures/save-fixtures.json`, schema 1, with `saves` (name, the
  actions that build the core, the pinned digest and payload SHA-256), `migrations` (name, schema 1 progress object,
  expected level) and `malformed` (name, payload text or a recipe, expected refusal code), as Locksmith's.

## Context lifecycle and CPU/renderer isolation

The experience core is pure: it lives in the Scene target and uses no GL. The persistence still test builds its own
GL host per test, renders through the R03-G07-05 lit drawing, reads back and destroys the host (checked for leaked GPU
objects). Truth (play, progress, kept solutions) never depends on the renderer.

## Pre-mortem: Wave mathematics visual complexity

**Failure imagined:** the restored bf-081 still differs from the frame before saving.

**Likely causes:**
- The frame reads presentation state that is not saved: the camera orbit, a pending dial preview, the selection
  highlight, the celebration factor, the ripple beat or the clue switch.
- The height field is a sum of drum modes weighted by level; a restored slot with the right level but its mode one
  step off (a full slot's mode wraps) still draws a fountain of the same overall height, so the change shows only as
  a moved node ring: subtle at a glance, but every ring's height and every crown's lit state change.
- A level stored with the wrong sign draws a mirrored crest (a trough where the jet should rise), which a digest
  comparison would catch before any pixel does.

**Prevention:**
- Both frames are rendered from the play's state only: the highest tier, the authored first view, frame time 0, no
  selection or preview, celebration factor 1, clues off.
- The save stores every slot's mode and level as integers in slot order; the restore check proves each is reachable.
- The test compares the play fingerprints (which cover every mode and level in slot order and the status) before
  rendering, so a pixel difference points at the renderer, not the save.

**Second risk:** the interference sheet animates with the beat; any frame-time drift between the two renders would
move every ripple. Both frames use frame time 0 and Reduce Motion off, and the byte-for-byte comparison catches drift.

## Analysis amendments (2026-12-06)

- Verified in code (read-only): `PuzzleGame` (`PuzzleSave.swift` line 30, `SendableMetatype`) and
  `PuzzleSessionGame: PuzzleGame`; `PuzzleSave.maxBytes` is a fixed 65,536 passed to `PuzzleSaveParts.object`;
  `PlayRestoreCheck.status(_:playing:committed:)` and `countersInRange(movesSpent:budget:lastTick:)` are public;
  `CurriculumText.canonicalInteger(_:)`, `SourcePrivacyAudit.scan(directory:)`, `ExperienceConformance.run`,
  `PuzzleCoreParts.tailControls(levelNumbers:hints:)`, `PuzzleExperienceCore.watchText` and
  `PuzzleWatching<Action, Play>` exist; all six earlier games have `SceneTests/<Game>SaveTests.swift` and
  `<Game>ExperienceCoreTests.swift`, so T-006's filters select real suites.
- F1 (analysis): `BesselFountainExperienceTests` already link `VisualCoreExperience`, `VisualCoreSimulation` and
  `VisualCoreTestSupport`; the persistence still test needs no package change (Locksmith's imports no
  `VisualCorePersistence`). T-002 stays as written.
- F2 (analysis): `PuzzleSaveLimitTests` cannot reuse the private test game of `PuzzleSaveTests`; agent B defines two
  minimal test games (one declaring nothing, one declaring 131,072) in its own file.
- Stale assumption to verify at T-015: the largest honest save is above 65,536 bytes (plan-time arithmetic: 70,512
  bytes of kept solutions alone). If the measured value is at most 65,536, L1 is not needed: the lead records that,
  removes Fountain's `maxSaveBytes` declaration and L1 before the record, and the spec's limit returns to 65,536.
- Identity: the unique mechanic of this feature is the closed-form setting check of a restored basin (fixed and
  amplitude slots, mode lists, ±L and the pump; research D3); the shader signature is unchanged (no GLSL change, the
  R03-G07-05/07 lit programs draw the stills).
- No blocker remains; coverage: FR-001 … 012 and SC-001 … 008 each map to at least one task.

## Complexity tracking

None.
