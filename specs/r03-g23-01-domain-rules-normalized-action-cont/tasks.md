# Tasks: R03-G23-01 — Aurora Geode: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/aurora-geode-core.md](contracts/aurora-geode-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G23-01 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove. Nothing is installed in the working tree while an evidence
  chain runs; agents draft in the scratchpad.
- **Ownership (one writer per file, plan §Parallel work and ownership):**
  - Agent A: `HalfSpace+Ray.swift` and `HalfSpaceRayTests.swift` (VisualCore).
  - Agent B: the Level and Crystal files, `AuroraGeodeTestFixtures.swift` and `AuroraGeodeLevelTests.swift`.
  - Agent C: the Play and Puzzle files and `AuroraGeodePlayTests.swift`.
  - Agent D: `AuroraGeodeCrystalTests.swift`.
  - Agent E: `AuroraGeodePuzzleTests.swift` and `AuroraGeodeCounterexampleTests.swift`.
  - The lead: Package.swift, the API baseline, ci.yml, the README, the documents, installation, every run, every pin,
    every tick and every commit. Agents B … E code against the contract, agent A's signatures and agent B's fixture
    signatures.
- **Fixtures:** the ten fixed levels of data-model.md §Fixed levels written in Swift in
  `AuroraGeodeTestFixtures.swift`; no random source (the catalogue's seed is first used by the level compiler of
  R03-G23-02); pseudo-random sets come from a linear congruential sequence written in the test, seed 1. Pins stay
  "RECORD" until two host runs agree; each pin is first predicted by the Python model of research S7, and the pin
  check records an Issue while a pin is "RECORD", so a placeholder can never pass. Fixture functions throw the typed
  `AuroraGeodeError` and tests call them with `try`; `checkPin(_ label:, _ actual:, _ pinned:)` names the pin it
  checks. Every fixture bound below was checked against data-model.md and the model's runs before it was written
  (each of the ten levels passes the model's validation: crystal 4 … 10, cuts within 0 … min(W, H) − 2 with every
  side of positive length, 1 … 4 sources on distinct interior points with aims 0 … 7, a free source, 8 masks 0 … 7
  zero on absent facets and not all zero, budget 1 … 40, start not solved).
- **Lessons of R03-G10-01 … R03-G22-01 carried up front:**
  - `ProductSearch.run` asks `violated` at the root and counts a full prefix with no violation as a solution, so the
    constraint form must report a failing full assignment as constraint 0, 1 or 2 and be nil only when it solves.
  - Ring residues come only from `RingTurns.wrapped(_:count:)` and exits only from `HalfSpace.firstExits`; no local
    modulo or rational in the kernel (the tests' independent evaluation writes its own on purpose, with a literal
    compass table and a hand-written ray march over exact fractions).
  - `applied` refuses exactly what play refuses on the setting (unknown source, value outside its dial, locked
    source, unchanged aim, a step outside the crystal or onto another source), so the puzzle's moves and play agree.
  - `PuzzleValidator` saturates its path and solved-state counts at 2, and its explored count is the states within
    maxLength: tests count shortest sequences and solving settings themselves and read explored from the first run.
  - `ProductSearch` work counts are read from the first host run, never predicted.
  - Long `describe` and `#expect` expressions are split into small typed constants (type-check timeouts).
  - Colour-word checks compare whole words ("stray" contains no colour, "anchored" contains "red").
  - Malformed settings never trap: the crystal's functions are tested on short, long and out-of-range settings.
  - Every literal a test compares with (exit lists, aurora masks, judgement texts, move lists, counts) is printed by
    the model in `.autonomy/private/lead-scripts/g2301/`, never typed from memory (R03-G21-01's wrong BFS literal,
    R03-G22-01's `strays:1` slip).
  - Counterexample variants are built with a start that does not solve (R03-G22-01's T-019): the variant helper takes
    a `start:` and the model names the first non-solving setting.
  - Every doc bound is checked against the widest fixed level: moves at most 4 · (7 + 8) = 60 (`r03-g23-wide` has 55
    at its start); interior at most 81 (`wide` has 73).
  - Every new public name is grepped against VisualCore and all cores before drafting; the `AuroraGeode` names and the
    three `HalfSpace` members were checked on 2026-12-23.
  - Simulator package tests and the reference regression's simulator chunk need Developer Tools access on this Mac;
    while the owner step of 2026-12-22 (docs/release/owner-devtools-blocked-2026-12-22.md) is open they are held:
    check `DevToolsSecurity -status` first and never start a run that can only time out.
  - The first host run may fail only on "RECORD" pins; the printed values are compared with the Python predictions
    before any pin is written.
- **No device or owner tasks** in this feature ([device] and [owner] items: none).

## Phase 1: Setup

- [X] T-R03G2301-001 Baseline: record the last VisualCore host-full run (`R03-G19-01.baseline-host`, exit 0) against
  the last change of `Packages/VisualCore` (`git log`: the R03-G19-01 lift, 12e3f4652); no baseline rerun on the
  unchanged tree before this feature's lift. — Verified 2026-12-23: the last change of Packages/VisualCore is 12e3f4652 (R03-G19-01 lift) and R03-G19-01.baseline-host exited 0 on it; no rerun before this feature's lift
- [X] T-R03G2301-002 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `AuroraGeodeCore`, the target `AuroraGeodeCore` (path `AuroraGeode/Core`, depending on VisualCoreMath and
  VisualCoreSimulation) and the test target `AuroraGeodeCoreTests` (path `AuroraGeode/CoreTests`), with an
  "R03-G23-01" comment. Proven by `host-core`. — Verified 2026-12-23: AuroraGeodeCore and AuroraGeodeCoreTests build; host-core (first build, only the 27 RECORD pins failed, every printed value equal to the Python prediction) and host-core-2 exit=0, 70 tests in 5 suites

## Phase 2: Foundational — the shared ray query and the fixtures (blocks every story)

- [X] T-R03G2301-003 [P] Write tests first in `Packages/VisualCore/Tests/VisualCoreMathTests/HalfSpaceRayTests.swift`
  (agent A), with `import VisualCoreMath` and Swift Testing:
  - `slack(at:)`: positive inside, 0 on the plane, negative outside for `HalfSpace(a: 1, b: 0, c: 0, d: 5)` at x = 3,
    5, 7; a 3D plane (1, 1, 1, 3) at (1, 1, 1) gives 0; exact at a point with coordinates near ±2⁶² (no trap).
  - `isStrictlyInside`: true inside a unit-square region, false on each of its edges and outside; true for [].
  - `firstExits`: the square 0 ≤ x, y ≤ 4 as four planes; from (2, 2) along (1, 0) → [E index]; along (1, 1) →
    [E, N] (corner, ascending indices); from (1, 2) along (1, 1) → [N]; a 3D box from its centre along (1, 1, 1) →
    three planes; two parallel planes x ≤ 3 and x ≤ 5 → only the nearer; planes with n·v ≤ 0 never listed; zero
    direction → []; a point beyond `rayPointLimit` or a direction beyond `rayDirectionLimit` → []; a ray facing no
    plane → [].
  - Brute force: the octagon x ≤ 6, y ≤ 6, −x ≤ 0, −y ≤ 0, x + y ≤ 10, −x + y ≤ 4, −x − y ≤ −2, x − y ≤ 4; for every
    lattice point 0 … 6 × 0 … 6 and the 8 compass directions, `firstExits` equals a minimum over hand-written
    fraction pairs (numerator, denominator) compared by cross-multiplication in `Int` in the test. — Verified 2026-12-23: HalfSpaceRayTests, 10 tests incl. the 392-case octagon brute force, pass (R03-G23-01.host-math exit=0)
- [X] T-R03G2301-004 Write `Packages/VisualCore/Sources/VisualCoreMath/HalfSpace+Ray.swift` (agent A) exactly as
  contract §Shared: `rayPointLimit` 2³¹, `rayDirectionLimit` 2¹⁵, `slack(at:) -> Int128`, `isStrictlyInside(_:planes:)`
  and `firstExits(from:along:planes:) -> [Int]` (least t by s₁·k₂ < s₂·k₁ in `Int128`, all ties, ascending; fail
  closed), every member with `///` docs stating range, exactness and cost, and a header comment with the feature and
  the overflow bound (below 2⁸⁴). Evidence: `--name host-math -- swift test --package-path Packages/VisualCore
  --filter HalfSpaceRayTests`. — Verified 2026-12-23: HalfSpace+Ray.swift installed; host-math exit=0 (10 tests)
- [X] T-R03G2301-005 (lead) Update the API baseline (`python3 scripts/check_public_api.py --update`, then `--name api
  -- python3 scripts/check_public_api.py`): exactly the two limits and three members are added, nothing else changes
  (diff of `docs/api/visualcore-public-api.txt`). — Verified 2026-12-23: baseline gains exactly the two limits and three members (6421 declarations, 0 undocumented); R03-G23-01.api exit=0
- [X] T-R03G2301-006 [P] Write `Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeTestFixtures.swift`
  (agent B): the ten fixed levels of data-model.md §Fixed levels exactly (`enum AuroraGeodeFixtures`, each
  `static func <name>() throws(AuroraGeodeError) -> AuroraGeodeLevel`; the three `cx` levels with
  `certifiedImpossible: true`; `r03-g23-locked` with source 0 locked; no other level locks); a
  `variant(_:targets:start:)` helper that rebuilds a level with other target masks and a given start and
  `certifiedImpossible: false`; the linear congruential sequence (seed 1); an independent plain evaluation (a literal
  compass table, the facet planes as literal (a, b, d) triples, a ray march comparing hand-written fractions, the
  three-band fan with a hand-written `((v % 8) + 8) % 8`, not `RingTurns`, `HalfSpace` or the kernel) of interior
  points, exits, auroras and the judgement; an enumeration of every setting of a level with one or two free sources
  written in the test; and `checkPin(_:_:_:)` that records an Issue while a pin is "RECORD". — Verified 2026-12-23: AuroraGeodeLevelTests (14 tests, ten fingerprints pinned equal to research S7) green; host-core (first build, only the 27 RECORD pins failed, every printed value equal to the Python prediction) and host-core-2 exit=0, 70 tests in 5 suites

## Phase 3: User Story 1 — an exact, versioned crystal (P1) 🎯

- [X] T-R03G2301-007 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeLevelTests.swift` (agent B):
  - the 10 fixed levels round-trip byte for byte (`CanonicalJSON`) and decode only canonical bytes (`encoding`
    otherwise); their fingerprints equal pinned constants ("RECORD" until two host runs agree; predicted in research
    S7);
  - at least one refusal per `r3-g23.*` code of data-model.md (12 codes plus `encoding`): version 2 (`version`); an id
    that is not a slug or longer than 32 (`id`); width 3 and 11, height 3 and 11 (`size`); 3 cuts, a cut −1, a cut
    min(W, H) − 1, cuts NW 2 and NE 2 on width 4 (`cuts`, a side of length 0); no source, 5 sources, unequal list
    lengths (`sources`); aim −1 and 8 (`aims`); a source on a facet ((5, 2) on the fixture's E side), on a bevel
    ((1, 1) on the fixture's SW bevel) and outside (`positions`); two sources on one point (`collision`); locked
    unsorted, repeated, out of range, every source locked (`locked`); 7 masks, a mask 8, a mask on an absent facet
    (NE of the fixture), all masks 0 (`targets`); budget 0 and 41 (`budget`); the fixture with its solving sources
    `3.1/3,2.1/5` as start (`startSolved`);
  - the validation order of data-model.md (a level with two faults reports the earlier);
  - `sourceCount`, `freeSources` ([0, 1] for the fixture, [1] for `r03-g23-locked`, [0, 1, 2, 3] for `wide`),
    `startSetting.line` (`3.3/2,3.1/5` for the fixture), `AuroraGeodeSource.text` and `AuroraGeodeError.reasonCode`
    (`r3-g23.<code>`). — Verified 2026-12-23: AuroraGeodeLevelTests (14 tests, ten fingerprints pinned equal to research S7) green; host-core (first build, only the 27 RECORD pins failed, every printed value equal to the Python prediction) and host-core-2 exit=0, 70 tests in 5 suites
- [X] T-R03G2301-008 [US1] Write `Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeLevel.swift` (agent B)
  following the contract and the data model ("width, height each 4 … 10; cuts 4 entries (NE, NW, SW, SE), each
  0 … min(W, H) − 2, and every side of positive length: W − NW − NE ≥ 1, W − SW − SE ≥ 1, H − NW − SW ≥ 1,
  H − NE − SE ≥ 1; sourceX, sourceY, aims equal lengths, 1 … 4 entries; each aim 0 … 7; every point strictly inside
  the crystal; pairwise distinct points; locked sorted, distinct, every source 0 ..< n, at most n − 1 entries; targets
  8 entries by compass index, each 0 … 7, 0 on every absent facet, at least one non-zero; budget 1 … 40; the stored
  setting not solved"), validating in that order, encoding with `CanonicalJSON`, the id with
  `CurriculumText.isSlug(id, maxLength: 32)`, `AuroraGeodeError` conforming to `ReasonCodedError` (exposing
  `reasonCode`), the fingerprint as `StableHash.sha256Hex(Array(canonicalData()))`, and `AuroraGeodeSource`,
  `AuroraGeodeSetting` with their texts. Evidence: `--name host-core -- swift test --package-path
  Packages/ExperiencesRound03 --filter AuroraGeodeCoreTests`. — Verified 2026-12-23: AuroraGeodeLevelTests (14 tests, ten fingerprints pinned equal to research S7) green; host-core (first build, only the 27 RECORD pins failed, every printed value equal to the Python prediction) and host-core-2 exit=0, 70 tests in 5 suites

## Phase 4: User Story 3 — exact win predicate (P1)

- [X] T-R03G2301-009 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeCrystalTests.swift` (agent D):
  - **Ids:** `sourceID` / `source(id:)` round-trip every source of 3 levels; `s0`, `s1` accepted on the fixture; `s2`,
    `s01`, `s-1`, `s+1`, `S1`, `s`, `x` refused.
  - **Compass and facets:** `compass` equals the literal table (compared pair by pair); `facets` of the fixture are
    0, 2, 4, 5, 6, 7 with planes (1, 0, 5), (0, 1, 4), (−1, 0, 0), (−1, −1, −2), (0, −1, 0), (1, −1, 3); `plain` has
    4 facets and `wide` 8; `interior` counts 10, 19, 9, 23, 73 for the fixture, `solo`, `plain`, `bevels`, `wide`, in
    row-major order, every point equal to the independent evaluation.
  - **Exits and auroras:** on every setting of the fixture (5,760), the three counterexamples, `solo`, `locked`,
    `bevels` and `tight`, and on 200 settings of `wide` from the linear congruential sequence (seed 1), every band's
    exits, the aurora and the judgement equal the independent evaluation; the fixture's start bands are `0.0:2;0.1:2;
    0.2:2;1.0:5;1.1:5+6;1.2:6+7` with aurora N 7, SW 3, S 6, SE 4; the solution `3.1/3,2.1/5` has bands `0.0:2;
    0.1:2+4;0.2:5;1.0:5;1.1:5;1.2:5+6` (two corner spills).
  - **Judgements:** at least 8 fixed settings, each equal to the independent evaluation and to the model's text:
    `solved` (the fixture's `3.1/3,2.1/5` and `2.1/5,3.1/3`; `tight`'s `1.2/1`); `dark:4.1` (the fixture's start);
    `stray:4.2` (the fixture's `2.2/3,3.1/5`); `dark:5.0` (`cx-spill`'s start); `stray:6.2` (`cx-spill`'s `2.1/5`);
    `dark:0.0` (`cx-collide`'s start); `tight`'s `2.3/1` `stray:1.0` and `3.1/2` `stray:4.2`; `impossible` on a
    certified level while `physicalJudge` evaluates the crystal.
  - **Constraint form:** `domainSizes` is [8, 10, 8, 10] for the fixture, [8, 10] for `cx-opposite` and `cx-spill`,
    [8, 19] for `locked`, [8, 9, 8, 9] for `plain` and [8, 73, 8, 73, 8, 73, 8, 73] for `wide`; for every full
    assignment of the fixture, the counterexamples, `solo`, `locked`, `plain`, `bevels` and `tight` `firstViolation`
    is nil exactly when there is no collision and the setting solves, 0 for a collision, else 1 for `dark` and 2 for
    `stray`; on every prefix it equals a brute-force check written in the test; no prefix of a solution is refuted;
    `violates(_:prefix:constraint:)` is true for every violated constraint; `setting(values:)` refuses out-of-domain
    values.
  - **Moves:** `moves` at the fixture's start is the 23 edits s0 turn 0, 1, 3, 4, 5, 6, 7, s0 step 0, 4, 5, 6, 7,
    s1 turn 0, 1, 2, 3, 4, 6, 7, s1 step 1, 2, 3, 4 in that order; on `locked` it holds only source 1 (15 edits); on
    `tight` 12; on `wide` 55; `applied` is nil for source 2, source −1, aim 8, a step of s0 north (onto the N facet),
    a step of s0 onto s1 after s0 stepped south, a locked source and the current aim; a step keeps the aim.
  - **Malformed settings:** `readout`, `aurora`, `judge`, `readoutHash` and `describe` do not trap on settings of
    length 0, 1 or 5, with aims −1 or 9, or with a source outside the crystal; an aim outside 0 … 7 sends no band.
  - **Hashes:** `readoutHash` of the fixture's start and `3.1/3,2.1/5` and `judgementDigest` of every fixed level but
    `wide` are pinned by the "RECORD" rule; `judgementDigest` of `wide` is nil.
  - **Texts:** `describe(source:)` and `describe(facet:)` name points, aims with compass names, lock state, exits
    (with "corner" for a spill), targets and received bands with numbers, never a colour word alone (whole-word
    comparison); "" for an index out of range. — Verified 2026-12-23: AuroraGeodeCrystalTests (18 tests, two readout hashes and nine digests equal to research S7) green; host-core (first build, only the 27 RECORD pins failed, every printed value equal to the Python prediction) and host-core-2 exit=0, 70 tests in 5 suites
- [X] T-R03G2301-010 [US3] Write `Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeCrystal.swift` (agent B)
  using `HalfSpace` (`init(a:b:c:d:)`, `isStrictlyInside`, `firstExits`), `GridPoint`, `RingTurns.wrapped`,
  `ReachableDigest` and `StableHash`, with the constraint form and the texts of the contract. — Verified 2026-12-23: AuroraGeodeCrystalTests (18 tests, two readout hashes and nine digests equal to research S7) green; host-core (first build, only the 27 RECORD pins failed, every printed value equal to the Python prediction) and host-core-2 exit=0, 70 tests in 5 suites

## Phase 5: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G2301-011 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodePlayTests.swift` (agent C):
  - **Fixed script** of at least 40 actions on the fixture and `r03-g23-locked`: exact settings and rejections; every
    rejection leaves the fingerprint unchanged and carries its reason and the cue of spec §Replay, invalid actions, in
    the spec's check order. Rejections covered: `unknownSource` (`s2`, `s01`, `x`), `valueOutOfRange` (aim 8 and −1,
    step direction 8), `lockedSource` (`s0` on `r03-g23-locked`), `unchanged` (turn to the current aim),
    `outsideCrystal` (s0 north from (3, 3)), `occupied` (s0 south twice onto s1), `budgetExhausted`, `levelEnded`
    (turn, undo and commit after `solved` and after `impossible`), `staleTick`, `nothingToUndo`, `nothingToRedo`.
    The SHA-256 of the script's fingerprints, each followed by LF, is pinned ("RECORD" rule; FR-R03G2301-011 replay).
  - **Acceptance scenarios** US2 and US4 exactly as written (s1 steps west: one edit, `3.3/2,2.1/5`, `dark:4.1`; the
    refusals of US2 scenario 2; budget 6 spent refuses edits while undo works; two edits undone twice restore the
    start fingerprint).
  - **Commit outcomes:** solved after the 4-edit witness (s1 step 4, s0 step 6, s0 step 6, s0 turn 3); a failed
    commit that leaves play open with setting, edits and history unchanged; a commit with the budget spent; a
    repeated commit with the same judgement; `impossible` on a `certifiedImpossible` level; an edit costs 1, the
    other actions none.
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints, including an undone restart, a restart
    at the start, and redo cleared by a new action and by a restart; the same accepted actions on different ticks
    give the same fingerprints. — Verified 2026-12-23: AuroraGeodePlayTests (19 tests, 90-action script, chain affc51d7… read from run 1 and confirmed by run 2) green; host-core (first build, only the 27 RECORD pins failed, every printed value equal to the Python prediction) and host-core-2 exit=0, 70 tests in 5 suites
- [X] T-R03G2301-012 [US2] [US4] Write `Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodePlay.swift` (agent C)
  following the contract's action rules and the check order of spec §Replay, invalid actions; undo and redo through
  `SnapshotHistory`; the fingerprint through `CanonicalJSON.fingerprint`, excluding the last tick. — Verified 2026-12-23: AuroraGeodePlayTests (19 tests, 90-action script, chain affc51d7… read from run 1 and confirmed by run 2) green; host-core (first build, only the 27 RECORD pins failed, every printed value equal to the Python prediction) and host-core-2 exit=0, 70 tests in 5 suites

## Phase 6: User Story 5 — puzzle contract (P2)

- [X] T-R03G2301-013 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodePuzzleTests.swift` (agent E):
  - moves in fixed order: `AuroraGeodeCrystal.moves(level, setting)`;
  - `apply` returns nil exactly where play refuses the edit;
  - `isSolved` equals "`physicalJudge` is solved" on every setting of the fixture;
  - `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.none`, `FairnessBudget(maxLength: 4)` and the
    4-edit witness gives `valid` and shortest 4 on `r03-g23-fx-small` (SC-R03G2301-006), with 2 solved states and 2
    paths (both saturated); with uniqueness `.goal` it gives `notUnique` (the mirror solution); explored is read from
    the first run and compared with the model's 2,764 settings within 4 edits (research S5; a difference is traced,
    not pinned blindly). — Verified 2026-12-23: AuroraGeodePuzzleTests green; certify .none valid shortest 4, .goal notUnique, explored 2,764 equal to the model; host-core (first build, only the 27 RECORD pins failed, every printed value equal to the Python prediction) and host-core-2 exit=0, 70 tests in 5 suites
- [X] T-R03G2301-014 [US5] Write `Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodePuzzle.swift` (agent C) with
  rulesID `r03-g23-aurora-geode`, State `AuroraGeodeSetting` and Move `AuroraGeodeEdit`. Evidence: `host-core`. — Verified 2026-12-23: AuroraGeodePuzzleTests green; certify .none valid shortest 4, .goal notUnique, explored 2,764 equal to the model; host-core (first build, only the 27 RECORD pins failed, every printed value equal to the Python prediction) and host-core-2 exit=0, 70 tests in 5 suites
- [X] T-R03G2301-015 [P] [US3] [US5] Write
  `Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeCounterexampleTests.swift` (agent E):
  - `r03-g23-fx-small`: the start is `dark:4.1` with 23 moves; 5,760 reachable settings, the farthest 6 edits away,
    24 / 223 / 1,038 / 2,764 / 4,878 within 1 … 5 edits; 5,736 dark, 22 stray and exactly two solving settings
    (`3.1/3,2.1/5`, `2.1/5,3.1/3`) by 24 shortest sequences each; a `ProductSearch` with the constraint form finds
    exactly those two (work counts read from the first run);
  - counterexample 1 (`r03-g23-cx-opposite`): all 80 settings dark, 66 `dark:0.1` and 14 `dark:4.1`; an exhaustive
    `ProductSearch` finishes with 0 solutions and `RefutationChecker` accepts the refutation (SC-R03G2301-007); commit
    with `certifiedImpossible` reports `impossible`; the variant with target E 2, N 4, SE 1 and start `2.1/0` (not
    solving) has 4 solving settings;
  - counterexample 2 (`r03-g23-cx-spill`): 77 dark and 3 stray (`2.1/5` `stray:6.2`, `1.2/5` and `2.2/5`
    `stray:4.0`); 0 solutions by `ProductSearch`; the variant with target SW 7 and S 4 and start `2.1/0` has exactly
    one solving setting `2.1/5`, and with SW 7 and W 1 exactly `1.2/5`;
  - counterexample 3 (`r03-g23-cx-collide`): all 5,760 reachable settings dark; 0 solutions by `ProductSearch` (the
    collision constraint 0 refutes the only fitting assignment); `physicalJudge` of the setting `2.1/0,2.1/2` (both
    sources on one point, built directly, never reachable in play) is `solved`;
  - each count equal to the independent evaluation of `AuroraGeodeTestFixtures.swift`. — Verified 2026-12-23: AuroraGeodeCounterexampleTests green; three refutations accepted, search work fx 793, cx 89/89/1937 read from run 1 and confirmed by run 2; host-core (first build, only the 27 RECORD pins failed, every printed value equal to the Python prediction) and host-core-2 exit=0, 70 tests in 5 suites

## Phase 7: Platforms, CI and close

- [X] T-R03G2301-016 Record the pinned fingerprints, readout hashes, judgement digests and replay chain after two
  agreeing host runs, each equal to the Python prediction. Then, once `DevToolsSecurity -status` reports Developer
  mode enabled, run the simulator checks, iOS 27.2 first, then iOS 26.5: `--name core-27` and `--name core-26`:
  `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2|sim-26.5 --action test --only-testing AuroraGeodeCoreTests`. — Verified 2026-12-24: pins agree in two host runs (host-core-2 exit 0, no RECORD left); simulator checks core-26, core-27 exit 0 after the owner enabled Developer Tools
- [X] T-R03G2301-017 (lead) Add `AuroraGeode` to round-three group c (the filter in ci.yml ending in
  `|PhaseGarden|MoireObservatory`) of the "ExperiencesRound03 host tests" matrix (research S8) and run the covering
  command locally: `--name ci-mirror -- swift test --package-path Packages/ExperiencesRound03 --filter` with that
  filter plus `|AuroraGeode` (split by suite if it would pass 540 s). — Verified 2026-12-23: AuroraGeode added to group c; R03-G23-01.ci-mirror exit=0 (the whole group c filter, AuroraGeode 70 tests)
- [X] T-R03G2301-018 (lead) Documented-API check: `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/AuroraGeode`; the shared file's `///` docs are proven by `api` and
  `check_documented_api.py` without arguments. — Verified 2026-12-23: R03-G23-01.documented-api exit=0; api exit=0 (0 undocumented)
- [X] T-R03G2301-019 Run the VisualCore host tests once on the changed sources (`--name baseline-host -- swift test
  --package-path Packages/VisualCore`) and the reference regression in two chunks (`--name reference-1 -- python3
  scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean`;
  `--name reference-2` with `reference-test-anglerendering-ios27 reference-test-anglerendering-ios26
  projectm-reference-ios27 projectm-reference-ios26` is a simulator run and waits on the owner step like T-016). — Verified 2026-12-24: baseline-host, reference-1, reference-2 exit 0 (reference-2 after the owner enabled Developer Tools)
- [X] T-R03G2301-020 Docs: update `docs/automatedtesting.md` (the new target, the shared ray query and their commands)
  and the README (the R03-G23 row, the VisualCoreMath row). Then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-23: automatedtesting.md entry and README R03-G23 row added; R03-G23-01.docs exit=0
- [X] T-R03G2301-021 Run the script tests on their own in three parts (`--name script-tests-a`, `-b`, `-c` --
  `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`, `'__main__.[M-Z]*'`, `'tool_tests_*'`). — Verified 2026-12-23: R03-G23-01.script-tests-a, -b, -c exit=0
- [X] T-R03G2301-022 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record the gate (or block it on the owner step while
  T-016 and reference-2 wait). — Verified 2026-12-24: converge audit traced every FR/SC and acceptance scenario to source and to tests that passed in core-27 and core-26 (70 tests each); host-core-r3 on the current tree exit 0 (70); nothing appended; catalog-held exit 0 last

## Dependencies and parallel work

- T-001 and T-002 first; T-003 and T-004 (agent A) and T-005 block the game's crystal file; T-006 (fixtures) blocks
  every game test file.
- Agents A–E draft in parallel, one writer per file: A (T-003, T-004), B (T-006, T-007, T-008, T-010), C (T-011,
  T-012, T-014), D (T-009), E (T-013, T-015). Tests come before the code they prove; B … E code against the contract
  and A's signatures, so all five draft at once in the scratchpad; the lead installs A first and runs `host-math`,
  then installs B … E and runs `host-core`.
- T-016 … T-021 follow the first green host run; T-022 closes.
- Story order and MVP: User Story 1 (T-006 … T-008), then US3 (T-009, T-010), US2/US4 (T-011, T-012) and US5
  (T-013 … T-015); each story's tests are written before its source file.

## Analyze amendments (2026-12-23)

- A1 (LOW): research S1 said `HalfSpace` is used by Faceted Forge; committed code shows Faceted Forge keeps its own
  `FacetedForgeHalfSpace` and `HalfSpace` is used by `VisualCoreScenes` PolytopeMeshes. Research S1 corrected.
- A2 (LOW): the reachable counts of T-013 and T-015 (24 / 223 / 1,038 / 2,764 / 4,878) are cumulative and include
  the start (the start plus its 23 moves is 24).
- A3 (LOW): `slack(at:)` has no point limit (exact in `Int128` for any `GridPoint`); only `isStrictlyInside` and
  `firstExits` fail closed beyond `rayPointLimit` and `rayDirectionLimit`, as the contract states (T-003).
- Signatures checked against committed code: `HalfSpace(a:b:c:d:) throws(PolytopeError)`, `GridPoint(x:y:z:)`,
  `PuzzleLevel(rulesID:start:solution:uniqueness:…)`, `PuzzleVerdict.notUnique` (returned by `.goal` when the solved
  states are not 1), `FairnessBudget(maxLength:maxBranching: 64)` (fixture branching at most 26), `Int128` already
  used by `ExactPolytope` on iOS 26 and macOS 15.
- Every literal typed in this file was re-run through the Python model on 2026-12-23 and matched.
- Game identity: one mechanic (the first half-plane exit of a three-band fan from inside a bevelled crystal); the
  shader signature belongs to R03-G23-05.
- Stale assumptions to verify before execution: the owner's Developer Tools step still open (`DevToolsSecurity
  -status`); the ci.yml group c filter still ending `|MoireObservatory`; the `AuroraGeode` names and the three
  `HalfSpace` members still unused.
