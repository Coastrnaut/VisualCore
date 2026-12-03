# Implementation Plan: R03-G02-08 — Ripple Clockwork: Persistence, privacy and offline paid completion

**Branch**: `r03-g02-08-persistence-privacy-and-offline-pai` (spec directory only; work on `main`) | **Date**:
2026-12-03 | **Spec**: [spec.md](spec.md)

## Summary

The feature gives Ripple Clockwork its experience core: the value the shared engine drives, digests, saves and
restores. Following the owner's reuse ruling (2026-12-03), the game-independent parts of Harmonic Helix's R03-G01-08
persistence are lifted into VisualCore first, and both games then use them:

- **Shared, VisualCoreSimulation** (`KeptSolutions.swift`): `TraceableAction` (how an action moves the undo stack),
  `ActionTrace<Action>` (the effective-action trace of a play), `KeptSolution<Action>`, `KeptSolutions` (keep rule,
  bound 64, reconciliation by a caller's replay check) and `SolutionWatch<Action>` (the watching cursor and its
  "Step p of n" text).
- **Shared, VisualCorePersistence** (`StrictJSON.swift`): the strict readers of a checked decode (a JSON integer that
  is not a boolean or fraction, a JSON boolean, an object with exactly given keys), canonical bytes (sorted keys) and
  the size check before parsing.
- **Shared, VisualCoreExperience** (`PuzzleSaveForm.swift`): `PuzzleCodePrefix`, `PuzzleSaveRefusal<Game>` (the eight
  refusal cases with `code` = `<prefix>.save.<case>`), `PuzzleRuleCode<Game>` (`<prefix>.locked`, `.no-solution`,
  `.watch-end`, `.watching`, `.not-whole`, `.<reason>`) and the guide settings' JSON form
  (`GuideSettings.jsonObject`, `GuideSettings.decode(jsonObject:)`).
- **Shared, VisualCoreTestSupport** (`SourcePrivacyAudit.swift`): the forbidden imports and tokens, comment stripping,
  `findings(source:)` and `scan(directory:)`; test-only (never linked by the app, so the denylist words never ship).
- **Harmonic Helix adopts** them through typealiases and constrained extensions; its save bytes, digests, refusal
  codes, fixtures and every test stay unchanged (the proof).
- **Ripple Clockwork:** `RippleClockworkSolutions.swift` (Core: the action's trace kind, the kept-solution typealiases
  and the replay check), the checked restore `RippleClockworkPlay.init?(level:restoring:)` (Core; the aided flag
  belongs to the experience core, not the play), `RippleClockworkSave.swift` and
  `RippleClockworkExperienceCore.swift` (Scene: schema 2, migration 1 → 2,
  14 controls, digest `r03-g02.ripple-clockwork.v2`, the core-owned hint ladder and aided flag, watching, outcome),
  host and simulator tests and the persistence stills.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency). No GLSL change.
- **Dependencies:** RippleClockworkScene already has VisualCoreExperience and VisualCoreDiagnostics and gains
  `VisualCorePersistence` (`MigrationChain`, `StrictJSON`). RippleClockworkCore already has VisualCoreSimulation.
  The Ripple and Helix CoreTests gain `VisualCoreTestSupport` (the shared audit). Helix Scene already has
  VisualCorePersistence.
- **Storage:** the shared `SavedStateStore` through the engine; the game writes only its payload.
- **Testing:** Swift Testing on the host (`swift test`) and on sim-27.2 / sim-26.5 via `scripts/xcodebuild_package.py`;
  `ExperienceConformance.run` for the shared checks; Helix's regression script for the adoption proof.
- **Target platform:** iOS 26+ (app), macOS 15 host tests.
- **Performance goals:** save plus restore of the largest save < 1 s on the host (measured, not asserted on CI).
- **Constraints:** payload ≤ 64 KiB; kept solution ≤ 64 actions; no clock, random source or network.
- **Scale:** 100 levels; ≤ 100 kept solutions of ≤ 17 honest actions (budgets 6 … 16).
- **Memory budget:** the core holds one catalog (shared, cached per process), one play, one trace of at most the
  accepted pushes since the level opened, ≤ 100 kept solutions (≤ 6,400 actions) and one watching copy: well under
  1 MiB.

## Constitution Check

| Principle | Status |
|---|---|
| One app, registered experiences (I) | Pass: no target; registration is X-R03-G02's. |
| Launch scope, no placeholders (II) | Pass: real rules, real catalog, real renderer stills. |
| Money: one non-consumable, no ads (III) | Pass: the game never asks the store; the audit forbids store and ad APIs. |
| Visuals are code (IV) | Pass: stills from the GL renderer of R03-G02-05. |
| Implementation before devices (V) | Pass: device items tagged after ImplementationLock-100. |
| Evidence (IX) | Pass: run-check attestations only. |
| Reuse (XIII, owner ruling 2026-12-03) | Pass: shared pieces reused; Helix pieces lifted, not copied (D1, D3). |

The lift changes VisualCore and VisualCoreTestSupport sources but no existing shared behaviour (additions only), so no
ADR is needed (constitution XIII: an ADR is for changing a shared piece's behaviour). Post-design re-check: pass.

## Architecture and call flow

```text
            VisualCoreSimulation            VisualCorePersistence        VisualCoreExperience
        KeptSolutions.swift (A)             StrictJSON.swift (C)       PuzzleSaveForm.swift (C)
   TraceableAction, ActionTrace<A>,         integer, boolean,          PuzzleCodePrefix, PuzzleSaveRefusal<G>,
   KeptSolution<A>, KeptSolutions,          exactObject, canonical,    PuzzleRuleCode<G>, GuideSettings JSON
   SolutionWatch<A>                         parse(maxBytes:)
        │                │                        │                         │
        ▼                ▼                        ▼                         ▼
 RippleClockworkCore ──► RippleClockworkScene (Save, ExperienceCore) ──► engine (VisualCoreExperience)
 (Solutions, Play restore)                    ▲                           SavedStateStore, MigrationChain
 HarmonicHelixCore / Scene (adoption, E) ─────┘                           DigestBuilder, Conformance
 VisualCoreTestSupport: SourcePrivacyAudit (D) ◄── Ripple and Helix CoreTests (audit tests)
```

Restore: store → `MigrationChain` (1 → 2: `RippleClockworkSave.migrateOneToTwo`) →
`RippleClockworkExperienceCore.restore(payload:seed:)` → `RippleClockworkSave.decodeReconciling` (StrictJSON reads,
`ClockProgress.decode`, `RippleClockworkPlay(level:restoring:)`, `KeptSolutions.reconcile`) → core with an empty
trace, ladder level 0, the saved aided flag, play mode. The core keeps `aided` as its own Bool (the saved flag
or-ed with `ladder.aided` after each `hint.next`; cleared only by `level.open`), so no new shared `HintLadder`
initializer is needed and the shared API is unchanged by the restore (corrected at checklist).

Play: `apply(ExperienceAction)` → control id → whole-number check → watching guard → `RippleClockworkPlay.apply` →
on success `ActionTrace.record`, ladder reset (turn, set, shift, undo, redo, restart), and on a solving commit
`progress.recordSolve(id, unaided: !aided)` and `KeptSolutions.keeps` of the trace's solution after its replay check.

## Package dependency graph (changes only)

- `RippleClockworkScene` + `VisualCorePersistence`.
- `RippleClockworkCoreTests` + `VisualCoreTestSupport`, `VisualCoreExperience` (the audit's module).
- `HarmonicHelixCoreTests` + `VisualCoreTestSupport` (its audit forwards to the shared one).
- `VisualCoreTestSupportTests` covers `SourcePrivacyAudit`; `VisualCoreSimulationTests`, `VisualCorePersistenceTests`
  and `VisualCoreExperienceTests` cover the other shared files.

## Project structure and file ownership (one writer per file)

```text
Packages/VisualCore/Sources/VisualCoreSimulation/KeptSolutions.swift            (new, agent A)
Packages/VisualCore/Sources/VisualCorePersistence/StrictJSON.swift              (new, agent C)
Packages/VisualCore/Sources/VisualCoreExperience/PuzzleSaveForm.swift           (new, agent C)
Packages/VisualCore/Sources/VisualCoreTestSupport/SourcePrivacyAudit.swift      (new, agent D)
Packages/VisualCore/Tests/VisualCoreSimulationTests/KeptSolutionsTests.swift    (new, agent B)
Packages/VisualCore/Tests/VisualCorePersistenceTests/StrictJSONTests.swift      (new, agent B)
Packages/VisualCore/Tests/VisualCoreExperienceTests/PuzzleSaveFormTests.swift   (new, agent B)
Packages/VisualCore/Tests/VisualCoreTestSupportTests/SourcePrivacyAuditTests.swift (new, agent D)
Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixSolutions.swift     (edit, agent E)
Packages/ExperiencesRound03/HarmonicHelix/Scene/HarmonicHelixSave.swift         (edit, agent E)
Packages/ExperiencesRound03/HarmonicHelix/Scene/HarmonicHelixExperienceCore.swift (edit, agent E)
Packages/ExperiencesRound03/HarmonicHelix/CoreTests/HarmonicHelixPrivacyAudit.swift (edit, agent E)
Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkSolutions.swift (new, agent F)
Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkPlay.swift      (edit: init?(level:restoring:), agent F)
Packages/ExperiencesRound03/RippleClockwork/Scene/RippleClockworkSave.swift     (new, agent G)
Packages/ExperiencesRound03/RippleClockwork/Scene/RippleClockworkExperienceCore.swift (new, agent G)
Packages/ExperiencesRound03/RippleClockwork/CoreTests/RippleClockworkSolutionsTests.swift (new, agent H)
Packages/ExperiencesRound03/RippleClockwork/CoreTests/RippleClockworkPrivacyAuditTests.swift (new, agent H)
Packages/ExperiencesRound03/RippleClockwork/SceneTests/RippleClockworkSaveTests.swift (new, agent I)
Packages/ExperiencesRound03/RippleClockwork/SceneTests/RippleClockworkExperienceCoreTests.swift (new, agent I)
Packages/ExperiencesRound03/RippleClockwork/SceneTests/Fixtures/save-fixtures.json (new, agent I)
Packages/ExperiencesRound03/RippleClockwork/ExperienceTests/RippleClockworkPersistenceStillTests.swift (new, agent J)
docs/apps/ripple-clockwork/stills-persistence/<runtime>/                        (lead)
```

The lead owns both `Package.swift` files, the API baseline, the package manifest of Helix, docs, stills, pins and the
ledger. Order: A, C, D (shared) with B drafting tests in parallel → lead installs and runs the shared host suites → E
(Helix adoption) and F, G (Ripple sources) with H, I, J (Ripple tests) in parallel → lead installs, pins, runs.

## Fail-closed paths

- More than 65,536 raw bytes → `tooLarge` before parsing; JSON that is not an object, extra or missing keys, mistyped
  values → `damaged`; a catalog failure → the engine's corrupt-save path (the shell offers Reset).
- `RippleClockworkPlay(level:restoring:)` returns nil for any out-of-range value; the save maps nil to `invalidPlay`
  or, when the same values with `playing` are valid, `statusMismatch`.
- A kept solution that does not replay is dropped and counted (reconciling decode) or refused `badSolution` (strict).
- A non-finite or fractional action value → `r03-g02.not-whole`; an undeclared control → the engine's refusal.
- `SolutionWatch` past its end → nil (`r03-g02.watch-end`); `ActionTrace` returns nil when its moves do not account
  for the state's moves spent (a play restored from a save).

## Numeric stability

Integers, booleans and fixed strings only. No floating point enters the save or the digest; action values are
converted from the engine's `Double` only after the whole-number check (finite, |v| ≤ 2^31, `v == v.rounded()`).

## Compile and test plan

1. Shared: `swift test --package-path Packages/VisualCore --filter
   'KeptSolutionsTests|StrictJSONTests|PuzzleSaveFormTests|SourcePrivacyAuditTests'`; `check_public_api.py --update`
   then `check_public_api.py` and `check_documented_api.py --sources Packages/VisualCore/Sources`.
2. Helix adoption: `swift test --package-path Packages/ExperiencesRound03 --filter HarmonicHelix` (save fixtures,
   digests and codes unchanged), `check_package_manifest.py --experience r03-g01.harmonic-helix --write`, then
   `harmonic_helix_regression.py --only sim27` and `--only sim26`.
3. Ripple host: `swift test --package-path Packages/ExperiencesRound03 --filter
   'RippleClockwork(Solutions|PrivacyAudit|Save|ExperienceCore)Tests'`; the save digests pinned after two agreeing
   runs.
4. Simulators: the Ripple suites plus `RippleClockworkPersistenceStillTests` on sim-27.2 and sim-26.5 with
   `TEST_RUNNER_VC_WRITE_STILLS`; `compare_stills.py --dir docs/apps/ripple-clockwork/stills-persistence`.
5. ci-local (`swift test --package-path Packages/ExperiencesRound03`), vc-host (`swift test --package-path
   Packages/VisualCore`), the reference regression in two chunks, script tests alone, docs.

No XcodeGen change: the app does not link Ripple Clockwork until X-R03-G02. Simulator matrix: sim-27.2 (interface
evidence), sim-26.5. Device automation: prepared, disabled until ImplementationLock-100 (T-device items only).

## Context lifecycle and CPU/renderer isolation

The experience core is pure (Scene target, no GL). The persistence still test builds its own GL host per test,
renders through the R03-G02-05 lit drawing, reads back, and destroys the host (checked for leaked GPU objects); the
core never touches a context. Truth (play, progress, kept solutions) never depends on the renderer.

## Pre-mortem: wave-mathematics visual complexity

*Failure imagined:* the restored mid-level still of rc-081 differs from the frame before saving. *Likely causes:* the
render reads presentation state that is not saved (camera, highlight, hint level, tick of the particle) or the
restored play's settings order differs. *Prevention:* the still test renders both frames from the play's settings
only (fixed tier, fixed framing camera, tick 0, no highlight), the save writes dial steps and ratio indices in level
order, and the test compares the two frames byte for byte before comparing runtimes. A second risk is the ripple
sheet's interference field amplifying a one-step difference into many pixels; the test therefore also checks the
play fingerprints are equal before rendering, so a pixel difference points at the renderer, not the save.

## Complexity tracking

None.
