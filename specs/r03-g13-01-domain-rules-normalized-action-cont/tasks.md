# Tasks: R03-G13-01 — Spectrum Garden: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/spectrum-garden-core.md](contracts/spectrum-garden-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G13-01 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove. Nothing is installed in the working tree while an evidence
  chain runs; agents draft in a scratchpad copy.
- **Ownership (one writer per file, plan §Parallel work and ownership):**
  - Agent A: `CellGrid+Pairs.swift`, `DialTurn.swift`, `CellGridPairsBetweenTests.swift` and `DialTurnTests.swift`.
  - Agent B: the Level and Light files, `SpectrumGardenTestFixtures.swift` and the level and light tests.
  - Agent C: the Play and Puzzle files and their tests, against the contract.
  - Agent D: `SpectrumGardenCounterexampleTests.swift` (fixture, counterexamples, prefix search, digests).
  - The lead: Package.swift, ci.yml, the API baseline, the READMEs, the documents, installation, every run, every
    pin, every tick and every commit.
- **Fixtures:** fixed levels written in Swift in `SpectrumGardenTestFixtures.swift`; no random source (the
  catalogue's golden seed `599996756323` is first used by the level compiler of R03-G13-03; the pseudo-random sets
  below come from a linear congruential sequence written in the test, seed 1). Pins stay "RECORD" until two host runs
  agree, each pin is first predicted by the Python model of research S6, and the pin check records an Issue while a
  pin is "RECORD", so a placeholder can never pass.
- **Lessons of R03-G10-01 … R03-G12-01 carried up front:**
  - `ProductSearch.run` counts a full prefix with no violation as a solution, so a full setting must report the
    judgement's failure as constraint 0 or 1 and nil only when it solves.
  - Hue sums use `HueStep.adding`; dial steps `RingTurns.stepped`; panes come only from
    `CellGrid.pairs(between:and:)`; no local modulo 12 and no second pair list.
  - `turned` refuses exactly what play refuses on the setting (unknown or pinned lamp, a direction other than ±1), so
    the puzzle's moves and play agree (R03-G09-01 convergence T-023).
  - Narrow-level tests assert what the level fixes, not a count they assume (R03-G10-01 host-core).
  - The contract is kept to the shipped names; the documented-API check runs on the game directory.
  - Simulator package tests need Developer Tools access on this Mac; while the owner step of 2026-12-22
    (docs/release/owner-devtools-blocked-2026-12-22.md) is open they are held: check `DevToolsSecurity -status` first
    and never start a run that can only time out.
  - A planned count copied from the model may be off by one (R03-G11-01: 637, not 636): the tests compute counts by
    brute force and compare, and any difference is traced and noted, never pinned blindly.
  - The first host run may fail only on "RECORD" pins (R03-G12-01 host-core); the printed values are compared with
    the Python predictions before any pin is written.
- **No device or owner tasks** in this feature ([device] and [owner] items: none).

## Phase 1: Setup

- [X] T-R03G1301-001 Baseline: record the last VisualCore host-full run (`R03-G12-01.baseline-host`, exit 0, finished
  23:00 UTC on 2026-12-22) against the last change of `Packages/VisualCore` with `git log` (78955f8ef, 22:42 UTC,
  before that run); no baseline rerun on an unchanged source tree. — Verified 2026-12-22: Packages/VisualCore last changed at 78955f8ef (22:42 UTC) before R03-G12-01.baseline-host exit 0 (23:00 UTC) ran on its unchanged sources; no baseline rerun
- [X] T-R03G1301-002 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `SpectrumGardenCore`, the target `SpectrumGardenCore` (path `SpectrumGarden/Core`, depending on VisualCoreMath
  and VisualCoreSimulation) and the test target `SpectrumGardenCoreTests` (path `SpectrumGarden/CoreTests`), with an
  "R03-G13-01" comment. Proven by `host-core`. — Verified 2026-12-22: SpectrumGardenCore library, target and test target in Package.swift; R03-G13-01.host-core-c exit 0 (57 tests in 5 suites passed)

## Phase 2: Foundational — the shared pair filter and dial step (blocks every story)

- [X] T-R03G1301-003 [P] Write tests first in
  `Packages/VisualCore/Tests/VisualCoreMathTests/CellGridPairsBetweenTests.swift` (agent A, Swift Testing):
  `CellGrid.pairs(between:and:)` equals a brute-force filter written in the test (its own adjacency loop, not
  `pairs`) for every pair of subsets of the 2 × 2 grid and every pair of disjoint subsets of the 2 × 3 grid; order is
  `pairs` order and every pair is (smaller, larger); `a == b` gives exactly the pairs inside the set; swapping `a`
  and `b` gives the same list; cells −1 and `count` in a set are ignored; empty sets give an empty list; 300 subset
  pairs of a 6 × 6 grid from the linear congruential sequence (seed 1) against the same filter. — Verified 2026-12-22: CellGridPairsBetweenTests (all 2x2 subset pairs, 729 disjoint 2x3 pairs, a == b, edges, 300 LCG pairs on 6x6 vs an independent filter) in R03-G13-01.host-math exit 0 (9 tests in 2 suites passed)
- [X] T-R03G1301-004 [P] Write tests first in `Packages/VisualCore/Tests/VisualCoreMathTests/DialTurnTests.swift`
  (agent A): `DialTurn(control:direction:)` is non-nil exactly for directions +1 and −1 (0, 2, −2, `Int.min`,
  `Int.max` refused) and any control; equal values are equal and hash equal; a `JSONEncoder`/`JSONDecoder` round trip
  keeps both fields; decoding `{"control":3,"direction":2}` throws `DecodingError.dataCorrupted`. — Verified 2026-12-22: DialTurnTests (only ±1 accepted, hash equality, JSON round trip, bad direction decodes to DecodingError.dataCorrupted) in R03-G13-01.host-math exit 0
- [X] T-R03G1301-005 Write `Packages/VisualCore/Sources/VisualCoreMath/CellGrid+Pairs.swift` and `DialTurn.swift`
  (agent A) following the contract, every declaration with `///` docs giving range, cost and determinism; integers
  only; no import beyond the module (`DialTurn` may import nothing but Swift). Check first that the names
  `pairs(between:and:)` and `DialTurn` are unused in VisualCore. Evidence: `--name host-math -- swift test
  --package-path Packages/VisualCore --filter 'CellGridPairsBetweenTests|DialTurnTests'`. — Verified 2026-12-22: R03-G13-01.host-math exit 0 (9 tests in 2 suites); names unused before; no import beyond Swift and the module
- [X] T-R03G1301-006 (lead) Update the API baseline (`python3 scripts/check_public_api.py --update`, then `--name api
  -- python3 scripts/check_public_api.py`; the diff names only `CellGrid.pairs(between:and:)` and `DialTurn` and its
  members) and add their rows and a paragraph to `Packages/VisualCore/README.md`. — Verified 2026-12-22: baseline +5 lines (pairs(between:and:), DialTurn and its members) only; R03-G13-01.api exit 0; VisualCore README row and paragraph added

## Phase 3: User Story 1 — an exact, versioned garden (P1) 🎯

- [X] T-R03G1301-007 [P] [US1] Write
  `Packages/ExperiencesRound03/SpectrumGarden/CoreTests/SpectrumGardenTestFixtures.swift` (agent B): 10 fixed levels
  (2 × 2 … 6 × 6; one to five turnable lamps; with and without soil; among them `r03-g13-fx-small` and the three
  counterexamples exactly as spec §Certified fixture and §Counterexamples write them), the linear congruential sequence
  (seed 1), an independent plain-loop mix (its own adjacency loop and `(sum) % 12`, not `CellGrid` or `HueStep`), and
  `checkPin(_:_:)` that records an Issue while a pin is "RECORD". — Verified 2026-12-22: GardenFixtures (10 levels, LCG, plain mix/judge, all settings) compiled and used by every suite; R03-G13-01.host-core-c exit 0 (57 tests in 5 suites passed)
- [X] T-R03G1301-008 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/SpectrumGarden/CoreTests/SpectrumGardenLevelTests.swift` (agent B):
  - the 10 fixed levels round-trip byte for byte (`CanonicalJSON`) and decode only canonical bytes (`encoding`
    otherwise); their fingerprints equal pinned constants ("RECORD" until two host runs agree);
  - at least 13 refusals, one or more per `r3-g13.*` code of data-model.md: version 2 (`version`); an id that is not
    a slug or longer than 32 (`id`); rows 1 and 7, columns 7 (`size`); lamps unsorted, repeated, outside, empty, or a
    bed both lamp and flower (`beds`); a lamp or a flower with no orthogonal partner (`isolated`); a hue 12 or −1, or
    too few hues (`hue`); pinned unsorted, repeated or a flower (`pinned`); a bloom 12 or too many blooms (`bloom`);
    an empty pattern or a pattern bed that is a lamp (`pattern`); too few or too many panes or a transfer 12 (`pane`);
    budget 0 and 61 (`budget`); every lamp pinned, and six turnable lamps (`arrangements`); a start that already
    solves (`startSolved`);
  - the validation order of data-model.md (a level with two faults reports the earlier);
  - `paneList` of the fixture (12 pairs, `grid.pairs(between:and:)` order), `turnableLamps` ([0, 2, 6] for the
    fixture), `startSetting` and `settingCount` (1,728 for the fixture, 144 for each counterexample). — Verified 2026-12-22: SpectrumGardenLevelTests (9 tests: 47 single-fault refusals over all 13 codes, 12 two-fault order cases, 10 fingerprint pins, decode refusals); R03-G13-01.host-core-c exit 0 (57 tests in 5 suites passed)
- [X] T-R03G1301-009 [US1] Write `Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenLevel.swift`
  (agent B) following the contract and the data model ("rows, columns 2 … 6; lamps and flowers each sorted, distinct,
  inside, at least one, disjoint; every lamp and flower in a pane; one hue 0 … 11 per lamp; pinned sorted, distinct
  lamps; one bloom 0 … 11 per flower; pattern sorted, distinct flowers, at least one; one transfer 0 … 11 per pane;
  budget 1 … 60; 1 … 5 turnable lamps; the start does not solve"), validating in that order, encoding with
  `CanonicalJSON`, the id with `CurriculumText.isSlug`, `SpectrumGardenError` conforming to `ReasonCodedError`
  (exposing `reasonCode`), the fingerprint as `StableHash.sha256Hex(Array(canonicalData()))`. Evidence: `--name
  host-core -- swift test --package-path Packages/ExperiencesRound03 --filter SpectrumGardenCoreTests`. — Verified 2026-12-22: SpectrumGardenLevel validates in data-model order, CanonicalJSON round trip byte for byte; R03-G13-01.host-core-c exit 0 (57 tests in 5 suites passed)

## Phase 4: User Story 3 — exact win predicate (P1)

- [X] T-R03G1301-010 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/SpectrumGarden/CoreTests/SpectrumGardenLightTests.swift` (agent B):
  - **Beds:** `bedID` / `bed(id:)` round-trip every bed of 3 levels; `r0c0`, `r2c2` accepted; `r00c1`, `r-1c0`,
    `r+1c0`, `R0C0`, `r0c`, `r9c9` refused.
  - **Mixes and readouts:** on every setting of 3 small levels, every flower's `mix` equals the independent mix; the
    readout lists every bed with its role, hue and glyph (`HueStep(h)!.glyph`), pin, bloom, mix, mark and open state,
    and every pane with lamp, flower and transfer.
  - **Judgements:** at least 8 fixed gardens, each equal to the independent evaluation: solved (the fixture's
    solution 1, 0, 1, 7, 5, mixes 1, 0, 4, 3); the fixture's start `mismatched(closed: [1, 5], stray: [])` with mixes
    0, 9, 6, 3; a stray only (counterexample 2, `mismatched(closed: [], stray: [2])`); closed and stray together; a
    wrapped mix that solves (counterexample 3, 7 + 9); a two-closed start (counterexample 1); `impossible` on a
    certified level while `physicalJudge` reports the mix's judgement; `canonicalText` `mismatched:1,5:`.
  - **Prefix form:** on every partial setting of the fixture and the three counterexamples,
    `firstViolation(_:prefix:)` reports a constraint only when brute force over every completion finds none that solves
    (soundness); on every full setting it returns nil exactly on solving settings; `violates(_:prefix:constraint:)` is
    true for every reported constraint; `variables` are the turnable lamps in row-major order and `domainSize` 12; the
    counts equal the model (plan §Fail-closed paths): fixture 1,885 prefixes with 1,870 refuted, counterexamples 1, 2
    and 3 157 each with 144, 144 and 132 refuted.
  - **Turns:** `turns` lists the turnable lamps in row-major order, +1 before −1 (6 for the fixture); `turned` is nil
    for a pinned lamp, a flower, soil or an outside control, and wraps 11 → 0 and 0 → 11.
  - **Hashes:** `readoutHash` of a fixed garden and `judgementDigest` of `r03-g13-fx-small` (1,728 settings) are pinned
    by the "RECORD" rule; the digest is nil above 4,096 settings (a four-lamp level). — Verified 2026-12-22: SpectrumGardenLightTests (12 tests: every setting vs plain mix, prefix soundness 1,885/1,870, readout hash and digest pins); R03-G13-01.host-core-c exit 0 (57 tests in 5 suites passed)
- [X] T-R03G1301-011 [US3] Write `Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenLight.swift`
  (agent B) using `CellGrid.pairs(between:and:)`, `HueStep.adding`, `HueGlyph`, `RingTurns.stepped`, `DialTurn`,
  `ReachableDigest` and `StableHash`. Evidence: `--name host-core-r2`. — Verified 2026-12-22: SpectrumGardenLight mix by HueStep.adding, judge, prefix form, turns, digest; R03-G13-01.host-core-c exit 0 (57 tests in 5 suites passed)

## Phase 5: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G1301-012 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/SpectrumGarden/CoreTests/SpectrumGardenPlayTests.swift` (agent C):
  - **Fixed script** of at least 40 actions on the fixture and a second level: exact states and rejections; every
    rejection leaves the fingerprint unchanged and carries its reason and the cue of spec §Replay, invalid actions, in
    the spec's check order. Rejections covered: `unknownLamp` (`r3c0` on a 3 × 3 garden, a flower's id, a soil id,
    `r01c0`, `x`), `badDirection` (0, 2, −2), `pinnedLamp`, `budgetExhausted`, `levelEnded` (turn, undo and commit
    after `solved` and after `impossible`), `staleTick`, `nothingToUndo`, `nothingToRedo`. The SHA-256 of the
    script's fingerprints, each followed by LF, is pinned ("RECORD" rule; FR-R03G1301-011 replay).
  - **Acceptance scenarios** US2 and US4 exactly as written (hue 11 + 1 is 0 and one move; pinned, unknown and bad
    direction refused; budget 9 spent refuses turns while undo works).
  - **Commit outcomes:** solved after the 5-step witness (r0c0 +1 ×3, r0c2 −1 ×2); a failed commit that leaves play open
    with setting, moves and history unchanged; a commit with the budget spent; a repeated commit with the same
    judgement; `impossible` on a `certifiedImpossible` level; a turn that closes a blooming flower is accepted (judged
    at commit only); a turn costs 1 move, the other actions none.
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints, including an undone restart, a restart
    at the start, and redo cleared by a new turn and by a restart; the same accepted actions on different ticks give
    the same fingerprints. — Verified 2026-12-22: SpectrumGardenPlayTests (18 tests: 72-action script with all 8 reasons, chain pin a15319cb…); R03-G13-01.host-core-c exit 0 (57 tests in 5 suites passed)
- [X] T-R03G1301-013 [US2] [US4] Write `Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenPlay.swift`
  (agent C) following the contract's action rules and the check order of spec §Replay, invalid actions; undo and redo
  through `SnapshotHistory`; the state fingerprint through `CanonicalJSON.fingerprint`, excluding the last tick.
  Evidence: `--name host-core-r3`. — Verified 2026-12-22: SpectrumGardenPlay check order, cues, undo/redo/restart, commit outcomes; R03-G13-01.host-core-c exit 0 (57 tests in 5 suites passed)

## Phase 6: User Story 5 — puzzle contract (P2)

- [X] T-R03G1301-014 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/SpectrumGarden/CoreTests/SpectrumGardenPuzzleTests.swift` (agent C):
  - moves in fixed order: `turns` (turnable lamps row-major, +1 before −1);
  - `apply` returns nil exactly where play refuses the turn;
  - `isSolved` equals the judgement on every reachable state of the fixture;
  - `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal` gives `valid`, shortest 5 and one solved
    setting on `r03-g13-fx-small` (SC-R03G1301-006), explored 1,728, with the witness r0c0 +1 three times then
    r0c2 −1 twice (analyze amendment U1); on counterexample 3 it reports `solvedStates` 2
    (the validator saturates at 2) and the test counts the 12 solving settings itself (implement note, 2026-12-22). — Verified 2026-12-22: SpectrumGardenPuzzleTests (8 tests: certify .goal valid shortest 5 explored 1,728; cx-wrap counted 12 by search); R03-G13-01.host-core-c exit 0 (57 tests in 5 suites passed)
- [X] T-R03G1301-015 [US5] Write `Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenPuzzle.swift`
  (agent C) with rulesID `r03-g13-spectrum-garden`, State `GardenSetting` and Move `DialTurn`. Evidence: `--name
  host-core-r4`. — Verified 2026-12-22: SpectrumGardenPuzzle rulesID r03-g13-spectrum-garden, moves = turns(level); R03-G13-01.host-core-c exit 0 (57 tests in 5 suites passed)
- [X] T-R03G1301-016 [P] [US3] [US5] Write
  `Packages/ExperiencesRound03/SpectrumGarden/CoreTests/SpectrumGardenCounterexampleTests.swift` (agent D):
  - `r03-g13-fx-small`: the start is `mismatched(closed: [1, 5], stray: [])`; all 1,728 settings reachable; exactly
    one solves (1, 0, 1, 7, 5); outcome counts solved 1, one wrong flower 30, two 336, three 1,250, four 111; fewest
    steps 5 by breadth-first search with exactly 10 shortest sequences; the farthest setting 18 steps away; a
    `ProductSearch` with the prefix judgement does 169 units of work (154 dead ends on constraint 0) and finds the one
    solution [1, 0, 7];
  - counterexample 1: 144 settings, none solves (120 close both flowers, 12 close only r0c1, 12 only r1c0); an
    exhaustive `ProductSearch` with the prefix judgement finishes after 157 units with 0 solutions and
    `RefutationChecker` accepts the refutation (SC-R03G1301-007); commit with `certifiedImpossible` reports
    `impossible`;
  - counterexample 2: 144 settings, none solves: 12 `mismatched(closed: [], stray: [2])`, 132 `mismatched(closed:
    [1], stray: [])`; the search finds 0 solutions (132 dead ends on constraint 0, 12 on constraint 1);
  - counterexample 3: the start is `mismatched(closed: [1], stray: [])`; 12 of 144 settings solve, one of them a
    single step (r1c1 +1) away; the search finds 12 solutions. — Verified 2026-12-22: SpectrumGardenCounterexampleTests (10 tests: 1,728/1/30/336/1,250/111, search 169 with 154 c0 dead ends, cx 157 work, RefutationChecker); R03-G13-01.host-core-c exit 0 (57 tests in 5 suites passed)

## Phase 7: Platforms, CI, regression and close

- [X] T-R03G1301-017 Record the pinned fingerprints, readout hash, judgement digest and replay chain after two
  agreeing host runs, each equal to the Python prediction. Then, once `DevToolsSecurity -status` reports Developer
  mode enabled, run the simulator checks, iOS 27.2 first, then iOS 26.5:
  - `--name core-27` and `--name core-26`: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    SpectrumGardenCoreTests`;
  - `--name math-27` and `--name math-26`: `--package Packages/VisualCore --scheme VisualCore-Package --only-testing
    VisualCoreMathTests/CellGridPairsBetweenTests --only-testing VisualCoreMathTests/DialTurnTests`. — Verified 2026-12-24: pins agree in two host runs (host-core-c exit 0, no RECORD left); simulator checks core-26, core-27, math-26, math-27 exit 0 after the owner enabled Developer Tools
- [X] T-R03G1301-018 (lead) Add `SpectrumGarden` to round-three group c
  (`PhasePrism|PolarWaveglass|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute`, ci.yml line 301) of the
  "ExperiencesRound03 host tests" matrix (research S7) and run the covering command locally: `--name ci-mirror --
  swift test --package-path Packages/ExperiencesRound03 --filter
  'PhasePrism|PolarWaveglass|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|SpectrumGarden'` (split by suite if
  it would pass 540 s). — Verified 2026-12-22: ci.yml group c filter ends in |SpectrumGarden; R03-G13-01.ci-mirror exit 0 (8 test runs, all passed, none failed)
- [X] T-R03G1301-019 (lead) Documented-API check: `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/SpectrumGarden`. The shared pieces' own `///` docs are proven by `api`. — Verified 2026-12-22: R03-G13-01.documented-api exit 0 on Packages/ExperiencesRound03/SpectrumGarden
- [X] T-R03G1301-020 Run the VisualCore host tests once on the changed sources (`--name baseline-host -- swift test
  --package-path Packages/VisualCore`) and the reference regression in two chunks (`--name reference-1`, `--name
  reference-2`; reference-2 is a simulator run and waits on the owner step like T-017). — Verified 2026-12-24: baseline-host, reference-1, reference-2 exit 0 (reference-2 after the owner enabled Developer Tools)
- [X] T-R03G1301-021 Docs: update `docs/automatedtesting.md` (the new target, the shared pieces and their commands)
  and the README (the R03-G13 row, the package rows). Then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-22: docs/automatedtesting.md entry and README R03-G13 row and package row; R03-G13-01.docs exit 0 (574 dossiers, 0 problems)
- [X] T-R03G1301-022 Run the script tests on their own in three parts (`--name script-tests-a`, `-b`, `-c` --
  `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`, `'__main__.[M-Z]*'`, `'tool_tests_*'`). — Verified 2026-12-22: R03-G13-01.script-tests-a/-b/-c exit 0 (557, 508, 325 tests OK), run alone
- [X] T-R03G1301-023 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record the gate. — Verified 2026-12-24: converge audit traced every FR/SC and acceptance scenario to source and to tests that passed in core-27 and core-26 (57 tests each); nothing appended; catalog-held exit 0 last

## Analyze amendments (2026-12-22)

- U1 (MEDIUM): `PuzzleLevel.init(rulesID:start:solution:uniqueness:…)` needs a witness; T-012 and T-014 now name it:
  r0c0 +1 three times, then r0c2 −1 twice (one of the model's 10 shortest sequences, 5!/(3!·2!)).
- I1 (LOW): T-004 names the decoding error of a bad direction (`DecodingError.dataCorrupted`).
- I2 (LOW): the contract now states that `SpectrumGardenPuzzle.moves(in:)` is `turns(level)` in every state; the
  budget belongs to play, as in Neon Mosaic Route.
- C1 (LOW): requirement mapping — FR-001…004 → T-005…T-009; FR-005…007 → T-010, T-011; FR-008, 009 → T-012, T-013;
  FR-010 → T-014, T-015; FR-011 → T-010, T-012, T-016, T-017; FR-012 → T-009…T-015, T-019; SC-001, 002 → T-008;
  SC-003, 005 → T-012; SC-004 → T-010; SC-006 → T-014; SC-007 → T-016; SC-008 → T-010, T-016, T-017.
- Stale assumptions to verify before implement: the names `DialTurn` and `pairs(between:and:)` unused; ci.yml group
  c filter at line 301; `DevToolsSecurity -status` (simulator runs held while disabled).

## Dependencies and parallel work

- T-001 first. T-003 and T-004 (agent A) run in parallel; T-005 then T-006.
- T-007, T-008, T-010 (agent B), T-012, T-014 (agent C) and T-016 (agent D) are written in parallel against the
  contract; T-009 and T-011 before T-013 and T-015 are proven (play and puzzle use the level and the light).
- T-002 before the first `host-core`; T-017 after every core task; T-018 … T-022 after T-017's host pins; T-023 last.
- Story order: US1 → US3 → US2/US4 → US5; each story's tests are independently runnable with the `--filter` of its
  test class.

## Implementation strategy

MVP: Phase 2 and US1 (a loading, encoded garden on the shared pieces); then US3 (the exact mix and judgement), which
the solver of R03-G13-02 needs; then play and the puzzle contract. Every phase ends with a host run-check.
