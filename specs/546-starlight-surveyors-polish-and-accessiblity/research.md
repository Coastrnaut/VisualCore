# Research: R02-G25-06

- **R1 Feedback from the old and new core.** Decision: a pure plan (text, kind, haptic, trigger) from the old and new
  adapter core, as feature 536, first match wins: a level or mode change (`level.next`, `level.select`, `mode.*`, a
  reset) plans "Level n, band b, <campaign|practice|daily>." with feature 545's tutorial step text while shown; the
  same untouched play reopened with its tutorial shown again plans the same `level` plan; a new end (a commit, or a
  redo that commits again) plans only its outcome (a win "Every required star sits inside its lens and the
  constellations crystallize. Level won spending a turns and zooms, k of 3 stars." with
  `StarlightSurveyorsProgress.actionsSpent(_:)` and `stars(actionsSpent:certified:)` against `certifiedActionCount`,
  no stars in practice; a failure with `failureExplanation?.text`, its advice alone when there is none); accepted player
  records plan the last of the new records ("Gimbal y turned to −15°.", "Zoomed in to 2.5×, setting 3 of 4.",
  "Checkpoint k locked at x 30°, y −15°, z 0°, zoom 2.5×.", "Checkpoint k unlocked.", "Undone.", "Redone."), each
  followed by the progress tail; event records alone and the tutorial's dismissal plan `none`. Rationale: exact tests;
  the presenter only routes. The trigger (the control, the bare refusal code, "hint" or "level") feeds the log.
  Alternatives: planning from the action sent (rejected: a gesture sends several, a burst plans the last record).
- **R2 The progress tail.** Decision: " i of n required stars inside their lenses at checkpoint k" (i the preview's
  pairs with `projected`, `insideViewport` and `insideLens`, n its pairs, k the next checkpoint from 1), then ", bright
  star s glaring through lens l" per preview glare entry, then ", c of K checkpoints locked, committing now would win
  (or would fail), a actions left." ("1 action left"); with no checkpoint next (`report.preview` nil) the stars clause
  and the locked count are replaced by " every checkpoint locked" (the count would read K of K). Rationale: the same
  facts the panel's text line and progress give, in one sentence. Alternatives: keeping "K of K checkpoints locked"
  beside "every checkpoint locked" (rejected: says the same twice).
- **R3 The outcome is never lost.** Decision: the shared `ExperienceFeedback` keeps only the newest held announcement
  and exposes no pending one, so a pure rule `StarlightSurveyorsFeedbackPlan.speaks(_:at:lastOutcomeAt:)` says whether
  a routed plan's text is spoken: a `state` or `rejection` within 0.5 s of the last routed `outcome` is logged and felt
  but not passed to `announce`. The presenter keeps the time of the last outcome from its injectable feedback clock
  (`CACurrentMediaTime` by default; tests pass the same clock to the route). Rationale: the route stays shared and
  unchanged. Alternatives: a VisualCore planner change (rejected: a VisualCore API change for one game).
- **R4 Refusal sentences.** Decision: `refusalText(code:)` with the engine's `action.rule.` and the game's `r02-g25.`
  read off (`bareCode(_:)`), one sentence per bare code (clarification Q1: `stage`, `action`, `budget`, `stale`,
  `level` and `generation`, `locked`, `date`, `not-whole`, `step`, the default); the mirror's `refusalText(code:
  control:)` and `refusalMessage(code:control:)` forward to it, so the panel shows the sentence alone in place of "That
  change was refused: …" (`control` no longer changes the words: `locked` reads "That level is not open yet, or there
  is no next open level."); the mirror's `lockedText`, `noNextText` and `dateText` go unused and are removed. A
  gesture's own explanation (`explainedRefusalCode`) and a preview's refusal words stay feature 544's. Rationale: one
  sentence spoken and shown. Alternatives: keeping the control-dependent words (rejected: the plan is a function of the
  code alone, as feature 536).
- **R5 Lights eased by the frame clock.** Decision: glow, won and one level per glow shell ease (0.15 s; 0.45 s under
  Reduce Flashing, finishing before turning back); the first frame settles, as does a frame whose time does not
  advance; the presenter owns the lights, so a tier change or a memory warning resets nothing; shells are keyed by
  element (`designatedStar(checkpoint:star:)`, `heldLens(_:)`, `rayTube(checkpoint:star:)`,
  `constellationLine(checkpoint:line:)`), so shells that appear start at 0 and shells that vanish fade out and are
  dropped. The glow targets 0.35 only on the play's failure (stage `failed`, or `result` with a failure), never on the
  snapshot's `failure`, which is the report's prediction while playing. Rationale: the programs already take `u_won` as
  0 … 1 and a glow gain. Alternatives: a per-shell uniform (rejected: a GLSL change).
- **R6 Shell factors in the glow mesh.** Decision: `GlowItem` gains its `StarlightSurveyorsShellKey`, built in
  `glowItems` from `layout.drawn` (the pair's `checkpoint` and `star`) for designated stars and ray tubes, the lens
  index for held lenses and the line's index in `constellationLines(checkpoint:)` for won lines; a public
  `glowKeys(_:)` lists them in drawing order; `glow` and `glowPart` take optional shell levels (nil, the default, keeps
  today's factors bit for bit; a level scales shell k's factor); the scene rebuilds only the glow mesh when a level
  crosses a 1/32 step, the set of shells changes or the lights settle, at most once per drawn frame. Rationale: the
  factor is vertex data; the instrument and sprite meshes do not depend on the lights. Alternatives: keying by
  drawing order (rejected: a turn reorders the drawn stars).
- **R7 The won blaze.** Decision: `u_won` = `lights.won` × `wonLight(won: true, limit:)` for the instrument and glow
  programs (1 or 0.5 at rest), so the blaze of the constellation lines and held lenses, the rings' radiance and the
  won glow fade together; without lights the snapshot's value is drawn at once. What the commit changes in geometry
  (solid faceted lines, ray tubes 70 % → 100 %) appears at once. The fallback draws no blaze or glow and is unchanged.
  Rationale: one level drives every won brightness.
- **R8 Reduce Motion and Reduce Flashing.** Decision: the scene's `motion` is `motion(reduceMotion: reducedMotion ||
  reducedFlash)`, holding the twinkle, sparkle, stardust and ray pulse still under either; the presenter passes
  `reduceMotion || reduceFlashing` to `snapshot(time:reduceMotion:)`, so f is 1 on the first won frame under either and
  the blaze, radiance and won shells then fade in over 0.45 s under Reduce Flashing; the glow cap stays
  `glowLimit(reduceFlashing:)`. Rationale: a crystallizing, brightening instrument reads as flicker.
- **R9 The audition recipe.** Decision: q = ⌊4 · i / n⌋ of the next checkpoint's required stars inside their lenses
  (as the tail counts them), q = 4 with every checkpoint locked; tone 220 Hz × 2^(3 · q / 12) (A3 … A4); "passes" when
  `StarlightSurveyorsSolver.passes(level, checkpoint: locks.count, pose:)` holds, or with every checkpoint locked when
  the report wins; then the tone with a fifth (× 3/2), otherwise a partial 3 Hz above, gain 0.04 each, 0.6 s linear
  decay; played after each accepted turn, zoom, lock, unlock, undo or redo that leaves the play playing, never for a
  preview, a refusal or the commit. Rationale: four minor-third steps up to the octave; a failing pose beats.
  Alternatives: a tone per gimbal angle (rejected: the angle says nothing of progress).
- **R10 The ambient recipe.** Decision: as feature 536 with the quarters of the checkpoints locked (⌊4c / K⌋) in place
  of the target gems exposed, and a share partial at the root × 3 with 0.6 × i / n when a checkpoint is next and i > 0
  in place of the energy partial; root step from the actions left of the play's budget (4·left > 3·budget, 2·left >
  budget, 4·left > budget); won adds the octave (merged) and two swells; failed halves amplitudes and gain; at most
  1 + 3 + 1 partials while a checkpoint is next, 1 + 4 with every checkpoint locked; 16 s, 15 s for the 4/3 root. The
  residuals, the glare and the zoom do not enter. Rationale: the same tested loop rules and player.
- **R11 Panel accessibility.** Decision: one adjustable element per turnable gimbal ("Gimbal x", value "−15°",
  `gimbal-x`, increment and decrement sending `gimbal.turn [axis, ±1]`) and one for the zoom ("Zoom", value "2.5×,
  setting 3 of 4", `zoom`, increment `zoom.step [1]`), each send through the presenter's `send` (refusals shown,
  logged and announced); a summary element ("Observatory", `summary`); a Sound toggle (`sound`, "on" or "off"); values
  on Turn, Zoom, Lock, Unlock, Commit, Undo, Redo, Next level, the Inspect buttons, Reset view, the hint and the rest
  (clarification Q2); system text styles; rows that become columns at accessibility sizes; a 520-point readable width
  on iPad; the new identifiers added to `StarlightSurveyorsControls.identifierNames`. Rationale: as feature 536.
- **R12 Tests that change on purpose.** Decision: the three refusal-line tests of `StarlightSurveyorsTeachingTests`
  (and its helper) take the sentences; `StarlightSurveyorsRenderTests.aWonCommitCrystallizesTheConstellations` stays
  unless its first checked still (at least 0.75 s after the commit frame) fails to settle `u_won` 1, then gains one
  settling still as feature 536; `StarlightSurveyorsFallbackTests.reduceFlashingCapsTheGlow` and
  `reduceMotionKeepsTheFrameStill` stay. All are named in the tasks. Seed 2_556 (2_546 is taken by Crystal Quarry's
  tests and `StarlightSurveyorsInvariantTests`).
