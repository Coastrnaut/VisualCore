# Tasks: R03-G18-02 — Wavefront Weaver: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/wavefront-weaver-solver.md](contracts/wavefront-weaver-solver.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G18-02 --name <check> -- <command>`, with
  relative paths only and a new name for every run.
- **Commits:** commit after each task, with explicit paths and no trailers. Push in batches after
  `python3 scripts/prepush_scan.py` passes.
- **Order:** write the tests before the code they prove.
- **Ownership** (plan §Parallel work and ownership; one writer per file, drafts in scratchpad copies, no builds, no
  commits):
  - Lead: the additive `WavefrontWeaverPuzzle.swift` edit (`isBoard`, written first), the README and the documents,
    plus installation, every run, every pin, every tick and every commit. No shared (VisualCore) file changes, so the
    API baseline is untouched.
  - Agent A: `WavefrontWeaverSolver.swift` and `WavefrontWeaverSolverTests.swift`, which also holds the small-level
    fixtures (`WeaveSolverFixtures`: the three counterexample levels and the 20 seeded levels) and the plain
    enumeration count the replay tests use.
  - Agent B: `WavefrontWeaverReplay.swift` and `WavefrontWeaverReplayTests.swift` (no second plain enumeration or
    fixture copy; it uses agent A's `WeaveSolverFixtures` and R03-G18-01's `WeaverFixtures`).
- **Fixtures:** the R03-G18-01 fixtures (`WeaverFixtures` in `WavefrontWeaverTestFixtures.swift`: `fxSmall()`,
  `cxParity()`, `cxCoherence()`, `cxWrap()`, `line()`, `tall()`, `slab()`, `duo()`, `cube()`, `lineLong()`,
  `fixtures()`, `fxSolution`, `state(_:_:)`, `checkPin` and the independent plain evaluation `plainJudge`,
  `plainFirstViolation`, `plainMoves`, `plainApplied`, `plainReachable`, `plainDepths`; internal and read-only), the
  spec's counterexample levels (`r03-g18-cx-strand`, `r03-g18-cx-flag`, `r03-g18-cx-tight`) and the 20 seeded levels
  `r03-g18-sf-01 … 20` (research S7, transcribed into Swift by agent A, budget 30 each), each at most 1,728
  placements.
  - There is no random source in the tests: every "seed" is a fixed literal level (the model drew the `sf-*` levels
    with seed 1802 once; the tests hold the literals).
  - Expected values come from the independent model (spec §Model predictions, research S7,
    `.autonomy/private/lead-scripts/g1802/`); values the model does not give (the replay digest) are pinned by the
    RECORD rule: printed, then pinned by the lead after two agreeing host runs.
  - No placeholder levels, and no generation runs.

## Phase 1: Setup

- [X] T-R03G1802-001 Baseline (lead): record from `git log` that `Packages/ExperiencesRound03/WavefrontWeaver` last
  changed at e715557e3 (R03-G18-01) and `Packages/VisualCore` at 16ecc21af. This feature changes no VisualCore file,
  so `baseline-host` is not rerun on an unchanged tree. — Verified 2026-12-25: git log shows WavefrontWeaver last at e715557e3 and Packages/VisualCore at 16ecc21af; no VisualCore change planned

## Phase 2: Foundational — the board rule (blocks every story)

- [X] T-R03G1802-002 Add `isBoard(_:)` to `Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverPuzzle.swift`
  (lead), additively in an extension, per clarify Q4: true exactly when `positions.count` and `phases.count` equal the
  source count, every position is inside the lattice, on no rock and distinct from the others, every phase lies in
  0 … 11, every anchored source stands on its start cell and every locked source holds its start phase. The puzzle
  body, the field and every R03-G18-01 pin stay unchanged (FR-R03G1802-007). — Verified 2026-12-25: isBoard added additively (70d2807fe); boardRuleAcceptsEveryReachableStateOfFxSmall and boardRuleRefusesEveryBrokenRule pass in host-core-r3 (109/109)

## Phase 3: User Stories 1 and 2 — shortest witness, counts and budget (P1) 🎯

- [X] T-R03G1802-003 [P] [US1] [US2] Write the tests first (agent A) in
  `Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverSolverTests.swift`, with one internal
  `WeaveSolverFixtures` (the `sf-*` and counterexample levels; a plain enumeration `plainCount(_:)` over every
  placement of `domainSizes` counting the full vectors whose `state(_:values:)` exists with no source on a rock,
  all cells distinct and `WeaverFixtures.plainJudge` equal to `woven`, on small levels — at most 65,536 placements;
  the independent breadth-first depth from `WeaverFixtures.plainDepths`) that the replay tests reuse:
  - `isBoard` accepts the start, the target and every state of `plainReachable` on fx-small, and refuses a wrong list
    length, a cell outside the lattice, a cell on a rock, two sources on one cell, phase −1 or 12, a moved anchored
    source and a turned locked phase;
  - on every R03-G18-01 fixture, the 3 counterexamples and the 20 `sf-*` levels: result kind, move count, solution
    count, search work, discovered states and certificate entries equal spec §Model predictions and research S7
    (SC-001); the solution count equals `plainCount` on every small level (SC-002); the move count equals the plain
    breadth-first depth of the nearest woven state;
  - every witness's moves are accepted one by one by `WavefrontWeaverPuzzle.apply` from the start and end at the
    target (FR-004); the target's `physicalJudge` is `woven`;
  - acceptance scenarios: fx-small gives s1 +y, s1 +y, s1 +1, s1 +1, target `fxSolution`, 1 solution, work 253 + 227,
    233 entries; `line` gives s0 +1 ×4; `duo` gives 7 moves (s0 +y, s0 +1 ×3, s1 −x, s1 −z, s1 +1) and 14 solutions;
  - counterexamples (SC-008): `cx-strand` gives `stranded(solutionCount: 1, reachable: 1, work: 5)` with a 3-entry
    certificate; `cx-flag` gives s0 −1 with `contradictsFlag` true; `cx-tight` gives the 4-turn witness over its
    budget of 3;
  - budget cases (SC-003): fx-small gives `undecided(work: b)` at budgets 100, 253 and 479, and `solved` with work
    480 at 480 and at the default; a woven board start (fx-small from `fxSolution`) gives `trivial` with 0 moves and 1
    state;
  - at least 4 refusals carry `r3-g18.solver` (FR-011): budget 0, budget 100,000,001, a start with a wrong list
    length and a start with a moved anchored source (budget checked first when both are wrong);
  - `contradictsFlag` is false for every solved witness of a level not flagged `certifiedImpossible`. — Verified 2026-12-25: WavefrontWeaverSolverTests (22 tests, 33 levels against the plain count, plain breadth-first depth and the model) pass in host-core-r3
- [X] T-R03G1802-004 [US1] [US2] Write `Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverSolver.swift`
  (agent A) per the contract and research S1, S2, S4, S5, S6:
  - `ProductSearch.run` over `WavefrontWeaverField.domainSizes(level)` with `firstViolation` on every prefix, keep
    limit 65,536 (else certificate nil); unfinished → `undecided(work)`; 0 solutions → `unsolvable`;
  - the remaining budget to `PuzzleShortestPath.search` over the internal `PackedWeavePuzzle` (a `UInt64` state, 10
    bits per source: cell index x fastest in 6 bits, phase in 4 bits; moves and apply decode, delegate to
    `WavefrontWeaverField.moves` and `applied`, encode) with goal `physicalJudge == woven`; remainder 0 →
    `undecided`; exhausted → `stranded`; the target re-judged by `physicalJudge`, else `undecided`;
  - the contrast by `PuzzleContrast.first` over `WavefrontWeaverPuzzle` with the physical judgement;
  - default budget 4,000,000, maximum 100,000,000; a non-budget refusal of a shared step maps to `undecided`;
  - `WeaveWitness` and `WeaveContrast` with public memberwise initializers (contract). Evidence: `--name host-core --
    swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverCoreTests`; the R03-G18-01 pins hold
    in the same run. — Verified 2026-12-25: WavefrontWeaverSolver installed; host-core and -r2 108/109 (only the RECORD pin), host-core-r3 109/109

## Phase 4: User Stories 3 and 4 — proof and rejection case (P1)

- [X] T-R03G1802-005 [P] [US3] [US4] Write the tests first (agent B) in
  `Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverReplayTests.swift`, using
  `WeaveSolverFixtures` and `WeaverFixtures` (no own plain enumeration):
  - every certificate of the small levels (and of `cube` and `cx-strand`) is accepted by `verifyCertificate`, which
    returns the plain count; `tall`, `slab`, `cube` and `cx-parity` are proven 0 and `duo` 14 (SC-004);
  - tampered certificates are refused (at least 3): a dead end whose prefix does not violate its named constraint, a
    gap (one entry dropped), a listed solution that does not weave, and wrong domain sizes;
  - every contrast is listed by `moves(in:)`, is the first listed move from the target, and its reason equals
    `physicalJudge` after it; where the witness moves + 1 ≤ budget and the level is not flagged, the witness actions,
    the contrast as one action and a commit give exactly a failed commit with that reason (SC-005); on fx-small the
    contrast is s0 +x with `unwoven:0,1,2:`, on `cx-coherence` s0 +1 with `unwoven:0:`;
  - `verify` is true for every witness within budget, and false for a dropped move, a target one phase off, a witness
    over the budget (`cx-tight`) and a flagged level (`cx-flag`) (FR-009). — Verified 2026-12-25: certificate, tamper, contrast and verify tests of WavefrontWeaverReplayTests pass in host-core-r3
- [X] T-R03G1802-006 [US3] [US4] Write `Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverReplay.swift`
  (agent B) per the contract: `actions(for:in:)` (move i → `.move(source: sourceID, axis: axis.rawValue, tick: i)` or
  `.turn(source: sourceID, direction: ±1, tick: i)`, then `.commit(tick: n + 1)`), `verify` (board, puzzle replay,
  physical judgement, move count and play replay) and `verifyCertificate` through `RefutationChecker.verify` with
  `WavefrontWeaverField.violates` per named constraint and `state(_:values:)` plus `firstViolation` for solutions,
  never the solver. Evidence: `--name host-core-r2`. — Verified 2026-12-25: WavefrontWeaverReplay installed; host-core-r2 and -r3

## Phase 5: User Story 5 — replay digest and pipeline (P2)

- [X] T-R03G1802-007 [US5] Add the replay-digest and pipeline tests to `WavefrontWeaverReplayTests.swift` (agent B),
  and `digest` and `pipelineParts` to `WavefrontWeaverReplay.swift`:
  - the digest of the spec's 23-action list on `r03-g18-fx-small` is pinned by the RECORD rule, and each action's
    accept or refusal kind, state and step count equal the list (FR-010);
  - `anchoredSource`: on `r03-g18-line`, move s0 +x at tick 0 is refused and the fingerprint is unchanged;
  - one changed action (action 7 with +x) changes the digest;
  - the digest equals `FingerprintChain.digest(_:)` of the fingerprints collected by hand;
  - `PuzzleValidator.certify`, given the start and the witness moves, reports `valid` with shortest equal to the move
    count on every small solvable level with a unique placement that is not flagged, at least 5 (SC-007);
  - `pipelineParts` gives (moves, move count, work) (FR-012). Evidence: `--name host-core-r3`. — Verified 2026-12-25: the 23-action digest printed alike by host-core and host-core-r2 (42cbc6ae…), pinned; anchoredSource on line; host-core-r3 109/109

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G1802-008 Simulators, as a parallel pair (SC-006): `--name core-27` and `core-26`, each `python3
  scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2|sim-26.5 --action test --only-testing WavefrontWeaverCoreTests`; the digest pin holds on both. — Verified 2026-12-25: core-27 and core-26 exit=0 (109 tests each, incl. the pinned digest)
- [X] T-R03G1802-009 (lead) Run `--name documented-api -- python3 scripts/check_documented_api.py --sources
  Packages/ExperiencesRound03/WavefrontWeaver`, confirm the CI round-three group filter names `WavefrontWeaver` (group
  c), run the CI mirror of that group (`--name ci-mirror-c`, under 540 s), and `--name api -- python3
  scripts/check_public_api.py` (no baseline change). — Verified 2026-12-25: documented-api exit=0, CI filter group c names WavefrontWeaver, ci-mirror-c exit=0, api exit=0 (no baseline change)
- [X] T-R03G1802-010 Run the reference regression in two chunks (`reference-1`, `reference-2`) and the script tests on
  their own in three parts (`script-tests-a/b/c`). — Verified 2026-12-25: reference-1 and reference-2 exit=0; script-tests-a, -b and -c exit=0 (run alone)
- [X] T-R03G1802-011 Docs: the Wavefront Weaver solver's lessons and commands in `docs/automatedtesting.md`, research
  §Tuning (including the measured host memory of the largest walk) and the R03-G18 row of `README.md`; then `--name
  docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-25: testing doc lesson, research Tuning (walk memory by arithmetic: 3,512 states, about 140 KB) and the README R03-G18 row written; docs exit=0
- [X] T-R03G1802-012 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record. — Verified 2026-12-25: converge round 1 appended nothing (tasks.md unchanged); catalog exit=0 last

No `[device]` or `[owner]` task applies, because this feature is pure logic. No device assertion exists before
ImplementationLock-100; device evidence for R03-G18 is scheduled in the D1 → D3 campaign after the round lock.

## Dependencies and parallel work

001 → 002 (lead) → {003 → 004 (A); 005 → 006 → 007 (B)} → 008 … 012.

Agents A and B draft in parallel against the contract, because each depends only on the contract's signatures and
the board rule. The lead installs in order: the board rule, A, B. No agent builds or commits, and no two agents share
a file. The MVP is the board rule with User Stories 1 and 2.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G1802-001, 002, 003, 004, 005, 006 | 003, 004 |
| FR-R03G1802-007 | 002, 003 |
| FR-R03G1802-008 | 004, 005 |
| FR-R03G1802-009 | 005, 006 |
| FR-R03G1802-010, 012 | 007 |
| FR-R03G1802-011 | 003, 004 |
| SC-R03G1802-001 … 003, 008 | 003, 004, 009 |
| SC-R03G1802-004, 005 | 005, 006 |
| SC-R03G1802-006, 007 | 007, 008 |

## Analyze amendments (2026-12-25)

- **U4 (MEDIUM, resolved):** `WeaverFixtures.plainJudge` judges targets and forbidden cells only, not constraint 0 (a
  source on a rock or two sources on one cell); T-R03G1802-003's plain count now also requires a legal placement.
- **U5 (MEDIUM, resolved):** `WavefrontWeaverField.sourceID` returns `String?`; the contract now says
  `actions(for:in:)` gives an empty list for an unknown source (never on a board), so `verify` is false.
- **A2 (LOW, resolved):** the contract now states that a `WeaveMove.turn(DialTurn)` maps to the action's source by
  `DialTurn.control` (the source index) and to its direction by `DialTurn.direction`.
- **S1 (stale assumption, verify at the first host run):** the budget boundary (fx-small `undecided` at 479, `solved`
  at 480) and the 227 states assume `PuzzleShortestPath`'s `explored` counts the discovered states, the start
  included, as in R03-G12-02.
- **S2 (stale assumption, verify at the first host run):** the 20 seeded levels were drawn by the model without the
  Swift loader; agent A builds each through `WavefrontWeaverLevel`'s initializer, and a refused level is investigated
  and replaced from the model with seed 1802, never skipped silently.
- **S3 (stale assumption, measure in T-R03G1802-011):** the ≈ 40 bytes per discovered state is arithmetic only.
- Checked against the committed code: no public-name collision for `Weave*` or `WavefrontWeaverSolver`/`Replay`; CI
  round-three group c already filters `WavefrontWeaver`; the shared signatures match the plan. No blocker;
  constitution principles I–XIII pass; requirement coverage 100%.
