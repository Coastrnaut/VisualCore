# Data model: R03-G19-06

Signatures are in [contracts/interaction.md](contracts/interaction.md) and [contracts/shared.md](contracts/shared.md).
Nothing here is saved, and nothing here enters the play's fingerprint.

**Corrected at checklist, 2026-12-27**: F3 (end of a scrub), F5 (the fixture example broke the rules), F6 (life of one
frame at a change of level), F7 (locked pendulum after the end), F20 (gain 0.2).
**At tasks, 2026-12-27**: K9 (`method`).

## Entities

| Entity | Fields | Rules |
|---|---|---|
| `TimeglassControl` | slot (k, s), badge k, pendulum k, echo (k, t), mark k, time | k < n, s < L, 0 ≤ t ≤ H |
| `TimeglassPick` | control with world point, blocker, none | one per touch-down |
| `TimeglassSelection` | pendulum k, slot s | nil or valid for the level; locked pendulums too |
| wanted tick | integer | 0 … H always; starts at `focusTick`; kept after a toggle |
| `TickScrub` | start, last, steps | exists only during a scrub; discarded → wanted tick = start; ends when no pointer is down, also at 0 steps |
| `TimeglassInputState` | play, drawn present | handed over with each input |
| `TimeglassPictureContent` | level id, schedule, selection, gain | everything of the picture but the tick |
| `TickPacer` state | one `DrawnStatePacer` (drawn state, frame of the last change), running step, last direction, last frame, whether the count is fresh | nothing is queued |
| `TimeglassInteractionOutput` | actions (0 or 1), selection, pending, wanted tick, camera changed, feedback | from every entry point |

## Settings

| Setting | Range | Standard | Checked by |
|---|---|---|---|
| `stepTravel` | 8 … 64 points | 24 | shared settings (L3) |
| `touchRadius` | 22 … 44 points | 22 | shared settings (L3) |
| `highlightGain` | 0 … 1 | 0.2, to be measured | shared settings (L3) |
| `contrastGain` | `highlightGain` … 1 | 0.8, to be measured | this game |
| `turnRest` | 6 … 60 frames | 6 | this game, and `TickPacer.init?` |
| `cutGap` | 10 … 60 frames | 10 | this game, and `TickPacer.init?` |

The first bad value in this order throws `setting(name:value:)` with the reason code `r3-g19.input`. NaN and infinity
are bad values. Integers are reported as doubles.

## Pick ids

| Block | Id | Largest under the rules |
|---|---|---|
| slots | `slotBase` + 8 k + s | 32 |
| badges, pendulums, marks | base + k | 4 each |
| echoes | `echoBase` + 128 k + t | 484 |
| time field | `timeID` | 1 |
| blocker (a snapshot of another level, a part without a name) | `blockerID` | 1 |

The accessibility elements use `pendulumBase` + k and `timeID`, in `controls` and in `elementPickables` (A3).

At most 77 in the curriculum and 529 under the rules [M]; the picker takes 4,096. The bases are constants of the file
and a test proves that the blocks are disjoint.

## State changes of the controller

| Input | Selection | Wanted tick | Action |
|---|---|---|---|
| tap slot (k, s) | (k, s) | — | none |
| tap badge, pendulum, mark k | k with its chosen slot, else slot 0 | — | none |
| tap echo (k, t) | k as above | t | none |
| tap time field | — | nearest tick | none |
| tap empty | cleared | — | none |
| double tap empty, `resetView` | — | — | none; authored view |
| scrub by n steps | — | clamp(start + n, 0, H) | none |
| scrub discarded | — | start | none |
| scrub let go at 0 steps | — | — | none; nothing announced |
| drag elsewhere, pinch | — | — | none; camera |
| strip press s, Return, element action | (k, s) | — | one toggle; none with nothing selected, or if locked while play is open |
| `moveSlot(±1)` | slot wraps in 0 … L − 1 | — | none |
| `nextPendulum`, `previousPendulum` | wraps; from nothing: first or last | — | none |
| `moveTick(±1)`, `firstTick`, `lastTick` | — | clamped | none |
| undo, redo, restart, check | — | — | one |
| accepted Check with a contact | — | tick of the contact | — |
| another level: the new controller | none | `focusTick` of the new play | none |
| a snapshot or play of another level in this controller | cleared | a scrub's start, else — | none |
| any command while a pointer is down | as the command | back to the scrub's start, then as the command | as the command |
| the rest of that touch | — | — | none; camera at most |
| activate on a pendulum element | as tap on badge k | — | none |
| activate on the time element | — | — | none; reading again |

"—" is unchanged. The commands above are: keys, strip presses and accessibility actions.

## Life of one frame

1. The caller applies the actions of the last inputs to the play.
2. It forms `TickState(content: TimeglassPictureContent(…), tick: wantedTick)`; before the cut to a new level from the
   new play: its schedule, no selection, its `focusTick` (A4).
3. `pacer.picture(at: frame, wanted:, stepLength:)`; the length is 0 under Reduce Motion, while the flat fallback draws
   and while `interaction.allowsSteps` is false (corrected at implement, 2026-12-27).
4. `drawing.show(answer)`; the drawing publishes `drawnSnapshot` and `drawnPresent`.
5. The input view gets both with `update(…)`; the next touch-down picks on them.

At a change of level step 4 differs: when the answer is the cut to the new level, the caller makes that level's drawing
and hands level, snapshot, present and play over in the same frame. While the answer is `hold` or a step, the old
drawing and the old values stay.

## Fixture `interaction-transcripts.json`

```json
{ "version": 1,
  "transcripts": [ { "id": "pt-001/example", "method": "mixed", "level": "pt-001", "viewport": [390, 844],
      "steps": [ { "tap": "pendulum-0" }, { "press": 0 }, { "drag": ["time", -48, 0] }, { "key": "return" } ],
      "actions": ["toggle p0 0", "toggle p0 0"], "ticks": [10, 10, 8, 8], "fingerprint": "RECORD" } ],
  "digest": "RECORD" }
```

- The example starts at tick 10, the `focusTick` and last tick of pt-001; 48 points to the left are 2 ticks. Strip press
  and Return each toggle once. `ticks` holds the wanted tick after each step.
- A step names one input; `drag` takes a part and points of travel, `cancel` and `second-finger` end it. Part names are
  turned into screen points by the test through the shared projection, never stored as pixels.
- `method` is `touch`, `key`, `accessibility` or `mixed`; id and method together are unique (K9). 20 touch, 20 key and
  20 accessibility transcripts share ids, so equality across methods is a comparison of rows. The one `mixed`
  transcript of the file is the command-during-a-scrub case of SC-001 on pt-041; 61 in all. The example above is not
  in the file. Witnesses, refusals and camera cases are built by the tests from the stored curriculum.
- `actions` and `ticks` are written by hand from the spec. `fingerprint` and `digest` start as `RECORD` and are pinned
  after two equal host runs.
- Each transcript names its level, window and, when it is not the authored view, its camera. A `command` step inside a
  `drag` proves that a command ends the drag.
- An unknown version, step or level fails the test.

## Memory (bound, to be measured)

One snapshot reference, one pacer (one state with its schedule), one session and at most 529 pickables that share
vertex arrays where a part is not deformed. Below 1 MB by estimate; the scene cache stays at 256 parts.
