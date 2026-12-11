# Implementation Plan: R03-G08-08 — Phase Prism: Persistence, privacy and offline paid completion

**Branch**: `r03-g08-08-persistence-privacy-and-offline-pai` (spec directory only; work on `main`) | **Date**:
2026-12-11 | **Spec**: [spec.md](spec.md)

## Summary

This feature gives Phase Prism its experience core: the value that the shared engine drives, digests, saves and
restores. It is the eighth round-three game to get one and the seventh on `PuzzleSession`, so the plan starts from
Bessel Fountain's R03-G07-08 form and from the copy check of its three files against Gradient Locksmith's and Color
Alchemy Spires' (research D1).

**Reused unchanged.** The whole puzzle family: `PuzzleSave<Game>` and `PuzzleSession<Game>` over `PuzzleGame` and
`PuzzleSessionGame` (with the shared 65,536-byte limit), `PuzzleExperienceCore`, `PuzzleSaveParts`,
`PuzzleCoreParts`, `PuzzleSaveRefusal` and its `check(_:)`, `PuzzleRuleCode`, `KeptSolution`, `KeptSolutions`,
`ActionTrace`, `PuzzleWatching`, `SolutionWatch`, `StrictJSON`, `PlayRestoreCheck`, `BundledCatalogCache`,
`GuideSettings.jsonObject`, `HintLadder`, `LevelProgress` (here `PrismProgress`) and `SourcePrivacyAudit`.

**Changed in VisualCore (research D1, an extension only).**
- **L1** `PuzzleMoveResult.init(_:_:reason:solved:)`: the action and the play's `Result` → the move result, using
  `TraceableAction.traceKind` to tell a commit. Six earlier games had the identical 8-line `perform` body; they adopt
  L1 with every byte, digest, code and test unchanged, and Phase Prism uses it from the start.

**Phase Prism.**
- Core: `PhasePrismSolutions.swift` (trace kinds, renumbering, typealiases, replay through `KeptSolutions`) and, in
  `PhasePrismPlay.swift`, `restoreCheck(level:state:)` (the closed-form check of research D3 with its parity
  condition), `init?(level:restoring:)`, a public `PrismPlayState` initializer, `PrismOutcome(canonicalText:)` and
  `PrismJudgement(canonicalText:)`.
- Scene: `PhasePrismSave.swift` (codes, the catalog cache on `BundledCatalogCache`, `PhasePrismGame`, the save
  typealias) and `PhasePrismExperienceCore.swift` (13 controls, the digest domain, a `PuzzleExperienceCore`).
- Host and simulator tests, the save fixtures and the persistence stills.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency, typed throws). No GLSL change.
- **Dependencies:**
  - `PhasePrismScene` gains `VisualCorePersistence` (as Bessel Fountain's at R03-G07-08).
  - `PhasePrismCore` already has `VisualCoreSimulation` (`KeptSolutions`, `PlayRestoreCheck`).
  - `PhasePrismCoreTests` gain `VisualCoreTestSupport` (the shared audit) and `VisualCoreExperience` (the restore
    verdict's refusal); `PhasePrismSceneTests` gain `VisualCorePersistence`.
- **Storage:** the shared `SavedStateStore` through the engine; the game writes only its payload.
- **Testing:** Swift Testing on the host (`swift test`), and on sim-27.2 / sim-26.5 through
  `scripts/xcodebuild_package.py`. `ExperienceConformance.run` covers the shared checks.
- **Target platform:** iOS 26+ (app); macOS 15 host tests.
- **Performance goals:** save plus restore of the largest save under 1 s on the host (measured, not asserted on CI).
- **Constraints:** payload ≤ 65,536 bytes (largest honest ≈ 39 KB of kept solutions, research D8; measured exactly);
  kept solution ≤ 64 actions; no clock, random source or network.
- **Scale:** 100 levels; at most 100 kept solutions of at most 13 honest actions each (budgets 5 … 12, 681 in all).
- **Memory budget:** one catalog (cached per process), one play, one trace, at most 100 kept solutions (≤ 6,400
  actions) and one watching copy: well under 1 MiB.

## Constitution Check

| Principle | Status |
|---|---|
| One app, registered experiences (I) | Pass: no target; registration belongs to X-R03-G08. |
| Launch scope, no placeholders (II) | Pass: real rules, the real catalog, real renderer stills. |
| Money: one non-consumable, no ads (III) | Pass: the game never asks the store; the audit forbids store and ad APIs. |
| Visuals are code (IV) | Pass: stills come from the GL renderer of R03-G08-05. |
| Implementation before devices (V) | Pass: device items are tagged for after ImplementationLock-100. |
| Evidence (IX) | Pass: run-check attestations only. |
| Reuse (XIII, owner ruling 2026-12-03) | Pass: the family is reused; the one repeated body is lifted (L1). |

L1 adds an initializer to a shared enum; no shared behaviour changes and the adopters' tests are unchanged, so no ADR
is needed (constitution XIII asks for one only when a shared piece's behaviour changes). Post-design re-check: pass.

## Architecture and call flow

```text
     VisualCoreSimulation                               VisualCoreExperience
  BundledCatalogCache, KeptSolutions,               PuzzleSave, PuzzleSession, PuzzleMoveResult (+ init: L1),
  PlayRestoreCheck, PuzzleWatching                  PuzzleCoreParts, PuzzleExperienceCore, PuzzleSaveRefusal
          │                                                       │
          ▼                                                       ▼
  PhasePrismCore ─────────────► PhasePrismScene (Save, ExperienceCore: D) ──► engine: SavedStateStore,
  (Solutions, Play restore: C)                                                  MigrationChain, Digest
  VisualCoreTestSupport: SourcePrivacyAudit ◄── PhasePrismCoreTests (E)
```

**Restore:** the store hands the payload to `MigrationChain` (1 → 2 by `PuzzleSave.migrateOneToTwo`); the defaulted
`restore(payload:seed:)` calls `PuzzleSession.restore`, which calls `PhasePrismSave.decodeReconciling`; that checks
the size against the shared 65,536, then uses `PhasePrismGame.state(from:level:)` (arrays, integers and the outcome
text, then `restoreCheck` through `PuzzleSaveRefusal.check`) and `PrismSolutions.reconcile`. The result is a core
with an empty trace, ladder level 0, the saved aided flag, in play mode; the presentation (selection, pending turn,
camera, shimmer) starts fresh (spec Session 2026-12-11 Q2).

**Play:** the defaulted `apply` calls `PuzzleSession.apply(_:controls:playAction:)`: declared controls, whole
numbers, the watching guard, then `PhasePrismGame.perform` (L1 over the play's `apply`), the trace, the ladder reset,
and on a solving commit `recordSolve(id, unaided: !aided)` and `KeptSolutions.merge`.

## Package dependency graph (changes only)

- `PhasePrismScene` + `VisualCorePersistence`.
- `PhasePrismCoreTests` + `VisualCoreTestSupport`, `VisualCoreExperience`.
- `PhasePrismSceneTests` + `VisualCorePersistence`.
- `VisualCoreExperienceTests` cover L1 (no package change).

## Project structure and file ownership (one writer per file)

```text
Packages/VisualCore/Sources/VisualCoreExperience/PuzzleSession.swift                   (edit: L1, lead)
Packages/VisualCore/Tests/VisualCoreExperienceTests/PuzzleMoveResultTests.swift        (new, agent B)
Packages/ExperiencesRound03/{BesselFountain,GradientLocksmith,ColorAlchemySpires}/Scene/<Game>Save.swift
                                                                                       (edit: perform, agent H)
Packages/ExperiencesRound03/{PrismSymphony,RippleClockwork,HarmonicArchipelago}/Scene/<Game>Save.swift
                                                                                       (edit: perform, agent I)
Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismSolutions.swift                  (new, agent C)
Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismPlay.swift                       (edit: restore, parsers, C)
Packages/ExperiencesRound03/PhasePrism/Scene/PhasePrismSave.swift                      (new, agent D)
Packages/ExperiencesRound03/PhasePrism/Scene/PhasePrismExperienceCore.swift            (new, agent D)
Packages/ExperiencesRound03/PhasePrism/CoreTests/PhasePrismSolutionsTests.swift        (new, agent E)
Packages/ExperiencesRound03/PhasePrism/CoreTests/PhasePrismPlayRestoreTests.swift      (new, agent E)
Packages/ExperiencesRound03/PhasePrism/CoreTests/PhasePrismPrivacyAuditTests.swift     (new, agent E)
Packages/ExperiencesRound03/PhasePrism/SceneTests/PhasePrismSaveTests.swift            (new, agent F)
Packages/ExperiencesRound03/PhasePrism/SceneTests/PhasePrismExperienceCoreTests.swift  (new, agent F)
Packages/ExperiencesRound03/PhasePrism/SceneTests/Fixtures/save-fixtures.json          (new, agent F)
Packages/ExperiencesRound03/PhasePrism/ExperienceTests/PhasePrismPersistenceStillTests.swift (new, agent G)
docs/apps/phase-prism/stills-persistence/<runtime>/                                    (lead)
```

The lead owns `PuzzleSession.swift` (a few lines), `Packages/ExperiencesRound03/Package.swift`, the API baseline,
docs, stills, pins, package manifests and the ledger.

**Order:**
1. The lead writes L1 while B drafts its tests; the lead installs them and runs the shared host suite. H and I adopt
   L1 in the six games; the lead runs their save and experience-core suites.
2. C and D (Prism sources) work in parallel with E, F and G (Prism tests).
3. The lead installs, runs the Prism host suites, pins the Prism digests after two agreeing runs, then runs the
   simulators.

## Fail-closed paths

- **Size and shape:** more than 65,536 raw bytes → `tooLarge`, before parsing; JSON that is not an object, extra or
  missing keys, or mistyped values (`phases` or `harmonics` not an array of integers, `outcome` not a string) →
  `damaged`; a catalog failure → the engine's corrupt-save path (the shell offers Reset).
- **Play:** `PhasePrismPlay.restoreCheck` gives `invalidPlay` for a level fingerprint that differs, a phase or
  harmonic count other than the level's, a phase outside 0 … 3, a fixed chamber away from its start phase, a harmonic
  outside its allowed list, moves outside 0 … budget, moves below the dial distance or of the wrong parity (research
  D3), a negative tick, a tick below the moves (below moves + 1 after a commit) or an unparsable outcome; and
  `statusMismatch` when the outcome is neither `open` nor the commit outcome there. `init?(level:restoring:)` is nil
  unless `valid`.
- **Kept solutions:** one that does not replay is dropped and counted (reconciling decode) or refused `badSolution`
  (strict decode).
- **Actions:** a non-finite, fractional or too large value → `r03-g08.not-whole`; an undeclared control or a value
  outside its declared range → the engine's refusal; a chamber or packet the level lacks or a dial that cannot turn →
  the play's own refusal (`r03-g08.unknownControl`, `r03-g08.fixedChamber`, `r03-g08.harmonicLocked`,
  `r03-g08.badDirection`, `r03-g08.budgetExhausted`, `r03-g08.levelEnded`).
- **Watching and trace:** past the end → `r03-g08.watch-end`; `ActionTrace` returns nil when its moves do not account
  for the state's moves (a play restored from a save), so a solve right after a restore keeps no solution until a new
  trace exists.

## Numeric stability

The save and the digest hold integers, booleans and fixed strings only, never floating point. Action values are
converted from the engine's `Double` only after the shared whole-number check (finite, |v| ≤ 2³¹, integral). Phases
are stored as 0 … 3 and never reduced on restore (a 4 or −1 is refused). The judgement of a commit is the R03-G08-01
integer readout (`PhasePrismCrystal.judge`, exact fractions n/d), so the outcome a commit gives is bit-identical on
every platform, and the restore recomputes it rather than trusting the text.

## Compile and test plan

1. **Shared:** `swift test --package-path Packages/VisualCore --filter 'PuzzleMoveResultTests|PuzzleSessionTests'`;
   `check_public_api.py --update`, then `check_public_api.py`, then `check_documented_api.py --sources
   Packages/VisualCore/Sources`.
2. **Adopters unchanged:** `swift test --package-path Packages/ExperiencesRound03 --filter
   '(BesselFountain|GradientLocksmith|ColorAlchemySpires)(Save|ExperienceCore)Tests'` and the same for
   `(PrismSymphony|RippleClockwork|HarmonicArchipelago)` (run-checks `adopters-a`, `adopters-b`).
3. **Prism host:** `swift test --package-path Packages/ExperiencesRound03 --filter
   'PhasePrism(Solutions|PlayRestore|PrivacyAudit|Play|Save|ExperienceCore)Tests'` (`prism-host`); pin the save
   digests after two agreeing runs (`prism-host-pinned`).
4. **Simulators:** the Prism suites plus `PhasePrismPersistenceStillTests` on sim-27.2 and sim-26.5 with
   `TEST_RUNNER_VC_WRITE_STILLS` exported (`persist-27`, `persist-26`); `compare_stills.py --dir
   docs/apps/phase-prism/stills-persistence` (`stills-compare`).
5. **Closing:** ci-local a and b, vc-host, the reference regression in two chunks, the script tests alone, docs, the
   catalog check last.

There is no XcodeGen change: the app does not link Phase Prism until X-R03-G08.
- **Simulator matrix:** sim-27.2 (interface evidence) and sim-26.5.
- **Device automation:** prepared, and disabled until ImplementationLock-100 (the device-tagged tasks only).
- **Deterministic fixture format:** `SceneTests/Fixtures/save-fixtures.json`, schema 1, with `saves` (name, the
  actions that build the core, the pinned digest and payload SHA-256), `migrations` (name, schema 1 progress object,
  expected level) and `malformed` (name, payload text or a recipe, expected refusal code), as Fountain's.

## Context lifecycle and CPU/renderer isolation

The experience core is pure: it lives in the Scene target and uses no GL. The persistence still test builds its own GL
host per test, renders through the R03-G08-05 lit drawing, reads back and destroys the host (checked for leaked GPU
objects). Truth (play, progress, kept solutions) never depends on the renderer.

## Pre-mortem: Wave mathematics visual complexity

**Failure imagined:** the restored pp-081 still differs from the frame before saving.

**Likely causes:**
- The frame reads presentation state that is not saved: the camera orbit, a pending turn preview, the selection
  highlight, the celebration factor, the shimmer phase or the clue switch.
- The interference beads are a sum of packet waves whose phases add along each lane; a chamber restored one quarter
  off (phase 1 instead of 2) moves the bright bead to a neighbouring facet, and a harmonic one list entry off changes
  every bead's period: the frame looks like a crystal with light in it either way, so only a byte comparison catches
  it.
- A phase stored as 5 and silently reduced modulo 4 would draw the same frame as 1 while the digest differs; the
  restore refuses it instead.

**Prevention:**
- Both frames are rendered from the play's state only: the highest tier, the authored first view, frame time 0, no
  selection or preview, no celebration, clues off.
- The save stores every phase and harmonic as integers in chamber and packet order; the restore check proves each is
  reachable at the saved moves.
- The test compares the play fingerprints (every phase, harmonic, the moves and the outcome) before rendering, so a
  pixel difference points at the renderer, not the save.

**Second risk:** the shimmer animates with time; any frame-time drift between the two renders would move every bead's
glow. Both frames use frame time 0 and Reduce Motion off, and the byte-for-byte comparison catches drift.

## Analysis amendments (2026-12-11)

- Verified in code (read-only): `PuzzleMoveResult` (`rejected(String)`, `moved`, `committed(solved:)`) and
  `PuzzleSessionGame.perform` (`PuzzleSession.swift` lines 31, 51); `TraceKind.commit` and `TraceableAction`
  (`KeptSolutions.swift` lines 23, 39); `PlayRestoreCheck.countersInRange` and `status(_:playing:committed:)`; all six
  adopters map their commit action to `traceKind` `.commit` and have the identical `perform` body (Harmonic
  Archipelago's success value is `ArchipelagoStatus` itself, its rejection `ActionRejected.reason:
  ArchipelagoRejection`); package manifests exist for the six adopters and Harmonic Helix.
- F1: Phase Prism has no `docs/apps/phase-prism/package-manifest.json` (manifests start at a game's packaging gate,
  as Bessel Fountain's at R03-G07-10); T-002 no longer writes one. T-007 rewrites the six adopters' manifests.
- F2: `PrismPlayState`'s existing internal initializer becomes public (contract and T-009); no second initializer.
- F3 coverage: FR-001 → T-010, T-011; FR-002 → T-008, T-009; FR-003 → T-014, T-015; FR-004 → T-012; FR-005, 006 →
  T-018, T-019; FR-007 → T-020; FR-008 → T-012, T-014; FR-009, 011 → T-016; FR-010 → T-017; FR-012 → T-012; SC-001 →
  T-010, T-012, T-022; SC-002, 003 → T-014; SC-004, 006 → T-016; SC-005 → T-017, T-024; SC-007 → T-020; SC-008 →
  T-021, T-022. 20 of 20.
- Stale assumptions to verify at implement: a level with no adjustable variable decodes (the format bounds only the
  maximum, 8 adjustable chambers, and `certifiedImpossible` needs one) — T-008 builds it through the decoder, and if
  the decoder refuses it, the synthetic case is replaced by the proof that such a level cannot exist; the largest
  honest save is at most 65,536 bytes (plan-time ≈ 39 KB of kept solutions), measured at T-016.
- Identity: the unique mechanic of this feature is the parity-exact closed-form restore of a dial-ring crystal
  (research D3); the shader signature is unchanged (no GLSL change; the R03-G08-05/07 lit programs draw the stills).
- No blocker remains.
- Converge round 1 (2026-12-11): the largest-save arithmetic of research D8 is corrected to the measured facts (641
  turns, harmonic form longest, bound 40,369 bytes, measured save 38,835 bytes); the conclusion is unchanged.
- Implement round 1 (2026-12-11), finding of agent E's `failedCommitThenUndoOrRedoMirrorsThePlay`: the shared
  `ActionTrace` pushes every commit because every earlier game's play pushes a snapshot for it, while Phase Prism's
  play records nothing for a commit (R03-G08-01 clarification 1), so a dial step, a failed check and an undo lost the
  kept solution (never a wrong one: `verifies` replays it). Lift L2: `TraceableAction.commitEntersHistory` (default
  true, so the six adopters and Harmonic Helix are unchanged); Phase Prism declares false and its commits are not
  traced. Tests: `Packages/VisualCore/Tests/VisualCoreSimulationTests/ActionTraceUntracedCommitTests.swift`; API
  baseline one added line.

## Complexity tracking

None.
