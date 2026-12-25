# Feature Specification: R03-G19-03 — Pendulum Timeglass: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g19-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-25

**Status**: Draft

**Ledger gate**: R03-G19-03 (migration ledger, game feature of experience R03-G19) · FR-R03G1903-###,
SC-R03G1903-###, T-R03G1903-###

**Input**: the archived R03-G19-03 `/speckit-specify` prompt (round3.md line 20502) with the canonical overrides of the
invocation. Feature contract: "Implement seeded generation, difficulty bands, uniqueness/reachability checks and 96-
or 100-level complete catalog." Math foundation: "state[k+1]=F(state[k],actions[k]); snapshot every 120 ticks and
hash canonical state." Solver basis: "bounded time-expanded search with cycle memoization." Product intent: "Shift
timelines to synchronize three moving pendulum shadows."

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `PendulumTimeglassCore` in `Packages/ExperiencesRound03` and adds no
  app target, bundle identifier, XcodeGen scheme or store listing. The experience R03-G19 is premium; entitlement comes
  from the shared purchase controller, and nothing in this feature touches it. No advertising of any kind, no purchase
  path beyond the shared unlock.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Faster gates.** Started on 2026-12-25 while R03-G18-03 runs its later steps; nothing here depends on it.
- **Prior completions (traceability to the 2 earlier features of this game):**
  - R03-G19-01 (pass 2026-12-25, sealed in ad37a3c86): `PendulumTimeglassLevel` (version 1; id a slug of 1 … 32
    characters; a line of width 2 … 24; 1 … 4 pendulums, each a pivot, an amplitude A of 1 … 4 with its track
    pivot − A … pivot + A on the line, a start offset −A … A, a start direction ±1 never outward at an end, and a mark
    on its own track, marks distinct; a hold loop of 2 … 8 slots; `startHolds` (one sorted list of held pendulums per
    slot); sorted `locked` pendulums (their holds never change; not every pendulum); horizon 1 … 120; a window
    0 ≤ first ≤ last ≤ horizon; budget 1 … 40; a start with two bobs on one position at tick 0 is refused
    (`startContact`), a start that synchronizes is refused (`startSolved`); the `certifiedImpossible` flag; reason codes
    "r3-g19.<code>"; canonical stored form and fingerprint), `TimeglassSchedule` (`holds`, `isHeld`, `line`),
    `TimeglassToggle`, `PendulumTimeglassRun` (per tick every unheld bob takes one shared `ShuttleStep.stepped()`, a
    held bob keeps offset and direction; the judgement scans ticks 0 … horizon: the first contact, a shared position or
    a swap by the shared `BodyContact.first`, gives `contact`; otherwise the first window tick with every bob on its
    mark gives `synced`; else `unsynced`; `impossible` only through `judge` on a flagged level; `positions`, `readout`,
    `physicalJudge`, `moves` (every free pendulum in index order, every slot 0 ..< loop), `applied`, `domainSizes`,
    `schedule(_:values:)`, `firstViolation`, `violates`, `pendulumID` "p<k>", `pendulum(_:id:)`, `readoutHash`,
    `judgementDigest`, `describe`), `PendulumTimeglassPlay` (toggle, undo, redo, restart, commit; `budgetExhausted`)
    and `PendulumTimeglassPuzzle` (the shared puzzle contract with `TimeglassToggle`).
  - R03-G19-02 (pass 2026-12-25, sealed in c09915de5, source revision 2b6ad8b79c4f):
    `PendulumTimeglassSolver.solve(_:start:budget:)` (the shared `ProductSearch` over one hold bit per free pendulum
    and slot with a whole-loop memo, the count of synchronizing schedules with a refutation certificate of at most
    65,536 entries, and the fewest toggles: the Hamming distance to the target; results `solved`, `trivial`,
    `unsolvable(work:certificate:)` and `undecided(work:)`, no `stranded`; `TimeglassWitness` with `target`, `moves`,
    `changedEntries`, `solutionCount`, `work`, `contrast` (the shared `PuzzleContrast.first`), `certificate` and
    `contradictsFlag`; `defaultBudget` 4,000,000), `PendulumTimeglassPuzzle.isBoard` and `PendulumTimeglassReplay`
    (`digest`, `actions(for:in:)`, `verify`, `verifyCertificate`, `pipelineParts`).
- **Shared features reused (never forked):** R03-F07 (`LevelManifest` seeds, `LevelVarietyPlanner.planCurriculum`);
  R02-F23 (`PuzzleValidator`, `PuzzleRules`); `CurriculumAcceptance` with `CurriculumSolveSummary`;
  `CurriculumBandAssembly` (with `joinBands`), `CurriculumBandFiller` (with `fillOne`), `CurriculumRejection`,
  `CurriculumManifestCheck`, `CurriculumText`, `CurriculumDocument` (with `decodeCatalog`), `CurriculumRepair` with
  `CurriculumProbe`, `CurriculumDraw.competitor`, `CurriculumIdeas.isTaught`; `PuzzleWalk.walk` and
  `PuzzleReplay.replayed`; `CanonicalJSON` (with `leastFingerprint`); `SeededRandom` and `SeedDerivation`;
  VisualCoreMath (`ShuttleStep`, `BodyContact`, `RingTurns`, `StableHash`).
- **Reuse (owner ruling 2026-12-03).** Every game-free step this compiler needs is already in the shared packages. The
  line mirror of the geometry key is two images, not a symmetry group, and no second game needs it; no new VisualCore
  lift is proposed (Q7; no FR-R03G1903-013).
- **Procedural art acceptance:** this feature produces level data only. The screenshots captured from the GL renderer
  that prove the code-only art of these levels (phase-offset ghosted machinery, stacked motion echoes, timeline
  buffers and ghost trails) belong to R03-G19-04 (scene compiler) and R03-G19-05 (lighting and post-processing),
  which render levels of this curriculum; no mock-up or screenshot is claimed here.

## Clarifications

### Session 2026-12-25 (specify; decisions recorded autonomously)

These were answered under the owner's standing delegation. Facts were checked read-only at commit 66b76c12f (no
Pendulum Timeglass or VisualCoreSimulation source change since 579675a89, the R03-G19-02 implementation) and on an
independent model of the committed R03-G19-01 rules and R03-G19-02 solver (`.autonomy/private/lead-scripts/g1903/`,
built on `g1901/` and `g1902/`, the models that produced every R03-G19-01/02 test expectation, imported, not copied).
Its level fingerprints equal the pinned Swift fingerprints of all 10 committed fixtures of
`PendulumTimeglassLevelTests`; its fast solver equals the `g1902` solver model on 400 random levels (verdict, solution
count, moves, work, certificate entries and contrast; 0 disagreements); its `SeededRandom` and `SeedDerivation` are
exact ports checked against the shared golden values (seed 42: 0x15780b2e0c2ec716 …; `derive(42, index: 0)`
0xc2a6eebdf3976ad0). Scripts: `tgbase.py`, `compiler.py`, `probe.py`, `authored.py`, `catalog.py`, `validate.py`,
`certify.py`, `cx.py`, `firstdrafts.py`, `dup.py` (exploration: `explore*.py`, `tune*.py`). Rule facts used below:

- **A schedule is not determined by its synchronizing tick alone.** A bob's position at tick T depends only on the
  ticks before T at which it moved; two hold sets of one pendulum with the same moving ticks modulo the shuttle period
  4 · A end on the same position. Counterexample 1 holds slot 1 or slot 2 of a three-slot loop and syncs at tick 4
  either way. Uniqueness is therefore the main cost of this game; random hidden holds gave 2 … 4 unique levels in 100
  for two free pendulums (`explore.py`).
- **Four hold classes per free pendulum.** With T = q · loop + r, the hidden holds of a free pendulum are drawn from
  four classes: none, slots 0 ..< r, slots r ..< loop, every slot. On the model they raised the unique share to 40 in
  100 for one free pendulum and to 10 in 100 for two (`explore5.py`, `probe.py`). A locked pendulum's holds are level
  data and drawn per slot.
- **No relabeling twin exists.** Each pendulum has its own track, and the draft places pivots strictly increasing, so
  no two pendulums can exchange holds and keep every position; the pair-swap twin test of R03-G18-03 has nothing to
  test here and is not used (`CurriculumIdeas.firstTwin` is not called; Q7).
- **Reachability is by construction.** Every toggle is its own inverse and every free entry can be toggled, so every
  schedule that keeps the locked holds is reachable, the fewest toggles are the Hamming distance, and the R03-G19-02
  solver has no `stranded` result. `stranded` is not a reason of this compiler.
- **Exact symmetries.** Mirroring the line (x → width − 1 − x for pivots and marks, offsets and directions negated)
  keeps every contact, mark and judgement. Listing the pendulums in another order keeps everything but indices.
  Rotating or reflecting the slots is not a symmetry (tick 0 and its slot are fixed; time does not run backwards).
- **Every toggle is a contrast of a unique target.** A unique target's toggled schedule never synchronizes, so the
  witness's contrast is always the target's first listed toggle: the first free pendulum, slot 0.

The prompt's input-model, camera, gesture, geometry, normal and shading choices do not arise in a data-only feature;
they belong to R03-G19-04 and later. The source's "bounded time-expanded search with cycle memoization" is the
committed R03-G19-02 solver (the product search over hold bits with its whole-loop memo and certificate); this feature
adds no rule and no second search.

- Q1: Does the app compile the catalog at launch or load a stored one? → A: A stored one.
  - The compiler runs in the test target; its output is a JSON resource of `PendulumTimeglassCore`
    (`PendulumTimeglassCurriculum.json`, schema 1, through the shared `CurriculumDocument`, sorted keys, LF). The app
    decodes it through the shared `decodeCatalog`, checks the schema, the entries and the digest, and refuses a
    mismatch with `r3-g19.curriculum`. Host tests recompile from the manifest (each band once in one test case through
    `compileBand`; one generated slot per band also through `CurriculumBandFiller.fillOne`) and require byte equality
    with the resource.
  - **Rejected:** compiling at launch (cheap, but the catalog must be the verified, digest-pinned one on every device,
    as in every earlier curriculum); levels as Swift literals (slow type checking on CI).
- Q2: How is a level generated? → A: From a hidden schedule, with `SeededRandom.int(_:)` (inclusive ranges) for every
  draw, within the "Band shapes" table. Every count is drawn even when its range holds one value, and every list choice
  even when the list holds one entry.
  1. **Pattern, loop, tick:** the role pattern `patterns[int(0 … count − 1)]` (one letter per pendulum in index order,
     `f` free, `l` locked), the loop `loops[int(0 … count − 1)]`, the synchronizing tick T = `int(ticks)`.
  2. **Pendulums:** for each pendulum k in order, A = `int(amps)`; the pivot A + `int(margin)` for k = 0, otherwise
     pivot(k − 1) + A(k − 1) + A + 1 − `int(overlap)`; the start offset `offsets[int(0 … count − 1)]` over −A … A
     ascending without the start positions (pivot + offset) of earlier pendulums (none: `blocked`); the start direction
     `directions[int(0 … count − 1)]` over (+1, −1) without the outward one at an end.
  3. **Line:** width = pivot + A of the last pendulum + 1 + `int(margin)`; above 24: `blocked`.
  4. **Hidden holds:** with r = T mod loop, per pendulum in order: a locked one draws `int(0 … 1)` per slot ascending
     (1 held); a free one draws its class `int(0 … 3)`: none, slots 0 ..< r, slots r ..< loop, every slot.
  5. **Clash:** the hidden run (the draft run helper below) over ticks 0 … T; a contact at any of them: `clash`.
  6. **Marks and window:** every mark is the bob's position at tick T (distinct, since tick T has no contact); the
     window is T − `int(before)` … T + `int(after)` and the horizon its last tick.
  7. **Probe and repair** (the shared `CurriculumRepair.repaired`, `maxRounds` 8). The probe start is the hidden
     schedule after its first listed toggle (`PendulumTimeglassRun.moves` order: the first free pendulum, slot 0; one
     always exists). The probe level is the recipe's level (id "pt-key", budget 40) at the probe start. A probe start
     that synchronizes is a competitor itself: the probe is `ambiguous(goal: the hidden domain vector, solutions: [the
     probe start's])` (the level would refuse it as `startSolved`); any other refusal is `invalidLevel`. Otherwise the
     probe solves the probe level from the hidden schedule (`solve(level, start: hidden)`; a thrown
     `TimeglassSolverError` is `invalidLevel`): `trivial` with a certificate and one solution is `settled`; with more,
     `ambiguous(goal: the hidden domain vector, solutions: the certificate's solutions)`; no certificate:
     `uncertified`; `solved`: `targetFails`; `unsolvable`: `unsolvable`; `undecided`: `undecided`. Domain vectors are
     `PendulumTimeglassRun.domainSizes` order (per free pendulum in index order, per slot, 1 held). The repair, against
     the competitor of `CurriculumDraw.competitor` with synchronizing tick c (the hidden one is h): c < h narrows the
     window's first tick to c + 1; c > h narrows its last tick (and the horizon) to c − 1; c = h locks the first free
     pendulum whose holds differ from the competitor's (its hidden holds become level data) while the locked
     pendulums are fewer than the band's "Most locked" and two or more pendulums are free; otherwise nil (the shared
     `ambiguous`). The repair keeps the hidden schedule synchronized at h and removes the competitor.
  8. **Start:** the walk length `int(walk)`; the start is `PuzzleReplay.replayed` of `PuzzleWalk.walk` over
     `PendulumTimeglassPuzzle` of the probe level from the hidden schedule (each step chooses `int(0 … count − 1)` over
     the listed toggles whose schedule differs from the schedule before the last toggle; nil: `walk`).
  9. **Solve and accept:** the level is built at the start (id "pt-key", budget 40; a refusal, such as a walk that
     came back to a synchronizing schedule, is `invalidLevel`); `physicalJudge` of the hidden schedule must be
     `synced` (`targetFails`); the solver runs from the start with its `defaultBudget` (a thrown `TimeglassSolverError`
     is `invalidLevel`) and acceptance follows Q4.
  - **Draft run helper** (internal, `draftPositions`): ticks 0 … T of the hidden schedule from the drafted pivots,
    amplitudes, offsets and directions with the shared `ShuttleStep.stepped()`, `TimeglassSchedule.isHeld` and
    `BodyContact.first`, needed because no level exists before the marks are known; the tests require it equal to
    `PendulumTimeglassRun.positions` of the probe level on every probe-test draft and every catalog level.
  - **Reasons**, in the order they can arise: `blocked`, `clash`, `invalidLevel` (a refused probe level or a thrown
    probe solve), the probe's `uncertified`, `targetFails`, `unsolvable`, `undecided` (one round's solve has one
    result kind, so these four are mutually exclusive and their listed order is presentation only), the repair's
    `ambiguous`, `walk`, `invalidLevel` (the level at the start), `targetFails`, `invalidLevel` (a thrown solver
    error), the shared acceptance verdicts (`trivial`, `unsolvable`, `undecided`, `uncertified`, `ambiguous`,
    `targetFails`, `outOfBand`, `overBudget`, `noContrast`, `unverified`), `untaught`, `duplicate`. Every refusal of a
    manifest, band or stored catalog is a `TimeglassCurriculumError` with reason code `r3-g19.curriculum` (cases
    `manifest`, `shape`, `recipe`, `exhausted(band:level:rejections:)`, `schema`, `digest`, `resource`).
  - **Rejected:** random hidden holds per slot for free pendulums (2 … 4 unique in 100 for two free pendulums); a
    repair that moves marks or offsets (it would change the run the probe just judged); probing with the walked level
    (the start is drawn after the repair, as in R03-G17-03 and R03-G18-03); a twin test (fact above); drawing the move
    count first (the walk can fold back; the band's move range is checked after the solve).
- Q3: Which levels are authored, and what does each idea mean? → A: 10 authored levels, the first 2 of each band, with
  the ideas of the "Ideas" section below.
  - An authored level is a fixed recipe (width, pendulums with pivot, amplitude, offset, direction and mark, loop,
    window, locked pendulums, hidden holds, start holds, slack) with an idea tag and a note of at most 80 characters.
    Authored levels pass every check with 0 repair rounds (their probe is `settled`); a failing one refuses the whole
    compilation. Their concrete recipes are in the table below.
  - **Rejected:** generated levels only (ideas would appear at random); more than 2 authored levels per band.
- Q4: How does the compiler call the shared acceptance? → A: Through `CurriculumAcceptance.accept` with the witness of
  `solved` (kind `solved`), else the kind of the result and no witness (`trivial`, `unsolvable`, `undecided`).
  - The summary is `CurriculumSolveSummary(kind: .solved, certified: witness.certificate != nil, unique:
    witness.isUnique, targetMatches: witness.target == hidden schedule, moveCount: witness.moveCount, hasContrast:
    witness.contrast != nil)`; `largestBudget` 40 (`PendulumTimeglassLevel.maxBudget`); `replays` is
    `PendulumTimeglassReplay.verify` on the level rebudgeted to moves + slack (the flag kept). The band's move range is
    the only move check: the walk length bounds the move count from above, and a walk that toggles one entry twice is
    shorter (no `turnsMismatch`).
  - The idea gate (`untaught`, through `CurriculumIdeas.isTaught`) and the duplicate check (`duplicate`) run after
    acceptance, in that order.
  - **Rejected:** a second verdict beside the shared one; accepting a `trivial` witness; a `stranded` reason (the
    solver has no such result, fact above).
- Q5: How are levels ordered, and what do the digest and the geometry key cover? → A: In each band the 2 authored
  levels come first in their written order, then the 18 generated levels sorted by moves, then the fingerprint of the
  level rebuilt with id "pt-key" and budget 40. Level ids are `pt-001` … `pt-100` (`CurriculumText.levelID(prefix:
  "pt", index:)`).
  - The key is `CanonicalJSON.leastFingerprint` over two images of the recipe at its hidden schedule: the identity
    and the line mirror. An image is {"loop": L, "pendulums": rows, "width": w, "window": [first, last]}, one row per
    pendulum [pivot, A, offset, direction, mark, locked 0 or 1, then one hold bit per slot of a locked pendulum's
    holds (all 0 for a free pendulum)], the rows sorted ascending (`lexicographicallyPrecedes`), which removes the
    pendulum order. The mirror maps pivot p → w − 1 − p, mark m → w − 1 − m, offset o → −o, direction d → −d. The
    horizon equals the window's last tick and is not keyed separately. The start, the free pendulums' hidden holds,
    budget, slack, id, idea and note are not keyed, so two starts of one recipe share the key.
  - The duplicate check compares the key and the fingerprint of the level rebuilt with id "pt-key" and budget 40
    (`PendulumTimeglassLevel.fingerprint`); the final fingerprints differ by id and budget alone. Each band's seen set
    starts with its authored keys and fingerprints; `joinBands` refuses a key repeated across bands. The model's
    compilation rejected one candidate as `duplicate` (band 1) and has 100 distinct keys.
  - The model's key values are not the Swift ones (the model hashes its own JSON text); only the equalities carry
    over: 100 distinct keys, and authored 7 with its three copies one key.
  - **Rejected:** a fingerprint-only key (a mirrored copy with its pendulums relisted has another fingerprint but the
    same key, SC-R03G1903-003); the shared `LatticeSymmetry` (3-D boxes of cells; a line with offsets and directions
    needs its own two images) and `GridSymmetry` (2-D grids); slot rotations or reflections (not symmetries); keying
    the start.
  - **Fallback path:** a band that cannot be filled fails compilation in the test; the stored resource is never
    replaced by a partial catalog, and the app only loads the verified resource.
- Q6: How does the archived 100-level manifest map onto the bands? → A: The archive's 100 rows (round3.md lines
  21093 … 21192) carry a tier 1 … 10 equal to their world (10 rows each); world w is the first or second half of band
  ⌈w / 2⌉, so each catalog entry records its world (index / 10 + 1 for the 0-based index) and its tier, equal to the
  world.
  - The archived per-level seeds and "fixed-step timeline config" indices name nothing in the committed rules; they
    are provenance only. The archive's per-world caps on distinct controls (1, 1, 1, 2, 2, 2, 3, 3, 3, 4; §5.19.5) are
    met by counting the free pendulums (the only ones a player can act on) and keeping each band at or below the cap of
    its first world (1, 1, 2, 3, 3): the bands use at most 1, 1, 2, 3 and 3. Its solver-depth caps (14 … 50 moves) are
    above every band's largest move count (9).
  - The manifest seed is the first-row seed `0a0fb0d53eea` read as the UInt64 0x00000a0fb0d53eea; level and attempt
    seeds come from it through the shared `CurriculumBandFiller` (`SeedDerivation`); nothing else draws randomness.
  - **Rejected:** one generator seed per archived row (it would tie the catalog to 100 unrelated strings).
- Q7: Is anything lifted into VisualCore? → A: No.
  - `CurriculumRepair`, `CurriculumDraw.competitor`, `CurriculumIdeas.isTaught`, `PuzzleWalk.walk`,
    `PuzzleReplay.replayed`, `CurriculumAcceptance`, `CurriculumBandFiller` with `fillOne`, `CurriculumBandAssembly`
    with `joinBands`, `CanonicalJSON.leastFingerprint`, `CurriculumManifestCheck`, `CurriculumText` and
    `CurriculumDocument` with `decodeCatalog` cover every game-free step; the free rejection reason string covers
    `blocked`, `clash` and `walk`.
  - What stays in `PendulumTimeglassCore` is game rule: the hidden-schedule draft with its hold classes, the draft run
    helper (built only of shared primitives), the window-and-lock repair, the ideas and the key's image layout with
    its line mirror. A "mirror a line" helper has no second user: the earlier line games of round 3 key by other
    means, and the next consumer would need its own image layout anyway.
  - **Rejected:** lifting the line mirror (one user, two images); a shared "separate by synchronizing tick" repair
    (the tick is this game's rule); `CurriculumIdeas.firstTwin` with an empty setting list (it would test nothing).
- Q8: Which stored format, and which refusals? → A: The R03-G17-03 layout with Pendulum Timeglass names: the resource
  `PendulumTimeglassCurriculum.json` of `PendulumTimeglassCore` (`resourceName` "PendulumTimeglassCurriculum", read
  through `CurriculumText.resourceData`), a `CurriculumDocument` of schema 1 encoded with `CanonicalJSON.encoder` plus
  one LF; document keys `digest`, `entries`, `id`, `rejections`, `schema`, `seed` (16 lowercase hex digits).
  - An entry holds `attempt`, `authored`, `band`, `contrast` ({move, reason}: the move as a row, the reason the
    judgement's `canonicalText`), `idea` and `note` (absent when nil), `index`, `level` (the level's canonical JSON
    object as a `StoredJSONValue`), `moveCount`, `moves` (rows ["p<k>", slot], the pendulum id of
    `PendulumTimeglassRun.pendulumID`), `palette`, `repairs`, `slot`, `solutionCount`, `target` (the hidden schedule's
    synthesized encoding {"holds": [[…], …]}), `tier`, `variety`, `work` and `world`. `contrast` is required (P6). No
    certificate is stored; the tests recompute it.
  - Decode order and refusals: see "Stored catalog refusals" below (the R03-G17-03 order with six Pendulum Timeglass
    checks P1 … P6); every refusal is `resource` except `schema(n)` and `digest`.
  - **Rejected:** storing the certificate (the tests recompute it); storing only the recipes (the app would solve at
    launch to show a hint); trusting the entry count to the tests alone (a short catalog with a matching digest would
    load).
- Q9: What feeds the digest, and how is it pinned? → A: `CurriculumText.catalogDigest` over the id
  "pendulum-timeglass" and per entry "<fingerprint> <moveCount> <target line>": the fingerprint of the stored level
  (id pt-NNN, the walked start, budget moves + slack) and the hidden schedule's `TimeglassSchedule.line`.
  - The model uses exact ports of `SeededRandom`, `SeedDerivation` and `PuzzleWalk`, so for a Swift compiler that
    follows Q2's draw order to the letter it predicts every line: pt-001's line is "98291b89a05141fc915f… 2 0|0",
    pt-003's (the first generated) "b8f4ddb3c1330a48f809… 1 0|0|0", pt-100's "202196f965333be243ad… 9
    1,2|0,1,2|1,2|0,1,2|1,2", and the catalog digest is
    4ae3d2076839f49bfd51286c8ac67f273e3f31f5f0d1ad816d6248bbadfa6bc3 (model). A Swift digest that differs is a finding
    for planning (a draw-order or model difference to trace), not a reason to change the catalog.
  - RECORD rule: the digest pin reads "RECORD" until the `resource-write` run writes the resource and two host runs
    agree on its digest; while it reads "RECORD" a curriculum-test helper prints `PROBE curriculum-digest <value>` and
    does not fail (the shared `TimeglassFixtures.checkPin` records an Issue on "RECORD", so the digest does not use it);
    the lead pins it before the simulator runs, and the gate is not sealed with a "RECORD" pin. Every other pin of this
    feature is a model value from the start and goes through `TimeglassFixtures.checkPin`.
  - **Rejected:** pinning the model's digest before the Swift compiler runs; a digest over the stored bytes (the
    variety's JSON numbers would enter it).

### Lessons applied up front (from R03-G14-03 … R03-G18-03)

- **The idea gate precedes the duplicate check.** A copy of a catalog level compiled into an earlier band is refused
  `untaught`, not `duplicate`. The duplicate tests therefore compile authored 7's copies in band 4 (its own band),
  where each is refused `duplicate`; compiled in band 3 each copy is refused `untaught` (model, per copy: all three
  copies keep the ideas lock, release, trio, window; `dup.py`).
- **Pins.** Fixed pins go through the shared `TimeglassFixtures.checkPin` (CoreTests/PendulumTimeglassTestFixtures.
  swift:43); only the catalog digest uses the non-failing RECORD helper (Q9).
- **Documented declarations.** `documented-decls` is `python3 scripts/check_public_api.py --packages
  Packages/ExperiencesRound03/PendulumTimeglass --baseline .build/r03g1903-pt-api.txt --update` (it proves `///` on
  every public declaration); `documented-api` (`check_documented_api.py`) checks names only.
- **Every reason reachable or asserted unreachable.** Each rejection reason is reached by a named fixture or seeded
  draft, or recorded as unreachable with its argument and a test asserting it never occurs over the probe test's
  drafts and the catalog ("Which reasons a test reaches").
- **The probe prints what tasks promise.** The probe test prints per band attempts, accepted, rejections by reason,
  moves, repair rounds, work and certificate maxima, and seconds (`PROBE …` lines), never asserting a time.
- **CI group c budget.** `PendulumTimeglass` is in `round03-host-tests` group c; the latest local group-c mirror took
  314.1 s (`R03-G17-03.ci-mirror-c`, Pendulum Timeglass's 108 rule and solver tests included, its slowest suite 18.4
  s), before Wavefront Weaver's curriculum suites (R03-G18-03, about 21 s estimated) are counted. Pendulum Timeglass
  stays in group c (about 25 s of new tests estimated, the mirror about 360 s). Each new suite stays at most 60 s in
  the mirror log; only the probe's write path compiles the whole catalog; each band is recompiled once per process;
  the CI probe test stops each band at 20 accepted; no test case reaches 30 s; past 459 s the game moves to group d by
  the R03-G17-03 procedure.
- **No wall-clock assertions** (CI runners are about 3 times slower); time is printed (`PROBE …`), never asserted.
- **Type checking.** Test data built by loops or typed array literals, never nested-closure literals; plain `catch` on
  typed throws (a `catch let e as T` crashed CI's compiler).
- **Rebuild the planning index** with the specify commit (`python3 scripts/planning_index.py build`), and run the
  catalog check last before a record.

### Authored recipes (proposal; found on the exact model)

Found by drawing with each band's generator from `SeededRandom(derive(derive(S, 1000 + i), k))` (S the manifest seed,
i the authored index 0 … 9, k = 0, 1, …) and keeping the first accepted level that teaches the idea (the first of each
band without the band's other idea) with a new key and fingerprint (`authored.py`, `authored.json`; the found k are 1,
13, 4, 14, 54, 24, 113, 1, 59, 13). Pendulums are (pivot, A, offset, direction, mark) in index order, L marks a locked
one; schedules are `TimeglassSchedule.line` texts (slots joined by "|", "-" for an empty slot). Budget = moves + the
band's slack. Each solves uniquely in the stated moves with a certificate and a contrast (the target's first listed
toggle and its judgement); its ideas are the band's and earlier ones only; as a fixed recipe each probes `settled`
(0 repair rounds).

| # | Idea | Width, loop | Pendulums | Window | Hidden | Start | Moves | Budget | Contrast |
|---|---|---|---|---|---|---|---|---|---|
| 1 | hold | 4, 2 | (2,1,−1,+1,1) | 10 … 10 | 0\|0 | -\|- | 2 | 6 | p0 s0 `unsynced` |
| 2 | release | 6, 2 | (2,2,+1,−1,1) | 10 … 10 | -\|- | 0\|0 | 2 | 6 | p0 s0 `unsynced` |
| 3 | lock | 11, 4 | (3,2,−2,+1,1); (7,2,+1,−1,6) L | 5 … 5 | 0,1\|0\|0\|0,1 | 0,1\|-\|0\|1 | 2 | 6 | p0 s0 `unsynced` |
| 4 | dodge | 8, 3 | (2,2,−2,+1,0); (5,1,−1,+1,5) L | 11 … 11 | 0\|0,1\|0 | -\|0,1\|- | 2 | 6 | p0 s0 `unsynced` |
| 5 | duet | 10, 3 | (3,2,0,−1,1); (6,2,+1,+1,5) | 10 … 10 | -\|1\|1 | 1\|0,1\|0,1 | 3 | 6 | p0 s0 `contact:10:0,1` |
| 6 | window | 10, 4 | (3,2,+1,−1,4); (7,2,−2,+1,9) | 3 … 4 | 0\|0\|0\|0 | 0,1\|-\|0\|- | 3 | 6 | p0 s0 `unsynced` |
| 7 | trio | 11, 4 | (2,2,−2,+1,2) L; (5,2,−2,+1,6) L; (8,2,0,−1,9) | 4 … 5 | -\|0\|0\|0 | 2\|0,2\|0,2\|0,2 | 4 | 7 | p2 s0 `contact:3:1,2` |
| 8 | reach | 16, 4 | (3,3,+1,−1,2) L; (9,3,+1,+1,10); (13,2,−2,+1,11) | 6 … 7 | 0,1,2\|0,1,2\|1,2\|1,2 | 0,1\|0,1\|1\|1 | 4 | 7 | p1 s0 `contact:1:1,2` |
| 9 | quartet | 19, 4 | (4,3,+2,−1,1); (8,2,0,+1,8); (11,2,−2,+1,9); (15,2,0,+1,16) L | 5 … 5 | 1,2\|1,2,3\|1,2\|1,2,3 | 0,1\|0,3\|2\|0,3 | 9 | 11 | p0 s0 `unsynced` |
| 10 | cycle | 18, 5 | (3,3,+3,−1,6); (8,3,0,+1,8) L; (14,3,0,−1,14) | 8 … 8 | 0,2\|0,2\|0,2\|0,1,2\|0,1,2 | 0\|0\|-\|1\|0,1,2 | 6 | 8 | p0 s0 `unsynced` |

Notes (at most 80 characters each):

1. "A hold makes the pendulum wait one tick in its slot, every time round."
2. "Release a hold and the pendulum swings on toward its mark."
3. "A locked pendulum keeps its holds: time the free one around it."
4. "Bobs may never touch or pass through each other before the alignment."
5. "Two free pendulums: both shadows must land on their marks at once."
6. "The target window spans several ticks; the first aligned tick counts."
7. "Three shadows, one moment: every bob on its mark together."
8. "A wide swing takes longer to come back: count its ticks."
9. "Four pendulums share the line; one of them is locked."
10. "A five-slot loop: each hold repeats every five ticks."

- Witnesses (toggles `p<k> s<slot>`, + adds a hold, − removes one): 1 p0 s0 +, p0 s1 +; 2 p0 s0 −, p0 s1 −;
  3 p0 s1 +, p0 s3 +; 4 p0 s0 +, p0 s2 +; 5 p0 s1 −, p0 s2 −, p1 s0 −; 6 p0 s1 +, p0 s3 +, p1 s0 −; 7 p2 s0 … s3 −;
  8 p2 s0 … s3 +; 9 p0 s0 −, p0 s1 −, p0 s3 −, p1 s1 +, p1 s2 +, p1 s3 +, p2 s0 +, p2 s1 +, p2 s3 +; 10 p0 s2 +,
  p0 s3 +, p2 s0 … s3 +.
- Solver work and certificate entries: 7/4, 7/4, 31/16, 15/8, 29/15, 91/46, 31/16, 151/76, 181/91, 125/63.
- Authored 4's start runs into a contact (its idea `dodge`); authored 7 and 8 lock two and one pendulums and show a
  contact contrast; authored 8's first free pendulum is p1, so its contrast toggles p1; authored 10 is the only
  authored level with a five-slot loop.
- **Rejected:** hand-written recipes not checked on a model (a fair-looking schedule may have a second solution).

## Product meaning

A player of Pendulum Timeglass meets 100 timeglasses in a fixed order. Each is a line of up to 24 positions with one
to four pendulums swinging on their own tracks, a loop of two to five time slots and a mark for every bob. The player
toggles holds: a held pendulum waits one tick in that slot, every time the loop comes round. The goal is a moment in
the target window when every bob stands on its mark at once, without any two bobs touching or passing through each
other before it. The first timeglasses teach one idea at a time: a hold and a release; a locked pendulum and a
collision to avoid; two free pendulums and a window of several ticks; three shadows and a wide swing; four pendulums
and a five-slot loop. Every timeglass solves within its toggle budget, has exactly one synchronizing schedule, can
always be reached from its start, and differs from every other timeglass even when it is mirrored or its pendulums
are listed in another order. The same catalog appears on every device because it is compiled from a fixed seed and
checked against a pinned digest.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 timeglasses (Priority: P1)

The player opens Pendulum Timeglass and finds 100 timeglasses in 5 bands of 20, from one pendulum on a two-slot loop
to four pendulums on a five-slot loop. Each timeglass synchronizes within its budget.

**Why this priority**: without a catalog there is nothing to play; the scene, interaction and progression features
consume it.

**Independent Test**: load the catalog and check that it has 100 levels in band order, that each level is valid, and
that its stored witness replays to `solved` within the level's budget.

**Acceptance Scenarios**:

1. **Given** the curriculum manifest, **When** the catalog is compiled, **Then** it holds exactly 100 levels, bands
   1–5 with 20 each, in band order.
2. **Given** any catalog level, **When** its stored witness is checked with `PendulumTimeglassReplay.verify` and its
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

### User Story 3 - Each timeglass is unique, reachable, proven and fair (Priority: P1)

Every catalog level has exactly one synchronizing schedule in the whole space of its free holds, proven by the solver's
refutation certificate and re-checked from the level alone; the hidden schedule is reachable from the start in the
stated number of toggles; a contrasting wrong toggle is judged by the run; and the toggle count lies in its band's
range. No two levels share a fingerprint or a geometry key.

**Why this priority**: an ambiguous, unreachable or trivial timeglass breaks hints and teaching; duplicates waste the
catalog.

**Independent Test**: for every level, re-run the solver, re-check its certificate with
`PendulumTimeglassReplay.verifyCertificate` (count 1), run the plain schedule count and the plain breadth-first depth
of FR-R03G1903-006 and `PuzzleValidator.certify`, and compare fingerprints and geometry keys pairwise.

**Acceptance Scenarios**:

1. **Given** a catalog level, **When** the solver runs, **Then** the result is `solved` (never `trivial`,
   `unsolvable` or `undecided`) with a solution count of 1, a certificate, a contrast and moves in the band's range.
2. **Given** the 100 levels, **When** their fingerprints and geometry keys are compared, **Then** all are distinct.

---

### User Story 4 - An authored teaching sequence (Priority: P2)

Each band opens with 2 authored timeglasses written as fixed recipes by the curriculum author, which introduce that
band's ideas, each with a one-line teaching note. Generated timeglasses fill the rest and use only ideas already
taught.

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
   `r3-g19.curriculum`.
2. **Given** a band whose attempt limit is too small to fill it, **When** compiled, **Then** compilation fails with
   the band index and the rejection counts by reason; no partial catalog is returned.
3. **Given** an authored recipe whose hidden schedule has a competitor with the same synchronizing tick and one free
   pendulum (counterexample 1), **When** compiled, **Then** it is refused (`recipe(index:reason: "ambiguous")`) before
   its start is used.

---

### Edge Cases

- **A walk that returns to a synchronizing schedule** (the hidden one or another): the level refuses its start
  (`startSolved`), counted as `invalidLevel` (model: 11 in the catalog compilation, 63 in 5,000 probe attempts; the
  first in the catalog sequence is level index 31, attempt 1, a 4-step walk p1 s2, p1 s1, p1 s2, p1 s1).
- **A walk that toggles one entry twice** (the walk excludes only the schedule before the last toggle): fewer moves
  than steps; below the band's range it is `outOfBand` (counterexample 3).
- **A probe start that synchronizes:** a competitor in its own right (Q2 step 7); the repair separates it by the window
  or a lock, or the candidate is `ambiguous` (the committed `r03-g19-cx-still` read as a recipe with hidden "-|0":
  its probe start "0|0" syncs at tick 3 like the hidden one, one free pendulum, `ambiguous`).
- **A walk step with no toggle but the way back:** impossible (a free pendulum and a loop of at least 2 give at least
  2 toggles, and only one is excluded); `walk` is a guard.
- **A hidden schedule whose bobs touch before T:** `clash` at the draft, before any level exists (counterexample 2).
- **A candidate the solver cannot decide within the work budget:** rejected as `undecided`, never accepted (it cannot
  occur in practice: the model's catalog needs at most 807 work units against 4,000,000).
- **Synchronizing schedules exist but none is reachable:** impossible (fact "Reachability is by construction"); the
  solver has no `stranded` result.
- **A competitor with the same synchronizing tick and no free pendulum left to lock** (counterexample 1), or a band
  whose "Most locked" is reached: rejected as `ambiguous`.
- **A candidate whose certificate would exceed 65,536 entries:** cannot occur (at most 15 binary variables: 3 free
  pendulums on a loop of 5, so at most 65,535 refutation entries; the model catalog's largest has 404);
  `uncertified` stays a guarded reason, and uniqueness is never accepted without a certificate.
- **A candidate whose moves plus slack exceed 40:** `overBudget` (cannot occur: at most 9 + 4).
- **A candidate equal to an earlier level (geometry key, or fingerprint of its "pt-key" level at budget 40: mirror and
  pendulum order included):** rejected as `duplicate` (model: 1 in band 1); a key repeated across bands fails the
  compilation through `joinBands`.
- **A candidate that uses an idea its band has not introduced:** rejected as `untaught` (generated levels never meet
  it: each later idea needs a shape feature earlier bands lack, see "Ideas"; an authored recipe or a copy compiled in
  an earlier band does).
- **A candidate with no contrast:** cannot occur for a unique solved witness (fact "Every toggle is a contrast").
- **A level marked `certifiedImpossible` that the solver solves** (counterexample 3, `r03-g19-cx-flag`): its commit
  ends `impossible`, the witness does not replay, and it is rejected as `unverified`; the compiler never sets the flag.
- **A witness that needs more toggles than its level's budget** (`r03-g19-tight`, budget 1, 2 toggles): the play
  refuses the toggle past the budget (`budgetExhausted`), `verify` is false, and a stored entry carrying such a level
  is refused.
- **A pendulum whose bob stands on its mark at the start:** allowed (only all bobs together inside the window sync).
- **A window repair that leaves one tick:** allowed; the horizon follows the window's last tick.
- **An authored level outside its band's move range:** allowed; authored levels are checked against moves 1 … 12 with
  their own slack.
- **An authored level that fails any check:** compilation is refused; authored levels are never skipped.
- **Seed 0 or the largest seed:** valid; seeds are full 64-bit values.
- **A stored catalog with another schema, entry count or digest:** refused (`schema(n)`, `resource`, `digest`; Q8);
  the app never loads a partial or tampered catalog.
- **Which reasons a test reaches.** Reached: `blocked`, `clash`, `invalidLevel` and `outOfBand` (seeded drafts of the
  probe test; counterexamples 2 and 3), `ambiguous` (counterexample 1; `r03-g19-cx-still` as a recipe), `unverified`
  (counterexample 3, cx-flag and tight), `targetFails` (`accept` with a hidden schedule that does not synchronize),
  `untaught` (authored 7's copies in band 3), `duplicate` (the copies in band 4; the cross-band copy through
  `joinBands`; the band-1 duplicate of the compilation). Guards with their argument, each asserted absent over the
  probe test's drafts and the catalog: `walk` (at least 2 toggles), the probe's `invalidLevel` other than a
  synchronizing probe start (the draft satisfies every rule of the initializer: distinct pivots and start positions,
  marks at a contact-free tick), the probe's `uncertified`, `targetFails`, `unsolvable` and `undecided` (the hidden
  schedule synchronizes by construction; at most 32,768 schedules), `trivial` (the start never synchronizes),
  `unsolvable` (the hidden schedule synchronizes), `undecided` (work at most 807 against 4,000,000), `uncertified`
  (a refutation over at most 15 binary variables has at most 65,535 entries), `overBudget` (at most 9 + 4 moves),
  `noContrast` (above).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1903-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order (proposal: the
  contract allows 96 or 100; 100 matches the archive's 10 worlds of 10 and gives every band 20 levels).
- **FR-R03G1903-002**: Compilation MUST be a pure, deterministic function of the manifest (id, seed, bands) and the
  authored levels, with no clock, no system random source and no file input.
- **FR-R03G1903-003**: Each band MUST state its shape: role patterns, loops, amplitude, overlap and margin ranges,
  synchronizing tick range, window widening, walk range, move range, slack, most locked pendulums after the repair,
  attempts and allowed ideas, as in the band table and the rules of Q2, within the shape bounds of §Input schema; a
  manifest is checked in the order stated there before any level is built.
- **FR-R03G1903-004**: A generated level MUST be built from a hidden schedule: pendulums drawn in order along the
  line, hold classes for free pendulums and per-slot holds for locked ones, the clash test over ticks 0 … T, marks at
  tick T, the window-and-lock repair while another schedule synchronizes, and a start walked from the hidden schedule
  through the shared `PuzzleWalk` (Q2).
- **FR-R03G1903-005**: Every catalog level MUST be accepted only through the shared `CurriculumAcceptance` with every
  check, after the R03-G19-02 solver returns `solved` within its work budget, with the hidden schedule as its target,
  moves in the band's range and at most the level's budget, a contrast, and a stored witness that
  `PendulumTimeglassReplay.verify` accepts (Q4).
- **FR-R03G1903-006**: Every catalog level MUST have exactly one synchronizing schedule in the whole space, proven by
  the solver's refutation certificate, which `PendulumTimeglassReplay.verifyCertificate` re-checks to a count of 1.
  The independent plain count `TimeglassSolverFixtures.plainCount` (every schedule judged by the plain
  `TimeglassFixtures.plainJudge`) MUST be 1 at the stored target; the plain breadth-first depth
  `TimeglassSolverFixtures.plainNearestDepth` MUST equal the move count (reachability); and `PuzzleValidator.certify`
  with the `.goal` promise and depth = moves MUST agree (verdict `.valid`, one solved state, shortest = moves) on every
  level.
- **FR-R03G1903-007**: No two catalog levels MAY share a geometry key or the fingerprint of their level rebuilt with
  id "pt-key" and budget 40 (Q5).
- **FR-R03G1903-008**: The first 2 levels of each band (10 in all) MUST be authored teaching levels, each with an idea
  tag and a note of at most 80 characters. No level MAY use an idea before the level that introduces it; idea use is
  defined below.
- **FR-R03G1903-009**: Each band MUST bound its attempts (at most 10,000 per level). A band that cannot be filled MUST
  fail with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G1903-010**: The catalog MUST have a digest over its catalog id and one line per level (fingerprint, move
  count, target line), pinned in tests. The catalog is stored as a JSON resource (schema 1) through the shared
  `CurriculumDocument` that host tests recompile byte for byte (each band in one test case, and one generated slot per
  band through `CurriculumBandFiller.fillOne` from the stored earlier slots); the app loads only a resource whose
  schema, entries and digest check (resource `PendulumTimeglassCurriculum.json`, the fields of Q8, the decode order
  and refusals of "Stored catalog refusals").
- **FR-R03G1903-011**: Each level MUST carry a variety record from R03-F07's `LevelVarietyPlanner` and its archived
  world and tier, so the scene can vary its look without changing the rules.
- **FR-R03G1903-012**: Invalid manifests and authored levels MUST be refused with a typed error
  (`TimeglassCurriculumError`, `r3-g19.curriculum`) naming the first bad value, through the shared
  `CurriculumManifestCheck`. Band assembly MUST use the shared `CurriculumBandAssembly` (`joinBands`) and
  `CurriculumBandFiller` (`fill`, `fillOne`), the repair the shared `CurriculumRepair` with
  `CurriculumDraw.competitor`, the start the shared `PuzzleWalk.walk` and `PuzzleReplay.replayed`, the idea gate the
  shared `CurriculumIdeas.isTaught`, the key the shared `CanonicalJSON.leastFingerprint` over its two images, the text
  helpers the shared `CurriculumText` and the envelope the shared `CurriculumDocument` with `decodeCatalog`. The
  R03-G19-01 and R03-G19-02 code keeps its behaviour and every pin; new game code goes into new files of
  `PendulumTimeglassCore`.

### Band shapes (the `probe` check may only narrow them)

Every level keeps the ranges of R03-G19-01. Moves are the witness's toggle count; budget = moves + slack, at most 40.
Patterns: one letter per pendulum, `f` free, `l` locked. "T" is the synchronizing tick of the hidden schedule;
"Before" and "After" widen the window around it. "Most L" is the largest locked count after the repair. "Space" is
2 to the power free pendulums · loop after the repair (the product of `domainSizes`).

| Band | Name | Patterns | Loops | A | Overlap | Margin | T | Before | After | Walk | Moves | Slack | Most L | Space | Allowed |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | first-swing | f | 2, 3 | 1–2 | — | 0–2 | 3–10 | 0 | 0 | 1–2 | 1–2 | 4 | 0 | 4–8 | hold, release |
| 2 | held-neighbour | fl, lf | 3, 4 | 1–2 | 1–2 | 0–1 | 4–12 | 0 | 0 | 2–4 | 2–4 | 4 | 1 | 8–16 | + lock, dodge |
| 3 | two-hands | ff | 3, 4 | 1–2 | 1–2 | 0–1 | 4–10 | 0–1 | 0–1 | 3–5 | 3–5 | 3 | 1 | 8–256 | + duet, window |
| 4 | three-shadows | fff, ffl, flf, lff | 3, 4 | 2–3 | 1–2 | 0–1 | 4–10 | 0–1 | 0–1 | 4–7 | 4–7 | 3 | 2 | 8–4,096 | + trio, reach |
| 5 | full-timeglass | fff, fffl, fflf, flff, lfff | 4, 5 | 2–3 | 1–2 | 0–1 | 5–9 | 0–1 | 0–1 | 6–9 | 6–9 | 2 | 2 | 256–32,768 | + quartet, cycle |

Attempts: 2,000 per level in every band of the standard manifest (within the bound 1 … 10,000; the lead may change
them after the `probe` check, never the ranges above). Every T is at least the largest loop of its band, so every
slot acts before the synchronizing tick.

Grounding (specify-time probe on the exact model, `probe.py`, 1,000 attempts per band from
`SeededRandom(derive(0x1903 ^ band, k))`, no seen set; implement's `probe` check repeats it on the Swift compiler
under `VC_PROBE_FULL=1`):

| Band | Accepted | Rejections | Moves (count) | Repair rounds | Work max | Cert. max | Attempts to 20 |
|---|---|---|---|---|---|---|---|
| 1 | 404 | ambiguous 596 | 1: 201, 2: 203 | 0: 404 | 15 | 8 | 56 |
| 2 | 135 | ambiguous 469, clash 360, outOfBand 25, invalidLevel 11 | 2: 90, 3: 41, 4: 4 | 0: 135 | 31 | 16 | 128 |
| 3 | 120 | ambiguous 354, clash 329, outOfBand 180, invalidLevel 17 | 3: 100, 4: 15, 5: 5 | 0: 25, 1: 65, 2: 30 | 271 | 136 | 162 |
| 4 | 106 | outOfBand 375, clash 246, ambiguous 241, invalidLevel 32 | 4: 65, 5: 32, 6: 6, 7: 3 | 0: 59, 1: 40, 2: 7 | 271 | 136 | 213 |
| 5 | 32 | ambiguous 420, clash 345, outOfBand 165, blocked 35, invalidLevel 3 | 6: 23, 7: 8, 9: 1 | 0: 9, 1: 19, 2: 4 | 435 | 218 | 546 |

The construction's own rejections (`ambiguous`, `clash`, `outOfBand` from a walk that folds back or a lock that
leaves too few free holds, `invalidLevel` from a walk back to a synchronizing schedule, `blocked` in band 5) are the
cost; `walk`, `untaught`, `targetFails`, `trivial`, `unsolvable`, `undecided`, `uncertified`, `overBudget`,
`noContrast` and `unverified` never occurred. The 5,000 attempts took 1.6 s on the model. Contrasts are always the
target's first listed toggle. Bands 1 and 2 never repair: their window is one tick and they have one free pendulum.

A full model compilation (`catalog.py`, mirroring `CurriculumBandFiller` and `CurriculumBandAssembly` exactly: per
band the 2 authored recipes first, then generated positions 2 … 19 with level seed `derive(S, 20 · band + position)`
and attempt seeds `derive(levelSeed, k)`, a per-band seen set) filled every band in 47, 120, 147, 171 and 354
attempts; rejections ambiguous 326, clash 255, outOfBand 147, invalidLevel 11, blocked 9, duplicate 1; 100 distinct
keys and 100 distinct fingerprints; generated medians 1, 2, 3, 4 and 6; at most 2 repair rounds; solver work at most
15, 31, 181, 151 and 807 and certificates at most 8, 16, 91, 76 and 404 per band; 20 levels with one pendulum, 40 with
two, 24 with three and 16 with four. Every entry was re-checked independently (`validate.py`: the level rules, the
`g1902` solver model, a plain enumeration of every schedule — at most 32,768 — with count 1 and fewest toggles = moves,
the certificate re-checked to 1, the witness replayed within the budget, the contrast the first listed toggle, the
digest recomputed: 100 of 100) and through the `certify` rule (`certify.py`: one solved state within depth = moves on
100 of 100; at most 7, 16, 163, 382 and 27,824 explored states per band). Idea use over the 100 levels: hold 71, lock
67, release 60, duet 49, trio 40, window 38, reach 37, dodge 21, quartet 16, cycle 13. The whole compilation took
0.44 s on the model (band 5 0.33 s).

### Ideas

Two authored levels open each band: band 1 `hold`, `release`; band 2 `lock`, `dodge`; band 3 `duet`, `window`; band
4 `trio`, `reach`; band 5 `quartet`, `cycle`. Idea use: `hold` by a witness toggle that adds a hold; `release` by one
that removes a hold; `lock` by a locked pendulum; `dodge` by a start whose `physicalJudge` is a contact; `duet` by 2
or more free pendulums; `window` by a window of 2 or more ticks; `trio` by 3 or more pendulums; `reach` by an
amplitude of 3 or more; `quartet` by 4 pendulums; `cycle` by a loop of 5 or more. An idea is introduced at the first
level of the band whose authored levels carry its tag (the band's 2 authored levels introduce its ideas together). No
band's shape can produce a later band's idea: band 1 has one pendulum, no lock and one window tick; band 2 one free
pendulum and one window tick; bands 1 … 3 at most two pendulums and amplitude 2; only band 5 has four pendulums or a
loop of 5. `untaught` therefore arises only for an authored recipe or a copy compiled in an earlier band. `cycle` is
the rarest idea (13 levels); introduction before use is required, recurrence is not.

### Input schema (proposal)

- **Manifest:** `id` (lowercase slug, "pendulum-timeglass"), `seed` (UInt64; the standard manifest uses
  0x00000a0fb0d53eea), `bands` (5 entries), `authored` (10 recipes).
- **Band:** `name` (1 … 32 characters), `count` (20), `authored` (2), `attempts` (1 … 10,000), `patterns` (non-empty,
  each 1 … 4 letters of f and l with at least one f), `loops` (non-empty, each 2 … 8), `amplitudes` within 1 … 4,
  `overlap` within 0 … 2, `margin` within 0 … 4, `ticks` within 1 … 120 with its lower bound at least the largest
  loop, `before` and `after` within 0 … 4, `mostLocked` within 0 … 3, `walk` (a range within 1 … 40), `moves` (a range
  within 1 … 12, its upper bound at most walk.upper), `slack` (0 … 10), allowed ideas; the values are the table above.
- **Manifest checks, in order** (each reason reachable): the id a lowercase slug of 1 … 64 (`manifest("id")`);
  5 shapes and 10 recipes (`manifest("shapes")`, `manifest("authored")`); per shape in band order the first field
  outside the bounds above (`shape(band:reason:)`: `name`, `patterns`, `loops`, `amplitudes`, `overlap`, `margin`,
  `ticks`, `before`, `after`, `mostLocked`, `walk`, `moves`, `slack`, `attempts`); per recipe
  (`recipe(index:reason:)`): a start equal to the hidden schedule ("start", checked before the level build, which
  would otherwise refuse it first as `startSolved`), the level at the start (id "pt-key", budget 40; the level's own
  reason code), the hidden schedule a board of that level (`isBoard`, which also checks its slot count, sorted
  distinct indices and the locked holds) that `physicalJudge` synchronizes (one reason, "target"), "slack", "idea",
  then "note". The probe is not a manifest check: it runs in the compiler's authored check
  (`recipe(index:reason: "ambiguous")`, `"uncertified"`; US5 scenario 3).
- **Authored level:** a fixed recipe (width, pendulums with pivot, amplitude, offset, direction and mark, loop,
  window, locked pendulums, hidden holds, start holds, slack), an `idea` tag and a `note`.
- **Catalog entry** (Q8): `attempt`, `authored`, `band`, `contrast` ({move, reason}), `idea` and `note` (authored
  levels), `index`, `level` (canonical JSON object), `moveCount`, `moves` (rows ["p<k>", slot]), `palette`,
  `repairs`, `slot`, `solutionCount`, `target` ({"holds"}), `tier`, `variety`, `work`, `world`; no certificate is
  stored.

### Stored catalog refusals

Every refusal is a `TimeglassCurriculumError` with reason code `r3-g19.curriculum`; the case is `resource` unless
named. The order is Photon Orchard's (`PhotonOrchardCurriculum.decode`, `StoredEntry.entry()`, `checkPositions`) with
six Pendulum Timeglass checks P1 … P6. Decode order (`decodeCatalog`): unreadable bytes or a missing schema →
`resource`; schema other than 1 → `schema(n)`; a missing or mistyped field (**P6:** `contrast` is a required field of
every entry, unlike Photon Orchard's optional one, since acceptance refuses `noContrast`) or a noncanonical seed →
`resource`. Then per entry, in this order:

1. a level that `PendulumTimeglassLevel.decode` refuses (its own order, noncanonical bytes included), or a level id
   other than `CurriculumText.levelID(prefix: "pt", index:)` of the entry's index;
2. an unknown idea;
3. a move row that names no pendulum (`PendulumTimeglassRun.pendulum(_:id:)`) or a slot outside 0 ..< loop;
   **P1:** a row of a locked pendulum;
4. a move count other than the rows' count; a target that is not a board (`PendulumTimeglassPuzzle.isBoard`);
   **P2:** a target that `physicalJudge` does not synchronize;
5. **P3:** move rows that are not exactly the entries where the start and the target differ, in
   `PendulumTimeglassRun.moves` order (the fewest toggles are the Hamming distance; any other list is longer or
   unordered);
6. a contrast whose row fails check 3 or whose reason is not the `canonicalText` of `physicalJudge` after the toggle;
   **P4:** a contrast that is not the target's first listed toggle (`PendulumTimeglassPuzzle.moves(in:)`);
7. a slot outside 0 ..< 20, a negative attempt, a negative repair count, **P5:** a repair count above 8, a solution
   count other than 1;
8. a witness that `PendulumTimeglassReplay.verify` refuses (a budget below the moves, `r03-g19-tight`; the
   `certifiedImpossible` flag, `r03-g19-cx-flag`);
9. a world other than index / 10 + 1 or a tier other than the world.

Then over the catalog: an entry count other than 100, an entry whose index is not its position or whose band
(0-based) is not index / 20, an entry whose `authored` is not (index mod 20 < 2) or whose idea and note are not present
exactly when authored → `resource`; last, a stored digest that differs from the recomputed one → `digest`. Cost per
entry: one level decode, one judgement of the target, one judgement of the contrast and one replay; no solve. Not
re-derived at load: `palette`, `variety`, `work`, `attempt` and `repairs` beyond the ranges above, and the uniqueness
proof; the host tests' byte equality with a fresh compile covers them (FR-R03G1903-010). Each of P1 … P6 is tested by
one tampered copy of the stored catalog with its digest recomputed (SC-R03G1903-007).

Impossible states, each refused or never produced:

- a catalog with fewer or more than 100 levels;
- a level whose witness does not verify, or whose toggles exceed its budget;
- a level with more than one synchronizing schedule, or whose uniqueness has no certificate;
- a level whose hidden schedule has a competitor with the same synchronizing tick that no window or lock separates;
- a level whose hidden schedule cannot be reached from its start;
- a level whose hidden schedule brings two bobs into contact or misses a mark inside the window;
- a level whose start already synchronizes or puts two bobs on one position at tick 0;
- two levels with the same "pt-key" fingerprint or geometry key (mirror and pendulum order included);
- a level that uses an idea before its introduction;
- a level marked `certifiedImpossible`.

### Nonfunctional guardrails

- Pure logic, deterministic, `Sendable` values; integers only (the one `Double` field is the variety record of the
  shared `LevelVarietyPlanner`, kept out of the digest, Q9); no clock or system random source.
- Each test case runs under 30 s on the host (measured, not asserted on CI); solver work is counted, never timed.
- **Compile cost.** The model's attempts need at most 807 work units each, the probe at most 9 solves per attempt
  (8 repair rounds), a geometry key 2 images, and the whole catalog about 840 attempts; the model compiles it in
  0.44 s. Estimated Swift times (model × 13, the Photon Orchard factor of R03-G18-03's clarify): the full compile
  about 6 s (band 5 about 4.3 s), the CI probe test (each band to 20 accepted) about 7 s (band 5 about 6 s), the
  whole-catalog proof (solve, certificate re-check, plain count over at most 32,768 schedules, plain depth, `certify`
  over at most 27,824 states) about 10 s, split per band. The implement runs measure the Swift compile per band
  (research §Tuning) and split a band into per-slot cases only if one nears 30 s.
- The stored resource is decoded once and stays under 1 MB (estimate about 70 KB: the model's 100 canonical levels
  take 24,687 bytes, and Photon Orchard's resource of the same envelope takes 74,117 bytes; the generated file's byte
  count is recorded in the plan's Tuning).
- **CI time:** the tests stay in `round03-host-tests` group c (local mirror 314.1 s at R03-G17-03; estimate with
  Wavefront Weaver's and these suites about 360 s); each new Pendulum Timeglass suite at most 60 s in the mirror log
  (a longer one is split or its probe trimmed, never its catalog proofs), each test case under 30 s, and the group-c
  mirror at most 459 s, else `PendulumTimeglass` moves to group d with a dated `ci.yml` comment and `ci-mirror-d` and
  `ci-mirror-c-r2` recorded.
- **No ads, privacy, licensing, paid content.** No advertising, analytics or identifiers; the app reads only the
  bundled resource and stores or sends nothing. Every level is generated by this code from a fixed seed or written
  as a recipe found and checked on the lead's model; no external, copied or purchased puzzle content. R03-G19 is
  premium through the shared purchase controller; this feature adds no purchase path or gate.

### Key Entities

- **Curriculum manifest:** id, seed, bands, authored recipes.
- **Band shape:** role patterns, loops, amplitude, overlap and margin ranges, synchronizing tick range, window
  widening, most locked, walk range, move range, slack, attempts, allowed ideas.
- **Authored level:** recipe, idea tag, note.
- **Catalog:** id, seed, entries, rejection totals, digest; stored as schema 1 (Q8).
- **Catalog entry:** index, band, world, tier, level, target, moves, move count, solution count, work, contrast,
  repair rounds, slot, attempt, idea and note, palette, variety.
- **Curriculum error:** `TimeglassCurriculumError` (`manifest`, `shape`, `recipe`, `exhausted`, `schema`, `digest`,
  `resource`), reason code `r3-g19.curriculum`.
- **Hidden schedule** (internal): every pendulum's holds at the solution; the probe start is it after its first
  listed toggle, the start it after the walk.

## Success Criteria *(mandatory)*

- **SC-R03G1903-001**: The catalog holds 100 levels, 20 per band, and 100% of witnesses verify within their level's
  budget.
- **SC-R03G1903-002**: 100% of levels have exactly one synchronizing schedule, each proven by a certificate re-checked
  to a count of 1; on 100 of 100 levels an exhaustive count over every schedule finds exactly that one, and an
  independent breadth-first search from the start reaches it in exactly the stated number of toggles and finds no
  other synchronizing schedule within that depth (model: 100 of 100, at most 32,768 schedules and 27,824 explored
  states).
- **SC-R03G1903-003**: 0 duplicate "pt-key" fingerprints and 0 duplicate geometry keys among the 100 levels; a
  mirrored copy, a copy with its pendulums relisted in reverse order and a copy with both of authored 7 are each
  refused `duplicate` in band 4 and `untaught` in band 3 (model: three new fingerprints, one key, one solution and 4
  moves each).
- **SC-R03G1903-004**: Every platform the catalog runs on (the host and both supported iOS runtimes) loads the same
  catalog: its digest matches the pinned value on 3 of 3, and compiling twice gives identical bytes.
- **SC-R03G1903-005**: The first 2 levels of each band are its authored levels in order; 0 levels use an idea before
  its introduction.
- **SC-R03G1903-006**: Within each band the generated levels' move counts never decrease, and the median move count
  of each band's 18 generated levels rises strictly from band 1 to band 5 (model: 1, 2, 3, 4, 6).
- **SC-R03G1903-007**: At least 6 invalid inputs are refused with `r3-g19.curriculum`, 1 unfillable band fails with
  its index and rejection counts, and the 3 counterexamples below are each caught as stated; each of the six Pendulum
  Timeglass decoder checks refuses one tampered copy of the stored catalog whose digest was recomputed.
- **SC-R03G1903-008**: The host and simulator tests pass; the CI job runs them; the VisualCore API baseline is
  unchanged and every R03-G19-01/02 pin is unchanged; the reference regression passes 7 of 7; the group-c mirror stays
  at most 459 s or `PendulumTimeglass` is moved to group d by the procedure above.
- **SC-R03G1903-009**: For 100% of the probe test's drafts the draft run helper equals `PendulumTimeglassRun.positions`
  of the probe level over ticks 0 … T, and for 100% of accepted levels the repair left the hidden schedule
  synchronized at its drafted tick and the walked start reaches it by the witness.

Evidence oracles (named here so the criteria stay outcomes): SC-R03G1903-002 by
`PendulumTimeglassReplay.verifyCertificate`, `TimeglassSolverFixtures.plainCount` (every schedule judged by the plain
`TimeglassFixtures.plainJudge`), `TimeglassSolverFixtures.plainNearestDepth` and `PuzzleValidator.certify` with the
`.goal` promise and depth = moves (FR-R03G1903-006); SC-R03G1903-004 by the host run and the simulator runs on iOS
27.2 and iOS 26.5 (exit gates); SC-R03G1903-009 by `TimeglassFixtures.plainPositions`, `physicalJudge` of the hidden
schedule after the repair and `PendulumTimeglassReplay.verify` of the witness.

### Model predictions (for the tests; the Swift values are the evidence)

- Authored recipes 1 … 10: the moves, budgets, witnesses and contrasts of the table above; solution count 1; solver
  work and certificate entries as listed there.
- Authored fingerprints of the "pt-key" level at budget 40 (the model's canonical encoding gives the pinned Swift
  fingerprints of all 10 committed R03-G19-01 fixtures, so the tests may compare): authored 1 d0348ab8d7025097552e…,
  authored 7 f7543b6da48172052fc4…; the stored pt-001 fingerprint 98291b89a05141fc915f….
- Generated levels: for a Swift compiler that follows Q2 exactly, every line of the digest and the digest itself
  (Q9); the tests pin the Swift values by the RECORD rule, and the lead compares them with the model's. The catalog's
  first generated slot (position 2) is accepted at attempt 0, 4, 7, 7 and 0 in bands 1 … 5 (model).
- First drafts (pinned by the compiler tests as model values): attempt 0 of position 2 in each band, from
  `SeededRandom(derive(derive(S, 20 · band + 2), 0))`, band 0-based; draws counted as `next()` calls.

| Band | Level seed | Width, loop | Pendulums (hidden) | Window | Hidden | Draft draws | Verdict | Attempt draws |
|---|---|---|---|---|---|---|---|---|
| 1 | cfb47b34f494ec1b | 6, 2 | (2,2,−2,+1,0) | 10 … 10 | 0\|0 | 11 | accepted (1 move, 0 repairs) | 13 |
| 2 | 4781a47fd42d45a1 | — | — | — | — | 16 | clash | 16 |
| 3 | 534c05b63edc8d03 | 7, 4 | (1,1,0,−1,1); (3,2,+1,+1,3) | 4 … 5 | 0,1\|0\|0\|0 | 16 | ambiguous | 16 |
| 4 | 2a7c8338b6c05200 | — | — | — | — | 21 | clash | 21 |
| 5 | 97ef41fba18f5934 | 21, 5 | (3,2,−2,+1,4) L; (7,3,+3,−1,10); (12,2,−1,−1,11); (16,3,−1,−1,16) | 5 … 5 | 1,2\|0,1,2\|1,2\|0,1,2\|1,2 | 30 | accepted (9 moves, 0 repairs) | 40 |
- Counterexamples: the values of the section below.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the catalog is a pure function of the manifest and authored levels; its digest is pinned on 3
  platforms. Each level's witness replays through `PendulumTimeglassReplay`.
- **Invalid input:** a bad manifest or authored level is refused with a typed error before any generation.
- **UI behaviour:** none in this feature, so UX clarity, accessibility and GLSL3 portability do not arise here (no
  view, no shader). R03-G19-04 and R03-G19-05 render levels and own the GLSL checks; later features show the
  catalog, teaching notes and progress and own their UX and accessibility checks.
- **Limits:** 100 levels; at most 10,000 attempts per level; solver work budget 4,000,000 per solve; certificates at
  most 65,536 entries; at most 8 repair rounds; 2 key images; levels within the ranges of R03-G19-01 (width 2 … 24,
  1 … 4 pendulums, amplitudes 1 … 4, loop 2 … 8, horizon 1 … 120, budget 1 … 40); the model catalog uses widths up
  to 23, amplitudes up to 3, loops up to 5, horizons up to 12 and budgets up to 11.

## Counterexamples (real cases the compiler must catch)

Each was reproduced on the exact model of the committed rules (2026-12-25; `cx.py`, `cx.json`); the compiler tests
reproduce them with the Swift solver. Counterexample 3 uses committed R03-G19-01/02 test levels (`TimeglassFixtures`,
`TimeglassSolverFixtures`) and a seeded draft; 1 is a new compiler test level and 2 a seeded draft (proposal).

1. **A competitor no window or lock separates.** `r03-g19-cx-slot` (width 7, loop 3; one free pendulum (3, 3, 0, +1)
   with mark 6; window 4 … 4; hidden holds "-|0|-"). Holding slot 1 or slot 2 leaves the bob moving on ticks 0, 2, 3
   or 0, 1, 3: three steps either way, so both schedules put it on 6 at tick 4. The probe start "0|0|-" does not
   synchronize; the probe solves from the hidden schedule: `trivial` with solution count 2 ("-|-|0" and "-|0|-"),
   work 15 and a certificate of 8 entries. The competitor "-|-|0" syncs at tick 4 like the hidden one, the window
   cannot narrow, and one free pendulum cannot be locked: `ambiguous` in every band (as an authored recipe
   `recipe(index:reason: "ambiguous")`).
2. **Bobs that meet before the alignment.** The first draft of the catalog sequence refused for a clash: level index
   22 (band 2, position 2), attempt 0: width 8, loop 3, T 9; p0 (3, 2, 0, −1) free and p1 (5, 1, 0, −1) locked with
   holds "-|-|1" (p1 held in slot 2), p0's hidden class "none". The draft run reads positions (3,5), (2,4), (1,5),
   (2,5), (3,6), (4,5), (5,5) at ticks 0 … 6: both bobs on 5 at tick 6 < T, so the draft is `clash` before any level
   exists (no mark could make the hidden schedule synchronize without a contact first).
3. **A walk that folds back, a dishonest flag, an empty budget.** Level index 24 (band 2, position 4), attempt 4:
   width 4, loop 3, window 7 … 7, p0 (1, 1, 0, −1) locked, p1 (2, 1, 0, −1) free, hidden "0,1|0,1|0,1", probe
   `settled`; the 3-step walk toggles p1 s2, p1 s1, p1 s2, so the start "0,1|0|0,1" is 1 toggle from the target (p1
   s1) and the acceptance is `outOfBand` against band 2's moves 2 … 4 (not `walk`, not a move-count mismatch).
   `r03-g19-cx-flag` (`r03-g19-cx-after`'s data flagged `certifiedImpossible`) is solved in 2 toggles (target "1|0",
   solution count 1, `contradictsFlag` true) and refused as `unverified` (the commit ends `impossible`); unflagged at
   budget 40 it is `outOfBand` against band 3's moves 3 … 5. `r03-g19-tight` (budget 1) needs 2 toggles (target
   "0,1|-"): the acceptance replayed at its own budget 1 is `unverified`, the same data at budget 40 is `outOfBand`
   against band 3's moves 3 … 5, and the decoder refuses a stored entry carrying it (`resource`). The compiler never
   sets the flag and always stores budget = moves + slack.

## Rejection as a duplicate

The feature is rejected if `PendulumTimeglassCore` already holds a level catalog or compiler. It does not: `Core/`
holds Level, Play, Puzzle, Replay, Run and Solver only, and `Package.swift` declares no resources for
`PendulumTimeglassCore` (checked 2026-12-25 at commit 66b76c12f; none of the proposed type names occurs under
`Packages/` or `Apps/`). It is also rejected if it would add a second solver, a second judgement, a second acceptance
verdict, a second walk, a second catalog format beside R03-F07's records, or copy any of the shared band assembly,
filler, repair, manifest check, competitor pick, idea gate, key, curriculum text and envelope instead of calling them.
The draft run helper (`draftPositions`, Q2) is not a second run: it is the run's own step over the same shared
primitives (`ShuttleStep.stepped()`, `TimeglassSchedule.isHeld`, `BodyContact.first`), used where no level exists
yet (the marks are its output), and the tests require it equal to `PendulumTimeglassRun.positions` of the probe level
on every probe-test draft and every catalog level.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the pinned catalog digest on both runtimes.
- The VisualCore API baseline is unchanged (`check_public_api.py`); `documented-decls` and `documented-api` pass for
  `Packages/ExperiencesRound03/PendulumTimeglass`; `type-check-scan` shows no long type check in a new file.
- The reference regression in two chunks passes.
- A hosted CI run of the resource commit passes (the new resource and the compilation time); the local group-c
  mirror (or group d after a move) is recorded under 540 s.
- The gate is sealed and recorded; README.md and `docs/automatedtesting.md` are updated with the record.
- Evidence types: exact command exit (every check through `migration_ledger.py run-check`), independent replay
  proof (certificate re-check, the plain schedule count, the plain breadth-first depth and `certify` on all 100
  levels, witness replay), source hash (the commit each check ran on, the pinned catalog digest) and simulator
  xcresult (iOS 27.2, 26.5). The final render screenshot belongs to R03-G19-04/05 and signed device samples to the
  device campaign after ImplementationLock-100; no figure here is a device measurement, and no box is ticked on a
  Markdown checkbox alone.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassCompiler.swift`: band shapes, the seeded draft
  with its hold classes and draft run helper, the clash test, the probe and window-and-lock repair, the walked start,
  the geometry key, the ideas and the acceptance call.
- `Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassCurriculum.swift`: the manifest and the catalog
  with its digest and decoder (`TimeglassCurriculumManifest`, `TimeglassBandShape`, `TimeglassRole`,
  `TimeglassRecipe`, `TimeglassIdea`, `TimeglassCurriculumEntry`, `TimeglassCurriculumError`,
  `PendulumTimeglassCurriculum`); `PendulumTimeglassCurriculum+Authored.swift` beside it: the 10 authored levels.
- `Packages/ExperiencesRound03/PendulumTimeglass/Core/Resources/PendulumTimeglassCurriculum.json`: the stored catalog.
- `Packages/ExperiencesRound03/PendulumTimeglass/CoreTests/PendulumTimeglassCompilerTests.swift`,
  `PendulumTimeglassCurriculumTests.swift` (with the non-failing RECORD helper of Q9) and
  `PendulumTimeglassProbeTests.swift` (the generator per band, the `writeCurriculum` case behind
  `VC_WRITE_CURRICULUM=1`).
- `Packages/ExperiencesRound03/Package.swift`: modify (the resource of `PendulumTimeglassCore`).
- `.github/workflows/ci.yml`: no change expected; modified only by a group-d move.

## Assumptions

- 100 levels (not 96) are chosen; the contract allows either.
- The catalog is compiled in the test target and stored as a verified JSON resource, as the earlier games do.
- Uniqueness means one synchronizing schedule in the whole space of free holds (not only among reachable schedules):
  every schedule is reachable here, so the two coincide; the solver counts the whole space and certifies it.
- The `probe` check of implement (`VC_PROBE_FULL=1`, 1,000 attempts per band) measures solver work, attempts and
  compile time per band on the Swift compiler and may narrow the ranges (never widen them).
- Synchronization is one tick inside the window, as decided at R03-G19-01; the archive's "held for 5 fixed ticks" is
  not a rule of the committed code and is not reintroduced here. Three pendulums ("three moving pendulum shadows")
  appear from band 4; bands 1 … 3 teach with one and two, and band 5 adds a fourth (the rules allow 1 … 4).
- Amplitude 4, loops above 5 and more than 3 free pendulums (allowed by R03-G19-01) are not used by the catalog: band
  5 keeps the archive's first-world cap of 3 controls (Q6), and on the model amplitudes 3 … 4 in band 5 were mostly
  `blocked` (the line exceeds 24; 342 of 400 drafts, `tune5c.py`). A later backlog band may use them.
- The math foundation's "state[k+1]=F(state[k],actions[k])" is the committed R03-G19-01 run (one shared shuttle step
  per unheld bob per tick); "snapshot every 120 ticks and hash canonical state" is the horizon of at most 120 ticks
  and the readout hash; "bounded time-expanded search with cycle memoization" is the R03-G19-02 solver with its
  whole-loop memo and certificate.
- Public type names carry the `Timeglass` prefix of the committed `TimeglassSchedule`, `TimeglassToggle` and
  `TimeglassWitness`; none of the proposed names occurs anywhere under `Packages/` or `Apps/` (checked 2026-12-25).
- Source provenance: the product intent, the math foundation, the solver basis and the feature contract are quoted
  from the archived R03-G19 design (round3.md §19, line 20273) and its R03-G19-03 prompt (line 20502); the per-world
  caps from §5.19.5 (line 20299); the manifest seed and the world and tier mapping from the archived 100-row manifest
  (§5.19.8, lines 21093 … 21192); every rule fact from the committed R03-G19-01/02 sources; every number above from
  the model scripts named in the clarifications.
- Teaching notes are short English strings; localization follows the app's shared string handling later.
- Wavefront Weaver's curriculum (R03-G18-03) shares group c's headroom; whichever gate's mirror first passes 459 s
  moves its own game.
