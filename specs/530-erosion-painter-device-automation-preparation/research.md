# Research: R02-G23-10

- **R1 — Form of the contract.** Decision: feature 310's JSON definition plus a written plan, as feature 520 shipped
  them. Rationale: UA-F13's script needs data, the owner needs prose; the check keeps them tied. Alternatives: a new
  format (rejected: one campaign script must read every experience alike).
- **R2 — Coverage source.** Decision: the open `{device}` task lines of `specs/52[1-9]-erosion-painter-*/tasks.md` plus
  the six UA-F13 measurement names, as the check already computes for R02-G23 (range 521 … 529). Rationale: every
  Erosion Painter device promise, including R02-G23-06's hearing, feeling and VoiceOver, is a task line
  (T-R02G2306-011); 521, 522 and 525 have none, so no extra items are added to the check's table.
- **R3 — Scenario set.** Decision: 11 standard and game scenarios plus `fixture-level-1-solved`. Rationale: they
  exercise launch, input, persistence, lifecycle and the full game on hardware, and the fixture proves a stored win
  restores on the device; the 80 acceptance rows and `fixture-run-fails`, `fixture-undo-redo` are pure rule
  outcomes proven on host and simulator.
- **R4 — Release step.** Decision: a step `device-rows-r02-g23` after `device-rows-r02-g21`. Rationale: existing step
  names stay stable for their recorded evidence; each experience fails separately.
- **R5 — Row wording.** Decision: ERO-D4 names feature 524's gestures and constants (tap under 10 points and 0.5 s,
  drag from 16 points, double tap within 0.35 s and 22 points; a press previews the tool's change and sends it on
  release over the same cell; a cloud drag sends its clear and rain only when both are accepted); ERO-D8 follows
  feature 529's journey (level 1's one-action plan: Column + and Row + to column 3, row 2, Spillway, then Run, "Won",
  3 of 3 stars, replay, relaunch). Rationale: the rows describe the experience as 524 … 529 leave it, all recorded.
