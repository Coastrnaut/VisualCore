# Research: R02-G24-06

- **R1 Feedback from the old and new core.** Decision: a pure plan (text, kind, haptic, trigger) from the old and new
  adapter core, as feature 526, first match wins: a level or mode change (`level.next`, `level.select`, `mode.*`, a
  reset) plans "Level n, band b, <campaign|practice|daily>." with feature 535's tutorial step text while shown; a new
  end (a commit, or a redo that commits again) plans only its outcome (a win with the actions spent and the stars, a
  failure with feature 535's `CrystalQuarryFailureExplanation`); accepted player records plan the last of the new
  records (a stroke's select and split plan the split), each followed by the progress tail; a `select` or `rotate`
  alone plans `none`. The targets exposed count only target nodes of the new report's `exposedNodes`; the energy reads
  `crystalQuarryNumber`. Rationale: exact tests; the presenter only routes. The trigger (the control, the bare refusal
  code, "hint" or "level") feeds the log.
- **R2 The outcome is never lost.** Decision: the shared `ExperienceFeedback` keeps only the newest held announcement
  and exposes no pending one, so a pure rule `CrystalQuarryFeedbackPlan.speaks(_:at:lastOutcomeAt:)` says whether a
  routed plan's text is spoken: a `state` or `rejection` within 0.5 s of the last routed `outcome` is logged and felt
  but not passed to `announce`. The presenter keeps the time of the last outcome from its injectable feedback clock
  (`CACurrentMediaTime` by default; tests pass the same clock to the route). Rationale: the route stays shared and
  unchanged. Alternatives: a VisualCore planner change (rejected: a VisualCore API change for one game).
- **R3 Lights eased by the frame clock.** Decision: glow, won and one level per glow shell ease (0.15 s; 0.45 s under
  Reduce Flashing, finishing before turning back); the first frame settles, as does a frame whose time does not
  advance; the presenter owns the lights, so a tier change or a memory warning resets nothing; shells are keyed by
  element (gem node i, seam i, fracture i), so shells that appear start at 0 and shells that vanish fade out and are
  dropped. The glow targets 0.35 only on the play's failure (stage `failed`, or the result after it), never on the
  report's prediction. Rationale: the programs already take `u_won` as 0 … 1 and a glow gain. Alternatives: a
  per-shell uniform (rejected: a GLSL change).
- **R4 Shell factors in the glow mesh.** Decision: `glowItems` carries each item's `CrystalQuarryShellKey`; a public
  `glowKeys(_:)` lists them in drawing order; `glow` and `glowPart` take optional shell levels (nil keeps today's
  factors bit for bit; a level scales shell k's factor); the scene rebuilds only the glow mesh when a level crosses a
  1/32 step, the set of shells changes or the lights settle, at most once per drawn frame. Rationale: the factor is
  vertex data; the board mesh does not depend on the lights.
- **R5 The won blaze.** Decision: `u_won` = `lights.won` × `wonLight(won: true, limit:)` for both programs (1 or 0.5
  at rest), so the blaze, the won sparkle and the glow factors' rise fade together; without lights the snapshot's
  value is drawn at once. The fallback draws no blaze or glow and is unchanged. Rationale: one level drives every won
  brightness.
- **R6 Reduce Motion and Reduce Flashing.** Decision: the scene passes `motion(reduceMotion: reducedMotion ||
  reducedFlash)`, holding the dashes, sparkle and dust still under either; the presenter passes `reduceMotion ||
  reduceFlashing` to `snapshot(time:reduceMotion:)`, so the lift shows at once under either; the glow cap stays
  `glowLimit(reduceFlashing:)`. Rationale: a rising, brightening piece reads as flicker.
- **R7 The audition recipe.** Decision: tone 220 Hz × 2^(n / 12), n = 2 × min(column, 7); "can act" when the play is
  playing and `CrystalQuarryPuzzle.apply` accepts `split(p, selected plane)` or `lift(p)` for the piece p holding the
  cursor cell (equal to membership in `moves(in:)`, which lists up to 612); then the tone with a fifth, otherwise a
  partial 3 Hz above, gain 0.04 each, 0.6 s linear decay; played on a cursor move, an accepted change and a plane
  selection or rotation, never for a preview. Rationale: eight whole-tone steps; a blocked cell beats.
- **R8 The ambient recipe.** Decision: as feature 526 with the quarters of the target gems exposed in place of the
  canyon cells on target, and an energy partial at the root × 3 with 0.6 × max(e, 0) / E when e > 0 in place of the
  ridge partial. Supported pieces and critical gems kept whole do not enter. Rationale: the same tested loop rules and
  player; the energy budget is heard.
- **R9 Panel accessibility.** Decision: adjustable cursor column and row and selected plane with the words of
  clarification Q2 (the plane's increment and decrement send `plane.select [i ± 1]`, clamped); a summary element; a
  Sound toggle; values on Rotate, Split, Unsplit, Lift, Unlift, Commit, Undo, Redo, the hint and the rest; system text
  styles; rows that become columns at accessibility sizes; a 520-point readable width on iPad; the refusal sentence of
  `CrystalQuarryFeedbackPlan.refusalText(code:)` in place of "That change was refused: …". Rationale: as feature 526.
- **R10 Tests that change on purpose.** Decision: `CrystalQuarryRenderTests.aWonCommitPartsTheSlate` draws settling
  frames before it checks `u_won` 1; any refusal-line expectation of features 534 and 535 becomes the refusal
  sentence; `CrystalQuarryFallbackTests.reduceFlashingCapsTheGlow` and `reduceMotionKeepsTheFrameStill` stay. All are
  named in the tasks.
