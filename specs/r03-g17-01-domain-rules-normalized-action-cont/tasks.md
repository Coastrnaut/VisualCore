# Tasks: R03-G17-01 — Photon Orchard: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/photon-orchard-core.md](contracts/photon-orchard-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G17-01 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove. Nothing is installed in the working tree while an evidence
  chain runs; agents draft in a scratchpad copy.
- **Ownership (one writer per file, plan §Parallel work and ownership):**
  - Agent A: `LatticeAxis.swift`, `GridPoint+Lattice.swift`, `LatticeAxisTests.swift` and
    `GridPointLatticeTests.swift`.
  - Agent B: the Level and Field files, `PhotonOrchardTestFixtures.swift` and the level and field tests.
  - Agent C: the Play and Puzzle files and their tests, against the contract.
  - Agent D: `PhotonOrchardCounterexampleTests.swift` (fixture, counterexamples, search, digests).
  - The lead: Package.swift, ci.yml, the API baseline, the READMEs, the documents, installation, every run, every
    pin, every tick and every commit.
- **Fixtures:** fixed levels written in Swift in `PhotonOrchardTestFixtures.swift`; no random source (the catalogue's
  seeds are first used by the level compiler of R03-G17-03; the pseudo-random sets below come from a linear
  congruential sequence written in the test, seed 1). Pins stay "RECORD" until two host runs agree, each pin is first
  predicted by the Python model of research S7, and the pin check records an Issue while a pin is "RECORD", so a
  placeholder can never pass. Fixture functions throw the typed `PhotonOrchardError` and tests call them with `try`;
  `checkPin(_ label:, _ actual:, _ pinned:)` names the pin it checks. Every fixture bound a task states was checked
  against data-model.md by the model before it was written (R03-G15-01 convergence F1): a valid level needs at least
  3 objects, so the smallest valid lattice has 3 cells (the 2-cell lower bound of `size` is reachable only by a level
  that `cells` then refuses).
- **Lessons of R03-G10-01 … R03-G16-01 carried up front:**
  - `ProductSearch.run` asks `violated` at the root and counts a full prefix with no violation as a solution, so the
    constraint form must judge the beams decided at the root (through pinned prisms only) and report a failing full
    setting as constraint 0, 1 or 2, nil only when it solves.
  - Hues come only from `HueStep.adding`, steps only from `GridPoint.stepped(along:)` and `isInside(size:)`,
    directions only from `LatticeAxis` (`turned(by:)` for a dial step); no local modulo 12, offset table or bounds
    test in the kernel (the tests' independent evaluation writes its own on purpose).
  - `turned` refuses exactly what play refuses on the setting (unknown or pinned prism, a direction other than ±1), so
    the puzzle's moves and play agree (R03-G09-01 convergence T-023).
  - `PuzzleValidator` saturates its path and solved-state counts at 2 (R03-G13-01), and its explored count is the
    settings within maxLength (R03-G14-01 U1): tests count shortest sequences and solving settings themselves and read
    explored from the first run.
  - Long `describe` expressions are split into small statements (R03-G13-01: a type-check timeout).
  - Narrow-level tests assert what the level fixes, not a count they assume (R03-G10-01 host-core).
  - The fixture file's signatures in the contract are binding for agents C and D (R03-G14-01).
  - The contract is kept to the shipped names; the documented-API check runs on the game directory.
  - Simulator package tests need Developer Tools access on this Mac; while the owner step of 2026-12-22
    (docs/release/owner-devtools-blocked-2026-12-22.md) is open they are held: check `DevToolsSecurity -status` first
    and never start a run that can only time out.
  - A planned count copied from the model may be off by one (R03-G11-01): the tests compute counts by brute force and
    compare, and any difference is traced and noted, never pinned blindly.
  - The first host run may fail only on "RECORD" pins; the printed values are compared with the Python predictions
    before any pin is written (R03-G16-01: 14 values printed by two agreeing runs, all equal to the model).
- **No device or owner tasks** in this feature ([device] and [owner] items: none).

## Analyze amendments (2026-12-23)

- I1 (HIGH): `OrchardSetting`, `OrchardReadout` and `OrchardJudgement` are already public in `InterferenceOrchardCore`;
  the kernel's types are renamed `PhotonSetting`, `PhotonReadout`, `PhotonJudgement` and `PhotonObject` in the
  contract, data model, plan, research, quickstart and tasks.
- C1 (MEDIUM): spec US1 scenario 2 and checklist CHK020 named a 65-cell lattice, which sides ≤ 5 cannot express; now
  75 cells ([5, 5, 3]), as T-R03G1701-008 tests.
- C2 (LOW): a new spec edge case states that a 2-cell lattice passes `size` but no valid level fits it (`cells`).
- I2 (LOW): the plan's memory budget counts 34 objects (4 + 8 + 6 + 16), not 30.
- Stale assumptions to check at implement: `CanonicalJSON` bytes of nested cell arrays; `PuzzleValidator` explored at
  maxLength 10; `ProductSearch` asks the root; `DevToolsSecurity -status` still disabled.

## Phase 1: Setup

- [X] T-R03G1701-001 Baseline: record the last VisualCore host-full run (`R03-G16-01.baseline-host`, exit 0) against
  the last change of `Packages/VisualCore` with `git log` (the R03-G16-01 lifts, committed before that run); no
  baseline rerun on an unchanged source tree. — Verified 2026-12-23: Packages/VisualCore last changed at 388b05c88 (01:36:40 UTC) before R03-G16-01.baseline-host exit 0 (started 02:05:02 UTC) ran on its unchanged sources; no baseline rerun
- [X] T-R03G1701-002 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `PhotonOrchardCore`, the target `PhotonOrchardCore` (path `PhotonOrchard/Core`, depending on VisualCoreMath and
  VisualCoreSimulation) and the test target `PhotonOrchardCoreTests` (path `PhotonOrchard/CoreTests`), with an
  "R03-G17-01" comment. Proven by `host-core`. — Verified 2026-12-23: PhotonOrchardCore and PhotonOrchardCoreTests build and run in R03-G17-01.host-core-r2/-r3/-r4 exit 0 (66 tests in 5 suites)

## Phase 2: Foundational — the shared axis type and lattice step (blocks every story)

- [X] T-R03G1701-003 [P] Write tests first in `Packages/VisualCore/Tests/VisualCoreMathTests/LatticeAxisTests.swift`
  (agent A, Swift Testing): the six cases have raw values 0 … 5 in the order +x, +y, +z, −x, −y, −z; `unit` equals the
  literal triples (1,0,0) (0,1,0) (0,0,1) (−1,0,0) (0,−1,0) (0,0,−1); `opposite` is (r + 3) mod 6 and its unit the
  negated unit; `opposite.opposite` is the axis; `turned(by: +1)` of −z is +x and `turned(by: −1)` of +x is −z;
  `turned(by: d)` equals ((r + d) mod 6 + 6) mod 6 computed in the test for every axis and d in −13 … 13; `name` is
  `+x` `+y` `+z` `-x` `-y` `-z`; `Codable` encodes the raw value. — Verified 2026-12-23: LatticeAxisTests (raw values, units, opposite, turned for d −13…13 by its own modulo, names, Codable) pass in R03-G17-01.host-math exit 0 (11 tests in 2 suites)
- [X] T-R03G1701-004 [P] Write tests first in
  `Packages/VisualCore/Tests/VisualCoreMathTests/GridPointLatticeTests.swift` (agent A): `stepped(along:)` equals the
  point plus the axis unit for every point of −1 … 5 cubed and every axis; it is nil for (Int.max, 0, 0) along +x,
  (0, Int.min, 0) along −y and (0, 0, Int.max) along +z and not nil the other way; `isInside(size:)` equals
  0 ≤ x < sx ∧ 0 ≤ y < sy ∧ 0 ≤ z < sz computed in the test for every point of −1 … 5 cubed and sizes 0 … 5 cubed
  (false for every size with a side ≤ 0); 100 seeded walks of 20 steps (linear congruential sequence, seed 1) inside a
  5 × 5 × 5 box agree with the plain evaluation. — Verified 2026-12-23: GridPointLatticeTests (2,058 steps, overflow nil cases, 74,088 box tests, 100 seeded walks of 20 steps) pass in R03-G17-01.host-math exit 0
- [X] T-R03G1701-005 Write `Packages/VisualCore/Sources/VisualCoreMath/LatticeAxis.swift` and
  `GridPoint+Lattice.swift` (agent A) following the contract, every declaration with `///` docs giving range, cost and
  determinism; integers only; `turned(by:)` through `RingTurns.stepped(_:direction:count: 6)`; `stepped(along:)`
  through `addingReportingOverflow`; no import beyond the module. Check first that the names `LatticeAxis`,
  `stepped(along:)` and `isInside(size:)` are unused in VisualCore. Evidence: `--name host-math -- swift test
  --package-path Packages/VisualCore --filter 'LatticeAxisTests|GridPointLatticeTests'`. — Verified 2026-12-23: LatticeAxis.swift and GridPoint+Lattice.swift installed (names unused before; turned through RingTurns.stepped, step through addingReportingOverflow); R03-G17-01.host-math exit 0
- [X] T-R03G1701-006 (lead) Update the API baseline (`python3 scripts/check_public_api.py --update`, then `--name api
  -- python3 scripts/check_public_api.py`; the diff names only `LatticeAxis` and the two `GridPoint` functions) and add
  their rows and a paragraph to `Packages/VisualCore/README.md`. — Verified 2026-12-23: API baseline +6 lines (LatticeAxis and its members, GridPoint.stepped(along:), isInside(size:)); R03-G17-01.api exit 0; Packages/VisualCore/README.md row and paragraph added

## Phase 3: User Story 1 — an exact, versioned orchard (P1) 🎯

- [X] T-R03G1701-007 [P] [US1] Write
  `Packages/ExperiencesRound03/PhotonOrchard/CoreTests/PhotonOrchardTestFixtures.swift` (agent B): 10 fixed levels
  (`enum OrchardFixtures`, each `static func <name>() throws(PhotonOrchardError) -> PhotonOrchardLevel`; within
  data-model.md: sides 1 … 5, 2 … 64 cells, 1 … 4 emitters, 1 … 8 prisms with 1 … 4 turnable, 1 … 6 fruits, 0 … 16
  leaves, one object per cell, start not solved). Directions as raw values (0 +x, 1 +y, 2 +z, 3 −x, 4 −y, 5 −z):
  - `r03-g17-fx-small` and the three counterexamples exactly as spec §Certified fixture and §Counterexamples write them
    (cx-twin with `certifiedImpossible: true`);
  - `r03-g17-line`: size [3,1,1]; emitter (0,0,0) dir 0 hue 0; prism (1,0,0) shift 4 dir 1; fruit (2,0,0) hue 4; no
    leaves, nothing pinned, budget 5 (start `unripe:0::0`, one solution, dir 0);
  - `r03-g17-tall`: size [1,1,5]; emitter (0,0,0) dir 2 hue 3; prisms (0,0,2) shift 5 dir 5, (0,0,4) shift 2 dir 5;
    fruits (0,0,1) hue 8, (0,0,3) hue 3; budget 8; `certifiedImpossible: true` (36 settings, none solves);
  - `r03-g17-slab`: size [5,3,1]; emitters (3,0,0) dir 3 hue 10, (1,0,0) dir 3 hue 11; prisms (2,0,0) shift 8 dir 2,
    (4,0,0) shift 8 dir 3, (3,1,0) shift 8 dir 2, (2,1,0) shift 0 dir 0; pinned [1, 2]; fruits (2,2,0) hue 5, (1,1,0)
    hue 7; leaves (0,2,0), (1,2,0), (3,2,0); budget 12; `certifiedImpossible: true` (36 settings, none solves);
  - `r03-g17-duo`: size [3,3,2]; emitters (1,1,0) dir 4 hue 8, (0,1,1) dir 3 hue 6; prisms (1,0,0) shift 10 dir 1,
    (0,2,1) shift 3 dir 5, (2,1,1) shift 2 dir 4; fruits (2,2,0) hue 6, (0,1,0) hue 11; leaves (2,0,0), (0,0,0);
    budget 20; `certifiedImpossible: true` (216 settings, none solves);
  - `r03-g17-cube` (every maximum but the budget's at once: 4 emitters, 8 prisms, 4 turnable, 6 fruits, 16 leaves,
    64 cells): size [4,4,4]; emitters (1,1,2) dir 2 hue 4, (0,3,0) dir 4 hue 7, (3,1,0) dir 4 hue 6, (0,0,3) dir 4
    hue 0; prisms (1,0,3) 7/1, (0,1,1) 11/3, (3,3,0) 6/5, (3,2,2) 2/2, (0,0,2) 8/5, (2,0,1) 10/5, (0,2,2) 5/0,
    (0,2,0) 7/5 (shift/dir); pinned [0, 3, 5, 7]; fruits (1,3,1) 8, (1,2,2) 1, (1,2,1) 2, (0,2,1) 8, (2,3,0) 6,
    (1,0,2) 5; leaves (3,3,2) (0,2,3) (2,3,3) (2,2,0) (0,3,3) (2,1,3) (3,2,0) (3,2,1) (2,0,0) (1,1,3) (3,0,1) (2,2,3)
    (1,1,1) (2,3,1) (2,2,2) (2,0,2); budget 60; `certifiedImpossible: true` (1,296 settings, none solves);
  - a tenth: `r03-g17-line` with budget 60 and id `r03-g17-line-long` (the budget's maximum).
  Also the linear congruential sequence (seed 1); an independent plain-loop trace and judgement (its own offset
  triples, box test, modulo 12 and loop set; not `LatticeAxis`, `GridPoint.stepped`, `HueStep` or the kernel); every
  setting of a level; and `checkPin(_:_:_:)` that records an Issue while a pin is "RECORD". — Verified 2026-12-23: 10 fixed levels, LCG seed 1, independent plain trace/judgement and checkPin in PhotonOrchardTestFixtures.swift; used by every suite of R03-G17-01.host-core-r2/-r3/-r4 exit 0 (66 tests in 5 suites)
- [X] T-R03G1701-008 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/PhotonOrchard/CoreTests/PhotonOrchardLevelTests.swift` (agent B):
  - the 10 fixed levels round-trip byte for byte (`CanonicalJSON`) and decode only canonical bytes (`encoding`
    otherwise); their fingerprints equal pinned constants ("RECORD" until two host runs agree);
  - at least 12 refusals, one or more per `r3-g17.*` code of data-model.md: version 2 (`version`); an id that is not a
    slug or longer than 32 (`id`); a side 0 or 6, two sides only, 1 cell ([1,1,1]), 75 cells ([5,5,3]) (`size`); no
    emitter, five emitters, lists of unequal length, direction 6, hue 12 (`emitters`); no prism, nine prisms, shift 12,
    direction −1 (`prisms`); pinned unsorted, repeated, out of range, every prism pinned, five turnable (`pinned`); no
    fruit, seven fruits, hue 12 (`fruits`); seventeen leaves (`leaves`); a cell with two coordinates, a coordinate
    outside the lattice, two objects in one cell, and a valid-size [2,1,1] lattice holding three objects (`cells`);
    budget 0 and 61 (`budget`); `r03-g17-line` with its prism started at dir 0 (`startSolved`);
  - the validation order of data-model.md (a level with two faults reports the earlier);
  - `latticeSize`, `turnablePrisms` ([0, 1, 2] for the fixture), `startSetting` (3, 0, 0, 3), `settingCount` (216
    for the fixture, 6 for each counterexample, 1,296 for the cube) and `object(at:)` for every object of the fixture
    and nil for an empty cell. — Verified 2026-12-23: PhotonOrchardLevelTests pass in R03-G17-01.host-core-r2/-r3/-r4 exit 0 (66 tests in 5 suites); the 10 fingerprints first printed by R03-G17-01.host-core (exit 1 on the RECORD pins and one describe text) equal the Python predictions and are pinned
- [X] T-R03G1701-009 [US1] Write `Packages/ExperiencesRound03/PhotonOrchard/Core/PhotonOrchardLevel.swift` (agent B)
  following the contract and the data model ("size 3 entries, each 1 … 5, product 2 … 64; emitters 1 … 4 each, one
  length, directions 0 … 5, hues 0 … 11; prisms 1 … 8 each, one length, shifts 0 … 11, directions 0 … 5; pinned
  sorted, distinct prism indices, 1 … 4 prisms not pinned; fruits 1 … 6 entries each, one length, hues 0 … 11;
  leaves 0 … 16 entries; every cell 3 entries, inside the lattice, no two objects in one cell; budget 1 … 60; the
  start does not solve"), validating in that order, encoding with `CanonicalJSON`, the id with
  `CurriculumText.isSlug(id, maxLength: 32)`, `PhotonOrchardError` conforming to `ReasonCodedError` (exposing
  `reasonCode`), the fingerprint as `StableHash.sha256Hex(Array(canonicalData()))`. Evidence: `--name host-core --
  swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardCoreTests`. — Verified 2026-12-23: PhotonOrchardLevel.swift installed; R03-G17-01.host-core compiled first time; level suite green in R03-G17-01.host-core-r2/-r3/-r4 exit 0 (66 tests in 5 suites)

## Phase 4: User Story 3 — exact win predicate (P1)

- [X] T-R03G1701-010 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/PhotonOrchard/CoreTests/PhotonOrchardFieldTests.swift` (agent B):
  - **Prism ids:** `prismID` / `control(id:)` round-trip every prism of 3 levels; `p0` … `p3` accepted on the fixture;
    `p4`, `p01`, `p-1`, `p+1`, `P2`, `p`, `q2` refused.
  - **Traces (fixture, cells as (x,y,z)):** at the start, beam 0 enters (1,0,0), (2,0,0), (1,0,0), (0,0,0), hues [3],
    ends `emitter` (sent straight back by prism 0); beam 1 enters (1,1,1), (2,1,1), hues [7], ends at fruit 0 with
    hue 7. At the solution (directions 1, 2, 5, 3) beam 0 enters (1,0,0), (2,0,0), (2,1,0), (2,1,1), hues [3, 8], ends
    at fruit 0 with hue 8; beam 1 enters (1,1,1), (1,1,0), (0,1,0), hues [7, 8], ends at fruit 1 with hue 8. One
    setting per end: beam 0 `leaf` at (0,0,0,3) [(1,0,0), (2,0,0), (3,0,0)]; `out` at (1,0,0,3) [(1,0,0), (2,0,0),
    (2,1,0), (3,1,0)] final hue 8; `loop` at (1,4,0,3) (8 cells, bouncing between prisms 0 and 1); beam 1 `out` at
    (0,0,2,3) [(1,1,1)]; `leaf` at (0,0,4,3) [(1,1,1), (1,0,1)]; `emitter` at (0,0,1,3) [(1,1,1), (1,2,1)].
  - **Readouts:** on every setting of the fixture, of the three counterexamples and of `tall` and `slab`, and on 200
    settings of the cube from the linear congruential sequence (seed 1), the paths, hues, ends, fruit arrivals and
    states equal the independent evaluation; the readout lists every fruit (target, glyph equal to `target.glyph`,
    arrivals, state) and every prism (direction, shift, pinned).
  - **Judgements:** at least 8 fixed orchards, each equal to the independent evaluation: solved (the fixture at
    1, 2, 5, 3); the fixture's start `unripe(dark: [1], bruised: [0], lost: [0])`; a bruise beside a ripe hue
    (counterexample 1's start: `unripe(dark: [], bruised: [0], lost: [])`); a beam stopped at the first fruit
    (counterexample 2 solved at dir 4); a loop (counterexample 3 at dir 1: `unripe(dark: [], bruised: [], lost: [0])`);
    lost at the edge, at a leaf and at an emitter (the settings above); `impossible` on a certified level while
    `physicalJudge` reports the field's judgement; `canonicalText` `unripe:1:0:0` and `unripe:::0`.
  - **Constraint form:** for every prefix of every setting of the fixture and the three counterexamples,
    `firstViolation` equals a brute-force check of the decided beams written in the test; on full prefixes it is nil
    exactly on solving settings; no prefix of a solving setting is refuted; `violates(_:prefix:constraint:)` is true
    for every violated constraint; `variables` are the turnable prisms and `domainSize` 6; `setting(values:)` refuses
    6 and −1.
  - **Turns:** `turns` lists (k, +1), (k, −1) per turnable prism in order (6 at the fixture's start); `turned` is nil
    for the pinned prism 3, control 4 and control −1, and wraps 5 → 0 and 0 → 5.
  - **Hashes:** `readoutHash` of the fixture's start and solution and `judgementDigest` of `r03-g17-fx-small` (216
    settings) and of the cube (1,296) are pinned by the "RECORD" rule.
  - **Texts:** `describe(fruit:)`, `describe(prism:)` and `describe(beam:)` name hue numbers, glyph names and axis
    names, never a colour word alone. — Verified 2026-12-23: PhotonOrchardFieldTests pass in R03-G17-01.host-core-r2/-r3/-r4 exit 0 (66 tests in 5 suites); readout hashes (start, solution) and judgement digests (fx 216, cube 1,296) equal the Python predictions; describe(beam:) fixed (doubled 'hue') after host-core
- [X] T-R03G1701-011 [US3] Write `Packages/ExperiencesRound03/PhotonOrchard/Core/PhotonOrchardField.swift` (agent B)
  using `GridPoint.stepped(along:)`, `GridPoint.isInside(size:)`, `LatticeAxis`, `HueStep.adding`, `HueStep.glyph`,
  `HueStep.name`, `DialTurn`, `ReachableDigest` and `StableHash`; the loop key is (prism, direction, hue) in a set per
  beam; a nil step is `out`. Evidence: `--name host-core-r2`. — Verified 2026-12-23: PhotonOrchardField.swift installed (lattice step, LatticeAxis, HueStep.adding, loop key per beam); field suite green in R03-G17-01.host-core-r2 exit 0

## Phase 5: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G1701-012 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/PhotonOrchard/CoreTests/PhotonOrchardPlayTests.swift` (agent C):
  - **Fixed script** of at least 40 actions on the fixture and a second level: exact states and rejections; every
    rejection leaves the fingerprint unchanged and carries its reason and the cue of spec §Replay, invalid actions, in
    the spec's check order. Rejections covered: `unknownPrism` (`p4`, `p02`, `x`), `badDirection` (0, 2, −2),
    `pinnedPrism` (`p3` on the fixture), `budgetExhausted`, `levelEnded` (turn, undo and commit after `solved` and
    after `impossible`), `staleTick`, `nothingToUndo`, `nothingToRedo`. The SHA-256 of the script's fingerprints,
    each followed by LF, is pinned ("RECORD" rule; FR-R03G1701-011 replay).
  - **Acceptance scenarios** US2 and US4 exactly as written (prism 2 of the fixture turned −1 from +x (0) gives −z (5)
    with one move, +1 brings it back across the −z ↔ +x wrap; pinned and unknown prisms and bad directions refused;
    budget 10 spent refuses turns while undo works).
  - **Commit outcomes:** solved after the 5-step witness (`p0` −1 twice, `p1` +1 twice, `p2` −1 once); a failed commit
    that leaves play open with setting, moves and history unchanged; a commit with the budget spent; a repeated commit
    with the same judgement; `impossible` on a `certifiedImpossible` level; a turn that loses a beam is accepted
    (judged at commit only); a turn costs 1 move, the other actions none.
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints, including an undone restart, a restart
    at the start, and redo cleared by a new turn and by a restart; the same accepted actions on different ticks give
    the same fingerprints. — Verified 2026-12-23: PhotonOrchardPlayTests (91-action script over 3 levels, 43 rejections, all 8 reasons) pass in R03-G17-01.host-core-r2/-r3/-r4 exit 0 (66 tests in 5 suites); replay chain printed by host-core equals the pin checked in host-core-r2
- [X] T-R03G1701-013 [US2] [US4] Write `Packages/ExperiencesRound03/PhotonOrchard/Core/PhotonOrchardPlay.swift`
  (agent C) following the contract's action rules and the check order of spec §Replay, invalid actions; undo and redo
  through `SnapshotHistory`; the state fingerprint through `CanonicalJSON.fingerprint`, excluding the last tick.
  Evidence: `--name host-core-r3`. — Verified 2026-12-23: PhotonOrchardPlay.swift installed; play suite green in R03-G17-01.host-core-r3 exit 0

## Phase 6: User Story 5 — puzzle contract (P2)

- [X] T-R03G1701-014 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/PhotonOrchard/CoreTests/PhotonOrchardPuzzleTests.swift` (agent C):
  - moves in fixed order: `turns(level, state)`;
  - `apply` returns nil exactly where play refuses the turn;
  - `isSolved` equals the judgement on every reachable state of the fixture;
  - `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal`, `FairnessBudget(maxLength: 10)` and the
    witness (control 0 −1 twice, control 1 +1 twice, control 2 −1 once) gives `valid`, shortest 5 and one solved
    setting on `r03-g17-fx-small` (SC-R03G1701-006); explored is read from the first run and compared with the model's
    216 settings within 10 steps (research S5; a difference is traced, not pinned blindly); the reported path count
    is 2 (saturated) and the test counts the 30 shortest sequences itself. — Verified 2026-12-23: PhotonOrchardPuzzleTests pass in R03-G17-01.host-core-r2/-r3/-r4 exit 0 (66 tests in 5 suites): certify valid, shortest 5, 30 shortest sequences counted, explored 216 equal to the model
- [X] T-R03G1701-015 [US5] Write `Packages/ExperiencesRound03/PhotonOrchard/Core/PhotonOrchardPuzzle.swift` (agent C)
  with rulesID `r03-g17-photon-orchard`, State `PhotonSetting` and Move `DialTurn`. Evidence: `--name host-core-r4`. — Verified 2026-12-23: PhotonOrchardPuzzle.swift installed; puzzle suite green in R03-G17-01.host-core-r4 exit 0
- [X] T-R03G1701-016 [P] [US3] [US5] Write
  `Packages/ExperiencesRound03/PhotonOrchard/CoreTests/PhotonOrchardCounterexampleTests.swift` (agent D):
  - `r03-g17-fx-small`: the start is `unripe(dark: [1], bruised: [0], lost: [0])` with 6 turns; all 216 settings
    reachable; exactly one solves (directions 1, 2, 5 for prisms 0, 1, 2); outcome counts solved 1, bruised only 1,
    dark and bruised 2, dark and lost 174, dark, bruised and lost 38 (by which of the three lists are non-empty);
    fewest steps 5 by breadth-first search with exactly 30 shortest sequences; the farthest setting 9 steps away; all
    216 within 10 steps; a `ProductSearch` with the constraint form does 19 units of work (13 dead ends on constraint
    0, 2 on 1) and finds the one solution [1, 2, 5]; a judgement written in the test in which prisms recolour but never
    turn beams solves no setting;
  - counterexample 1 (`r03-g17-cx-twin`): 6 settings, none solves (1 bruises fruit 0, 5 lose beam 0); the start
    reports `unripe(dark: [], bruised: [0], lost: [])`; an exhaustive `ProductSearch` finishes after 7 units with
    0 solutions (5 dead ends on constraint 0, 1 on 1) and `RefutationChecker` accepts the refutation
    (SC-R03G1701-007); commit with `certifiedImpossible` reports `impossible`; a judgement written in the test that
    ripens a fruit when any one arriving beam has its hue solves the start;
  - counterexample 2 (`r03-g17-cx-stop`): the start reports `unripe(dark: [1], bruised: [], lost: [1])`; exactly one
    of 6 settings solves (dir 4, 3 steps away by 2 sequences); the search does 7 units and finds one solution [4]
    (5 dead ends on constraint 0); a pass-through judgement written in the test solves none;
  - counterexample 3 (`r03-g17-cx-loop`): the start reports `unripe(dark: [], bruised: [], lost: [0])`; exactly one
    setting solves (dir 0, 2 steps away by one sequence); at dir 1 beam 0 ends `loop`; the search does 7 units and
    finds one solution [0] (5 dead ends on constraint 0); a judgement that ignores loops, written in the test, solves
    2 settings (dir 0 and dir 1). — Verified 2026-12-23: PhotonOrchardCounterexampleTests (13 tests: fixture tallies, ProductSearch 19/13/2, cx-twin refutation, cx-stop, cx-loop, four variant judgements) pass in R03-G17-01.host-core-r2/-r3/-r4 exit 0 (66 tests in 5 suites)

## Phase 7: Platforms, CI, regression and close

- [X] T-R03G1701-017 Record the pinned fingerprints, readout hashes, judgement digests and replay chain after two
  agreeing host runs, each equal to the Python prediction. Then, once `DevToolsSecurity -status` reports Developer
  mode enabled, run the simulator checks, iOS 27.2 first, then iOS 26.5:
  - `--name core-27` and `--name core-26`: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    PhotonOrchardCoreTests`;
  - `--name math-27` and `--name math-26`: `--package Packages/VisualCore --scheme VisualCore-Package --only-testing
    VisualCoreMathTests/LatticeAxisTests --only-testing VisualCoreMathTests/GridPointLatticeTests`. — Verified 2026-12-24: pins agree in two host runs (host-core-r2, host-core-r3, host-core-r4, host-core-r5 exit 0, no RECORD left); simulator checks core-26, core-27, math-26, math-27 exit 0 after the owner enabled Developer Tools
- [X] T-R03G1701-018 (lead) Add `PhotonOrchard` to round-three group c (the filter in ci.yml ending in
  `|InterferenceOrchard|ColorVaults`) of the "ExperiencesRound03 host tests" matrix (research S8) and run the covering
  command locally: `--name ci-mirror -- swift test --package-path Packages/ExperiencesRound03 --filter` with that
  filter plus `|PhotonOrchard` (split by suite if it would pass 540 s). — Verified 2026-12-23: ci.yml group c filter ends in |ColorVaults|PhotonOrchard (committed a18773a3c); R03-G17-01.ci-mirror exit 0 (12 test runs, 1,261 tests, 242 s)
- [X] T-R03G1701-019 (lead) Documented-API check: `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/PhotonOrchard`. The shared pieces' own `///` docs are proven by `api`. — Verified 2026-12-23: R03-G17-01.documented-api exit 0 (every VisualCore API the game uses is documented)
- [X] T-R03G1701-020 Run the VisualCore host tests once on the changed sources (`--name baseline-host -- swift test
  --package-path Packages/VisualCore`) and the reference regression in two chunks (`--name reference-1`, `--name
  reference-2`; reference-2 is a simulator run and waits on the owner step like T-017). — Verified 2026-12-24: baseline-host, reference-1, reference-2 exit 0 (reference-2 after the owner enabled Developer Tools)
- [X] T-R03G1701-021 Docs: update `docs/automatedtesting.md` (the new target, the shared pieces and their commands)
  and the README (the R03-G17 row, the package rows). Then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-23: docs/automatedtesting.md entry (seventeenth core target, lifts, pins, commands) and README rows (R03-G17, package list) added; R03-G17-01.docs exit 0 (578 dossiers, 0 problems)
- [X] T-R03G1701-022 Run the script tests on their own in three parts (`--name script-tests-a`, `-b`, `-c` --
  `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`, `'__main__.[M-Z]*'`, `'tool_tests_*'`). — Verified 2026-12-23: R03-G17-01.script-tests-a/-b/-c exit 0 (557, 508 and 325 tests, run alone)
- [X] T-R03G1701-023 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record the gate (or block it on the owner step while
  T-017 and reference-2 wait). — Verified 2026-12-24: converge audit traced every FR/SC and acceptance scenario to source and to tests that passed in core-27 and core-26 (67 tests each; math 11); nothing appended; catalog-held exit 0 last

## Dependencies and parallel work

- Phase 1 → Phase 2 (agent A's lifts) → Phases 3 … 6; T-017 … T-023 after every source task.
- In parallel: agent A's four files; agent B's fixtures, level and field files; agent C's play and puzzle files;
  agent D's counterexample file. B, C and D code against the contract and A's contract signatures, so all four draft
  at once in the scratchpad copy; the lead installs A first, then B, C and D, and runs host-math, then host-core.
- Story order: US1 (level) → US3 (field) → US2/US4 (play) → US5 (puzzle); each story's tests are written before its
  source file.

## Implementation strategy

MVP is US1 plus the shared lifts (a level that loads, round-trips and refuses bad data). Each later phase adds one
file pair with its tests; pins are recorded only after two agreeing host runs; the gate is blocked, not failed, while
the simulator checks wait on the owner's Developer Tools step.

## Phase 8: Convergence

- [X] T-R03G1701-024 Add a test to `PhotonOrchardFieldTests.swift`: `trace`, `readout` and `judge` on a setting that
  is too short (missing entries take the level's start direction), too long (extra entries dropped) or holds
  directions −1, 6 and 13 (wrapped modulo 6) equal the same calls on the normalized setting and never trap; an
  emitter index −1 or 4 gives an empty `out` beam; state the same rule in the contract's Field section per
  FR-R03G1701-006 (partial) — Verified 2026-12-23: malformedSettingsReadAsTheirNormalizedSetting (short, empty, long, out-of-range settings; emitters −1 and 4) passes in R03-G17-01.host-core-r5 exit 0 (67 tests); contract §Malformed settings added
- [X] T-R03G1701-025 State in the contract's readout-hash text that `<cells entered>` is the number of cells the beam
  entered (the count the code and the pinned hashes use), per FR-R03G1701-006 (partial) — Verified 2026-12-23: contract readout-hash text now reads <number of cells entered>, the count the pinned hashes (green in R03-G17-01.host-core-r5) use
