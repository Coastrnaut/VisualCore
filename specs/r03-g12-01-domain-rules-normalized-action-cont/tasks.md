# Tasks: R03-G12-01 — Neon Mosaic Route: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/neon-mosaic-route-core.md](contracts/neon-mosaic-route-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G12-01 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove. Nothing is installed in the working tree while an evidence
  chain runs; agents draft in a scratchpad copy.
- **Ownership (one writer per file, plan §Parallel work and ownership):**
  - Agent A: `TileArrangements.swift`, `CellGrid+Region.swift`, `TileArrangementsTests.swift` and
    `CellGridRegionTests.swift`.
  - Agent B: the Level and Wave files and their tests, against the contract.
  - Agent C: the Play and Puzzle files and their tests, against the contract.
  - Agent D: `NeonMosaicRouteCounterexampleTests.swift` (fixture, counterexamples, prefix search, digests).
  - The lead: Package.swift, ci.yml, the API baseline, the READMEs, the documents, installation, every run, every
    pin, every tick and every commit.
- **Fixtures:** fixed levels written in Swift; no random source (the catalogue's golden seed `835a4d9dbe83` is first
  used by the level compiler of R03-G12-03; the pseudo-random sets below come from a linear congruential sequence
  written in the test, seed 1). Pins stay "RECORD" until two host runs agree, each pin is first predicted by the
  Python model of research S6, and the pin check records an Issue while a pin is "RECORD", so a placeholder can never
  pass.
- **Lessons of R03-G10-01 and R03-G11-01 carried up front:**
  - `ProductSearch.run` counts a full prefix with no violation as a solution, so a full arrangement must report the
    judgement's failure as constraint 1 (or 0 for a multiset overuse) and nil only when it solves.
  - Hue steps use `HueStep.adding`; neighbours come only from `CellGrid.neighbours(of:)`; no local modulo 12 and no
    second neighbour list.
  - `swapped` refuses exactly what play refuses on the arrangement (not adjacent, pinned, wall, equal hues), so the
    puzzle's moves and play agree (R03-G09-01 convergence T-023).
  - Narrow-level tests assert what the level fixes, not a count they assume (R03-G10-01 host-core).
  - The contract is kept to the shipped names; the documented-API check runs on the game directory.
  - Simulator package tests need Developer Tools access on this Mac; while the owner step of 2026-12-22
    (docs/release/owner-devtools-blocked-2026-12-22.md) is open they are held: check `DevToolsSecurity -status` first
    and never start a run that can only time out.
  - A planned count copied from the model may be off by one (R03-G11-01: 637, not 636): the tests compute counts by
    brute force and compare, and any difference is traced and noted, never pinned blindly.
- **No device or owner tasks** in this feature ([device] and [owner] items: none).

## Phase 1: Setup

- [X] T-R03G1201-001 Baseline: record the last VisualCore host-full run (`R03-G11-01.baseline-host`, exit 0, finished
  22:15 UTC on 2026-12-22) against the last change of `Packages/VisualCore` with `git log` (2a3bb246a, 21:58 UTC,
  before that run); no baseline rerun on an unchanged source tree. — Verified 2026-12-22: Packages/VisualCore last changed at 2a3bb246a (21:58 UTC) before R03-G11-01.baseline-host exit 0 (22:15 UTC) ran on its unchanged sources; no baseline rerun
- [X] T-R03G1201-002 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `NeonMosaicRouteCore`, the target `NeonMosaicRouteCore` (path `NeonMosaicRoute/Core`, depending on VisualCoreMath
  and VisualCoreSimulation) and the test target `NeonMosaicRouteCoreTests` (path `NeonMosaicRoute/CoreTests`), with
  an "R03-G12-01" comment. Proven by `host-core`. — Verified 2026-12-22: product, NeonMosaicRouteCore and NeonMosaicRouteCoreTests targets build and run in R03-G12-01.host-core-2 exit 0 (59 tests in 5 suites passed; host-core exit 1 only on the 13 RECORD pins)

## Phase 2: Foundational — the shared count and region test (blocks every story)

- [X] T-R03G1201-003 [P] Write tests first in
  `Packages/VisualCore/Tests/VisualCoreMathTests/TileArrangementsTests.swift` (agent A, Swift Testing):
  `TileArrangements.count(of:limit:)` equals brute-force enumeration of distinct permutations for every multiset of
  0 … 8 items over the values 0 … 2 (limit 1,000,000); an empty list gives 1; the result is nil exactly when the count
  exceeds the limit (limits 0, 1, 5, 719, 720 on six distinct items); 36 distinct items with limit 1,000,000 gives nil
  without trapping; 36 items of two values 18 + 18 with limit `Int.max` gives 9,075,135,300; the item type does not
  matter (strings and integers give the same count); 200 lists from the linear congruential sequence (seed 1) of up to
  12 items over 0 … 3 against brute-force counting by the multinomial computed with exact big products in the test. — Verified 2026-12-22: TileArrangementsTests (165 multisets vs enumeration, limits, 36 distinct nil, 18+18 = 9,075,135,300, 200 LCG lists) in R03-G12-01.host-math exit 0 (9 tests in 2 suites passed)
- [X] T-R03G1201-004 [P] Write tests first in
  `Packages/VisualCore/Tests/VisualCoreMathTests/CellGridRegionTests.swift` (agent A): `CellGrid.isConnected(_:)`
  equals a brute-force flood written in the test (its own neighbour loop, not `neighbours(of:)`) for every subset of
  the 2 × 2, 2 × 3, 3 × 2 and 3 × 3 grids; the empty set and any set holding −1 or `count` are not connected; a single
  cell is; two cells touching only diagonally are not; 300 subsets of a 6 × 6 grid from the linear congruential
  sequence (seed 1) against the same flood. — Verified 2026-12-22: CellGridRegionTests (every subset of 2x2, 2x3, 3x2, 3x3 vs an independent flood; edge cases; 300 LCG subsets of 6x6) in R03-G12-01.host-math exit 0
- [X] T-R03G1201-005 Write `Packages/VisualCore/Sources/VisualCoreMath/TileArrangements.swift` and
  `CellGrid+Region.swift` (agent A) following the contract, every declaration with `///` docs giving range, cost and
  determinism; integers only; the multinomial as a product of binomials compared with the limit before every
  multiplication (research S1); no import beyond the module. Check first that the name `TileArrangements` and the
  member `isConnected` are unused in VisualCore. Evidence: `--name host-math -- swift test --package-path
  Packages/VisualCore --filter 'TileArrangementsTests|CellGridRegionTests'`. — Verified 2026-12-22: R03-G12-01.host-math exit 0 (9 tests in 2 suites); exact gcd-reduced binomials, no import, names unused before
- [X] T-R03G1201-006 (lead) Update the API baseline (`python3 scripts/check_public_api.py --update`, then `--name api
  -- python3 scripts/check_public_api.py`; the diff names only `TileArrangements` and `CellGrid.isConnected`) and add
  their rows and a paragraph to `Packages/VisualCore/README.md`. — Verified 2026-12-22: baseline +3 lines (TileArrangements, count(of:limit:), CellGrid.isConnected) only; R03-G12-01.api exit 0; VisualCore README row and paragraph added

## Phase 3: User Story 1 — an exact, versioned mosaic (P1) 🎯

- [X] T-R03G1201-007 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/NeonMosaicRoute/CoreTests/NeonMosaicRouteLevelTests.swift` (agent B):
  - 10 fixed levels (2 × 2 … 6 × 6, with and without walls, δ 1, 4, 5, 6 and 11, among them `r03-g12-fx-small` and
    the three counterexamples) round-trip byte for byte (`CanonicalJSON`) and decode only canonical bytes (`encoding`
    otherwise);
  - their fingerprints equal pinned constants ("RECORD" until two host runs agree);
  - at least 11 refusals, one or more per `r3-g12.*` code of data-model.md: version 2; an id that is not a slug or
    longer than 32 (`id`); rows 1 and 7, columns 7 (`size`); walls unsorted, repeated, outside the board, leaving one
    open square, or splitting the open squares (`wall`); δ 0 and 12 (`delta`); a wall or outside source (`source`);
    a hue 12 or −1, or too few or too many hues (`hue`); pinned unsorted, repeated, on a wall, or without the source
    (`pinned`); budget 0 and 61 (`budget`); `certifiedImpossible` on a level with no allowed swap (`impossibleFlag`);
    a 3 × 4 level with 11 movable tiles of 11 different hues (11! = 39,916,800 arrangements; `arrangements`);
  - the validation order of plan §Fail-closed paths (a level with two faults reports the earlier);
  - `openSquares`, `movableSquares` ([2, 3, 5, 6, 7, 8] for the fixture), `startArrangement` and `arrangementCount`
    (720 for the fixture, 10 for counterexample 2, 6 for counterexample 3, 5,040 for counterexample 1). — Verified 2026-12-22: NeonMosaicRouteLevelTests (validation order, canonical bytes, ten fingerprints pinned) in R03-G12-01.host-core-2 exit 0 (59 tests in 5 suites passed; host-core exit 1 only on the 13 RECORD pins)
- [X] T-R03G1201-008 [US1] Write `Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRouteLevel.swift`
  (agent B) following the contract and the data model ("rows, columns 2 … 6; walls sorted, distinct, inside, open
  squares ≥ 2 and `CellGrid.isConnected`; δ 1 … 11; source an open square; one hue 0 … 11 per open square; pinned
  sorted, distinct, open, containing the source; budget 1 … 60; arrangements ≤ 1,000,000; the impossible flag needs a
  swap"), validating in the order of plan §Fail-closed paths, encoding with `CanonicalJSON`, the id with
  `CurriculumText.isSlug`, `NeonMosaicRouteError` conforming to `ReasonCodedError` (exposing `reasonCode`), the
  fingerprint as `StableHash.sha256Hex(Array(canonicalData()))`. Evidence: `--name host-core -- swift test
  --package-path Packages/ExperiencesRound03 --filter NeonMosaicRouteCoreTests`. — Verified 2026-12-22: NeonMosaicRouteLevel.swift against NeonMosaicRouteLevelTests in R03-G12-01.host-core-2 exit 0 (59 tests in 5 suites passed; host-core exit 1 only on the 13 RECORD pins)

## Phase 4: User Story 3 — exact win predicate (P1)

- [X] T-R03G1201-009 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/NeonMosaicRoute/CoreTests/NeonMosaicRouteWaveTests.swift` (agent B):
  - **Squares:** `squareID` / `square(id:)` round-trip every open square of 3 levels; `r0c0`, `r2c2` accepted;
    `r00c1`, `r-1c0`, `r+1c0`, `R0C0`, `r0c`, `r9c9` and a wall's id refused.
  - **Waves and readouts:** on every arrangement of 3 small levels, `wave` equals an independent plain-loop wave
    written in the test (its own neighbour order east, south, west, north and its own `(h + δ) % 12`); the readout
    lists every square with hue, glyph (`HueStep(h)!.glyph`), wall, pinned, source and route index.
  - **Judgements:** at least 8 fixed mosaics, each equal to the independent evaluation: solved (the fixture's
    solution, route 0, 1, 2, 5, 4, 3, 6, 7, 8); the fixture's start `stalled(at: 1, covered: 2)`; a fork at the source
    (counterexample 2, squares [1, 3]); a fork after a few steps; a stall on a lit square (counterexample 3); a full
    route that would fork earlier (reported at the fork); a level with walls solved around them; `impossible` on a
    certified level while `physicalJudge` reports the wave's judgement.
  - **Prefix form:** on every partial assignment of the fixture, counterexample 2 and counterexample 3,
    `firstViolation(_:prefix:)` reports a constraint only when brute force over every completion finds none that solves
    (soundness); on every full arrangement it returns nil exactly on solving arrangements; `violates(_:prefix:
    constraint:)` is true for every reported constraint; `variables` are the movable squares in row-major order and
    `domain` the sorted distinct movable hues; the counts equal the model (research S6, plan): fixture 55,987
    prefixes with 55,934 refuted, counterexample 2 63 with 49, counterexample 3 40 with 32.
  - **Swaps:** `swaps` lists the allowed pairs in `CellGrid.pairs` order (5 at the fixture's start); `swapped` is nil
    for a pinned, wall, non-adjacent, equal-hue, reversed (`first` > `second`) or outside pair.
  - **Hashes:** `readoutHash` of a fixed mosaic and `judgementDigest` of `r03-g12-fx-small` (720 arrangements) are
    pinned by the "RECORD" rule; the digest is nil above 4,096 arrangements (counterexample 1). — Verified 2026-12-22: NeonMosaicRouteWaveTests (wave vs plain model, prefix counts 55,987/55,934, 63/49, 40/32, readout hash and digest pinned) in R03-G12-01.host-core-2 exit 0 (59 tests in 5 suites passed; host-core exit 1 only on the 13 RECORD pins)
- [X] T-R03G1201-010 [US3] Write `Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRouteWave.swift`
  (agent B) using `CellGrid.neighbours(of:)` and `pairs`, `HueStep.adding`, `HueGlyph`, `ReachableDigest` and
  `StableHash`. Evidence: `--name host-core-r2`. — Verified 2026-12-22: NeonMosaicRouteWave.swift against NeonMosaicRouteWaveTests in R03-G12-01.host-core-2 exit 0 (59 tests in 5 suites passed; host-core exit 1 only on the 13 RECORD pins)

## Phase 5: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G1201-011 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/NeonMosaicRoute/CoreTests/NeonMosaicRoutePlayTests.swift` (agent C):
  - **Fixed script** of at least 40 actions on the fixture and a walled level: exact states and rejections; every
    rejection leaves the fingerprint unchanged and carries its reason and the cue of spec §Replay, invalid actions, in
    the spec's check order. Rejections covered: `unknownSquare` (`r3c0` on a 3 × 3 board, a wall's id, `r01c0`,
    `x`), `notAdjacent` (diagonal, distant, the same square twice), `pinnedTile`, `sameHue`, `budgetExhausted`,
    `levelEnded` (swap, undo and commit after `solved` and after `impossible`), `staleTick`, `nothingToUndo`,
    `nothingToRedo`. The SHA-256 of the script's fingerprints, each followed by LF, is pinned ("RECORD" rule;
    FR-R03G1201-011 replay).
  - **Acceptance scenarios** US2 AS1–AS4 and US4 AS1–AS2 exactly as written; a swap named (b, a) equals (a, b).
  - **Commit outcomes:** solved after the 4-swap witness; a failed commit that leaves play open with arrangement,
    moves and history unchanged; a commit with the budget spent; a repeated commit with the same judgement;
    `impossible` on a `certifiedImpossible` level; a swap that breaks the route is accepted (judged at commit only); a
    swap costs 1 move, the other actions none.
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints, including an undone restart, a restart
    at the start, and redo cleared by a new swap and by a restart; the same accepted actions on different ticks give
    the same fingerprints. — Verified 2026-12-22: NeonMosaicRoutePlayTests (82-action script, 46 rejections over all 9 reasons, chain pinned) in R03-G12-01.host-core-2 exit 0 (59 tests in 5 suites passed; host-core exit 1 only on the 13 RECORD pins)
- [X] T-R03G1201-012 [US2] [US4] Write `Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRoutePlay.swift`
  (agent C) following the contract's action rules and the check order of spec §Replay, invalid actions; undo and redo
  through `SnapshotHistory`; the state fingerprint through `CanonicalJSON.fingerprint`, excluding the last tick.
  Evidence: `--name host-core-r3`. — Verified 2026-12-22: NeonMosaicRoutePlay.swift against NeonMosaicRoutePlayTests in R03-G12-01.host-core-2 exit 0 (59 tests in 5 suites passed; host-core exit 1 only on the 13 RECORD pins)

## Phase 6: User Story 5 — puzzle contract (P2)

- [X] T-R03G1201-013 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/NeonMosaicRoute/CoreTests/NeonMosaicRoutePuzzleTests.swift` (agent C):
  - moves in fixed order: `swaps` in `CellGrid.pairs` order;
  - `apply` returns nil exactly where play refuses the swap;
  - `isSolved` equals the judgement on every reachable state of the fixture;
  - `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal` gives `valid`, shortest 4 and one solved
    arrangement on `r03-g12-fx-small` (SC-R03G1201-006), explored 720. — Verified 2026-12-22: NeonMosaicRoutePuzzleTests (moves on 720 states, certify valid shortest 4, explored 720) in R03-G12-01.host-core-2 exit 0 (59 tests in 5 suites passed; host-core exit 1 only on the 13 RECORD pins)
- [X] T-R03G1201-014 [US5] Write `Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRoutePuzzle.swift`
  (agent C) with rulesID `r03-g12-neon-mosaic-route`, State `MosaicArrangement` and Move `CellPair` (the shared
  pair; analyze amendment I1). Evidence: `--name host-core-r4`. — Verified 2026-12-22: NeonMosaicRoutePuzzle.swift against NeonMosaicRoutePuzzleTests in R03-G12-01.host-core-2 exit 0 (59 tests in 5 suites passed; host-core exit 1 only on the 13 RECORD pins)
- [X] T-R03G1201-015 [P] [US3] [US5] Write
  `Packages/ExperiencesRound03/NeonMosaicRoute/CoreTests/NeonMosaicRouteCounterexampleTests.swift` (agent D):
  - `r03-g12-fx-small`: the start is `stalled(at: 1, covered: 2)`; all 720 arrangements reachable; exactly one solves
    (0 5 10 / 1 8 3 / 6 11 4); outcome counts solved 1, stalled with 2 lit 600, 3 lit 96, 5 lit 12, 6 lit 6, 7 lit 4,
    8 lit 1, no fork; fewest swaps 4 by breadth-first search with exactly one shortest sequence (r2c0–r2c1,
    r2c1–r2c2, r1c2–r2c2, r0c2–r1c2); the farthest arrangement 15 swaps away; a search with the prefix judgement
    visits 313 nodes and finds one solution;
  - counterexample 1: 5,040 arrangements, none solves, 3,600 stall with 1 lit; an exhaustive `ProductSearch` with the
    prefix judgement finishes with 0 solutions and `RefutationChecker` accepts the refutation (SC-R03G1201-007);
    commit with `certifiedImpossible` reports `impossible`;
  - counterexample 2: the start is `forked(at: 0, squares: [1, 3])`; of 10 arrangements 3 fork and 7 stall; the
    route r0c0, r0c1, r0c2, r1c2, r1c1, r1c0 carries the hues the wave needs;
  - counterexample 3: the start is `stalled(at: 3, covered: 3)`; none of 6 arrangements solves. — Verified 2026-12-22: NeonMosaicRouteCounterexampleTests (fixture 720/1 solution, BFS 4 and 15, ProductSearch work 313; cx1 5,040 none, refutation accepted; cx2 fork; cx3 revisit) in R03-G12-01.host-core-2 exit 0 (59 tests in 5 suites passed; host-core exit 1 only on the 13 RECORD pins)

## Phase 7: Platforms, CI, regression and close

- [X] T-R03G1201-016 Record the pinned fingerprints, readout hash, judgement digest and replay chain after two
  agreeing host runs, each equal to the Python prediction. Then, once `DevToolsSecurity -status` reports Developer
  mode enabled, run the simulator checks, iOS 27.2 first, then iOS 26.5:
  - `--name core-27` and `--name core-26`: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    NeonMosaicRouteCoreTests`;
  - `--name math-27` and `--name math-26`: `--package Packages/VisualCore --scheme VisualCore-Package --only-testing
    VisualCoreMathTests/TileArrangementsTests --only-testing VisualCoreMathTests/CellGridRegionTests`. — Verified 2026-12-24: pins agree in two host runs (host-core-2 exit 0, no RECORD left); simulator checks core-26, core-27, math-26, math-27 exit 0 after the owner enabled Developer Tools
- [X] T-R03G1201-017 (lead) Add `NeonMosaicRoute` to round-three group c
  (`PhasePrism|PolarWaveglass|StandingWaveGarden|SinewaveSculptor`) of the "ExperiencesRound03 host tests" matrix in
  `.github/workflows/ci.yml` (research S7) and run the covering command locally: `--name ci-mirror -- swift test
  --package-path Packages/ExperiencesRound03 --filter
  'PhasePrism|PolarWaveglass|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute'` (split by suite if it would pass
  540 s). — Verified 2026-12-22: ci.yml group c filter and comment name NeonMosaicRoute; R03-G12-01.ci-mirror exit 0 (XCTest 210 tests in 17 suites and Swift Testing 59 tests passed)
- [X] T-R03G1201-018 (lead) Documented-API check: `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/NeonMosaicRoute`. The shared pieces' own `///` docs are proven by `api`. — Verified 2026-12-22: R03-G12-01.documented-api exit 0
- [X] T-R03G1201-019 Run the VisualCore host tests once on the changed sources (`--name baseline-host -- swift test
  --package-path Packages/VisualCore`) and the reference regression in two chunks (`--name reference-1`, `--name
  reference-2`; reference-2 is a simulator run and waits on the owner step like T-016). — Verified 2026-12-24: baseline-host, reference-1, reference-2 exit 0 (reference-2 after the owner enabled Developer Tools)
- [X] T-R03G1201-020 Docs: update `docs/automatedtesting.md` (the new target, the shared pieces and their commands)
  and the README (the R03-G12 row, the package rows). Then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-22: docs/automatedtesting.md entry and date, README R03-G12 row and package row; R03-G12-01.docs exit 0
- [X] T-R03G1201-021 Run the script tests on their own in three parts (`--name script-tests-a`, `-b`, `-c` --
  `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`, `'__main__.[M-Z]*'`, `'tool_tests_*'`). — Verified 2026-12-22: R03-G12-01.script-tests-a, -b and -c exit 0
- [X] T-R03G1201-022 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record the gate. — Verified 2026-12-24: converge found no gaps (nothing appended); catalog exit 0 last

## Analyze amendments (2026-12-22)

- I1 (MEDIUM): the plan and contract defined `MosaicSwap`, a copy of the committed `CellPair` (Hashable, Codable,
  Sendable, `first` < `second`, produced by `CellGrid.pairs`). The puzzle's Move and the swap lists are now
  `CellPair`; plan, contract and T-009/T-014 changed; no new type.
- U1 (LOW): `CellPair`'s initializer is unchecked, so the contract now states every pair `swapped` refuses (reversed,
  outside, non-adjacent, wall, pinned, equal hues), and T-009 tests them.
- C1 (LOW): requirement mapping — FR-001…004 → T-005…T-008; FR-005…007 → T-009, T-010; FR-008, 009 → T-011, T-012;
  FR-010 → T-013, T-014; FR-011 → T-009, T-011, T-015, T-016; FR-012 → T-008…T-014, T-018; SC-001, 002 → T-007;
  SC-003, 005 → T-011; SC-004 → T-009; SC-006 → T-013; SC-007 → T-015; SC-008 → T-009, T-015, T-016.
- Stale assumptions to verify before implement: the names `TileArrangements` and `isConnected` unused; ci.yml group c
  filter at line 301; `DevToolsSecurity -status` (simulator runs held while disabled).

## Dependencies and parallel work

- T-001 first. T-003 and T-004 (agent A) run in parallel; T-005 then T-006.
- T-007, T-009 (agent B), T-011, T-013 (agent C) and T-015 (agent D) are written in parallel against the contract;
  T-008 and T-010 before T-012 and T-014 are proven (play and puzzle use the level and the wave).
- T-002 before the first `host-core`; T-016 after every core task; T-017 … T-021 after T-016's host pins; T-022 last.
- Story order: US1 → US3 → US2/US4 → US5; each story's tests are independently runnable with the `--filter` of its
  test class.

## Implementation strategy

MVP: Phase 2 and US1 (a loading, encoded level on the shared pieces); then US3 (the exact wave and judgement), which
the solver of R03-G12-02 needs; then play and the puzzle contract. Every phase ends with a host run-check.
