# Research: R03-G08-06 — Phase Prism touch and spatial interaction

Phase 0 of [plan.md](plan.md). The spec's clarifications left no NEEDS CLARIFICATION; each decision below records the
choice, why, and what was rejected. Source signatures were read on 2026-12-10.

## D1 — The twist flow, unchanged

- **Decision:** the controller drives `TwistControlGesture<PrismControl>` (VisualCoreScenes) unchanged. `PrismControl`
  is `.dial(PrismVariable)` (a chamber's phase `.chamber(i)` or a packet's harmonic `.harmonic(packet: p)`),
  `.ring(Int)` or `.cage(Int)`. Targets:
  - a steppable dial (an adjustable chamber, a packet with two or more allowed harmonics)
    `.control(.dial(v), twist:, limit: 1)`;
  - a locked dial (a fixed chamber, a one-harmonic packet) `.control(.dial(v), twist: nil, limit: 0)` (a tap selects;
    a drag reports `.blocked` once, then orbits);
  - a ring or a cage `.selectable`; a light bead `.selectable` too, but the game turns its `.select` into a reading and
    leaves the selection as it was (spec FR-004: read, not selected);
  - the frame `.blocker`; nothing `.empty`.
- **Rationale:** the move is one stepped twist of one dial — exactly what the flow models. The clamp ±1 gives at most
  one step per gesture (counterexample 3); `.blocked` gives the lock answers without an action; the flow's `.select`
  reaches the game for every tap, so readings need no new event.
- **Alternatives:** `.blocker` for the lights (a blocker's tap produces no event, so nothing could be read); a
  game-local machine (the reuse ruling).

## D2 — Picking

- **Decision:** `PhasePrismPicking.pickables(_:)` makes one `Pickable` per part of the snapshot, all `PickShape.mesh`
  of the part's world mesh: chamber i id i (0 … 23), source p id 100 + p, light p id 200 + p, rings id 300, cages id
  400, frame id 500. `pick(at:viewport:camera:pickables:level:snapshot:touchRadius:)` runs the shared
  `ScenePicker.touchHit` (nearest hit in depth, the shared mesh fallback within the touch radius; the frame not
  fallback-eligible) and splits:
  - a rings hit into the target bead (packet, then bead order) whose centre
    `PhasePrismSceneCompiler.facetCentre(level, layer:, lane:, packet:)` is nearest the hit point;
  - a cages hit into the trap whose centre (x_l, y_k, 0) is nearest the hit point with z set to 0;
  - a light p hit into the lit facet (numerator above 0, row-major) of packet p whose centre is nearest;
  all through the shared `SceneNearest.index(of:among:)` (ties to the lower index).
  Accessibility frames use `elementPickables(_:level:)`: per chamber its part bounds (id i), per source its part (100
  + p), per ring the bounds of its band's coded vertices (1000 + r), per cage the bounds of its bars' coded vertices
  (2000 + t), all from `PrismPartCodes.coded(_:snapshot:level:)` (rings code r + 1 at scale 32, cages t + 1 at 16).
- **Rationale:** exact mesh hits in depth (counterexample 1: three packets' beads on one facet at z −0.44, 0, 0.44);
  the merged parts keep the R03-G08-04 scene digests; the nearest-centre split is the shared one.
- **Alternatives:** per-ring and per-cage parts (scene digest change); screen-space nearest centre (counterexample 1);
  splitting the rings by a code read back from the hit triangle (the snapshot's part meshes are uncoded; the codes
  live only in `PrismPartCodes.coded`).

## D3 — Twist ring, centre and sense

- **Decision:** the phase dial of chamber i twists about its hub centre `PhasePrismSceneCompiler.chamberCentre(level,
  chamber: level.chambers[i])` + (0, 0, 0.16) (z −0.64), axis (0, 0, −1), radius 0.16 (the pointer's length), formed by
  the shared `RingTwist(centre:axis:radius:camera:viewport:minimumExtent:)` and `usable(at:touchRadius:)`; when the
  ring's projection is smaller than the minimum extent the camera form returns nil and the twist is `nil` (screen +x
  travel). The harmonic dial's twist is always nil (screen +x).
- **Rationale:** the pointer turns up → right → down → left for dial 0 → 3 seen from the front (+z looking −z), i.e.
  clockwise; `RingTwist` counts positive for a finger anticlockwise about its axis, so axis −z makes a clockwise sweep
  seen from the front +1 (the same convention as Gradient Locksmith's −y and Bessel Fountain's −y). At the authored
  distance a 0.16 circle may be under the minimum extent, so the screen +x fallback is the common case; a test sweeps
  right on chamber 0 of pp-001 and expects +1, and a close-zoom test sweeps clockwise round the hub and expects +1.
- **Alternatives:** a vertical drag for the harmonic (no axis-drag target in the shared flow; a shared change without
  a failing test); axis +z with a negated count (a sign flip outside the shared piece).

## D4 — Pending count to action

- **Decision:** a commit `(.dial(v), k)` with k = ±1 becomes `SteppedCommit.unitStep(current:count:places:)` (phase:
  current = the chamber's dial 0 … 3, places 4; harmonic: current = the harmonic's index in the packet's allowed list,
  places its length) = ±1 → `.phase(chamber: i, direction: k, tick:)` or `.harmonic(packet: p, direction: k, tick:)`,
  but only when `PhasePrismCrystal.stepped(level, setting, variable: v, direction: k)` is non-nil (always so for a
  steppable dial of the current level). A nil `unitStep` or `stepped` sends nothing (fail closed; a test forges it).
  The rules may still refuse the action (`budgetExhausted`, `levelEnded`, `staleTick`); the interaction reports their
  cue and text (D10).
- **Rationale:** the shared mapping, one move per gesture.
- **Alternatives:** building the action directly from k (a second mapping beside the lifted L7); pre-checking the
  budget locally (the rules own the budget; a duplicate rule could drift).

## D5 — Preview

- **Decision:** `previewSetting(_ state:)` is `PhasePrismCrystal.stepped(level, state.setting, variable: v,
  direction: k)` for a pending (v, k ≠ 0), nil otherwise. The caller hands it to the drawing's existing
  `update(setting:)`, whose `PrismSceneCache` rebuilds only the stepped chamber's (row, chamber, dial) or source's
  (row, packet, harmonic) part and the light parts, rings and cages at the drawing's current tier (spec clarification
  3); the state uniforms follow the previewed setting, so rings and cages show their state at the preview. When the
  count returns to 0 or the gesture ends, the caller hands the state's setting back.
- **Rationale:** the compiler's own parts and the rules' own truth.
- **Alternatives:** turning the pointer by a model matrix (beads would not follow); a ghost crystal.

## D6 — Highlight

- **Decision:** `PrismShading` gains a highlight parameter (default 0, the R03-G08-05 path bit for bit): strength s =
  `SelectionHighlight.strength(gain)` adds s · role colour before the class cap, which rises to
  `SelectionHighlight.raisedCap(_:)`. The GLSL lives only in highlight variants of the chamber, source, rings and cages
  programs (a `#define PRISM_HIGHLIGHT`; classes 7 … 10 after the backdrop's 6 in `PhasePrismShaders`), so the
  R03-G08-05 programs' preprocessed sources are unchanged. Coverage: a chamber or source covers its whole part (code
  −1); a ring covers code r + 1 of the rings part; a cage covers code t + 1 of the cages part — through
  `SelectionHighlight.covered(strength:want:code:)` and `vc/highlight.glsl`. An over-white part shows its role at full
  saturation instead (Bessel Fountain's rule, if the copy check lifts it, D8).
- **Rationale:** byte-identical unselected stills; one uniform set per draw; per-ring and per-cage highlights without
  new parts.
- **Alternatives:** the branch inside the base programs (changed a still in R03-G05-06); highlighting the whole rings or
  cages part (does not say which).

## D7 — Keyboard and accessibility

- **Decision:** `PrismKeyCommand` closed set: `.nextChamber`, `.previousChamber` (Tab, ⇧Tab), `.nextSource`,
  `.previousSource` (P, ⇧P), `.nextRing`, `.previousRing` (B, ⇧B), `.nextCage`, `.previousCage` (T, ⇧T),
  `.step(direction:)` (→ ←), `.clearSelection` (Escape), `.undo` (⌘Z), `.redo` (⇧⌘Z), `.restart` (⌘R), `.check`
  (Space), `.resetView` (0). Bindings through `SceneKeyBinding`, cycling through `SceneSelectionCycle`.
  Accessibility: one `ObjectControl` per chamber (id i) and per source (100 + p), adjustable for every dial so a locked
  one answers; one static element per ring (1000 + r) and cage (2000 + t); the shared Reset view; custom actions Undo,
  Redo, Restart, Check. Increment and decrement go through the same path as `.step`.
- **Rationale:** one command path for keyboard and VoiceOver (parity, SC-004).
- **Alternatives:** one element per layer with a rotor (two-step navigation, no parity with the arrows).

## D8 — Lifts into VisualCore (round-three copy check)

- **Method (2026-12-10):** Bessel Fountain's four interaction files read piece by piece against the six earlier
  twist-control consumers (Gradient Locksmith, Color Alchemy Spires, Harmonic Archipelago, Harmonic Helix, Prism
  Symphony, Ripple Clockwork); bodies hashed with comments stripped ("byte-equal"), or compared with game prefixes and
  types normalised ("near-equal"); VisualCore searched for an existing piece first.
- **A rules difference.** `PhasePrismCrystal.stepped` returns an optional with no refusal reason (phases wrap mod 4,
  harmonics wrap), and the only lock reasons are `fixedChamber` and `harmonicLocked`. Bessel Fountain's
  pending-refusal path has no Phase Prism counterpart; the commit follows Gradient Locksmith's shape (an optional
  action, D4).
- **Decision — six lifts, adopted by the earlier games with their pinned digests and tests unchanged:**

| Lift | Shared piece (proposal) | Replaces | Equality |
|---|---|---|---|
| M1 | `TwistControlSession.reframe(framer: inout SphereFramer, viewport: Vec2)` (VisualCoreScenes) | the reframe body in Fountain, Locksmith and Archipelago `*Interaction` | byte-equal ×3 |
| M2 | `@discardableResult` `Bool` ("was moved") from `TwistControlGesture.resetView()` and `CarryGesture.resetView()` | the moved-then-reset lines in Fountain, Locksmith, Archipelago, Prism Symphony and Spires `*InputMap` / `*Interaction` | byte-equal ×5 |
| M3 | `SceneHistoryCommandMap.command(for: ControlAction) -> Command?` | the `ControlAction` → key command switch in Fountain, Locksmith, Archipelago, Prism Symphony and Ripple (Spires keeps its own fallback after it) | near-equal ×6 |
| M4 | `SceneHistoryCommand.title` and `SceneHistoryCommandMap.title(of:) -> String?` ("Undo", "Redo", "Restart level", "Check", "Reset view") | the key titles of all seven `*InputView` files | byte-equal ×7 |
| M5 | `VertexCode.bounds(of: Mesh, codes: ClosedRange<Int>, scale: Int) -> MeshBounds` (finite-only box of the coded triangles' vertices; `.empty` when none) | Fountain Picking's `codedPoints` + `box`; Phase Prism's ring and cage element frames | first copy, Phase Prism equal |
| M6 | `SceneTestGeometry` in `SceneInputTestKit.swift` (`#if DEBUG \|\| VISUALCORE_AUTOMATION`): `viewProjection`, `screen`, `inside` (≥, unlike `PickableSampling.isInside`'s >), `rayHitsBox`, `triangleEntry` | the oracle helpers of every `SceneTests/*InteractionTests.swift` that holds a byte-equal copy | byte-equal ×2 … ×7 |

- **Not lifted:**
  - The game types and their bodies (selection, pending step, output, settings, readings, refusal tables, targets,
    nearest splits, key commands, accessibility controls), bound to each game's rules (R03-G07-06 D8 ruled the same).
  - The per-kind `SceneSelectionCycle` wrapper and the undo/redo/restart/check action builders: three lines each,
    bound to the game's enums and action shapes.
  - The input view's `update(level:snapshot:state:tick:)` (near-equal ×3): a generic helper needs a driver factory and
    a framing closure that are longer than the body.
  - `actions(_ outputs:)` (near-equal ×5, game-typed) and the two variants of `screen(_:camera:view:)` in
    ExperienceTests (byte-equal ×3 and ×4, not equal to each other): simulator-only test helpers; a lift would rerun
    seven games' simulator classes on two runtimes for no product code. Recorded for the integration gates.
  - The preview and highlight bookkeeping (`previewSetting(…) ?? state.setting`, the highlight owner) lives in the
    presenter, which Phase Prism gets at a later gate.
- **Rationale:** owner rulings 2026-12-03 (lift any helper a second game would copy) and CLAUDE.md rule 13.

## D9 — Fixture format

- **Decision:** `PhasePrism/SceneTests/Fixtures/interaction-transcripts.json`, schema 1, sorted keys: per transcript a
  level id, a viewport, steps (`pointer` {id, phase, x, y, t}; `sweep` {chamber | packet, direction, points} —
  expanded by the test into pointer moves from the dial's projected pick point, so a framing change does not break it;
  `key` {command}; `accessibility` {id, action}; `time` {t}; `tick` {n}), the expected actions (control id and
  direction) and the final fingerprint. The replay digest is `PhasePrismReplay.digest(_:actions:)`.
- **Rationale:** as the earlier games' fixtures; sweeps expressed by intent.

## D10 — Texts

- **Decision:** a fixed English table in `PhasePrismInputMap` (spec FR-004, FR-009 and the refusal table): chamber
  "Chamber i + 1, layer k, lanes a and a + 1; fixed | adjustable; arm m; pointer up | right | down | left, d of 4";
  source "Packet p + 1 <cyan | magenta | amber>, lane l; harmonic h; k of n | fixed"; ring "Bead for packet p + 1 at
  layer k, lane l: needs full, has n of 4^k, lit | dim" (full light "full"); cage "Trap at layer k, lane l: dark" or
  "lit by packet p + 1, n of 4^k"; bead "Packet p + 1 <colour>, layer k, lane l: n of 4^k"; 4^k written out; refusal and
  commit texts of the spec; shared phrases from `SceneAnnouncements`; value groups joined by "; ".
- **Rationale:** exact fractions and words, numbered as the level; colour is never the only carrier (the packet number
  comes first).

## D11 — The interaction's game identity

- **Decision:** one unique mechanic (the quarter-turn phase dial of a chamber, or the harmonic of a source, re-lighting
  every bead below by interference, judged at rings and cages) and one shader signature (a single target ring or trap
  cage highlighted by its code inside the merged rings or cages part, beside whole-part chamber and source
  highlights).
- **Rationale:** the identity check of the analysis stage.
