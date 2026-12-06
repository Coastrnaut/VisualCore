# Research: R03-G07-06 — Bessel Fountain touch and spatial interaction

Phase 0 of [plan.md](plan.md). The spec's clarifications left no NEEDS CLARIFICATION; each decision below records the
choice, why, and what was rejected. Source signatures were read on 2026-12-06.

## D1 — The twist flow, unchanged

- **Decision:** the controller drives `TwistControlGesture<FountainControl>` (VisualCoreScenes) unchanged.
  `FountainControl` is `.dial(slot:, dial:)`, `.crown(Int)`, `.slab(Int)`, `.water(ring:)` or `.pump`. Targets:
  - a steppable dial (a full slot's mode or level, an amplitude slot's level) `.control(.dial(s, d), twist:, limit: 1)`;
  - a locked dial (both dials of a fixed slot, an amplitude slot's mode) `.control(.dial(s, d), twist: nil, limit: 0)`
    (a tap selects; a drag reports `.blocked` once, then orbits);
  - a crown or slab `.selectable`; the water ring and the pump `.selectable` too, but the game turns their `.select`
    into a reading and leaves the selection as it was (spec FR-004: read without selecting);
  - the rim `.blocker`; nothing `.empty`.
- **Rationale:** the move is one stepped twist of one dial — exactly what the flow models. The clamp ±1 gives at most
  one step per gesture (counterexample 3); `.blocked` gives the lock answers without an action; the flow's `.select`
  reaches the game for every tap, so readings need no new event.
- **Alternatives:** `.blocker` for the water and pump (a blocker's tap produces no event, so nothing could be read); a
  game-local machine (the reuse ruling).

## D2 — Picking

- **Decision:** `BesselFountainPicking.pickables(_:)` makes one `Pickable` per part of the snapshot, all
  `PickShape.mesh` of the part's world mesh: emitter s id s, crowns id 100, lids id 200, fountain (water) id 300, pump
  id 400, basin (rim) id 500. `pick(at:viewport:camera:pickables:level:setting:touchRadius:)` runs the shared touch pick
  (nearest hit in depth, the shared mesh fallback within the touch radius) and splits:
  - an emitter hit by the hit point's world height y: y < b + 0.12 (b = `plinthHeight(kind)`) the mode dial, else the
    level dial; a fallback hit (no surface hit) the mode dial;
  - a crowns hit into the crown whose ring radius 0.25 k is nearest the hit point's distance r = √(x² + z²) from the
    axis (ties to the lower crown index);
  - a lids hit into the slab whose radial span [0.25 first − ½ pitch, 0.25 last + ½ pitch] holds r, else the nearest
    span (ties to the lower slab);
  - a water hit into the ring nearest r (0 … R).
  Accessibility frames use `elementPickables(_:level:)`: per emitter two boxes split at b + 0.12 (ids 1000 + 2s mode,
  1001 + 2s level), per crown its sleeve's bounds (2000 + c), per slab its bounds (3000 + l), the pump (400).
- **Rationale:** exact mesh hits in depth (counterexample 1); the merged parts keep the R03-G07-04 scene digests; the
  height split is the one the spec fixes (clarification 1) through the lifted `SceneHitSplit` (D8, L1; Harmonic
  Archipelago's crown/rock split adopts it), and the radius splits through `SceneNearest` (L2).
- **Alternatives:** per-dial parts (digest change); screen-space nearest centre (counterexample 1).

## D3 — Twist ring, centre and sense

- **Decision:** the mode dial of slot s twists about centre `slotCentre(s)` + (0, b + 0.06, 0), axis (0, −1, 0),
  radius 0.24 (`modeCircle`), formed by the shared `RingTwist(centre:axis:radius:camera:viewport:minimumExtent:)` and
  `usable(at:touchRadius:)`; when the ring's projection is smaller than the minimum extent (usual at the authored
  distance) the camera form returns nil and the twist is `nil` (screen +x travel). The level dial's twist is always nil.
- **Rationale:** mode beads are laid clockwise from north (R03-G07-04), and `RingTwist` counts positive for an
  anticlockwise finger about its axis, so axis −y makes a clockwise sweep seen from above +1 (as Gradient Locksmith's
  D3). Screen +x for the level matches "right is more" on every view. A test sweeps right on each dial of bf-001 and
  expects +1.
- **Alternatives:** a vertical drag for the level (no axis-drag target in the shared flow; a shared change without a
  failing test); axis +y with a negated count (a sign flip outside the shared piece).

## D4 — Pending count to action

- **Decision:** a commit `(.dial(s, d), k)` with k = ±1 becomes `SteppedCommit.resolve(current:count:places:)` (mode:
  current = the mode's index in the slot's allowed list, places = its length; level: current = level + L, places =
  2L + 1) = `.step(k)` → `.step(slot: s, dial: d, direction: k, control: BesselFountainPlay.controlID(slot: s, dial: d),
  tick:)`, but only when `BesselFountainPlay.stepped(level, setting:, slot: s, dial: d, direction: k)` succeeds; a
  refusal (`levelLimit`, `pumpOverrun`) sends nothing and surfaces the reason's cue and text (spec clarification 5).
  `.set` or nil cannot occur (limit 1); if it ever did, nothing is sent (fail closed; a test forges it).
- **Rationale:** the shared mapping, one move per gesture, and no refused action in a touch transcript.
- **Alternatives:** building the action directly (a second mapping); sending and letting the rules refuse.

## D5 — Preview

- **Decision:** `previewSetting(_ state:)` is the success of `stepped(level, setting: state.setting, slot:, dial:,
  direction: k)` for a pending (dial, k ≠ 0), nil otherwise (k = 0, a refusal, or nothing pending). The caller hands
  it to `BesselFountainLitDrawing.update(setting:)`, whose `FountainSceneCache` rebuilds only the fountain, the stepped
  emitter's term and, on a level step, the pump, at the drawing's current tier (spec clarification 12); the state
  uniforms (`FountainStateUniforms(level:setting:)`) follow the previewed setting, so crowns and lids show their state
  at the preview. When the count returns to 0 or the gesture ends, the caller hands the state's setting back.
- **Rationale:** the compiler's own parts and the rules' own truth.
- **Alternatives:** moving beads by a model matrix (the fountain and states would not follow); a ghost fountain.

## D6 — Highlight

- **Decision:** `FountainShading` gains a highlight parameter (default 0, the R03-G07-05 path bit for bit): strength s =
  `SelectionHighlight.strength(gain)` adds s · role (mode bead cool white, positive bead cyan, negative bead magenta,
  stand silver, crown gold, lid frosted or amber by its state) before the class cap, which rises to
  `SelectionHighlight.raisedCap(_:)`. The GLSL lives only in highlight variants of the emitter, crowns and lids programs
  (`#define FOUNTAIN_HIGHLIGHT`; classes 7, 8, 9 after the backdrop's 6), so the seven R03-G07-05 programs'
  preprocessed sources are unchanged. Coverage is by code range: a selected mode dial covers emitter codes 1 … m, a
  level dial m + 1 … m + |ℓ| (the whole emitter part, code −1, at level 0), a crown c + 1 … c + 1, a slab
  l + 1 … l + 1 — through the code-range form of the shared coverage (D8, lift L8).
- **Rationale:** byte-identical unselected stills; one uniform set per draw; per-dial, per-crown and per-slab
  highlights without new parts.
- **Alternatives:** the branch inside the base programs (changed a still in R03-G05-06); highlighting whole parts (does
  not say which crown or which dial).

## D7 — Keyboard and accessibility

- **Decision:** `FountainKeyCommand` closed set: `.nextSlot`, `.previousSlot` (Tab, ⇧Tab), `.nextCrown`,
  `.previousCrown` (C, ⇧C), `.nextSlab`, `.previousSlab` (L, ⇧L), `.step(dial:, direction:)` (→ ← mode, ↑ ↓ level),
  `.clearSelection` (Escape), `.undo` (⌘Z), `.redo` (⇧⌘Z), `.restart` (⌘R), `.check` (Space), `.resetView` (0).
  Bindings through `SceneKeyBinding`, cycling through `SceneSelectionCycle`. Accessibility: per slot one `ObjectControl`
  per dial (ids 1000 + 2s mode, 1001 + 2s level; adjustable for every dial of a non-fixed slot so a locked mode dial
  answers; a fixed slot one static element 1000 + 2s), one per crown (2000 + c) and slab (3000 + l), the pump (400),
  the shared Reset view; custom actions Undo, Redo, Restart, Check. Increment and decrement go through the same path as
  `.step`.
- **Rationale:** one command path for keyboard and VoiceOver (parity, SC-004).
- **Alternatives:** one adjustable element per slot with a rotor for the dial (two-step navigation, no parity with the
  arrows).

## D8 — Lifts into VisualCore (round-three copy check)

The copy check (2026-12-06, a read-only audit of the six earlier round-three interactions: picking, interaction,
input map, input view, shaders and lit drawing) found these bodies Bessel Fountain would copy, or would write as a
second copy of a rule one earlier game holds. Each is lifted first and adopted by every earlier copy whose logic is
equal, with every pinned digest, still and test unchanged; a copy whose logic differs keeps its body with the reason
recorded (contract names in brackets):

| Lift | Copies (game file:line) | Adopters | Shared API |
|---|---|---|---|
| L1 split of one hit by height | Archipelago `HarmonicArchipelagoPicking.isCrown` (:229) and the fallback rule in `target(at:…)` (:187) | Archipelago | `SceneHitSplit.isUpper(_:at:)`, `SceneHitSplit.upper(point:meshFallback:at:fallbackUpper:)` (VisualCoreScenes) |
| L2 nearest of n, ties to the lower index | Spires `slot(atWorldX:kinds:)` (:168, 1-D); Locksmith `pin(nearest:level:)` (:143, squared 3-D); Prism `occurrence(prism:near:level:)` (:148, 3-D length) | Spires, Locksmith; Prism only if its index is equal on every fixture (its digests decide), else it keeps its body | `SceneNearest.index(of:among:)` (Double and `Vec3`), `SceneNearest.index(of:spans:)`, `SceneNearest.radial(_:)` |
| L3 signed numbers | `minusSign` in Prism (:74), Ripple (:121), Archipelago (:92), Helix (:153) input maps; `signed(_:)` byte-equal in Prism (:336) and Archipelago (:346) | the four (`minusSign`), Prism and Archipelago (`signed`) | `SceneAnnouncements.minusSign`, `SceneAnnouncements.signed(_:)` (new file `SceneAnnouncements+Numbers.swift`) |
| L4 two-decimal numbers | none (`AssistiveStep.format` is internal and writes ASCII "-"; it stays) | — (first user; generic) | `SceneAnnouncements.decimal(_:places:)` (U+2212 for negatives; locale-free) |
| L5 quiet output rule | `isQuiet(_:before:)` byte-equal in Prism (:186), Ripple (:277), Archipelago (:210), Helix (:272) and Locksmith (:153/161) input views | the five (Spires differs: armed and carry state) | `TwistSelectionOutput` and a default `SceneInteractionDriving.isQuiet(_:before:)` (VisualCoreUI) |
| L6 twist start in a gesture output | Locksmith `GradientLocksmithInteraction` (:389) | Locksmith | `TwistGestureOutput.startsTwist(at:)` |
| L7 one-step commit | Locksmith (:408 `abs(count) <= 1`, :441 resolve mapping) | Locksmith | `SteppedCommit.unitStep(current:count:places:) -> Int?` (±1 or nil) |
| L8 code-range highlight | none (the shared rule covers one code or the whole part) | — (first user; extends L8 of R03-G06-06 without changing its single-code path) | `SelectionHighlight.covered(strength:low:high:code:)`, `HighlightUniforms.set(_:strength:codes:)` (`u_highlightCodeHigh`), `vc_highlightCoveredRange` in `vc/highlight.glsl` |
| L9 triangles of a code range | none (earlier frames use spheres, boxes or aliases) | — (first user; glue over `VertexCode.code` and `Mesh.subMesh`) | `VertexCode.triangles(of:codes:scale:)` |

Not lifted (recorded so the next copy check does not reopen them): the blocked-drag feedback (Archipelago :484,
Locksmith :456 — a 3-line shape around per-game cues and texts); `rejected(…)` skeletons (Prism :500, Archipelago
:589, Spires :602, Locksmith :509 — equal only in parameters; it would need a feedback protocol for ~4 shared lines);
`choose`, `consistent`, `belongs`, `shownSettings`, `hasEnded`, `output` and `twistIdleOutput` (differ by type);
preview coalescing and the pending refusal shown once (no earlier copy; game logic of this feature).

## D9 — Fixture format

- **Decision:** `BesselFountain/SceneTests/Fixtures/interaction-transcripts.json`, schema 1, sorted keys: per
  transcript a level id, a viewport, steps (`pointer` {id, phase, x, y, t}; `sweep` {slot, dial, direction, points} —
  expanded by the test into pointer moves from the dial's projected pick point, so a framing change does not break it;
  `key` {command}; `accessibility` {id, action}; `time` {t}; `tick` {n}), the expected actions (control id and
  direction) and the final fingerprint. The replay digest is `BesselFountainReplay`'s existing digest of an action
  list.
- **Rationale:** as the earlier games' fixtures; sweeps expressed by intent.

## D10 — Texts

- **Decision:** a fixed English table in `BesselFountainInputMap` (spec clarifications 9, 10 and FR-004): slot "Slot
  s + 1", kinds "fixed", "level only", "mode and level", "mode m, k of M", "level ℓ of ±L" (signed, "level 0"); crown
  "Crown at ring k: needs <low> to <high>, height <h>, reached" / "not reached"; slab "Lid over rings a to b: ceiling
  <c>, clear" / "touched at ring k"; ring "Ring k: height <h>"; pump "Pump n of P in use"; heights in height units ÷
  1,024 with two decimals (`String(format: "%.2f")` on the exact quotient, "−" for negatives); refusal and commit texts
  of the spec; shared phrases from `SceneAnnouncements`; value groups joined by "; ".
- **Rationale:** colour-free, numbered as the level, shared phrases reused.

## D11 — The interaction's game identity

- **Decision:** one unique mechanic (the stepped dial of an emitter, mode or level, re-shaping the whole fountain and
  judged at crowns and lids) and one shader signature (a dial highlight selected by a code range inside one emitter
  part, beside per-crown and per-slab highlights). No other game highlights a code range.
- **Rationale:** the identity check of the analysis stage.
