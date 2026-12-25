# Feature Specification: R03-G12-03 — Neon Mosaic Route: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g12-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-25

**Status**: Draft

**Ledger gate**: R03-G12-03 (migration ledger, game feature of experience R03-G12) · FR-R03G1203-###,
SC-R03G1203-###, T-R03G1203-###

**Input**: the archived R03-G12-03 `/speckit-specify` prompt (round3.md line 13048) with the canonical overrides of the
invocation. Feature contract: "Implement seeded generation, difficulty bands, uniqueness/reachability checks and 96-
or 100-level complete catalog." Math foundation: "discrete hue index h in Z_12; edge transfer h_next=(h+δ) mod 12;
secondary glyph code." Solver basis: "constraint propagation + backtracking with uniqueness proof". Product intent:
"Move translucent tiles so a color wave traverses every square once."

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `NeonMosaicRouteCore` in `Packages/ExperiencesRound03` and adds no
  app target, bundle identifier, XcodeGen scheme or store listing. The experience `r03-g12.neon-mosaic-route` is
  premium; entitlement comes from the shared purchase controller, and nothing in this feature touches it. No
  advertising of any kind.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Faster gates.** Started on 2026-12-25 while R03-G10-05 and R03-G11-03 wait for a hosted CI run; nothing here
  depends on either.
- **Prior completions (traceability to the 2 earlier features of this game):**
  - R03-G12-01 (pass 2026-12-24): `NeonMosaicRouteLevel` (version 1; id a slug of 1 … 32 characters; rows and columns
    2 … 6 on the shared `CellGrid`; sorted walls leaving at least 2 open squares in one orthogonally connected region;
    δ 1 … 11; a source open square; one hue 0 … 11 per open square in row-major order, which is the start
    arrangement; sorted pinned open squares holding the source; budget 1 … 60; at most 1,000,000 distinct
    arrangements of the movable tiles; the `certifiedImpossible` flag; reason codes "r3-g12.<code>"; canonical stored
    form and fingerprint), `MosaicArrangement` (one hue per open square, with its digest `line`),
    `NeonMosaicRouteWave` (the wave from the source: candidates are the open, unlit neighbours, in the order east,
    south, west, north, holding hue h + δ mod 12; two or more fork, none stops, solved when every open square is lit;
    `judge`, `physicalJudge`, the sound prefix form `variables`, `domain`, `arrangement(_:values:)`, `firstViolation`,
    `violates`; `swaps` as shared `CellPair`s of adjacent movable squares of different hues; `swapped`; square ids
    "r<row>c<column>"; the judgement digest over at most 4,096 arrangements), `NeonMosaicRoutePlay` (swap, undo,
    redo, restart, commit) and `NeonMosaicRoutePuzzle` (the shared puzzle contract with `CellPair` moves).
  - R03-G12-02 (pass 2026-12-25): `NeonMosaicRouteSolver.solve(_:start:budget:)` (the shared `ProductSearch` counts
    and certifies every solving arrangement; the shared `PuzzleShortestPath` lifted there finds the fewest swaps to
    the nearest one; result `solved`, `trivial`, `stranded(solutionCount:reachable:work:certificate:)`, `unsolvable`
    or `undecided`; `MosaicWitness` with `target`, `swaps`, `solutionCount`, `isUnique`, `searchWork`, `states`,
    `work`, a contrast `MosaicContrast`, a certificate of at most 65,536 entries and `contradictsFlag`;
    `defaultBudget` 4,000,000) and `NeonMosaicRouteReplay` (`digest`, `actions(for:level:)`, `verify`,
    `verifyCertificate`, `pipelineParts`).
- **Shared features reused (never forked):** R03-F07 (`LevelManifest` seeds, `LevelVarietyPlanner.planCurriculum`);
  R02-F23 (`PuzzleValidator`, `PuzzleRules`); `CurriculumAcceptance` with `CurriculumSolveSummary`;
  `CurriculumBandAssembly` (with `joinBands`), `CurriculumBandFiller`, `CurriculumRejection`,
  `CurriculumManifestCheck`, `CurriculumText`, `CurriculumDocument` (with `decodeCatalog`), `CurriculumRepair` with
  `CurriculumProbe`, `CurriculumDraw.competitor`, `CurriculumIdeas.isTaught` (lifted at R03-G11-03);
  `CanonicalJSON` (with `leastFingerprint`); `SeededRandom` and `SeedDerivation`; VisualCoreMath (`StableHash`,
  `CellGrid`, `HueStep`, `TileArrangements`).
- **Reuse (owner ruling 2026-12-03).** Two game-free steps this compiler needs exist nowhere in the shared packages,
  and every later tile or grid game would copy them; both are lifted as a proposal (clarification 7):
  - the 8 symmetries of a rectangular board (4 when it is not square): where each square of a `CellGrid` goes under a
    quarter turn, a half turn and a reflection, in VisualCoreMath beside `CellGrid`;
  - a seeded walk over a `PuzzleRules`: n moves drawn from the legal moves of each state, never the move that returns
    to the state just left, in VisualCoreSimulation. The shared `CurriculumDraw.start` shifts each variable on its
    own and cannot keep a tile permutation, so it does not fit a swap puzzle; the round-two scrambles (Aurora Loom,
    Moonlit Mechanism, Harmonic Bridges) are game-specific draws, not walks over a rules value.
  The route draw (a Hamiltonian route that the wave can follow) and the uniqueness pin are game rules and stay in
  `NeonMosaicRouteCore`.
- **Procedural art acceptance:** this feature produces level data only. The screenshots captured from the GL renderer
  that prove the code-only art of these levels (glowing glass tiles lighting in a cascading chain, GLSL hue
  transforms, procedural glass polygons, spline light tubes and glow) belong to R03-G12-04 (scene compiler) and
  R03-G12-05 (lighting and post-processing), which render levels of this curriculum; no mock-up or screenshot is
  claimed here.

## Clarifications

### Session 2026-12-25 (specify; decisions recorded autonomously)

These were answered under the owner's standing delegation. Facts were checked read-only at commit c6dfda7bf and on
the independent exact model of the committed R03-G12-01 rules and R03-G12-02 solver (the model that produced every
expectation of the R03-G12-02 solver tests, which the Swift solver matched on 34 levels). Rule facts used below:

- **A level is its start; the solution is hidden.** The stored hues are the start arrangement. The solver finds the
  solving arrangement; a generated level is built backwards from a hidden target arrangement that solves.
- **Exact symmetries.** A solved wave never forks, and the candidate set of a square does not depend on the order in
  which neighbours are listed, so the set of solving arrangements is unchanged by: every symmetry of the board (the
  neighbour order only changes which square a fork reports); adding one constant c to every hue (δ unchanged); and
  negating every hue with δ replaced by 12 − δ (the wave then steps by −δ). On the model a level and its half-turn
  image with h → 7 − h and δ → 12 − δ have the same single solution at 2 swaps and different fingerprints
  (counterexample 3).
- **Work is not symmetric.** The same model images needed 165 against 117 search nodes and 8 against 5 states: the
  search orders follow row-major squares. Every bound is therefore applied to the level actually stored.
- **Most random routes fork.** A route whose hues step by δ is followed by the wave only if no earlier route square
  i < j − 1 beside square j holds the hue the wave wants at j − 1, that is (j − 1 − i) mod p ≠ 0 for the hue period
  p = 12 / gcd(δ, 12). For p of 2, 4 or 6 nearly every route forks (counterexample 1); for p = 12 and boards of at
  most 13 open squares a fork needs the same hue twice and never occurs.
- **Random walls rarely leave a route.** Over 1,000 boards per band, 30 … 53 % of random wall draws split the squares
  into colour classes no Hamiltonian path fits and another 9 … 22 % have none for other reasons; drawing the route
  first and walling the squares it misses removes both.
- **The walk overstates the distance.** A start drawn by n swaps is often fewer swaps from the target
  (counterexample 4: 4 swaps, distance 2); a band's move range is tested on the solver's swap count.

The prompt's input-model, camera, gesture, geometry, normal and shading choices do not arise in a data-only feature;
they belong to R03-G12-04 and later. D3 resource caps do not arise beyond the resource size below.

- Q: Does the app compile the catalog at launch or load a stored one? → A: A stored one.
  - The compiler runs in the test target; its output is a JSON resource of `NeonMosaicRouteCore`
    (`NeonMosaicRouteCurriculum.json`, schema 1, through the shared `CurriculumDocument`, sorted keys, LF). The app
    decodes it through the shared `decodeCatalog`, checks the schema and the digest, and refuses a mismatch with
    `r3-g12.curriculum`. A host test recompiles from the manifest, one band per test case, and requires byte equality
    with the resource.
  - **Rejected:** compiling at launch (solver work on a phone); levels as Swift literals (slow type checking on CI).
- Q: How is a level generated? → A: From a hidden target arrangement, in this order, within the "Band shapes" table
  (the tuned generator of the model, changes G1 … G5 of research):
  1. **Board and route (G1, G2):** the board size, the wall count w, a source square and δ are drawn; a randomized
     depth-first route of rows · columns − w squares starts at the source (shuffled neighbours, at most 2,000 steps)
     and refuses a square that would let the wave fork (the period rule above); the walls are the squares the route
     misses. No route: `noRoute`. The open squares are connected and the route is Hamiltonian by construction.
  2. **Target hues:** a start hue h0 0 … 11 is drawn; the k-th route square gets h0 + k · δ mod 12. The target's
     `physicalJudge` must be `solved` (an assertion: the route rule guarantees it; a failure is `targetFails`).
  3. **Pins (G3, G4):** the movable count m is drawn from the band's range; the extra pins are open − 1 − m and must
     lie in the band's pin range (`movable` otherwise); the m movable squares grow from a drawn open non-source square,
     one square of the sorted frontier at a time, so they form one connected region; every other open square is
     pinned. More arrangements than the band allows: `space`.
  4. **Uniqueness repair** (the shared `CurriculumRepair.repaired`): the solver runs with the target as the start;
     while it counts more than one solving arrangement, the competitor is the first certificate solution other than
     the target (`CurriculumDraw.competitor`), and the first movable square (in `variables` order) whose competitor
     hue differs is pinned at its target hue. At most 8 rounds, never below the band's movable minimum (`ambiguous`
     otherwise); no certificate: `uncertified`.
  5. **Start (G5):** a walk length is drawn from the band's walk range and the shared walk (clarification 7) moves
     the target by that many allowed swaps, never undoing the swap just made; no such swap: `walk`. A start that
     already solves: `trivial`.
  6. **Solve and accept:** the solver runs from the start; acceptance follows clarification 4.
  - **Rejected:** random walls then a route search (most boards have none); routes without the fork rule (the wave
    forks); the shared start draw (it breaks the tile multiset); the walk length as the move count (counterexample 4).
- Q: Which levels are authored, and what does each idea mean? → A: 10 authored levels, the first 2 of each band,
  with the ideas of the "Ideas" section below.
  - An authored level is a fixed recipe (size, walls, δ, source, target hues, pins and the start hues) with an idea
    tag and a note of at most 80 characters. Authored levels pass every check and stay within 40,320 arrangements;
    a failing one refuses the whole compilation.
  - **Rejected:** generated levels only (ideas would appear at random); more than 2 authored levels per band.
- Q: How does the compiler call the shared acceptance? → A: Through `CurriculumAcceptance.accept` with the witness
  of `solved` (kind `solved`), else the kind of the result and no witness (`trivial`, `unsolvable`, `undecided`;
  `stranded` is reported as `unsolvable`, since the target is reachable by construction and a stranded result is a
  generator fault).
  - The summary is `CurriculumSolveSummary(kind: .solved, certified: witness.certificate != nil, unique:
    witness.isUnique, targetMatches: witness.target == hidden target, moveCount: witness.swapCount, hasContrast:
    witness.contrast != nil)`; `largestBudget` 60; `replays` is `NeonMosaicRouteReplay.verify(level, witness:)` on
    the level rebudgeted to swaps + slack. The solver runs from the start with its `defaultBudget`.
  - The idea gate (`untaught`, through `CurriculumIdeas.isTaught`) and the duplicate check (`duplicate`) run after
    acceptance.
  - **Rejected:** a second verdict beside the shared one; accepting a `trivial` witness.
- Q: How are levels ordered, and what do the digest and the geometry key cover? → A: In each band the 2 authored
  levels come first in their written order, then the 18 generated levels sorted by swaps, then fingerprint. Level ids
  are `nm-001` … `nm-100` (`CurriculumText.levelID(prefix: "nm", index:)`).
  - The digest is `CurriculumText.catalogDigest` over the catalog id and one line per level:
    `<fingerprint> <swaps> <target line>`, the target's `MosaicArrangement.line`.
  - The geometry key is the shared `CanonicalJSON.leastFingerprint` over the images of the level rebuilt with its
    target as hues (so levels differing only in id, budget and start share it) without id and budget, under the
    exact symmetries above: the board's symmetries (8 on a square board, 4 otherwise), each with the 12 hue shifts,
    each with and without the negation; at most 192 images, each O(open squares).
  - **Rejected:** a fingerprint-only key (counterexample 3); a key over the start (two starts of one puzzle would
    both ship).
  - **Fallback path:** a band that cannot be filled fails compilation in the test; the stored resource is never
    replaced by a partial catalog, and the app only loads the verified resource.
- Q: How does the archived 100-level manifest map onto the bands? → A: The archive's 100 rows (round3.md lines
  13638 … 13737) carry a tier 1 … 10 equal to their world; world w is the first or second half of band ⌈w / 2⌉, so
  each catalog entry records its world (index / 10 + 1 for the 0-based index) and its tier, equal to the world.
  - The archived per-level seeds and "spectral constraint grid config" indices name nothing in the committed rules;
    they are provenance only. The archive's solver depth caps (14 … 50 moves) are upper bounds the band table keeps.
  - The manifest seed is the first-row seed `c20858c7204b` read as the UInt64 0x0000c20858c7204b; level and attempt
    seeds come from it through the shared `CurriculumBandFiller` (`SeedDerivation`); nothing else draws randomness.
  - **Rejected:** one generator seed per archived row (it would tie the catalog to 100 unrelated strings).
- Q: What is lifted into VisualCore? → A: Two game-free steps, as a proposal; their names and shapes are settled at
  clarify.
  - The board symmetries: for a `CellGrid`, its symmetry list (8 or 4) and the image square of a square under each.
  - The walk: from a state of any `PuzzleRules`, n moves drawn with a `SeededRandom` among the legal moves whose
    result is not the state just left; nil when a step has no such move.
  - Each comes with `///` docs, an API baseline update and tests; no existing game changes.
  - **Rejected:** a generic compiler (each game's recipe, repair and witness differ); a private symmetry table or
    walk in `NeonMosaicRouteCore`.

### Session 2026-12-25 (clarify; recommended option taken under the owner's delegation)

Facts checked read-only at commit 244aedd06: `CellGrid` (VisualCoreMath) has `rows`, `columns`, `count`,
`contains(_:)`, `index(row:column:)`, `row(of:)`, `column(of:)`, `neighbours(of:)` (east, south, west, north), `pairs`
and no symmetry member, and VisualCore declares no `GridSymmetry` or `PuzzleWalk`; `PuzzleRules` has `State`, `Move`,
`rulesID`, `moves(in:)`, `apply(_:to:)` and `isSolved(_:)`; `PuzzleReplay.replayed(_:moves:from:)` returns the state
a listed move list reaches; `SeededRandom.int(_:)` draws from a closed range; `NeonMosaicRoutePuzzle` is a
`PuzzleRules` with `State` `MosaicArrangement` and `Move` `CellPair`; `CurriculumSolveKind` has `solved`, `trivial`,
`unsolvable` and `undecided`; `CurriculumAcceptance.accept(_:kind:summary:moves:slack:largestBudget:replays:)`;
`CurriculumRepair.repaired(_:maxRounds:probe:repair:)`; `CurriculumDraw.indices(values:domains:)`;
`CurriculumBandFiller.fill(band:perBand:authored:attempts:seed:seen:candidate:)`; Sinewave Sculptor's stored entry
(`SculptorCurriculumEntry`) is the shape the earlier games share.

- Q: What exact names and shapes do the two lifted steps take? → A: One new type in each package.
  - `GridSymmetry` (VisualCoreMath, new file `GridSymmetry.swift`), an enum of the 8 symmetries of a square in this
    order: `identity`, `quarterTurn`, `halfTurn`, `threeQuarterTurn` (clockwise turns), `mirrorRows` (top row to
    bottom), `mirrorColumns` (left column to right), `transpose` (row r, column c to row c, column r) and
    `antiTranspose`. On `CellGrid`: `symmetries: [GridSymmetry]`, all 8 in that order on a square grid, else
    `identity`, `halfTurn`, `mirrorRows`, `mirrorColumns`; and `image(of cell: Int, under symmetry: GridSymmetry) ->
    Int?`, the cell's image on the same grid, nil for a cell outside it or a symmetry not in `symmetries`. Every
    listed symmetry is a permutation of the cells that maps `pairs` onto `pairs`. O(1) per image.
  - `PuzzleWalk.walk<Rules: PuzzleRules>(_ rules: Rules, from start: Rules.State, steps: Int, random: inout
    SeededRandom) -> [Rules.Move]?` (VisualCoreSimulation, new file `PuzzleWalk.swift`): for each step, the moves
    of `moves(in:)` in their order whose `apply` result is non-nil and is not the state the walk was in just before
    its last move (the first step keeps every move with a result), one drawn with `random.int(0 ... count − 1)`; nil
    when `steps` is negative or a step has no such move; 0 steps give an empty list. The reached state is
    `PuzzleReplay.replayed`. One draw per step; O(steps · (moves(in:) + count · apply)).
  - **Rejected:** symmetries as raw index tables per game; a walk that may undo its last move (it wastes steps); a
    walk that returns the reached state too (the replay already gives it).
- Q: How does the compiler call the shared steps with `NeonMosaicRouteSolver`? → A: As follows, per attempt of the
  shared `CurriculumBandFiller.fill`:
  - **Repair:** `CurriculumRepair.repaired(recipe, maxRounds: 8, probe:, repair:)`. The probe builds the level with
    the target as its start and solves it: a `trivial` witness with a certificate and solution count 1 is
    `settled`; count above 1 is `ambiguous(goal:solutions:)` with the goal the target's `CurriculumDraw.indices`
    over `NeonMosaicRouteWave.domain` and the solutions the certificate's `solution` entries in entry order; no
    certificate is `uncertified`; a level the R03-G12-01 check refuses is `invalidLevel`. The repair pins the first
    movable square (in `variables` order) whose hue differs in the competitor, or nil when that would leave fewer
    movable tiles than the band's minimum.
  - **Acceptance:** as clarification 4 of the specify session, with `stranded` passed as `unsolvable`.
  - **Order of rejections:** the R03-G12-01 check, the repair, the walk, the solve and acceptance, then `untaught`,
    then `duplicate`; the filler counts each reason.
  - **Rejected:** a private repair loop; reading solutions from a second enumeration instead of the certificate.
- Q: How does the compiler treat the solver's 65,536-entry certificate limit, which band 5 of the first probe
  exceeded? → A: The solver and its limit stay unchanged; a candidate whose certificate is nil is rejected as
  `uncertified` at the repair probe and at the final solve, and no band is narrowed.
  - A second probe on the model with the limit applied (and the geometry key over the target hues) filled every band
    without narrowing: band 5 took 632 attempts (99 `uncertified`), its largest certificate 62,616 entries (p90
    51,961) and its largest search 71,561 nodes and 20,784 states. Bands 2 … 4 were unchanged; band 4's p90 is 51,961,
    close to the limit, so band 4 is not widened.
  - Fallback if the Swift probe of planning cannot fill band 5: narrow it in this order, re-probing after each step:
    movable 7 only (at most 5,040 arrangements), then 5 × 5 boards only, then swaps 6 … 9; recorded in research and
    in the band table.
  - **Rejected:** raising the solver's limit (it changes R03-G12-02's committed behaviour and pins); accepting
    uniqueness without a certificate (FR-R03G1203-006).
- Q: What is the stored JSON schema? → A: Schema 1 of the shared `CurriculumDocument`, encoded with
  `CanonicalJSON.encoder` (sorted keys, no whitespace) plus one LF, resource name `NeonMosaicRouteCurriculum`.
  - Document keys: `digest`, `entries`, `id` ("neon-mosaic-route"), `rejections`, `schema`, `seed`.
  - Entry keys: `authored`, `band`, `contrast` ({`swap`: [first id, second id], `reason`: the judgement's
    `canonicalText`}; absent when nil), `idea` and `note` (absent when nil), `index`, `level` (the level's canonical
    JSON object, so its fingerprint survives a round trip), `palette`, `solutionCount`, `states`, `swapCount`,
    `swaps` (rows [first id, second id] with the square ids "r<row>c<column>"), `target` (the hue list), `tier`,
    `variety`, `work` (search nodes) and `world`.
  - Decode order through `CurriculumDocument.decodeCatalog`: unreadable or no schema → `r3-g12.curriculum`
    (resource); schema other than 1 → schema error with the value found; a missing field or a noncanonical seed →
    resource; then each level re-validated, each witness verified, and the digest recomputed and compared.
  - **Rejected:** a binary format; storing only seeds and regenerating on device (solver work at launch); square
    indices instead of square ids in swaps (ids match the play's actions).
- Q: Which input, camera, geometry, persistence and D3 choices arise in this data-only feature? → A: Only
  persistence of the catalog and a D3 size cap.
  - Input model, camera and gesture timing, geometry, normals and shading: none (R03-G12-04 and later).
  - Persistence: the stored catalog above; player progress is not touched (later features).
  - D3 caps: the resource stays under 1 MB and is decoded once per app run; the route search, the repair, the walk,
    the solves and the 192 key images per level run at compile time in the test target, never on device.
  - **Rejected:** compiling or searching on device.

## Product meaning

A player of Neon Mosaic Route meets 100 mosaics in a fixed order. Each mosaic is a board of glowing glass tiles; a
colour wave starts at the source tile and steps to the one unlit neighbour whose hue is δ further round the
twelve-hue wheel. The player swaps adjacent movable tiles until the wave lights every square once without a fork. The
first mosaics teach one idea at a time: a swap and a pinned tile; walls and strides larger than one hue; repeated hues
and backward waves; big boards and crowds of movable tiles; then mazes of walls in a practice band. Every mosaic
solves within its swap budget, has exactly one solving arrangement, and differs from every other mosaic even when
turned, mirrored or recoloured. The same catalog appears on every device because it is compiled from a fixed seed and
checked against a pinned digest.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 mosaics (Priority: P1)

The player opens Neon Mosaic Route and finds 100 mosaics in 5 bands of 20, from 2 × 3 boards with three movable tiles
to 5 × 6 boards with walls and eight movable tiles. Each mosaic solves within its budget.

**Why this priority**: without a catalog there is nothing to play; the scene, interaction and progression features
consume it.

**Independent Test**: load the catalog and check that it has 100 levels in band order, that each level is valid, and
that its stored witness replays to `solved` within the level's budget.

**Acceptance Scenarios**:

1. **Given** the curriculum manifest, **When** the catalog is compiled, **Then** it holds exactly 100 levels, bands
   1–5 with 20 each, in band order.
2. **Given** any catalog level, **When** its stored witness is checked with `NeonMosaicRouteReplay.verify` and its
   swaps are played through the public play followed by a commit, **Then** both give `solved` and the swaps are at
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
2. **Given** the manifest with a different seed, **When** compiled, **Then** the generated levels differ and the
   authored ones do not.

---

### User Story 3 - Each mosaic is unique, reachable, proven and fair (Priority: P1)

Every catalog level has exactly one solving arrangement among all arrangements of its movable tiles, proven by the
solver's refutation certificate and re-checked from the level alone; that arrangement is reachable from the start in
the stored number of swaps; a contrasting wrong swap that the wave judges; and a swap count within its band's range.
No two levels share a fingerprint or a geometry key.

**Why this priority**: an ambiguous, stranded or trivial mosaic breaks hints and teaching; duplicates waste the
catalog.

**Independent Test**: for every level, re-run the solver, re-check its certificate with
`NeonMosaicRouteReplay.verifyCertificate` (count 1), and compare fingerprints and geometry keys pairwise.

**Acceptance Scenarios**:

1. **Given** a catalog level, **When** the solver runs, **Then** the result is `solved` (never `trivial`, `stranded`,
   `unsolvable` or `undecided`) with a solution count of 1, a certificate, a contrast and swaps in the band's range.
2. **Given** the 100 levels, **When** their fingerprints and geometry keys are compared, **Then** all are distinct.

---

### User Story 4 - An authored teaching sequence (Priority: P2)

Each band opens with 2 authored mosaics written as fixed recipes by the curriculum author, which introduce that band's
ideas, each with a one-line teaching note. Generated mosaics fill the rest and use only ideas already taught.

**Why this priority**: teaching order matters for a premium game; generated mosaics alone would introduce ideas at
random.

**Independent Test**: check that the first 2 levels of each band are the authored ones with their idea tags, and that
no level uses an idea before the level that introduces it.

**Acceptance Scenarios**:

1. **Given** the catalog, **When** the first 2 levels of each band are read, **Then** they are the authored levels in
   their written order, each with its idea tag and note.
2. **Given** any level, **When** its ideas are listed, **Then** each was introduced at or before that level.

---

### User Story 5 - Refusals, reports and shared steps (Priority: P2)

A curriculum author who writes a bad manifest or authored level gets a typed refusal naming the first bad value. A
band that cannot be filled within its attempt limit fails with a report of rejection counts by reason. The board
symmetries and the walk are shared steps that later games use unchanged.

**Why this priority**: the compiler must fail closed, and a private symmetry table or walk would be copied by the next
grid game, against the reuse ruling.

**Independent Test**: feed at least 6 invalid inputs and one unfillable band and check each refusal's reason code and
the rejection counts; test the two shared steps on their own with game-free rules.

**Acceptance Scenarios**:

1. **Given** a manifest whose band count is not 5, **When** compiled, **Then** it is refused with
   `r3-g12.curriculum`.
2. **Given** a band whose attempt limit is too small to fill it, **When** compiled, **Then** compilation fails with
   the band index and the rejection counts by reason; no partial catalog is returned.
3. **Given** a 3 × 3 and a 3 × 4 board, **When** their symmetries are listed, **Then** there are 8 and 4, each a
   permutation of the squares that keeps adjacency, and the walk over a game-free rules value never returns to the
   state it just left.

---

### Edge Cases

- **A draft whose route cannot be completed within 2,000 steps:** rejected as `noRoute`.
- **A draft whose target forks** (only by a generator fault; the route rule excludes it): rejected as `targetFails`.
- **A movable count whose extra pins fall outside the band's pin range:** rejected as `movable`.
- **More arrangements than the band allows:** rejected as `space`.
- **A target with a second solving arrangement:** repaired by pinning; if 8 rounds do not settle it, or a pin would
  leave fewer movable tiles than the band's minimum, or the band's shape allows no further pin: `ambiguous`.
- **A target level whose certificate would exceed 65,536 entries:** rejected as `uncertified` (99 times in band 5 of
  the model); uniqueness is never accepted without a certificate.
- **A walk step with no swap other than the one just made:** rejected as `walk`.
- **A walked start that already solves:** rejected as `trivial` (the start differs from the target, but another
  physical reading may still solve; the solver's own `trivial` covers it).
- **A start the solver finds stranded, unsolvable or undecided:** rejected as `unsolvable` or `undecided` (only by a
  generator fault: the walk is a path back to the target).
- **A solver target other than the hidden target:** rejected as `targetFails`, the shared verdict's reason for a
  summary whose target does not match (impossible after the repair, which leaves one solution).
- **A swap count outside the band's range:** `outOfBand`; swaps plus slack above 60: `overBudget`.
- **A candidate with no contrast:** rejected as `noContrast`.
- **A candidate equal to an earlier level (fingerprint, or geometry key under every board symmetry, hue shift and
  negation):** rejected as `duplicate`.
- **A generated candidate using an idea its band has not introduced** (for example a 4 × 4 board without walls in
  band 3 has 16 open squares, `bigBoard`): rejected as `untaught`.
- **A candidate the level refuses:** `invalidLevel`; a witness that does not replay: `unverified`.
- **An authored level that fails any check:** compilation is refused; authored levels are never skipped.
- **Seed 0 or the largest seed:** valid; seeds are full 64-bit values.
- **An authored level outside its band's swap range:** allowed; authored levels are checked against swaps 1 … 60
  with their own slack.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1203-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order (the contract allows
  96 or 100; 100 matches the archive's 10 worlds of 10 and gives every band 20 levels).
- **FR-R03G1203-002**: Compilation MUST be a pure, deterministic function of the manifest (id, seed, bands) and the
  authored levels, with no clock, no system random source and no file input.
- **FR-R03G1203-003**: Each band MUST state its shape: board sizes, wall counts, the δ set, the movable range, the
  extra-pin range, the largest arrangement count, the walk range, the swap range, the slack and the allowed ideas, as
  in the band table.
- **FR-R03G1203-004**: A generated level MUST be built from a hidden target arrangement as in clarification 2: a
  route-first board whose walls are the squares the route misses, a route the wave can follow, target hues stepping
  by δ along it, a connected movable region, the uniqueness pins, and a start reached by the shared walk.
- **FR-R03G1203-005**: Every catalog level MUST be accepted only through the shared `CurriculumAcceptance` with every
  check, after the R03-G12-02 solver returns `solved` within its default budget, with the hidden target as its target,
  swaps in the band's range and at most the level's budget, a contrast, and a stored witness that
  `NeonMosaicRouteReplay.verify` accepts.
- **FR-R03G1203-006**: Every catalog level MUST have exactly one solving arrangement among all arrangements of its
  movable tiles, proven by the solver's refutation certificate, which `NeonMosaicRouteReplay.verifyCertificate`
  re-checks to a count of 1; that arrangement MUST be reachable from the start in the witness's swap count, which is
  the fewest; `PuzzleValidator.certify` and a brute force with `physicalJudge` MUST agree on every level with at most
  5,040 arrangements (bands 1 … 4; band 5 is covered by the certificate check alone).
- **FR-R03G1203-007**: No two catalog levels MAY share a fingerprint or a geometry key (clarification 5).
- **FR-R03G1203-008**: The first 2 levels of each band (10 in all) MUST be authored teaching levels, each with an idea
  tag and a note of at most 80 characters. No level MAY use an idea before the level that introduces it; idea use is
  defined below.
- **FR-R03G1203-009**: Each band MUST bound its attempts (at most 10,000 per level). A band that cannot be filled MUST
  fail with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G1203-010**: The catalog MUST have a digest over its catalog id and one line per level (fingerprint, swap
  count, target line), pinned in tests. The catalog is stored as a JSON resource (schema 1) through the shared
  `CurriculumDocument` that a host test recompiles byte for byte; the app loads only a resource whose schema and
  digest check.
- **FR-R03G1203-011**: Each level MUST carry a variety record from R03-F07's `LevelVarietyPlanner` and its archived
  world and tier, so the scene can vary its look without changing the rules.
- **FR-R03G1203-012**: Invalid manifests and authored levels MUST be refused with a typed error
  (`r3-g12.curriculum`) naming the first bad value, through the shared `CurriculumManifestCheck`. Band assembly MUST
  use the shared `CurriculumBandAssembly` (`joinBands`) and `CurriculumBandFiller`, the repair the shared
  `CurriculumRepair` with `CurriculumDraw.competitor`, the idea gate `CurriculumIdeas.isTaught`, the key
  `CanonicalJSON.leastFingerprint`, the text helpers `CurriculumText` and the envelope `CurriculumDocument`; the board
  symmetries and the walk of clarification 7 MUST be lifted into VisualCoreMath and VisualCoreSimulation with `///`
  docs, API baseline and tests. The R03-G12-01 and R03-G12-02 code keeps its behaviour; new game code goes into new
  files of `NeonMosaicRouteCore`.

### Band shapes (the planning probe may only narrow them)

Every level keeps the ranges of R03-G12-01. Swaps are the witness's swap count; budget = swaps + slack, at most 60.
"Movable" is the movable tile count m (pins are the other open squares, the source included); "Extra pins" the
pinned squares other than the source; "Arrangements" the largest allowed count of distinct arrangements; "Walk" the
drawn walk length; "Allowed" the ideas a band may use beyond those of earlier bands.

| Band | Boards | Walls | δ | Movable | Extra pins | Arrangements | Walk | Swaps | Slack | Allowed |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 2 × 3, 3 × 3 | 0 | 1 | 3–4 | 1–5 | 24 | 1–3 | 1–3 | 4 | swap, pin |
| 2 | 3 × 3, 3 × 4 | 0–2 | 1, 5 | 4–5 | 2–6 | 120 | 2–8 | 2–5 | 3 | + wall, stride |
| 3 | 3 × 4, 4 × 4 | 0–2 | 1, 4, 5, 7, 8, 11 | 5–6 | 4–9 | 720 | 3–10 | 4–6 | 3 | + echo, backward |
| 4 | 4 × 4, 4 × 5 | 0–2 | 1, 4, 5, 7, 8, 11 | 6–7 | 6–11 | 5,040 | 4–14 | 5–8 | 2 | + bigBoard, crowd |
| 5 | 5 × 5, 5 × 6 | 3–5 | 1, 4, 5, 7, 8, 11 | 7–8 | 9–18 | 40,320 | 5–20 | 7–10 | 2 | + maze |

Band 2 allows no repeated hue: δ 2, 3 or 4 always repeats one on 7 or more squares, so its δ set is {1, 5}. The δ
values 2, 3, 6, 9 and 10 (hue period 6, 4, 2, 4, 6) are left out of every band: on the model the route rule almost
never finds a route for them.

Grounding (probe on the exact model, seeds 4000 + band, 100 acceptances per band, the tuned generator with the
solver's 65,536-entry certificate limit and the geometry key over the target hues; planning repeats it on the Swift
compiler):

| Band | Attempts | Repaired (pins) | Median swaps | Swaps | Largest arrangements | Search nodes | States | Certificate |
|---|---|---|---|---|---|---|---|---|
| 1 | 363 | 7 (1) | 2 | 1–3 | 24 | 165 | 18 | 124 |
| 2 | 158 | 4 (1) | 3 | 2–5 | 120 | 1,031 | 111 | 825 |
| 3 | 339 | 2 (1) | 4 | 4–6 | 720 | 7,423 | 617 | 6,186 |
| 4 | 340 | 0 | 5 | 5–8 | 5,040 | 60,621 | 4,302 | 51,961 |
| 5 | 632 | 2 (1) | 8 | 7–10 | 40,320 | 71,561 | 20,784 | 62,616 |

The largest rejection reasons were `duplicate` (176, band 1: δ 1 on small boards gives few distinct targets once
symmetries and hue shifts are folded), `outOfBand` (8, 152, 130 and 343 in bands 2 … 5), `uncertified` (99, band 5
only), `movable` (29 … 73), `noRoute` (11 … 66), `ambiguous` (2 … 16), `trivial` (4 … 8) and `untaught` (8, band 3).
Every repair needed one pin. All work is far inside the 4,000,000 budget. The medians rise strictly (2, 3, 4, 5, 8),
but bands 3 and 4 sit at their range minimum (51 % and 53 % of their levels), so the order holds only while those
medians stay near the lower bound; planning records the Swift medians. Every allowed idea appeared in its band. An
independent re-check of the 500 levels of the first probe (before the limit; fresh search, certificate check,
enumeration up to 5,040 arrangements, full breadth-first distance, contrast, keys under every image) found no
failure. The model's run time was 70.8 s (probe) and 84.5 s (re-check), wall clock, at most 5 processes.

### Ideas

Two authored levels open each band: band 1 `swap`, `pin`; band 2 `wall`, `stride`; band 3 `echo`, `backward`; band 4
`bigBoard`, `crowd`; band 5 `maze`, `practice`. A `practice` level repeats its band's ideas with a harder start. Idea
use: `swap` by every level; `pin` by a pinned square other than the source; `wall` by at least one wall; `stride` by
δ other than 1 and 11; `echo` by a hue on two or more open squares; `backward` by δ above 6; `bigBoard` by 16 or more
open squares; `crowd` by 7 or more movable tiles; `maze` by 3 or more walls. An idea is introduced at the first level
of the band whose authored levels carry its tag (the band's 2 authored levels introduce its ideas together);
`practice` is a tag only and is used by no level. Every idea a band's shape can produce is introduced by that band's
authored levels or earlier ones, except `bigBoard` on a 4 × 4 board without walls in band 3, which is rejected as
`untaught`.

### Input schema (proposal)

- **Manifest:** `id` (lowercase slug, "neon-mosaic-route"), `seed` (UInt64; the standard manifest uses
  0x0000c20858c7204b), `bands` (5 entries), `authored` (10 recipes).
- **Band:** `name`, `count` (20), `authored` (2), `attempts` (1 … 10,000), board sizes, wall counts, δ set, movable
  range, extra-pin range, largest arrangement count, walk range, `moves` (the swap range, within 1 … 50, the
  archive's deepest cap) and `slack` (0 … 10); the values are the table above.
- **Authored level:** a fixed recipe (size, walls, δ, source, target hues, pins, start hues), an `idea` tag and a
  `note`.
- **Catalog entry:** index, band, world, tier, authored flag, level, witness (target hues, swaps as pairs of square
  ids, swap count, solution count, search work and states), contrast (its swap and judgement `canonicalText`), idea
  tag and note (authored levels), palette and variety.

Impossible states, each refused or never produced:

- a catalog with fewer or more than 100 levels;
- a level whose witness does not verify, or whose swaps exceed its budget;
- a level with more than one solving arrangement, or whose uniqueness has no certificate;
- a level whose solving arrangement cannot be reached from its start (stranded);
- two levels with the same fingerprint or geometry key (every board symmetry, hue shift and negation included);
- a level that uses an idea before its introduction;
- a level that already solves at its start;
- a level marked `certifiedImpossible`, or one whose hidden target does not solve.

### Nonfunctional guardrails

- Pure logic, deterministic, `Sendable` values; integers only; no clock or system random source.
- Each test class runs under 30 s on the host (measured, not asserted on CI); solver work is counted, never timed.
- The stored resource is decoded once and stays under 1 MB (proposal; the generated file's byte count is recorded in
  the plan's Tuning).

### Key Entities

- **Curriculum manifest:** id, seed, bands, authored recipes.
- **Band shape:** sizes, walls, δ set, movable and pin ranges, arrangement limit, walk range, swap range, slack,
  allowed ideas, attempts.
- **Authored level:** recipe, idea tag, note.
- **Catalog:** id, entries, rejection totals, digest.
- **Catalog entry:** index, band, world, tier, level, witness, contrast, idea, variety.
- **Lifted steps (proposal):** the board symmetries of a `CellGrid` (VisualCoreMath) and the walk over a
  `PuzzleRules` (VisualCoreSimulation).

## Success Criteria *(mandatory)*

- **SC-R03G1203-001**: The catalog holds 100 levels, 20 per band, and 100% of witnesses verify within their level's
  budget.
- **SC-R03G1203-002**: 100% of levels have exactly one solving arrangement, each proven by a certificate re-checked to
  a count of 1 and reached in the stored, fewest swap count; `PuzzleValidator.certify` and a brute force with
  `physicalJudge` agree on every level of bands 1 … 4.
- **SC-R03G1203-003**: 0 duplicate fingerprints and 0 duplicate geometry keys among the 100 levels; a quarter-turn
  copy (square board), a half-turn copy, a reflected copy, a hue-shifted copy and a negated copy of a catalog level are
  each refused as duplicates.
- **SC-R03G1203-004**: The catalog digest matches a pinned value on 3 of 3 platforms (host, iOS 27.2, iOS 26.5), and
  compiling twice gives identical bytes.
- **SC-R03G1203-005**: The first 2 levels of each band are its authored levels in order; 0 levels use an idea before
  its introduction.
- **SC-R03G1203-006**: Within each band the generated levels' swap counts never decrease, and the median swap count of
  each band's 18 generated levels rises strictly from band 1 to band 5.
- **SC-R03G1203-007**: At least 6 invalid inputs are refused with `r3-g12.curriculum`, 1 unfillable band fails with
  its index and rejection counts, and the 4 counterexamples below are each caught as stated.
- **SC-R03G1203-008**: The host and simulator tests pass; the CI job runs them; the API baseline changes only by the
  two lifted steps; the reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the catalog is a pure function of the manifest and authored levels; its digest is pinned on 3
  platforms. Each level's witness replays through `NeonMosaicRouteReplay`, whose action digest R03-G12-02 pinned.
- **Invalid input:** a bad manifest or authored level is refused with a typed error before any generation; a swap the
  play refuses during a witness replay fails verification (`unverified`).
- **UI behaviour:** none in this feature. R03-G12-04 and R03-G12-05 render levels; later features show the catalog,
  teaching notes and progress.
- **Limits:** 100 levels; at most 10,000 attempts per level; solver work budget 4,000,000 per candidate; certificates
  at most 65,536 entries; at most 8 repair pins; at most 2,000 route steps; at most 40,320 arrangements per level by
  the band table; levels within the ranges of R03-G12-01 (boards 2 … 6 a side, δ 1 … 11, hues 0 … 11, at most
  1,000,000 arrangements, budget 1 … 60).

## Counterexamples (real cases the compiler must catch)

Each was reproduced on the exact model of the committed rules (2026-12-25); the compiler tests reproduce them with the
Swift solver.

1. **A route the wave cannot follow.** A 3 × 3 board without walls, δ 6, source 0, the snake route 0, 1, 2, 5, 4, 3,
   6, 7, 8, so the hues by square are 0, 6, 0, 6, 0, 6, 0, 6, 0 (every square pinned). The physical judgement is
   `forked` at square 0 between squares 1 and 3: both are unlit neighbours of hue 6 (route indices 1 and 5, period
   2). A generator without the route rule would produce such targets; the rule refuses square 3 of the route (route
   index 5), and already square 4 (route index 4: the snake also forks at square 1, between squares 2 and 4).
2. **A target with two solutions that one pin repairs.** A 3 × 3 board without walls, δ 11, source 6, hues 2, 1, 8,
   3, 0, 9, 4, 11, 10, pinned squares 2 and 6. The search counts 2 solving arrangements (enumeration and the
   certificate check agree): the target and the competitor with hues 10, 9, 8, 11, 0, 1, 4, 3, 2. The first movable
   square whose hue differs is square 0 (2 against 10); pinning it leaves 1 solution, the target, and the search
   nodes fall from 30,745 to 3,847.
3. **A symmetric copy with another fingerprint.** A 3 × 4 board with wall 0, δ 1, source 1, hues 0, 1, 2, 7, 10, 9,
   3, 8, 6, 5, 4, pinned squares 1, 2, 3, 7, 9, 10, 11. Its image under the half turn with h → 7 − h and δ → 11 (wall
   11, source 10) has another fingerprint, the same single solution reached in 2 swaps, and the same geometry key; a
   fingerprint-only check would ship both.
4. **A walk longer than the distance.** The hidden target of a band-3 level: 3 × 4 without walls, δ 1, source 2,
   target hues 6, 7, 10, 11, 5, 8, 9, 0, 4, 3, 2, 1, pinned 2, 3, 4, 6, 7, 10, 11. The 4-swap walk (1, 5), (8, 9),
   (0, 1), (8, 9) ends 2 swaps from the target, which the solver finds as (0, 1), (1, 5). A band range tested on the
   walk length would mislabel the level.

## Rejection as a duplicate

The feature is rejected if `NeonMosaicRouteCore` already holds a level catalog or compiler. It does not: `Core/`
holds Level, Play, Puzzle, Replay, Solver and Wave only, and `Package.swift` declares no resources for
`NeonMosaicRouteCore` (checked 2026-12-25). This feature never adds a second solver, a second judgement, a second
acceptance verdict or a second catalog format beside R03-F07's records; it uses the shared band assembly, filler,
repair, competitor pick, idea gate, manifest check, key, curriculum text and envelope instead of copies; and it is
rejected if VisualCore already offers board symmetries of a `CellGrid` or a walk over `PuzzleRules` (it does not:
checked 2026-12-25), in which case those are used instead of lifted.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the pinned catalog digest on both runtimes.
- The reference regression in two chunks passes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreMath/` (a new file beside `CellGrid.swift`): the board symmetries, with tests
  in `Packages/VisualCore/Tests/VisualCoreMathTests/`.
- `Packages/VisualCore/Sources/VisualCoreSimulation/` (a new file): the walk over `PuzzleRules`, with tests in
  `Packages/VisualCore/Tests/VisualCoreSimulationTests/`.
- `Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRouteCompiler.swift`: band shapes, the route draw, the
  target hues, the pins, the uniqueness repair, the walk call, the geometry key and the acceptance call.
- `Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRouteCurriculum.swift`: the manifest and the catalog
  with its digest; `NeonMosaicRouteCurriculum+Authored.swift` beside it: the 10 authored levels.
- `Packages/ExperiencesRound03/NeonMosaicRoute/Core/Resources/NeonMosaicRouteCurriculum.json`: the stored catalog.
- `Packages/ExperiencesRound03/NeonMosaicRoute/CoreTests/NeonMosaicRouteCompilerTests.swift`,
  `NeonMosaicRouteCurriculumTests.swift` and a probe test that runs the compiler's generator per band.
- `Packages/ExperiencesRound03/Package.swift`: modify (the resource of `NeonMosaicRouteCore`).
- `docs/api/` baseline: modify (the two lifted steps only).

## Assumptions

- 100 levels (not 96) are chosen; the contract allows either.
- The catalog is compiled in the test target and stored as a verified JSON resource, as the earlier games do.
- Uniqueness means one solving arrangement among all arrangements of the movable tiles (not only among those
  reachable, nor only at the fewest swaps): the solver counts the whole space and certifies it. Arrangements that
  differ only by exchanging equal-hue tiles are one arrangement (R03-G12-01).
- A short probe in planning measures solver work, certificate size and repair rounds per band on the Swift compiler
  and may narrow the ranges (never widen them beyond the R03-G12-01 limits).
- The math foundation's "secondary glyph code" is the shared `HueGlyph` of each hue (R03-G12-01), which follows from
  the hue and adds no rule here; the archive's "held for 8 fixed ticks" and "tick" belong to the play and the scene,
  not to the catalog.
- Teaching notes are short English strings; localization follows the app's shared string handling later.
