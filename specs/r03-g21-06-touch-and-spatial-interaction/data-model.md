# Data model: R03-G21-06

Signatures are in [contracts/interaction.md](contracts/interaction.md). The shared types are defined in the contracts of
R03-G17-06, R03-G18-06 and R03-G19-06. Nothing here is saved, and nothing here enters the play's fingerprint.

## Entities

| Entity | Fields | Rules |
|---|---|---|
| `BloomControl` | slot s, flower k, bead (k, t), time | s < L, k < n, 0 ≤ t ≤ H |
| `BloomPick` | control with world point, blocker, none | one per touch-down |
| `BloomSelection` | slot (s, candidate wind w), flower k | nil or valid for the level; locked slots too; 0 ≤ w ≤ n |
| `BloomHighlightPart` | slot s, flower k | the selection without its candidate; what the picture shows |
| wanted tick | integer | 0 … H always; starts at `focusTick`; kept after an edit |
| `TickScrub` (shared) | start, last, steps | only during a scrub; discarded → start; ends when no pointer is down |
| `TickScrubSession` (shared) | wanted tick, scrub, flag of an ended touch | one per controller; the flag falls at the next first finger |
| `BloomInputState` | play, drawn present, drawn upper snapshot | handed over with each input |
| `BloomPictureContent` | level id, gusts, highlighted part, gain | everything of the picture but the tick |
| `TickPacer` (shared) | drawn state, running step, last direction | nothing is queued |
| `BloomInteractionOutput` | actions (0 or 1), selection, pending, wanted tick, camera changed, feedback | from every entry point; values as they are after the input |
| `BloomLoopStrip` | slot buttons, wind buttons or none, earlier, later | made from play, selection and wanted tick |

## Settings

| Setting | Range | Standard | Checked by |
|---|---|---|---|
| `stepTravel` | 8 … 64 points | 24 | `TwistInputSettings` |
| `touchRadius` | 22 … 44 points | 22 | `TwistInputSettings` |
| `highlightGain` | 0 … 1 | 0.2, to be measured (shared standard: 0.5) | `TwistInputSettings` |
| `contrastGain` | `highlightGain` … 1 | 0.8, to be measured | this game |
| `turnRest` | 6 … 60 frames | 6 | this game, and `TickPacer.init?` |
| `cutGap` | 10 … 60 frames | 10 | this game, and `TickPacer.init?` |

The first bad value in this order throws `setting(name:value:)` with the reason code `r3-g21.input`. NaN and infinity
are bad values. Integers are reported as doubles.

## Pick ids

| Block | Id | Largest under the rules |
|---|---|---|
| dial | `dialBase` + sector s, badge 8 + s, mark 16 + s | 24 |
| flowers | `flowerBase` + k | 4 |
| pointer, cursor ring, trail field | `pointerID`, `ringID`, `fieldID` | 3 |
| beads | `beadBase` + 128 k + t | 484 |
| blocker (a dial without codes) | `blockerID` | in place of the dial |

At most 81 in the curriculum (pg-096) and 515 under the rules (arithmetic); the picker takes 4,096. A slot counts as
three pieces. A test proves that the blocks are disjoint.

These ids are for touches only. The element pickables carry the element ids of the input map: flower k has the id k,
loop and time have `loopElementID` and `timeElementID`. The shared input view matches frames to controls by these ids.

A snapshot of another level is not cut at all: the controller hands `.blocker` to the flow.

## State changes of the controller

| Input | Selection | Wanted tick | Action |
|---|---|---|---|
| tap sector, badge, mark s; pointer | slot s, candidate = its wind | — | none |
| tap flower k | flower k | — | none |
| tap bead (k, t) | flower k | t | none |
| tap trail field, cursor ring | — | nearest tick | none |
| tap empty | cleared | — | none |
| tap link, bed, verdict | as what lies behind it, or empty | — | none |
| `resetView` | — | — | none; authored view |
| double tap empty | cleared by its first tap | — | none; authored view |
| press held longer than 0.3 s | — | — | none |
| scrub by n steps (half a step rounds away from zero) | — | clamp(start + n, 0, H) | none |
| scrub discarded | — | start | none |
| scrub let go at 0 steps | — | — | none; nothing announced |
| drag elsewhere, pinch | — | — | none; camera |
| slot button s, Tab, ⇧Tab | slot, candidate = its wind | — | none |
| F, ⇧F | next or previous flower, wrapping | — | none |
| ↑, ↓ | candidate wraps in 0 … n | — | none |
| wind button w, Return, element action | — | — | one `setGust`; none with no slot chosen |
| `moveTick(±1)`, `firstTick`, `lastTick` | — | clamped | none |
| undo, redo, restart, check | — | — | one |
| accepted edit, undo, redo, restart | candidate = the slot's wind now | — | — |
| accepted Check with a wilt | — | the wilt's tick | — |
| a new controller for a new level | none | that level's `focusTick` | none |
| input with a picture or play of another level | cleared | the scrub's start, else unchanged | none |
| accessibility action with an unknown id | — | — | none; a running touch goes on |
| any command while a pointer is down | as the command | back to the scrub's start, then as the command | as the command |
| the rest of that touch | — | — | none; camera at most |

"—" is unchanged. From nothing or from a selected flower, Tab selects slot 0 and ⇧Tab the last slot; F and ⇧F do the
same with flowers. Commands are keys, button presses and accessibility actions.

## Highlight per class

s is the strength, 0 … 1; colours are linear. A class that is not listed draws no highlight.

| Part | Class | Rule |
|---|---|---|
| slot | sector, gust or calm | cap(c + own colour · 0.5 s, 0.26) |
| slot | badge | cap(c + wind colour · s, 0.40) |
| slot | mark | cap(c + frosted or steel · s, 0.40) |
| flower | stem, tag | cap(c + sap or flower colour · s, 0.40); pips stay; a flower without codes is not lit |
| flower | corolla, before the bloom light | cap(c + hue · s, 0.40) |
| flower | petal, before the share and the bloom light | cap(glass + hue · s, 0.40) · share |
| flower | bead, before the present light | cap(c + flower colour · s · (1 − presence), 0.40) |

## Life of one frame

1. The caller applies the actions of the last inputs to the play.
2. It forms `TickState(content: BloomPictureContent(…), tick: wantedTick)`.
3. `pacer.picture(at: frame, wanted:, stepLength:)`; the length is 0 under Reduce Motion, while the flat fallback
   draws and while `interaction.allowsSteps` is false (corrected at implement, 2026-12-27).
4. `drawing.show(answer)`; the drawing publishes `drawnSnapshot`, `drawnUpper` and `drawnPresent`.
5. The input view gets them with `update(…)`; the next touch-down picks on them.

At a change of level step 4 differs: when the answer is the cut to the new level, the caller makes that level's drawing
and hands everything over in the same frame. While the answer is `hold` or a step, the old drawing and values stay, and
the wanted state in step 2 is already that of the new play: its level id and loop, no selection, its `focusTick`.
A camera change goes to the drawing at once and is not paced. The first state is drawn at once.

## Fixture `interaction-transcripts.json`

```json
{ "version": 1,
  "transcripts": [ { "id": "pg-001/set-undo", "method": "touch", "level": "pg-001", "viewport": [390, 844],
      "steps": [ { "press": "slot-0" }, { "press": "wind-2" }, { "drag": ["field", -48, 0] }, { "key": "cmd-z" } ],
      "actions": ["setGust s0 f1", "undo"], "ticks": [3, 3, 1, 1], "fingerprint": "RECORD" } ],
  "digest": "RECORD" }
```

- pg-001 starts at tick 3 of 4 with the loop 0 2 2; "wind-2" is flower 1. 48 points to the left are 2 ticks, so the
  scrub really moves. The edit costs one of five and the undo gives it back.
- `method` is `touch`, `key`, `accessibility` or `mixed`; id and method together are unique.
- A step names one input; `drag` takes a part and points of travel, `cancel` and `second-finger` end it. Part names are
  turned into screen points by the test through the shared projection, never stored as pixels.
- An assistive step is `{ "access": ["loop", "increment"] }`: the element and the name of its action. "Reset view" is
  no element's action: `{ "access": ["view", "reset"] }` is `accessibility(.resetView, control: -1, …)`, the container.
- 61 transcripts: 20 touch, 20 key and 20 accessibility ones, and one `mixed` on pg-041 (SC-001). The first 60 share
  ids, so equality across methods is a comparison of rows. The partner of the orbit is "Reset view", the partner of a
  second finger is the same tick moved back.
- `actions` and `ticks` are written by hand from the spec. `fingerprint` and `digest` start as `RECORD` in
  the working tree and are pinned after two equal host runs. The committed starter file is
  `{ "version": 1, "transcripts": [] }`, without a `digest`.
- `{ "drag": ["field", -48, 0], "during": { "key": "left" } }` gives a command before the finger is lifted. The `mixed`
  transcript has four such steps: a key, a button press, an assistive action and one for an unknown element.
- An unknown version, step or level fails the test.

## Memory (bound, to be measured)

Two snapshot references, one pacer, one session, one orbit and at most 515 pickables. Dial and trails each
hold one coded mesh copy. Below 1 MB by estimate; the scene cache stays at 256 parts.
