# Tasks: R03-G08-01 — Phase Prism: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/phase-prism-core.md](contracts/phase-prism-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G08-01 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove. Nothing is installed in the working tree while an evidence
  chain runs; agents draft in a scratchpad copy.
- **Ownership (one writer per file, plan §Parallel work and ownership):**
  - Agent A: `QuarterTurnOptics.swift` and `QuarterTurnOpticsTests.swift`.
  - Agent B: the Level and Crystal files and their tests, against the contract.
  - Agent C: the Play and Puzzle files and their tests, against the contract.
  - Agent D: `PhasePrismCounterexampleTests.swift` (fixture, counterexamples, prefix search, digests).
  - The lead: Package.swift, ci.yml, the API baseline, the READMEs, the documents, installation, every run, every
    pin, every tick and every commit.
- **Fixtures:** fixed levels written in Swift; no random source (the catalogue's golden seed `e70d5c960d47` is first
  used by the level compiler of R03-G08-03). Pins stay "RECORD" until two host runs agree.

## Phase 1: Setup

- [X] T-R03G0801-001 Baseline: record the last VisualCore host-full run (`X-R03-G07.visualcore-host`) against the
  last change of `Packages/VisualCore` with `git log`; no baseline rerun on an unchanged commit. — Verified 2026-12-06: Verified 2026-12-06: Packages/VisualCore sources last changed at ef8a5d899, before X-R03-G07.visualcore-host exit 0; the follow-through's VisualCore test edits are covered by X-R03-G07.followthrough-catalog exit 0; no baseline rerun
- [X] T-R03G0801-002 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `PhasePrismCore`, the target `PhasePrismCore` (path `PhasePrism/Core`, depending on VisualCoreMath and
  VisualCoreSimulation) and the test target `PhasePrismCoreTests` (path `PhasePrism/CoreTests`), with an "R03-G08-01"
  comment. Proven by `host-core`. — Verified 2026-12-06: Verified 2026-12-06: R03-G08-01.host-core exit 0 (56 PhasePrismCoreTests in 5 suites passed) builds the new targets

## Phase 2: Foundational — the shared quarter-turn optics (blocks every story)

- [X] T-R03G0801-003 [P] Write tests first in
  `Packages/VisualCore/Tests/VisualCoreMathTests/QuarterTurnOpticsTests.swift` (agent A, Swift Testing):
  - `GaussianInt` arithmetic (+, −, ×, `timesI(power:)` for powers −5 … 8, `normSquared`) equals plain integer
    formulas on a fixed grid of values −8 … 8;
  - `couple(a, b, phase:)` returns twice the unitary output: identity · 2 at phase 0, swap · 2 at phase 2, and
    |a'|² + |b'|² = 4 (|a|² + |b|²) for every phase 0 … 3 and every pair on the grid (unitarity);
  - composition: coupling with phase p then q on the same pair equals one coupling with p + q, scaled by 2, for all
    16 pairs;
  - `propagate(lanes:source:layers:)`: every layer's numerators sum to its denominator 4^layer; a crystal with no
    coupler keeps the light in the source lane; two quarter turns recombine (numerators of the middle layer 2/4 and
    2/4 of 4, then whole); returns nil for a source outside the lanes, a coupler lane ≥ lanes − 1 and two couplers
    of one layer sharing a lane; the readout equals an independent rational evaluation (fractions over 2^layer
    written in the test) on 8 fixed crystals of 2 … 6 lanes and 1 … 8 layers. — Verified 2026-12-06: Verified 2026-12-06: QuarterTurnOpticsTests (15 tests: grid arithmetic, unitarity, composition, 8 fixed crystals against an independent evaluator and pinned tables) passed in R03-G08-01.host-math exit 0
- [X] T-R03G0801-004 Write `Packages/VisualCore/Sources/VisualCoreMath/QuarterTurnOptics.swift` (agent A) following
  the contract (`GaussianInt`, `Coupling`, `OpticsReadout`, `QuarterTurnOptics.couple`, `QuarterTurnOptics.propagate`),
  every declaration with `///` docs giving range, cost and determinism; phases reduced mod 4; no floating point; no
  import beyond Foundation. Evidence: `--name host-math -- swift test --package-path Packages/VisualCore --filter
  QuarterTurnOpticsTests`. — Verified 2026-12-06: Verified 2026-12-06: R03-G08-01.host-math exit 0 (15 tests in 1 suite); integers only, no import
- [X] T-R03G0801-005 (lead) Update the API baseline (`python3 scripts/check_public_api.py --update`, then `--name api
  -- python3 scripts/check_public_api.py`; the diff names only the optics declarations) and add their row to
  `Packages/VisualCore/README.md`. — Verified 2026-12-06: Verified 2026-12-06: baseline +27 lines, GaussianInt, Coupling, OpticsReadout and QuarterTurnOptics only; R03-G08-01.api exit 0; VisualCore README row and Quarter-turn optics paragraph added

## Phase 3: User Story 1 — an exact, versioned crystal (P1) 🎯

- [X] T-R03G0801-006 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/PhasePrism/CoreTests/PhasePrismLevelTests.swift` (agent B):
  - 10 fixed levels (2 … 6 lanes, 1 … 8 layers, 1 … 3 packets, fixed and adjustable chambers, 0 … 12 traps, among
    them `r03-g08-fx-small` and the three counterexamples) round-trip byte for byte (`CanonicalJSON`) and decode only
    canonical bytes;
  - their fingerprints equal pinned constants ("RECORD" until two host runs agree);
  - at least 20 refusals, one or more per `r3-g08.*` code of data-model.md: version 2; an id that is not a slug or
    longer than 32; lanes 1 and 7; layers 0 and 9; 0 and 25 chambers; a chamber lane + 1 = lanes or layer 0;
    arm 4; phase −1; two chambers of one layer sharing a lane; 9 adjustable; 0 and 4 packets; source = lanes;
    harmonic not in allowed; allowed unsorted, repeated, 0 or 5; beads 0, 9, not strictly increasing in layer or
    in layer 0; 13 traps; a repeated trap or a trap on a bead; budget 0 and 61; `certifiedImpossible` without an
    adjustable variable; more than 1,000,000 settings. — Verified 2026-12-06: Verified 2026-12-06: PhasePrismLevelTests (10 fixtures pinned after the host run matched agent B's Python predictions and the iso run, 50 refusals over all 20 codes) in R03-G08-01.host-core exit 0 (56 PhasePrismCoreTests in 5 suites passed)
- [X] T-R03G0801-007 [US1] Write `Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismLevel.swift` (agent B)
  following the contract and the data model ("lanes 2 … 6; layers 1 … 8; chambers 1 … 24, ≤ 8 adjustable; packets
  1 … 3; allowed sorted, distinct, ⊆ 1 … 4; beads 1 … 8, strictly increasing layer; traps 0 … 12; budget 1 … 60;
  settings ≤ 1,000,000"), validating in the order of plan §Fail-closed paths, encoding with `CanonicalJSON`, the id
  with `CurriculumText.isSlug`, `PhasePrismError` conforming to `ReasonCodedError`. Evidence: `--name host-core --
  swift test --package-path Packages/ExperiencesRound03 --filter PhasePrismCoreTests`. — Verified 2026-12-06: Verified 2026-12-06: R03-G08-01.host-core exit 0 (56 PhasePrismCoreTests in 5 suites passed)

## Phase 4: User Story 3 — exact win predicate (P1)

- [X] T-R03G0801-008 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/PhasePrism/CoreTests/PhasePrismCrystalTests.swift` (agent B):
  - **Seen phase:** `seenPhase` equals (harmonic · arm + phase) mod 4 for every arm, harmonic and phase.
  - **Readout:** `readout` equals `QuarterTurnOptics.propagate` with the seen phases on every setting of 3 fixed
    levels, and every packet's layer numerators sum to 4^layer.
  - **Judgements:** at least 8 fixed boards, each equal to an independent evaluation written in the test: solved; a
    dim bead at 1/2 and at 1/4; a bead at 0; a trap lit at 1/2 by a packet that arrives whole; two packets where the
    second fails; the first-failure order (packet order, beads before traps); `impossible` on a certified level.
  - **Prefix form:** on every partial assignment of 3 small levels, `firstViolation(assigned:)` reports a packet only
    when brute force over every completion finds none that clears it (soundness) and equals the exact judgement's
    first failing packet when nothing is unknown, `violates(prefix:constraint:)` agrees with it per packet, and
    `variables` lists harmonics, then chambers by layer, then lane.
  - **Hashes:** `readoutHash` of a fixed board and `judgementDigest` of `r03-g08-fx-small` are pinned by the
    "RECORD" rule; the digest is nil above 4,096 boards. — Verified 2026-12-06: Verified 2026-12-06: PhasePrismCrystalTests (14 named boards against an independent evaluator, prefix soundness on 4 levels, readout hash and 192-board digest pinned) in R03-G08-01.host-core exit 0 (56 PhasePrismCoreTests in 5 suites passed)
- [X] T-R03G0801-009 [US3] Write `Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismCrystal.swift` (agent B)
  using `QuarterTurnOptics`, `RingTurns`, `ReachableDigest` and `StableHash`. Evidence: `--name host-core-r2`. — Verified 2026-12-06: Verified 2026-12-06: R03-G08-01.host-core exit 0 (56 PhasePrismCoreTests in 5 suites passed)

## Phase 5: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G0801-010 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/PhasePrism/CoreTests/PhasePrismPlayTests.swift` (agent C):
  - **Fixed script** of at least 40 actions: exact states and rejections; every rejection leaves the fingerprint
    unchanged and carries its reason and the cue of spec §Invalid action. Rejections covered: `unknownControl`
    (chamber −1 and 24, packet 3), `badDirection` (0 and 2), `fixedChamber`, `harmonicLocked`, `budgetExhausted`,
    `levelEnded` (step, undo and commit after `solved` and after `impossible`), `staleTick`, `nothingToUndo`,
    `nothingToRedo`. The SHA-256 of the script's fingerprints, each followed by LF, is pinned ("RECORD" rule;
    FR-R03G0801-011 replay).
  - **Acceptance scenarios** US2 AS1–AS3 and US4 AS1–AS2 exactly as written.
  - **Commit outcomes:** solved, a failed commit that leaves play open with setting, moves and history unchanged
    (clarification 1), a commit with the budget spent (clarification 2), a repeated commit with the same judgement,
    and `impossible` on a `certifiedImpossible` level; a dial step costs 1 move, the others none; the harmonic dial
    wraps over its allowed list (clarification 4).
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints, including undo of a wrapping step, an
    undone restart, a restart at the start, and redo cleared by a new step and by a restart (clarification 3,
    FR-R03G0801-009). — Verified 2026-12-06: Verified 2026-12-06: PhasePrismPlayTests (61-action script with 36 rejections over all 9 reasons, chain pinned; 15 undo, redo and restart cases) in R03-G08-01.host-core exit 0 (56 PhasePrismCoreTests in 5 suites passed)
- [X] T-R03G0801-011 [US2] [US4] Write `Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismPlay.swift` (agent C)
  following the contract's action rules and the validation order of FR-R03G0801-008; undo and redo through
  `SnapshotHistory`; the state fingerprint through `CanonicalJSON.fingerprint`, excluding the last tick. Evidence:
  `--name host-core-r3`. — Verified 2026-12-06: Verified 2026-12-06: R03-G08-01.host-core exit 0 (56 PhasePrismCoreTests in 5 suites passed)

## Phase 6: User Story 5 — puzzle contract (P2)

- [X] T-R03G0801-012 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/PhasePrism/CoreTests/PhasePrismPuzzleTests.swift` (agent C):
  - moves in fixed order: adjustable harmonics in packet order, then adjustable chambers by layer then lane; +1
    before −1;
  - `apply` returns nil exactly where play refuses the step (fixed chamber, locked harmonic);
  - `isSolved` equals the judgement on every reachable state of the fixture;
  - `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal` gives `valid`, shortest 3 and one solved
    setting on `r03-g08-fx-small` (SC-R03G0801-006). — Verified 2026-12-06: Verified 2026-12-06: PhasePrismPuzzleTests (7 tests; certify .goal valid, shortest 3, one solved state of 192) in R03-G08-01.host-core exit 0 (56 PhasePrismCoreTests in 5 suites passed)
- [X] T-R03G0801-013 [US5] Write `Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismPuzzle.swift` (agent C) with
  rulesID `r03-g08-phase-prism` and State `PrismSetting`. Evidence: `--name host-core-r4`. — Verified 2026-12-06: Verified 2026-12-06: R03-G08-01.host-core exit 0 (56 PhasePrismCoreTests in 5 suites passed)
- [X] T-R03G0801-014 [P] [US3] [US5] Write
  `Packages/ExperiencesRound03/PhasePrism/CoreTests/PhasePrismCounterexampleTests.swift` (agent D):
  - `r03-g08-fx-small`: exactly one of 192 settings solves (phases 0, 1, 3; B at harmonic 1); the start fails on A's
    bead at 16/64; fewest moves 3 by BFS, witness phase(c0, +1), phase(c1, −1), harmonic(B, −1);
  - counterexample 1: all 4 settings refuted; an exhaustive `ProductSearch` with the prefix judgement finishes with 0
    solutions and `RefutationChecker` accepts the refutation (SC-R03G0801-007); commit with `certifiedImpossible`
    reports `impossible`; with B adjustable over 1 … 4 the unique solution is phase 3, B = 3, 3 moves away;
  - counterexample 2: the fixture after phase(c0, +1) reports `beadDim` for A at (3, 2) with 32/64;
  - counterexample 3: phases (1, 1) report `trapLit(trap: 0, packet: 0)` with 2/4 (layer 1); the unique solution is
    (2, 0), 2 moves away. — Verified 2026-12-06: Verified 2026-12-06: PhasePrismCounterexampleTests (11 tests: fx-small unique of 192 and BFS 3; CX1 refuted by ProductSearch and RefutationChecker, tuned variant unique; CX2 beadDim 32/64; CX3 trapLit 2/4, unique (2,0)) in R03-G08-01.host-core exit 0 (56 PhasePrismCoreTests in 5 suites passed)

## Phase 7: Platforms, CI, regression and close

- [X] T-R03G0801-015 Record the pinned fingerprints, readout hash, judgement digest and replay chain after two
  agreeing host runs. Then run the simulator checks, iOS 27.2 first, then iOS 26.5:
  - `--name core-27` and `--name core-26`: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    PhasePrismCoreTests`;
  - `--name math-27` and `--name math-26`: `--package Packages/VisualCore --scheme VisualCore-Package --only-testing
    VisualCoreMathTests/QuarterTurnOpticsTests`. — Verified 2026-12-06: 2026-12-06: pins (fx-small fingerprint 3a36b5ca…, readout 0adf4b83…, digest 884f981c…, chain 3343ae03…) equal on host and both simulators; checks core-27, core-26, math-27, math-26 exit 0
- [X] T-R03G0801-016 (lead) Add `PhasePrism` to half b of the "ExperiencesRound03 host tests" filter in
  `.github/workflows/ci.yml` (research P6) and run the covering command locally: `--name ci-mirror -- swift test
  --package-path Packages/ExperiencesRound03 --filter 'HarmonicHelix|PrismSymphony|RippleClockwork|PhasePrism'`. — Verified 2026-12-06: 2026-12-06: PhasePrism in half b of ci.yml; check ci-mirror exit 0
- [X] T-R03G0801-017 (lead) Documented-API check: `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/PhasePrism`. The shared optics' own `///` docs are proven by `api`. — Verified 2026-12-06: 2026-12-06: check documented-api exit 0
- [X] T-R03G0801-018 Run the VisualCore host tests once on the changed sources (`--name baseline-host -- swift test
  --package-path Packages/VisualCore`) and the reference regression in two chunks (`--name reference-1`, `--name
  reference-2`). — Verified 2026-12-06: 2026-12-06: baseline-host, reference-1 and reference-2 exit 0
- [X] T-R03G0801-019 Docs: update `docs/automatedtesting.md` (the new target, the shared optics and their commands)
  and the README (the R03-G08 row, the package rows). Then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-06: 2026-12-06: lesson and Last updated in docs/automatedtesting.md, README R03-G08 row and package row; check docs exit 0
- [X] T-R03G0801-020 Run the script tests on their own: `--name script-tests -- python3 scripts/test_scripts.py`. — Verified 2026-12-06: 2026-12-06: check script-tests exit 0, run alone
- [X] T-R03G0801-021 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record the gate. — Verified 2026-12-06: 2026-12-06: converge round 1 appended 022…024 (implemented and checked), round 2 appended nothing; check catalog exit 0 last

No `[device]` or `[owner]` task applies: this kernel is pure logic.

## Dependencies and parallel work

001 → 002 → 003 → 004 (A) → 005 → {006 → 007 → 008 → 009 (B); 010 → 011, 012 → 013 (C); 014 (D)} → 015 → 016 … 021.

- Agents B, C and D code against A's contract while A runs, so all four draft in parallel.
- The lead installs A's files first and runs `host-math` before B's, C's and D's files.
- No agent builds or commits, and no two agents own the same file.
- The MVP is the shared optics and User Stories 1 and 3.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G0801-001, 002, 003 | 006, 007 |
| FR-R03G0801-004 | 003, 004, 008, 009 |
| FR-R03G0801-005 | 007, 008, 009, 010 (CurriculumText, RingTurns) |
| FR-R03G0801-006 | 003, 008, 009 |
| FR-R03G0801-007 | 008, 009, 014 |
| FR-R03G0801-008, 009 | 010, 011 |
| FR-R03G0801-010 | 012, 013, 014 |
| FR-R03G0801-011 | 008, 010, 015 |
| FR-R03G0801-012 | 002, 005, 016 |
| SC-R03G0801-001 … 008 | 006, 008, 010, 012, 014, 015 |

## Analyze amendments (2026-12-06)

Cross-checked against the committed signatures of `ProductSearch.run`, `RefutationChecker.verify`,
`ReasonCodedError`, `StableHash.sha256Hex`, `CanonicalJSON.fingerprint`, `SnapshotHistory`, `ReachableDigest.sha256`,
`RingTurns`, `CurriculumText.isSlug(_:maxLength:)`, `PuzzleRules`, `PuzzleLevel` and `PuzzleValidator.certify`.

- I1 (medium): the contract's prefix judgement became `firstViolation(_:prefix:)` and `violates(_:prefix:constraint:)`
  over domain indices, matching `ProductSearch.run`'s `violated` and `RefutationChecker.verify`'s `violates`; T-008
  tests both.
- I2: `PhasePrismError` exposes `reasonCode`, the protocol's requirement.
- I3: the fingerprint hashes `Array(canonicalData())`, since `sha256Hex` takes bytes.
- I4: T-012 certifies a `PuzzleLevel` with uniqueness `.goal`.
- I5: one task line rewrapped to 120 characters.
- `SnapshotHistory.record` already clears redo, so FR-R03G0801-009's redo rule needs no new code.
- GLES version, texture and mesh memory, thread affinity, bundle and device identity do not apply to this kernel. The
  renderer features R03-G08-04 … 07 decide them.
- Stale assumptions to verify before implementing: the round-three CI half-b filter text in ci.yml, and that
  `QuarterTurnOptics`, `GaussianInt`, `Coupling` and `OpticsReadout` are unused names in VisualCore. Agent A
  checks the names, the lead checks ci.yml at T-016.

## Phase 8: Convergence

- [X] T-R03G0801-022 Add `PhasePrismCrystal.dialSteps(_:from:to:) -> Int?` in
  `Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismCrystal.swift`: the sum over adjustable chambers of
  `RingTurns.distance` on the ring of 4 and over adjustable packets of `RingTurns.distance` between the allowed-list
  indices (ring of |allowed|); nil for a setting of another shape, a changed fixed variable or a harmonic outside its
  list. Test in `PhasePrismCrystalTests.swift`: it equals the breadth-first move count of `PhasePrismPuzzle` from the
  start to every board reachable on fx-small, and nil cases. Evidence `--name host-converge-1`. per FR-R03G0801-005,
  plan: dial distances through RingTurns (partial) — Verified 2026-12-06: 2026-12-06: dialSteps equals the breadth-first move count over all 192 fx-small boards both ways, nil cases; check host-converge-1 exit 0 (57 tests)
- [X] T-R03G0801-023 Move the ring wrap into VisualCoreMath: add `RingTurns.wrapped(_:count:)` (non-negative remainder)
  and `RingTurns.stepped(_:direction:count:)` to `Packages/VisualCore/Sources/VisualCoreMath/RingTurns.swift`, with
  tests in `RingTurnsTests.swift` (negative values, a ring of 1, ±1 wrap, agreement with `plan`), `///` docs, the
  API baseline and the VisualCore README. Use them in `PhasePrismCrystal` (`quarter` and the allowed-list step); every
  pin stays unchanged on the host and both simulators (`--name converge-core-27`, `--name converge-core-26`,
  `--name converge-math-host`). per owner reuse rule 13 (partial) — Verified 2026-12-06: 2026-12-06: RingTurns.wrapped and stepped with 2 tests, API baseline, README; Phase Prism adopts them with every pin unchanged; checks converge-math-host, converge-core-27, converge-core-26 exit 0
- [X] T-R03G0801-024 Update `contracts/phase-prism-core.md` to the shipped names: `PrismRejection` (reason
  `PrismRejectReason`, cue `PrismCue`), `struct PhasePrismPuzzle` with `PrismMove`, and the extra public members
  `physicalJudge`, `setting(_:values:)`, `stepped`, `dialSteps`, `PrismJudgement.canonicalText`,
  `PrismOutcome.canonicalText`/`hasEnded`, `PrismSetting.canonicalLine`, `PhasePrismLevel.settingCount`. Each change
  goes in the analyze amendment log. per contracts/phase-prism-core.md (partial) — Verified 2026-12-06: 2026-12-06: contract shows PrismRejection, PrismRejectReason, PrismCue, struct PhasePrismPuzzle, PrismMove and the added members; convergence amendment recorded
