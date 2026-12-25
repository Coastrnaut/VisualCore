# Feature Specification: R03-G17-03 — Photon Orchard: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g17-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-25

**Status**: Draft

**Ledger gate**: R03-G17-03 (migration ledger, game feature of experience R03-G17) · FR-R03G1703-###,
SC-R03G1703-###, T-R03G1703-###

**Input**: the archived R03-G17-03 `/speckit-specify` prompt (round3.md line 18372) with the canonical overrides of the
invocation. Feature contract: "Implement seeded generation, difficulty bands, uniqueness/reachability checks and 96-
or 100-level complete catalog." Math foundation: "discrete hue index h in Z_12; edge transfer h_next=(h+δ) mod 12;
secondary glyph code." Solver basis: "constraint propagation + backtracking with uniqueness proof." Product intent:
"Route colored beams to activate fruit in a 3D glass orchard."

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `PhotonOrchardCore` in `Packages/ExperiencesRound03` and adds no app
  target, bundle identifier, XcodeGen scheme or store listing. The experience R03-G17 is premium; entitlement comes
  from the shared purchase controller, and nothing in this feature touches it. No advertising of any kind.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Faster gates.** Started on 2026-12-25 while R03-G16-03 runs its later steps and R03-G18 runs its earlier
  features; nothing here depends on either.
- **Prior completions (traceability to the 2 earlier features of this game):**
  - R03-G17-01 (pass 2026-12-24): `PhotonOrchardLevel` (version 1; id a slug of 1 … 32 characters; a box lattice of
    3 sides 1 … 5 holding 2 … 64 cells; 1 … 4 emitters, each a cell, a direction 0 … 5 of the shared `LatticeAxis`
    (+x, +y, +z, −x, −y, −z) and a hue 0 … 11; 1 … 8 prisms, each a cell, a hue shift 0 … 11 and a start direction;
    sorted pinned prisms leaving 1 … 4 turnable; 1 … 6 fruits, each a cell and a target hue; 0 … 16 leaves; no two
    objects in one cell; budget 1 … 60; a start that solves is refused (`startSolved`); the `certifiedImpossible`
    flag; reason codes "r3-g17.<code>"; canonical stored form and fingerprint), `PhotonSetting` (`directions`, `line`),
    `PhotonOrchardField` (every beam stepped cell by cell with `GridPoint.stepped(along:)`; a leaf, an emitter or the
    boundary loses it, a fruit stops it, a prism adds its shift on the shared `HueStep` ring and sends it on in its
    direction, a repeated (prism, direction, hue) is a loop; a fruit is dark, ripe or bruised; solved when every
    fruit is ripe and no beam is lost; `trace`, `readout`, `physicalJudge`, `judge`, `variables`, `setting(_:values:)`,
    `firstViolation`, `violates`, `prismID` "p<k>", `control(_:id:)`), `PhotonOrchardPlay` (turn, undo, redo,
    restart, commit; `budgetExhausted`) and `PhotonOrchardPuzzle` (the shared puzzle contract with `DialTurn` moves;
    control k is prism k, every direction wraps on the ring of 6).
  - R03-G17-02 (pass 2026-12-25): `PhotonOrchardSolver.solve(_:start:budget:)` (the shared `CheapestDialSearch` over
    a ring of 6 directions per turnable prism, dead ends by the prefix-sound `firstViolation` of the decided beams;
    result `solved`, `trivial`, `unsolvable(work:certificate:)` or `undecided(work:)`; `PhotonWitness` with `target`,
    `moves`, `changedEntries`, `solutionCount`, `work`, a contrast `PhotonContrast?`, a certificate
    `ProductRefutation?` of at most 2,048 entries and `contradictsFlag`; `defaultBudget` 4,000,000; at most 1,555
    nodes for 4 turnable prisms), `PhotonOrchardPuzzle.isBoard` and `PhotonOrchardReplay` (`digest`,
    `actions(for:in:)`, `verify`, `verifyCertificate`, `pipelineParts`).
- **Shared features reused (never forked):** R03-F07 (`LevelManifest` seeds, `LevelVarietyPlanner.planCurriculum`);
  R02-F23 (`PuzzleValidator`, `PuzzleRules`); `CurriculumAcceptance` with `CurriculumSolveSummary`;
  `CurriculumBandAssembly` (with `joinBands`), `CurriculumBandFiller` (with `fillOne`), `CurriculumRejection`,
  `CurriculumManifestCheck`, `CurriculumText`, `CurriculumDocument` (with `decodeCatalog`), `CurriculumRepair` with
  `CurriculumProbe`, `CurriculumDraw` (`start`, `competitor`), `CurriculumIdeas` (`isTaught` and `firstTwin`);
  `CanonicalJSON` (with `leastFingerprint`); `SeededRandom` and `SeedDerivation`; VisualCoreMath (`GridPoint`,
  `LatticeAxis`, `HueStep`, `RingTurns`, `DialTurn`, `StableHash`).
- **Reuse (owner ruling 2026-12-03).** Every game-free step this compiler needs already exists in the shared packages
  but one: the symmetries of a box lattice acting on its cells and on `LatticeAxis` (the 2D `GridSymmetry` of
  R03-G12-03 covers square grids only). Wavefront Weaver (R03-G18) is a second game on the same `GridPoint` and
  `LatticeAxis` lattice whose compiler would copy them, so they are lifted into VisualCoreMath as `LatticeSymmetry`
  (decision Q7). The beam construction, the twin key, the leaf repair, the ideas and the geometry key's image layout
  are game rules and stay in `PhotonOrchardCore`.
- **Procedural art acceptance:** this feature produces level data only. The screenshots captured from the GL renderer
  that prove the code-only art of these levels (floating crystalline fruits flaring above dark foliage, GLSL hue
  transforms, procedural glass polygons, spline light tubes and glow) belong to R03-G17-04 (scene compiler) and
  R03-G17-05 (lighting and post-processing), which render levels of this curriculum; no mock-up or screenshot is
  claimed here.

## Clarifications

### Session 2026-12-25 (specify; decisions recorded autonomously)

These were answered under the owner's standing delegation. Facts were checked read-only at commit 995279155 and on
the independent exact model of the committed R03-G17-01 rules and R03-G17-02 solver (the model that produced every
expectation of the R03-G17-02 solver tests, `.autonomy/private/lead-scripts/g1702/model.py` and `solver.py`; its level
fingerprints equal the pinned Swift fingerprints of all 10 committed fixtures of `PhotonOrchardLevelTests`). A
specify-time probe of the proposed generator ran on that model (lead scratchpad `g1703/`: `pobase.py`, `compiler.py`,
`probe.py`, `rare.py`, `untaught.py`, `authored.py`, `catalog.py`, `cx.py`, `validate.py`; Python's generator seeded
from 0xc717 ^ band for the probe and 0x17 ^ band for `rare.py`; authored recipes from the manifest seed
0x35b065212463). The decisions of a clarify session are taken here at once (the draw order through `SeededRandom.int`,
the rejection reasons and their order, the geometry key, the stored catalog and its refusals, the digest lines and the
RECORD pin), as R03-G16-03's clarify session settled them for Color Vaults. Rule facts used below:

- **A constructed orchard is almost always unique by itself.** The generator builds every beam at the hidden target
  and ends it on its own fruit, so a turn of a prism on a beam sends that beam somewhere else, nearly always out of the
  lattice, into an emitter or a leaf, or round a loop. Of 3,829 drafts that reached the uniqueness screen in
  `rare.py` (1,000 attempts per band) only 6 had a second solving setting: 1 was separated by one leaf, 5 were
  rejected as `ambiguous` (3 in band 2, which allows no leaves). The probe's and the model catalog's 280 accepted
  levels needed no repair. The screen and the leaf repair are therefore guards, not the main tool (unlike R03-G16-03,
  where most deep vaults needed a repair).
- **A twin no leaf can separate.** Two settings that send every beam through the same cells to the same end with the
  same hue cannot be told apart by any leaf or fruit hue. A turnable prism that no beam enters at the hidden target has
  6 such twins (counterexample 1: the committed level `r03-g17-cx-spare`, 6 solving settings). The construction makes
  every turnable prism a prism on a beam (decoys are always pinned), so the twin test never fired on the model; it
  stays as the guard against a construction fault.
- **A competitor whose beams enter only objects** cannot be separated by a leaf either: counterexample 2,
  `r03-g17-cx-still`, whose three solving directions each reach the fruit through prisms alone.
- **Exact symmetries.** The rules use hues only through equality of sums, so adding r to every emitter and fruit hue,
  or negating every hue and every shift, keeps every judgement and the solution set (hue rotation, hue reflection).
  A symmetry of the box lattice (an axis permutation among equal sides with any axis reversals) applied to every cell
  and every direction keeps every judgement and the solution set; it may change move counts (the ring of 6 directions
  is not mirror-symmetric: +x is 1 step from +y but 2 from −y). Listing emitters, prisms, fruits or leaves in another
  order keeps everything but the witness's order of turns and which contrast is found first. A change of a cell, a
  shift, a pinned prism or a target direction is not a symmetry.

The prompt's input-model, camera, gesture, geometry, normal and shading choices do not arise in a data-only feature;
they belong to R03-G17-04 and later. D3 resource caps do not arise beyond the resource size below. The source's
"constraint propagation + backtracking with uniqueness proof" is the committed R03-G17-02 solver with its refutation
certificate; this feature adds no rule and no second search.

- Q1: Does the app compile the catalog at launch or load a stored one? → A: A stored one.
  - The compiler runs in the test target; its output is a JSON resource of `PhotonOrchardCore`
    (`PhotonOrchardCurriculum.json`, schema 1, through the shared `CurriculumDocument`, sorted keys, LF). The app
    decodes it through the shared `decodeCatalog`, checks the schema, the entries and the digest, and refuses a
    mismatch with `r3-g17.curriculum`. Host tests recompile from the manifest (each band in one test case through
    `compileBand`; one generated slot per band also through `CurriculumBandFiller.fillOne`) and require byte equality
    with the resource.
  - **Rejected:** compiling at launch (cheap here, but the catalog must be the verified, digest-pinned one on every
    device, as in every earlier curriculum); levels as Swift literals (slow type checking on CI).
- Q2: How is a level generated? → A: By building every beam at a hidden target setting, as the model's `compiler.py`
  does, with `SeededRandom.int(_:)` (inclusive ranges) for every draw, within the "Band shapes" table. Cells are listed
  in index order x + sx · (y + sy · z) (x fastest); directions 0 … 5 ascending.
  1. **Lattice and emitters:** the lattice size `sizes[int(0 … count − 1)]` from the band's list; the emitter count
     `int(emitters)`.
  2. **Beams, emitter by emitter:** the emitter cell `free[int(0 … count − 1)]` over the cells that hold no object and
     that no earlier beam entered (none: `blocked`); its direction `open[int(0 … count − 1)]` over the directions whose
     first step stays inside; its hue `int(0 … 11)`; its bend count `int(bends)`. Then, segment by segment: the run is
     the empty cells ahead up to the boundary or the first object; the options are the run's cells that no beam has
     entered yet (this one included), in walk order, followed by the object ending the run when it is a prism, or a
     fruit holding the beam's current hue. No option: `clash` when the run ends at a fruit, else `blocked`. The choice
     is `options[int(0 … count − 1)]`. A new cell with bends left takes a prism: its shift `int(0 … 11)` (no draw and
     shift 0 where the band has no shifts), its hidden direction `turns[int(0 … count − 1)]` over the directions other
     than the reverse of the beam's whose first step stays inside; the beam takes the new hue and direction, one bend
     is spent. A new cell without bends left takes a fruit holding the beam's hue; the beam ends. A chosen prism is
     followed (hue plus its shift, its direction; a repeated (prism, direction, hue): `loop`); a chosen fruit ends the
     beam (two beams share it). The cells the beam entered join the entered set.
  3. **Decoys and foliage:** fewer prisms on beams than the band's turnable count: `sparse`. Then the decoy count
     `int(decoys)`, each decoy a prism on `free[int(0 … count − 1)]` with shift `int(0 … 11)` (0, no draw, without
     shifts) and direction `int(0 … 5)`; then the foliage count `int(foliage)`, each a leaf on
     `free[int(0 … count − 1)]`; free cells as in step 2 (none: `blocked`).
  4. **Turnable prisms:** a Fisher–Yates prefix of the band's turnable count over the beam prisms [0 … p − 1] in
     placement order (position i swapped with `int(i … p − 1)`), sorted; pinned are all other prisms (decoys
     included), sorted; a pinned prism's start is its target.
  5. **Trace level and twin test:** the recipe's level (id "po-key", budget 60) built at the hidden target must be
     refused with `startSolved` (built: `targetFails`; another refusal: `invalidLevel`). The trace level is that level
     built at the first turnable setting, in the solver's entry order (the first turnable prism outermost, directions
     0 … 5 ascending, pinned prisms at their target), that the initializer does not refuse (none: `twin`; clarify Q3).
     `CurriculumIdeas.firstTwin` over the turnable settings in that order, the key `PhotonOrchardField.readout` of the
     trace level at the setting, its `beams` (every beam's cells, hues, final hue and end), must find no twin (`twin`).
  6. **Screen and leaf repair** (the shared `CurriculumRepair.repaired`, `maxRounds` 8): the screen walks the turnable
     settings in the entry order, the target skipped; a setting solves exactly when the recipe's level built at it is
     refused with `startSolved`. None: `settled`; the first: `ambiguous(goal:solutions:)` with the target's directions
     as goal and that setting's as the only solution. The repair adds a leaf on the first cell, walking the
     competitor's beams (`PhotonOrchardField.trace` on the trace level) in emitter order and path order, that holds no
     object and that no beam enters at the hidden target; the target's beams are unchanged and the competitor loses a
     beam. No such cell, or the band's largest leaf count reached: nil, the shared `ambiguous`. The screen only steers
     the repair (at most 216 settings in the catalog's shapes); acceptance rests on the solver's count and
     certificate.
  7. **Start:** the move count n′ `int(moves)`; then `CurriculumDraw.start` (target the turnable target directions,
     sizes 6, half widths 3, moves n′ … n′, 64 tries; distance the sum of `RingTurns.distance(from:to:count: 6)`; a
     draw solves when the level built at it is refused with `startSolved`); nil: `noCandidate`. A shift of −3 and of +3
     give the same direction (the opposite one).
  8. **Solve and accept:** the level is built (a refusal is `invalidLevel`), the solver runs from the start with its
     `defaultBudget`, and acceptance follows Q4.
  - **Reasons**, in the order they can arise: `blocked`, `loop`, `clash`, `sparse`, then the trace level's
    (`targetFails`, `invalidLevel`), `twin` (no trace level, or a twin found), the repair's `ambiguous`,
    `noCandidate`, `invalidLevel` (the level built at the drawn start), `targetFails` (`physicalJudge` of the target,
    before the solve), `invalidLevel` (a thrown `PhotonSolverError` of the solve), the shared acceptance verdicts
    (`trivial`, `unsolvable`, `undecided`, `uncertified`, `ambiguous`, `targetFails`, `outOfBand`, `overBudget`,
    `noContrast`, `unverified`), `turnsMismatch`, `untaught`, `duplicate`.
    Every refusal of a manifest, band or stored catalog is a `PhotonCurriculumError` with reason code
    `r3-g17.curriculum` (cases `manifest`, `shape`, `recipe`, `exhausted(band:level:rejections:)`, `schema`, `digest`,
    `resource`), as `OrchardCurriculumError` does for Interference Orchard.
  - **Construction walk.** A draft's beams are needed before any level exists (a level needs a start that does not
    solve), so step 2 walks them itself with `GridPoint.stepped(along:)`, `GridPoint.isInside(size:)` and
    `HueStep.adding`; the tests pin that `PhotonOrchardField.trace` of every finished draft at its hidden target
    gives each beam's walked cells, hues, final hue and fruit (clarify Q2). Whether a setting solves is always the
    field's own `physicalJudge`, read through the level initializer.
  - **Rejected:** random placement with fruit hues read off the beams (the R03-G17-02 seeded fixtures: 5 of 20 were
    unsolvable and 6 had several solutions); a repair by fruit hues (a fruit's hue is fixed by its arriving beams);
    probing with the solver (its level needs a start that does not solve, which is drawn only after the repair, and a
    count beside the acceptance solve could disagree with it); turnable decoys (a turnable prism off every beam is a
    twin).
- Q3: Which levels are authored, and what does each idea mean? → A: 10 authored levels, the first 2 of each band, with
  the ideas of the "Ideas" section below.
  - An authored level is a fixed recipe (size, emitters, prisms with their target directions, pinned prisms, fruits,
    leaves, start, slack) with an idea tag and a note of at most 80 characters. Authored levels pass every check with 0
    repair rounds; a failing one refuses the whole compilation. Their concrete recipes are in the table below.
  - **Rejected:** generated levels only (ideas would appear at random); more than 2 authored levels per band.
- Q4: How does the compiler call the shared acceptance? → A: Through `CurriculumAcceptance.accept` with the witness of
  `solved` (kind `solved`), else the kind of the result and no witness (`trivial`, `unsolvable`, `undecided`).
  - The summary is `CurriculumSolveSummary(kind: .solved, certified: witness.certificate != nil, unique:
    witness.solutionCount == 1, targetMatches: witness.target == hidden target, moveCount: witness.moves.count,
    hasContrast: witness.contrast != nil)`; `largestBudget` 60; `replays` is `PhotonOrchardReplay.verify` on the level
    rebudgeted to moves + slack (the flag kept). A move count other than the drawn n′ is rejected (`turnsMismatch`).
  - The idea gate (`untaught`, through `CurriculumIdeas.isTaught`) and the duplicate check (`duplicate`) run after
    acceptance.
  - **Rejected:** a second verdict beside the shared one; accepting a `trivial` witness.
- Q5: How are levels ordered, and what do the digest and the geometry key cover? → A: In each band the 2 authored
  levels come first in their written order, then the 18 generated levels sorted by moves, then the fingerprint of the
  level rebuilt with id "po-key" and budget 60. Level ids are `po-001` … `po-100` (`CurriculumText.levelID(prefix:
  "po", index:)`).
  - The key is `CanonicalJSON.leastFingerprint` over every image of the orchard at its hidden target: each symmetry of
    the lattice (`LatticeSymmetry.symmetries(of:)`: 8 for three different sides, 16 for two equal sides, 48 for a
    cube; Q7) times 24 hue maps h → s · h + r (s = ±1, r = 0 … 11; a shift δ → s · δ). An image is
    {"emitters": rows [x, y, z, direction, hue], "fruits": rows [x, y, z, hue], "leaves": rows [x, y, z],
    "prisms": rows [x, y, z, pinned 0 or 1, shift, target direction], "size": [sx, sy, sz]}, each row list sorted
    ascending (`lexicographicallyPrecedes`), which removes the object order; at most 1,152 images. The start, budget,
    slack, id, idea and note are not keyed, so two starts of one orchard share the key.
  - The duplicate check compares the key and the fingerprint of the level rebuilt with id "po-key" and budget 60
    (`PhotonOrchardLevel.fingerprint`), as the model's `keyfp` does; the final fingerprints differ by id alone. Each
    band's seen set starts with its authored keys and fingerprints; `joinBands` refuses a key repeated across bands.
    The model's one seen set over the whole catalog rejected 5 candidates as `duplicate`, all in band 1 (one prism, one
    beam, the fewest keys).
  - The model's key values are not the Swift ones (the model hashes its own JSON text); only the equalities carry
    over: 100 distinct keys, and authored 8 with its six copies one key.
  - **Rejected:** a fingerprint-only key (a mirrored, hue-rotated copy with its prisms relisted has another fingerprint
    but the same key, SC-R03G1703-003); keying absolute hues; keying object indices; keying the start.
  - **Fallback path:** a band that cannot be filled fails compilation in the test; the stored resource is never
    replaced by a partial catalog, and the app only loads the verified resource.
- Q6: How does the archived 100-level manifest map onto the bands? → A: The archive's 100 rows (round3.md lines
  18963 … 19062) carry a tier 1 … 10 equal to their world (10 rows each); world w is the first or second half of band
  ⌈w / 2⌉, so each catalog entry records its world (index / 10 + 1 for the 0-based index) and its tier, equal to the
  world.
  - The archived per-level seeds and "spectral constraint grid config" indices name nothing in the committed rules;
    they are provenance only. The archive's per-world caps on distinct controls (1, 1, 1, 2, 2, 2, 3, 3, 3, 4) are met
    by taking each band's turnable count at most the cap of its first world (1, 1, 2, 3, 3); the chosen counts 1, 1, 2,
    2, 3 stay at or below it. Its solver-depth caps (14 … 50 moves) are above every band's largest move count (9).
  - The manifest seed is the first-row seed `35b065212463` read as the UInt64 0x000035b065212463; level and attempt
    seeds come from it through the shared `CurriculumBandFiller` (`SeedDerivation`); nothing else draws randomness.
  - **Rejected:** one generator seed per archived row (it would tie the catalog to 100 unrelated strings).
- Q7: Is anything lifted into VisualCore? → A: One piece: `LatticeSymmetry` in VisualCoreMath, the symmetries of a box
  lattice of size `GridPoint` (an axis permutation among equal sides with a reversal flag per axis), with
  `symmetries(of:)` (identity first, then the others in a fixed order), `image(of: GridPoint, in:)` (nil
  outside the box) and `image(of: LatticeAxis)`, each map a bijection that keeps lattice adjacency; `///` docs, an API
  baseline update, tests and the reference regression come with it. Its exact shape, order and oracle: clarify Q1.
  - Every other game-free step is committed and reused unchanged: the repair loop and its probe answer, the free
    rejection reason (so `blocked`, `loop`, `clash`, `sparse`, `twin` and `turnsMismatch` need no shared change), the
    start draw, the competitor pick, the band filler with `fillOne`, the band assembly with `joinBands`, the
    acceptance verdict, the idea gate, the twin search, the least fingerprint, the manifest check, the curriculum text
    and the catalog envelope with its decoder.
  - **Rejected:** a private symmetry enumeration in `PhotonOrchardCore` (Wavefront Weaver, R03-G18, would copy it for
    its own geometry key); a shared "beam construction" or "separating cell" helper (how a beam is built and which cell
    separates two settings are game rules).
- Q8: Which stored format, and which refusals? → A: The R03-G16-03 layout with Photon Orchard names: the resource
  `PhotonOrchardCurriculum.json` of `PhotonOrchardCore` (`resourceName` "PhotonOrchardCurriculum", read through
  `CurriculumText.resourceData`), a `CurriculumDocument` of schema 1 encoded with `CanonicalJSON.encoder` plus one LF;
  document keys `digest`, `entries`, `id`, `rejections`, `schema`, `seed` (16 lowercase hex digits).
  - An entry holds `attempt`, `authored`, `band`, `contrast` ({reason, turn}: the turn as the row [prism id,
    direction] with the prism id of `PhotonOrchardField.prismID` "p<k>" and direction +1 or −1, the reason the
    judgement's `canonicalText`), `idea` and `note` (absent when nil), `index`, `level` (the level's canonical JSON
    object as a `StoredJSONValue`), `moveCount`, `palette`, `repairs`, `slot`, `solutionCount`, `target`
    ({"directions": […]}), `tier`, `turns` (rows [prism id, direction]), `variety`, `work` and `world`. The changed
    entries are recomputed; no certificate is stored.
  - Decode order and refusals: clarify Q4 (the Interference Orchard order with the entry count and positions of
    R03-G16-03, plus five Photon Orchard checks); every refusal is `resource` except `schema(n)` and `digest`.
  - **Rejected:** storing the certificate (the tests recompute it); storing only the recipes (the app would solve at
    launch to show a hint); trusting the entry count to the tests alone (a short catalog with a matching digest would
    load).
- Q9: What feeds the digest, and how is it pinned? → A: `CurriculumText.catalogDigest` over the id "photon-orchard"
  and per entry "<fingerprint> <moveCount> <target line>": the fingerprint of the stored level (id po-NNN, the drawn
  start, budget moves + slack) and the target's `PhotonSetting.line` (the directions of every prism, pinned ones
  included, joined by ",").
  - The model predicts the 10 authored lines, which hold no draw: po-001's begins db83e4f68c9cafe60196 and ends
    " 1 3", po-082's ends " 7 3,2,5". It cannot predict a generated line or the catalog digest (its own,
    82458e044e3299b1c879d9cf48f5831f016ca25aaa35250f764086f33de584f4, comes from Python's generator).
  - RECORD rule: the digest pin reads "RECORD" until the `resource-write` run writes the resource and two host runs
    agree on its digest; while it reads "RECORD" the test prints `PROBE curriculum-digest <value>` and does not fail;
    the lead pins it before the simulator runs, and the gate is not sealed with a "RECORD" pin.
  - **Rejected:** pinning the model's digest (other draws); a digest over the stored bytes (the variety's JSON numbers
    would enter it).

### Session 2026-12-25 (clarify; decisions recorded autonomously)

Five questions, each answered with the recommended option under the owner's standing delegation. The facts were read
from the committed code at commit 655486a66 (no Photon Orchard, VisualCoreMath or `ci.yml` change since the specify
commit 25746c483): `GridPoint` (x, y, z; `stepped(along:)`, `isInside(size:)`), `LatticeAxis` (raw values 0 … 5 as +x,
+y, +z, −x, −y, −z; `unit`, `opposite`), `GridSymmetry` with `CellGrid.symmetries` and `image(of:under:)` (the 2D
pattern: identity first, a fixed order, nil outside the grid or for a symmetry the shape does not admit);
`PhotonOrchardField.trace(_:_:emitter:)` and `readout(_:_:)` (a `BeamReadout` holds `emitter`, `path` (every entered
cell in order, the end cell included, the emitter's own cell not), `hues` (one per prism entry), `finalHue` and `end`
(`fruit(k)`, `out`, `leaf`, `emitter` or `loop`); given one direction per prism, both read only that setting and the
level's objects, never its start), `physicalJudge`, `prismID` and `control(_:id:)` (which returns pinned prisms too);
`PhotonOrchardPuzzle.isBoard`; `PhotonOrchardLevel.decode` (validation order version, id, size, emitters, prisms,
pinned, fruits, leaves, cells, budget, `startSolved`, then `encoding` for noncanonical bytes);
`PhotonOrchardReplay.verify` (board, solved target, ring distance, replay, play);
`CurriculumIdeas.firstTwin(_:target:key:)`; `CurriculumDocument.decodeCatalog(_:schema:as:build:digest:)`;
`InterferenceOrchardCurriculum.decode` with its per-entry `StoredEntry.entry()`; and `.github/workflows/ci.yml`
(`round03-host-tests` groups a … d). The specify-time model was rerun on a copy (`clarify_probe.py`, `clarify_walk.py`
beside it; `clarify_*` names here are model output with no file kept, analyze F20; Python's generator seeded from
0x1703 ^ band, 300 attempts per band).

- Q: What is the exact `LatticeSymmetry` API, its element order, its count per box and its test oracle? → A: A value
  type built only by the library, ordered by permutation then reversal mask.
  - **Shape:** `public struct LatticeSymmetry: Sendable, Hashable` with `permutation: [Int]` (a permutation of
    [0, 1, 2]: image axis j reads source axis `permutation[j]`; 0 x, 1 y, 2 z) and `reversals: [Bool]` (3 flags:
    image axis j counts from the far side). No public initializer: the only values are `identity` and the elements of
    `symmetries(of:)`, so a non-permutation cannot exist.
  - **Maps:** `image(of point: GridPoint, in size: GridPoint) -> GridPoint?` gives p′ with p′[j] =
    size[j] − 1 − p[π(j)] when `reversals[j]`, else p[π(j)]; nil when `point.isInside(size:)` is false or the
    symmetry does not map the box onto itself (size[π(j)] ≠ size[j] for some j). `image(of axis: LatticeAxis) ->
    LatticeAxis`: for raw value r with i = r mod 3 and sign s = (r ≥ 3), the image axis is j with π(j) = i, negative
    exactly when s XOR `reversals[j]` (raw value j + 3 when negative, else j). Exact integer arithmetic, O(1).
  - **Order of `symmetries(of size: GridPoint)`:** the permutations in lexicographic order (012, 021, 102, 120, 201,
    210) that keep the box (size[π(j)] = size[j] for j = 0, 1, 2), each followed by its 8 reversal masks m = 0 … 7
    ascending, m = 4 · rx + 2 · ry + rz for the reversal flags of x, y and z. The identity (012, mask 0) is always
    first. Any size is accepted (an empty box gives no cell image). This is the model's `symmetries` order
    (`itertools.permutations`, then `itertools.product((0, 1), repeat=3)`).
  - **Count:** 8 × the kept permutations: 8 for three different sides (4 × 3 × 1, 5 × 4 × 1, 4 × 3 × 2, 5 × 4 × 3), 16
    for exactly two equal sides (3 × 3 × 1, 4 × 4 × 1, 5 × 5 × 1, 3 × 3 × 2, 4 × 4 × 2, 4 × 4 × 3, 2 × 3 × 2,
    1 × 5 × 1), 48 for a cube (3 × 3 × 3, 1 × 1 × 1). On a one-layer box the z reversal moves no cell, so 3 × 3 × 1
    has 16 elements but 8 distinct cell maps (4 × 3 × 1: 4); the elements stay distinct on `LatticeAxis`, and a
    repeated image only repeats a key candidate (`leastFingerprint` takes the least).
  - **Oracle** (`LatticeSymmetryTests`, all 14 sizes above, each property held on the model, `clarify_probe.json`):
    the count; `identity` first and fixing every cell and axis; the order pinned as the (permutation, mask) list of the
    rule above (3 × 3 × 3: element 8 is (021, 0); 2 × 3 × 2: element 8 is (210, 0)); a bijection on the box's cells;
    nil for a point outside the box and for an element of another box's list that does not keep this box (102 on
    4 × 3 × 1); adjacency kept: for every cell c and axis a with c stepped along a inside, image(c stepped along a) =
    image(c) stepped along image(a); `image(of: a.opposite)` = `image(of: a).opposite`; the axis maps pairwise distinct;
    closure: for every ordered pair the composite (one after the other, on every cell and every axis) is the map of an
    element of the same list. `///` docs, the API baseline update and the reference regression come with it.
  - **Rejected:** `Codable` (a symmetry is never stored: the key stores images; a synthesized decoder would admit a
    non-permutation); a public failable initializer (no caller needs one); a 48-case enum (most cases are illegal for
    most boxes, unlike the 8 of `GridSymmetry`); a composition or inverse member (the tests compose the maps; no game
    needs it yet).
- Q: Where must the compiler's construction walk and `PhotonOrchardField.trace` agree, and what do the tests pin? →
  A: Beam for beam at the hidden target: the same cells, hues, final hue and fruit.
  - The walk records, per beam in emitter order, the cells it entered (every run cell up to the chosen one, the prism
    cells, the end fruit's cell; never the emitter's own cell), the hue after each prism and the fruit it ended on
    (new or shared). For every finished draft, `trace(level, target, emitter: e)` of the recipe's level built at the
    hidden target gives `path` equal to beam e's cells, `hues` equal to its hues, `finalHue` equal to the hue of the
    fruit it ended on and `end` equal to `fruit(k)` of that fruit.
  - They agree because every object placed after a beam (a later emitter, a later beam's prism or fruit, a decoy, a
    leaf, a repair leaf) goes on a cell no beam entered at the hidden target, and the walk rejects a repeated
    (prism, direction, hue) as `loop`, so no draft's trace ends in `loop`. The walk keeps no second judgement: whether
    a setting solves is still read through the level initializer (`startSolved`).
  - **Tests pin** (internal walk record through `@testable import`, as the R03-G17 tests already do): in the probe
    test, per band, every draft that reaches the trace level — the four equalities per beam, no decoy or leaf cell on
    any path, and `physicalJudge` of the hidden target `solved`; for every catalog entry, the stored level's trace at
    its target ends every beam on a fruit holding its hue. Model: 1,113 drafts, 1,648 beams, every path equal to the
    walk and every end a fruit of the beam's hue (`clarify_walk.json`).
  - **Rejected:** building each draft's beams with `trace` alone (a level needs a start that does not solve, which is
    drawn only after the repair); a shared beam-walk helper (how a beam is built is a game rule; the stepping is
    already the shared `GridPoint.stepped(along:)`).
- Q: What exactly is the trace level, when can it not exist, and what does finding it cost? → A: The recipe's level
  (id "po-key", budget 60) built at the first turnable setting in the solver's entry order that the initializer does
  not refuse; none means `twin`.
  - Entry order: the first turnable prism outermost, directions 0 … 5 ascending, pinned prisms at their target; the
    target itself is tried in its place (it is always refused, `startSolved`). Since the recipe's level at the target
    passed every check but `startSolved`, and a setting changes only the start, the initializer refuses a setting
    exactly when it solves; the trace level is the first non-solving setting. `trace` and `readout` never read the
    level's start, so which setting is found changes no key or path; it is only a valid level to read through.
  - **None:** every turnable setting solves. That happens exactly when no turnable prism lies on a beam at the hidden
    target: otherwise, for the first turnable prism p on some beam, the setting that points p back along its arrival
    sends that beam into the emitter or into the pinned prism before p, which returns it to p, and the beam loops, so
    that setting does not solve. Every setting then shows the target's beams, so all 6^m are twins: the reason is
    `twin` (counted with the twin test's own). The construction draws turnable prisms among the beam prisms, so a
    generated draft never meets it; a recipe with every turnable prism off the beams (counterexample 1 with prism 1
    pinned) does (model: all 6 settings solve, `clarify_cx1.py`).
  - **Cost:** at most 6^m level builds, each one `physicalJudge` (at most 11,540 steps): 216 for the catalog's
    shapes, 1,296 for any legal level. On the model the 100 catalog recipes needed 1 build (91) or 2 (9), and 1,113
    drafts 1 (963) or 2 (150) (`clarify_probe.json`); the twin test then reads at most 6^m readouts.
  - **Rejected:** building the trace level at the drawn start (drawn later, after the repair); a hand-made "beams only"
    level type (a second level form beside the committed one); a separate reason for the missing trace level (it is a
    twin by the argument above).
- Q: Which decoder refusals does Photon Orchard add to the shared ones? → A: Five checks beyond the Interference
  Orchard order, all reported as `resource`, plus the count and position checks G16-03 added.
  - Decode order (`decodeCatalog`): unreadable bytes or a missing schema → `resource`; schema other than 1 →
    `schema(n)`; a missing or mistyped field or a noncanonical seed → `resource`. Then per entry, in this order:
    1. a level that `PhotonOrchardLevel.decode` refuses (its own order: the leaf count, every cell inside the box, no
       two objects in one cell, leaves included, the pinned list leaving 1 … 4 turnable, the budget, `startSolved`,
       noncanonical bytes); **added:** a level id other than `CurriculumText.levelID(prefix: "po", index:)` of the
       entry's index;
    2. an unknown idea;
    3. a turn row that does not name a prism (`PhotonOrchardField.control(_:id:)`) with direction +1 or −1;
       **added:** a row naming a pinned prism (`control` returns pinned prisms, so the decoder checks `level.pinned`);
    4. a move count other than the rows' count; a target that is not a board (`isBoard`: one direction 0 … 5 per prism,
       every pinned prism at its level direction);
    5. **added:** a turnable prism whose cell no beam's `path` enters in `readout(level, target)` (a decoy must be
       pinned; such a prism is a twin, counterexample 1);
    6. a contrast whose row fails check 3 (pinned included) or whose reason is not the `canonicalText` of the failing
       `physicalJudge` of the turned target;
    7. a slot outside 0 ..< 20, a negative attempt or repair count; **added:** a solution count other than 1;
    8. a witness that `PhotonOrchardReplay.verify` refuses (a budget below the moves, `r03-g17-cx-tight`; the
       `certifiedImpossible` flag, counterexample 3);
    9. a world other than index / 10 + 1 or a tier other than the world.
  - Then over the catalog: an entry count other than 100, an entry whose index is not its position or whose band
    (0-based) is not index / 20, **added:** an entry whose `authored` is not (index mod 20 < 2) or whose idea and note
    are not present exactly when authored → `resource`; last, a stored digest that differs from the recomputed one →
    `digest`.
  - Cost per entry: one level decode, one readout (check 5), one judgement (the contrast) and one replay; no solve.
  - Not re-derived at load: `palette`, `variety`, `work`, `attempt` and `repairs` beyond the ranges above, and the
    uniqueness proof; the host tests' byte equality with a fresh compile covers them (FR-R03G1703-010).
  - **Rejected:** a slot equal to index mod 20 (a generated slot is its filler position before the sort by moves);
    leaf counts against the band's "Most" (band shapes are compiler input; byte equality covers them); re-solving or
    re-certifying at load (solver work at launch; the tests do it); trusting `control(_:id:)` alone for turnability.
- Q: Which CI group runs these tests, what may they cost, and when do they move? → A: Group c, a budget of 60 s for
  the new suites, and a move to group d past 459 s.
  - `PhotonOrchard` is in `round03-host-tests` group c (joined at R03-G17-01). The local mirror of group c (`swift
    test` with group c's filter under `timeout 540`) took 380.2 s at R03-G17-02 and 382.0 s at R03-G18-02 (the latest,
    `R03-G18-02.ci-mirror-c`); group d took 213.1 s at R03-G15-03. Headroom under 540 s: 158 s, shared with Color
    Vaults' curriculum (R03-G16-03, also group c, not yet measured).
  - **Budget:** each new Photon Orchard suite at most 60 s as reported in the mirror log ("Suite … passed after"),
    each test case under 30 s (the guardrail), and the group-c mirror at most 459 s (85 % of 540; R03-G15-03 moved
    Interference Orchard at 458 s). The model compiles the whole catalog in 0.3 s; the Swift key images are the
    largest unknown (planning measures them).
  - **Move procedure:** if `ci-mirror-c` with the new tests exceeds 459 s, or any test case reaches 30 s, the lead
    removes `PhotonOrchard` from group c's filter and appends it to group d's, with a dated `ci.yml` comment naming
    the measured time (as R03-G14-03 and R03-G15-03 did), then records `ci-mirror-d` and `ci-mirror-c-r2`, each exit
    0 under 540 s. The lead alone edits `ci.yml`; a concurrent Color Vaults move is a separate commit.
  - `LatticeSymmetryTests` run in the VisualCore `host-tests` job (`swift test --package-path Packages/VisualCore`);
    their cost is a few thousand map evaluations.
  - **Rejected:** moving to group d in advance (group c has room); a fifth group (the runner capacity notes favour
    fewer jobs); a wall-clock assertion in a test (CI runners are about 3 times slower).

### Authored recipes (proposal; found on the exact model)

Found by drawing with the band's generator from the manifest seed (one Python generator for all ten, in this order)
and keeping the first accepted level that teaches the idea, preferring one that needed no repair (`authored.json`
beside the probe). Cells are (x, y, z); emitters cell, direction, hue h; prisms cell, shift s, target direction, in
prism order p0, p1, …; fruits cell and target hue. Target and Start list every prism's direction as raw values (0 +x,
1 +y, 2 +z, 3 −x, 4 −y, 5 −z). Budget = moves + the band's slack. Each solves uniquely in the stated moves with a
certificate and a contrast (its first turn and judgement); its ideas are the band's and earlier ones only. None needed
a repair round.

| # | Idea | Lattice | Emitters | Prisms | Fruits | Leaves | Target | Start | Moves | Budget | Contrast |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | aim | 3 × 3 × 1 | (1,1,0) −y h7 | (1,0,0) s0 −x | (0,0,0) h7 | — | [3] | [2] | 1 | 5 | p0 +1 `unripe:0::0` |
| 2 | wrap | 3 × 3 × 1 | (1,0,0) +y h1 | (1,2,0) s0 +x | (2,2,0) h1 | — | [0] | [4] | 2 | 6 | p0 +1 `unripe:0::0` |
| 3 | tint | 4 × 3 × 1 | (2,1,0) −x h11 | (0,1,0) s10 −y; (0,0,0) s7 +x pinned; (1,0,0) s1 +x pinned; (3,2,0) s4 −z pinned | (3,0,0) h5 | — | [4, 0, 0, 5] | [1, 0, 0, 5] | 3 | 7 | p0 +1 `unripe:0::0` |
| 4 | pinned | 5 × 4 × 1 | (1,3,0) −x h6 | (0,3,0) s8 −y; (0,1,0) s10 −y pinned; (0,0,0) s6 +x pinned; (1,1,0) s4 −z pinned | (1,0,0) h6 | — | [4, 4, 0, 5] | [1, 4, 0, 5] | 3 | 7 | p0 +1 `unripe:0::0` |
| 5 | pair | 5 × 5 × 1 | (1,1,0) +x h11 | (2,1,0) s0 −y; (2,0,0) s5 −x; (1,3,0) s6 +z pinned | (0,0,0) h4 | — | [4, 3, 2] | [2, 0, 2] | 5 | 8 | p0 +1 `unripe:0::0` |
| 6 | leaf | 5 × 5 × 1 | (1,0,0) +y h6 | (1,3,0) s6 +x; (4,3,0) s7 −y; (3,4,0) s10 +y pinned | (4,2,0) h7 | (2,1,0); (1,4,0) | [0, 4, 1] | [3, 0, 1] | 5 | 8 | p0 +1 `unripe:0::0` |
| 7 | lift | 4 × 3 × 2 | (1,0,0) +z h4; (0,2,1) −z h0 | (1,0,1) s6 +y; (1,1,1) s10 +y; (0,2,0) s3 +x pinned; (3,0,0) s9 +y pinned | (1,2,1) h8; (1,2,0) h3 | (2,2,0); (0,0,0); (2,1,1) | [1, 1, 0, 1] | [5, 4, 0, 1] | 5 | 8 | p0 +1 `unripe:0::0` |
| 8 | bruise | 3 × 3 × 3 | (2,2,1) +z h6; (1,1,1) +x h11 | (2,2,2) s5 −y pinned; (2,1,2) s2 −y; (2,1,1) s9 −z; (1,0,1) s10 +z pinned | (2,0,2) h1; (2,1,0) h8 | (0,2,2); (0,0,0) | [4, 4, 5, 2] | [4, 1, 2, 2] | 6 | 9 | p1 +1 `unripe:0:1:` |
| 9 | trio | 5 × 4 × 3 | (3,0,0) +y h2; (0,2,2) −z h6 | (3,3,0) s0 +x pinned; (4,3,0) s2 +z; (0,2,0) s1 +x; (1,2,0) s3 +z | (4,3,1) h4; (1,2,2) h10 | (4,2,1); (1,0,0); (2,0,0); (2,1,2) | [0, 2, 0, 2] | [0, 5, 3, 1] | 7 | 9 | p1 +1 `unripe:0::0` |
| 10 | grove | 5 × 4 × 3 | (1,3,1) −z h9; (2,2,1) −y h5; (0,2,2) +y h1 | (1,3,0) s0 −x; (2,0,1) s11 +z; (0,3,2) s2 −z | (0,3,0) h9; (2,0,2) h4; (0,3,1) h3 | (1,2,2); (0,0,2); (4,1,1); (2,3,0) | [3, 2, 5] | [0, 4, 1] | 7 | 9 | p0 +1 `unripe:0::0` |

Notes (at most 80 characters each):

1. "Turn the prism until its beam lands on the fruit."
2. "Directions wrap: one more turn past down-z points along +x again."
3. "Glass shifts the colour; a fruit ripens only in its own hue."
4. "A pinned prism cannot be turned; route the light around it."
5. "Two free prisms: set the first, then follow the beam to the second."
6. "Leaves swallow light: a beam that touches foliage is lost."
7. "The orchard has height: beams climb and fall between layers."
8. "A beam that lands on the wrong fruit bruises it."
9. "Three free prisms, one orchard."
10. "Three beams, three fruits: every one must ripen at once."

- Witnesses (turns in prism order): 1 p0 +1; 2 p0 +1 ×2 (5 → 0, the wrap); 3 and 4 p0 +1 ×3 (a tie at distance 3 turns
  +1); 5 p0 +1 ×2, p1 +1 ×3; 6 p0 +1 ×3, p1 −1 ×2; 7 p0 +1 ×2, p1 +1 ×3; 8 p1 +1 ×3, p2 +1 ×3; 9 p1 +1 ×3, p2 +1 ×3,
  p3 +1; 10 p0 +1 ×3, p1 −1 ×2, p2 −1 ×2.
- Authored 6's contrast sends the beam into the leaf at (2,1,0) and authored 8's lands beam 1 on fruit 0 with the
  wrong hue (`unripe:0:1:`), so each contrast idea is shown by the band that introduces it. The tests rebuild all 10
  and require these moves, unique solutions, contrasts and ideas.
- Authored 6 needed 101 draws (a leaf on the contrast's path), authored 8 47; the others at most 8.
- **Rejected:** hand-written recipes not checked on a model (a fair-looking orchard may lose a beam or hold a second
  solution).

## Product meaning

A player of Photon Orchard meets 100 orchards in a fixed order. Each orchard is a small lattice of glass cells, up to
five on a side, in which emitters send coloured beams in straight lines; a prism adds its shift to a beam's hue on a
twelve-step ring and sends it on in the direction it points, a fruit catches the beam that reaches it, and leaves,
emitters and the orchard's edge swallow light. The player turns the free prisms, one step round their ring of six
directions at a time, until every fruit glows in its own hue and no beam is lost. The first orchards teach one idea at
a time: one prism and one fruit, a turn that wraps round; glass that tints the light, a prism that cannot be turned;
two free prisms, foliage that swallows a wrong beam; an orchard with height, a beam that bruises the wrong fruit;
three free prisms, three beams at once. Every orchard solves within its move budget, has exactly one solving setting,
and differs from every other orchard even when it is mirrored, turned, recoloured or its objects listed in another
order. The same catalog appears on every device because it is compiled from a fixed seed and checked against a pinned
digest.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 orchards (Priority: P1)

The player opens Photon Orchard and finds 100 orchards in 5 bands of 20, from one beam and one prism in a flat
lattice to three beams with three free prisms in a lattice of three layers. Each orchard solves within its budget.

**Why this priority**: without a catalog there is nothing to play; the scene, interaction and progression features
consume it.

**Independent Test**: load the catalog and check that it has 100 levels in band order, that each level is valid, and
that its stored witness replays to `solved` within the level's budget.

**Acceptance Scenarios**:

1. **Given** the curriculum manifest, **When** the catalog is compiled, **Then** it holds exactly 100 levels, bands
   1–5 with 20 each, in band order.
2. **Given** any catalog level, **When** its stored witness is checked with `PhotonOrchardReplay.verify` and its turns
   are played through the public play followed by a commit, **Then** both give `solved` and the turns are at most the
   level's budget.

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

### User Story 3 - Each orchard is unique, reachable, proven and fair (Priority: P1)

Every catalog level has exactly one solving setting in the whole space of its turnable prisms, proven by the solver's
refutation certificate and re-checked from the level alone; the target is reachable from the start in the stated
number of turns; a contrasting wrong turn that the field judges; and a move count within its band's range. No two
levels share a fingerprint or a geometry key.

**Why this priority**: an ambiguous or trivial orchard breaks hints and teaching; duplicates waste the catalog.

**Independent Test**: for every level, re-run the solver, re-check its certificate with
`PhotonOrchardReplay.verifyCertificate` (count 1), run the independent brute force and `PuzzleValidator.certify` of
FR-R03G1703-006, and compare fingerprints and geometry keys pairwise.

**Acceptance Scenarios**:

1. **Given** a catalog level, **When** the solver runs, **Then** the result is `solved` (never `trivial`, `unsolvable`
   or `undecided`) with a solution count of 1, a certificate, a contrast and moves in the band's range.
2. **Given** the 100 levels, **When** their fingerprints and geometry keys are compared, **Then** all are distinct.

---

### User Story 4 - An authored teaching sequence (Priority: P2)

Each band opens with 2 authored orchards written as fixed recipes by the curriculum author, which introduce that
band's ideas, each with a one-line teaching note. Generated orchards fill the rest and use only ideas already taught.

**Why this priority**: teaching order matters for a premium game; generated orchards alone would introduce ideas at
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
   `r3-g17.curriculum`.
2. **Given** a band whose attempt limit is too small to fill it, **When** compiled, **Then** compilation fails with
   the band index and the rejection counts by reason; no partial catalog is returned.
3. **Given** an authored recipe with a turnable prism off every beam (counterexample 1), **When** compiled, **Then** it
   is refused (`twin`) before its level is solved.

---

### Edge Cases

- **A candidate whose start already solves:** refused by the level (`startSolved`) and counted as `invalidLevel`; the
  start draw skips such draws first.
- **A candidate the solver cannot decide within the work budget:** rejected as `undecided`, never accepted (it cannot
  occur in practice: a legal level needs at most 1,555 nodes against 4,000,000).
- **A candidate the solver reports unsolvable:** rejected as `unsolvable` (only by a generator fault, since the target
  solves by construction).
- **A beam that meets the boundary, an emitter or a leaf with no new cell left to bend in:** `blocked`; one that can
  only end on a fruit of another hue: `clash`; one that returns to a prism in the same direction with the same hue:
  `loop` (guarded; never seen on the model).
- **Fewer prisms on beams than the band's turnable count:** `sparse` (a band-3 orchard of one beam with one bend).
- **A twin draft** (a turnable prism no beam enters at the hidden target; counterexample 1): no leaf separates the
  twins; rejected as `twin` before any start is drawn.
- **No trace level** (every turnable setting solves, which happens exactly when no turnable prism lies on a beam at
  the hidden target; clarify Q3): rejected as `twin`; a generated draft never meets it, an authored recipe can.
- **A competitor no leaf separates** (its beams enter only objects or cells the target's beams enter; counterexample 2),
  or a band whose largest leaf count is reached (bands 1 and 2 allow none): rejected as `ambiguous`.
- **A candidate whose certificate would exceed 2,048 entries:** cannot occur (at most 1,296 settings in any level, 216
  in the catalog's shapes); `uncertified` stays a guarded reason, and uniqueness is never accepted without a
  certificate.
- **A candidate whose move count differs from the drawn n′:** rejected as `turnsMismatch`; one outside the band's
  range as `outOfBand`; one whose moves plus the band's slack exceed 60 as `overBudget` (cannot occur with the
  standard shapes: at most 9 + 2).
- **A candidate equal to an earlier level (geometry key, or fingerprint of its "po-key" level at budget 60: lattice
  symmetry, hue rotation, hue reflection and object order included):** rejected as `duplicate`; a key repeated across
  bands fails the compilation through `joinBands`.
- **A generated candidate that uses an idea not introduced by its band:** rejected as `untaught` (on the model only
  `bruise`, a contrast that lands a beam on another fruit, before band 4).
- **A candidate with no contrast:** rejected as `noContrast` (with one solution, every turn from the target unsolves,
  and every turn of a turnable prism is legal, so this cannot occur for a unique level).
- **A candidate whose hidden target does not solve:** `targetFails`; `unverified` when the witness does not replay.
- **A start at the opposite direction of a prism:** ring distance 3 either way; the start draw's shifts −3 and +3 both
  give it, and the witness turns +1 three times (the shared ring plan's tie rule; authored 3 and 4).
- **A start offset that crosses −z → +x:** the ring distance counts the shorter way; the witness turns across the wrap
  (authored 2).
- **A witness that needs more turns than its level's budget** (`r03-g17-cx-tight`, counterexample 3): the play refuses
  the turn past the budget (`budgetExhausted`), `PhotonOrchardReplay.verify` is false, and a stored entry carrying such
  a level is refused.
- **A level marked `certifiedImpossible` that the solver solves** (counterexample 3): its commit ends `impossible`, the
  witness does not replay, and it is rejected as `unverified`; the compiler never sets the flag.
- **Two beams sharing one fruit or one prism:** allowed (the model catalog holds 2 shared fruits and 1 shared prism);
  a shared fruit takes the first beam's hue and a second beam may join only with that hue.
- **A flat lattice (one layer):** a direction ±z leaves it at once, so the construction never draws one for an emitter
  or a beam prism; a decoy may point ±z (it is pinned and off every beam).
- **An authored level that fails any check:** compilation is refused; authored levels are never skipped.
- **Seed 0 or the largest seed:** valid; seeds are full 64-bit values.
- **A stored catalog with another schema, entry count or digest:** refused (`schema(n)`, `resource`, `digest`; Q8);
  the app never loads a partial or tampered catalog.
- **A stored entry that turns a pinned prism, holds a turnable prism off every beam at its target, carries another
  level id, a solution count other than 1, or an authored flag, idea or note out of place:** refused (`resource`;
  clarify Q4), even when its digest was recomputed to match.
- **A one-layer lattice and the key:** the z reversal moves no cell, so half of its symmetry images repeat; the least
  fingerprint is unchanged (clarify Q1).
- **An authored level outside its band's move range:** allowed; authored levels are checked against moves 1 … 12 with
  their own slack.
- **Which reasons a test reaches.** Every reason is either reached by a named test input or stated here as a guard
  with its argument. Reached: `blocked` and `sparse` (the exhausted band of research D9 and seeded drafts), `clash`
  (a seeded draft), `twin` (counterexample 1, and with prism 1 pinned for the missing trace level), `ambiguous`
  (counterexample 2), `unverified` (counterexample 3 and `r03-g17-cx-tight`), `outOfBand` (cx-flag unflagged against
  band 1's moves), `targetFails` (`accept` with a target that does not solve), `untaught` (an authored recipe whose
  idea its band has not introduced), `duplicate` (authored 8's copies; the cross-band copy through `joinBands`).
  Guards: `loop` (never seen on the model), `trivial` (the drawn start never solves), `unsolvable` (the target solves
  by construction), `undecided` (at most 1,555 nodes against 4,000,000), `uncertified` (at most 1,296 settings
  against 2,048 entries), `overBudget` (at most 9 + 2 moves), `noContrast` (a unique level always has one),
  `turnsMismatch` (the fewest turns to a unique target are the drawn ring distance n′), `invalidLevel` (every drawn
  value is inside the R03-G17-01 ranges and the start draw skips solving starts) and `noCandidate` (seen on the
  model in band 5; its Swift count goes to research §Tuning, not pinned).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1703-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order (proposal: the
  contract allows 96 or 100; 100 matches the archive's 10 worlds of 10 and gives every band 20 levels).
- **FR-R03G1703-002**: Compilation MUST be a pure, deterministic function of the manifest (id, seed, bands) and the
  authored levels, with no clock, no system random source and no file input.
- **FR-R03G1703-003**: Each band MUST state its shape: lattice sizes, emitter, bend, decoy and foliage ranges,
  turnable count, whether prisms shift hues, largest leaf count, the ideas it allows, move range and budget slack, as
  in the band table and the rules of Q2, within the shape bounds of §Input schema; a manifest is checked in the order
  stated there before any level is built.
- **FR-R03G1703-004**: A generated level MUST be built from a hidden target setting: every beam walked from its
  emitter and ended on a fruit holding its hue, turnable prisms drawn among the prisms on beams, no twin, the leaf
  repair while another setting solves, and a start at a drawn move count in the band's range. The walk MUST agree
  with `PhotonOrchardField.trace` of the built level at the hidden target beam for beam (cells, hues, final hue,
  fruit), and the twin test MUST read the trace level of clarify Q3 (none: `twin`).
- **FR-R03G1703-005**: Every catalog level MUST be accepted only through the shared `CurriculumAcceptance` with every
  check, after the R03-G17-02 solver returns `solved` within its work budget, with the hidden target as its target,
  moves equal to the drawn count, in the band's range and at most the level's budget, a contrast, and a stored witness
  that `PhotonOrchardReplay.verify` accepts.
- **FR-R03G1703-006**: Every catalog level MUST have exactly one solving setting in the whole space, proven by the
  solver's refutation certificate, which `PhotonOrchardReplay.verifyCertificate` re-checks to a count of 1. The
  independent brute force `PhotonSolverFixtures.brute`, which judges every setting of `OrchardFixtures.allSettings`
  with the independent plain judgement `OrchardFixtures.plainJudge` only, MUST find exactly the stored target; the
  public `PhotonOrchardField.physicalJudge` over the same settings MUST solve exactly that setting; and
  `PuzzleValidator.certify` MUST agree (verdict `.valid`, one solved state, shortest = moves, explored = the setting
  count) on every level (at most 6³ = 216 settings each).
- **FR-R03G1703-007**: No two catalog levels MAY share a geometry key or the fingerprint of their level rebuilt with
  id "po-key" and budget 60 (Q5).
- **FR-R03G1703-008**: The first 2 levels of each band (10 in all) MUST be authored teaching levels, each with an idea
  tag and a note of at most 80 characters. No level MAY use an idea before the level that introduces it; idea use is
  defined below.
- **FR-R03G1703-009**: Each band MUST bound its attempts (at most 10,000 per level). A band that cannot be filled MUST
  fail with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G1703-010**: The catalog MUST have a digest over its catalog id and one line per level (fingerprint, move
  count, target line), pinned in tests. The catalog is stored as a JSON resource (schema 1) through the shared
  `CurriculumDocument` that host tests recompile byte for byte (each band in one test case, and one generated slot per
  band through `CurriculumBandFiller.fillOne` from the stored earlier slots); the app loads only a resource whose
  schema, entries and digest check (resource `PhotonOrchardCurriculum.json`, the fields of Q8, the decode order and
  refusals of clarify Q4).
- **FR-R03G1703-011**: Each level MUST carry a variety record from R03-F07's `LevelVarietyPlanner` and its archived
  world and tier, so the scene can vary its look without changing the rules.
- **FR-R03G1703-012**: Invalid manifests and authored levels MUST be refused with a typed error
  (`PhotonCurriculumError`, `r3-g17.curriculum`) naming the first bad value, through the shared
  `CurriculumManifestCheck`. Band assembly MUST use the shared `CurriculumBandAssembly` (`joinBands`) and
  `CurriculumBandFiller` (`fill`, `fillOne`), the repair the shared `CurriculumRepair`, the start draw and competitor
  pick the shared `CurriculumDraw`, the idea gate the shared `CurriculumIdeas.isTaught`, the twin test the shared
  `CurriculumIdeas.firstTwin`, the key the shared `CanonicalJSON.leastFingerprint` over the images of the lifted
  `LatticeSymmetry` (Q7), the text helpers the shared `CurriculumText` and the envelope the shared
  `CurriculumDocument` with `decodeCatalog`. The R03-G17-01 and R03-G17-02 code keeps its behaviour; new game code goes
  into new files of `PhotonOrchardCore`.
- **FR-R03G1703-013**: `LatticeSymmetry` MUST have the shape, maps, element order and counts of clarify Q1 (8, 16 or
  48 elements, identity first) and MUST pass its oracle on the 14 listed box sizes: bijection, adjacency and opposite
  kept, distinct axis maps, closure under composition.

### Band shapes (the planning probe may only narrow them)

Every level keeps the ranges of R03-G17-01. Moves are the witness's turn count; budget = moves + slack, at most 60.
"Bends" is the number of prisms drawn on each beam (a beam that ends early on a shared fruit draws fewer); "Decoys"
are pinned prisms off every beam; "Foliage" the leaves drawn by the generator; "Most" the largest leaf count after
the repair. Pinned = prisms − turnable. "Space" is 6^turnable.

| Band | Name | Lattices | Emitters | Bends | Decoys | Foliage | Turnable | Shifts | Most | Moves | Slack | Space | Allowed |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | first-beam | 3×3×1, 4×3×1, 4×4×1 | 1 | 1 | 0 | 0 | 1 | no | 0 | 1–2 | 4 | 6 | aim, wrap |
| 2 | tinted-glass | 4×3×1, 4×4×1, 5×4×1 | 1 | 2–3 | 0–1 | 0 | 1 | yes | 0 | 2–3 | 4 | 6 | + tint, pinned |
| 3 | hedgerow | 4×4×1, 5×4×1, 5×5×1 | 1–2 | 1–2 | 0–1 | 0–2 | 2 | yes | 3 | 3–5 | 3 | 36 | + pair, leaf |
| 4 | canopy | 3×3×2, 4×3×2, 4×4×2, 3×3×3 | 2 | 1–2 | 1–2 | 1–3 | 2 | yes | 5 | 4–6 | 3 | 36 | + lift, bruise |
| 5 | full-orchard | 4×4×2, 4×4×3, 5×4×3 | 2–3 | 1–2 | 0–2 | 1–4 | 3 | yes | 8 | 6–9 | 2 | 216 | + trio, grove |

Grounding (specify-time probe on the exact model, Python's generator seeded from 0xc717 ^ band, 40 acceptances per
band in bands 1 … 4 and 20 in band 5, before duplicates were checked; planning repeats it on the Swift compiler):

| Band | Attempts per accepted level | Rejections | Moves med/min/max | Repair rounds | Leaves | Solver work |
|---|---|---|---|---|---|---|
| 1 | 1.0 | none | 1/1/2 | 0: 40 | 0: 40 | 7 |
| 2 | 1.0 | blocked 1 | 3/2/3 | 0: 40 | 0: 40 | 7 |
| 3 | 1.9 | sparse 29, clash 6, blocked 2, untaught 1 | 4/3/5 | 0: 40 | 0: 15, 1: 13, 2: 12 | 13 |
| 4 | 1.4 | clash 8, blocked 6 | 5/4/6 | 0: 40 | 1: 16, 2: 12, 3: 12 | 13, 19 |
| 5 | 2.1 | blocked 9, clash 8, sparse 3, noCandidate 3 | 7/6/9 | 0: 20 | 1: 2, 2: 6, 3: 5, 4: 7 | 19, 25, 37 |

The construction's own rejections (`blocked`, `clash`, `sparse`) are the cost; `twin`, `ambiguous`, `targetFails`,
`turnsMismatch`, `outOfBand`, `overBudget`, `noContrast`, `unverified`, `invalidLevel`, `undecided`, `uncertified`
and `loop` never occurred in the probe. A larger run (`rare.py`, 1,000 attempts per band, seed 0x17 ^ band) accepted
1,000, 963, 555, 698 and 567; it saw `ambiguous` 3, 0, 0, 1 and 1 times, one band-5 level repaired by one leaf, and
`untaught` only for `bruise` (2 in band 2, 8 in band 3). Contrasts: in bands 1 and 2 every contrast is `unripe:0::0`
(the turned beam is lost and its fruit goes dark); in bands 3 … 5 a few land on another fruit (`unripe:0:1:`) or lose
two beams. Solver work was 1 + 6 · turnable nodes on most levels (7, 13, 19), never above 61, and the certificate at
most 51 entries, far inside the 4,000,000 budget and the 2,048 limit; a whole band compiles in well under a second on
the model. The probe's draw order is a proposal; the Swift compiler's own draws and attempt counts are measured at
planning and recorded in research §Tuning.

A full model compilation (`catalog.py`: the 10 authored recipes first, then 18 generated levels per band with one seen
set of keys and fingerprints) filled every band: 23, 18, 29, 28 and 31 attempts; rejections clash 17, blocked 8,
sparse 7, duplicate 5 (band 1), noCandidate 2; 100 distinct keys and 100 distinct fingerprints; generated medians 1.5,
2.5, 4, 5 and 7; no repair round; solver work at most 7, 7, 13, 19 and 61 and certificates at most 6, 6, 11, 16 and 51
per band; every entry re-checked against the level rules, re-solved and brute-forced (`validate.py`: 100 of 100,
largest space 216). Idea use over the 100 levels: aim 100, wrap 46, tint 77, pinned 74, pair 60, leaf 53, lift 35,
bruise 2, trio 20, grove 10. Its digest is the model's own (Python draws), not the catalog's.

### Ideas

Two authored levels open each band: band 1 `aim`, `wrap`; band 2 `tint`, `pinned`; band 3 `pair`, `leaf`; band 4
`lift`, `bruise`; band 5 `trio`, `grove`. Idea use: `aim` by every level; `wrap` by a witness turn from direction 5
(−z) by +1 or from 0 (+x) by −1 (replayed from the level's start); `tint` by a beam that reaches its fruit, at the
hidden target, with a hue other than its emitter's; `pinned` by a pinned prism; `pair` by 2 or more turnable prisms;
`leaf` by a leaf; `lift` by a beam that moves along ±z at the hidden target; `bruise` by a contrast whose judgement
lists a bruised fruit; `trio` by 3 turnable prisms; `grove` by 3 or more emitters. An idea is introduced at the first
level of the band whose authored levels carry its tag (the band's 2 authored levels introduce its ideas together).
Every idea a band's shape can produce is introduced by that band's authored levels or earlier ones, except `bruise`
(a two-path contrast can land a beam on another fruit from band 2), which is rejected as `untaught` before band 4.
Band 1 has no shifts, decoys, foliage or second prism, bands 1 … 3 are flat, and only band 5 has 3 emitters, so
`tint`, `pinned`, `leaf`, `lift`, `trio` and `grove` cannot arise early.

### Input schema (proposal)

- **Manifest:** `id` (lowercase slug, "photon-orchard"), `seed` (UInt64; the standard manifest uses
  0x000035b065212463), `bands` (5 entries), `authored` (10 recipes).
- **Band:** `name` (1 … 32 characters), `count` (20), `authored` (2), `attempts` (1 … 10,000), lattice sizes
  (non-empty, each valid for R03-G17-01), `emitters` within 1 … 4, `bends` within 1 … 8, `decoys` within 0 … 7 with
  emitters.upper · bends.upper + decoys.upper ≤ 8 (no draft exceeds the level's 8 prisms), `foliage` within
  0 … 16, `turnable` 1 … 4, whether prisms shift hues, `mostLeaves` within foliage.upper … 16, allowed ideas, `moves`
  (a range within 1 … 12) and `slack` (0 … 10); the values are the table above (largest prism bound: band 5,
  3 · 2 + 2 = 8).
- **Manifest checks, in order** (each reason reachable; contract §Manifest checks): the id a lowercase slug of
  1 … 64 (`manifest("id")`); 5 shapes and 10 recipes (`manifest("shapes")`, `manifest("authored")`); per shape in
  band order the first field outside the bounds above (`shape(band:reason:)`: `name`, `sizes`, `emitters`, `bends`,
  `decoys`, `foliage`, `turnable`, `mostLeaves`, `moves`, `slack`, `attempts`); per recipe
  (`recipe(index:reason:)`): a start equal to the target ("start", checked before the level build, which would
  otherwise refuse it first as `startSolved`), the level at the start (id "po-key", budget 60; the level's own reason
  code), the target's length, range and `physicalJudge` ("target"; not `isBoard`, so "pinned" stays reachable), a
  pinned prism whose start differs from its target ("pinned"), "slack", "idea", then "note". The twin test is not a
  manifest check: it runs in the compiler's authored check (`recipe(index:reason: "twin")`, US5 scenario 3).
- **Authored level:** a fixed recipe (size, emitters as cell, direction and hue, prisms as cell, shift and target
  direction, pinned prisms, fruits as cell and hue, leaves, start directions, slack), an `idea` tag and a `note`.
- **Catalog entry** (Q8): `attempt`, `authored`, `band`, `contrast` ({reason, turn}), `idea` and `note` (authored
  levels), `index`, `level` (canonical JSON object), `moveCount`, `palette`, `repairs`, `slot`, `solutionCount`,
  `target` ({"directions": […]}), `tier`, `turns` (rows [prism id, direction]), `variety`, `work`, `world`; the
  changed entries are recomputed and no certificate is stored.

Impossible states, each refused or never produced:

- a catalog with fewer or more than 100 levels;
- a level whose witness does not verify, or whose moves exceed its budget;
- a level with more than one solving setting, or whose uniqueness has no certificate;
- a level whose hidden target has a twin (the same beams shown by another setting);
- a level whose hidden target loses a beam, leaves a fruit dark or bruises one;
- two levels with the same "po-key" fingerprint or geometry key (lattice symmetry, hue rotation, hue reflection and
  object order included);
- a level that uses an idea before its introduction;
- a level marked `certifiedImpossible`, or one whose hidden target does not solve.

### Nonfunctional guardrails

- Pure logic, deterministic, `Sendable` values; integers only (the one `Double` field is the variety record of the
  shared `LevelVarietyPlanner`, kept out of the digest, Q9); no clock or system random source.
- Each test case runs under 30 s on the host (measured, not asserted on CI); solver work is counted, never timed.
- **Compile cost.** The largest catalog level has 216 settings (at most 259 nodes without pruning); the model's solves
  took 7 … 61 nodes, the twin test and the screen walk at most 216 settings per draft, and a geometry key at most
  1,152 images (a 3 × 3 × 3 band-4 lattice; 384 for the lattices with two equal sides), so the whole catalog
  compiles in 0.3 s on the model. No band needs a per-slot split for time; planning measures the Swift compile
  (the key's images are the largest unknown) and splits only if a case nears 30 s.
- The stored resource is decoded once and stays under 1 MB (proposal; the generated file's byte count is recorded in
  the plan's Tuning).
- **CI time** (clarify Q5): the tests run in `round03-host-tests` group c (local mirror 382.0 s at R03-G18-02); each
  new Photon Orchard suite at most 60 s in the mirror log and the group-c mirror at most 459 s, else `PhotonOrchard`
  moves to group d (213.1 s at R03-G15-03) with a dated `ci.yml` comment and `ci-mirror-d` and `ci-mirror-c-r2`
  recorded.
- **No ads, privacy, licensing, paid content.** No advertising, analytics or identifiers; the app reads only the
  bundled resource and stores or sends nothing. Every level is generated by this code from a fixed seed or written
  as a recipe found and checked on the lead's model; no external, copied or purchased puzzle content, and
  `LatticeSymmetry` is original code. R03-G17 is premium through the shared purchase controller; this feature adds no
  purchase path or gate.

### Key Entities

- **Curriculum manifest:** id, seed, bands, authored recipes.
- **Band shape:** lattice sizes, emitter, bend, decoy and foliage ranges, turnable count, shift flag, largest leaf
  count, allowed ideas, move range, slack, attempts.
- **Authored level:** recipe, idea tag, note.
- **Catalog:** id, seed, entries, rejection totals, digest; stored as schema 1 (Q8).
- **Catalog entry:** index, band, world, tier, level, target, turns, move count, solution count, work, contrast,
  repair rounds, slot, attempt, idea and note, palette, variety.
- **Curriculum error:** `PhotonCurriculumError` (`manifest`, `shape`, `recipe`, `exhausted`, `schema`, `digest`,
  `resource`), reason code `r3-g17.curriculum`.
- **Lattice symmetry** (shared, VisualCoreMath): `LatticeSymmetry`, a permutation of the three axes and three
  reversal flags that map a box lattice onto itself, acting on cells (`image(of:in:)`) and on `LatticeAxis`
  (`image(of:)`); built only as `identity` or by `symmetries(of:)` (clarify Q1).
- **Construction walk** (internal): per beam the cells entered, the hue after each prism and the fruit reached, equal to
  the field's trace at the hidden target (clarify Q2).
- **Trace level** (internal): the recipe's level at the first non-solving turnable setting in the solver's entry
  order, read for the twin key and the repair (clarify Q3).

## Success Criteria *(mandatory)*

- **SC-R03G1703-001**: The catalog holds 100 levels, 20 per band, and 100% of witnesses verify within their level's
  budget.
- **SC-R03G1703-002**: 100% of levels have exactly one solving setting, each proven by a certificate re-checked to a
  count of 1; on all 100 levels the brute force `PhotonSolverFixtures.brute` (the independent plain judgement
  `OrchardFixtures.plainJudge` over `OrchardFixtures.allSettings`) finds exactly the stored target,
  `physicalJudge` solves exactly that setting, and `PuzzleValidator.certify` agrees.
- **SC-R03G1703-003**: 0 duplicate "po-key" fingerprints and 0 duplicate geometry keys among the 100 levels; a
  hue-rotated copy, a hue-reflected copy, a mirrored copy, an axis-swapped copy, a copy with its objects relisted and a
  copy with all five of a catalog level are each refused as duplicates (model: authored 8 and its six copies have
  seven fingerprints, one key, one solution each and 6 moves each).
- **SC-R03G1703-004**: The catalog digest matches a pinned value on 3 of 3 platforms (host, iOS 27.2, iOS 26.5), and
  compiling twice gives identical bytes.
- **SC-R03G1703-005**: The first 2 levels of each band are its authored levels in order; 0 levels use an idea before
  its introduction.
- **SC-R03G1703-006**: Within each band the generated levels' move counts never decrease, and the median move count
  of each band's 18 generated levels rises strictly from band 1 to band 5.
- **SC-R03G1703-007**: At least 6 invalid inputs are refused with `r3-g17.curriculum`, 1 unfillable band fails with
  its index and rejection counts, and the 3 counterexamples below are each caught as stated; each of the five Photon
  Orchard decoder checks of clarify Q4 refuses one tampered copy of the stored catalog whose digest was recomputed.
- **SC-R03G1703-008**: The host and simulator tests pass; the CI job runs them; the API baseline changes by the
  `LatticeSymmetry` declarations only; the reference regression passes 7 of 7; the group-c mirror stays at most 459 s
  or `PhotonOrchard` is moved to group d by the procedure of clarify Q5.
- **SC-R03G1703-009**: For 100% of the probe test's drafts that reach the trace level, the walk equals the field's
  trace beam for beam (model: 1,648 of 1,648 beams over 1,113 drafts); `LatticeSymmetry` passes every oracle check on
  14 of 14 box sizes.

### Model predictions (for the tests; the Swift values are the evidence)

- Authored recipes 1 … 10: the moves, budgets and contrasts of the table above; solution count 1; solver work 7, 7, 7,
  7, 13, 13, 13, 19, 19, 19 and certificates 6, 6, 6, 6, 11, 11, 11, 16, 16, 16 entries.
- Generated levels of the model catalog: (work, certificate entries) (7, 6) in bands 1 and 2, (13, 11) in band 3,
  (13, 11) or (19, 16) in band 4, and (19, 16), (25, 21), (31, 26) or (61, 51) in band 5. These values are not pinned
  for generated levels (Python's draws); the tests bound them (work at most 259, certificate at most 2,048).
- The catalog digest: unknown until the Swift compiler runs. The model cannot compute it (Python's generator stands
  in for `SeededRandom`, and the Swift seeds come from `SeedDerivation`); the first `resource-write` run of the Swift
  compiler produces it, the curriculum tests pin it by the RECORD rule of Q9, and the gate record cites it, as
  R03-G15-03 did. The 10 authored digest lines hold no draw, so the model predicts them (Q9).
- Level fingerprints: the model's canonical encoding gives the pinned Swift fingerprints of all 10 committed fixtures
  (for example `r03-g17-fx-small` 4e4943a7…), so the tests may compare authored-level fingerprints with the model's
  (authored 1 at id "po-key", budget 60: 090cc5f4917a1b90…).
- `LatticeSymmetry.symmetries(of:)`: 8 elements for 4 × 3 × 2 and 5 × 4 × 3, 16 for 4 × 4 × 2, 4 × 4 × 3, 3 × 3 × 1
  and 5 × 5 × 1, 48 for 3 × 3 × 3 (the model's `symmetries`); every image of a catalog level is a valid level with one
  solution. Distinct cell maps: 8 of 16 on 3 × 3 × 1, 4 × 4 × 1 and 5 × 5 × 1, 4 of 8 on 4 × 3 × 1 and 5 × 4 × 1;
  closure, bijection and adjacency hold on all 14 oracle sizes (clarify Q1).
- Trace level: 1 build for 91 of the model's 100 catalog recipes and 2 for 9; 1 for 963 and 2 for 150 of 1,113
  drafts (clarify Q3); not pinned for generated levels (Python's draws).

## Replay, invalid actions, UI and limits

- **Replay strategy:** the catalog is a pure function of the manifest and authored levels; its digest is pinned on 3
  platforms. Each level's witness replays through `PhotonOrchardReplay`.
- **Invalid input:** a bad manifest or authored level is refused with a typed error before any generation.
- **UI behaviour:** none in this feature, so UX clarity, accessibility and GLSL3 portability do not arise here (no
  view, no shader). R03-G17-04 and R03-G17-05 render levels and own the GLSL checks; later features show the
  catalog, teaching notes and progress and own their UX and accessibility checks.
- **Limits:** 100 levels; at most 10,000 attempts per level; solver work budget 4,000,000 per candidate; certificates
  at most 2,048 entries; at most 8 repair rounds; at most 216 settings per catalog level (1,296 for any level); at most
  1,152 key images; levels within the ranges of R03-G17-01 (sides 1 … 5 and 2 … 64 cells, 1 … 4 emitters, 1 … 8
  prisms with 1 … 4 turnable, 1 … 6 fruits, 0 … 16 leaves, directions 0 … 5, hues and shifts 0 … 11, budget 1 … 60).

## Counterexamples (real cases the compiler must catch)

Each was reproduced on the exact model of the committed rules (2026-12-25; `cx.py`); the compiler tests reproduce
them with the Swift solver. All three are committed R03-G17-02 test levels (`PhotonSolverFixtures`).

1. **A twin no leaf can separate (several solutions).** `r03-g17-cx-spare` (a 4 × 3 × 1 orchard, emitter (2,1,0) +y
   hue 8; prism 0 at (0,0,0) shift 2 start −x, turnable and off every beam; prism 1 at (2,2,0) shift 11 start −z,
   turnable; prism 2 at (1,0,0) shift 0 +z pinned; fruit (1,2,0) hue 7; leaf (3,1,0); budget 8) solves at the 6
   settings with prism 1 at −x, whatever prism 0 shows; the solver returns `solved` with solution count 6, target
   [3, 3] two turns away (p1 −1 twice), work 43, a certificate of 36 entries and the contrast p1 +1 `unripe:0::0`. As a
   recipe with hidden target [3, 3, 2], `CurriculumIdeas.firstTwin` returns the full setting [0, 3, 2] (its turnable
   part [0, 3]: prism 0 at +x, the same beam; pinned prism 2 at its target), so it is refused as `twin` before any
   start is drawn; were it carried on, the screen's competitor is [0, 3, 2] (turnable part [0, 3]), the leaf repair
   finds no cell (the competitor's beam is the target's) and the acceptance verdict is `ambiguous`.
2. **A competitor no leaf can separate.** `r03-g17-cx-still` (3 × 3 × 2; emitter (0,1,1) +x hue 0; prism 0 at
   (1,1,1) turnable, start −x; four pinned prisms (1,2,1) +x, (2,2,1) −y, (1,1,0) +x, (2,1,0) +z, every shift 0; fruit
   (2,1,1) hue 0; budget 8) solves at prism 0's directions +x, +y and −z; from its start the solver returns `solved`
   with solution count 3, target +y two turns away (p0 −1 twice), work 7, a certificate of 6 entries and the contrast
   p0 +1 `unripe:0::0`. As a recipe with hidden target +y the twin test passes (the three routes enter different
   cells), the screen's competitor is +x, and every cell its beam enters ((1,1,1), prism 0; (2,1,1), the fruit) holds
   an object, so the leaf repair returns nil and the candidate is rejected as `ambiguous` in every band (bands 1 and 2
   allow no leaf in any case); the acceptance verdict without the screen is `ambiguous` too (count 3).
3. **A flagged-impossible orchard that solves, and a budget too small.** `r03-g17-cx-flag` (the data of
   `r03-g17-cx-stop` marked `certifiedImpossible`: 3 × 2 × 1, emitters (0,0,0) +x hue 0 and (0,1,0) +x hue 4, prism 0
   at (2,1,0) shift 3 start +y, fruits (1,0,0) hue 0 and (2,0,0) hue 7, budget 6) is solved by the solver: solution
   count 1, target direction 4 (−y), 3 turns p0 +1, work 7, certificate 6, contrast p0 +1 `unripe:1::1`,
   `contradictsFlag` true. Every check of the shared verdict passes until the replay: the commit ends `impossible`, so
   `PhotonOrchardReplay.verify` is false and the candidate is rejected as `unverified` (the same level without the flag
   is accepted with moves 1 … 12 and slack 3, and is `outOfBand` against band 1's moves 1 … 2). `r03-g17-cx-tight`
   (cx-stop's data at budget 2) needs 3 turns: the play refuses the third (`budgetExhausted`), the acceptance at
   budget 2 is `unverified`, and the decoder refuses a stored entry carrying it (`resource`). The compiler never sets
   the flag and always stores budget = moves + slack.

## Rejection as a duplicate

The feature is rejected if `PhotonOrchardCore` already holds a level catalog or compiler. It does not: `Core/` holds
Field, Level, Play, Puzzle, Replay and Solver only, and `Package.swift` declares no resources for `PhotonOrchardCore`
(checked 2026-12-25 at commit 995279155). It is also rejected if VisualCoreMath already holds a box-lattice symmetry
(it holds the square `GridSymmetry` and the plane `PointGroup` only). This feature never adds a second solver, a second
judgement, a second acceptance verdict or a second catalog format beside R03-F07's records, and uses the shared band
assembly, filler, repair, manifest check, draw, idea gate, twin search, key, curriculum text and envelope instead of
copies.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the pinned catalog digest on both runtimes.
- The API baseline changes by the `LatticeSymmetry` declarations only (`check_public_api.py`).
- The reference regression in two chunks passes.
- A hosted CI run of the resource commit passes (the new resource and the compilation time); the local group-c
  mirror (or group d after a move, clarify Q5) is recorded under 540 s.
- The gate is sealed and recorded.
- Evidence types: exact command exit (every check through `migration_ledger.py run-check`), independent replay
  proof (certificate re-check, the plain-judgement brute force and `certify` on all 100 levels, witness replay, walk
  = trace), source hash (the commit each check ran on, the pinned catalog digest) and simulator xcresult (iOS 27.2,
  26.5). The final render screenshot belongs to R03-G17-04/05 and signed device samples to the device campaign after
  ImplementationLock-100; no figure here is a device measurement, and no box is ticked on a Markdown checkbox alone.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreMath/LatticeSymmetry.swift`: the box-lattice symmetries (Q7, clarify Q1),
  with `Packages/VisualCore/Tests/VisualCoreMathTests/LatticeSymmetryTests.swift` and the API baseline update.
- `Packages/ExperiencesRound03/PhotonOrchard/Core/PhotonOrchardCompiler.swift`: band shapes, the seeded beam
  construction, the twin test, the screen and leaf repair call, the start draw, the geometry key and the acceptance
  call.
- `Packages/ExperiencesRound03/PhotonOrchard/Core/PhotonOrchardCurriculum.swift`: the manifest and the catalog with its
  digest (`PhotonCurriculumManifest`, `PhotonBandShape`, `PhotonRecipe`, `PhotonIdea`, `PhotonCurriculumEntry`,
  `PhotonCurriculumError`, `PhotonOrchardCurriculum`); `PhotonOrchardCurriculum+Authored.swift` beside it: the 10
  authored levels.
- `Packages/ExperiencesRound03/PhotonOrchard/Core/Resources/PhotonOrchardCurriculum.json`: the stored catalog.
- `Packages/ExperiencesRound03/PhotonOrchard/CoreTests/PhotonOrchardCompilerTests.swift`,
  `PhotonOrchardCurriculumTests.swift` and a probe test that runs the compiler's generator per band.
- `Packages/ExperiencesRound03/Package.swift`: modify (the resource of `PhotonOrchardCore`).
- `.github/workflows/ci.yml`: no change expected; modified only by the group-d move of clarify Q5.

## Assumptions

- 100 levels (not 96) are chosen; the contract allows either.
- The catalog is compiled in the test target and stored as a verified JSON resource, as the earlier games do.
- Uniqueness means one solving setting in the whole space (not only at the fewest turns): the solver counts the whole
  space and certifies it, so the stronger property costs no extra search.
- A short probe in planning measures solver work, attempts and compile time per band on the Swift compiler and may
  narrow the ranges (never widen them).
- Four turnable prisms (allowed by R03-G17-01) are not used by the catalog: band 5 keeps the archive's first-world cap
  of 3 controls (Q6). A later backlog band may use 4.
- Public type names carry the `Photon` prefix: Interference Orchard already declares `OrchardIdea`, `OrchardRecipe`,
  `OrchardBandShape`, `OrchardCurriculumError`, `OrchardCurriculumManifest` and `OrchardCurriculumEntry` in the same
  package, and the R03-G17 tests use an internal `OrchardFixtures`; none of the proposed names occurs anywhere under
  `Packages/` or `Apps/` (checked 2026-12-25).
- Uniqueness is common by construction (Q2 facts), so most turnable prisms have one direction that keeps their beam on
  course; the puzzle's difficulty rises through more beams, layers, pinned and decoy prisms and turns, not through
  near-misses. The scene and teaching features may ask the compiler for harder shapes later.
- The math foundation's "discrete hue index h in Z_12; edge transfer h_next=(h+δ) mod 12" is the committed hue ring of
  R03-G17-01 (`HueStep.adding` at each prism), and its "secondary glyph code" is `HueGlyph`, which plays no part in the
  curriculum. "Constraint propagation + backtracking with uniqueness proof" is the R03-G17-02 solver with its
  certificate. The archive's "unique-neighbor exclusion constraints" are the committed rule that a fruit ripens only
  when every beam that reaches it carries its hue.
- Source provenance: the product intent, the math foundation, the solver basis and the feature contract are quoted
  from the archived R03-G17 design (round3.md §17, line 18143) and its R03-G17-03 prompt (line 18372); the manifest
  seed and the world and tier mapping from the archived 100-row manifest (§5.17.8, lines 18963 … 19062); every rule
  fact from the committed R03-G17-01/02 sources; every number above from the model scripts named in the
  clarifications.
- Teaching notes are short English strings; localization follows the app's shared string handling later.
- The compiler's construction walk is the generator's own (Q2); whether a setting solves is always the field's
  `physicalJudge`, and every observed beam of the twin test and the repair is the field's `readout` and `trace` on the
  trace level (clarify Q2, Q3).
- Color Vaults' curriculum (R03-G16-03) shares group c's headroom; whichever gate's mirror first passes 459 s moves its
  own game (clarify Q5).
