# Tasks: R03-G22-01 — Moire Observatory: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/moire-observatory-core.md](contracts/moire-observatory-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G22-01 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove. Nothing is installed in the working tree while an evidence
  chain runs; agents draft in the scratchpad.
- **Ownership (one writer per file, plan §Parallel work and ownership):**
  - Agent A: the Level and Sky files, `MoireObservatoryTestFixtures.swift` and `MoireObservatoryLevelTests.swift`.
  - Agent B: the Play and Puzzle files and `MoireObservatoryPlayTests.swift`.
  - Agent C: `MoireObservatorySkyTests.swift`.
  - Agent D: `MoireObservatoryPuzzleTests.swift` and `MoireObservatoryCounterexampleTests.swift`.
  - The lead: Package.swift, ci.yml, the README, the documents, installation, every run, every pin, every tick and
    every commit. Agents B, C and D code against the contract and agent A's fixture signatures.
- **Fixtures:** the ten fixed levels of data-model.md §Fixed levels written in Swift in
  `MoireObservatoryTestFixtures.swift`; no random source (the catalogue's seed is first used by the level compiler of
  R03-G22-02); pseudo-random sets come from a linear congruential sequence written in the test, seed 1. Pins stay
  "RECORD" until two host runs agree; each pin is first predicted by the Python model of research S7, and the pin
  check records an Issue while a pin is "RECORD", so a placeholder can never pass. Fixture functions throw the typed
  `MoireObservatoryError` and tests call them with `try`; `checkPin(_ label:, _ actual:, _ pinned:)` names the pin it
  checks. Every fixture bound below was checked against data-model.md and the model's runs before it was written
  (each of the ten levels passes the model's validation: sky 2 … 12, 2 … 4 layers, period 2 … 6, rotation 0 … 7,
  offset below the period, a free layer, 1 … 8 targets and 0 … 8 forbidden points row-major, distinct, disjoint and
  inside the sky, allowance 0 … 8, budget 1 … 40, start not solved).
- **Lessons of R03-G10-01 … R03-G21-01 carried up front:**
  - `ProductSearch.run` asks `violated` at the root and counts a full prefix with no violation as a solution, so the
    constraint form must report a failing full assignment as constraint 0, 1 or 2 and be nil only when it solves.
  - Residues come only from `RingTurns.wrapped(_:count:)`; no local modulo in the kernel (the tests' independent
    evaluation writes its own on purpose, with a literal normal table).
  - `applied` refuses exactly what play refuses on the setting (unknown layer, value outside its dial, locked layer,
    unchanged value), so the puzzle's moves and play agree.
  - `PuzzleValidator` saturates its path and solved-state counts at 2, and its explored count is the states within
    maxLength: tests count shortest sequences and solving settings themselves and read explored from the first run.
  - `ProductSearch` work counts are read from the first host run, never predicted.
  - Long `describe` and `#expect` expressions are split into small typed constants (type-check timeouts).
  - Colour-word checks compare whole words ("anchored" contains "red").
  - Malformed settings never trap: the sky's functions are tested on short, long and out-of-range settings.
  - Every literal a test compares with (lit lists, star lists, judgement texts, counts) is printed by the model in
    `.autonomy/private/lead-scripts/g2201/`, never typed from memory (R03-G21-01's wrong BFS-order literal).
  - Every doc bound is checked against the widest fixed level (R03-G21-01's moves bound): moves at most 4 · (7 + 5) =
    48 (`r03-g22-wide` has 38 at its start).
  - Every new public name is grepped against all round-three cores before drafting (R03-G21-01's A3); the `Moire`
    names of the contract were checked on 2026-12-23.
  - Simulator package tests need Developer Tools access on this Mac; while the owner step of 2026-12-22
    (docs/release/owner-devtools-blocked-2026-12-22.md) is open they are held: check `DevToolsSecurity -status` first
    and never start a run that can only time out.
  - The first host run may fail only on "RECORD" pins; the printed values are compared with the Python predictions
    before any pin is written.
- **No device or owner tasks** in this feature ([device] and [owner] items: none).

## Phase 1: Setup

- [X] T-R03G2201-001 Baseline: confirm with `git log` that `Packages/VisualCore` is unchanged since the last VisualCore
  host-full run (`R03-G19-01.baseline-host`, exit 0) and that this feature changes nothing there; no baseline rerun
  and no reference regression (plan §Summary). — Verified 2026-12-23: git log shows Packages/VisualCore last changed at 12e3f4652 (R03-G19-01, covered by R03-G19-01.baseline-host exit 0); git status shows no change there
- [X] T-R03G2201-002 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `MoireObservatoryCore`, the target `MoireObservatoryCore` (path `MoireObservatory/Core`, depending on VisualCoreMath
  and VisualCoreSimulation) and the test target `MoireObservatoryCoreTests` (path `MoireObservatory/CoreTests`), with
  an "R03-G22-01" comment. Proven by `host-core`. — Verified 2026-12-23: Package.swift adds MoireObservatoryCore and MoireObservatoryCoreTests; host-core-r3 exit 0 builds them

## Phase 2: Foundational — fixtures (blocks every story)

- [X] T-R03G2201-003 [P] Write
  `Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryTestFixtures.swift` (agent A): the ten fixed
  levels of data-model.md §Fixed levels exactly (`enum MoireObservatoryFixtures`, each
  `static func <name>() throws(MoireObservatoryError) -> MoireObservatoryLevel`; the three `cx` levels with
  `certifiedImpossible: true`; `r03-g22-quad` with layers 0 and 2 locked, `r03-g22-locked` with 0 and 1, `wide` with
  none); the linear congruential sequence (seed 1); an independent plain evaluation (a literal table of the 8 normals,
  `((v % p) + p) % p` written in the test, not `RingTurns` or the kernel) of lit points, stars, strays and the
  judgement; an enumeration of every setting written in the test; and `checkPin(_:_:_:)` that records an Issue while
  a pin is "RECORD". — Verified 2026-12-23: MoireObservatoryTestFixtures.swift (agent A) installed; the ten levels' fingerprints equal research S7 (host-core, host-core-r2, host-core-r3 exit 0)

## Phase 3: User Story 1 — an exact, versioned sky (P1) 🎯

- [X] T-R03G2201-004 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryLevelTests.swift` (agent A):
  - the 10 fixed levels round-trip byte for byte (`CanonicalJSON`) and decode only canonical bytes (`encoding`
    otherwise); their fingerprints equal pinned constants ("RECORD" until two host runs agree; predicted in research
    S7);
  - at least one refusal per `r3-g22.*` code of data-model.md (13 codes plus `encoding`): version 2 (`version`); an id
    that is not a slug or longer than 32 (`id`); width 1 and 13, height 1 and 13 (`sky`); 1 and 5 layers, unequal
    list lengths (`layers`); period 1 and 7 (`periods`); rotation −1 and 8 (`rotations`); an offset equal to its
    period, −1 (`offsets`); locked unsorted, repeated, out of range, every layer locked (`locked`); no target, 9
    targets, a target outside the sky, unsorted, repeated, unequal x and y lengths (`targets`); 9 forbidden points,
    one outside the sky, unsorted, repeated, one equal to a target (`forbidden`); allowance −1 and 9 (`allowance`);
    budget 0 and 41 (`budget`); the fixture with its solving dials `2/1,0/1,2/1` as start (`startSolved`);
  - the validation order of data-model.md (a level with two faults reports the earlier);
  - `layerCount`, `freeLayers` ([1, 2] for the fixture, [1, 3] for `r03-g22-quad`, [0, 1, 2, 3] for `wide`),
    `targets`, `forbidden` and `startSetting` (line `2/1,7/0,5/3` for the fixture). — Verified 2026-12-23: MoireObservatoryLevelTests green in host-core-r3 (exit 0, 69 tests)
- [X] T-R03G2201-005 [US1] Write `Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryLevel.swift`
  (agent A) following the contract and the data model ("width, height each 2 … 12; periods 2 … 4 entries, rotations
  and offsets of the same length; each period 2 … 6; each rotation 0 … 7; each offset 0 … period − 1; locked sorted,
  distinct, every layer 0 ..< n, at most n − 1 entries; targetX, targetY equal lengths, 1 … 8 points inside the sky,
  row-major sorted, distinct; forbiddenX, forbiddenY 0 … 8 points, the target rules, none a target; allowance 0 … 8;
  budget 1 … 40; the stored setting not solved"), validating in that order, encoding with `CanonicalJSON`, the id
  with `CurriculumText.isSlug(id, maxLength: 32)`, `MoireObservatoryError` conforming to `ReasonCodedError`
  (exposing `reasonCode`), the fingerprint as `StableHash.sha256Hex(Array(canonicalData()))`, and `MoirePoint`,
  `MoireSetting` with their texts. Evidence: `--name host-core -- swift test --package-path
  Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests`. — Verified 2026-12-23: MoireObservatoryLevel.swift; host-core-r3 exit 0; documented-api exit 0

## Phase 4: User Story 3 — exact win predicate (P1)

- [X] T-R03G2201-006 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatorySkyTests.swift` (agent C):
  - **Ids:** `layerID` / `layer(id:)` round-trip every layer of 3 levels; `l0` … `l2` accepted on the fixture; `l3`,
    `l01`, `l-1`, `l+1`, `L1`, `l`, `x` refused.
  - **Normal ring:** `normals` equals the literal table (1,0) (2,1) (1,1) (1,2) (0,1) (−1,2) (−1,1) (−2,1); every
    entry is primitive.
  - **Lit points and stars:** on every setting of the fixture, the three counterexamples, `r03-g22-tight` and
    `r03-g22-locked`, and on 200 settings of `r03-g22-wide` from the linear congruential sequence (seed 1), every
    layer's lit list, the stars, the strays and the judgement equal the independent evaluation; the fixture's start
    stars are (3,0), (7,2), (3,6); a negative-normal layer (rotation 5, 6 or 7) lights exactly the points the
    hand-written non-negative modulo gives.
  - **Judgements:** at least 8 fixed settings, each equal to the independent evaluation and to the model's text:
    `solved:2` (the fixture's `2/1,0/1,2/1`, stars 2.1, 5.2, 2.5, 5.6, strays 2.1, 5.6); `missing:5.2` (the fixture's
    start); `forbidden:6.5` (the fixture's `2/1,4/1,2/1`); `strays:3` (the fixture's `2/1,1/0,2/1`); `missing:2.2`
    (`cx-parity`'s start); `forbidden:0.1` (`cx-forbidden`'s start); `strays:1` (`cx-strays`'s start);
    `r03-g22-tight`'s `1/0,2/3` `solved:0`, `1/0,4/0` `forbidden:0.0`, `1/0,1/2` `strays:2`; `impossible` on a
    certified level while `physicalJudge` evaluates the sky.
  - **Constraint form:** `domainSizes` is [8, 3, 8, 4] for the fixture, [8, 2] for each counterexample, [8, 5] for
    `r03-g22-locked` and [8, 2, 8, 3, 8, 4, 8, 5] for `wide`; for every full assignment of the fixture, the
    counterexamples, `r03-g22-tight` and `r03-g22-locked` `firstViolation` is nil exactly when the setting solves and
    equals 0, 1, 2 for `missing`, `forbidden`, `strays`; on every prefix it equals a brute-force check written in the
    test; no prefix of a solution is refuted; `violates(_:prefix:constraint:)` is true for every violated constraint;
    `setting(values:)` refuses out-of-domain values.
  - **Moves:** `moves` at the fixture's start is the 19 edits l1 rotation 0 … 6, l1 offset 1, 2, l2 rotation 0 … 4,
    6, 7, l2 offset 0, 1, 2 in that order; on `r03-g22-locked` it holds only layer 2 (11 edits); on `wide` 38;
    `applied` is nil for layer 3, layer −1, rotation 8, offset 3 on period 3, a locked layer and the current value;
    a rotation edit keeps the offset.
  - **Malformed settings:** `lit`, `stars`, `readout`, `judge`, `readoutHash` and `describe` do not trap on settings
    of length 0, 1 or 5 or with values −1 or 9; a rotation outside 0 … 7 lights nothing.
  - **Hashes:** `readoutHash` of the fixture's start and `2/1,0/1,2/1` and `judgementDigest` of every fixed level but
    `r03-g22-wide` are pinned by the "RECORD" rule; `judgementDigest` of `wide` (491,520 settings) is nil.
  - **Texts:** `describe(layer:)` and `describe(point:)` name periods, rotations with normals, offsets, lock state,
    targets, stars and strays with numbers, never a colour word alone (whole-word comparison); "" for an index
    outside. — Verified 2026-12-23: MoireObservatorySkyTests green in host-core-r3 (exit 0); tight 1/0,1/2 corrected to strays:2 from the model before the build
- [X] T-R03G2201-007 [US3] Write `Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatorySky.swift`
  (agent A) using `RingTurns.wrapped`, `ReachableDigest` and `StableHash`, with the constraint form of the contract.
  Evidence: `--name host-core-r2`. — Verified 2026-12-23: MoireObservatorySky.swift; readout hashes and nine digests equal research S7 (host-core, host-core-r2); host-core-r3 exit 0

## Phase 5: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G2201-008 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryPlayTests.swift` (agent B):
  - **Fixed script** of at least 40 actions on the fixture and `r03-g22-locked`: exact settings and rejections; every
    rejection leaves the fingerprint unchanged and carries its reason and the cue of spec §Replay, invalid actions, in
    the spec's check order. Rejections covered: `unknownLayer` (`l3`, `l01`, `x`), `valueOutOfRange` (rotation 8 and
    −1, offset 3 on `l1`), `lockedLayer` (`l0`; `l1` on `r03-g22-locked`), `unchanged`, `budgetExhausted`,
    `levelEnded` (set, undo and commit after `solved` and after `impossible`), `staleTick`, `nothingToUndo`,
    `nothingToRedo`. The SHA-256 of the script's fingerprints, each followed by LF, is pinned ("RECORD" rule;
    FR-R03G2201-011 replay).
  - **Acceptance scenarios** US2 and US4 exactly as written (`l1` rotation 0 gives one edit and `missing:5.2`; the
    refusals of US2 scenario 2; budget 6 spent refuses edits while undo works; two edits undone twice restore the
    start fingerprint).
  - **Commit outcomes:** solved after the 4-edit witness (`l1` rotation 0, `l1` offset 1, `l2` rotation 2, `l2`
    offset 1); a failed commit that leaves play open with setting, edits and history unchanged; a commit with the
    budget spent; a repeated commit with the same judgement; `impossible` on a `certifiedImpossible` level; an edit
    costs 1, the other actions none.
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints, including an undone restart, a restart
    at the start, and redo cleared by a new action and by a restart; the same accepted actions on different ticks give
    the same fingerprints. — Verified 2026-12-23: MoireObservatoryPlayTests green in host-core-r3 (exit 0); play chain pinned after two agreeing runs
- [X] T-R03G2201-009 [US2] [US4] Write `Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryPlay.swift`
  (agent B) following the contract's action rules and the check order of spec §Replay, invalid actions; undo and
  redo through `SnapshotHistory`; the fingerprint through `CanonicalJSON.fingerprint`, excluding the last tick.
  Evidence: `--name host-core-r3`. — Verified 2026-12-23: MoireObservatoryPlay.swift; host-core-r3 exit 0; documented-api exit 0

## Phase 6: User Story 5 — puzzle contract (P2)

- [X] T-R03G2201-010 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryPuzzleTests.swift` (agent D):
  - moves in fixed order: `MoireObservatorySky.moves(level, setting)`;
  - `apply` returns nil exactly where play refuses the edit;
  - `isSolved` equals "`physicalJudge` is solved" on every setting of the fixture;
  - `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal`, `FairnessBudget(maxLength: 4)` and the
    4-edit witness gives `valid`, shortest 4 and one solved state on `r03-g22-fx-small` (SC-R03G2201-006); with
    maxLength 6 it is `valid` too; explored is read from the first run and compared with the model's 768 settings
    within 4 edits (research S5; a difference is traced, not pinned blindly); the reported path count is 2
    (saturated) and the test counts the 24 shortest sequences itself. — Verified 2026-12-23: MoireObservatoryPuzzleTests green in host-core-r3 (exit 0); explored 768 at maxLength 4 and 6, as predicted
- [X] T-R03G2201-011 [US5] Write `Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryPuzzle.swift`
  (agent B) with rulesID `r03-g22-moire-observatory`, State `MoireSetting` and Move `MoireDialEdit`. Evidence:
  `--name host-core-r4`. — Verified 2026-12-23: MoireObservatoryPuzzle.swift; host-core-r3 exit 0
- [X] T-R03G2201-012 [P] [US3] [US5] Write
  `Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryCounterexampleTests.swift` (agent D):
  - `r03-g22-fx-small`: the start is `missing:5.2` with 19 moves; 768 reachable settings, the farthest 4 edits away,
    20 / 145 / 474 within 1 / 2 / 3 edits; 760 missing, 1 forbidden, 6 strays and exactly one solving setting
    (`2/1,0/1,2/1`, `solved:2`) by 24 shortest sequences; a `ProductSearch` with the constraint form finds that one
    solution (work counts read from the first run); without the forbidden point (a variant written in the test) 2
    settings solve; with allowance 8 on a copy, 7 solve and the nearest is 3 edits away;
  - counterexample 1 (`r03-g22-cx-parity`): all 16 settings `missing:2.2`; an exhaustive `ProductSearch` finishes
    with 0 solutions and `RefutationChecker` accepts the refutation (SC-R03G2201-007); commit with
    `certifiedImpossible` reports `impossible`; with the target at (1, 2) and allowance 8, 8 settings solve;
  - counterexample 2 (`r03-g22-cx-forbidden`): 8 settings `forbidden:0.1` and 8 `missing:2.3`; with the forbidden
    point removed and allowance 8, 8 solve; with strays judged before forbidden (a variant rule written in the test)
    the 8 forbidden ones read `strays`;
  - counterexample 3 (`r03-g22-cx-strays`): 8 settings `strays` and 8 `missing:3.1`; every setting that lights (3, 1)
    lights (1, 1); with allowance 1, 6 solve. — Verified 2026-12-23: MoireObservatoryCounterexampleTests green in host-core-r3 (exit 0); its violates check now reads every failing constraint (contract), fixed after host-core

## Phase 7: Platforms, CI and close

- [X] T-R03G2201-013 Record the pinned fingerprints, readout hashes, judgement digests and replay chain after two
  agreeing host runs, each equal to the Python prediction. Then, once `DevToolsSecurity -status` reports Developer
  mode enabled, run the simulator checks, iOS 27.2 first, then iOS 26.5: `--name core-27` and `--name core-26`:
  `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2|sim-26.5 --action test --only-testing MoireObservatoryCoreTests`. — Verified 2026-12-24: pins agree in two host runs (host-core-r3, host-core-r4 exit 0, no RECORD left); simulator checks core-26, core-27 exit 0 after the owner enabled Developer Tools
- [X] T-R03G2201-014 (lead) Add `MoireObservatory` to round-three group c (the filter in ci.yml ending in
  `|TimeLockLabyrinth|PhaseGarden`) of the "ExperiencesRound03 host tests" matrix (research S8) and run the covering
  command locally: `--name ci-mirror -- swift test --package-path Packages/ExperiencesRound03 --filter` with that
  filter plus `|MoireObservatory` (split by suite if it would pass 540 s). — Verified 2026-12-23: ci.yml group c ends |PhaseGarden|MoireObservatory; ci-mirror exit 0
- [X] T-R03G2201-015 (lead) Documented-API check: `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/MoireObservatory`; and `--name api -- python3 scripts/check_public_api.py`
  (unchanged baseline). — Verified 2026-12-23: documented-api exit 0; api exit 0 (baseline unchanged)
- [X] T-R03G2201-016 Docs: update `docs/automatedtesting.md` (the new target and its command) and the README (the
  R03-G22 row, the package row). Then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-23: README R03-G22 row and docs/automatedtesting.md entry; docs exit 0
- [X] T-R03G2201-017 Run the script tests on their own in three parts (`--name script-tests-a`, `-b`, `-c` --
  `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`, `'__main__.[M-Z]*'`, `'tool_tests_*'`). — Verified 2026-12-23: script-tests-a, -b and -c exit 0, run on their own
- [X] T-R03G2201-018 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record the gate (or block it on the owner step while
  T-013's simulator checks wait). — Verified 2026-12-24: converge audit traced every FR/SC and acceptance scenario to source and to tests that passed in core-27 and core-26 (69 tests each); nothing appended; catalog-held exit 0 last

## Dependencies and parallel work

- T-001 and T-002 first; T-003 (fixtures) blocks every test file.
- Agents A–D draft in parallel, one writer per file: A (T-003, T-004, T-005, T-007), B (T-008, T-009, T-011),
  C (T-006), D (T-010, T-012). Tests come before the code they prove; the lead installs all drafts together and runs
  `host-core`.
- T-013 … T-017 follow the first green host run; T-018 closes.
- MVP: User Story 1 (T-003 … T-005), then US3, US2/US4 and US5.

## Analyze amendments (2026-12-23)

- A1 (LOW): `MoireObservatorySky.normals` is an array of tuples, which is not `Equatable`; the contract now says the
  tests compare it pair by pair (T-006).
- A2 (LOW): the contract's `applied` now states that a rotation edit keeps the offset (clarification 4; T-006 asserts
  it).
- Signatures checked against committed code: `RingTurns.wrapped(_:count:)`, `CurriculumText.isSlug(_:maxLength:)`,
  `PuzzleValidator.certify(_:rules:)`, `ProductSearch.run(domainSizes:budget:keepLimit:…)`,
  `RefutationChecker.verify`, `ReachableDigest.sha256(from:limit:line:…)` (nil only above `limit`),
  `StableHash.sha256Hex`, `SnapshotHistory`, `CanonicalJSON.fingerprint`, `ReasonCodedError`;
  `FairnessBudget(maxBranching: 64)` holds (fixture branching 19, at most 48).
- Game identity: one mechanic (moiré nodes of integer line gratings) and, from R03-G22-05, one shader signature
  (grating fringes through lit lattice points); no other core lights points by a linear congruence (research S1).
- Stale assumptions to verify before execution: the owner's Developer Tools step still open (`DevToolsSecurity
  -status` reported "disabled" on 2026-12-23); the ci.yml group c filter still ending `|PhaseGarden`; the `Moire`
  names still unused (checked by grep on 2026-12-23: none is used).

## Phase 8: Convergence

- [X] T-R03G2201-019 In `MoireObservatoryCounterexampleTests.swift`, build the three counterexample variants through
  `MoireObservatoryFixtures.variant(_:targets:forbidden:allowance:start:)` with a start that does not solve (the first
  non-solving setting by the model), and count the kernel's `physicalJudge` solves over every setting: cx-parity with
  target (1, 2) and allowance 8 → 8, cx-forbidden without its forbidden point and allowance 8 → 8, cx-strays with
  allowance 1 → 6; the same counts as the rule written in the test; `--name host-core-r4` per SC-R03G2201 counterexamples
  (partial) — Verified 2026-12-23: the three variants built with non-solving starts 2/1,0/0, 2/1,0/1, 6/0,0/0 (from the model) give kernel tallies 8, 8, 6 solving; host-core-r4 exit 0, 69 tests
