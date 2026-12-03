# Implementation Plan: R03-G01-08 — Harmonic Helix: Persistence, privacy and offline paid completion

**Branch**: `r03-g01-08-persistence-privacy-and-offline-pai` (spec directory only; work on `main`) | **Date**:
2026-12-03 | **Spec**: [spec.md](spec.md)

## Summary

The feature gives Harmonic Helix its experience core: the value the shared engine drives, digests, saves and
restores. It adds the kept-solution model and a checked play restore to `HarmonicHelixCore`, and the saved state
(schema 2, migration 1 → 2), the experience core (controls, digest, snapshot, restore, watching, outcome) to
`HarmonicHelixScene`. A privacy audit test scans the game's sources. It adds no target and changes no VisualCore or
VisualCoreRendering source.

- **Core (pure):** `HelixSolutions` (effective-action trace of a winning play, keep rule, reconciliation by replay)
  and `HarmonicHelixPlay.init(level:restoring:)` (a play at a stored state after re-checking it).
- **Scene (pure):** `HelixSave` (schema 2 form, canonical JSON, decode with typed refusals, the 1 → 2 step) and
  `HarmonicHelixExperienceCore` (`ExperienceCore`: 12 controls, digest `r03-g01.harmonic-helix.v2`, snapshot, restore,
  watching, outcome `level-solved` / `level-failed`).
- **Tests:** host suites for solutions, save, migration, core and the privacy audit; a simulator suite repeating them
  and the persistence stills.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency). No GLSL change.
- **Dependencies:** Scene already has `VisualCoreExperience` (`ExperienceCore`, `ExperienceAction`, `ActionResult`,
  `ExperienceOutcome`) and gains `VisualCorePersistence` (`MigrationChain`) and `VisualCoreDiagnostics`
  (`DigestBuilder`) if they are not re-exported (checked at implement). Core is unchanged in dependencies.
- **Storage:** the shared `SavedStateStore` through the engine; the game writes only its payload.
- **Testing:** Swift Testing on the host (`swift test`) and on sim-27.2 / sim-26.5 via `scripts/xcodebuild_package.py`;
  `ExperienceConformance.run` for the shared eight checks.
- **Target platform:** iOS 26+ (app), macOS 15 host tests.
- **Performance goals:** restore of the largest save < 1 s on the host (measured, not asserted on CI).
- **Constraints:** payload ≤ 64 KiB; kept solution ≤ 64 actions; no clock, random source or network.
- **Scale:** 100 levels; ≤ 100 kept solutions of ≤ 33 honest actions.

## Constitution Check

| Principle | Status |
|---|---|
| One app, registered experiences (I) | Pass: no target; registration is X-R03-G01's. |
| Launch scope, no placeholders (II) | Pass: real rules, real catalog, real renderer stills. |
| Money: one non-consumable, no ads (III) | Pass: the game never asks the store; the audit forbids store and ad APIs. |
| Visuals are code (IV) | Pass: stills from the GL renderer. |
| Implementation before devices (V) | Pass: device items tagged after ImplementationLock-100. |
| Evidence (IX) | Pass: run-check attestations only. |
| Reuse, shared pieces unchanged (XIII) | Pass: store, migration chain, digest builder and progress reused; no ADR. |

Post-design re-check: unchanged (pass).

## Project Structure

```text
Packages/ExperiencesRound03/HarmonicHelix/
  Core/HarmonicHelixSolutions.swift            (new, agent A)
  Core/HarmonicHelixPlay.swift                 (edit: init(level:restoring:), lead)
  Core/HarmonicHelixPrivacyAudit.swift         (new, agent D)
  Scene/HarmonicHelixSave.swift                (new, agent B)
  Scene/HarmonicHelixExperienceCore.swift      (new, agent B)
  CoreTests/HarmonicHelixSolutionsTests.swift  (new, agent C)
  CoreTests/HarmonicHelixPrivacyAuditTests.swift (new, agent D)
  SceneTests/HarmonicHelixSaveTests.swift      (new, agent C)
  SceneTests/HarmonicHelixExperienceCoreTests.swift (new, agent C)
  SceneTests/Fixtures/save-fixtures.json       (new, agent C)
  ExperienceTests/HarmonicHelixPersistenceStillTests.swift (new, agent D)
docs/apps/harmonic-helix/stills-persistence/<runtime>/ (lead)
```

Lead owns `Package.swift`, `HarmonicHelixPlay.swift`, docs, stills and the ledger. Call order of a restore: store →
`MigrationChain` (1 → 2) → `HarmonicHelixExperienceCore.restore(payload:seed:)` → `HelixSave.decode` →
`HarmonicHelixPlay(level:restoring:)` → `HelixSolutions.reconcile`.

## Complexity Tracking

None.
