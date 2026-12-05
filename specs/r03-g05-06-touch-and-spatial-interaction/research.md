# Research: R03-G05-06 — Color Alchemy Spires touch and spatial interaction

Every decision is a proposal until source and tests prove it.

## D1 — The carry flow as a sibling of the twist flow

- **Decision:** `CarryGesture<Source, Target>` in VisualCoreScenes. Every pointer event goes to one `GestureArbiter`
  over `GestureDeclaration.sceneDefaults` (pinch 4, double tap 3, tap 2, drag 1). The first `began` while no pointer
  is down asks the game once for a `CarryTarget<Source>`; while a drag carries, every `moved` asks the game for the
  drop target under the finger (`(Vec2) -> Target?`), and `.hover(target)` is reported when it differs from the last
  one (at carry start too). Release reports `.drop(source, target)` when the last hover is not nil, else
  `.cancelCarry`. A second pointer, a cancelled pointer or `cancel()` reports `.cancelCarry` when carrying, and the
  pinch takes the camera. A carry, a pinch, a blocked drag and an explanation stay inert until every pointer lifts.
  Taps: `.source`, `.blockedSource` and `.selectable` select; `.blocker` does nothing; `.empty` clears the selection;
  a double tap on `.empty` resets the view.
- **Rationale:** the drop target is the one thing the twist flow cannot express (it ends with a count, not a target).
  A sibling keeps `TwistControlGesture` and its four consumers byte-identical.
- **Alternatives:** a drop mode inside `TwistControlGesture` (a shared change without a failing test or ADR);
  generalising both into one flow with a strategy (larger change to four shipped consumers for no gain now); a
  game-local machine (owner's reuse ruling).

## D2 — Picking

- **Decision:** pickables from the snapshot's parts: every plinth, rock and fixed part as `.cell(index)`, every beam
  part as `.beam(index)` and the tray part as `.tray` (ids: cell c → c, beam b → 100 + b, tray → 200). The shared
  `ScenePicker` returns the nearest hit in depth; with no surface hit, `nearestProjectedMesh` within the touch radius
  (22 points) over plinths, the tray and beams. A tray hit is split into slots by world x (plan §Numeric stability).
  The source target of a touch-down: tray slot k with discs left → `.source(.tray(k))`; empty slot →
  `.blockedSource(.tray(k))`; plinth with discs → `.source(.plinth(c))`; empty plinth → `.selectable(.cell(c))`; fixed
  spire → `.blockedSource(.cell(c))`; rock → `.selectable(.cell(c))`; beam → `.selectable(.beam(b))`; nothing →
  `.empty`. The drop target at a carrying point: for a tray source, any cell (`.cell(c)`), nil over the tray, a beam or
  nothing; for a plinth source, `.tray` over the tray, nil otherwise.
- **Rationale:** the rules refuse rocks, fixed spires and full stacks themselves (FR-009), so a drop on any cell is
  sent; the beam is a pick of its own so it shields the plinths behind it (counterexample 1).
- **Alternatives:** dropping on the nearest cell centre in the screen (counterexample 1); per-slot tray parts
  (changes the R03-G05-04 digests).

## D3 — Tap-to-place and tap-to-lift

- **Decision:** a tap on a tray slot with discs left arms its kind, except that with plinth c selected whose top disc
  is of kind k, a tap on slot k sends `.lift(cell: c)`; a tap on an armed slot disarms it. A tap on a cell with a kind
  armed sends `.place(cell: c, kind: armed)` (any cell: the rules refuse rocks and fixed spires); with nothing armed it
  selects the cell. The armed kind stays armed until its tray count reaches 0 (after the place is accepted), the player
  taps it again, presses Escape or taps empty space.
- **Rationale:** a precise path that needs no drag; arming persists so a run of places costs one tap each.
- **Alternatives:** a second tap on a selected plinth lifts (collides with the double tap); a long-press menu (not in
  the shared declarations).

## D4 — Preview

- **Decision:** `previewStacks(state)` is `ColorAlchemySpiresField.apply(move, to: state.stacks, in: level)` of the
  drop under the finger (`place(cell:kind:)` for a tray carry over a cell, `lift(cell:)` for a plinth carry over the
  tray), or nil. The caller hands `previewStacks ?? state.stacks` to the drawing's `update(stacks:)`; the cache rebuilds
  only the changed plinth part and the tray part, and the beam hues come with the snapshot. A preview never reaches the
  play.
- **Rationale:** the picture of the preview is the picture the move will give, by construction.
- **Alternatives:** a disc at the finger; a ghost overlay (clarification 2).

## D5 — Highlight

- **Decision:** two uniforms per part draw: `u_highlight` (the strength, `SelectionHighlight.strength(gain)` for the
  highlighted part, 0 otherwise) and `u_highlightCode` (−1 for the whole part, k + 1 for the tray's armed slot).
  `SpireShading.color(…, highlight:)` adds strength · role colour before the cap and raises the cap of stone, glass, tip
  and rock to `SelectionHighlight.cap` 0.40; the tube, emitter and receiver of a highlighted beam add strength · its
  hue colour (held: uncapped as before; unheld: the dim cap raised to 0.40). Strength 0 takes exactly the R03-G05-05
  path. Implementation (2026-12-05): the uniforms and the branch live in highlight variants of the three part programs
  (`#define CAS_HIGHLIGHT`, classes 4 … 6) that only the highlighted parts use, because the branch inside the shared
  programs changed one R03-G05-05 still's bytes.
- **Rationale:** the same rule as Harmonic Archipelago's selection (R03-G04-06 D5), with the shared cap.
- **Alternatives:** an outline pass (a second program and depth handling); a per-slot tray part (digests).

## D6 — Keyboard

- **Decision:** `SpireKeyCommand`: `.move(dx, dy)` (arrows), `.nextPlinth`, `.previousPlinth` (Tab, ⇧Tab), `.nextBeam`,
  `.previousBeam` (B, ⇧B), `.arm(kind)` (digits 1 … 6), `.place` (Return), `.lift` (Delete), `.clear` (Escape),
  `.undo` (⌘Z), `.redo` (⇧⌘Z), `.restart` (⌘R), `.check` (Space), `.resetView` (0): 14 kinds in 22 bindings. An
  arrow with no cell selected selects cell 0; a digit above K is ignored; Return with nothing armed or nothing
  selected does nothing; Delete with no plinth selected does nothing.
- **Rationale:** the grid is the game's space; arrows move over it, Tab cycles only the buildable cells.
- **Alternatives:** digits placing at once (two meanings of a key); Tab over every cell (rocks have nothing to do).

## D7 — Accessibility

- **Decision:** controls from `ColorAlchemySpiresInputMap.controls(level:state:armed:)`: per cell an element (id c),
  adjustable for a plinth (increment and decrement cycle the kind to place over the kinds with discs left, starting at
  the armed kind or the first; activate places it), static for rocks and fixed spires; per tray kind an element
  (id 300 + k, activate arms it); per beam a static element (id 100 + b). Custom actions: "Lift top disc" on plinths
  with discs; Undo, Redo, Restart and Check on every element; "Reset view" on the container while the orbit is moved.
  A tray kind's element is framed by its slot's projected box (slot centre ± 0.36 in x and z, y 0 … 0.11 + 0.07 ·
  (count − 1)); the others by their part bounds.
- **Rationale:** every action has a non-touch path through the same controller command, so parity is by construction.
- **Alternatives:** one element per disc (up to 108 elements; nothing to do with a buried disc).

## D8 — Lift of the selection and input-setting pieces

- **Decision:** `SelectionHighlight<Key: Equatable & Sendable>` in VisualCoreScenes: `strength(_ gain:) -> Double`
  (0 for non-finite or ≤ 0, else min(gain, 1)), `cap = 0.40`, and a value holding the selected key and its strength
  with `set(_ key: Key?, gain:)` and `strength(for key: Key) -> Double`. `SceneInputRanges`: `stepTravel` 8 … 64,
  `touchRadius` 22 … 44, `highlightGain` 0 … 1 and `check(_ value:, in range:) -> Bool` (finite and inside). Prism
  Symphony, Ripple Clockwork and Harmonic Archipelago forward their `setHighlight`/`setSelection` clamps, their range
  constants and checks, and Archipelago its `selectionCap`; Harmonic Helix forwards its step travel and touch radius
  ranges (its rim setting keeps its own range).
- **Rationale:** four copies of the same three rules exist; the fifth game would copy them again.
- **Alternatives:** leave the copies (owner's reuse ruling); lift into VisualCoreRendering (the rules are pure).

## D9 — Lift of the input-view plumbing

- **Decision:** `SceneInputHost` (VisualCoreUI, `@MainActor final class`), owned by an input view: `events(for:phase:
  in:)` turns `UITouch`es into `PointerEvent`s with `ScenePointerIDs` and `UITouch.timestamp`;
  `start(onFocus:onResign:)` and `stop()` own the accessibility-focus and resign-active observers;
  `refresh(model:showsResetView:in:perform:)` applies a `[SceneElement]` model to the view (in-place update when ids,
  kinds and actions are unchanged, otherwise new elements and a layout-changed post) and returns the visible ids. Each
  game's view keeps its command dispatch, titles, element model and outputs.
- **Rationale:** about half of each of the four input views (230 of 470 lines) is this plumbing, identical up to
  names.
- **Alternatives:** a base class each view subclasses (couples the views' lifecycles to a superclass); leave the
  copies (owner's reuse ruling).

## D10 — Fixture format

- **Decision:** `Fixtures/interaction-transcripts.json`, schema 1, sorted keys: per transcript a level id, a viewport,
  a list of steps (`pointer` {id, phase, x, y, t}, `key` {command}, `accessibility` {id, action}, `time` {t},
  `tick` {n}) and the expected action control ids and final fingerprint. Pointer coordinates are computed by the test
  from projected part centres where the fixture names a part (`"at": "cell 7"`, `"at": "slot 2"`), so a framing change
  does not break them.
- **Rationale:** as the earlier games' fixtures.

## D11 — Texts

- **Decision:** a fixed English table in `ColorAlchemySpiresInputMap`: cell labels "Plinth row r column c", "Rock row
  r column c", "Fixed spire row r column c"; stack values "kind a, kind b" bottom to top or "empty", then "n free", then
  "clashes with row r column c at level h" per conflict; tray "Kind k, s sides, turns hue by t", "n left", "armed";
  beam "Beam b, row r west to east, level h" or "…, column c north to south, …" with value "arrives hue a, needs hue t,
  holds" or "…, differs"; refusals from `SceneAnnouncements` where they exist (no moves, nothing to undo or redo,
  solved, out of moves) and "That plinth is full", "Rocks hold no discs", "Fixed spires cannot change", "Kind k: none
  left", "That plinth is empty" otherwise; `staleTick` silent; `unknownControl` and `unknownKind` "That move is not
  possible".
- **Implementation (2026-12-05):** while a kind is armed, a plinth's value ends with "; to place: kind k" so VoiceOver
  hears the kind its adjust chose before activating; value groups are joined by "; ".
- **Rationale:** colour-free, numbered from 1, shared phrases reused.
