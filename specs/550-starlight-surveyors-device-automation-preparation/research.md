# Research: R02-G25-10

- **R1 — Form of the contract.** Decision: feature 310's JSON definition plus a written plan, as feature 540 shipped
  them. Rationale: UA-F13's script needs data, the owner needs prose; the check keeps them tied. Alternatives: a new
  format (rejected: one campaign script must read every experience alike).
- **R2 — Coverage source.** Decision: the open `{device}` task lines of `specs/54[1-9]-starlight-surveyors-*/tasks.md`
  plus the six UA-F13 measurement names, as the check already computes for R02-G25 (range 541 … 549). Rationale: every
  Starlight Surveyors device promise, including R02-G25-05's teaching panel (T-R02G2505-011) and R02-G25-06's hearing,
  feeling and VoiceOver (T-R02G2506-011), is a task line; 541 and 542 have none, so no extra items are added to the
  check's table. Feature 549 is not recorded yet: the coverage is read from its tasks as they stand when this gate is
  recorded, and the check fails on any {device} task it adds later until a row covers it.
- **R3 — Scenario set.** Decision: 11 standard and game scenarios plus `fixture-level-1-solved`. Rationale: they
  exercise launch, input, persistence, lifecycle and the full game on hardware, and the fixture proves a stored win
  restores on the device; the 80 acceptance rows and `fixture-commit-fails`, `fixture-undo-redo` are pure rule
  outcomes proven on host and simulator.
- **R4 — Release step.** Decision: a step `device-rows-r02-g25` after `device-rows-r02-g24`. Rationale: existing step
  names stay stable for their recorded evidence; each experience fails separately.
- **R5 — Row wording.** Decision: STS-D4 names feature 544's gestures and constants
  (`StarlightSurveyorsGestureController`: a drag from 16 points on a gimbal ring turns it one step per 15° swept,
  previewed by a dashed ghost ring and sent on release as `gimbal.turn`; a pinch steps the zoom and sends `zoom.step`
  when the first finger lifts; a tap under 10 points and 0.5 s on a zoom-dial segment steps to it; a tap on the next
  checkpoint's pip locks it and on the last locked pip unlocks it, a 0.5 s press previews either; a tap inspects a
  star, lens, ring or pip; two-finger orbit; a double tap on empty space within 0.35 s and 22 points resets the view).
  STS-D5 quotes feature 546's win announcement "Every required star sits inside its lens and the constellations
  crystallize. Level won spending 3 turns and zooms, 3 of 3 stars." with the success haptic, a refused Unlock with the
  error haptic and the saved Sound choice. STS-D8 follows feature 549's `STS` journey (Dismiss tutorial; level 1's
  certified plan Turn X + to "240°", Turn Z - to "275°", Zoom - to "2×, setting 1 of 2", Lock, Commit, actions left
  9 → 8 → 7 → 6, "Won" and "Best: 3 of 3 stars"; Replay best solution, Step until "Step 5 of 5", Stop replay; relaunch
  with the stars and level 2 kept). Rationale: the rows describe the experience as 544 … 549 leave it; the 549 wording
  is confirmed against the code before the record.
- **R6 — The teaching panel's row.** Decision: STS-D9 (gating) covers T-R02G2505-011 except its VoiceOver part, which
  STS-D6 covers: the tutorial, hint and failure texts at the default and the largest text size on D1 (portrait) and
  D2/D3 (both orientations) unclipped and legible over the instrument, and frame time recorded around Hint presses at
  levels 1, 2 and 3. Rationale: feature 545 deferred exactly these; a separate row keeps the gating layout check apart
  from the non-gating VoiceOver row. Alternatives: folding it into STS-D6 (rejected: it would make a gating item
  non-gating) or into STS-D2 (rejected: layout is not a frame measurement).
