# Data model: R03-G05-06 — Color Alchemy Spires interaction

All values are pure Swift, deterministic and never persisted. Ranges are inclusive.

## Shared (VisualCore)

### CarryTarget<Source> (VisualCoreScenes)

`.source(Source)` (a tap selects, a drag carries), `.blockedSource(Source)` (a tap selects, a drag reports `.blocked`
once and orbits), `.selectable(Source)` (a tap selects, a drag orbits), `.blocker` (a tap does nothing, a drag
orbits), `.empty` (a tap clears the selection, a drag orbits, a double tap resets the view).

### CarryGestureEvent<Source, Target>

`select(Source)`, `hover(Target?)`, `drop(Source, Target)`, `blocked(Source)`, `cancelCarry`, `clearSelection`,
`explain`. At most one `drop` per touch; `hover` only while carrying and only on change.

### CarryGesture<Source, Target>

| Field | Type | Rule |
|---|---|---|
| orbit | BoundedOrbit | the shared camera; moved by drags that do not carry, pinch and reset |
| phase | idle, carrying(source, hover), inert | inert until every pointer lifts after a carry, pinch, block or explain |

`handle(_:viewport:target:dropTarget:ended:) -> CarryGestureOutput`, `time(now:)`, `cancel()`, `resetView()`,
`makeInert()`; output `events` and `cameraChanged`.

### SelectionHighlight<Key>

| Field | Type | Range |
|---|---|---|
| key | Key? | nil: nothing highlighted |
| strength | Double | 0 … 1; `strength(gain)` = 0 for non-finite or ≤ 0, else min(gain, 1) |
| cap (static) | Double | 0.40 |

### SceneInputRanges

`stepTravel` 8 … 64 points, `touchRadius` 22 … 44 points, `highlightGain` 0 … 1; `check(value, in:)` true when finite
and inside.

### SceneInputHost (VisualCoreUI, iOS)

Owns the `ScenePointerIDs`, the focus and resign observer tokens and the last applied element model; no game state.

## Color Alchemy Spires

### SpireSource / SpireDrop / SpirePick

| Type | Cases |
|---|---|
| SpireSource (gesture `Source`) | `.tray(kind)`, `.plinth(cell)`, `.cell(cell)`, `.beam(beam)` |
| SpireDrop (gesture `Target`) | `.cell(cell)`, `.tray` |
| SpirePick | `.cell(cell)`, `.slot(kind)`, `.beam(beam)`, `.none` |

Pickable ids: cell c → c (0 … 35), beam b → 100 + b (0 … 11), tray → 200. Accessibility ids: cells c, beams 100 + b,
tray kinds 300 + k.

### SpireInputSettings

| Field | Type | Range | Default |
|---|---|---|---|
| touchRadius | Double (points) | 22 … 44 | 22 |
| highlightGain | Double | 0 … 1 | 0.5 |

Checked in that order; refusal `SpireInputError.setting(name:value:)`, reason code "r3-g05.input".

### SpireSelection

`.cell(Int)`, `.beam(Int)`; nil for none.

### ColorAlchemySpiresInteraction (state)

| Field | Type | Rule |
|---|---|---|
| level | ColorAlchemySpiresLevel | fixed |
| settings | SpireInputSettings | fixed |
| snapshot | SpireSceneSnapshot | the touch-down snapshot of the gesture in progress |
| gesture | CarryGesture<SpireSource, SpireDrop> | the flow |
| framing aspect | Double | the view's aspect (`init(…, aspect:)`, `reframe(viewport:)`); the reset view is aspect-framed |
| selection | SpireSelection? | cell or beam |
| armed | Int? | a tray kind with discs left |
| carry | SpireCarry? (`source: SpireSource`, `hover: SpireDrop?`) | while carrying |

### SpireInteractionOutput

| Field | Type |
|---|---|
| actions | [ColorAlchemySpiresAction] (0 or 1) |
| selection | SpireSelection? |
| armed | Int? |
| carry | SpireCarry? |
| cameraChanged | Bool |
| feedback | [SpireFeedback] (`.cue(SpireCue, cell: Int?, kind: Int?)`, `.announce(String)`) |

### SpireKeyCommand

14 kinds, 22 bindings (research D6): move ×4, next/previous plinth, next/previous beam, arm 1 … 6, place, lift,
clear, undo, redo, restart, check, reset view. `.arm(d)` carries the digit d (1 … 6); the kind armed is d − 1, and a
digit above K does nothing. A kind armed while it has none left stays armed, so Return reaches the rules and is
refused `trayEmpty`; the armed kind is cleared when its tray count falls to 0 after an accepted place.

### Accessibility elements

Per cell (id c): plinth adjustable (kind choice, activate places), rock and fixed static. Per tray kind (id 300 + k):
button (activate arms). Per beam (id 100 + b): static. Texts research D11.

### SpireShading highlight

| Input | Range | Rule |
|---|---|---|
| highlight | 0 … 1 | strength; 0 is the R03-G05-05 path, bit-equal |
| highlightCode | −1, 1 … 6 | −1 whole part; k + 1 only glass of tray kind k |

## State transitions

- Idle → (touch-down on a source, drag past 10 points) → carrying (hover updates; preview stacks follow) → release →
  drop (one action) or cancel (none) → idle when every pointer lifts.
- Idle → tap: arm, disarm, place, lift, select or clear (research D3).
- Accepted place of the armed kind's last disc → disarmed.
- New level snapshot → selection, armed kind and carry cleared.
