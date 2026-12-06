# Tasks: R03-G07-01 — Bessel Fountain: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/bessel-fountain-core.md](contracts/bessel-fountain-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G07-01 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove. Nothing is installed in the working tree while an evidence
  chain runs; agents draft in a scratchpad copy.
- **Ownership (one writer per file, plan §Parallel work and ownership):**
  - Agent A: `DrumModes.swift` and `DrumModesTests.swift`.
  - Agent B: the Level and Basin files and their tests, against the contract.
  - Agent C: the Play and Puzzle files and their tests, against the contract.
  - Agent D: `BesselFountainCounterexampleTests.swift` (fixture, counterexamples, prefix search, digests).
  - The lead: Package.swift, the API baseline, the READMEs, the documents, installation, every run, every pin, every
    tick and every commit.
- **Fixtures:** fixed levels written in Swift; no random source (the catalogue's golden seed `0959d641f3bd` is first
  used by the level compiler of R03-G07-03). Pins stay "RECORD" until two host runs agree.

## Phase 1: Setup

- [X] T-R03G0701-001 Baseline: record the last VisualCore host-full run and the X-R03-G06 follow-through check that
  covered the later VisualCore test change (`X-R03-G06.followthrough-catalog`) with `git log` on `Packages/VisualCore`;
  no baseline rerun on an unchanged commit. — Verified 2026-12-06: Packages/VisualCore sources last changed at 2efef7100 (2026-12-06T08:32Z), before X-R03-G06.visualcore-host exit 0 (2026-12-06T10:57Z); the later VisualCore test edits are covered by X-R03-G06.followthrough-catalog exit 0; no baseline rerun
- [X] T-R03G0701-002 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `BesselFountainCore`, the target `BesselFountainCore` (path `BesselFountain/Core`, depending on VisualCoreMath and
  VisualCoreSimulation) and the test target `BesselFountainCoreTests` (path `BesselFountain/CoreTests`), with an
  "R03-G07-01" comment. Proven by `host-core`. — Verified 2026-12-06: Verified 2026-12-06: R03-G07-01.host-core exit 0 (57 BesselFountainCoreTests in 5 suites passed) builds the new targets

## Phase 2: Foundational — the shared drum-mode table (blocks every story)

- [X] T-R03G0701-003 [P] Write tests first in `Packages/VisualCore/Tests/VisualCoreMathTests/DrumModesTests.swift`
  (agent A, Swift Testing): every one of the 195 entries of `shape(rings:mode:)` for R ∈ {8, 12, 16}, n ∈ 1 … 5
  equals round-half-away-from-zero of 1,024 · J₀(j₀,ₙ k / R) from the power series Σ (−x²/4)ᵐ / (m!)² in `Double`
  (terms until below 10⁻¹⁸), with every unrounded value at least 10⁻⁶ from a rounding boundary; the R = 8 rows equal
  the spec's fixture table literally; every row starts at 1,024 and ends at 0; `zeros` equal the five listed
  constants and J₀ at each is within 10⁻¹² of 0; `profile(rings:terms:)` equals a plain loop on the fixture's and the
  counterexamples' settings and returns nil for rings 10 and modes 0 and 6; `peak` is |shape| and nil outside. — Verified 2026-12-06: Verified 2026-12-06: DrumModesTests (8 tests, all 195 entries against the J0 series) passed in R03-G07-01.host-math exit 0
- [X] T-R03G0701-004 Write `Packages/VisualCore/Sources/VisualCoreMath/DrumModes.swift` (agent A) following the
  contract ("ringCounts [8, 12, 16]; modes 1 … 5; scale 1,024; 195 integer literals"), every declaration with `///`
  docs giving range, cost and determinism; no import beyond the module's own. Evidence: `--name host-math -- swift
  test --package-path Packages/VisualCore --filter VisualCoreMathTests`. — Verified 2026-12-06: Verified 2026-12-06: R03-G07-01.host-math exit 0 (305 VisualCoreMath tests, DrumModesTests suite passed)
- [X] T-R03G0701-005 (lead) Update the API baseline (`python3 scripts/check_public_api.py --update`, then `--name api
  -- python3 scripts/check_public_api.py`; the diff names only `DrumModes` and `DrumTerm`) and add their row to
  `Packages/VisualCore/README.md`. — Verified 2026-12-06: Verified 2026-12-06: baseline +10 lines, DrumModes and DrumTerm only; R03-G07-01.api exit 0; README row and Drum modes paragraph added

## Phase 3: User Story 1 — an exact, versioned basin (P1) 🎯

- [X] T-R03G0701-006 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/BesselFountain/CoreTests/BesselFountainLevelTests.swift` (agent B):
  - 10 fixed levels (R 8, 12 and 16; 1 … 4 slots of every kind; L 1 … 3; pumps 1 … 12; 1 … 5 crowns; 0 … 3 lids)
    round-trip byte for byte (`CanonicalJSON`) and decode only canonical bytes;
  - their fingerprints equal pinned constants ("RECORD" until two host runs agree);
  - at least 14 refusals, each with its `r3-g07.*` reason code, at least one per bullet of spec §Impossible states:
    schema 2; an id that is not a slug; rings 10; limit 0 and 4; pump 0 and 13; 0 and 5 slots; a mode 6; modes not
    increasing; a full slot with one mode; an amplitude slot with two; a start mode not in the list; a start level of
    L + 1; no adjustable slot; a start overrunning the pump; a crown ring R + 1; low above high; a value 12,289; two
    crowns on one ring; crowns out of order; no crown; a lid with first after last; 9 lids; lids out of order; a crown
    on the rim excluding 0; a lid over the rim with ceiling 0; more than 1,000,000 settings; a start already risen;
    budget 0 and 61; hold 7. — Verified 2026-12-06: Verified 2026-12-06: BesselFountainLevelTests (10 tests, 10 fixtures pinned, 51 refusals) in R03-G07-01.host-core exit 0
- [X] T-R03G0701-007 [US1] Write `Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainLevel.swift` (agent B)
  following the contract and the data model ("rings 8, 12 or 16; limit 1 … 3; pump 1 … 12; slots 1 … 4, at least one
  not fixed; modes strictly increasing in 1 … 5; crowns 1 … R + 1 sorted by ring, one per ring; lids 0 … 8 sorted by
  first, then last; budget 1 … 60; hold 6"), validating in the order of plan §Fail-closed paths, encoding with
  `CanonicalJSON`, the id with `CurriculumText.isSlug`, `BesselFountainError` conforming to `ReasonCodedError`.
  Evidence: `--name host-core -- swift test --package-path Packages/ExperiencesRound03 --filter
  BesselFountainCoreTests`. — Verified 2026-12-06: Verified 2026-12-06: R03-G07-01.host-core exit 0 (57 BesselFountainCoreTests in 5 suites passed)

## Phase 4: User Story 3 — exact win predicate (P1)

- [X] T-R03G0701-008 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/BesselFountain/CoreTests/BesselFountainBasinTests.swift` (agent B):
  - **Heights:** `heights` equals a plain loop over the table on every setting of 3 fixed levels.
  - **Judgements:** at least 8 fixed boards, each equal to the independent evaluation (crowns and lids re-checked over
    all rings): rising; a crown one unit short; every crown passed with a lid touched; a negative level; a fixed slot
    in a crown; a lid touched exactly at its ceiling; one board each on R 8, 12 and 16. The reported reason is the
    first unmet crown in ring order, else the first lid contact in lid, then ring order.
  - **Prefix form:** on every partial assignment of 3 small levels, `firstViolation(assigned:)` reports a violation
    only when brute force over every completion finds none that avoids it (soundness), equals the exact judgement's
    first violation when nothing is unknown, and `violates(…, constraint:)` agrees with it per constraint;
    `assigned(prefix:)` maps search values to terms in the order of `domain(slot:)`.
  - **Text:** `describe(slot:)` names the kind, mode, level and the fewest mode-dial steps from the start equal to
    `RingTurns.distance` over the allowed list; `describe(crown:)` names the ring, the window and the height.
  - **Hashes:** `readoutHash` of a fixed board and `judgementDigest` of `r03-g07-fx-small` (63 boards) are pinned by
    the "RECORD" rule; the digest is nil above 4,096 boards. — Verified 2026-12-06: Verified 2026-12-06: BesselFountainBasinTests (11 tests, readout hash and 63-board digest pinned) in R03-G07-01.host-core-r2 exit 0
- [X] T-R03G0701-009 [US3] Write `Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainBasin.swift` (agent B)
  using `DrumModes`, `RingTurns` and `StableHash`. Evidence: `--name host-core-r2`. — Verified 2026-12-06: Verified 2026-12-06: R03-G07-01.host-core-r2 exit 0 (57 BesselFountainCoreTests in 5 suites passed); its step check forwards to BesselFountainPlay.stepped

## Phase 5: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G0701-010 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/BesselFountain/CoreTests/BesselFountainPlayTests.swift` (agent C):
  - **Fixed script** of at least 40 actions: exact states and rejections. Every rejection leaves the fingerprint
    unchanged and carries its reason and the cue of spec §Invalid action. Rejections covered: `unknownControl`
    (slots −1 and 4), `badDirection` (0 and 2), `fixedSlot`, `modeLocked`, `levelLimit`, `pumpOverrun`,
    `budgetExhausted`, `levelEnded` (step and commit after `solved` and after `failed`), `staleTick`,
    `nothingToUndo`, `nothingToRedo`. The SHA-256 of the script's state fingerprints, each followed by LF, is pinned
    ("RECORD" until two host runs agree; FR-R03G0701-011 replay).
  - **Acceptance scenarios** US2 AS1–AS4 and US3 AS1–AS2 exactly as written.
  - **Commit outcomes:** `solved`, `blocked(.crownUnmet)`, `blocked(.lidContact)`, `failed(.noMovesLeft)` and
    `failed(.impossible)` on a `certifiedImpossible` level; a step costs 1 move, the others none; a step that raises
    the fountain leaves the status `playing` (clarification 1); a step after a blocked commit returns to `playing`.
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints, including undo from `failed`, undo from
    `solved`, undo of a wrapping mode step, an undone restart, and redo cleared by a new step and by a restart
    (clarification 3). — Verified 2026-12-06: Verified 2026-12-06: BesselFountainPlayTests (17 tests, 55-action script, chain pinned) in R03-G07-01.host-core-r3 exit 0
- [X] T-R03G0701-011 [US2] [US4] Write `Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainPlay.swift`
  (agent C) following the contract's action rules and the validation order of FR-R03G0701-008; undo and redo through
  `SnapshotHistory`; the state fingerprint through `CanonicalJSON.fingerprint`, excluding `lastTick`. Evidence:
  `--name host-core-r3`. — Verified 2026-12-06: Verified 2026-12-06: R03-G07-01.host-core-r3 exit 0 (57 BesselFountainCoreTests in 5 suites passed)

## Phase 6: User Story 5 — puzzle contract (P2)

- [X] T-R03G0701-012 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/BesselFountain/CoreTests/BesselFountainPuzzleTests.swift` (agent C):
  - moves in fixed order: adjustable slots ascending; mode +1, mode −1 (full only), level +1, level −1;
  - `apply` returns nil exactly where `BesselFountainPlay.stepped` refuses (fixed slot, locked mode, ±L, pump);
  - `isSolved` equals the judgement on every reachable state of the fixture;
  - `PuzzleValidator.certify` with uniqueness `.goal` gives `valid`, shortest 3 on `r03-g07-fx-small`, and refuses a
    non-rising witness. — Verified 2026-12-06: Verified 2026-12-06: BesselFountainPuzzleTests (8 tests, certify valid shortest 3) in R03-G07-01.host-core-r4 exit 0
- [X] T-R03G0701-013 [US5] Write `Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainPuzzle.swift` (agent C)
  with rulesID `r03-g07-bessel-fountain` and State `FountainSetting`. Evidence: `--name host-core-r4`. — Verified 2026-12-06: Verified 2026-12-06: R03-G07-01.host-core-r4 exit 0 (57 BesselFountainCoreTests in 5 suites passed)
- [X] T-R03G0701-014 [P] [US3] [US5] Write
  `Packages/ExperiencesRound03/BesselFountain/CoreTests/BesselFountainCounterexampleTests.swift` (agent D):
  - `r03-g07-fx-small`: exactly one of 63 settings rises (slot 0 mode 3 level +1, slot 1 level −1, heights 0, −160,
    −458, −528, −193, 343, 658, 499, 0); start reason `crownUnmet(ring: 3)`; fewest moves 3 by BFS;
  - counterexample 1: one level step reports `lidContact(lid: 0, ring: 2)`; mode 2 at level +1 is the only rising
    setting of 10, 2 moves away;
  - counterexample 2: an exhaustive `ProductSearch` over its two adjustable slots with the prefix judgement finishes
    with 0 solutions and a refutation that `RefutationChecker` accepts; all 13 settings refuted by plain integers;
    commit with `certifiedImpossible` gives `failed(.impossible)` (SC-R03G0701-007);
  - counterexample 3: slot 1 at level 3 reports `crownUnmet(ring: 6)` with 2,058 and every raising step is
    `pumpOverrun`; slot 0 mode 3 level +2 with slot 1 level +1 is the unique rising setting of 75, certified with
    uniqueness `.goal`, shortest 4 (SC-R03G0701-006). — Verified 2026-12-06: Verified 2026-12-06: BesselFountainCounterexampleTests (11 tests: fx-small, CX1 lid, CX2 refuted, CX3 greedy) in R03-G07-01.host-core-r4 exit 0

## Phase 7: Platforms, CI, regression and close

- [X] T-R03G0701-015 Record the pinned fingerprints, readout hash, judgement digest and replay chain after two
  agreeing host runs. Then run the simulator checks, iOS 27.2 first, then iOS 26.5:
  - `--name core-27` and `--name core-26`: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    BesselFountainCoreTests`;
  - `--name math-27` and `--name math-26`: `--package Packages/VisualCore --scheme VisualCore-Package --only-testing
    VisualCoreMathTests/DrumModesTests`. — Verified 2026-12-06: Verified 2026-12-06: pins from two agreeing host runs (three also predicted by agent B's model); R03-G07-01.core-27, core-26 (59 test lines each), math-27, math-26 (DrumModesTests) exit 0
- [X] T-R03G0701-016 (lead) Confirm that the `round03-host-tests` job (unfiltered) covers `BesselFountainCoreTests` and
  that the VisualCore host job runs `VisualCoreMathTests`; change no filter. Run the covering command locally: `--name
  ci-local -- swift test --package-path Packages/ExperiencesRound03`. — Verified 2026-12-06: Verified 2026-12-06: ci.yml round03-host-tests runs swift test --package-path Packages/ExperiencesRound03 unfiltered and host-tests runs Packages/VisualCore; no filter changed; the unfiltered local run (ci-local) hit its 560 s limit beside the reference run, so it ran as two halves covering every round-three game: R03-G07-01.ci-local-a and ci-local-b exit 0
- [X] T-R03G0701-017 (lead) Documented-API check: `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/BesselFountain`. The shared table's own `///` docs are proven by `api`. — Verified 2026-12-06: Verified 2026-12-06: R03-G07-01.documented-api exit 0
- [X] T-R03G0701-018 Run the VisualCore host tests once on the changed sources (`--name baseline-host -- swift test
  --package-path Packages/VisualCore`) and the reference regression in two chunks (`--name reference-1`, `--name
  reference-2`). — Verified 2026-12-06: Verified 2026-12-06: R03-G07-01.baseline-host, reference-1 and reference-2 exit 0
- [X] T-R03G0701-019 Docs: update `docs/automatedtesting.md` (the new target, the shared table and their commands) and
  the README (the R03-G07 row, the package rows). Then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-06: Verified 2026-12-06: docs/automatedtesting.md lesson and Last updated line, README R03-G07 row and package row; R03-G07-01.docs-r2 exit 0
- [X] T-R03G0701-020 Run the script tests on their own: `--name script-tests -- python3 scripts/test_scripts.py`. — Verified 2026-12-06: Verified 2026-12-06: R03-G07-01.script-tests exit 0, run alone
- [X] T-R03G0701-021 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then `build_catalog.py
  --check` last (`--name catalog`), seal and record the gate. — Verified 2026-12-06: Verified 2026-12-06: converge round 1 appended T-022, T-023; round 2 appended T-024; round 3 appended nothing; R03-G07-01.catalog exit 0 last

No `[device]` or `[owner]` task applies: this kernel is pure logic.

## Dependencies and parallel work

001 → 002 → 003 → 004 (A) → 005 → {006 → 007 → 008 → 009 (B); 010 → 011, 012 → 013 (C); 014 (D)} → 015 → 016 … 021.

- Agents B, C and D code against A's contract while A runs, so all four draft in parallel.
- The lead installs A's files first and runs `host-math` before B's, C's and D's files.
- No agent builds or commits, and no two agents own the same file.
- The MVP is the shared table and User Stories 1 and 3.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G0701-001, 002, 003 | 006, 007 |
| FR-R03G0701-004 | 003, 004, 008, 009 |
| FR-R03G0701-005 | 007, 008, 009 (CurriculumText, CanonicalJSON, RingTurns) |
| FR-R03G0701-006 | 008, 009, 010, 011 |
| FR-R03G0701-007 | 008, 009, 014 |
| FR-R03G0701-008, 009 | 010, 011 |
| FR-R03G0701-010 | 012, 013, 014 |
| FR-R03G0701-011 | 008, 010, 015 |
| FR-R03G0701-012 | 002, 005, 016 |
| SC-R03G0701-001 … 008 | 003, 006, 008, 010, 012, 014, 015, 016, 018 |

## Phase 8: Convergence

- [X] T-R03G0701-022 Lift the bounded breadth-first digest walk (start board, successors in move order, one
  LF-terminated line per board, nil above the limit, `StableHash.sha256Hex` of the text) into VisualCoreSimulation
  with `///` docs and tests, and adopt it in `BesselFountainBasin.judgementDigest`,
  `GradientLocksmithLock.judgementDigest` and `ColorAlchemySpiresField.judgementDigest` with every pinned digest
  unchanged; API baseline, VisualCore README, host and simulator evidence of the three games per Constitution XIII
  and the owner reuse ruling of 2026-12-03 (partial) — Verified 2026-12-06: Verified 2026-12-06: ReachableDigest in VisualCoreMath (4 tests against a literal copy of the old loop); R03-G07-01.host-math-c1, adopt-host (Bessel Fountain, Gradient Locksmith, Color Alchemy Spires cores, pinned digests unchanged), adopt-27, adopt-26, reach-27, reach-26, api-c1, manifests-c1, manifests-c1-cas, docs-c1 exit 0
- [X] T-R03G0701-023 Record `FountainCue.init(reason:)`, `ActionRejected.init(reason:)`, `FountainStatus.canonicalText`
  and the `Error` conformance of `FountainRejectReason` in `contracts/bessel-fountain-core.md` per contract (unrequested) — Verified 2026-12-06: Verified 2026-12-06: the four declarations recorded in contracts/bessel-fountain-core.md; R03-G07-01.docs-c1 exit 0

## Phase 9: Convergence

- [X] T-R03G0701-024 Name the shared `ReachableDigest` (and its adoption by Gradient Locksmith and Color Alchemy Spires
  with digests unchanged) in the R03-G07-01 lesson of `docs/automatedtesting.md` and the R03-G07 row of `README.md`,
  then `--name docs-c2 -- python3 scripts/validate_docs.py` per T-R03G0701-019 (partial) — Verified 2026-12-06: Verified 2026-12-06: lesson and README row name ReachableDigest and its adoption; R03-G07-01.docs-c2 exit 0
