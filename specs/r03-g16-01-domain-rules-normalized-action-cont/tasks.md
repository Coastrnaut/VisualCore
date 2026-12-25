# Tasks: R03-G16-01 — Color Vaults: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/color-vaults-core.md](contracts/color-vaults-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G16-01 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove. Nothing is installed in the working tree while an evidence
  chain runs; agents draft in a scratchpad copy.
- **Ownership (one writer per file, plan §Parallel work and ownership):**
  - Agent A: `HueStep+Arc.swift`, `DriveTree+Adjacency.swift`, `HueStepArcTests.swift` and
    `DriveTreeAdjacencyTests.swift`.
  - Agent B: the Level and Field files, `ColorVaultsTestFixtures.swift` and the level and field tests.
  - Agent C: the Play and Puzzle files and their tests, against the contract.
  - Agent D: `ColorVaultsCounterexampleTests.swift` (fixture, counterexamples, search, digests).
  - The lead: Package.swift, ci.yml, the API baseline, the READMEs, the documents, installation, every run, every
    pin, every tick and every commit.
- **Fixtures:** fixed levels written in Swift in `ColorVaultsTestFixtures.swift`; no random source (the catalogue's
  seeds are first used by the level compiler of R03-G16-03; the pseudo-random sets below come from a linear
  congruential sequence written in the test, seed 1). Pins stay "RECORD" until two host runs agree, each pin is first
  predicted by the Python model of research S7, and the pin check records an Issue while a pin is "RECORD", so a
  placeholder can never pass. Fixture functions throw the typed `ColorVaultsError` and tests call them with `try`;
  `checkPin(_ label:, _ actual:, _ pinned:)` names the pin it checks. Every fixture bound a task states is checked
  against data-model.md before it is written (R03-G15-01 convergence F1: a "1 × 1" claim no valid level could meet).
- **Lessons of R03-G10-01 … R03-G15-01 carried up front:**
  - `ProductSearch.run` asks `violated` at the root and counts a full prefix with no violation as a solution, so the
    constraint form must judge the chambers decided at the root (behind pinned gates only) and report a failing full
    setting as constraint 0, 1 or 2, nil only when it solves.
  - Hues come only from `HueStep.adding`, light only from `HueStep.isOnArc`, walls only from
    `DriveTree.adjacentPairs`, shift steps from `RingTurns.stepped`; no local modulo 12, arc test or sibling loop in
    the kernel (the tests' independent evaluation writes its own on purpose).
  - `turned` refuses exactly what play refuses on the setting (unknown or pinned gate, a direction other than ±1), so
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
    before any pin is written.
- **No device or owner tasks** in this feature ([device] and [owner] items: none).

## Phase 1: Setup

- [X] T-R03G1601-001 Baseline: record the last VisualCore host-full run (`R03-G15-01.baseline-host`, exit 0, started
  01:08:40 UTC on 2026-12-23) against the last change of `Packages/VisualCore` with `git log` (362ffcbe7, 00:53:00 UTC,
  before that run); no baseline rerun on an unchanged source tree. — Verified 2026-12-23: Packages/VisualCore last changed at 362ffcbe7 (00:53:00 UTC) before R03-G15-01.baseline-host exit 0 (started 01:08:40 UTC) ran on its unchanged sources; no baseline rerun
- [X] T-R03G1601-002 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `ColorVaultsCore`, the target `ColorVaultsCore` (path `ColorVaults/Core`, depending on VisualCoreMath and
  VisualCoreSimulation) and the test target `ColorVaultsCoreTests` (path `ColorVaults/CoreTests`), with an
  "R03-G16-01" comment. Proven by `host-core`. — Verified 2026-12-23: R03-G16-01.host-core exit 0 (68 tests in 5 suites; first runs host-core-r0 and host-core-r0b printed the same 14 pin values, 13 equal to the Python predictions)

## Phase 2: Foundational — the shared arc test and wall pairs (blocks every story)

- [X] T-R03G1601-003 [P] Write tests first in `Packages/VisualCore/Tests/VisualCoreMathTests/HueStepArcTests.swift`
  (agent A, Swift Testing): `HueStep.isOnArc(from:width:)` equals ((h − a) mod 12 + 12) mod 12 < w computed in the
  test for every hue h, start a and width w in −1 … 13 (2,160 cases), false for every width ≤ 0 and true for every
  width ≥ 12; the fixture's filters at the solution (chamber 5: hue 1 on arc 1 … 2 → true; chamber 6: hue 3 off arc
  4 … 7 → false; chamber 4: hue 10 off arc 5 … 6 → false); `Int.min` and `Int.max` widths give false and true. — Verified 2026-12-23: R03-G16-01.host-math exit 0 (8 tests in 2 suites: HueStepArcTests, DriveTreeAdjacencyTests)
- [X] T-R03G1601-004 [P] Write tests first in
  `Packages/VisualCore/Tests/VisualCoreMathTests/DriveTreeAdjacencyTests.swift` (agent A): `adjacentPairs()` equals a
  plain enumeration in the test (every parent–child pair, every pair with the same non-nil parent, lower first, sorted)
  for the fixture's tree (parents nil, 0, 0, 1, 3, 3, 3 → (0,1) (0,2) (1,2) (1,3) (3,4) (3,5) (3,6) (4,5) (4,6) (5,6)),
  a single node (none), a chain of 4 (3 pairs), a 12-node tree with children 3, 3, 3, 2 (21 pairs), a forest of two
  roots (no root pair) and 100 random forests of 1 … 20 nodes from the linear congruential sequence (seed 1); signs
  do not change the pairs. — Verified 2026-12-23: R03-G16-01.host-math exit 0 (8 tests in 2 suites: HueStepArcTests, DriveTreeAdjacencyTests)
- [X] T-R03G1601-005 Write `Packages/VisualCore/Sources/VisualCoreMath/HueStep+Arc.swift` and
  `DriveTree+Adjacency.swift` (agent A) following the contract, every declaration with `///` docs giving range, cost
  and determinism; integers only; no import beyond the module. Check first that the names `isOnArc` and
  `adjacentPairs` are unused in VisualCore. Evidence: `--name host-math -- swift test --package-path
  Packages/VisualCore --filter 'HueStepArcTests|DriveTreeAdjacencyTests'`. — Verified 2026-12-23: R03-G16-01.host-math exit 0 (8 tests in 2 suites: HueStepArcTests, DriveTreeAdjacencyTests)
- [X] T-R03G1601-006 (lead) Update the API baseline (`python3 scripts/check_public_api.py --update`, then `--name api
  -- python3 scripts/check_public_api.py`; the diff names only `isOnArc` and `adjacentPairs`) and add their rows and a
  paragraph to `Packages/VisualCore/README.md`. — Verified 2026-12-23: baseline +2 lines (isOnArc, adjacentPairs) only; R03-G16-01.api exit 0; VisualCore README row and paragraph added

## Phase 3: User Story 1 — an exact, versioned vault (P1) 🎯

- [X] T-R03G1601-007 [P] [US1] Write `Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsTestFixtures.swift`
  (agent B): 10 fixed levels (`enum VaultFixtures`, each `static func <name>() throws(ColorVaultsError) ->
  ColorVaultsLevel`; within data-model.md: 2 … 12 chambers, depth ≤ 3, ≤ 3 children, 1 … 4 turnable gates, at least
  one target, start not solved). Among them `r03-g16-fx-small` and the three counterexamples exactly as spec §Certified
  fixture and §Counterexamples write them, a 2-chamber level (one turnable gate, one target), a 12-chamber level (root
  with 3 children holding 3, 3 and 2: depth 2) and a level with 4 turnable gates (20,736 settings). Also the linear
  congruential sequence (seed 1), an independent plain-loop hue, arc, light, wall and judgement evaluation (its own
  modulo and sibling loop, not `HueStep`, `DriveTree` or `RingTurns`), every setting of a level, and
  `checkPin(_:_:_:)` that records an Issue while a pin is "RECORD". — Verified 2026-12-23: R03-G16-01.host-core exit 0 (68 tests in 5 suites; first runs host-core-r0 and host-core-r0b printed the same 14 pin values, 13 equal to the Python predictions)
- [X] T-R03G1601-008 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsLevelTests.swift` (agent B):
  - the 10 fixed levels round-trip byte for byte (`CanonicalJSON`) and decode only canonical bytes (`encoding`
    otherwise); their fingerprints equal pinned constants ("RECORD" until two host runs agree);
  - at least 12 refusals, one or more per `r3-g16.*` code of data-model.md: version 2 (`version`); an id that is not a
    slug or longer than 32 (`id`); 1 or 13 chambers, lists of unequal length (`chambers`); entry 0 not −1, a parent
    equal to or after its chamber, depth 4, four children (`nesting`); source −1 and 12 (`source`); shift 12, a
    non-zero shift on chamber 0 (`shift`); start 12, width 7, width −1, a filter on chamber 0 (`filter`); pinned
    unsorted, repeated, 0, n, every gate pinned, five turnable gates (`pinned`); target 13, −2, a target on chamber 0,
    no target (`targets`); budget 0 and 61 (`budget`); a start that already solves (`startSolved`);
  - the validation order of data-model.md (a level with two faults reports the earlier);
  - `turnableGates` ([2, 3, 4] for the fixture), `startSetting`, `settingCount` (1,728 for the fixture, 12 for each
    counterexample, 20,736 for the four-gate level), `tree` (fixture depths 0, 1, 1, 2, 3, 3, 3) and `target(of:)`. — Verified 2026-12-23: R03-G16-01.host-core exit 0 (68 tests in 5 suites; first runs host-core-r0 and host-core-r0b printed the same 14 pin values, 13 equal to the Python predictions)
- [X] T-R03G1601-009 [US1] Write `Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsLevel.swift` (agent B)
  following the contract and the data model ("2 … 12 entries each, all of one length; entry 0 is −1; entry k (k ≥ 1)
  is 0 … k − 1; depth at most 3; at most 3 children per chamber; source 0 … 11; shifts each 0 … 11, entry 0 is 0;
  starts 0 … 11, widths 0 … 6, both 0 for chamber 0; pinned sorted, distinct chambers 1 … n − 1, 1 … 4 gates not
  pinned; targets each −1, 0 … 11 or 12, entry 0 is −1, at least one not −1; budget 1 … 60; the start does not
  solve"), validating in that order, encoding with `CanonicalJSON`, the id with `CurriculumText.isSlug(id, maxLength:
  32)`, `ColorVaultsError` conforming to `ReasonCodedError` (exposing `reasonCode`), the fingerprint as
  `StableHash.sha256Hex(Array(canonicalData()))`, `tree` through `DriveTree(parents:signs:)` with every sign +1.
  Evidence: `--name host-core -- swift test --package-path Packages/ExperiencesRound03 --filter
  ColorVaultsCoreTests`. — Verified 2026-12-23: R03-G16-01.host-core exit 0 (68 tests in 5 suites; first runs host-core-r0 and host-core-r0b printed the same 14 pin values, 13 equal to the Python predictions)

## Phase 4: User Story 3 — exact win predicate (P1)

- [X] T-R03G1601-010 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsFieldTests.swift` (agent B):
  - **Gate ids:** `gateID` / `control(id:)` round-trip every gate of 3 levels; `g1` … `g6` accepted on the fixture;
    `g0`, `g7`, `g01`, `g-1`, `g+1`, `G2`, `g`, `h2` refused.
  - **Hues, light and readouts:** the fixture's start hues 9, 6, 2, 5, 1, 4, 6 with chamber 6 dark, and its solution
    hues 9, 6, 0, 2, 10, 1, 3 with chamber 5 dark; on every setting of 3 small levels and on 200 settings of the
    fixture from the linear congruential sequence (seed 1) the hues, light and walls equal the independent
    evaluation; the readout lists every chamber (parent, depth, hue, glyph equal to `hue.glyph`, lit, target, holds)
    and every gate (shift, filter, pinned), and the clashes.
  - **Nested turn:** after each of the 6 turns at the fixture's start and after 200 seeded turns, `hues` equals
    `DriveTree.turned(old hues, node: k, by: ±1, moduli: [12, …])` of the hues before (FR-R03G1601-004).
  - **Judgements:** at least 8 fixed vaults, each equal to the independent evaluation: solved (the fixture at gates 2,
    3, 4 = 3, 8, 8); the fixture's start `unmatched(astray: [2, 3, 4, 6], leaks: [5], clashes: [])`; a clash with the
    outer vault (counterexample 1 at shift 0: `unmatched(astray: [], leaks: [], clashes: [[0, 3]])`); a sibling clash
    (the fixture at gates 2, 3, 4 = 1, 1, 1: hues 9, 6, 10, 7, 8, 6, 8, all lit, `unmatched(astray: [2, 3, 4, 6],
    leaks: [5], clashes: [[4, 6]])`);
    a subtree darkened by an outer filter (counterexample 2 solved); a hue target on a dark chamber astray; two dark
    chambers of equal hue not clashing; `impossible` on a certified level while `physicalJudge` reports the field's
    judgement; `canonicalText` `unmatched:2,3,4,6:5:` and `unmatched:::0-3`.
  - **Constraint form:** for every prefix of every setting of the fixture and the three counterexamples,
    `firstViolation` equals a brute-force check of the decided chambers written in the test; on full prefixes it is nil
    exactly on solving settings; no prefix of a solving setting is refuted; `violates(_:prefix:constraint:)` is true
    for every violated constraint; `variables` are the turnable gates and `domainSize` 12; `setting(values:)` refuses
    12 and −1.
  - **Turns:** `turns` lists (k, +1), (k, −1) per turnable gate in chamber order (6 at the fixture's start); `turned`
    is nil for a pinned gate, chamber 0 and an outside control, and wraps 11 → 0 and 0 → 11.
  - **Hashes:** `readoutHash` of a fixed vault and `judgementDigest` of `r03-g16-fx-small` (1,728 settings) are
    pinned by the "RECORD" rule; the digest is nil above 4,096 settings (the four-gate level).
  - **Texts:** `describe(chamber:)` and `describe(gate:)` name hue numbers and glyph names, never a colour word alone. — Verified 2026-12-23: R03-G16-01.host-core exit 0 (68 tests in 5 suites; first runs host-core-r0 and host-core-r0b printed the same 14 pin values, 13 equal to the Python predictions)
- [X] T-R03G1601-011 [US3] Write `Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsField.swift` (agent B) using
  `HueStep.adding`, `HueStep.isOnArc`, `HueStep.glyph`, `HueStep.name`, `DriveTree.adjacentPairs`,
  `RingTurns.stepped`, `DialTurn`, `ReachableDigest` and `StableHash`. Evidence: `--name host-core-r2`. — Verified 2026-12-23: R03-G16-01.host-core exit 0 (68 tests in 5 suites; first runs host-core-r0 and host-core-r0b printed the same 14 pin values, 13 equal to the Python predictions)

## Phase 5: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G1601-012 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsPlayTests.swift` (agent C):
  - **Fixed script** of at least 40 actions on the fixture and a second level: exact states and rejections; every
    rejection leaves the fingerprint unchanged and carries its reason and the cue of spec §Replay, invalid actions, in
    the spec's check order. Rejections covered: `unknownGate` (`g0`, `g7`, `g02`, `x`), `badDirection` (0, 2, −2),
    `pinnedGate` (`g1`, `g5`, `g6` on the fixture), `budgetExhausted`, `levelEnded` (turn, undo and commit after
    `solved` and after `impossible`), `staleTick`, `nothingToUndo`, `nothingToRedo`. The SHA-256 of the script's
    fingerprints, each followed by LF, is pinned ("RECORD" rule; FR-R03G1601-011 replay).
  - **Acceptance scenarios** US2 and US4 exactly as written (gate 3 at shift 11 turned +1 gives 0 and moves chambers 3,
    4, 5 and 6 one hue step on with one move; −1 brings them back; pinned and unknown gates and bad directions
    refused; budget 10 spent refuses turns while undo works).
  - **Commit outcomes:** solved after the 5-step witness (`g2` −1 twice, `g3` −1 three times); a failed commit that
    leaves play open with setting, moves and history unchanged; a commit with the budget spent; a repeated commit with
    the same judgement; `impossible` on a `certifiedImpossible` level; a turn that causes a clash or darkens a target
    is accepted (judged at commit only); a turn of a dark chamber's gate is accepted and costs a move (clarification
    5); a turn costs 1 move, the other actions none.
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints, including an undone restart, a restart
    at the start, and redo cleared by a new turn and by a restart; the same accepted actions on different ticks give
    the same fingerprints. — Verified 2026-12-23: R03-G16-01.host-core exit 0 (68 tests in 5 suites; first runs host-core-r0 and host-core-r0b printed the same 14 pin values, 13 equal to the Python predictions)
- [X] T-R03G1601-013 [US2] [US4] Write `Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsPlay.swift` (agent C)
  following the contract's action rules and the check order of spec §Replay, invalid actions; undo and redo through
  `SnapshotHistory`; the state fingerprint through `CanonicalJSON.fingerprint`, excluding the last tick. Evidence:
  `--name host-core-r3`. — Verified 2026-12-23: R03-G16-01.host-core exit 0 (68 tests in 5 suites; first runs host-core-r0 and host-core-r0b printed the same 14 pin values, 13 equal to the Python predictions)

## Phase 6: User Story 5 — puzzle contract (P2)

- [X] T-R03G1601-014 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsPuzzleTests.swift` (agent C):
  - moves in fixed order: `turns(level, state)`;
  - `apply` returns nil exactly where play refuses the turn;
  - `isSolved` equals the judgement on every reachable state of the fixture;
  - `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal`, `FairnessBudget(maxLength: 10)` and the
    witness (control 2 −1 twice, control 3 −1 three times) gives `valid`, shortest 5 and one solved setting on
    `r03-g16-fx-small` (SC-R03G1601-006); explored is read from the first run and compared with the model's 1,174
    settings within 10 steps (research S5; a difference is traced, not pinned blindly); the reported path count is 2
    (saturated) and the test counts the 10 shortest sequences itself. — Verified 2026-12-23: R03-G16-01.host-core exit 0 (68 tests in 5 suites; first runs host-core-r0 and host-core-r0b printed the same 14 pin values, 13 equal to the Python predictions)
- [X] T-R03G1601-015 [US5] Write `Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsPuzzle.swift` (agent C) with
  rulesID `r03-g16-color-vaults`, State `VaultSetting` and Move `DialTurn`. Evidence: `--name host-core-r4`. — Verified 2026-12-23: R03-G16-01.host-core exit 0 (68 tests in 5 suites; first runs host-core-r0 and host-core-r0b printed the same 14 pin values, 13 equal to the Python predictions)
- [X] T-R03G1601-016 [P] [US3] [US5] Write
  `Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsCounterexampleTests.swift` (agent D):
  - `r03-g16-fx-small`: the start is `unmatched(astray: [2, 3, 4, 6], leaks: [5], clashes: [])`; all 1,728 settings
    reachable; exactly one solves (gates 2, 3, 4 = 3, 8, 8); outcome counts solved 1, astray only 209, astray and
    clashes 78, astray and leaks 850, all three 590 (by which of the three lists are non-empty); fewest steps 5 by
    breadth-first search with exactly 10 shortest sequences; the farthest setting 18 steps away; 1,174 settings within
    10 steps; a `ProductSearch` with the constraint form does 37 units of work (33 dead ends on constraint 0) and finds
    the one solution [3, 8, 8]; judgements written in the test that drop the exclusion or the subtree darkness still
    solve exactly 1 setting, and one that applies each shift to the source hue alone solves none;
  - counterexample 1 (`r03-g16-cx-clash`): 12 settings, none solves (9 astray only, 1 clash 0–3 only, 2 astray with a
    clash 1–3 or 2–3); the start reports `unmatched(astray: [3], leaks: [], clashes: [])`; an exhaustive
    `ProductSearch` finishes after 13 units with 0 solutions (11 dead ends on constraint 0, 1 on 2) and
    `RefutationChecker` accepts the refutation (SC-R03G1601-007); commit with `certifiedImpossible` reports
    `impossible`; a judgement without the exclusion, written in the test, solves shift 0, 1 step away;
  - counterexample 2 (`r03-g16-cx-shade`): exactly one of 12 settings solves (gate 1 shift 2, 5 steps away by one
    sequence, chambers 2 and 4 dark); the search finds one solution [2] (11 dead ends on constraint 0); a judgement
    that darkens only the filtered chamber, written in the test, solves none;
  - counterexample 3 (`r03-g16-cx-nest`): the start reports `unmatched(astray: [2, 3], leaks: [], clashes: [])` with
    chambers 2 and 3 dark; exactly one setting solves (gate 2 shift 1, 5 steps away by one sequence, chambers 2 and 3
    lit with hues 10 and 11); the search finds one solution [1] (11 dead ends on constraint 0); a judgement that
    applies each shift to the source hue alone, written in the test, solves none. — Verified 2026-12-23: R03-G16-01.host-core exit 0 (68 tests in 5 suites; first runs host-core-r0 and host-core-r0b printed the same 14 pin values, 13 equal to the Python predictions)

## Phase 7: Platforms, CI, regression and close

- [X] T-R03G1601-017 Record the pinned fingerprints, readout hash, judgement digest and replay chain after two
  agreeing host runs, each equal to the Python prediction. Then, once `DevToolsSecurity -status` reports Developer
  mode enabled, run the simulator checks, iOS 27.2 first, then iOS 26.5:
  - `--name core-27` and `--name core-26`: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    ColorVaultsCoreTests`;
  - `--name math-27` and `--name math-26`: `--package Packages/VisualCore --scheme VisualCore-Package --only-testing
    VisualCoreMathTests/HueStepArcTests --only-testing VisualCoreMathTests/DriveTreeAdjacencyTests`. — Verified 2026-12-24: pins agree in two host runs (host-core exit 0, no RECORD left); simulator checks core-26, core-27, math-26, math-27 exit 0 after the owner enabled Developer Tools
- [X] T-R03G1601-018 (lead) Add `ColorVaults` to round-three group c (the filter at ci.yml line 304, ending in
  `|SurfaceSonata|InterferenceOrchard`) of the "ExperiencesRound03 host tests" matrix (research S8) and run the
  covering command locally: `--name ci-mirror -- swift test --package-path Packages/ExperiencesRound03
  --filter` with that filter plus `|ColorVaults` (split by suite if it would pass 540 s). — Verified 2026-12-23: ci.yml group c filter ends in |InterferenceOrchard|ColorVaults; R03-G16-01.ci-mirror exit 0 (all nine games of group c, 4 min)
- [X] T-R03G1601-019 (lead) Documented-API check: `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/ColorVaults`. The shared pieces' own `///` docs are proven by `api`. — Verified 2026-12-23: R03-G16-01.documented-api exit 0
- [X] T-R03G1601-020 Run the VisualCore host tests once on the changed sources (`--name baseline-host -- swift test
  --package-path Packages/VisualCore`) and the reference regression in two chunks (`--name reference-1`, `--name
  reference-2`; reference-2 is a simulator run and waits on the owner step like T-017). — Verified 2026-12-24: baseline-host, reference-1, reference-2 exit 0 (reference-2 after the owner enabled Developer Tools)
- [X] T-R03G1601-021 Docs: update `docs/automatedtesting.md` (the new target, the shared pieces and their commands)
  and the README (the R03-G16 row, the package rows). Then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-23: README R03-G16 row and package row, docs/automatedtesting.md entry; R03-G16-01.docs exit 0
- [X] T-R03G1601-022 Run the script tests on their own in three parts (`--name script-tests-a`, `-b`, `-c` --
  `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`, `'__main__.[M-Z]*'`, `'tool_tests_*'`). — Verified 2026-12-23: R03-G16-01.script-tests-a, -b, -c exit 0 (run alone)
- [X] T-R03G1601-023 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record the gate (or block it on the owner step while
  T-017 and reference-2 wait). — Verified 2026-12-24: converge audit traced every FR/SC and acceptance scenario to source and to tests that passed in core-27 and core-26 (68 tests each; math 8); nothing appended; catalog-held exit 0 last

## Analyze amendments (2026-12-23)

- U1 (LOW): the readout-hash marks are spelled out in the contract (target `-`, `h<n>`, `x`; holds `+`, `!` or
  empty).
- U2 (LOW): T-010's sibling clash names its fixture setting (gates 1, 1, 1; clash 4–6), predicted by the model.
- U3 (LOW): the contract notes that `adjacentPairs()` tuples are mapped to `[[Int]]` in tests.
- Checked against committed source: `DriveTree.init?(parents:signs:)` (parent before its node, signs ±1, roots +1),
  `DialTurn.init?(control:direction:)`, `RingTurns.stepped(_:direction:count:)`,
  `ReachableDigest.sha256(from:limit:line:successors:)` (nil above the limit), `FairnessBudget(minLength:maxLength:…)`
  (maxLength ≤ 4,096), `PuzzleRules` (`rulesID`, `moves`, `apply`, `isSolved`); `isOnArc` and `adjacentPairs` unused.
- Not applicable here: GLES version, texture and mesh memory, thread affinity (no GL until R03-G16-04/05); the shader
  signature is decided at R03-G16-05, the unique mechanic is spec §Rejection as a duplicate.
- Stale assumptions to verify before implement: `CanonicalJSON` bytes match the model; `PuzzleValidator`'s explored
  count at maxLength 10; ci.yml group c at line 304; `DevToolsSecurity -status` (simulator runs held while disabled).

## Dependencies and parallel work

- T-001 first. T-003 and T-004 (agent A) run in parallel; T-005 then T-006.
- T-007, T-008, T-010 (agent B), T-012, T-014 (agent C) and T-016 (agent D) are written in parallel against the
  contract; T-009 and T-011 before T-013 and T-015 are proven (play and puzzle use the level and the field).
- T-002 before the first `host-core`; T-017 after every core task; T-018 … T-022 after T-017's host pins; T-023 last.
- Story order: US1 → US3 → US2/US4 → US5; each story's tests are independently runnable with the `--filter` of its
  test class.
- Requirement mapping: FR-001…004 → T-003…T-009; FR-005…007 → T-010, T-011; FR-008, 009 → T-012, T-013; FR-010 →
  T-014, T-015; FR-011 → T-010, T-012, T-016, T-017; FR-012 → T-009…T-015, T-019; SC-001, 002 → T-008; SC-003, 005 →
  T-012; SC-004 → T-010; SC-006 → T-014; SC-007 → T-016; SC-008 → T-010, T-016, T-017.

## Implementation strategy

MVP: Phase 2 and US1 (a loading, encoded vault on the shared pieces); then US3 (the exact field and judgement), which
the solver of R03-G16-02 needs; then play and the puzzle contract. Every phase ends with a host run-check.
