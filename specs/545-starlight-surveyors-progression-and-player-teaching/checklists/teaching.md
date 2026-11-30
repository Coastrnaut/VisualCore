# Requirements Quality Checklist: R02-G25-05 progression and player teaching

**Purpose**: Unit tests for the teaching and progression requirements (tutorial, hints, failure text, progress and
stars, daily and practice, schema migration, free content, determinism, layout and evidence)
**Created**: 2026-11-29
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-29, following feature 535's checklist; every item
but CHK002, CHK003, CHK014 and CHK020 passed at first reading; they were fixed in the spec and the data model the same
day. CHK001 was read against the certified witnesses of the tutorial levels (docs/games/starlight-surveyors/levels/001
… 003: level 1 turn x +1, turn z −1, zoom −1, lock; level 2 turn y +1, turn z −1, lock, zoom −1, lock; level 3 turn
y −1 three times, lock; then the commit): `aim` advances on the first turn, `lock` on the first lock, and each witness
walks aim → lock → commit → done. CHK005 was read against the octahedral pose counts: within 8 turns and zooms at most
833 + 2 · 575 + 2 · 377 = 2,737 poses (the zoom in the middle of a 5-setting list is the largest case) × 5 lock counts
= 13,685 < 15,000.

## Tutorial

- [x] CHK001 Are the tutorial's levels, its instructions in words, and the event that advances each stated, and does
  each instruction fit the tutorial levels' certified solutions? [Clarity, Spec §FR-R02G2505-001; Clarifications Q2]
- [x] CHK002 Is dismissal defined (ends it for that opening; unlock, undo and redo never move it; shown in every mode)
  including a dismissal with nothing to dismiss (at `done` or on a level without a tutorial)? [Coverage, Spec §User
  Story 1; Clarifications Q2] (fixed 2026-11-29: `tutorial.dismiss` is always accepted, a no-op at `done` or on a level
  without a tutorial, keeping the play and the presentation state, in the spec's Q2)
- [x] CHK003 Do the data model and the contract state the tutorial's movement rule as the spec does (unlock, undo and
  redo never move it, a redo only by ending the level; never back)? [Consistency, Data model §TutorialStep; Spec
  §FR-R02G2505-001] (fixed 2026-11-29: the data model said only "never move it back"; it now states the spec's rule
  and the no-op dismissal)

## Hints

- [x] CHK004 Is the hint's source stated (the commit when the report wins; the witness's next move while pose and
  locks equal a witness prefix and the actions left cover its remaining turns and zooms; the stuck text at once when a
  locked checkpoint fails; else the bounded search) so that following exact hints and then committing wins every
  certified level with the certified count? [Measurability, Spec §FR-R02G2505-002; Clarifications Q1]
- [x] CHK005 Is the hint search bounded (8 turns and zooms, 15,000 states settled, above the 13,685 counted for any
  catalog level) and counted rather than timed, and run off the main actor with a generation counter? [Clarity, Spec
  §Clarifications Q1, Q5; Plan §Performance]
- [x] CHK006 Are the won, failed, not-playing, already-winning, failing-lock, no-action-left and no-plan cases worded
  (no hint; undo or retry; commit; "No way to win was found in the actions left: undo or unlock, or retry the
  level.")? [Completeness, Spec §Clarifications Q1, Q3; Edge Cases]
- [x] CHK007 Are the three hint levels' texts given exactly (the kind; the gimbal and direction, zoom direction or
  checkpoint; the exact step with the angle, zoom or pose in the level's words) for every move kind? [Clarity, Spec
  §Clarifications Q1; Research R3]
- [x] CHK008 Are refused steps (a fixed gimbal, y beyond ±85°, no further zoom, every checkpoint locked, no action
  left) and unlock excluded from suggestions, and are levels without zoom and with a first lock covered? [Coverage,
  Spec §Edge Cases]

## Failure explanation

- [x] CHK009 Is a text given for every failure the commit records (depth, edge, aperture, glare, unfinished) in the
  kernel's own `failureDescription` words, with the values it names and the advice appended? [Completeness, Spec
  §FR-R02G2505-003; Clarifications Q3]
- [x] CHK010 Is each failure shape's reachability measured so the tests can produce it (depth 9 … 21 turns, practice
  where the budget is short; glare only on levels 36 and 41)? [Measurability, Spec §Clarifications; §SC-R02G2505-003]

## Progress, stars, daily and practice

- [x] CHK011 Are the unlock and star rules numeric (3 at the certified turn-and-zoom count 3/4/5/6/7 by band, 2
  within + 2, else 1; undone records counted; lock, unlock, commit, undo and redo free; best result kept) and do 2
  stars always fit the budget? [Measurability, Spec §FR-R02G2505-004; Clarifications Q4]
- [x] CHK012 Are locked levels, a missing next level and impossible dates refused with named codes (`r02-g25.locked`,
  `r02-g25.date`) and said in words, and is `level.next`'s former wrap from 100 to 1 explicitly withdrawn? [Coverage,
  Spec §Clarifications Q4, Q5; §FR-R02G2505-010]
- [x] CHK013 Is the daily rule a pure function of the date (× 9, wrapped, distinct from every other multiplier in use)
  with known values and 100-day coverage measurable over 2026 … 2036, and is practice defined (budget 24 on a copy of
  the level, no stars, no unlocks)? [Measurability, Spec §FR-R02G2505-005; Clarifications Q4]

## Versioning, content and determinism

- [x] CHK014 Is the snapshot schema 2 shape and its migration from schema 1 stated, including the digest domain v2,
  what is digested, what is presentation, and which malformed payload throws which error without ambiguity?
  [Completeness, Spec §FR-R02G2505-007; Clarifications Q5] (fixed 2026-11-29: "a level or frontier outside 1 … 100"
  read like the payload's level, which throws `.levelNumber`; it now names a won level or the frontier, and a won
  level listed twice, as research R10 does)
- [x] CHK015 Is free access to all 100 levels required without payment, advertising, accounts or network, with
  "locked" meaning not yet won? [Consistency, Spec §FR-R02G2505-006]
- [x] CHK016 Is the core forbidden to read a clock or random source (the date arrives as an action), with hints,
  steps, stars, the daily level and the migration integer-only and deterministic? [Consistency, Spec §FR-R02G2505-009;
  Plan §Constraints]
- [x] CHK017 Are the existing tests that may change named, with every other test unchanged (the ViewOrbit case
  recorded in research R11)? [Traceability, Spec §Clarifications Q5; Plan §Project Structure]

## Layout, originality and evidence

- [x] CHK018 Is the placement of the new texts on iPhone and iPad stated (wrapping panel text, never over the
  instrument, buttons only) and their accessibility (labels, values, identifiers, nothing by colour or glow)?
  [Coverage, Spec §FR-R02G2505-008; Research R14]
- [x] CHK019 Are originality and the code-only rule stated (original text and rules; no new art, model or shader;
  the code-drawn instrument unchanged)? [Consistency, Spec §Negative Requirements]
- [x] CHK020 Is the evidence split stated: simulator proof now, and which device checks follow ImplementationLock-100
  on D1, D2 and D3, with no availability before X-R02-G25? [Coverage, Spec §Negative Requirements; Plan §Testing]
  (fixed 2026-11-29: the interface evidence now is one pass on the iOS 27.x phone; the iPad layout, legibility,
  VoiceOver and the hint search's frame cost are `{device}` checks on D1, then D2 and D3, D3 staying on iPadOS 26.5)

## Notes

- `/speckit-implement` reads these markers and does not change them.
- Four items failed at first reading; their fixes are in fixes.md (F1 … F4: spec.md three, data-model.md one).
