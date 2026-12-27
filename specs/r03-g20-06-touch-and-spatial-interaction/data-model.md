# Data model: R03-G20-06

Signatures are in [contracts/interaction.md](contracts/interaction.md). Nothing here is saved, and nothing here enters
the play's fingerprint. [M] marks a figure of a Python model (a prediction).

## Entities

| Entity | Fields | Rules |
|---|---|---|
| `LabyrinthControl` | slot (k, s), gate k, echo (body, t), rail, traveler, sentinel j | k < gates, s < L, 0 ≤ t ≤ H; body 0 is the traveler, 1 + j is sentinel j |
| `LabyrinthPick` | control, blocker, none | one per touch-down |
| `LabyrinthSelection` | gate k, slot s | nil or valid for the level; locked gates too |
| wanted tick | integer | 0 … H always; starts at `focusTick`; kept after a toggle |
| `TickScrub`, `TickScrubSession` (shared) | start, last, steps | exists only during a scrub; discarded → wanted tick = start; ends when no pointer is down, also at 0 steps |
| `ScrubTurn` | pivot or nil | set by a touch-down on an echo or the rail; nil whenever no pointer is down |
| `LabyrinthDrawnScene` | lower snapshot, upper snapshot or nil | what the picture is made of; one level |
| `LabyrinthInputState` | play, drawn present | handed over with each input |
| `LabyrinthStepLength` | frames | 0, or at least the level's own length; anything else cannot be made |
| `LabyrinthPictureContent` | level id, patterns, selection, gain, step length | everything of the picture but the tick; the gain is 0 with nothing selected |
| `LabyrinthPicturePacer` | one shared `TickPacer` | nothing is queued; lives as long as the screen |
| `LabyrinthInteractionOutput` | actions (0 or 1), selection, pending, wanted tick, camera changed, feedback | from every entry point |

## Settings

| Setting | Range | Standard | Checked by |
|---|---|---|---|
| `stepTravel` | 8 … 64 points | 24 | shared settings (L3) |
| `touchRadius` | 22 … 44 points | 22 | shared settings (L3) |
| `highlightGain` | 0 … 1 | 0.16 [M], to be measured | shared settings (L3) |
| `contrastGain` | `highlightGain` … 1 | 0.8 [M], to be measured | this game |
| `turnRest` | 6 … 60 frames | 16 [M], to be confirmed | this game, and `TickPacer.init?` |
| `cutGap` | 10 … 60 frames | 16 [M], to be confirmed | this game, and `TickPacer.init?` |

The first bad value in this order throws `setting(name:value:)` with the reason code `r3-g20.input`. NaN and infinity
are bad values. Integers are reported as doubles. `stepLength` is no setting: it belongs to a level and is checked by
`LabyrinthStepLength` with the same error.

## Pick ids

| Block | Id | Pickables, curriculum | Pickables, rules |
|---|---|---|---|
| dial k: slot s, hub | `dialBase` + 16 k + s, + L | 24 | 54 |
| door frame k | `frameBase` + k | 4 | 6 |
| pane k, when drawn | `paneBase` + k | 4 | 6 |
| echo field of a body | `echoBase` + body | 4 | 4 |
| traveler, rail | `travelerID`, `railID` | 2 | 2 |
| sentinel j with its tag | `sentinelBase` + j | 3 | 3 |
| blocker (another level's scene, a part without a name) | `blockerID` | — | — |
| **together, at most** | | **41** (five level starts, tl-099 among them, and the target of tl-098, all panes drawn) [M] | **75** [M] |

- **One echo field per body, not one pickable per echo** (research D8). The tick comes from the height of the hit:
  `LabyrinthPartCodes.echoTick(y:)`, exact while an echo reaches less than half a pitch (0.125) from its centre; the
  largest reaches 0.10. The spec's 157 and 549 count each echo by itself; the outcome of a pick is the same.
- The accessibility frames use other ids, those of the elements: gate k is k, Time is 16. The rail is code 0 of the
  cursor part; the pointer spheres are no pickables.
- The bases are constants of the file and a test proves that the blocks are disjoint. The picker takes 4,096.

## State changes of the controller

| Input | Selection | Wanted tick | Action |
|---|---|---|---|
| tap slot (k, s) | (k, s) | — | none |
| tap hub, frame or pane of k | k with its chosen slot, else slot 0 | — | none |
| tap echo (body, t) | — | t | none |
| tap traveler, sentinel, rail | — | — | none; reading |
| tap empty | cleared | — | none |
| press held over 0.3 s without moving | — | — | none |
| double tap empty | cleared by its first tap | — | none; authored view |
| `resetView` | — | — | none; authored view |
| scrub by n steps (up is +) | — | clamp(start + n, 0, H) | none |
| scrub discarded | — | start | none |
| scrub let go at 0 steps | — | — | none; nothing announced |
| drag elsewhere, pinch | — | — | none; camera |
| second finger during a scrub | — | start | none; the pinch moves the camera |
| strip press s, Return, element action | (k, s) | — | one toggle; none with nothing selected, or if locked while play is open |
| `moveSlot(±1)` | slot wraps in 0 … L − 1 | — | none |
| `nextGate`, `previousGate` | wraps; from nothing: first or last | — | none |
| `moveTick(±1)`, `firstTick`, `lastTick` | — | clamped | none |
| undo, redo, restart, check | — | — | one |
| accepted Check with a contact | — | tick of the contact | — |
| another level: a new controller | none | `focusTick` of its play | none |
| input with a snapshot or play of another level | cleared | —; a scrub: its start | none; every part only blocks |
| accessibility action with an unknown id | — | — | none; a touch in progress goes on |
| any command while a pointer is down | as the command | back to the scrub's start, then as the command | as the command |
| the rest of that touch | — | — | none; camera at most |
| activate on a gate's element | as a tap on hub k | — | none |
| activate on the Time element | — | — | none; reading again |

"—" is unchanged. The commands above are: keys, strip presses and accessibility actions.

## Life of one frame

1. The caller applies the actions of the last inputs to the play.
2. It forms `TickState(content: LabyrinthPictureContent(…), tick: wantedTick)`.
3. `pacer.picture(at: frame, wanted:, reduceMotion:)`, with true under Reduce Motion, while the drawing is flat and
   while `interaction.allowsSteps` is false (corrected at implement, 2026-12-27).
4. `drawing.camera = interaction.camera`; `drawing.show(answer)`. The camera is not paced.
5. The drawing publishes `drawnScene` and `drawnPresent`; the input view gets both with `update(…)`. The next touch-down
   picks on them.

The first answer is a cut: the first state is drawn at once and starts the count. At a change of level step 4 differs:
when the answer is the cut to the new level, the caller makes that level's drawing and hands level, scene, present and
play over in the same frame. While the answer is `hold` or a step, the old drawing and the old values stay. The wanted
state is that of the new play from the start: its level id, no selection, its `focusTick`.

## Fixture `interaction-transcripts.json`

```json
{ "version": 1,
  "transcripts": [ { "id": "tl-001/scrub-and-toggle", "method": "touch", "level": "tl-001", "viewport": [390, 844],
      "steps": [ { "tap": "gate-0" }, { "press": 1 }, { "drag": ["echo-0-4", 0, -48] }, { "key": "return" } ],
      "actions": ["toggle g0 1", "toggle g0 1"], "ticks": [4, 4, 6, 6], "fingerprint": "RECORD" } ],
  "digest": "RECORD" }
```

- The example starts at tick 4, the `focusTick` of tl-001's start; its horizon is 6; 48 points up are 2 ticks. `press` 1
  toggles slot 1 and chooses it, so Return toggles slot 1 again. Two edits of a budget of 6. `ticks` holds the wanted
  tick after each step.
- A step names one input; `drag` takes a part and points of travel, `cancel` and `second-finger` end it. Part names are
  turned into screen points by the test through the shared projection, never stored as pixels. When a part's centre is
  covered, the test takes the centre of its nearest uncovered triangle, and the step says so.
- An assistive step is `{ "access": ["gate-0", "increment"] }` or `["time", …]`: the element and the name of its action.
  "Reset view" is no element's action: `["view", "reset"]` is `accessibility(.resetView, control: -1, …)`, the
  container.
- 20 touch, 20 key and 20 accessibility transcripts share ids and differ in `method` ("touch", "key", "access"), so
  equality across methods is a comparison of rows. The 61st is "tl-041/command-during-scrub" (SC-001). The case with the
  unknown id and the 11 refusals of SC-005 are test cases, not fixture rows.
- `actions` and `ticks` are written by hand from the spec. `fingerprint` and `digest` start as `RECORD` in the working
  tree and are pinned after two equal host runs. The committed starter file is `{ "version": 1, "transcripts": [] }`,
  without a `digest`.
- Each transcript names its level, window and, when it is not the authored view, its camera. A `drag` with a `during`
  list gives those inputs before the finger is lifted; it proves that a command ends the drag. An unknown version, step
  or level fails the test.

## Memory (arithmetic from the scene model's counts, to be measured)

| What | Curriculum, largest | Rules, all at their largest |
|---|---|---|
| pickables: index lists of dials and doors, copies of moved bodies, panes and the rail | 0.36 MB (tl-099) | 0.53 MB |
| the same with one compact copy per echo (rejected) | 0.68 MB (tl-098) | **2.77 MB** |

The echo fields share the vertex arrays of the drawn snapshot. The rest (one session, one orbit, one pacer with two
states of at most 6 × 8 integers) is a few kilobytes. **Under 1 MB in both columns**; the upper snapshot of a step is
the drawing's own and is not counted here.
