# Implementation Plan: R03-G05-08 — Color Alchemy Spires: Persistence, privacy and offline paid completion

**Branch**: `r03-g05-08-persistence-privacy-and-offline-pai` (spec directory only; work on `main`) | **Date**:
2026-12-05 | **Spec**: [spec.md](spec.md)

## Summary

This feature gives Color Alchemy Spires its experience core: the value that the shared engine drives, digests,
saves and restores. It is the fifth game to get one and the fourth on `PuzzleSession`, so the plan starts from what
the earlier three would otherwise share by copy.

**Reused unchanged.** The whole puzzle family: `PuzzleSave<Game>` and `PuzzleSession<Game>` over `PuzzleGame` and
`PuzzleSessionGame`, `PuzzleSaveParts`, `PuzzleCoreParts`, `PuzzleSaveRefusal`, `PuzzleRuleCode`, `KeptSolution`,
`KeptSolutions`, `ActionTrace`, `PuzzleWatching`, `SolutionWatch`, `StrictJSON`, `GuideSettings.jsonObject`,
`HintLadder`, `LevelProgress` (here `SpireProgress`), `CurriculumText.canonicalInteger`, and `SourcePrivacyAudit` in
test support.

**Lifted into VisualCore (owner ruling of 2026-12-03, research D1, additions only).** Three copies that Prism
Symphony, Ripple Clockwork and Harmonic Archipelago each hold and that Spires would copy a fourth time:
- **L1** `PuzzleExperienceCore` (VisualCoreExperience): the experience-core shell around a `PuzzleSession` — the
  `ExperienceCore` members and the read-only views — as default implementations of a protocol.
- **L2** `KeptSolutions.verifies(_:levelID:fresh:apply:solvedMoves:)` and `reconcile(_:levels:verifies:)`
  (VisualCoreSimulation): the kept-solution replay and the catalog reconciliation.
- **L3** `PlayRestoreCheck` (VisualCoreSimulation) and `PuzzleSaveRefusal.check(_:)` (VisualCoreExperience): the
  restore verdict and its refusal.

**Adoption.** Prism, Ripple and Archipelago adopt L1–L3 with every save byte, digest, refusal code, control list,
public name and test unchanged. Harmonic Helix keeps its own core and is not touched.

**Color Alchemy Spires.**
- Core: `ColorAlchemySpiresSolutions.swift` (trace kind, typealiases, replay through L2) and, in
  `ColorAlchemySpiresPlay.swift`, the commit rule as a static function, `restoreCheck`, `init?(level:restoring:)` and
  `SpireStatus(canonicalText:)`.
- Scene: `ColorAlchemySpiresSave.swift` (codes, catalog cache, `ColorAlchemySpiresGame`, the save typealias) and
  `ColorAlchemySpiresExperienceCore.swift` (13 controls, the digest domain, a `PuzzleExperienceCore`).
- Host and simulator tests, the save fixtures and the persistence stills.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency). No GLSL change.
- **Dependencies:**
  - `ColorAlchemySpiresScene` gains `VisualCorePersistence`; it already has VisualCoreExperience,
    VisualCoreSimulation and VisualCoreDiagnostics.
  - `ColorAlchemySpiresCore` already has `VisualCoreSimulation` (`KeptSolutions`, `PlayRestoreCheck`).
  - `ColorAlchemySpiresCoreTests` gain `VisualCoreTestSupport` (the shared audit); `ColorAlchemySpiresSceneTests`
    gain `VisualCorePersistence`.
- **Storage:** the shared `SavedStateStore` through the engine; the game writes only its payload.
- **Testing:** Swift Testing on the host (`swift test`), and on sim-27.2 / sim-26.5 through
  `scripts/xcodebuild_package.py`. `ExperienceConformance.run` covers the shared checks.
- **Target platform:** iOS 26+ (app); macOS 15 host tests.
- **Performance goals:** save plus restore of the largest save under 1 s on the host (measured, not asserted on CI).
- **Constraints:** payload ≤ 64 KiB (largest computed below 40 KB, research D10); kept solution ≤ 64 actions; no
  clock, random source or network.
- **Scale:** 100 levels; at most 100 kept solutions of at most 14 honest actions each (budgets 5 … 13, 648 in all).
- **Memory budget:** one catalog (cached per process), one play, one trace, at most 100 kept solutions (≤ 6,400
  actions) and one watching copy: well under 1 MiB.

## Constitution Check

| Principle | Status |
|---|---|
| One app, registered experiences (I) | Pass: no target; registration belongs to X-R03-G05. |
| Launch scope, no placeholders (II) | Pass: real rules, the real catalog, real renderer stills. |
| Money: one non-consumable, no ads (III) | Pass: the game never asks the store; the audit forbids store and ad APIs. |
| Visuals are code (IV) | Pass: stills come from the GL renderer of R03-G05-05. |
| Implementation before devices (V) | Pass: device items are tagged for after ImplementationLock-100. |
| Evidence (IX) | Pass: run-check attestations only. |
| Reuse (XIII, owner ruling 2026-12-03) | Pass: the family is reused; the three copies are lifted. |

The lifts add shared sources and move identical code behind defaults; no shared behaviour changes, so no ADR is
needed (constitution XIII asks for one only when a shared piece's behaviour changes). Post-design re-check: pass.

## Architecture and call flow

```text
     VisualCoreSimulation                               VisualCoreExperience
  KeptSolutions (+ verifies, reconcile: A),         PuzzleSave, PuzzleSession, PuzzleCoreParts,
  PlayRestoreCheck (new: A), PuzzleWatching         PuzzleExperienceCore (new: A), PuzzleSaveRefusal.check (A)
          │                                                       │
          ▼                                                       ▼
  ColorAlchemySpiresCore ──────────► ColorAlchemySpiresScene (Save, ExperienceCore: F) ──► engine: SavedStateStore,
  (Solutions, Play restore: E)                                                             MigrationChain, Digest
  PrismSymphonyScene/Core, RippleClockworkScene/Core, HarmonicArchipelagoScene/Core (C, D): adopt L1–L3
  VisualCoreTestSupport: SourcePrivacyAudit ◄── ColorAlchemySpiresCoreTests (G)
```

**Restore:** the store hands the payload to `MigrationChain` (1 → 2 by `PuzzleSave.migrateOneToTwo`); the defaulted
`restore(payload:seed:)` calls `PuzzleSession.restore`, which calls `ColorAlchemySpiresSave.decodeReconciling`; that
uses `ColorAlchemySpiresGame.state(from:level:)` (stack and status parsing, then `restoreCheck` and
`PuzzleSaveRefusal.check`) and `SpireSolutions.reconcile`. The result is a core with an empty trace, ladder level 0,
the saved aided flag, in play mode.

**Play:** the defaulted `apply` calls `PuzzleSession.apply(_:controls:playAction:)`: declared controls, whole
numbers, the watching guard, then `ColorAlchemySpiresGame.perform` (the play's `apply`), the trace, the ladder reset,
and on a solving commit `recordSolve(id, unaided: !aided)` and `KeptSolutions.merge`.

## Package dependency graph (changes only)

- `ColorAlchemySpiresScene` + `VisualCorePersistence`.
- `ColorAlchemySpiresCoreTests` + `VisualCoreTestSupport`.
- `ColorAlchemySpiresSceneTests` + `VisualCorePersistence`.
- `VisualCoreSimulationTests` and `VisualCoreExperienceTests` cover the lifted pieces.

## Project structure and file ownership (one writer per file)

```text
Packages/VisualCore/Sources/VisualCoreExperience/PuzzleExperienceCore.swift        (new, agent A)
Packages/VisualCore/Sources/VisualCoreExperience/PuzzleSaveForm.swift             (edit: refusal check, agent A)
Packages/VisualCore/Sources/VisualCoreSimulation/PlayRestoreCheck.swift           (new, agent A)
Packages/VisualCore/Sources/VisualCoreSimulation/KeptSolutions.swift              (edit: verifies, reconcile, A)
Packages/VisualCore/Tests/VisualCoreExperienceTests/PuzzleExperienceCoreTests.swift (new, agent B)
Packages/VisualCore/Tests/VisualCoreSimulationTests/KeptSolutionsReplayTests.swift (new, agent B)
Packages/VisualCore/Tests/VisualCoreSimulationTests/PlayRestoreCheckTests.swift   (new, agent B)
Packages/ExperiencesRound03/PrismSymphony/{Core/PrismSymphonySolutions,Core/PrismSymphonyPlay,
  Scene/PrismSymphonySave,Scene/PrismSymphonyExperienceCore}.swift                (edit, agent C)
Packages/ExperiencesRound03/RippleClockwork/{Core/RippleClockworkSolutions,Core/RippleClockworkPlay,
  Scene/RippleClockworkSave,Scene/RippleClockworkExperienceCore}.swift            (edit, agent C)
Packages/ExperiencesRound03/HarmonicArchipelago/{Core/HarmonicArchipelagoSolutions,Core/HarmonicArchipelagoPlay,
  Scene/HarmonicArchipelagoSave,Scene/HarmonicArchipelagoExperienceCore}.swift    (edit, agent D)
Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresSolutions.swift (new, agent E)
Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresPlay.swift  (edit: restore, parser, E)
Packages/ExperiencesRound03/ColorAlchemySpires/Scene/ColorAlchemySpiresSave.swift (new, agent F)
Packages/ExperiencesRound03/ColorAlchemySpires/Scene/ColorAlchemySpiresExperienceCore.swift (new, agent F)
Packages/ExperiencesRound03/ColorAlchemySpires/CoreTests/ColorAlchemySpiresSolutionsTests.swift (new, agent G)
Packages/ExperiencesRound03/ColorAlchemySpires/CoreTests/ColorAlchemySpiresPlayRestoreTests.swift (new, agent G)
Packages/ExperiencesRound03/ColorAlchemySpires/CoreTests/ColorAlchemySpiresPrivacyAuditTests.swift (new, agent G)
Packages/ExperiencesRound03/ColorAlchemySpires/SceneTests/ColorAlchemySpiresSaveTests.swift (new, agent H)
Packages/ExperiencesRound03/ColorAlchemySpires/SceneTests/ColorAlchemySpiresExperienceCoreTests.swift (new, H)
Packages/ExperiencesRound03/ColorAlchemySpires/SceneTests/Fixtures/save-fixtures.json (new, agent H)
Packages/ExperiencesRound03/ColorAlchemySpires/ExperienceTests/ColorAlchemySpiresPersistenceStillTests.swift (new, I)
docs/apps/color-alchemy-spires/stills-persistence/<runtime>/                       (lead)
```

The lead owns `Packages/ExperiencesRound03/Package.swift`, the API baseline, the package manifests of Prism, Ripple
and Archipelago, docs, stills, pins and the ledger.

**Order:**
1. A writes the shared sources while B drafts their tests; the lead installs them and runs the shared host suites.
2. C and D (adoption) and E and F (Spires sources) work in parallel with G, H and I (Spires tests).
3. The lead installs, runs the adopters' unchanged suites, pins the Spires digests after two agreeing runs, then runs
   the simulators.

## Fail-closed paths

- **Size and shape:** more than 65,536 raw bytes → `tooLarge`, before parsing; JSON that is not an object, extra or
  missing keys, or mistyped values (a stack that is not an array of integers) → `damaged`; a catalog failure → the
  engine's corrupt-save path (the shell offers Reset).
- **Play:** `ColorAlchemySpiresPlay.restoreCheck` gives `invalidPlay` for a wrong stack count, a disc on a rock, a
  changed fixed spire, a plinth taller than the level, an unknown kind, a kind used more than its count, a tray that
  differs from the derived one, moves outside 0 … budget, a negative tick or an unparsable status; and
  `statusMismatch` when the status is not the commit status there. `init?(level:restoring:)` is nil unless `valid`.
- **Kept solutions:** one that does not replay is dropped and counted (reconciling decode) or refused `badSolution`
  (strict decode).
- **Actions:** a non-finite, fractional or too large value → `r03-g05.not-whole`; an undeclared control or a value
  outside its declared range → the engine's refusal; a cell or kind the level lacks → the play's own refusal
  (`r03-g05.unknownControl`, `r03-g05.unknownKind`, `r03-g05.rock`, `r03-g05.fixedSpire`).
- **Watching and trace:** past the end → `r03-g05.watch-end`; `ActionTrace` returns nil when its moves do not account
  for the state's moves spent (a play restored from a save), so a solve right after a restore keeps no solution until
  a new trace exists.

## Numeric stability

The save and the digest hold integers, booleans and fixed strings only, never floating point. Action values are
converted from the engine's `Double` only after the shared whole-number check (finite, |v| ≤ 2³¹, integral). Hues
are `HueStep` values in Z₁₂; the save stores disc kinds, never hues, so no modular arithmetic is stored.

## Compile and test plan

1. **Shared:** `swift test --package-path Packages/VisualCore --filter
   'PuzzleExperienceCoreTests|KeptSolutionsReplayTests|PlayRestoreCheckTests|PuzzleSave|PuzzleSession'`;
   `check_public_api.py --update`, then `check_public_api.py`, then `check_documented_api.py --sources
   Packages/VisualCore/Sources`.
2. **Adoption:** `swift test --package-path Packages/ExperiencesRound03 --filter
   'PrismSymphony|RippleClockwork|HarmonicArchipelago'` (fixtures, digests, codes and control lists unchanged);
   `check_package_manifest.py --experience <id> --write` for the three games; one sim-27.2 pass of their experience
   suites (their presenters read the cores).
3. **Spires host:** `swift test --package-path Packages/ExperiencesRound03 --filter
   'ColorAlchemySpires(Solutions|PlayRestore|PrivacyAudit|Play|Save|ExperienceCore)Tests'`; pin the save digests after
   two agreeing runs.
4. **Simulators:** the Spires suites plus `ColorAlchemySpiresPersistenceStillTests` on sim-27.2 and sim-26.5 with
   `TEST_RUNNER_VC_WRITE_STILLS` in the environment; `compare_stills.py --dir
   docs/apps/color-alchemy-spires/stills-persistence`.
5. **Closing:** ci-local and vc-host; the reference regression in two chunks; the script tests alone; docs; the
   catalog check last.

There is no XcodeGen change: the app does not link Color Alchemy Spires until X-R03-G05.
- **Simulator matrix:** sim-27.2 (interface evidence) and sim-26.5.
- **Device automation:** prepared, and disabled until ImplementationLock-100 (the device-tagged tasks only).
- **Deterministic fixture format:** `SceneTests/Fixtures/save-fixtures.json`, schema 1, with `saves` (name, the
  actions that build the core, the pinned digest and payload SHA-256), `migrations` (name, schema 1 progress object,
  expected level) and `malformed` (name, payload text or a recipe, expected refusal code), as Archipelago's.

## Context lifecycle and CPU/renderer isolation

The experience core is pure: it lives in the Scene target and uses no GL. The persistence still test builds its own
GL host per test, renders through the R03-G05-05 lit drawing, reads back and destroys the host (checked for leaked GPU
objects). Truth (play, progress, kept solutions) never depends on the renderer.

## Pre-mortem: Chromatic logic visual complexity

**Failure imagined:** the restored cas-081 still differs from the frame before saving.

**Likely causes:**
- The frame reads presentation state that is not saved: the camera orbit, a carried disc, an armed tray kind, the
  selection highlight, the beat or the clue switch.
- The restored stacks are reordered (sorted, or bottom and top swapped). Every disc turns the beam that crosses its
  height by its kind's transfer, h_next = (h + δ) mod 12, so a swapped two-high stack on cas-081 changes which disc a
  beam at height 1 meets; the beam then arrives with a different hue and every downstream tube, glow and target
  crystal changes colour.
- The tray is derived from a different stack list than the one drawn, so the tray pads show the wrong disc counts.

**Prevention:**
- Both frames are rendered from the play's state only: tier 0, the framing camera, beat 0, no selection or carry,
  clues off.
- The save writes each stack bottom to top in cell order and never sorts; the tray is never stored, only derived.
- The test compares the play fingerprints (which cover the stacks in order and the tray) before rendering, so a pixel
  difference points at the renderer, not the save.

**Second risk:** the twelve hues sit close together on the wheel (30° apart), so a one-step hue error is a subtle
colour shift rather than an obvious one; the byte-for-byte still comparison and the equal fingerprints catch it where
the eye would not.

## Analysis amendments (2026-12-05)

- P1 (plan): US1/AC1 and clarification 6 named cas-023 as the mid-level example with a two-high stack; cas-023 is one
  disc high with a 2-move witness. Both now name cas-081 after the first 3 moves of its witness (height 2, a 6-move
  witness), the same state as the restored still (catalog checked, research §0).

- A1 (analysis): research D1 made `qualityTier` a settable protocol requirement and defaulted `qualityTiers` and
  `setQualityTier`; the contract keeps all three per game. Research now matches the contract, and the default
  `reset` replaces only `session`.
- A2 (analysis): `ColorAlchemySpiresPlayRestoreTests` added to the spec's file list and the quickstart filter; the
  quickstart's shared filter now includes `PuzzleSave|PuzzleSession`, as the compile plan does.
- A3 (analysis): T-R03G0508-026 names the four earlier games' privacy audits (SC-R03G0508-005).

## Complexity tracking

None.
