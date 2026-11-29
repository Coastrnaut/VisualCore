# Research: R02-G24-10

- **R1 — Form of the contract.** Decision: feature 310's JSON definition plus a written plan, as feature 530 shipped
  them. Rationale: UA-F13's script needs data, the owner needs prose; the check keeps them tied. Alternatives: a new
  format (rejected: one campaign script must read every experience alike).
- **R2 — Coverage source.** Decision: the open `{device}` task lines of `specs/53[1-9]-crystal-quarry-*/tasks.md` plus
  the six UA-F13 measurement names, as the check already computes for R02-G24 (range 531 … 539). Rationale: every
  Crystal Quarry device promise, including R02-G24-06's hearing, feeling and VoiceOver, is a task line
  (T-R02G2406-011); 531, 532 and 535 have none, so no extra items are added to the check's table. Features 537 … 539
  are not recorded yet: the coverage is read from their tasks as they stand when this gate is recorded, and the check
  fails on any {device} task they add later until a row covers it.
- **R3 — Scenario set.** Decision: 11 standard and game scenarios plus `fixture-level-1-solved`. Rationale: they
  exercise launch, input, persistence, lifecycle and the full game on hardware, and the fixture proves a stored win
  restores on the device; the 80 acceptance rows and `fixture-commit-fails`, `fixture-undo-redo` are pure rule
  outcomes proven on host and simulator.
- **R4 — Release step.** Decision: a step `device-rows-r02-g24` after `device-rows-r02-g23`. Rationale: existing step
  names stay stable for their recorded evidence; each experience fails separately.
- **R5 — Row wording.** Decision: CQ-D4 names feature 534's gestures and constants (`CrystalQuarryGestureController`,
  constants shared with feature 524: a cleavage stroke from a cell reaching 16 points previews the plane's select and
  split and sends `plane.select` then `cell.split` on release when the kernel accepts them; a tap under 10 points and
  0.5 s on a loose piece lifts it and a second puts it back; a press held 0.5 s on a loose piece previews that lift or
  unlift and sends it on release over the same piece; a tap inspects a gem or a bedrock cell; a double tap on empty
  space within 0.35 s and 22 points resets the view; two-finger orbit). CQ-D5 quotes feature 536's win announcement
  "The slate parts and every target gem is exposed. Level won spending 2 actions, 3 of 3 stars." with the success
  haptic. CQ-D8 follows feature 539's `CQ` journey (Dismiss tutorial; level 1's certified plan `split (2, 0)` on the
  default plane, `lift (2, 0)`, commit: the `plane` value reads "plane 1 of 3", Column + to column 3 of 5 on row 1 of
  4, Split (actions left 9 to 8), Lift (8 to 7), Commit, "Won" and "Best: 3 of 3 stars"; Replay, Step until the
  replay ends won, Stop; relaunch with the stars and level 2 kept). Rationale: the rows describe the experience as
  534 … 539 leave it; the 537 and 539 wording is confirmed against the code before the record.
