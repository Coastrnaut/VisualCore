# Research: R03-G18-06 — Wavefront Weaver touch and spatial interaction

Phase 0 of [plan.md](plan.md). The clarify session of 2026-12-27 left nothing to clarify. Sources were read on
2026-12-27 at HEAD `65e290bd5`.

**What the figures are.** Every figure marked *(model)* is a prediction of a Python model that reads only the stored
curriculum. It draws the pickable pieces at whole points, so an area is a count of points. The host and simulator tests
must reproduce the claims. The Swift of [contracts/shared.md](contracts/shared.md), the pure signatures of
[contracts/interaction.md](contracts/interaction.md) and a trial Spires adoption were type-checked against today's
sources in the drafting folder. No test was run; the iOS signatures were not checked.

## D1 — `DrawnStatePacer`

- **Decision.** One generic value with an initialiser, one mutating call per frame, one question and one note:
  `init(spacing: Int = 10)`, `state(at:wanted:)`, `isReady(at:)`, `record(_:at:)`; readable `spacing`, `drawn`,
  `countedFrom`.
- **No waiting state is stored.** The caller gives the wanted state on every frame, so the newest wanted state is always
  the argument. The spec's "at most one waiting state" is the caller's wanted value. A → B → A inside the wait changes
  nothing.
- **Frame rules.**
  - First call: drawn at once.
  - Same frame again: no time has passed.
  - Lower frame: the drawn state stays; the interval is counted afresh from the lower number.
  - Reason for the last rule: drawing at once on a lower number would let a caller that restarts its counter show two
    changes one frame apart. FR-R03G1806-010 forbids that "whatever asks for them". "Starts afresh" then means the
    count, not the drawing. A caller that really has a new, black screen makes a new pacer.
- **How `TickPacer` holds one.** `TickPacer` (R03-G19-06) keeps a `DrawnStatePacer` as a stored property over its drawn
  tick and setting.
  - A cut is `pacer.state(at: frame, wanted:)`, and is therefore spaced.
  - A step is a `TickBlend` of `length` frames. It begins by the rule of `TickPacer`; `isReady(at:)` is not asked,
    because a step in the same direction follows at once ([contracts/shared.md](contracts/shared.md)). (Corrected at
    tasks, 2026-12-27.) On each frame of the step `TickPacer` calls `record(target, at: frame)`. After the last one the
    pacer holds the tick reached and the next change is 10 frames away, which is the rule "between a step's last frame
    and a cut" of R03-G19-06.
  - `turnRest`, the step length and the choice between step and cut stay in `TickPacer`.
  - A refused drawing request: the pacer is a value, so `TickPacer` can keep the copy from before the call and put it
    back. Not repeating the request is its own rule.
- **Rejected.**
  - A stored waiting state with `request(_:)` and `advance(frame:)`: two calls, and one more state that can be stale.
  - A clock in seconds: not deterministic.
  - A second spacing for steps: only games with a time axis need it.
  - Leaving `record(_:at:)` out: `TickPacer` would need a spacing of step length plus 10 for every cut.
  - A note without the state: a cut back to the tick before the step would look like "nothing changed" and would not
    wait.
- **Figures** *(model)*. 600 frames: a new state on every frame gives 60 changes with a smallest gap of 10; a scrub
  between two states gives 55 changes with a gap of 11 (the parity of the frames); at most 6 changes in any 60 frames.

## D2 — `CarrySession`, and the copy check against Color Alchemy Spires

- **Finding.** Around its `CarryGesture` Spires keeps `downSource`, `pointers`, `suppressed` and `carryValue`, and the
  code that keeps them in step: the pointer set in `handle`, the held source, the carry in the `.hover`, `.drop` and
  `.cancelCarry` arms, the resets at the end of a touch and in `cancel()`, `reframe(viewport:)` and the inert part of
  `clearForeign()`. Wavefront Weaver needs all of it, with the same order. None of it names a disc, a spire or a stack.
- **Decision: lift.** It becomes `CarrySession<Source, Target>`, the sibling of `TwistControlSession`.
- **What stays in Spires.** The touch-down snapshot and its pickables, `picks`, the armed kind, `observedLeft`, the last
  state and tick, `SpireCarry`, every text and every rule. `SpireCarry` is public, so `carry` keeps its type.
- **Adoption, exactly.**

  | Today | After |
  |---|---|
  | `gesture`, `downSource`, `pointers`, `suppressed` | `var session: CarrySession<SpireSource, SpireDrop>` |
  | stored `carryValue` | computed: `session.carry` as a `SpireCarry` |
  | touch start in `handle` | `if session.beginsTouch(event)`: `reframe`, snapshot, pickables |
  | the flow call with a copied `gesture` | `session.handle(…, usable:, ended:, target:, dropTarget:)`; both closures count picks |
  | reset after `apply` | `session.settle()` |
  | `gesture.time(now:)`, `gesture.cancel()` | `session.time(now:)`, `session.cancel()` then `session.settle()` |
  | body of `reframe(viewport:)` | `session.reframe(framer: &framer, viewport: viewport)` |
  | the end of `clearForeign()` | `session.forget()` |
  | `gesture.resetView()` in the input map | `session.gesture.resetView()` |

- **Why the pin holds.**
  - Order in one event: forget, touch start, pointer added, flow, source taken over, pointer removed, events applied,
    settled. That is the order of `ColorAlchemySpiresInteraction.handle` today.
  - The carry is now set before the game applies the events and not while it does. No arm of `apply` reads the carry;
    only `output(…)` does, after the loop. So each output is equal.
  - `dropTarget` is asked only with a held source, as today, so `picks` counts the same.
  - The digest covers outputs, and tests read `interaction.picks` and `interaction.carryValue` only; both stay.
  - A trial of this adoption type-checks with the untouched rest of the Spires scene target. Row 9 is the proof of
    behaviour.
- **Rejected.** A copy in Wavefront Weaver (a duplicate by the spec). A protocol with default bodies like
  `TwistTouchHandling`: the two games differ in what they do with a tap, so little would be shared beyond this state.

## D3 — One carry flow for moves, turns and fixed sources

- **Decision.** `Source` is `WeaveControl` (ball, dial, fixed, mark), `Target` is `WeaveStep` (axis or ±1).

  | Touched | `CarryTarget` | Tap | Drag |
  |---|---|---|---|
  | ball or dial | `.source` | select and read | carry; hover is the pending step |
  | fixed source | `.source(.fixed(k))`, whose drop target is always nil | select and read | lock cue and text once; no orbit, no action |
  | mark | `.selectable(.mark(m))` | select and read | orbit |
  | rock, unmarked bead | `.blocker` | nothing | orbit |
  | nothing | `.empty` | clear; double tap resets the view | orbit |

- **Why not `.blockedSource`.** `CarryGesture` reports it and then orbits (`CarryGesture.swift:297` ff.).
  FR-R03G1806-006 says "A blocked source does not orbit: it gives its cue". Changing the shared flow would change
  Spires.
- **An ended play comes first.** The flow asks `ended` before it carries anything (`CarryGesture.swift:288`), so a drag
  from any source, a fixed one included, gives the ended text and no lock cue. The keys keep the same order (D10), and
  so do the rules.
- **A command during a carry.** The flow drops at release on the hover it last reported. A controller that only forgets
  its preview would still send the step after ⌘Z. So every command starts with `CarrySession.forget()`: the carry goes,
  `CarryGesture.makeInert()` silences the touch, and `suppressed` holds back a tap that a resting finger would give. The
  same call ends a carry when the play or the view size changed since the touch-down.
- **Tap or carry start.** The flow reports `.select` in both cases. At a carry start `.hover` follows in the same
  output. The controller selects silently when the next event is `.hover`, and reads otherwise.
- **The pending step** is the session's hover. A release drops on it: exactly one action. No hover: none.

## D4 — The dial by a drag

- **Decision.** The travel is the sum of `RingTwist.travel(at:delta:)` over successive points, starting at the
  touch-down point. `SteppedDrag.steps(travel:stepTravel:limit: 1)` makes it −1, 0 or +1.
  - The axis is (0, −1, 0), so clockwise from above is +1. The twist takes care of a camera from below.
  - Screen +x replaces the arc when the ring's drawn reach is under the touch radius, or the finger starts within the
    touch radius of its centre. The choice is made once, at touch-down, for the whole gesture.
  - During a ring sweep a move that ends within the touch radius of the centre adds nothing (`RingTwist.travel`).
- **Small rings.** A near miss can start farther than the touch radius from the centre of a small ring. Then the ring is
  not usable either: its reach is under the touch radius. Screen +x applies.
- **Where the arc is proven.** On the phone view no ring reaches 22 points, so the 16 transcripts of SC-001 read only
  screen x. Two more sweep the ring of ww-001 on the 1024 × 768 view, where it reaches about 38 points *(model)*.
- **Why a sum of arcs.** One angle between start and end jumps at 180°.
- **Rejected.** Two thresholds, as Color Vaults has them (a reach of 22 and a dead zone of 8 points): the spec names
  one.

## D5 — The direction chooser

- **Decision.** As FR-R03G1806-003: smallest angle between the finger's displacement and the drawn step, among both
  directions of every axis longer than one cell. Then the projection on that direction must reach the larger of
  `moveFraction` times the drawn step and 10 points. A tie goes to the lower `LatticeAxis` raw value.
  - Steps are measured once, at the carry start, from the state and camera of the touch-down snapshot, which is the
    drawn one. The camera cannot move while carrying: a Reset view ends the carry first (D3).
  - A choice that misses its threshold gives nothing. The second-best direction is never taken.
- **Checked** *(model)*: 100 levels, all 515 states of the stored solutions, every movable source, 2,742 directions
  per view.

  | | 390 × 844 | 1024 × 768 | 844 × 390 |
  |---|---|---|---|
  | Straight drags of 1, 1.5, 2 and 3 steps read right | 10,968 of 10,968 | 10,968 of 10,968 | 10,968 of 10,968 |
  | Drags turned by 5° and by 8°, read right | 10,968 of 10,968 | 10,968 of 10,968 | 10,968 of 10,968 |
  | Drags one point under the threshold give nothing | 2,742 of 2,742 | 2,742 of 2,742 | 2,742 of 2,742 |
  | The 285 moves of the stored solutions, as one-step drags | 285 | 285 | 285 |
  | Half the angle to the next direction: smallest, median | 14.1°, 20.4° | 9.2°, 21.0° | 9.2°, 21.0° |
  | Directions with less than 10° to spare | 0 | 12 | 12 |

  - The smallest value is in ww-079 on all three views.
  - No authored view leaves a direction out by the 8-point rule. Over 24 yaws and 9 pitches of ww-001, ww-021, ww-061
    and ww-081, 28 of 3,456 directions are left out, and no source ever loses all of them.
- **Reading.** A straight drag has zero error by construction; the turned drags are the real test. A finger that errs by
  more than 9° can choose a neighbour on a tablet. The preview shows it before release.
- **Rejected.** The nearest neighbour cell: 178 and 376 straight drags wrong *(model, the spec's counterexample 3)*.

## D6 — Picking, and the proof that every source can be touched

- **Pieces.** Per source the body (code 0) and the dial (codes 1 and 2) by `PickShape.codedMesh`; per mark the triangles
  of the marks part whose cell is the mark's (`WeaveShading.cell(at:size:)` of a vertex, `Mesh.subMesh`); the rocks
  part; the nodes part. A hit on the nodes part takes the cell of the hit point: a mark, or a blocker. Shells and bed
  are left out. At most 8 + 16 + 2 = 26 pickables by the rules, 16 in the stored levels *(model)*. `ScenePickCache`
  keeps them per drawn state and detail.
  A beads part or a rocks part counts as one pickable, whatever it holds.
- **Fallback.** `ScenePicker.touchHit` with only sources eligible; with no result `nearestProjectedMesh` over the marks
  with the same radius and the same viewport check.
- **What was open.** The spec modelled only the start states. The model now covers all 515 states, with beads drawn.
- **Result** *(model)*: every source has points where it is the nearest hit, in every state, on every view.

  | 1,016 pairs of state and source | 390 × 844 | 1024 × 768 | 844 × 390 |
  |---|---|---|---|
  | Pairs without an exact point | 0 | 0 | 0 |
  | Fewest exact points; median | 186 (ww-087, state 7, source 1); 450 | 532; 1,425 | 133; 363 |
  | Smallest share of the 44-point circle | 53.5 % (ww-091, state 4, source 0) | 54.4 % (ww-066) | 43.0 % (ww-091) |
  | Circles won under half | 0 | 0 | 1 |
  | Room round the best point: worst | 9.8 points (ww-092, source 1) | 10.8 (ww-100, source 2) | 8.6 (ww-092) |
  | Two-control ball: fewest exact points; room | 184; 6.4 | 409; 9.2 | 99; 5.1 |
  | Two-control ring: fewest exact points; room | 120; 11.3 | 327; 5.1 | 85; 12.0 |

  "Room" is the radius of the largest circle round one touch point in which every point takes the same source (or the
  same control). It says how exact a finger must be.
- **Marks** *(model, 1,841 pairs)*: each is visible in every state on every view; the fewest exact points are 49, 79 and
  20. The room is under 5 points for 182, 126 and 211 pairs, and at the least 2.0 points on the phone and 1.4 in
  landscape. On the 1024 × 768 view 7 pairs (a target of ww-032 and one of ww-070) take no touch within 22 points of
  their centre; their visible points lie farther out. So some marks are hard to hit. They are only read, never moved,
  and the C key and VoiceOver read them. No change is proposed.
- **The host proof** (`WavefrontWeaverReachTests`). For each of the 515 states at 390 × 844 the test compiles the
  snapshot at the lowest detail and asks the real `WavefrontWeaverPicking.pick` at projected triangle centres
  (`PickableSampling`), nearest to the source's centre first, until every source and each control of the 7 two-control
  sources was returned. A separate test then sends one touch-down there to the real controller and checks the control;
  it is installed with the controller, the rest before it. (Corrected at tasks, 2026-12-27.) Marks are checked in the
  100 start states. The other two views run on the three fixture levels at full detail. Expected cost under 10 s
  (estimate). If it is over 12 s, every third level stays in the test, and the text says so.
- **What it does not prove.** A finger's precision, and any state off the stored solutions.

## D7 — Highlight without changing the unselected picture

- **Decision.** Two variant programs, 6 (marks) and 7 (source), as Color Vaults did. They are separate source strings
  with `#define WW_HIGHLIGHT`; the strings of classes 0 … 5 are not edited. Only the part that holds the selection
  changes its class. With nothing selected the part list, the classes, the uniforms and the order are those of
  R03-G18-05, so the picture is the same by construction. The simulator compares five stills byte for byte.
- **Order of drawing.** 5, 0, 2, 7, 3, 1, 6, 4: each variant right after its base class, so a selected source is still
  behind its shells and a selected mark still follows them.
- **Coverage.**

  | Lit | Class | Codes |
  |---|---|---|
  | a source | 7 | 0 … 2 |
  | its ball, during a drag | 7 | 0 … 0 |
  | its dial, during a drag | 7 | 1 … 2 |
  | a mark | 6 | its cell index, once more |

  The marks program computes the cell index anyway (`ww_cell`), so no mesh is coded again. A source whose coding failed
  has no codes and is not lit.
- **Role colours.** The class's own colour: pearl for rings, steel for the quiet frame and the locked hand, the warn
  colour for the burning frame, frosted for the free hand, the source's hue for the oscillator, and the body's own tint
  for ball and block. So the hue does not turn. Roles with an encoded saturation under 0.10 are grey and have no hue to
  compare: both hands, the quiet frame, the rings and the blocks of sources 1 … 3. The block of source 2 (role
  saturation 0.02) would turn by up to 20° at the default gain *(model)*. The twin test holds grey roles at a saturation
  of 0.10 or less.
- **Cap.** The class cap first, then the role is added, then `SelectionHighlight.raisedCap` (0.40). `ringBlaze` has no
  cap and uses `LitShading.saturatedIfWhite`.
- **The blaze** *(model, a small calculation at the authored view)*. A woven ring's top face is predicted to rise from
  0.815 to 0.982 in encoded luminance. A side face that is already white falls to 0.982, but its saturation rises by
  0.076. Between them lies a band, 0.93 to 0.99 before the highlight, where neither value rises by 0.05: 16 % of the
  directions that face the viewer. So SC-007 is judged by the mean per role; for the blaze it rises by about 0.10.
- **All other roles** *(model, 4,000 directions, the constants of R03-G18-05)*. The mean rises by at least 0.12 at the
  default gain and not less at 1.0; the hue stays within 6° for every role that is not grey.
- **Uniform vectors.** 12 + 3 = 15 and 25 + 3 = 28 predicted; the limit is 32; asserted on the simulator.
- **Camera.** `WavefrontWeaverLitDrawing.camera` is already settable. Its flat fallback draws the authored view whatever
  the camera is, so after an orbit the picture and the picking would disagree. `WavefrontWeaverGeometryDrawing` gets the
  same optional camera; nil keeps its R03-G18-04 picture.
- **When the picture is byte-equal.** With no camera set. The controller's camera at the authored view has other near
  and far planes (`SphereFraming.camera`), and another distance in a portrait view.
- **Rejected.** One program with a strength of 0: the compiler may order the arithmetic differently, so equality of bits
  could not be argued. A second highlight pass: more draw calls and depth ties.

## D8 — Pacing the drawing

- **Decision.** `WeaveDrawnState` = level fingerprint, lattice state and highlight. `WavefrontWeaverFrameDriver` owns
  one `DrawnStatePacer<WeaveDrawnState>` and the lit drawing. Per frame it takes the wanted state and passes the answer
  on. Camera, beat, gain and both Reduce settings are passed on every frame without pacing.
- **Why the highlight is inside.** A selection raises a part's luminance. With Tab held down, two sources could blink at
  the key repeat rate. One pacer bounds state and highlight together.
- **The price.** A drag selects at 10 points. If its preview comes within the next 10 frames it waits for the rest of
  them, at most 167 ms at 60 frames per second.
- **A new level** needs a new drawing. The driver keeps its pacer and swaps the drawing only when ready, so a level
  change is spaced too. The input view gets the new level, snapshot and play in the same frame, not before: a new
  controller frames its orbit by the snapshot it is given, and the old picture would be the wrong one.
- **Rejected.** Two pacers: together they allow twice the changes in one place. Pacing the camera: it would stutter.

## D9 — Fixtures

- `SceneTests/Fixtures/interaction-transcripts.json`, schema 1, sorted keys; form as Color Vaults' file. It holds the
  viewport 390 × 844 (a transcript may name another), the default settings and 41 transcripts, each with an optional
  `setup` list of actions:

  | Kind | Level and way | Count |
  |---|---|---|
  | touch | the table of SC-001 | 16 |
  | ring | ww-001 on 1024 × 768: ±1 along the ring | 2 |
  | opposite | ww-021: −x after an orbit by π (two drags of 300 points) | 1 |
  | interrupted | ww-021, a drag along −x: second finger; system cancel; undo, with one accepted move as `setup` | 3 |
  | camera | ww-001 and ww-081: orbit past both pitch limits; pinch past both distance limits; double tap | 6 |
  | refusal | the table of SC-005, forged actions included | 12 |
  | blocked | ww-062, a drag from source 0 | 1 |

  The undo transcript expects the undo as its only action; the camera transcripts expect none. A changed play, a changed
  view size and a command before the 10 points are unit tests beside them.
- A step names a part ("ball 0", "ring 0", "mark 1"), never a coordinate. The test resolves it to a projected triangle
  centre that an independent ray test names as that part. A drag is given in drawn steps along an axis, or in points of
  dial travel.
- Expected values are actions, steps, final fingerprint, cues and texts. The digest is `WavefrontWeaverReplay.digest`
  over the action lists in file order. It starts as RECORD.
- Independent side: brute-force ray against every triangle (`SceneTestGeometry.triangleEntry`), the rules of
  `WavefrontWeaverField`, and an angle rule written a second time with `atan2`.
- The 64 points of SC-002 are the cell centres of an 8 × 8 grid over the projected scene box, inside the viewport.
- Impossible plays use `r03-g18-cx-parity` of R03-G18-01, rebuilt in the tests.

## D10 — Keys, elements and texts

- A movement key on an anchored source, or a turn key on a locked dial, gives `lockSource` and the reason text and sends
  nothing. The recorded games do the same. `anchoredSource`
  and `lockedPhase` are proven with forged actions.
- Every command first ends a carry (D3).
- Order of checks for a movement key: something selected, one layer, ended play, anchored, then the action. For a turn
  key: something selected, ended play, locked, then the action.
- Tab, C and their Shift forms and `activate` read what they select. An adjustment or a named move selects its source
  first.
- On a mark, a movement or turn key says "Select a source first".
- `actions` of an element: the moves of its lattice in the order +x, −x, +y, −y, +z, −z, then the four history names.
- Every reading comes from `WavefrontWeaverField`; colours are never named. Numbers start at 0 as in the Core's texts. A
  forbidden cell reads its arrivals as a target does, because the player has to find out which wave to spoil.

## D11 — The interaction's identity

A source is moved through a small lattice or tuned by a dial, and whole wave shells and their meeting points answer
before the finger lifts. The shader
sign is a lit source inside its own translucent shells.
