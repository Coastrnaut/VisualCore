# Research: R03-G22-06 — Moire Observatory touch and spatial interaction

Decisions D0 … D13. **[M]** marks a figure of a Python model of 2026-12-27: a prediction, not a measurement of the app.
**[L]** marks a figure from a record of an earlier gate. "Arithmetic" is worked out by hand. "Scratch" marks what was
compiled or run in a scratch copy of commit `c894fc568` with stubs, never in the repository. No simulator picture of
this gate exists yet.

## D0: the models

- Specify: `input_model.py`, `cases_model.py`, `highlight_model.py`, `flash_model.py`. Plan, new: `pacing_model.py`
  (D1), `frames_model.py` (D5), `picture_model.py` (D7). All read the stored curriculum and stand on the model of
  R03-G22-05.
- They write out rules, layout, camera, colours, a rasteriser and the glow on their own. A flash is counted as the
  shared `FlashCounter` does: a swing is a change of at least 0.1 in the mean linear luminance of an 8 × 8 region
  whose darker end is below 0.8; two opposite swings are one flash.
- Not in them: antialiasing of the real rasteriser, and the beat (held at 0). The light of a selected dial is added
  without its glow, which adds at most 0.0142 (arithmetic, spec FR-007).

## D1: 16 frames between starts, and one line of changes (FR-008, SC-006)

The model of the specification held no selection and no level change. It was repeated with both, at gain 1.0: 66 walks
of 180 frames in 11 levels, with those of the largest region changes among them. Three kinds of play: all mixed (one
dial to any value, two dials at once, selection, both together, another level and back); one dial to and fro with its
light switched between the steps; the selection alternating between two dials without an edit. Every wish is served on
the first frame the rule allows, the fastest play there can be.

| Gap | Selection inside a blend | Everything waits | Cuts only |
|---|---|---|---|
| 10 | 38 / 25 / 2 / **1** | 40 / 25 / 0 / **1** | 35 / 27 / 3 / **1** |
| 12 | 39 / 26 / 1 / 0 | 42 / 23 / 1 / 0 | 38 / 25 / 3 / 0 |
| 16 | 39 / 26 / 1 / 0 | 43 / 22 / 1 / 0 | 40 / 24 / 2 / 0 |

Walks by most flashes in 60 frames, 0 / 1 / 2 / 3; none has more. All [M].

- **New: at 10 frames the selection alone reaches 3 flashes**, on mo-082 between the shift dial of layer 3 and the turn
  dial of layer 1, both ways of pacing. Lighting that shift dial changes a region by 0.105, a swing of its own.
- **Decision: `cutGap` 16, and 16 is also its lowest value.** A window of 60 frames then holds at most 4 starts (0, 16,
  32, 48), at 12 frames 5 and at 10 frames 6. Each start swings a region at most once, but a blend swings it late, up to
  its last frame. So a window can hold the swing of a blend that began before it and then all its own starts: with 16
  frames 1 + 4 = 5 swings, 2 flashes; with 12 frames 1 + 5 = 6 swings, 3 flashes. That is why 12 is not enough
  (arithmetic, corrected at the checklist; the draft counted 4 swings and kept 16 only as a reserve). There is no
  reserve for one more swing: Increase Contrast switched in play gives 6 swings, 3 flashes, the limit of the rule. At 60
  frames a second the fifth start comes 1.07 s after the first, so a little jitter cannot pull it into the same second.
  Time-Lock Labyrinth took 16 for the same reason.
- **Decision: a change of selection waits for a running blend.** The specification allowed it inside. Inside, one region
  can rise with the blend, fall with the light and rise again: three swings from two starts, and the bound above is
  gone. The model shows it: at gap 10 two walks reach 2 flashes with "inside" and none with "waits". The cost is that
  the light can come up to 27 frames late, 0.45 s; the row's focus frame and the words come at once.
- **Light and setting together** are one start: the console shows the new value and the light from frame 0 on.
  Afterwards a blend changes a region that holds dial pixels by at most 0.095 [M, specify], less than a swing.
- **At rest after at most 2 N frames**, 54 at N = 27: the running blend, then one more. N is never below 18, so the
  gap is always over when a blend ends. Scratch run in D2.
- If a simulator series shows more than 2 flashes, `cutGap` grows. The bound does not (now also in SC-006).
- **Added at tasks: the worst order, not only the worst state.** `pacing_model.py` serves every wish in its turn. The
  pacer takes the newest and forgets the rest, so every order of taken pictures is some player's order.
  `orders_model.py` searched them at gap 16, with blends and as cuts, on settings reached by up to five random edits
  (seeded) from the start: 393 settings in all 100 levels, four orders each [M].

  | Order | Walks by most swings in 60 frames, 0 / 1 / 2 / 3 / 4 / 5 / 6 |
  |---|---|
  | an edit as a blend, then restart and undo by turns | 339 / 16 / 1 / 4 / 26 / 7 / 0 |
  | restart and undo by turns, cuts only | 355 / 0 / 1 / 4 / 33 / 0 / 0 |
  | an edit, then the light between the two dials that differ most | 213 / 84 / 0 / 0 / 96 / 0 / 0 |
  | edit, light and restart mixed | 132 / 6 / 147 / 81 / 27 / 0 / 0 |

  The bound of 5 swings is met by seven orders and passed by none: the late swing of the edit's blend, then four cuts.
  So the arithmetic above has no slack, and a gap of 12 would give 3 flashes here. Restart and undo are free, so a
  player can do this as long as wanted. Not searched: every setting (only four walks a level), and other orders of more
  than two pictures. The arithmetic covers those as long as no blend swings a region twice, which no walk showed.
- **Added at analyze: that premise, searched for directly.** A sixth swing needs one start that swings a region twice: a
  blend that rises and falls again, or light at frame 0 and the blend against it. `two_swing.py` draws blends of one
  dial from settings a player reaches with seeded random edits, each with every pair of lit dials before and after it.
  Result [M]: 515 blends in all 100 levels, none swings a region twice. The largest leg back inside one start is 0.056
  without light and 0.025 with light joined; after frame 0 a region with dial pixels changes by at most 0.056 here and
  0.095 in the walks of specify. Light alone changes a region by up to 0.150 (mo-060), more than the 0.121 of specify,
  which is still one swing. A second swing needs 0.1. So 5 swings stay the bound on what was searched. It is a sample,
  beat 0 and the authored view, not a proof; the simulator prints the most swings of one start in each of its eight
  cases.
- **Decisive orders** for the simulator: mo-015, 4/0,5/0 → 4/0,5/3, then restart and undo (5 swings, 4 as cuts); mo-026,
  5/0,1/0,2/3 → 5/0,1/0,2/0, then the same (5 and 4); mo-015 with the light of turn 1 and shift 1 and the restart mixed
  (4 and 3). Row `orders-model` repeats these three only, because the search took about ten minutes.

## D2: the shared `BlendPacer`, no pacer of this game

**Changed at analyze (A2).** The plan had `MoirePicturePacer`, about 40 lines over `DrawnStatePacer`, and left the lift
to the second game that blends. R03-G23-06 is that game. It lifts the machine as `BlendPacer` into VisualCoreParameters
in its own VisualCore window, before this gate has written its file. So the file is never written.

| What this game promises (FR-008) | `BlendPacer(blendGap: 16, cutGap: 16)` |
|---|---|
| first picture at once | the same |
| one line of changes, at least 16 frames between starts | two gaps, both 16 |
| a running blend is finished, with the length it began with | the same |
| wishes that replace each other: the newest wins, none is queued | the same |
| blend over: its end once, or directly the next start | the same |
| length 0 (Reduce Motion, fallback): new changes are cuts | the same, asked on every call |
| the frame index falls back: a blend ends, else hold, the gap counts anew | the same; it also notes the frames of a blend, which a pacer over `DrawnStatePacer` would have had to do itself |
| when a change blends; light joined to it | the caller's `next`: this game's rule |
| at rest after at most 2 N frames | follows, because N ≥ 18 is longer than the gap |

- **What does not fit by itself:** the pacer takes any gap from 1, so the lowest value 16 stays a check of
  `MoireInputSettings`. `from` of a blend is a picture, not a setting. A frame number near the ends of `Int` would trap
  in its subtraction, where `DrawnStatePacer` checks for overflow; no caller comes near it, and it is a remark for
  R03-G23-06.
- **Tests.** The machine is tested in VisualCore. This game tests its own pictures through the shared pacer.
- `WavefrontWeaverFrameDriver` (153 lines) stays where it is: it only cuts, owns its drawing and lives on the main
  actor. `TickPacer` steps between neighbouring ticks of one content; here any two values of a dial are a blend.
- The scratch run of the plan, 4,000 random series of 240 frames for each of the lengths 0, 18, 22 and 27, used the own
  body: least gap 16 frames, at most 4 starts in 60 frames, at rest after at most 15, 34, 42 and 52 frames. The rules
  are the same, so the figures are the expectation for the shared one, not its proof.

## D3: the other new pieces, and whether a second game would copy them

| Piece | Lines (estimate) | Copied by a second game? |
|---|---|---|
| picking: dial discs, sky field, drawn cap radius | 220 | no: the layout is this game's; picker, code cutter and cache are shared |
| controller | 330 | its body is the shared flow; the rest is this game's actions |
| input map | 380 | texts and keys of this game; history keys, cycle and sentences are shared |
| `MoireRowButton` | 20 | Pendulum Timeglass has `TimeglassStripSlot`, Phase Garden plans its own. Same purpose, other fields: each names what its rules mean, and the wrapper turns it into the shared `PuzzleSlot`. Moving `PuzzleSlot` from VisualCoreUI into VisualCoreScenes would make all three needless; that is a VisualCore change for one struct and is left to the next gate that opens a window |
| dial strip | 60 | two shared strips under each other; the values are this game's |
| highlight branch | 3 in GLSL, 6 in Swift | "times 1 + s" is one multiplication |

**Decision: no VisualCore change in this gate.** So there is no window, no API baseline and no reference regression.

## D4: what a touch-down picks (FR-002)

- **The caps are drawn larger than they are built.** `MoireShading.capRadius` widens a cap to 1/64 of the short side of
  the window, up to 0.40; built are 0.26 for a star and 0.13 for a ball. On a 390-point window that is 6.1 points of
  radius, and the median cap is drawn at exactly this least size. A picker on the compiled mesh would miss the rim of
  most stars on the phone and name the board point behind it. **Decision:** a cap is a sphere of its drawn radius, made
  for the view at each touch-down. The rule uses only the share of the short side, so points and pixels agree.
- So dials, locks, field and blockers are cached per scene (`ScenePickCache`), stars are not. At most 24 star shapes at
  rest in the curriculum and 48 during a blend, 288 under the rules: spheres and capsules, no mesh is cut.
- **During a blend** the drawing shows the dials of the target from its first frame and the stars of both settings. The
  picker gets the same: `MoireDrawnScene`. A star of both settings stands in it once.
- **Not picked**: gratings, tags, posts, rings, frame, pips, verdict. A finger between the bars means the sky.
- **The console between two dials** asks the 22-point fallback, in a second call without the blockers; from behind it
  is not asked (contract).
- Pickables: at rest at most 47 in the curriculum, during a blend 66, 311 under the rules (arithmetic); the picker takes
  4,096. The counts 12, 24, 47 and 66 were taken at the checklist over **all** settings a player can reach, by a search
  over every combination of the free layers' lit points, not only over the 491 stored ones.

## D5: frames of 44 points (FR-010, SC-003)

Boxes of the drawn dial rings, grown about their centre to 44 × 44 points, and the box of the sky; all 100 levels,
authored view [M]:

| Window | Dials below 44 × 44 as drawn | Frames below 44 after growing | Overlapping pairs of dials | Shared part of a 44-point square, most | Least distance from a dial's centre to another dial's frame |
|---|---|---|---|---|---|
| 390 × 844 | 574 of 600 | 0 | 65 in 27 levels | 0.02 | 20.2 points |
| 844 × 390 | 589 of 600 | 0 | 516 in 97 levels | 0.15 | 11.7 points |
| 1,024 × 768 | 0 of 600 | 0 | 0 | — | 35.8 points |

- No frame leaves the window.
- **The host counts more overlaps** (corrected at implement, 2026-12-27): 341, 656 and 300 pairs, shared part at most 0.04,
  0.15 and 0.09, least centre distance 20.1, 11.6 and 34.7 points. The model boxed the projected ring; `SceneControls`
  projects the corners of the world box. Every asserted criterion holds with the larger frames.
- **What an overlap does.** VoiceOver and Switch Control move through the elements in a fixed order and act on an
  element by its id, so an overlap never sends an action to the wrong dial. Only exploring by finger can meet two
  frames at one place; which one the system names is not claimed. The centre of each frame belongs to it alone.
- **Larger text.** The shared view takes `SceneTextSize.minimumTarget`, 44 points times up to 1.8, so 79.2 points at the
  largest text. The centres stay free up to 84 points on the upright and 67 points on the sideways phone (arithmetic:
  twice the least distance plus 22). So the criterion is asked at the default text size only.
- The frame is no touch target. A finger on the picture goes to the nearest dial through the picker; the rows are the
  44-point targets for direct touch, and they never overlap.
- On mo-076 the centre of the turn dial of layer 0 lies inside the box of the sky in the two wide windows, because the
  box of a slanted board is larger than the board. The dials come before the sky in the element order.
- Rejected: smaller frames in landscape (breaks FR-010), or one element per layer (hides which dial is adjusted).

## D6: the flat fallback takes the camera, and then everything is a cut

`MoireObservatoryGeometryDrawing.render` always takes the authored camera without the shape of the view. After an orbit
it shows another view than the picker uses, and in portrait it cuts the scene off. **Decision, inside the game's own
drawing:** `camera`, nil by default, and with nil the camera for the shape of the view,
`MoireView(snapshot:width:height:)`, as the lit drawing takes. On a square both are the same camera; the flat stills
of R03-G22-04 are 256 × 256 and stay byte-identical, which `sim-27-lit` checks. The lit drawing hands its camera on
when it changes and when the fallback is made.

A fallback shows the target of a blend from its first frame. If blends went on, a blend and the blend back would jump N
frames apart, which is more than 16, but the light and other cuts would be timed for a picture that is not shown.
**Decision:** the caller passes length 0 as soon as `fallbackReason` is set. The caller is written at R03-G22-10 only,
so a rule for it alone would be untested here; the drawing therefore gives the length itself, `pacedLength`, and the
tests of this gate use it (checklist F5). Wavefront Weaver's missing case for a running blend: the pacer plays it to its
end, and the flat picture simply stands still.

## D7: gain 1.0 looked at before stills

One of the two most crowded pictures of the curriculum is mo-082 after its stored solution (mo-091 also has four layers
and 12 stars): 12 stars, eight dials, four layers. The model drew it at 256 × 256 and 390 × 844 pixels at gain 1.0, with
a lit turn dial and a lit shift dial, and the pictures were looked at on 2026-12-27 [M].

- The lit dial is found in all of them: its low sectors are lighter than every other low sector. The stars stay the
  brightest things in the picture, and balls and star shapes can be told apart.
- **The weak spot**: the raised sector of an unlit shift dial with period 3 is a third of a ring and about as light as
  the low sectors of the lit dial. The eye must compare rings, not single patches. The person who looked knew the
  selection, so this is no blind answer; SC-007 asks for one.
- **At implement**: `sim-27-look` draws the same picture on the real renderer in both sizes, with neutral names. A
  reader without the selection writes down which dial is lit. Only then are the nine stills written. After a wrong
  answer no still is committed and R03-G22-07's selection shape is brought forward into this gate; the gain is not
  raised, 1.0 is the end of the range. The look is an addition: the test decides by the margin of FR-007.

## D8: the highlight after the cap, in one more program

- `c *= 1 + s` after the class cap keeps the ratio of raised to low exactly (2.30 at least [M]). The shared rule "add
  light, then cap at 0.40" would lift both to one luminance. Caps of the console are at most 0.20, so the lit colour is
  at most 0.40.
- **Decision:** class 10, the dial program with three more floats, drawn directly after class 4. The ten recorded texts
  stay byte-identical. The program is opaque, so the order between the two classes is only overdraw.
- Both dials of a layer are one part. The code range picks one of them; the lock is in neither.
- `programOrder` and `table` are what the tests of R03-G22-05 name and stay as they are; `drawOrder` and `variantTable`
  are new.
- **Glow.** The tests read linear light without the glow.

## D9: the far turn

Every stored edit moves a dial by one place [M], so no stored solution shows a mistake in the cost or in the direction
of a long turn. **Decision:** "four places on" for rotation dials is an own gesture of SC-001: 96 points of travel
along the ring, to the value opposite, one edit.

| Level | Layer 0, rotation | By key | By button |
|---|---|---|---|
| mo-001 | 5 → 1 | → × 4, Return | "1" |
| mo-021, mo-081 | 7 → 3 | → × 4, Return | "3" |
| mo-041 | 1 → 5 | → × 4, Return | "5" |

- 5 + 4 and 7 + 4 wrap past 7, so the wrap is tested too. On the 390-point window 96 points are about two thirds of the
  way round a ring; the transcript runs along the ring in steps of at most 10 points, because a straight line would
  leave it.
- User story 1, scenario 3 goes the other way round, 5 → 1 with four places back. It is a host case of its own beside
  the 61 transcripts.
- The picture blends such a turn like any other: `MoireChange` takes the short way.

## D10: the reading of a forbidden star

`MoireObservatorySky.describe(_:_:point:)` calls a lit forbidden point "forbidden, a stray star". The rules judge it as
a forbidden star first. **Decision:** corrected in the Core, "forbidden, a forbidden star", because two sources of a
reading drift apart.

- Scratch: with the correction the suite `MoireObservatorySkyTests` fails in one test, with 4 issues, and passes in the
  other 15. That test demands "stray" for every star that is no target. It is narrowed to stars that are neither, and
  gains the opposite: a forbidden star must say "a forbidden star" and must not say "stray". The place is
  `MoireObservatorySkyTests.swift` line 973, the loop over all fixture levels at two settings. A new test takes a level
  of the fixtures with a lit forbidden point, writes the whole sentence out and fails on the old code.
- The doc comment of `describe` lists the texts and is corrected with the code. Because a Core source changes, the whole
  Core bundle runs (`core-all`), not only this suite. Nothing pinned contains the text: `describe` enters no
  fingerprint, record or digest (search of 2026-12-27).
- `readout.strays` still counts a forbidden star as a star that is no target. That is the judgement of R03-G22-01 and
  stays.

## D11: after the end, and commands

- `TwistControlGesture` looks at the limit before it looks at `ended`. A locked dial with limit 0 would answer "locked"
  after the end. The target gets limit 1 there, so the flow explains the end.
- `endForCommand()` drops a turn held by a finger and keeps one set by a key; the edge case of the spec said the
  opposite and is amended (P1).
- `SceneAnnouncements.solved` promises undo, which this game refuses after the end; `.finished` is used.
- A tap acts when it is lifted; no tap waits for its double tap.
- `endForCommand()` leaves a press on empty space alone, and says so in its doc comment. Without a flag of the
  controller the lift would clear the dial that a key had just chosen (checklist F2).

## D12: another level

A drawing holds one level. The caller makes the new drawing on the frame of the pacer's cut; `show` ignores a picture of
another level. `MoirePaint.blend` carries the level id in `to`, so unlike Phase Garden's step it can be refused too.

## D13: time of the tests

- Host: transcripts and picking about 10 s, pacing below 2 s, twin below 5 s (estimates from the sibling suites). No
  test measures wall-clock time.
- Group g: 333 s [L], Phase Garden's -06 adds 30 … 60 s, this gate 20 … 40 s: 383 … 433 s (estimate), which passes the
  line of 432 s at its upper end. **Decision (checklist F6):** Moire Observatory moves to the new group i at the start
  of this gate, before its tests grow; plan §CI groups names filter and place.

## Open until built

Flash counts in the simulator, highlight parity, the uniform count of class 10, the blind look, the real sizes of the
rows, memory, host and CI times. No device figure can come from this gate.
