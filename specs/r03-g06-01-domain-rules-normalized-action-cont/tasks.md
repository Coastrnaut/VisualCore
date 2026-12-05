# Tasks: R03-G06-01 — Gradient Locksmith: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/gradient-locksmith-core.md](contracts/gradient-locksmith-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G06-01 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove. Nothing is installed in the working tree while an evidence
  chain runs; agents draft in a scratchpad copy.
- **Ownership (one writer per file, plan §Parallel work and ownership):**
  - Agent A: `DriveTree.swift` and `DriveTreeTests.swift`.
  - Agent B: the Level and Lock files and their tests, against the contract.
  - Agent C: the Play and Puzzle files and their tests, against the contract.
  - Agent D: the Moonlit Mechanism adoption (`MoonlitMechanismMechanics.swift`), with no test edits.
  - Agent E: `GradientLocksmithCounterexampleTests.swift` (fixture, counterexamples, prefix search, digests).
  - The lead: Package.swift, the API baseline, the READMEs, the documents, installation, every run, every pin, every
    tick and every commit.
- **Fixtures:** fixed levels written in Swift; no random source (the catalogue's golden seed is first used by the
  level compiler of R03-G06-03). Pins stay "RECORD" until two host runs agree.

## Phase 1: Setup

- [X] T-R03G0601-001 Baseline: record the last VisualCore host-full run (`X-R03-G05.visualcore-host`, 2026-12-05) and
  the follow-through check that covered the later VisualCore test change (`X-R03-G05.followthrough-catalog`) with `git
  log` on `Packages/VisualCore`; no baseline rerun on an unchanged commit. — Verified 2026-12-05: Verified 2026-12-05:
  Packages/VisualCore sources last changed at 10f8c998b (git log), before X-R03-G05.visualcore-host exit 0
  (2026-12-05T17:27); the follow-through test edits are covered by X-R03-G05.followthrough-catalog exit 0; no baseline
  rerun
- [X] T-R03G0601-002 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `GradientLocksmithCore`, the target `GradientLocksmithCore` (path `GradientLocksmith/Core`, depending on
  VisualCoreMath and VisualCoreSimulation) and the test target `GradientLocksmithCoreTests` (path
  `GradientLocksmith/CoreTests`), with an "R03-G06-01" comment. Proven by `host-core`. — Verified 2026-12-05: Verified
  2026-12-05: GradientLocksmithCore library and targets added (path GradientLocksmith/Core, VisualCoreMath and
  VisualCoreSimulation); R03-G06-01.host-core-r2 exit 0 (59 tests in 5 suites)

## Phase 2: Foundational — the shared drive tree and its adoption (blocks every story)

- [X] T-R03G0601-003 [P] Write tests first in `Packages/VisualCore/Tests/VisualCoreMathTests/DriveTreeTests.swift`
  (agent A, Swift Testing): on every forest of 1 … 6 nodes (every parent choice among smaller indices or none, every
  sign ±1), `root(of:)`, `depth(of:)`, `sign(of:)` (the product of link signs to the root; roots +1) and
  `followers(of:)` (ascending) equal a brute-force chain walk; `turned(_:node:by:moduli:)` equals moving the node by t
  and each follower f by sign(f) · sign(node) · t modulo `moduli[f]`, others unchanged, for t in −13 … 13; `init?`
  refuses unequal counts, more than 64 nodes, a parent not smaller than its index, a negative parent, a sign other than
  ±1 and a root with sign −1; out-of-range nodes give the documented empty or unchanged result; Moonlit Mechanism's
  direction rule (+1 at an even depth, −1 at an odd one) equals `sign(of:)` of a tree whose every link sign is −1,
  copied into the test as a literal reference. — Verified 2026-12-05: Verified 2026-12-05: DriveTreeTests (11 tests:
  every forest of 1…6 nodes against a brute-force chain walk, turned for t −13…13, refusals, Moonlit's direction
  literal) pass in R03-G06-01.host-math exit 0 (292 VisualCoreMath tests in 33 suites)
- [X] T-R03G0601-004 Write `Packages/VisualCore/Sources/VisualCoreMath/DriveTree.swift` (agent A) following the contract
  ("parent < index or nil; sign ±1, roots +1; at most 64 nodes"), every declaration with `///` docs giving range, cost
  and determinism; no import beyond the module's own. Evidence: `--name host-math -- swift test --package-path
  Packages/VisualCore --filter VisualCoreMathTests`. — Verified 2026-12-05: Verified 2026-12-05: DriveTree.swift
  installed (no import, overflow-free turned); R03-G06-01.host-math exit 0
- [X] T-R03G0601-005 Adopt the shared tree (agent D): `MoonlitMechanismTrain.distance(_:_:)`, `direction(_:_:)` and
  `turned(_:phases:by:)` keep their public signatures and `///` docs and forward to a `DriveTree` built from the gears'
  parents with link sign −1 (`depth(of:)`, `sign(of:)`, and the per-gear loop with `sign(of:)` and each gear's teeth).
  No test file is edited. Evidence: `--name host-adopter -- swift test --package-path Packages/ExperiencesRound02
  --filter MoonlitMechanism`; every pin, golden, regression and solver result unchanged. — Verified 2026-12-05: Verified
  2026-12-05: MoonlitMechanismTrain distance, direction and turned forward to DriveTree (signatures and docs kept, no
  test edited); R03-G06-01.host-adopter exit 0 (283 tests in 29 suites, every pin unchanged)
- [X] T-R03G0601-006 (lead) Update the API baseline (`python3 scripts/check_public_api.py --update`, then `--name api --
  python3 scripts/check_public_api.py`; the diff names only `DriveTree`) and add its row to
  `Packages/VisualCore/README.md`; if Moonlit Mechanism has a package manifest by then, rewrite it
  (`check_package_manifest.py --experience … --write`) in the same commit. — Verified 2026-12-05: Verified 2026-12-05:
  R03-G06-01.api exit 0 (baseline diff names only DriveTree, 10 lines); Packages/VisualCore/README.md row and section
  added; Moonlit Mechanism has no package manifest, none rewritten

## Phase 3: User Story 1 — an exact, versioned lock (P1) 🎯

- [X] T-R03G0601-007 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/GradientLocksmith/CoreTests/GradientLocksmithLevelTests.swift` (agent B):
  - 10 fixed levels (S 3 … 12, 2 … 6 wheels, fixed, free and geared wheels, gears with sign ±1 and a geared-on-geared
    chain, 1 … 12 pins) round-trip byte for byte (sorted keys, LF) and decode only canonical bytes;
  - their fingerprints equal pinned constants ("RECORD" until two host runs agree);
  - at least 14 refusals, each with its `r3-g06.*` reason code: schema 2; an id that is not a slug; sectors 2 and 13; 1
    and 7 wheels; a painting of the wrong length; a hue 12; equal neighbouring sectors (S − 1 and 0 included); a
    periodic painting; a wheel 0 that is not fixed; a fixed wheel with start 1; a start S; no free wheel; a driver on a
    free wheel; a driver not nearer the core; a fixed driver; a chain of 5 links; a sign 0; a pin seam W − 1; a spoke S;
    δ 0 and 12; two pins on one place; pins out of order; 0 and 61 pins; an unmet pin between two fixed wheels; a start
    already open; budget 0 and 61; hold 7. — Verified 2026-12-05: Verified 2026-12-05: GradientLocksmithLevelTests (10
    tests): 10 fixtures round-trip byte for byte, fingerprints pinned after host-core and host-core-b2 agreed
    (implement-log I4), refusals with r3-g06.* codes (five-link chain unbuildable, implement-log I1);
    R03-G06-01.host-core-r2 exit 0 (59 tests in 5 suites)
- [X] T-R03G0601-008 [US1] Write `Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithLevel.swift`
  (agent B) following the contract and the data model ("sectors 3 … 12; wheels 2 … 6, innermost first, wheel 0 fixed, at
  least one free; driver nearer the core, never fixed, chains ≤ 4 links; pins 1 … 60 sorted by seam then spoke, δ 1 …
  11; budget 1 … 60; hold 8"), validating in the order of plan §Fail-closed paths, hues as `HueStep`, the drive tree as
  `DriveTree`, `GradientLocksmithError` conforming to `ReasonCodedError`. Evidence: `--name host-core -- swift test
  --package-path Packages/ExperiencesRound03 --filter GradientLocksmithCoreTests`. — Verified 2026-12-05: Verified
  2026-12-05: GradientLocksmithLevel.swift installed (plan validation order, canonical decoding only, ReasonCodedError);
  R03-G06-01.host-core-r2 exit 0 (59 tests in 5 suites)

## Phase 4: User Story 3 — exact win predicate (P1)

- [X] T-R03G0601-009 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/GradientLocksmith/CoreTests/GradientLocksmithLockTests.swift` (agent B):
  - **Shown hues:** every `shown(level, offsets, wheel, spoke)` equals plain integer `hues[w][((p − r) % S + S) % S]`
    on 3 fixed levels at every offset setting.
  - **Turns:** `turned` equals the brute-force chain walk (sign product) on every free wheel and direction; fixed
    wheels never change; offsets stay in 0 … S − 1.
  - **Judgements:** at least 8 fixed boards, each equal to the independent evaluation (pins with `(inner + δ) % 12`,
    conflicts re-found over all wheel pairs at radial distance 1): an open lock; a pin one step short; all pins lit
    with a seam conflict; a δ-11 wrap; a sign −1 gear; a geared-on-geared chain; a diagonal non-conflict; a fixed
    wheel's seam. The reported reason is the first unmet pin, else the first conflict in `CellGrid.pairs` south-pair
    order.
  - **Prefix form:** `firstViolation(throughWheel: k)` reports only pins and seam places among wheels 0 … k and
    equals the full judgement at k = W − 1; `prefixOffsets` maps a free-wheel prefix to offsets and k.
  - **Text:** `describe(pin:)` names the seam, spoke, demanded δ and both hues with `HueStep.name` and glyph text;
    `describe(wheel:)` names the kind, offset, driver and sign and the shorter-way turns from its start equal to
    `RingTurns.distance` on every offset of S 3 … 12 (spec §Edge Cases "Accessibility"; FR-R03G0601-005).
  - **Hashes:** `readoutHash` of a fixed board and `judgementDigest` of a small level (≤ 4,096 reachable boards) are
    pinned by the "RECORD" rule; the digest is nil above 4,096 boards. — Verified 2026-12-05: Verified 2026-12-05:
    GradientLocksmithLockTests (12 tests): shown hues, turns, judgements and prefix form equal the plain-integer
    evaluation, describe text with RingTurns, readout hash and digest pinned, digest nil above 4,096;
    R03-G06-01.host-core-r2 exit 0 (59 tests in 5 suites)
- [X] T-R03G0601-010 [US3] Write `Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithLock.swift` (agent
  B) following clarifications 1 and 5, using `CellGrid`, `DriveTree`, `HueStep`, `RingTurns` and `StableHash` (`[UInt8]`
  of the canonical data). Evidence: `--name host-core-r2`. — Verified 2026-12-05: Verified 2026-12-05:
  GradientLocksmithLock.swift installed (CellGrid south pairs, DriveTree turns, HueStep.adding, RingTurns.plan in
  describe); R03-G06-01.host-core-r2 exit 0 (59 tests in 5 suites)

## Phase 5: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G0601-011 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/GradientLocksmith/CoreTests/GradientLocksmithPlayTests.swift` (agent C):
  - **Fixed script** of at least 40 actions: exact states and rejections. Every rejection leaves the fingerprint
    unchanged and carries its reason and the cue of spec §Invalid action. Rejections covered: `unknownControl`
    (wheels −1 and W), `badDirection` (0 and 2), `fixedWheel` (the core and another fixed wheel), `gearedWheel` (cue
    `showDriver` naming its driver), `budgetExhausted`, `levelEnded` (turn and commit after `solved` and after
    `failed`), `staleTick`, `nothingToUndo`, `nothingToRedo`. The SHA-256 of the script's state fingerprints, each
    followed by LF, is pinned ("RECORD" until two host runs agree; FR-R03G0601-011 replay).
  - **Acceptance scenarios** US2 AS1–AS4 and US3 AS1–AS2 exactly as written.
  - **Commit outcomes:** `solved`, `blocked(.pinUnmet)`, `blocked(.conflict)`, `failed(.noMovesLeft)` and
    `failed(.impossible)` on a `certifiedImpossible` level; a turn costs 1 move however many wheels it drags, the
    others none; a turn that opens the lock leaves the status `playing` (clarification 2).
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints (offsets of every geared wheel and moves
    included), including undo from `failed`, undo from `solved`, an undone restart, and redo cleared by a new turn and
    by a restart (clarification 4). — Verified 2026-12-05: Verified 2026-12-05: GradientLocksmithPlayTests (16 tests): a
    50-action script with 29 rejections over all 9 reasons, replay chain pinned, US2 AS1-AS4 and US3 AS1-AS2, 13 undo,
    redo and restart cases; R03-G06-01.host-core-r2 exit 0 (59 tests in 5 suites)
- [X] T-R03G0601-012 [US2] [US4] Write `Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithPlay.swift`
  (agent C) following the contract's action rules and the validation order of FR-R03G0601-008; the state fingerprint
  excludes `lastTick`. Evidence: `--name host-core-r3`. — Verified 2026-12-05: Verified 2026-12-05:
  GradientLocksmithPlay.swift installed (FR-R03G0601-008 order, commit-only outcome, fingerprint without lastTick);
  R03-G06-01.host-core-r2 exit 0 (59 tests in 5 suites)

## Phase 6: User Story 5 — puzzle contract (P2)

- [X] T-R03G0601-013 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/GradientLocksmith/CoreTests/GradientLocksmithPuzzleTests.swift` (agent C):
  - moves in fixed order: free wheels in wheel order, each giving +1 then −1;
  - `apply` returns nil for a move naming a wheel that is not free, and drags geared wheels;
  - `isSolved` equals the judgement on every reachable state of a small level;
  - a level whose stated solution does not open the lock is not valid. — Verified 2026-12-05: Verified 2026-12-05:
    GradientLocksmithPuzzleTests (9 tests): move order, nil refusals, geared drag, isSolved equal to the judgement on
    every reachable state, a non-opening witness refused; R03-G06-01.host-core-r2 exit 0 (59 tests in 5 suites)
- [X] T-R03G0601-014 [US5] Write `Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithPuzzle.swift`
  (agent C) with rulesID `r03-g06-gradient-locksmith` and State `LockOffsets`. Evidence: `--name host-core-r4`. —
  Verified 2026-12-05: Verified 2026-12-05: GradientLocksmithPuzzle.swift installed with rulesID
  r03-g06-gradient-locksmith and State LockOffsets; R03-G06-01.host-core-r2 exit 0 (59 tests in 5 suites)
- [X] T-R03G0601-015 [P] [US3] [US5] Write
  `Packages/ExperiencesRound03/GradientLocksmith/CoreTests/GradientLocksmithCounterexampleTests.swift` (agent E):
  - `r03-g06-fx-small`: exactly one of 16 settings opens (offsets 0, 1, 2); start reason `pinUnmet(seam: 0, spoke:
    0)`; `PuzzleValidator.certify` with uniqueness `.goal` gives `valid`, shortest 3; a non-opening witness is
    refused (SC-R03G0601-006);
  - counterexample 1: offset 5 lights the pin but reports `conflict(seam: 0, spoke: 1)`; offset 3 is the only open
    setting, 3 moves away;
  - counterexample 2: an exhaustive `ProductSearch` over its free wheels with the prefix judgement finishes with 0
    solutions and a refutation that `RefutationChecker` accepts; commit with `certifiedImpossible` gives
    `failed(.impossible)` (SC-R03G0601-007);
  - counterexample 3: turning wheel 3 is `gearedWheel`; no turn of wheel 2 alone opens; wheel 1 at offset 3 (wheel 3
    dragged to 3) is the unique open setting of 36, certified with uniqueness `.goal`, shortest 3;
  - every case is also enumerated by plain integers in the test, independent of the kernel. — Verified 2026-12-05:
    Verified 2026-12-05: GradientLocksmithCounterexampleTests (12 tests): fx-small and counterexample 3 certified with
    uniqueness goal and shortest 3, counterexample 1's lit-pin conflict, counterexample 2 refuted by ProductSearch and
    RefutationChecker, every case also enumerated by plain integers; R03-G06-01.host-core-r2 exit 0 (59 tests in 5
    suites)

## Phase 7: Platforms, CI, regression and close

- [X] T-R03G0601-016 Record the pinned fingerprints, readout hash, judgement digest and replay chain after two
  agreeing host runs. Then run the simulator checks, iOS 27.2 first, then iOS 26.5:
  - `--name core-27` and `--name core-26`: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    GradientLocksmithCoreTests`;
  - `--name adopter-27` and `--name adopter-26`: `--package Packages/ExperiencesRound02 --scheme
    ExperiencesRound02-Package --only-testing MoonlitMechanismCoreTests`;
  - `--name math-27` and `--name math-26`: `--package Packages/VisualCore --scheme VisualCore-Package --only-testing
    VisualCoreMathTests/DriveTreeTests`. These cover SC-R03G0601-001, 007 and 008. — Verified 2026-12-05: Verified
    2026-12-05: pins recorded after two agreeing host runs (implement-log I4); core-27 and core-26 (59 tests in 5
    suites, same pins), adopter-27 and adopter-26 (283 Moonlit Mechanism tests in 29 suites), math-27 and math-26
    (DriveTreeTests) all exit 0
- [X] T-R03G0601-017 (lead) Confirm that the `round03-host-tests` job (unfiltered) covers `GradientLocksmithCoreTests`,
  that the round-two host job's filter names `MoonlitMechanism` and its `MoonlitMechanismRegression` step stands, and
  that the VisualCore host job runs `VisualCoreMathTests`; change no filter. Run the covering command locally: `--name
  ci-local`. — Verified 2026-12-05: Verified 2026-12-05: ci.yml line 307 runs swift test --package-path
  Packages/ExperiencesRound03 unfiltered, line 116's round-two filter names MoonlitMechanism and line 215 runs
  MoonlitMechanismRegression, line 97 runs the whole VisualCore package; no filter changed; R03-G06-01.ci-local exit 0
- [X] T-R03G0601-018 (lead) Documented-API check: `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/GradientLocksmith`. The shared tree's own `///` docs are proven by
  `check_public_api.py` ("undocumented: 0"). — Verified 2026-12-05: Verified 2026-12-05: R03-G06-01.documented-api exit
  0; R03-G06-01.api exit 0 (undocumented 0)
- [X] T-R03G0601-019 Run the VisualCore host tests once on the changed sources (`--name baseline-host -- swift test
  --package-path Packages/VisualCore`), the Moonlit Mechanism regression (`--name adopter-regression -- swift test
  --package-path Packages/ExperiencesRound02 --filter MoonlitMechanismRegression`) and the reference regression in two
  chunks (`--name reference-1`, `--name reference-2`). — Verified 2026-12-05: Verified 2026-12-05:
  R03-G06-01.baseline-host, adopter-regression (25 Moonlit Mechanism regression tests), reference-1 and reference-2 exit
  0
- [X] T-R03G0601-020 Docs: update `docs/automatedtesting.md` (the new target, the shared tree, the adoption and their
  commands) and the README (the R03-G06 row, the Moonlit adoption note, the package rows). Then `--name docs -- python3
  scripts/validate_docs.py`. — Verified 2026-12-05: Verified 2026-12-05: docs/automatedtesting.md (drive tree, adoption,
  sixth core target, unreachable limit kept as a guard) and README (R03-G06 row, Moonlit adoption note, package row)
  updated; R03-G06-01.docs exit 0
- [X] T-R03G0601-021 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-05: Verified
  2026-12-05: R03-G06-01.script-tests exit 0, run on their own (ledger tree unchanged)
- [X] T-R03G0601-022 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then `build_catalog.py
  --check` last, seal and record. — Verified 2026-12-05: converge rounds 1-3 appended T-023…T-027, all implemented and
  verified; converge round 4 appended nothing; R03-G06-01.catalog exit 0 last

No `[device]` or `[owner]` task applies: this kernel is pure logic.

## Dependencies and parallel work

001 → 002 → 003 → 004 (A) → {005 (D); 006} → {007 → 008 → 009 → 010 (B); 011 → 012, 013 → 014 (C); 015 (E)}
→ 016 → 017 … 022.

- Agents B, C, D and E code against A's contract while A runs, so all five draft in parallel.
- The lead installs A's files first, then D's, and runs the adopter's pins before B's, C's and E's files.
- No agent builds or commits, and no two agents own the same file.
- The MVP is the shared tree with the adoption and User Stories 1 and 3.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G0601-001, 002, 003 | 007, 008 |
| FR-R03G0601-004 | 008, 010 (HueStep only) |
| FR-R03G0601-005 | 009, 010 (CellGrid, RingTurns) |
| FR-R03G0601-006 | 003, 004, 005, 009, 010 |
| FR-R03G0601-007 | 009, 010, 015 |
| FR-R03G0601-008, 009 | 011, 012 |
| FR-R03G0601-010 | 013, 014, 015 |
| FR-R03G0601-011 | 009, 011, 016 |
| FR-R03G0601-012 | 002, 006, 017 |
| SC-R03G0601-001 … 008 | 003, 005, 007, 009, 011, 013, 015, 016, 017, 019 |

## Phase 8: Convergence

- [X] T-R03G0601-023 Forward `GradientLocksmithLevel.checkID` to the shared `CurriculumText.isSlug(_:maxLength:)`
  instead of its byte-for-byte copy in `Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithLevel.swift`
  per plan: maximal reuse (partial). Acceptance: `--name host-core-c1` (every pin unchanged). — Verified 2026-12-05:
  R03-G06-01.host-core-c1 exit 0: 59 tests in 5 suites pass with every pin unchanged; checkID forwards to
  CurriculumText.isSlug
- [X] T-R03G0601-024 Lift the canonical stored-form encoding (`JSONEncoder` with `.sortedKeys`, then one LF) that five
  games copied into `CanonicalJSON` in `Packages/VisualCore/Sources/VisualCoreSimulation/CanonicalJSON.swift` with tests
  in `Packages/VisualCore/Tests/VisualCoreSimulationTests/CanonicalJSONTests.swift`, the API baseline and the package
  README; `GradientLocksmithLevel.canonicalData()` forwards to it per plan: maximal reuse (partial). Acceptance: `--name
  host-sim-c1`, `--name api-c1`, `--name host-core-c1` (fingerprints unchanged). — Verified 2026-12-05:
  R03-G06-01.host-sim-c1 exit 0 (4 CanonicalJSONTests), api-c1 exit 0 (5831 declarations, +3), host-core-c1 exit 0
  (fingerprints unchanged)
- [X] T-R03G0601-025 Rerun the simulator core checks and the reference chunks on the converged tree: `--name
  core-27-c1`, `--name core-26-c1`, `--name reference-1-c1`, `--name reference-2-c1`, then `--name script-tests-c1` on
  their own. — Verified 2026-12-05: core-27-c1 and core-26-c1 exit 0 (59 tests each), reference-1-c1 and reference-2-c1
  exit 0, script-tests-c1 exit 0 on their own

## Phase 9: Convergence

- [X] T-R03G0601-026 Lift the state digest that six games copied (`JSONEncoder` with `.sortedKeys` and
  `.withoutEscapingSlashes`, no LF, then `StableHash.sha256Hex`, the digest of no bytes if encoding fails) as
  `CanonicalJSON.fingerprint(_:)` in `Packages/VisualCore/Sources/VisualCoreSimulation/CanonicalJSON.swift` with tests,
  the API baseline and the package README; `GradientLocksmithState.fingerprint` in
  `Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithPlay.swift` forwards to it per plan: maximal
  reuse (partial). Acceptance: `--name host-sim-c2`, `--name api-c2`, `--name host-core-c2` (every pin unchanged),
  `--name core-27-c2`, `--name core-26-c2`, `--name reference-1-c2`, `--name reference-2-c2`, then `--name
  script-tests-c2` on their own. — Verified 2026-12-05: host-sim-c2 (6 CanonicalJSONTests), api-c2, host-core-c2b (59
  tests, pins unchanged), core-27-c2 and core-26-c2 (59 each), reference-1-c2, reference-2-c2, script-tests-c2 all exit
  0

## Phase 10: Convergence

- [X] T-R03G0601-027 Lift the snapshot undo and redo bookkeeping that the game plays copy (record pushes the previous
  snapshot and clears redo; undo and redo exchange the current snapshot between the lists; unbounded) as
  `SnapshotHistory<Snapshot>` in `Packages/VisualCore/Sources/VisualCoreSimulation/SnapshotHistory.swift` with tests,
  the API baseline and the package README; `GradientLocksmithPlay` in
  `Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithPlay.swift` forwards to it per plan: maximal
  reuse (partial). Acceptance: `--name host-sim-c3`, `--name api-c3`, `--name host-core-c3` (every pin unchanged),
  `--name core-27-c3`, `--name core-26-c3`, `--name reference-1-c3`, `--name reference-2-c3`, then `--name
  script-tests-c3` on their own. — Verified 2026-12-05: host-sim-c3 (9 tests), api-c3, host-core-c3 (59, pins
  unchanged), core-27-c3 and core-26-c3 (59 each), reference-1-c3, reference-2-c3, script-tests-c3 all exit 0
