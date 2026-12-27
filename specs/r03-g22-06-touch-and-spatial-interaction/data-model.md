# Data model: R03-G22-06

Signatures are in [contracts/interaction.md](contracts/interaction.md). The shared types are defined in the contracts of
R03-G17-06, R03-G18-06 and R03-G19-06. Nothing here is saved, and nothing here enters the play's fingerprint.

## Entities

| Entity | Fields | Rules |
|---|---|---|
| `MoireDialID` | layer k, turn or shift | k < n; index 2k + (shift ? 1 : 0), 0 … 7 |
| `MoireControl` | dial, lock mark of a layer, sky point | point inside the sky |
| `MoirePick` | control, blocker, none | one per touch-down |
| `MoireDrawnScene` | target snapshot, leaving snapshot or nil | `leaving` only during a blend |
| selection | a dial or nil | locked dials too; shown by focus frame, words and light |
| `MoireDialPreview` | dial, value | only with that dial selected, only on a free one, never the play's value |
| `TwistControlSession` (shared) | pending turn, held by a finger or set by a key | a command drops the first kind and keeps the second |
| sky cursor | index of the point read last | internal; never saved or put out |
| `MoirePicture` | level id, setting with preview, lit dial, gain | everything play can change in the picture |
| `BlendPacer<MoirePicture>` (shared, R03-G23-06) | shown picture, running blend, start and gap of the last change | nothing is queued; both gaps are `cutGap` |
| `MoireInteractionOutput` | actions (0 or 1), selection, pending, camera changed, feedback | values after the input |
| `MoireRows` | dial buttons, value buttons | made from play, selection and preview |

## Settings

| Setting | Range | Standard | Checked by |
|---|---|---|---|
| `stepTravel` | 8 … 64 points | 24 | `TwistInputSettings` |
| `touchRadius` | 22 … 44 points | 22 | `TwistInputSettings` |
| `highlightGain` | 0 … 1 | 1.0 (shared standard: 0.5) | `TwistInputSettings` |
| `contrastGain` | `highlightGain` … 1 | 1.0 | this game |
| `cutGap` | 16 … 60 frames | 16 | this game |

The first bad value in this order throws `setting(name:value:)` with the reason code `r3-g22.input`. NaN and infinity
are bad values. Integers are reported as doubles.

## Pick ids

| Block | Ids | At most under the rules |
|---|---|---|
| dials: sectors with needle or glyph | 0 … 7 | 8 |
| discs over the holes of the dials | 8 … 15 | 8 |
| lock marks | 16 … 19 | 4 |
| star caps | 32 + y · width + x, up to 175 | 144 |
| star masts | 176 + y · width + x, up to 319 | 144 |
| sky field; console; board, back and the board's rim | 320; 321; 322 | 3 |

47 at rest in the curriculum and 66 during a blend, over all settings a player can reach [M]; 311 under the rules
(arithmetic); the picker takes 4,096. A test proves that the blocks are disjoint for a 12 × 12 sky. A smaller id wins an
exact tie: a dial before its disc, a cap before its mast.

The element pickables carry the element ids of the input map instead: dials 0 … 7 and the sky, 8.

## State changes of the controller

| Input | Selection | Preview | Action |
|---|---|---|---|
| tap on a dial | that dial | stays when it is the same dial, else dropped | none |
| tap on a lock mark | the turn dial of its layer | dropped if on another dial | none |
| tap on the sky or a star | — | — | none; reads |
| tap on empty space | cleared | dropped | none |
| tap on board, console or from behind | — | — | none |
| double tap on empty space | cleared by its first tap | dropped | none; authored view |
| press held longer than 0.3 s | — | — | none |
| turn of a free dial by n places | that dial | play's value + n, wrapped; none at n = 0 | none |
| finger lifted, n ≠ 0 | — | dropped | one edit |
| finger lifted, n = 0 | — | none | none |
| second finger, system cancel, during a turn | — | dropped | none |
| drag from a locked dial or lock mark | — | — | none; cue and text once, camera |
| drag from a dial after the end, locked ones too | — | — | none; ended text once; the view stays until the finger is lifted |
| →, ←, element adjust after the end | the element's dial | none | none; ended text, also for a locked dial |
| any other drag, pinch | — | — | none; camera |
| dial button, Tab, ⇧Tab | that dial, locked too | dropped if on another dial | none |
| →, ←, element adjust | the element's dial | one place on from the shown value, wrapped; none at the play's value | none |
| the same on a locked dial | as above | none | none; cue and text |
| Return, "Set", with a preview | — | dropped | one edit |
| Return, "Set", without one | — | — | none; reads the dial |
| value button v | — | dropped | one edit, also for the value already set |
| S, ⇧S, sky element adjust | — | — | none; reads |
| Escape | cleared if there was neither preview nor turn | dropped | none |
| undo, redo, restart, check | — | dropped | one |
| 0, "Reset view" | — | — | none; authored view |
| any command while a finger turns a dial | as the command; Escape: — | the finger's preview dropped first; a key's preview that the turn replaced does not come back | as the command, counted from the play's value; Return: none |
| the rest of that touch, also a press on empty space | — | — | none; camera at most |
| scene or play of another level | cleared | dropped | none |
| accessibility action with an unknown id | — | — | none; a running touch goes on |

"—" is unchanged. From nothing, Tab selects dial 0 and ⇧Tab the last one. →, ←, Return and value commands without a
selection announce "Select a dial first".

## Pacing

| Quantity | Value |
|---|---|
| start of a change | first frame of a blend, or a cut, also of light alone |
| next start | not before `cutGap` frames after the last start and not before the end of a running blend |
| blend length N | `MoireLook.changeLength`, 18 … 60 by the look table, 22 … 27 in the curriculum |
| starts in 60 frames | at most 4 (0, 16, 32, 48); with the late swing of an earlier blend 5 swings, 2 flashes |
| at rest after the last wish | at most 2N, 54 in the curriculum; for cuts at most 15 frames |
| frame index | at most 60 a second, by the caller |

## Highlight per class

s is the strength, 0 … 1; colours are linear; the rule comes after the class cap.

| Class | Codes | Rule |
|---|---|---|
| raised and low sectors of the turn dial, its needle | 0 … 8 | c · (1 + s) |
| raised and low sectors of the shift dial, its glyph | 9 … 15 | c · (1 + s) |
| lock ball and cube | 16 | not lit |
| everything else | — | not lit |

## Life of one frame

1. The caller applies the actions of the last inputs to the play.
2. It takes `interaction.wantedPicture(play, increaseContrast:)`.
3. `pacer.paint(at: frame, wanted:, length: drawing.pacedLength)`; that is 0 under Reduce Motion and as long as
   `fallbackReason` is set. It is asked for on every frame.
4. `drawing.camera = interaction.camera`, then `drawing.show(paint)`.
5. The input view gets `drawing.drawnScene` and the play; the next touch-down picks on them.

At a change of level step 4 differs: when the answer is the cut to the new level, the caller makes that level's drawing
and hands everything over in the same frame. Until then the old drawing and values stay. The camera is not paced.

## Fixture `interaction-transcripts.json`

```json
{ "version": 1,
  "transcripts": [ { "id": "mo-001/one-place", "method": "touch", "level": "mo-001", "viewport": [390, 844],
      "steps": [ { "turn": ["dial-0", -1] } ],
      "actions": ["setRotation l0 4"], "edits": 1, "fingerprint": "RECORD" } ],
  "digest": "RECORD" }
```

- `method` is `touch`, `key`, `accessibility` or `mixed`; id and method together are unique. Buttons are `press` steps:
  `{ "press": "dial-0" }`, `{ "press": "value-4" }`. SC-005 asks for 20 button partners too; they are the `key` rows
  replayed with presses by the test, not stored a second time.
- A step names one input. `turn` takes a dial and a number of places; the test makes pointer events along the drawn
  ring of the shared projection, at most 10 points apart. Points are never stored as pixels. `orbit` takes points of
  travel from a named part. `cancel` and `second-finger` end a turn.
- An assistive step is `{ "access": ["dial-0", "decrement"] }`; "Reset view" is `{ "access": ["view", "reset"] }`.
- `{ "turn": ["dial-0", 1], "during": { "key": "right" } }` gives a command before the finger is lifted.
- **61 transcripts**: 20 touch, 20 key and 20 accessibility ones share their ids, so equality across methods is a
  comparison of rows; one `mixed` on mo-041 has four turns with a key, a button press, an assistive action and one for
  an unknown element.
- The five gestures: one place; four places on; out and back; second finger; orbit, then turn. Partners: ← or → and
  Return; four times → and Return; → then ←; → then Escape by key, increment then decrement by accessibility; "Reset
  view", then the turn's partner. "Return" is "Set" there.
- `actions` and `edits` are written by hand from the spec. `fingerprint` and `digest` are `RECORD` in the working tree
  and are pinned after two equal host runs. The committed starter file is `{ "version": 1, "transcripts": [] }`,
  without a `digest`.
- An unknown version, step or level, or a file without a transcript once it is filled, fails the test.

## Memory (bound, to be measured)

Two snapshot references, one pacer, one session, one orbit and at most 311 pickables, stars made anew at each touch-down
and dropped. Below 1 MB by estimate. The scene cache of the drawing does not grow.
