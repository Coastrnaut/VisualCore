# Implementation Plan: R02-G24-07 — Crystal Quarry: persistence and replay

**Branch**: `537-crystal-quarry-persistence-and-replay` (spec directory only; work on `main`) | **Date**:
2026-11-29 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/537-crystal-quarry-persistence-and-replay/spec.md`

## Summary

Make Crystal Quarry's saves reconcilable on Erosion Painter's feature-527 pattern: results gain the winning trace (the
splits and lifts still in the final plan, in the order accepted, each named by its piece's name cell, a
`select(plane)` before each split whose plane is not the one then selected, then the one `commit`) and `verified`;
`CrystalQuarryReconciliation` replays each trace on its certified level on restore and drops results that do not
verify; the adapter writes snapshot schema 3 (`{level, mode, progress, records, sound, tutorial}`) with a 2 → 3
migration and digest domain `"r02-g24.crystal-quarry.v3"`, adds replay (`replay.start/step/stop`, mode
`replay(level)`, one step per trace action, the commit step settling the plan and the lifted pieces rising) and
`settings.sound`; the presenter announces dropped results, replay steps and the replay refusals and applies the saved
sound choice in place of R02-G24-06's presenter-held one; the panel gains replay controls. Research:
[research.md](research.md). Data: [data-model.md](data-model.md). API: [contracts/api.md](contracts/api.md).
Quickstart: [quickstart.md](quickstart.md).

## Technical Context

**Audit (2026-11-29, read-only)**: the committed adapter (`CrystalQuarryExperienceCore`, features 533 and 534) writes
snapshot schema 1 `{"level", "records"}` with `MigrationChain(currentVersion: 1)` and no steps, digests
`"r02-g24.crystal-quarry.v1"` (level number, play fingerprint), declares ten controls (`plane.select` … `level.next`)
and refuses a restore as `CrystalQuarryRestoreRefusal` (`damaged`, `levelNumber(n)`, `kernel(error)`), restoring by
`CrystalQuarryPlay.replay(level:records:)` on the certified level (`generated(number:)`, cached once per process;
`freshPlay(of:)` begins and dismisses the tutorial); `CrystalQuarryRecord.Kind` is select, rotate, split, unsplit,
lift, unlift, commit, undo, redo and the five events; a record's action is the action as asked (`split(cell)` names
the tapped cell, not the piece), and its fingerprints are SHA-256 hashes, so the piece name of a split or lift and the
plane a rotate selects are known only by replaying against the level; `CrystalQuarryPlay.apply(_:expecting:)` accepts
an action only while `playing`, only split and lift spend, undo restores the play's own `actionsSpent` (works in
playing and failed), redo works in playing, a won play is final; the plan's splits are a stack (`unsplit` drops the
last, refused as `.action("unsplit lifted")` while a lifted piece holds a cell of the piece it divided) and its lifts a
sorted set of piece names; the budget is 1 … 24 (`CrystalQuarryLevel.budgets`); the solver judges at most 50,000 plans
(`CrystalQuarrySolver.workBound`), and `CrystalQuarrySolver.actions(_:_:)` turns the certified moves into play actions
with the same select-insertion rule the trace uses; the 100 witnesses hold 3 … 7 actions (59 selects in all, level 82
the longest) and actions + 1 (+ 1 on the tutorial levels 1 … 3) fingerprints (rechecked 2026-11-29). The shared
`SavedStateStore` (VisualCoreExperience) writes atomically, quarantines unreadable files (at most 3) and reports
`snapshot.newer-schema`; `MigrationChain` (VisualCorePersistence) runs the steps; both are reused unchanged and no new
target is needed. Feature 527's committed Erosion Painter code (`ErosionPainterReconciliation`, schema 3 with
`migratedToSchemaThree`, the replay branch of `apply`, `canReplay(level:)`, the replay prefix check in `restore`,
`soundOn`, `reconciliationDropped`, `replayControls`, the presenter's `startReplay`/`stepReplay`/`stopReplay`/
`saveSound`/`droppedText`) is the model. **Prerequisites recorded first** (specified, not yet in code on
2026-11-29): R02-G24-04 (feature 534: the presenter's `send` and `refusalLog`, the panel), R02-G24-05 (feature 535:
`CrystalQuarryProgress` with its results, frontier and stars rule, `CrystalQuarryMode` campaign, practice and daily,
`CrystalQuarryTutorialStep` with `tutorial.dismiss`, `level.select`, the mode controls, the codes `r02-g24.locked` and
`r02-g24.date`, snapshot schema 2 with the 1 → 2 step, digest domain v2, 15 controls, the hints) and R02-G24-06
(feature 536: `CrystalQuarryFeedbackPlan` with its sentences and `modeName`, the presenter's `route`, `feedbackLog`,
`setSound(on:)` and `CrystalQuarrySound`, the panel's labelled controls and Sound toggle,
`CrystalQuarryAccessibilityTests`). Builders on them: `CrystalQuarryProgress.swift` and the reconciliation extend
535's progress, mode and stars rule; the adapter extends 535's schema 2, migration chain, modes, tutorial and digest;
`CrystalQuarryFeedbackPlan.swift` extends 536's plan; the presenter extends 534's `send` and 536's route and sound; the
panel extends 536's labelled controls; the edited tests are 535's `CrystalQuarryProgressTests` and
`CrystalQuarryProgressionCoreTests` and 536's `CrystalQuarryFeedbackPlanTests` and `CrystalQuarryAccessibilityTests`.
**Language/Version**: Swift 6. **Primary dependencies**: the Crystal Quarry Core (play, records, plan, progress,
certified catalog), VisualCoreExperience (snapshots, the shared store), VisualCorePersistence (`MigrationChain`). No new
package, target, GLSL, Objective-C++ or VisualCore API (no API baseline change). **Storage**: the one state file of the
shared store. **Seeds**: tests use seed 5_370 (+ group; 2_537 is `CrystalQuarryCatalogTests.noveltySeed`, 2_535
feature 535's). **Testing**: host `swift test --package-path Packages/ExperiencesRound02 --filter CrystalQuarry`;
simulator package tests on sim-27.2; app unit tests; the reference regression in two chunks; script tests alone; each
new test under 10 s (asserted locally only). **Target platform**: iOS 27.x and 26.5 simulators now; devices after
ImplementationLock-100. **Performance (counted, never timed)**: a restore reconciles at most 100 results, each a replay
of at most 64 kernel actions on a fresh play (at most 6,400 actions, each split or lift one commit report of a lattice
of at most 12 × 10; an honest save needs at most 100 × 49 = 4,900, the certified traces at most 7 each); the levels
come from the per-process cache, so only the first restore in a process certifies them (at most 100 certifications,
each at most 50,000 plans judged); `winningTrace` replays the play's records once (at most the records' count of kernel
steps); a restored replay is checked by one pass over its records; `replay.step` applies one kernel action and counts
the records once (a replay holds at most 2 event records and 64 actions); the replay catalog test certifies the 100
levels once (10 groups of 10).
**Constraints**: no clock or random source in the state; the sound choice is snapshotted and in `==`, never digested;
the dropped count is in neither; a restored replay must be exactly the first actions of its level's verified trace, or
the payload is refused as `damaged`.

No NEEDS CLARIFICATION remains. Two readings of the clarified spec are fixed here (research R2, R7): `winningTrace`
takes the winning play (its records and its level), and the `actionsSpent ≤ budget` clause of clarification Q3 is not
applied, because 535's actions spent count undone splits and lifts and so can exceed the budget on an honest play.

## Constitution Check

| Principle | Result |
|---|---|
| II App-neutral API | PASS — game code in ExperiencesRound02; the shared store and migration chain reused unchanged. |
| II-a Preserve the reference | PASS — the reference regression runs in two chunks (7 of 7). |
| IV Host-testable | PASS — traces, reconciliation, migrations, replay and the sound setting in the Core, host-tested. |
| V Implementation before devices | PASS — a save surviving termination on hardware waits for D1–D3. |
| VI Evidence over assertion | PASS — reconciliation proves every kept score by replay; agent results retested. |
| VII Native, accessible UI | PASS — replay controls with labels, values and identifiers; refusals announced in words. |
| VIII Privacy | PASS — the save stays in the app's container; no network, accounts or identifiers. |
| IX Bounded input | PASS — trace bound 64, damaged and newer payloads refused, replay prefix checked. |
| XI One app | PASS — the candidate experience only; no target, bundle or scheme. |
| XII One purchase, no advertising | PASS — tier free; nothing sold or shown. |
| XIII Code-driven visuals | PASS — no art, shader or model change. |

Determinism (fixed seeds, the date action and recorded actions only; the lift fraction never moved into the state) is
checked under IV and IX. Post-design re-check: PASS (the data model and contract add no dependency, target or public
VisualCore name; the digest change is a game-local domain string).

## Project Structure

```text
Packages/ExperiencesRound02/CrystalQuarry/Core/CrystalQuarryProgress.swift
    edit  Result trace + verified; record(..., mode:, trace:); drop(level:); mode replay(level) (agent B)
Packages/ExperiencesRound02/CrystalQuarry/Core/CrystalQuarryReconciliation.swift
    new   winningTrace(play), verifies(level:result:), reconcile(progress) (agent B)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryReconciliationTests.swift
    new   winningTrace with undo, redo, unsplit, unlift, select and rotate; every edit kind dropped (agent B)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryProgressTests.swift
    edit  traced records, ties keep the earlier trace, replay records nothing, Codable with traces (agent B)
Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryExperienceCore.swift
    edit  schema 3, migration 2 → 3, digest v3, traces, reconcile, replay, settings.sound (lead)
Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryScenarios.swift
Packages/ExperiencesRound02/CrystalQuarry/scenario-manifest.json
    edit  wrong value counts of the four controls; manifest regenerated (UPDATE_SCENARIO_MANIFEST=1) (lead)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryExperienceCoreTests.swift
    edit  control list (15 → 19), schema 3, digest v3, newer-schema literal 4 / 3; schema 3, migrations, replay (lead)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryProgressionCoreTests.swift
    edit  replay and sound beside the modes; 1 → 2 → 3 migration of every level (lead)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryViewOrbitTests.swift
    edit  `schemaVersion == 2` → 3 only (lead)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryPersistenceTests.swift
    new   500 round trips, 100 schema-1 and 100 schema-2 migrations, 200 honest and edited saves (agent C)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryReplayCatalogTests.swift
    new   every certified level won, its trace equal to the witness actions, replayed on its fingerprints (agent C)
Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryFeedbackPlan.swift
    edit  replay refusal words, replay step, replay start and stop, dropped text, modeName(.replay) (lead)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryFeedbackPlanTests.swift
    edit  added cases for the three codes and the replay step (lead)
Packages/ExperiencesRound02/CrystalQuarry/Experience/CrystalQuarryPresenter.swift
Packages/ExperiencesRound02/CrystalQuarry/Experience/CrystalQuarryControls.swift
    edit  replay buttons and position, dropped announcement, saved sound (lead)
Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/CrystalQuarryExperienceIdentityTests.swift
Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/CrystalQuarryAccessibilityTests.swift
    edit  schema version and control list; the sound choice from the state (lead)
Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/CrystalQuarryReplayTests.swift
    new   replay through the port, refusals in replay, dropped count once, restored sound on open (agent C)
docs/architecture/crystal-quarry.md
Packages/ExperiencesRound02/README.md
docs/automatedtesting.md
README.md
    edit  schema 3, reconciliation, replay, sound setting, the new tests (lead)
```

The new Core file sits in `Core/` beside the kernel, where `CrystalQuarryInvariantTests` scans it for clock and random
tokens (it reads none). Files are picked up by path; no app file is added, so `xcodegen generate` is not needed.

**Changed existing assertions** (clarification Q5, only these): `CrystalQuarryExperienceCoreTests` (`actionIDs` and
the count 15 → 19, `schemaVersion` 2 → 3, `digestDomain` v2 → v3, the newer-schema literal 3 → 4, the manifest's
control list), `CrystalQuarryProgressionCoreTests` (schema 2 → 3 and the payload keys), `CrystalQuarryViewOrbitTests`
(`schemaVersion`), `CrystalQuarryExperienceIdentityTests` (schema, action ids), `CrystalQuarryAccessibilityTests`
(the control list and the presenter-held sound choice, now the state's `soundOn`), `CrystalQuarryFeedbackPlanTests`
(added cases only). `CrystalQuarryGestureControllerTests` (checks `Core.actionIDs.contains`) and
`CrystalQuarryGestureWiringTests` (`nativeActions == Set(Core.actionIDs)`, both sides derived) do not pin the list in
today's code; they are edited only if features 534 … 536 made them pin it (searched once R02-G24-06 is recorded).

**Dependency graph**: features 534, 535 and 536 recorded → progress traces and reconciliation (B) → adapter (schema 3,
digest v3, replay, sound) → scenarios and manifest, feedback plan → presenter and panel → persistence and replay
catalog tests (C, against the contract from the adapter step) → simulator replay tests (C) → docs. **Migration**:
schema 2 → 3: every stored result gains an empty trace and `verified: false` (written in its schema-2 form), the
sound choice is off, everything else is copied; schema 1 runs 535's step first. **Rollback**: revert the feature's
commits; a schema-3 save would then be reported as newer (`snapshot.newer-schema`) by the reverted build and the
opening state used, while the store keeps the file; the schema-2 shape is untouched, so nothing else needs undoing.
**CI**: the `ci` workflow's round02 half b filter already includes `CrystalQuarry` (no new job); the script tests and
the steering validators run on every push; the simulator suite and the reference regression run locally. The app's
schema-example rule applies at R02-G24-09 (examples of schemas 1 and 2 registered then).

## Implementation order

1. Baselines after R02-G24-06 is recorded (host, timing, round-two host chunks 1, 2, 3c, 3e, 3f).
2. Progress traces, `drop(level:)`, mode `replay(level)`, `CrystalQuarryReconciliation` and their host tests (agent B).
3. Adapter (schema 3, migration 2 → 3, digest v3, traces on a win, reconcile on restore, replay, `settings.sound`),
   scenarios and regenerated manifest, the feedback plan's replay texts, and the changed assertions (lead).
4. Persistence and replay catalog tests (agent C, against the contract), retested by the lead.
5. Presenter and panel (replay buttons and position, dropped announcement, saved sound), identity and accessibility
   edits (lead); simulator replay tests (agent C) on sim-27.2.
6. Docs and the round-two host chunks (Crystal Quarry runs in chunk 1, `VoxelOrigami|MyceliumArchitect|ErosionPainter|
   CrystalQuarry`).
7. No Stage One breakage (app unit, experiences, host full, rendering 26 and 27), reference regression chunks 1 and 2,
   script tests alone.
8. Converge, README, record.

## Parallel work

Implementation starts after R02-G24-04, 05 and 06 are recorded. Agent B (progress traces, reconciliation and their
tests) drafts first in an isolated copy against the contract; the lead then edits the adapter, scenarios and manifest
while agent C writes the persistence and replay catalog tests against the contract; the lead wires the feedback plan,
presenter and panel; agent C writes the simulator replay tests with the presenter's exact texts in its brief. One
writer per file; agents do not build in the repository, commit or push; the lead runs every check, retests each agent
result and records only after every agent has reported.
