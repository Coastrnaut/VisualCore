# Feature Specification: R03-G08-04 — Phase Prism: procedural geometry scene compiler

**Feature Branch**: `r03-g08-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`)

**Created**: 2026-12-10

**Status**: Draft

**Ledger gate**: R03-G08-04 (migration ledger, game feature of experience R03-G08) · FR-R03G0804-###,
SC-R03G0804-###, T-R03G0804-###

**Input**: the archived R03-G08-04 `/speckit-specify` prompt (round3.md:8861) with the canonical overrides of the
invocation. Feature contract: "Generate all mesh geometry in code with bounded vertices, manifold rules and context
ownership." Hero art: interference beads light up along crystal facets; analytic oscillators, Fourier curve meshes,
interference heightfields and emissive colour. Math basis of this game (R03-G08-01): a crystal of 2 … 6 lanes and
1 … 8 layers; a chamber joins lanes l and l + 1 in one layer, and a packet of harmonic h sees the phase
(h · arm + dial) mod 4 there; `QuarterTurnOptics` gives every packet's exact intensity on every facet as a numerator
over 4^k after layer k, and each layer's numerators sum to 4^k.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds targets to `Packages/ExperiencesRound03` for experience R03-G08 only. It
  adds no app target, bundle identifier, scheme or store listing, and the app does not link the experience before its
  integration gate X-R03-G08. The experience is premium; entitlement comes from the shared purchase controller, and
  nothing in this feature touches it.
- **No new renderer and no GL context in the compiler.** The scene compiler is pure CPU code. Geometry is drawn
  through the existing OpenGL ES → ANGLE → Metal path with the shared adapters of VisualCoreRendering; this feature
  draws its meshes with the shared Lambert part drawing only, to prove the geometry. Emissive light, interference
  shading and animation (the visual signature) belong to R03-G08-05 and later.
- **Device-only items:** frame time and memory on D1–D3 (after ImplementationLock-100). **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G08-02 (pass 2026-12-10): `PhasePrismSolver` (fewest-move witness, uniqueness certificate over the
    adjustable space) and `PhasePrismReplay` (digest, actions, verify, certificate check).
  - R03-G08-03 (pass 2026-12-10): the 100-level curriculum (pp-001 … pp-100, five bands of 20), a bundled resource
    with a pinned digest; each entry has a level, its target setting, its witness moves and a palette name (quartz,
    citrine, amethyst, sapphire, opal).
  - Earlier: R03-G08-01 `PhasePrismLevel` (lanes, layers, chambers {lane, layer, arm 0 … 3, phase 0 … 3, adjustable},
    packets {source, harmonic, allowed, beads}, traps, budget, `certifiedImpossible`), `PrismSetting`
    (phases per chamber, harmonics per packet), `PhasePrismCrystal` (`seenPhase`, `readout`, `judge`,
    `physicalJudge`), `PhasePrismPuzzle` and `PhasePrismPlay`.
- **Shared features reused (never forked):** R03-F04 geometry in VisualCoreScenes (`Mesh.band`, `Mesh.sphere`,
  `Mesh.capsule`, `Mesh.bevelledBox`, `Mesh.revolution`, `Mesh.tube`, `Mesh.merged`, `Mesh.translated(by:)`,
  `Mesh.validate`, `Mesh.digest`, `MeshBounds.sphere(enclosing:)`, `SphereFraming`); the scene helpers lifted by the
  earlier round-three games (`SceneMeshBuild`, `SceneRowPlan`, `MeshOutline`); R03-F06 `BatchPlanner` and the Round 3
  `FamilyBudget` table (family "Wave mathematics", tiers 0 … 3); the shared `ProjectedCoverage` (VisualCoreScenes)
  and `PartMeshDrawing` (VisualCoreRendering); the scene and still patterns of Bessel Fountain (R03-G07-04).
- **Reuse rule (owner ruling 2026-12-03: maximal logic in VisualCore):** any helper that a second game would copy goes
  to VisualCore with tests and an API baseline update; a helper that only this game needs stays in the game.

## Clarifications

### Session 2026-12-10

These were answered autonomously under the owner's standing delegation, starting from the recommended option. The
facts were checked read-only:
- `Mesh.band(inner:outer:bottom:top:segments:)` (MeshPlacement.swift) is the closed solid of revolution of a rectangle
  about +y: a solid cylinder when `inner` is 0 (2 (s + 1) + 2 vertices), else a band (5 (s + 1) vertices, closed after
  the weld by position).
- `Mesh.sphere(centre:radius:segments:)` is closed with 4s² + 1 vertices; `Mesh.capsule(from:to:radius:segments:)`
  is a closed capsule about any axis; `Mesh.bevelledBox(size:radius:segments:)` is closed after welding by position;
  `Mesh.merged` concatenates. No shared builder rotates a mesh, so every oriented piece here is a capsule (any axis)
  or a piece of revolution about +y.
- `SceneMeshBuild.closed(_:as:_:)` builds and validates a part with closure required; `SceneRowPlan.firstFitting`
  steps down detail rows from the tier until the batch plan fits and throws `budget(tier:vertices:)` when the last
  row does not.
- The "Wave mathematics" budgets are (instances, draw calls, vertices) tier 0: 4,096, 48, 262,144; tier 1: 2,457,
  48, 157,286; tier 2: 1,433, 48, 91,750; tier 3: 819, 48, 52,428.
- `PhasePrismCrystal.seenPhase(level, setting, chamber:packet:)` is (h · arm + dial) mod 4;
  `readout(level, setting, packet:)` gives an `OpticsReadout` whose `numerator(layer:lane:)` lies in 0 … 4^layer and
  whose rows each sum to 4^layer; `judge(level, setting)` gives a `PrismJudgement` with `canonicalText`;
  `PhasePrismPuzzle(level:).isBoard(_:)` is the board test. The curriculum's levels have at most 6 lanes, 8 layers,
  9 chambers (5 adjustable), 3 packets, 10 target beads and 6 traps.

- Q: Where does the crystal sit in world space? → A: y up, centred on the origin. Lane l lies at
  x = l − (lanes − 1) ÷ 2 (spacing 1.00); facet row k (k = 0 the entry row above layer 1, k = 1 … layers the facets
  under layer k) lies at y = 0.90 (layers ÷ 2 − k); a chamber of layer k sits halfway between rows k − 1 and k.
  Packet p lies at depth z = 0.44 (p − (P − 1) ÷ 2) for P packets. The frame and chambers stand on a back plane at
  z = −0.80, behind every packet. Rejected: spacing scaled to the level's size (equal lanes would differ between
  levels); packets at one depth (counterexample 2).
- Q: Which meshes make the frame, the chambers, the sources, the light, the rings and the cages? → A:
  - **Frame:** per lane a guide, a bevelled box 0.12 × (0.90 · layers + 0.60) × 0.12 (bevel 0.03) at (x_l, 0, −0.80).
  - **Chamber:** a body, a bevelled box 0.70 × 0.16 × 0.16 (bevel 0.04) at its place on the back plane; `arm` arm
    marks, spheres of radius 0.05 in a row above the body (spacing 0.15, centred, y + 0.14); a hub at the body's front
    (z + 0.16), a sphere of radius 0.06 when adjustable and a bevelled cube of 0.12 (a lock) when fixed; a pointer, a
    capsule of radius 0.035 from the hub 0.16 towards up, right, down or left for dial 0, 1, 2, 3 (quarter turns
    clockwise from up as seen from the front).
  - **Source:** above its lane at row 0 and its packet's depth: an emitter sphere of radius 0.10; `harmonic` marks,
    spheres of radius 0.035 stacked above it (spacing 0.09, from y + 0.17); a packet whose harmonic may change also
    wears a collar, the band 0.12 … 0.15 × −0.02 … 0.02 around the emitter.
  - **Light:** for each facet (layer k ≥ 1, lane) with numerator n > 0, a sphere at (x_lane, y_k, z_p) of radius
    0.05 + 0.11 √(n ÷ 4^k) (area grows with intensity; 0.16 at full, at least 0.05 for the dimmest); no sphere at
    n = 0.
  - **Ring:** around each target bead, the band 0.17 … 0.20 × y_k − 0.03 … y_k + 0.03 at its packet's depth.
  - **Cage:** around each trap, four vertical capsule bars of radius 0.025 from y_k − 0.22 to y_k + 0.22 at
    x_lane ± 0.22 and z = ± (0.44 (P − 1) ÷ 2 + 0.22), enclosing every packet's facet there.
  Rejected: a flat dial disc (the shared builders have no rotation; a disc about +y is edge-on to the camera); colour
  for fixed or adjustable (counterexample 2); light radius proportional to n (the dimmest facets vanish).
- Q: What detail does each tier use, and does the largest scene fit? → A:
  - **Detail rows** (sphere segments, band segments, capsule segments, bevel segments): tier 0: 6, 48, 4, 3; tier 1:
    5, 36, 3, 2; tier 2: 4, 24, 3, 2; tier 3: 3, 16, 2, 1.
  - **Estimate** for the largest level the rules allow (6 lanes, 8 layers, 24 chambers each of arm 3, 3 packets with
    every facet lit, 24 rings, 12 cages) at tier 0: about 24,300 (light, 144 spheres) + 22,000 (chambers) + 5,900
    (rings) + 4,800 (cages) + 3,300 (sources) + 900 (frame) ≈ 61,000 vertices; at tier 3 about 19,000, below tier 3's
    52,428. The planning probe measures the curriculum's largest scene; the step-down exists for safety and is tested
    with a reduced budget. Rejected: a fixed share of vertices per tier.
- Q: What exactly is recorded, and what is the digest? → A: per chamber: index, dial and seen phase per packet; per
  light part: the packet's harmonic and every numerator (layers × lanes, row-major); per ring: packet, layer, lane,
  numerator and full (numerator = 4^layer); per cage: trap, layer, lane, lit and the first lighting packet (−1 when
  dark); the scene's judgement text. The digest is SHA-256 over the header "pp-scene 1\n<tier> <detail row>\n" and,
  per part, "<kind> <index> <mesh digest> <records>\n". Rejected: digesting floats of the records (they are integers).
- Q: Where do the pieces live, and how are stills captured? → A:
  - A new pure target `PhasePrismScene` (host-testable; it depends on PhasePrismCore, VisualCoreScenes and
    VisualCoreMath) holds the snapshot, detail table, compiler and level cache.
  - A new iOS target `PhasePrismExperience` holds the drawing on the shared `PartMeshDrawing`, with test targets
    `PhasePrismSceneTests` (host and simulators) and `PhasePrismExperienceTests` (simulators).
  - Stills: pp-001, pp-021, pp-041, pp-061 and pp-081 at their target settings, tier 0, drawn off screen at 256 × 256
    with `SphereFraming.authoredCamera` of the scene's bounding sphere. The test prints
    `PROBE still <id> <runtime> sha256=<hex>`; with `VC_WRITE_STILLS=<folder>` it also writes PNGs, committed under
    `docs/apps/phase-prism/stills/<runtime>/`. Coverage uses the shared `ProjectedCoverage`. Colour roles (linear
    RGBA, shared Lambert `MeshRenderer`, clear black): frame (0.70, 0.78, 0.92, 1), chambers (0.80, 0.84, 0.96, 1),
    sources (1.00, 1.00, 1.00, 1), light (1.00, 0.90, 0.55, 1), rings (0.55, 0.85, 1.00, 1), cages (0.95, 0.55,
    0.55, 1).
  - The four-bar cage and the row of marks were candidates for VisualCore; the plan's copy check (research D0) found
    only two-line loops over shared primitives in the other games, so nothing is lifted.

## Product meaning

The player looks into a crystal: upright lanes of glass, one per lane of the level, stacked in layers. Between two
neighbouring lanes, in some layers, sit chambers; each one shows its arm length and the quarter turn its phase dial
points to, and whether the player may turn it. Light packets enter at the top of their lanes; each packet's light is
drawn as glowing beads on the facets under every layer, as large as that packet's exact intensity there, so the
player sees the light split, swap and recombine. Target beads are rings around the facets a packet must light at full
intensity, and traps are cages around the facets no packet may light. This feature turns the game's exact truth
(level and setting) into the meshes that show it and records with every facet its exact intensity, with every target
bead whether it is full and with every trap whether it is lit, so what the player sees always matches what the judge
decides. The meshes are made in code from the level's numbers, stay inside a fixed vertex budget on every quality
tier, are closed and well formed, and are the same on every platform.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every level becomes a scene (Priority: P1)

For any curriculum level at any board setting, the compiler produces one scene: the crystal frame, one part per
chamber, one source per packet, one light part per packet, the target rings and the trap cages (when the level has
traps).

**Why this priority**: without the scene nothing can be shown; every later visual feature builds on it.

**Independent Test**: compile all 100 curriculum levels at their start and target settings on every tier and check
the part, chamber, light-bead, ring and cage counts against the level and its readout.

**Acceptance Scenarios**:

1. **Given** a level of C chambers, P packets, B target beads and T traps, **When** it is compiled, **Then** the scene
   holds 1 frame part, C chamber parts in chamber order, P source parts and P light parts in packet order, 1 ring part
   holding B rings and 1 cage part holding T cages when T > 0 (none when T = 0), each tagged with its kind and index,
   in that order.
2. **Given** a setting, **When** compiled, **Then** each light part records, for every layer 1 … layers and lane, the
   numerator equal to `PhasePrismCrystal.readout(level, setting, packet:)`, and holds one light bead exactly on each
   facet whose numerator is above 0 and none elsewhere.
3. **Given** one dial step of one chamber or one packet, **When** the scene is compiled again, **Then** only that
   chamber's or that source's part, the light parts and the ring and cage records may differ; the frame, the ring and
   cage meshes and every other chamber and source are equal.

### User Story 2 - Bounded geometry on every tier (Priority: P1)

Each quality tier has a vertex, draw-call and instance budget; the scene of every level fits it.

**Why this priority**: a scene that exceeds its budget would drop frames or run out of memory on older devices.

**Independent Test**: for every curriculum level and tier 0 … 3, the batch plan stays within the "Wave mathematics"
budget of that tier, and the vertex count does not rise with the tier.

**Acceptance Scenarios**:

1. **Given** tier k, **When** the scene is planned, **Then** its vertices, draw calls and instances are within the
   tier's budget (tier 0: 262,144 vertices, 48 draw calls, 4,096 instances; tier 3: 52,428, 48, 819).
2. **Given** the same level on tiers 0 and 3, **When** compiled, **Then** the tier-3 scene has fewer vertices and the
   same parts, light beads, rings and cages.
3. **Given** a scene over budget at its tier's detail, **When** compiled, **Then** the compiler steps down a detail row
   until it fits and records the step; it never drops a part, a light bead, a ring, a cage or a chamber mark.

### User Story 3 - Well-formed meshes (Priority: P1)

Every mesh is valid: no degenerate or non-finite triangle, no out-of-range index; every part is closed.

**Why this priority**: open or broken meshes show cracks and break lighting and picking later.

**Independent Test**: validate every mesh of every compiled scene with the shared validation, closure required.

**Acceptance Scenarios**:

1. **Given** any compiled scene, **When** each part is validated with closure required, **Then** the report is valid.
2. **Given** a dim lit facet (1/64, the dimmest an analysis search
   found; analysis A1) and a chamber of arm 0, **When** compiled,
   **Then** the light bead is a closed solid of a fixed minimum visible size and the chamber carries no arm mark, and
   both parts are closed.

### User Story 4 - The same scene everywhere, separate from the truth (Priority: P1)

The scene is a pure function of (level, setting, tier); its digest is the same on the host and both simulators, and
compiling it never changes the play state.

**Why this priority**: a deterministic scene makes visual regressions testable and keeps the shaders portraying, not
deciding.

**Independent Test**: digests of a fixed set of scenes pinned on the host and equal on iOS 27.2 and 26.5; the play
state's fingerprint is unchanged after compiling and drawing; every recorded numerator, ring state, trap state and the
judgement equal the crystal's.

**Acceptance Scenarios**:

1. **Given** the same inputs, **When** compiled twice or on another platform, **Then** the scene digest is equal.
2. **Given** a play state, **When** its scene is compiled and drawn, **Then** the state fingerprint is unchanged.
3. **Given** a setting s, **When** compiled, **Then** each chamber record (dial, seen phase per packet) equals
   `seenPhase`, each light record equals `readout`, each ring record (packet, layer, lane, full) is full exactly when
   the numerator is 4^layer, each cage record (trap, layer, lane, lit, first lighting packet) is lit exactly when some
   packet's numerator there is above 0, and the scene's judgement text equals `judge(level, s).canonicalText`.

### User Story 5 - Real stills from the GL renderer (Priority: P2)

The meshes are drawn through the existing GL path off screen on both simulators, and the frames are kept as evidence.

**Why this priority**: the prompt requires code-only art proven by actual frames.

**Independent Test**: draw 5 curriculum levels (one per band) at their target settings, tier 0, off screen at a fixed
size; save each frame as a PNG with its SHA-256; check coverage with the shared helper.

**Acceptance Scenarios**:

1. **Given** a level drawn off screen, **When** the frame is read back, **Then** at least 95 % of the covered pixels of
   the CPU projection have a lit pixel within 1 px, and at most 2 % of the pixels outside the covered mask dilated by
   1 px are lit.
2. **Given** a GL program or buffer failure, **When** a frame is drawn, **Then** the drawing reports the reason and
   draws nothing partial; the game state is untouched.

### Edge Cases

- The smallest level (pp-001: 2 lanes, 2 layers, 1 chamber, 1 packet, 1 bead, no trap): frame, 1 chamber, 1 source,
  1 light, rings: 5 parts.
- The largest level the rules allow (6 lanes, 8 layers, 24 chambers, 3 packets, 3 × 8 beads, 12 traps):
  1 + 24 + 3 + 3 + 1 + 1 = 33 parts, within the family's 48 draw calls. The largest curriculum level by parts has
  9 chambers, 3 packets and 5 or 6 traps (at most 1 + 9 + 3 + 3 + 1 + 1 = 18 parts).
- Every layer of every packet has at least one lit facet (each row of the readout sums to 4^k), so a light part is
  never empty.
- A facet lit by two or three packets: their light beads sit at different depths by packet index, so they never
  share a position and every packet's light stays visible.
- A dark facet (numerator 0): no light bead (counterexample 3); its record keeps 0.
- A chamber of arm 0: every harmonic sees the same phase; the chamber shows no arm mark. A fixed chamber is shown
  locked by shape.
- A packet with one allowed harmonic (fixed) and one with up to four: the source shows its harmonic by a count of
  marks and whether it may change by shape, never by colour alone.
- A `certifiedImpossible` level (negative fixture, not in the curriculum): the scene compiles; the judgement record is
  `impossible` and the light records still equal the readout (the light is physical).
- A setting that is not a board of the level (`PhasePrismPuzzle.isBoard` false: wrong count of phases or harmonics, a
  fixed chamber's dial moved, a dial outside 0 … 3, a harmonic outside the packet's allowed list): refused as
  `.setting` (the picture never shows a state the play could not hold).
- A memory warning or a lost GL context: GPU copies are released and rebuilt from the CPU meshes on the next frame;
  the CPU scene is never lost.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0804-001**: The compiler MUST be a pure function of (level, setting, tier) returning a scene snapshot: the
  parts in order (frame, chambers in index order, sources in packet order, lights in packet order, rings, cages when
  present), each with kind, index, mesh and colour role, plus the chamber, light, ring and cage records, the judgement
  text, the tier, the detail row used, the bounding sphere and a digest. It MUST NOT read time, randomness, GPU state
  or UIKit.
- **FR-R03G0804-002**: World positions MUST place lanes at a fixed spacing by lane index and layers at a fixed spacing
  by layer index, centred on the origin, y up with light flowing downwards, independent of the level's size, so equal
  lanes and layers look equal in every level: lane l at x = l − (lanes − 1) ÷ 2, facet row k at
  y = 0.90 (layers ÷ 2 − k), packet p at z = 0.44 (p − (P − 1) ÷ 2) (Clarifications).
- **FR-R03G0804-003**: The frame MUST be one closed part: one light guide per lane spanning the crystal's layers.
- **FR-R03G0804-004**: Each chamber MUST become one closed part between its two lanes at its layer whose arm length
  is visible as a count of arm marks (none for arm 0), whose dial is visible as a pointer in one of four quarter-turn
  directions, and whose kind (fixed or adjustable) is visible in its shape, never by colour alone.
- **FR-R03G0804-005**: Each packet MUST become one closed source part above its source lane showing its harmonic as a
  count of marks and whether its harmonic may change by shape.
- **FR-R03G0804-006**: Each packet MUST become one closed light part holding one light bead on each facet whose exact
  intensity is above 0, sized by a fixed monotone function of the intensity with a fixed minimum visible size, at the
  packet's depth, and recording every numerator of its readout; a dark facet MUST get no light bead.
- **FR-R03G0804-007**: Target beads MUST become one closed ring part (one ring around each target facet at its
  packet's depth) recording per ring whether its packet's intensity there is full; traps MUST become one closed cage
  part (absent when the level has no trap) recording per trap whether any packet lights it and the first such packet.
- **FR-R03G0804-008**: Each tier 0 … 3 MUST have a detail row and the scene MUST fit that tier's "Wave mathematics"
  budget as planned by the shared batch planner. When it does not, the compiler MUST step down to the next row and
  record it, and MUST refuse with `.budget` if the last row does not fit. Light beads, rings, cages, chamber marks and
  parts are never dropped.
- **FR-R03G0804-009**: Every part MUST pass the shared mesh validation with closure required.
- **FR-R03G0804-010**: Meshes that depend only on the level and detail row (frame, rings, cages) MUST be built once
  and reused; a chamber part MUST be built once per (row, chamber, dial) and a source part once per (row, packet,
  harmonic), so a setting change builds only the parts of keys not seen before plus the light parts (research D7,
  converge T-022), and the records MUST be read from the crystal per snapshot.
- **FR-R03G0804-011**: The scene digest MUST be the SHA-256 of a header (scene schema, tier, detail row), each
  part's kind, index, mesh digest and records in order, and a closing judgement line (converge T-023), and MUST be equal on the host, iOS 27.2 and iOS 26.5.
  Compiling or drawing a scene MUST NOT change the play state. GPU copies MUST belong to the GL context that made
  them, MUST be released on a memory warning or context loss and rebuilt from the CPU scene, and a failure MUST be
  reported with its reason with nothing partial drawn, through the shared `PartMeshDrawing`; the stills' coverage
  reference MUST be the shared `ProjectedCoverage`.
- **FR-R03G0804-012**: Invalid inputs (a tier outside 0 … 3; a setting that is not a board) MUST be refused with a
  typed error carrying the reason code `r3-g08.scene`.

### Input schema (proposal)

| Field | Type | Range |
|---|---|---|
| `level` | `PhasePrismLevel` | valid: lanes 2 … 6; layers 1 … 8; 1 … 24 chambers; 1 … 3 packets; 0 … 12 traps |
| `setting` | `PrismSetting` | one dial per chamber and one harmonic per packet, a board of the level (`isBoard`) |
| `tier` | `Int` | 0 … 3 |

### Key Entities

- **Scene part**: kind (frame, chamber, source, light, rings, cages), index, mesh, colour role and its records.
- **Scene snapshot**: the parts in order, the chamber, light, ring and cage records, the judgement text, the tier,
  the detail row, the bounding sphere and the digest.
- **Detail table**: per tier, the segment counts of the shared builders.
- **Level mesh cache**: the meshes that depend on the level and detail row only, keyed by level fingerprint and row.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0804-001**: 100 % of the 100 curriculum levels compile at their start and target settings on tiers 0 … 3
  (800 scenes) with the right part, chamber-mark, light-bead, ring and cage counts.
- **SC-R03G0804-002**: 100 % of those scenes fit their tier's budget, and for every level the tier-3 scene has
  strictly fewer vertices than the tier-0 scene.
- **SC-R03G0804-003**: 100 % of parts validate as closed with no problem.
- **SC-R03G0804-004**: 100 % of recorded numerators, ring states, trap states and judgements equal the crystal at the
  start and target settings of all 100 levels; every light bead's centre lies on its facet at its packet's depth
  within 1e-9 world units.
- **SC-R03G0804-005**: 5 pinned scene digests (pp-001, pp-021, pp-041, pp-061, pp-081 at their target settings, tier
  0) are equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); replaying each entry's witness gives one scene digest
  per move, equal on a second compile.
- **SC-R03G0804-006**: 5 stills per runtime drawn off screen through the GL path meet the coverage bounds (≥ 95 %
  covered within 1 px, ≤ 2 % stray) and are kept as PNG evidence with their SHA-256.
- **SC-R03G0804-007**: At least 5 invalid inputs are refused with `r3-g08.scene`; 0 changes to the play fingerprint.
- **SC-R03G0804-008**: Compiling one tier-0 scene of the largest curriculum level takes under 50 ms on the host
  (measured and printed, not asserted on CI); device timing waits for the device campaign.

## Replay, invalid actions, UI and limits

- **Replay**: a replay of moves gives a sequence of settings; each scene is recompiled from them, so a replay shows the
  same scenes (digest per move).
- **Invalid action**: turns of fixed chambers, harmonics outside the allowed list and moves past the budget are
  refused by the rule kernel (R03-G08-01); the scene shows the unchanged state.
- **UI**: this feature has no controls; it provides the picture that R03-G08-06 makes touchable.
- **Limits**: at most 6 lanes, 8 layers, 24 chambers, 3 packets, 24 target beads and 12 traps; at most 33 parts, so
  33 draw calls, within the family's 48; at most 3 × 6 × 8 = 144 light beads.
- **Memory**: a scene holds at most its tier's vertex budget (tier 0: 262,144 vertices, at 64 bytes per CPU vertex at
  most 16.8 MB); the largest curriculum scene is expected far below it. The cache holds one set of level meshes per
  detail row. GPU copies are released on a memory warning (FR-011).
- **Accessibility**: chamber kinds, arm lengths, dial directions, harmonics and packets are told apart by shape,
  count, direction and depth, never by colour alone; full rings and lit traps are recorded here and shown by
  R03-G08-05 with a colour-free cue; this feature has no controls or text; Reduce Motion is honoured by R03-G08-05 and
  R03-G08-07, since this scene has no clock.
- **Portability**: no new GLSL; the shared mesh program already compiles on both simulator runtimes.
- **Originality and licensing**: every mesh comes from the level's numbers and the repository's own code; no asset,
  font, model or third-party code is added.
- **Paid content, privacy, no ads**: the feature adds no network, purchase, tracking or advertising code; entitlement
  stays with the shared purchase controller.

## Counterexamples (real cases the compiler must catch)

1. Light drawn as a smooth interference field from the dials (a shader or a sampled sine) would glow where the exact
   readout is dim: in pp-001's contrast move the target bead reads 8/16, half intensity, and a smooth field could make
   it look lit. Light beads are sized from the exact numerators only, and a ring is full only at 4^layer.
2. Three packets in one lane drawn at one depth and told apart by colour alone would hide each other and vanish for a
   colour-blind player. Packets sit at their own depth, and a source shows its harmonic by a count of marks.
3. A dark facet drawn as a light bead of radius 0 would be a degenerate mesh that the validation refuses and a
   player cannot see; a facet of 1/64 drawn with its radius in proportion to the
   intensity would be a speck. Dark facets get no bead, and a lit one gets
   at least a fixed minimum visible size while its record keeps the exact numerator.

## Impossible states

A part with an index outside the level; a scene whose parts disagree with the level's counts; a light record that
differs from `readout`; a ring or cage record that differs from the readout; a judgement text that differs from
`judge`; a light bead on a dark facet; a setting that is not a board; a scene above its tier's budget; a mesh with
boundary edges; a scene digest that differs between platforms for the same inputs.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F04 geometry or R03-F06 batching: it must call the shared band, sphere,
capsule, box, revolution, merge, validation, bounds and batch-planning functions and the shared scene helpers, not
copy them. It is also rejected if it adds a private copy of the coverage mask or of the part drawing, reuses another
game's scene types, or keeps a private helper another game would copy instead of lifting it to VisualCore.

## Exit gates

Host tests of the scene compiler and any lifted helper; the same tests on iOS 27.2 and 26.5 with equal digests; the
stills test on both simulators; the CI command locally; the API baseline (if VisualCore changes); the reference
regression in two chunks (VisualCore changes); docs check; script tests; converge clean; seal and record.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/PhasePrism/Scene/PhasePrismScene.swift` — snapshot, parts, records, detail table.
- `Packages/ExperiencesRound03/PhasePrism/Scene/PhasePrismSceneCompiler.swift` — the compiler and its cache.
- `Packages/ExperiencesRound03/PhasePrism/SceneTests/PhasePrismSceneTests.swift` — host tests.
- `Packages/ExperiencesRound03/PhasePrism/SceneTests/PhasePrismSceneProbeTests.swift` — the planning probe.
- `Packages/ExperiencesRound03/PhasePrism/Experience/PhasePrismGeometryDrawing.swift` — iOS drawing.
- `Packages/ExperiencesRound03/PhasePrism/ExperienceTests/PhasePrismStillTests.swift` — stills.
- No VisualCore helper: the copy check found no logic a second game would copy (plan research D0).
- Edits: `Package.swift` (the new targets). The CI filter of round-three half b already matches `PhasePrism`.

## Assumptions

- The crystal with its sources fits a sphere of radius below 7 world units, so the shared framing of the earlier games
  fits it.
- The shared Lambert part drawing is enough to prove geometry; emissive light and interference shading are R03-G08-05.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
