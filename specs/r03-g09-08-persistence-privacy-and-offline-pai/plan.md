# Implementation Plan: R03-G09-08 — Polar Waveglass: Persistence, privacy and offline paid completion

**Branch**: `r03-g09-08-persistence-privacy-and-offline-pai` (spec directory only; work on `main`) | **Date**:
2026-12-22 | **Spec**: [spec.md](spec.md)

## Summary

This feature gives Polar Waveglass its experience core: the value that the shared engine drives, digests, saves and
restores. It is the ninth round-three game to get one and the eighth on `PuzzleSession`, so the plan starts from Phase
Prism's R03-G08-08 form and from the copy check of its files against what Polar would write (research D1).

**Reused unchanged.** The whole puzzle family: `PuzzleSave<Game>` and `PuzzleSession<Game>` over `PuzzleGame` and
`PuzzleSessionGame` (with the shared 65,536-byte limit), `PuzzleExperienceCore`, `PuzzleSaveParts`,
`PuzzleCoreParts`, `PuzzleSaveRefusal` and its `check(_:)`, `PuzzleRuleCode`, the `PuzzleMoveResult` initializer of
R03-G08-08, `KeptSolution`, `KeptSolutions`, `ActionTrace` with `TraceableAction.commitEntersHistory` (R03-G08-08
L2), `PuzzleWatching`, `SolutionWatch`, `StrictJSON`, `PlayRestoreCheck.status`, `BundledCatalogCache`,
`GuideSettings.jsonObject`, `HintLadder`, `LevelProgress` (here `PolarProgress`) and `SourcePrivacyAudit`.

**Changed in VisualCore (research D1, an addition only).**
- **L1** `RingTurns.holds(moves:sizes:distances:) -> Bool` in VisualCoreMath: whether a product of independent rings
  (sizes ≥ 2), each at the given ring distance from its start, is reached by a walk of exactly `moves` ±1 steps. Phase
  Prism's private `reachable(level:setting:moves:distance:)` (R03-G08-08 research D3) is that rule for its rings of 4
  and |allowed|; Polar Waveglass would be the second copy with rings of |allowed petals|, |allowed amplitudes| and 24.
  Phase Prism adopts L1 with every verdict, byte, digest and test unchanged.

**Polar Waveglass.**
- Core: `PolarWaveglassSolutions.swift` (trace kinds with `commitEntersHistory` false, renumbering, typealiases,
  replay through `KeptSolutions`) and, in `PolarWaveglassPlay.swift`, a public `PolarPlayState`, the play's `state`,
  `Outcome(canonicalText:)`, `restoreCheck(level:state:)` (the closed form of spec Session 2026-12-22 Q1 over L1) and
  `init?(level:restoring:)`.
- Scene: `PolarWaveglassSave.swift` (codes, the catalog cache on `BundledCatalogCache`, `PolarWaveglassGame`, the
  save typealias) and `PolarWaveglassExperienceCore.swift` (14 controls, the digest domain, a `PuzzleExperienceCore`).
- Host and simulator tests, the save fixtures and the persistence stills.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency, typed throws). No GLSL change.
- **Dependencies:**
  - `PolarWaveglassScene` gains `VisualCorePersistence` (as Phase Prism's at R03-G08-08).
  - `PolarWaveglassCore` already has `VisualCoreMath` (`RingTurns`) and `VisualCoreSimulation` (`KeptSolutions`,
    `PlayRestoreCheck`); `PolarWaveglassCoreTests` already have `VisualCoreTestSupport` and `VisualCoreExperience`.
  - `PolarWaveglassSceneTests` gain `VisualCorePersistence`.
- **Storage:** the shared `SavedStateStore` through the engine; the game writes only its payload.
- **Testing:** Swift Testing on the host (`swift test`), and on sim-27.2 / sim-26.5 through
  `scripts/xcodebuild_package.py`. `ExperienceConformance.run` covers the shared checks.
- **Target platform:** iOS 26+ (app); macOS 15 host tests.
- **Performance goals:** save plus restore of the largest save under 1 s on the host (measured, not asserted on CI).
- **Constraints:** payload ≤ 65,536 bytes (largest honest ≤ 52,775 bytes of kept solutions, research D8; measured
  exactly); kept solution ≤ 64 actions; no clock, random source or network.
- **Scale:** 100 levels; at most 100 kept solutions of at most 15 honest actions each (budgets 5 … 14, 745 in all).
- **Memory budget:** one catalog (cached per process), one play, one trace, at most 100 kept solutions (≤ 6,400
  actions) and one watching copy: well under 1 MiB.

## Constitution Check

| Principle | Status |
|---|---|
| One app, registered experiences (I) | Pass: no target; registration belongs to X-R03-G09. |
| Launch scope, no placeholders (II) | Pass: real rules, the real catalog, real renderer stills. |
| Money: one non-consumable, no ads (III) | Pass: the game never asks the store; the audit forbids store and ad APIs. |
| Visuals are code (IV) | Pass: stills come from the GL renderer of R03-G09-05. |
| Implementation before devices (V) | Pass: device items are tagged for after ImplementationLock-100. |
| Evidence (IX) | Pass: run-check attestations only. |
| Reuse (XIII, owner ruling 2026-12-03) | Pass: the family is reused; the rule a second game would copy is L1. |

L1 adds a function to a shared enum; no shared behaviour changes and Phase Prism's verdicts and tests are unchanged,
so no ADR is needed (constitution XIII asks for one only when a shared piece's behaviour changes). Post-design
re-check: pass.

## Architecture and call flow

```text
   VisualCoreMath: RingTurns (+ holds: L1)        VisualCoreExperience
   VisualCoreSimulation                           PuzzleSave, PuzzleSession, PuzzleMoveResult,
   BundledCatalogCache, KeptSolutions,            PuzzleCoreParts, PuzzleExperienceCore, PuzzleSaveRefusal
   PlayRestoreCheck, PuzzleWatching                            │
          │                                                     ▼
          ▼
  PolarWaveglassCore ─────────────► PolarWaveglassScene (Save, ExperienceCore: D) ──► engine: SavedStateStore,
  (Solutions, Play restore: C)                                                         MigrationChain, Digest
  VisualCoreTestSupport: SourcePrivacyAudit ◄── PolarWaveglassCoreTests (E)
  PhasePrismCore (Play: reachable → L1, agent H)
```

**Restore:** the store hands the payload to `MigrationChain` (1 → 2 by `PuzzleSave.migrateOneToTwo`); the defaulted
`restore(payload:seed:)` calls `PuzzleSession.restore`, which calls `PolarWaveglassSave.decodeReconciling`; that checks
the size against the shared 65,536, then uses `PolarWaveglassGame.state(from:level:)` (three integer arrays, the moves,
the tick or `null`, the outcome text, then `restoreCheck` through `PuzzleSaveRefusal.check`) and
`PolarSolutions.reconcile`. The result is a core with an empty trace, ladder level 0, the saved aided flag, in play
mode; the presentation (selection, pending step, camera, shimmer, celebration) starts fresh (spec Session 2026-12-22
Q2).

**Play:** the defaulted `apply` calls `PuzzleSession.apply(_:controls:playAction:)`: declared controls, whole
numbers, the watching guard, then `PolarWaveglassGame.perform` (the shared `PuzzleMoveResult` initializer over the
play's `apply`), the trace, the ladder reset, and on a solving commit `recordSolve(id, unaided: !aided)` and
`KeptSolutions.merge`.

## Package dependency graph (changes only)

- `PolarWaveglassScene` + `VisualCorePersistence`.
- `PolarWaveglassSceneTests` + `VisualCorePersistence`.
- `VisualCoreMathTests` cover L1 (no package change).

## Project structure and file ownership (one writer per file)

```text
Packages/VisualCore/Sources/VisualCoreMath/RingTurns.swift                             (edit: L1, lead)
Packages/VisualCore/Tests/VisualCoreMathTests/RingTurnsHoldsTests.swift                (new, agent B)
Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismPlay.swift                       (edit: reachable → L1, agent H)
Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassSolutions.swift          (new, agent C)
Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassPlay.swift               (edit: state, restore, C)
Packages/ExperiencesRound03/PolarWaveglass/Scene/PolarWaveglassSave.swift              (new, agent D)
Packages/ExperiencesRound03/PolarWaveglass/Scene/PolarWaveglassExperienceCore.swift    (new, agent D)
Packages/ExperiencesRound03/PolarWaveglass/CoreTests/PolarWaveglassSolutionsTests.swift     (new, agent E)
Packages/ExperiencesRound03/PolarWaveglass/CoreTests/PolarWaveglassPlayRestoreTests.swift   (new, agent E)
Packages/ExperiencesRound03/PolarWaveglass/CoreTests/PolarWaveglassPrivacyAuditTests.swift  (new, agent E)
Packages/ExperiencesRound03/PolarWaveglass/SceneTests/PolarWaveglassSaveTests.swift         (new, agent F)
Packages/ExperiencesRound03/PolarWaveglass/SceneTests/PolarWaveglassExperienceCoreTests.swift (new, agent F)
Packages/ExperiencesRound03/PolarWaveglass/SceneTests/Fixtures/save-fixtures.json          (new, agent F)
Packages/ExperiencesRound03/PolarWaveglass/ExperienceTests/PolarWaveglassPersistenceStillTests.swift (new, agent G)
docs/apps/polar-waveglass/stills-persistence/<runtime>/                                    (lead)
```

The lead owns `RingTurns.swift` (one function), `Packages/ExperiencesRound03/Package.swift`, the API baseline, docs,
stills, pins, package manifests and the ledger.

**Order:**
1. The lead writes L1 while B drafts its tests; the lead installs them and runs the VisualCoreMath host suite. H
   adopts L1 in Phase Prism; the lead runs Phase Prism's play-restore, save and experience-core suites and its package
   manifest check.
2. C and D (Polar sources) work in parallel with E, F and G (Polar tests).
3. The lead installs, runs the Polar host suites, pins the Polar digests after two agreeing runs, then runs the
   simulators.

## Fail-closed paths

- **Size and shape:** more than 65,536 raw bytes → `tooLarge`, before parsing; JSON that is not an object, extra or
  missing keys, or mistyped values (`petals`, `amplitudes` or `twists` not an array of integers, `moves` not an
  integer, `lastTick` neither an integer nor `null`, `outcome` not a string) → `damaged`; a catalog failure → the
  engine's corrupt-save path (the shell offers Reset).
- **Play:** `PolarWaveglassPlay.restoreCheck` gives `invalidPlay` for a level fingerprint that differs, a list length
  other than the lens count, a petal count or amplitude outside its allowed list, a twist outside 0 … 23 or a fixed
  twist away from its start, moves outside 0 … budget, moves below the dial distance or of a parity no ring allows
  (L1), a negative tick, a `null` tick with moves or a non-open outcome, a tick below moves − 1 (below moves after a
  commit), or an unparsable outcome; and `statusMismatch` when the outcome is neither `open` nor the commit outcome
  there. `init?(level:restoring:)` is nil unless `valid`.
- **Kept solutions:** one that does not replay is dropped and counted (reconciling decode) or refused `badSolution`
  (strict decode).
- **Actions:** a non-finite, fractional or too large value → `r03-g09.not-whole`; an undeclared control or a value
  outside its declared range → the engine's refusal; a lens the level lacks or a dial that cannot turn → the play's
  own refusal (`r03-g09.unknownControl`, `r03-g09.fixedDial`, `r03-g09.badDirection`, `r03-g09.budgetExhausted`,
  `r03-g09.levelEnded`).
- **Watching and trace:** past the end → `r03-g09.watch-end`; `ActionTrace` returns nil when its moves do not account
  for the state's moves (a play restored from a save), so a solve right after a restore keeps no solution until a new
  trace exists.

## Numeric stability

The save and the digest hold integers, booleans, `null` and fixed strings only, never floating point. Action values
are converted from the engine's `Double` only after the shared whole-number check (finite, |v| ≤ 2³¹, integral).
Twists are stored as 0 … 23 and never reduced on restore (a 24 or −1 is refused). The judgement of a commit is the
R03-G09-01 integer rim (`PolarWaveglassRim.judge`, integer radii from the pinned cosine table), so the outcome a commit
gives is bit-identical on every platform, and the restore recomputes it rather than trusting the text. L1 is integer
arithmetic on ring sizes and distances.

## Compile and test plan

1. **Shared:** `swift test --package-path Packages/VisualCore --filter 'RingTurns'` (`l1-host`);
   `check_public_api.py --update`, then `check_public_api.py` (`api-baseline`), then `check_documented_api.py
   --sources Packages/VisualCore/Sources/VisualCoreMath` (`api-documented-math`).
2. **Adopter unchanged:** `swift test --package-path Packages/ExperiencesRound03 --filter
   'PhasePrism(PlayRestore|Play|Save|ExperienceCore)Tests'` (`adopter-prism`);
   `check_package_manifest.py --experience r03-g08.phase-prism` (`manifest-prism`; a manifest exists since R03-G08-10).
3. **Polar host:** `swift test --package-path Packages/ExperiencesRound03 --filter
   'PolarWaveglass(Solutions|PlayRestore|PrivacyAudit|Play|Save|ExperienceCore)Tests'` (`polar-host`); pin the save
   digests after two agreeing runs (`polar-host-pinned`).
4. **Simulators:** the Polar suites plus `PolarWaveglassPersistenceStillTests` on sim-27.2 and sim-26.5 with
   `TEST_RUNNER_VC_WRITE_STILLS` exported (`persist-27`, `persist-26`); `compare_stills.py --dir
   docs/apps/polar-waveglass/stills-persistence` (`stills-compare`).
5. **Closing:** ci-local a, b and c (CI's three round-three groups), visualcore-tests, the reference regression in two
   chunks, the script tests alone, docs, autocreator, the catalog check last.

There is no XcodeGen change: the app does not link Polar Waveglass until X-R03-G09.
- **Simulator matrix:** sim-27.2 (interface evidence) and sim-26.5.
- **Device automation:** prepared, and disabled until ImplementationLock-100 (the device-tagged tasks only).
- **Deterministic fixture format:** `SceneTests/Fixtures/save-fixtures.json`, schema 1, with `saves` (name, the
  actions that build the core, the pinned digest and payload SHA-256), `migrations` (name, schema 1 progress object,
  expected level) and `malformed` (name, payload text or a recipe, expected refusal code), as Phase Prism's.

## Context lifecycle and CPU/renderer isolation

The experience core is pure: it lives in the Scene target and uses no GL. The persistence still test builds its own GL
host per test, renders through the R03-G09-05 lit drawing, reads back and destroys the host (checked for leaked GPU
objects). Truth (play, progress, kept solutions) never depends on the renderer.

## Planning probe (2026-12-22, read-only, Python over the stored curriculum)

- **Closed form against an exhaustive search.** For each of the 100 catalog levels, the adjustable dials as rings
  (|allowed petals|, |allowed amplitudes|, 24 for a turning twist), every (setting, moves) pair with 0 ≤ moves ≤ budget
  reachable by a walk of exactly `moves` ±1 steps from the start (breadth-first by move count), against the closed
  form of spec Session 2026-12-22 Q1: 463,772 pairs, 0 mismatches. Undo, redo and restart only return to snapshots of
  such walks, so the walk set is the holdable set. The host test repeats this in Swift on the 10 smallest levels and
  two synthetic ones (an odd ring, no adjustable dial).
- **Largest honest kept solutions:** 52,775 bytes (each level's full budget in its longest control name, direction −1,
  then the commit), research D8.

## Pre-mortem: Wave mathematics visual complexity

**Failure imagined:** the restored pw-081 still differs from the frame before saving.

**Likely causes:**
- The frame reads presentation state that is not saved: the camera orbit, a pending step preview, the selection
  highlight, the celebration factor, the shimmer phase or the clue switch.
- The rim is a sum of the lenses' angular waves r(θ) = base + Σ A·cos(p·θ − twist); a twist restored one spoke off
  rotates every petal of that lens by 15°, and an amplitude one list entry off swells every crest: the frame still
  looks like a glass iris, so only a byte comparison catches it.
- A twist stored as 25 and silently reduced modulo 24 would draw the same frame as 1 while the digest differs; the
  restore refuses it instead.

**Prevention:**
- Both frames are rendered from the play's state only: the highest tier, the authored first view, frame time 0, no
  selection or preview, no celebration, clues off.
- The save stores every petal count, amplitude and twist as integers in lens order; the restore check proves each is
  reachable at the saved moves.
- The test compares the play fingerprints (every dial, the moves and the outcome) before rendering, so a pixel
  difference points at the renderer, not the save.

**Second risk:** the shimmer animates with time; any frame-time drift between the two renders would move every crest's
glow. Both frames use frame time 0 and Reduce Motion off, and the byte-for-byte comparison catches drift.

## Complexity tracking

None.

## Amendments (analyze, 2026-12-22)

Every signature the plan names was found in the committed source (research §0). Findings, resolved in tasks.md:

- **F1 (MEDIUM):** T-008's parity cases now are the spec's (pw-001 at twist 0 with 3 moves invalid, 2 and 4 valid;
  pw-021 at its start with 1 move invalid, 3 valid).
- **C1 (LOW):** T-014 also accepts a save of exactly 65,536 bytes (spec Edge Cases).
- **C2 (LOW):** T-012 also covers a restored solved save (`levelEnded`) and a restored out-of-moves save
  (`budgetExhausted`, commit judged, restart accepted).
- **U1 (LOW):** T-006 measures Phase Prism's packet distances over allowed-list indices, as `dialSteps` does, and keeps
  the caller's `moves ≥ distance` check.
