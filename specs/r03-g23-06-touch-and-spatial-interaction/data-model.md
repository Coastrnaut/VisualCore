# Data model: R03-G23-06

**Corrected at analyze, 2026-12-27**: A2, A11; the list stands at the end of [plan.md](plan.md).

Signatures are in [contracts/interaction.md](contracts/interaction.md). Nothing here is saved, and nothing here enters
the play's fingerprint.

## Entities

| Entity | Fields | Rules |
|---|---|---|
| `SphereView` (shared, new) | yaw, pitch, pitch range | finite; pitch inside the range; range inside ± `OrbitCamera.pitchLimit` |
| `BlendPacer` (shared, new) | two gaps, shown picture, running blend, start and gap of the last change | nothing is queued; a blend is never cut short by a wish; a frame difference that overflows ends the gap and a running blend |
| `AuroraGeodeControl` | light k, aim or move | k < number of lights; index 2k, plus 1 for move |
| `AuroraGeodeTouchPart` | light, fan or facet | facet by compass index, only one the level has |
| `AuroraGeodePickables` | lights, free rods, locked rods, lanes | made from one snapshot at each touch-down |
| `CarrySession` (shared) | pointers, carry with source and direction, suppressed | a command calls `forget()` |
| selection | a control or nil | locked lights too; shown by focus frame, words and halo |
| `AuroraGeodePreview` | control, direction | of the selection only; never on a locked light; never the aim in use |
| facet cursor | index of the facet read last | internal; never saved or put out |
| `AuroraGeodePicture` | level id, setting with preview, control, gain | everything play can change in the picture; gain 0 without a control |
| `AuroraGeodeHighlight` | control, gain | nil for gain 0 |
| `AuroraGeodeInteractionOutput` | actions (0 or 1), selection, pending, camera changed, feedback | values after the input |
| `AuroraGeodeRows` | control buttons, direction buttons | made from play, selection, preview and yaw |

A preview of a place outside or taken is a preview in words only; the wanted picture then shows the play's setting.

## Settings

| Setting | Range | Standard |
|---|---|---|
| `touchRadius` | 22 … 44 points | 22 |
| `moveFraction` | 0.25 … 1 lattice steps | 0.5 |
| `highlightGain` | 0 … 1 | 1.0 |
| `stepGap` | 36 … 90 frames | 36 |
| `cutGap` | 16 … 60 frames | 16 |

The first bad value in this order throws `AuroraGeodeInputError(name:value:)` with the reason code `r3-g23.input`. NaN
and infinity are bad values. Integers are reported as doubles.

## Ids

| Block | Ids | At most under the rules |
|---|---|---|
| elements and control buttons: 2 · light + (move ? 1 : 0) | 0 … 7 | 8 |
| element "Crystal" | 8 | 1 |
| light handles (own list) | 0 … 3 | 4 |
| rods: 16 + 3 · light + band | 16 … 27 | 12 |
| lanes: 32 + 3 · facet + band | 32 … 55 | 24 |
| direction buttons: compass index | 0 … 7 | 8 |

## State changes of the controller

| Input | Selection | Preview | Action |
|---|---|---|---|
| tap on a light / its fan | its "move" / its "aim" | stays when it is the same control, else dropped | none |
| tap on a facet | — | — | none; reads |
| tap on empty space; `clear` without a preview and without a pull or swing to end | cleared | dropped | none |
| drag from a free light / its fan | its "move" / its "aim" | follows the finger, replaces one set by keys | one on lifting, none at the first value |
| drag from a locked light or its fan | — | — | none; cue and text once, then the camera |
| drag from elsewhere, pinch | — | — | none; camera |
| second finger, system cancel, resize during a drag | — | the finger's is dropped; one by keys that it had replaced does not come back | none |
| `select`, `nextControl`, `previousControl` | that control | dropped if on another control | none |
| `moveCandidate`, free light, open play | — | next candidate in the row's order, from the preview or the value in use; none at the aim in use | none |
| `moveCandidate`, locked light or after the end | — | — | none; cue and text |
| `moveCandidate`, `setCandidate`, `setDirection` without a selection | — | — | none; "Select a light first" |
| drag from any light or fan after the end | — | — | none; the text of `levelEnded` once |
| `setCandidate` | — | dropped | the previewed edit; none without one, and the control is read |
| `setDirection` | — | dropped | one edit |
| `nextFacet`, `previousFacet` | — | — | none; reads |
| `clear` with a preview, or when it ended a pull or a swing | — | dropped | none |
| undo, redo, restart, check | — | dropped | that one |
| `resetView`, double tap on empty space | — | — | none; camera |
| play or scene of another level | cleared | dropped | none |
| refused action | — | dropped | none again |

**Any command during a touch**: first the preview held by the finger goes and the touch falls silent until every finger
is lifted; then the row of the command applies. A silent touch also clears nothing when it is lifted from empty space; a
camera drag that runs goes on. A preview set by keys is touched only by the command's own row. An unknown element id is
answered before that, with no change at all.

## The picture's line

`wantedPicture` → `BlendPacer.paint` with `AuroraGeodePicture.next` → `show`. Two gaps count from the last start: 36
frames after a step, 16 after a cut. A step takes 22 … 27 frames, or 0 under Reduce Motion, in the fallback and while
the
camera is nearer than the level camera of the window, also after the window was turned.

| Longest wait until rest, from the last change of the wish | Frames |
|---|---|
| light, gain, level, or several lights | 36 |
| one light's setting | 63 |
| one light's setting and another control lit | 79 |

## Fixture

`SceneTests/Fixtures/interaction-transcripts.json`: sorted keys, UTF-8, LF. One object per case.

| Field | Content |
|---|---|
| `id`, `level` | name of the case, level id |
| `viewport` | width and height in points |
| `method` | "touch", "row", "key" or "access" |
| `events` | touch: phase, pointer, x, y, time; else the commands or element actions in order |
| `during` | commands given while a finger is down, with the event index; else empty |
| `actions` | expected action list in the Core's text form |
| `fingerprint`, `replayDigest` | expected after the last event |

20 transcripts by touch and 20 each by row, key and access (SC-001, SC-005), one mixed on ag-041: 81 cases. The three
host cases of SC-001 on commands during a touch and the 13 refusals stand in the test, not in the file.

Coordinates are computed once from the level camera, rounded to 0.25 points and stored; the test never derives them from
the code it tests. Two runs print the digest of the file's results, the third asserts the pin.
