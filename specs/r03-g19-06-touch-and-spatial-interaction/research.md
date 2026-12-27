# Research: R03-G19-06 — Pendulum Timeglass touch and spatial interaction

Decisions D0 … D14. **[M]** marks a figure of a Python model of 2026-12-27: a prediction, not a measurement of the
app. **[L]** marks a figure from a run-check log of an earlier gate. Nothing of this gate was built or tested. The
model is independent of the repository's Swift code and reads only the stored curriculum. It lies in `<scratch>` and
moves to `.autonomy/private/lead-scripts/g1906/` with the plan.

**Corrected at checklist, 2026-12-27**: D1 (swings of pt-013 at N 18, F19), D3 and D4 (highlight changes counted, F11),
D11 (gain 0.2, F20), D13 (shared `endForCommand()`, F1 and F2).

## D0: the flash model and its calibration

- The model writes out rules, layout, camera, deformation, class colours and a rasteriser of its own, at 128 × 128
  pixels, and takes the mean encoded luminance of each 8 × 8 block. It counts flashes as the shared `FlashCounter`: a
  swing is a change of at least 0.1 whose darker end is below 0.8, two opposite swings are one flash.
- Calibration on the step R03-G19-05 measured (pt-033, ticks 2 to 3, 16 frames): largest region change 0.1071 [M],
  0.1086 on the simulator [L]; 1 flash in both.
- Not in the model: antialiasing of the real rasteriser, glow and, in most runs, the beat. Four of the cases below were
  run again with the beat; none rose above 5 swings [M].

## D1: how the opposite step was searched (FR-006, SC-006)

Every step from tick t to t + 1 of a level was played to and fro at full speed. The table gives the worst of all
60-frame windows. "Targets" are the 674 steps of the 100 stored targets, which SC-006 asks for. "Starts" are the 674
steps of the 100 start schedules, added because players begin there.

| Schedules | Rest | Steps by flashes, N 16 | Worst step over N 16 … 20 |
|---|---|---|---|
| targets | 0 | 660 × 0, 14 × 2 | pt-011 1 → 2 at N 20: 3 flashes, 6 swings |
| targets | 2 | 660 × 0, 1 × 1, 13 × 2 | pt-011 1 → 2 at N 20: 3 flashes, 6 swings |
| targets | 4 | 660 × 0, 7 × 1, 7 × 2 | pt-011 1 → 2 at N 20: 2 flashes, 5 swings |
| targets | 6 | 660 × 0, 14 × 1 | pt-011 1 → 2 at N 20: 2 flashes, 5 swings |
| targets | 8 | 660 × 0, 14 × 1 | pt-011 1 → 2 at N 20: 2 flashes, 4 swings |
| starts | 0 | 649 × 0, 24 × 2, 1 × 4 | **pt-013 1 → 2 at N 16: 4 flashes, 8 swings** |
| starts | 2 | 649 × 0, 1 × 1, 23 × 2, 1 × 3 | pt-013 1 → 2 at N 16: 3 flashes, 7 swings |
| starts | 4 | 649 × 0, 20 × 1, 4 × 2, 1 × 3 | pt-013 1 → 2 at N 16: 3 flashes, 6 swings |
| starts | 6 | 649 × 0, 24 × 1, 1 × 3 | pt-013 1 → 2 at N 16: 3 flashes, 6 swings |
| starts | 8 | 649 × 0, 24 × 1, 1 × 3 | pt-013 1 → 2 at N 16: 3 flashes, 6 swings |

All [M].

- The largest change of one region is 0.1753 (target of pt-032, 1 → 2); 14 target steps and 25 start steps reach 0.1.
- pt-013 is the worst because one region goes dark, bright and dark **inside one step**: 0.094 … 0.203, two swings per
  step. Its levels at rest differ by only 0.081, so a cut there is no swing at all.
- In the app N is fixed by the level's look: 16, 17, 18, 19 and 20 frames in 4, 33, 28, 24 and 11 levels. pt-013 and
  pt-011 take 18. With N 18 pt-013 gives 3 flashes (7 swings) without a rest and 2 flashes (5 swings) with 6 frames.
- Walks of five steps in any mix of directions: at most 2 flashes on targets at every rest, and at rest 6 on starts at
  most 3 (6 swings).

**Searching only the targets would have missed the one step that breaks the rule without a rest.**

## D2: the rest and the gap are 6 and 10

**Decision.** `turnRest` 6, `cutGap` 10.

- With a rest of 6 no searched case is above 3 flashes, at any N. Without one the rule breaks (D1).
- At N 16, 8 frames remove no flash from the worst case, and 10 do not help the random sequences of D3. A longer rest
  only slows the turn of the finger.
- 4 would pass the same search. 6 is kept: it is the spec's candidate, it is the number measured for Time-Lock Labyrinth
  [L], and it leaves one swing more room on the target steps (3 instead of 4).

This fixes the number **for building**. The spec's rule stands: the simulator series decide. If one shows more than 3
flashes, the rest grows, never the bound.

## D3: the pacer as a whole

The pacer of [contracts/shared.md](contracts/shared.md) was written in Python and driven for 180 frames per series.
Series: alternating ticks, alternating edits, start against target schedule, both mixed, random walks, a sweep, on all
100 levels at their own N: 3,494 series.

| Rest | Reduce Motion | Series by flashes in the worst window |
|---|---|---|
| 0 | no | 3,322 × 0, 120 × 1, 21 × 2, 31 × 3 |
| 6 | no | 3,309 × 0, 149 × 1, 5 × 2, 31 × 3 |
| 6 | yes | 3,332 × 0, 114 × 1, 16 × 2, 32 × 3 |

- **Never more than 3**, and the threes are cuts at the 10-frame gap, which the bound allows exactly: alternating edits
  and start-against-target jumps on levels such as pt-052 and pt-053. Alternating ticks alone give at most 1 at rest 6.
- A longer search on ten levels with an active region (target and start schedules, 150 random sequences each, rests 0,
  4, 6, 8, 10) also stays at 3 flashes or below. Its worst at rest 6 is pt-032 from the start schedule, 6 swings.
- Bounding argument for cuts: 60 frames hold at most 6 cuts, so at most 6 swings, 3 flashes, whatever is drawn.
- There is **no such argument for steps**, because one step can hold two swings (pt-013). Steps rest on search and test.
- The highlight was not in these series. A second model run at the checklist added it: selections alone, and selections
  mixed with ticks, 10 levels with an active region, 120 random sequences each at rest 6, with and without Reduce
  Motion, at gain 0.8. A selection alone changes one region by up to 0.164 (pt-013). Most: 6 swings, 3 flashes [M].
- Largest change of one toggle from the target: 0.157 (pt-013, slot 0, tick 2); 56 of 4,722 pairs of toggle and tick
  reach 0.1.

**Simulator cases (SC-006).** The spec asks for pt-033 2 ↔ 3 and the worst step. The plan takes five:

| Case | Why |
|---|---|
| pt-033 target, ticks 2 ↔ 3 | comparable with the recorded value 0.1086 [L] |
| pt-013 **start**, ticks 1 ↔ 2 | the worst step of the model, two swings per step |
| pt-032 target, ticks 1 ↔ 2 | the largest region change |
| pt-053 target at tick 1, slot 0 of pendulum 1 toggled at every request | the worst edits; change 0.103, close to the threshold |
| pt-013 target at tick 2, slot 0 of pendulum 0 toggled | the largest change of one toggle |

Each runs with and without Reduce Motion. The "at least 0.1" floor of SC-006 holds for the case set as a whole: a
Reduce Motion cut on pt-013 1 ↔ 2 changes only 0.081 [M], which is correct and no fault of the test.

## D4: `TickPacer` is generic over its content

**Decision.** `TickPacer<Content>` compares whole contents. For this game the content is level, schedule, selection and
gain.

- "Whatever causes them" (FR-006) includes the highlight: a selection change also changes pixels. A second pacer for
  the highlight could add its own 6 changes to the first one's. One content, one pacer.
- A step is allowed only when content is equal, so no step can blend two schedules.
- The step length comes with each call. A new level, another look and Reduce Motion need no reset, and a reset would
  lose the 10 frames.
- Rejected: tick and "revision" numbers instead of the content (the caller could forget to raise one); a pacer per
  level.

An orbit and "Reset view" are not paced: they answer the finger directly. A reset is one jump per double tap or key.

## D5: one `DrawnStatePacer` for the whole life

**Decision (ruling R1).** `TickPacer` records the step's end state on each frame of a step with `record(_:at:)` and
makes cuts with `state(at:wanted:)`. The earlier idea, a fresh `DrawnStatePacer` at each step end, is dropped: recording
gives the same count with no second copy of state.

- **Not asked**: `isReady(at:)` before a step (R03-G18-06, contracts/shared.md, L1, says the same). It would hold a
  scrub for 10 frames after each step in the same direction, and it would turn a `turnRest` of 6 into 10. The
  wait of a step is counted from `countedFrom`.
- **Falling frame numbers**: the end tick is shown, then the next step waits the longer of rest and gap. `turnRest`
  alone would allow a jump every 7 frames, 4 flashes. With the longer wait the model's 17,656 series with falls gave
  17,009 × 0, 557 × 1, 84 × 2 and 6 × 3 flashes, counted over drawn frames [M].
- **60 a second**: every count here assumes it.

## D6: a refused drawing request

The spec's edge case says the pacer does not count a refused request as a change. The pacer cannot know of it, and a
way back (`accepted(Bool)`) would be state that both games must handle for a case that no legal level produces.
**Decision (ruling R4):** the pacer counts it. Effect: the picture stays, the request is not repeated, and the
next change waits at most one gap longer. The calm rule only gets stricter.

## D7: `TickScrub` has its own file in VisualCoreScenes

- Copy check: `SteppedDrag.nudge` clamps to −limit … limit, `SceneSelectionCycle` wraps, `SceneNearest` returns an
  index. None clamps to 0 … H with a remembered start.
- Not in the pacer's file: the controller needs the scrub and never the pacer; the pacer needs no input type.
- Time-Lock Labyrinth is the second caller (spec §Lift candidates).

## D8: the slot strip is shared, without gaps

**Decision.** `PuzzleSlotStrip` and `PuzzleSlotGrid` in VisualCoreUI; sizes in contracts/shared.md §3.

- `PuzzlePanelRow` cannot hold eight buttons: 394 points against 366 usable (`PuzzlePanelControls.swift`,
  `PuzzlePanelScaffold.swift`).
- The second caller is proven from source, not assumed: `LabyrinthToggle` in Time-Lock Labyrinth's
  `TimeLockLabyrinthLevel.swift` names a gate and a slot, and its loops run from 2 to 8.
- Rejected: horizontal scrolling (hides slots and fights the drag), smaller cells (breaks 44 points), a strip in the
  game (a second copy at R03-G20-06).

## D9: the scrub works after the end

`TwistControlGesture` turns a drag that starts on a control into `.explain` when `ended` is true. US2 scenario 4 wants
the scrub after the end. **Decision:** always pass `ended: false`. Nothing else is lost, because this game's drags send
no actions and the rules refuse a late toggle.

## D10: what the picker sees

- Pendulums are meshes at the drawn present, deformed with `TimeglassShading.deformed`, so a tap during a step hits the
  bob where it is seen. Dials and marks are cut by code, echoes by tick; the rest of the scene is not pickable.
- The time field is a flat mesh at the bed's top. It must not win the 22-point fallback: otherwise every drag that
  starts up to 22 points beside the bed would scrub instead of orbit. It is excluded through `fallbackEligible`.
- Pickables are cached per snapshot and present (`ScenePickCache`) and built on touch-down only.

## D11: the highlight

- Two program variants (8 dial, 9 pendulum) as in Color Vaults; the eight base texts stay byte-identical, so the frame
  without a selection cannot change.
- The dial shows two things: "this one" (every code at half strength) and "this slot" (full strength), with no uniform
  more than the shared three. Vectors 22 and 19 [prediction], limit 32.
- The cap is raised to 0.40 for the highlighted parts, below the glow threshold 0.55. Both are linear values. (A2,
  2026-12-27: "a selection never glows" was wrong. With knee 0.5 the glow starts softly at 0.275, so a part at 0.40
  gives 3.6 % of its light to the glow at intensity 1. Color Vaults has the same cap, threshold and knee.)
- `contrastGain` 0.8 is to be measured: SC-007 needs a higher luminance than at 0.5. Near the cap both could be equal.
  If so, the plan's answer is a lower `highlightGain`, not a higher cap.
- **They are equal, so `highlightGain` is 0.2** (corrected at checklist, 2026-12-27). Mean encoded luminance of pendulum
  0 on the start picture, 256 × 256 [M]:

  | Part | pt-001: 0, 0.2, 0.5, 0.8 | pt-081: 0, 0.2, 0.5, 0.8 |
  |---|---|---|
  | bob | 0.506, 0.620, 0.661, 0.662 | 0.505, 0.635, 0.657, 0.655 |
  | tag | 0.534, 0.638, 0.662, 0.662 | 0.517, 0.634, 0.640, 0.640 |
  | badge | 0.534, 0.589, 0.661, 0.662 | 0.517, 0.579, 0.640, 0.640 |
  | chosen slot | 0.333, 0.498, 0.631, 0.660 | 0.451, 0.595, 0.663, 0.663 |
  | other slots, free | 0.304, 0.408, 0.515, 0.585 | 0.277, 0.387, 0.498, 0.577 |

  At 0.5 the bob stands at the cap and Increase Contrast adds nothing (on pt-081 it takes 0.002 away). At 0.2 every part
  gains at least 0.055 and still has room, and the chosen slot stands out more from the others.
- **Badges of pendulums 1 … 3** (found at implement, 2026-12-27): they rise by 0.041 … 0.045 at 0.2 [M], because the
  badge takes half of the gain. At 256 pixels each of them shows at most 3 pixels, so a
  bound on their mean proves nothing: SC-007 asks 0.05 of each part with at least 8 visible pixels, and a rise of the
  smaller ones. Rejected: gain 0.3, at which
  the bob of pt-081 stands at the cap; full gain for the badge, which would make it compete with the chosen slot.

- **The rod is lit too** (found on the first nine stills, 2026-12-27): on pt-081, with four small pendulums, the
  brighter bob alone is not found at once. The rod is the longest part of a pendulum and its role colour, brass, was
  there already, so the codes became 1 … 3. Rejected: a higher gain or cap (no room for Increase Contrast, more glow);
  a frame or a marker (a new part for every pendulum).

**The nine stills, looked at beside the unselected ones** (iOS 27.2, 256 × 256, 2026-12-27):

- pt-001 selection: the only pendulum has a paler rod and a brighter bob than on the unselected still.
- pt-001 slot: the same pendulum; the change of the dial's sector is seen only beside the selection picture.
- pt-001 scrub: the bob hangs on the other side and another echo is lit, so another tick is shown.
- pt-041 selection: the left pendulum's rod is clearly paler than the right one's.
- pt-041 slot: the same pendulum; its sector, too, is told only by comparison.
- pt-041 scrub: the left bob hangs elsewhere than in the selection picture, the right one rests; the left rod is
  still the paler one.
- pt-081 selection: the second pendulum is selected. At 256 pixels it is **not** found at once.
- pt-081 slot: as before; the sector is a few pixels wide.
- pt-081 scrub: three of the four bobs have moved, so another tick is shown.

At the width of a phone (1,170 pixels, a trial picture that is not kept) the second pendulum of pt-081 can be told
from the others by its paler rod and its brighter bob. It is recognisable, not striking. More gain is no remedy,
because bob and tag stand near the cap. The strip names the pendulum in words and outlines the chosen slot. A mark of
its own shape for the selected pendulum and slot is handed to R03-G19-07, the gate of the clues that need no colour.

## D12: readings name numbers

US3 scenario 2 says an echo's reading "is" `PendulumTimeglassRun.describe(_:_:tick:)`; FR-003 wants pendulums named by
number and counterexample 2 wants "reached by slot 2, next slot 0". `describe` says "p0" and does not name the slot that
led to the tick. **Decision:** the map builds its texts from `readout` and the level, and tests compare every fact
(position, held or free, contact) with `describe` on all levels and ticks.

Forms: "tick 3 of 5, reached by slot 2, next slot 0; pendulum 0 at 2, mark 4, held; no contact"; at tick 0 without
"reached by", at H without "next".

## D13: a command during a drag

The shared flow keeps its travel while a command runs, so a later release could still commit; for this game the scrub
would jump back to the finger. **Decision:** the command ends the touch first (contracts/interaction.md §Rules), through
the shared `TwistControlSession.endForCommand()` (L5 of R03-G17-06). (Corrected at checklist, 2026-12-27: this gate had
written the same two calls itself.)

- L5 discards the count only while the session is twisting, so the `.pending` arm must call `session.pend(_:steps:)`.
- L5 covers a press on a control and a scrub. It leaves a press on empty space by design; one private flag covers that.
- A tap is recognised at its lift, so no tap waits for its double tap and nothing is ended when no finger is down.
- Rejected: `cancelTwistTouch()`. It forgets the pointers, so a second finger would start a new touch while the first is
  still down.
- An orbit in progress goes on. Stopping it would need a change of the shared flow for no gain in safety.

## D14: bobs hardly cover echoes in the authored view

The spec's depth-picking example has no clear case: on 390 × 844 in the authored view the nearest an echo's centre comes
to a bob's centre is 0.92 of the bob's radius (pt-066), over all levels at their start schedules and all shown ticks
[M]. At yaw 0 and pitch 0.20 it happens on every level; the clear case is pt-049 at tick 1, where bob 0 (radius 7.5
points, at 195, 445) covers its echo of tick 1 within 0.06 of its radius. The camera limits allow that view (yaw ± π
round 0.6, pitch ± 1.2).

## D15: schedules edited by the player (2026-12-27)

The searches of D1 and D3 use stored schedules with at most one toggle at an end. A sibling game showed that an edited
schedule can flash more, so a second model searched edits [M].

| Rest, gap | Six ordered wishes | Any wishes, newest wins | Reduce Motion |
|---|---|---|---|
| **6, 10** | 6 swings, 3 flashes | 7 swings, 3 flashes | 6 swings, 3 flashes |
| 8, 10 | 6, 3 | 6, 3 | 6, 3 |
| 12, 12 | 6, 3 | 6, 3 | 5, 2 |

**Decision:** the settings stay at 6 and 10. The worst order leaves one swing before a fourth flash. It is pt-032 with
the gain of Increase Contrast: select, toggle and jump, back, tick 3, then steps to 4 and 5.

- Searched: every single toggle of all 200 schedules without a highlight; every reachable schedule of 45 levels; the
  largest toggle of each schedule with a highlight. Not searched: several edits on the other 55 levels, other toggles
  with a highlight outside ten levels, a gain that changes in between. The model holds no glow.
- The worst orders run on the simulator (T-R03G1906-044). `edited-model` repeats only these orders; the full search
  took 610 s on a busy machine, over the limit of an attested run, and is planning data.

## Open until built

`contrastGain`, memory, the simulator flash counts, highlight parity, the real sizes of the strip's buttons, host and CI
times. No device figure can come from this gate.
