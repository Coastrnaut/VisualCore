# Feature Specification: R03-G18-03 — Wavefront Weaver: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g18-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-25

**Status**: Draft

**Ledger gate**: R03-G18-03 (migration ledger, game feature of experience R03-G18) · FR-R03G1803-###,
SC-R03G1803-###, T-R03G1803-###

**Input**: the archived R03-G18-03 `/speckit-specify` prompt (round3.md line 19437) with the canonical overrides of the
invocation. Feature contract: "Implement seeded generation, difficulty bands, uniqueness/reachability checks and 96-
or 100-level complete catalog." Math foundation: "u(t)=Σ A_i sin(ω_i t+φ_i) and 3D path sampling; quantize ω_i
ratios and phases." Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment collision." Product
intent: "Place wave sources so peak interference draws a target contour."

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `WavefrontWeaverCore` in `Packages/ExperiencesRound03` and adds no
  app target, bundle identifier, XcodeGen scheme or store listing. The experience R03-G18 is premium; entitlement comes
  from the shared purchase controller, and nothing in this feature touches it. No advertising of any kind, no purchase
  path beyond the shared unlock.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Faster gates.** Started on 2026-12-25 while R03-G17-03 and R03-G19-02 run their later steps; nothing here depends
  on either.
- **Prior completions (traceability to the 2 earlier features of this game):**
  - R03-G18-01 (pass 2026-12-25, revision e715557e3): `WavefrontWeaverLevel` (version 1; id a slug of 1 … 32
    characters; a box lattice of 3 sides 1 … 4 holding 2 … 64 cells; one wavelength λ of 2, 3, 4, 6 or 12; 1 … 4
    sources, each a start cell and a start phase 0 … 11; sorted `anchored` sources (never move) and `locked` sources
    (their dial never turns), no source both unless another is free; 0 … 16 rocks; 1 … 8 target cells; 0 … 8 forbidden
    cells; no source, target or forbidden cell on a rock, no cell both a target and forbidden; budget 1 … 60; a start
    that weaves is refused (`startSolved`); the `certifiedImpossible` flag; reason codes "r3-g18.<code>"; canonical
    stored form and fingerprint), `WeaveState` (`positions`, `phases`, `line`), `WavefrontWeaverField` (arrival
    ((12 / λ) · d + φ) mod 12 over the taxicab distance d; a cell is a bright node exactly when every arrival is 0;
    woven when every target is a node and no forbidden cell is; `readout`, `physicalJudge`, `judge`, `moves`,
    `applied`, `domainSizes`, `state(_:values:)`, `firstViolation`, `violates`, `sourceID` "s<k>", `source(_:id:)`),
    `WavefrontWeaverPlay` (move, turn, undo, redo, restart, commit; `budgetExhausted`) and `WavefrontWeaverPuzzle`
    (the shared puzzle contract with `WeaveMove`: per source a step along each of the six `LatticeAxis` directions into
    a free cell, then turns +1 and −1).
  - R03-G18-02 (pass 2026-12-25, revision 00e56555538d): `WavefrontWeaverSolver.solve(_:start:budget:)` (the shared
    `ProductSearch` count of weaving placements with a refutation certificate of at most 65,536 entries, then the
    shared `PuzzleShortestPath` over packed states for the lexicographically first shortest move list; results
    `solved`, `trivial`, `stranded(solutionCount:reachable:work:certificate:)`, `unsolvable(work:certificate:)` and
    `undecided(work:)`; `WeaveWitness` with `target`, `moves`, `solutionCount`, `searchWork`, `states`, `work`,
    `contrast` (always the target's first listed move), `certificate` and `contradictsFlag`; `defaultBudget`
    4,000,000), `WavefrontWeaverPuzzle.isBoard` and `WavefrontWeaverReplay` (`digest`, `actions(for:in:)`, `verify`,
    `verifyCertificate`, `pipelineParts`).
- **Shared features reused (never forked):** R03-F07 (`LevelManifest` seeds, `LevelVarietyPlanner.planCurriculum`);
  R02-F23 (`PuzzleValidator`, `PuzzleRules`); `CurriculumAcceptance` with `CurriculumSolveSummary`;
  `CurriculumBandAssembly` (with `joinBands`), `CurriculumBandFiller` (with `fillOne`), `CurriculumRejection`,
  `CurriculumManifestCheck`, `CurriculumText`, `CurriculumDocument` (with `decodeCatalog`), `CurriculumRepair` with
  `CurriculumProbe`, `CurriculumDraw` (`competitor`, `indices`), `CurriculumIdeas` (`isTaught`, `firstTwin`);
  `PuzzleWalk.walk` and `PuzzleReplay.replayed`; `CanonicalJSON` (with `leastFingerprint`); `SeededRandom` and
  `SeedDerivation`; VisualCoreMath (`GridPoint`, `LatticeAxis`, `LatticeSymmetry`, `CyclicProfile`, `StableHash`).
- **Reuse (owner ruling 2026-12-03).** Every game-free step this compiler needs is already in the shared packages,
  including the box-lattice symmetries that R03-G17-03 lifted into VisualCoreMath as `LatticeSymmetry` precisely
  because this game would need them (R03-G17-03 Q7). No new VisualCore lift is proposed (Q7; no FR-R03G1803-013).
- **Procedural art acceptance:** this feature produces level data only. The screenshots captured from the GL renderer
  that prove the code-only art of these levels (expanding translucent wave shells converging into bright nodes,
  analytic oscillators, Fourier curve meshes, interference heightfields and emissive colour) belong to R03-G18-04
  (scene compiler) and R03-G18-05 (lighting and post-processing), which render levels of this curriculum; no mock-up
  or screenshot is claimed here.

## Clarifications

### Session 2026-12-25 (specify; decisions recorded autonomously)

These were answered under the owner's standing delegation. Facts were checked read-only at commit 62cfe12b2 (no
Wavefront Weaver source change since 04b409e15, the R03-G18-02 implementation) and on an independent model of the
committed R03-G18-01 rules and R03-G18-02 solver (`.autonomy/private/lead-scripts/g1803/`, built on `g1801/` and
`g1802/`, the models that produced every R03-G18-01/02 test expectation). Its level fingerprints equal the pinned Swift
fingerprints of all 10 committed fixtures of `WavefrontWeaverLevelTests`; its fast solver equals the `g1802` solver
model on all 33 committed solver test levels (verdict, moves, solution count, enumeration work, discovered states,
certificate entries and contrast); its `SeededRandom` and `SeedDerivation` are exact ports checked against the shared
golden values (seed 42: 0x15780b2e0c2ec716 …; `derive(42, index: 0)` 0xc2a6eebdf3976ad0). Scripts: `wwbase.py`,
`compiler.py`, `probe.py`, `authored.py`, `catalog.py`, `validate.py`, `certify.py`, `cx.py`, `inherent.py`.
Rule facts used below:

- **A placement is not determined by its nodes alone.** The field reads only the bright nodes, so two placements with
  the same node set over the whole lattice cannot be told apart by any target or forbidden cell. Two kinds were found:
  a relabeling (two movable sources that may exchange cell and phase: both tunable, or of equal phase; every
  arrival is unchanged, counterexample 1), and a shell coincidence (one free source in a 4 × 4 × 1 lattice whose
  taxicab shell meets the lattice in the far corner only, from 5 different cells, counterexample 2).
- **Free sources cost uniqueness, gliders and dials do not.** On the model (`inherent.py`, 60 random hidden placements
  per lattice, wavelength and role pattern, every target a node and every other cell forbidden), the placement is
  unique in 51 … 60 of 60 draws for one glider (movable, phase locked) and 33 … 53 for one free source; for two
  sources, 28 … 60 for a glider beside a dial or beacon but 4 … 48 for a free source beside anything; for three, 14 … 42
  without a free source and 0 … 18 with one. A dial (anchored, tunable) has its phase fixed by any target. The band
  patterns below therefore use gliders, dials and beacons, and a free source only alone.
- **Exact symmetries.** Arrivals depend on taxicab distances only, so a symmetry of the box lattice (an axis
  permutation among equal sides with any axis reversals) applied to every cell keeps every node, judgement and
  solution count; it maps moves onto moves. Listing sources, rocks, targets or forbidden cells in another order keeps
  everything but the witness's order of moves and the judgement's indices. A rotation or reflection of the phases is
  not a symmetry (a node needs arrival 0 exactly).
- **Reachability is by construction.** Every move is undone by its reverse (a step back into the cell just left,
  the opposite turn), so a start walked from the hidden target always reaches it again; `stranded` is guarded, and
  shown by the committed `r03-g18-cx-strand` (counterexample 3).

The prompt's input-model, camera, gesture, geometry, normal and shading choices do not arise in a data-only feature;
they belong to R03-G18-04 and later. The source's "bounded integer-frequency enumeration + adaptive swept-segment
collision" is the committed R03-G18-02 solver (the placement enumeration with its certificate and the breadth-first
walk around rocks and sources); this feature adds no rule and no second search.

- Q1: Does the app compile the catalog at launch or load a stored one? → A: A stored one.
  - The compiler runs in the test target; its output is a JSON resource of `WavefrontWeaverCore`
    (`WavefrontWeaverCurriculum.json`, schema 1, through the shared `CurriculumDocument`, sorted keys, LF). The app
    decodes it through the shared `decodeCatalog`, checks the schema, the entries and the digest, and refuses a
    mismatch with `r3-g18.curriculum`. Host tests recompile from the manifest (each band once in one test case through
    `compileBand`; one generated slot per band also through `CurriculumBandFiller.fillOne`) and require byte equality
    with the resource.
  - **Rejected:** compiling at launch (cheap, but the catalog must be the verified, digest-pinned one on every device,
    as in every earlier curriculum); levels as Swift literals (slow type checking on CI).
- Q2: How is a level generated? → A: From a hidden target placement, with `SeededRandom.int(_:)` (inclusive ranges)
  for every draw, within the "Band shapes" table. Cells are listed in index order x + sx · (y + sy · z) (x fastest);
  every count is drawn even when its range holds one value, and every list choice even when the list holds one entry.
  1. **Lattice, wave and roles:** the lattice `sizes[int(0 … count − 1)]`, the wavelength
     `wavelengths[int(0 … count − 1)]`, the role pattern `patterns[int(0 … count − 1)]`: one letter per source in
     source order, `g` glider (movable, locked), `d` dial (anchored, tunable), `f` free (movable, tunable), `b` beacon
     (anchored, locked).
  2. **Sources:** for each source in order, its hidden cell `free[int(0 … count − 1)]` over the cells holding no
     earlier source.
  3. **Rocks:** the count `int(rocks)`, each `free[int(0 … count − 1)]` over the cells holding no source and no rock
     (none: `blocked`).
  4. **Contour:** the first target `open[int(0 … count − 1)]` over the cells holding no rock (a source's cell
     included); every hidden phase is then φₛ = (−(12 / λ) · d(sₛ, t₀)) mod 12, the residue 0 … 11 (no draw), so
     t₀ is a node. The target count `int(targets)`; while fewer are chosen, the next is `nodes[int(0 … count − 1)]`
     over the hidden placement's nodes that hold no rock and are no target yet (none: stop with fewer).
  5. **Forbidden cells:** the count `int(forbidden)`; each `quiet[int(0 … count − 1)]` over the cells that are no
     node of the hidden placement, hold no rock and are not forbidden yet (none: stop with fewer).
  6. **Twin test** (clarify): `CurriculumIdeas.firstTwin` over the pair swaps of the hidden placement — pairs
     (i, j), i < j, in lexicographic order, a pair being a setting when both sources are movable and both tunable or of
     equal phase (i takes j's cell and phase, j takes i's) — with the key the placement's node list over every
     lattice cell, rocks included. A twin found: `twin`. Any legal relabeling of the sources contains such a swap
     (a locked member's incoming phase equals its own), and any legal swap keeps every arrival list, so the pair rule
     gives the verdict of every permutation (model: 15,000 drafts, 0 disagreements).
  7. **Probe and repair** (the shared `CurriculumRepair.repaired`, `maxRounds` 8). The probe start is the hidden
     placement after its first listed move (found from the recipe in `WavefrontWeaverField.moves` order, clarify;
     none: `frozen`); every such move changes an arrival at every target (the R03-G18-02 contrast rule), so the probe
     start never weaves, and it changes only a free variable. The probe level is the recipe's level (id "ww-key",
     budget 60) at the probe start (a refusal: `invalidLevel`); the probe solves it from the hidden placement
     (`solve(level, start: hidden)`; a thrown `WeaveSolverError` is `invalidLevel`, unreachable for a draft: the
     hidden placement is a board of the probe level): `trivial` with a certificate and one solution is `settled`;
     with more,
     `ambiguous(goal: the hidden placement's domain vector, solutions: the certificate's solutions)`; no certificate:
     `uncertified`; `solved`: `targetFails`; `unsolvable` or `stranded`: `unsolvable`; `undecided`: `undecided`. The
     repair, against the competitor of `CurriculumDraw.competitor`, appends the first cell (index order) that is a
     node of the hidden placement, holds no rock, is no target and is no node of the competitor, as a new target,
     while the targets are fewer than the band's "Most T"; otherwise the first cell that is a node of the
     competitor, no node of the hidden placement, holds no rock and is not forbidden, as a new forbidden cell, while
     the forbidden cells are fewer than the band's "Most F"; otherwise nil (the shared `ambiguous`). The repair
     changes only the targets and forbidden cells, so the hidden placement stays woven and the competitor loses.
  8. **Start:** the walk length `int(walk)`; the start is `PuzzleReplay.replayed` of `PuzzleWalk.walk` over
     `WavefrontWeaverPuzzle` of the probe level from the hidden placement (each step chooses
     `int(0 … count − 1)` over the listed moves whose state differs from the state before the last move; nil:
     `walk`).
  9. **Solve and accept:** the level is built at the start (id "ww-key", budget 60; a refusal, such as a walk that
     came back to a woven state, is `invalidLevel`); `physicalJudge` of the hidden placement must weave
     (`targetFails`); the solver runs from the start with its `defaultBudget` (a thrown `WeaveSolverError` is
     `invalidLevel`) and acceptance follows Q4.
  - **Reasons**, in the order they can arise: `blocked`, `twin`, `frozen`, `invalidLevel` (a refused probe level or
    a thrown probe solve), the probe's `uncertified`, `targetFails`, `unsolvable`, `undecided` (one round's solve has
    one result kind, `trivial` without a certificate, `solved`, `unsolvable` or `stranded`, or `undecided`, so these
    four are mutually exclusive and their listed order is presentation only), the repair's `ambiguous`, `walk`,
    `invalidLevel` (the level at the
    start), `targetFails`, `invalidLevel` (a thrown solver error), `stranded`, the shared acceptance verdicts
    (`trivial`, `unsolvable`, `undecided`, `uncertified`, `ambiguous`, `targetFails`, `outOfBand`, `overBudget`,
    `noContrast`, `unverified`), `untaught`, `duplicate`. Every refusal of a manifest, band or stored catalog is a
    `WeaveCurriculumError` with reason code `r3-g18.curriculum` (cases `manifest`, `shape`, `recipe`,
    `exhausted(band:level:rejections:)`, `schema`, `digest`, `resource`).
  - **Rejected:** placing sources and targets at random (the R03-G18-02 seeded fixtures: 8 of 20 unsolvable, 7 with
    several placements); a repair by moving sources (it would change the walk and the probe at once); probing with
    the walked level (the start is drawn after the repair, as in R03-G17-03); a move count drawn first with a ring
    distance (sources walk around rocks and each other, so the fewest moves are a breadth-first count, not a sum of
    ring distances); a free source beside another source (fact above).
- Q3: Which levels are authored, and what does each idea mean? → A: 10 authored levels, the first 2 of each band, with
  the ideas of the "Ideas" section below.
  - An authored level is a fixed recipe (size, wavelength, hidden source cells and phases, anchored and locked
    sources, rocks, targets, forbidden cells, start, slack) with an idea tag and a note of at most 80 characters.
    Authored levels pass every check with 0 repair rounds (their probe is `settled`); a failing one refuses the whole
    compilation. Their concrete recipes are in the table below.
  - **Rejected:** generated levels only (ideas would appear at random); more than 2 authored levels per band.
- Q4: How does the compiler call the shared acceptance? → A: Through `CurriculumAcceptance.accept` with the witness of
  `solved` (kind `solved`), else the kind of the result and no witness (`trivial`, `unsolvable`, `undecided`);
  `stranded` is refused before the call with the game's own reason `stranded` (the shared kinds have no such case;
  R03-G12-03 folded it into `unsolvable`, but here it is the reachability half of the feature contract and is kept
  visible).
  - The summary is `CurriculumSolveSummary(kind: .solved, certified: witness.certificate != nil, unique:
    witness.isUnique, targetMatches: witness.target == hidden placement, moveCount: witness.moveCount, hasContrast:
    witness.contrast != nil)`; `largestBudget` 60; `replays` is `WavefrontWeaverReplay.verify` on the level
    rebudgeted to moves + slack (the flag kept). The band's move range is the only move check: the walk length bounds
    the move count from above, and a shorter breadth-first count is legitimate (no `turnsMismatch`).
  - The idea gate (`untaught`, through `CurriculumIdeas.isTaught`) and the duplicate check (`duplicate`) run after
    acceptance, in that order.
  - **Rejected:** a second verdict beside the shared one; accepting a `trivial` witness; mapping `stranded` to
    `unsolvable`.
- Q5: How are levels ordered, and what do the digest and the geometry key cover? → A: In each band the 2 authored
  levels come first in their written order, then the 18 generated levels sorted by moves, then the fingerprint of the
  level rebuilt with id "ww-key" and budget 60. Level ids are `ww-001` … `ww-100` (`CurriculumText.levelID(prefix:
  "ww", index:)`).
  - The key is `CanonicalJSON.leastFingerprint` over every image of the recipe at its hidden placement under the
    symmetries of the lattice (`LatticeSymmetry.symmetries(of:)`: 8 for three different sides, 16 for two equal sides,
    48 for a cube). An image is {"forbidden": rows [x, y, z], "rocks": rows [x, y, z], "size": [sx, sy, sz],
    "sources": rows [x, y, z, phase, anchored 0 or 1, locked 0 or 1], "targets": rows [x, y, z], "wavelength": λ},
    each row list sorted ascending (`lexicographicallyPrecedes`), which removes the object order; at most 48 images.
    The element maps every cell (its image size equals the size); phases, roles and λ are copied unmapped.
    The start, budget, slack, id, idea and note are not keyed, so two starts of one recipe share the key.
  - The duplicate check compares the key and the fingerprint of the level rebuilt with id "ww-key" and budget 60
    (`WavefrontWeaverLevel.fingerprint`); the final fingerprints differ by id alone. Each band's seen set starts with
    its authored keys and fingerprints; `joinBands` refuses a key repeated across bands. The model's compilation
    rejected no candidate as `duplicate` and has 100 distinct keys.
  - The model's key values are not the Swift ones (the model hashes its own JSON text); only the equalities carry
    over: 100 distinct keys, and authored 8 with its five copies one key.
  - **Rejected:** a fingerprint-only key (a mirrored copy with its sources relisted has another fingerprint but the
    same key, SC-R03G1803-003); keying the start; keying object indices; phase rotations (not a symmetry).
  - **Fallback path:** a band that cannot be filled fails compilation in the test; the stored resource is never
    replaced by a partial catalog, and the app only loads the verified resource.
- Q6: How does the archived 100-level manifest map onto the bands? → A: The archive's 100 rows (round3.md lines
  20028 … 20127) carry a tier 1 … 10 equal to their world (10 rows each); world w is the first or second half of band
  ⌈w / 2⌉, so each catalog entry records its world (index / 10 + 1 for the 0-based index) and its tier, equal to the
  world.
  - The archived per-level seeds and "harmonic field config" indices name nothing in the committed rules; they are
    provenance only. The archive's per-world caps on distinct controls (1, 1, 1, 2, 2, 2, 3, 3, 3, 4; §5.18.5) are
    met by counting the sources a player can act on (every source but a beacon) and keeping each band at or below the
    cap of its first world (1, 1, 2, 3, 3): the bands use at most 1, 1, 2, 2 and 3. Its solver-depth caps (14 … 50
    moves) are above every band's largest move count (10).
  - The manifest seed is the first-row seed `48bc147bed29` read as the UInt64 0x000048bc147bed29; level and attempt
    seeds come from it through the shared `CurriculumBandFiller` (`SeedDerivation`); nothing else draws randomness.
  - **Rejected:** one generator seed per archived row (it would tie the catalog to 100 unrelated strings).
- Q7: Is anything lifted into VisualCore? → A: No.
  - `LatticeSymmetry` (lifted at R03-G17-03 for this game), `CurriculumRepair`, `CurriculumDraw.competitor`,
    `CurriculumIdeas.firstTwin` and `isTaught`, `PuzzleWalk.walk`, `PuzzleReplay.replayed`, `CurriculumAcceptance`,
    `CurriculumBandFiller` with `fillOne`, `CurriculumBandAssembly` with `joinBands`, `CanonicalJSON.leastFingerprint`,
    `CurriculumManifestCheck`, `CurriculumText` and `CurriculumDocument` with `decodeCatalog` cover every game-free
    step; the free rejection reason string covers `blocked`, `twin`, `frozen`, `walk` and `stranded`.
  - What stays in `WavefrontWeaverCore` is game rule: the hidden-placement draft and its phase rule, the pair-swap
    twin settings (which sources may exchange is a rule of anchors and locks), the node-separating repair, the ideas
    and the key's image layout.
  - **Rejected:** a shared permutation enumerator (the pair rule needs none); a shared "separate by node set" repair
    (the node is this game's rule); a shared "walked start" helper (`PuzzleWalk.walk` plus `PuzzleReplay.replayed`
    already is one, as R03-G12-03 uses it).
- Q8: Which stored format, and which refusals? → A: The R03-G17-03 layout with Wavefront Weaver names: the resource
  `WavefrontWeaverCurriculum.json` of `WavefrontWeaverCore` (`resourceName` "WavefrontWeaverCurriculum", read through
  `CurriculumText.resourceData`), a `CurriculumDocument` of schema 1 encoded with `CanonicalJSON.encoder` plus one LF;
  document keys `digest`, `entries`, `id`, `rejections`, `schema`, `seed` (16 lowercase hex digits).
  - An entry holds `attempt`, `authored`, `band`, `contrast` ({move, reason}: the move as a row, the reason the
    judgement's `canonicalText`), `idea` and `note` (absent when nil), `index`, `level` (the level's canonical JSON
    object as a `StoredJSONValue`), `moveCount`, `moves` (rows: ["s<k>", "move", axis 0 … 5] or ["s<k>", "turn",
    +1 or −1], the source id of `WavefrontWeaverField.sourceID`), `palette`, `repairs`, `slot`, `solutionCount`,
    `target` ({"cells": rows [x, y, z], "phases": […]}), `tier`, `variety`, `work` and `world`. `contrast` is
    required (clarify, W6). No certificate is stored; the tests recompute it.
  - Decode order and refusals: see "Stored catalog refusals" below (the R03-G17-03 order with the six Wavefront Weaver
    checks W1 … W6 of the clarify session); every refusal is `resource` except `schema(n)` and `digest`.
  - **Rejected:** storing the certificate (the tests recompute it); storing only the recipes (the app would solve at
    launch to show a hint); trusting the entry count to the tests alone (a short catalog with a matching digest would
    load).
- Q9: What feeds the digest, and how is it pinned? → A: `CurriculumText.catalogDigest` over the id
  "wavefront-weaver" and per entry "<fingerprint> <moveCount> <target line>": the fingerprint of the stored level (id
  ww-NNN, the walked start, budget moves + slack) and the hidden placement's `WeaveState.line`
  ("<x>,<y>,<z>p<φ>" per source joined by ";").
  - The model uses exact ports of `SeededRandom`, `SeedDerivation` and `PuzzleWalk`, so for a Swift compiler that
    follows Q2's draw order to the letter it predicts every line: ww-001's line begins 92ba12905b07cc131bc4 and ends
    " 1 0,0,0p10", ww-003's (the first generated) begins be0cf6f8f0058b3449ce, ww-082's ends
    " 8 1,1,1p10;3,3,0p0;0,3,0p2", and the catalog digest is
    83abe76942f8313043aef586c03df96ee8e4482930667427f51567ae0dc69842 (model). A Swift digest that differs is a finding
    for planning (a draw-order or model difference to trace), not a reason to change the catalog.
  - RECORD rule: the digest pin reads "RECORD" until the `resource-write` run writes the resource and two host runs
    agree on its digest; while it reads "RECORD" the test prints `PROBE curriculum-digest <value>` and does not fail;
    the lead pins it before the simulator runs, and the gate is not sealed with a "RECORD" pin.
  - **Rejected:** pinning the model's digest before the Swift compiler runs; a digest over the stored bytes (the
    variety's JSON numbers would enter it).

### Session 2026-12-25 (clarify; decisions recorded autonomously)

Five questions, each answered with the recommended option under the owner's standing delegation. The facts were read
from the committed code at commit 42bab6840, the specify commit (no Wavefront Weaver, VisualCoreSimulation or
`ci.yml` change since 62cfe12b2): `SeededRandom.int(_ r: ClosedRange<Int>) -> Int` (mutating; span = upper − lower
+ 1 as UInt64, limit = UInt64.max − UInt64.max % span, `next()` repeated while the value is at least the limit, result
lower + value % span), `SeedDerivation.derive(_ seed: UInt64, index: UInt64) -> UInt64`, `PuzzleWalk.walk(_ rules:
Rules, from start: Rules.State, steps: Int, random: inout SeededRandom) -> [Rules.Move]?` (per step the listed moves
whose `apply` is non-nil and whose result is not the state before the last move, the first step keeping every move;
one `int(0 … count − 1)` per completed step; nil when a step keeps none), `PuzzleReplay.replayed(_ rules:, moves:,
from:) -> Rules.State?`, `CurriculumBandFiller.fillOne` (level seed `derive(seed, index: band · perBand + position)`,
attempt k from `SeededRandom(seed: derive(levelSeed, index: k))`, generated candidates sorted by `order`, then
`fingerprint`), `CurriculumRepair.repaired` and `CurriculumDraw.competitor(goal:solutions:)` (the first solution
other than the goal), `WavefrontWeaverField.moves(_:_:)` (per source in order: each `LatticeAxis` step into a free
cell if movable, then turns +1 and −1 if tunable; it reads the level's lattice, rocks, anchors and locks and the
state, never the level's start), the `WavefrontWeaverLevel` initializer (refuses a start that weaves, `startSolved`),
`WavefrontWeaverReplay.verify` (board, woven target, move count, replay, play), `PhotonOrchardCurriculum.decode` with
its `StoredEntry.entry()` and `checkPositions`, and `.github/workflows/ci.yml` (`WavefrontWeaver` in
`round03-host-tests` group c). The model was rerun read-only beside the specify scripts: `clarify_draws.py`,
`clarify_twinkey.py`, `clarify_budget.py` and `clarify_lambda.py` (outputs in the model directory); `catalog.py` rerun
gives the same digest 83abe769…; no model value of the specify session changed.

- Q: Which draw-order details does the catalog digest depend on, and how is the Swift port checked against the
  model? → A: The nine details below are normative parts of Q2; the port is checked by five pinned first-draft
  fixtures, and the model digest is a recorded expectation while the RECORD rule still governs the stored pin.
  1. **One draw per `int` call, even for one value.** A one-value range has span 1 and limit UInt64.max, so `int`
     still consumes one `next()`; every count and every list choice of Q2 draws, also when its range or list holds
     one value (band 1 draws λ, the rock count and the forbidden count from one-value ranges, band 2 λ and the
     forbidden count, bands 3 and 4 λ; band 5 none). The draws of an attempt are, in order: size, λ, pattern, one
     cell per source, the rock count, one cell per rock (`blocked` before the draw when no cell is free), t₀, the
     target count, one cell per further target (stop without a draw when none is left), the forbidden count, one
     cell per forbidden cell (likewise), then none through the twin test, the probe and the repair, then the walk
     length and one draw per walk step.
  2. **Phases are non-negative residues.** φₛ = (−(12 / λ) · d) mod 12 is the residue 0 … 11 (Swift's `%` keeps the
     sign; a negative phase is refused by the level, `sources`, so a port that forgets this rejects almost every
     draft as `invalidLevel`).
  3. **Cell order.** Every list (`free`, `open`, `nodes`, `quiet`, the repair's scans) is in `WavefrontWeaverLevel`
     cell order, x fastest; node lists are computed over every lattice cell, rocks included, and filtered after; the
     twin key is the node list over every cell, rocks included (model: leaving rock cells out changes 0 of 5,000
     probe-draft verdicts, `clarify_twinkey.py`).
  4. **The probe start needs no level at the hidden placement** (the initializer refuses it, `startSolved`). The
     compiler finds the first listed move from the recipe by the order of `WavefrontWeaverField.moves`: the first
     source in order that has a move; its first `LatticeAxis` step into a cell inside the lattice holding no rock and
     no source if it is movable, else its turn +1 (a tunable source always has one). The tests check it equal to
     `WavefrontWeaverField.moves(probeLevel, hidden).first` on every probe-test draft and every catalog recipe (the
     probe level is a level of the recipe, and `moves` never reads its start).
  5. **The walk.** `PuzzleWalk.walk` over `WavefrontWeaverPuzzle(level: probeLevel)` from the hidden placement; the
     walk length is drawn first. Only a move back to the state before the last move is excluded, not every visited
     state, so a walk may return to a woven state (`invalidLevel`) or fold back on a longer cycle (`outOfBand`).
  6. **The repair** appends its cell at the end of the target or forbidden list; the phases stay those set by t₀.
  7. **The competitor** is the first certificate solution in odometer order (domain vectors in `domainSizes` order:
     per source, the cell index if movable, then the phase if tunable) that differs from the hidden vector.
  8. **Seeds:** the shared filler's, band 0-based: level seed `derive(S, index: 20 · band + position)`, attempt k
     from `derive(levelSeed, index: k)`.
  9. **Order:** the filler's `order` is the move count and its `fingerprint` the "ww-key" fingerprint at budget 60
     (lowercase hex compared as text); the band's seen set holds the geometry keys and those fingerprints.
  - **Port check.** The compiler tests pin, through `@testable import`, the draft of attempt 0 of each band's first
    generated slot (global index 20 · band + 2) with its draw count and verdict, as listed under "Model predictions"
    (model values, `clarify_draws.json`). These depend only on `SeededRandom` and Q2's draft steps; a mismatch is
    traced to the first differing draw and the port or the model is corrected by the spec text, never re-pinned to
    the Swift value untraced. The catalog's slot-2 entries (attempts 0, 1, 3, 4 and 3 in bands 1 … 5) and the model
    digest 83abe769… are recorded expectations in the plan: the resource-write run prints `PROBE
    curriculum-model-digest equal` or `differ` and every Swift digest line (`PROBE curriculum-line <index> <line>`);
    on `differ` the lead diffs those lines against the model's `catalog.json` for the first differing line, and a
    difference is a planning finding, not a reason to change the catalog; the stored pin follows the RECORD rule of
    Q9.
  - **Rejected:** an unchecked level initializer for the hidden placement (a change to R03-G18-01's committed public
    API and pins); building the probe level at a guessed non-weaving state (another draw-free rule to keep equal);
    pinning the model digest as the stored digest before the Swift run (the RECORD rule); skipping one-value draws
    (the shared `int` draws anyway).
- Q: How do SC-R03G1803-002, 004 and 009 read as outcomes, and where do their test oracles go? → A: As outcomes with
  counts; the oracles are named as evidence beside the criteria ("Evidence oracles" under Success Criteria).
  - SC-002: an exhaustive count over every placement finds exactly one weaving placement, and an independent
    breadth-first search from the start finds exactly one woven state within the stated move count, reached in
    exactly that many moves, on 100 of 100 levels. SC-004: every platform the catalog runs on (the host and both
    supported iOS runtimes) loads the same catalog: its digest equals the pinned value on 3 of 3, and two compiles
    give identical bytes. SC-009: the pair-swap twin verdict equals an exhaustive relabeling test over every source
    permutation on 100% of the probe test's drafts, and every accepted level's hidden placement stays woven after the
    repair and is reached from the start by the witness.
  - The oracles (`WeaveSolverFixtures.plainCount` and `plainNearest`, `PuzzleValidator.certify` with `.goal`, the
    simulator runtimes iOS 27.2 and 26.5, the model's `relabel_twin_any` reading ported as a test helper) stay named
    in FR-R03G1803-006, the exit gates and "Evidence oracles"; the checklist item "technology-agnostic" is then
    honestly ticked.
  - **Rejected:** keeping the oracle names in the criteria (the checklist note of the specify session); dropping
    the counts (the criteria would no longer be measurable).
- Q: Does Wavefront Weaver stay in CI group c with band 5's acceptance of about 4.5 %, and what may its tests cost?
  → A: It stays in group c; each new suite at most 60 s in the mirror log, each test case under 30 s, and the move
  to group d past 459 s as before.
  - **Estimate** (model times × 13, the Photon Orchard factor: its Swift full compile 3.8 s against its model's
    0.3 s): the full compile 0.4 s → about 5 s (band 5, 343 attempts, 0.26 s → about 3.4 s); the probe test, per band
    until 20 accepted (at most 1,000 attempts, as Photon Orchard's), 28, 73, 78, 165 and 545 attempts, 889 drafts,
    0.54 s → about 7 s (band 5 about 5.2 s); the whole-catalog proof (certificate re-check, plain count, plain depth,
    `certify`; model 0.69 s with the full reachable count) → about 9 s; about 21 s in all (`clarify_budget.py`).
    The local group-c mirror was 297.5 s (`R03-G16-03.ci-mirror-c-r3`, after Polar Waveglass moved to group d;
    group d 324.0 s); with Photon Orchard's curriculum suites (about 14 s) and these about 333 s, 126 s under 459 s.
  - The 1,000-attempt grounding table is a measurement the lead repeats once on the Swift compiler during implement
    (the `probe-full` check, under `VC_PROBE_FULL=1`), not a CI case; the CI probe test (the `probe` check) stops
    each band at 20 accepted.
  - **Move procedure** (unchanged from R03-G17-03): if the group-c mirror with the new tests exceeds 459 s or a test
    case reaches 30 s, the lead moves `WavefrontWeaver` from group c's filter to group d's with a dated `ci.yml`
    comment naming the measured time and records `ci-mirror-d` and `ci-mirror-c-r2`, each exit 0 under 540 s. A suite
    over 60 s is split or trimmed (fewer probe attempts, never fewer catalog proofs) before any move.
  - **Rejected:** moving to group d now (group d is the fuller at 324.0 s and group c has room); a probe of 1,000
    attempts per band in CI (about 29 s locally and about 3 times that on CI runners); a wall-clock assertion.
- Q: Should the rare `detour` idea, the unused wavelengths 2 and 3 and four sources be kept, narrowed or redefined?
  → A: Kept as specified: `detour` keeps its definition, band 5 keeps λ 4, 6 and 12 and at most three sources; only
  the rationale is corrected. No model value changes.
  - `detour` (a source whose witness moves exceed the taxicab distance from its start to its hidden cell) is what
    authored 4 teaches ("When a rock stands in line, walk around it"); the model catalog has it on 5 levels: ww-022
    (authored 4), ww-066, ww-077, ww-085 and ww-091; in the 1,000-attempt probe on 4, 8, 5 and 2 accepted levels of
    bands 2 … 5. The idea gate needs introduction before use, not recurrence; a definition that counted any rock near
    a route would tag levels with no walk-around, and biasing the draft toward rocks on routes would change every
    band's draws and the digest.
  - **λ 2** cannot give a unique level: every arrival is 6 · d + φ, so a source's nodes depend only on the parity of
    its cell's coordinate sum, and every cell of that colour gives the same node set (model, band 5 at λ 2 only:
    0 of 300 accepted, ambiguous 268, twin 32, `clarify_lambda.py`). **λ 3** is feasible (12 of 300 accepted; λ 4:
    17, λ 6: 7, λ 12: 8) but adds no idea (`stride` is taught by λ 4 and 6) and would change band 5's draws and all
    its generated levels; a backlog band may use it. **Four sources** stay out by the first-world cap of band 5
    (world 9: 3 controls, Q6).
  - **Rejected:** dropping `detour` (authored 4 teaches a real rule: sources walk around rocks); redefining it by
    rock positions; adding λ 3 to band 5 now (the bands may only be narrowed after specify, and the gain is variety
    only); four sources (the archive cap).
- Q: Which refusals does the stored-catalog decoder make, in which order? → A: The Photon Orchard order with six
  Wavefront Weaver checks W1 … W6, every one `WeaveCurriculumError` with reason code `r3-g18.curriculum`; all are
  `resource` except `schema(n)` and `digest`. The full list is "Stored catalog refusals".
  - The six: W1 a "move" row of an anchored source or a "turn" row of a locked source (check 3, Photon Orchard's
    pinned-prism row); W2 a target that `physicalJudge` does not weave (check 4, before the contrast reads it); W3 a
    target with a legal pair swap, two movable sources both tunable or of equal phase (check 5, Photon Orchard's
    beam check; any legal swap keeps every node, so no node set is computed); W4 a contrast that is not the target's
    first listed move (check 6); W5 a repair count above 8 (check 7; Photon Orchard checks only below 0); W6 a
    missing contrast (the field is required, unlike Photon Orchard's optional one, because acceptance refuses
    `noContrast`; refused at the document's field decode).
  - Each is tested by one tampered copy of the stored catalog with its digest recomputed (SC-R03G1803-007); the rows
    are not in the digest, the target line is.
  - **Rejected:** re-solving or re-certifying at load (solver work at launch; the tests do it); computing node sets
    for W3 (the pair rule is exact: a swap of equal (cell, phase) multisets keeps every arrival list); an optional
    contrast.

### Lessons applied up front (from R03-G14-03 … R03-G17-03)

- **The idea gate precedes the duplicate check.** A copy of a catalog level compiled into an earlier band is refused
  `untaught`, not `duplicate`. The duplicate tests therefore compile authored 8's copies in band 4 (its own band),
  where each is refused `duplicate`; compiled in band 2 each copy is refused `untaught` (model, per copy: all five
  copies keep the ideas slide, shadow, depth, beacon; `cx.py`).
- **Documented declarations.** `documented-decls` is `python3 scripts/check_public_api.py --packages
  Packages/ExperiencesRound03/WavefrontWeaver --baseline .build/r03g1803-ww-api.txt --update` (it proves `///` on
  every public declaration); `documented-api` (`check_documented_api.py`) checks names only.
- **CI group c budget.** `WavefrontWeaver` is in `round03-host-tests` group c; the latest local group-c mirror took
  297.5 s (`R03-G16-03.ci-mirror-c-r3`, after Polar Waveglass moved to group d), before Photon Orchard's curriculum
  suites are counted. Wavefront Weaver stays in group c (clarify: about 21 s of new tests estimated, the mirror about
  333 s). Each new Wavefront Weaver suite stays at most 60 s in the mirror log; only the probe's write path
  compiles the whole catalog; each band is recompiled once per process; the CI probe test stops each band at 20
  accepted; no test case reaches 30 s; past 459 s the game moves to group d by the R03-G17-03 procedure.
- **No wall-clock assertions** (CI runners are about 3 times slower); time is printed (`PROBE …`), never asserted.
- **Type checking.** Test data built by loops or typed array literals, never nested-closure literals; plain `catch` on
  typed throws (a `catch let e as T` crashed CI's compiler).
- **Rebuild the planning index** with the specify commit (`python3 scripts/planning_index.py build`), and run the
  catalog check last before a record.

### Authored recipes (proposal; found on the exact model)

Found by drawing with each band's generator from `SeededRandom(derive(derive(S, 1000 + i), k))` (S the manifest seed,
i the authored index 0 … 9, k = 0, 1, …) and keeping the first accepted level that teaches the idea with a new key and
fingerprint (`authored.py`, `authored.json`). Cells are (x, y, z); sources cell, role and hidden phase p, in source
order s0, s1, …; Start lists every source's start cell and phase. Budget = moves + the band's slack. Each solves
uniquely in the stated moves with a certificate and a contrast (the target's first listed move and its judgement);
its ideas are the band's and earlier ones only; as a fixed recipe each probes `settled` (0 repair rounds).

| # | Idea | Lattice | Sources (hidden) | Rocks | Targets | Forbidden | Start | Moves | Budget | Contrast |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | tune | 3 × 3 × 1 λ12 | (0,0,0) dial p10 | — | (2,0,0); (1,1,0) | — | (0,0,0) p11 | 1 | 5 | s0 +1 `unwoven:0,1:` |
| 2 | slide | 4 × 3 × 1 λ12 | (1,2,0) glider p10 | — | (3,2,0); (0,1,0); (2,1,0) | — | (0,1,0) p10 | 2 | 6 | s0 x `unwoven:0,1,2:` |
| 3 | rock | 4 × 3 × 1 λ12 | (1,1,0) glider p11 | (0,2,0) | (1,2,0); (1,0,0) | — | (3,2,0) p11 | 3 | 7 | s0 x `unwoven:0,1:` |
| 4 | detour | 4 × 3 × 1 λ12 | (2,2,0) glider p9 | (3,1,0); (0,2,0); (2,1,0) | (3,0,0); (0,1,0) | — | (2,0,0) p9 | 4 | 8 | s0 x `unwoven:0,1:` |
| 5 | shadow | 4 × 4 × 1 λ12 | (3,0,0) glider p7 | — | (1,3,0) | (1,0,0) | (0,0,0) p7 | 3 | 6 | s0 y `unwoven:0:` |
| 6 | duet | 4 × 3 × 1 λ12 | (0,2,0) glider p0; (2,1,0) dial p9 | (2,0,0); (1,2,0) | (0,2,0) | — | (0,1,0) p0; (2,1,0) p7 | 3 | 6 | s0 Y `unwoven:0:` |
| 7 | depth | 4 × 3 × 2 λ12 | (0,2,0) glider p8 | (1,1,1); (1,0,1) | (3,1,0); (2,1,1); (2,0,0) | (3,2,0) | (3,1,1) p8 | 5 | 8 | s0 x `unwoven:0,1,2:` |
| 8 | beacon | 4 × 4 × 2 λ12 | (3,0,1) beacon p8; (0,2,0) glider p10 | — | (2,2,0); (0,0,0); (1,1,0); (0,1,1) | (1,0,1); (3,3,0) | (3,0,1) p8; (3,3,1) p10 | 5 | 8 | s1 x `unwoven:0,1,2,3:` |
| 9 | trio | 4 × 4 × 2 λ12 | (3,3,1) dial p7; (3,0,1) glider p8; (3,1,1) dial p9 | (2,1,0); (0,0,0); (2,3,1) | (1,1,0); (0,1,1) | (0,2,0); (0,1,0); (2,0,0) | (3,3,1) p3; (3,1,0) p8; (3,1,1) p10 | 7 | 9 | s0 +1 `unwoven:0,1:` |
| 10 | stride | 4 × 4 × 3 λ6 | (1,1,1) dial p10; (3,3,0) glider p0; (0,3,0) beacon p2 | (2,3,2); (0,0,1) | (1,1,2); (1,0,1) | (2,2,2) | (1,1,1) p6; (3,1,2) p0; (0,3,0) p2 | 8 | 10 | s0 +1 `unwoven:0,1:` |

Notes (at most 80 characters each):

1. "Turn the dial until the waves meet in phase on the marked cell."
2. "Slide the source: its distance sets when its crest arrives."
3. "Rocks block a source's path; waves pass over them."
4. "When a rock stands in line, walk around it."
5. "A forbidden cell must stay dark: no bright node may land there."
6. "Two sources: the contour lights only where both crests arrive."
7. "The lattice has layers: waves travel up and down too."
8. "A beacon never moves or turns; tune the others to it."
9. "Three sources, one contour."
10. "Shorter waves: bright rings repeat every few cells."

- Witnesses (moves `s<k> <axis>` with x y z X Y Z for +x +y +z −x −y −z, turns `s<k> ±1`): 1 s0 −1; 2 s0 x, s0 y;
  3 s0 X ×2, s0 Y; 4 s0 X, s0 y ×2, s0 x (the rock at (2,1,0) stands between start and target: 4 moves for a
  distance of 2); 5 s0 x ×3; 6 s0 y, s1 +1 ×2; 7 s0 y, s0 X ×3, s0 Z; 8 s1 X ×3, s1 Y, s1 Z; 9 s0 +1 ×4, s1 Y,
  s1 z, s2 −1; 10 s0 +1 ×4, s1 y ×2, s1 Z ×2.
- Solver work (enumeration nodes + discovered states) and certificate entries: 16/12, 19/12, 20/12, 21/12, 24/16,
  45/23, 45/24, 57/32, 743/65, 433/59.
- Authored 6's glider stands on its own target at the hidden placement (distance 0, phase 0); authored 9 and 10 mix
  three roles, and authored 10 is the only authored level with λ below 12.
- **Rejected:** hand-written recipes not checked on a model (a fair-looking contour may hold a second placement).

## Product meaning

A player of Wavefront Weaver meets 100 lattices in a fixed order. Each lattice is a small box of glass cells, up to
four on a side, holding one to three wave sources, a few rocks, a contour of marked target cells and some forbidden
cells. Every source sends out shells of one wavelength, and a cell glows as a bright node where every crest arrives in
phase. The player slides sources one cell at a time around rocks and each other and turns their phase dials until
every target glows and every forbidden cell stays dark. The first lattices teach one idea at a time: a dial and a
sliding source; a rock in the way and a walk around it; a forbidden cell and a second source; a lattice with layers
and a beacon that never moves; three sources and shorter waves. Every lattice solves within its move budget, has
exactly one weaving placement, can always be reached from its start, and differs from every other lattice even when
it is mirrored, turned or its objects are listed in another order. The same catalog appears on every device because
it is compiled from a fixed seed and checked against a pinned digest.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 lattices (Priority: P1)

The player opens Wavefront Weaver and finds 100 lattices in 5 bands of 20, from one dial in a flat lattice to three
sources in a lattice of three layers. Each lattice weaves within its budget.

**Why this priority**: without a catalog there is nothing to play; the scene, interaction and progression features
consume it.

**Independent Test**: load the catalog and check that it has 100 levels in band order, that each level is valid, and
that its stored witness replays to `solved` within the level's budget.

**Acceptance Scenarios**:

1. **Given** the curriculum manifest, **When** the catalog is compiled, **Then** it holds exactly 100 levels, bands
   1–5 with 20 each, in band order.
2. **Given** any catalog level, **When** its stored witness is checked with `WavefrontWeaverReplay.verify` and its
   moves are played through the public play followed by a commit, **Then** both give `solved` and the moves are at
   most the level's budget.

---

### User Story 2 - The same catalog everywhere (Priority: P1)

The catalog is a pure function of the manifest (id, seed, bands) and the authored levels. Compiling twice, or on
another platform, gives the same bytes and the same digest.

**Why this priority**: progress, hints and replays refer to levels by index and fingerprint.

**Independent Test**: compile twice and compare the digest with a pinned constant on the host and both simulators.

**Acceptance Scenarios**:

1. **Given** the stored catalog, **When** it is loaded on the host, iOS 27.2 and iOS 26.5, **Then** its digest equals
   the pinned value on all three.
2. **Given** the manifest with a different seed, **When** band 1 is compiled, **Then** at least one of its 18
   generated levels differs and its 2 authored levels are identical.

---

### User Story 3 - Each lattice is unique, reachable, proven and fair (Priority: P1)

Every catalog level has exactly one weaving placement in the whole space of its free cells and phases, proven by the
solver's refutation certificate and re-checked from the level alone; the hidden placement is reachable from the start
in the stated number of moves; a contrasting wrong move is judged by the field; and the move count lies in its band's
range. No two levels share a fingerprint or a geometry key.

**Why this priority**: an ambiguous, unreachable or trivial lattice breaks hints and teaching; duplicates waste the
catalog.

**Independent Test**: for every level, re-run the solver, re-check its certificate with
`WavefrontWeaverReplay.verifyCertificate` (count 1), run the plain placement count and the plain breadth-first depth
of FR-R03G1803-006 and `PuzzleValidator.certify`, and compare fingerprints and geometry keys pairwise.

**Acceptance Scenarios**:

1. **Given** a catalog level, **When** the solver runs, **Then** the result is `solved` (never `trivial`, `stranded`,
   `unsolvable` or `undecided`) with a solution count of 1, a certificate, a contrast and moves in the band's range.
2. **Given** the 100 levels, **When** their fingerprints and geometry keys are compared, **Then** all are distinct.

---

### User Story 4 - An authored teaching sequence (Priority: P2)

Each band opens with 2 authored lattices written as fixed recipes by the curriculum author, which introduce that
band's ideas, each with a one-line teaching note. Generated lattices fill the rest and use only ideas already taught.

**Why this priority**: teaching order matters for a premium game; generated levels alone would introduce ideas at
random.

**Independent Test**: check that the first 2 levels of each band are the authored ones with their idea tags, and that
no level uses an idea before the level that introduces it.

**Acceptance Scenarios**:

1. **Given** the catalog, **When** the first 2 levels of each band are read, **Then** they are the authored levels in
   their written order, each with its idea tag and note.
2. **Given** any level, **When** its ideas are listed, **Then** each was introduced at or before that level.

---

### User Story 5 - Refusals and reports (Priority: P2)

A curriculum author who writes a bad manifest or authored level gets a typed refusal naming the first bad value. A
band that cannot be filled within its attempt limit fails with a report of rejection counts by reason.

**Why this priority**: the compiler must fail closed.

**Independent Test**: feed at least 6 invalid inputs and one unfillable band and check each refusal's reason code and
the rejection counts.

**Acceptance Scenarios**:

1. **Given** a manifest whose band count is not 5, **When** compiled, **Then** it is refused with
   `r3-g18.curriculum`.
2. **Given** a band whose attempt limit is too small to fill it, **When** compiled, **Then** compilation fails with
   the band index and the rejection counts by reason; no partial catalog is returned.
3. **Given** an authored recipe whose two gliders share a locked phase (counterexample 1), **When** compiled, **Then**
   it is refused (`twin`) before its level is solved.

---

### Edge Cases

- **A walk that returns to the hidden placement** (or to any woven state): the level refuses its start
  (`startSolved`), counted as `invalidLevel` (model: 1 in the catalog compilation, 60 in 5,000 probe attempts).
- **A walk step with no move but the way back** (a glider boxed in by rocks, the lattice edge and other sources):
  `walk`.
- **A hidden placement with no move at all** (every free variable boxed in): no probe start, `frozen` (the committed
  `r03-g18-cx-strand` read as a recipe; 6 in 5,000 probe attempts).
- **A candidate the solver cannot decide within the work budget:** rejected as `undecided`, never accepted (it cannot
  occur in practice: the model's catalog needs at most 2,962 work units against 4,000,000).
- **Weaving placements exist but none is reachable:** `stranded` (counterexample 3; never for a walked start, since
  every move has a reverse).
- **Two movable sources that may exchange cells and phases** (both tunable, or of equal phase): the placement has a
  twin no cell can separate; rejected as `twin` before the probe (counterexample 1).
- **A competitor with the same node set** (a shell coincidence; counterexample 2), or a band whose "Most T" and
  "Most F" are reached (bands 1 and 2 allow no forbidden cell): rejected as `ambiguous`.
- **A candidate whose certificate would exceed 65,536 entries:** cannot occur (at most 6,912 placements in the model
  catalog); `uncertified` stays a guarded reason, and uniqueness is never accepted without a certificate.
- **A candidate whose move count lies outside the band's range** (a walk that folds back on itself): `outOfBand`; one
  whose moves plus slack exceed 60: `overBudget` (cannot occur: at most 10 + 2).
- **A candidate equal to an earlier level (geometry key, or fingerprint of its "ww-key" level at budget 60: lattice
  symmetry and object order included):** rejected as `duplicate`; a key repeated across bands fails the compilation
  through `joinBands`.
- **A candidate that uses an idea its band has not introduced:** rejected as `untaught` (generated levels never meet
  it: each later idea needs a shape feature earlier bands lack, see "Ideas"; an authored recipe or a copy compiled
  in an earlier band does).
- **A candidate with no contrast:** cannot occur for a solved witness (every move from a woven state un-weaves a
  target, and a target of a solved witness has a move: the move back along the witness).
- **A level marked `certifiedImpossible` that the solver solves** (counterexample 3): its commit ends `impossible`, the
  witness does not replay, and it is rejected as `unverified`; the compiler never sets the flag.
- **A witness that needs more moves than its level's budget** (`r03-g18-cx-tight`, counterexample 3): the play
  refuses the move past the budget (`budgetExhausted`), `verify` is false, and a stored entry carrying such a level is
  refused.
- **A source standing on a target or forbidden cell:** allowed (its own arrival is its phase); the model catalog holds
  such placements (authored 6).
- **A one-layer lattice and the key:** the z reversal moves no cell, so half of its symmetry images repeat; the least
  fingerprint is unchanged.
- **An authored level outside its band's move range:** allowed; authored levels are checked against moves 1 … 12 with
  their own slack.
- **An authored level that fails any check:** compilation is refused; authored levels are never skipped.
- **Seed 0 or the largest seed:** valid; seeds are full 64-bit values.
- **A stored catalog with another schema, entry count or digest:** refused (`schema(n)`, `resource`, `digest`; Q8);
  the app never loads a partial or tampered catalog.
- **Which reasons a test reaches** (by stage; T-R03G1803-020). Reached: draft `blocked` (2 × 1 × 1 shape "gg",
  rocks 1 … 1), `twin` (cx-pair; `generate` on the "ff" shape), `frozen` (cx-strand as a recipe), probe
  `invalidLevel` (a target on a rock; a glider whose hidden cell holds a rock: `solve` throws `.start("board")`), probe
  `targetFails` and `unsolvable` (a dial in 3 × 1 × 1), repair `ambiguous` (cx-corner), `walk` (a glider in 2 × 1 × 1
  walked 2 … 2), start `invalidLevel` (a seeded probe draft, band index 2 attempt 8 on the model), acceptance
  pre-check `targetFails`, acceptance `invalidLevel` (internal budget 0), `stranded` (cx-strand), shared `undecided`
  (internal budget 1 on cx-corner), `ambiguous` (cx-corner), `outOfBand`, `unverified` (cx-tight, cx-flag),
  `overBudget` (slack 60), `untaught`, `duplicate`. Guards with an asserting test of their argument: shared `trivial`
  (a woven start throws `startSolved`), probe `uncertified` and `undecided` and shared `uncertified` (placement-space
  bound, analyze F2), shared `unsolvable` and `targetFails` (the hidden placement weaves and is a board),
  `noContrast` (a solved target has the reverse of the witness's last move), and the three stage guards of
  T-R03G1803-040: draft `invalidLevel` (a shape without a size or without a pattern is refused before any draw, the
  generator unchanged, and the manifest refuses that shape as `sizes` or `patterns` in every band, so no checked
  manifest reaches it), the probe's `invalidLevel` after a certified trivial solve with more than one solution
  (`goal` is non-nil whenever the probe level builds: the 20 seeded drafts per standard shape and every probe draft),
  and the start's second `walk` (every successful walk of those drafts replays with `PuzzleReplay.replayed` from the
  hidden placement to the walked start).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1803-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order (proposal: the
  contract allows 96 or 100; 100 matches the archive's 10 worlds of 10 and gives every band 20 levels).
- **FR-R03G1803-002**: Compilation MUST be a pure, deterministic function of the manifest (id, seed, bands) and the
  authored levels, with no clock, no system random source and no file input.
- **FR-R03G1803-003**: Each band MUST state its shape: lattice sizes, wavelengths, role patterns, rock, target and
  forbidden ranges, the most targets and forbidden cells after the repair, walk range, move range, slack, attempts
  and allowed ideas, as in the band table and the rules of Q2, within the shape bounds of §Input schema; a manifest is
  checked in the order stated there before any level is built.
- **FR-R03G1803-004**: A generated level MUST be built from a hidden placement: sources drawn by role, phases set so
  the first target is a node, further targets drawn among the placement's nodes and forbidden cells among its
  non-nodes, the pair-swap twin test, the node-separating repair while another placement weaves, and a start walked
  from the hidden placement through the shared `PuzzleWalk` (Q2).
- **FR-R03G1803-005**: Every catalog level MUST be accepted only through the shared `CurriculumAcceptance` with every
  check, after the R03-G18-02 solver returns `solved` within its work budget, with the hidden placement as its target,
  moves in the band's range and at most the level's budget, a contrast, and a stored witness that
  `WavefrontWeaverReplay.verify` accepts; a `stranded` result MUST be refused as `stranded` (Q4).
- **FR-R03G1803-006**: Every catalog level MUST have exactly one weaving placement in the whole space, proven by the
  solver's refutation certificate, which `WavefrontWeaverReplay.verifyCertificate` re-checks to a count of 1. The
  independent plain count `WeaveSolverFixtures.plainCount` (every value vector judged by the plain
  `WeaverFixtures.plainJudge`) MUST be 1 at the stored target; the plain breadth-first depth
  `WeaveSolverFixtures.plainNearest` MUST equal the move count (reachability); and `PuzzleValidator.certify` with the
  `.goal` promise and depth = moves MUST agree (verdict `.valid`, one solved state, shortest = moves) on every level.
- **FR-R03G1803-007**: No two catalog levels MAY share a geometry key or the fingerprint of their level rebuilt with
  id "ww-key" and budget 60 (Q5).
- **FR-R03G1803-008**: The first 2 levels of each band (10 in all) MUST be authored teaching levels, each with an idea
  tag and a note of at most 80 characters. No level MAY use an idea before the level that introduces it; idea use is
  defined below.
- **FR-R03G1803-009**: Each band MUST bound its attempts (at most 10,000 per level). A band that cannot be filled MUST
  fail with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G1803-010**: The catalog MUST have a digest over its catalog id and one line per level (fingerprint, move
  count, target line), pinned in tests. The catalog is stored as a JSON resource (schema 1) through the shared
  `CurriculumDocument` that host tests recompile byte for byte (each band in one test case, and one generated slot per
  band through `CurriculumBandFiller.fillOne` from the stored earlier slots); the app loads only a resource whose
  schema, entries and digest check (resource `WavefrontWeaverCurriculum.json`, the fields of Q8, the decode order and
  refusals of "Stored catalog refusals").
- **FR-R03G1803-011**: Each level MUST carry a variety record from R03-F07's `LevelVarietyPlanner` and its archived
  world and tier, so the scene can vary its look without changing the rules.
- **FR-R03G1803-012**: Invalid manifests and authored levels MUST be refused with a typed error
  (`WeaveCurriculumError`, `r3-g18.curriculum`) naming the first bad value, through the shared
  `CurriculumManifestCheck`. Band assembly MUST use the shared `CurriculumBandAssembly` (`joinBands`) and
  `CurriculumBandFiller` (`fill`, `fillOne`), the repair the shared `CurriculumRepair` with `CurriculumDraw.competitor`,
  the start the shared `PuzzleWalk.walk` and `PuzzleReplay.replayed`, the idea gate the shared
  `CurriculumIdeas.isTaught`, the twin test the shared `CurriculumIdeas.firstTwin`, the key the shared
  `CanonicalJSON.leastFingerprint` over the images of the shared `LatticeSymmetry`, the text helpers the shared
  `CurriculumText` and the envelope the shared `CurriculumDocument` with `decodeCatalog`. The R03-G18-01 and R03-G18-02
  code keeps its behaviour and every pin; new game code goes into new files of `WavefrontWeaverCore`.

### Band shapes (the `probe` check may only narrow them)

Every level keeps the ranges of R03-G18-01. Moves are the witness's move count; budget = moves + slack, at most 60.
Roles: g glider (movable, locked), d dial (anchored, tunable), f free (movable, tunable), b beacon (anchored, locked).
"Targets" and "Forbidden" are the drawn counts; "Most T" and "Most F" the largest counts after the repair. "Space" is
the product of `domainSizes` (cells per movable source, 12 per tunable one).

| Band | Name | Lattices | λ | Patterns | Rocks | Targets | Forbidden | Most T | Most F | Walk | Moves | Slack | Space | Allowed |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | first-ripple | 3×3×1, 4×3×1, 4×4×1 | 12 | d, g, f | 0 | 1–2 | 0 | 4 | 0 | 1–3 | 1–2 | 4 | 9–192 | tune, slide |
| 2 | stepping-stones | 4×3×1, 4×4×1 | 12 | g, f | 1–3 | 1–3 | 0 | 6 | 0 | 2–5 | 2–4 | 4 | 12–192 | + rock, detour |
| 3 | two-voices | 4×3×1, 4×4×1 | 12 | gd, dg, gg, g | 0–2 | 1–3 | 0–1 | 6 | 4 | 3–6 | 3–5 | 3 | 12–256 | + shadow, duet |
| 4 | deep-water | 3×3×2, 4×3×2, 4×4×2, 3×3×3 | 12 | gd, dg, gb, bg, gg, g | 0–2 | 1–3 | 0–2 | 7 | 5 | 5–9 | 5–7 | 3 | 18–1,024 | + depth, beacon |
| 5 | full-chorus | 4×4×2, 4×3×3, 4×4×3 | 4, 6, 12 | gdb, dgb, gbd, gdd, dgd, ggb | 0–3 | 2–4 | 0–2 | 8 | 6 | 7–12 | 7–10 | 2 | 384–6,912 | + stride, trio |

Attempts: 2,000 per level in every band of the standard manifest (research D11; within the bound 1 … 10,000; the lead
may change them after the `probe` check, never the ranges above).

Grounding (specify-time probe on the exact model, `probe.py`, 1,000 attempts per band from
`SeededRandom(derive(0x1803 ^ band, k))`, no seen set; implement's `probe` check repeats it on the Swift compiler
under `VC_PROBE_FULL=1`):

| Band | Accepted | Rejections | Moves (count) | Repair rounds | Work max | Cert. max |
|---|---|---|---|---|---|---|
| 1 | 537 | ambiguous 271, outOfBand 192 | 1: 296, 2: 241 | 0: 281, 1: 146, 2: 92, 3: 18 | 231 | 192 |
| 2 | 372 | ambiguous 428, outOfBand 120, walk 57, invalidLevel 18, frozen 5 | 2: 178, 3: 142, 4: 52 | 0: 165, 1: 123, 2: 70, 3: 14 | 273 | 192 |
| 3 | 333 | ambiguous 387, outOfBand 213, twin 35, invalidLevel 20, walk 11, frozen 1 | 3: 177, 4: 117, 5: 39 | 0: 159, 1: 132, 2: 38, 3: 4 | 178 | 76 |
| 4 | 127 | outOfBand 543, ambiguous 270, twin 38, invalidLevel 21, walk 1 | 5: 83, 6: 30, 7: 14 | 0: 35, 1: 48, 2: 29, 3: 12, 4: 1, 5: 2 | 1,067 | 280 |
| 5 | 45 | ambiguous 623, outOfBand 283, twin 48, invalidLevel 1 | 7: 29, 8: 10, 9: 5, 10: 1 | 0: 12, 1: 19, 2: 13, 3: 1 | 2,962 | 180 |

The construction's own rejections (`ambiguous` after the repair, `outOfBand` from a walk that folds back, `twin`) are
the cost; `blocked`, `stranded`, `untaught`, `targetFails`, `trivial`, `unsolvable`, `undecided`, `uncertified`,
`overBudget`, `noContrast` and `unverified` never occurred. The 5,000 attempts took 2.2 s on the model. Contrasts are
always the target's first listed move: a glider's or free source's step +x, or a dial's turn +1.

A full model compilation (`catalog.py`, mirroring `CurriculumBandFiller` and `CurriculumBandAssembly` exactly: per
band the 2 authored recipes first, then generated positions 2 … 19 with level seed `derive(S, 20 · band + position)`
and attempt seeds `derive(levelSeed, k)`, a per-band seen set) filled every band in 41, 49, 64, 105 and 343 attempts;
rejections ambiguous 290, outOfBand 198, twin 18, walk 5, invalidLevel 1 (no `duplicate`); 100 distinct keys and 100
distinct fingerprints; generated medians 2, 3, 4, 5 and 7; at most 6 repair rounds (band 5); solver work at most 24,
243, 102, 275 and 2,122 and certificates at most 16, 192, 38, 65 and 189 per band; 51 levels with one source, 29 with
two and 20 with three. Every entry was re-checked independently (`validate.py`: the level rules, the `g1802` solver
model, a plain brute force over every placement — at most 6,912 — the witness replayed within the budget, the
contrast the first listed move: 100 of 100) and through the `certify` rule (`certify.py`: one solved state within
depth = moves on 100 of 100; at most 11, 34, 94, 246 and 2,298 explored states per band; at most 6,192 reachable
states). Idea use over the 100 levels: tune 52, slide 91, rock 65, detour 5, shadow 44, duet 45, depth 40, beacon
18, trio 20, stride 14. The whole compilation took 0.4 s on the model.

### Ideas

Two authored levels open each band: band 1 `tune`, `slide`; band 2 `rock`, `detour`; band 3 `shadow`, `duet`;
band 4 `depth`, `beacon`; band 5 `trio`, `stride`. Idea use: `tune` by a witness turn; `slide` by a witness move;
`rock` by a rock; `detour` by a source whose witness steps (its "move" rows; turns not counted) exceed the taxicab
distance between its start and hidden cells; `shadow` by a forbidden cell; `duet` by 2 or more sources that are not
beacons; `depth` by a lattice of 2 or
more layers; `beacon` by a beacon; `trio` by 3 or more sources; `stride` by a wavelength below 12. An idea is
introduced at the first level of the band whose authored levels carry its tag (the band's 2 authored levels introduce
its ideas together). No band's shape can produce a later band's idea: bands 1 and 2 have one source and no forbidden
cell, band 1 no rock (so no detour), bands 1 … 3 are flat, only bands 4 and 5 hold beacons, only band 5 has three
sources or λ below 12; `untaught` therefore arises only for an authored recipe or a copy compiled in an earlier band.
`detour` is the rarest idea (clarify): the model catalog uses it on 5 levels, ww-022 (authored 4), ww-066, ww-077,
ww-085 and ww-091; introduction before use is required, recurrence is not.

### Input schema (proposal)

- **Manifest:** `id` (lowercase slug, "wavefront-weaver"), `seed` (UInt64; the standard manifest uses
  0x000048bc147bed29), `bands` (5 entries), `authored` (10 recipes).
- **Band:** `name` (1 … 32 characters), `count` (20), `authored` (2), `attempts` (1 … 10,000), lattice sizes
  (non-empty, each valid for R03-G18-01), `wavelengths` (non-empty, each of 2, 3, 4, 6, 12), `patterns` (non-empty,
  each 1 … 4 letters of g, d, f, b, not all b), `rocks` within 0 … 16, `targets` within 1 … 8, `forbidden` within
  0 … 8, `mostTargets` within targets.upper … 8, `mostForbidden` within forbidden.upper … 8, `walk` (a range within
  1 … 60), `moves` (a range within 1 … 12, its upper bound at most walk.upper), `slack` (0 … 10), allowed ideas; the
  values are the table above.
- **Manifest checks, in order** (each reason reachable): the id a lowercase slug of 1 … 64 (`manifest("id")`);
  5 shapes and 10 recipes (`manifest("shapes")`, `manifest("authored")`); per shape in band order the first field
  outside the bounds above (`shape(band:reason:)`: `name`, `sizes`, `wavelengths`, `patterns`, `rocks`, `targets`,
  `forbidden`, `mostTargets`, `mostForbidden`, `walk`, `moves`, `slack`, `attempts`); per recipe
  (`recipe(index:reason:)`): a start equal to the hidden placement ("start", checked before the level build, which
  would otherwise refuse it first as `startSolved`), the level at the start (id "ww-key", budget 60; the level's own
  reason code), the hidden placement a board of that level (`isBoard`, which also checks its length, cells, phase
  range, anchors and locks) that `physicalJudge` weaves (one reason, "target"), "slack", "idea", then "note".
  The twin test and the probe are not manifest checks: they run in
  the compiler's authored check (`recipe(index:reason: "twin")`, `"frozen"`, `"ambiguous"`; US5 scenario 3).
- **Authored level:** a fixed recipe (size, wavelength, hidden source cells and phases, anchored and locked sources,
  rocks, targets, forbidden cells, start cells and phases, slack), an `idea` tag and a `note`.
- **Catalog entry** (Q8): `attempt`, `authored`, `band`, `contrast` ({move, reason}), `idea` and `note` (authored
  levels), `index`, `level` (canonical JSON object), `moveCount`, `moves` (rows), `palette`, `repairs`, `slot`,
  `solutionCount`, `target` ({"cells", "phases"}), `tier`, `variety`, `work`, `world`; no certificate is stored.

### Stored catalog refusals

Every refusal is a `WeaveCurriculumError` with reason code `r3-g18.curriculum`; the case is `resource` unless named.
The order is Photon Orchard's (`PhotonOrchardCurriculum.decode`, `StoredEntry.entry()`, `checkPositions`) with six
Wavefront Weaver checks W1 … W6 (clarify). Decode order (`decodeCatalog`): unreadable bytes or a missing schema →
`resource`; schema other than 1 → `schema(n)`; a missing or mistyped field (**W6:** `contrast` is a required field of
every entry, unlike Photon Orchard's optional one, since acceptance refuses `noContrast`) or a noncanonical seed →
`resource`. Then per entry, in this order:

1. a level that `WavefrontWeaverLevel.decode` refuses (its own order, noncanonical bytes included), or a level id
   other than `CurriculumText.levelID(prefix: "ww", index:)` of the entry's index;
2. an unknown idea;
3. a move row that names no source (`WavefrontWeaverField.source(_:id:)`), has a kind other than "move" or "turn", an
   axis outside 0 … 5 or a turn other than +1 or −1; **W1:** a "move" row of an anchored source or a "turn" row of a
   locked source;
4. a move count other than the rows' count; a target that is not a board (`WavefrontWeaverPuzzle.isBoard`); **W2:** a
   target that `physicalJudge` does not weave;
5. **W3:** a target with a legal pair swap: two movable sources that are both tunable or share a phase (a relabeling
   twin, counterexample 1; any legal swap keeps every arrival list, so no node set is computed);
6. a contrast whose row fails check 3 or whose reason is not the `canonicalText` of `physicalJudge` after the move;
   **W4:** a contrast that is not the target's first listed move (`WavefrontWeaverPuzzle.moves(in:)`);
7. a slot outside 0 ..< 20, a negative attempt, a negative repair count, **W5:** a repair count above 8, a solution
   count other than 1;
8. a witness that `WavefrontWeaverReplay.verify` refuses (a budget below the moves, `r03-g18-cx-tight`; the
   `certifiedImpossible` flag, `r03-g18-cx-flag`);
9. a world other than index / 10 + 1 or a tier other than the world.

Then over the catalog: an entry count other than 100, an entry whose index is not its position or whose band
(0-based) is not index / 20, an entry whose `authored` is not (index mod 20 < 2) or whose idea and note are not present
exactly when authored → `resource`; last, a stored digest that differs from the recomputed one → `digest`. Cost per
entry: one level decode, one judgement of the target, one judgement of the contrast and one replay; no solve. Not
re-derived at load: `palette`, `variety`, `work`, `attempt` and `repairs` beyond the ranges above, and the uniqueness
proof; the host tests' byte equality with a fresh compile covers them (FR-R03G1803-010). Each of W1 … W6 is tested by
one tampered copy of the stored catalog with its digest recomputed (SC-R03G1803-007).

Impossible states, each refused or never produced:

- a catalog with fewer or more than 100 levels;
- a level whose witness does not verify, or whose moves exceed its budget;
- a level with more than one weaving placement, or whose uniqueness has no certificate;
- a level whose hidden placement has a relabeling twin or a competitor with the same node set;
- a level whose hidden placement cannot be reached from its start (`stranded`);
- a level whose hidden placement leaves a target dark or burns a forbidden cell;
- two levels with the same "ww-key" fingerprint or geometry key (lattice symmetry and object order included);
- a level that uses an idea before its introduction;
- a level marked `certifiedImpossible`.

### Nonfunctional guardrails

- Pure logic, deterministic, `Sendable` values; integers only (the one `Double` field is the variety record of the
  shared `LevelVarietyPlanner`, kept out of the digest, Q9); no clock or system random source.
- Each test case runs under 30 s on the host (measured, not asserted on CI); solver work is counted, never timed.
- **Compile cost.** The model's attempts need at most 2,962 work units each (enumeration nodes plus discovered
  states), the probe at most 9 solves per attempt (8 repair rounds), a geometry key at most 48 images, and the whole
  catalog about 600 attempts; the model compiles it in 0.4 s. Estimated Swift times (model × 13, the Photon Orchard
  factor; clarify): the full compile about 5 s (band 5 about 3.4 s), the probe test about 7 s (band 5 about 5.2 s),
  the whole-catalog proof about 9 s. The implement runs measure the Swift compile per band (research §Tuning) and
  split a band into per-slot cases only if one nears 30 s.
- The stored resource is decoded once and stays under 1 MB (proposal; the generated file's byte count is recorded in
  the plan's Tuning).
- **CI time:** the tests stay in `round03-host-tests` group c (local mirror 297.5 s at R03-G16-03 after the Polar
  Waveglass move; group d 324.0 s; estimate with Photon Orchard's and these suites about 333 s); each new Wavefront
  Weaver suite at most 60 s in the mirror log (a longer one is split or its probe trimmed, never its catalog proofs),
  each test case under 30 s, and the group-c mirror at most 459 s, else `WavefrontWeaver` moves to group d with a
  dated `ci.yml` comment and `ci-mirror-d` and `ci-mirror-c-r2` recorded.
- **No ads, privacy, licensing, paid content.** No advertising, analytics or identifiers; the app reads only the
  bundled resource and stores or sends nothing. Every level is generated by this code from a fixed seed or written
  as a recipe found and checked on the lead's model; no external, copied or purchased puzzle content. R03-G18 is
  premium through the shared purchase controller; this feature adds no purchase path or gate.

### Key Entities

- **Curriculum manifest:** id, seed, bands, authored recipes.
- **Band shape:** lattice sizes, wavelengths, role patterns, rock, target and forbidden ranges, most targets and
  forbidden cells, walk range, move range, slack, attempts, allowed ideas.
- **Authored level:** recipe, idea tag, note.
- **Catalog:** id, seed, entries, rejection totals, digest; stored as schema 1 (Q8).
- **Catalog entry:** index, band, world, tier, level, target, moves, move count, solution count, work, contrast,
  repair rounds, slot, attempt, idea and note, palette, variety.
- **Curriculum error:** `WeaveCurriculumError` (`manifest`, `shape`, `recipe`, `exhausted`, `schema`, `digest`,
  `resource`), reason code `r3-g18.curriculum`.
- **Hidden placement** (internal): every source's cell and phase at the solution; the probe start is it after its
  first listed move, the start it after the walk.

## Success Criteria *(mandatory)*

- **SC-R03G1803-001**: The catalog holds 100 levels, 20 per band, and 100% of witnesses verify within their level's
  budget.
- **SC-R03G1803-002**: 100% of levels have exactly one weaving placement, each proven by a certificate re-checked to a
  count of 1; on 100 of 100 levels an exhaustive count over every placement finds exactly that one, and an
  independent breadth-first search from the start reaches it in exactly the stated number of moves and finds no
  other woven state within that depth (model: 100 of 100, at most 6,912 placements and 2,298 explored states).
- **SC-R03G1803-003**: 0 duplicate "ww-key" fingerprints and 0 duplicate geometry keys among the 100 levels; a
  mirrored copy, an axis-swapped copy, a layer-flipped copy, a copy with its sources and cells relisted and a copy
  with all four of authored 8 are each refused `duplicate` in band 4 and `untaught` in band 2 (model: six
  fingerprints, one key, one solution and 5 moves each).
- **SC-R03G1803-004**: Every platform the catalog runs on (the host and both supported iOS runtimes) loads the same
  catalog: its digest matches the pinned value on 3 of 3, and compiling twice gives identical bytes.
- **SC-R03G1803-005**: The first 2 levels of each band are its authored levels in order; 0 levels use an idea before
  its introduction.
- **SC-R03G1803-006**: Within each band the generated levels' move counts never decrease, and the median move count
  of each band's 18 generated levels rises strictly from band 1 to band 5 (model: 2, 3, 4, 5, 7).
- **SC-R03G1803-007**: At least 6 invalid inputs are refused with `r3-g18.curriculum`, 1 unfillable band fails with
  its index and rejection counts, and the 3 counterexamples below are each caught as stated; each of the six Wavefront
  Weaver decoder checks refuses one tampered copy of the stored catalog whose digest was recomputed.
- **SC-R03G1803-008**: The host and simulator tests pass; the CI job runs them; the VisualCore API baseline is
  unchanged and every R03-G18-01/02 pin is unchanged; the reference regression passes 7 of 7; the group-c mirror stays
  at most 459 s or `WavefrontWeaver` is moved to group d by the procedure above.
- **SC-R03G1803-009**: For 100% of the probe test's drafts the pair-swap twin verdict equals an exhaustive relabeling
  test over every source permutation (model: 15,000 drafts and the probe test's 889, 0 disagreements), and for 100% of
  accepted levels the repair left the hidden placement woven and the walked start reaches it by the witness.

Evidence oracles (clarify; named here so the criteria stay outcomes): SC-R03G1803-002 by
`WavefrontWeaverReplay.verifyCertificate`, `WeaveSolverFixtures.plainCount` (every value vector judged by the plain
`WeaverFixtures.plainJudge`), `WeaveSolverFixtures.plainNearest` and `PuzzleValidator.certify` with the `.goal`
promise and depth = moves (FR-R03G1803-006); SC-R03G1803-004 by the host run and the simulator runs on iOS 27.2 and
iOS 26.5 (exit gates); SC-R03G1803-009 by a test helper that tries every permutation of the sources allowed by their
anchors and locks with the node list as key (the model's `relabel_twin_any`), and by `physicalJudge` of the hidden
placement after the repair and `WavefrontWeaverReplay.verify` of the witness.

### Model predictions (for the tests; the Swift values are the evidence)

- Authored recipes 1 … 10: the moves, budgets, witnesses and contrasts of the table above; solution count 1; solver
  work and certificate entries as listed there.
- Authored fingerprints of the "ww-key" level at budget 60 (the model's canonical encoding gives the pinned Swift
  fingerprints of all 10 committed R03-G18-01 fixtures, so the tests may compare): authored 1 35eaada716dc60ffed7c…,
  authored 8 65a704ee12e564980658…; the stored ww-001 fingerprint 92ba12905b07cc131bc4….
- Generated levels: for a Swift compiler that follows Q2 exactly, every line of the digest and the digest itself
  (Q9); the tests pin the Swift values by the RECORD rule, and the lead compares them with the model's. The catalog's
  first generated slot (position 2) is accepted at attempt 0, 1, 3, 4 and 3 in bands 1 … 5 (model).
- First drafts (clarify; pinned by the compiler tests as model values): attempt 0 of position 2 in each band, from
  `SeededRandom(derive(derive(S, 20 · band + 2), 0))`, band 0-based; draws counted as `int` calls.

| Band | Level seed | Lattice, λ | Sources (cell, role, hidden φ) | Rocks | Targets | Forbidden | Draft draws | Verdict | Attempt draws |
|---|---|---|---|---|---|---|---|---|---|
| 1 | 3aaf3520231b9acc | 4 × 4 × 1, 12 | (3,1,0) dial p10 | — | (2,0,0); (3,3,0) | — | 9 | accepted (2 moves, 0 repairs, line "3,1,0p10") | 12 |
| 2 | 46e8af86d77dd369 | 4 × 3 × 1, 12 | (3,1,0) free p11 | (1,0,0); (1,2,0); (1,1,0) | (2,1,0); (3,0,0) | — | 12 | outOfBand | 16 |
| 3 | a32d783a77e10157 | 4 × 4 × 1, 12 | (3,0,0) glider p11; (0,1,0) glider p9 | (3,3,0); (1,3,0) | (2,0,0) | (0,2,0) | 12 | ambiguous | 12 |
| 4 | 558b37af7b913d65 | 4 × 3 × 2, 12 | (0,1,1) glider p0; (1,1,1) glider p11 | (0,2,0) | (0,1,1) | (0,0,0) | 11 | ambiguous | 11 |
| 5 | 3ed9dafecc3fc435 | 4 × 3 × 3, 4 | (1,0,2) glider p6; (3,1,0) glider p3; (3,0,0) beacon p6 | (0,0,0) | (3,0,2); (2,0,1); (1,0,0) | (1,1,0) | 14 | ambiguous | 14 |
- Counterexamples: the values of the section below.
- `LatticeSymmetry.symmetries(of:)` counts used by the key: 8 for 4 × 3 × 1, 4 × 3 × 2; 16 for 3 × 3 × 1, 4 × 4 × 1,
  3 × 3 × 2, 4 × 4 × 2, 4 × 3 × 3, 4 × 4 × 3; 48 for 3 × 3 × 3 (R03-G17-03's oracle).

## Replay, invalid actions, UI and limits

- **Replay strategy:** the catalog is a pure function of the manifest and authored levels; its digest is pinned on 3
  platforms. Each level's witness replays through `WavefrontWeaverReplay`.
- **Invalid input:** a bad manifest or authored level is refused with a typed error before any generation.
- **UI behaviour:** none in this feature, so UX clarity, accessibility and GLSL3 portability do not arise here (no
  view, no shader). R03-G18-04 and R03-G18-05 render levels and own the GLSL checks; later features show the
  catalog, teaching notes and progress and own their UX and accessibility checks.
- **Limits:** 100 levels; at most 10,000 attempts per level; solver work budget 4,000,000 per solve; certificates at
  most 65,536 entries; at most 8 repair rounds; at most 48 key images; levels within the ranges of R03-G18-01 (sides
  1 … 4 and 2 … 64 cells, λ of 2, 3, 4, 6, 12, 1 … 4 sources, 0 … 16 rocks, 1 … 8 targets, 0 … 8 forbidden cells,
  phases 0 … 11, budget 1 … 60); the model catalog uses at most 3 sources, 3 rocks, 4 targets and 4 forbidden cells.

## Counterexamples (real cases the compiler must catch)

Each was reproduced on the exact model of the committed rules (2026-12-25; `cx.py`, `cx.json`); the compiler tests
reproduce them with the Swift solver. Counterexample 3 uses committed R03-G18-02 test levels (`WeaveSolverFixtures`);
1 and 2 are new compiler test levels (proposal).

1. **A twin by relabeling.** `r03-g18-cx-pair` (3 × 3 × 1, λ 12; two gliders with locked phase 9, hidden at
   (0,0,0) and (2,0,0); target (1,2,0), at distance 3 from both; start s0 at (0,1,0); budget 8). Only two placements
   weave: the hidden one and its relabeling (s0 at (2,0,0), s1 at (0,0,0)); every arrival is the same in both, so no
   target or forbidden cell can separate them. From its start the solver returns `solved` with solution count 2, 1
   move (s0 Y), enumeration work 28, 4 discovered states, a certificate of 25 entries and the contrast s0 x
   `unwoven:0:`. As a recipe, `CurriculumIdeas.firstTwin` over the pair swaps returns the pair (0, 1), so it is refused
   as `twin` before the probe; were it carried on, the probe counts 2, the competitor is the relabeling, the repair
   finds no cell (the node sets are equal) and the verdict is `ambiguous`.
2. **A competitor no cell separates.** `r03-g18-cx-corner` (4 × 4 × 1, λ 12; one free source hidden at (0,0,0) with
   phase 6; target (3,3,0); start (0,0,0) phase 0; budget 12). The source's shell of radius 6 meets the lattice only
   at the far corner, and so do the shells from (1,0,0) and (0,1,0) with phase 7, (1,1,0) with phase 8 and (3,3,0)
   with phase 0: five placements with the node set {(3,3,0)} among the 16 that weave. From its start the solver
   returns `solved` with solution count 16, 6 moves (s0 x ×3, s0 y ×3, to (3,3,0) phase 0), enumeration work 209, 82
   discovered states, a certificate of 192 entries and the contrast s0 X `unwoven:0:`. As a recipe the twin test
   passes (one source), the probe counts 16, the competitor is (1,0,0) phase 7 with the same node set, the repair
   returns nil even with 8 targets and 8 forbidden cells allowed, and the candidate is `ambiguous` in every band.
3. **Unreachable, dishonestly flagged, or over budget.** `r03-g18-cx-strand` (3 × 1 × 1, λ 12, one source locked at
   phase 0 at (0,0,0), a rock at (1,0,0), target (2,0,0), budget 10): the solver returns
   `stranded(solutionCount: 1, reachable: 1, work: 5)` with a 3-entry certificate, and the compiler's acceptance
   refuses it as `stranded` (a solver that reported `unsolvable` would hide a weaving placement; one accepted as
   solved would promise an unreachable state); read as a recipe with its only weaving placement hidden, it is refused
   even earlier as `frozen` (that placement allows no move). `r03-g18-cx-flag` (`r03-g18-cx-wrap`'s data flagged
   `certifiedImpossible`) is solved in 1 turn (s0 −1, solution count 1, work 16, certificate 12, `contradictsFlag`
   true) and refused as `unverified` (the commit ends `impossible`); unflagged it is accepted with moves 1 … 12 and
   slack 4. `r03-g18-cx-tight` (`r03-g18-line`'s data at budget 3) needs 4 turns (s0 +1 ×4, work 21): the acceptance
   replayed at its own budget 3 is `unverified`, the same data at budget 60 is `outOfBand` against band 1's moves
   1 … 2, and the decoder refuses a stored entry carrying it (`resource`). The compiler never sets the flag and always
   stores budget = moves + slack.

## Rejection as a duplicate

The feature is rejected if `WavefrontWeaverCore` already holds a level catalog or compiler. It does not: `Core/`
holds Field, Level, Play, Puzzle, Replay and Solver only, and `Package.swift` declares no resources for
`WavefrontWeaverCore` (checked 2026-12-25 at commit 62cfe12b2; none of the proposed type names occurs under
`Packages/` or `Apps/`). It is also rejected if it would add a second solver, a second judgement, a second acceptance
verdict, a second walk, a second symmetry enumeration or a second catalog format beside R03-F07's records, or copy any
of the shared band assembly, filler, repair, manifest check, competitor pick, idea gate, twin search, key, curriculum
text and envelope instead of calling them. The draft's internal node helper (`nodes(_:wavelength:state:)`, research
D2) is not a second judgement: it is the field's node predicate over the same shared primitives, used where no level
exists yet (the hidden placement weaves, so the initializer refuses it), and the tests require it equal to
`WavefrontWeaverField.readout(probeLevel, state).nodes` on every probe-test draft and every catalog level.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the pinned catalog digest on both runtimes.
- The VisualCore API baseline is unchanged (`check_public_api.py`); `documented-decls` and `documented-api` pass for
  `Packages/ExperiencesRound03/WavefrontWeaver`; `type-check-scan` shows no long type check in a new file.
- The reference regression in two chunks passes.
- A hosted CI run of the resource commit passes (the new resource and the compilation time); the local group-c
  mirror (or group d after a move) is recorded under 540 s.
- The gate is sealed and recorded; README.md and `docs/automatedtesting.md` are updated with the record.
- Evidence types: exact command exit (every check through `migration_ledger.py run-check`), independent replay
  proof (certificate re-check, the plain placement count, the plain breadth-first depth and `certify` on all 100
  levels, witness replay), source hash (the commit each check ran on, the pinned catalog digest) and simulator
  xcresult (iOS 27.2, 26.5). The final render screenshot belongs to R03-G18-04/05 and signed device samples to the
  device campaign after ImplementationLock-100; no figure here is a device measurement, and no box is ticked on a
  Markdown checkbox alone.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverCompiler.swift`: band shapes, the seeded draft,
  the pair-swap twin test, the probe and node-separating repair, the walked start, the geometry key, the ideas and the
  acceptance call.
- `Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverCurriculum.swift`: the manifest and the catalog
  with its digest and decoder (`WeaveCurriculumManifest`, `WeaveBandShape`, `WeaveRole`, `WeaveRecipe`, `WeaveIdea`,
  `WeaveCurriculumEntry`, `WeaveCurriculumError`, `WavefrontWeaverCurriculum`);
  `WavefrontWeaverCurriculum+Authored.swift` beside it: the 10 authored levels.
- `Packages/ExperiencesRound03/WavefrontWeaver/Core/Resources/WavefrontWeaverCurriculum.json`: the stored catalog.
- `Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverCompilerTests.swift`,
  `WavefrontWeaverCurriculumTests.swift` and `WavefrontWeaverProbeTests.swift` (the generator per band, the
  `writeCurriculum` case behind `VC_WRITE_CURRICULUM=1`).
- `Packages/ExperiencesRound03/Package.swift`: modify (the resource of `WavefrontWeaverCore`).
- `.github/workflows/ci.yml`: no change expected; modified only by a group-d move.

## Assumptions

- 100 levels (not 96) are chosen; the contract allows either.
- The catalog is compiled in the test target and stored as a verified JSON resource, as the earlier games do.
- Uniqueness means one weaving placement in the whole space of free cells and phases (not only among reachable
  states): the solver counts the whole space and certifies it, so the stronger property costs no extra search; that
  the placement is reachable is checked separately (the witness, the plain breadth-first depth).
- The `probe-full` check of implement (`VC_PROBE_FULL=1`, 1,000 attempts per band) measures solver work, attempts and
  compile time per band on the Swift compiler and may narrow the ranges (never widen them).
- Four sources and λ 2 or 3 (allowed by R03-G18-01) are not used by the catalog (clarify): band 5 keeps the
  archive's first-world cap of 3 controls (Q6); at λ 2 a source's nodes depend only on the parity of its cell's
  coordinate sum, so every cell of that colour is a twin and no level is unique (model: 0 of 300 band-5 drafts); λ 3
  is feasible (12 of 300) but adds no idea beyond `stride` and would change band 5's draws. A later backlog band may
  use λ 3 or four sources.
- Public type names carry the `Weave` prefix of the committed `WeaveState`, `WeaveMove` and `WeaveWitness`; none of
  the proposed names occurs anywhere under `Packages/` or `Apps/` (checked 2026-12-25).
- The math foundation's "u(t)=Σ A_i sin(ω_i t+φ_i) … quantize ω_i ratios and phases" is the committed R03-G18-01
  field (every amplitude 1, one wavelength, phases in twelfths); "3D path sampling" is the taxicab travel distance;
  "bounded integer-frequency enumeration + adaptive swept-segment collision" is the R03-G18-02 solver with its
  certificate and its breadth-first walk around rocks and sources.
- Source provenance: the product intent, the math foundation, the solver basis and the feature contract are quoted
  from the archived R03-G18 design (round3.md §18, line 19208) and its R03-G18-03 prompt (line 19437); the per-world
  caps from §5.18.5; the manifest seed and the world and tier mapping from the archived 100-row manifest (§5.18.8,
  lines 20028 … 20127); every rule fact from the committed R03-G18-01/02 sources; every number above from the model
  scripts named in the clarifications.
- Teaching notes are short English strings; localization follows the app's shared string handling later.
- Photon Orchard's curriculum (R03-G17-03) shares group c's headroom; whichever gate's mirror first passes 459 s moves
  its own game.
