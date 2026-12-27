# Research: R03-G17-06 — Photon Orchard touch and spatial interaction

Written 2026-12-27 from the sources at commit `a530b478a`. "(model)" marks figures of Python models that use the
stored curriculum and simplified shapes (lanterns without bevels, exact spheres). They were run for this plan and are
predictions until the probe or a test repeats them. No build, test or simulator was run.

## D0 — Planning probe (to run at implementation)

A temporary test file, `PhotonOrchardInputPlanProbe.swift`, prints from the real meshes:
1. ring extent, least and median, on 390 × 844, 844 × 390 and 1024 × 768 (model: least 12.41, 9.92, 19.54);
2. for the six fixture prisms (po-001 0; po-021 0; po-041 0, 1; po-081 1, 3): a visible point of the prism at least 9
   points from the ring's centre, and one nearer than 8. The model finds 52 … 284 of the first kind on a 2-point grid;
3. pickables per level, whether the foliage part always divides by the leaf count, which leaf each leaf cell picks;
4. index bytes of the largest pick list;
5. the three stacked points of SC-002;
6. the highlight rises of D5 per class, hue and tier;
7. for prism 0 of po-001 after an orbit by π: ring extent, sense and a visible point at least 9 points from the centre;
8. the judgement of the start of `r03-g17-cx-loop` by the Swift core: `unripe:::0` is expected (D8).

Items 7 and 8 were added at tasks. (Corrected at tasks, 2026-12-27.)

If a real-mesh figure contradicts the spec's "(model)" figure, the probe wins and the spec is corrected.

**Measured 2026-12-27** (check `probe`, real meshes of all 100 levels at their starts; the file was then deleted):
1. least and median extent 12.37 and 16.02 on 390 × 844, 9.89 and 14.71 on 844 × 390, 19.47 and 28.98 on 1024 × 768,
   180 rings each: all above 8, within 0.08 of the model; every sense is +1;
2. visible points at least 9 points from the centre and nearer than 8: po-001 prism 0 284 and 45; po-021 0 115 and 46;
   po-041 0 70 and 45; po-041 1 90 and 45; po-081 1 63 and 45; po-081 3 51 and 45;
3. at most 16 pickables (po-085; the bound was 34), no whole-part blocker in place of a failed cut, and all 120 leaves
lie
   in their own cell;
4. at most 109,728 index bytes (po-092);
5. all three exist: prism 1 before lantern 1 at (158, 370), 8 points; leaf 0 before prism 4 at (158, 406), 7 points;
   prism 3 behind a beam at (170, 414), 13 points of a 4-point grid;
6. least mean rise at gain 0.5: 0.092 for a lit body, at least 0.12 for every other class but the ripe crystal, which
   has its own rule (`PhotonOrchardHighlightTwinTests`);
7. po-001 prism 0 after the orbit: extent 19.81, sense −1, 185 points of the first kind;
8. `r03-g17-cx-loop` starts as `unripe`, no dark and no bruised fruit, beam 0 lost, as expected.

No figure of the spec is contradicted.

## D1 — Twist ring about (1, 1, 1)

**Decision.** `RingTwist(centre: cell centre, axis: (1, 1, 1), radius: 0.40 · √(2/3), camera:, viewport:,
minimumExtent: 8)`, then `usable(at: touch, touchRadius: 8)`; nil gives screen +x for the whole gesture. During a
ring sweep, `RingTwist.travel` gives 0 for a move that ends within 8 points of the centre.

**Why +1 is counter-clockwise.** The rule's direction order is +x, +y, +z, −x, −y, −z, one step being +1. In world
coordinates these are (1, 0, 0), (0, 0, −1), (0, 1, 0), (−1, 0, 0), (0, 0, 1), (0, −1, 0). Seen along (1, 1, 1) they
are six points of a circle at equal steps of 60°, and the order runs counter-clockwise. `RingTwist.travel` counts
motion counter-clockwise about its axis as positive when the axis faces the eye, and turns the sign when it faces away.

**Proof by model**, 180 turnable prisms at their starts, authored view:

| Check | 390 × 844 | 844 × 390 | 1024 × 768 |
|---|---|---|---|
| ring found (extent ≥ 8) | 180 of 180 | 180 of 180 | 180 of 180 |
| least extent, points | 12.41 | 9.92 | 19.54 |
| axis faces the eye (`sense` +1) | 180 of 180 | 180 of 180 | 180 of 180 |
| counter-clockwise 60° arc at 40 points gives travel | +41.89 always | +41.89 always | +41.89 always |
| moving from pointer place h to h + 1 gives positive travel | 1,080 of 1,080 | 1,080 of 1,080 | 1,080 of 1,080 |
| six pointer places in counter-clockwise screen order (spec's model) | 180 of 180 | 180 of 180 | 180 of 180 |

The model rewrites `RingTwist`'s arithmetic; it does not call it. The host test repeats the last two rows with the real
type on all 180 prisms. That is cheap: no mesh is needed.

**Other views.** Over 144 orbit views of prism 0 on each of four levels the ring always exists, and the sense is −1 in
64 … 72 of them (model). There the finger goes clockwise on screen for +1, which is the same motion in the world. This
agrees with the spec's edge case; the preview shows the result.

**Rejected.** A 22-point least extent (6 of 180 prisms on a phone would use the ring); the vertical axis of Color
Vaults (it moves only four of the six directions); a screen-only circle (the sense would flip when the player orbits).

## D2 — Picking

**Decision.** One call of `ScenePicker.touchHit` over the list of data-model.md. The reach is limited to ids
100 … 399.

**Which snapshot.** The drawn one. A drawn change can wait up to 9 frames, so the play's snapshot may show a pointer the
player does not see yet. The caller passes the drawing's `litContent`. The plan of R03-G18-06 has the same rule.

**The ground.** `touchHit` returns a surface hit at once and looks for the nearest object only when nothing was hit
(`ScenePicker+TouchPick.swift:57`). The spec's count of 35 pickables includes the ground, but its edge case demands
that the reach still works over it. Both hold when the ground is in the list only while the eye is below the slab's
top. Then it hides what is above, as seen, and reads as empty space. The pick cache keeps the list without the ground,
because the snapshot does not change when the eye moves.

**Leaves.** The foliage part is a merge of equal tufts, so L2 cuts it. A part that does not divide joins the blocker.

**Uncoded parts.** `OrchardPartCodes.coded` returns a mesh and a reason. With a reason, a merged part is named only when
the level has one such object. A blocker therefore replaces at least two pieces, and 34 pickables without the ground
stay
the bound.

**Expected answers on the 8 × 8 lattice** (390 × 844, authored view, reach 22; model; surface / reach / nothing): po-001
26 / 38 / 0, po-061 18 / 29 / 17,
po-081 15 / 26 / 23. A picker without the reach fails 38 points on po-001 alone.

**Rejected.** Depth from the GPU (not host-testable); nearest projected centre (656 of 29,102 points wrong; model).

## D3 — Camera and the order of the bodies

**Read in the source.** `PhotonOrchardLitDrawing.hand(_:)` takes the eye of the authored camera (line 380), sorts the
bodies with `OrchardPartCodes.bodyOrder` and hands one list to `LitPartDrawing.update`. `drawLit` computes the authored
camera again (line 421). `LitPartDrawing` keeps the handed order inside a class and never sorts.

**Decision.**
- `camera` with a change handler: when it is set, compute the order from the new eye; if it differs from
  `bodyIndices`, replace the bodies' places in the kept list and call `parts.update`. `update` marks the list for the
  next sync, which compares keys, classes and meshes; the same ones build nothing.
- `hand` and `drawLit` use `camera ?? authored`. A camera whose eye is not finite counts as nil.
- The backdrop's centre uses the same matrices, so the backdrop follows the orbit.
- The flat drawing gets the camera in three places: when `unlitDrawing()` makes it, when a snapshot is handed over and
  when the camera is set.

**Test.** After an orbit to the opposite side the internal `bodyIndices` equals the far-to-near order of an independent
sort in the test, and `partBuilds` is unchanged. The unselected frame with `camera = authored` equals the frame with
nil. A fallback forced after an orbit draws with the orbit's camera.

**Rejected.** Sorting per frame in `drawLit`; per-triangle sorting (bodies are convex and do not cross).

## D4 — How the highlight is drawn

**The trap.** Color Vaults moves the selected part to a variant class drawn after the others. Its parts are opaque.
Photon Orchard's bodies are translucent, and their order holds only inside one class, so a body moved to another class
is blended last even when it stands behind.

**Decision.** For a highlighted kind the drawing hands a second copy of all its parts with `variant: true` and the
variant class. The draw order names the variant instead of the base. All bodies are then blended in one class, in the
same order, and only the selected one has strength above 0.

**Cost.** First prism highlight: two programs and at most 16 small renderers (8 bodies, 8 pointers). First fruit or
lantern highlight: one of each. Later selections: uniforms only. A turn rebuilds the turned pointer twice while the
copies exist.

**Rejected.**
- *Switching the class of all bodies on each selection*: up to 16 renderers retire per change; the shared limit is 16,
  after which everything is released and every program compiled again.
- *One more uniform in the recorded programs*: their text changes, and the claim "bit-identical" would rest on the
  compiler.
- *Variants from the start*: five recorded stills and the build counts of R03-G17-05's tests would change.

**Class numbers 10 … 13.** 9 is taken by the recorded test of the unknown class
(`programSource(classIndex: OrchardProgram.allCases.count)`), which also forbids new cases in `OrchardProgram`.

## D5 — Highlight colour and its twin

**Decision.** The rule of the recorded games, on the result of `colour(…)`; roles and coverage in data-model.md.

**Model** (472 normal and view samples per hue-less class, 5,664 per hued class; `fruitGlow` 1.0 unless stated):

| Class | Least rise of encoded luma, gain 0.5 | Gain 1.0 |
|---|---|---|
| prism body, lit, over a background (opacity 0.5; mean over faces) | 0.090 | 0.090 |
| the same, seen through one more body | 0.045 | 0.045 |
| prism body, dark | 0.142 | 0.142 |
| pointer, turning / pinned | 0.128 / 0.372 | 0.128 / 0.372 |
| badge | 0.110 | 0.105 |
| lantern | 0.151 | 0.153 |
| dark crystal | 0.223 | 0.323 |
| bruised crystal | 0.120 | 0.117 |
| ripe crystal | see below | see below |

**What this means for SC-007.**
1. *A lit body behind another body* rises by about 0.045, under 0.05. The criterion is the mean over the whole object,
   which includes the pointer (0.128 or more). The still test prints both numbers; the three fixture prisms are chosen
   by the probe so that the body is in front.
2. *Hue within 15°* cannot hold for the final colour of a lantern: its film and white specular light move the mean hue
   by up to 51° (model). Color Vaults measures the hue on the **added
   light** (highlighted − plain, linear). This plan does the same: at most 1.2° for all classes at gain 0.5 (model).
   At gain 1.0 a lantern reaches 25.1° where the raised cap also scales the plain colour down. The 15° rule is
   therefore asserted at the default gain, and the figure at 1.0 is printed.
3. *Near-grey roles* (frosted, steel): the added light has saturation at most 0.087 (model; limit 0.25). That figure
   covers the pointers only. (Corrected at implement, 2026-12-27.) On a prism body with a film the sum passes 0.40, the
   cap scales the film down with everything else, and highlighted minus plain then has the film's complementary colour:
   up to 0.721 at gain 0.5 in the twin, although nothing coloured was added. Ruling: such a body is judged by its final
   colour. Its saturation, 1 − least ÷ greatest channel, is at most the larger of the plain colour's and the role's:
   the ratio least ÷ greatest of a sum is never below the smaller ratio of its parts, and the cap scales all channels
   alike. Without a film (tier 3) a body adds light of saturation at most 0.062 and keeps the 0.25 limit. *Rejected:*
   a wider limit, which would let a real tint through; a cap on the added light alone, which breaks the shared rule.
4. *The ripe crystal* is judged per sample: luma, or saturation where the white rule applied.

   | `fruitGlow` | Gain 0.5: samples below 0.05, hues | Gain 1.0 |
   |---|---|---|
   | 0.8 | 0 | 615, hues 2 … 6 |
   | 1.0 | 65, hues 3 and 4 | 1,208, hues 3, 4 and 5 |
   | 1.2 | 303, hue 3 | 303, hue 3 |

   For these hues the pure role is almost the colour the crystal has already. 47 of 100 levels hold a fruit of hue
   2 … 6, 37 of them one of hue 3, 4 or 5; their fruit glow runs from 0.80 to 1.18 (stored curriculum). 7 of 163 fruits
   are ripe at the start (model). The badge above the crystal always rises (0.105 or more) and
   the reading is announced, so the selection is never invisible. It is weak exactly with Increase Contrast. Ruling O1
   of the plan accepts this for hues 2 … 6; the twin test pins the exceptions by hue, gain and fruit glow.
   The nine stills do not meet this case: the fruits of po-001, po-041 and po-081 are dark at the start.

**Glow.** The raised cap 0.40 lies above the glow's soft start 0.275 (0.55 · 0.5) and below its threshold 0.55, so a
highlighted object gets a faint halo at tiers 0 … 2. Accepted: it marks the selection. Parity with the twin is measured
on the lit target before the glow, as R03-G17-05 does.

**Uniforms.** Three more scalars: at most 25 declared vectors, limit 32. The simulator test counts the active ones.

**What the nine stills show** (iOS 27.2, gain 0.5, 2026-12-27, looked at by the lead). The selected object is found at
once in each, by brightness and not by colour:
- po-001: the prism is an even light grey square while its bands were dark before; the fruit is a bright body with its
  leaf against the dark one of the other pictures; in the preview the turned prism is light and the beam reaches the
  fruit, which blazes, so the picture shows the outcome of the turn before the finger lifts.
- po-041: the prism beside the lantern turns light grey, its unselected neighbours keep their dark bands; the fruit at
  the edge doubles its brightness; in the preview the beam's bend has gone from the turned prism.
- po-081: prism 1 stands out among four small ones; the upper green fruit is the brightest body off the beams; in the
  preview the beam leaves the turned prism to the right.

## D6 — Drawn-state spacing

**Decision.** The controller offers `drawnState(play)`; the caller owns a `DrawnStatePacer<OrchardDrawnState>`. The
state is the level's fingerprint, the setting and the selection together, so a new selection and a new preview in the
same frame are one change. The fingerprint is needed because two levels can have equal directions and no selection.

**The shared type** is contract L1 of R03-G18-06. This gate uses `init(spacing:)` with its default 10,
`state(at:wanted:)`
once per frame and `isReady(at:)` for replays and hints; `record(_:at:)` serves blends and is not used. The same frame
index means no time has passed. A lower one keeps the drawn state and counts the 10 frames afresh from it.

**A new level** needs a new drawing. The caller keeps the pacer and swaps the drawing, and with it the level, snapshot
and
play of the input view, only when the pacer returns the new level's state.

**Frame rate.** Six changes in 60 frames are three flashes a second only at 60 frames per second. The caller's index
counts at that rate; a faster display scales it.

**Tests that wait for R03-G18-06**
- host, `PhotonOrchardPacingTests`: 120 frames, the wanted state alternating between (dark, prism 0) and (solved,
  prism 0) of po-001. Changes at least 10 frames apart, at most ⌊59 ÷ 10⌋ + 1 = 6 in any 60 frames, last state reached
  within 10 frames. A second script changes between two test levels with equal directions and no selection: the change
  waits its 10 frames;
- iOS 27.2, `PhotonOrchardPacingFlashTests`: the same 120 frames drawn at 128 × 128 and counted with `FlashCounter`: at
  most 3 flashes per region in 60 frames. The beat runs, because it adds to the swing.

**Everything else is independent of it.** `drawnState` is tested in the interaction suite.

**Rejected.** A pacer inside the drawing: a refused snapshot and a waiting one would look the same to its caller.

## D7 — Lifts

- **L2, L3, L4, L5** and the repair commit of the recorded twist games: contracts/shared.md.
- **`noHighlight` is not lifted.** Six games write the pair "strength 0, whole part" in two shapes. The shared
  constants are already used; what repeats is one line. A shared `HighlightUniforms.none` would need edits in six
  recorded drawings, their simulator proof and the five manifests of the packaged ones. Photon Orchard adds no copy: its
  coverage is an optional range, and nil writes `HighlightUniforms.set(program, strength: 0)`. The unwritten
  `u_highlightCodeHigh` does not matter, because coverage is 0 whenever the strength is 0.
  This is a judgement under rule 13; if the lead rules for the lift, it belongs in a gate that already opens those
  drawings.
- **L1** is not built here.

## D8 — Fixtures

`interaction-transcripts.json`, schema 1, sorted keys, no coordinates, no seed (nothing is random):
- header: `schema`, `viewport` [390, 844], `stepTravel` 24;
- transcript: `name`, `kind` (plus, long, returned, minus, screen, opposite, interrupted, pinned, refusal, camera),
  `level`, `note`, optional `setup`
  (actions the Core plays first), `intent` {prism, direction}, `steps`, `expect`;
- step `op`: `pointer` {id, phase, at, t} with `at` "prism k", "prism k centre" or "here"; `sweep` {prism, direction,
  path: ring, right, left or back, points, t, optional `pending` and `selection`}; `drag` {by, t} and `pinch` {factor,
  t},
  both from empty space; `doubleTap` {t} on empty space; `cancel`; `command` {name}; `tick` {n};
  `forge` {action: "p0 +1 5"}, a raw rule action with its tick that no control can send, as in the Color Vaults file.
  The refusals unknownPrism, badDirection, staleTick and pinnedPrism need it (corrected at tasks, 2026-12-27);
- `expect`: `actions` ("p0 +1 1"), `moves`, `fingerprint`, `cues`, `texts`, `cameraMoved`.

| Kind | Levels and prisms | Number |
|---|---|---|
| plus, long, returned | po-001 0, po-021 0, po-041 0, po-081 1 | 12 |
| minus | po-001 0, po-021 0, po-041 1, po-081 3 | 4 |
| screen | po-001 0, right and left, from within 8 points of the centre | 2 |
| opposite | po-001 0: +1 after an orbit by π (two drags of 300 points) | 1 |
| interrupted | po-001 0, each after a sweep to +1: second finger; system cancel; undo, with one accepted turn as `setup` | 3 |
| pinned | po-081 0 | 1 |
| refusal | po-001 for seven reasons (levelEnded after a solving commit); po-081 0 for pinnedPrism, as a raw rule action; `r03-g17-cx-twin` of the Core tests, rebuilt, for levelEnded on an impossible play | 9 |
| camera | po-001 and po-081: orbit past both pitch limits, pinch past both distance limits, double tap | 6 |

"Opposite" names the kind only: the orbit turns the yaw by π and keeps the pitch, so the eye is not in the opposite
octant (its line is about 124° from the ring's axis; model). The transcript checks the travel along the ring and the
action +1, not the screen order (corrected at tasks, 2026-12-27).

**The text of a lost beam alone** uses `r03-g17-cx-loop`, rebuilt, at its start (−y; beam 0 leaves the lattice, the
fruit is ripe). No start, target or state up to three single turns from a start of the 100 stored levels has it (model).
The probe confirms the start with the Swift core. If it is not lost-only, the same level after three turns of prism 0 by
−1 (+y, a loop) takes its place: the recorded Core test `PhotonOrchardPlayTests.swift:803` pins that state as
`failedCommit:unripe:::0` (corrected at tasks, 2026-12-27).

Together 38 transcripts. The undo transcript expects the undo as its only action; the camera transcripts expect none.
Taps are not transcripts: they are tested with the picking points of SC-002.

A named point resolves to a surface point of the prism that the test's own ray test calls visible, "empty space" to a
point that hits nothing. "prism k" lies at
least 9 points from the ring's centre, "prism k centre" within 8. The test expands a sweep into moves along the
projected ring, so a change of framing does not break the file.

The digest combines `PhotonOrchardReplay.digest` of all 38 transcripts in file order. It starts as "RECORD" and is
pinned
after two agreeing host runs. No mesh digest enters it, so debug and release agree.

**Independent sides**: the expected action lists, moves and judgements come from a Python re-reading of the rules (for
example: po-001, prism 0, +1 solves the level; model); fingerprints are recorded from the Core. The ray test and the
far-to-near sort are written again in the tests.

**Test time.** Snapshots of five levels and 192 lattice points; target at most 30 s, no wall-clock assertion.

## D9 — Commands, texts and accessibility

- The three selection cycles use `SceneSelectionCycle.next(count:current:forward:)`.
- A selecting command and VoiceOver's activate select and announce the reading.
- An adjustment on an element selects its prism first, then runs `turn`. A pinned prism answers with cue and text, also
  on
  an ended level: the pinned check comes before the ended check, as in the shared touch flow.
- Every command first ends a running sweep (plan §Commands during a touch).
- Failed-check texts follow the judgement: the first dark fruit, else the first bruised fruit, else the first lost beam.
- `highlightGain(_:increaseContrast:)` keeps the rule in tested code; the caller reads the system setting.

## D10 — What Color Vaults and Photon Orchard do not share

The two controllers look alike because both sit on `TwistTouchHandling`. What repeats is glue between game types and
the shared flow: the switch over events, `accepted`, `rejected`. A shared version would need the action, selection and
text types as parameters and would hold no rule. It is left for a later refactoring gate, not decided here.
