# Feature Specification: R03-G20-03 — Time-Lock Labyrinth: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g20-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Draft

**Ledger gate**: R03-G20-03 (migration ledger, game feature of experience R03-G20) · FR-R03G2003-###,
SC-R03G2003-###, T-R03G2003-###

**Input**: the archived R03-G20-03 `/speckit-specify` prompt (round3.md line 21567) with the canonical overrides of the
invocation. Feature contract: "Implement seeded generation, difficulty bands, uniqueness/reachability checks and 96-
or 100-level complete catalog." Math foundation: "state[k+1]=F(state[k],actions[k]); snapshot every 120 ticks and
hash canonical state." Solver basis: "bounded time-expanded search with cycle memoization." Product intent:
"Synchronize repeating gates with a moving light traveler."

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `TimeLockLabyrinthCore` in `Packages/ExperiencesRound03` and adds no
  app target, bundle identifier, XcodeGen scheme or store listing. The experience R03-G20 is premium; entitlement comes
  from the shared purchase controller, and nothing in this feature touches it. No advertising of any kind, no purchase
  path beyond the shared unlock.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Faster gates.** Specified on 2026-12-26 while other round-three gates run their later steps; nothing here depends
  on them.
- **Prior completions** (traceability to the 2 earlier features of this game; facts read on 2026-12-26 at HEAD
  6c6bad176):
  - R03-G20-01 (pass, sealed and recorded in 832629711, 2026-12-24): `TimeLockLabyrinthLevel` (version 1; id a slug
    of 1 … 32 characters; a grid of 2 … 12 columns and rows; a route of 2 … 32 distinct neighbouring cells, entry first,
    exit last; 1 … 6 gates on route indices 1 … last, each a pattern of `loop` slots (2 … 8; 1 open, 0 closed); sorted
    `locked` gates, never every gate; 1 … 3 sentinels, each a pivot, an axis, an amplitude 1 … 4, a start offset and a
    start direction, corridors disjoint; hold 0 … 6; horizon 1 … 120; budget 1 … 40; `startContact` and `startSolved`
    refused; the `certifiedImpossible` flag, not checked at load; reason codes "r3-g20.<code>"; canonical stored form
    and fingerprint; TimeLockLabyrinthLevel.swift:1-37, :176-304), `LabyrinthPatterns` (`isOpen` by
    `RingTurns.wrapped`, `line`; :121-153), `LabyrinthToggle` (:158), `TimeLockLabyrinthRun` (the traveler moves one
    route index per tick unless a gate on the next index is closed in slot t mod loop; every sentinel one shared
    `ShuttleStep.stepped()` per tick; the judgement scans ticks 0 … horizon: the first `BodyContact.first` gives
    `caught`, else arrival plus hold gives `escaped`, else `stranded`; `impossible` only through `judge` on a flagged
    level; TimeLockLabyrinthRun.swift:12-21, :180-183; `moves` every free gate in index order, every slot 0 ..< loop,
    :189; `applied` :202; `domainSizes` :223; `patterns(_:values:)` :232; `firstViolation` :243; `gateID` "g<k>"
    :260; `readoutHash` :282; `judgementDigest` :318; `describe` :336, :355), `TimeLockLabyrinthPlay` (toggle, undo,
    redo, restart, commit; `budgetExhausted`; TimeLockLabyrinthPlay.swift:29-121) and `TimeLockLabyrinthPuzzle` (the
    shared puzzle contract; TimeLockLabyrinthPuzzle.swift:16-58).
  - R03-G20-02 (pass, sealed and recorded in acc2894e1, 2026-12-25): `TimeLockLabyrinthSolver.solve(_:start:budget:)`
    (the shared `BinaryBlockSearch.run` over one open bit per free gate and slot with the whole-gate
    `BlockJudgementMemo`, both lifted into VisualCoreSimulation by that gate; the count of escaping pattern sets with
    a refutation certificate of at most 65,536 entries; the fewest toggles, the Hamming distance to the target;
    results `solved`, `trivial`, `unsolvable(work:certificate:)` and `undecided(work:)`; `defaultBudget` 4,000,000,
    `maxBudget` 100,000,000, `certificateLimit` 65,536; TimeLockLabyrinthSolver.swift:135-176), `LabyrinthWitness`
    (`target`, `moves`, `changedEntries`, `solutionCount`, `work`, `contrast` through the shared
    `PuzzleContrast.first`, `certificate`, `contradictsFlag`, `isUnique`; :85-130), `TimeLockLabyrinthPuzzle.isBoard`
    (TimeLockLabyrinthPuzzle.swift:67) and `TimeLockLabyrinthReplay` (`digest` :46, `actions(for:in:)` :60, `verify`
    :84, `verifyCertificate` :117, `pipelineParts` :142).
- **Shared features reused (never forked):** R03-F07 (`LevelVarietyPlanner.planCurriculum`, LevelVariety.swift:215);
  R02-F23 (`PuzzleValidator.certify`, PuzzleValidator.swift:26; `PuzzleRules`, `FairnessBudget`); `CurriculumAcceptance`
  with `CurriculumSolveSummary`; `CurriculumBandAssembly` (with `joinBands`), `CurriculumBandFiller` (with `fillOne`),
  `CurriculumRejection`, `CurriculumManifestCheck`, `CurriculumText`, `CurriculumDocument` (with `decodeCatalog`,
  CurriculumStore.swift:37), `CurriculumRepair` with `CurriculumProbe`, `CurriculumDraw.competitor`,
  `CurriculumIdeas.isTaught`; `PuzzleWalk.walk` and `PuzzleReplay.replayed`; `CanonicalJSON` (with
  `leastFingerprint`); `SeededRandom` and `SeedDerivation`; VisualCoreMath (`CellGrid` with `neighbours(of:)`,
  `symmetries`, `image(of:under:)` and `transposedImage(of:under:)`, `GridSymmetry`, `ShuttleStep`, `BodyContact`,
  `RingTurns`, `StableHash`).
- **Reuse (owner ruling 2026-12-03).** Every game-free step of the compiler is already shared, except two small
  helpers a second grid game with moving bodies would copy; they are lifted into VisualCoreMath (Q12,
  FR-R03G2003-012): the image of an axis-aligned step under a grid symmetry (the committed `GridSymmetry` maps cells
  only, GridSymmetry.swift:15-79, CellGrid+Transpose.swift:30) and the start states of a shuttle that stands on a given
  offset at a given tick (the committed `ShuttleStep` steps one tick at a time, ShuttleStep.swift:28-44).
- **Procedural art acceptance:** this feature produces level data only. The screenshots captured from the GL renderer
  that prove the code-only art of these levels (clockwork doors pulsing in offset loops, timeline buffers, ghost
  trails, reversible deformation) belong to R03-G20-04 (scene compiler) and R03-G20-05 (lighting and
  post-processing), which render levels of this curriculum; no mock-up or screenshot is claimed here.

## Clarifications

### Session 2026-12-26 (specify; decisions recorded autonomously)

These were decided under the owner's standing delegation. Facts were read at HEAD 6c6bad176 (the last Time-Lock
Labyrinth source change is dfe88bcfc, the R03-G20-02 reconcile) and checked on an independent model of the committed
rules and solver: the
lead's R03-G20-01 and R03-G20-02 models (`g2001/`, `g2002/`, the models that produced every R03-G20-01/02 test
expectation) copied beside new scripts (`lab.py`, `check.py`, `compiler.py`, `catalog.py`, `certify.py`,
`probe.py`, `report.py`, `run_all.py`; to be kept by the lead in `.autonomy/private/lead-scripts/g2003/`). The model
reproduces the pinned Swift fingerprints of all 10 committed fixtures of `TimeLockLabyrinthLevelTests`; its
`SeededRandom` and `SeedDerivation` are exact ports checked against the shared golden values (seed 42:
0x15780b2e0c2ec716; `derive(42, index: 0)` 0xc2a6eebdf3976ad0); its fast timeline counter equals the `g2002` solver
model on 310 levels (the 9 small committed fixtures, then 301 random ones: count, every solution in odometer order and
every competitor; 0 disagreements). `run_all.py` writes every predicted number of this spec to `out.txt` with the
prediction digest a2d5719905c2c37b8bd3da907197defbb0880e2ead974f0cfe292baf87297995 (wall-clock figures masked).
Rule facts used below:

- **A unique solution reads every slot of every free gate.** The traveler reads a gate's slot only during the ticks
  it stands before that gate: it arrives at tick a, reads slots a, a + 1, … (mod loop) and leaves in the first open
  one. A slot it never reads can be toggled without changing the run, so a pattern set with an unread slot of a free
  gate has a twin that also escapes. Hence a level with exactly one escaping pattern set holds the traveler loop − 1
  ticks at every free gate: closed in the slots a … a + loop − 2 and open only in slot (a − 1) mod loop
  (counterexample 1: the committed `r03-g20-solo` has 3 escaping pattern sets from 2 timelines).
- **The hidden timeline is drawn by the geometry, not by toggles.** Given the route, the gates, the locked patterns
  and the loop, the hidden patterns of the free gates follow from the arrival ticks above; no draw is made for them.
  Every other timeline leaves some free gate earlier (never later), so uniqueness means: the sentinels catch every
  earlier departure, and nothing strands the traveler but an all-closed gate.
- **Every pattern set is reachable, and every toggle of a unique target is a contrast.** Every toggle is its own
  inverse and every free slot can be toggled, so the fewest toggles are the Hamming distance (no `stranded` solver
  result, R03-G20-02). Toggling a closed read slot of a unique target opens an earlier departure that is caught, and
  toggling its open slot strands the traveler, so the witness's contrast is always the target's first listed toggle
  (the first free gate, slot 0): `caught` on 71 and `stranded` on 29 of the model's 100 levels.
- **Exact symmetries.** The run is unchanged by every symmetry of the grid that keeps the route order: the four of
  `CellGrid.symmetries` on a rectangle plus the four row-column swaps of `transposedImage(of:under:)` (all eight on a
  square), with a sentinel's axis and the sign of its offset and direction mapped with its cells. Listing the
  sentinels in another order keeps everything but indices. Reversing the route or time is not a symmetry.
- **Pattern-set counting by timelines.** Every pattern set is one timeline (per free gate a wait of 0 … loop − 1
  ticks, or closed in every read slot) times 2^(unread slots). Counting the timelines (at most 5^3 = 125 in the
  catalog's shapes) gives the exact count the R03-G20-02 solver gives, and the least zero-filled vector of the escaping
  timelines other than the goal's is the solver certificate's first other solution in odometer order (the model's
  `fast` and `competitor`, checked as above).

The prompt's input-model, camera, gesture, geometry, normal and shading choices do not arise in a data-only feature;
they belong to R03-G20-04 and later. The source's "bounded time-expanded search with cycle memoization" is the
committed R03-G20-02 solver (the block search over open bits with its whole-gate memo and certificate); this feature
adds no rule and no second judgement.

- Q1: Does the app compile the catalog at launch or load a stored one? → A: A stored one.
  - The compiler runs in the test target; its output is a JSON resource of `TimeLockLabyrinthCore`
    (`TimeLockLabyrinthCurriculum.json`, schema 1, through the shared `CurriculumDocument`, sorted keys, LF). The app
    decodes it through the shared `decodeCatalog`, checks the schema, the entries and the digest, and refuses a
    mismatch with `r3-g20.curriculum`. Host tests recompile from the manifest (each band through `compileBand`; one
    generated slot per band also through `CurriculumBandFiller.fillOne`) and require byte equality with the resource.
  - **Rejected:** compiling at launch (the catalog must be the verified, digest-pinned one on every device); levels as
    Swift literals (slow type checking on CI).
- Q2: How is a level generated? → A: From a hidden timeline, with `SeededRandom.int(_:)` (inclusive ranges) for every
  draw, within the "Band shapes" table. Every count and every list choice is drawn even when it holds one value.
  1. **Pattern and loop:** the role pattern `patterns[int(0 … count − 1)]` (one letter per gate in route order, `f`
     free, `l` locked), the loop `loops[int(0 … count − 1)]`.
  2. **Grid:** columns `int(columns)`, rows `int(rows)`.
  3. **Route:** a straight band takes row `int(0 … rows − 1)` whole, west to east (route length = columns); a bent
     band draws its length `int(route)`, its entry cell `int(0 … cells − 1)` and each further cell `int(0 … k − 1)`
     over the k unused neighbours of the last cell in `CellGrid.neighbours(of:)` order (east, south, west, north);
     none: `blocked`.
  4. **Gates:** per gate one `int(0 … remaining − 1)` over the unused route indices 1 … n − 1 ascending; the drawn
     indices are sorted and the pattern's letters assigned to them in route order.
  5. **Locked patterns:** per locked gate in route order, per slot ascending, `int(0 … 1)` (1 open); a locked gate
     with no open slot: `blocked` (after its draws).
  6. **Hold:** `int(hold)`. **Hidden timeline (no draw):** the traveler alone; every free gate closed in the loop − 1
     slots it is read first and open in the last (fact 1); the exit tick E is the first tick on the exit; horizon
     E + hold; an exit not reached by tick 120 or a horizon above 120: `blocked`.
  7. **Sentinels:** the count `int(sentinels)`; per sentinel one `int(0 … P − 1)` over its placements: axis 0 then 1,
     amplitude ascending over the band's range, pivot cell ascending, start offset −A … A ascending, direction +1
     before −1 (never outward at an end), keeping those whose corridor lies in the grid, shares a cell with the
     route, shares no cell with an earlier sentinel's corridor, and never meets the hidden traveler (a shared cell or
     a swap by the shared `BodyContact.first`) at ticks 0 … horizon; none: `blocked`.
  8. **Clash (guard):** the hidden pattern set on the drafted level must be `escaped`; the placement filter makes it
     so, and `clash` is asserted absent.
  9. **Probe and repair** (the shared `CurriculumRepair.repaired`, `maxRounds` 8). The probe start is the hidden
     patterns after their first listed toggle (`TimeLockLabyrinthRun.moves` order); the probe level is the recipe's
     level (id "tl-key", budget 40) at the probe start. A probe start that escapes is a competitor itself
     (`ambiguous(goal: the hidden vector, solutions: [the probe start's])`; the level refuses it as `startSolved`);
     any other refusal is `invalidLevel`. Otherwise the probe counts the escaping pattern sets of the probe level
     (Q10: by the compiler's exact timeline counter): one, the hidden, is `settled`; more is `ambiguous(goal:
     the hidden vector, solutions: [the first other solution in odometer order])`. The repair against the competitor
     (the shared `CurriculumDraw.competitor`): while the sentinels are fewer than the band's "Most S", add the
     **catcher**, the first sentinel (competitor ticks t = 1, 2, … at which its traveler stands elsewhere than the
     hidden traveler; then axis 0, 1; amplitude ascending; pivot cell ascending; start offset ascending, +1 before
     −1) that stands on the competitor traveler's cell at t, whose corridor lies in the grid and shares no cell with
     another corridor, and with which the hidden pattern set still escapes; else, while the locked gates are fewer
     than the band's "Most L" and two or more gates are free, **lock** the first free gate whose competitor pattern
     differs from the hidden one (its hidden pattern becomes level data); else nil (the shared `ambiguous`).
  10. **Start:** the walk length `int(walk)`; the start is `PuzzleReplay.replayed` of `PuzzleWalk.walk` over
      `TimeLockLabyrinthPuzzle` of the probe level from the hidden patterns (one `int(0 … count − 1)` per step over
      the listed toggles whose result differs from the state before the last toggle).
  11. **Solve and accept:** the level is built at the start (id "tl-key", budget 40; a refusal, such as a walk back
      to an escaping pattern set, is `invalidLevel`); `physicalJudge` of the hidden patterns must be `escaped`
      (`targetFails`); the counter's count and the Hamming distance pre-check the candidate (Q10: 0
      `unsolvable`, more than 1 `ambiguous`, another solution `targetFails`, a distance outside the band's moves
      `outOfBand`); the R03-G20-02 solver runs from the start with its `defaultBudget` (a thrown
      `LabyrinthSolverError` is `invalidLevel`) and acceptance follows Q4.
  - **Draw list (normative; the catalog digest depends on it).** 1 pattern index; 2 loop index; 3 columns; 4 rows;
    5 the route draws (1 for a straight band; 1 + 1 + (length − 1) for a bent one, fewer on `blocked`); 6 one per
    gate; 7 loop per locked gate; 8 the hold; 9 the sentinel count; 10 one per sentinel; no draw in the hidden
    timeline, the clash guard, the probe and every repair round; 11 the walk length, then one per walk step; no draw in
    the level build, the pre-check, the solve, acceptance, the idea gate, the key or the duplicate check. A full draft
    takes 4 + route draws + gates + loop · locked gates + 2 + sentinels draws (model first drafts: 9, 13, 10, 25, 30).
  - **Reasons**, in the order they can arise: `blocked`, `clash` (guard), `closed` (guard: the recipe's closed level
    refused; research D3, F5), `invalidLevel` (a probe level refused for another reason than `startSolved`; guard),
    the probe's `unsolvable` and `targetFails` (guards: the hidden pattern
    set escapes by construction), the repair's `ambiguous`, `walk` (guard: at least 2 toggles are listed),
    `invalidLevel` (the level at the start), `targetFails`, the pre-check's `unsolvable`, `ambiguous`, `targetFails`
    and `outOfBand`, `invalidLevel` (a thrown solver error), the shared acceptance verdicts (`trivial`, `unsolvable`,
    `undecided`, `uncertified`, `ambiguous`, `targetFails`, `outOfBand`, `overBudget`, `noContrast`, `unverified`),
    `untaught`, `duplicate`. Every refusal of a manifest, band or stored catalog is a `LabyrinthCurriculumError` with
    reason code `r3-g20.curriculum` (cases `manifest`, `shape`, `recipe`, `exhausted(band:level:rejections:)`,
    `schema`, `digest`, `resource`).
  - **Rejected:** random free-gate patterns (an unread slot makes a twin; fact 1); random sentinels without the
    placement filter (the model's first try: most drafts `clash` or `blocked`, about 1 % to 2 % accepted);
    a repair that moves the route or the gates (it would change the hidden timeline the probe just judged); probing
    with the walked level (the start is drawn after the repair, as in R03-G19-03).
- Q3: Which levels are authored, and what does each idea mean? → A: 10 authored levels, the first 2 of each band,
  with the ideas of the "Ideas" section below.
  - An authored level is a fixed recipe (grid, route, gates with locked patterns, loop, sentinels, hold, start, slack)
    with an idea tag and a note of at most 80 characters. Authored levels pass every check with 0 repair rounds (their
    probe is `settled`); a failing one refuses the whole compilation. Their recipes are in the table below.
  - **Rejected:** generated levels only (ideas would appear at random); more than 2 authored levels per band.
- Q4: How does the compiler call the shared acceptance? → A: Through `CurriculumAcceptance.accept` with the witness of
  `solved` (kind `solved`), else the kind of the result and no witness (`trivial`, `unsolvable`, `undecided`).
  - The summary is `CurriculumSolveSummary(kind: .solved, certified: witness.certificate != nil, unique:
    witness.isUnique, targetMatches: witness.target == hidden patterns, moveCount: witness.moveCount, hasContrast:
    witness.contrast != nil)`; `largestBudget` 40 (`TimeLockLabyrinthLevel.maxBudget`); `replays` is
    `TimeLockLabyrinthReplay.verify` on the level rebudgeted to moves + slack (the flag kept). The band's move range is
    the only move check.
  - The idea gate (`untaught`, through `CurriculumIdeas.isTaught`) and the duplicate check (`duplicate`) run after
    acceptance, in that order.
  - **Rejected:** a second verdict beside the shared one; accepting a `trivial` witness; uniqueness over timelines
    instead of pattern sets (Q11).
- Q5: How are levels ordered, and what do the digest and the geometry key cover? → A: In each band the 2 authored
  levels come first in their written order, then the 18 generated levels sorted by moves, then the fingerprint of the
  level rebuilt with id "tl-key" and budget 40. Level ids are `tl-001` … `tl-100` (`CurriculumText.levelID(prefix:
  "tl", index:)`).
  - The key is `CanonicalJSON.leastFingerprint` over the images of the recipe under every grid symmetry that keeps the
    route order (4 on a rectangle, 8 counting the row-column swaps of `transposedImage(of:under:)`; fact 4). An image
    is {"columns", "gates", "hold", "horizon", "loop", "route", "rows", "sentinels"}: the image grid's columns and
    rows, the route's image cells in route order, one gate row [route index, locked 0 or 1, then the loop bits of a
    locked gate's pattern, zeros for a free gate], one sentinel row [pivot image, axis, amplitude, offset, direction]
    per sentinel with axis and signs mapped (lift L1), the rows sorted ascending, which removes the sentinel order.
    The start, the free gates' patterns, budget, slack, id, idea and note are not keyed.
  - The duplicate check compares the key and the fingerprint of the "tl-key" level at budget 40; each band's seen set
    starts with its authored keys and fingerprints; `joinBands` refuses a key repeated across bands. The model's
    compilation rejected one candidate as `duplicate` (band 1) and has 100 distinct keys.
  - The model's key values are not the Swift ones (the model hashes its own JSON text); only the equalities carry over.
  - **Rejected:** a fingerprint-only key (a mirrored, transposed or relisted copy has another fingerprint and the same
    key, SC-R03G2003-003); keying the start.
- Q6: How does the archived 100-level manifest map onto the bands? → A: The archive's 100 rows (round3.md lines
  22158 … 22257) carry a tier 1 … 10 equal to their world (10 rows each); world w is the first or second half of band
  ⌈w / 2⌉, so each entry records its world (index / 10 + 1, 0-based index) and its tier, equal to the world.
  - The per-level seeds and "fixed-step timeline config" indices name nothing in the committed rules; they are
    provenance only. The archive's per-world caps on distinct controls (1, 1, 1, 2, 2, 2, 3, 3, 3, 4; line 21365 ff.)
    are met by counting the free gates (the only controls a player acts on) and keeping each band at or below the cap
    of its first world (1, 1, 2, 3, 3): the bands use at most 1, 1, 2, 3 and 3. Its solver-depth caps (14 … 50 moves)
    are above every band's largest move count (9).
  - The manifest seed is the first-row seed `ab1b4f9f3fee` read as the UInt64 0x0000ab1b4f9f3fee; level and attempt
    seeds come from it through the shared `CurriculumBandFiller` (`SeedDerivation`); nothing else draws randomness.
- Q7: Is anything lifted into VisualCore? → A: Two helpers, both lifted in this gate (Q12).
  - **L1** `CellGrid.stepImage(axis:sign:under:)` (name to be fixed at plan): the axis (0 along a row, 1
    along a column) and sign of a unit step after a `GridSymmetry`, for the row-column swaps too. Every grid game with
    axis-aligned movers (sentinels here; shuttles, sliders and rails of later rounds) needs it to key layouts under
    the committed `symmetries`, `image(of:under:)` and `transposedImage(of:under:)`.
  - **L2** `ShuttleStep.starts(amplitude:standingAt:afterTicks:)`: every valid start (offset ascending, +1
    before −1) of a shuttle of the amplitude that stands on the offset after the given ticks, by the committed
    `stepped()` (period 4 · amplitude). The catcher repair needs it; Pendulum Timeglass's compiler steps the same
    shuttles (R03-G19-03) and a later "time a mover to a cell" repair would copy it.
  - What stays in `TimeLockLabyrinthCore` is game rule: the hidden-timeline draft, the placement filter, the timeline
    counter (Q10), the catcher-and-lock repair, the ideas and the key's image layout.
- Q8: Which stored format, and which refusals? → A: The R03-G19-03 layout with Time-Lock Labyrinth names: the resource
  `TimeLockLabyrinthCurriculum.json` of `TimeLockLabyrinthCore` (`resourceName` "TimeLockLabyrinthCurriculum", read
  through `CurriculumText.resourceData`), a `CurriculumDocument` of schema 1 encoded with `CanonicalJSON.encoder` plus
  one LF; document keys `digest`, `entries`, `id`, `rejections`, `schema`, `seed` (16 lowercase hex digits).
  - An entry holds `attempt`, `authored`, `band`, `contrast` ({move, reason}: the move as a row, the reason the
    judgement's `canonicalText`), `idea` and `note` (absent when nil), `index`, `level` (the level's canonical JSON
    object as a `StoredJSONValue`), `moveCount`, `moves` (rows ["g<k>", slot], the id of `TimeLockLabyrinthRun.gateID`),
    `palette`, `repairs`, `slot`, `solutionCount`, `target` (the hidden patterns' encoding {"gates": [[…], …]}),
    `tier`, `variety`, `work` and `world`. `contrast` is required (P6). No certificate is stored.
  - Decode order and refusals: "Stored catalog refusals" below.
  - **Rejected:** storing the certificate (the tests recompute it); storing only recipes (the app would solve at
    launch); trusting the entry count to the tests alone.
- Q9: What feeds the digest, and how is it pinned? → A: `CurriculumText.catalogDigest` over the id
  "time-lock-labyrinth" and per entry "<fingerprint> <moveCount> <target line>": the fingerprint of the stored level
  (id tl-NNN, the walked start, budget moves + slack) and the hidden patterns' `LabyrinthPatterns.line`.
  - The model uses exact ports of `SeededRandom`, `SeedDerivation` and `PuzzleWalk`, so for a Swift compiler that
    follows Q2's draw list it predicts every line: tl-001 "0422f38c7a902058e8b4… 2 010", tl-003 (the first generated)
    "526f169a8ec23734b1a8… 1 10", tl-100 "d36aa1a6af8cd49f2f25… 9 00001|00001|00010|00011", and the catalog digest
    1923e77fed8cc8b13b18881d0f712b0bb7f80a44ebbc16be9da8e65ce551d4f1 (model). A Swift digest that differs is a
    planning finding (a draw-order or model difference, traced by the probe write path below), not a reason to change
    the catalog.
  - **RECORD rule:** the digest pin reads "RECORD" until the `resource-write` run writes the resource and two host
    runs agree on its digest; while it reads "RECORD" a curriculum-test helper prints `PROBE curriculum-digest
    <value>` and does not fail (the shared `LabyrinthFixtures.checkPin`, TimeLockLabyrinthTestFixtures.swift:48,
    records an Issue on "RECORD", so the digest does not use it); the lead pins it before the simulator runs, and the
    gate is not sealed with a "RECORD" pin. Every other pin of this feature is a model value from the start and goes
    through `LabyrinthFixtures.checkPin`.
  - **Probe write path.** Under `VC_WRITE_CURRICULUM=1` the `writeCurriculum` case of `TimeLockLabyrinthProbeTests`
    compiles the whole catalog, writes the resource and prints `PROBE curriculum-digest <value>`, `PROBE
    curriculum-model-digest equal|differ` (against the model digest, a labelled constant of the test file, never a
    pin) and one `PROBE curriculum-line <index> <line>` per entry. Without the variable the case returns at once.
  - **Rejected:** pinning the model's digest before the Swift compiler runs; a digest over the stored bytes.

### Session 2026-12-26 (clarify; decisions recorded autonomously under the owner's delegation)

The specify draft's three open points, each resolved with its recommended option; no model value changes (the
prediction digest a2d5719905c2c37b8bd3da907197defbb0880e2ead974f0cfe292baf87297995 stands).

- Q10: What counts the escaping pattern sets of a probe level and pre-checks a candidate? → A: The compiler's exact,
  internal timeline counter (each timeline judged once by `TimeLockLabyrinthRun.physicalJudge`, weighted by 2^(unread
  slots); at most 125 runs) drives the probe, the competitor and the pre-check (count, Hamming distance); the
  R03-G20-02 solver produces the witness and the refutation certificate of every survivor, and only its `solved` result
  reaches `CurriculumAcceptance.accept`. Test: the counter equals the solver (count and first other solution in
  odometer order) on all 100 catalog levels and on the probe test's sampled drafts per band (sized at plan to stay
  under 30 s per case). Rationale: a solver-driven probe needs a median of 7,231 and a mean of 22,552 search nodes per
  band-5 probe (model, 40 probe levels; at most 61,567) over about 1,220 attempts with up to 9 probes each, hours of
  host time at R03-G20-02's measured 176 µs per timeline run. Rejected: the solver everywhere (one mechanism, but not
  compilable in CI time); a counter that decides acceptance (a second judgement, refused by "Rejection as a duplicate").
- Q11: Is a level unique over pattern sets or over timelines? → A: Over pattern sets: exactly one escaping pattern
  set in the whole space, the shared acceptance's `isUnique` and the R03-G20-02 certificate (count 1). Consequence
  (fact 1): every free gate holds the traveler loop − 1 ticks, so the challenge lies in the start, the sentinels and
  the toggle count. Test: `verifyCertificate` re-checks a count of 1 and the plain count is 1 on every level
  (FR-R03G2003-006). Rejected: one escaping timeline with unread slots free (more varied waits, but a game-specific
  uniqueness, certificate count and target comparison beside the shared acceptance).
- Q12: Are L1 and L2 lifted into VisualCore now? → A: Yes, both, into VisualCoreMath in this gate (owner reuse ruling
  2026-12-03): `///` docs, the API baseline lines (2, counted at plan), tests in `VisualCoreMathTests`, the
  VisualCore README sentence and the seven-step reference regression in two chunks; the lift is installed and
  committed in its own window before the compiler uses it. Test: the lift's tests and `documented-api` exit 0; the
  committed R03-G20-01/02 pins unchanged. Rejected: keeping both internal until a second user (copies later and a
  second lift window).

### Lessons applied up front (from R03-G19-03 and earlier curricula)

- **Tamper entries are found from the resource.** R03-G19-03's spec named pt-023 as the first entry with a locked
  pendulum and a move row; it was pt-021. Here the model names tl-021 (authored 3); the decoder test finds the first
  such entry in the resource and prints `PROBE curriculum-p1-entry <id>`.
- **Every guard is asserted.** R03-G19-03's converge added a test for a draft guard no test reached. Each reason here
  is reached by a named fixture or seeded draft, or recorded unreachable with its argument and a test asserting it
  never occurs over the probe test's drafts and the catalog ("Which reasons a test reaches").
- **One constant per bound.** R03-G19-03 kept two `maxRepairs` (compiler and decoder); here the decoder reads the
  compiler's.
- **The idea gate precedes the duplicate check.** A copy of a catalog level compiled into an earlier band is refused
  `untaught`, not `duplicate`; the duplicate tests compile authored 7's copies in band 4 (its own band).
- **Pins.** Fixed pins go through `LabyrinthFixtures.checkPin`; only the catalog digest uses the non-failing RECORD
  helper (Q9).
- **Documented declarations.** `documented-decls` is `python3 scripts/check_public_api.py --packages
  Packages/ExperiencesRound03/TimeLockLabyrinth --baseline .build/r03g2003-tl-api.txt --update`; `documented-api`
  (`check_documented_api.py`) checks names only.
- **The probe prints what tasks promise** (`PROBE …` lines per band: attempts, accepted, rejections by reason, moves,
  repair rounds and kinds, work and certificate maxima, seconds), never asserting a time.
- **Solver cost is measured, not assumed.** R03-G19-03's Swift compile took 7.2 s against the model's 0.44 s (its
  research §Tuning); a solver-driven probe here would cost far more (Q10), and the Swift times of this
  compiler are measured per band at implement (`probe-full`) before any case is sized.
- **No wall-clock assertions** (CI runners are about 3 times slower); **type checking:** test data built by loops or
  typed array literals, plain `catch` on typed throws.
- **Rebuild the planning index** with the specify commit (`python3 scripts/planning_index.py build`), and run the
  catalog check last before a record.

### Authored recipes (proposal; found on the exact model)

Found by drawing with each band's generator from `SeededRandom(derive(derive(S, 1000 + i), k))` (S the manifest seed,
i the authored index 0 … 9, k = 0, 1, …) and keeping the first accepted level whose ideas include its tag (the first of
each band without the band's other idea) with a new key and fingerprint (`catalog.py`; the found k are 4, 6, 29, 111,
40, 2, 13, 7, 264, 32). Grids are columns × rows; routes and pivots are cell numbers (row-major); gates are route
indices, L marking a locked one; sentinels are (pivot, axis, A, offset, direction); patterns are
`LabyrinthPatterns.line`
texts. Budget = moves + the band's slack. Each solves uniquely in the stated moves with a certificate and a contrast
(the target's first listed toggle) and uses only its band's and earlier ideas; as a fixed recipe each probes `settled`.

| # | Idea | Grid, loop, hold, horizon | Route | Gates | Sentinels | Hidden | Start | Moves | Budget | Contrast | Work / cert |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | wait | 4×4, 3, 1, 6 | 0,1,2,3 | 3 | (7,1,1,−1,+1) | 010 | 111 | 2 | 6 | g0 s0 `caught:4:0` | 15 / 8 |
| 2 | open | 5×4, 2, 1, 6 | 5 … 9 | 1 | (6,1,1,+1,−1) | 01 | 10 | 2 | 6 | g0 s0 `caught:1:0` | 7 / 4 |
| 3 | lock | 8×4, 3, 0, 9 | 0 … 7 | 2, 6L | (13,1,1,+1,−1) | 100\|110 | 001\|110 | 2 | 6 | g0 s0 `stranded` | 15 / 8 |
| 4 | vigil | 5×4, 3, 2, 8 | 10 … 14 | 3, 4L | (9,1,1,0,+1) | 010\|111 | 100\|111 | 2 | 6 | g0 s0 `caught:5:0` | 15 / 8 |
| 5 | relay | 8×5, 3, 1, 12 | 24 … 31 | 3, 5 | (23,1,2,+1,+1) | 010\|001 | 011\|111 | 3 | 6 | g0 s0 `caught:8:0` | 113 / 57 |
| 6 | crossfire | 7×3, 2, 0, 8 | 7 … 13 | 1, 6 | (10,1,1,−1,+1); (13,1,1,−1,+1) | 01\|01 | 10\|11 | 3 | 6 | g0 s0 `caught:3:0` | 13 / 7 |
| 7 | bend | 7×4, 3, 2, 17 | 12,13,6,5,4,3,2,9,10,17,16,23 | 8L, 9, 11 | (24,0,1,+1,−1); (18,0,1,0,−1) | 010\|010\|001 | 010\|001\|010 | 4 | 7 | g1 s0 `caught:14:0` | 57 / 29 |
| 8 | reach | 7×5, 4, 0, 19 | 25,24,17,16,23,22,29,30,31,32,33 | 1L, 2, 7 | (17,0,3,+1,−1); (33,0,1,0,−1) | 0001\|0001\|0001 | 0001\|1000\|0111 | 4 | 7 | g1 s0 `caught:6:0` | 61 / 31 |
| 9 | trio | 6×6, 4, 2, 26 | 18,12,6,7,13,14,20,21,22,23,17,11,10,9,15,16 | 1, 3, 14 | (21,1,2,−1,−1); (7,1,1,0,−1); (22,1,2,0,+1) | 0001\|1000\|0010 | 1000\|1101\|1011 | 6 | 8 | g0 s0 `caught:14:2` | 511 / 256 |
| 10 | cycle | 8×5, 5, 3, 26 | 0,8,9,17,16,24,32,33,25,26,18 | 5, 6, 8, 10L | (27,0,3,0,−1); (35,0,3,0,+1); (20,0,3,0,+1) | 00010\|00010\|00001\|10111 | 11000\|10110\|00000\|10111 | 6 | 8 | g0 s0 `caught:9:1` | 25,855 / 12,928 |

Notes (at most 80 characters each; proposal):

1. "A closed slot holds the traveler at the door for one tick of the loop."
2. "Close the slot it arrives in, open the next: it waits a tick, then walks on."
3. "A locked door keeps its pattern: time the free door around it."
4. "The traveler must stand on the exit for two ticks, untouched."
5. "Two free doors: the wait at the first decides the arrival at the second."
6. "Two sentinels guard the hall; each catches a different early departure."
7. "The route winds: each sentinel sweeps a door just past a turn."
8. "A long swing returns late: count its ticks before you open."
9. "Three sentinels sweep the maze; only one timing slips past all of them."
10. "A five-slot loop: each door repeats its pattern every five ticks."

- Witnesses (toggles `g<k> s<slot>`, + opens, − closes): 1 g0 s0 −, g0 s2 −; 2 g0 s0 −, g0 s1 +; 3 g0 s0 +, g0 s2 −;
  4 g0 s0 −, g0 s1 +; 5 g0 s2 −, g1 s0 −, g1 s1 −; 6 g0 s0 −, g0 s1 +, g1 s0 −; 7 g1 s1 +, g1 s2 −, g2 s1 −, g2 s2 +;
  8 g1 s0 −, g1 s3 +, g2 s1 −, g2 s2 −; 9 g0 s0 −, g0 s3 +, g1 s1 −, g1 s3 −, g2 s0 −, g2 s3 −; 10 g0 s0 −, g0 s1 −,
  g0 s3 +, g1 s0 −, g1 s2 −, g2 s4 +.
- Every authored start is `caught`; authored 3's contrast is `stranded` because slot 0 of g0 is the target's open
  slot. Authored 6, 7 and 8 were drawn with one repair round and 9 and 10 with two; as fixed recipes they probe
  `settled` (their hidden pattern set is unique, so the probe start, one toggle away, does not escape).
  Authored 7 and 8 list a locked gate first, so their first free gate is g1 and their contrast toggles g1.
- Notes 2 and 7 corrected at checklist (F15): authored 2's straight walk (start "10") is the caught start, and its
  witness closes slot 0 and opens slot 1, so the traveler waits one tick; authored 7's corridors {23, 24, 25} and
  {17, 18, 19} each meet the route once, at the doors on route indices 11 and 9, each just past a turn.
- **Rejected:** hand-written recipes not checked on a model (a fair-looking level may have a second solution).

## Product meaning

A player of Time-Lock Labyrinth meets 100 labyrinths in a fixed order. Each is a grid of up to 9 × 9 cells (12 × 12
by the rules) with a lit route from an entry to an exit, one to four clockwork doors on the route, each pulsing
through a loop of two to five time slots, and one to three sentinels swinging back and forth across the halls. The
light traveler walks one cell per tick and waits before a door while it is closed. The player toggles a door's slots:
closed slots hold the traveler, an open slot lets it through. The goal is to reach the exit and stand there for the
required ticks without any sentinel touching or passing through the traveler. The first labyrinths teach one idea at a
time: a closed slot and an open slot; a locked door and a guarded exit; two free doors and two sentinels; a winding
route and a long swing; three sentinels and a five-slot loop. Every labyrinth solves within its toggle budget, has
exactly one escaping door pattern, can always be reached from its start, and differs from every other labyrinth even
when it is mirrored, turned, transposed or its sentinels are listed in another order. The same catalog appears on
every device because it is compiled from a fixed seed and checked against a pinned digest.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 labyrinths (Priority: P1)

The player opens Time-Lock Labyrinth and finds 100 labyrinths in 5 bands of 20, from one door on a straight hall to
four doors and three sentinels on a winding route with a five-slot loop. Each labyrinth escapes within its budget.

**Why this priority**: without a catalog there is nothing to play; the scene, interaction and progression features
consume it.

**Independent Test**: load the catalog and check that it has 100 levels in band order, that each level is valid, and
that its stored witness replays to `solved` within the level's budget.

**Acceptance Scenarios**:

1. **Given** the curriculum manifest, **When** the catalog is compiled, **Then** it holds exactly 100 levels, bands
   1–5 with 20 each, in band order.
2. **Given** any catalog level, **When** its stored witness is checked with `TimeLockLabyrinthReplay.verify` and its
   toggles are played through the public play followed by a commit, **Then** both give `solved` and the toggles are at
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

### User Story 3 - Each labyrinth is unique, reachable, proven and fair (Priority: P1)

Every catalog level has exactly one escaping pattern set in the whole space of its free slots, proven by the solver's
refutation certificate and re-checked from the level alone; the hidden patterns are reachable from the start in the
stated number of toggles; a contrasting wrong toggle is judged by the run; and the toggle count lies in its band's
range. No two levels share a fingerprint or a geometry key.

**Why this priority**: an ambiguous, unreachable or trivial labyrinth breaks hints and teaching; duplicates waste the
catalog.

**Independent Test**: for every level, re-run the solver, re-check its certificate with
`TimeLockLabyrinthReplay.verifyCertificate` (count 1), run the plain count and the plain breadth-first depth of
FR-R03G2003-006 and `PuzzleValidator.certify`, compare the compiler's counter with the solver, and compare
fingerprints and geometry keys pairwise.

**Acceptance Scenarios**:

1. **Given** a catalog level, **When** the solver runs, **Then** the result is `solved` (never `trivial`,
   `unsolvable` or `undecided`) with a solution count of 1, a certificate, a contrast and moves in the band's range.
2. **Given** the 100 levels, **When** their fingerprints and geometry keys are compared, **Then** all are distinct.

---

### User Story 4 - An authored teaching sequence (Priority: P2)

Each band opens with 2 authored labyrinths written as fixed recipes by the curriculum author, which introduce that
band's ideas, each with a one-line teaching note. Generated labyrinths fill the rest and use only ideas already
taught.

**Why this priority**: teaching order matters for a premium game; generated levels alone would introduce ideas at
random.

**Independent Test**: check that the first 2 levels of each band are the authored ones with their idea tags, and that
no level uses an idea before the band that introduces it.

**Acceptance Scenarios**:

1. **Given** the catalog, **When** the first 2 levels of each band are read, **Then** they are the authored levels in
   their written order, each with its idea tag and note.
2. **Given** any level, **When** its ideas are listed, **Then** each was introduced at or before that level's band.

---

### User Story 5 - Refusals and reports (Priority: P2)

A curriculum author who writes a bad manifest or authored level gets a typed refusal naming the first bad value. A
band that cannot be filled within its attempt limit fails with a report of rejection counts by reason.

**Why this priority**: the compiler must fail closed.

**Independent Test**: feed at least 6 invalid inputs and one unfillable band and check each refusal's reason code and
the rejection counts.

**Acceptance Scenarios**:

1. **Given** a manifest whose band count is not 5, **When** compiled, **Then** it is refused with
   `r3-g20.curriculum`.
2. **Given** a band whose attempt limit is too small to fill it, **When** compiled, **Then** compilation fails with
   the band index and the rejection counts by reason; no partial catalog is returned.
3. **Given** an authored recipe whose hidden patterns have an escaping competitor that no sentinel or lock may
   separate (counterexample 2 as a recipe), **When** compiled, **Then** it is refused (`recipe(index:reason:
   "ambiguous")`) before its start is used.

---

### Edge Cases

- **A walk that returns to an escaping pattern set** (the hidden one): the level refuses its start (`startSolved`),
  counted as `invalidLevel` (model: 6 in the catalog compilation; the first in the catalog sequence is level index 32,
  attempt 42, a 4-step walk g0 s2, g0 s0, g0 s2, g0 s0).
- **A walk that toggles one slot twice** (the walk excludes only the state before the last toggle): fewer moves than
  steps; below the band's range it is `outOfBand` (counterexample 3).
- **A probe start that escapes:** a competitor in its own right (Q2 step 9); the catcher or the lock separates it, or
  the candidate is `ambiguous`.
- **A walk step with no toggle but the way back:** impossible (a free gate and a loop of at least 2 list at least 2
  toggles, one excluded); `walk` is a guard.
- **A sentinel placement that meets the hidden traveler:** never drawn (the placement filter); `clash` is a guard.
- **A draft with no placement left, a stuck bent route or a locked gate that never opens:** `blocked` (model: 476 in
  the catalog compilation, bands 2, 4 and 5).
- **Escaping pattern sets exist but none is reachable:** impossible (every pattern set is reachable, fact 3).
- **A competitor that no catcher separates and no gate may be locked** (bands 1 and 2: one sentinel and one free
  gate; counterexample 2): rejected as `ambiguous` (model: 1,869 in the catalog compilation, the main cost).
- **A candidate the solver cannot decide within the work budget:** rejected as `undecided`, never accepted (cannot
  occur in the catalog's shapes: at most 15 binary variables, so at most 2^16 − 1 = 65,535 search nodes against
  4,000,000; the model catalog's largest work is 61,567).
- **A candidate whose certificate would exceed 65,536 entries:** cannot occur (at most 2^15 = 32,768 entries tile the
  space of 15 variables; the model's largest is 30,784); `uncertified` stays a guarded reason.
- **A candidate whose moves plus slack exceed 40:** `overBudget` (cannot occur: at most 9 + 2).
- **A candidate equal to an earlier level (geometry key, or fingerprint of its "tl-key" level at budget 40; mirror,
  turn, transpose and sentinel order included):** rejected as `duplicate` (model: 1 in band 1); a key repeated across
  bands fails the compilation through `joinBands`.
- **A candidate that uses an idea its band has not introduced:** rejected as `untaught` (generated levels never meet
  it: each later idea needs a shape feature earlier bands lack, see "Ideas"; an authored recipe or a copy compiled in
  an earlier band does).
- **A candidate with no contrast:** cannot occur for a unique solved witness (fact 3).
- **A level marked `certifiedImpossible` that the solver solves** (counterexample 3, the committed
  `r03-g20-cx-after` data flagged, as R03-G20-02's `cx-flag`): its commit ends `impossible`, the witness does not
  replay, and it is rejected as `unverified`; the compiler never sets the flag.
- **A witness that needs more toggles than its level's budget** (the committed `r03-g20-tight`: budget 1, 1 toggle,
  but 2 escaping pattern sets): refused `ambiguous` as a candidate; a stored entry carrying a budget below its moves is
  refused by the decoder (D12).
- **A traveler on the exit during the hold** may be caught there: the hold is part of the run (idea `vigil`).
- **An authored level outside its band's move range or drawn shape:** allowed; authored levels are checked against
  the R03-G20-01 rules, moves 1 … 12 with their own slack, the idea gate and the seen set, never against the band
  shape.
- **An authored level that fails any check:** compilation is refused; authored levels are never skipped.
- **Seed 0 or the largest seed:** valid; seeds are full 64-bit values.
- **A stored catalog with another schema, entry count or digest:** refused (`schema(n)`, `resource`, `digest`; Q8);
  the app never loads a partial or tampered catalog.
- **Which reasons a test reaches.** Reached: `blocked` (seeded drafts of bands 2, 4 and 5), `ambiguous`
  (counterexample 2), `outOfBand` and `invalidLevel` (counterexample 3's walks), `unverified` (the flagged level),
  `targetFails` (`accept` with hidden patterns that do not escape), `untaught` (authored 7's copies in band 3),
  `duplicate` (the copies in band 4; the cross-band copy through `joinBands`; the band-1 duplicate of the
  compilation). Guards, each with its argument and asserted absent over the probe test's drafts and the catalog:
  `clash` (placement filter), `closed` (every sentinel, drawn or catcher, is kept only if it never meets the hidden
  traveler at ticks 0 … horizon, so the closed level has the draft's checked geometry and no tick-0 contact, and
  its all-closed start never escapes; research D3: 2,017 of 2,017; F5), `walk` (at least 2 toggles), the probe's
  `invalidLevel` other than an escaping probe
  start (the draft satisfies every rule of the initializer: corridors in the grid and disjoint, no tick-0 contact,
  horizon at most 120), the probe's `unsolvable` and `targetFails` (the hidden pattern set escapes), `trivial` (the
  start never escapes), `undecided`, `uncertified`, `overBudget`, `noContrast` (above).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2003-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order (proposal: the
  contract allows 96 or 100; 100 matches the archive's 10 worlds of 10 and gives every band 20 levels).
- **FR-R03G2003-002**: Compilation MUST be a pure, deterministic function of the manifest (id, seed, bands) and the
  authored levels, with no clock, no system random source and no file input.
- **FR-R03G2003-003**: Each band MUST state its shape: role patterns, loops, columns and rows, straight or bent route
  with its length range, sentinel count, most sentinels and most locked gates after the repair, amplitude range,
  hold range, walk range, move range, slack, attempts and allowed ideas, as in the band table and the rules of Q2,
  within the shape bounds of §Input schema; a manifest is checked in the order stated there before any level is built.
- **FR-R03G2003-004**: A generated level MUST be built from a hidden timeline: grid, route, gates and locked patterns
  drawn in order, the free gates' patterns that hold the traveler a full loop (fact 1), sentinels drawn among the
  placements that never meet the hidden traveler, the catcher-and-lock repair while another pattern set escapes, and a
  start walked from the hidden patterns through the shared `PuzzleWalk` (Q2).
- **FR-R03G2003-005**: Every catalog level MUST be accepted only through the shared `CurriculumAcceptance` with every
  check, after the R03-G20-02 solver returns `solved` within its work budget, with the hidden patterns as its target,
  moves in the band's range and at most the level's budget, a contrast, and a stored witness that
  `TimeLockLabyrinthReplay.verify` accepts (Q4). The compiler's exact timeline counter MAY pre-check a candidate (count,
  competitor, Hamming distance) before the solve only where it equals the solver (Q10; FR-R03G2003-006).
- **FR-R03G2003-006**: Every catalog level MUST have exactly one escaping pattern set in the whole space, proven by
  the solver's refutation certificate, which `TimeLockLabyrinthReplay.verifyCertificate` re-checks to a count of 1.
  The independent plain count (`LabyrinthSolverFixtures.plainCount`, every pattern set judged by the plain
  `LabyrinthFixtures.plainJudge`) MUST be 1 at the stored target; the plain breadth-first depth
  (`TimeLockLabyrinthSolverTests.plainNearestDepth`) MUST equal the move count (reachability); `PuzzleValidator.certify`
  with the `.goal` promise and depth = moves MUST agree (verdict `.valid`, one solved state, shortest = moves) with
  `FairnessBudget(minLength: 1, maxLength: moves, maxBranching: 48, nodeBudget: FairnessBudget.maxNodes)` (48 = 6 · 8,
  the most toggles a level lists; 1,000,000 nodes against the model's at most 29,402 explored states). Both plain
  helpers are documented for at most 4,096 pattern sets (TimeLockLabyrinthSolverTests.swift:214-217, :421-423) but have
  no limit; band 5's levels of up to 2^15 = 32,768 pattern sets (9 in the model catalog) are run in full, a band case
  nearing 30 s split by slot ranges, never trimmed. The compiler's counter MUST equal the solver (count and the first
  other solution) on every catalog level and on the probe test's drafts sampled as the plan sizes them.
- **FR-R03G2003-007**: No two catalog levels MAY share a geometry key or the fingerprint of their level rebuilt with
  id "tl-key" and budget 40 (Q5).
- **FR-R03G2003-008**: The first 2 levels of each band (10 in all) MUST be authored teaching levels, each with an idea
  tag and a note of at most 80 characters. No level MAY use an idea before the band that introduces it; idea use is
  defined below.
- **FR-R03G2003-009**: Each band MUST bound its attempts (at most 10,000 per level). A band that cannot be filled MUST
  fail with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G2003-010**: The catalog MUST have a digest over its catalog id and one line per level (fingerprint, move
  count, target line), pinned in tests by the RECORD rule (Q9). The catalog is stored as a JSON resource (schema 1)
  through the shared `CurriculumDocument` that host tests recompile byte for byte (each band, and one generated slot
  per band through `CurriculumBandFiller.fillOne` from the stored earlier slots); the app loads only a resource whose
  schema, entries and digest check (resource `TimeLockLabyrinthCurriculum.json`, the fields of Q8, the decode order and
  refusals of "Stored catalog refusals").
- **FR-R03G2003-011**: Each level MUST carry a variety record from R03-F07's `LevelVarietyPlanner` and its archived
  world and tier, so the scene can vary its look without changing the rules.
- **FR-R03G2003-012**: Invalid manifests and authored levels MUST be refused with a typed error
  (`LabyrinthCurriculumError`, `r3-g20.curriculum`) naming the first bad value, through the shared
  `CurriculumManifestCheck`. Band assembly MUST use the shared `CurriculumBandAssembly` (`joinBands`) and
  `CurriculumBandFiller` (`fill`, `fillOne`), the repair the shared `CurriculumRepair` with
  `CurriculumDraw.competitor`, the start the shared `PuzzleWalk.walk` and `PuzzleReplay.replayed`, the idea gate the
  shared `CurriculumIdeas.isTaught`, the key the shared `CanonicalJSON.leastFingerprint` over the grid symmetries of
  `CellGrid`, the text helpers the shared `CurriculumText` and the envelope the shared `CurriculumDocument` with
  `decodeCatalog`. The two helpers of Q7 (L1, L2) MUST be additive VisualCoreMath lifts with `///` docs, API
  baseline lines, tests in `VisualCoreMathTests` and the seven-step reference regression in two chunks (Q12). The
  R03-G20-01 and R03-G20-02 code keeps its behaviour and every pin; new game code goes into new files of
  `TimeLockLabyrinthCore`.

### Band shapes (the `probe-full` check may only narrow them)

Every level keeps the ranges of R03-G20-01. Moves are the witness's toggle count; budget = moves + slack, at most 40.
Patterns: one letter per gate in route order, `f` free, `l` locked. "Route" is the straight row (its length the
columns) or the bent length range. "S" is the drawn sentinel count and "Most S" the largest after catcher repairs;
"Most L" the largest locked count after lock repairs. "Entries" is free gates · loop (the solver's binary variables).

| Band | Name | Patterns | Loops | Columns × rows | Route | S | Most S | A | Hold | Walk | Moves | Slack | Most L | Entries | Allowed |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | first-gate | f | 2, 3 | 4–7 × 3–4 | straight | 1 | 1 | 1–2 | 0–1 | 1–2 | 1–2 | 4 | 0 | 2–3 | wait, open |
| 2 | locked-door | fl, lf | 3 | 5–8 × 3–5 | straight | 1 | 1 | 1–2 | 0–2 | 2–4 | 2–3 | 4 | 1 | 3 | + lock, vigil |
| 3 | two-gates | ff | 2, 3 | 6–9 × 3–5 | straight | 1 | 2 | 1–2 | 0–2 | 3–5 | 3–4 | 3 | 0 | 4–6 | + relay, crossfire |
| 4 | winding-hall | ff, fff, ffl, flf, lff | 3, 4 | 5–7 × 4–6 | 8–14 | 1–2 | 2 | 1–3 | 0–2 | 4–7 | 4–7 | 3 | 1 | 3–12 | + bend, reach |
| 5 | full-labyrinth | fff, fffl, fflf, flff, lfff | 4, 5 | 6–8 × 5–7 | 10–16 | 1–2 | 3 | 1–3 | 1–3 | 6–9 | 6–9 | 2 | 1 | 8–15 | + trio, cycle |

Attempts: 2,000 per level in every band of the standard manifest (within the bound 1 … 10,000; the lead may change
them after the `probe-full` check, never the ranges above). Margin: the worst generated slot needs 19, 78, 36, 138 and
211 attempts in bands 1 … 5 of the standard manifest; with the probe's acceptance of 1.8 % in band 5 a slot exhausts
2,000 attempts with probability about (1 − 0.018)^2,000 ≈ 10^−16, below 10^−36 in bands 1 and 3. Bands 1 … 3 keep a
straight route, so a perpendicular sentinel crosses it once; bands 4 and 5 wind, so one corridor may cross it twice.

Grounding (probe on the exact model, `probe.py` and `report.py`, 1,000 attempts per band from
`SeededRandom(derive(0x2003 ^ band, k))`, no seen set; implement's `probe-full` check repeats it on the Swift compiler
under `VC_PROBE_FULL=1`):

| Band | Accepted | Rejections | Moves (count) | Repair rounds | Attempts to 20 |
|---|---|---|---|---|---|
| 1 | 143 | ambiguous 857 | 1: 65, 2: 78 | 0: 143 | 87 |
| 2 | 38 | ambiguous 823, blocked 122, invalidLevel 9, outOfBand 8 | 2: 29, 3: 9 | 0: 38 | 467 |
| 3 | 93 | ambiguous 816, outOfBand 84, invalidLevel 7 | 3: 80, 4: 13 | 0: 5, 1: 88 | 207 |
| 4 | 36 | ambiguous 661, blocked 202, outOfBand 96, invalidLevel 5 | 4: 26, 5: 6, 6: 4 | 0: 12, 1: 20, 2: 4 | 652 |
| 5 | 18 | ambiguous 715, blocked 214, outOfBand 52, invalidLevel 1 | 6: 10, 7: 7, 8: 1 | 0: 1, 1: 8, 2: 8, 3: 1 | 1,031 |

The construction's own rejections (`ambiguous` where no catcher or lock separates a competitor, `blocked`,
`outOfBand` from a walk that folds back, `invalidLevel` from a walk back to the hidden patterns) are the cost;
`clash`, `walk`, `untaught`, `targetFails`, `trivial`, `unsolvable`, `undecided`, `uncertified`, `overBudget`,
`noContrast` and `unverified` never occurred. The 5,000 attempts took about 6 s on the model. Contrasts are always the
target's first listed toggle. Bands 1 and 2 never repair (one sentinel, one free gate).

A full model compilation (`catalog.py`, mirroring `CurriculumBandFiller` and `CurriculumBandAssembly`: per band the 2
authored recipes first, then generated positions 2 … 19 with level seed `derive(S, 20 · band + position)` and attempt
seeds `derive(levelSeed, k)`, a per-band seen set) filled every band in 111, 488, 163, 599 and 1,220 attempts;
rejections ambiguous 1,869, blocked 476, outOfBand 139, invalidLevel 6, duplicate 1; 100 distinct keys and 100
distinct fingerprints; generated medians 1.5, 2, 3, 4 and 7; at most 3 repair rounds (catchers 64, locks 11); solver
work at most 15, 15, 113, 481 and 61,567 (sums 148, 300, 484, 3,050 and 351,964) and certificates at most 8, 8, 57,
241 and 30,784 per band; 41 levels with one free gate, 43 with two, 16 with three; 44 with one sentinel, 40 with two,
16 with three; 50 with a locked gate. Every entry was re-checked independently (`certify.py` with the copied `g2002`
solver model: the level rules, `solved` with solution count 1 and a certificate re-checked to 1, target = hidden,
toggles = moves, contrast the first listed toggle, breadth-first depth = moves with at most 8, 8, 62, 244 and 29,402
explored states per band, witness within the budget; 100 of 100). Idea use over the 100 levels: wait 98, open 86,
relay 59, crossfire 56, lock 50, vigil 45, bend 40, trio 16, cycle 13, reach 10. The model compiled the catalog in
about 8 s (band 5 about 7 s) and re-checked it in about 14 s.

### Ideas

Two authored levels open each band: band 1 `wait`, `open`; band 2 `lock`, `vigil`; band 3 `relay`, `crossfire`; band
4 `bend`, `reach`; band 5 `trio`, `cycle`. Idea use: `wait` by a witness toggle that closes a slot; `open` by one
that opens a slot; `lock` by a locked gate; `vigil` by a hold of 2 or more; `relay` by 2 or more free gates;
`crossfire` by 2 or more sentinels; `bend` by a route that spans 2 or more rows and 2 or more columns; `reach` by an
amplitude of 3 or more; `trio` by 3 sentinels; `cycle` by a loop of 5 or more. An idea is introduced at the first
level of the band whose authored levels carry its tag. No band's shape can produce a later band's idea: band 1 has one
free gate, no lock, one sentinel and a hold of at most 1; band 2 one free gate and one sentinel; bands 1 … 3 a
straight route and amplitudes at most 2; only band 5 has a third sentinel or a loop of 5. `untaught` therefore arises
only for an authored recipe or a copy compiled in an earlier band. `reach` is the rarest idea (10 levels);
introduction before use is required, recurrence is not.

### Input schema (proposal)

- **Manifest:** `id` (lowercase slug, "time-lock-labyrinth"), `seed` (UInt64; the standard manifest uses
  0x0000ab1b4f9f3fee), `bands` (5 entries), `authored` (10 recipes).
- **Band:** `name` (1 … 32 characters), `count` (20), `authored` (2), `attempts` (1 … 10,000), `patterns` (non-empty,
  each 1 … 6 letters of f and l with at least one f), `loops` (non-empty, each 2 … 8), `columns` and `rows` within
  2 … 12, `bent` (a flag) with `route` (a range within 2 … 32, its upper bound at most columns · rows, bent bands
  only), `sentinels` within 1 … 3, `mostSentinels` (sentinels.upperBound … 3), `amplitudes` within 1 … 4, `hold`
  within 0 … 6, `walk` (a range within 1 … 40), `moves` (a range within 1 … 12, its upper bound at most
  walk.upperBound), `slack` (0 … 10), `mostLocked` within 0 … 5, allowed ideas; the values are the table above.
  Shape bounds keep every draft inside the R03-G20-01 ranges (a pattern of at most route length − 1 gates, a loop of at
  most 8, at most 6 · 8 = 48 entries); the horizon is checked per draft (`blocked` above 120).
- **Manifest checks, in order** (each reason reachable): the id a lowercase slug of 1 … 64 (`manifest("id")`);
  5 shapes and 10 recipes (`manifest("shapes")`, `manifest("authored")`); per shape in band order the first field
  outside the bounds above (`shape(band:reason:)`: `name`, `patterns`, `loops`, `columns`, `rows`, `route`,
  `sentinels`, `mostSentinels`, `amplitudes`, `hold`, `walk`, `moves`, `slack`, `mostLocked`, `attempts`); per recipe
  (`recipe(index:reason:)`): a start equal to the hidden patterns ("start"), the level at the start (id "tl-key",
  budget 40; the level's own reason code), the hidden patterns a board of that level (`isBoard`) that `physicalJudge`
  lets escape (one reason, "target"), "slack", "idea", then "note". The probe is not a manifest check: it runs in the
  compiler's authored check (`recipe(index:reason: "ambiguous")`; US5 scenario 3).
- **Authored level:** a fixed recipe (grid, route, gates with their locked patterns, loop, sentinels, hold, start,
  slack), an `idea` tag and a `note`; its hidden patterns are derived (fact 1), never stored in the recipe.
- **Catalog entry** (Q8): `attempt`, `authored`, `band`, `contrast` ({move, reason}), `idea` and `note` (authored
  levels), `index`, `level` (canonical JSON object), `moveCount`, `moves` (rows ["g<k>", slot]), `palette`, `repairs`,
  `slot`, `solutionCount`, `target` ({"gates"}), `tier`, `variety`, `work`, `world`; no certificate is stored.

### Stored catalog refusals

Every refusal is a `LabyrinthCurriculumError` with reason code `r3-g20.curriculum`; the case is `resource` unless
named, and the first failing check decides. The order is R03-G19-03's (`PendulumTimeglassCurriculum.decode`) with six
Time-Lock Labyrinth checks P1 … P6. Each refusal has at least one tamper of a copy of the stored catalog (30 in all),
its digest recomputed except for D17; the decoder tests apply each and expect the stated case. The tampers name model
entries: tl-001 (one free gate, loop 3, target "010", start "111", rows ["g0", 0], ["g0", 2], budget 6, contrast g0
s0 `caught:4:0`) and tl-021, the first stored entry with a locked gate and a move row (authored 3, g1 locked, rows
["g0", 0], ["g0", 2]); the test finds the latter from the resource (lesson above).

Document (`decodeCatalog`):

- **D1** unreadable bytes or a missing schema (tamper: the file cut in half);
- **D2** a schema other than 1 → `schema(n)` (tamper: `"schema": 2`);
- **D3** a missing or mistyped field of the document or of an entry (tamper: tl-001's `moveCount` as the string
  "2"); **P6:** a missing `contrast` (tamper: tl-001 without `contrast`);
- **D4** a seed text that is not 16 lowercase hex digits (tamper: the seed in upper case).

Per entry, in stored order:

- **D5** a level that `TimeLockLabyrinthLevel.decode` refuses after the stored object is re-encoded with
  `CanonicalJSON` (tampers: tl-001's columns 13; an extra key in tl-001's level object, "noncanonical"), or a level id
  other than `CurriculumText.levelID(prefix: "tl", index:)` of the entry's index (tamper: tl-001's id "tl-002");
- **D6** an unknown idea (tamper: tl-001's idea "swing");
- **D7** a move row that names no gate (`TimeLockLabyrinthRun.gate(_:id:)`) or a slot outside 0 ..< loop (tampers:
  ["g1", 0] and ["g0", 3] in tl-001); **P1:** a row of a locked gate (tamper: tl-021's ["g0", 0] as ["g1", 0]);
- **D8** a move count other than the rows' count (tamper: tl-001's `moveCount` 3); a target that is not a board
  (`TimeLockLabyrinthPuzzle.isBoard`; tamper: tl-001's target with four slots); **P2:** a target that
  `physicalJudge` does not let escape (tamper: tl-001's target "111", its start, `caught:4:0`);
- **D9** **P3:** move rows that are not exactly the slots where the start and the target differ, in
  `TimeLockLabyrinthRun.moves` order (tamper: tl-001's two rows swapped);
- **D10** a contrast whose row fails D7, whose toggled target escapes, or whose reason is not the `canonicalText` of
  `physicalJudge` after the toggle (tamper: tl-001's contrast reason "escaped:5"); **P4:** a contrast that is not the
  target's first listed toggle (tamper: tl-001's contrast row ["g0", 1] with its true reason `stranded`);
- **D11** a slot outside 0 ..< 20, a negative attempt or a negative repair count (tamper: tl-001's slot 20); **P5:** a
  repair count above the compiler's `maxRepairs` 8 (tamper: tl-001's `repairs` 9); a solution count other than 1
  (tamper: tl-001's `solutionCount` 2);
- **D12** a witness that `TimeLockLabyrinthReplay.verify` refuses: a budget below the moves (tamper: tl-001's budget
  1) or the `certifiedImpossible` flag (tamper: tl-001 flagged);
- **D13** a world other than index / 10 + 1 or a tier other than the world (tamper: tl-001's world 2).

Catalog (`checkPositions`), then the digest:

- **D14** an entry count other than 100 (tamper: tl-100 removed);
- **D15** an entry whose index is not its position or whose band (0-based) is not index / 20 (tampers: tl-001 and
  tl-002 exchanged in the list; tl-001's band 1);
- **D16** an entry whose `authored` is not (index mod 20 < 2), or whose idea and note are not present exactly when
  authored (tampers: tl-003 marked authored; tl-001 without its note);
- **D17** a stored digest that differs from the recomputed one → `digest` (tamper: one hex digit of the stored digest
  changed, nothing recomputed).

Cost per entry: one level decode, one judgement of the target, one of the contrast and one replay; no solve. Not
re-derived at load: `palette`, `variety`, `work`, `attempt` and `repairs` beyond the ranges above, and the uniqueness
proof; the host tests' byte equality with a fresh compile covers them (FR-R03G2003-010).

Impossible states, each refused or never produced:

- a catalog with fewer or more than 100 levels;
- a level whose witness does not verify, or whose toggles exceed its budget;
- a level with more than one escaping pattern set, or whose uniqueness has no certificate;
- a free gate with a slot the hidden traveler never reads (fact 1);
- a level whose hidden patterns cannot be reached from its start;
- a level whose hidden traveler meets a sentinel or misses the exit by the horizon;
- a level whose start already escapes or puts the traveler on a sentinel at tick 0;
- two levels with the same "tl-key" fingerprint or geometry key (mirror, turn, transpose and sentinel order included);
- a level that uses an idea before its introduction;
- a level marked `certifiedImpossible`.

### Nonfunctional guardrails

- Pure logic, deterministic, `Sendable` values; integers only (the one `Double` field is the variety record of the
  shared `LevelVarietyPlanner`, kept out of the digest, Q9); no clock or system random source. No draw, candidate
  order, rejection count, stored byte or digest depends on `Dictionary` or `Set` iteration order or the process's
  hash seed: sets (`Set<LabyrinthIdea>`, seen keys and fingerprints) serve membership only, every listed order is a
  sorted, route or `moves` order, and `rejections` and `variety` are written by `CanonicalJSON` with sorted keys.
  Evidence: two host processes (`host-core`, `host-core-r2`) and both simulators print one digest (corrected at
  checklist, F11).
- Each test case runs under 30 s on the host (measured, not asserted on CI); solver work is counted, never timed.
- **Compile cost.** Per attempt the model makes at most 9 probe counts (8 repair rounds) over at most 125 timelines,
  at most 3 placement scans of at most 2 · 3 · 144 · 12 candidates, one walk and, after the pre-check, one solve of at
  most 65,535 nodes; a key costs at most 8 images. The whole catalog takes 2,581 attempts and about 8 s on the model
  (band 5 about 7 s). No Swift factor for this algorithm is measured yet: R03-G19-03's Swift compile took 16 times its
  model (a solver against a fast model), and Swift running the same counter may be faster than the model. The
  implement run measures every band (`probe`, `probe-full`, `resource-write`) and splits a case that nears 30 s: a
  band recompile into slot ranges through `compileSlot`, a `probe-full` band into attempt ranges of 250 (same seeds,
  counts summed). Only `writeCurriculum` compiles the whole catalog in one case; it runs only under
  `VC_WRITE_CURRICULUM=1` (never in CI or `host-core`, where it returns at once), bounded by the run's `timeout
  540`, and is the one case exempt from the 30 s rule (corrected at checklist, F9).
- **Proof cost.** The whole-catalog proof (solve, certificate re-check, plain count over at most 32,768 pattern sets,
  plain depth over the same, `certify` over at most 29,402 states) is dominated by band 5. Measured at plan in Swift
  (research D5; scratch copy, host, serial): band 5's solves 6.7 s, certificate re-checks 6.8 s, plain counts
  12.2 s, plain depths 17.9 s and `certify` 8.2 s; one n = 15 level 3.6 … 6.0 s for all five. Band 5's proof is
  therefore split by slot ranges from the start (five ranges of four slots; worst about 13 s for the oracles and
  8 s for the proof); bands 1 … 4 have n ≤ 12 (about 0.5 s per level for all five), so at most about 10 s per band.
  The specify estimate (351,964 nodes at R03-G20-02's 176 µs per timeline run, about 31 s) is superseded
  (corrected at checklist, F10).
- The stored resource is decoded once and stays under 1 MB (estimate under 100 KB: the model's 100 canonical levels take
  34,348 bytes; Pendulum Timeglass's whole resource is 65,804 bytes; the generated byte count is recorded
  in the plan's Tuning).
- **Memory (by arithmetic, model sizes).** The largest working sets are one band-5 level's proof: a certificate of
  at most 32,768 entries (limit 65,536), the plain depth map of at most 32,768 pattern sets of at most 4 gates × 5
  slots, and `certify`'s at most 29,402 explored states (node budget 1,000,000); at about 1 KB per entry at most
  (a pattern set is at most 20 small integers) that is under 100 MB per test case, one level at a time. A compile
  attempt holds at most 125 timelines and 2 · 3 · 144 · 12 = 10,368 placement candidates; the catalog holds 100
  entries. No memory figure is asserted; device memory belongs to the device campaign (corrected at checklist,
  F12).
- **CI time:** the tests stay in `round03-host-tests` group c (`ci.yml:316`; latest local mirror 374.9 s,
  `R03-G18-04.ci-mirror-c`, 2026-12-26; corrected at analyze, A8); each new suite at most 60 s in the mirror log (a
  longer one is split or its
  probe trimmed, never its catalog proofs), each test case under 30 s, and the group-c mirror at most 459 s, else
  `TimeLockLabyrinth` moves to another group with a dated `ci.yml` comment and the new group's mirror recorded.
- **No ads, privacy, licensing, paid content.** No advertising, analytics or identifiers; the app reads only the
  bundled resource and stores or sends nothing. Every level is generated by this code from a fixed seed or written as
  a recipe found and checked on the lead's model; no external, copied or purchased puzzle content. R03-G20 is premium
  through the shared purchase controller; this feature adds no purchase path or gate.

### Key Entities

- **Curriculum manifest:** id, seed, bands, authored recipes.
- **Band shape:** role patterns, loops, grid ranges, route kind and length, sentinel count, most sentinels, amplitude
  range, hold range, walk range, move range, slack, most locked, attempts, allowed ideas.
- **Authored level:** recipe, idea tag, note.
- **Catalog:** id, seed, entries, rejection totals, digest; stored as schema 1 (Q8).
- **Catalog entry:** index, band, world, tier, level, target, moves, move count, solution count, work, contrast, repair
  rounds, slot, attempt, idea and note, palette, variety.
- **Curriculum error:** `LabyrinthCurriculumError` (`manifest`, `shape`, `recipe`, `exhausted`, `schema`, `digest`,
  `resource`), reason code `r3-g20.curriculum`.
- **Hidden timeline** (internal): the free gates' full-loop patterns with the locked ones; the probe start is it after
  its first listed toggle, the start it after the walk.

## Success Criteria *(mandatory)*

- **SC-R03G2003-001**: The catalog holds 100 levels, 20 per band, and 100 % of witnesses verify within their level's
  budget.
- **SC-R03G2003-002**: 100 % of levels have exactly one escaping pattern set, each proven by a certificate re-checked
  to a count of 1; on 100 of 100 levels an exhaustive count over every pattern set finds exactly that one, an
  independent breadth-first search from the start reaches it in exactly the stated number of toggles, the hidden
  traveler of the drafted level still escapes after every repair, and the compiler's own count agrees with the solver
  on every level it is compared on (model: 100 of 100, at most 32,768 pattern sets and 29,402 explored states).
- **SC-R03G2003-003**: No two of the 100 levels are the same labyrinth, even mirrored, turned, transposed or with
  their sentinels listed in another order (0 shared keys, 0 shared fingerprints); a mirrored, a transposed and a
  relisted copy of authored 7 are each refused as a repeat in its own band 4 and as teaching an idea too early in band
  3 (model: three new fingerprints, one key, one solution each).
- **SC-R03G2003-004**: Every platform the catalog runs on (the host and both supported iOS runtimes) loads the same
  catalog: its digest matches the pinned value on 3 of 3, and compiling twice gives identical bytes.
- **SC-R03G2003-005**: The first 2 levels of each band are its authored levels in order; 0 levels use an idea before
  its introduction.
- **SC-R03G2003-006**: Within each band the generated levels' move counts never decrease, and the median move count
  of each band's 18 generated levels rises strictly from band 1 to band 5 (model: 1.5, 2, 3, 4, 7).
- **SC-R03G2003-007**: Every bad input fails closed: at least 6 invalid manifests or authored recipes are refused
  with a report naming the first bad value, 1 band that cannot be filled fails with its index and rejection counts
  and yields no partial catalog, the 3 counterexamples below are each caught as stated, and 30 of 30 tampered copies
  of the stored catalog (at least one per refusal of "Stored catalog refusals", the six Time-Lock Labyrinth checks
  among them) are refused, so the app never loads one.
- **SC-R03G2003-008**: Adding the curriculum changes no earlier behaviour: 100 % of the rule, solver and replay
  results pinned by R03-G20-01/02 and of the shared VisualCore declarations are unchanged (the accepted lifts add
  lines only), the reference images match on 7 of 7 steps when VisualCore changes, and the curriculum's checks pass on
  every platform it runs on and run on every change within the CI time budget (or the game moves to another CI group
  by the procedure above).

Evidence oracles (named here so the criteria stay outcomes): SC-R03G2003-002 by
`TimeLockLabyrinthReplay.verifyCertificate`, `LabyrinthSolverFixtures.plainCount`,
`TimeLockLabyrinthSolverTests.plainNearestDepth`, `PuzzleValidator.certify` with the `.goal` promise and depth = moves
(FR-R03G2003-006), `physicalJudge` of the hidden patterns after the repair, `TimeLockLabyrinthReplay.verify` of the
witness and the counter against the solver; SC-R03G2003-003 by the geometry key (`CanonicalJSON.leastFingerprint` over
the symmetry images), the "tl-key" fingerprint and the reasons `duplicate` (band 4) and `untaught` (band 3);
SC-R03G2003-004 by the host run and the simulator runs on iOS 27.2 and iOS 26.5 (exit gates); SC-R03G2003-007 by
`LabyrinthCurriculumError` with reason code `r3-g20.curriculum` and the 30 decoder tampers of D1 … D17 (P1 … P6 among
them); SC-R03G2003-008 by `check_public_api.py` (VisualCore baseline unchanged but for the accepted lifts), the
R03-G20-01/02 pins through `LabyrinthFixtures.checkPin`, the seven-step ProjectM reference regression in two chunks
(only when VisualCore changes), the host and simulator test runs, the CI job `round03-host-tests` group c and its local
mirror at most 459 s (else the group move).

### Model predictions (for the tests; the Swift values are the evidence)

All from `out.txt` (prediction digest a2d5719905c2c37b8bd3da907197defbb0880e2ead974f0cfe292baf87297995).

- Authored recipes 1 … 10: the moves, budgets, witnesses, contrasts, work and certificate entries of the table above;
  solution count 1.
- Authored "tl-key" fingerprints at budget 40 (the model's canonical encoding gives the pinned Swift fingerprints of
  all 10 committed R03-G20-01 fixtures, so the tests may compare): authored 1 fc2401ab1773a2521e6a…, authored 7
  c480f32bbc53a67a297d…; the stored tl-001 fingerprint 0422f38c7a902058e8b4….
- Generated levels: every digest line and the digest itself (Q9), pinned by the RECORD rule; moves per level in index
  order: band 1 2, 2, 1 × 9, 2 × 9; band 2 2 × 15, 3 × 5; band 3 3 × 18, 4 × 2; band 4 4 × 14, 5 × 6; band 5 6 × 8,
  7 × 8, 8 × 2, 9 × 2. Solver work per band at most 15, 15, 113, 481, 61,567.
- First drafts (pinned by the compiler tests as model values): attempt 0 of position 2 in each band, from
  `SeededRandom(derive(derive(S, 20 · band + 2), 0))`, band 0-based; draws counted as `next()` calls (every `int` call
  took one `next()` in these drafts).

| Band | Level seed | Grid, loop | Route | Gates | Sentinels | Hidden | Draft draws | Verdict | Attempt draws |
|---|---|---|---|---|---|---|---|---|---|
| 1 | 1e507e2b6a451e6b | 4×3, 2 | 8 … 11 | 3 | (7,1,1,−1,+1) | 01 | 9 | ambiguous | 9 |
| 2 | 482ebb561ccbb7d1 | 5×3, 3 | 5 … 9 | 1L, 4 | (7,1,1,+1,−1) | 100\|001 | 13 | ambiguous | 13 |
| 3 | c93531251544b1b7 | 7×5, 2 | 14 … 20 | 1, 4 | (18,1,2,+1,−1) | 01\|01 | 10 | accepted (3 moves, 1 catcher) | 16 |
| 4 | f7009770ded8d83f | 5×5, 4 | 9,8,3,2,7,6,11,12,17 | 4L, 5, 7 | (17,0,2,+2,−1); (2,0,2,+2,−1) | 1100\|1000\|0100 | 25 | ambiguous | 25 |
| 5 | b44e9276df18254e | 7×6, 4 | 23,30,31,24,17,10,11,4,3,2,9,8,1 | 3, 7, 8L, 12 | (10,1,1,−1,+1); (25,0,2,−1,−1) | 0100\|1000\|1101\|1000 | 30 | ambiguous (1 catcher) | 30 |

- CI probe (plan §Probe lines): the first 4 generated slots (positions 2 … 5) of each band through `compileSlot`,
  the seen set being the band's stored slots before each, band 5 in two cases of 2 slots; each slot equals its
  stored entry. The model's "until 20 accepted" counts from `derive(0x2003 ^ band, k)` (87, 467, 207, 652 and
  1,031 attempts) stay model grounding, not a Swift expectation (corrected at checklist, F8).
- Counterexamples: the values of the section below.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the catalog is a pure function of the manifest and authored levels; its digest is pinned on 3
  platforms. Each level's witness replays through `TimeLockLabyrinthReplay`.
- **Invalid input:** a bad manifest or authored level is refused with a typed error before any generation.
- **UI behaviour:** none in this feature, so UX clarity, accessibility and GLSL3 portability do not arise here (no
  view, no shader): this gate adds or changes no shader, GLSL, scene, view or accessibility element, and these checks
  are out of scope here, not waived. R03-G20-04 and R03-G20-05 render levels and own the GLSL checks; later features
  show the catalog, teaching notes and progress and own their UX and accessibility checks.
- **Limits:** 100 levels; at most 10,000 attempts per level; solver work budget 4,000,000 per solve; certificates at
  most 65,536 entries (at most 32,768 in the standard shapes; search nodes at most 65,535); at most 8 repair rounds;
  at most 8 key images; levels within the ranges of R03-G20-01 (grid 2 … 12, route 2 … 32, 1 … 6 gates, loop 2 … 8,
  1 … 3 sentinels, amplitudes 1 … 4, hold 0 … 6, horizon 1 … 120, budget 1 … 40); the model catalog uses sides up to
  9, routes up to 16 cells, loops up to 5, amplitudes up to 3, horizons up to 30 and budgets up to 11.

## Counterexamples (real cases the compiler must catch)

Each was reproduced on the exact model of the committed rules (2026-12-26; `report.py`); the compiler tests reproduce
them with the Swift counter and solver. Counterexample 1 and the flag case use committed R03-G20-01/02 test levels;
2 and 3 are seeded drafts of the catalog sequence (proposal).

1. **An unread slot is a second solution.** The committed `r03-g20-solo` (one gate, loop 3) has 3 escaping pattern
   sets from 2 timelines: waiting 2 ticks (patterns "100", every slot read) and waiting 1 tick ("001", slot 0 unread,
   so "101" escapes too). As an authored recipe with either target it is refused `recipe(index:reason:
   "ambiguous")`; this is why the hidden patterns hold the traveler a full loop (fact 1).
2. **A competitor no sentinel or lock may separate.** The first draft of band 1 in the catalog sequence (index 2,
   attempt 0): grid 4×3, loop 2, route 8 … 11, one free gate at route index 3, sentinel (7, 1, 1, −1, +1), hold 0,
   horizon 4, hidden "01" (`escaped:4`). The competitor "11" (no wait) escapes at tick 3: the sentinel's only crossing
   is never on the traveler's cell at the earlier ticks. Band 1 allows no second sentinel and no lock, so the draft is
   `ambiguous` (as an authored recipe `recipe(index:reason: "ambiguous")`, US5 scenario 3).
3. **A walk that folds back, a walk back home, a dishonest flag.** Index 22 (band 2), attempt 30: grid 5×3, loop 3,
   route 5 … 9, gates 1 (free) and 2L, sentinel (8, 1, 1, 0, −1), hidden "001|001"; the 3-step walk g0 s2, g0 s0,
   g0 s2 leaves the start "101|001" 1 toggle from the target (g0 s0), `outOfBand` against band 2's moves 2 … 3 (not
   `walk`, not a move-count mismatch). Index 32 (band 2), attempt 42: grid 6×4, loop 3, gates 2 (free) and 4L, hidden
   "100|001"; the 4-step walk g0 s2, g0 s0, g0 s2, g0 s0 comes back to the hidden patterns, whose level is refused
   `startSolved` (`invalidLevel`). The committed `r03-g20-cx-after` data flagged `certifiedImpossible` (R03-G20-02's
   `cx-flag`) is solved in 1 toggle (solution count 1, `contradictsFlag` true) and refused as `unverified` (the commit
   ends `impossible`); unflagged at budget 40 it is `outOfBand` against band 2's moves 2 … 3. The compiler never sets
   the flag and always stores budget = moves + slack.

## Rejection as a duplicate

The feature is rejected if `TimeLockLabyrinthCore` already holds a level catalog or compiler. It does not: `Core/`
holds Level, Play, Puzzle, Replay, Run and Solver only, and `Package.swift` declares no resources for
`TimeLockLabyrinthCore` (Packages/ExperiencesRound03/Package.swift:160-163; checked 2026-12-26 at HEAD 6c6bad176;
none of the proposed type names occurs under `Packages/` or `Apps/`). It is also rejected if it would add a second
judgement, a second acceptance verdict, a second walk, a second catalog format beside R03-F07's records, or copy any of
the shared band assembly, filler, repair, manifest check, competitor pick, idea gate, key, curriculum text and envelope
instead of calling them. The timeline counter (Q10) is not a second solver: it judges each timeline with the
committed `TimeLockLabyrinthRun.physicalJudge`, never decides acceptance (the R03-G20-02 solver's witness does), and
the tests require it equal to the solver (FR-R03G2003-006).

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- Evidence through `migration_ledger.py run-check` (names proposed; argvs fixed at tasks): `probe` (CI mode),
  `probe-full` (`VC_PROBE_FULL=1`), `resource-write` (`VC_WRITE_CURRICULUM=1`, prints the digest and its comparison
  with the model), `host-core` and `host-core-r2` (two host runs agreeing on the digest under RECORD), `pin` (the
  digest pinned), `host-core-r3` (green with the pin), `core-27` and `core-26` (TimeLockLabyrinthCoreTests on the
  iOS 27.2 and 26.5 simulators, chosen by runtime: `sim-27.2`, `sim-26.5`), `documented-decls`, `documented-api`,
  `type-check-scan`, `api-baseline` (VisualCore unchanged but for accepted lifts; the lift itself through `host-vc`,
  `documented-api-vc`, `type-check-scan-vc`, `api-lift`, `host-vc-math`), `pin-set`, `reference-1` and `reference-2`
  (the seven-step ProjectM reference regression in two chunks, only when a lift lands), `ci-mirror-c` (`timeout
  540`; at most 459 s, else the group move of §Nonfunctional guardrails), `ci-read` (a hosted CI run of the resource
  commit), `script-tests-a`, `-b`, `-c`, `docs`, `catalog`. The plan's run-check table adds rows (`baseline`,
  `build`, `documented-decls-before`, `round03-curricula`, `autocreator`) and drops none (corrected at checklist,
  F10).
- The gate is sealed and recorded; README.md and `docs/automatedtesting.md` are updated with the record.
- Evidence types: exact command exit, independent replay proof (certificate re-check, the plain count, the plain
  breadth-first depth and `certify` on all 100 levels, witness replay, counter against solver), source hash (the
  commit each check ran on, the pinned catalog digest) and simulator xcresult (iOS 27.2, 26.5). The final render
  screenshot belongs to R03-G20-04/05 and signed device samples to the device campaign after ImplementationLock-100; no
  figure here is a device measurement, and no box is ticked on a Markdown checkbox alone.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/TimeLockLabyrinth/Core/TimeLockLabyrinthCompiler.swift`: band shapes, the seeded
  draft with its hidden timeline and placement filter, the timeline counter, the probe and catcher-and-lock repair,
  the walked start, the geometry key, the ideas and the acceptance call.
- `Packages/ExperiencesRound03/TimeLockLabyrinth/Core/TimeLockLabyrinthCurriculum.swift`: the manifest and the
  catalog with its digest and decoder (`LabyrinthCurriculumManifest`, `LabyrinthBandShape`, `LabyrinthRole`,
  `LabyrinthRecipe`, `LabyrinthIdea`, `LabyrinthCurriculumEntry`, `LabyrinthCurriculumError`,
  `TimeLockLabyrinthCurriculum`); `TimeLockLabyrinthCurriculum+Authored.swift` beside it: the 10 authored levels.
- `Packages/ExperiencesRound03/TimeLockLabyrinth/Core/Resources/TimeLockLabyrinthCurriculum.json`: the stored catalog.
- `Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/TimeLockLabyrinthCompilerTests.swift`,
  `TimeLockLabyrinthCurriculumTests.swift` (with the non-failing RECORD helper of Q9) and
  `TimeLockLabyrinthProbeTests.swift` (the generator per band, the `writeCurriculum` case behind
  `VC_WRITE_CURRICULUM=1`), `TimeLockLabyrinthOracleTests.swift` (the plain oracles split by slot ranges) and
  `TimeLockLabyrinthCurriculumPinSetTests.swift` (fails while the digest pin reads "RECORD").
- `Packages/ExperiencesRound03/Package.swift`: modify (the resource of `TimeLockLabyrinthCore`).
- `Packages/VisualCore/Sources/VisualCoreMath/GridSymmetry+Step.swift` (L1) and
  `ShuttleStep+Starts.swift` (L2) with tests in `VisualCoreMathTests` and the API baseline lines in `docs/api`.
- `.github/workflows/ci.yml`: no change expected; modified only by a group move.

## Assumptions

- The compiler judges any pattern set of a recipe on its closed level (every free gate closed in every slot, locked
  gates as stored), which never escapes and therefore always builds (the model: 2,017 of 2,017 drafts); the
  traveler's route index before sentinels exist comes from `travel`, equal to column 0 of `steps` on that level; a
  refused closed level rejects with reason `closed` (plan, research D3).
- 100 levels (not 96) are chosen; the contract allows either.
- The catalog is compiled in the test target and stored as a verified JSON resource, as the earlier games do.
- Uniqueness means one escaping pattern set in the whole space of free slots (not only among reachable ones): every
  pattern set is reachable here, so the two coincide; the solver counts the whole space and certifies it.
- The `probe-full` check of implement (`VC_PROBE_FULL=1`, 1,000 attempts per band; `probe` is the CI mode) measures
  attempts, rejections and compile time per band on the Swift compiler and may narrow the ranges (never widen them).
- Terminology: the archive's "held for 6 fixed ticks" is the level's hold (0 … 6, R03-G20-01), here 0 … 3 by band and
  taught as `vigil` at 2 or more; "snapshot every 120 ticks and hash canonical state" is the horizon of at most 120
  ticks, whose whole run one `readoutHash` covers (the catalog's horizons are at most 30); "synchronize repeating gates
  with a moving light traveler" is the gate patterns of one loop against the traveler's arrival ticks; the math
  foundation's "state[k+1]=F(state[k],actions[k])" is the committed R03-G20-01 run.
- Amplitude 4, loops above 5, more than 3 free gates, routes above 16 cells and grids above 9 (allowed by R03-G20-01)
  are not used by the catalog: band 5 keeps the archive's first-world cap of 3 controls (Q6), and 15 binary variables
  keep every certificate under 65,536 entries. A later backlog band may use them.
- Public type names carry the `Labyrinth` prefix of the committed `LabyrinthPatterns`, `LabyrinthToggle` and
  `LabyrinthWitness`; none of the proposed names occurs under `Packages/` or `Apps/` (checked 2026-12-26).
- Source provenance: the product intent, the math foundation, the solver basis and the feature contract are quoted
  from the archived R03-G20 design (round3.md §20, line 21338) and its R03-G20-03 prompt (line 21567); the per-world
  caps from line 21365 ff.; the manifest seed and the world and tier mapping from the archived 100-row manifest
  (lines 22158 … 22257); every rule fact from the committed R03-G20-01/02 sources; every number above
  from the model scripts named in the clarifications.
- Teaching notes are short English strings; localization follows the app's shared string handling later.
- Other round-three curricula in group c share its headroom; whichever gate's mirror first passes 459 s moves its own
  game.
