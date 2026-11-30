# Research: R02-G25-05

Each decision follows the clarifications of 2026-11-29 and feature 535 as built (`CrystalQuarryHints`,
`CrystalQuarryProgress`, the schema-2 `CrystalQuarryExperienceCore`), checked against Starlight Surveyors' installed
sources (read 2026-11-29).

- **R1 Hints from the current state.** Decision: `StarlightSurveyorsHints.plan(_:certified:workBound:)` returns, while
  the play is `playing`: (a) an empty plan when `play.report.wins` (every checkpoint locked, no failure); (b) the
  certified witness's moves k + 1 … m while the play's pose and locks equal those of the position after the first k of
  its m moves (k = 0 … m − 1, each move applied with `StarlightSurveyorsPuzzle.apply(_:to:)` from `initialState`;
  `actionsSpent` never compared) and `play.actionsLeft` is at least the number of turns and zooms among them; (c) nil
  at once when a checkpoint already locked does not pass at its locked pose (`StarlightSurveyorsSolver.passes`); (d)
  else the first winning path of a breadth-first search over (pose, checkpoints locked) from the current pose and lock
  count: per layer the turns and zooms of the solver's `steps` in the contract's order (turn x −1 … z +1, zoom −1,
  zoom +1; a refused step skipped via the solver's `stepped`), a lock only when the next checkpoint passes
  (`passes`), joining the same layer; never unlock or the commit; a state already settled is not settled again; work =
  states settled, the start included; depth at most min(actions left, 8); the goal is every checkpoint locked; nil
  when none is found or more than 15,000 states would be settled. Rationale: (b) carries exact hints from a level's
  start to a win by certification with no search (positions along a minimal plan are distinct, so k is unique); (c)
  is exact because turns never change locked poses and the search never suggests unlock; (d) mirrors the certifying
  solver's rules, so a found state wins through the play; depth 8 lets one wrong step be turned back with a 7-move
  plan (band 5) still ahead. Alternatives: re-running `StarlightSurveyorsSolver.solve` (work bound 486,031, start only,
  rejected: from the start only and far heavier); including lock poses in the search state (rejected: once a lock
  passes its pose no longer matters, the solver's own state is (pose, locked)); a depth of 2 as in feature 535
  (rejected: a turn's effect needs several steps to undo while the plans reach 7 turns and zooms).
- **R2 Search bound and cost.** Decision: `workBound = 15_000`, `maxActions = 8`; the internal
  `search(_:workBound:) -> (plan: StarlightSurveyorsHintPlan?, work: Int)` reports the work for tests (`@testable`).
  Rationale: within 8 turns and zooms at most 833 + 2 · 575 + 2 · 377 = 2,737 poses (three turnable gimbals, octahedral
  counts (2n + 1)(2n² + 2n + 3) / 3 for n = 8, 7, 6; the zoom at most 2 settings either side in a 5-setting list; x
  and z cannot wrap within 8 steps; y's ±17 limit only removes poses) × at most 5 lock counts (4 checkpoints) =
  13,685 < 15,000, so the bound never truncates a catalog search; each settled state costs at most one
  `checkpointReport` per pass check (memoised per (checkpoint, pose) within one search, as the solver's `cachedLoss`
  memo). Alternatives: a wall-clock limit (rejected: Principle VII, FR-R02G2505-009); exposing work in the public
  plan (rejected: the plan's shape stays feature 535's; tests read the internal search).
- **R3 Three levels of text.** Decision: kinds `turn`, `zoom`, `lock`, `commit`, `stuck`, `retry`. Level 1 names the
  kind ("Turn a gimbal", "Change the zoom", "Lock the checkpoint"); level 2 adds which ("Turn gimbal y down" — the axis
  words of `StarlightSurveyorsAxis.words`, step −1 "down", +1 "up"; "Zoom out" for step −1, "Zoom in" for +1; "Lock
  checkpoint 2", the lock count + 1); level 3 the exact step with the level's words ("Turn gimbal y down to −15°" by
  `StarlightSurveyorsPose.degrees` of the angle reached, x and z as wrapped 0 … 355°; "Zoom out to 2×" by `zoomWords`;
  "Lock checkpoint 2 at x 30°, y −15°, z 0°, zoom 2.5×" by `StarlightSurveyorsPose.words`). Commit: "Every checkpoint
  is locked and every required star lies inside its lens: commit the alignment"; stuck: "No way to win was found in
  the actions left: undo or unlock, or retry the level."; retry: "Undo the last action or retry the level.". The texts
  are built in the Core, since `degrees` and `zoomWords` are internal to `StarlightSurveyorsCore`. Rationale: the same
  escalation as feature 535 in this game's words. Alternatives: making `degrees`/`zoomWords` public for the presenter
  (rejected: a needless API widening).
- **R4 Hint availability.** Decision: `hint(level:play:certified:)` gives nil in loading, tutorial, paused, won and
  `result` after a win; `retry` when failed or in `result` after a failure; the same action at every level; the hint
  level (1 … 3, raised by "Hint", back to 1 after any change of the play: an accepted action including unlock, undo,
  redo or an opening) is presentation held by the presenter. Rationale: clarification Q1; hints never change the state.
- **R5 Failure text from the play's failure.** Decision: `StarlightSurveyorsFailureExplanation(play:)` — the level's
  own `failureDescription(failure)` (depth, edge, aperture, glare, unfinished with checkpoint, star, lens, edge,
  depth, near depth, overshoot, residual and allowed in their reduced words, the depth with a true minus sign by
  `starlightSurveyorsNumber`), first letter capitalised, then ". " and "Undo the last action or retry the level.";
  nil without a failure. Rationale: the kernel's words already name every value; one source of truth for the words.
  Alternatives: new wording per cause (rejected: two sources of truth).
- **R6 Tutorial on the state, not the kernel stage.** Decision: `StarlightSurveyorsTutorialStep` aim → lock → commit →
  done with the texts of clarification Q2; `advanced(afterAction:locksThisOpening:ended:)`: after an accepted turn,
  zoom or lock, `aim` becomes `lock`, and `lock` becomes `commit` once `locksThisOpening ≥ 1` (lock records in the
  play's records, undone ones included; so a first lock goes `aim` → `commit`); any step → `done` when the level ends
  (stage won or failed after a commit or a redo that commits again); unlock, undo and redo pass `afterAction: false`
  (only the end moves them); `dismissed()` → `done`; `initial(level:)` is `aim` on levels 1 … 3, else `done`.
  Rationale: the kernel's tutorial stage stays dismissed by the adapter; levels 25 and 37 begin with a lock; level 3's
  witness has no zoom and still advances on a turn. Alternatives: deriving the step afresh from the records (rejected:
  undo would move it back).
- **R7 Stars by turns and zooms spent.** Decision: `StarlightSurveyorsProgress.actionsSpent(_:)` counts every `turn`
  and `zoom` record (undone ones included; lock, unlock, commit, undo, redo and events never count);
  `certifiedLength(_:)` counts the turns and zooms of the certified moves (3, 4, 5, 6 or 7 by band; locks excluded,
  unlike feature 535 where every move counted); `stars(actionsSpent:certified:)` 3 at most the length, 2 at most that
  + 2, else 1. Rationale: clarification Q4; every budget is 5 … 12 above the length (witness files read 2026-11-29), so
  2 stars always fit; the play's own `actionsSpent` is refunded by undo and so cannot measure effort.
- **R8 Daily multiplier 9 and the date source.** Decision: `dailyLevel(year:month:day:)` = (days from 2026-01-01 ×
  9) mod 100 + 1, negative counts wrapped into 0 … 99, days by the proleptic Gregorian civil-day formula in integers
  (feature 535's `daysFromCivil`), years 1 … 9999, nil for an impossible date; the date reaches the core only as
  `mode.daily [year, month, day]`, read by the presenter with the local calendar (`Calendar.current`, year, month and
  day components of now) and sent as values; tests inject dates as values. Rationale: 9 is coprime with 100 (100
  consecutive days visit every level) and unused (every prime below 100 coprime with 100 is taken); known values
  2026-01-01 → 1, 2026-01-02 → 10, 2026-11-29 → 89, 2027-01-01 → 86, 2025-12-31 → 92, 2028-02-29 → 2, 2036-12-31 →
  54 (recomputed in this plan). Alternatives: a clock in the core (rejected: Principle VII).
- **R9 Practice budget.** Decision: `mode.practice` reopens the current level fresh on
  `StarlightSurveyorsExperienceCore.practiceLevel(of:)`, a copy through the public `StarlightSurveyorsLevel` init
  (same id, seed, stars, lenses, near, zooms, zoom, start `(x, y, z)`, turnable, checkpoints, tutorial; budget
  `StarlightSurveyorsMode.practiceBudget` = `StarlightSurveyorsLevel.budgets.upperBound` = 24); no stars, no
  unlocks. Rationale: same seed, so records replay; depth failures need 9 … 21 turns, within 24 on all 100 levels.
- **R10 Schema 2, migration and digest v2.** Decision: payload `{"level", "mode", "progress", "records", "tutorial"}`
  with sorted keys (mode `{"mode": "campaign" | "practice"}` or `{"level": n, "mode": "daily"}`; progress
  `{"frontier", "solved": [{"actionsSpent", "level", "stars"}]}` sorted by level), `MigrationChain(currentVersion: 2,
  steps: [1: migratedToSchemaTwo])`: no won levels, frontier = the restored level, campaign, tutorial absent (so
  `initial(level:)`), records replayed exactly. Refusals: undecodable payload, invalid progress (frontier or a won
  level outside 1 … 100, repeated, stars outside 1 … 3, count below 1), unknown mode or step, a daily mode naming
  another level → `.damaged`; the payload's `level` outside 1 … 100 → `.levelNumber` (as schema 1); a trace the kernel
  refuses → `.kernel`; a newer envelope by the engine. Digest domain `"r02-g25.starlight-surveyors.v2"`: level, play
  fingerprint, progress (its sorted-key encoding) and mode; the tutorial step is snapshotted and in `==` but not
  digested. Rationale: feature 535's shape, so the shared snapshot migrations apply unchanged. The spec's "a level or
  frontier outside 1 … 100 … throws `.damaged`" is read as a progress entry's level; the payload's own level keeps
  `.levelNumber` (the spec names both).
- **R11 `level.next` without wrap and the changed tests.** Decision: `level.next` opens the next open level in campaign
  mode (`progress.nextOpen(after:)`), refused `r02-g25.locked` when none (always from level 100);
  `StarlightSurveyorsScenarios.nextLevel(after:)` becomes `-> Int?` (nil after 100) with `moveOnEntries(_:)` (from 100
  the refusal, then `level.select [1]`). Full-playthrough already wins levels 1, 2, 3 before each `level.next`; no
  acceptance row uses `level.next`. Changed assertions: those the spec names, plus `StarlightSurveyorsViewOrbitTests.
  thePresentationStateReturnsToItsDefaults`, which sends `level.next` from an unwon level 1 (not a wrap; now refused),
  rewritten to win the certified plan first. Rationale: a wrap or an unwon move would bypass the frontier rule.
- **R12 Refusal codes and new controls.** Decision: `StarlightSurveyorsExperienceRule.locked = "r02-g25.locked"`,
  `.date = "r02-g25.date"`; `not-whole` covers the new values; controls appended in this order: `level.select [1 …
  100]`, `mode.daily [1 … 9999, 1 … 12, 1 … 31]`, `mode.practice`, `mode.campaign`, `tutorial.dismiss` (8 → 13; the
  rejection scenario gains feature 535's wrong-count, out-of-range, not-whole, locked and date rows). The presenter's
  `refusalText(code:)` gains words for both codes ("that level is not open yet: win the level before it", "there is no
  next open level", "that date does not exist"). Choosing a level or a mode starts a fresh play (records dropped,
  presentation state at its defaults, tutorial at `initial(level:)`). Rationale: clarification Q5, FR-R02G2505-010.
- **R13 Persistence path.** Decision: progress lives only in the experience state and its snapshot (schema 2); no
  file, defaults or keychain write in this feature. Rationale: saving to disk is R02-G25-07; the schema examples come
  with R02-G25-09, as Crystal Quarry's did at R02-G24-09; `app-unit` runs because the schema changes (AppModelTests
  require examples only once the experience is available at X-R02-G25).
- **R14 Panel and identifiers.** Decision: a teaching block under the header — tutorial text (`tutorial`, kept) with
  "Dismiss tutorial" (`dismiss-tutorial`), "Hint" (`hint`, value "none shown" or "level n of 3") with `hint-text`, the
  explanation in the existing `failure` row, `band` ("Band b of 5"), `goal` ("Win in at most k turns and zooms for 3
  stars"), `stars` ("Best: s of 3 stars" / "Best: not won yet") — and a progress block: `mode`, "Campaign"
  (`campaign`), "Daily" (`daily`), "Practice" (`practice`), "Level -" and "Level +" (`level-minus`, `level-plus`) over
  the open levels 1 … frontier with each level's band and stars in the label (`level-picked`), "Play level"
  (`play-level`, `level.select [n]`). Buttons only (never a segmented picker or stepper), wrapping text, labels,
  values and identifiers; existing identifiers unchanged. Rationale: feature 535's panel; the spec's "list of open
  levels … as buttons" is met by the button picker over the open levels (a 100-row list would push the controls off
  the panel). Alternatives: a list of up to 100 buttons (rejected: panel length on iPhone).
- **R15 Hints off the main actor.** Decision: `StarlightSurveyorsPresenter.hintTexts(_:certified:) -> [String]?`
  (nonisolated: the three texts of one plan) runs in `Task.detached`; a generation counter raised by every new search
  and every hidden hint; a finished search owns the hint only when its generation is current and its play equals the
  presenter's; "Finding a hint…" while searching. Rationale: clarification Q5; a 15,000-state search must never stall a
  frame.
- **R16 Test seeds, counts and chunks.** Decision: seed 2_545; hints — per band of 20 every opening's plan is the
  witness and exact hints then the commit win with the certified length (5 groups); 200 seeded reachable states (seed
  2_545 + group, 8 × 25; 0 … 4 random legal actions, unlocks included, sometimes one undone) with every exact hint
  accepted by the kernel, stuck only when an independent brute force (depth-first over `StarlightSurveyorsPuzzle`
  positions, locks judged by `StarlightSurveyorsSky.report` rather than `passes`, memo per (pose, locks, depth left))
  finds no win within min(actions left, 8), and work ≤ 15,000; failures — 500 seeded (seed 2_545 + 100 + quarter, 4 ×
  125, every fifth aimed at depth, edge, aperture, glare, unfinished in turn; depth by the shortest turn route to a
  required star behind the near depth, in practice mode when the campaign budget is short; glare on levels 36 and 41
  with 2 and 6 turns and zooms); progress — tutorial on levels 1 … 3 by the witnesses (aim → lock → commit → done), 500
  seeded step walks never moving back, star edges, a 100-level script, every date 2026-01-01 … 2036-12-31 against an
  independent day count; migration — a schema-1 payload of every level 1 … 100 in 10 groups. Plain loops, explicit
  types, each test under 10 s asserted locally only. All tests join the `StarlightSurveyors` filter, already in
  round-two chunk 1 and CI's round02 half b; no new chunk.
- **R17 Risks.** (1) The pass memo or search could exceed 10 s on a slow host for 25 states — measured once locally,
  bounded by the 15,000 work bound; split groups if needed. (2) Depth failures need long turn routes; the aimed walk is
  a BFS of at most ~50,000 poses (octahedral count for 21) per aimed level, run only for every fifth failure. (3) The
  manifest's digests all change with v2; regenerate before `host-4`. (4) The ViewOrbit test change (R11) is outside the
  spec's list; the analyze step should confirm it. (5) No name contains a denylisted token (the dependency audit).
