# Research: R03-G06-06 — Gradient Locksmith touch and spatial interaction

Phase 0 of [plan.md](plan.md). The spec's clarifications left no NEEDS CLARIFICATION; each decision below records the
choice, why, and what was rejected. Source signatures were read on 2026-12-05.

## D1 — The twist flow, unchanged

- **Decision:** the controller drives `TwistControlGesture<LockControl>` (VisualCoreScenes) unchanged. A wheel is the
  control: a free wheel `.control(w, twist:, limit: 1)`, a fixed or geared wheel `.control(w, twist: nil, limit: 0)`
  (tap selects; drag `.blocked` once, then orbits), a pin `.selectable(pin)`, a belt `.selectable(wheel)`, the hub
  `.blocker`, nothing `.empty`.
- **Rationale:** the move is a stepped twist about the lock axis — exactly what the flow models. The clamp ±1 gives at
  most one turn per gesture (counterexample 3), and `.blocked` gives the fixed and geared answers without an action.
- **Alternatives:** the carry flow (`CarryGesture`: no drop target exists in this game); a game-local machine (the
  reuse ruling).

## D2 — Picking

- **Decision:** `GradientLocksmithPicking.pickables(_:)` makes one `Pickable` per part of the snapshot, all
  `PickShape.mesh` of the part's world mesh: wheels id w, belts id 100 + w, the pins part id 200, the hub id 300
  (backdrop excluded). `pick(at:viewport:camera:pickables:level:touchRadius:)` runs the shared `ScenePicker` (nearest
  hit in depth, the shared mesh fallback within the touch radius) and splits a pins hit into the pin whose peg centre
  (seam radius `GradientLocksmithSceneCompiler.seamRadius(seam)`, spoke angle, y at the peg's mid height) is nearest
  in world distance to the hit point, ties to the lower index. Accessibility frames use `elementPickables(_:level:)`:
  one peg sphere per pin at id 1000 + p (`PickShape.sphere` of the peg's centre and radius), the wheels as above.
- **Rationale:** exact mesh hits in depth (counterexample 1); the merged pins part keeps the R03-G06-04 digests.
- **Alternatives:** per-pin parts (digest change); screen-space nearest centre (counterexample 1).

## D3 — Twist ring, centre and sense

- **Decision:** the ring of free wheel w is centred at (0, h, 0) with h = `GradientLocksmithSceneCompiler.height(.free)`
  (0.18, the wheel's top), axis (0, −1, 0), radius a_w + 0.25 (the wheel's mid radius); it is formed by the lifted
  `RingTwist(centre:axis:radius:camera:viewport:minimumExtent:)` (D8, L1), then `usable(at:touchRadius:)`: a finger
  down within the touch radius of the projected lock centre passes `twist: nil` (screen +x travel), as the other twist
  games.
- **Rationale:** +1 moves sector j to spoke j + r + 1, clockwise from above (R03-G06-04 spoke angles), and `RingTwist`
  counts positive for an anticlockwise finger about its axis, so the axis −y makes a clockwise sweep +1. A test sweeps a
  quarter circle clockwise in the authored view and expects +1.
- **Alternatives:** axis +y with a negated count (a sign flip outside the shared piece); the outer radius (the travel
  per step would vary with the finger's radius more than needed).

## D4 — Pending count to action

- **Decision:** a commit `(w, k)` with k = ±1 becomes `SteppedCommit.resolve(current: r_w, count: k, places: S)` =
  `.step(k)` → `.turn(wheel: w, direction: k, control: GradientLocksmithAction.controlID(wheel: w), tick:)`. `.set`
  cannot occur (limit 1); if it ever did, the controller sends nothing (fail closed, covered by a test with a forged
  flow output).
- **Rationale:** the shared mapping, one move per gesture.
- **Alternatives:** building the action directly (a second mapping beside the shared one).

## D5 — Preview

- **Decision:** `previewOffsets(_ state:)` is `GradientLocksmithLock.turned(level, offsets: state.offsets, wheel: w,
  by: k)` for a pending (w, k ≠ 0), nil otherwise. The caller hands it to
  `GradientLocksmithLitDrawing.update(offsets:)`, which codes only the wheels whose mesh moved through
  `LockSceneCache` and re-derives `LockPinUniforms`; when the pending count returns to 0 or the gesture ends, the
  caller hands the state's offsets back.
- **Rationale:** the compiler's own parts and the rules' own truth; ≤ 5 wheel parts rebuilt per change.
- **Alternatives:** a model-matrix rotation of the wheel (the pins and geared wheels would not follow; identity-model
  drawing); a ghost overlay.

## D6 — Highlight

- **Decision:** `LockShading` gains a highlight term per class: strength s = `SelectionHighlight.strength(gain)` adds s
  · role (wheel: the wheel's glass tint at the pixel's spoke hue and the metal for handle and teeth; pins: the hue
  colour of a ring or dim peg and the silver of a stem — implement round 1, so the pin keeps its role hue (SC-007);
  belt: amber; hub: silver closed, warm open) before the cap, and the class cap rises to
  `SelectionHighlight.raisedCap(_:)` (max(cap, 0.40)). The GLSL twin lives only in highlight variants of the wheel, pins
  and belt programs (`#define LOCK_HIGHLIGHT`; classes 5, 6, 7), so the five R03-G06-05 programs' preprocessed sources
  are unchanged (the lesson of R03-G05-06 analysis A6). The pins variant highlights only fragments whose pin code equals
  `u_highlightCode` (p + 1). The uniforms, their writer and the coverage rule come from the lifted shared pieces (D8).
- **Rationale:** byte-identical unselected stills; one uniform pair per draw; per-pin highlight without new parts.
- **Alternatives:** the branch inside the base programs (changed a still in R03-G05-06); an outline pass.

## D7 — Keyboard and accessibility

- **Decision:** `LockKeyCommand` closed set: `.selectOutward`, `.selectInward` (↑ ↓), `.nextFree`, `.previousFree` (Tab,
  ⇧Tab), `.nextPin`, `.previousPin` (P, ⇧P), `.turn(±1)` (→ ←), `.clearSelection` (Escape), `.undo` (⌘Z), `.redo`
  (⇧⌘Z), `.restart` (⌘R), `.check` (Space), `.resetView` (0). Bindings through `SceneKeyBinding`. Accessibility: one
  `ObjectControl` per wheel (id w; adjustable for every wheel so a fixed or geared wheel can answer), one per pin (id
  1000 + p, static), the shared Reset view; custom actions Undo, Redo, Restart, Check. Increment and decrement go
  through the same path as `.turn`.
- **Rationale:** one command path for keyboard and VoiceOver (parity, SC-004).
- **Alternatives:** wheels adjustable only when free (a fixed wheel would then not explain itself to VoiceOver).

## D8 — Lifts into VisualCore (round-three copy check)

The copy check (2026-12-05, a read-only audit of Prism Symphony, Ripple Clockwork, Harmonic Archipelago, Harmonic
Helix and Color Alchemy Spires: interaction, input map, picking, input view, shaders and lit drawing) found these
bodies Gradient Locksmith would copy. Each is lifted first and adopted by every earlier copy whose logic is equal,
with every pinned digest, still and test unchanged (contract names in brackets):

| Lift | Copies (game file) | Adopters | Shared API |
|---|---|---|---|
| L1 ring twist from a camera, near-centre rule | Prism, Ripple, Archipelago `*Picking.twist`; the `touchTarget` near-centre line of the three interactions | Prism, Ripple, Archipelago | `RingTwist.init?(centre:axis:radius:camera:viewport:minimumExtent:)`, `usable(at:touchRadius:)` |
| L2 wrapped place | Prism (interaction and input map), Archipelago input map, Ripple, Helix | all five where the formula is literal | `SteppedCommit.wrap(_:places:)` |
| L3 selection cycling | Prism, Archipelago, Ripple (list); Prism, Archipelago, Helix, Spires (range) | the listed copies | `SceneSelectionCycle.next(in:current:forward:)`, `.next(count:current:forward:)` |
| L4 level-ended text | all five input maps | all five | `SceneAnnouncements.levelEnded(failed:)` |
| L5 settings check | Prism, Ripple, Archipelago, Spires settings inits | Prism, Ripple, Spires (per-field order; Archipelago checks all fields finite first and keeps its body) | `SceneInputRanges.firstRefusal(_:)` |
| L6 touch pick | Prism, Archipelago, Ripple, Helix, Spires `*Picking` (clamp, throw → miss, optional fallback) | the five | `ScenePicker.touchPick(…fallbackEligible:)` |
| L7 reframe | Archipelago, Spires `reframe(viewport:)` | both | `SphereFraming.reframed(_:centre:radius:aspect:)` |
| L8 highlight cap, coverage, uniforms, GLSL | Spires `highlightCap`, `setHighlight`, the two `want` blocks; Prism and Ripple strength clamp | Spires (Swift side; its GLSL `want` blocks stay, plan I7); Prism, Ripple (`HighlightUniforms.set` without a code) | `SelectionHighlight.raisedCap`, `.covered`, `HighlightUniforms`, `vc/highlight.glsl` |
| L9 input-view body | Prism, Archipelago, Spires `*InputView` (send, perform, accessibility routing, quiet time filter, cancel, deliver, touch and key forwarding, window and layout hooks, refresh) | the three | `SceneInteractionDriving`, `SceneInteractionView<Driver>` (VisualCoreUI) |

Not lifted (recorded so the next copy check does not reopen them): the `TwistGestureEvent` → selection mapping (the
shared part is ~10 lines of bookkeeping; what a select, blocked or commit means is game logic); the keyboard command
tail and pending adjust (each game's actions differ; Gradient Locksmith turns directly and has no pending adjust);
`rejected(_:action:state:)` (the index extraction is game logic; ~6 shared lines); `hasEnded` (2 lines on each game's
own status type); mesh pickables per kind (the id table is game data); `consistent`/`belongs` checks (per-game
fingerprints and ranges); the 2-line `camera` property. Ripple Clockwork's and Harmonic Helix's input views keep their
own bodies (non-optional interaction, own accessibility dispatch).

## D9 — Fixture format

- **Decision:** `GradientLocksmith/SceneTests/Fixtures/interaction-transcripts.json`, schema 1, sorted keys: per
  transcript a level id, a viewport, steps (`pointer` {id, phase, x, y, t} or `sweep` {wheel, direction, steps} — a
  sweep is expanded by the test into pointer moves along the wheel's projected ring, so a framing change does not break
  it; `key` {command}; `accessibility` {id, action}; `time` {t}; `tick` {n}), the expected action control ids with
  directions and the final fingerprint. The replay digest is `GradientLocksmithReplay.digest(_:actions:)`.
- **Rationale:** as the earlier games' fixtures; sweeps expressed by intent.

## D10 — Texts

- **Decision:** a fixed English table in `GradientLocksmithInputMap` (spec clarifications): wheel "Wheel w", value
  "<kind>; sector r of S; shows <hue> at spoke q, …" (the spokes of the wheel's pins, inner and outer seams), pin "Pin
  p", value "between wheel s and wheel s + 1, spoke q: inner <hue>, needs <hue>, shows <hue>, holds" (or "differs"),
  numbers from 1, hues by `HueStep.name`; refusals from `SceneAnnouncements` where they exist; value groups joined by
  "; ".
- **Rationale:** colour-free, numbered from 1, shared phrases reused.
