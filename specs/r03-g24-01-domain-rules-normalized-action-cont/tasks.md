# Tasks: R03-G24-01 — Snowflake Foundry: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/snowflake-foundry-core.md](contracts/snowflake-foundry-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G24-01 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove. Nothing is installed in the working tree while an evidence
  chain runs; agents draft in the scratchpad.
- **Ownership (one writer per file, plan §Parallel work and ownership):**
  - Agent A: the Level and Mould files, `SnowflakeFoundryTestFixtures.swift` and `SnowflakeFoundryLevelTests.swift`.
  - Agent B: the Play and Puzzle files and `SnowflakeFoundryPlayTests.swift`.
  - Agent C: `SnowflakeFoundryMouldTests.swift`.
  - Agent D: `SnowflakeFoundryPuzzleTests.swift` and `SnowflakeFoundryCounterexampleTests.swift`.
  - The lead: Package.swift, ci.yml, the README, the documents, installation, every run, every pin, every tick and
    every commit. Agents B … D code against the contract and agent A's fixture signatures.
- **No VisualCore change** (research S1): no API baseline update, no VisualCore host run and no reference regression
  are due in this feature.
- **Fixtures:** the ten fixed levels of data-model.md §Fixed levels written in Swift in
  `SnowflakeFoundryTestFixtures.swift`; no random source (the catalogue's seed is first used by the level compiler of
  R03-G24-02); pseudo-random sets come from a linear congruential sequence written in the test, seed 1. Pins stay
  "RECORD" until two host runs agree; each pin is first predicted by the Python model of research S7, and the pin
  check records an Issue while a pin is "RECORD", so a placeholder can never pass. Fixture functions throw the typed
  `SnowflakeFoundryError` and tests call them with `try`; `checkPin(_ label:, _ actual:, _ pinned:)` names the pin it
  checks. Every fixture bound below was checked against data-model.md and the model's runs before it was written
  (each of the ten levels passes the model's validation: bounds 1 … 6 with every facet touching a cell, 1 … 3 seeds
  in the mould in row-major order, ticks 1 … 8, dials 0 … 2, a free dial, 1 … 127 target cells in the mould
  containing every seed, budget 1 … 40, start not solved).
- **Lessons of R03-G10-01 … R03-G23-01 carried up front:**
  - `ProductSearch.run` asks `violated` at the root and counts a full prefix with no violation as a solution, so the
    constraint form must report a failing full assignment as constraint 0 or 1 and be nil only when it solves.
  - The mould comes only from `HalfSpace.isStrictlyInside` on planes n·(q, r) ≤ d + 1; no local inequality in the
    kernel (the tests' independent evaluation writes its own on purpose, with a literal ring table, literal
    inequalities and a dictionary of cells).
  - `applied` refuses exactly what play refuses on the rule (a dial outside 0 … 5, a value outside 0 … 2, a locked
    dial, an unchanged value), so the puzzle's moves and play agree.
  - `PuzzleValidator` saturates its path and solved-state counts at 2, and its explored count is the states within
    maxLength: tests count shortest sequences and solving rules themselves and read explored from the first run.
  - `ProductSearch` work counts are read from the first host run, never predicted.
  - Long `describe` and `#expect` expressions are split into small typed constants (type-check timeouts).
  - Colour-word checks compare whole words ("frozen" contains no colour; "thawed" contains none either, but
    "freezes" would never be compared by substring).
  - Malformed rules never trap: the mould's functions are tested on short, long and out-of-range rules.
  - Every literal a test compares with (frames, judgement texts, move lists, counts) is printed by the model in
    `.autonomy/private/lead-scripts/g2401/`, never typed from memory (R03-G21-01's wrong BFS literal, R03-G22-01's
    `strays:1` slip).
  - Counterexample variants are built with a start that does not solve (R03-G22-01's T-019): the variant helper takes
    a `start:` and the model names a non-solving start.
  - Every doc bound is checked against the widest fixed level: moves at most 6 · 2 = 12 (every level but `locked`,
    which has 8); cells at most 127 (`wide` has 127); frames at most 9.
  - Every new public name is grepped against VisualCore and all cores before drafting; the `SnowflakeFoundry` names
    were checked on 2026-12-23.
  - Simulator package tests need Developer Tools access on this Mac; while the owner step of 2026-12-22
    (docs/release/owner-devtools-blocked-2026-12-22.md) is open they are held: check `DevToolsSecurity -status` first
    and never start a run that can only time out.
  - The first host run may fail only on "RECORD" pins; the printed values are compared with the Python predictions
    before any pin is written.
- **No device or owner tasks** in this feature ([device] and [owner] items: none).

## Phase 1: Setup

- [X] T-R03G2401-001 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `SnowflakeFoundryCore`, the target `SnowflakeFoundryCore` (path `SnowflakeFoundry/Core`, depending on VisualCoreMath
  and VisualCoreSimulation) and the test target `SnowflakeFoundryCoreTests` (path `SnowflakeFoundry/CoreTests`), with
  an "R03-G24-01" comment. Proven by `host-core`. — Verified 2026-12-23: host-core (first build: only the 28 RECORD pins failed, all 22 predicted hashes and explored 473 equal to research S7, search work equal to the model) and host-core-2 exit=0, 71 tests in 5 suites

## Phase 2: Foundational — the fixtures (blocks every story)

- [X] T-R03G2401-002 [P] Write
  `Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryTestFixtures.swift` (agent A): the ten fixed levels of data-model.md §Fixed levels exactly (`enum SnowflakeFoundryFixtures`, each
  `static func <name>() throws(SnowflakeFoundryError) -> SnowflakeFoundryLevel`; the three `cx` levels with
  `certifiedImpossible: true`; `r03-g24-locked` with dials 0 and 1 locked; no other level locks; the targets of
  fx-small and the three `cx` levels as literal cell lists, every other target built by an independent growth of its
  solving rule from data-model.md); a `variant(_:target:start:ticks:)` helper that rebuilds a level with another
  target, start and (optionally) tick count and `certifiedImpossible: false`; the linear congruential sequence
  (seed 1); an independent plain evaluation (a literal ring table, the six facet inequalities written out, a
  dictionary of cells, its own synchronous growth and its own row-major judgement, not `HalfSpace`, `RingTurns` or
  the kernel) of mould cells, frames and the judgement; an enumeration of all 3^n rules over the free dials written
  in the test; and `checkPin(_:_:_:)` that records an Issue while a pin is "RECORD". — Verified 2026-12-23: host-core (first build: only the 28 RECORD pins failed, all 22 predicted hashes and explored 473 equal to research S7, search work equal to the model) and host-core-2 exit=0, 71 tests in 5 suites

## Phase 3: User Story 1 — an exact, versioned mould (P1) 🎯

- [X] T-R03G2401-003 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryLevelTests.swift` (agent A):
  - the 10 fixed levels round-trip byte for byte (`CanonicalJSON`) and decode only canonical bytes (`encoding`
    otherwise); their fingerprints equal pinned constants ("RECORD" until two host runs agree; predicted in research
    S7);
  - at least one refusal per `r3-g24.*` code of data-model.md (12 codes plus `encoding`), each on the fixture: version
    2 (`version`); an id that is not a slug or longer than 32 (`id`); 5 bounds, a bound 0, a bound 7, the slack bound
    `2,6,3,2,3,3` (no cell has q + r = 6) (`mould`); no seed, 4 seeds, unequal lengths (`seeds`); a seed 3.0 outside
    the mould, seeds `1.1, 0.0` out of row-major order, a repeated seed (`seedCells`); ticks 0 and 9 (`ticks`); 5
    dials, a dial 3, a dial −1 (`dials`); locked unsorted, repeated, 6, all six dials (`locked`); no target cell,
    unequal lengths, cells out of row-major order (`target`); a target cell 3.0 outside the mould (in row-major place),
    a target without the seed 1.1 (`targetCells`); budget 0 and 41 (`budget`); the fixture with its solving dials
    `112021` as start (`startSolved`);
  - the validation order of data-model.md (a level with two faults reports the earlier);
  - `seeds`, `target` (row-major), `freeDials` ([0, 1, 2, 3, 4, 5] for the fixture, [2, 3, 4, 5] for
    `r03-g24-locked`), `startRule.line` (`100220` for the fixture), `SnowflakeFoundryCell.text` (`1.-2`), `<` row-major,
    `rotated()` (1.0 → 0.1 → −1.1) and `SnowflakeFoundryError.reasonCode` (`r3-g24.<code>`). — Verified 2026-12-23: host-core (first build: only the 28 RECORD pins failed, all 22 predicted hashes and explored 473 equal to research S7, search work equal to the model) and host-core-2 exit=0, 71 tests in 5 suites
- [X] T-R03G2401-004 [US1] Write `Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryLevel.swift`
  (agent A) following the contract and the data model ("mould 6 entries d0 … d5, each 1 … 6, and every facet touches
  a mould cell; seedQ, seedR equal lengths, 1 … 3 entries; every seed in the mould, strictly increasing row-major;
  ticks 1 … 8; dials 6 entries, each 0 … 2; locked sorted, distinct, each 0 … 5, at most 5 entries; targetQ, targetR
  equal lengths, 1 … 127 entries, strictly increasing row-major; every target cell in the mould and every seed a
  target cell; budget 1 … 40; the stored dials do not solve the level"), validating in that order, encoding with
  `CanonicalJSON`, the id with `CurriculumText.isSlug(id, maxLength: 32)`, `SnowflakeFoundryError` conforming to
  `ReasonCodedError` (exposing `reasonCode`), the fingerprint as `StableHash.sha256Hex(Array(canonicalData()))`, and
  `SnowflakeFoundryCell`, `SnowflakeFoundryRule` with their texts. Evidence: `--name host-core -- swift test
  --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCoreTests`. — Verified 2026-12-23: host-core (first build: only the 28 RECORD pins failed, all 22 predicted hashes and explored 473 equal to research S7, search work equal to the model) and host-core-2 exit=0, 71 tests in 5 suites

## Phase 4: User Story 3 — exact win predicate (P1)

- [X] T-R03G2401-005 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryMouldTests.swift` (agent C):
  - **Ids:** `dialID` / `dial(id:)` round-trip dials 0 … 5 (`k1` … `k6`); `k0`, `k7`, `k01`, `K1`, `k`, `k-1`, `x`
    refused; `dialID(6)` and `dialID(-1)` nil.
  - **Ring and facets:** `ring` equals the literal table (1,0) (0,1) (−1,1) (−1,0) (0,−1) (1,−1); `normals` equals
    (1,0) (1,1) (0,1) (−1,0) (−1,−1) (0,−1); `facets` of the fixture are (a, b, d) = (1, 0, 3), (1, 1, 4), (0, 1, 4),
    (−1, 0, 3), (−1, −1, 4), (0, −1, 4) with c = 0; `cells` counts 29, 19, 37, 127 for the fixture, `cx-symmetry`,
    `plain`, `wide`, in row-major order, every cell equal to the independent evaluation; `neighbours(0.0)` in ring
    order.
  - **Frames:** on every rule of the fixture, the three counterexamples, `solo`, `locked`, `thaw` and `tight`, and on
    100 rules of `plain` and of `wide` from the linear congruential sequence (seed 1), every frame and the judgement
    equal the independent evaluation; the fixture's start `100220` has frames `0.0;1.1`,
    `0.-1;1.-1;-1.0;0.0;2.0;-1.1;1.1;2.1;0.2;1.2`, then 15, 18 and 18 cells; the solution `112021` has frames of 2,
    12, 11, 24 and 12 cells, the last equal to the target, and 17 cells ice at some tick but not at the end (thawed).
  - **Judgements:** at least 8 fixed rules, each equal to the independent evaluation and to the model's text:
    `solved` (the fixture's `112021`; `tight`'s `110220` and `111220`); `missing:1.-2` (the fixture's start and
    `110220`); `excess:0.-3` (the fixture's `101110`); `missing:0.2` (`112020`); `missing:0.1` (`110021`);
    `excess:0.-2` (`cx-symmetry`'s start `100000`); `missing:-1.0` (`tight`'s start `110222`); `impossible` on a
    certified level while `physicalJudge` evaluates the growth.
  - **Constraint form:** `constraintCount` is 2; `domainSizes` is [3, 3, 3, 3, 3, 3] for the fixture and
    [3, 3, 3, 3] for `locked`; for every full assignment of every fixed level `firstViolation` is nil exactly when the
    rule solves, 0 for `missing` and 1 for `excess`; on every prefix of the fixture, the counterexamples, `locked` and
    `tight` it is sound against a brute-force check written in the test (no refuted prefix has a solving completion);
    the fixture refutes 1,084 of its 1,093 prefixes; no prefix of a solution is refuted;
    `violates(_:prefix:constraint:)` is true for every violated constraint; `rule(values:)` refuses out-of-domain
    values and wrong lengths and keeps locked dials as stored.
  - **Moves:** `moves` at the fixture's start is the 12 edits giving `000220`, `200220`, `110220`, `120220`, `101220`,
    `102220`, `100020`, `100120`, `100200`, `100210`, `100221`, `100222` in that order; on `locked` the 8 edits giving
    `100202`, `102202`, `101002`, `101102`, `101212`, `101222`, `101200`, `101201`; `applied` is nil for dial 6, dial
    −1, value 3, value −1, a locked dial and the current value.
  - **Malformed rules:** `frames`, `readout`, `judge`, `readoutHash` and `describe` do not trap on rules of length 0,
    5 or 7 or with values −1 or 3; such a dial acts as inert.
  - **Hashes:** `readoutHash` of the fixture's start and `112021` and `judgementDigest` of every fixed level are
    pinned by the "RECORD" rule (research S7: all twelve predicted).
  - **Texts:** `describe(cell:)` and `describe(dial:)` name cells, seeds, targets, ice ticks, counts, values with
    their meaning and lock state with numbers, never a colour word alone (whole-word comparison); "" for a cell
    outside the mould or a dial outside 0 … 5. — Verified 2026-12-23: host-core (first build: only the 28 RECORD pins failed, all 22 predicted hashes and explored 473 equal to research S7, search work equal to the model) and host-core-2 exit=0, 71 tests in 5 suites
- [X] T-R03G2401-006 [US3] Write `Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryMould.swift`
  (agent A) using `HalfSpace` (`init(a:b:c:d:)`, `isStrictlyInside`), `GridPoint`, `ReachableDigest` and
  `StableHash`, with the three-valued constraint form and the texts of the contract. — Verified 2026-12-23: host-core (first build: only the 28 RECORD pins failed, all 22 predicted hashes and explored 473 equal to research S7, search work equal to the model) and host-core-2 exit=0, 71 tests in 5 suites

## Phase 5: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G2401-007 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryPlayTests.swift` (agent B):
  - **Fixed script** of at least 40 actions on the fixture and `r03-g24-locked`: exact rules and rejections; every
    rejection leaves the fingerprint unchanged and carries its reason and the cue of spec §Replay, invalid actions, in
    the spec's check order. Rejections covered: `unknownDial` (`k7`, `k0`, `x`), `valueOutOfRange` (3 and −1),
    `lockedDial` (`k1` on `r03-g24-locked`), `unchanged` (set `k1` to 1 at the fixture's start), `budgetExhausted`,
    `levelEnded` (set, undo and commit after `solved` and after `impossible`), `staleTick`, `nothingToUndo`,
    `nothingToRedo`. The SHA-256 of the script's fingerprints, each followed by LF, is pinned ("RECORD" rule;
    FR-R03G2401-011 replay).
  - **Acceptance scenarios** US2 and US4 exactly as written (set `k2` to 1: one edit, `110220`, `missing:1.-2`; the
    refusals of US2 scenario 2; budget 6 spent refuses edits while undo works; two edits undone twice restore the
    start fingerprint).
  - **Commit outcomes:** solved after the 4-edit witness (`k2` 1, `k3` 2, `k4` 0, `k6` 1); a failed commit that
    leaves play open with rule, edits and history unchanged; a commit with the budget spent; a repeated commit with
    the same judgement; `impossible` on a `certifiedImpossible` level; an edit costs 1, the other actions none.
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints, including an undone restart, a restart
    at the start, and redo cleared by a new action and by a restart; the same accepted actions on different ticks
    give the same fingerprints. — Verified 2026-12-23: host-core (first build: only the 28 RECORD pins failed, all 22 predicted hashes and explored 473 equal to research S7, search work equal to the model) and host-core-2 exit=0, 71 tests in 5 suites
- [X] T-R03G2401-008 [US2] [US4] Write `Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryPlay.swift`
  (agent B) following the contract's action rules and the check order of spec §Replay, invalid actions; undo and redo
  through `SnapshotHistory`; the fingerprint through `CanonicalJSON.fingerprint`, excluding the last tick. — Verified 2026-12-23: host-core (first build: only the 28 RECORD pins failed, all 22 predicted hashes and explored 473 equal to research S7, search work equal to the model) and host-core-2 exit=0, 71 tests in 5 suites

## Phase 6: User Story 5 — puzzle contract (P2)

- [X] T-R03G2401-009 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryPuzzleTests.swift` (agent D):
  - moves in fixed order: `SnowflakeFoundryMould.moves(level, rule)`;
  - `apply` returns nil exactly where play refuses the edit;
  - `isSolved` equals "`physicalJudge` is solved" on every rule of the fixture;
  - `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal`, `FairnessBudget(maxLength: 4)` and the
    4-edit witness gives `valid` and shortest 4 on `r03-g24-fx-small` (SC-R03G2401-006), with 1 solved state and 2
    paths (saturated); with uniqueness `.solution` it gives `notUnique` (24 shortest sequences); explored is read from
    the first run and compared with the model's 473 rules within 4 edits (research S5; a difference is traced, not
    pinned blindly). — Verified 2026-12-23: host-core (first build: only the 28 RECORD pins failed, all 22 predicted hashes and explored 473 equal to research S7, search work equal to the model) and host-core-2 exit=0, 71 tests in 5 suites
- [X] T-R03G2401-010 [US5] Write `Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryPuzzle.swift`
  (agent B) with rulesID `r03-g24-snowflake-foundry`, State `SnowflakeFoundryRule` and Move `SnowflakeFoundryEdit`.
  Evidence: `host-core`. — Verified 2026-12-23: host-core (first build: only the 28 RECORD pins failed, all 22 predicted hashes and explored 473 equal to research S7, search work equal to the model) and host-core-2 exit=0, 71 tests in 5 suites
- [X] T-R03G2401-011 [P] [US3] [US5] Write
  `Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryCounterexampleTests.swift` (agent D):
  - `r03-g24-fx-small`: the start is `missing:1.-2` with 12 moves; 729 reachable rules, the farthest 6 edits away,
    13 / 73 / 233 / 473 / 665 within 1 … 5 edits (cumulative, the start included); 706 missing, 22 excess and exactly
    one solving rule `112021` by 24 shortest sequences; a `ProductSearch` with the constraint form finds exactly that
    rule (work counts read from the first run);
  - counterexample 1 (`r03-g24-cx-symmetry`): 612 `missing:1.0` and 117 `excess:0.-2`; every rule's final ice is
    unchanged by `rotated()`; an exhaustive `ProductSearch` finishes with 0 solutions and `RefutationChecker` accepts
    the refutation (SC-R03G2401-007); commit with `certifiedImpossible` reports `impossible`; the variant with the
    13-cell target `0.-2 1.-2 2.-2 -1.-1 2.-1 -2.0 0.0 2.0 -2.1 1.1 -2.2 -1.2 0.2` and start `100000`
    (`missing:1.-2`) has 30 solving rules;
  - counterexample 2 (`r03-g24-cx-reach`): all 729 rules `missing:0.-3`; 0 solutions by `ProductSearch`; the variant
    with the 9-cell target `0.-2 2.-2 -2.0 0.0 1.0 0.1 1.1 -2.2 -1.3` and start `100220` has the 9 solving rules
    `122100` … `122122` (dials `k5` and `k6` free of effect);
  - counterexample 3 (`r03-g24-cx-twins`): 476 missing and 253 excess; `-1.0` and `0.-1` are ice together or not at
    all under all 729 rules; 0 solutions by `ProductSearch`; the variant with the 15-cell target `0.-3 1.-3 -1.-2 1.-2
    -1.-1 0.-1 2.-1 -1.0 0.0 1.1 2.1 -2.2 1.2 -1.3 0.3` (both twins) and start `100220` has exactly one solving rule
    `120211`;
  - each count equal to the independent evaluation of `SnowflakeFoundryTestFixtures.swift`. — Verified 2026-12-23: host-core (first build: only the 28 RECORD pins failed, all 22 predicted hashes and explored 473 equal to research S7, search work equal to the model) and host-core-2 exit=0, 71 tests in 5 suites

## Phase 7: Platforms, CI and close

- [X] T-R03G2401-012 Record the pinned fingerprints, readout hashes, judgement digests and replay chain after two
  agreeing host runs, each equal to the Python prediction. Then, once `DevToolsSecurity -status` reports Developer
  mode enabled, run the simulator checks, iOS 27.2 first, then iOS 26.5: `--name core-27` and `--name core-26`:
  `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2|sim-26.5 --action test --only-testing SnowflakeFoundryCoreTests`. — Verified 2026-12-24: pins agree in two host runs (host-core-2 exit 0, no RECORD left); simulator checks core-26, core-27 exit 0 after the owner enabled Developer Tools
- [X] T-R03G2401-013 (lead) Add `SnowflakeFoundry` to round-three group c (the filter in ci.yml ending in
  `|MoireObservatory|AuroraGeode`) of the "ExperiencesRound03 host tests" matrix with a comment line (research S8)
  and run the covering command locally: `--name ci-mirror -- swift test --package-path Packages/ExperiencesRound03
  --filter` with that filter plus `|SnowflakeFoundry` (split by suite if it would pass 540 s). — Verified 2026-12-23: SnowflakeFoundry added to group c with a comment line; R03-G24-01.ci-mirror exit=0 (the whole group c filter, SnowflakeFoundry 71 tests)
- [X] T-R03G2401-014 (lead) Documented-API check: `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/SnowflakeFoundry`. — Verified 2026-12-23: R03-G24-01.documented-api exit=0
- [X] T-R03G2401-015 Docs: update `docs/automatedtesting.md` (the new target and its commands) and the README (the
  R03-G24 row). Then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-23: automatedtesting.md entry and README R03-G24 row added; R03-G24-01.docs exit=0
- [X] T-R03G2401-016 Run the script tests on their own in three parts (`--name script-tests-a`, `-b`, `-c` --
  `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`, `'__main__.[M-Z]*'`, `'tool_tests_*'`). — Verified 2026-12-23: R03-G24-01.script-tests-a, -b, -c exit=0
- [X] T-R03G2401-017 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record the gate (or block it on the owner step while
  T-012's simulator runs wait). — Verified 2026-12-24: converge round 1 appended T-018/T-019 (reruns on the HexCell-rewired tree, plan amendment), both done; round 2 appended nothing; core-27/core-26 71 tests each; catalog-held exit 0 last

## Dependencies and parallel work

- T-001 first; T-002 (fixtures) blocks every game test file.
- Agents A–D draft in parallel, one writer per file: A (T-002, T-003, T-004, T-006), B (T-007, T-008, T-010), C
  (T-005), D (T-009, T-011). Tests come before the code they prove; B … D code against the contract and A's fixture
  signatures, so all four draft at once in the scratchpad; the lead installs them and runs `host-core`.
- T-012 … T-016 follow the first green host run; T-017 closes.
- Story order and MVP: User Story 1 (T-002 … T-004), then US3 (T-005, T-006), US2/US4 (T-007, T-008) and US5
  (T-009 … T-011); each story's tests are written before its source file.

## Analyze amendments (2026-12-23)

- A1 (LOW): traceability by id: FR-001 … 003 → T-002 … T-004; FR-004 … 007 → T-005, T-006; FR-008, 009 → T-007,
  T-008; FR-010 → T-009, T-010; FR-011 → T-007; FR-012 → T-004, T-006, T-014; SC-001, 002 → T-003; SC-003, 005 →
  T-007; SC-004 → T-005; SC-006 → T-009; SC-007 → T-011; SC-008 → T-005, T-012.
- A2 (LOW): the twins coupling of T-011 is a property of the final ice (the model checks the final ice of all 729
  rules).
- A3 (LOW): `cx-symmetry`'s start `100000` reads `excess:0.-2`, one of its 117 excess rules; the 612 others read
  `missing:1.0` (model re-run 2026-12-23).
- Signatures checked against committed code: `PuzzleUniqueness.goal` (exactly one solved state within maxLength) and
  `.solution` (the only shortest solution), `FairnessBudget(minLength:maxLength:maxBranching: 64, nodeBudget:)`
  (maxLength ≤ 4,096), `ReachableDigest.sha256(from:limit:line:successors:)` (nil only past the limit; every level
  has at most 729 rules), `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)`,
  `RefutationChecker.verify(_:violates:solves:)`, `HalfSpace.isStrictlyInside`.
- Every literal typed in this file was printed by the Python model on 2026-12-23.
- Game identity: one mechanic (count-only six-fold growth in a convex hexagonal mould judged against a target form);
  the shader signature belongs to R03-G24-05.
- Stale assumptions to verify before execution: the owner's Developer Tools step still open (`DevToolsSecurity
  -status`); the ci.yml group c filter still ending `|AuroraGeode`; the `SnowflakeFoundry` names still unused.

## Phase 8: Convergence

- [X] T-R03G2401-018 Rerun `swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCoreTests`
  and `check_documented_api.py --sources Packages/ExperiencesRound03/SnowflakeFoundry` on the current tree (after
  R03-G25-01's HexCell rewiring, a59f998c5 and 42c42e4b7); require 71 passing tests with unchanged pins, per
  SC-R03G2401-008 and FR-R03G2401-012 (partial) — Verified 2026-12-24: host-core-r3 exit 0 (71 tests in 5 suites, pins unchanged) and documented-api-r2 exit 0 on the current tree
- [X] T-R03G2401-019 Add a dated amendment note to plan.md recording that R03-G25-01 later lifted the hexagonal
  ring into VisualCoreMath `HexCell` and that the kernel now uses it instead of `RingTurns`, per plan: VisualCore
  decision (contradicts) — Verified 2026-12-24: dated amendment note added to plan.md (HexCell lift, kernel rewiring, reruns)
