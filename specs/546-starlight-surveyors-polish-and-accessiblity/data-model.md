# Data model: R02-G25-06

| Entity | Fields | Rules |
|---|---|---|
| `StarlightSurveyorsFeedbackPlan` | text, kind, haptic, trigger | old and new core; a commit plans its outcome only |
| `StarlightSurveyorsFeedbackEntry` | kind, text, haptic, trigger | one per routed plan, oldest first, ≤ 256 |
| `StarlightSurveyorsLights` | glow, won, level per glow shell | linear easing 0.15 s / 0.45 s under Reduce Flashing |
| `StarlightSurveyorsShellKey` | designated star, held lens, ray tube, won line | the elements `glowItems` lists |
| `StarlightSurveyorsAudition` | partials (frequency, gain) | 0.6 s linear decay; gain 0.04 each |
| Ambient recipe | root step 0 … 3, partials, loop length | a valid `AmbientLoopRecipe` of the shared player |

- **Feedback plan**: refusals as sentences (clarification Q1, the `action.rule.` and `r02-g25.` prefixes read off);
  equal inputs give equal plans; the trigger is the control (`gimbal.turn`, `zoom.step`, `checkpoint.lock`,
  `checkpoint.unlock`, `alignment.commit`, `play.undo`, `play.redo`), the bare refusal code, "hint" or "level". A
  `state` or `rejection` within 0.5 s of the last routed `outcome` is logged and felt, not spoken. Haptics: selection
  for an accepted turn, zoom, lock, unlock, undo or redo; success for a win; warning for a failure; error for a
  refusal; none for a level change and a hint. The feedback log is never saved or sent.
- **Progress tail**: " i of n required stars inside their lenses at checkpoint k[, bright star s glaring through lens
  l …], c of K checkpoints locked, committing now would win (or would fail), a actions left."; with no checkpoint next
  " every checkpoint locked, committing now would …, a actions left."; "1 action left" for one.
- **Lights**: glow 0.7 playing, 1 won, 0.35 failed (stage `failed`, or `result` with a failure); won 1 once won, else 0;
  a shell 1 while `glowItems` lists its element (every drawn designated star inside the viewport, every held lens,
  every ray tube of a drawn pair, after a won commit every constellation line), else 0; a started fade finishes before
  turning back under Reduce Flashing; the first frame settles.
- **Audition**: q = ⌊4 · i / n⌋ (4 with every checkpoint locked); tone 220 Hz × 2^(3 · q / 12); with the tone × 3/2
  when the next checkpoint passes at the pose (`StarlightSurveyorsSolver.passes`; the report winning when every
  checkpoint is locked), with a partial 3 Hz above the tone when not.
- **Ambient recipe**: root 110 Hz × (1, 9/8, 5/4, 4/3) by the actions-left share; one partial per quarter of the
  checkpoints locked (⌊4c / K⌋ ≤ 4, at root × 5/4, 3/2, 2, 5/2, amplitude 0.6); a share partial at root × 3 with 0.6 ×
  i / n when a checkpoint is next and i > 0; the octave (merged) and two swells per loop when won, halved amplitudes
  and gain when failed; ≤ 6 partials, gain ≤ 0.3 (0.2 base), 4 … 16 s, a whole number of cycles per partial.
- **Summary**: "a actions left. <Progress>. Committing now would win. (or: Committing now would fail:
  <failureDescription>.) Checkpoint k: i of n required stars inside their lenses. (with "Bright star s glares through
  lens l." per glare entry; or: Every checkpoint is locked.) Level n, band b." — the progress being
  `progressDescription` without its closing actions left, capitalised.
- **Sound choice**: on or off, off by default, held by the presenter; plays exactly while on, on screen and active.
