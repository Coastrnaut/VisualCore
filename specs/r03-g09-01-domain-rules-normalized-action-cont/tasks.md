# Tasks: R03-G09-01 — Polar Waveglass: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/polar-waveglass-core.md](contracts/polar-waveglass-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G09-01 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove. Nothing is installed in the working tree while an evidence
  chain runs; agents draft in a scratchpad copy.
- **Ownership (one writer per file, plan §Parallel work and ownership):**
  - Agent A: `CyclicProfile.swift` and `CyclicProfileTests.swift`.
  - Agent B: the Level and Rim files and their tests, against the contract.
  - Agent C: the Play and Puzzle files and their tests, against the contract.
  - Agent D: `PolarWaveglassCounterexampleTests.swift` (fixture, counterexamples, prefix search, digests).
  - The lead: Package.swift, ci.yml, the API baseline, the READMEs, the documents, installation, every run, every
    pin, every tick and every commit.
- **Fixtures:** fixed levels written in Swift; no random source (the catalogue's golden seed `d4ee0bf798a3` is first
  used by the level compiler of R03-G09-03). Pins stay "RECORD" until two host runs agree.
- **Lessons of R03-G08-01 carried up front:** dial wraps use `RingTurns.wrapped` and `RingTurns.stepped` (no local
  modulo outside the table index), dial distances use `RingTurns.distance` through a `dialSteps` helper, the prefix
  judgement is `firstViolation(_:prefix:)` and `violates(_:prefix:constraint:)` over domain indices (the shapes
  `ProductSearch.run` and `RefutationChecker.verify` take), and the contract is kept to the shipped names.

## Phase 1: Setup

- [X] T-R03G0901-001 Baseline: record the last VisualCore host-full run (`R03-G08-10.vc-host-all`) against the last
  change of `Packages/VisualCore` with `git log`; no baseline rerun on an unchanged commit. — Verified 2026-12-11: Packages/VisualCore sources last changed at 82b705d3b (10:48 UTC), before R03-G08-10.vc-host-all exit 0 (11:27 UTC); no baseline rerun
- [X] T-R03G0901-002 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `PolarWaveglassCore`, the target `PolarWaveglassCore` (path `PolarWaveglass/Core`, depending on VisualCoreMath and
  VisualCoreSimulation) and the test target `PolarWaveglassCoreTests` (path `PolarWaveglass/CoreTests`), with an
  "R03-G09-01" comment. Proven by `host-core`. — Verified 2026-12-11: R03-G09-01.host-core-r3 exit 0 (61 PolarWaveglassCoreTests in 5 suites passed) builds the new targets

## Phase 2: Foundational — the shared cyclic profile (blocks every story)

- [X] T-R03G0901-003 [P] Write tests first in
  `Packages/VisualCore/Tests/VisualCoreMathTests/CyclicProfileTests.swift` (agent A, Swift Testing):
  - `cosineTable(steps: 24, scale: 16)` equals 16, 15, 14, 11, 8, 4, 0, −4, −8, −11, −14, −15, −16, −15, −14, −11,
    −8, −4, 0, 4, 8, 11, 14, 15; for steps 4, 8, 12, 36 and 72 and scales 1, 16 and 1,000 every entry lies within
    1/2 + scale · 2⁻²⁶ of scale · cos(2π · phase / 65,536) at phase round(m · 65,536 / steps) (`Double` in the test),
    and equals its `Double` round-half-even wherever that value is at least 10⁻³ from a tie; nil for steps 0 and
    65,537 and scale 0 and 2²⁰ + 1;
  - `crests` equals a plain loop over every profile of a fixed set (all 3⁶ profiles of length 6 with values 0 … 2 and
    500 profiles of length 24 from a fixed linear congruential sequence written in the test, seed 1); a plateau gives
    no crest; index 0 and the last index compare across the wrap; fewer than 3 values give [];
  - `sweep` gives min … max of a segment's two ends, including segment count − 1 back to 0; nil for an empty list
    and segments −1 and count;
  - `meets` is true exactly when the ranges share a value (touching ends count), checked on all pairs of ranges
    within 0 … 6. — Verified 2026-12-11: CyclicProfileTests (8 tests: pinned 24-step table, bounded tables over 5 steps x 3 scales with ties skipped, crests vs plain loop on 729 + 500 profiles, sweep, meets on 784 pairs) in R03-G09-01.host-math exit 0
- [X] T-R03G0901-004 Write `Packages/VisualCore/Sources/VisualCoreMath/CyclicProfile.swift` (agent A) following the
  contract (`cosineTable(steps:scale:)`, `crests(_:)`, `sweep(_:segment:)`, `meets(_:_:)`), every declaration with
  `///` docs giving range, cost and determinism; the table from `HarmonicKernel.sinCos(phase:)` at phase
  round(m · 65,536 / steps), rounded half to even in integers; no floating point; no import beyond the module. Check
  first that the name `CyclicProfile` is unused in VisualCore. Evidence: `--name host-math -- swift test
  --package-path Packages/VisualCore --filter CyclicProfileTests`. — Verified 2026-12-11: R03-G09-01.host-math exit 0 (8 tests in 1 suite); integers only, round-half-even on the Q30 product, name unused before
- [X] T-R03G0901-005 (lead) Update the API baseline (`python3 scripts/check_public_api.py --update`, then `--name api
  -- python3 scripts/check_public_api.py`; the diff names only `CyclicProfile` declarations) and add its row to
  `Packages/VisualCore/README.md`. — Verified 2026-12-11: baseline +5 lines, CyclicProfile and its four functions only; R03-G09-01.api exit 0; VisualCore README row and Cyclic profile paragraph added

## Phase 3: User Story 1 — an exact, versioned disk (P1) 🎯

- [X] T-R03G0901-006 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/PolarWaveglass/CoreTests/PolarWaveglassLevelTests.swift` (agent B):
  - 10 fixed levels (1 … 4 lenses, fixed and adjustable dials, 1 … 12 gates, 0 … 24 shards, among them
    `r03-g09-fx-small` and the three counterexamples) round-trip byte for byte (`CanonicalJSON`) and decode only
    canonical bytes;
  - their fingerprints equal pinned constants ("RECORD" until two host runs agree);
  - at least 17 refusals, one or more per `r3-g09.*` code of data-model.md: version 2; an id that is not a slug or
    longer than 32; base 0 and 256; 0 and 5 lenses; petals 0 and 7; amplitude 0 and 5; twist −1 and 24; an allowed
    list unsorted, repeated, out of range or missing the start; 0 and 13 gates; gate spokes equal or decreasing and
    spoke 24; a window with lo 0, lo > hi or hi 512; 25 shards; a shard sector 24, band lo > hi or a repeated shard;
    a base below 16 · Σ largest amplitude + 1 (`radius`); budget 0 and 61; `certifiedImpossible` without an
    adjustable dial; more than 1,000,000 settings. — Verified 2026-12-11: PolarWaveglassLevelTests (10 fixtures pinned after two agreeing host runs that matched agent B's Python predictions, 46 refusals over all 17 codes, validation order) in R03-G09-01.host-core-r3 exit 0 (61 PolarWaveglassCoreTests in 5 suites passed)
- [X] T-R03G0901-007 [US1] Write `Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassLevel.swift` (agent B)
  following the contract and the data model ("base 1 … 255; lenses 1 … 4; petals 1 … 6; amplitudes 1 … 4; twist
  0 … 23; allowed sorted, distinct, containing the start; gates 1 … 12, spokes strictly increasing, 1 ≤ lo ≤ hi ≤ 511;
  shards 0 … 24, distinct; base − 16 · Σ largest allowed amplitude ≥ 1; budget 1 … 60; settings ≤ 1,000,000"),
  validating in the order of plan §Fail-closed paths, encoding with `CanonicalJSON`, the id with
  `CurriculumText.isSlug`, `PolarWaveglassError` conforming to `ReasonCodedError` (exposing `reasonCode`), the
  fingerprint as `StableHash.sha256Hex(Array(canonicalData()))`. Evidence: `--name host-core -- swift test
  --package-path Packages/ExperiencesRound03 --filter PolarWaveglassCoreTests`. — Verified 2026-12-11: R03-G09-01.host-core-r3 exit 0 (61 PolarWaveglassCoreTests in 5 suites passed)

## Phase 4: User Story 3 — exact win predicate (P1)

- [X] T-R03G0901-008 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/PolarWaveglass/CoreTests/PolarWaveglassRimTests.swift` (agent B):
  - **Table and radii:** `PolarWaveglassRim.table` equals the spec's 24 values; `radii` equals an independent
    evaluation (`Double` cosines rounded to the table, a plain loop) on every setting of 3 fixed levels; every radius
    of every setting of the fixture is at least 8.
  - **Readout:** crests and sweeps equal plain loops; sector 23 sweeps spoke 23 to spoke 0.
  - **Judgements:** at least 8 fixed boards, each equal to an independent evaluation written in the test: solved; a
    missed gate; a crest outside its window below and above; a crest exactly on lo and on hi (inside); a stray crest;
    a flat top (no crest); a shard crossed between spokes; a shard touched at one end; the failure order of decision
    8; `impossible` on a certified level.
  - **Prefix form:** on every partial assignment of 3 small levels, `firstViolation(_:prefix:)` reports a gate only
    when brute force over every completion finds none that clears it (soundness); on every full setting it returns
    the constraint of the judgement's first failure (gate g → g, stray crest → gates, shard s → gates + 1 + s) and
    nil exactly on solving settings; `violates(_:prefix:constraint:)` is true for every reported constraint;
    `variables` lists the adjustable dials in control order (lens by lens; petals, amplitude, twist).
  - **Dial distance:** `dialSteps(_:from:to:)` equals the breadth-first move count of the puzzle from the start to
    every board reachable on the fixture, and is nil for a setting of another shape or a changed fixed dial.
  - **Hashes:** `readoutHash` of a fixed board and `judgementDigest` of `r03-g09-fx-small` are pinned by the
    "RECORD" rule; the digest is nil above 4,096 boards. — Verified 2026-12-11: PolarWaveglassRimTests (table, radii vs an independent Double evaluator, 18 named boards, prefix soundness by brute force on 3 levels, dialSteps vs BFS over 216 boards, readout hash and 216-board digest pinned, matching the Python predictions) in R03-G09-01.host-core-r3 exit 0 (61 PolarWaveglassCoreTests in 5 suites passed)
- [X] T-R03G0901-009 [US3] Write `Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassRim.swift` (agent B)
  using `CyclicProfile`, `RingTurns` (`wrapped`, `stepped`, `distance`), `ReachableDigest` and `StableHash`.
  Evidence: `--name host-core-r2`. — Verified 2026-12-11: R03-G09-01.host-core-r3 exit 0 (61 PolarWaveglassCoreTests in 5 suites passed)

## Phase 5: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G0901-010 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/PolarWaveglass/CoreTests/PolarWaveglassPlayTests.swift` (agent C):
  - **Fixed script** of at least 40 actions: exact states and rejections; every rejection leaves the fingerprint
    unchanged and carries its reason and the cue of spec §Invalid action, in the spec's check order. Rejections
    covered: `unknownControl` (`lens4.petals`, `lens0.colour`, `lens-1.twist`), `badDirection` (0 and 2), `fixedDial`
    (one-entry petal and amplitude lists, a fixed twist), `budgetExhausted`, `levelEnded` (step, undo and commit after
    `solved` and after `impossible`), `staleTick`, `nothingToUndo`, `nothingToRedo`. The SHA-256 of the script's
    fingerprints, each followed by LF, is pinned ("RECORD" rule; FR-R03G0901-011 replay).
  - **Acceptance scenarios** US2 AS1–AS3 and US4 AS1–AS2 exactly as written.
  - **Commit outcomes:** solved; a failed commit that leaves play open with setting, moves and history unchanged; a
    commit with the budget spent; a repeated commit with the same judgement; `impossible` on a `certifiedImpossible`
    level; a step that makes the rim cross a shard is accepted (clarification 2); a dial step costs 1 move, the
    others none; petal and amplitude dials wrap over their allowed lists and twist over 24.
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints, including undo of a wrapping step, an
    undone restart, a restart at the start, and redo cleared by a new step and by a restart; the same accepted
    actions on different ticks give the same fingerprints. — Verified 2026-12-11: PolarWaveglassPlayTests (69-action script with 39 rejections over all 8 reasons, chain pinned after two agreeing host runs; 15 undo, redo and restart cases; tick-independent fingerprints) in R03-G09-01.host-core-r3 exit 0 (61 PolarWaveglassCoreTests in 5 suites passed)
- [X] T-R03G0901-011 [US2] [US4] Write `Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassPlay.swift`
  (agent C) following the contract's action rules and the check order of spec §Invalid action; undo and redo through
  `SnapshotHistory`; the state fingerprint through `CanonicalJSON.fingerprint`, excluding the last tick. Evidence:
  `--name host-core-r3`. — Verified 2026-12-11: R03-G09-01.host-core-r3 exit 0 (61 PolarWaveglassCoreTests in 5 suites passed)

## Phase 6: User Story 5 — puzzle contract (P2)

- [X] T-R03G0901-012 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/PolarWaveglass/CoreTests/PolarWaveglassPuzzleTests.swift` (agent C):
  - moves in fixed order: the adjustable dials in control order; +1 before −1;
  - `apply` returns nil exactly where play refuses the step (fixed dial);
  - `isSolved` equals the judgement on every reachable state of the fixture;
  - `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal` gives `valid`, shortest 3 and one solved
    setting on `r03-g09-fx-small` (SC-R03G0901-006). — Verified 2026-12-11: PolarWaveglassPuzzleTests (7 tests; certify .goal valid, shortest 3, one solved state of 216) in R03-G09-01.host-core-r3 exit 0 (61 PolarWaveglassCoreTests in 5 suites passed)
- [X] T-R03G0901-013 [US5] Write `Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassPuzzle.swift` (agent
  C) with rulesID `r03-g09-polar-waveglass` and State `PolarSetting`. Evidence: `--name host-core-r4`. — Verified 2026-12-11: R03-G09-01.host-core-r3 exit 0 (61 PolarWaveglassCoreTests in 5 suites passed)
- [X] T-R03G0901-014 [P] [US3] [US5] Write
  `Packages/ExperiencesRound03/PolarWaveglass/CoreTests/PolarWaveglassCounterexampleTests.swift` (agent D):
  - `r03-g09-fx-small`: exactly one of 216 settings solves (lens 0 at petals 3, amplitude 1, twist 9) with the rim of
    spec §Certified fixture; the start fails with `gateMissed(gate: 0)` and has crests 2, 8, 15, 21; fewest moves 3 by
    breadth-first search, witness petals −1, amplitude −1, twist −1 on lens 0; the smallest radius over all settings
    is 8;
  - counterexample 1: all 48 settings refuted; an exhaustive `ProductSearch` with the prefix judgement finishes with
    0 solutions and `RefutationChecker` accepts the refutation (SC-R03G0901-007); commit with `certifiedImpossible`
    reports `impossible`; with the added lens (petals 1, amplitude 1, twist adjustable from 0) the unique solution of
    1,152 settings is that lens at twist 3, 3 moves away;
  - counterexample 2: the fixture at petals 3, amplitude 2, twist 9 has crests 3, 11, 19 and reports
    `crestOutsideWindow(gate: 0, radius: 112)`;
  - counterexample 3: the fixture with the added shard (sector 1, 88 … 92) at its solution reports
    `shardCrossed(shard: 1, low: 86, high: 94)`, and all 216 settings are refuted. — Verified 2026-12-11: PolarWaveglassCounterexampleTests (13 tests: fx-small unique of 216 and BFS 3; CX1 refuted by ProductSearch and RefutationChecker, tuned variant unique of 1,152; CX2 crestOutsideWindow 112; CX3 shardCrossed 86...94; full-prefix constraints per analyze A1) in R03-G09-01.host-core-r3 exit 0 (61 PolarWaveglassCoreTests in 5 suites passed)

## Phase 7: Platforms, CI, regression and close

- [X] T-R03G0901-015 Record the pinned fingerprints, readout hash, judgement digest and replay chain after two
  agreeing host runs. Then run the simulator checks, iOS 27.2 first, then iOS 26.5:
  - `--name core-27` and `--name core-26`: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    PolarWaveglassCoreTests`;
  - `--name math-27` and `--name math-26`: `--package Packages/VisualCore --scheme VisualCore-Package --only-testing
    VisualCoreMathTests/CyclicProfileTests`. — Verified 2026-12-11: pins (fx-small fingerprint 3f85dd69…, readout 44d96b54…, digest f24e3627…, chain bce02eda…) equal on host and both simulators; checks core-27, core-26 (61 tests), math-27, math-26 (8 tests) exit 0
- [X] T-R03G0901-016 (lead) Add `PolarWaveglass` to half b of the "ExperiencesRound03 host tests" filter in
  `.github/workflows/ci.yml` (research W6) and run the covering command locally: `--name ci-mirror -- swift test
  --package-path Packages/ExperiencesRound03 --filter
  'HarmonicHelix|PrismSymphony|RippleClockwork|PhasePrism|PolarWaveglass'`. — Verified 2026-12-11: PolarWaveglass in half b of ci.yml; the full filter ran past 540 s (ci-mirror exit 124, every suite passing), so it was split: ci-mirror-b1 (HarmonicHelix|PrismSymphony) and ci-mirror-b2 (RippleClockwork|PhasePrism|PolarWaveglass) exit 0
- [X] T-R03G0901-017 (lead) Documented-API check: `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/PolarWaveglass`. The shared profile's own `///` docs are proven by `api`. — Verified 2026-12-11: check documented-api exit 0 (every VisualCore API the consumer uses is documented)
- [X] T-R03G0901-018 Run the VisualCore host tests once on the changed sources (`--name baseline-host -- swift test
  --package-path Packages/VisualCore`) and the reference regression in two chunks (`--name reference-1`, `--name
  reference-2`). — Verified 2026-12-11: baseline-host, reference-1 and reference-2 exit 0
- [X] T-R03G0901-019 Docs: update `docs/automatedtesting.md` (the new target, the shared profile and their commands)
  and the README (the R03-G09 row, the package rows). Then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-11: lesson and Last updated in docs/automatedtesting.md, README R03-G09 row and package row, VisualCore README Cyclic profile paragraph; check docs exit 0
- [X] T-R03G0901-020 Run the script tests on their own: `--name script-tests -- python3 scripts/test_scripts.py`. — Verified 2026-12-11: check script-tests exit 0, run alone
- [X] T-R03G0901-021 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record the gate. — Verified 2026-12-11: converge round 1 appended T-022 and T-023 (implemented and checked), round 2 appended nothing (converged); check catalog exit 0 last

No `[device]` or `[owner]` task applies: this kernel is pure logic.

## Dependencies and parallel work

001 → 002 → 003 → 004 (A) → 005 → {006 → 007 → 008 → 009 (B); 010 → 011, 012 → 013 (C); 014 (D)} → 015 → 016 … 021.

- Agents B, C and D code against A's contract while A runs, so all four draft in parallel.
- The lead installs A's files first and runs `host-math` before B's, C's and D's files.
- No agent builds or commits, and no two agents own the same file.
- The MVP is the shared profile and User Stories 1 and 3.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G0901-001, 002, 003 | 006, 007 |
| FR-R03G0901-004 | 003, 004, 008, 009 |
| FR-R03G0901-005 | 007, 008, 009, 010 (CurriculumText, RingTurns) |
| FR-R03G0901-006 | 003, 004, 008, 009 |
| FR-R03G0901-007 | 008, 009, 014 |
| FR-R03G0901-008, 009 | 010, 011 |
| FR-R03G0901-010 | 012, 013, 014 |
| FR-R03G0901-011 | 008, 010, 015 |
| FR-R03G0901-012 | 002, 005, 016 |
| SC-R03G0901-001 … 008 | 006, 008, 010, 012, 014, 015 |

## Analyze amendments (2026-12-11)

Cross-checked against the committed signatures of `ProductSearch.run`, `RefutationChecker.verify`,
`ReasonCodedError`, `StableHash.sha256Hex`, `CanonicalJSON.fingerprint`, `SnapshotHistory`, `ReachableDigest.sha256`,
`RingTurns` (`distance`, `plan`, `wrapped`, `stepped`), `HarmonicKernel.sinCos(phase:)`,
`CurriculumText.isSlug(_:maxLength:)`, `PuzzleRules`, `PuzzleLevel`, `PuzzleValidator.certify` and Phase Prism's
shipped Core shapes (`PhasePrismCrystal.firstViolation`, `violates`, `dialSteps`, `PhasePrismPlay`).

- A1 (high): `ProductSearch.run` counts a full prefix with no violated constraint as a solution, so a prefix form that
  only reports gates would count settings failing on a stray crest or a shard. The constraints are now numbered
  (gates, then the stray-crest rule, then shards), a full setting reports the judgement's first failure, and T-008
  tests nil exactly on solving settings (contract, plan, research W4).
- A2 (medium): exact ties exist for other steps and scales (scale 1 at 60° is 0.5), where the CORDIC error decides
  the rounding side; T-003 bounds general entries instead of matching `Double` at ties, and the contract states the
  rounding of the Q30 product (research W1).
- A3 (low): the scale bound 2²⁰ keeps scale · 2³⁰ below 2⁵¹, so the product fits `Int64`; T-003 refuses 2²⁰ + 1.
- A4 (low): one contract line was rewrapped below 120 characters.
- `SnapshotHistory.record` already clears redo, so the redo rule needs no new code. `RingTurns.wrapped` and
  `stepped` exist (added at R03-G08-01 convergence), so no local modulo is needed outside the table index.
- One unique mechanic: crests of a summed polar rim matched to an ordered gate list with swept-shard avoidance; no
  shader signature applies to this kernel (renderer features R03-G09-04 … 07 decide GLES 3.0 shaders, texture and
  mesh memory and thread affinity). Bundle, device identity and runtime targets are unchanged: one app, iOS 26.5 and
  27.2 simulators by runtime.
- Stale assumptions to verify before implementing: the round-three CI half-b filter text in ci.yml (lead at T-016),
  that `CyclicProfile` is an unused name in VisualCore (agent A, checked by grep on 2026-12-11: unused), and the
  fixture numbers of spec §Certified fixture (agent D re-derives them independently).
- Convergence (2026-12-11, T-R03G0901-022): the contract shows the shipped shapes — the decode-only `encoding` code,
  `PolarVariable` Codable with `init?(controlID:)`, `PolarDial` CaseIterable, `physicalJudge`, `constraintCount`,
  `setting(_:values:)`, `stepped`, the gate and shard `describe`, `judge` reporting `impossible` on a certified level
  before the rim (as Phase Prism), the play's `tick: Int?` and `level`, a play fingerprint that covers the level
  fingerprint, `Outcome.hasEnded` and `canonicalText`, the action's `tick` and `controlID`, `Cue.init(reason:)` and
  the puzzle's Codable `Move`, `level` and `start`.
- Rerun (2026-12-11, after 4fbaedd75): no blocker; no stale prefix wording; all 12 requirements and 8 criteria mapped; checklists 16/16 and 29/29.

## Phase 8: Convergence

- [X] T-R03G0901-022 Update `contracts/polar-waveglass-core.md` to the shipped shapes: the `encoding` code (decode-only
  failures), `PolarVariable` Codable with `init?(controlID:)`, `PolarDial` CaseIterable, the extra public members of
  `PolarWaveglassRim` (`physicalJudge`, `constraintCount`, `setting(_:values:)`, `stepped`, `describe(_:_:gate:)` and
  `describe(_:_:shard:)`), `judge` reporting `impossible` on a certified level before the rim, the play's `tick: Int?`
  (nil before the first accepted action), its fingerprint covering the level fingerprint, `Outcome.canonicalText` and
  `hasEnded`, the action's `tick` and `controlID`, `Cue.init(reason:)`, and the puzzle's Codable `Move`, `level` and
  `start`. Each change goes in the analyze amendment log. per contracts/polar-waveglass-core.md (partial) — Verified 2026-12-11: contract shows the encoding code, PolarVariable Codable and init?(controlID:), physicalJudge, constraintCount, setting(_:values:), stepped, gate and shard describe, play tick Int? and level, Outcome members, action tick and controlID, Codable Move; convergence amendment recorded; documented-api-r2 exit 0
- [X] T-R03G0901-023 Refuse a twist outside 0 … 23 in `PolarWaveglassRim.stepped`
  (`Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassRim.swift`), as a petal or amplitude outside its
  list is refused and as `dialSteps` refuses it; test in `PolarWaveglassRimTests.swift` that twists 24 and −1 give nil
  for both directions and every other pin is unchanged. Evidence `--name host-converge-1`. per FR-R03G0901-005 and
  spec §Edge Cases (partial) — Verified 2026-12-11: stepped refuses twists 24 and -1 in both directions (4 new expectations); every pin unchanged; check host-converge-1 exit 0 (61 tests)
