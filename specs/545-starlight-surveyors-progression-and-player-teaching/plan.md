# Implementation Plan: R02-G25-05 — Starlight Surveyors: progression and player teaching

**Branch**: `545-starlight-surveyors-progression-and-player-teaching` (spec directory only; work on `main`) |
**Date**: 2026-11-29 | **Spec**: [spec.md](spec.md)

## Summary

Give Starlight Surveyors its teaching and progression, following Crystal Quarry's R02-G24-05 (feature 535) in the same
package: in the host-tested Core a hint rule from the current state (`StarlightSurveyorsHints.plan`: the commit when
the play's report already wins; the certified witness's next move while the pose and the locked poses equal those
after a prefix of the witness's moves and the actions left cover its remaining turns and zooms; the stuck text at once
when a locked checkpoint does not pass at its locked pose (`StarlightSurveyorsSolver.passes`); otherwise a bounded
breadth-first search over (pose, checkpoints locked) on the solver's rules within min(actions left, 8) turns and
zooms, at most 15,000 states settled) and its three levels (the kind of step, which gimbal and direction, zoom
direction or checkpoint, the exact step with the angle, zoom or pose it reaches), the failure explanation (depth,
edge, aperture, glare, unfinished in the level's own `failureDescription`), the tutorial steps (levels 1 … 3: aim,
lock, commit), progress with stars over turns and zooms, the daily level (× 9) and the practice mode (budget 24); the
adapter gains `level.select`, `mode.daily`, `mode.practice`, `mode.campaign` and `tutorial.dismiss` (8 → 13 controls),
`level.next` stops wrapping, the digest domain becomes `"r02-g25.starlight-surveyors.v2"` and the snapshot becomes
schema 2 with a migration from 1; the presenter shows the tutorial, hints (searched off the main actor with a
generation counter), the failure explanation, band, goal, stars and modes in the panel.
Research: [research.md](research.md). Data: [data-model.md](data-model.md). API: [contracts/api.md](contracts/api.md).
Quickstart: [quickstart.md](quickstart.md).

## Technical Context

**Audit (2026-11-29)**: the gate starts after R02-G25-04 is recorded (`5f25b0523 R02-G25-04 record: pass`).
`StarlightSurveyorsCore` (Core, Core/Content, Core/Presentation, CoreTests) and `StarlightSurveyorsExperience`
(Experience, ExperienceTests) exist in `Packages/ExperiencesRound02/Package.swift` and are linked by `project.yml`; no
new target. The generator sets the tutorial flag on levels 1 … 3; the adapter dismisses the kernel's tutorial stage at
opening (`StarlightSurveyorsExperienceCore.freshPlay(of:)`), and `StarlightSurveyorsExperienceCore.generated(number:)`
gives each level's certified `StarlightSurveyorsGeneratedLevel` (its `solution.moves`: the minimal plan as puzzle moves
— turns, zooms and locks, no commit; its `solution.actions`: the same as play actions, then `commit`), so the hint and
the stars read the certified plan without re-solving (cached once per process). A commit's verdict depends only on the
pose and the locked poses (`StarlightSurveyorsSky.report(level, pose:, locks:)`; `StarlightSurveyorsPuzzle.isSolved`),
so the witness-prefix rule compares `StarlightSurveyorsPuzzle.Position`'s pose and locks (never `actionsSpent`).
`StarlightSurveyorsPuzzle(level:).moves(in:)` gives the at most 9 legal moves in the fixed order (turn x −1, x +1, y −1,
y +1, z −1, z +1, zoom −1, zoom +1, lock) and `apply(_:to:)` the next position; the solver's internal `steps` (turns and
zooms in that order), `stepped(_:_:_:)` and public `passes(_:checkpoint:pose:)` are reused by the hint search (same
module). The level's words exist: `failureDescription`, `StarlightSurveyorsPose.words` (public),
`StarlightSurveyorsPose.degrees(_:)` and `zoomWords(_:)` (internal static, so hint texts are built in the Core),
`StarlightSurveyorsAxis.words` ("gimbal x"). The adapter keeps the crystal fraction, committedAt, the quality tier, the
preview, the grabbed ring, the inspected target and the orbit outside the play (presentation). The presenter's fixed
`StarlightSurveyorsPresenter.tutorial` sentence and its failure line (`StarlightSurveyorsMirror.failureText`: the
description and a full stop) are replaced by the Core's step text and explanation. The kernel invariant test
(`StarlightSurveyorsInvariantTests`, the clock and random token scan of every `.swift` file directly in `Core/`, at
least 4 files) scans the two new Core files too, which they pass by design. `StarlightSurveyorsLevel`'s public init
(start as `(x, y, z)` plus `zoom`) builds the practice copy with budget 24.
**Language/Version**: Swift 6. **Primary dependencies**: the Starlight Surveyors Core (`StarlightSurveyorsPlay`,
`StarlightSurveyorsLevel`, `StarlightSurveyorsPuzzle`, `StarlightSurveyorsSky`, `StarlightSurveyorsSolver`, the
certified catalog), VisualCoreExperience (controls, snapshot migrations). No new package, target, GLSL, Objective-C++
or VisualCore API. **Storage**: the snapshot payload only (disk persistence is R02-G25-07).
**Testing**: host `swift test --package-path Packages/ExperiencesRound02 --filter StarlightSurveyors`; simulator
package tests on sim-27.2 (`--only-testing StarlightSurveyorsExperienceTests`); the app unit tests (schema change);
regression; script tests alone. Seed 2_545.
**Target Platform**: iOS 26/27 app (the one app); host macOS for Core tests. **Project Type**: mobile app experience.
**Performance**: a hint search settles at most 15,000 states (within 8 turns and zooms at most 833 + 2 · 575 + 2 · 377
= 2,737 poses with three turnable gimbals and the zoom in the middle of a 5-setting list, × at most 5 lock counts =
13,685); following exact hints from a level's start replays the certified witness with no search; the search is off
the main actor; no wall-clock assertion on CI.
**Constraints**: the core reads no clock (the date comes as an action); practice budget 24 (the kernel's maximum,
`StarlightSurveyorsLevel.budgets.upperBound`) on a copy of the level; hints read only; tests under 10 s.
**Scale/Scope**: 100 certified levels, 5 bands of 20, 13 declared controls.

No NEEDS CLARIFICATION remains.

## Constitution Check

| Principle | Result |
|---|---|
| I Proven renderer only | PASS — no renderer change; the texts are panel text. |
| II App-neutral API | PASS — game code stays in ExperiencesRound02; VisualCore unchanged (no API baseline change). |
| II-a Reference | PASS — reference regression chunks 1 and 2 run (7 of 7). |
| III GPU lifecycle | PASS — no GPU code; the hint search runs off the main actor and never touches the GL context. |
| IV Host-testable | PASS — hints, failure text, tutorial, progress and modes in the Core with host tests first. |
| V Implementation before devices | PASS — no device work; none before ImplementationLock-100. |
| VI Evidence | PASS — every task closes with a `run-check` record read for `exit=`; nothing ticked unseen. |
| VII Native, accessible UI | PASS — wrapping panel text, labelled buttons with value and identifier; no colour alone. |
| VIII Public APIs, privacy | PASS — the presenter reads the local calendar date; it never leaves the device. |
| IX Bounded input | PASS — level numbers, dates and modes validated; damaged and newer payloads refused. |
| X Licensing | PASS — original text and rules only. |
| XI One app, stable identity | PASS — experience id `r02-g25.starlight-surveyors` unchanged; no target or bundle id. |
| XII One purchase, no advertising | PASS — every level free (R02-G25 is free); locked means not yet won. |
| XIII Code-driven visuals | PASS — no art, model or shader change. |

Post-design re-check (after data model and contract): PASS, no violation.

## Project Structure

### Documentation (this feature)

```text
specs/545-starlight-surveyors-progression-and-player-teaching/
├── spec.md  plan.md  research.md  data-model.md  quickstart.md
├── contracts/api.md
├── checklists/
└── tasks.md   (speckit-tasks)
```

### Source code (prefix `Packages/ExperiencesRound02/StarlightSurveyors/`)

```text
Core/StarlightSurveyorsHints.swift                  new   hint rule and search, hints, failure explanation (agent B)
Core/StarlightSurveyorsProgress.swift               new   progress, stars, bands, daily, mode, tutorial (agent C)
Core/Presentation/StarlightSurveyorsExperienceCore.swift   edit  actions, modes, digest v2, schema 2 (lead)
Core/Presentation/StarlightSurveyorsScenarios.swift        edit  controls, nextLevel(after:) -> Int?, rows (lead)
scenario-manifest.json                              edit  regenerated (UPDATE_SCENARIO_MANIFEST=1) (lead)
CoreTests/StarlightSurveyorsHintsTests.swift        new   (agent B)
CoreTests/StarlightSurveyorsProgressTests.swift     new   (agent C)
CoreTests/StarlightSurveyorsProgressionCoreTests.swift     new   (lead)
CoreTests/StarlightSurveyorsExperienceCoreTests.swift      edit  named assertions only (lead)
CoreTests/StarlightSurveyorsViewOrbitTests.swift           edit  level.next from an unwon level (lead)
Experience/StarlightSurveyorsPresenter.swift        edit  tutorial, hints, explanation, progress (lead)
Experience/StarlightSurveyorsControls.swift         edit  teaching and progress blocks (lead)
ExperienceTests/StarlightSurveyorsExperienceIdentityTests.swift  edit  schema 2, 13 controls, step text (lead)
ExperienceTests/StarlightSurveyorsTeachingTests.swift            new   (agent D)
```

Also edited: `docs/architecture/starlight-surveyors.md`, `Packages/ExperiencesRound02/README.md`,
`docs/automatedtesting.md`, `README.md` (lead).

**Structure Decision**: the two new pure-logic files go directly in `Core/` (as `CrystalQuarryHints.swift` and
`CrystalQuarryProgress.swift` did at feature 535), so the kernel's clock and random scan covers them; the adapter and
scenarios stay in `Core/Presentation/`; iOS-only code stays in `Experience/` with `ExperienceTests/`.

**Changed existing assertions** (spec clarification on tests, plus one noted below):
`StarlightSurveyorsExperienceCoreTests` (`ids == Core.actionIDs && ids.count == 8` → 13 with the five new ids,
`schemaVersion == 1` → 2, `digestDomain` v1 → v2, the "100 wraps to 1" `level.next` case → refused `r02-g25.locked`,
the manifest's control list), `StarlightSurveyorsExperienceIdentityTests` (schema 1 → 2, action ids,
`StarlightSurveyorsPresenter.tutorial` → the step text), and `StarlightSurveyorsViewOrbitTests`
(`thePresentationStateReturnsToItsDefaults` sends `level.next` from an unwon level 1 and expects level 2: under the
frontier rule that is refused `r02-g25.locked`, so the case first wins the certified plan, as `level.next` is not a
wrap there — outside the spec's list of changed assertions, recorded in research R11). `StarlightSurveyorsPanelWinTests`
and the gesture tests do not pin the control list, the schema or the wrap and stay unchanged.

**Dependency graph**: hints and progress (independent) → adapter (digest v2, schema 2, new controls) → scenarios and
manifest → presenter and panel → teaching tests. **Migration**: snapshot schema 1 → 2 (levels 1 … the restored level
open, no won levels, campaign mode, tutorial at `aim` on levels 1 … 3, else `done`, the records replayed exactly); the
registered schema examples come with R02-G25-09 (the schema-example rule applies only at the X gate). **Rollback**:
revert the commits; schema 2 payloads would then be refused as newer, the documented behaviour. **CI**: the existing
`ci` workflow's round02 half b filter already includes `StarlightSurveyors`; no new job.

## Evidence checks

`python3 scripts/migration_ledger.py run-check --gate R02-G25-05 --name <check> -- <command>`, the names and commands of
R02-G24-05 and R02-G25-04:

- `baseline-host`, `host-full`: the VisualCore host tests; `baseline-timing`: the five timing tests with
  `VC_TIMING_ASSERTS=1`.
- `baseline-round02-1` … `-3f` (before) and `round02-host-1`, `-2`, `-3c`, `-3e`, `-3f` (after): the round-two host
  chunks; Starlight Surveyors is in chunk 1 (`VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|
  StarlightSurveyors`).
- `host-2` (hints), `host-3` (progress), `host-4` (adapter): `swift test --package-path Packages/ExperiencesRound02
  --filter StarlightSurveyors`.
- `sim-27`: the package's `StarlightSurveyorsExperienceTests` on sim-27.2.
- `rendering-27`, `rendering-26`, `experiences`: Stage One packages on sim-27.2 and sim-26.5.
- `app-unit`: `python3 scripts/release_check.py --only app-build-for-testing-ios27 app-unit-ios27`.
- `reference-1`, `reference-2`: the two reference regression chunks (7 of 7).
- `script-tests`: `python3 scripts/test_scripts.py`, run alone.

The full commands, verbatim from `.autonomy/migration/checks/R02-G25-04.*.json` and `R02-G24-05.app-unit.json`, are
in [quickstart.md](quickstart.md). `app-unit` is needed as at R02-G24-05 because the snapshot schema changes.

## Implementation order

1. Baselines after R02-G25-04 is recorded (host, timing, round-two host chunks 1, 2, 3c, 3e, 3f); the rendering
   baseline is R02-G25-04's rendering runs (exit 0).
2. Hints, hint search and failure explanation (agent B, `host-2`) and progress, stars, daily, mode and tutorial steps
   (agent C, `host-3`) in parallel, each with its host tests.
3. Adapter (schema 2, digest v2, progression controls), scenarios and regenerated manifest, progression core tests and
   the changed assertions (lead, `host-4`).
4. Presenter and panel teaching, progression and modes (lead); simulator teaching tests (agent D) on sim-27.2
   (`sim-27`).
5. Docs and the round-two host chunks (Starlight Surveyors runs in chunk 1).
6. No Stage One breakage (`rendering-27`, `rendering-26`, `experiences`, `host-full`, `app-unit`), reference regression
   chunks 1 and 2, script tests alone.
7. Converge, README, record.

## Parallel work

Agents B (hint rule and search, hints, failure explanation) and C (progress, stars, bands, daily, mode, tutorial) draft
in parallel in isolated copies (new files only, modelled on `CrystalQuarryHints.swift` and
`CrystalQuarryProgress.swift` as recorded at feature 535); the lead edits the adapter and scenarios against their
contracts, then the presenter and panel; agent D writes the simulator tests with the presenter's exact texts in its
brief; the lead runs every check and records only after every agent has reported and every draft is retested in the
repository. Agents run no `swift test` during baselines.

## Complexity Tracking

None.
