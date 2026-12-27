# Research: R03-G23-06 — Aurora Geode touch and spatial interaction

Decisions D0 … D10. **[M]** marks a figure of a model of 2026-12-27: a prediction, not a measurement of the app. **[L]**
marks a figure from a record of an earlier gate. "Arithmetic" is worked out by hand. "Scratch" marks what was compiled
or run in a scratch copy of the repository, never in the repository. No simulator picture of this gate exists yet.

## D0: the models

New at plan, in `models/`, run from the repository root:

| File | Content |
|---|---|
| `agfast.c`, `agbound.py` | the ray caster, look and glow of the specification's `agray.py` in C, and the exact bound |
| `run_bound.py`, `run_trace.py`, `all.sh` | the bound for all levels; the order of wishes behind it; all chunks |
| `run_views.py`, `run_frames.py`, `run_arrows.py` | D1, D5 |
| `bound_*.txt`, `traces.txt`, `any/` | recorded outputs; `any/` without the rule of one light (D2) |
| `near_model.py`, `agfast_p.c` | added at checklist: orders played with another camera, beat or tier |
| `scratch/` | the bodies of the two lifts, their throw-away test and the stubs of the contract, as compiled |

- `agbound.py` run alone compares 15 pictures of five levels, with and without a lit light and in the middle of steps,
  with `agray.py`: the largest difference of a region is 1.1e-8. A picture costs about 1 ms instead of 0.1 … 0.5 s.
- The level camera is now the same for every setting, as in the app; the specification's model moved it a little with
  the verdict.
- A flash is counted as the shared `FlashCounter` does, but stricter: a swing is a change of at least 0.1 in the mean
  linear luminance of an 8 × 8 region, **without** asking that the darker end is below 0.8. Two opposite swings are one
  flash.
- Not in the models: antialiasing, other quality tiers, the beat (held at 0), a camera moved by the finger.

## D1: the framing gets a view as a value

`SphereView(yaw:pitch:pitchRange:)` with `.standard` = 0.6, 0.35, −1.2 … 1.2 becomes the last parameter of five
functions of `SphereFraming` and of `SphereFramer.init` (contract).

- **Bits.** The default runs the same expressions on the same constants. Scratch: the 49 existing framing, framer,
  reframe and carry tests passed on the edited sources, with two new tests: defaults equal at aspects 0.2, 0.46, 1
  and 2.1; yaw 0 with pitch 1.0 and 1.1 gives exactly the authored camera's eye; the pitch stops at 0.6; a reframe keeps
  view and offsets; bad values do not trap.
- **Why a value and not three parameters.** `orbitLimits` builds its limits with `try!`. Loose numbers could trap there;
  a value with a total `init` cannot. And the framer has to carry the view, because `CarrySession.reframe` only
  hands over the framer.
- **Can R03-G24 and R03-G25 use it? Yes, both, without another parameter.** Snowflake Foundry starts at yaw 0, pitch
  1.0, Geode Locksmith at yaw 0, pitch 1.1 (their scene contracts of -04). Both use the shared distance rule. Points per
  world unit at the middle of the view, first view [M]:

  | Game, bounding radius | Window | East–west | North–south at pitch 0.6 | first view | at 1.2 |
  |---|---|---|---|---|---|
  | Aurora Geode 3.42 / 5.81 | 390 × 844 | 50.1 / 29.5 | 28.3 / 16.6 | 42.1 / 24.8 | 46.7 / 27.5 |
  | Snowflake Foundry 4.99 / 10.67 | 390 × 844 | 34.3 / 16.1 | 19.4 / 9.1 | 28.9 / 13.5 | 32.0 / 15.0 |
  | Snowflake Foundry 4.99 / 10.67 | 844 × 390 | 30.8 / 14.4 | 17.4 / 8.1 | 25.9 / 12.1 | 28.7 / 13.4 |
  | Geode Locksmith 3.46 / 4.46 | 390 × 844 | 49.5 / 38.4 | 28.0 / 21.7 | 44.1 / 34.2 | 46.2 / 35.8 |
  | Geode Locksmith 3.46 / 4.46 | 844 × 390 | 44.4 / 34.4 | 25.1 / 19.4 | 39.6 / 30.7 | 41.4 / 32.1 |

  The range 0.6 … 1.2 suits Geode Locksmith. On the largest moulds of Snowflake Foundry it leaves 8 … 9 points per unit
  at 0.6, below the 10 points of a drag; that game will want a lower end nearer to 0.8. The range is a parameter, so
  each gate chooses its own. Occlusion at the ends of the range was not computed for those two games.
- Rejected: a second framer in the game (a copy of the portrait rule); setting yaw and pitch after the fact (the reset
  goes to the limits' authored view).

## D2: 36 and 16 frames, one light at a time (FR-008, SC-006)

**The search is exact for the pictures it is given.** For one region it keeps, for each picture and frame, the best
state of the swing counter, and lets any allowed change start at any frame. So it covers every order of wishes, however
they replace each other, and windows that open inside a step. It is the method of R03-G19-06, with steps between any two
settings and with two gaps.

A case is one level, one base setting and one free light: the base, its other seven aims, every place it can enter, all
steps between any two of these in every frame, each with nothing lit, the halo, halo with rods, and another light lit;
and two other levels, reached by cuts. "Walk" takes any two settings of the stored solution instead, "both" the edits of
all free lights together.

| Pictures | Cases | 30, 12, light with the step | 30, 12, light by itself | 30, 16 | **36, 16** |
|---|---|---|---|---|---|
| start settings, gain 1 | 128, all levels | 6 or 7 swings in 106 | **6 in 66** (58 levels) | 6 in 10 | **at most 5** |
| start settings, gain 0.5 | 128, all levels | — | — | 6 in 4 | at most 5 |
| middle and end of the stored solutions | 240, all levels | — | — | 6 in 12 | at most 5 |
| two edited settings per level | 256, all levels | — | — | 6 in 16 | at most 5 |
| walk | 128, all levels | — | — | 6 in 1 | at most 5 |
| both | 56, 28 levels | — | — | 6 in 5 | at most 5 |

Swings in 60 frames; 4 and 5 are 2 flashes, 6 and 7 are 3. All [M].

- Together 936 cases with 36 and 16, none above 5 swings. The largest change of a region is 0.391 (ag-036, edited).
- **12 is not enough, said plainly.** The clarified values 30 and 12 reach 3 flashes in 58 of 100 levels. The
  specification's searches missed it because they played chosen orders, and because its argument "5 cuts, 5 swings" left
  out the step that began before the window: that step still swings a region once or twice, then come the cuts.
- **16 alone does not mend it**: with 30 after a step, 10 levels stay at 6 swings. With 36 the step before the window
  leaves room for three more starts, not four.
- **Decision: `stepGap` 36, `cutGap` 16, both also the lowest values.** Cost: a second edit right after the first is
  drawn 0.1 s later than with 30. Words, rows and rules do not wait.
- **Decision: light and setting are two starts.** If a step brings the new light with it, the same region can rise, fall
  and rise in one start: 7 swings at 30 and 12, and at 36 and 16 still 6 on ag-026 (sample of 5 cases). The cost: a
  light tapped and pulled at once is lit first, and its step starts 16 frames later.
- **Decision: a step only when exactly one light differs.** Found by "walk" without this rule (`any/`): on ag-069 the
  step between the start and the solved setting moves light 0 and turns light 2 and swings one region **three** times by
  itself; there and back is 6 swings, 3 flashes, with 36 and 16 too. That is a restart, or several undos in quick order.
  Such a change is now a cut.
- **At rest.** A wish that comes one frame after a start waits 35 frames, then steps 27: at most 63 frames. With a light
  to change as well 16 more: 79. Scratch: 120 seeded series of 400 frames at lengths 0, 22 and 27 kept both gaps and
  were at rest 79 frames after the last change.
- **Cuts only** (Reduce Motion, fallback): 60 frames hold 4 starts 16 apart, each at most one swing: 2 flashes
  (arithmetic). One switch of Reduce Motion during a step adds a cut of its own; it is not covered.
- **Not covered by the search**: several gains in one minute, more than two foreign levels, edited settings beyond two
  per level, the beat, other quality tiers, other window shapes (the pictures are square), a moved camera. There is no
  spare swing. If the simulator shows more than 2 flashes, the gaps grow; the bound does not.
- **Added at checklist: a moved camera, the beat and the tiers, by samples** (the same engine; the camera, the swing
  threshold and the tier as parameters) [M].

  | Camera: distance in radii, pitch | Start settings, gain 1 | Most swings at 36, 16 | At 60, 16 |
  |---|---|---|---|
  | 2.2, 0.6 | 16 cases | 5 | — |
  | 1.9, 1.0 | 9 cases | 5 | 4 |
  | 1.9, 0.6 | 9 cases | **6** (ag-010) | 5 |
  | 1.6, 1.0 | 9 cases | **6** (3 cases) | 5 |
  | 1.6, 0.6 | 9 cases | **6** (ag-010) | 5 |
  | 1.2, 1.0 | 14 of 16 cases, stopped by its time limit | **8** (ag-002, -010, -026) | — |
  | 1.2, 0.6 | 16 cases | **8** (ag-010, -050) | 6 |

  - 8 swings are 4 flashes, one more than the safety bound allows. The order is simple: on ag-010 with "aim" lit, one
    wish to and fro (2.1 facing 2 and 3.2 facing 4), a step every 36 frames. Played, not only searched, it gives 8
    swings. The light is so large on the screen that a step swings one region four times.
  - No gap mends it: with 90 frames ag-050 and ag-074 still reach 6. The angle alone does no harm.
  - **Decision: nearer than the level camera every change is a cut** (`allowsSteps`). Four starts of at most one swing
    each are 2 flashes from any camera (arithmetic). Rejected: a lower end of 2.2 radii for the distance; the lights are
    10 points wide, and zooming in is how a player hits them. Yaw other than 0 was not computed.
  - **Added at analyze, 2026-12-27** (A3): one step that is finished at 1.2 radii with cuts before and after it, pitch
    1.0 and 0.6, 264 samples in 8 levels: at most 5 swings [M]. By arithmetic at most 7, 3 flashes.
  - The beat alone changes a region by at most 0.017 [L]. With the threshold lowered to 0.083, one of 15 cases reaches 6
    swings (ag-010). Played with the beat at 14 phases that order stays at 4, and the five orders below, at four phases,
    at 5. The three lower tiers give the same 5.
- **Worst orders for the simulator** (`traces.txt`), each 5 swings at 36 and 16: ag-002, ag-026, ag-083, ag-021 (two
  lights, cuts), ag-080 with ag-013 (levels). The figures 0.385, 0.384 and 0.374 in that file belong to the whole case,
  not to the order: played in a loop, the five change a region by at most 0.242, 0.300, 0.268, 0.176 and 0.310. The
  control is ag-026 at 30 and 12: 6 swings, also in the order of SC-006.

## D3: the pacer is lifted

| | `MoirePicturePacer` (planned, R03-G22-06) | here | `BlendPacer` |
|---|---|---|---|
| picture | level, setting, dial, gain | level, setting, control, gain | any equatable value |
| when a blend | one dial differs | one light differs, light and gain equal | the caller's `next` |
| light with a new setting | with the blend's first frame | a cut before it | the caller's `next` may answer an intermediate picture |
| gaps | one, 16 | 36 and 16 | two |
| blend length | asked per call | asked per call | asked per call |
| index falls back | blend ends, gap restarts | the same | the same |

- **They are the same machine**, about 60 lines, with one rule each on top. R03-G22-06 wrote: "The gate of the second
  game that blends does that, names its window and runs the reference regression." This is that gate, and it has a
  window anyway. **Decision: lift.** Moire Observatory's rules are `BlendPacer(blendGap: 16, cutGap: 16)` with a `next`
  of three lines; its own rests are unchanged, because N ≥ 18 is longer than its gap.
- Scratch: a body ran with the series above and with the table of the contract, a falling index included, all with 36
  and 16. **16 and 16 with Moire's `next` did not run there**; `BlendPacerTests` covers both. That body subtracts frame
  indices with a plain minus in two places and stops with a trap at the highest index, at rest and in a blend; the
  contract asks for the overflow rule of `DrawnStatePacer` in both. **Added at analyze, 2026-12-27** (A2): a body with
  that rule ran 160 seeded series of 2,000 frames, both pairs of gaps with both kinds of `next`, without a fault
  (scratch).
- `WavefrontWeaverFrameDriver` (153 lines) is not lifted: it only cuts, owns its drawing and runs on the main actor.
  `DrawnStatePacer` stays; `BlendPacer` does not stand on it, because a start inside `DrawnStatePacer` knows one gap
  only.
- Rejected: a `spacing` that changes inside `DrawnStatePacer` (two games use it).

## D4: what a touch-down picks (FR-002)

- Order, sizes and the figures of the specification stand. The three groups are asked one after the other with the
  shared pickers; no mesh is cut, so no pick cache is needed.
- **During a step** the drawing shows a light between two places. `litContent` is the setting it goes to. The pick uses
  that one snapshot. A light is then at most one lattice step from where it is drawn, for at most 27 frames. Picking
  between the places would need a second set of handles for half a second; rejected.
- The carry session gets a direction 0 … 7 as its drop target, so a carry over the starting value has the target nil and
  sends nothing.

## D5: frames and arrows (FR-005, FR-010, SC-003)

Boxes of ball and fan at the level camera, grown about their centre to 44 × 44 points; stored solutions and three edited
settings per level [M]:

| Window | Frames | Under 44 after growing | Outside the window | Pairs of "move" frames of two lights that overlap | Centre inside another's frame |
|---|---|---|---|---|---|
| 390 × 844 | 3,322 | 0 | 0 | 402, in 72 levels | 1 |
| 844 × 390 | 3,322 | 0 | 0 | 426, in 72 levels | 15 |

- Overlaps cannot be avoided: two lights can be 22 points apart. VoiceOver and Switch Control move through elements in a
  fixed order and act by id, so an overlap never sends an action to the wrong light. Only exploring by finger can meet
  two frames; which one is named is not claimed. The rows are the 44-point targets for direct touch and never overlap.
- "Aim" gets the box of the fan and "move" the box of the ball, so the two elements of one light differ in size. The
  fan's box can hold the ball.
- **Arrows.** Turned by the yaw to the nearest eighth, the largest angle between arrow and drawn direction, over all
  whole degrees of yaw, is 35.7 degrees at pitch 0.6, 25.7 at 1.0 and 23.4 at 1.2 [M]. 22.5 of that is the rounding, the
  rest the foreshortening. The criterion is 40 degrees and eight different arrows. Rejected: turning by the drawn
  direction (two buttons could show the same arrow at a low pitch).

## D6: the flat fallback

- The flat drawing cannot step and has no camera of its own choice today: it frames its own snapshot, whose sphere moves
  a little with the verdict. `setCamera` gives it the shared one; nil keeps the recorded flat stills.
- **Caller duty**: `pacedLength` is asked for on every frame. It is 0 from the frame on which the drawing reports its
  `fallbackReason`, so the pacer answers with cuts, exactly as under Reduce Motion. A kept length would let the pacer
  wait for steps nobody draws. A step running at that moment ends in the drawing at its goal; the pacer goes on counting
  from its start.

## D7: the highlight, and the blind look first

- Values as specified: halo 0.40 · gain, rods and signs times 1 + 0.6 · gain, at most 0.40. Predicted least contrast
  4.48 and 68 pixels.
- Two more programs, 10 and 11 with a class stride of 12 (contract §Programs), as R03-G22-06 does with its own: the nine
  recorded texts stay as they are, and an unlit picture draws with them only.
- **The look comes before stills.** `AuroraGeodeLookPictureTests` draws ag-088 with each of its three lights selected,
  at 256 × 256 and 390 × 844. Somebody without the key names the lit light. The model cannot answer that: it knows
  contrast, not whether a trace beside the halo is taken for one. After a wrong answer no still is recorded, and the
  selection shape of R03-G23-07 is brought forward.

## D8: a command during a touch

The brief of this plan names the shared `endForCommand()`. That call belongs to `TwistControlSession`. This game stands
on `CarrySession`, whose call for the same case is `forget()`: it drops the carry, silences the touch and keeps the
pointers until they lift. Wavefront Weaver uses it the same way. The result is the one asked for: **a command drops the
drag**. A preview set by keys is not part of the session; it lies in the controller and follows the table of
data-model.md. The specification says so in all places now (P4).

## D9: the CI group

Group h holds Aurora Geode, about 170 s at R03-G23-05 [L]. R03-G24-04 moves Snowflake Foundry in: 51 s of core suites
and 90 … 110 s of scene suites by its plan. This gate adds 20 … 40 s. Sum **331 … 371 s**, against the warning at 432 s
and the move at 459 s. The figures are from different runs on machines of different load, so `ci-mirror-h` decides.

## D10: a second look for faults of earlier gates

- The hand-over of R03-G23-05 (20 and 10 frames) and the clarified 30 and 12 are both replaced here; R03-G23-07 and -10
  must take 36 and 16 from the settings, never from an old text.
- `setStep` blends any two settings, also with several lights. Nothing is wrong with that; the rule sits in `next`.
- No reading of `AuroraGeodeCrystal` was found that disagrees with the picture.
