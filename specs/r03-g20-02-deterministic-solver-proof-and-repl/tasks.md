# Tasks: R03-G20-02 — Time-Lock Labyrinth: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/solver.md](contracts/solver.md), [quickstart.md](quickstart.md), [checklists/solver.md](checklists/solver.md)

**Format**: `T-R03G2002-### [P?] [US?] (owner) Description` — `[P]` runs in parallel (different files, no open
dependency); `[USn]` names the user story of spec.md; the owner is the lead or agent A … E (plan §File ownership).

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G20-02 --name <check> -- <command>`, with
  relative paths only (never an absolute or scratchpad path in an argv) and a new name for every run (the next free
  `-rN` of its stem after a failure or a change; planned names never take a `-rN` suffix but the RECORD runs
  `host-core-r2` and `host-core-r3`). The names and argvs are plan.md §Compile and test plan; the checks this file
  adds beside them (`baseline-head`, `baseline-timeglass`, `documented-decls-before`, `documented-decls-pt-before`,
  `build-pt`, `build-tll`, `pin-set`, and the group-move pair of T-027) are named in their tasks. Every run stays under
  540 s (`timeout 540` or `--max-seconds`); a run that nears it is split by whole test classes into `<check>-a` and
  `<check>-b`. Each task names its checks after "Check:".
- **Ticks:** a task is ticked only on a run-check whose recorded `exit=` reads 0, read before the tick (never chained
  after a run-check unread); an agent's report is never evidence. The tick line cites the date, the check name and
  `exit=0`, and copies every count as the log prints it ("Test run with N tests in M suites", "public declarations:
  N; undocumented: M", a `PROBE` line). A check that failed keeps its record and is named in the tick with the fix;
  the cited run is the first exit-0 run after the fix. No run-check, tick or ledger write while the script tests of
  this or another gate run.
- **Commits:** commit after each task with explicit paths (never `git commit -a`; `tick_task` is given the task's
  paths) and no trailers. Three code commits, in this order (plan §Rollback reverts them in reverse):
  - **The lift commit** (T-003 … T-007): the four VisualCoreSimulation files, the 17 lines of
    `docs/api/visualcore-public-api.txt` (`check_public_api.py --update`), the `Packages/VisualCore/README.md` entry
    and the ticks, together (lesson "API baseline with the source push").
  - **The migration commit** (T-017, T-018):
    `Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassSolver.swift` and the ticks.
  - **The solver commit** (T-008 … T-015, T-019, T-020, T-023, T-024; made at the end of T-020, after the scans of
    T-023 and T-024 ran on the working tree): the `isBoard` edit, the two Time-Lock Labyrinth sources, the three test
    files with the pinned digest, research §Tuning so far and the ticks. T-016 with T-021 (after `probe`) and T-022
    are then committed each with its tick (tasks.md, research §Tuning and any test T-022 adds).
  - Push in batches (every gate or about 30 minutes) after `python3 scripts/prepush_scan.py` passes; the lift commit
    is pushed with its baseline lines, never before them.
  - **Shared files:** `README.md`, `docs/automatedtesting.md`, `.github/workflows/ci.yml` and
    `Packages/VisualCore/README.md` may hold other gates' uncommitted hunks (at tasks time `README.md` is modified in
    the working tree by another gate). Before a stage, read `git diff -- <file>` and stage only this gate's hunks
    (`git diff -U0 -- <file>` cut to the own hunks, then `git apply --cached --unidiff-zero`); never `git add` such a
    file whole when a foreign hunk is present. `.build/` and `.build-typecheck/` are git-ignored (`.gitignore:43`,
    `:68`) and never staged; other gates' untracked check records are never staged here.
- **Order:** tests before the code they prove; the lead installs in the order lifts (A, B) → migration (E) →
  board rule → C → D.
- **Install window** (spec §Lessons; checklist CHK005): every build of `Packages/ExperiencesRound03` compiles
  VisualCoreSimulation, so the lift sources, their tests and the 17 baseline lines are copied into the working tree
  together, and only while `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing and no
  other gate's chain or script-test run is in progress (R03-G19-03's T-034, T-039 and T-040 are open at analyze). The
  Pendulum Timeglass edit is installed after the last commit under `PT/` (`780f1dd91` at analyze, after the
  curriculum commit `4d8d3413e`) under the same rule. Nothing is edited in the working tree while a run compiles it;
  agents draft in scratchpad copies.
- **Ownership** (plan §File ownership; one writer per file; at most ten agents; agents never build, run `swift test`,
  commit or push):
  - Lead: `TimeLockLabyrinthPuzzle.swift` (additive `isBoard`), `PendulumTimeglassSolver.swift` (installs E's draft),
    `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md`, `README.md`, `docs/automatedtesting.md`,
    `.github/workflows/ci.yml` (only for a group move), the spec documents, the digest pin (one line of D's file,
    after installation), every install, run, pin, tick and commit.
  - Agent A: `Packages/VisualCore/Sources/VisualCoreSimulation/BlockJudgementMemo.swift`,
    `Packages/VisualCore/Tests/VisualCoreSimulationTests/BlockJudgementMemoTests.swift`.
  - Agent B: `Packages/VisualCore/Sources/VisualCoreSimulation/BinaryBlockSearch.swift`,
    `Packages/VisualCore/Tests/VisualCoreSimulationTests/BinaryBlockSearchTests.swift` (uses A's memo by its
    contract, never a copy).
  - Agent C: `TLL/Core/TimeLockLabyrinthSolver.swift`, `TLL/CoreTests/TimeLockLabyrinthSolverTests.swift` with the
    shared `LabyrinthModelRow` and `enum LabyrinthSolverFixtures`.
  - Agent D: `TLL/Core/TimeLockLabyrinthReplay.swift`, `TLL/CoreTests/TimeLockLabyrinthReplayTests.swift`,
    `TLL/CoreTests/TimeLockLabyrinthSolverProbeTests.swift` (suite `LabyrinthSolverProbeTests`); uses C's
    `LabyrinthSolverFixtures` and R03-G20-01's `LabyrinthFixtures`, never a second enumeration or fixture copy.
  - Agent E: a scratchpad draft of `PendulumTimeglassSolver.swift` only.
  - An agent's ownership ends at installation; afterwards the lead edits the file.
- **Frozen name list** (T-002; R03-G18-03 T-021 lesson): before the agents start, the lead hands each the same list,
  each name with `static let` / `static func` / `init` / member, argument labels, `throws(…)`, optionality and return
  type: the contract's public and internal declarations (lifts, solver, replay, `searched`, `contrast`); C's fixture
  API (contracts/solver.md §Tests: `LabyrinthModelRow` and its ten fields; `LabyrinthSolverFixtures.cxFlag()`,
  `fxB2()`, `sf(_:)`, `smallLevels()` — each `throws(TimeLockLabyrinthError)` — and the non-throwing `plainCount(_:)
  -> Int`, `rows() -> [LabyrinthModelRow]`); D's `static let pinnedReplayDigest: String` (in
  `TimeLockLabyrinthReplayTests`) and `LabyrinthReplayScript.actions` (T-016); and the committed call forms of
  `LabyrinthFixtures` (`TimeLockLabyrinthTestFixtures.swift`): throwing `static func` levels `fxSmall()` :63,
  `cxSwap()` :73, `cxHold()` :83, `cxAfter()` :93, `solo()` :104, `pair()` :113, `locked()` :122, `trio()` :131,
  `wide()` :146, `tight()` :158, `fixtures()` :165; non-throwing `patterns(_:)` :171, `checkPin(_:_:_:)` :48
  (records an Issue on "RECORD"), `plainVerdict` :319, `plainLine` :324, `plainToggles` :346, `plainToggled` :355,
  `plainStart` :362, `plainPatterns(_:values:)` :368, `plainAllPatterns` :382, `plainReachable(_:limit:) ->
  [LabyrinthPatterns]?` :400, `plainDepths` :450, `plainFirstViolation(_:prefix:)` :466. T-007 and T-019 compare
  every cross-agent reference with this list before `build`.
- **Fixtures (deterministic; no random source, clock or floating point in any test but the probe's printed time):**
  R03-G20-01's ten fixed levels (read-only); the data-only `r03-g20-cx-flag` (cx-after's data with
  `certifiedImpossible`, model fingerprint `c73ff2714a0ee337b90ed981e13d048086b2f5ba5b889260e243e165d0b73a51`) and
  `r03-g20-fx-b2` (fx-small's data with budget 2); the 20 seeded levels `r03-g20-sf-01 … 20` of spec §Model
  predictions as literals (the model drew them once with seed 2002; the tests hold the literals); the synthetic lift
  cases (3 blocks of 3; starts `[0,0,0, 1,1,1, 0,1,0]`, `[1,0,0, 0,1,0, 0,0,1]`). Expected values are the g2002
  model's (`.autonomy/private/lead-scripts/g2002`, `python3 run_all.py`, prediction digest
  `4a3e66fd81eb47e2adf693348639ebe11789e6698d659413752af14afad378a9`). A level the initializer refuses, or a value
  that differs, is traced to its cause in the model or the code and recorded in research §Tuning, never re-pinned to
  the Swift output.
- **RECORD rule** (plan rows 6 … 8, research S9, contract §Pins): the replay digest is the only new pin. While
  `pinnedReplayDigest` is "RECORD" it is read through a non-failing helper (model
  `WavefrontWeaverCurriculumTests.swift:876-886`) that prints `PROBE replay-digest <hex>` and passes, never through
  `LabyrinthFixtures.checkPin`; the pair is the first two exit-0 host runs whose printed digests are equal; the lead
  then writes the value and the next run (`host-core-r3`, or the next free `-rN`) must pass with it. The pair is read
  with the exact pattern `^PROBE replay-digest [0-9a-f]{64}$` (the model line `PROBE replay-digest-model` and the
  probe suite's copy share the prefix). The gate is never sealed with "RECORD" (`pin-set`, T-034).
- **Paths:** `TLL` is `Packages/ExperiencesRound03/TimeLockLabyrinth`, `PT` is
  `Packages/ExperiencesRound03/PendulumTimeglass`, `VCS` is `Packages/VisualCore/Sources/VisualCoreSimulation`, `VCT`
  is `Packages/VisualCore/Tests/VisualCoreSimulationTests`.
- **Test time:** each test class under 30 s on the host (measured, printed, never asserted; CI runners are about 3×
  slower); `r03-g20-wide` searched only at budget 100,000 (tests and probe), never at the default budget (clarify C4);
  no soak, endurance or long replay run. Test runs go in their own call (`run_in_background` when long), never with
  a trailing `&`; no two `swift test` runs of one package overlap.
- **Rules for every file:** Swift 6 strict concurrency, `Sendable` values; `///` docs with range, cost and
  determinism on every public and internal declaration; a plain `catch` (never `catch let … as T`) around
  typed-throws calls; loops, not nested closure literals, for test tables; no e-mail- or UUID-shaped literal,
  absolute path or denylisted ProjectM name; lines at most 120 characters; LF.
- **Device and owner items:** none. This feature is pure CPU logic (spec §Canonical overrides: device-only items none,
  owner-only items none); no `[device]` or `[owner]` task exists, no device work before ImplementationLock-100.

## Lessons carried (applied up front)

- **Cross-agent names before the build** (R03-G18-03 T-021): the frozen name list, compared at install.
- **Exact argvs** (R03-G18-03 T-022): every argv is plan.md's or written out in the task; no `<…>` placeholder is
  left at implement (the Pendulum Timeglass base revision is `780f1dd91`, re-read at T-001 and T-018).
- **The probe prints what it promises** (R03-G17-03 T-044): the three FR-R03G2002-010 lines on every run.
- **Every reason that cannot fire is asserted** (R03-G17-03 T-045): plan §Reasons that cannot fire, ten rows, each
  with its named test (table below; audited at T-022).
- **Counts as logs:** copied from the log, never recounted.
- **README rows** say "R03-G20-02 implemented, close pending" until `record` (T-031), then "pass" (T-034).
- **Install window** and **API baseline with the source push** (above).
- **CI:** loops, not nested literals; no `catch let … as`; no wall-clock assertion; pushes batched; never `gh run
  watch` on a queued run; never stop work to wait for CI.

## Phase 1: Setup

- [X] T-R03G2002-001 (lead) Baseline. The inputs are unchanged since the clarify commit `434a4329a` in the working
  tree and at HEAD, and Pendulum Timeglass is unchanged since the last commit under `PT/`, `780f1dd91` (it changed
  only `PendulumTimeglassCurriculumTests.swift` after the curriculum commit `4d8d3413e`; neither touched
  `PendulumTimeglassSolver.swift`); re-read the
  public-declaration counts before any install (plan rows 13, 14: Time-Lock Labyrinth 120, Pendulum Timeglass 210)
  and re-grep that `TimeLockLabyrinthSolver`, `LabyrinthSolverError`, `LabyrinthSolverResult`, `LabyrinthWitness`,
  `LabyrinthContrast`, `TimeLockLabyrinthReplay`, `LabyrinthSolverFixtures`, `LabyrinthSolverProbeTests`,
  `BlockJudgementMemo`, `BinaryBlockSearch`, `BinaryBlockOutcome`, `BlockToggle`, `LabyrinthModelRow`,
  `LabyrinthReplayScript`, `pinnedReplayDigest` and the four new suite names have no whole-word match under
  `Packages/` (research §0). Expected: exit 0 and an empty stat for each diff; "public declarations: 120;
  undocumented: 0" and "public declarations: 210; undocumented: 0"; no match. Check: `--name baseline -- git diff
  --exit-code --stat 434a4329a -- Packages/ExperiencesRound03/TimeLockLabyrinth
  Packages/VisualCore/Sources/VisualCoreSimulation
  Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassSolver.swift`; `--name baseline-head -- git
  diff --exit-code --stat 434a4329a HEAD -- <same paths>` (the working-tree form ignores untracked files);
  `--name baseline-timeglass -- git diff --exit-code --stat 780f1dd91 HEAD --
  Packages/ExperiencesRound03/PendulumTimeglass`; `--name documented-decls-before -- python3
  scripts/check_public_api.py --packages Packages/ExperiencesRound03/TimeLockLabyrinth --baseline
  .build/r03g2002-tll-api.txt --update`; `--name documented-decls-pt-before -- python3 scripts/check_public_api.py
  --packages Packages/ExperiencesRound03/PendulumTimeglass --baseline .build/r03g2002-pt-api.txt --update`. If
  another gate commits a later change under `PT/` first, that commit replaces `780f1dd91` in T-018's checks and the
  reason is noted in the tick. Refs: SC-R03G2002-008, SC-R03G2002-009. — Verified 2026-12-25: baseline, baseline-head exit 0 (no change since 434a4329a); baseline-timeglass exit 0 against d6da94db4 (last PT commit, R03-G19-03 implement round 2, test files only; PendulumTimeglassSolver.swift unchanged since 4d8d3413e); documented-decls-before 120/0, documented-decls-pt-before 210/0; no whole-word match for the 15 new names
- [X] T-R03G2002-002 (lead) Agent briefs: the frozen name list, the contract, the model values each agent's tests
  need (copied from spec §Model predictions and contract §Tests, never re-derived by an agent), the rules for every
  file and the scratchpad target paths; agents A … E start together after T-001. Expected: every cross-agent
  reference installed at T-007, T-018 and T-019 matches the list (mismatches fixed in place and listed in those
  ticks). Check: `build` (T-007), `build-pt` (T-018), `build-tll` (T-019). Refs: FR-R03G2002-013. — Verified 2026-12-25: (converge round 1, T-035) briefs written before the agents ran; all 48 names of the frozen list are present in the installed code; build, build-pt, build-tll and build-r2 exit 0

## Phase 2: Foundational — the two lifts and the board rule (block every story)

- [X] T-R03G2002-003 [P] (agent A) Write the tests first in `VCT/BlockJudgementMemoTests.swift` (contract §Tests
  "memo alone"; synthetic judge of data-model.md: whole blocks only, 0 when a decided block is all 0, else 1 when two
  neighbouring decided blocks are equal, else nil), each with a closure that counts its calls (one closure per memo):
  - a prefix whose kept key at its depth is equal reuses the judgement (`runs` unchanged); a changed key judges the
    whole prefix and replaces that depth; prefixes of length 0 … blocks · blockSize, partial blocks included, give
    the plain judge's value;
  - a full vector (depth = blocks) is judged on every call and never kept;
  - `keptCount` is at most min(blocks, 64) and at most one judgement per depth after every call;
  - `blocks` 0 judges every call; `blocks` −3 counts as 0 (`blocks` reads 0); `blockSize` 0 and −1 judge every call
    and keep nothing; `blocks` 1,000 keeps at most 64 depths (degrade, never trap);
  - `init` gives `runs` 0, `keptCount` 0; two memos fed the same history are `==`, and differ after one more miss.
  Fixtures: literal prefixes over 3 blocks of 3; no seed. Check: `host-vc` (T-007). Refs: FR-R03G2002-013,
  SC-R03G2002-009. — Verified 2026-12-25: BlockJudgementMemoTests (9 tests) written first by agent A; host-vc exit 0
- [X] T-R03G2002-004 (agent A) Write `VCS/BlockJudgementMemo.swift` per contracts/solver.md and research S1: `public
  struct BlockJudgementMemo: Sendable, Equatable` with `blockSize`, `blocks` (stored as max(0, given)), `public
  private(set) var runs`, `keptCount`, `init(blockSize:blocks:)` (O(min(blocks, 64))) and `mutating func judge(_
  prefix: [Int], using judge: (_ prefix: [Int]) -> Int?) -> Int?` (depth c = prefix.count / blockSize; blockSize < 1,
  c ≥ blocks or c ≥ 64 → `runs += 1`, judge, not kept; else equal key `prefix[0 ..< c · blockSize]` → kept value; else
  judge the whole prefix and replace depth c); private kept keys and judgements; the judge never stored; the
  "same judge for one memo" precondition documented, not checked; no game word in the API. Expected: T-003 passes.
  Check: `host-vc` (T-007). Refs: FR-R03G2002-002, FR-R03G2002-013. — Verified 2026-12-25: BlockJudgementMemo installed; host-vc exit 0 (14 tests in 2 suites), documented-api-sim exit 0
- [X] T-R03G2002-005 [P] (agent B) Write the tests first in `VCT/BinaryBlockSearchTests.swift`, the synthetic table
  of contract §Tests (`lift.py`), the expected rows built in a loop from literals, `BinaryBlockOutcome` compared by
  fields (it is not `Equatable`):
  - 3 × 3 from `000|111|010`, budget 4,000,000, keep limit 65,536, judge through a `BlockJudgementMemo`: finished,
    work 701, judge runs 401, `keptCount` ≤ 3 at every node, 252 solutions, certificate 351 entries (dead ends
    constraint 0: 50, constraint 1: 49; 252 solutions), best `001|111|010`, cost 1, toggles `[BlockToggle(block: 0,
    slot: 2, opens: true)]`; the same with a plain judge: 701 judge runs and equal work, solution count, certificate
    and best;
  - from `100|010|001`: the same counts, best = start, cost 0, toggles `[]`;
  - budget 700: unfinished, work 700, 400 judge runs, certificate nil, 252 solutions so far, best `001|111|010`;
    budget 701: as the first row;
  - 0 blocks from `[]`: finished, work 1, 1 judge run, 1 solution, `keptCount` 0, toggles `[]`;
  - nil and the judge never called (a counting closure reads 0) for a start of 8 entries, a start with a value 2,
    `blockSize` 0, `blocks` −1, and `blocks` `Int.max` with `blockSize` 2 (overflow);
  - 13 blocks of 5 (65 zeros) throws `ProductSearchError.variables(65)`; budget 0 on 3 × 3 throws
    `ProductSearchError.budget(0)` (plain `catch`, error value compared);
  - whenever `dial.best` is non-nil, `toggles` is non-nil with count `dial.bestCost`, in entry order, each `opens`
    equal to the start entry being 0 (the "step outside the entries" guard never fires; plan §Reasons row 5 at the
    lift level).
  Fixtures: the literals above; no seed. Check: `host-vc` (T-007). Refs: FR-R03G2002-001, FR-R03G2002-013,
  SC-R03G2002-009. — Verified 2026-12-25: BinaryBlockSearchTests (5 tests, lift.py values: work 701, 401 judge runs, 252 solutions) by agent B; host-vc exit 0
- [X] T-R03G2002-006 (agent B) Write `VCS/BinaryBlockSearch.swift` per contracts/solver.md and research S2, S3:
  `public struct BlockToggle: Sendable, Hashable` (`block`, `slot`, `opens`, public init), `public struct
  BinaryBlockOutcome: Sendable` (`dial`, `toggles`, internal init) and `public enum BinaryBlockSearch` with `static
  func run(blockSize:blocks:start:budget:keepLimit:violated:) throws(ProductSearchError) -> BinaryBlockOutcome?`: nil
  before any work for blockSize < 1, blocks < 0, an overflowing product (`multipliedReportingOverflow`), a start of
  another length or a value outside {0, 1}; else `CheapestDialSearch.run(sizes: [2] × n, start:, wraps: [false] × n,
  budget:, keepLimit:, violated:)` with its error rethrown unchanged and its nil → nil; each step (e, d) with 0 ≤ e < n
  and d = ±1 → `BlockToggle(block: e / blockSize, slot: e % blockSize, opens: d == 1)`, any other step → `toggles`
  nil with `dial` intact. No rule of its own, no game word. Expected: T-005 passes. Check: `host-vc` (T-007). Refs:
  FR-R03G2002-001, FR-R03G2002-013. — Verified 2026-12-25: BinaryBlockSearch, BinaryBlockOutcome, BlockToggle installed; host-vc exit 0
- [X] T-R03G2002-007 (lead) Install the lifts in the install window and make the lift commit:
  - confirm the window (the `pgrep` above prints nothing; no other chain or script-test run); compare A's and B's
    cross-references (`BlockJudgementMemo` members used by B's tests) with the frozen list; scan the four drafts for
    e-mail- or UUID-shaped literals, absolute paths and denylisted names; copy the four files in;
  - `python3 scripts/check_public_api.py --update` once; `git diff --numstat docs/api/visualcore-public-api.txt`
    reads 17 added, 0 removed (6,493 → 6,510 declarations; research S12), each line one of the four types or their
    members;
  - `Packages/VisualCore/README.md`: the VisualCoreSimulation row gains the R03-G20-02 lifts (`BlockJudgementMemo`;
    `BinaryBlockSearch.run`, `BinaryBlockOutcome`, `BlockToggle`), lifted from Pendulum Timeglass and used by
    Time-Lock Labyrinth (own hunk only);
  - runs, each in its own call, in this order; then the lift commit (the four files, the baseline, the VisualCore
    README hunk, tasks.md ticks T-003 … T-007).
  Expected: every check exit 0; `host-vc` shows both suites with a non-zero test count; no type-check warning in the
  four files. Check: `--name host-vc -- timeout 540 swift test --package-path Packages/VisualCore --filter
  'BlockJudgementMemoTests|BinaryBlockSearchTests'`; `--name api -- python3 scripts/check_public_api.py`; `--name
  documented-api-sim -- python3 scripts/check_documented_api.py --sources
  Packages/VisualCore/Sources/VisualCoreSimulation`; `--name type-check-scan-vc -- timeout 540 swift build
  --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc
  -warn-long-expression-type-checking=100`; `--name build -- timeout 540 swift build --package-path
  Packages/ExperiencesRound03 --build-tests` (the round-three package still compiles with the lifts). Refs:
  FR-R03G2002-013, SC-R03G2002-009. — Verified 2026-12-25: install window empty (pgrep), cross-references match the frozen list, scans clean; baseline +17/-0 (6,493 -> 6,510); host-vc 14 tests, api, documented-api-sim, type-check-scan-vc (no warning in the four files), build exit 0
- [X] T-R03G2002-008 (lead) Board rule, written first in the Time-Lock Labyrinth files: add `public func isBoard(_
  state: LabyrinthPatterns) -> Bool` to `TLL/Core/TimeLockLabyrinthPuzzle.swift`, additively in an extension (research
  S4: `gates.count == gateCount`, each list exactly `loop` values of 0 or 1, every locked gate's list equal to its
  stored pattern; `///` doc with cost O(gates · (loop + locked))). The puzzle body, the run and every R03-G20-01 pin
  stay unchanged; its tests are agent C's (T-009). Expected: T-009's board cases pass. Check: tick evidence
  `host-core-r3` (T-020). Refs: FR-R03G2002-007, SC-R03G2002-003. — Verified 2026-12-25: additive isBoard extension in TimeLockLabyrinthPuzzle.swift (agent C's text); board-rule tests pass; host-core-r3 exit 0 (113 tests in 8 suites: R03-G20-01's 65 with their pins, 29 solver, 17 replay, 2 probe; replay digest pinned 892356c3...)

## Phase 3: User Stories 1 and 2 — minimal witness, sound and bounded search (P1) 🎯 MVP

- [X] T-R03G2002-009 [P] [US1] [US2] (agent C) Write the tests first in
  `TLL/CoreTests/TimeLockLabyrinthSolverTests.swift`, part 1, with the file-scope `struct LabyrinthModelRow` and the
  internal `enum LabyrinthSolverFixtures` of contract §Tests (`cxFlag()`, `fxB2()`, `sf(_:)` for n 1 … 20 with id
  `r03-g20-sf-<nn>` and the literals of spec §Model predictions, any other n a `preconditionFailure`;
  `smallLevels()` the 31 levels in the table's order — the nine fixed levels but `wide`, cx-flag, fx-b2, sf-01 … 20;
  `plainCount(_:)` the pattern sets of
  `LabyrinthFixtures.plainAllPatterns` whose `plainVerdict` reads `escaped…`; `rows()` the 31 rows built in a loop),
  every call inside `do { … } catch { Issue.record(…) }`:
  - fixtures: cx-flag's fingerprint equals `c73ff2714a0ee337b90ed981e13d048086b2f5ba5b889260e243e165d0b73a51`
    (printed; a mismatch is investigated, never re-pinned); fx-b2 and every sf level build;
  - board rule (T-008), in this file (R03-G20-01's `TimeLockLabyrinthPuzzleTests.swift` stays unedited): `isBoard`
    accepts the start, the target `0001|1000|0010` and all 4,096 pattern sets of
    `plainReachable(fxSmall, limit: 4,096)`, and `000|011|000` on locked; refuses the five non-board starts of
    SC-R03G2002-003 (fx-small with 2 gate lists, with a 3-slot list, with a value 2, with a value −1; locked with g1
    `111`);
  - model table (SC-001): on the 31 levels, kind, witness toggles (`g<k> s<slot>`), solution count, work, certificate
    entries, timeline runs and contrast (`g<k> s<slot> <judgement>`) equal the row; dead ends per constraint and the
    target's `physicalJudge` text only on the eleven fixed and data-only rows (nil elsewhere); seeded totals 4
    unsolvable (sf-02, -03, -06, -11), 4 unique (sf-17 … -20), 12 several;
  - oracles: the solution count equals `plainCount` on all 31 (SC-002); the toggle count equals the plain
    breadth-first depth of the nearest escaping board (`LabyrinthFixtures.plainDepths`) on all 31 (SC-001);
  - witnesses: toggles accepted one by one by `TimeLockLabyrinthPuzzle.apply` from the start, in entry order (free gate
    ascending, slot ascending), ending at the target; `physicalJudge(target)` is `escaped`; `moveCount ==
    changedEntries`; `isUnique` exactly when `solutionCount == 1`; `contradictsFlag` true only on cx-flag (FR-003,
    FR-004, FR-006);
  - acceptance scenarios: fx-small solved, g0 s3, g1 s0, g2 s2, target `0001|1000|0010` (`escaped:15`), 4 solutions,
    work 6,151, 3,076 entries (0: 19, 1: 3,053), contrast g0 s0 `caught:6:0`; locked g0 s2, g2 s1, target
    `001|011|010` (`escaped:9`), g1 untouched; pair keeps the first tied vector (g0 s1, g1 s0; 5 solutions); cx-swap
    and cx-hold `unsolvable` with work 1 and 7, 1 and 4 entries;
  - counterexamples (SC-008): 1 — fx-small as above, and two wrong judges built in the test from the public run (the
    start run read at every prefix: `unsolvable` after 1 node; a gate judged once any of its slots is set, the rest
    read closed: 0 solutions in 273 nodes; a mismatch is traced against the model's `cx.py`); 2 — cx-flag `solved` in
    1 toggle (g0 s2, `escaped:7`; 1 solution, work 15, 8 entries) with `contradictsFlag` true; 3 — solo's contrast
    skips g0 s0 (`101` still `escaped:5`) and is g0 s1 `caught:3:0`; pair g0 s1 `stranded`; locked g0 s1
    `caught:3:0`; sf-04 past its first listed toggle (FR-008).
  Fixtures: as above; no seed at run time. Check: tick evidence `host-core-r3` (T-020). Refs: FR-R03G2002-001 … 008;
  SC-R03G2002-001, 002, 003, 005 (solver side), 008. — Verified 2026-12-25: agent C's tests part 1 and the shared LabyrinthModelRow / LabyrinthSolverFixtures (plainCount counts with the physical plainJudge, research Tuning); host-core-r3 exit 0 (113 tests in 8 suites: R03-G20-01's 65 with their pins, 29 solver, 17 replay, 2 probe; replay digest pinned 892356c3...)
- [X] T-R03G2002-010 [P] [US1] [US2] (agent C) Tests part 2 in the same file:
  - budgets (SC-003, FR-005): fx-small `undecided(work: 1)` at 1, `undecided(work: 6,150)` at 6,150, `solved` with
    work 6,151 at 6,151; trio 90 / 91 (`solved`, 2 toggles, 16 solutions); locked 42 / 43; cx-hold `undecided` at 6,
    `unsolvable` at 7 with its 4-entry certificate; cx-swap `unsolvable` at 1; wide `undecided(work: 100,000)` at
    100,000 (wide is never searched at a larger budget); `defaultBudget` 4,000,000, `maxBudget` 100,000,000,
    `certificateLimit` 65,536, and fx-small without a budget equals fx-small at 4,000,000 (work 6,151);
  - refusals (FR-011, SC-003) with reason code `r3-g20.solver`: budgets 0 and 100,000,001 → `.budget(n)`; the five
    non-board starts → `.start("board")`; budget 0 with a non-board start → `.budget(0)`; plain `catch`, error value
    compared;
  - trivial (edge cases): solo from `101` → `trivial`, 0 toggles, contrast g0 s1 `caught:3:0`; sf-12 from `111` →
    `trivial`, contrast nil; each with work and certificate equal to the search from the level's start (the search
    tree does not depend on the start);
  - fx-b2: `solved`, 3 toggles over its budget of 2 (the solver reports the true minimum); tight: 1 toggle within
    budget 1, contrast g0 s0 `stranded`;
  - memo (SC-009, FR-002), through `@testable import`: `searched(_:start:budget:)` gives timeline runs fx-small 3,281,
    locked 25, trio 49 and wide at 100,000 50,183, and its result equals `solve`'s; a plain run of
    `BinaryBlockSearch.run` with `TimeLockLabyrinthRun.firstViolation` at every node (no memo) on fx-small, locked
    and trio gives the same work, solution count, best vector, toggles and certificate; a `BlockJudgementMemo` fed
    the visited prefixes returns `firstViolation` on every one (checked inside one non-nested closure) with
    `keptCount` ≤ F after every call;
  - reasons that cannot fire (plan §Reasons, rows 1 … 5, 7, 10): the breadth-first reach of every small fixed level
    (`plainReachable(_:limit:)`) holds all 2^entries boards (no `stranded` result); on every pattern set of the 31
    levels `firstViolation` of the full vector is nil exactly when `physicalJudge` is `escaped` (no failed
    re-judgement); `BinaryBlockSearch.run` with the solver's sizes and start is non-nil and does not throw on wide at
    100,000 and on all 31 (no nil, no non-budget refusal), and no result of the tests is `undecided(work: 0)`; every
    solved or trivial witness has `moves.count == changedEntries` (toggles never nil); no witness toggle names a locked
    gate (locked, sf-01, sf-09, sf-20; sf-03 and sf-06 are unsolvable, so their certificates are checked instead by
    T-012); memo-vs-plain agreement above (memo `blockSize` < 1 never reached).
  Fixtures: as T-009. Check: tick evidence `host-core-r3` (T-020). Refs: FR-R03G2002-002, 005, 006, 007, 011;
  SC-R03G2002-003, 009. — Verified 2026-12-25: agent C's tests part 2 (model table, oracles, budgets, memo runs 3,281/25/49/50,183; cx-flag fingerprint e39f33b3... with the model bug traced in research Tuning); host-core-r3 exit 0 (113 tests in 8 suites: R03-G20-01's 65 with their pins, 29 solver, 17 replay, 2 probe; replay digest pinned 892356c3...)
- [X] T-R03G2002-011 [US1] [US2] (agent C) Write `TLL/Core/TimeLockLabyrinthSolver.swift` per contracts/solver.md and
  research S5 … S7, S10:
  - public `LabyrinthSolverError` (`budget(Int)`, `start(String)`, `ReasonCodedError` with `r3-g20.solver`),
    `LabyrinthContrast`, `LabyrinthWitness` (public memberwise init, `moveCount`, `isUnique`), `LabyrinthSolverResult`
    and `TimeLockLabyrinthSolver` (`defaultBudget`, `maxBudget`, `certificateLimit`, `solve(_:start:budget:)`
    forwarding to `searched`);
  - validation: budget outside 1 … `maxBudget` → `.budget(budget)`, then `isBoard(start ?? level.startPatterns)`
    false → `.start("board")`, both before any node;
  - search: start entry (k, s) = `origin.gates[freeGates[k]][s]`; `memo = BlockJudgementMemo(blockSize: loop, blocks:
    F)`; `BinaryBlockSearch.run(blockSize: loop, blocks: F, start:, budget:, keepLimit: certificateLimit, violated: {
    memo.judge($0, using: { TimeLockLabyrinthRun.firstViolation(level, prefix: $0) }) })`; `.budget` →
    `.budget(budget)`; any other error or nil → `undecided(work: 0)`; unfinished → `undecided(work:)`; no best →
    `unsolvable(work:certificate:)`;
  - assembly: `patterns(level, values: best)` must exist and `physicalJudge` be `escaped` and `toggles` non-nil, else
    `undecided(work:)`; `BlockToggle(b, s, _)` → `LabyrinthToggle(gate: freeGates[b], slot: s)`, b ≥ F →
    `undecided(work:)`; witness fields per contract; cost 0 → `trivial`, else `solved`;
  - internal `searched` returning `(result, timelineRuns)` (the memo's `runs`) and `contrast(_:target:)` through
    `PuzzleContrast.first(TimeLockLabyrinthPuzzle(level:), from: target)` with `physicalJudge` when not `escaped` (not
    work);
  - no breadth-first walk, no second judge, keeper, contrast loop, memo or glue (spec §Rejection as a duplicate).
  Expected: T-009 and T-010 pass; the R03-G20-01 pins hold in the same run. Check: tick evidence `host-core-r3`
  (T-020). Refs: FR-R03G2002-001 … 008, 011; SC-R03G2002-001, 002, 003, 008, 009. — Verified 2026-12-25: TimeLockLabyrinthSolver on BinaryBlockSearch.run and BlockJudgementMemo; build-tll exit 0; host-core-r3 exit 0 (113 tests in 8 suites: R03-G20-01's 65 with their pins, 29 solver, 17 replay, 2 probe; replay digest pinned 892356c3...)

## Phase 4: User Stories 3 and 4 — proof and rejection case (P1)

- [X] T-R03G2002-012 [P] [US3] [US4] (agent D) Write the tests first in
  `TLL/CoreTests/TimeLockLabyrinthReplayTests.swift`, part 1, using `LabyrinthSolverFixtures` and `LabyrinthFixtures`
  (no own enumeration):
  - every certificate of the 31 levels is accepted by `verifyCertificate` and returns the model's count, equal to
    `plainCount`; cx-swap and cx-hold prove 0 (1 and 4 entries), trio 16 (46 entries), fx-small 4 (3,076 entries);
    the unsolvable locked-gate levels sf-03 and sf-06 prove 0 (SC-004);
  - tampered fx-small certificates (entry 0 the dead end g0 `0000` by constraint 0; entry 1 g0 `0001`, g1 `0000`;
    entry 3 the full-vector dead end g0 `0001`, g1 `0010`, g2 `0000` by constraint 1; solutions at 41, 42, 49, 50):
    entry 5 removed → `gap(entry: 5)`; entry 3 relabelled a solution → `notSolved(entry: 3)`; solution 41 relabelled
    a dead end of constraint 1 → `notViolated(entry: 41)`; entry 0 relabelled constraint 1 → `notViolated(entry: 0)`;
    entry 1 relabelled a solution → `.size`; domain sizes one entry longer (13 sizes, as the model's `cx.py`) →
    `.size` before any entry; each tampered copy differs from the original only in the intended entry (SC-004);
  - contrast commit (SC-005): on fx-small, cx-after, solo, pair, locked and trio (witness toggles + 1 ≤ budget, not
    flagged), the witness actions without the commit, the contrast as one toggle and a commit give exactly
    `failedCommit` with the contrast's reason (fx-small `failedCommit:caught:6:0`); on every other contrast of the 31
    the reason equals `physicalJudge` of the toggled target and is never `escaped` or `impossible` (plan §Reasons row
    6);
  - `actions(for:in:)`: toggle i at tick i + 1 with id `g<k>`, then `.commit(tick: n + 1)`; every witness's list has
    n + 1 entries (row 9);
  - `verify` (FR-009) true for every witness within its budget on an unflagged level (tight included); false for a
    dropped toggle, a target one toggle off, fx-b2 (the play refuses the third toggle with `budgetExhausted`) and
    cx-flag (the commit ends `impossible`), while `PuzzleReplay.replayed` still reaches cx-flag's target (US3,
    counterexample 2).
  Fixtures: as above; no seed. Check: tick evidence `host-core-r3` (T-020). Refs: FR-R03G2002-008, 009;
  SC-R03G2002-004, 005, 008. — Verified 2026-12-25: agent D's replay tests part 1; host-core-r3 exit 0 (113 tests in 8 suites: R03-G20-01's 65 with their pins, 29 solver, 17 replay, 2 probe; replay digest pinned 892356c3...)
- [X] T-R03G2002-013 [US3] [US4] (agent D) Write `TLL/Core/TimeLockLabyrinthReplay.swift`, part 1, per the contract
  and research S8, S14: public `TimeLockLabyrinthReplay` with `actions(for:in:)` (a nil `gateID` → `[]`),
  `verify(_:witness:)` (board; `PuzzleReplay.replayed` from `level.startPatterns` to the target; `physicalJudge`
  `escaped`; `moveCount == changedEntries`; a fresh play accepts every action and ends `solved`) and
  `verifyCertificate(_:_:) throws(RefutationError) -> Int` (`.size` when the domain sizes differ from
  `domainSizes(level)`; else `RefutationChecker.verify` with `violates(level, prefix:, constraint:)` for dead ends and,
  for solutions, a full 0/1 vector whose `patterns` exist and whose `physicalJudge` is `escaped`; never the solver,
  `judge` or `firstViolation`). Expected: T-012 passes. Check: tick evidence `host-core-r3` (T-020). Refs:
  FR-R03G2002-009; SC-R03G2002-004, 005. — Verified 2026-12-25: TimeLockLabyrinthReplay installed; host-core-r3 exit 0 (113 tests in 8 suites: R03-G20-01's 65 with their pins, 29 solver, 17 replay, 2 probe; replay digest pinned 892356c3...)

## Phase 5: User Story 5 — replay digest, validator and probe (P2)

- [X] T-R03G2002-014 [US5] (agent D) Tests part 2 in `TimeLockLabyrinthReplayTests.swift`:
  - the 21-action list of spec §Model predictions on fx-small (a literal table read in a loop): each action's
    acceptance or refusal reason, patterns line, edits and outcome equal the table (7 refusal reasons:
    `nothingToUndo`, `nothingToRedo`, `unknownGate`, `badSlot`, `staleTick`, `budgetExhausted`, `levelEnded`; no
    `lockedGate` anywhere in the list, plan §Reasons row 8);
  - the digest through the RECORD helper: `static let pinnedReplayDigest: String = "RECORD"`; the test prints
    `PROBE replay-digest <hex>`, asserts 64 lowercase hex characters and compares with the pin only when it is not
    "RECORD" (model `892356c3cfcb8897762c83db004baa726c68bc3fdadb3344e01d8d4b1bcd4c4b`, printed as `PROBE
    replay-digest-model <hex>`, not asserted);
  - action 5 with slot 2 instead of 3: `#expect(changed != digest)` plus a print of the value (model `8e59ec3c…`),
    never `checkPin`; the empty list's digest equals `FingerprintChain.digest(_:)` of the start fingerprint alone
    (model `b86cad6e…`, printed);
  - the digest equals `FingerprintChain.digest(_:)` of the 22 fingerprints collected by hand (before the first action
    and after each, refused ones included);
  - `lockedGate` on locked: toggle g1 slot 0 at tick 0 is refused with `lockedGate`, cue `lockGate`, fingerprint
    unchanged (SC-006);
  - `PuzzleValidator.certify` (uniqueness `.goal`, `maxLength` the level budget) reports valid, shortest equal to the
    toggle count and one solved state on cx-after, sf-17, sf-18, sf-19 and sf-20 (SC-007, FR-012);
  - `pipelineParts` of fx-small: (g0 s3, g1 s0, g2 s2), 3, 6,151 (FR-012).
  Fixtures: fx-small, locked, cx-after, `LabyrinthSolverFixtures.sf(17)` … `sf(20)`; no seed. Check: `host-core`,
  `host-core-r2` (RECORD runs, exit 0), tick evidence `host-core-r3` after the pin (T-020). Refs: FR-R03G2002-010,
  012; SC-R03G2002-006, 007. — Verified 2026-12-25: replay tests part 2 (RECORD helper, action-5-slot-2 and empty-list digests equal the model); host-core-r3 exit 0 (113 tests in 8 suites: R03-G20-01's 65 with their pins, 29 solver, 17 replay, 2 probe; replay digest pinned 892356c3...)
- [X] T-R03G2002-015 [US5] (agent D) Add `digest(_:actions:)` (`PuzzleReplay.digest(from: TimeLockLabyrinthPlay(level:),
  actions:, apply: { play, action in _ = play.apply(action) }, fingerprint: { $0.fingerprint })`) and
  `pipelineParts(_:)` (`(witness.moves, witness.moveCount, witness.work)`) to `TimeLockLabyrinthReplay.swift`, `///`
  docs with costs. Expected: T-014 passes. Check: tick evidence `host-core-r3` (T-020). Refs: FR-R03G2002-010, 012. — Verified 2026-12-25: digest(_:actions:) over PuzzleReplay; host-core and host-core-r2 printed 892356c3... (equal to the model), pinned; host-core-r3 exit 0 (113 tests in 8 suites: R03-G20-01's 65 with their pins, 29 solver, 17 replay, 2 probe; replay digest pinned 892356c3...)
- [X] T-R03G2002-016 [P] [US5] (agent D) Write `TLL/CoreTests/TimeLockLabyrinthSolverProbeTests.swift`, suite
  `LabyrinthSolverProbeTests`, non-failing (no `#expect`, no `Issue.record`; a thrown error is printed as `PROBE
  error <text>`): on every run it prints exactly `PROBE replay-digest <hex>` (the 21-action list),
  `PROBE replay-digest-action5-slot2 <hex>` and `PROBE wide-100k-ms <n>` (one `solve(wide, budget: 100,000)` timed
  with `ContinuousClock`, integer milliseconds; the only clock of the feature), plus `PROBE wide-100k-work <n>` and
  `PROBE wide-100k-runs <n>` beside it for research §Tuning. The action list is the same literal table as T-014's,
  declared once in the replay test file as the internal `enum LabyrinthReplayScript` with `static let actions:
  [TimeLockLabyrinthAction]` (on the frozen list) and read here. Expected: the three FR-010 lines appear once each
  in the `probe` log. Check: `probe` (T-021). Refs: FR-R03G2002-010; spec §Nonfunctional guardrails. — Verified 2026-12-25: LabyrinthSolverProbeTests (2 tests) by agent D; probe exit 0 printing the three FR-010 lines

## Phase 6: Pendulum Timeglass migration (clarify C3)

- [X] T-R03G2002-017 [P] (agent E) Draft the migrated `PT/Core/PendulumTimeglassSolver.swift` in the scratchpad, from
  the committed file at `780f1dd91` (320 lines, unchanged since `14e10f773`), per research S11 and contract §Pendulum
  Timeglass:
  - lines 174 … 178 byte-identical (the budget guard :176 and the board guard :178); lines 1 … 178 at their line
    numbers (header 1 … 43 rewritten in place with the same line count to name the lifts; 44 … 173 unchanged unless a
    doc line names the private memo, each such line listed in the hand-over);
  - `searched` from line 179: the entry vector as today, then `BinaryBlockSearch.run(blockSize: loop, blocks:
    free.count, start:, budget:, keepLimit: certificateLimit, violated: { memo.judge($0) })`; `.budget` →
    `.budget(budget)`, any other error or nil → `undecided(work: 0)`; `BlockToggle(b, s, _)` →
    `TimeglassToggle(pendulum: free[b], slot: s)`, b ≥ free.count → `undecided(work:)`; results, re-judgement and
    contrast as today;
  - `TimeglassJudgementMemo` (same name, internal): `let level`, `private var shared: BlockJudgementMemo`,
    `init(level:)`, `runs`, `keptCount`, `mutating func judge(_ prefix: [Int]) -> Int?` copying `level` into a local
    before `shared.judge(prefix, using: { PendulumTimeglassRun.firstViolation(level, prefix: $0) })` (no capture of
    `self` while `shared` mutates);
  - public API unchanged (same declarations and docs); no test file touched.
  Expected (lead-checked at T-018): the model's `lift.py` pins hold (timeline runs 721 / 41 / 7,841; work 1,351 / 71 /
  14,701). Check: T-018's checks. Refs: FR-R03G2002-013, SC-R03G2002-009. — Verified 2026-12-25: agent E's draft (header 1-43 rewritten in place, 44-178 byte-identical, searched on BinaryBlockSearch.run, TimeglassJudgementMemo forwarding to BlockJudgementMemo) installed at T-018
- [X] T-R03G2002-018 (lead) Install the migration after the lift commit, in the install window, and make the
  migration commit: confirm `git log -1 --format=%h -- Packages/ExperiencesRound03/PendulumTimeglass` is `780f1dd91`
  (else name the later commit in the three checks below and in the tick); diff the draft against the committed file
  (only lines 1 … 43 header text and 179 … end may differ, plus listed doc lines); scan it; copy it in; runs in
  their own calls; then the migration commit (the file and tasks.md ticks T-017, T-018). Expected: exit 0 for each;
  `timeglass-unchanged` passes every Pendulum Timeglass suite (the R03-G19-02 pins with runs 721 / 41 / 7,841 and the
  R03-G19-03 curriculum digest `1a6bfd92…` loaded) with "Test run with N tests" equal to R03-G19-03's latest run
  (168 in `R03-G19-03.host-core-r4`, after `780f1dd91`); "public
  declarations: 210; undocumented: 0" (equal to T-001). Check: `--name build-pt -- timeout 540 swift build
  --package-path Packages/ExperiencesRound03 --build-tests`; `--name timeglass-diff -- git diff --exit-code --stat
  780f1dd91 -- Packages/ExperiencesRound03/PendulumTimeglass/CoreTests`; `--name timeglass-lines -- bash -c 'diff
  <(git show 780f1dd91:Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassSolver.swift | sed -n
  174,178p) <(sed -n 174,178p Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassSolver.swift)'`;
  `--name timeglass-unchanged -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  PendulumTimeglass`; `--name documented-decls-pt -- python3 scripts/check_public_api.py --packages
  Packages/ExperiencesRound03/PendulumTimeglass --baseline .build/r03g2002-pt-api.txt --update`; `--name
  documented-api-pt -- python3 scripts/check_documented_api.py --sources
  Packages/ExperiencesRound03/PendulumTimeglass/Core`. Refs: FR-R03G2002-013, SC-R03G2002-009. — Verified 2026-12-25: base d6da94db4 (R03-G19-03 implement round 2, test files only, after 780f1dd91; named in place of 780f1dd91 per T-001/H1); build-pt, timeglass-diff (against d6da94db4) exit 0; timeglass-lines exit 1 (BSD cmp ignores -n with skips; bash -c and inline scripts are refused as evidence), so the tracked scripts/compare_line_range.py (with scripts/tests/test_compare_line_range.py) was added and timeglass-lines-r2 exit 0; timeglass-unchanged exit 0 (170 tests in 10 suites, curriculum digest 1a6bfd92..., the R03-G19-02 pins asserted in the byte-identical tests); documented-decls-pt 210/0, documented-api-pt exit 0

## Phase 7: Integration — install, host runs, pin, probe

- [X] T-R03G2002-019 (lead) Install C's and D's drafts (after `host-vc` passed): list every `LabyrinthSolverFixtures.`,
  `LabyrinthFixtures.`, `TimeLockLabyrinthSolver.`, `TimeLockLabyrinthReplay.` and `BinaryBlockSearch.` /
  `BlockJudgementMemo.` reference in the new test files (`grep -rho` of the prefixes, `sort -u`) and compare each with
  its declaration (name, `static let` or `static func`, labels, `try`, optionality, return type); fix mismatches in
  place and list them in the tick; scan for e-mail- or UUID-shaped literals, absolute paths and denylisted names;
  read `git status --short Packages/ExperiencesRound03` (other gates' uncommitted sources there compile too); build;
  fix compile errors in place (recorded in the tick). Expected: exit 0. Check: `--name build-tll -- timeout 540 swift
  build --package-path Packages/ExperiencesRound03 --build-tests`. Refs: FR-R03G2002-013 (names), all FR. — Verified 2026-12-25: C's and D's drafts installed; every LabyrinthSolverFixtures/LabyrinthFixtures/TimeLockLabyrinthSolver/TimeLockLabyrinthReplay/BinaryBlockSearch reference matches its declaration (no mismatch; checkPin only named in a comment); scans clean; no foreign uncommitted source in the package; build-tll exit 0 first time
- [X] T-R03G2002-020 (lead) Host runs and the pin (RECORD rule): `host-core` and `host-core-r2` in their own calls
  are the RECORD runs (every test passes, the digest test prints and passes), each exit 0 and both printing the same
  `PROBE replay-digest` value (compared from the two logs; a failed run keeps its record and the next takes the next
  free `-rN`); write it into `pinnedReplayDigest`; `host-core-r3` passes every test with the pin, R03-G20-01's 65
  tests and 20 pins at their 11 `checkPin` call sites included; record in research §Tuning whether the digest equals
  the model's `892356c3…`, which model values held on the first run and which of the five non-board starts the
  model's `is_board` (`base.py`; not printed by `run_all.py`) refuses. `host-core-r3` is the tick evidence of T-008 …
  T-015. Then the solver commit (the `isBoard` edit, `TimeLockLabyrinthSolver.swift`, `TimeLockLabyrinthReplay.swift`,
  the three test files, research §Tuning, tasks.md ticks T-008 … T-015, T-019, T-020, T-023, T-024; T-023 and T-024
  ran before this task, see Dependencies). Expected: exit 0 three times, equal digests. Check: `--name host-core --
  timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthCoreTests`;
  `--name host-core-r2` and `--name host-core-r3` (same argv). Refs: all FR;
  SC-R03G2002-001 … 009 (host side). — Verified 2026-12-25: host-core and host-core-r2 exit 0 (113 tests each), both printing PROBE replay-digest 892356c3cfcb8897762c83db004baa726c68bc3fdadb3344e01d8d4b1bcd4c4b (twice per run, replay test and probe suite, read by value); pinned; host-core-r3 exit 0 with the pin; model is_board refuses all five non-board starts; research Tuning recorded
- [X] T-R03G2002-021 (lead) Probe. Expected: exit 0; the three FR-010 lines once each; `PROBE replay-digest` equal to
  the pin; `PROBE wide-100k-work 100000` and `PROBE wide-100k-runs 50183`; the milliseconds and the arithmetic bound
  for the default budget (40 times them, model-only figure 4,000,000 nodes / 2,007,830 runs) recorded in research
  §Tuning; then T-016 and T-021 are ticked and committed (tasks.md, research §Tuning). Check: `--name probe --
  timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter LabyrinthSolverProbeTests`. Refs:
  FR-R03G2002-010; SC-R03G2002-006. — Verified 2026-12-25: probe exit 0 (17.7 s): replay-digest 892356c3... equal to the pin, action5-slot2 8e59ec3c..., wide-100k-ms 8815, wide-100k-work 100000, wide-100k-runs 50183; bound 40 x 8,815 ms recorded in research Tuning
- [X] T-R03G2002-022 (lead) Reasons that cannot fire: each of the ten rows of plan §Reasons that cannot fire is
  matched to its installed test by name (table below) and listed with its argument in research §Tuning; any row
  without a passing test gets one before the tick. Expected: ten rows, ten named tests, all passed in `host-core-r3`.
  A test added here runs in the next free `host-core-rN` before the tick; then the tick is committed. Check:
  `host-core-r3` (T-020). Refs: FR-R03G2002-006, 008; spec §Replay … Impossible states. — Verified 2026-12-25: ten rows, ten named tests (research Tuning), all passed in host-core-r3; no test added

| Row (plan §Reasons that cannot fire) | Asserting test (task) |
|---|---|
| 1 `stranded` solver result | breadth-first reach of 2^entries boards on the nine small fixed levels (T-010) |
| 2 target fails the re-judgement | full-vector agreement of `firstViolation` and `physicalJudge` on the 31 levels (T-010) |
| 3 nil from `BinaryBlockSearch.run` for a board | direct non-nil run on wide at 100,000 and the 31 levels (T-010) |
| 4 `ProductSearchError` other than `.budget` | same runs do not throw; no `undecided(work: 0)` in the tests (T-010) |
| 5 `toggles` nil with a best | `moves.count == changedEntries` on every witness (T-010); lift level (T-005) |
| 6 contrast reason `escaped` or `impossible` | every contrast of the 31 levels (T-012) |
| 7 witness toggle of a locked gate | every witness of locked, sf-01, sf-09, sf-20 (T-010) |
| 8 `lockedGate` in the fx-small replay | the 21-action list has none; `r03-g20-locked` shows it (T-014) |
| 9 `gateID` nil in `actions(for:in:)` | every witness's action list has n + 1 entries (T-012) |
| 10 memo `blockSize` < 1 inside the solver | memo-vs-plain agreement on fx-small, locked, trio (T-010) |

## Phase 8: Scans (working tree, after T-019's `build-tll` and before T-020's solver commit)

- [X] T-R03G2002-023 (lead) Documentation of every public declaration of the game files. Expected: "public
  declarations: 149; undocumented: 0" (120 + 29; contract: 31 stubs, 29 new normalized lines; a different count is
  re-read from the installed sources and explained in the tick); `documented-api` exit 0. Check: `--name
  documented-decls -- python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/TimeLockLabyrinth
  --baseline .build/r03g2002-tll-api.txt --update`; `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/TimeLockLabyrinth`. Refs: spec §Lessons (documented declarations). — Verified 2026-12-25: documented-decls 'public declarations: 149; undocumented: 0' (120 + 29); documented-api exit 0
- [X] T-R03G2002-024 (lead) No expression over 100 ms of type checking in a new or edited round-three file (CI
  type-check lesson; the lift files were scanned at T-007). Expected: exit 0, no warning in the five new Time-Lock
  Labyrinth files, `TimeLockLabyrinthPuzzle.swift` or `PendulumTimeglassSolver.swift`. Check: `--name type-check-scan
  -- timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck
  -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`. Refs: spec §Lessons. — Verified 2026-12-25: type-check-scan exit 0, no warning in the new Time-Lock Labyrinth files, TimeLockLabyrinthPuzzle.swift or PendulumTimeglassSolver.swift

## Phase 9: Platforms

- [X] T-R03G2002-025 (lead) Core tests on both runtimes as a parallel pair (`pgrep -fl xcodebuild` empty first); the
  digest pin and the Pendulum Timeglass pins hold on both. Before the tick, confirm non-zero
  `TimeLockLabyrinthSolverTests`, `TimeLockLabyrinthReplayTests` and `PendulumTimeglassSolverTests` counts in each log
  (a filter that matched nothing also exits 0). If a run nears 540 s it is split into `core-27-tll` / `core-27-pt` (same
  for 26). Expected: exit 0 each. Check: `--name core-27 -- python3 scripts/xcodebuild_package.py --package
  Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
  TimeLockLabyrinthCoreTests --only-testing PendulumTimeglassCoreTests --result-name r03-g20-02-core-27`; `--name
  core-26` (`--destination sim-26.5 --result-name r03-g20-02-core-26`). Refs: SC-R03G2002-006, 008, 009. — Verified 2026-12-25: core-27 and core-26 exit 0 (parallel pair): Time-Lock Labyrinth 113 tests and Pendulum Timeglass 170 tests on each runtime; TimeLockLabyrinthSolverTests 16.0/16.9 s, TimeLockLabyrinthReplayTests 3.2/3.0 s, PendulumTimeglassSolverTests 31.7/34.3 s passed; replay digest 892356c3... and curriculum digest 1a6bfd92... printed on both
- [X] T-R03G2002-026 (lead) The lifts on both runtimes as a parallel pair, after T-025 (`pgrep -fl xcodebuild`
  empty); confirm non-zero `BlockJudgementMemoTests` and `BinaryBlockSearchTests` counts in each log. Expected: exit 0
  each. Check: `--name vc-27 -- python3 scripts/xcodebuild_package.py --package Packages/VisualCore --scheme
  VisualCore-Package --destination sim-27.2 --action test --only-testing VisualCoreSimulationTests --result-name
  r03-g20-02-vc-27`; `--name vc-26` (`--destination sim-26.5 --result-name r03-g20-02-vc-26`). Refs: FR-R03G2002-013,
  SC-R03G2002-009. — Verified 2026-12-25: vc-27 and vc-26 exit 0 (711 tests in 78 suites each), BlockJudgementMemo and BinaryBlockSearch suites passed on both

## Phase 10: CI

- [X] T-R03G2002-027 (lead) Group c mirror. Re-read the group c filter of `round03-host-tests` from
  `.github/workflows/ci.yml` at run time (today line 312, 14 games with `PendulumTimeglass` and `TimeLockLabyrinth`)
  and the latest `.autonomy/migration/checks/*.ci-mirror-c.json` (today `R03-G19-03.ci-mirror-c`, 348.3 s with the
  Pendulum Timeglass curriculum suites); run the mirror alone. Estimate: 348.3 s plus the two new suites (about 20 …
  35 s), so about 368 … 383 s. Expected: exit 0 at most 459 s (85 % of 540 s, R03-G19-03's line; spec §Lessons), each
  new suite under 60 s and no case at 30 s; above 432 s (80 %) a warning is recorded in research §Tuning for the next
  group-c gate. Past 459 s the heaviest stored-curriculum game of group c (read from the log's suite times)
  moves from group c's filter to group d's (today line 323) with a dated `ci.yml` comment naming the seconds (own
  hunk; one writer of `ci.yml`; coordinated with any other gate moving a game), then `--name ci-mirror-d` (group d's
  new filter) and the next free `ci-mirror-c-rN` (group c's new filter), each exit 0 under `timeout 540`. Check:
  `ci-mirror-c` as in the table below (the filter as of tasks time; the one read at run time wins). Refs: spec §Exit
  gates, SC-R03G2002-008. — Verified 2026-12-25: ci-mirror-c exit 0 in 383.97 s (filter of ci.yml line 312 unchanged), under 432 s; new suites TimeLockLabyrinthSolverTests 12.8 s, TimeLockLabyrinthReplayTests 3.1 s, LabyrinthSolverProbeTests 20.2 s (each under 60 s); no group move; research Tuning

| Check | Command |
|---|---|
| `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|ColorVaults\|PhotonOrchard\|WavefrontWeaver\|PendulumTimeglass\|TimeLockLabyrinth\|PhaseGarden\|MoireObservatory\|AuroraGeode\|SnowflakeFoundry\|GeodeLocksmith'` |
- [X] T-R03G2002-028 (lead) After the pushes of the lift, migration and solver commits, read their `ci` runs (`gh run
  list`; `gh run watch` only for a run already `in_progress`, never a queued one; never stop to wait; the first run
  after the lift push rebuilds the round-two and round-three SwiftPM caches, expected); a failure is fixed before the
  next gate; a runner-capacity cancel is rerun with `gh run rerun --failed`. Record run ids, outcome and group c
  duration in research §Tuning. Expected: `success` for the solver commit's run. Check: `--name ci-read -- gh run list
  --workflow ci.yml --branch main --limit 3`. Refs: spec §Exit gates. — Verified 2026-12-25: ci run 51886007532 on 90691537f (descendant of this gate's commits) completed success; group c 1,246.961 s of tests; recorded in research §Tuning (CI read); ci-read exit 0

## Phase 11: Reference regression and script tests

- [X] T-R03G2002-029 (lead) The seven-step ProjectM reference regression in two chunks (VisualCoreSimulation
  changed; CLAUDE.md rule 13), alone. Expected: exit 0 each. Check: `--name reference-1 -- python3
  scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean`;
  `--name reference-2 -- python3 scripts/release_check.py --only reference-test-anglerendering-ios27
  reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26`. Refs: spec §Exit gates;
  plan Constitution II-a. — Verified 2026-12-25: reference-1 and reference-2 exit 0 (seven steps, run alone)
- [X] T-R03G2002-030 (lead) The script tests alone in three parts (no other run-check, tick, ledger write or agent
  write meanwhile, in this or another gate). Expected: exit 0 each. Check: `--name script-tests-a -- python3
  scripts/test_scripts.py -k '__main__.[A-L]*'`; `--name script-tests-b -- python3 scripts/test_scripts.py -k
  '__main__.[M-Z]*'`; `--name script-tests-c -- python3 scripts/test_scripts.py -k 'tool_tests_*'`. Refs: spec §Exit
  gates. — Verified 2026-12-25: script-tests-a 557 OK, script-tests-b 508 OK, script-tests-c 356 OK (with test_compare_line_range), each exit 0, run alone

## Phase 12: Documents and reconcile

- [X] T-R03G2002-031 (lead) `docs/automatedtesting.md` (the R03-G20-02 entry: the lifts and their synthetic table,
  the Pendulum Timeglass migration checks `timeglass-diff`, `timeglass-lines`, `timeglass-unchanged`, the Time-Lock
  Labyrinth solver commands, the RECORD path, the probe lines, the memo run counts 3,281 / 25 / 49 / 50,183, the
  install window lesson and its "Last updated" line); `README.md` R03-G20 row ("R03-G20-02 implemented, close
  pending" with the solver's facts, until `record`) and its date; research §Tuning complete (model values held, the
  pinned digest against `892356c3…`, host duration of each new test class, the wide-100k time and the 40× bound, the
  certificate memory by arithmetic, the group c time, the ten unreachable reasons with their tests, the CI run ids);
  shared files staged by own hunks only. Expected: exit 0. Check: `--name docs -- python3 scripts/validate_docs.py`.
  Refs: spec §Exit gates; CLAUDE.md rules 16, 17. — Verified 2026-12-25: docs exit 0; docs/automatedtesting.md R03-G20-02 entry and Last updated line; README R03-G20 row 'R03-G20-02 implemented, close pending' (own hunk via staged blob); research Tuning complete except the CI run ids, which T-028 adds
- [X] T-R03G2002-032 (lead) Reconcile the text with the installed code: contracts/solver.md (every public and internal
  declaration and every fixture name as installed), data-model.md, plan.md (the file table; the R03-G19-03 wording,
  the Pendulum Timeglass base `780f1dd91` and the group c figures, aligned at analyze, re-checked against the runs),
  research §0 and §Tuning, quickstart; test file headers carry no stale
  "RECORD" or "not yet confirmed" wording once a run confirmed the value; amendments recorded in this file. Expected:
  exit 0. Check: the next free `documented-decls-rN` and `documented-api-rN` (argvs as T-023, only after a source
  change); the next free `docs-rN` (argv as T-031). Refs: spec §Lessons; FR-R03G2002-013. — Verified 2026-12-25: docs-r2 exit 0; contract, data model, plan (base d6da94db4, compare_line_range, group c 383.97 s), spec (cx-flag e39f33...), research, quickstart reconciled; test headers comment-only edits (no RECORD wording left); T-034 pin-set now grep -L (run-check refuses bash -c); Reconcile amendments R1-R11; no source change, so no documented-decls/api rerun

## Phase 13: Close

- [X] T-R03G2002-033 (lead) Run `/speckit-converge` and `/speckit-implement`, each through its skill, until converge
  appends nothing; every appended task is ticked only on an exit-0 run of the checks it names. Check: the checks the
  appended tasks name. Refs: spec §Exit gates. — Verified 2026-12-25: converge round 1 appended T-035 (T-002 unticked); implement round 2 ticked both on build-r2 exit 0 and the 48 frozen names; converge round 2 appended nothing (converged, tasks.md unchanged by it)
- [X] T-R03G2002-034 (lead) No "RECORD" pin is left; then the catalog check last (after any `planning_index.py
  build`), `seal --gate R03-G20-02` and `record --gate R03-G20-02 --result pass`; the README row then says "R03-G20-02
  pass" with the date and totals; push after `prepush_scan.py` passes. Expected: exit 0 each. Check: `--name pin-set
  -- git grep --no-index -L 'pinnedReplayDigest: String = "RECORD"' --
  Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/TimeLockLabyrinthReplayTests.swift` (exit 0 and the file
  listed when no "RECORD" pin is present, 1 otherwise; run-check refuses `bash -c`; R12); `--name catalog -- python3
  scripts/build_catalog.py --check`. Refs: spec §Exit gates. — Verified 2026-12-25: pin-set exit 0 (no RECORD pin); catalog exit 0 (last); sealed (40 passing) and recorded pass; README row R03-G20-02 pass

## Facts checked at tasks time (2026-12-25, HEAD b442b4adc)

- `git diff --stat 434a4329a HEAD` over `TimeLockLabyrinth/`, `VisualCoreSimulation/` and
  `PendulumTimeglassSolver.swift` is empty; `git diff --stat 4d8d3413e HEAD -- PendulumTimeglass` was empty at
  `b442b4adc`, but `780f1dd91` (before the tasks commit) changed `PendulumTimeglassCurriculumTests.swift` (6 + / 5 −),
  so the base is `780f1dd91` (analyze); `PendulumTimeglassSolver.swift` has 320 lines with the budget guard at :176
  and the board guard at :178.
- R03-G19-03's curriculum commit `4d8d3413e` has landed; its T-033 recorded `ci-mirror-c` 348.3 s (b442b4adc);
  `780f1dd91` closed its T-035 … T-038 (reference, script tests, docs); its T-034, T-039 and T-040 are open at
  analyze, so its converge may still touch `PT/`: the install window and the base re-read at T-018 apply.
- `README.md` holds another gate's uncommitted hunk; stage own hunks only.
- `.github/workflows/ci.yml` group c (line 312) names 14 games with `PendulumTimeglass` and `TimeLockLabyrinth`;
  group d (line 323) names 4 (`SpectrumGarden|SurfaceSonata|InterferenceOrchard|PolarWaveglass`).
- `.gitignore`: `.build/` (:43), `.build-typecheck/` (:68).
- `TimeLockLabyrinthCore` holds `TimeLockLabyrinthLevel`, `-Run`, `-Play`, `-Puzzle.swift` (the puzzle 58 lines,
  `isSolved` :54); the test target is `TimeLockLabyrinthCoreTests` (`Package.swift:158`) with five suites and
  `LabyrinthFixtures` (`TimeLockLabyrinthTestFixtures.swift:42`, line numbers in the frozen list above).
- `docs/api/visualcore-public-api.txt` has 6,494 lines (6,493 declarations plus its header);
  `Packages/VisualCore/README.md` lists VisualCoreSimulation's lifts in its table row (line 10), the last one
  R03-G12-03.
- The RECORD helper model is `digestIsPinned` at `WavefrontWeaverCurriculumTests.swift:876-886`.

## Dependencies

- T-001 → T-002 → agents A … E start together.
- A: T-003 → T-004. B: T-005 → T-006. C: T-009, T-010 → T-011. D: T-012 → T-013; T-014 → T-015; T-016. E: T-017.
- T-004, T-006 → T-007 (install window, lift commit) → {T-018 (migration commit); T-008 → T-019 (needs T-011, T-013,
  T-015, T-016)} → T-023, T-024 (scans on the working tree) → T-020 (host runs, pin, solver commit) → T-021 (probe;
  T-016 ticked) → T-022 → {T-025 → T-026} → T-027 → T-028 → T-029 → T-030 → T-031 → T-032 → T-033 → T-034.
- T-018 and T-019 … T-020 never compile at the same time (one `swift` run of the package at a time); the script tests
  and the CI mirror run alone; the catalog check is the last command before seal.

## Parallel execution

- Agents A, B, C, D and E draft at once (disjoint files; five of at most ten agents, one writer per file). The
  test-first part of an agent may be split further only by whole files, never two writers of one file.
- Example: A takes T-003, T-004 (two files); B T-005, T-006 (two files); C T-009, T-010, T-011 (two files); D T-012
  … T-016 (three files); E T-017 (one scratchpad draft); the lead T-001, T-002, T-008 and every install and run.
- `core-27`/`core-26` and `vc-27`/`vc-26` run as parallel runtime pairs, one pair at a time; `documented-*` and `api`
  may run beside a simulator pair; the next gate's Spec Kit steps may start while the platform and reference runs of
  this gate run.

## Implementation strategy

MVP: the two lifts (T-003 … T-007) with the board rule and User Stories 1 and 2 (T-008 … T-011): a minimal, counted,
bounded witness for every small level. Then the proof and rejection case (US3, US4), the replay digest (US5) and the
migration in its own commit, then scans, platforms, CI, reference, documents and the close.

## Requirement map

| Requirement | Tasks |
|---|---|
| FR-R03G2002-001 odometer search through `BinaryBlockSearch` | 005, 006, 009, 011 |
| FR-R03G2002-002 sound pruning, whole-gate memo | 003, 004, 010, 011 |
| FR-R03G2002-003 minimal toggle count, ties | 009, 011 |
| FR-R03G2002-004 toggles in entry order, accepted by the puzzle | 009, 011 |
| FR-R03G2002-005 work budget, `undecided` | 010, 011 |
| FR-R03G2002-006 result kinds, witness fields, re-judgement | 009, 010, 011, 022 |
| FR-R03G2002-007 `isBoard`, refusal after the budget | 008, 009, 010, 011 |
| FR-R03G2002-008 contrast through `PuzzleContrast` | 009, 011, 012, 022 |
| FR-R03G2002-009 witness checker | 012, 013 |
| FR-R03G2002-010 replay digest, probe lines | 014, 015, 016, 020, 021 |
| FR-R03G2002-011 typed refusals `r3-g20.solver` | 010, 011 |
| FR-R03G2002-012 R03-F07 parts, `PuzzleValidator` | 014, 015 |
| FR-R03G2002-013 two lifts, Pendulum Timeglass migration | 002 … 007, 017, 018, 026 |
| SC-R03G2002-001 model table, breadth-first count | 009, 020 |
| SC-R03G2002-002 plain enumeration count | 009, 020 |
| SC-R03G2002-003 11 budget boundaries, 7 refusals, one board | 008, 009, 010 |
| SC-R03G2002-004 certificates, 6 tampered | 012, 013 |
| SC-R03G2002-005 contrast reason and commit | 009, 012 |
| SC-R03G2002-006 digest on 3 runtimes, `lockedGate` | 014, 020, 021, 025 |
| SC-R03G2002-007 `PuzzleValidator` on 5 levels | 014 |
| SC-R03G2002-008 counterexamples, 20 R03-G20-01 pins | 001, 009, 020, 025, 027 |
| SC-R03G2002-009 lifts, memo runs, migration pins, 17 baseline lines | 001, 003 … 007, 010, 017, 018, 026 |

## Per-story mapping

| Story | Tasks |
|---|---|
| Foundational (lifts, board rule) | 003 … 008 |
| US1 minimal checkable witness (P1) | 009, 011 (verified by 012, 013) |
| US2 bounded, sound search (P1) | 009, 010, 011 |
| US3 uniqueness and impossibility proven (P1) | 012, 013 |
| US4 rejection case (P1) | 009, 011 (contrast), 012, 013 (commit) |
| US5 replay digest (P2) | 014, 015, 016, 020 (pin), 021, 025 |
| Migration (C3) | 017, 018 |
| Cross-cutting | 001, 002, 019, 022 … 034 |

## Analyze amendments (2026-12-25)

Read-only analyze of spec, plan, research, data model, contract, quickstart, both checklists and this file against
the committed `TimeLockLabyrinth` Core and CoreTests, `PendulumTimeglassSolver.swift` and its tests,
VisualCoreSimulation and its tests, `docs/api/visualcore-public-api.txt`, `.github/workflows/ci.yml` and
`Packages/ExperiencesRound03/Package.swift` at HEAD `9c00c4b6a`, and the g2002 model (`python3 run_all.py` re-run:
prediction digest `4a3e66fd…`, equal; `check_spec.py` passes on the amended spec). No CRITICAL finding; 2 HIGH,
6 MEDIUM, 11 LOW. data-model.md and checklists/requirements.md unchanged.

- H1 (HIGH): the Pendulum Timeglass base. `780f1dd91` (R03-G19-03 T-035 … T-038, after `4d8d3413e`) changed
  `PendulumTimeglassCurriculumTests.swift` (6 + / 5 −), so `baseline-timeglass` (`4d8d3413e HEAD -- PT`) and
  `timeglass-diff` (`4d8d3413e -- PT/CoreTests`) would exit 1, and T-018's `git log -1` check reads `780f1dd91`.
  `PendulumTimeglassSolver.swift` is byte-identical at `14e10f773`, `4d8d3413e`, `780f1dd91` and HEAD. The base is
  now the last commit under `PT/` (`780f1dd91` at analyze; a later one, e.g. from R03-G19-03's open converge,
  replaces it and is named in the tick). Changed: T-001, T-017, T-018, Install window, Lessons (exact argvs), Facts;
  plan Summary 5, Ordering 4, rows 10, 11, 14; research §0, S11; quickstart 5; spec §Lessons (Install window),
  §Exit gates; checklist CHK056, CHK057.
- H2 (HIGH): the solver commit was made inside T-020 with the ticks of T-016, T-021 and T-022, whose evidence runs
  later, while T-023 and T-024 were "before the solver commit" but ordered after T-022. Now T-023 and T-024 run on
  the working tree after `build-tll` and before T-020; the solver commit ticks T-008 … T-015, T-019, T-020, T-023,
  T-024; T-016 with T-021 and T-022 are committed each with its tick. Changed: Commits, T-020, T-021, T-022,
  Phase 8 heading, Dependencies.
- M1 (MEDIUM): plan and research called R03-G19-03's commit pending. It landed as `4d8d3413e` (curriculum, resource
  line of `Package.swift`) and did not touch `PendulumTimeglassSolver.swift` (verified: `git log` of the file ends
  at `14e10f773`; same blob hash at both commits). Changed: plan Summary 5, dependency-graph note, Ordering heading
  and 4, rows 10, 11, 14; research §0; quickstart 5; T-032's reconcile item.
- M2 (MEDIUM): the RECORD rule. Spec §Assumptions and CHK036 said a "RECORD" pin "prints and records an issue";
  plan rows 6 … 8, research S9, the contract and this file use a non-failing helper. One rule now: while the pin
  reads "RECORD" a non-failing helper prints `PROBE replay-digest <hex>` and passes; the value is written after two
  agreeing exit-0 host runs; a sealed gate never holds "RECORD" (`pin-set`). R03-G19-02's converge (its T-014) moved
  its pin to `checkPin` only because its own contract required `checkPin`; here every artifact names the helper, so
  converge has nothing to append for it. Changed: spec §Assumptions; checklist CHK036; contract Pins; research S9;
  quickstart intro; RECORD rule bullet (exact `PROBE` pattern, see L8).
- M3 (MEDIUM): group c figures. Spec, plan and CHK051 estimated from `R03-G18-03.ci-mirror-c` 357.4 s (plan:
  380 … 395 s "plus whatever R03-G19-03 adds"; CHK051 a 450 … 465 s linear sum). The current figure is
  `R03-G19-03.ci-mirror-c` 348.3 s with the new Pendulum Timeglass suites (log
  `.autonomy/logs/migration/R03-G19-03.ci-mirror-c.log`: 16 test bundles run one after another, suites of a bundle in
  parallel; Time-Lock Labyrinth bundle 2.1 s, Pendulum Timeglass 44.7 s). Estimate about 368 … 383 s everywhere.
  Changed: spec §Lessons; plan CI group timing; research S15; quickstart 7; checklist CHK051.
- M4 (MEDIUM): the move threshold. Spec, plan, research and T-027 moved a game past 432 s; R03-G19-03 moved past 459 s.
  One rule now: a warning above 432 s (80 %), recorded in research §Tuning; the move of the heaviest
  stored-curriculum game to group d past 459 s (85 %). Changed: spec §Lessons, §Exit gates; plan; research S15;
  quickstart 7; T-027; checklist CHK051.
- M5 (MEDIUM): run-check names. The rerun rule "`<check>-r2` after a failure" collided with planned names
  (`build-r2`, `build-r3`, `documented-decls-r2`, `docs-r2`, `ci-mirror-c-r2`). Planned builds are now `build-pt`
  (T-018) and `build-tll` (T-019); reruns and later runs take the next free `-rN`; only the RECORD runs
  `host-core-r2`/`-r3` are planned `-rN` names. Every name is unique. Changed: Evidence bullet, T-002, T-018, T-019,
  T-027, T-032; plan "Check names".
- M6 (MEDIUM): the install-window process check had three forms (`'swift-build|xcodebuild'` in spec and plan, which
  misses a running `swift test`; two calls here). One pattern everywhere: `pgrep -fl
  'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing. The `pgrep -fl xcodebuild` before a simulator
  pair stays. Changed: spec §Lessons; plan Ordering 3; Install window; T-007.
- L1 (LOW): plan §Reasons row 7 listed `sf-03` and `sf-06` as witnesses; both are unsolvable (model `gen.py`), so the
  row names `locked`, `sf-01`, `sf-09`, `sf-20` and points to T-012 for the two certificates. Changed: plan row 7
  (this file's table already said so).
- L2 (LOW): board-rule tests and `isBoard` placement. Tests stay in `TimeLockLabyrinthSolverTests.swift` (agent C,
  T-009), not R03-G20-01's `TimeLockLabyrinthPuzzleTests.swift`, which stays unedited (one writer; its 2 `checkPin`
  sites untouched); R03-G19-02 put its board tests in the puzzle test file because that file was its lead's. The
  contract said "inside the struct", T-008 "an extension": an additive extension in the same file, as
  `PendulumTimeglassPuzzle.isBoard`. Changed: contract; spec §Proposed files; plan row C; T-009.
- L3 (LOW): two type-check scratch paths are kept on purpose: `.build-typecheck` (round three, the earlier gates'
  warm cache) and `.build/typecheck-vc` (VisualCore alone); one path for two package roots rebuilds in full at every
  switch. Both git-ignored. Changed: plan "Type-check scratch paths"; research S16.
- L4 (LOW): plan row 11's `timeglass-lines` argv used a pipe form; it now uses T-018's `diff <(…) <(…)` form.
- L5 (LOW): T-012 said "domain sizes one entry short"; the model's `cx.py` checks 13 sizes (one longer). Both give
  `.size`; the test follows the model. Changed: T-012.
- L6 (LOW): T-001's grep list now also names `LabyrinthModelRow`, `LabyrinthReplayScript`, `pinnedReplayDigest` and
  the four new suite names (none exists under `Packages/` at analyze). Changed: T-001; research §0.
- L7 (LOW): the five non-board starts and `000|011|000` rest on the Swift rule; the model's `is_board` (`base.py`)
  is not printed by `run_all.py`. T-020 records in research §Tuning which of them it refuses (R03-G19-02 F9).
- L8 (LOW): `PROBE replay-digest <hex>` appears twice in a `host-core` log (helper and probe suite) and shares its
  prefix with `PROBE replay-digest-model`; the pair is read with `^PROBE replay-digest [0-9a-f]{64}$`. Changed:
  RECORD rule bullet.
- L9 (LOW): spec "nothing here depends on them" now names the one ordering dependency (the Pendulum Timeglass
  install after R03-G19-03's commits). Changed: spec Canonical overrides.
- L10 (LOW): Facts and Install window named R03-G19-03's T-035 … T-040 open and the `4d8d3413e` diff empty; at
  analyze T-034, T-039 and T-040 are open and `780f1dd91` is the base. Changed: Facts, Install window.
- L11 (LOW, constitution VI): the two lifts are recorded as research S1 and S2 (ADR-style), as R03-G11-02's lift,
  without a new file in `docs/decisions/`; accepted by that precedent (additive types in an existing module, no
  boundary or dependency change). No change.

### Stale assumptions to verify before execution

- The base `780f1dd91` holds until R03-G19-03's converge or record commits under `PT/`; T-001 and T-018 re-read
  `git log -1 --format=%h -- Packages/ExperiencesRound03/PendulumTimeglass`.
- `R03-G19-03.ci-mirror-c` (348.3 s) is the latest group c mirror and group c (`ci.yml` line 312) still names 14
  games; T-027 re-reads both.
- Pendulum Timeglass still runs 168 tests (`R03-G19-03.host-core-r4`); T-018 compares with the latest R03-G19-03 run.
- The VisualCore baseline still has 6,493 declaration lines and none of the 17 lift lines (checked at analyze).

Lead note at install (2026-12-25): after this analyze, R03-G19-03's implement round 2 (`d6da94db4`) changed
`PendulumTimeglassCompilerTests.swift` and `PendulumTimeglassCurriculumTests.swift` again; per H1 the Pendulum
Timeglass base is the last commit under `PT/` read at T-001 and again at T-018, so it is `d6da94db4` today or any later
R03-G19-03 commit, named in the tick. `PendulumTimeglassSolver.swift` is still byte-identical to `4d8d3413e`.

## Reconcile amendments (2026-12-25, T-032)

The text was brought into line with the installed code (`BlockJudgementMemo.swift`, `BinaryBlockSearch.swift`,
`TimeLockLabyrinthSolver.swift`, `TimeLockLabyrinthReplay.swift`, the `isBoard` extension of
`TimeLockLabyrinthPuzzle.swift`, the three new test files and the migrated `PendulumTimeglassSolver.swift`), the ticks
of T-001 … T-031, the run-check records and research §Tuning. No source changed, so no `documented-decls-rN` or
`documented-api-rN` run is needed; the two test files below changed in comments only.

- R1 contracts/solver.md, now "as installed": every public and internal declaration read from the sources. Added
  the memo's private `keys` and `judgements`; the replay's internal `action(_:in:tick:)` and its private
  `applyIgnoringResult` and `playFingerprint` (the `digest` call names them); the `isBoard` extension block; the
  test-side names as installed (`LabyrinthSolverFixtures`' typealiases `Level`, `E`, `F`, `sfID(_:)`, `make(…)`,
  `static let table`; `LabyrinthReplayScript.table`, `actions`, `build()`, `actionFiveSlotTwo()`; the private
  `ReplayLevels`; `pinnedReplayDigest` with its pinned value; `LabyrinthSolverProbeTests.wideBudget` and
  `milliseconds(_:)`; the suites' test counts 29 / 17 / 2 and the lifts' 9 / 5); the lift test rows as installed
  (`blockSize` 0, `blocks` −1, `blocks` `Int.max` with `blockSize` 2; `BlockToggle` hashing; memo `blocks` −3 and
  1,000); `verify`'s order and its action-count guard; Pendulum Timeglass's line ranges (299 lines: `searched`
  174 … 235, `contrast` 246 … 257, the wrapper 269 … 299; the contract said "lines from 179 on"); the pin state.
- R2 `plainCount` wording: it counts with `LabyrinthFixtures.plainJudge` (the physical judgement, flag ignored), not
  `plainVerdict`, which would count 0 on cx-flag whose certificate proves 1 (research §Tuning). Changed: contract
  §Tests, data-model fixtures.
- R3 cx-flag fingerprint: the installed test asserts
  `e39f33b38aca008e107a93ed0cb9415f87b3792c369c2d7c7310dcd00107fe99`; the model's
  `c73ff2714a0ee337b90ed981e13d048086b2f5ba5b889260e243e165d0b73a51` is the hash of cx-flag's data with the flag
  false (g2001 `pins.level_json` writes the flag only for cx-swap and cx-hold). Changed: spec §Counterexamples 2,
  contract, data-model, plan "Deterministic fixture format", quickstart 3. The full `c73ff…` string stays in the spec,
  labelled as the unflagged hash, because the model's `check_spec.py` requires it. This file's Fixtures bullet and
  T-009's description, and checklist CHK041, still call `c73ff…` cx-flag's model fingerprint; this entry supersedes
  them (T-009 and T-010's ticks and research §Tuning record the trace); they are not rewritten, since T-032 changes
  no other task text here and the checklists are not in its list.
- R4 Pendulum Timeglass base: the plan named `780f1dd91`; T-001 (`baseline-timeglass`) and T-018 (`timeglass-diff`,
  `timeglass-lines-r2`) used `d6da94db4`, the last commit under `PendulumTimeglass/` at install (R03-G19-03 implement
  round 2, test files only), as the rule of plan Ordering 4 and the lead note above require. Changed: plan Summary 5,
  Ordering 4, rows 10, 11, 14; spec §Lessons (Install window), §Exit gates; research §0, S11, §Tuning; quickstart 5.
  The Install window bullet, Lessons carried and Facts of this file keep `780f1dd91` as the analyze-time value.
- R5 `timeglass-lines`: the planned `bash -c 'diff <(…) <(…)'` is refused as evidence and the first `cmp` form exited
  1; plan row 11 now names `timeglass-lines-r2` (`python3 scripts/compare_line_range.py d6da94db4 … 174 178`), and the
  plan file table, the spec's file list and Scale/Scope name the tool and its script test (T-018).
- R6 R03-G19-03's curriculum commit is `4d8d3413e` (plan, spec, research §0; confirmed by `git log`).
- R7 Group c: `ci-mirror-c` measured 383.97 s (T-027), under the 432 s warning line and the 459 s move line; no
  warning, no move. Changed: plan CI group timing, spec §Lessons, quickstart 7.
- R8 plan §Reasons that cannot fire names each installed test (as research §Tuning and T-022); the source-code heading
  and the spec's "Proposed files" heading no longer say "proposals" or "not yet built"; data-model.md is "as
  installed" (memo depths from 64 on, the replay digest value, the fixture helpers, the plain count, the script).
- R9 research §0 gains the installed state (149 and 210 declarations, 6,510 baseline lines, the migration commit
  `a4c738155` and the Pendulum Timeglass line ranges); research §Tuning gains the Pendulum Timeglass base entry.
- R10 Test file comments (no code change): `TimeLockLabyrinthReplayTests.swift`'s header and the
  `pinnedReplayDigest` doc no longer describe the pin as "RECORD until …" or the model value as "not asserted";
  `TimeLockLabyrinthSolverTests.swift`'s header, `cxFlag()` doc and the fingerprint test's comment name `c73ff…` as
  the model's unflagged hash rather than "the spec's" value.
- R11 T-034's `pin-set` check: `bash -c '! grep …'` is refused by run-check; it is now `grep -L
  'pinnedReplayDigest: String = "RECORD"'
  Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/TimeLockLabyrinthReplayTests.swift`, exit 0 when no
  "RECORD" pin is present and 1 otherwise (verified by the lead). Only T-034's Check text changed; no box was ticked.
- R12 (2026-12-25, found by R03-G21-02's checklist): BSD `/usr/bin/grep -L`, which run-check runs without a shell,
  exits 1 when it lists the file (pattern absent) and 0 when it lists none, so R11's form would fail on a correct
  tree; R11's "verified" was wrong. T-034's `pin-set` is now `git grep --no-index -L … -- <file>`, which exits 0 and
  lists the file exactly when the pattern is absent (both forms measured by the lead on 2026-12-25). Only T-034's
  Check text changed; no box was ticked.

## Phase 14: Convergence

- [X] T-R03G2002-035 (lead) Re-verify and tick T-R03G2002-002 per tasks.md T-R03G2002-002 and FR-R03G2002-013
  (partial): every cross-agent name installed at T-007, T-018 and T-019 matches the frozen list; cite `build`,
  `build-pt`, `build-tll` and a fresh round-three build. Check: `--name build-r2 -- timeout 540 swift build
  --package-path Packages/ExperiencesRound03 --build-tests`. — Verified 2026-12-25: build-r2 exit 0 (round three with tests); the 48 frozen names found in the installed sources and tests; T-002 ticked
