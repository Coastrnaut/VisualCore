# Requirements Quality Checklist: R02-G24-05 progression and player teaching

**Purpose**: Unit tests for the teaching and progression requirements (tutorial, hints, failure text, progress and
stars, daily and practice, schema migration, free content, determinism, layout and evidence)
**Created**: 2026-11-29
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-29, following feature 525's checklist, after the
items were generated in this skill invocation. CHK001 was read against the certified witnesses of the tutorial levels
(docs/games/crystal-quarry/levels/001 … 003: levels 1 and 2 `split(2, 0)`, `lift(2, 0)`; level 3 `select(horizontal
plane 2)`, `split(0, 0)`, `lift(0, 2)`; then the commit): the first instruction advances on the first accepted split or
lift and the second on the second, so each witness walks cleave → lift → recover, and a select never moves it. CHK007
was read against the kernel's plan form (splits in order, lifts as a sorted set): "on the way" compares plans and
ignores the selected plane, so a needed `plane.select` is offered as its own hint step.

## Tutorial

- [x] CHK001 Are the tutorial's levels, its instructions in words, and the event that advances each stated, and does
  each instruction fit the tutorial levels' certified solutions? [Clarity, Spec §FR-R02G2405-001; Clarifications Q2]
- [x] CHK002 Is dismissal defined (ends it for that opening; select, rotate, unsplit, unlift, undo and redo never move
  it; shown in every mode)? [Coverage, Spec §User Story 1; Clarifications Q2]

## Hints

- [x] CHK003 Is the hint's source stated (the witness's next move, with a `plane.select` first when needed, while the
  plan is on its way, else a shortest completion within min(actions left, 2)) so that following exact hints and then
  committing wins every certified level? [Measurability, Spec §FR-R02G2405-002; Clarifications Q1]
- [x] CHK004 Are the won, failed, not-playing, already-winning and no-plan cases worded (no hint; undo or retry;
  commit; "No way to win was found in the actions left")? [Completeness, Spec §Clarifications Q1, Q3]
- [x] CHK005 Is the hint search bounded (2,000 plans judged, at most two actions, above the 198 two-action maximum
  counted on the catalog) and counted rather than timed? [Clarity, Spec §Clarifications Q1; Plan §Performance]
- [x] CHK006 Are the three hint levels' texts given exactly (the kind; the direction and the quarter of the slab with
  its rule; the exact plane and piece in the level's words)? [Clarity, Spec §Clarifications Q1]
- [x] CHK007 Is "on the way" defined on the kernel's plan form (splits in order, lifts as a set, the selected plane
  ignored) as a prefix of the certified witness? [Clarity, Spec §Clarifications Q1]

## Failure explanation

- [x] CHK008 Is a text given for every failure the commit records (energy, cleaved, carried, collapse, buried) in the
  kernel's own words, with the values it names? [Completeness, Spec §FR-R02G2405-003; Clarifications Q3]

## Progress, stars, daily and practice

- [x] CHK009 Are the unlock and star rules numeric (3 at the certified split-and-lift count 2/2/3/3/4 by band, 2
  within + 2, else 1; undone records counted; select, rotate, unsplit, unlift and commit free; best result kept)?
  [Measurability, Spec §FR-R02G2405-004; Clarifications Q4]
- [x] CHK010 Are locked levels, a missing next level and impossible dates refused with named codes (`r02-g24.locked`,
  `r02-g24.date`), and is `level.next`'s former wrap from 100 to 1 explicitly withdrawn? [Coverage, Spec
  §Clarifications Q4, Q5]
- [x] CHK011 Is the daily rule a pure function of the date (× 3, wrapped, distinct from every other multiplier in use)
  with known values and 100-day coverage measurable over 2026 … 2036? [Measurability, Spec §FR-R02G2405-005;
  Clarifications Q4]
- [x] CHK012 Is practice defined (budget 24 on a copy of the level, no stars, no unlocks) and consistent with the
  kernel's budget bound? [Consistency, Spec §Clarifications Q4]

## Versioning, content and determinism

- [x] CHK013 Is the snapshot schema 2 shape and its migration from schema 1 stated, including the digest domain v2,
  what is digested and what is presentation? [Completeness, Spec §FR-R02G2405-007; Clarifications Q5]
- [x] CHK014 Is free access to all 100 levels required without payment, advertising, accounts or network, with
  "locked" meaning not yet won? [Consistency, Spec §FR-R02G2405-006]
- [x] CHK015 Is the core forbidden to read a clock or random source (the date arrives as an action)? [Consistency,
  Spec §Clarifications Q4; Plan §Constraints]
- [x] CHK016 Are the existing tests that may change named, with every other test unchanged? [Traceability, Spec
  §Clarifications Q5; Plan §Project Structure]

## Layout, originality and evidence

- [x] CHK017 Is the placement of the new texts on iPhone and iPad stated (wrapping panel text, never over the scene)
  and their accessibility (plain, ordered, nothing by colour)? [Coverage, Spec §FR-R02G2405-008]
- [x] CHK018 Are originality and the code-only rule stated (original text and rules; no new art, model or shader)?
  [Consistency, Spec §Negative Requirements]
- [x] CHK019 Is the evidence split stated: simulator proof now, device evidence only after ImplementationLock-100, no
  availability before X-R02-G24? [Coverage, Spec §Negative Requirements; Plan §Testing]

## Notes

- `/speckit-implement` reads these markers; it does not change them.
- No item failed; the spec needed no change beyond the wording fixed at plan.
