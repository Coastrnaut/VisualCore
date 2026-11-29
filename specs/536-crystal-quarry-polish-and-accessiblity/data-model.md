# Data model: R02-G24-06

| Entity | Fields | Rules |
|---|---|---|
| `CrystalQuarryFeedbackPlan` | text, kind, haptic, trigger | from the old and new core; a commit plans only its outcome; a selection or rotation alone plans nothing |
| `CrystalQuarryFeedbackEntry` | kind, text, haptic, trigger | one per routed plan, oldest first, at most 256; never saved or sent |
| `CrystalQuarryLights` | glow, won, level per glow shell | linear easing 0.15 s / 0.45 s under Reduce Flashing |
| `CrystalQuarryShellKey` | gem node i, seam i, fracture i | the elements `glowItems` lists |
| `CrystalQuarryAudition` | partials (frequency, gain) | 0.6 s linear decay; gain 0.04 each |
| Ambient recipe | root step 0 … 3, partials, loop length | a valid `AmbientLoopRecipe` of the shared player |

- **Feedback plan**: refusals as sentences (clarification Q1, the `action.rule.` prefix read as the bare code); equal
  inputs give equal plans; the trigger is the control, the bare refusal code, "hint" or "level". A `state` or
  `rejection` within 0.5 s of the last routed `outcome` is logged and felt, not spoken.
- **Lights**: glow 0.7 playing, 1 won, 0.35 failed (only once the play failed); won 1 once won, else 0; a shell 1 while
  `glowItems` lists its element (every gem; every exposed seam of the current report; after a commit the first 64
  fractures), else 0; a started fade finishes before turning back under Reduce Flashing; the first frame settles.
- **Audition**: tone 220 Hz × 2^(n / 12), n = 2 × min(column, 7); with the tone × 3/2 when a split on the selected
  plane or a lift can be made on the piece at the cursor, with a partial 3 Hz above the tone when not.
- **Ambient recipe**: root 110 Hz × (1, 9/8, 5/4, 4/3) by the actions-left share; one partial per quarter of the
  target gems exposed (≤ 4, at root × 5/4, 3/2, 2, 5/2, amplitude 0.6); an energy partial at root × 3 with 0.6 ×
  max(e, 0) / E when e > 0; the octave (merged) and two swells per loop when won, halved amplitudes and gain when
  failed; ≤ 6 partials, gain ≤ 0.3 (0.2 base), 4 … 16 s, a whole number of cycles per partial.
