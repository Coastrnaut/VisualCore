# Research: R02-G22-06

- **R1 Feedback from the old and new core.** Decision: a pure plan (text, kind, haptic, trigger) from the old and new
  adapter core, as feature 506. The run always ends the level and plans only its outcome; an arrangement action never
  ends it; a level or mode change plans "Level n, band b, <mode>." with feature 515's tutorial step text when shown.
  The terminals reached come from the play's report of the current arrangement. Rationale: exact tests; the presenter
  only routes. The trigger (the control, the bare refusal code, "hint" or "level") feeds the log.
- **R2 Lights eased by the frame clock.** Decision: glow, won and one level per glow shell ease (0.15 s; 0.45 s under
  Reduce Flashing, finishing before turning back); the first frame settles; the presenter owns the lights, so a tier
  change or a memory warning resets nothing; shells are keyed by their element (the root, terminal t, the bloom of a
  consumed nutrient at cell c), so shells that appear start at 0 and shells that vanish fade out. Rationale: the
  programs already take `u_won` as 0 … 1 and a glow gain. Alternatives: a per-shell uniform (rejected: a GLSL change).
- **R3 Shell factors in the glow mesh.** Decision: `glow` and `glowPart` take optional shell levels (nil keeps today's
  factors bit for bit); the scene rebuilds the glow mesh when a level crosses a 1/32 step or settles, at most once per
  drawn frame. Rationale: the factor is vertex data.
- **R4 Fallback won look.** Decision: the fallback blends its not-won and won colours by the won level, rebuilt at each
  tenth, as feature 506. Rationale: level-2 has no glow shells, so the won level alone drives the look.
- **R5 Reduce Motion and Reduce Flashing.** Decision: the scene passes `motion(reduceMotion: reducedMotion ||
  reducedFlash)`, so the vein pulses, ripples, fuzz and spores hold their time-zero places under either setting; the
  glow cap stays `glowLimit(reduceFlashing:)`. Rationale: pulsing bright veins read as flicker.
- **R6 The audition recipe.** Decision: tone 220 Hz × 2^(n / 12), n = 2 × min(column, 7); a cell where a change can be
  made (playing, and the puzzle's legal moves hold a nutrient, blocker or clear on it) with a fifth, any other with a
  partial 3 Hz above, gain 0.04 each, 0.6 s linear decay; played on a cursor move and after an accepted change of the
  cursor cell, never for a preview. Rationale: eight whole-tone steps across the board; a blocked cell beats.
- **R7 The ambient recipe.** Decision: as feature 506 with the quarters of the terminals reached in place of the worlds
  keeping their light, and a weight partial at the root × 3 with the base amplitude × min(weight, limit) / limit when
  the weight is above 0. Rationale: the same tested loop rules and player; the network's weight is heard.
- **R8 Panel accessibility.** Decision: adjustable cursor column and row, direction and shown pulse with the words of
  clarification Q4; a summary element; a Sound toggle; system text styles; rows that become columns at accessibility
  sizes; a 520-point readable width on iPad; the refusal sentence of `MyceliumArchitectFeedbackPlan.refusalText(code:)`
  in place of "That change was refused: …". Rationale: as feature 506.
- **R9 Tests that change on purpose.** Decision: `MyceliumArchitectRenderTests.aWonLevelOpensEveryTerminal` draws a
  settling frame before its checked frames if it checks the won look; `MyceliumArchitectTeachingTests`' refusal-line
  expectations become the refusal sentence. All are named in the tasks.
