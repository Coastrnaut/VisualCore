# Research: R03-G09-06 — Polar Waveglass touch and spatial interaction

This is Phase 0 of [plan.md](plan.md). The spec's clarifications left no NEEDS CLARIFICATION. Each decision below
records the choice, the reason, and what was rejected. Source signatures were read on 2026-12-11.

## D0 — Planning probe (2026-12-11, measured, then removed)

> Implement amendment I2 (2026-12-11): the ring extents below were measured at `PolarWaveglassSceneCompiler.camera`.
> The controller frames the portrait 390 × 844 view, which pulls the camera back; there pw-001's ring is 18.3 pt and
> every lens of the five fixture levels takes the screen +x fallback until the player zooms in (62.3 pt after one
> spread).

A temporary host test, `PolarWaveglassInputPlanProbe`, covered all 100 curriculum levels at their start and target
settings, tier 0. It ran for 24 s, its result was recorded here, and the file was deleted. It compiled each scene,
coded the parts with `WaveglassPartCodes.codedParts` (no failure on any level) and counted the code-split pickables of
spec clarification 2.

- **Code split.**
  - Every lens has a non-empty triangle set for codes 0 … 1 (centre and pointer), 2 (petal marks) and 3 (amplitude
    marks).
  - The rim has non-empty sets for the tube (0) and for every crest c + 1.
  - The gates part has one for every gate g + 1, and the shards part one for every shard s + 1.
  - At most **33 pickables** per scene, against the spec's ceiling of 63.
- **Twist ring extent.** The probe used `RingTwist(centre: hub, axis: (0, 0, 1), radius: 0.28, camera:
  PolarWaveglassSceneCompiler.camera(snapshot), viewport:, minimumExtent: 0)` with viewports 390 × 844 and 1024 × 768.
  - Over all levels the extent is 9.0 … 46.3 points, and the sense is +1 at the authored camera.

    | Level | Lenses | Extent at 390 × 844 | Extent at 1024 × 768 |
    |---|---|---|---|
    | pw-001 | 1 | 34.7 | 31.6 |
    | pw-041 | 2 | 21.2 and 23.8 | 19.3 and 21.6 |
    | pw-081 | 4 | 13.8 … 17.5 | 12.5 … 15.9 |

  - With the touch radius 22 as the minimum extent, the ring twist is usable at the authored view on one-lens levels
    and on some two-lens hubs. Elsewhere the shared screen +x fallback applies until the player zooms in.
  - Both directions are proven by tests (D3): the right sweep on pw-081 (fallback) and the counter-clockwise sweep on
    pw-001 (ring).

## D1 — The twist flow, unchanged

- **Decision.** The controller drives `TwistControlGesture<PolarControl>` (VisualCoreScenes) unchanged. `PolarControl`
  is `.dial(PolarVariable)` (lens i, dial petals, amplitude or twist), `.crest(Int)` (crest index in
  `snapshot.rim.crests`), `.gate(Int)` or `.shard(Int)`. Targets:
  - a steppable dial: `.control(.dial(v), twist:, limit: 1)`. A dial is steppable when
    `PolarWaveglassRim.stepped(level, setting, variable: v, direction: 1)` is not nil;
  - a fixed dial: `.control(.dial(v), twist: nil, limit: 0)`. A tap selects it; a drag reports `.blocked` once, then
    orbits;
  - a crest, a gate or a shard: `.selectable`;
  - the rim tube: `.selectable` too. The game turns its `.select` into a reading and leaves the selection as it was
    (spec FR-004: read, not selected);
  - the disk and the frame: `.blocker`; nothing hit: `.empty`.
- **Rationale.** The move is one stepped twist of one dial, which is exactly what the flow models.
  - The clamp ±1 gives at most one step per gesture (counterexample 3).
  - `.blocked` gives the lock answers without an action.
  - The flow's `.select` reaches the game for every tap, so readings need no new event.
- **Alternatives.** A game-local gesture machine (the reuse ruling); `.empty` for the tube (a tap could not be read).

## D2 — Picking by code split

- **Decision.** `PolarWaveglassPicking.pickables(_ snapshot:, level:)` makes one `Pickable` per pickable piece of the
  coded parts (`WaveglassPartCodes.codedParts`). Each piece is the lifted `PickShape.codedMesh(_:codes:scale:)` (L1,
  D8): `.mesh` of the part's coded copy with only the triangles of the given code range kept.

  | Piece | Id | Codes | Scale |
  |---|---|---|---|
  | frame | 0 | whole | — |
  | disk | 1 | whole | — |
  | rim tube | 10 | 0 | 16 |
  | crest c | 20 + c | c + 1 | 16 |
  | lens i twist | 100 + 10 i | 0 … 1 | 8 |
  | lens i petals | 101 + 10 i | 2 | 8 |
  | lens i amplitude | 102 + 10 i | 3 | 8 |
  | gate g | 200 + g | g + 1 | 16 |
  | shard s | 300 + s | s + 1 | 32 |

  `pick(at:viewport:camera:pickables:level:snapshot:touchRadius:)` runs the shared `ScenePicker.touchHit`: the nearest
  hit in depth, plus the shared mesh fallback within the touch radius. The frame, disk and tube are not
  fallback-eligible. The pick maps the id to a `PolarPick`. A tube hit becomes the spoke whose angle
  atan2(y, x) · 24 ÷ 2π, rounded to the nearest spoke mod 24, is nearest the hit point. Ties go to the lower spoke
  through `SceneNearest.index(of:among:)` over the 24 spoke points at the hit's radius.

  A part whose coding failed (`reason` non-nil, uv.x 0 everywhere) yields:
  - a lens: its whole mesh as the twist dial;
  - the rim: its whole mesh as the tube;
  - gates or shards: the whole part as item 0 when the level has exactly one, otherwise no pickable.

  Accessibility frames use `elementPickables(_:level:)`: per piece the lifted `PickShape.codedBox(_:codes:scale:)` (L1)
  of the same codes, with the same ids.
- **Rationale.**
  - The pointer capsule crosses the petal ring, so nearest-centre splits are ambiguous. The codes name every piece
    exactly.
  - Exact mesh hits in depth handle counterexample 1: the bead of radius 0.08 at z 0.12 is in front of the post's lower
    half at z 0.14 ± its half-height.
  - The R03-G09-04 scene digests are untouched (the coded copies are the R03-G09-05 drawing's own).
  - The sub-meshes are built once per snapshot: at most 33 pieces (D0).
- **Alternatives.**
  - Nearest-centre splits as in Phase Prism (the pointer and petal-mark ambiguity).
  - Reading a code back from the hit triangle: the shared picker reports the hit point and id, not a triangle, and a
    new hit field is a shared change without a failing test.
  - Per-piece parts in the scene (changes the R03-G09-04 digests).

## D3 — Twist ring, centre and sense

- **Decision.** The twist dial of lens i turns about its hub `PolarWaveglassSceneCompiler.hubCentre(i, lenses: L,
  reach: R)` with axis (0, 0, +1) and radius 0.28 (the pointer's length).
  - The ring is formed by the shared `RingTwist(centre:axis:radius:camera:viewport:minimumExtent:)` and
    `usable(at:touchRadius:)`, with minimumExtent = the touch radius.
  - When the ring's projection is below the minimum extent, or the touch is nearer the hub than the touch radius,
    the twist is nil and travel is screen +x.
  - The petal and amplitude dials always have twist nil (screen +x).
- **Rationale.**
  - The pointer points at 2π · twist ÷ 24 counter-clockwise from +x as seen from the front (+z looking −z).
  - `RingTwist` counts a finger moving anticlockwise about its axis as positive. The sense is +1 for this camera (D0).
  - Axis +z therefore makes a counter-clockwise sweep seen from the front +1, the direction in which twist grows.
- **Alternatives.**
  - Axis −z with a negated count (a sign flip outside the shared piece).
  - A vertical drag for the amplitude column (no axis-drag target in the shared flow).
- **Proofs (tests, not this text):**
  - a counter-clockwise sweep round lens 0's hub on pw-001 at 390 × 844 (extent 34.7 ≥ 22) gives +1;
  - a right sweep on pw-081's lens 0 twist (extent 13.8 < 22, fallback) gives +1.

## D4 — Pending count to action

- **Decision.** A commit `(.dial(v), k)` with k = ±1 is mapped through `SteppedCommit.unitStep(current:count:places:)`:
  - twist: current is the twist 0 … 23 and places is 24;
  - petals or amplitude: current is the value's index in the lens's sorted allowed list and places is its length.

  A result of ±1 becomes `.step(control: v.controlID, direction: k, tick:)`, but only when
  `PolarWaveglassRim.stepped(level, setting, variable: v, direction: k)` is not nil. That always holds for a steppable
  dial of the current level. A nil `unitStep` or `stepped` sends nothing (fail closed; a test forges it).

  The rules may still refuse the action with `budgetExhausted`, `levelEnded` or `staleTick`. The interaction reports
  their cue and text (D10).
- **Control ids.** `PolarVariable.controlID` already exists in the Core as `lens<i>.<dial>`. The plan uses it; it does
  not build a second string.
- **Rationale.** The shared mapping, one move per gesture.
- **Alternatives.**
  - Building the action directly from k (a second mapping beside the shared one).
  - Checking the budget locally (the rules own it).

## D5 — Preview

- **Decision.** `previewSetting(_ state:)` returns `PolarWaveglassRim.stepped(level, state.setting, variable: v,
  direction: k)` for a pending (v, k ≠ 0), and nil otherwise.
  - The caller hands the preview to the drawing's existing `update(setting:)`. Its `PolarSceneCache` builds at most the
    stepped lens part (row, lens, petals, amplitude, twist), the disk and the rim at the drawing's current tier. The
    gates and shards keep their meshes; their state uniforms follow the previewed setting.
  - When the count returns to 0 or the gesture ends, the caller hands the state's setting back.
  - A preview compile that throws keeps the shown setting.
- **Rationale.** The preview uses the compiler's own parts and the rules' own truth (spec clarification 3).
- **Alternatives.**
  - Turning the pointer by a model matrix (the rim and beads would not follow).
  - Always tier 0.

## D6 — Highlight

- **Decision.** `WaveglassShading` gains a highlight parameter. Its default 0 gives the R03-G09-05 path bit for bit.
  - The strength is s = `SelectionHighlight.strength(gain)`. The shading adds s · the role colour before the class cap,
    and the cap rises to `SelectionHighlight.raisedCap(_:)`.
  - On a white-fitted class (a held bead, the solved rim) the highlight colour goes through the shared
    `LitShading.saturatedIfWhite` (lift M7 of R03-G08-06), so the selection stays visible.
  - The GLSL lives only in highlight variants of the lens, gates, shards and rim programs, under
    `#define PW_HIGHLIGHT`. They are program classes 7 … 10, after the backdrop's 6 in `PolarWaveglassShaders`, so the
    R03-G09-05 programs' expanded sources are unchanged.
  - Coverage goes through the shared `HighlightUniforms.set(_:strength:codes:)` and `vc_highlightCoveredRange`
    (`vc/highlight.glsl`):

    | Selection | Part | Codes |
    |---|---|---|
    | a twist dial | lens i | 0 … 1 |
    | petals | lens i | 2 … 2 |
    | amplitude | lens i | 3 … 3 |
    | crest c | rim | c + 1 |
    | gate g | gates | g + 1 |
    | shard s | shards | s + 1 |

  - `PolarWaveglassLitDrawing.setHighlight(_ selection:, gain:)` moves only the selected part's draw to its variant.
- **Rationale.**
  - The unselected stills stay byte-identical.
  - One uniform set per draw.
  - Per-dial, per-crest, per-gate and per-shard highlights need no new parts.
- **Alternatives.**
  - A branch inside the base programs (changed a still in R03-G05-06).
  - Highlighting a whole lens (it does not say which dial).

## D7 — Keyboard and accessibility

- **Decision.** `PolarKeyCommand` is a closed set, bound through `SceneKeyBinding` and cycled through
  `SceneSelectionCycle`:

  | Command | Key |
  |---|---|
  | `.nextDial`, `.previousDial` | Tab, ⇧Tab (dials in lens order: petals, amplitude, twist) |
  | `.nextCrest`, `.previousCrest` | C, ⇧C |
  | `.nextGate`, `.previousGate` | G, ⇧G |
  | `.nextShard`, `.previousShard` | S, ⇧S |
  | `.step(direction:)` | → ← |
  | `.clearSelection` | Escape |
  | `.undo` | ⌘Z |
  | `.redo` | ⇧⌘Z |
  | `.restart` | ⌘R |
  | `.check` | Space |
  | `.resetView` | 0 |

  Accessibility:
  - one `ObjectControl` per dial (id 100 + 10 i + d, d = 0 twist, 1 petals, 2 amplitude, as in D2). Every dial is
    adjustable, so a fixed one can answer;
  - one static element per crest (20 + c), gate (200 + g) and shard (300 + s);
  - the shared Reset view, and the custom actions Undo, Redo, Restart and Check;
  - increment and decrement go through the same path as `.step`.
- **Rationale.** One command path serves keyboard and VoiceOver (parity, SC-004). History titles come from the shared
  `SceneHistoryCommandMap.title(of:)` (M4).
- **Alternatives.** One element per lens with a rotor (two-step navigation, no parity with the arrows).

## D8 — Lifts into VisualCore (round-three copy check)

- **Method (2026-12-11).**
  - Read Phase Prism's four interaction files (`PhasePrismInteraction`, `PhasePrismInputMap`, `PhasePrismPicking`,
    `PhasePrismInputView`) piece by piece against what Polar Waveglass needs.
  - Compared with the earlier twist-control consumers: Bessel Fountain, Gradient Locksmith, Harmonic Archipelago,
    Harmonic Helix, Prism Symphony, Ripple Clockwork and Color Alchemy Spires.
  - Searched VisualCore for an existing piece first.
  - Already shared and reused as they are: M1–M7 of R03-G08-06, `SceneInputRanges.firstRefusal`,
    `HighlightUniforms.set(_:strength:codes:)` and `SelectionHighlight.covered(strength:low:high:code:)` (L8 of
    R03-G07-06).
- **Decision — one lift (L1), two functions in a new file `PickShape+Codes.swift` (VisualCoreScenes, pure):**

  | Lift | Shared piece (proposal) | Replaces | Equality |
  |---|---|---|---|
  | L1a | `PickShape.codedBox(_ mesh: Mesh, codes: ClosedRange<Int>, scale: Int) -> PickShape?`: `.box` of `VertexCode.bounds`, nil for `.empty` | Phase Prism Picking's private `codedBox(_:code:scale:)` (single code; it calls L1a with `code...code`) and Polar's element frames | first copy, Polar equal |
  | L1b | `PickShape.codedMesh(_ mesh: Mesh, codes: ClosedRange<Int>, scale: Int) -> PickShape?`: `.mesh(mesh.subMesh(triangles: VertexCode.triangles(of:codes:scale:)))`, nil when no triangle is coded | Polar's code-split pickables | first use; kept with L1a under the owner's "as much logic as possible in VisualCore" ruling (2026-12-03), because a later game with merged coded parts would copy it |

  Phase Prism adopts L1a. Its element frames are bit-equal: the same bounds and the same `.box`. Its pinned transcript
  digests, scene digests, stills and tests stay unchanged.
- **Not lifted:**
  - The game types and their bodies: selection, pending step, output, settings, readings, refusal tables, targets,
    the tube's spoke rule, key commands and accessibility controls. They are bound to each game's rules (R03-G07-06
    and R03-G08-06 D8 ruled the same).
  - The settings struct. The fields and the range check are already shared (`SceneInputRanges`); the wrapper carries
    the game's error type and reason code.
  - The input view's `update(level:snapshot:state:tick:)` (near-equal, now ×4): ruled in R03-G08-06 D8. A generic
    helper needs a driver factory and a framing closure longer than the body.
  - Phase Prism's `codedMesh` wrapper (do/catch around the game's own `coded`): game-typed, two lines.
- **Rationale.** Owner rulings 2026-12-03 (lift any helper a second game would copy) and CLAUDE.md rule 13.

## D9 — Fixture format

- **Decision.** `PolarWaveglass/SceneTests/Fixtures/interaction-transcripts.json`, schema 1, sorted keys. Per
  transcript it holds:
  - a level id and a viewport;
  - the steps:
    - `pointer` {id, phase, x, y, t};
    - `sweep` {lens, dial, direction, path: "ring" | "right" | "left" | "back", points}. The test expands a sweep into
      pointer moves from the dial's projected pick point, so a framing change does not break it;
    - `key` {command}; `accessibility` {id, action}; `time` {t}; `tick` {n};
  - the expected actions (control id and direction) and the final fingerprint.

  The replay digest is the Core's existing digest of an action list (`PolarWaveglassReplay`), pinned over the fixture
  transcripts.
- **Rationale.** The same shape as the earlier games' fixtures, with sweeps expressed by intent.

## D10 — Texts

- **Decision.** A fixed English table in `PolarWaveglassInputMap` holds the readings of spec FR-004, the refusal
  table and the commit texts. The shared phrases come from `SceneAnnouncements`. Value groups are joined by ", " as
  the spec writes them.
  - Crest state words come from the bead states of `WaveglassStateUniforms` (0 held, 1 misplaced, 2 stray).
  - Gate words come from `PolarGateRecord.holds`, its crest, and `rim.radii[spoke]`.
  - Shard words come from `PolarShardRecord.crossed`, `low` and `high`.

  So every reading's state word equals the drawn state and the judgement (SC-004).
- **Rationale.** Exact integers and words, numbered as the level. Colour is never the only carrier.

## D11 — The interaction's game identity

- **Decision.**
  - **Unique mechanic:** three dials per lens (petal count, amplitude, a 15° twist), each re-forming the whole
    24-spoke rim and its crests at once. The result is judged at gates (crest in a window) and shards (no crossing).
  - **Shader signature:** a single crest bead, gate post or shard band highlighted by its code inside the merged rim,
    gates or shards part, beside a per-dial highlight inside a merged lens part (a code range).
- **Rationale.** The identity check of the analysis stage.
