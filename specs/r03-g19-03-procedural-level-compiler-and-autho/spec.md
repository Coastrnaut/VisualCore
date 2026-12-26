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
     (1 held); a free one draws its class `int(0 … 3)`: none, slots 0 ..< r, slots r ..< loop, every slot (when
     r = 0, class 1 holds nothing and class 2 every slot; the draw is still made).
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
     `ambiguous(goal: the hidden domain vector, solutions: the certificate's solutions)`; no certificate: `uncertified`;
     `solved`: `targetFails`; `unsolvable`: `unsolvable`; `undecided`: `undecided`. Domain vectors are
     `PendulumTimeglassRun.domainSizes` order (per free pendulum in index order, per slot, 1 held). The repair, against
     the competitor of `CurriculumDraw.competitor` with synchronizing tick c (the hidden schedule's is h: T, or an
     earlier window tick at which every bob already stands on its mark): c < h narrows the window's first tick to c + 1;
     c > h narrows its last tick (and the horizon) to c − 1; c = h locks the first free pendulum whose holds differ from
     the competitor's (its hidden holds become level data) while the locked pendulums are fewer than the band's "Most
     locked" and two or more pendulums are free; otherwise nil (the shared `ambiguous`). The repair keeps the hidden
     schedule synchronized at h and removes the competitor. c and h are read without a level, since a synchronizing
     probe start has none (the initializer refuses it): the competitor's schedule comes back from its domain vector
     through the level-free `schedule(_:values:)`, the hidden vector is `goal`, and both ticks are `draftJudge` ticks
     (the level-free helpers below).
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
  - **Level-free judgement and domain vectors** (internal; plan research D3): `draftJudge(recipe, s)` scans ticks
    0 … window last over `draftPositions` (the first `BodyContact.first` gives `contact`, else the first window tick
    with every bob on its mark gives `synced`, else `unsynced`; never `impossible`: the run's own judgement order);
    `goal(recipe)` and `values(recipe, s)` give a schedule's domain vector in `PendulumTimeglassRun.domainSizes`
    order, and `schedule(recipe, values:)` is the inverse (locked pendulums at their hidden holds). They exist because
    the repair needs the competitor's tick c also when the probe start synchronizes and no probe level exists. The
    tests require, on every probe-test draft and catalog recipe whose probe level builds, `draftJudge` equal to
    `PendulumTimeglassRun.physicalJudge(probeLevel, s)` for the hidden schedule and every certificate solution,
    `goal` equal to the run's vector of the hidden schedule and `schedule(recipe, values: v)` equal to
    `PendulumTimeglassRun.schedule(probeLevel, values: v)`; and on every draft whose probe start synchronizes,
    `draftJudge(recipe, probeStart)` is `synced` (the reason the level refused it).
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
    helper and its level-free judgement (built only of shared primitives), the window-and-lock repair, the ideas and the
    key's image layout with its line mirror. A "mirror a line" helper has no second user: the earlier line games of
    round 3 key by other means, and the next consumer would need its own image layout anyway.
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
    1a6bfd925a7e67c4f67e0becf22c8c309ad59a30cc99d5bb7df829aae4411a6b (model, with band 3's "Most L" 0 of the clarify
    session; 4ae3d207… at specify). A Swift digest that differs is a finding for planning (a draw-order or model
    difference to trace, by the probe write path of the clarify session), not a reason to change the catalog.
  - RECORD rule: the digest pin reads "RECORD" until the `resource-write` run writes the resource and two host runs
    agree on its digest; while it reads "RECORD" a curriculum-test helper prints `PROBE curriculum-digest <value>` and
    does not fail (the shared `TimeglassFixtures.checkPin` records an Issue on "RECORD", so the digest does not use it);
    the lead pins it before the simulator runs, and the gate is not sealed with a "RECORD" pin. Every other pin of this
    feature is a model value from the start and goes through `TimeglassFixtures.checkPin`.
  - **Rejected:** pinning the model's digest before the Swift compiler runs; a digest over the stored bytes (the
    variety's JSON numbers would enter it).

### Session 2026-12-25 (clarify; decisions recorded autonomously)

Five questions, each answered with the recommended option under the owner's standing delegation. The facts were read
from the committed code at commit 1bc82161f (no Pendulum Timeglass, VisualCoreSimulation or `ci.yml` change since
66b76c12f): `SeededRandom` (`Equatable`; `int(_ r: ClosedRange<Int>) -> Int` mutating, span = upper − lower + 1,
limit = UInt64.max − UInt64.max % span, `next()` repeated while the value is at least the limit, result lower +
value % span), `SeedDerivation.derive(_:index:)`, `PuzzleWalk.walk(_:from:steps:random:)` (per step the listed moves
whose `apply` is non-nil and whose result is not the state before the last move, one `int(0 … count − 1)` per step,
nil when a step keeps none), `CurriculumBandFiller.fillOne`, `CurriculumDocument.decoded(_:schema:)` and
`decodeCatalog` (the document, then the game's build, then the digest), `PhotonOrchardCurriculum.decode` with its
`StoredEntry.entry()` (the stored level object re-encoded with `CanonicalJSON` and read by the level's own decoder)
and `checkPositions`, `PendulumTimeglassLevel.decode` (refuses bytes other than its canonical form),
`PendulumTimeglassRun.moves` and `domainSizes`, and `.github/workflows/ci.yml` (`PendulumTimeglass` in
`round03-host-tests` group c). The model was rerun beside the specify scripts: `clarify_seeds.py`,
`clarify_band3.py`, `clarify_budget.py` and `clarify_draws.py` (outputs in the model directory). One answer changes
generation (band 3's "Most L" 1 → 0, the second question); the model's `compiler.py` carries it, and `catalog.py`,
`probe.py`, `validate.py`, `certify.py`, `firstdrafts.py`, `dup.py` and `cx.py` were rerun: the model digest is now
1a6bfd925a7e67c4f67e0becf22c8c309ad59a30cc99d5bb7df829aae4411a6b (specify: 4ae3d207…, its outputs kept as
`specify-*` files); the authored recipes, first drafts, duplicate copies and counterexamples are unchanged.

- Q: Is band 5's acceptance of about 3 % enough for 2,000 attempts per level, or must band 5 be reshaped or the
  bound raised? → A: Kept: band 5's shape and 2,000 attempts per level in every band stay as specified; the margin
  below is recorded, and the CI budget and its move procedure are unchanged.
  - **Acceptance and tail.** The 1,000-attempt probe accepts 32 in band 5 (3.2 %); the catalog fills band 5's 18
    slots in 354 attempts (5.1 %). A slot exhausts 2,000 attempts with probability (1 − p)^2,000: about 10^−28 in
    band 5, about 10^−38 in band 3 (p = 4.3 % after the next answer) and below 10^−97 in bands 1, 2 and 4.
  - **Worst slot.** The standard manifest needs at most 5, 33, 93, 31 and 51 attempts for any generated slot of
    bands 1 … 5. Over 60 alternative manifest seeds `derive(S, index: 5000 + j)` the worst slot needs 16, 37, 138, 66
    and 206 attempts, the whole catalog at most 1,833 (band 5 300 … 1,092) and 1.0 s on the model, and every seed
    fills every band (`clarify_seeds.py`): the bound is 9.7 times the worst slot seen.
  - **Time** (model × 13, the Photon Orchard factor of R03-G18-03's clarify; `clarify_budget.py`): the full compile
    0.43 s → about 6 s (band 5 0.31 s → about 4 s, band 3 0.06 s → about 1 s); the CI probe test, each band from
    `derive(0x1903 ^ band, k)` until 20 accepted (56, 128, 539, 213 and 546 attempts), 0.62 s → about 8 s (band 5
    about 6 s); the whole-catalog proof about 10 s; with the compiler and decoder cases about 27 s of new tests. The
    group-c mirror: 314.1 s (`R03-G17-03.ci-mirror-c`) + Wavefront Weaver's about 21 s + these about 27 s ≈ 362 s,
    97 s under 459 s. A band-5 slot that used all 2,000 attempts would take about 22 s in Swift (0.83 s per 1,000
    model attempts), still under the 30 s case limit; the standard manifest's worst takes 51.
  - **Rejected:** raising the bound (no slot comes near it; FR-R03G1903-009's ceiling of 10,000 stays the shape
    check); reshaping band 5 (narrower ticks, loops or amplitudes would change every band-5 line and the digest with
    no failure seen; amplitudes 3 … 4 and loops above 5 were mostly `blocked`); lowering the bound (a manifest with
    another seed would lose margin, and an unused bound costs nothing).
- Q: Band 3 ("two-hands") ends 10 of its 18 generated levels with one free pendulum after a lock repair; keep that
  with honest wording, or require two free pendulums after the repair? → A: Require two: band 3's "Most L" is 0
  (specify: 1), so no band-3 repair locks a pendulum, and a competitor with the hidden synchronizing tick is
  `ambiguous` there. This narrows the shape (allowed after specify) and changes generation and the model digest.
  - **Why.** With "Most L" 1 a band-3 level with a lock has a band-2 shape (one free and one locked pendulum):
    10 of 18 lacked `duet`, pt-048 used no band-3 idea at all (hold, lock), and under 1 of 60 alternative manifest
    seeds (`derive(S, index: 5024)`) a band-3 lock repair reproduced a band-2 level's geometry key (pt-040 and
    pt-045), so `joinBands` refused the whole compilation (`clarify_seeds-v1.json`). With "Most L" 0 every band-3
    level has two free pendulums (`duet` on 18 of 18, `window` on 13), the keys of bands 2 and 3 differ by their
    locked flags, and 0 of 60 seeds fail.
  - **Cost** (`clarify_band3.py`, `probe.py`, `catalog.py`): band-3 probe acceptance 120 → 43 in 1,000 (12.0 % →
    4.3 %; ambiguous 604, clash 329, outOfBand 24; moves 3: 29, 4: 9, 5: 5; repair rounds 0: 25, 1: 17, 2: 1;
    attempts to 20: 162 → 539); the catalog's band 3 needs 427 attempts (specify: 147); 13 of the 100 digest lines
    change (pt-044, pt-045, pt-047 … pt-051, pt-053, pt-054, pt-056 … pt-059; the 8 band-3 levels that had two free
    pendulums are kept); bands 1, 2, 4 and 5 are unchanged; digest 4ae3d207… → 1a6bfd92…; `validate.py` 100 of 100,
    `certify.py` 100 of 100 (explored states at most 7, 16, 163, 382 and 27,824, unchanged).
  - Bands 4 and 5 keep their lock repairs: their pendulums stay three or four (the "three shadows" of band 4 count
    pendulums, not free ones). A band-4/5 key collision stays possible in principle (band 5's three-pendulum levels
    at loop 4); none occurred in 61 manifests, and `joinBands` still refuses one.
  - **Rejected:** keeping "Most L" 1 with honest wording (truthful, but band 3 would teach band-2 levels under a
    band-3 name, and one manifest in 60 fails to compile); a lock only when two free pendulums remain (band 3 has two
    pendulums, so it equals "Most L" 0); a seen set across bands in the filler (a change to the shared
    `CurriculumBandFiller`, and the band-2-shaped levels would remain).
- Q: Which success criteria still name test oracles, reason codes or runtimes, and how do they read as outcomes?
  → A: SC-R03G1903-003, 007, 008 and 009 are restated as outcomes a player or curriculum author observes, their
  counts kept; every oracle, reason code, tool and runtime moves to "Evidence oracles" beside the criteria (SC-001,
  002, 004, 005 and 006 already read as outcomes).
  - SC-003: no level is a mirrored or relisted copy of another, and authored 7's three copies are refused as
    repeats in its own band and as teaching too early in band 3. SC-007: every bad manifest, authored recipe,
    unfillable band and tampered stored catalog fails closed with a report naming the first bad value or the band
    and its rejection counts. SC-008: the curriculum changes no earlier behaviour (rules, solver, replays, shared
    API, reference images) and its checks run on every change within the CI time budget. SC-009: the positions the
    compiler drafts are the positions the game runs, and every accepted level still synchronizes at its own
    synchronizing tick h (checklist: T or an earlier window tick) and is reached from its start by the witness.
  - **Terminology** (archive wording against the committed rules; used in the criteria and in "Assumptions"):
    "held for 5 fixed ticks" is not a rule: a timeglass synchronizes at the first tick inside its window at which
    every bob stands on its mark (R03-G19-01). "Three shadows" names band 4 and authored 7 (`trio`: three or more
    pendulums), not every level: band 1 has one pendulum, bands 2 and 3 two, band 4 three, band 5 three or four.
    "Snapshot every 120 ticks" is the horizon of at most 120 ticks, whose whole run one `readoutHash` covers; there
    is no periodic snapshot (the catalog's horizons are at most 12).
  - **Rejected:** keeping the oracle names in the criteria (the checklist item "technology-agnostic" would be
    ticked on a reading, not on the text); dropping the counts (the criteria would no longer be measurable).
- Q: Which exact draw order does the catalog digest depend on, and how is the Swift port checked against the
  model? → A: The sequence below is normative for Q2; the port is checked by the five first-draft pins with their
  draw counts, and the resource-write run compares its digest and every digest line with the model's.
  - **Draws of one attempt**, each one `SeededRandom.int(_:)` call, one draw even when the range or list holds one
    value (from `compiler.py` `draft` and `finish`):
    1. the pattern index `int(0 … patterns − 1)`; 2. the loop index `int(0 … loops − 1)`; 3. T `int(ticks)`;
    4. per pendulum k in index order: A `int(amplitudes)`; for k = 0 the margin `int(margin)`, else the overlap
       `int(overlap)`; the offset index `int(0 … offsets − 1)` (`blocked` before this draw when the list is empty);
       the direction index `int(0 … directions − 1)` (one or two entries);
    5. the right margin `int(margin)` (`blocked` after it when the width exceeds 24);
    6. per pendulum in index order: a locked one `int(0 … 1)` per slot ascending, a free one its class `int(0 … 3)`;
    7. no draw for the clash test and the marks (`clash` ends the attempt here);
    8. `int(before)`, then `int(after)` (bands 1 and 2 draw them from 0 … 0);
    9. no draw in the probe and the repair, every round included;
    10. the walk length `int(walk)`, then one `int(0 … kept − 1)` per walk step (`PuzzleWalk.walk`);
    11. no draw in the level build, the solve, acceptance, the idea gate, the key or the duplicate check.
    A full draft takes 3 + 4 · pendulums + 1 + (free pendulums + loop · locked pendulums) + 2 draws (a `clash` 2
    fewer), and an attempt that reaches the walk adds 1 + the walk length (model: band 1 11 and 13, band 5 30 and
    40; `clarify_draws.json` lists every draw's range and value for the five first drafts).
  - **Orders read without drawing:** domain vectors and certificate solutions in `PendulumTimeglassRun.domainSizes`
    order (free pendulums ascending, slots ascending, 0 unheld before 1 held; odometer order, the last slot
    fastest), the competitor the first solution other than the hidden vector; walk moves in
    `PendulumTimeglassRun.moves` order (free pendulums ascending, slots ascending); seeds the filler's (level seed
    `derive(S, index: 20 · band + position)`, band 0-based; attempt k `SeededRandom(seed: derive(levelSeed, index:
    k))`); generated levels sorted by (moves, "pt-key" fingerprint at budget 40 as lowercase hex text).
  - **Draw counts are `next()` counts.** Every `int` call of the 5,000 probe attempts consumed exactly one `next()`
    (100,426 of 100,426, `clarify_draws.py`; the spans are at most 12, so a repeat has probability below 2^−60). The
    compiler tests check a draft's draw count n by comparing its generator with a fresh `SeededRandom` of the same
    seed advanced n `next()` calls (`SeededRandom` is `Equatable`).
  - **Port check.** The five first-draft pins ("Model predictions": draft draws 11, 16, 16, 21 and 30, attempt
    draws 13, 16, 16, 21 and 40, verdicts accepted, clash, ambiguous, clash and accepted) depend only on
    `SeededRandom` and the steps above; a mismatch is traced to its first differing draw and the port or the model
    is corrected by the spec text, never re-pinned untraced.
  - **Probe write path.** Under `VC_WRITE_CURRICULUM=1` the `writeCurriculum` case of `PendulumTimeglassProbeTests`
    compiles the whole catalog, writes the resource and prints `PROBE curriculum-digest <value>`, then `PROBE
    curriculum-model-digest equal` or `PROBE curriculum-model-digest differ` (against the model digest 1a6bfd92…, a
    constant of the test file labelled a model expectation; never a pin, never failing), then one `PROBE
    curriculum-line <index> <line>` per entry (index 0 … 99; the line exactly "<fingerprint> <moveCount> <target
    line>" of Q9). On `differ` the lead runs, in the model directory, `grep '^PROBE curriculum-line ' <log> | cut
    -d' ' -f4- | diff - <(tail -n +2 digest-lines.txt)` (the file's first line is the catalog id); the first
    differing line names the entry (band index / 20, its stored slot and attempt), and the first-draft pins and
    `clarify_draws.json` locate the draw. A difference is a planning finding, not a reason to change the catalog;
    the stored pin follows the RECORD rule of Q9. Without the variable the case returns at once.
  - **Rejected:** counting draws through a wrapper generator (a second random source beside `SeededRandom`);
    leaving the draw-free steps unstated (a port could add a draw in the probe or the repair and shift every later
    attempt); pinning the model digest as the stored digest before the Swift run (the RECORD rule).
- Q: Which refusals does the stored-catalog decoder make, in which order, and which tamper reaches each? → A:
  Seventeen refusals D1 … D17 in the order of "Stored catalog refusals" (the Photon Orchard order with the six
  Pendulum Timeglass checks P1 … P6 inside it), each a `TimeglassCurriculumError` with reason code
  `r3-g19.curriculum`, `resource` except D2 `schema(n)` and D17 `digest`; the first failing check decides. Each has
  at least one named tamper of a copy of the stored catalog (30 in all) with its digest recomputed (D17 excepted),
  and the decoder tests expect its case; P1 … P6 are among them, as SC-R03G1903-007 requires.
  - Document (D1 … D4): unreadable bytes, another schema, a missing or mistyped field (P6: `contrast`), a
    noncanonical seed. Per entry in stored order (D5 … D13): the level and its id, the idea, the move rows (P1), the
    move count, board and synchronizing target (P2), the rows as the exact difference (P3), the contrast (P4), the
    counts (P5), the witness replay within the budget, the world and tier. Catalog (D14 … D17): the entry count, the
    index and band, the authored flag with idea and note, the digest.
  - Correction of the specify text: the stored level object is re-encoded with `CanonicalJSON` before
    `PendulumTimeglassLevel.decode` reads it, so spacing or key order in the file never reaches the level decoder;
    its "noncanonical" refusal is reached by an extra key in the level object.
  - **Rejected:** re-solving or re-certifying at load (solver work at launch; the tests do it); checking the digest
    before the entries (a tampered entry whose digest was recomputed must still be refused by its own check); an
    optional contrast (acceptance refuses `noContrast`, so every compiled entry has one).

### Checklist amendments (2026-12-25)

Made while the `curriculum` checklist was evaluated; the model digest is unchanged (no draw changes):

- The probe's `invalidLevel` argument names distinct start positions (no `startContact`), not distinct pivots: the
  committed initializer has no distinct-pivot rule (`PendulumTimeglassLevel` checks tracks, offsets, directions,
  marks and the tick-0 contact).
- A synchronizing probe start has no level, so the repair reads c and h through the level-free `draftJudge`,
  `goal`, `values` and `schedule(_:values:)` (Q2 step 7 and its helper bullet; plan research D3), required equal to
  the run wherever the probe level builds.
- The shape checks narrow `before` (upper bound at most `ticks`' lower bound) and `after` (`ticks.upperBound +
  after.upperBound ≤ 120`) so the probe's `invalidLevel` is unreachable for every valid shape (§Input schema); the
  standard shapes satisfy both, and the model keeps digest
  1a6bfd925a7e67c4f67e0becf22c8c309ad59a30cc99d5bb7df829aae4411a6b.
- `plainNearestDepth` runs on every level, up to 32,768 schedules, over the unlimited `plainDepths` (FR-R03G1903-006,
  cost stated); `certify`'s budget is stated.
- SC-R03G1903-009 and Q2 step 7 name h as the hidden schedule's own synchronizing tick, T or an earlier window tick
  (model: 5 of 90 generated catalog levels and 18 of 720 probe acceptances synchronize before T), not "its drafted
  tick".
- Bounds: at most 32,768 certificate entries (tiling the schedules) and at most 65,535 search nodes, against the
  limits 65,536 and 4,000,000 (Edge Cases, limits).
- Band 5's Space lower bound is 16 (drafts after the repair, as band 4's 8); band 1's overlap is 0 … 0; hold classes
  at r = 0 are stated; authored recipes are not checked against the band shape (Edge Cases); the out-of-scope UI and
  GLSL checks are explicit.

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
  314.1 s (`R03-G17-03.ci-mirror-c`, Pendulum Timeglass's 108 rule and solver tests included, its slowest suite 18.4 s),
  and 357.4 s at R03-G18-03 with Wavefront Weaver's curriculum suites (`R03-G18-03.ci-mirror-c`). Pendulum Timeglass
  stays in group c (clarify: about 27 s of new tests estimated; the mirror about 384 s, analyze). Each new suite stays
  at most 60 s in the mirror log; only the probe's write path compiles the whole catalog; each band is recompiled once
  per process; the CI probe test stops each band at 20 accepted; no test case reaches 30 s; past 459 s the game moves to
  group d by the R03-G17-03 procedure.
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
  (`startSolved`), counted as `invalidLevel` (model: 9 in the catalog compilation, 46 in 5,000 probe attempts; the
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
  whose "Most locked" is reached (band 3 at once: its "Most L" is 0): rejected as `ambiguous`.
- **A candidate whose certificate would exceed 65,536 entries** (`PendulumTimeglassSolver.certificateLimit`): cannot
  occur in the standard shapes: at most 15 binary variables (3 free pendulums on a loop of 5), so at most 2^15 =
  32,768 certificate entries (its dead ends and solutions tile the 32,768 schedules) and at most 2^16 − 1 = 65,535
  search nodes, the solver's work (counterexample 1's 3 variables: 8 entries, work 15); the model catalog's largest
  certificate has 404 entries and its largest work is 807. `uncertified` stays a guarded reason, and uniqueness is
  never accepted without a certificate.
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
- **An authored level outside its band's move range or drawn shape:** allowed; authored levels are checked against
  the R03-G19-01 rules, moves 1 … 12 with their own slack, the idea gate and the seen set, never against the band
  shape (authored 7's pattern "llf" is not among band 4's patterns; its two locks are within band 4's "Most L" 2).
- **An authored level that fails any check:** compilation is refused; authored levels are never skipped.
- **Seed 0 or the largest seed:** valid; seeds are full 64-bit values.
- **A stored catalog with another schema, entry count or digest:** refused (`schema(n)`, `resource`, `digest`; Q8);
  the app never loads a partial or tampered catalog.
- **Which reasons a test reaches.** Reached: `blocked`, `clash`, `invalidLevel` and `outOfBand` (seeded drafts of the
  probe test; counterexamples 2 and 3), `ambiguous` (counterexample 1; `r03-g19-cx-still` as a recipe), `unverified`
  (counterexample 3, cx-flag and tight), `targetFails` (`accept` with a hidden schedule that does not synchronize),
  `untaught` (authored 7's copies in band 3), `duplicate` (the copies in band 4; the cross-band copy through
  `joinBands`; the band-1 duplicate of the compilation). Guards with their argument, each asserted absent over the probe
  test's drafts and the catalog: `walk` (at least 2 toggles), the draft's `blocked` before the offset draw (each
  track's right end lies right of every earlier start, so offset +A is always free), the probe's `invalidLevel` other
  than a synchronizing probe start (the draft satisfies every rule of the initializer: tracks on the line, distinct
  start positions, so no `startContact` (the initializer has no distinct-pivot rule), distinct marks at a contact-free
  tick, and the window and horizon in range by the two `before`/`after` bounds of §Input schema), the probe's
  `uncertified`, `targetFails`, `unsolvable` and `undecided` (the hidden schedule synchronizes by construction; at most
  32,768 schedules), `trivial` (the start never synchronizes), `unsolvable` (the hidden schedule synchronizes),
  `undecided` (work at most 2^16 − 1 = 65,535 nodes against 4,000,000; model 807), `uncertified` (a refutation over at
  most 15 binary variables has at most 32,768 entries, below 65,536), `overBudget` (at most 9 + 4 moves), `noContrast`
  (above). The start stage's `invalidLevel` is reached by a walk back to the hidden schedule (catalog index 31,
  attempt 1; probe band index 1, k 156: `started` succeeds, the level at that start is refused `startSolved`). The
  draft's `invalidLevel` for a shape the manifest check refuses (an empty pattern or loop list, an amplitude below 1;
  no draw is made) is a guard no checked manifest reaches (reconcile 2026-12-25).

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
  level, with `FairnessBudget(minLength: 1, maxLength: moves, maxBranching: 32, nodeBudget: FairnessBudget.maxNodes)`
  (32 = 4 · 8, the most toggles a level lists; 1,000,000 nodes against the model's at most 27,824 explored states).
  `plainNearestDepth` runs on every level, band 5's levels of up to 2^15 = 32,768 schedules included (5 in the
  model catalog), over `TimeglassFixtures.plainDepths`, which has no limit: the "at most 4,096 schedules" of its doc
  comment describes its committed fixtures, not a bound. Its cost is at most 32,768 schedules · 15 toggles, about
  491,520 dictionary probes per level, measured per band in research §Tuning; a band case nearing 30 s is split by
  slot ranges, never trimmed or moved to another oracle.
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

### Band shapes (the `probe-full` check may only narrow them)

Every level keeps the ranges of R03-G19-01. Moves are the witness's toggle count; budget = moves + slack, at most 40.
Patterns: one letter per pendulum, `f` free, `l` locked. "T" is the synchronizing tick of the hidden schedule;
"Before" and "After" widen the window around it. "Most L" is the largest locked count after the repair. "Space" is
2 to the power free pendulums · loop after the repair (the product of `domainSizes`).

| Band | Name | Patterns | Loops | A | Overlap | Margin | T | Before | After | Walk | Moves | Slack | Most L | Space | Allowed |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | first-swing | f | 2, 3 | 1–2 | 0 | 0–2 | 3–10 | 0 | 0 | 1–2 | 1–2 | 4 | 0 | 4–8 | hold, release |
| 2 | held-neighbour | fl, lf | 3, 4 | 1–2 | 1–2 | 0–1 | 4–12 | 0 | 0 | 2–4 | 2–4 | 4 | 1 | 8–16 | + lock, dodge |
| 3 | two-hands | ff | 3, 4 | 1–2 | 1–2 | 0–1 | 4–10 | 0–1 | 0–1 | 3–5 | 3–5 | 3 | 0 | 64–256 | + duet, window |
| 4 | three-shadows | fff, ffl, flf, lff | 3, 4 | 2–3 | 1–2 | 0–1 | 4–10 | 0–1 | 0–1 | 4–7 | 4–7 | 3 | 2 | 8–4,096 | + trio, reach |
| 5 | full-timeglass | fff, fffl, fflf, flff, lfff | 4, 5 | 2–3 | 1–2 | 0–1 | 5–9 | 0–1 | 0–1 | 6–9 | 6–9 | 2 | 2 | 16–32,768 | + quartet, cycle |

Space counts drafts after the repair (band 4's 8 is "ffl" on loop 3 with a second pendulum locked, band 5's 16 "fff"
on loop 4 with two locked); an accepted level also needs at least the band's lowest move count of free entries, so
the model catalog's bands 4 and 5 hold 16 … 512 and 256 … 32,768 schedules. Band 1's overlap is 0 … 0 and never
drawn (one pendulum; pendulum 0 draws the margin).

Attempts: 2,000 per level in every band of the standard manifest (within the bound 1 … 10,000; the lead may change
them after the `probe-full` check, never the ranges above). Margin (clarify): the worst generated slot needs 51 attempts
in the standard manifest and 206 over 60 alternative manifest seeds, and a band-5 slot exhausts 2,000 with
probability about 10^−28. Every T is at least the largest loop of its band, so every slot acts before the
synchronizing tick. Band 3's "Most L" is 0 (clarify; specify: 1): its repairs only narrow the window, so every
band-3 level keeps two free pendulums.

Grounding (probe on the exact model, rerun at clarify with band 3's "Most L" 0, `probe.py`, 1,000 attempts per band from
`SeededRandom(derive(0x1903 ^ band, k))`, no seen set; implement's `probe-full` check repeats it on the Swift compiler
under `VC_PROBE_FULL=1`):

| Band | Accepted | Rejections | Moves (count) | Repair rounds | Work max | Cert. max | Attempts to 20 |
|---|---|---|---|---|---|---|---|
| 1 | 404 | ambiguous 596 | 1: 201, 2: 203 | 0: 404 | 15 | 8 | 56 |
| 2 | 135 | ambiguous 469, clash 360, outOfBand 25, invalidLevel 11 | 2: 90, 3: 41, 4: 4 | 0: 135 | 31 | 16 | 128 |
| 3 | 43 | ambiguous 604, clash 329, outOfBand 24 | 3: 29, 4: 9, 5: 5 | 0: 25, 1: 17, 2: 1 | 271 | 136 | 539 |
| 4 | 106 | outOfBand 375, clash 246, ambiguous 241, invalidLevel 32 | 4: 65, 5: 32, 6: 6, 7: 3 | 0: 59, 1: 40, 2: 7 | 271 | 136 | 213 |
| 5 | 32 | ambiguous 420, clash 345, outOfBand 165, blocked 35, invalidLevel 3 | 6: 23, 7: 8, 9: 1 | 0: 9, 1: 19, 2: 4 | 435 | 218 | 546 |

The construction's own rejections (`ambiguous`, `clash`, `outOfBand` from a walk that folds back or a lock that
leaves too few free holds, `invalidLevel` from a walk back to a synchronizing schedule, `blocked` in band 5) are the
cost; `walk`, `untaught`, `targetFails`, `trivial`, `unsolvable`, `undecided`, `uncertified`, `overBudget`,
`noContrast` and `unverified` never occurred. The 5,000 attempts took 1.4 s on the model. Contrasts are always the
target's first listed toggle. Bands 1 and 2 never repair: their window is one tick and they have one free pendulum.

A full model compilation (`catalog.py`, mirroring `CurriculumBandFiller` and `CurriculumBandAssembly` exactly: per
band the 2 authored recipes first, then generated positions 2 … 19 with level seed `derive(S, 20 · band + position)`
and attempt seeds `derive(levelSeed, k)`, a per-band seen set) filled every band in 47, 120, 427, 171 and 354
attempts; rejections ambiguous 542, clash 345, outOfBand 123, invalidLevel 9, blocked 9, duplicate 1; 100 distinct
keys and 100 distinct fingerprints; generated medians 1, 2, 3, 4 and 6; at most 2 repair rounds; solver work at most
15, 31, 181, 151 and 807 and certificates at most 8, 16, 91, 76 and 404 per band; 20 levels with one pendulum, 40 with
two, 24 with three and 16 with four. Every entry was re-checked independently (`validate.py`: the level rules, the
`g1902` solver model, a plain enumeration of every schedule — at most 32,768 — with count 1 and fewest toggles = moves,
the certificate re-checked to 1, the witness replayed within the budget, the contrast the first listed toggle, the
digest recomputed: 100 of 100) and through the `certify` rule (`certify.py`: one solved state within depth = moves on
100 of 100; at most 7, 16, 163, 382 and 27,824 explored states per band). Idea use over the 100 levels: hold 71,
release 60, duet 59, lock 57, trio 40, window 38, reach 37, dodge 19, quartet 16, cycle 13. The whole compilation took
0.44 s on the model (band 5 0.30 s). These figures are the clarify rerun; at specify (band 3's "Most L" 1) band 3
took 147 attempts.

### Ideas

Two authored levels open each band: band 1 `hold`, `release`; band 2 `lock`, `dodge`; band 3 `duet`, `window`; band
4 `trio`, `reach`; band 5 `quartet`, `cycle`. Idea use: `hold` by a witness toggle that adds a hold; `release` by one
that removes a hold; `lock` by a locked pendulum; `dodge` by a start whose `physicalJudge` is a contact; `duet` by 2
or more free pendulums; `window` by a window of 2 or more ticks; `trio` by 3 or more pendulums; `reach` by an
amplitude of 3 or more; `quartet` by 4 pendulums; `cycle` by a loop of 5 or more. An idea is introduced at the first
level of the band whose authored levels carry its tag (the band's 2 authored levels introduce its ideas together). No
band's shape can produce a later band's idea: band 1 has one pendulum, no lock and one window tick; band 2 one free
pendulum and one window tick; bands 1 … 3 at most two pendulums and amplitude 2 (band 3 always two free pendulums, so
every band-3 level uses `duet`); only band 5 has four pendulums or a
loop of 5. `untaught` therefore arises only for an authored recipe or a copy compiled in an earlier band. `cycle` is
the rarest idea (13 levels); introduction before use is required, recurrence is not.

### Input schema (proposal)

- **Manifest:** `id` (lowercase slug, "pendulum-timeglass"), `seed` (UInt64; the standard manifest uses
  0x00000a0fb0d53eea), `bands` (5 entries), `authored` (10 recipes).
- **Band:** `name` (1 … 32 characters), `count` (20), `authored` (2), `attempts` (1 … 10,000), `patterns` (non-empty,
  each 1 … 4 letters of f and l with at least one f), `loops` (non-empty, each 2 … 8), `amplitudes` within 1 … 4,
  `overlap` within 0 … 2, `margin` within 0 … 4, `ticks` within 1 … 120 with its lower bound at least the largest loop,
  `before` within 0 … 4 with `before.upperBound ≤ ticks.lowerBound`, `after` within 0 … 4 with `ticks.upperBound +
  after.upperBound ≤ 120`, `mostLocked` within 0 … 3, `walk` (a range within 1 … 40), `moves` (a range within 1 … 12,
  its upper bound at most walk.upper), `slack` (0 … 10), allowed ideas; the values are the table above.
- **Window bounds** (checklist; research D4): the two `before`/`after` narrowings give every draft a window first
  tick T − before ≥ 0 and a horizon T + after ≤ 120, so with the other rules (research D4) the probe level's
  `invalidLevel` is unreachable for every shape that passes the checks, not only for the standard ones. The five
  standard shapes satisfy them (before.upperBound 0, 0, 1, 1, 1 against ticks.lowerBound 3, 4, 4, 4, 5;
  ticks.upperBound + after.upperBound 10, 12, 11, 11, 10), and so do the test shapes of research D11. They are checks
  only and draw nothing: the model, rerun with them at the checklist, keeps every band and the digest
  1a6bfd925a7e67c4f67e0becf22c8c309ad59a30cc99d5bb7df829aae4411a6b. Reachable refusals: before 0 … 4 with
  ticks 3 … 9 → `before`; after 0 … 4 with ticks 4 … 118 → `after`.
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
named, and the first failing check decides. The order is Photon Orchard's (`PhotonOrchardCurriculum.decode`,
`StoredEntry.entry()`, `checkPositions`) with six Pendulum Timeglass checks P1 … P6 (clarify: numbered D1 … D17).
Each refusal has at least one tamper of a copy of the stored catalog (30 in all), its digest recomputed except for
D17; the decoder tests apply each and expect the stated case. The tampers name model entries: pt-001 (one free
pendulum, loop 2, target "0|0", start "-|-", rows ["p0", 0], ["p0", 1], budget 6, contrast p0 s0 `unsynced`) and
pt-021, the first stored entry with a locked pendulum and a move row (authored 3, p1 locked, rows ["p0", 1], ["p0",
3]; reconcile 2026-12-25: the spec first named pt-023, a later entry with p0 locked).

Document (`decodeCatalog`):

- **D1** unreadable bytes or a missing schema (tamper: the file cut in half);
- **D2** a schema other than 1 → `schema(n)` (tamper: `"schema": 2`);
- **D3** a missing or mistyped field of the document or of an entry (tamper: pt-001's `moveCount` as the string
  "2"); **P6:** a missing `contrast`, a required field of every entry, unlike Photon Orchard's optional one, since
  acceptance refuses `noContrast` (tamper: pt-001 without `contrast`);
- **D4** a seed text that is not 16 lowercase hex digits (tamper: the seed in upper case).

Per entry, in stored order:

- **D5** (check 1) a level that `PendulumTimeglassLevel.decode` refuses after the stored object is re-encoded with
  `CanonicalJSON` (its own reasons in its own order; tampers: pt-001's width 25; an extra key in pt-001's level
  object, "noncanonical"), or a level id other than `CurriculumText.levelID(prefix: "pt", index:)` of the entry's
  index (tamper: pt-001's level id "pt-002");
- **D6** (check 2) an unknown idea (tamper: pt-001's idea "swing");
- **D7** (check 3) a move row that names no pendulum (`PendulumTimeglassRun.pendulum(_:id:)`) or a slot outside
  0 ..< loop (tampers: ["p4", 0]; ["p0", 2] in pt-001); **P1:** a row of a locked pendulum (tamper: pt-021's
  ["p0", 1] as ["p1", 1]);
- **D8** (check 4) a move count other than the rows' count (tamper: pt-001's `moveCount` 3); a target that is not a
  board (`PendulumTimeglassPuzzle.isBoard`; tamper: pt-001's target with three slots); **P2:** a target that
  `physicalJudge` does not synchronize (tamper: pt-001's target "-|-");
- **D9** (check 5) **P3:** move rows that are not exactly the entries where the start and the target differ, in
  `PendulumTimeglassRun.moves` order (the fewest toggles are the Hamming distance; any other list is longer or
  unordered; tamper: pt-001's two rows swapped);
- **D10** (check 6) a contrast whose row fails D7, whose toggled schedule synchronizes, or whose reason is not the
  `canonicalText` of `physicalJudge` after the toggle (tamper: pt-001's contrast reason "synced:10"); **P4:** a
  contrast that is not the target's first listed toggle (`PendulumTimeglassPuzzle.moves(in:)`; tamper: pt-001's
  contrast row ["p0", 1] with its true reason `unsynced`);
- **D11** (check 7) a slot outside 0 ..< 20, a negative attempt or a negative repair count (tamper: pt-001's slot
  20); **P5:** a repair count above 8 (tamper: pt-001's `repairs` 9); a solution count other than 1 (tamper:
  pt-001's `solutionCount` 2);
- **D12** (check 8) a witness that `PendulumTimeglassReplay.verify` refuses: a budget below the moves (tamper:
  pt-001's budget 1, as `r03-g19-tight`) or the `certifiedImpossible` flag (tamper: pt-001 flagged, as
  `r03-g19-cx-flag`);
- **D13** (check 9) a world other than index / 10 + 1 or a tier other than the world (tamper: pt-001's world 2).

Catalog (`checkPositions`), then the digest:

- **D14** an entry count other than 100 (tamper: pt-100 removed);
- **D15** an entry whose index is not its position or whose band (0-based) is not index / 20 (tampers: pt-001 and
  pt-002 exchanged in the list; pt-001's band 1);
- **D16** an entry whose `authored` is not (index mod 20 < 2), or whose idea and note are not present exactly when
  authored (tampers: pt-003 marked authored; pt-001 without its note);
- **D17** a stored digest that differs from the recomputed one → `digest` (tamper: one hex digit of the stored
  digest changed, nothing recomputed).

Cost per entry: one level decode, one judgement of the target, one judgement of the contrast and one replay; no
solve. Not re-derived at load: `palette`, `variety`, `work`, `attempt` and `repairs` beyond the ranges above, and the
uniqueness proof; the host tests' byte equality with a fresh compile covers them (FR-R03G1903-010). The rows and the
contrast are not in the digest, the target line is (Q9).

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
  (8 repair rounds), a geometry key 2 images, and the whole catalog about 1,120 attempts; the model compiles it in
  0.44 s. Estimated Swift times (model × 13, the Photon Orchard factor of R03-G18-03's clarify): the full compile
  about 6 s (band 5 about 4 s, band 3 about 1 s), the CI probe test (each band to 20 accepted: 56, 128, 539, 213 and
  546 attempts) about 8 s (band 5 about 6 s), the whole-catalog proof (solve, certificate re-check, plain count
  over at most 32,768 schedules, plain depth over the same at most 32,768 (about 491,520 probes per level),
  `certify` over at most 27,824 states) about 10 s, split per band. The implement runs measure the Swift compile
  per band (research §Tuning) and split a band into per-slot cases only if one nears 30 s.
- The stored resource is decoded once and stays under 1 MB (estimate about 70 KB: the model's 100 canonical levels
  take 24,687 bytes, and Photon Orchard's resource of the same envelope takes 74,117 bytes; the generated file's byte
  count is recorded in the plan's Tuning).
- **CI time:** the tests stay in `round03-host-tests` group c (local mirror 314.1 s at R03-G17-03, 357.4 s at
  R03-G18-03 with Wavefront Weaver's suites; estimate with these about 384 s, analyze); each new Pendulum Timeglass
  suite at most 60 s in the mirror log (a longer one is split or its probe trimmed, never its catalog proofs), each test
  case under 30 s, and the group-c mirror at most 459 s, else `PendulumTimeglass` moves to group d with a dated `ci.yml`
  comment and `ci-mirror-d` and `ci-mirror-c-r2` recorded.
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
- **SC-R03G1903-003**: No two of the 100 levels are the same timeglass, even mirrored or with their pendulums
  listed in another order (0 shared keys, 0 shared fingerprints); a mirrored copy, a relisted copy and a copy with
  both of authored 7 are each refused as a repeat in its own band 4 and as teaching an idea too early in band 3
  (model: three new fingerprints, one key, one solution and 4 moves each).
- **SC-R03G1903-004**: Every platform the catalog runs on (the host and both supported iOS runtimes) loads the same
  catalog: its digest matches the pinned value on 3 of 3, and compiling twice gives identical bytes.
- **SC-R03G1903-005**: The first 2 levels of each band are its authored levels in order; 0 levels use an idea before
  its introduction.
- **SC-R03G1903-006**: Within each band the generated levels' move counts never decrease, and the median move count
  of each band's 18 generated levels rises strictly from band 1 to band 5 (model: 1, 2, 3, 4, 6).
- **SC-R03G1903-007**: Every bad input fails closed: at least 6 invalid manifests or authored recipes are refused
  with a report naming the first bad value, 1 band that cannot be filled fails with its index and rejection counts
  and yields no partial catalog, the 3 counterexamples below are each caught as stated, and 30 of 30 tampered copies
  of the stored catalog (at least one per refusal of "Stored catalog refusals", the six Pendulum Timeglass checks
  among them) are refused, so the app never loads one.
- **SC-R03G1903-008**: Adding the curriculum changes no earlier behaviour: 100% of the rule, solver and replay
  results pinned by R03-G19-01/02 and of the shared VisualCore declarations are unchanged, the reference images match
  on 7 of 7 steps, and the curriculum's checks pass on every platform it runs on and run on every change within the
  CI time budget (or the game moves to another CI group by the procedure above).
- **SC-R03G1903-009**: The timeglasses the player sees are the ones the compiler drafted: for 100% of the probe
  test's drafts every bob's drafted position over ticks 0 … T equals the game's own run of the level, and for 100%
  of accepted levels the hidden schedule still synchronizes after the repair, at its own synchronizing tick h (the
  drafted tick T, or an earlier window tick at which every bob already stands on its mark: 5 of the model catalog's
  90 generated levels), and the stored start reaches it by the witness.

Evidence oracles (clarify; named here so the criteria stay outcomes): SC-R03G1903-002 by
`PendulumTimeglassReplay.verifyCertificate`, `TimeglassSolverFixtures.plainCount` (every schedule judged by the plain
`TimeglassFixtures.plainJudge`), `TimeglassSolverFixtures.plainNearestDepth` and `PuzzleValidator.certify` with the
`.goal` promise and depth = moves (FR-R03G1903-006); SC-R03G1903-003 by the geometry key
(`CanonicalJSON.leastFingerprint` over two images), the "pt-key" fingerprint and the reasons `duplicate` (band 4)
and `untaught` (band 3); SC-R03G1903-004 by the host run and the simulator runs on iOS 27.2 and iOS 26.5 (exit
gates); SC-R03G1903-007 by `TimeglassCurriculumError` with reason code `r3-g19.curriculum` (`manifest`, `shape`,
`recipe`, `exhausted(band:level:rejections:)`) and the 30 decoder tampers of D1 … D17 (P1 … P6 among them);
SC-R03G1903-008 by `check_public_api.py` (VisualCore baseline unchanged), the R03-G19-01/02 pins through
`TimeglassFixtures.checkPin`, the seven-step ProjectM reference regression in two chunks, the host and simulator test
runs, the CI job `round03-host-tests` group c and its local mirror at most 459 s (else the group-d move);
SC-R03G1903-009 by `draftPositions` against `TimeglassFixtures.plainPositions` and `PendulumTimeglassRun.positions` of
the probe level, `draftJudge` against `physicalJudge` of the probe level (Q2 step 7), `physicalJudge` of the hidden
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
- **UI behaviour:** none in this feature, so UX clarity, accessibility and GLSL3 portability do not arise here (no view,
  no shader): this gate adds or changes no shader, GLSL, scene, view or accessibility element, and these checks are out
  of scope here, not waived. R03-G19-04 and R03-G19-05 render levels and own the GLSL checks; later features show the
  catalog, teaching notes and progress and own their UX and accessibility checks.
- **Limits:** 100 levels; at most 10,000 attempts per level; solver work budget 4,000,000 per solve; certificates at
  most 65,536 entries (at most 32,768 in the standard shapes; search nodes at most 65,535); at most 8 repair rounds; 2
  key images; levels within the ranges of R03-G19-01 (width 2 … 24, 1 … 4 pendulums, amplitudes 1 … 4, loop 2 … 8,
  horizon 1 … 120, budget 1 … 40); the model catalog uses widths up to 23, amplitudes up to 3, loops up to 5, horizons
  up to 12 and budgets up to 11.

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
on every probe-test draft and every catalog level. Nor is `draftJudge` a second judgement: it is the run's judgement
order over those positions, used where the probe start synchronizes and no level exists, and required equal to
`PendulumTimeglassRun.physicalJudge` wherever the probe level builds (Q2 step 7).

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
- The `probe-full` check of implement (`VC_PROBE_FULL=1`, 1,000 attempts per band; `probe` is the CI mode) measures
  solver work, attempts and compile time per band on the Swift compiler and may narrow the ranges (never widen them).
- Terminology (clarify): synchronization is one tick inside the window, the first at which every bob stands on its
  mark, as decided at R03-G19-01; the archive's "held for 5 fixed ticks" is not a rule of the committed code and is
  not reintroduced here. "Three shadows" ("three moving pendulum shadows") names band 4 and authored 7: three
  pendulums appear from band 4; bands 1 … 3 teach with one and two, and band 5 adds a fourth (the rules allow
  1 … 4). "Snapshot every 120 ticks" is the horizon bound, not a periodic snapshot (next item).
- Amplitude 4, loops above 5 and more than 3 free pendulums (allowed by R03-G19-01) are not used by the catalog: band
  5 keeps the archive's first-world cap of 3 controls (Q6), and on the model amplitudes 3 … 4 in band 5 were mostly
  `blocked` (the line exceeds 24; 342 of 400 drafts, `tune5c.py`). A later backlog band may use them.
- The math foundation's "state[k+1]=F(state[k],actions[k])" is the committed R03-G19-01 run (one shared shuttle step per
  unheld bob per tick); "snapshot every 120 ticks and hash canonical state" is the horizon of at most 120 ticks, whose
  whole run one `readoutHash` covers (the catalog's horizons are at most 12); "bounded time-expanded search with cycle
  memoization" is the R03-G19-02 solver with its whole-loop memo and certificate.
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
