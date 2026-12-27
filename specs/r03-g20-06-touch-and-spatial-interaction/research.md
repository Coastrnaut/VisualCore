# Research: R03-G20-06

Date 2026-12-27. [M] marks a figure of a Python model (a prediction), [L] one from a run-check log of an earlier gate;
"arithmetic" is said where it is one. Nothing was built, tested or run on a simulator for this document. The models are
planning tools of `.autonomy/private/lead-scripts/g2006/`; quickstart.md names their calls.

## D0. What was read

- The sources of `TimeLockLabyrinth` (Core, Scene, Experience and tests), the twist flow, picker, pick cache, highlight
  and settings of VisualCoreScenes, and the lit drawings of the games that order transparent parts.
- The contracts of R03-G17-06, R03-G18-06 and R03-G19-06, and the 20 checklist findings of R03-G19-06.
- `TickPacer`, `DrawnStatePacer`, `TickScrub`, `PuzzleSlotStrip` and `SceneAnnouncements.finished` came into the sources
  while this draft was written. Their declarations were compared with the contract.
- The sources of Pendulum Timeglass's touch layer and its second lift, `TickScrubSession` and `PuzzleTimeStrip`.

## D1. The quarter turn of scrub touches

**Decision.** The controller turns the location of every pointer event about the touch-down d, while a pivot is set:

    p' = (d.x − (p.y − d.y), d.y + (p.x − d.x))

Travel (dx, dy) becomes (−dy, dx). Screen y grows downward, so a move **up** has dy < 0 and gives travel > 0: later.
The shared flow then counts travel ÷ 24, rounded to the nearest, half away from zero.

| Drag, points | Steps [M] |
|---|---|
| 48 up | +2 |
| 48 down | −2 |
| 48 right | 0, and no orbit |
| 48 up and 48 right | +2 |
| 36 up | +2 (exactly one and a half ticks) |
| 35.9 up | +1 |

**Second finger.** Its events are turned about the same pivot. A 60-point scrub, then a second finger: select, pending
3, discard; the wanted tick returns to the start and the pinch moves the camera. A turn keeps distances, and the pinch
uses only the distance of the two fingers: the relative difference of the scale is at most 1.7e-14 [M]. The pivot goes
when the last finger is up.

**Why orbit touches stay unturned.** The proof has three steps.

1. The pivot is set in one place only: inside the target closure, when the pick is an echo or the rail.
2. The flow asks that closure once, at the first `began` of a touch. An orbit starts only from a touch whose target is
   no control with a limit of at least 1; echoes and rail have the limit max(H, 1). So a touch with a pivot never
   orbits, and a touch that orbits has no pivot.
3. The pivot is cleared at a new first `began`, after the last lift and in `cancel()`. So none is left over.

The model ran 40,000 random touches with up to two fingers and cancels [M]:

| Compared | Differences |
|---|---|
| event on which the drag begins, turned against unturned | 0 |
| orbit events of a scrub | 0 |
| turned events of other touches | 0 |
| orbit and pinch of other touches, with against without the turn | 0 |

**Rounding.** 400,000 points on thirds, halves and sixteenths: travel is off by at most 2.3e-13 points. The count of
steps differed from the exact one in 176 cases, all exactly at half a tick, and in none elsewhere [M].

**Rejected.** A direction in the shared `TwistControlGesture`: a VisualCore change with one caller. Turning the camera
events as well: wrong. Counting steps in the game: a second copy of `SteppedDrag`.

**Place.** `ScrubTurn` stays in this game. If a second game scrubs upward, it moves to VisualCoreScenes then.

## D2. A step length below the level's own

**Problem.** `TickPacer` takes any length of at least 16. This game's lengths are 16 to 20 [M]:

| Own length | 16 | 17 | 18 | 19 | 20 |
|---|---|---|---|---|---|
| levels | 2 | 28 | 28 | 27 | 15 |

With 16 frames for every level the start schedules of tl-032, 034, 044 and 072 reach 8 swings, 4 flashes [M].

**Decision.** `LabyrinthStepLength(look:variety:)` is part of the picture's content. Its two initializers are the only
way to make one, and both accept only 0 (every change is a cut) or at least the length the **standard** look gives for
the variety. 1 … floor − 1 throws `setting(name: "stepLength", value:)` with the code `r3-g20.input`.
`LabyrinthPicturePacer` is the only code of the game that calls `TickPacer.picture(at:wanted:stepLength:)`, and it takes
the length from the wanted content.

- A tier with fewer transition frames cannot shorten the step: its value is checked too. Today all tiers have 18.
- Reduce Motion passes 0 at the call: cuts, not shorter steps.
- The wrapper holds no pacing rule of its own. `one-pacer-door` checks that one file names the shared pacer.
- The length is content, so a new level brings its own. A change of content is a cut, so no running step changes its
  length.

**Rejected.** A parameter `floor` in `TickPacer`: the sibling has no such need, and the shared contract is settled. A
silent `max`: it hides a wrong caller. A `precondition`: a crash is worse than an error.

## D3. Flash counts of steps, edits and highlights mixed

Rule: two swings are one flash; a swing is a change of at least 0.1 with the darker end below 0.8; window 60 frames;
at most 3 flashes, so at most 7 swings. The model draws at 128 pixels and counts in 8 × 8 regions, with each level's
own step length.

**Known before** [M]: walks of steps alone with a rest of 6 give at most 7 swings on start schedules (tl-038, 044, 072)
and at most 6 on targets.

**Three searches** [M]. Each plays the port of the shared pacer on drawn frames; a new wish follows as soon as the last
one is taken.

- **A**: 33,216 series of 180 frames over all 200 schedules: to and fro, edits, highlight at gain 0.8, random walks that
  mix them, with and without Reduce Motion. One toggle per schedule, the one with the largest change.
- **B**: every order of six wishes out of step up, step down and that toggle (or the highlight), from every tick, over
  all 200 schedules, with at least one toggle: 1,641,520 orders for each of the two.
- **C**: as B with edits, for 246 toggles: every slot of every free gate of 23 levels, start and target. The levels are
  the worst of the earlier searches and some small ones.

| Rest, gap | A: most swings | B: edit, highlight | C: most swings | Flashes, at most |
|---|---|---|---|---|
| **6, 10 (spec)** | 7 | **8**, 7 | **9** | **4** |
| 12, 10 (the spec's fallback) | — | — | **8** | **4** |
| 14, 14 | — | 6, 6 | 7 | 3 |
| **16, 16** | 6 | 6, 6 | 6 | **3**, two changes below a fourth |

"—" was not kept in the output. All cases with 8 or 9 swings are in tl-079 (step length 18), mostly on its target with
slot 1 of gate 1 toggled: from tick 11 the toggle, then one step on, one back, one on, two back (9 swings).

**What this means.** The rests of 6 and 10 are safe on the stored schedules only. A player leaves those with the first
edit. O2 says that the rests or the step length grow when a sequence passes 3 flashes. That case is here, before any
simulator run. Six longer frames per step with a gap of 10 did not help: two edits in a row are two cuts, and only the
gap parts them.

**Decision.** `turnRest` 16 and `cutGap` 16. Both lie inside the ranges of the shared `TickPacer`, 6 … 60 and 10 … 60,
so no shared code changes. A turn waits 0.27 s, a second cut 0.27 s (arithmetic, 60 frames a second). A walk in one
direction stays free of rests. The gain is paced with the rest of the picture: a selection is a cut. If the simulator
still finds a fourth flash, both become 20, then the step longer; the bound never moves.

The largest change of one toggle is 0.485 (tl-005 target, tick 6), of a highlight alone 0.186 (tl-019 start) [M].

**With the floor tile lit** (D5) the highlight part of B and all of A were played again on 18 levels with rests of 16
and 16: at most 6 changes, 3 flashes, and a highlight alone changes a region by 0.186 at most, as before [M]. The other
82 levels were counted without the tile.

**Not covered by the model:** the exact glow of the renderer; the other toggles of the 77 levels outside C; schedules
two or more edits away from a stored one; orders longer than six wishes, beyond the random walks of A. So SC-006 gets a
seventh case on an edited schedule (plan.md, ruling Q2).

## D4. What a scrub may not do

- A scrub that starts at H can only go down. The start ticks of SC-001's levels, and of tl-061, are not H, so "to the
  last tick and back" moves on all of them: tl-001 4 of 6, tl-021 6 of 9, tl-041 8 of 12, tl-061 9 of 17, tl-081 4 of
  26 [M].
- A release at 0 steps gives no commit. The scrub ends without a word and the tick stays.

## D5. Room for the highlight and for Increase Contrast

The highlight adds a part of the material's own colour after the class cap and is capped again at 0.40. The model
measured each selected part on model frames, mean encoded luminance (the model encodes each pixel, then averages, as
SC-007 does). Parts below 4 pixels and the open lintels are left out. "Room" is what `contrastGain` 0.8 still adds.

| Gain, share | Least rise, SC-007 levels | Least room | Chosen slot over the others | All 100: rise, room, over |
|---|---|---|---|---|
| 0.15, 0.6 | 0.052 | 0.031 | 0.052 | 0.038, 0.031, 0.024 |
| **0.16, 0.6** | **0.055** | **0.026** | **0.053** | **0.040, 0.025, 0.025** |
| 0.16, 0.5 | 0.047 | 0.026 | 0.062 | 0.034, 0.025, 0.032 |
| 0.16, 0.7 | 0.064 | 0.026 | 0.045 | 0.046, 0.025, 0.018 |
| 0.18, 0.6 | 0.062 | 0.015 | 0.056 | 0.045, 0.015, 0.028 |
| 0.20, 0.5 | 0.058 | 0.005 | 0.069 | 0.042, 0.004, 0.038 |

All [M]. At 0.5 most parts stand at the cap: a post 0.659 against 0.660 at 0.8, the chosen open slot
0.642 against 0.642. So **the spec's 0.5 has no headroom**, as at the sibling.

**Decision.** `highlightGain` 0.16, `contrastGain` 0.8, `dialShare` 0.6: both have headroom. The least rise of one part
is 0.055 on the levels of SC-007 and 0.040 on all 100 (tl-048). A bound of 0.05 for one part would leave 0.006, less
than the 2/255 = 0.008 that the parity test allows, so SC-007 asks for it over the whole selection (see below). The
least room, 0.026, is about six steps of 255.

**Open lintels.** An open door's lintel gives light at 0.74 · doorGlow, above 0.40. The raised cap would darken it. Its
light is left alone; its metal, the posts and the dial carry the highlight.

**Glow.** The soft knee of the shared glow begins at 0.275, so a part at 0.40 leaks about 0.014 [M]. The full threshold
0.55 is not reached.

**Strength 0.** The raised cap is applied only where the strength is above 0. The lit exit ring has 0.93 … 0.95 encoded;
capped at 0.40 it would fall to 0.66 whenever any gate is selected [M].

**Bright is not open.** Encoded luminance on faces that look up, five palettes [M]:

| Part | plain | selected, 0.16 | selected, 0.8 |
|---|---|---|---|
| floor tile, not walked / walked | 0.32 / 0.43 … 0.45 | 0.55 / 0.62 … 0.63 | 0.66 / 0.66 |
| closed slot, chosen, not next / next | 0.18 | 0.38 / 0.40 | 0.66 / 0.66 |
| open slot, not next / next | 0.31 … 0.43 / 0.38 … 0.52 | — | — |
| light of an open lintel, dimmest | 0.76 at doorGlow 0.80, breath 1 | the same | the same |

So the lit tile never reaches the lintel's light, but a chosen closed slot passes a plain open one. Openness is told by
height, pane, lintel light and words. The chosen slot is not always the brightest of its dial either: on tl-041 gate 1
the chosen slot 0 has 0.545 and slot 2, which acts next, 0.550 [M].

### Is the selected gate found at once?

The sibling's first stills lit too little. So the model picture of tl-081 (three gates) was drawn at 256 pixels with
each gate selected, and looked at [M].

- **With frame and dial alone: no.** At gain 0.16 the three pictures look alike. The posts are two lines one or two
  pixels wide, and the brightest things nearby are the open lintels and panes, which the highlight leaves alone. The
  frame of gate 2 is only 0.011 brighter than the brightest other frame.
- **With the floor tile: yes.** The tile under a gate is the largest quiet part it has. The route part is coded by tile
  already, so it needs one more variant and no new mesh. At twice the gain (`tileShare` 2) gates 0 and 2 are found at
  once. Gate 1, whose tile is half hidden, is the weakest of the three, but it is told apart.

| tl-081, start, gain 0.16 | Posts | Chosen slot | Other slots | Hub | Tile | Pixels up by 0.05: without, with tile |
|---|---|---|---|---|---|---|
| gate 0 | 32 px, 0.097 | 14 px, 0.096 | 28 px, 0.119 | 4 px | 28 px, 0.171 | 78, 106 |
| gate 1 | 24 px, 0.101 | 10 px, 0.096 | 31 px, 0.077 | 5 px | 14 px, 0.162 | 70, 84 |
| gate 2 | 35 px, 0.097 | 19 px, 0.096 | 44 px, 0.082 | 5 px | 38 px, 0.230 | 103, 141 |

**Lit parts of a selection:** both posts, the metal of the lintel (its light stays), the whole dial with the chosen
slot stronger, the hub, and the floor tile. **Not lit:** the pane and the light of an open lintel.

**Room.** From 0.16 to 0.8 the tile still gains 0.018 at least (tl-081 gate 1, seen through a pane), the chosen slot
0.026, a hub 0.049, a post 0.063, over all 100 levels [M].

**Bound over the whole selection.** A mean over 0 to 7 pixels proves nothing, and one part alone has no room (0.056 for
the other slots of tl-041 gate 1). So the 0.05 is asked of the mean over all visible pixels of the selection; each
visible part must only rise. On the three levels of the stills the least mean is 0.094 (tl-001), on all 100 starts and
targets 0.081 (tl-098) [M].

**"Found at once" as a number.** At least 60 pixels rise by 0.05 or more on each selection still. Every other part keeps
its colour in the CPU twin. Predicted: 313 (tl-001), 199 (tl-041 gate 1), 84 (tl-081 gate 1). Looking at the still
stays, as an extra. On all 100 levels the least is 36 (tl-093), so 60 is not a claim for every level [M]. Hubs have only
4 to 11 pixels there. No test may ask that a tile, hub or slot is visible: another part can hide it.

**If the real still of tl-081 disagrees**, `tileShare` rises to 3 first. `highlightGain` stays.

## D6. Order of the panes for a settable camera

Panes are transparent and must be drawn far to near. The function exists: `SphereFraming.farToNear(_:eye:)`, called by
six games, this one among them. So nothing is lifted. Only the eye is new: the drawn camera's, not the authored one's.

| Orders over 48 yaws, 8 pitches, 3 distances | 2 | 4 | 5 | 6 | 8 | 12 | 15 |
|---|---|---|---|---|---|---|---|
| levels (80 have two gates or more) [M] | 45 | 1 | 1 | 23 | 1 | 8 | 1 |

- 56,846 rays through two panes: in none did the pane drawn first lie in front [M]. Centre distance is enough.
- Test case: tl-061 at yaw 0.6 gives the panes 0, 1, 2 (13.43, 12.72, 12.61); at yaw 3.7416 it gives 2, 1, 0 [M].

**Decision.** The drawing keeps its opaque parts and its pane parts apart. When `camera` is set it computes the order
and hands the parts over only when the order changed. Three other games hold similar lines, but each depends on that
game's part list, so they are not one piece of code.

## D7. Shader variants and uniform vectors

Program classes 0 to 9 use 17, 16, 15, 17, 20, 17, 17, 12, 14 and 5 vectors by the counting rule of the existing test
(`LabyrinthProgramScene.count`; `u_mvp` left out). The highlight adds three floats, one vector each.

| New class | Base | Vectors, predicted | Limit |
|---|---|---|---|
| 10, dial | 4 | 23 | 32 |
| 11, door frame | 2 | 18 | 32 |
| 12, route with the gate's tile | 1 | 19 | 32 |

- The shared source gets Swift interpolations that are empty for classes 0 to 9, so their texts stay byte-identical.
- The existing look parity test uses class 10 as the unknown one. It becomes 13: one line of a recorded test.

## D8. Pick targets, sizes and memory

**Sizes.** The spec's table stands: no slot sector reaches 44 points in an authored view, so the picture never edits.
A touch near several parts follows the picker's rule: the nearest surface, else the nearest piece within 22 points.

**One pickable per echo is too much.**

| Way | Pickables, curriculum / rules | Bytes, curriculum / rules |
|---|---|---|
| one compact copy per echo | 161 / 555 | 676,352 / 2,769,760 |
| one index list per echo over the whole vertex array | the same | small, but a miss projects 3,704,173 vertices |
| **one pickable per body, tick from the height** | **41 / 75** | **362,544 / 531,744** |

All [M], arithmetic over the mesh counts: 64 bytes a vertex, 12 a triangle, detail row 0.

**Decision.** The third. Echo t floats at 1.60 + 0.25 t and reaches at most 0.10 from its centre, less than half a
pitch, 0.125. So the height of the hit names the tick without doubt; it is clamped to 0 … H. The fallback within 22
points gives a point on the nearest piece, so the same rule holds there.

This keeps the state under 1 MB also under the rules. The index lists are made once per level and dial state; moved
bodies are copied per touch-down.

## D9. Faults of the sibling avoided from the start

Four came up while the sibling was built (rulings of 2026-12-27): an output made before the selection changed; too few
lit parts (D5); a test that demanded a hidden badge; and an accessibility action with an unknown id that ended a touch.
The contract has a rule for each, and the interaction tests have a case for the first and the last.

The 20 checklist findings of R03-G19-06, checked against this game:

| Finding | Here |
|---|---|
| F1 a command during a touch | one private step before every command (contract, rules of the controller) |
| F2 "waits for its double tap" | no such state; a tap acts at its lift |
| F3 release at 0 steps | ends silently |
| F4 start at the last tick | none of SC-001's levels starts at H (D4) |
| F5 fixture example against the rules | the example keeps to budget, horizon and slot choice |
| F6 level change | D10 |
| F7 locked gate after the end | sent; the rules answer `levelEnded` |
| F8 a long press | does nothing |
| F9 window size during a touch | at the next first touch-down |
| F10 key for an orbit, for a second finger | "Reset view"; a returned tick |
| F11 highlight and level changes in the flash series | D3, highlights included; a level change is a cut like an edit |
| F12 first state, camera | first answer is a cut; the camera is not paced |
| F13 the strip with Earlier and Later | the wrapper is what the simulator test hosts |
| F14 byte equality | camera nil and the still's size; own row, first |
| F15 fixed CI letter | the next free one at the time |
| F16 end text | `SceneAnnouncements.finished`, now in the sources |
| F17 refused update | highlight stays as well |
| F18 a filter that matches nothing | test count above 0 is read |
| F19 a wrong count of swings | the counts here are copied from the models' printed output |
| F20 gain without headroom | D5 |

`ended: false` always: with `true` the flow turns a drag from a control into `.explain`, and time could not be scrubbed
after the end.

## D10. How a level change reaches the drawing

`TimeLockLabyrinthLitDrawing` holds one level, given in its `init`; nothing in it can change that. So:

1. The caller asks the pacer for the new level's state. The content holds the level id, so the answer is `hold` until
   the gap has passed, then a cut.
2. On the frame of the cut it makes the new drawing and gives level, scene, present and play to the input view.
3. Before that frame the old drawing and the old values stay together, so a touch always picks on what is seen.
4. If the new `init` throws, the old drawing stays, the caller reports the error and asks for the old level again.
5. `show` ignores a picture of another level: a late call cannot mix two levels.

The pacer lives on, so the cut to a new level counts against the gap. This is a duty of R03-G20-10; the pacer's half is
tested here. **Rejected:** a settable level in the drawing; every mesh, input and cache would need a second path.

## D11. Base stills first

Without a camera, a highlight or a step the drawing must give the recorded bytes. The five stills of R03-G20-05 are 256
pixels, on iOS 27.2, with `SHA256SUMS`. `sim-27-base` compares them first; if one byte differs, the shader edit is wrong
and no later row is run. The test must not set the camera, not even to the authored one: a computed camera may differ in
the last bit.

## D12. CI time

The group holding this game took 323.2 s at R03-G20-05 and 454.1 s on a loaded machine at R03-G19-05 [L]. R03-G19-06
plans 354 to 384 s for itself. This gate adds an estimated 30 to 60 s: 384 to 444 s. Above 432 s it is measured again;
above 459 s one game moves to **the next free letter at the time**.

## D13. Points settled at checklist (2026-12-27)

- **The longest wait of a wanted state** is 56 frames: a running step of 20, a rest of 16, an opposite step of 20. A
  search over short mixed orders with a port of the pacer finds 55 [M].
- **Flat fallback.** The flat drawing shows the lower tick during a step. With steps it would jump at the last frame of
  a step up and at the first of a step down. The changes would no longer lie at the frames the pacer counts, so it is
  asked with step length 0.
- **Highlight in the flash series.** A selection alone changes a region by up to 0.20 (tl-019 start, 128 pixels, gain
  0.8), twice the 0.1 that counts as a swing. The worst ordered series is tl-038 start from tick 4: select, one back,
  two on, two back. Closed to a loop with one step on and a cleared selection it has 6 swings, 3 flashes, with motion
  and 3 swings with Reduce Motion [M]. It becomes the eighth simulator case.
- **Gain without a selection.** The gain is part of the paced content. Switching Increase Contrast with nothing selected
  would cost a cut that shows nothing and hold back the next step. So the content stores 0 then.
- **The place of US3 scenario 2.** The step of tl-041 has 19 frames, so it has no middle frame. At frames 7 to 12 the
  traveler is the nearest surface at (155, 478); at rest no surface lies there and the 22-point rule decides [M].
- **More under Increase Contrast.** Over 400 normals, five views and all palettes every selected part rises at 0.16, by
  0.031 at least. At 0.8 each rises further, except a walked floor tile that faces the lamp: it stands at the cap at
  both gains (−0.002) [M]. So the twin asks for the second rise on top faces, where a walked tile still has 0.028.
- **A part without codes is not lit.** Its vertices all read as code 0. A door without codes is one piece with its pane.
