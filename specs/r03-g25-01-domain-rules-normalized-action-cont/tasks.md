# Tasks: R03-G25-01 — Geode Locksmith: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/geode-locksmith-core.md](contracts/geode-locksmith-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G25-01 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove. Nothing is installed in the working tree while an evidence
  chain runs; agents draft in the scratchpad.
- **Ownership (one writer per file, plan §Parallel work and ownership):**
  - Agent E: `HexCell.swift` and `HexCellTests.swift`.
  - Agent A: the Level and Geode files, `GeodeLocksmithTestFixtures.swift` and `GeodeLocksmithLevelTests.swift`.
  - Agent B: the Play and Puzzle files and `GeodeLocksmithPlayTests.swift`.
  - Agent C: `GeodeLocksmithGeodeTests.swift`.
  - Agent D: `GeodeLocksmithPuzzleTests.swift` and `GeodeLocksmithCounterexampleTests.swift`.
  - The lead: Package.swift, the Snowflake alias, the API baseline, ci.yml, the README, the documents, installation,
    every run, every pin, every tick and every commit. Agents A … D code against the contract (`HexCell` included)
    and agent A's fixture signatures.
- **One VisualCore change** (research S1): `HexCell`. The API baseline gains only its declarations; the VisualCore
  host tests run once and the reference regression runs in two chunks (the simulator chunk waits on the owner step).
- **Fixtures:** the ten fixed levels of data-model.md §Fixed levels written in Swift in
  `GeodeLocksmithTestFixtures.swift`; no random source (the catalogue's seed is first used by the level compiler of
  R03-G25-02); pseudo-random sets come from a linear congruential sequence written in the test, seed 1. Pins stay
  "RECORD" until two host runs agree; each pin is first predicted by the Python model of research S7, and the pin
  check records an Issue while a pin is "RECORD", so a placeholder can never pass. Fixture functions throw the typed
  `GeodeLocksmithError` and tests call them with `try`; `checkPin(_ label:, _ actual:, _ pinned:)` names the pin it
  checks. Every fixture bound below was checked against data-model.md and the model's runs before it was written
  (each of the ten levels passes the model's validation: R 2 or 3, 1 … 36 crystals at distance 1 … R with every
  ring holding one, turns 0 … 5, normal 0 … 5, offset −R … R, locked rings sorted and in range, 1 … 36 target cells
  at distance 1 … R, budget 1 … 40, start not solved).
- **Lessons of R03-G10-01 … R03-G24-01 carried up front:**
  - `ProductSearch.run` asks `violated` at the root and counts a full prefix with no violation as a solution, so the
    constraint form must report a failing full assignment as constraint 0 or 1 and be nil only when it solves.
  - The cut's side comes only from `HalfSpace.isStrictlyInside` on the plane (a, b, c, d) = (n, 0, offset + 1), so
    n·(q, r) < offset + 1, that is n·(q, r) ≤ offset; no local inequality in the kernel (the tests' independent
    evaluation writes its own on purpose, with a literal normal table, literal inequalities and its own turn
    arithmetic).
  - `applied` refuses exactly what play refuses on the state (a ring outside 0 … R − 1, a locked ring, a step other
    than ±1, an offset past the rim), so the puzzle's moves and play agree.
  - `PuzzleValidator` saturates its path and solved-state counts at 2, and its explored count is the states within
    maxLength: tests count shortest sequences and solving states themselves and read explored from the first run
    (the model's 260 states within 4 edits).
  - `ProductSearch` work counts are read from the first host run, never predicted.
  - Long `describe` and `#expect` expressions are split into small typed constants (type-check timeouts).
  - Colour-word checks compare whole words.
  - Malformed states never trap: the geode's functions are tested on short, long and out-of-range states.
  - Every literal a test compares with (keys, judgement texts, move lists, counts) is printed by the model in
    `.autonomy/private/lead-scripts/g2501/`, never typed from memory.
  - Counterexample variants are built with a start that does not solve: the variant helper takes a `start:` and the
    model names a non-solving start.
  - Every doc bound is checked against the widest fixed level: moves at most 2R + 4 = 10 (`deep`; `wide` has 9 at
    its start, its offset at the rim); crystals at most 36 (`wide` has 17); states at most 9,072 (`deep`, `wide`).
  - Every new public name is grepped against VisualCore and all cores before drafting; `HexCell` and the
    `GeodeLocksmith` names were checked on 2026-12-23.
  - Simulator package tests need Developer Tools access on this Mac; while the owner step of 2026-12-22
    (docs/release/owner-devtools-blocked-2026-12-22.md) is open they are held: check `DevToolsSecurity -status` first
    and never start a run that can only time out.
  - The first host run may fail only on "RECORD" pins; the printed values are compared with the Python predictions
    before any pin is written.
  - A VisualCore change needs its API baseline in the same push as the source (CI's public-API check).
- **No device or owner tasks** in this feature ([device] and [owner] items: none).

## Phase 1: Setup

- [X] T-R03G2501-001 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `GeodeLocksmithCore`, the target `GeodeLocksmithCore` (path `GeodeLocksmith/Core`, depending on VisualCoreMath and
  VisualCoreSimulation) and the test target `GeodeLocksmithCoreTests` (path `GeodeLocksmith/CoreTests`), with an
  "R03-G25-01" comment. Proven by `host-core`. — Verified 2026-12-23: host-core (first build: only the 29 RECORD pins failed; all 10 fingerprints, 3 readout hashes and 10 digests equal to research S7, explored 260 equal to the model) and host-core-2 exit=0, 70 tests in 5 suites

## Phase 2: Shared — the `HexCell` lift (blocks every game file)

- [X] T-R03G2501-002 [P] Write tests first in `Packages/VisualCore/Tests/VisualCoreMathTests/HexCellTests.swift`
  (agent E): `text` (`1.-2`, `0.0`); `<` row-major (r, then q) on a shuffled list from the linear congruential
  sequence (seed 1); `rotated()` of 2.-1 gives 1.1, then -1.2, -2.1, -1.-1, 1.-2 and back to 2.-1; `rotated(by:)` for
  turns −7 … 13 equals that many single turns modulo 6; `distance` (0 at 0.0, 2 at 2.-1, 3 at -3.3); `directions`
  equal the literal table (1,0) (0,1) (−1,1) (−1,0) (0,−1) (1,−1); `neighbours()` of 0.0 in that order; `ring(0)` is
  [0.0], `ring(1)` is `0.-1 1.-1 -1.0 1.0 -1.1 0.1`, `ring(2)` is `0.-2 1.-2 2.-2 -1.-1 2.-1 -2.0 2.0 -2.1 1.1 -2.2
  -1.2 0.2`, `ring(3)` has 18 cells all at distance 3 in row-major order, `ring(-1)` is empty; every ring cell turned
  keeps its distance; `Codable` keys `q` and `r`. Evidence: `--name host-math -- swift test --package-path
  Packages/VisualCore --filter HexCellTests`. — Verified 2026-12-23: R03-G25-01.host-math exit=0, 9 tests in HexCellTests
- [X] T-R03G2501-003 Write `Packages/VisualCore/Sources/VisualCoreMath/HexCell.swift` (agent E) following contract
  §Shared, with `///` docs stating range (|q|, |r| ≤ `Int.max / 4`), exactness and cost on every public member; turns
  wrapped with `RingTurns.wrapped(_:count: 6)`. Evidence: `host-math`. — Verified 2026-12-23: R03-G25-01.host-math exit=0
- [X] T-R03G2501-004 (lead) Make `SnowflakeFoundryCell` an alias: in
  `Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryLevel.swift` replace the struct by
  `public typealias SnowflakeFoundryCell = HexCell` with a `///` comment naming the lift; nothing else changes.
  Evidence: `--name snowflake-core -- swift test --package-path Packages/ExperiencesRound03 --filter
  SnowflakeFoundryCoreTests` (71 tests, all 22 pins unchanged). — Verified 2026-12-23: R03-G25-01.snowflake-core exit=0, 71 tests, all 22 Snowflake Foundry pins unchanged
- [X] T-R03G2501-005 (lead) Update the API baseline (`python3 scripts/check_public_api.py --update`, then `--name api
  -- python3 scripts/check_public_api.py`): only the `HexCell` declarations are added, nothing else changes (diff of
  `docs/api/visualcore-public-api.txt`). — Verified 2026-12-23: baseline gains only the 11 HexCell lines; R03-G25-01.api exit=0

## Phase 3: Foundational — the fixtures (blocks every story)

- [X] T-R03G2501-006 [P] Write
  `Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithTestFixtures.swift` (agent A): the ten fixed
  levels of data-model.md §Fixed levels exactly (`enum GeodeLocksmithFixtures`, each
  `static func <name>() throws(GeodeLocksmithError) -> GeodeLocksmithLevel`; crystals and targets as literal cell
  lists in row-major order; the three `cx` levels with `certifiedImpossible: true`; `r03-g25-solo` locking ring 0 and
  `r03-g25-locked` ring 1; no other level locks); a `variant(_:target:start:)` helper that rebuilds a level with
  another target and start and `certifiedImpossible: false`; the linear congruential sequence (seed 1); an
  independent plain evaluation (its own literal normal table, its own turn arithmetic ((q, r) → (−r, q + r) applied
  t times), its own inequality n·(q, r) ≤ d and its own row-major judgement, not `HalfSpace`, `RingTurns`, `HexCell`
  methods or the kernel) of placed crystals, keys and the judgement; an enumeration of every state (free turns,
  normal, offset) written in the test; and `checkPin(_:_:_:)` that records an Issue while a pin is "RECORD". — Verified 2026-12-23: host-core (first build: only the 29 RECORD pins failed; all 10 fingerprints, 3 readout hashes and 10 digests equal to research S7, explored 260 equal to the model) and host-core-2 exit=0, 70 tests in 5 suites

## Phase 4: User Story 1 — an exact, versioned geode (P1) 🎯

- [X] T-R03G2501-007 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithLevelTests.swift` (agent A):
  - the 10 fixed levels round-trip byte for byte (`CanonicalJSON`) and decode only canonical bytes (`encoding`
    otherwise); the fixture's canonical bytes equal contract §Texts exactly; the fingerprints equal pinned constants
    ("RECORD" until two host runs agree; predicted in research S7);
  - at least one refusal per `r3-g25.*` code of data-model.md (13 codes plus `encoding`), each on the fixture:
    version 2 (`version`); an id that is not a slug or longer than 32 (`id`); rings 1 and 4 (`rings`); no crystal, 37
    crystals, unequal lengths (`crystals`); a crystal on the core 0.0, a crystal at distance 3 on an R = 2 level,
    crystals out of row-major order, a repeated crystal, no crystal on ring 1 (`crystalCells`); 1 or 3 turns, a turn
    6, a turn −1 (`turns`); normal 6 and −1 (`cutNormal`); offset 3 and −3 on R = 2 (`cutOffset`); locked unsorted,
    repeated, 2 on R = 2, three entries on R = 2 (`locked`); no target cell, 37 cells, unequal lengths, cells out of
    row-major order (`target`); a target cell 0.0, a target cell at distance 3 on R = 2 (`targetCells`); budget 0 and
    41 (`budget`); the fixture with its solving state `43/2/1` as start (`startSolved`);
  - the validation order of data-model.md (a level with two faults reports the earlier);
  - `crystals` (row-major), `crystals(ring:)` (ring 0 `0.-1 1.-1`, ring 1 `2.-2 2.0 -2.1` for the fixture, [] for
    ring 2 and −1), `target`, `freeRings` ([0, 1] for the fixture, [1] for `solo`, [0] for `locked`),
    `startState.line` (`51/1/1`; `20/5/-1` for `solo`; `315/5/0` for `deep`) and `GeodeLocksmithError.reasonCode`
    (`r3-g25.<code>`). — Verified 2026-12-23: host-core (first build: only the 29 RECORD pins failed; all 10 fingerprints, 3 readout hashes and 10 digests equal to research S7, explored 260 equal to the model) and host-core-2 exit=0, 70 tests in 5 suites
- [X] T-R03G2501-008 [US1] Write `Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithLevel.swift`
  (agent A) following the contract and the data model ("rings R, 2 or 3; crystalQ, crystalR equal lengths, 1 … 36
  entries; every crystal at distance 1 … R, strictly increasing row-major (distinct), every ring 1 … R holding at
  least one; turns R entries, each 0 … 5; cutNormal 0 … 5; cutOffset −R … R; locked sorted, distinct, each
  0 … R − 1, at most R entries; targetQ, targetR equal lengths, 1 … 36 entries, strictly increasing row-major; every
  target cell at distance 1 … R; budget 1 … 40; the stored turns and cut do not solve the level"), validating in that
  order, encoding with `CanonicalJSON`, the id with `CurriculumText.isSlug(id, maxLength: 32)`, `GeodeLocksmithError`
  conforming to `ReasonCodedError`, the fingerprint as `StableHash.sha256Hex(Array(canonicalData()))`, and
  `GeodeLocksmithState`, `GeodeLocksmithEdit` with their texts. Evidence: `--name host-core -- swift test
  --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithCoreTests`. — Verified 2026-12-23: host-core (first build: only the 29 RECORD pins failed; all 10 fingerprints, 3 readout hashes and 10 digests equal to research S7, explored 260 equal to the model) and host-core-2 exit=0, 70 tests in 5 suites

## Phase 5: User Story 3 — exact win predicate (P1)

- [X] T-R03G2501-009 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithGeodeTests.swift` (agent C):
  - **Ids:** `ringID` / `ring(id:rings:)` round-trip ring indices 0 … R − 1 (`g1` … `gR`) for R 2 and 3; `g0`, `g3`
    on R = 2, `g4` on R = 3, `g01`, `G1`, `g`, `g-1`, `x` refused; `ringID(R)` and `ringID(-1)` nil.
  - **Normals and cut:** `normals` equals (1,0) (1,1) (0,1) (−1,0) (−1,−1) (0,−1); `cutPlane(normal: 1, offset: 1)`
    is (a, b, c, d) = (1, 1, 0, 2); `cutPlane(normal: 6, …)` is nil; `onCutSide` equals the independent inequality on
    every cell within distance 3 for every normal and offset −3 … 3.
  - **Placement and keys:** on every state of the fixture, the three counterexamples, `solo`, `locked` and `tight`,
    and on 200 states of `deep` and of `wide` from the linear congruential sequence (seed 1), every ring's placed
    crystals, the key and the judgement equal the independent evaluation; the fixture's start `51/1/1` places ring 1
    at `0.-1 -1.0` and ring 2 at `-1.-1 2.0 0.2` and lays open `-1.-1 0.-1 -1.0`.
  - **Judgements:** at least 8 fixed states, each equal to the independent evaluation and to the model's text:
    `solved` (the fixture's `43/2/1`; `tight`'s `12/0/1` and `12/0/0`; `deep`'s `335/3/1`); `missing:2.-1` (the
    fixture's start and `41/1/1`, `00/0/-2` with key `-2.1`); `missing:-1.1` (`43/2/0`); `excess:-2.2` (`43/1/1`,
    `43/2/2`, `43/0/2`); `missing:2.-2` with an empty key (`cx-shape`'s start `00/0/0`); `missing:0.-2` (`plain`'s
    start, key `1.-2 1.-1 1.0 1.1`); `impossible` on a certified level while `physicalJudge` evaluates the geometry.
  - **Constraint form:** `constraintCount` is 2; `domainSizes` is [6, 5, 6, 6] for the fixture, [6, 5, 6] for
    `solo` and `locked`, [6, 7, 6, 6, 6] for `deep`; for every full assignment of every fixed level `firstViolation`
    is nil exactly when the state solves, 0 for `missing` and 1 for `excess`; on every prefix of the fixture, the
    counterexamples, `solo`, `locked` and `tight` it is sound against a brute-force check written in the test (no
    refuted prefix has a solving completion); the fixture refutes 1,271 of its 1,297 prefixes; no prefix of a
    solution is refuted; prefixes of length 0 and 1 violate nothing; `violates(_:prefix:constraint:)` is true for
    every violated constraint; `state(values:)` refuses out-of-domain values and wrong lengths and keeps locked rings
    as stored.
  - **Moves:** `moves` at the fixture's start gives, in order, `01/1/1`, `41/1/1`, `52/1/1`, `50/1/1`, `51/2/1`,
    `51/0/1`, `51/1/2`, `51/1/0`; on `locked` `10/2/0`, `50/2/0`, `00/3/0`, `00/1/0`, `00/2/1`, `00/2/-1`; on `solo`
    `21/5/-1`, `25/5/-1`, `20/0/-1`, `20/4/-1`, `20/5/0`, `20/5/-2`; on `wide` (offset at the rim) `441/5/3`,
    `241/5/3`, `351/5/3`, `331/5/3`, `342/5/3`, `340/5/3`, `341/0/3`, `341/4/3`, `341/5/2`; `applied` is nil for ring
    R, ring −1, a step 0 or 2, a locked ring and an offset shift past the rim.
  - **Malformed states:** `placed`, `key`, `readout`, `judge`, `readoutHash`, `onCutSide` and `describe` do not trap
    on states with 0, 1 or 4 turns, turns −1 or 7, a normal −1 or 6, an offset 9; a missing turn counts as 0, turns
    are taken modulo 6, a bad normal gives an empty key.
  - **Hashes:** `readoutHash` of the fixture's `51/1/1`, `43/2/1` and `43/1/1` and `judgementDigest` of every fixed
    level are pinned by the "RECORD" rule (research S7: all thirteen predicted).
  - **Texts:** `describe(cell:)`, `describe(ring:)` and `describeCut` name cells, rings, turns, crystals, the cut's
    side, key and target membership and lock state with numbers, never a colour word alone (whole-word comparison);
    "" for the core, a cell farther than R or a ring outside 0 … R − 1. — Verified 2026-12-23: host-core (first build: only the 29 RECORD pins failed; all 10 fingerprints, 3 readout hashes and 10 digests equal to research S7, explored 260 equal to the model) and host-core-2 exit=0, 70 tests in 5 suites
- [X] T-R03G2501-010 [US3] Write `Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithGeode.swift`
  (agent A) using `HexCell`, `HalfSpace` (`init(a:b:c:d:)`, `isStrictlyInside`), `GridPoint`, `ReachableDigest` and
  `StableHash`, with the constraint form and the texts of the contract. Evidence: `host-core`. — Verified 2026-12-23: host-core (first build: only the 29 RECORD pins failed; all 10 fingerprints, 3 readout hashes and 10 digests equal to research S7, explored 260 equal to the model) and host-core-2 exit=0, 70 tests in 5 suites

## Phase 6: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G2501-011 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithPlayTests.swift` (agent B):
  - **Fixed script** of at least 40 actions on the fixture and `r03-g25-solo`: exact states and rejections; every
    rejection leaves the fingerprint unchanged and carries its reason and the cue of spec §Replay, invalid actions, in
    the spec's check order. Rejections covered: `unknownRing` (`g3`, `g0`, `x`), `stepOutOfRange` (ring step 2 and
    0, cut step −2), `lockedRing` (`g1` on `r03-g25-solo`), `cutOutOfRange` (shift +1 at offset 2), `budgetExhausted`,
    `levelEnded` (turn, undo and commit after `solved` and after `impossible`), `staleTick`, `nothingToUndo`,
    `nothingToRedo`. The SHA-256 of the script's fingerprints, each followed by LF, is pinned ("RECORD" rule;
    FR-R03G2501-011 replay).
  - **Acceptance scenarios** US2 and US4 exactly as written (turn `g1` by −1: one edit, `41/1/1`, `missing:2.-1`;
    the refusals of US2 scenario 2; budget 6 spent refuses edits while undo works; two edits undone twice restore the
    start fingerprint).
  - **Commit outcomes:** solved after the 4-edit witness (`g1` −1, `g2` +1, `g2` +1, cut +1); a failed commit that
    leaves play open with state, edits and history unchanged; a commit with the budget spent; a repeated commit with
    the same judgement; `impossible` on a `certifiedImpossible` level; an edit costs 1, the other actions none.
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints, including an undone restart, a restart
    at the start, and redo cleared by a new action and by a restart; the same accepted actions on different ticks
    give the same fingerprints. — Verified 2026-12-23: host-core (first build: only the 29 RECORD pins failed; all 10 fingerprints, 3 readout hashes and 10 digests equal to research S7, explored 260 equal to the model) and host-core-2 exit=0, 70 tests in 5 suites
- [X] T-R03G2501-012 [US2] [US4] Write `Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithPlay.swift`
  (agent B) following the contract's action rules and the check order of spec §Replay, invalid actions; undo and redo
  through `SnapshotHistory`; the fingerprint through `CanonicalJSON.fingerprint`, excluding the last tick. — Verified 2026-12-23: host-core (first build: only the 29 RECORD pins failed; all 10 fingerprints, 3 readout hashes and 10 digests equal to research S7, explored 260 equal to the model) and host-core-2 exit=0, 70 tests in 5 suites

## Phase 7: User Story 5 — puzzle contract (P2)

- [X] T-R03G2501-013 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithPuzzleTests.swift` (agent D):
  - moves in fixed order: `GeodeLocksmithGeode.moves(level, state)`;
  - `apply` returns nil exactly where play refuses the edit;
  - `isSolved` equals "`physicalJudge` is solved" on every state of the fixture;
  - `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal`, `FairnessBudget(maxLength: 4)` and the
    4-edit witness gives `valid` and shortest 4 on `r03-g25-fx-small` (SC-R03G2501-006), with 1 solved state and 2
    paths (saturated); with uniqueness `.solution` it gives `notUnique` (12 shortest sequences); explored is read from
    the first run and compared with the model's 260 states within 4 edits (research S5; a difference is traced, not
    pinned blindly). — Verified 2026-12-23: host-core (first build: only the 29 RECORD pins failed; all 10 fingerprints, 3 readout hashes and 10 digests equal to research S7, explored 260 equal to the model) and host-core-2 exit=0, 70 tests in 5 suites
- [X] T-R03G2501-014 [US5] Write `Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithPuzzle.swift`
  (agent B) with rulesID `r03-g25-geode-locksmith`, State `GeodeLocksmithState` and Move `GeodeLocksmithEdit`.
  Evidence: `host-core`. — Verified 2026-12-23: host-core (first build: only the 29 RECORD pins failed; all 10 fingerprints, 3 readout hashes and 10 digests equal to research S7, explored 260 equal to the model) and host-core-2 exit=0, 70 tests in 5 suites
- [X] T-R03G2501-015 [P] [US3] [US5] Write
  `Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithCounterexampleTests.swift` (agent D):
  - `r03-g25-fx-small`: the start is `missing:2.-1` with 8 moves; 1,080 reachable states, the farthest 12 edits away,
    9 / 40 / 118 / 260 / 457 within 1 … 5 edits (cumulative, the start included); 1,071 missing, 8 excess (all
    `excess:-2.2`) and exactly one solving state `43/2/1` by 12 shortest sequences; a `ProductSearch` with the
    constraint form finds exactly that state (work counts read from the first run);
  - counterexample 1 (`r03-g25-cx-mass`): 864 `missing:1.0` and 216 `missing:-1.1`; an exhaustive `ProductSearch`
    finishes with 0 solutions and `RefutationChecker` accepts the refutation (SC-R03G2501-007); commit with
    `certifiedImpossible` reports `impossible`; the variant with target `1.0 -2.1 0.1` and start `51/1/1`
    (`missing:1.0`) has exactly one solving state `20/0/1`, 5 edits away by 40 sequences;
  - counterexample 2 (`r03-g25-cx-shape`): all 1,080 states read `missing`; ring 2's two placed crystals are
    neighbours under every turn; 0 solutions by `ProductSearch`; the variant with target `2.-2 2.-1 1.0` and start
    `00/0/0` (`missing:2.-2`) has 14 solving states, the nearest 2 edits away (`00/0/2`, `00/2/0`, `00/4/0` by 1
    sequence each, `00/1/1` by 2);
  - counterexample 3 (`r03-g25-cx-cleave`): 960 missing and 120 excess; every state whose cut holds both target cells
    has offset ≥ 0 and holds a ring-1 crystal; 0 solutions by `ProductSearch`; the variant with the single target
    `2.-2` and start `01/0/0` (`missing:2.-2`) has 24 solving states, the nearest `00/2/-2`, 5 edits away by 30
    sequences;
  - each count equal to the independent evaluation of `GeodeLocksmithTestFixtures.swift`. — Verified 2026-12-23: host-core (first build: only the 29 RECORD pins failed; all 10 fingerprints, 3 readout hashes and 10 digests equal to research S7, explored 260 equal to the model) and host-core-2 exit=0, 70 tests in 5 suites

## Phase 8: Platforms, CI and close

- [X] T-R03G2501-016 Record the pinned fingerprints, readout hashes, judgement digests and replay chain after two
  agreeing host runs, each equal to the Python prediction. Then, once `DevToolsSecurity -status` reports Developer
  mode enabled, run the simulator checks, iOS 27.2 first, then iOS 26.5: `--name core-27` and `--name core-26`:
  `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2|sim-26.5 --action test --only-testing GeodeLocksmithCoreTests`. — Verified 2026-12-24: pins agree in two host runs (host-core-2 exit 0, no RECORD left); simulator checks core-26, core-27 exit 0 after the owner enabled Developer Tools
- [X] T-R03G2501-017 (lead) Add `GeodeLocksmith` to round-three group c (the filter in ci.yml ending in
  `|AuroraGeode|SnowflakeFoundry`) of the "ExperiencesRound03 host tests" matrix with a comment line (research S8)
  and run the covering command locally: `--name ci-mirror -- swift test --package-path Packages/ExperiencesRound03
  --filter` with that filter plus `|GeodeLocksmith` (split by suite if it would pass 540 s). — Verified 2026-12-23: GeodeLocksmith added to group c with a comment line; R03-G25-01.ci-mirror exit=0 (the whole group c filter)
- [X] T-R03G2501-018 (lead) Documented-API check, one source tree per run: `--name documented-api -- python3
  scripts/check_documented_api.py --sources Packages/ExperiencesRound03/GeodeLocksmith` and `--name
  documented-api-snow` with `--sources Packages/ExperiencesRound03/SnowflakeFoundry` (HexCell's other consumer). — Verified 2026-12-23: R03-G25-01.documented-api and documented-api-snow exit=0
- [X] T-R03G2501-019 Run the VisualCore host tests once on the changed sources (`--name baseline-host -- swift test
  --package-path Packages/VisualCore`) and the reference regression in two chunks (`--name reference-1 -- python3
  scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean`;
  `--name reference-2` with `reference-test-anglerendering-ios27 reference-test-anglerendering-ios26
  projectm-reference-ios27 projectm-reference-ios26` is a simulator run and waits on the owner step like T-016). — Verified 2026-12-24: baseline-host, reference-1, reference-2 exit 0 (reference-2 after the owner enabled Developer Tools)
- [X] T-R03G2501-020 Docs: update `docs/automatedtesting.md` (the new target, the shared cell and their commands) and
  the README (the R03-G25 row, the VisualCoreMath row). Then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-23: automatedtesting.md entry and README R03-G25 row added; R03-G25-01.docs exit=0
- [X] T-R03G2501-021 Run the script tests on their own in three parts (`--name script-tests-a`, `-b`, `-c` --
  `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`, `'__main__.[M-Z]*'`, `'tool_tests_*'`). — Verified 2026-12-23: R03-G25-01.script-tests-a, -b, -c exit=0
- [X] T-R03G2501-022 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record the gate (or block it on the owner step while
  T-016 and reference-2 wait). — Verified 2026-12-24: converge audit traced every FR/SC and acceptance scenario to source and to tests that passed in core-27 and core-26 (70 tests each; HexCell math tests passed); host-core-r3 on the current tree exit 0 (70); nothing appended; catalog-held exit 0 last

## Dependencies and parallel work

- T-001 first; T-002/T-003 (`HexCell`) block every game source; T-004 and T-005 follow T-003; T-006 (fixtures)
  blocks every game test file.
- Agents E and A–D draft in parallel, one writer per file: E (T-002, T-003), A (T-006, T-007, T-008, T-010), B (T-011,
  T-012, T-014), C (T-009), D (T-013, T-015). Tests come before the code they prove; A … D code against the contract
  (`HexCell` included) and A's fixture signatures, so all five draft at once in the scratchpad; the lead installs
  them and runs `host-math`, `snowflake-core`, `api` and `host-core`.
- T-016 … T-021 follow the first green host run; T-022 closes.
- Story order and MVP: the shared phase, then User Story 1 (T-006 … T-008), then US3 (T-009, T-010), US2/US4 (T-011,
  T-012) and US5 (T-013 … T-015); each story's tests are written before its source file.

## Analyze amendments (2026-12-23)

- A1 (HIGH, I1): T-015's cx-cleave variant keeps the level's stored start `01/0/0` (not `00/0/0`); its 24 solving
  states and the nearest `00/2/-2` (5 edits, 30 sequences) were computed from it (model re-run 2026-12-23).
- A2 (MEDIUM, I2): `check_documented_api.py` takes one `--sources` path, so T-018 runs twice (GeodeLocksmith and
  SnowflakeFoundry); `HexCell`'s own `///` docs are proven by `api` and `host-math`.
- A3 (MEDIUM, A1): the cut lesson keeps the rule's offset apart from the plane's d (d = offset + 1, c = 0, strict).
- A4 (LOW, U1): re-checked by the model: no prefix of length 0 or 1 is refuted on any of the ten levels; `cx-shape`'s
  ring-2 crystals `2.-2 2.-1` are neighbours under all six turns; `cx-cleave` has 120 states holding both target cells,
  all with offset ≥ 0 and a ring-1 crystal in the key (they are its 120 excess states).
- A5 (LOW, C1): traceability by id: FR-001 … 003 → T-006 … T-008; FR-004 … 007 → T-009, T-010; FR-008, 009 → T-011,
  T-012; FR-010 → T-013, T-014; FR-011 → T-011; FR-012 → T-003 … T-005, T-008, T-010, T-018; SC-001, 002 → T-007;
  SC-003, 005 → T-011; SC-004 → T-009; SC-006 → T-013; SC-007 → T-015; SC-008 → T-009, T-016.
- Signatures checked against committed code: `HalfSpace.isStrictlyInside(_:planes:)` (HalfSpace+Ray.swift),
  `RingTurns.wrapped(_:count:)`, `PuzzleUniqueness.goal` / `.solution`, `FairnessBudget(maxLength:)`,
  `ReachableDigest.sha256(from:limit:line:successors:)` (nil only past the limit; every level has at most 9,072
  states), `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)`, `RefutationChecker.verify`.
  `SnowflakeFoundryCell`'s members (q, r, init, text, `rotated()`, `<`, Codable keys q and r) are all kept by
  `HexCell`; no `HexCell` exists in Packages; Snowflake Foundry has no package manifest.
- Game identity: one mechanic (nested rings turned about a core and one lattice half-plane cut, judged as an exact
  key); the shader signature belongs to R03-G25-05.
- Stale assumptions to verify before execution: the owner's Developer Tools step still open (`DevToolsSecurity
  -status`); the ci.yml group c filter still ending `|SnowflakeFoundry`; `HexCell` and the `GeodeLocksmith` names
  still unused.

## Phase 9: Convergence

- [X] T-R03G2501-023 Finish the lift in Snowflake Foundry: `SnowflakeFoundryMould.neighbours(_:)` returns
  `cell.neighbours()` and `SnowflakeFoundryMould.ring` is built from `HexCell.directions` (same order, same public
  tuple type), so no game keeps its own copy of the hexagonal neighbour table; evidence `--name snowflake-core-2`
  (71 tests, every pin unchanged) and `documented-api-snow-2` per plan: HexCell lift, research S1 (partial) — Verified 2026-12-23: R03-G25-01.snowflake-core-2 exit=0 (71 tests, every pin unchanged) and documented-api-snow-2 exit=0
