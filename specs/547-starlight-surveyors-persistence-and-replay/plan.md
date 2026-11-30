# Implementation Plan: R02-G25-07 — Starlight Surveyors: persistence and replay

**Branch**: `547-starlight-surveyors-persistence-and-replay` (spec directory only; work on `main`) | **Date**:
2026-11-30 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/547-starlight-surveyors-persistence-and-replay/spec.md`

## Summary

Make Starlight Surveyors' saves reconcilable on Crystal Quarry's feature-537 pattern: results gain the winning trace
(the turns, zooms and locks of the winning play's effective actions, in the order accepted, every undone action, every
lock taken back by an unlock with that unlock and every undone failed commit left out, then the one `commit`) and
`verified`; `StarlightSurveyorsReconciliation` replays each trace on its certified level on restore and drops results
that do not verify; the adapter writes snapshot schema 3 (`{level, mode, progress, records, sound, tutorial}`) with a
2 → 3 migration and digest domain `"r02-g25.starlight-surveyors.v3"`, adds replay (`replay.start/step/stop`, mode
`replay(level)`, one step per trace action, the commit step judging the locked poses and the constellations
crystallizing) and `settings.sound`; the presenter announces dropped results, replay steps and the replay refusals and
applies the saved sound choice in place of R02-G25-06's presenter-held one; the panel gains replay controls. Research:
[research.md](research.md). Data: [data-model.md](data-model.md). API: [contracts/api.md](contracts/api.md).
Quickstart: [quickstart.md](quickstart.md).

## Technical Context

**Audit (2026-11-30, read-only)**: the committed adapter (`StarlightSurveyorsExperienceCore`, features 543 … 546)
writes snapshot schema 2 `{"level", "mode", "progress", "records", "tutorial"}` (sorted keys, `tutorial` optional on
decode) with `MigrationChain(currentVersion: 2)` and the step 1 → 2 (`migratedToSchemaTwo(_:)`), digests
`"r02-g25.starlight-surveyors.v2"` (level number, play fingerprint, progress, mode), declares thirteen controls
(`gimbal.turn` … `tutorial.dismiss`), refuses a restore as `StarlightSurveyorsRestoreRefusal` (`damaged`,
`levelNumber(n)`, `kernel(error)`) and restores by `StarlightSurveyorsPlay.replay(level:records:)` on the certified
level (`generated(number:)`, cached once per process in a `Mutex`; `freshPlay(of:)` begins and dismisses the tutorial;
`playedLevel(of:mode:)` gives the practice copy in practice). `==` compares level, play, progress, mode and tutorial.
`StarlightSurveyorsProgress` (feature 545) holds `solved: [Int: Result]` (`Result(actionsSpent, stars)`, internal
memberwise init used by `StarlightSurveyorsProgressionCoreTests`) and `frontier`, encodes the solved levels through a
private `Entry {actionsSpent, level, stars}` sorted by level, refuses damaged progress in its decoder (there is no
`isValid`), records with `record(level:actionsSpent:certified:mode:)` (mode required; replaces only on fewer actions
spent, then more stars), and exposes `stars(actionsSpent:certified:)`, `actionsSpent(_:)` (every accepted turn and zoom
record, undone ones included, a redo record 0) and `certifiedLength(_:)` (the solution moves' turns and zooms, locks
excluded); `StarlightSurveyorsMode` is campaign, practice and `daily(level)` with `budget(base:)`, `awardsStars`,
`opensLevels` (campaign only), `isValid` and an explicit Codable form `{"mode"[, "level"]}`. The kernel
(`StarlightSurveyorsPlay`, feature 541): `StarlightSurveyorsAction` is `turn(axis, step)`, `zoom(step)`, `lock`,
`unlock`, `commit` (synthesized Codable, as in the witness files: `{"turn": {"_0": a, "_1": s}}`); `apply(_:expecting:)`
accepts only while `playing`, judges a turn or zoom by the pose alone (`changed(_:pose:locks:by:)`: axis turnable, y
within ±17, zoom inside the level's list), spends 1 only for turn and zoom (`.budget` past the level's budget), a lock
appends the pose (`.action("lock")` with every checkpoint locked), an unlock drops the last lock (`.action("unlock")`
with none), the commit ends the play `won` or `failed`; every accepted action or commit pushes one undo moment and
clears the redo stack, `undo()` works in playing and failed and restores the play's own `actionsSpent`, `redo()` in
playing (a redone commit fails again; a won play is final); the fingerprint is the SHA-256 of `{"actions", "failure",
"level", "locks", "pose", "schema", "stage"}` (no record history). The budget is 1 … 24 (`StarlightSurveyorsLevel.
budgets`), the campaign budgets 8 … 19; the solver settles at most 486,031 states per search
(`StarlightSurveyorsSolver.workBound`) and `StarlightSurveyorsSolver.actions(_:)` turns the certified moves into play
actions with a final `commit`; the 100 witnesses hold 5 … 12 actions (840: 390 turns, 110 zooms, 240 locks, 100
commits; 12 on levels 82, 87, 92 and 97) and actions + 1 (+ 1 on the tutorial levels 1 … 3) fingerprints (rechecked
2026-11-30). The presenter (feature 546) holds the sound choice in `StarlightSurveyorsMirror.soundOn` (off by default,
set by `setSound(on:)` from the Sound button, "saving it is R02-G25-07"), routes `StarlightSurveyorsFeedbackPlan`
through `route(_:)` into `feedbackLog`, sends through `send(_:_:port:)` and logs refusals in `refusalLog`;
`nativeActions` is `Set(Core.actionIDs)`; `StarlightSurveyorsFeedbackPlan.modeName(_:)` and the mirror's own
`modeName(_:)` switch over the three modes; `StarlightSurveyorsHints.hint(level:play:certified:)` feeds the core's
`hint(level:)`. The shared `SavedStateStore` (VisualCoreExperience) writes atomically, quarantines unreadable files
and reports `snapshot.newer-schema`; `MigrationChain` (VisualCorePersistence) runs the steps; both are reused unchanged
and no new target is needed. Feature 537's committed Crystal Quarry code (`CrystalQuarryReconciliation`, schema 3 with
`migratedToSchemaThree`, the replay branch of `apply`, `replayControls`, `actionRecordCount(_:)`, `canReplay(level:)`,
`checkReplayPrefix(_:trace:)`, `soundOn`, `reconciliationDropped`, the presenter's `saveSound(on:port:)`,
`startReplay`/`stepReplay`/`stopReplay`, `droppedText`/`droppedPlan`, `absorbSaved`/`absorbReplay`, the panel's
`replay`, `replay-step`, `replay-stop`, `replay-position`; commits a38f392e6 … 73790be67) is the model.
**Language/Version**: Swift 6. **Primary dependencies**: the Starlight Surveyors Core (play, records, progress,
certified catalog), VisualCoreExperience (snapshots, the shared store), VisualCorePersistence (`MigrationChain`). No new
package, target, GLSL, Objective-C++ or VisualCore API (no API baseline change). **Storage**: the one state file of the
shared store. **Seeds**: tests use seed 5_470 (+ group; 2_547 is `StarlightSurveyorsCatalogTests.noveltySeed`, 2_541
… 2_546, 2_548 and 2_556 other Starlight Surveyors tests'). **Testing**: host `swift test --package-path
Packages/ExperiencesRound02 --filter StarlightSurveyors`; simulator package tests on sim-27.2; app unit tests; the
reference regression in two chunks; script tests alone; each new test under 10 s (asserted locally only).
**Target platform**: iOS 27.x and 26.5 simulators now; devices after ImplementationLock-100. **Project type**: one
experience of the single app (Swift package code). **Performance (counted, never timed)**: a restore reconciles at
most 100 results, each a replay of at most 64 kernel actions on a fresh play (at most 6,400 actions, each turn, zoom
or lock one `StarlightSurveyorsSky.report` of at most 6 checkpoints; an honest save needs at most 100 × 31 = 3,100,
the certified traces at most 12); the levels come from the per-process cache, so only the first restore in a process
certifies them (at most 100 certifications, each search at most 486,031 states settled); `winningTrace` is one pass
over the play's records with no kernel step (at most the records' count of list operations); a restored replay is
checked by one pass over its records; `replay.step` applies one kernel action and counts the records once (a replay
holds at most 2 event records and 64 actions); the replay catalog test certifies the 100 levels once (10 groups of 10).
**Constraints**: no clock or random source in the state; the sound choice is snapshotted and in `==`, never digested;
the dropped count is in neither; a restored replay must be exactly the first actions of its level's verified trace, or
the payload is refused as `damaged`. **Scale/Scope**: 100 certified levels; 4 controls added (13 → 17).

No NEEDS CLARIFICATION remains. Three readings of the clarified spec are fixed here (research R2, R7, R13):
`winningTrace` takes the winning play and reads only its records (the kernel's actions name no piece or cell, so no
shadow replay is needed, unlike 537); "an undo removes the latest one" is the latest accepted action of any kind
(turn, zoom, lock, unlock or commit, the kernel's undo stack), so the net list holds unlocks and commits until the
take-backs are applied; and the existing `record(level:actionsSpent:certified:mode:)` and
`Result(actionsSpent:stars:)` stay (unverified, empty trace) beside the traced forms.

## Constitution Check

| Principle | Result |
|---|---|
| I Proven renderer only | PASS — no renderer change; the crystallization stays on the OpenGL ES → ANGLE → Metal path. |
| II App-neutral API | PASS — game code in ExperiencesRound02; the shared store and migration chain reused unchanged. |
| II-a Preserve the reference | PASS — the reference regression runs in two chunks (7 of 7). |
| III GPU lifecycle and threads | PASS — no GPU, lifecycle or thread change; the core stays a pure value type. |
| IV Host-testable | PASS — traces, reconciliation, migrations, replay and the sound setting in the Core, host-tested. |
| V Implementation before devices | PASS — a save surviving termination on hardware waits for D1–D3. |
| VI Evidence over assertion | PASS — reconciliation proves every kept score by replay; agent results retested. |
| VII Native, accessible UI | PASS — replay controls with labels, values and identifiers; refusals announced in words. |
| VIII Privacy | PASS — the save stays in the app's container; no network, accounts or identifiers. |
| IX Bounded input | PASS — trace bound 64, damaged and newer payloads refused, replay prefix checked. |
| X Licensing and provenance | PASS — original code and texts; no third-party asset or dependency added. |
| XI One app | PASS — the candidate experience only; no target, bundle or scheme. |
| XII One purchase, no advertising | PASS — tier free; nothing sold or shown. |
| XIII Code-driven visuals | PASS — no art, shader or model change. |

Determinism (fixed seeds, the date action and recorded actions only; the crystal fraction never moved into the state)
is checked under IV and IX. Post-design re-check: PASS (the data model and contract add no dependency, target or
public VisualCore name; the digest change is a game-local domain string; no type name from the app's dependency
audit denylist is introduced).

## Project Structure

```text
specs/547-starlight-surveyors-persistence-and-replay/
    plan.md, research.md, data-model.md, quickstart.md, contracts/api.md (this step); tasks.md (/speckit-tasks)

Packages/ExperiencesRound02/StarlightSurveyors/Core/StarlightSurveyorsProgress.swift
    edit  Result trace + verified; Entry keys; record(..., mode:, trace:); drop(level:); mode replay(level) (agent B)
Packages/ExperiencesRound02/StarlightSurveyors/Core/StarlightSurveyorsReconciliation.swift
    new   winningTrace(play), verifies(level:result:), reconcile(progress) (agent B)
Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsReconciliationTests.swift
    new   winningTrace with undo, redo, lock, unlock and an undone failed commit; every edit kind dropped (agent B)
Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsProgressTests.swift
    edit  traced records, ties keep the earlier trace, replay records nothing, Codable with traces (agent B)
Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/StarlightSurveyorsExperienceCore.swift
    edit  schema 3, migration 2 → 3, digest v3, traces, reconcile, replay, settings.sound, hint nil in replay (lead)
Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/StarlightSurveyorsScenarios.swift
Packages/ExperiencesRound02/StarlightSurveyors/scenario-manifest.json
    edit  wrong value counts of the four controls; manifest regenerated (UPDATE_SCENARIO_MANIFEST=1) (lead)
Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsExperienceCoreTests.swift
    edit  control list (13 → 17), schema 3, digest v3; schema 3, migrations, replay (lead)
Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsProgressionCoreTests.swift
    edit  schema 3, digest v3, 17 controls, newer-schema literals 3 → 4; 1 → 2 → 3 migration of every level (lead)
Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsPersistenceTests.swift
    new   500 round trips, 100 schema-1 and 100 schema-2 migrations, 200 honest and edited saves (agent C)
Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsReplayCatalogTests.swift
    new   every certified level won, its trace equal to the witness actions, replayed on its fingerprints (agent C)
Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/StarlightSurveyorsFeedbackPlan.swift
    edit  replay refusal words, modeName(.replay); a replay step planned like its action (lead)
Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsFeedbackPlanTests.swift
    edit  added cases for the three codes, the replay step, replay start and stop, a replayed win (lead)
Packages/ExperiencesRound02/StarlightSurveyors/Experience/StarlightSurveyorsPresenter.swift
Packages/ExperiencesRound02/StarlightSurveyors/Experience/StarlightSurveyorsControls.swift
    edit  replay buttons and position, dropped announcement, saved sound, mirror modeName(.replay) (lead)
Packages/ExperiencesRound02/StarlightSurveyors/ExperienceTests/StarlightSurveyorsExperienceIdentityTests.swift
Packages/ExperiencesRound02/StarlightSurveyors/ExperienceTests/StarlightSurveyorsAccessibilityTests.swift
    edit  schema version, digest and control list; the Sound button saves the choice (lead)
Packages/ExperiencesRound02/StarlightSurveyors/ExperienceTests/StarlightSurveyorsReplayTests.swift
    new   replay through the port, refusals in replay, dropped count once, restored sound on open (agent C)
docs/architecture/starlight-surveyors.md
Packages/ExperiencesRound02/README.md
docs/automatedtesting.md
README.md
    edit  schema 3, reconciliation, replay, sound setting, the new tests (lead)
```

The new Core file sits in `Core/` beside the kernel, where `StarlightSurveyorsInvariantTests` scans it for clock and
random tokens (it reads none). Files are picked up by path; no app file is added, so `xcodegen generate` is not
needed.

**Changed existing assertions** (clarification Q5, only these): `StarlightSurveyorsExperienceCoreTests` (`actionIDs`
and the count 13 → 17, `schemaVersion` 2 → 3, `digestDomain` v2 → v3, the manifest's control list),
`StarlightSurveyorsProgressionCoreTests` (`schemaVersion` and `digestDomain`, the control list and
`Core.controls.count` 13 → 17, `MigrationError.newerVersion(3)` → 4, the newer snapshot `schemaVersion: 3` → 4 with
`.newerSchema(found: 4, current: 3)`), `StarlightSurveyorsExperienceIdentityTests` (schema, digest, action ids),
`StarlightSurveyorsAccessibilityTests` (the Sound button's action, now `saveSound(on: !mirror.soundOn)`, and the
identifier names gaining the four replay identifiers; the tests that drive `setSound(on:)` keep it, the presentation
path), `StarlightSurveyorsFeedbackPlanTests` (added cases only: today it pins the record kinds, which do not change, not
the control list). `StarlightSurveyorsGestureControllerTests` and `StarlightSurveyorsGestureWiringTests`
(`nativeActions == Set(Core.actionIDs)`, both sides derived) do not pin the list and are not edited. The schema-2
payload's `,"tutorial":"lock"}` suffix check in `StarlightSurveyorsProgressionCoreTests` still holds (`"sound"` sorts
before `"tutorial"`).

**Dependency graph**: features 543 … 546 recorded (in code) → progress traces and reconciliation (B) → adapter
(schema 3, digest v3, replay, sound) → scenarios and manifest, feedback plan → presenter and panel → persistence and
replay catalog tests (C, against the contract from the adapter step) → simulator replay tests (C) → docs.
**Migration**: schema 2 → 3: every stored result gains an empty trace and `verified: false` (written in its schema-2
form), the sound choice is off, everything else is copied; schema 1 runs 545's step first. **Rollback**: revert the
feature's commits; a schema-3 save would then be reported as newer (`snapshot.newer-schema`) by the reverted build and
the opening state used, while the store keeps the file; the schema-2 shape is untouched, so nothing else needs
undoing. **CI**: the `ci` workflow's round02 half b filter already includes `StarlightSurveyors` (no new job); the
script tests and the steering validators run on every push; the simulator suite and the reference regression run
locally. The app's schema-example rule applies at R02-G25-09 (examples of schemas 1 and 2 registered then; until then
the app's AppModelTests are not part of this gate's follow-through).

## Implementation order

1. Baselines after R02-G25-06 is recorded (host, timing, round-two host chunks 1, 2, 3c, 3e, 3f).
2. Progress traces, `drop(level:)`, mode `replay(level)`, `StarlightSurveyorsReconciliation` and their host tests
   (agent B).
3. Adapter (schema 3, migration 2 → 3, digest v3, traces on a win, reconcile on restore, replay, `settings.sound`, the
   hint nil in replay), scenarios and regenerated manifest, the feedback plan's replay texts, and the changed
   assertions (lead).
4. Persistence and replay catalog tests (agent C, against the contract), retested by the lead.
5. Presenter and panel (replay buttons and position, dropped announcement, saved sound), identity and accessibility
   edits (lead); simulator replay tests (agent C) on sim-27.2.
6. Docs and the round-two host chunks (Starlight Surveyors runs in chunk 1, `VoxelOrigami|MyceliumArchitect|
   ErosionPainter|CrystalQuarry|StarlightSurveyors`).
7. No Stage One breakage (app unit, experiences, host full, rendering 26 and 27), reference regression chunks 1 and 2,
   script tests alone.
8. Converge, README, record.

## Parallel work

Implementation starts once R02-G25-06 is recorded. Agent B (progress traces, reconciliation and their tests) drafts
first in an isolated copy against the contract; the lead then edits the adapter, scenarios and manifest while agent C
writes the persistence and replay catalog tests against the contract; the lead wires the feedback plan, presenter and
panel; agent C writes the simulator replay tests with the presenter's exact texts in its brief. One writer per file;
agents do not build in the repository, commit or push; the lead runs every check, retests each agent result and
records only after every agent has reported.
