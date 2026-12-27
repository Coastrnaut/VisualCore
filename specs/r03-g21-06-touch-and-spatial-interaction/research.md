# Research: R03-G21-06 — Phase Garden touch and spatial interaction

Decisions D0 … D14. **[M]** marks a figure of a Python model of 2026-12-27: a prediction, not a measurement of the
app. **[L]** marks a figure from a record of an earlier gate. "Arithmetic" is worked out by hand. Nothing of this gate
was built or tested. The models share no code with the app and read only the stored curriculum. They lie in
`.autonomy/private/lead-scripts/g2106/`.

## D0: the models

- `flash_search.py` (specify): single steps to and fro. `walks.py`, `series.py` (new): walks of five steps; mixed play.
  `hl.py`, `hl_gains.py`, `petals_all.py` (new): the highlight rule of this plan. `input_model.py`, `cases_model.py`
  (specify): sizes and picking cases.
- `ray_model.py` (checklist): the ray tests of D9.
- They write out rules, layout, camera, class colours, a rasteriser and the glow pass on their own, at 128 × 128 pixels
  for flashes and 256 × 256 for luminance. A flash is counted as the shared `FlashCounter` does: a swing is a change of
  at least 0.1 in the mean linear luminance of an 8 × 8 region whose darker end is below 0.8; two opposite swings are
  one flash.
- Not in the models: antialiasing of the real rasteriser, and the beat (held at 0). The wind pulse stands at its
  amplitude of 0.2.

## D1: walks of five steps (FR-006, SC-006)

To and fro alone is not enough: Time-Lock Labyrinth found its worst case in a walk that goes on and then turns. A
60-frame window touches at most five steps of 16 frames or more. So every walk of five steps, from every tick, in all
32 mixes of directions, was played for all 100 levels: no pause between steps in one direction, the rest before an
opposite one. All [M].

| Loops, step length | Rest | Levels by most flashes | Most swings |
|---|---|---|---|
| starts, own (16 … 20) | 6 | 80 × 0, 20 × 1 | 3, for example pg-006, "+ + + + −" |
| starts, own | 10 | 82 × 0, 18 × 1 | 2 |
| starts, 16 | 6 | 79 × 0, 21 × 1 | 3 |
| targets, own | 6 | 1 × 0, 39 × 1, 60 × 2 | 4, for example pg-100 from tick 8, "+ + + − +" |
| targets, own | 8 | 1 × 0, 45 × 1, 54 × 2 | 4 |
| targets, own | 10 | 1 × 0, 54 × 1, 45 × 2 | 4 |
| targets, 16 | 6 | 1 × 0, 8 × 1, 91 × 2 | 4 |

- The levels' own step lengths are 16, 17, 18, 19 and 20 frames in 5, 32, 31, 22 and 10 levels.
- **Walks add nothing here.** The worst is 2 flashes, as for one step to and fro at rest 6 (spec, clarification O3). The
  reason: no step of the 1,496 holds more than one swing inside itself. In Time-Lock Labyrinth and in Pendulum
  Timeglass some do.

## D2: mixed play with highlight and level changes (SC-006, the repeat the spec asks for)

The pacer's state table (R03-G19-06) was driven for 240 frames per series on the 24 levels whose loops change a region
most, or that the tests use. Each had a second level beside it. Six kinds of play: highlight on and off; neighbouring
ticks with highlight changes; start loop against target loop; two levels in turn; a sweep over the ticks round the
bloom; all of it at random. With steps and with Reduce Motion, rest 6, gap 10, each level at its own step length.

| Gain | Levels | Series | Most flashes in 60 frames | Largest region change by one flower's highlight at rest |
|---|---|---|---|---|
| 0.8 | 24 | 1,728 | 3, on every level | 0.076 |
| 0.2 | 12 | 864 | 3, on every level | 0.038 |

- **Never more than 3** [M]. The threes are cuts 10 frames apart, the most the bound allows.
- A highlight alone never makes a swing: its largest region change is below 0.1.
- **Why it holds** (arithmetic on a model property): a step holds at most one swing, and a cut is one change. So a
  window holds at most as many swings as changes of the picture. Changes are at least 10 frames apart, so at most 6 lie
  inside 60 frames: 6 swings, 3 flashes. The property is searched on the curriculum, not proven for every legal level.

## D3: the rest is 6, the gap 10; five simulator cases

**Decision.** `turnRest` 6 and `cutGap` 10, as clarified. 8 or 10 frames lower the count of single steps but not the
worst case, and slow every turn of the finger. If a simulator series shows more than 3 flashes the rest grows, never the
bound.

The five cases of SC-006 stay. No sixth is added: the walks reach what the to-and-fro of pg-002 (target, ticks 3 and 4)
reaches, and highlight changes stay below one swing. The largest region change of case 1 is 0.474 in the model, so the
"at least 0.1" of the set has room.

## D4: what the pacer compares

**Decision.** `BloomPictureContent`: level id, gusts, highlighted part, gain. The tick is beside it in `TickState`.

- The candidate wind is left out. ↑ and ↓ change no pixel; as content they would each count as a cut and would hold the
  next real change back by 10 frames.
- The step length comes with each call: `look.stepLength(variety:)` of the level, 0 under Reduce Motion and while the
  flat fallback draws (D14).
- **How long it takes.** A wanted state that no longer changes is at rest after at most max(N + 10, N + 6 + N) frames
  with the standard rests, 46 at N = 20 (the pacer's own bound, shared contract of R03-G19-06).
- **Reduce Motion switched during a step.** The drawing jumps to the end tick; the pacer goes on answering the step and
  counts its rests from the planned end. The jump may lie nearer than 10 frames to the cut before the step. It happens
  once per switch of the setting, so it cannot add up to a flash series by play.
- An orbit and "Reset view" are not paced: they answer the finger directly.

## D5: the petal highlight follows the petal's share (FR-008, SC-007)

A petal is drawn as capped glass (0.25) times its brightness share: raised 1 … 0.55 by age, low 0.30. The share is how
the phase is read. The shared rule "add light, then cap at 0.40" after the share lifts raised and low petals to one
luminance: ratio 1.00 at gain 0.5 [M].

**Decision.** The highlight goes in before the share: `cap(cap(glass, 0.25) + hue · s, 0.40) · share`, then the tint to
the bloom light. Light and cap are both multiplied with the share.

| Ratio raised : low, all levels, both loops, every tick (3,847 heads) [M] | gain 0 | 0.2 | 0.5 | 0.8 |
|---|---|---|---|---|
| same film, by the rule (0.55 : 0.30) | 1.83 | 1.83 | 1.83 | 1.83 |
| least mean of raised over mean of low, one head | 2.31 | 2.33 | 2.34 | 2.34 |
| least single raised over largest single low, one head | 1.31 | 1.44 | 1.78 | 1.83 |

- The last row lies below 1.5 **without any highlight**: neighbouring petals differ in film colour. The highlight brings
  petals closer to their cap, so every pair of films moves toward the 1.83 of one film. The least ratio rises. A pair
  that stood above 1.83, a bright raised film over a dark low one, falls toward 1.83: 27,082 of 446,160 pairs of films,
  normals and flowers, the largest fall from 3.25 to 2.72 at 0.2 and to 1.83 at 0.8 [M, analyze]. None falls below the
  smaller of its own ratio and 1.83. FR-008's 1.5 is therefore tested on the means
  and petal by petal at the same film (deviation, OR2).
- **Bloom light and present light come after the highlight.** The added light is weighted by 1 − bloom for petals and
  corolla (by the tint that is there already) and by 1 − presence for a bead. So a glowing part gets no more light and
  no more glow. A flower in full bloom shows its selection by stem, tag and the other beads: +0.021 … +0.056 encoded on
  average over all its pixels [M]. SC-007's 0.05 is counted without the glowing pixels.
- Opacity and order do not change.

## D6: the badge gets its room from the sector (FR-008)

Plain light on both ends at one cap: badge and sector both 0.40, ratio 1.00 at gain 1 and 1.00 … 1.54 at 0.5 [M]. More
light on the badge cannot help, because the badge reaches the cap first.

**Decision.** The badge keeps the full light and the cap 0.40. The sector gets half the light and its own cap, **0.26**
(0.40 ÷ 1.5 = 0.267, less a little for 8-bit output). Role colours are the parts' own: wind colour for sector and badge,
pebble for a calm sector, frosted or steel for the mark. So a calm sector stays darker than a gusting one.

| Top faces, 5 palettes × 4 flowers [M] | gain 0 | 0.2 | 0.5 | 0.8 |
|---|---|---|---|---|
| sector, at rest | 0.050 … 0.094 | 0.092 … 0.173 | 0.155 … 0.260 | 0.218 … 0.260 |
| sector in use at the wind crest | 0.089 … 0.166 | 0.131 … 0.245 | 0.193 … 0.260 | 0.256 … 0.260 |
| badge | 0.218 … 0.250 | 0.301 … 0.400 | 0.400 | 0.400 |
| least badge : sector, in use at the crest | 1.50 | 1.64 | 1.54 | 1.54 |
| calm sector | 0.033 | 0.059 | 0.100 | 0.140 |

- The ratio is stated for top faces, as R03-G21-05 stated it. On faces that look into the lamp both parts already stand
  at the cap 0.25 without a highlight (ratio 1.00 [M]), and the rule raises that to 1.28 at 0.2 and 1.54 at 0.8. So
  FR-008 asks for 1.5 on top faces and between pixel means. Elsewhere the ratio does fall on some normals, from 2.50 to
  1.54 at 0.8 at most: 489 of 2,640 cases fall at 0.2 and 1,072 at 0.8, none of them below 1.5 [M, analyze]. So the
  bound there is the smaller of 1.5 and the ratio without a highlight.
- Pixel means of the chosen slot over the test levels: at least 1.70 at 0.2 and 1.54 at 0.8 [M].
- Rejected: a dark outline round the badge (new geometry, moves the pins of R03-G21-04); no light on the sector (the
  badge is 1 … 7 pixels at 256 [M], too small to show a selection alone).

## D7: `highlightGain` 0.2, `contrastGain` 0.8

Mean encoded luminance added to the chosen part, start pictures at the first tick shown, 256 × 256 [M]:

| Chosen | 0.15 | 0.2 | 0.25 | 0.5 | 0.8 |
|---|---|---|---|---|---|
| pg-001 slot 1 | 0.051 | 0.063 | 0.075 | 0.122 | 0.155 |
| pg-001 flower 1 | 0.057 | 0.074 | 0.090 | 0.131 | 0.134 |
| pg-041 slot 3 | 0.066 | 0.084 | 0.099 | 0.155 | 0.183 |
| pg-041 flower 1 | 0.068 | 0.088 | 0.106 | 0.155 | 0.166 |
| pg-081 slot 4 | 0.070 | 0.087 | 0.100 | 0.146 | 0.153 |
| pg-081 flower 1 | 0.070 | 0.090 | 0.109 | 0.152 | 0.153 |

- **Decision: 0.2.** Over all slots and flowers of the three start pictures with any pixel of their own, the least gain
  is 0.051 (pg-041 slot 0, 18 pixels), the next 0.063; 0.8 adds at least 0.041 on top. At 0.5 a flower stands at its
  cap and Increase Contrast adds only 0.000 … 0.022. 0.15 leaves no room above the 0.05. 0.2 is also the value of
  Pendulum Timeglass.
- **What 0.05 is measured on.** The whole selection of the six rows above, over all its visible pixels. Single pieces
  rise less: low petals by 0.036 … 0.051, the sector of pg-041 slot 0 by 0.047 [M]. For them, and for every other slot
  and flower, the test asks only for a rise. Fewer than 8 visible pixels give no useful mean, and none is not
  tested.
- `contrastGain` stays 0.8. Both are measured at implement.
- **Glow.** The threshold is 0.55, but the soft knee starts at 0.275 (`GlowSetting.softStart`). A part at 0.40 gives at
  most (0.40 − 0.275)² ÷ (4 · 0.275) = 0.0142 of luminance to the glow (arithmetic). The sector at 0.26 gives none. A
  cap of 0.275 for all parts would leave petals and badge, which stand at 0.25, no visible highlight (OR3).
- **Hidden parts.** Slot 1 of pg-081 lies behind petals and has no pixel of its own [M]. The
  luminance test takes slots with at least 8 visible pixels.

## D8: five variants, and all heads change class together

- A flower is drawn in four programs (plant, corolla, petals, trail), a slot in one (loop). So the variants are 10
  loop, 11 plant, 12 corolla, 13 petals, 14 trail. The ten base texts stay byte-identical.
- **The trap of the translucent class.** `LitPartDrawing.draw` goes class by class, then part by part. Heads are sorted
  far to near inside class 5. If only the chosen head moved to class 13 it would be drawn after every other head, over
  nearer ones too, and FR-008's order would break. **Decision:** while a flower is chosen, the petals of every head are
  drawn in class 13, the others with strength 0. Class 5 is then empty.
- With strength 0 the variant takes the base path through a branch, so those pixels stay bit-identical. A test draws two
  overlapping heads without the glow and compares the pixels outside the chosen one: with the glow the soft knee of the
  chosen flower would reach its neighbours.
- `translucentClasses` gains 13. In the program order each variant follows its base class; 13 follows 5 at the end.
- **The mark of a slot.** Its code says only free or locked. The loop variant finds the slot from the angle of
  `v_world` and the loop length already in `u_dial.x`. No fourth uniform.
- Uniform vectors, base plus three floats, by the counting rule of the existing test (predicted): loop 20, plant 16,
  corolla 13, petals 21, trail 17. Limit 32.
- Look constants: the sector's share and cap are not added to `BloomShading.constants`; that list is part of the pinned
  look digest.

## D9: what the picker sees

- **No mesh cutter of its own.** `BloomPartCodes.runs` lists the dial's pieces in vertex order: sectors, badges, marks.
  Picking writes its own codes with `VertexCode.coded`: sector s, badge 8 + s, mark 16 + s. `Pickable.coded` then cuts
  the part. A trail gets the code t from `beadTick` run by run, at scale 128 (121 ticks at most).
- The dial's sectors have equal triangle counts, its marks do not (sphere and cube), and a trail mixes spheres, cubes
  and glyphs. So `Pickable.slices` does not apply.
- Flowers and pointer are meshes at the drawn present, moved with `BloomShading.moved`. In a step the corolla can come
  from the upper snapshot, so the drawing hands over both. A closed corolla (height 0) is not pickable.
- The pointer stands for the slot nearest to its drawn angle, `BloomShading.markSlot`. Half-way counts for the later
  slot. No test touches it or asks
  `markSlot` exactly half-way, where the last bit of an angle decides: at 10 of the 35 half-way angles of the loops
  2 … 8 the formula gives the earlier slot (computed at analyze). In pg-001 the step from tick 2 to 3
  has 19 frames; at frame 10 the pointer stands for slot 0 and is visible, up to frame 8 petals hide it (ray test [M]).
- The trail field is one flat ring (`Mesh.band`) at the bed's top from radius 2.20 to 0.20 beyond the last tick. Field
  and cursor ring are excluded from the 22-point fallback, so a drag that starts beside them orbits, unless a bead is
  near: on every level some place 20 points outside the field has a bead within 22 points, at 150 degrees clockwise
  from the far side none has (390 × 844, authored view, start loops [M]).
- **Hidden pieces.** At the starts, at `focusTick`, another part covers the centre of 107 of 392 badges and of 228 of
  540 marks (390 × 844, ray test [M]). So no test demands that every piece can be tapped.
- Pickables are cached per snapshot pair and present (`ScenePickCache`) and built on touch-down only.

**Sizes** [M], median in points; the full table with least and largest is in the spec.

| Target | 390 × 844 | 844 × 390 | 1,024 × 768 | Way at 44 points |
|---|---|---|---|---|
| slot sector, width × height | 13.3 × 9.2 | 11.7 × 8.4 | 23.0 × 16.6 | slot row, Tab |
| flower, width × height | 25.1 × 31.4 | 22.3 × 27.4 | 43.8 × 53.9 | its element, F |
| bead, diameter | 4.2 | 3.8 | 7.5 | "Earlier", "Later", ← → |
| pointer, diameter | 3.0 | 2.6 | 5.1 | "next" in the slot row |
| trail field, width × height | 319.9 × 119.1 | 302.2 × 126.2 | 595.1 × 248.6 | itself |

No picture target but the field reaches 44 points in the median on a phone. A pick there is only a reading, so a wrong
neighbour costs nothing and is announced.

## D10: two shared strips and a tick row

| Row | Piece | Cells | Ids | Set, marked, framed |
|---|---|---|---|---|
| slots, always | `PuzzleSlotStrip` | 2 … 8 | slot s | wind blows; acts next; chosen |
| winds, with a slot chosen | `PuzzleTimeStrip`, its slots | 3 … 5 | 0 calm, k + 1 flower k | the slot's wind; never; candidate |
| ticks, always | `PuzzleTimeStrip`, its two buttons | 2 | — | "Earlier", "Later" |

- The wind id is the value of `GustLoop`, so a press needs no table.
- Widths: 8 · 44 = 352 of 366 points at 390; 351 and 296 usable points at 375 and 320 give two rows of four (contract
  of R03-G19-06). The wind row needs at most 220 and never wraps at the default text size (arithmetic).
- Identifiers "phase-garden.slots" and "phase-garden.winds" keep the button ids apart.
- `PuzzleSlot.symbols` (OR1, committed in `23e16e274`) carries the flower's shape and the lock: `circle.fill`,
  `triangle.fill`, `square.fill` and `diamond.fill` for flowers 0 … 3, as on the badges, and `lock.fill`. Symbols are
  hidden from assistive technology, so `state`, `label` and `value` say the same in words.
- `PuzzleTimeStrip` (second lift of R03-G19-06) holds one strip with "Earlier" and "Later" below it. Without a title it
  takes the wind row and the tick row; the slot row stands above. It takes an empty list, so the tick row stays when no
  slot is chosen.

## D11: scrub, end of a level, commands

- `TwistControlGesture` turns a drag on a control into `.explain` when `ended` is true. The scrub works after the end
  (US2, scenario 4), so `ended: false` is passed always. Nothing is lost: the drags of this game send no action.
- `.pending(c, n)` calls `session.pend(c, steps: n)`; only then does `endForCommand()` discard it.
- A scrub let go at 0 steps gives `.pending(c, 0)` and no `.commit`. So the scrub ends whenever no pointer is down, and
  silently at 0 steps.
- A command first ends the touch through the shared call, then runs from the restored tick. The shared call leaves a
  press on empty space alone; one private flag of the controller covers that.
- **An unknown accessibility id is refused before that step.** The id is looked up first; an unknown one returns the
  unchanged output and the touch goes on. The output of a known command is made after the command, so it holds the new
  selection and tick.
- Wanted tick, scrub and that flag are what `TickScrubSession` holds; the controller keeps one.
- A tap acts when it is lifted. **No tap waits for its double tap**, so the spec's edge case needs no state.
- The four levels of SC-001 can all scrub to the last tick and move: first ticks 3, 3, 5, 6 against horizons 4, 5, 7, 11
  [M]. The discarded scrub of the transcripts goes 48 points to the left: 2 ticks on all four.

## D12: readings name numbers and count blooms

`describe(_:_:tick:)` says "f0" and "alone" also when two of three flowers bloom together. **Decision:** the map builds
its texts from `readout` and the level. Tests compare phases, bloomed flowers and lone blooms with `describe` on all
levels and ticks. "Shared by every flower" in `describe` must equal "all flowers bloom together" here.

Forms: "tick 3 of 5, reached by slot 2, next slot 3; flower 0 blooms alone; flower 0 wilts"; at tick 0 without "reached
by", at the last tick "no slot acts next"; with two of three "flowers 0 and 2 bloom together, but not with every
flower".

## D13: another level

`PhaseGardenLitDrawing` holds one level and compiles its first scene in `init`. **Decision:** the caller makes the new
drawing on the frame on which the pacer answers the cut to that level. In the same frame it gives level, snapshots,
present and play to the input view. Until then the old drawing and the old values stay, and the pacer lives on. `show`
ignores a cut to another level. A step names no level, so `show` cannot refuse one: the caller must not pass a step of
one level to the drawing of another. Until the cut is answered the wanted state is made from the new play: its level id
and loop, no selection, its `focusTick`. This is a duty of R03-G21-10. Here `PhaseGardenPacingTests` proves the pacer's
half, and flash case 5 does it with two drawings.

## D14: the flat fallback takes the camera

`PhaseGardenGeometryDrawing` always uses the authored camera. After an orbit it would show another view than the picker
uses. It gains a `camera`, nil for the authored one, and the lit drawing passes its own on. No highlight, no step there.

During a step the fallback shows the lower tick and jumps at the last frame. If the pacer went on with steps, a step up
and the step back would jump at frame N and at frame N + 7, nearer than the 10 frames between cuts (arithmetic from the
code). **Decision:** the caller passes step length 0 as soon as `fallbackReason` is set, so the pacer answers cuts.

## D15: what the eye finds (2026-12-27)

The nine stills of 256 pixels were compared with the unselected lit stills. All parts of a selection are lit; none
stayed dark.

- **Flower:** found by its trail of beads and the rim of its head, clearly brighter than those of the two others
  (pg-041, pg-081). Stem and head alone would not tell it.
- **Slot:** not found by eye. The dial is a few dozen pixels wide, a sector 8 … 16 of them. The rise is measured
  (576, 192 and 104 changed pixels at the parity size, none outside), but nobody would see it at once. More gain is no
  remedy: badge and mark stand at the cap.
- **Scrub:** head, beads and the ring show the last tick; the phase can be counted.

**Decision:** the rows outline the chosen slot and say its number and its content, and they carry the selection
of a slot in this gate. A mark of its own shape on the dial is handed to R03-G21-07, as for the pendulum in R03-G19-07.

## Open until built

Both gains, memory, the simulator flash counts, highlight parity, uniform counts of the variants, the real sizes of the
rows, host and CI times. No device figure can come from this gate.
