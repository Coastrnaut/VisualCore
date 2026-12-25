# Tasks: R03-G19-02 — Pendulum Timeglass: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/solver.md](contracts/solver.md), [quickstart.md](quickstart.md), [checklists/solver.md](checklists/solver.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G19-02 --name <check> -- <command>`, with
  relative paths only and a new name for every run. Each task names its checks after "Check:".
- **Commits:** commit after each task, with explicit paths (never `git commit -a`; `tick_task` is given the task's
  paths) and no trailers. Push in batches (the owner's CI-capacity rule, as R03-G18-02: a push every gate or about
  30 minutes, never one per commit) after `python3 scripts/prepush_scan.py` passes.
- **Order:** write the tests before the code they prove; the lead installs agent files in the order board rule, A, B.
- **Ownership** (plan §File ownership; one writer per file, drafts in scratchpad copies, no builds, no commits):
  - Lead: the additive `PendulumTimeglassPuzzle.swift` edit (`isBoard`, written first) and its test in the existing
    `PendulumTimeglassPuzzleTests.swift`, the README and the documents, plus installation, every run, every pin, every
    tick and every commit. No shared (VisualCore) file changes, so the API baseline is untouched.
  - Agent A: `PendulumTimeglassSolver.swift` and `PendulumTimeglassSolverTests.swift`, which also holds the solver's
    own fixtures (`TimeglassSolverFixtures`: `cxFlag()`, `cxStill()`, the 20 seeded levels `sf(_:)` and the model
    table) and the plain enumeration count the replay tests reuse.
  - Agent B: `PendulumTimeglassReplay.swift` and `PendulumTimeglassReplayTests.swift` (no second plain enumeration or
    fixture copy; it uses agent A's `TimeglassSolverFixtures` and R03-G19-01's `TimeglassFixtures`).
- **Fixtures:** the R03-G19-01 fixtures (`TimeglassFixtures` in `PendulumTimeglassTestFixtures.swift`: `fxSmall()`,
  `cxSwap()`, `cxRepeat()`, `cxAfter()`, `solo()`, `pair()`, `locked()`, `quad()`, `wide()`, `tight()`, `fixtures()`,
  `fxSolution`, `schedule(_:)`, `checkPin` and the independent plain evaluation `plainJudge`, `plainVerdict`,
  `plainToggles`, `plainToggled`, `plainAllSchedules`, `plainSchedule`, `plainReachable`, `plainDepths`,
  `plainFirstViolation`; internal and read-only), the spec's counterexample levels `r03-g19-cx-flag` (the data of
  cx-after with `certifiedImpossible` true; model fingerprint `7193158d…`) and `r03-g19-cx-still` (width 9, loop 2,
  horizon 9, window 3 … 7, budget 4, one pendulum (4, 3, −2, −1, 2), empty start; model fingerprint `c7c62cb2…`),
  and the 20 seeded levels `r03-g19-sf-01 … 20` (spec §Model predictions, transcribed into Swift by agent A with the
  budgets listed there), each at most 4,096 schedules (quad 65,536).
  - **Fixture API** (binding for agent B; agent A writes it in `PendulumTimeglassSolverTests.swift`, internal, in
    the style of R03-G18-02's `WeaveSolverFixtures` and R03-G19-01's `TimeglassFixtures`, with
    `typealias E = PendulumTimeglassError`):
    - `enum TimeglassSolverFixtures`;
    - `static func cxFlag() throws(PendulumTimeglassError) -> PendulumTimeglassLevel` and `cxStill()` (same
      signature), built through the level initializer like `TimeglassFixtures.cxAfter()`;
    - `static func sf(_ n: Int) throws(PendulumTimeglassError) -> PendulumTimeglassLevel` for n in 1 … 20 (id
      `r03-g19-sf-<nn>`, two digits; any other n is a test bug, `preconditionFailure`);
    - `static func smallLevels() throws(PendulumTimeglassError) -> [PendulumTimeglassLevel]`: the 31 levels of
      the model table in its order (the nine fixed levels but `wide`, cx-flag, cx-still, sf-01 … 20);
    - `static func plainCount(_ level: PendulumTimeglassLevel) -> Int`: schedules of `plainAllSchedules` whose
      `TimeglassFixtures.plainJudge` reads `synced:<tick>`;
    - `static func rows() -> [TimeglassModelRow]` with the file-scope
      `struct TimeglassModelRow: Sendable { let id: String; let kind: String; let toggles: [String]; let solutions:
      Int; let work: Int; let entries: Int; let deadEnds: [Int]?; let target: String?; let contrast: String? }`
      (`kind` "solved", "trivial", "unsolvable"; toggles as `p<k> s<slot>`; `deadEnds` and `target` nil except on
      the fixed levels; `contrast` as `p<k> s<slot> <judgement>`, nil for none).
    - T-R03G1902-005 and -007 call exactly these names (`TimeglassSolverFixtures.sf(1)`, `.sf(7)`, `.cxFlag()`,
      `.smallLevels()`, `.plainCount(_:)`, `.rows()`), each inside `do { … } catch { Issue.record(…) }`.
  - There is no random source in the tests: every "seed" is a fixed literal level (the model drew the `sf-*` levels
    with seed 1902 once; the tests hold the literals). No clock, no floating point, no generation run.
  - Expected values come from the independent model (spec §Model predictions, research S7,
    `.autonomy/private/lead-scripts/g1901` plus the solver model); values the model does not pin before a host run
    (the replay digest) are pinned by the RECORD rule: printed and recorded as an issue, then pinned by the lead after
    two agreeing host runs.
  - No placeholder levels. A seeded level the `PendulumTimeglassLevel` initializer refuses is investigated against
    the model and replaced from it with seed 1902, never skipped silently.
- **Rules for every source and test file:** Swift 6 strict concurrency, `Sendable` values; `///` docs with the cost
  on every public declaration; a plain `catch` (never `catch let e as T`) around typed-throws calls; no nested closure
  literals in test data (build tables with loops); tests short (each class under 30 s on the host, measured in
  T-R03G1902-012, never asserted on CI); no e-mail-shaped strings, absolute paths or UUID literals in any file.

## Phase 1: Setup

- [X] T-R03G1902-001 Baseline (lead): confirm the Core is unchanged since the clarify commit with
  `git diff --exit-code --stat 4e99f9e2c -- Packages/ExperiencesRound03/PendulumTimeglass/Core`, and record from
  `git log` that `Packages/ExperiencesRound03/PendulumTimeglass` last changed at 3498bf203 (R03-G19-01). This feature
  changes no VisualCore file, so `baseline-host` is not rerun on an unchanged tree. Expected: exit 0, empty stat.
  Check: `--name baseline -- git diff --exit-code --stat 4e99f9e2c --
  Packages/ExperiencesRound03/PendulumTimeglass/Core`.
  Refs: SC-R03G1902-008. — Verified 2026-12-25: baseline exit=0 (empty stat vs 4e99f9e2c); PendulumTimeglass last changed at 3498bf203 (R03-G19-01)

## Phase 2: Foundational — the board rule (blocks every story)

- [X] T-R03G1902-002 Board rule, test first (lead):
  - First add `boardRule…` tests to
    `Packages/ExperiencesRound03/PendulumTimeglass/CoreTests/PendulumTimeglassPuzzleTests.swift`:
    `isBoard` accepts the start, `fxSolution` and every schedule of `TimeglassFixtures.plainReachable(fxSmall, limit:
    4,096)` (all 4,096), and `1|0|2` on `r03-g19-locked`; it refuses the five starts of clarify Q4 — fx-small with 3
    slots, with slot 3 `[2, 1]`, with slot 3 `[1, 1]`, with slot 0 `[4]`, and `r03-g19-locked` with slot 0 empty
    (locked p1 moved). Fixtures: `fxSmall()`, `locked()`, `schedule(_:)`; no seed. The five refusals are verified
    by the Swift `isBoard` rules of clarify Q4; the independent model's `is_board` checks two of them exactly, so the
    other three rest on the rule text, not on a model value.
  - Then add `public func isBoard(_ state: TimeglassSchedule) -> Bool` to
    `Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassPuzzle.swift`, additively in an extension:
    true exactly when `holds.count == loop`, each list strictly ascending, every index in 0 ..< `pendulumCount`, and
    for each locked pendulum p and slot s `holds[s].contains(p) == startHolds[s].contains(p)`; `///` doc with cost
    O(loop · pendulums). The puzzle body, the run and every R03-G19-01 pin stay unchanged.
  - Check: installed with T-R03G1902-008; tick evidence `host-core-r3` (exit 0), where the 65 R03-G19-01 tests
    pass in the same run.
  - Refs: FR-R03G1902-007, SC-R03G1902-003, SC-R03G1902-008. — Verified 2026-12-25: host-core-r3 exit=0 (108 PendulumTimeglass tests in 7 suites, the 65 R03-G19-01 tests and 17 checkPin calls included; replay digest pinned 325b0a4e…, equal to the model)

## Phase 3: User Stories 1 and 2 — minimal witness, counts and budget (P1) 🎯 MVP

- [X] T-R03G1902-003 [P] [US1] [US2] Write the tests first (agent A) in
  `Packages/ExperiencesRound03/PendulumTimeglass/CoreTests/PendulumTimeglassSolverTests.swift`, with one internal
  `TimeglassSolverFixtures` (the `cxFlag()`, `cxStill()` and `sf(_:)` levels as literals; the model table of spec
  §Model predictions as data built in a loop; `plainCount(_:)`, a plain enumeration over every schedule of
  `plainAllSchedules` counting those whose `plainJudge` is `synced`) that the replay tests reuse:
  - fixtures load: cx-flag and cx-still build through the level initializer and their fingerprints equal the model's
    full values (a mismatch is investigated, never re-pinned); every `sf-*` level builds;
  - model table (SC-001) on the 31 levels (R03-G19-01's nine but `wide`, cx-flag, cx-still, sf-01 … 20): result kind,
    toggle count, solution count, work, certificate entries, the witness toggles and the contrast equal the model
    row on every level; the dead ends per constraint and the target's `physicalJudge` canonical text are asserted
    only on the nine fixed levels, the only rows where the spec gives them (nil fields in the other 22 rows);
  - the solution count equals `plainCount` on every level (SC-002); the toggle count equals the independent
    breadth-first depth of the nearest synchronizing schedule from `TimeglassFixtures.plainDepths` on every level of
    at most 4,096 schedules, and on quad the minimum number of differing hold bits over the plain enumeration's
    synchronizing schedules (SC-001);
  - every witness's toggles are accepted one by one by `PendulumTimeglassPuzzle.apply` from the start, in entry order
    (free pendulum ascending, slot ascending), and end at the target; `physicalJudge(target)` is `synced`; `moveCount
    == changedEntries`; `isUnique` exactly when `solutionCount == 1` (FR-003, FR-004, FR-006);
  - acceptance scenarios: fx-small gives p1 s3, p2 s2, p2 s3, target `-|-|2|1,2` (`fxSolution`, `synced:11`), 1
    solution, work 1,351, 676 entries (87 + 588 dead ends, 1 solution), contrast p0 s0 `contact:8:0,1`; locked gives
    p0 s0, p2 s2, target `0,1|-|2` (`synced:10`), 13 solutions, work 71, p1's slot-0 hold untouched; pair keeps the
    first tied vector (p1 s1; 5 solutions); cx-swap and cx-repeat give `unsolvable` with 10- and 4-entry certificates
    and work 19 and 7;
  - counterexamples (SC-008): fx-small is not cut by the root's start run (`contact:6:0,1`) nor by a partly decided
    p1; cx-flag gives `solved` in 2 toggles (p0 s1, p1 s0, `synced:3`) with `contradictsFlag` true; cx-still gives 1
    toggle (p0 s1; 3 solutions, work 7, 4 entries) with contrast p0 s1 `unsynced` (p0 s0 skipped, `0|0` still
    synchronizes), and from the start `0|0` `trivial` with 0 toggles and contrast nil; sf-03, sf-12 and sf-16 report
    their contrast past the first listed toggle (FR-008);
  - trivial: fx-small from `fxSolution` gives `trivial` with 0 toggles, contrast p0 s0 `contact:8:0,1`, 1 solution,
    and work and certificate equal to those from the level's start (the search tree does not depend on the start);
  - budget cases (SC-003, FR-005): fx-small `undecided(work: 1)` at 1, `undecided(work: 1,350)` at 1,350, `solved`
    with work 1,351 at 1,351 and at the default; quad 14,700 / 14,701 (`solved`, 1 toggle p2 s0, 1,237 solutions,
    7,351 entries, contrast p0 s0 `contact:22:2,3`); cx-swap `undecided(work: 18)` at 18 and `unsolvable` at 19;
    wide `undecided(work: 100,000)` at 100,000 (wide is never searched at a larger budget);
  - refusals carry reason code `r3-g19.solver` (FR-011, SC-003): budget 0 and 100,000,001 → `.budget(n)`; the five
    non-board starts of T-R03G1902-002 → `.start("board")`; budget 0 with a non-board start → `.budget(0)`; each
    assertion catches with a plain `catch` and compares the error value;
  - tight: witness p0 s0, p1 s0 over its budget of 1 (the solver reports the true minimum);
  - `contradictsFlag` is false for every solved witness of a level not flagged `certifiedImpossible`;
  - memo (SC-009, FR-002), through `@testable import`: `searched(_:start:budget:)` gives timeline runs fx-small 721,
    locked 41 and quad 7,841, and its result equals `solve`'s; a plain-closure run of `CheapestDialSearch.run` with
    `firstViolation` at every node on fx-small, locked and quad gives the same work, solution count, best vector and
    certificate; `TimeglassJudgementMemo.judge` equals `PendulumTimeglassRun.firstViolation` on every prefix that run
    visits (checked inside one non-nested closure), and its internal `keptCount` is at most F (free pendulums) after
    every call.
  - Fixtures: as above; deterministic literals, no seed at run time. Check: tick evidence `host-core-r3` (exit 0;
    T-R03G1902-008).
  - Refs: FR-R03G1902-001 … 008, 011; SC-R03G1902-001, 002, 003, 005 (solver side), 008, 009. — Verified 2026-12-25: host-core-r3 exit=0 (108 PendulumTimeglass tests in 7 suites, the 65 R03-G19-01 tests and 17 checkPin calls included; replay digest pinned 325b0a4e…, equal to the model)
- [X] T-R03G1902-004 [US1] [US2] Write
  `Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassSolver.swift` (agent A) per contracts/solver.md
  and research S1, S2, S4, S5, S6, S10:
  - public `TimeglassSolverError` (`budget(Int)`, `start(String)`, `ReasonCodedError` with `r3-g19.solver`),
    `TimeglassContrast`, `TimeglassWitness` (public memberwise initializers, `moveCount`, `isUnique`),
    `TimeglassSolverResult` and `PendulumTimeglassSolver` (`defaultBudget` 4,000,000, `maxBudget` 100,000,000,
    `certificateLimit` 65,536, `solve(_:start:budget:)` forwarding to `searched`);
  - validation: budget outside 1 … `maxBudget` → `.budget(budget)`, then `isBoard(start ?? level.startSchedule)` false
    → `.start("board")`, both before any node;
  - search: `CheapestDialSearch.run(sizes: domainSizes(level), start: entry vector of the board (entry e ↔
    `freePendulums[e / loop]`, slot `e % loop`), wraps: all false, budget:, keepLimit: certificateLimit, violated:
    memo.judge)`; `ProductSearchError.budget` → `.budget(budget)`; any other error or a nil outcome →
    `undecided(work: 0)`; unfinished → `undecided(work:)`; no best → `unsolvable(work:certificate:)`;
  - assembly: `schedule(level, values: best)` must exist and `physicalJudge` be `synced`, else `undecided(work:)`;
    each step (e, ±1) → `TimeglassToggle(pendulum: freePendulums[e / loop], slot: e % loop)`, any other step →
    `undecided(work:)`; `bestCost == 0` → `trivial`, else `solved`; `contradictsFlag = level.certifiedImpossible`;
  - internal `TimeglassJudgementMemo` (one kept judgement per whole-loop depth 0 … F − 1, key the first c · loop
    entries, a full vector judged and not kept, `runs` counting `firstViolation` calls, `keptCount` the number of
    kept judgements) and internal
    `contrast(_:target:)` through `PuzzleContrast.first` with `physicalJudge` when not `synced` (not counted as work);
  - no breadth-first walk, no second judge, keeper or contrast loop (spec §Rejection as a duplicate).
  - Check: tick evidence `host-core-r3` (exit 0; T-R03G1902-008); the R03-G19-01 pins hold in the same run.
  - Refs: FR-R03G1902-001 … 008, 011; SC-R03G1902-001, 002, 003, 008, 009. — Verified 2026-12-25: host-core-r3 exit=0 (108 PendulumTimeglass tests in 7 suites, the 65 R03-G19-01 tests and 17 checkPin calls included; replay digest pinned 325b0a4e…, equal to the model)

## Phase 4: User Stories 3 and 4 — proof and rejection case (P1)

- [X] T-R03G1902-005 [P] [US3] [US4] Write the tests first (agent B) in
  `Packages/ExperiencesRound03/PendulumTimeglass/CoreTests/PendulumTimeglassReplayTests.swift`, using
  `TimeglassSolverFixtures` and `TimeglassFixtures` (no own plain enumeration):
  - every certificate of the 31 levels (`TimeglassSolverFixtures.smallLevels()`) is accepted by `verifyCertificate`
    and returns the model's count, which also equals `TimeglassSolverFixtures.plainCount(_:)`; cx-swap and cx-repeat
    prove 0 and quad proves 1,237 from its 7,351 entries (SC-004);
  - tampered fx-small certificates (676 entries) are refused: entry 5 removed → `gap(entry: 5)`; entry 1 relabelled
    a solution → `notSolved(entry: 1)`; solution entry 4 relabelled a dead end of constraint 1 →
    `notViolated(entry: 4)`; domain sizes one entry short → `.size` before any entry (SC-004);
  - contrast commit (SC-005): on every fixture with witness toggles + 1 ≤ budget that is not `certifiedImpossible`,
    playing `actions(for:in:)` without the commit, then the contrast as one toggle and a commit gives exactly
    `failedCommit` with the contrast's reason (fx-small `failedCommit:contact:8:0,1`); on every other fixture the
    reason equals `physicalJudge` of the toggled target;
  - `actions(for:in:)` gives toggle i at tick i + 1 with id `p<k>`, then `.commit(tick: n + 1)`;
  - `verify` (FR-009) is true for every witness within its budget on an unflagged level, and false for a dropped
    toggle, a target one toggle off, tight (the play refuses toggle 2 with `budgetExhausted`) and cx-flag (the commit
    ends `impossible`), while `PuzzleReplay.replayed` still reaches cx-flag's target.
  - Fixtures: as above; no seed. Check: tick evidence `host-core-r3` (exit 0; T-R03G1902-008).
  - Refs: FR-R03G1902-008, 009; SC-R03G1902-004, 005; US3, US4. — Verified 2026-12-25: host-core-r3 exit=0 (108 PendulumTimeglass tests in 7 suites, the 65 R03-G19-01 tests and 17 checkPin calls included; replay digest pinned 325b0a4e…, equal to the model)
- [X] T-R03G1902-006 [US3] [US4] Write
  `Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassReplay.swift` (agent B) per the contract: public
  `PendulumTimeglassReplay` with `actions(for:in:)` (a nil `pendulumID` → `[]`),
  `verify(_:witness:)` (board, `PuzzleReplay.replayed` from `level.startSchedule` to the target, `physicalJudge`
  `synced`, `moveCount == moves.count`, a fresh play accepts every action and ends `solved`) and
  `verifyCertificate(_:_:) throws(RefutationError) -> Int` (`.size` naming both size lists when `domainSizes`
  differ; else `RefutationChecker.verify` with `violates(level, prefix:, constraint:)` for dead ends of a prefix at
  most the entry count long, and for solutions a full 0/1 vector whose `schedule(level, values:)` exists and whose
  `physicalJudge` is `synced`; never the solver, never `firstViolation` or `judge`). `///` docs with costs.
  Check: tick evidence `host-core-r3` (exit 0; T-R03G1902-008). Refs: FR-R03G1902-009; SC-R03G1902-004, 005. — Verified 2026-12-25: host-core-r3 exit=0 (108 PendulumTimeglass tests in 7 suites, the 65 R03-G19-01 tests and 17 checkPin calls included; replay digest pinned 325b0a4e…, equal to the model)

## Phase 5: User Story 5 — replay digest and pipeline (P2)

- [X] T-R03G1902-007 [US5] Add the replay-digest, validator and pipeline tests to `PendulumTimeglassReplayTests.swift`
  (agent B), then `digest(_:actions:)` and `pipelineParts(_:)` to `PendulumTimeglassReplay.swift`:
  - the 21-action list of spec §Model predictions on `r03-g19-fx-small` (built in a loop from a literal table):
    each action's acceptance or refusal reason, schedule line, edits and outcome equal the table (7 refusal
    reasons: `nothingToUndo`, `nothingToRedo`, `unknownPendulum`, `badSlot`, `staleTick`, `budgetExhausted`,
    `levelEnded`); its digest is pinned through `TimeglassFixtures.checkPin` reading "RECORD" until two host runs
    agree (model `325b0a4e…`), so the first run prints the value and records an issue (FR-010, SC-006);
  - action 5 with slot 2 instead of 3 changes the digest: a plain `#expect(changed != digest)` against the main
    list's computed digest plus a print of the value (model `30b24eed…`), never `checkPin`;
  - the digest equals `FingerprintChain.digest(_:)` of the 22 fingerprints collected by hand (before the first
    action and after each one, refused ones included);
  - `lockedPendulum` on `r03-g19-locked`: toggle p1 slot 0 at tick 0 is refused with reason `lockedPendulum`, cue
    `lockPendulum`, and the fingerprint is unchanged (SC-006);
  - `PuzzleValidator.certify` (uniqueness `.goal`, `maxLength` the level budget) reports valid, shortest equal to the
    toggle count and one solved state on fx-small, cx-after, sf-01 and sf-07 (SC-007, FR-012);
  - `pipelineParts` gives (moves, move count, work) for fx-small: 3 toggles, 3, 1,351 (FR-012).
  - Fixtures: fx-small, locked, cx-after, `TimeglassSolverFixtures.sf(1)`, `.sf(7)`; no seed. Check: `host-core`
    and `host-core-r2` are the RECORD print runs (exit 1 on the digest pin only); tick evidence `host-core-r3`
    (exit 0) after the pin (T-R03G1902-008).
  - Refs: FR-R03G1902-010, 012; SC-R03G1902-006, 007; US5. — Verified 2026-12-25: host-core-r3 exit=0 (108 PendulumTimeglass tests in 7 suites, the 65 R03-G19-01 tests and 17 checkPin calls included; replay digest pinned 325b0a4e…, equal to the model)

## Phase 6: Runs, platforms, CI, regression and close (lead)

- [X] T-R03G1902-008 Host runs and the pin (lead): install the agent files in the order board rule, A, B (scan each
  for e-mail strings, absolute paths and UUIDs first); run `--name host-core -- swift test --package-path
  Packages/ExperiencesRound03 --filter PendulumTimeglassCoreTests` and `--name host-core-r2` (same command) in their
  own calls; these are the RECORD print runs: every test passes but the RECORD digest pin, so each is expected to
  end exit 1 on that one pin only, and both print the same digest; write it into the pin; then `--name host-core-r3`
  passes every test (exit 0), the 65 R03-G19-01 tests and their 16 hash pins plus the explored count (17 `checkPin`
  calls) included. `host-core-r3` is the tick evidence of T-R03G1902-002 … 007. A model value that fails is traced
  to its cause in the model or the code, never re-pinned to the Swift output without a reason recorded in research
  §Tuning. Check: `host-core`, `host-core-r2`, `host-core-r3`. Refs: all FR; SC-R03G1902-001 … 009 (host side). — Verified 2026-12-25: files scanned clean; host-core and host-core-r2 exit=0 (agent B's RECORD helper prints without failing, so neither ends exit 1) and both print replay digest 325b0a4e…, the model's value; pinned; host-core-r3 exit=0. The filter PendulumTimeglass selects the same 7 suites as the module name
- [X] T-R03G1902-009 Simulators, as a parallel pair (SC-006): `--name core-27 -- python3 scripts/xcodebuild_package.py
  --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test
  --only-testing PendulumTimeglassCoreTests --result-name r03-g19-02-core-27` and `--name core-26` with `--destination
  sim-26.5 --result-name r03-g19-02-core-26`; every test and the digest pin hold on both. Check: `core-27`,
  `core-26`. Refs: SC-R03G1902-006, SC-R03G1902-008. — Verified 2026-12-25: core-27 and core-26 exit=0, PendulumTimeglassCoreTests 108 tests in 7 suites each, the replay digest pin holds on both
- [X] T-R03G1902-010 API and CI (lead): `--name documented-api -- python3 scripts/check_documented_api.py --sources
  Packages/ExperiencesRound03/PendulumTimeglass`; `--name api -- python3 scripts/check_public_api.py` (no VisualCore
  baseline line); when this task runs, re-read the group c filter of `round03-host-tests` from
  `.github/workflows/ci.yml` and the latest `.autonomy/migration/checks/*.ci-mirror-c.json` (the table below is the
  filter as of the plan and may be stale), confirm the filter names `PendulumTimeglass`, then run the CI mirror in
  its own call with the filter as read (plan row 8): — Verified 2026-12-25: documented-api exit=0; documented-decls exit=0 (137 public declarations, 0 undocumented: the /// check, since documented-api proves names only); api exit=0 (no baseline line); ci-mirror-c exit=0 in 404.7 s (filter re-read from ci.yml, names PendulumTimeglass; under 432 s; PendulumTimeglassCoreTests 108 tests, 18 s)

| Check | Command |
|---|---|
| `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|PolarWaveglass\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|ColorVaults\|PhotonOrchard\|WavefrontWeaver\|PendulumTimeglass\|TimeLockLabyrinth\|PhaseGarden\|MoireObservatory\|AuroraGeode\|SnowflakeFoundry\|GeodeLocksmith'` |

  Past 432 s (80 % of 540 s) the heaviest stored-curriculum game of group c moves to group d (plan
  §CI group timing) rather than a test being shortened. `ci.yml` is lead-only (one writer), and any group-d move
  is coordinated with the R03-G16-03 and R03-G17-03 gates, which may move a game in the same file. Check:
  `documented-api`, `api`, `ci-mirror-c`.
  Refs: SC-R03G1902-008; spec §Exit gates.
- [X] T-R03G1902-011 Regression (lead): the reference regression in two chunks, `--name reference-1 -- python3
  scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` and
  `--name reference-2 -- python3 scripts/release_check.py --only reference-test-anglerendering-ios27
  reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26`; then the script tests on
  their own in three parts, `--name script-tests-a -- python3 scripts/test_scripts.py -k '__main__.[A-L]*'`,
  `script-tests-b` with `'__main__.[M-Z]*'` and `script-tests-c` with `'tool_tests_*'` (no run-check, tick or
  ledger write while they run). Check: `reference-1`, `reference-2`, `script-tests-a`, `script-tests-b`,
  `script-tests-c`. Refs: spec §Exit gates. — Verified 2026-12-25: reference-1 and reference-2 exit=0; script-tests-a, -b, -c exit=0 (run alone)
- [X] T-R03G1902-012 Docs (lead): the Pendulum Timeglass solver's commands, the memo run counts and the lessons in
  `docs/automatedtesting.md`; research §Tuning (which model values held on the first run, the pinned digest and
  whether it equals the model's `325b0a4e…`, the measured host duration of each new test class, the memo counts
  721 / 41 / 7,841, and the certificate memory by arithmetic); the R03-G19 row and the date of `README.md`; then
  `--name docs -- python3 scripts/validate_docs.py`. Check: `docs`. Refs: spec §Nonfunctional guardrails. — Verified 2026-12-25: docs/automatedtesting.md (solver entry, RECORD-helper and documented-decls lessons), research §Tuning (model values held, digest 325b0a4e… equal to the model, durations, memo counts 721/41/7,841, certificate memory by arithmetic), README R03-G19 row; docs exit=0
- [X] T-R03G1902-013 Close (lead): run `/speckit-converge`, implement what it appends with `/speckit-implement`, and
  converge again until nothing is appended; then `--name catalog -- python3 scripts/build_catalog.py --check` last
  (after any `planning_index.py build`), seal and record the gate; push after `prepush_scan.py` passes. Check:
  `catalog`. Refs: spec §Exit gates. — Verified 2026-12-25: converge round 1 appended T-014/015, implemented (host-core-r4, docs-r2 exit=0); converge round 2 appended nothing; catalog exit=0

No `[device]` or `[owner]` task exists: this feature is pure CPU logic with no UI, no stored state, no signing, no
purchase and no App Store step (spec §Canonical overrides: device-only items none, owner-only items none). No device
assertion exists before ImplementationLock-100; device evidence for R03-G19 is scheduled in the D1 → D3 campaign after
the round lock.

## Lessons applied

- Typed throws: a plain `catch` and a comparison of the error value; `catch let e as T` crashed CI's compiler.
- CI type-check: no nested closure literals in test tables (loops instead); no wall-clock assertion on CI.
- Test runs go in their own Bash call (never a trailing `&`); `pgrep -fl xcodebuild` before a simulator pair.
- No run-check or tick while the script tests run; read each `exit=` before ticking a task.
- No source edit in the working tree while a run compiles it; agents draft in scratchpad copies.
- Explicit paths on every commit; scan agent files for e-mail strings, absolute paths and UUID literals before the
  first commit that carries them (a blocked push is not cleared by a fix-forward).
- `build_catalog.py --check` runs last; no new spec directory is created here, so no `planning_index.py build` is
  needed unless converge adds one.
- Pendulum Timeglass is core-only (no package manifest under `docs/apps/`, no XcodeGen link) until X-R03-G19.

## Analyze amendments (2026-12-25)

- F1 (HIGH): the T-R03G1902-003 model table asked for dead ends per constraint and the target's `physicalJudge` text
  on all 31 levels, but spec §Model predictions gives them only for the fixed levels (not for sf-01 … 20, cx-flag or
  cx-still). The table now asserts verdict, toggles, solutions, work, entries, witness and contrast on every level,
  and dead-end split and target judgement only on the nine fixed levels (`deadEnds` and `target` nil elsewhere).
  Changed: T-003 (model-table bullet); contracts/solver.md (`TimeglassModelRow`).
- F2 (MEDIUM): agent B depends on agent A's fixtures by name; a binding "Fixture API" now fixes
  `TimeglassSolverFixtures.cxFlag()`, `cxStill()`, `sf(_ n: Int)` (all `throws(PendulumTimeglassError) ->
  PendulumTimeglassLevel`, as R03-G19-01's `TimeglassFixtures` levels and R03-G18-02's `WeaveSolverFixtures`),
  `smallLevels()`, `plainCount(_:) -> Int`, `rows() -> [TimeglassModelRow]` and the row's field names. Changed: tasks
  Fixtures (Fixture API block); contracts/solver.md (§Tests: shared fixture API); T-005 (`smallLevels()`,
  `plainCount(_:)`); T-007 (`TimeglassSolverFixtures.sf(1)`, `.sf(7)`).
- F3 (MEDIUM): `host-core` and `host-core-r2` are the RECORD print runs and are expected to end exit 1 on the digest
  pin only; the tick evidence of T-002 … T-007 is `host-core-r3` (exit 0). Changed: T-002 … T-007 Check lines,
  T-008.
- F4 (MEDIUM): "at most F kept judgements" was not observable; `TimeglassJudgementMemo` gains an internal
  `keptCount: Int` read by the `@testable` tests. Changed: contracts/solver.md (internal declarations); T-003 (memo
  bullet); T-004 (memo bullet).
- F5 (MEDIUM): T-010 re-reads the group c filter from `.github/workflows/ci.yml` and the latest
  `*.ci-mirror-c.json` when it runs (the table is the plan-time filter); `ci.yml` is lead-only, and a group-d move
  is coordinated with the R03-G16-03 and R03-G17-03 gates (one writer). Changed: T-010.
- F6 (LOW): the action-5 digest is a plain `!=` check against the main list's digest plus a print, never
  `checkPin`. Changed: T-007; contracts/solver.md (Pins paragraph).
- F7 (LOW): the R03-G19-01 pins are counted one way everywhere: 16 hash pins plus the explored count (17 `checkPin`
  calls). Changed: spec SC-R03G1902-008 and §Model predictions; T-008; quickstart step 1; contracts/solver.md.
- F8 (LOW): quickstart step 1 now says every test passes except the RECORD digest pin. Changed: quickstart.md.
- F9 (LOW): the five non-board starts are verified by the Swift `isBoard` rules; the model's `is_board` checks two
  of them exactly. Changed: T-002.
- F10 (LOW, accepted): pushes go in batches per the owner's CI-capacity rule, as R03-G18-02. Changed: tasks Commits
  bullet.

### Stale assumptions to verify before execution

- The group c filter in the T-010 table and the 382 s figure (`R03-G18-02.ci-mirror-c`, plan §CI group timing) are
  from plan time; R03-G16-03 and R03-G17-03 may move a game to group d or add group-c tests first: re-read
  `ci.yml` and the latest `*.ci-mirror-c.json` before the mirror.
- `TimeglassFixtures` (PendulumTimeglassTestFixtures.swift) still builds levels as `static func …
  throws(PendulumTimeglassError) -> PendulumTimeglassLevel` with `typealias E = PendulumTimeglassError`, and
  `checkPin(_:_:_:)` (line 43), `plainAllSchedules`, `plainJudge` and `plainDepths` are unchanged.
- The R03-G19-01 suite still makes 17 `checkPin` calls (ten fingerprints in one loop, two readouts, three digests,
  the play chain, the explored count) and none reads "RECORD".
- Which two of the five non-board starts the model's `is_board` checked exactly is recorded in research §Tuning
  when T-008 runs; the other three rest on the rule text.
- The memo's `keptCount` stays internal (no API baseline line), as `runs`.
- The Core is unchanged since 4e99f9e2c (T-001 rechecks it).

## Dependencies and parallel work

001 → 002 (lead) → {003 → 004 (A); 005 → 006 → 007 (B)} → 008 → {009 ∥ 010} → 011 → 012 → 013.

- Agents A and B draft in parallel against contracts/solver.md, because each depends only on the contract's
  signatures and the board rule; B reuses A's `TimeglassSolverFixtures` by name.
- The lead installs in order: the board rule, A, B. No agent builds or commits, and no two agents share a file.
- 009's two simulators run as a parallel runtime pair; 010's documented-api and api checks may run beside 009; the
  CI mirror and the script tests each run alone.
- The MVP is the board rule with User Stories 1 and 2 (T-R03G1902-002 … 004).

## Per-story mapping

| Story | Tasks |
|---|---|
| Foundational (board rule) | 002 |
| US1 minimal checkable witness (P1) | 003, 004 (verified by 005, 006) |
| US2 bounded, sound search (P1) | 003, 004 |
| US3 uniqueness and impossibility proven (P1) | 005, 006 |
| US4 rejection case (P1) | 003, 004 (contrast), 005, 006 (commit) |
| US5 replay digest (P2) | 007, 008 (pin), 009 (platforms) |
| Cross-cutting | 001, 010, 011, 012, 013 |

## Coverage

| Requirement | Tasks |
|---|---|
| FR-R03G1902-001 odometer search through `CheapestDialSearch` | 003, 004 |
| FR-R03G1902-002 sound pruning, whole-loop memo | 003, 004 |
| FR-R03G1902-003 minimal toggle count, ties | 003, 004 |
| FR-R03G1902-004 toggles in entry order, accepted by the puzzle | 003, 004 |
| FR-R03G1902-005 work budget, `undecided` | 003, 004 |
| FR-R03G1902-006 result kinds, witness fields, re-judgement | 003, 004 |
| FR-R03G1902-007 `isBoard`, refusal after the budget | 002, 003, 004 |
| FR-R03G1902-008 contrast through `PuzzleContrast` | 003, 004, 005 |
| FR-R03G1902-009 witness checker | 005, 006 |
| FR-R03G1902-010 replay digest | 007, 008 |
| FR-R03G1902-011 typed refusals `r3-g19.solver` | 003, 004 |
| FR-R03G1902-012 R03-F07 parts, `PuzzleValidator` | 007 |
| SC-R03G1902-001 model table, breadth-first count | 003, 004, 008 |
| SC-R03G1902-002 plain enumeration count | 003, 008 |
| SC-R03G1902-003 budget boundaries, refusals | 002, 003, 004 |
| SC-R03G1902-004 certificates, tampered, `.size` | 005, 006 |
| SC-R03G1902-005 contrast reason and commit | 003, 005, 006 |
| SC-R03G1902-006 digest on 3 platforms, `lockedPendulum` | 007, 008, 009 |
| SC-R03G1902-007 `PuzzleValidator` agreement | 007 |
| SC-R03G1902-008 counterexamples, R03-G19-01 pins, API baseline | 001, 002, 003, 008, 009, 010 |
| SC-R03G1902-009 memo equivalence and run counts | 003, 004 |

## Phase 7: Convergence

- [X] T-R03G1902-014 Route the replay digest pin through the shared `TimeglassFixtures.checkPin("replay-digest", …)`
  in `PendulumTimeglassReplayTests.digestMatchesPinnedValue`, delete the private `checkReplayPin` and fix the file
  header, so a pin reset to "RECORD" records an issue again (18 `checkPin` calls in the suite). Check: `--name
  host-core-r4 -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglass`
  (exit 0, 108 tests). Per spec clarify Q5, SC-R03G1902-006, contract Pins (contradicts) — Verified 2026-12-25: digestMatchesPinnedValue calls TimeglassFixtures.checkPin("replay-digest", …); private checkReplayPin removed; host-core-r4 exit=0 (108 tests in 7 suites, 18.3 s)
- [X] T-R03G1902-015 Name in research §Tuning the two of the five non-board starts that the model's `is_board`
  checked exactly (the other three rest on the rule text). Check: `--name docs-r2 -- python3 scripts/validate_docs.py`.
  Per tasks "Stale assumptions" and T-R03G1902-002 (missing) — Verified 2026-12-25: research §Tuning 'Non-board starts' records that the model's is_board, run by the lead on all five starts, refuses all five; docs-r2 exit=0
