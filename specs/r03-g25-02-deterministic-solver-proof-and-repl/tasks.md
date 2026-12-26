# Tasks: R03-G25-02 — Geode Locksmith: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/solver.md](contracts/solver.md), [quickstart.md](quickstart.md),
[checklists/solver.md](checklists/solver.md), [checklists/requirements.md](checklists/requirements.md)

**Format**: `T-R03G2502-### [P?] [US?] (owner) Description` — `[P]` runs in parallel (different files, no open
dependency); `[USn]` names the user story of spec.md; the owner is the lead or agent B … D (§Ownership below).

**Device work waits for ImplementationLock-100.** This feature is pure CPU logic (spec §Canonical overrides:
device-only items none, owner-only items none). No task here installs, launches or tests anything on a physical
device; `python3 scripts/migration_ledger.py guard-device` stays closed until ImplementationLock-100 is recorded, and
any later device observation of this solver is tagged for after it (D1 → D2 → D3). **No task carries `[device]` and
no task carries `[owner]`**: the solver, its checkers and its replay are host- and simulator-testable values, and no
step needs signing, a credential, a purchase, an agreement, App Store Connect, a device operating system or a device
prompt. Developer Tools is enabled on this Mac since 2026-12-24 (plan §Simulator matrix), so the simulator pair needs
no owner step either.

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G25-02 --name <check> [--timeout <s>] --
  <argv>`, argument lists only (no `bash -c`, no `python3 -c`, no pipe, no redirection; the `|` inside a `--filter`
  value is regular-expression alternation in one argument), relative paths only (never an absolute or scratchpad path in
  an argv) and a new name for every run (the next free `-rN` of its stem after a failure or a change; planned names
  never take a `-rN` suffix but the RECORD runs `host-core-r2` and `host-core-r3`). The 26 names and argvs are plan.md
  §Compile and test plan; the conditional names outside them (plan §Conditional run-checks: `reference-1` and
  `reference-2` only if this gate changes a VisualCore file; `ci-mirror-d`, `ci-mirror-e` and `ci-mirror-a-rN` only if
  group a passes 459 s, `ci-mirror-a-rN` also after a change under `Packages` that follows T-033; `docs-rN` after a
  document change that follows T-029; `ci-read-rN` with `--limit 10` when the run that first contains the solver
  commit is no longer among the three listed (analyze A7); `host-core-rN` and any other `-rN` after a failure, a
  change or the 30 s split)
  run only when their trigger fires and are named in the tick; each task writes its argvs out in full after "Check:".
  Every run stays under 540 s (`timeout 540` or `--max-seconds`); a run that nears it is split by whole test classes
  into `<check>-a` and `<check>-b`.
- **Ticks:** a task is ticked only on a run-check whose recorded `exit=` reads 0, read before the tick (never chained
  after a run-check unread); an agent's report is never evidence. The tick line cites the date, the check name and
  `exit=0`, and copies every count as the log prints it ("Test run with N tests in M suites", "public declarations:
  N; undocumented: M", a `PROBE` or `RECORD` line, a "Suite … passed after N seconds" line); a count is never
  recounted or taken from an agent's report (R03-G21-02 Reconcile R2). A check that failed keeps its record and is
  named in the tick with the fix; the cited run is the first exit-0 run after the fix. No run-check, tick or ledger
  write while the script tests of this or another gate run.
- **Commits:** commit after each task with explicit paths (never `git commit -a`; `tick_task` is given the task's
  paths; `git status --short` read first) and no trailers. One code commit:
  - **The solver commit** (end of T-023, after the working-tree scans T-020 … T-022): the five Geode Locksmith files
    with the pinned digest, research §1 and §Tuning so far, and the ticks of T-002 … T-017 and T-019 … T-023. T-018
    (the probe suite; its evidence includes `probe`) is ticked with T-024; T-025, T-026 and T-027 are committed each
    with its tick (R03-G23-02 analyze amendment A12).
  - **No `ci.yml` commit** (clarify Q17): `GeodeLocksmith` already runs in round-three host group a
    (`.github/workflows/ci.yml:296`, R03-G23-02's move `bfb3a760a`). Only the 459 s rule (T-033) could add one, in its
    own commit with a dated comment.
  - Push in batches after `python3 scripts/prepush_scan.py` passes: the solver commit goes out with the ticks of T-024
    … T-026 (T-026's push step; CI then runs the new suites in group a as they will stay); later commits every gate
    step or about 30 minutes; never let pushes pile up behind a queued run.
  - **Shared files:** `README.md` and `docs/automatedtesting.md` may hold other gates' committed changes or
    uncommitted hunks (at tasks time `README.md` is modified in the working tree by another gate: line 121 and lines
    144 … 145; the R03-G25 row is line 136). Each is re-read at the task that touches it. `README.md` is staged only as
    a blob (T-029, T-033, T-034; research S16): the edit is applied to a scratchpad copy of `git show HEAD:README.md`,
    written with `git hash-object -w <copy>` and staged with `git update-index --cacheinfo 100644,<blob>,README.md`;
    `git diff --cached -- README.md` shows only this gate's hunks, the same edit is made in the working tree and its
    foreign hunks stay unstaged; never `git add README.md`. `docs/automatedtesting.md` is staged by its own hunks only
    (`git diff -U0 -- docs/automatedtesting.md` cut to the own hunks, then `git apply --cached --unidiff-zero`).
    `.build/` and `.build-typecheck/` are git-ignored and never staged; other gates' untracked files and check records
    are never staged here.
- **No VisualCore change, so no lift window; the step is the install (T-019)** (spec §Lessons; Q13; plan §Install and
  ordering). Every build of `Packages/ExperiencesRound03` compiles the whole round-three package and the VisualCore
  products it uses, so the five game files are copied in at one quiet point: `pgrep -fl
  'xcodebuild|swift-build|swift-test|swift-frontend'` prints no run of this repository, no other gate's chain,
  script-test run or build is running and no foreign uncommitted file lies under `Packages`; `git status --short
  Packages .github` and `git log --oneline -5` are read first. A foreign uncommitted file under `Packages` (for example
  R03-G24-02's five Snowflake Foundry files between its install and its solver commit) defers the install (named in
  the tick), and so does any running R03-G24-02 `build`, RECORD run (`host-core` … `host-core-r3`) or `probe`; while
  this gate's five files are uncommitted (T-019 … T-023), R03-G24-02 runs nothing that compiles the package: the two
  install-to-solver-commit windows never overlap, the first installer commits its solver before the other copies in
  (analyze A8). The status is empty at tasks time (HEAD `ee0e1d3a5`) and at analyze (HEAD `25c9d92e7`, §Facts). A
  failure in a foreign committed file is named, never edited here. Nothing is edited in the working tree while a run
  compiles it; agents draft in scratchpad copies (lesson "no source edits during a chain").
- **Ownership** (one writer per file; at most ten agents; agents never build, run `swift test`, commit or push). The
  agent letters follow R03-G24-02 (A, a lift agent, is not used); plan §File ownership and contracts/solver.md use the
  same letters:
  - Lead: installs every agent file; `README.md` (staged blob), `docs/automatedtesting.md`, the spec documents, the
    contract compile (T-002), the digest pin (one line of D's replay test file, after installation), every run, pin,
    tick, commit and push. No `Package.swift`, `ci.yml` (unless the 459 s rule fires), VisualCore or R03-G25-01 file
    is edited.
  - Agent B (the solver): `Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithSolver.swift` (with the
    additive `GeodeLocksmithPuzzle.isBoard` extension); calls `CheapestDialSearch.run(sizes:start:wraps:budget:
    keepLimit:violated:)` and `PuzzleContrast.first` by their committed signatures, never a copy, never the unit-cost
    overload and never `ProductSearch.run` or `CheapestSolution(` by hand.
  - Agent C (solver tests and fixtures): `.../CoreTests/GeodeLocksmithSolverTests.swift` with the file-scope `struct
    GeodeLocksmithModelRow`, the internal `enum GeodeLocksmithSolverFixtures` and `@Suite struct
    GeodeLocksmithSolverTests` (30 tests).
  - Agent D (replay, replay tests, probe): `.../Core/GeodeLocksmithReplay.swift`,
    `.../CoreTests/GeodeLocksmithReplayTests.swift` (with `enum GeodeLocksmithReplayScript` and the private `enum
    ReplayLevels`; 16 tests) and `.../CoreTests/GeodeLocksmithSolverProbeTests.swift` (4 tests; the only printer of
    `PROBE ` lines); uses C's `GeodeLocksmithSolverFixtures`, B's internal `GeodeLocksmithSolver.editDistance` and
    R03-G25-01's `GeodeLocksmithFixtures`, never a second enumeration, distance or fixture copy. D's three files may
    go to D1 … D3 with the same frozen list (then up to five agents).
  - An agent's ownership ends at installation; afterwards the lead edits the file.
- **Frozen name list** (T-003; R03-G18-03 T-021 lesson): before the agents start, the lead hands each the same list,
  each name with `static let` / `static func` / `init` / member, argument labels, `throws(…)`, optionality and return
  type, as compiled at T-002:
  - committed VisualCoreSimulation and VisualCoreMath (contract §Committed signatures called):
    `CheapestDialSearch.run(sizes: [Int], start: [Int], wraps: [Bool], budget: Int, keepLimit: Int, violated:
    (_ prefix: [Int]) -> Int?) throws(ProductSearchError) -> CheapestDialOutcome?` (`CheapestDialSearch.swift:68`);
    the unit-cost `run(sizes:start:budget:keepLimit:violated:)` (`:106`, solver test 16 only); `CheapestDialOutcome`
    (`:14`; `search`, `best`, `bestCost`, `bestChanged`, `steps: [(index: Int, delta: Int)]?`; `Sendable`, not
    `Equatable`); `ProductSearchOutcome` (`work`, `finished`, `solutionCount`, `refutation`;
    `ProductRefutation.swift:67`); `ProductSearchError` (`:44`; `domain(index:)`, `variables(Int)`, `budget(Int)`,
    `keepLimit(Int)`); `ProductRefutation(domainSizes:entries:)` (`:21`), `RefutationEntry` (`:10`,
    `deadEnd(prefix:constraint:)` or `solution(_:)`); `RefutationError` (`:166`: `.size(String)`, `.gap(entry:)`,
    `.overlap(entry:)`, `.incomplete`, `.notViolated(entry:)`, `.notSolved(entry:)`); `RefutationChecker.verify(_:
    violates:solves:) throws(RefutationError) -> Int` (`:211`); `PuzzleContrast.first(_:from:reason:) -> (move:,
    reason:)?` (`PuzzleContrast.swift:22`); `PuzzleReplay.digest(from:actions:apply:fingerprint:)`
    (`PuzzleReplay.swift:24`), `replayed(_:moves:from:)` (`:49`); `RingTurns.costRows(from:sizes:wraps:) -> [[Int]]?`
    (`RingTurns.swift:173`); `FingerprintChain()`, `append(_:)`, `digest`; and, in the tests only,
    `PuzzleShortestPath.search(_:from:budget:isGoal:) throws(ShortestPathError) -> ShortestPathOutcome<Rules>`
    (`PuzzleShortestPath.swift:63`; `found`, `exhausted`, `unfinished`, `:27`), `PuzzleValidator.certify(_:rules:)`
    (`PuzzleValidator.swift:26`), `FairnessBudget(minLength:maxLength:maxBranching:nodeBudget:)`
    (`PuzzleRules.swift:53`), `PuzzleLevel(rulesID:start:solution:uniqueness:budget:seed:)` (`PuzzleLevel.swift:35`);
    `ReasonCodedError` (`ReasonCodedError.swift:8`);
  - every public and internal declaration of contracts/solver.md: `GeodeLocksmithSolverError` (`budget(Int)`,
    `start(String)`, `reasonCode` "r3-g25.solver"), `GeodeLocksmithContrast(move:reason:)`, `GeodeLocksmithWitness`
    (public memberwise init with the eight labels `target:moves:changedEntries:solutionCount:work:contrast:
    certificate:contradictsFlag:`, `moveCount`, `isUnique`), `GeodeLocksmithSolverResult` (four cases with their
    labels), `GeodeLocksmithSolver.solve(_:start:budget:) throws(GeodeLocksmithSolverError) ->
    GeodeLocksmithSolverResult`, `defaultBudget` 20,000, `maxBudget` (the solver's 100,000,000;
    `GeodeLocksmithLevel.maxBudget` is the level's 40), `certificateLimit` 65,536, the internal `searched(_:start:
    budget:) throws(GeodeLocksmithSolverError) -> (result:, sizes: [Int], outcome: CheapestDialOutcome?)`,
    `startValues(_:_:) -> [Int]`, `wraps(_:) -> [Bool]`, `move(_:index:step:) -> GeodeLocksmithEdit?`,
    `editDistance(_:from:to:) -> Int?`, `contrast(_:target:) -> GeodeLocksmithContrast?`,
    `GeodeLocksmithPuzzle.isBoard(_:) -> Bool`; `GeodeLocksmithReplay.digest(_:actions:) -> String`,
    `actions(for:in:) -> [GeodeLocksmithAction]`, `verify(_:witness:) -> Bool`, `verifyCertificate(_:_:)
    throws(RefutationError) -> Int`, `pipelineParts(_:) -> (solution:, shortest:, explored:)`, the internal
    `action(_:in:tick:) -> GeodeLocksmithAction?`;
  - C's fixture API (contract §Tests): `GeodeLocksmithModelRow` (17 fields in the contract's order: `id`, `kind`,
    `edits: [String]`, `budget`, `changed`, `solutions`, `work`, `entries`, `deadEnds: [Int]`, `start`,
    `startJudgement`, `target: String?`, `contrast: String?`, `explored: Int?`, `reach`, `verifies`, `flagged`;
    `init?(line:)`, one `;`-separated line in that field order, edits joined by `,` with ASCII `+` and `-`, dead ends
    `c0,c1`, `-` for an empty edit list or a nil, `true`/`false`; the line format as frozen by contracts/solver.md
    §Tests); `GeodeLocksmithSolverFixtures` (`typealias Level`, `E`, `F`): `cxPinned()`, `cxShort()`, `cxFlag()`,
    `worst()`, `sd(_:)`, `make(_:rings:crystals:start:locked:budget:flagged:target:)` — each `throws(E) -> Level`;
    `modelLevels() throws(E) -> [Level]`; `sdID(_:) -> String`; `plainCount(_:) -> Int`; `breadthFirst(_:) ->
    (length: Int, target: GeodeLocksmithState, explored: Int)?`; `wholeTree(_:) -> Int`; `editText(_:) -> String`;
    `static let table: [String]`; `rows() -> [GeodeLocksmithModelRow]`;
  - D's test API: `enum GeodeLocksmithReplayScript` (`static let table: [String]`, `static let actions:
    [GeodeLocksmithAction]`, `fields(_:) -> [String]`, `build() -> [GeodeLocksmithAction]`, `actionFifteenV2() ->
    [GeodeLocksmithAction]`), `GeodeLocksmithReplayTests.pinnedReplayDigest: String` (exactly `static let
    pinnedReplayDigest: String = "RECORD"` until the pin), `GeodeLocksmithReplayTests.modelReplayDigest: String`, the
    probe's `GeodeLocksmithSolverProbeTests.milliseconds(_ duration: Duration) -> Int64` (whole milliseconds,
    truncated) and `work(_ result: GeodeLocksmithSolverResult) -> Int` (internal `static func`s);
  - the committed call forms of `GeodeLocksmithTestFixtures.swift` (contract §Committed test fixtures, read at
    `a59f998c5`): the free function `checkPin(_ label: String, _ actual: String, _ pinned: String, sourceLocation:
    SourceLocation = #_sourceLocation)` :30 (records an Issue on "RECORD", :34; never used for the new pin); `enum
    GeodeLocksmithFixtures` :40 with `columns(_:)` :46, `cells(_:) -> [HexCell]` :57, `level(_:rings:crystals:start:
    locked:target:budget:certified:) throws(E) -> Level` :70 (id "r03-g25-" + name; `locked` and `certified`
    defaulted), each `static func … throws(GeodeLocksmithError) -> GeodeLocksmithLevel`: `fxSmall()` :85, `cxMass()`
    :92, `cxShape()` :99, `cxCleave()` :106, `solo()` :115, `locked()` :122, `plain()` :129, `deep()` :136, `wide()`
    :144, `tight()` :152, `all() throws(E) -> [Level]` :158; `variant(_ level: Level, target: [HexCell], start: State)
    throws(E) -> Level` :165; `allStates(_ level: Level) -> [State]` :179; `state(_ line: String) -> State` :211;
    `struct GeodeLocksmithLCG` :224 (`init(seed: UInt64 = 1)` :229, `mutating func next(below bound: Int) -> Int`
    :234; not used at run time); `enum GeodeLocksmithPlain` :244 with `placed(_:_:ring:)` :283, `key(_:_:)` :309,
    `judgeText(_:_:) -> String` :324 (physical, flag ignored).
  T-019 compares every cross-agent reference with this list before the first build.
- **Fixtures (deterministic; no random source, clock or floating point in any test but the printed times of the probe
  suite):** R03-G25-01's ten fixed levels (read-only); the data-only `r03-g25-cx-pinned` (locked's data with both rings
  locked, flagged), `r03-g25-cx-short` (fx-small's data with budget 3), `r03-g25-cx-flag` (locked's data, flagged) and
  `r03-g25-worst` (R 3, every ring-1 and ring-2 cell plus the twelve ring-3 cells of spec §Model predictions, start
  `000/0/-3`, no lock, the 18-cell target of rings 1 and 2, budget 40, flagged) with data and fingerprints as
  data-model.md §Test fixtures; the 12 seeded levels `r03-g25-sd-01 … 12` of spec §Seeded small levels as literals
  (the model drew them once with seed 2502 through `GeodeLocksmithLCG`, 17 draws; the tests hold the literals, no seed
  at run time; locked rings 0-based: sd-04 `g3` → `[2]`, sd-08 `g1` → `[0]`; full fingerprints, start judgements and
  dead ends per constraint from data-model.md §Model rows). Expected values are the g2502 model's
  (`.autonomy/private/lead-scripts/g2502`, `python3 .autonomy/private/lead-scripts/g2502/run_all.py` from the
  repository root, prediction digest `b0d6decd3e61d1a9d802a8cf98908a24b905df0e15119df0fb929714c430ec6e`, "pins 29
  reproduced 29"), every one copied into the committed documents (spec §Model predictions, data-model.md); a test
  value is never taken from the private folder. A level the initializer refuses, or a value that differs, is traced to
  its cause in the model or the code and recorded in research §Tuning, never re-pinned to the Swift output.
- **RECORD rule** (plan rows 11 … 13 and 25, §The RECORD rule; research S9): the replay digest is the only new pin.
  While `pinnedReplayDigest` is "RECORD" it is read through the non-failing helper `replayDigestIsPinned` (model:
  `SnowflakeFoundryReplayTests.replayDigestIsPinned` if R03-G24-02 has committed it, else
  `MoireObservatoryReplayTests.replayDigestIsPinned`, `MoireObservatoryReplayTests.swift:928`; the printed label
  changed) that prints `RECORD replay-digest <hex>` and `RECORD replay-digest-model <hex>` on every run, before and
  after the pin (R03-G24-02 analyze A3), and passes while the pin reads "RECORD", never through `checkPin`.
  The `PROBE replay-digest` line belongs to the probe suite only, so each host-core log holds one line matching
  `^RECORD replay-digest [0-9a-f]{64}$` and one matching `^PROBE replay-digest [0-9a-f]{64}$` (the patterns
  exclude `RECORD replay-digest-model`, `PROBE replay-digest-action15-v2` and `PROBE replay-digest-empty`). The pair
  is the first two exit-0 host runs whose four matching lines are equal; the lead then writes the value and the next
  run (`host-core-r3`, or the next free `-rN`) must pass with it. The gate is never sealed with "RECORD"
  (`pin-set`, T-034).
- **Paths:** `GL` is `Packages/ExperiencesRound03/GeodeLocksmith`. Argvs always spell the full relative path.
- **Test time:** each test class under 30 s on the host (measured from the "Suite … passed after" lines, printed,
  never asserted; CI runners are about 3× slower). Every search is at most 10,885 nodes (worst found 3,145, 949 ms in
  the plan-time debug copy under load); there is no worst suite and no fallback budget. The class nearest the line is
  the solver suite (tests 22 and 23, the full-vector and prefix sweeps, about 6 s alone and 10 … 15 s beside the other
  suites at plan; research §Measurements). A class above 30 s in a host-core log is recorded in research §Tuning with
  its load; if it repeats in a second log, the two sweep tests move into their own suite in the same file (a dated
  amendment here and in contracts/solver.md, a new `host-core-rN`), never weakened and never silently. No soak,
  endurance or long replay run. Test runs go in their own call (`run_in_background` when long), never with a trailing
  `&`; no two `swift test` runs of one package overlap.
- **Rules for every file:** Swift 6 strict concurrency, `Sendable` values; `///` docs with range, cost and
  determinism on every public and internal declaration; a plain `catch` (never `catch let … as T`) around
  typed-throws calls; loops, not nested closure or nested array literals, for test tables; no e-mail- or UUID-shaped
  literal, absolute path or denylisted ProjectM name; the two Core files never contain `head += 1`,
  `prefix.append(0)`, `ProductSearch.run` or `CheapestSolution(`, and the solver file never `BlockJudgementMemo`, not
  even in a comment; every test that names an edit list plays it (the play or `PuzzleReplay.replayed`) and asserts
  where it ends (R03-G22-02 converge C1); lines at most 120 characters; LF.

## Lessons carried (applied up front)

- **Compile the contract before the agents draft** (spec §Lessons; research §1): T-002, ahead of the briefs, with the
  test-side fixture API (the plan compiled the two Core files and trial suites only).
- **Cross-agent names before the build** (R03-G18-03 T-021): the frozen name list, compared at the install.
- **Exact argvs** (R03-G18-03 T-022; R03-G20-02 R5, R11, R12): every argv is plan.md's or written out in the task;
  the only run-time value is group a's filter for `ci-mirror-a`, re-read from `HEAD` and copied exactly as one
  argument; absence checks use `git grep --no-index -L <pattern> -- <file>`, which lists the file and exits 0 exactly
  when the pattern is absent (BSD `/usr/bin/grep -L`, which run-check resolves, exits 1 when it lists the file).
- **Run-check argvs are argument lists only** (spec §Lessons): no absolute or scratchpad path (memory "no absolute
  paths in evidence env"); the prepush scan is run after each commit that adds check records.
- **Check `exit=` before every tick** (memory "check exit before tick"): the record is read, never assumed.
- **Probe lines are owned per suite** (spec §Lessons; R03-G23-02 analyze N3): the eight FR-R03G2502-010 lines come
  from `GeodeLocksmithSolverProbeTests` alone, each checked present once in the `probe` log (T-024); the replay
  helper prints `RECORD …`, never `PROBE …`.
- **The RECORD helper prints on every run** (R03-G24-02 analyze A3): before and after the pin, so every host-core,
  `core-27` and `core-26` log carries the digest; its doc comment states the rule, not the pin's state.
- **Model rows live in the committed documents** (R03-G24-02 analyze A4, A6): the `GeodeLocksmithModelRow` line format
  is frozen in contracts/solver.md §Tests and the 26 `table` lines with the seeded levels' full fingerprints in
  data-model.md §Model rows; agents and tests copy from there, never from the private model folder.
- **Every reason that cannot fire has an owning test** (R03-G17-03 T-045): spec §Impossible states and plan §Reasons
  that cannot fire, eleven rows, each with its named test (table at T-025).
- **A test that names an edit list must play it** (R03-G22-02 converge C1): the witness, counterexample, trivial,
  offset and tampered-witness tests replay the edits they name (T-006, T-007, T-011, T-012).
- **Doc comments say what the code does** (R03-G21-02 converge T-033): `GeodeLocksmithReplay.verify`'s comment names
  the step at which each false case fails (T-009), and converge reads every new doc comment against FR-R03G2502-009
  first.
- **Counts as logs:** copied from the log, never recounted (R03-G21-02 Reconcile R2).
- **README rows** say "R03-G25-02 implemented, close pending" until `record` (T-029), then "R03-G25-02 pass" (T-034);
  staged only as a blob.
- **Test headers do not go stale** (R03-G20-02 R10; R03-G23-02 R14): no test file comment says "RECORD until …",
  "until then the placeholder" or "not yet confirmed"; the pin's doc states the rule, not the state.
- **CI:** loops, not nested literals; no `catch let … as`; no wall-clock assertion; pushes batched; never `gh run
  watch` on a queued run; never stop work to wait for CI; group a's filter re-read from `HEAD` at run time.
- **Group a's mirror runs once, on the final tree, after converge** (R03-G24-02 analyze A1; clarify Q17): T-033 sits
  after converge in its own phase; a change under `Packages` after it takes the next free `ci-mirror-a-rN`.
- **The record names the first completed CI run that contains the solver commit** (R03-G23-02 T-028, converge T-037;
  R03-G24-02 analyze A8): a later push can cancel the run whose head is the solver commit, so `ci-read` names the first
  completed run whose head contains it, listing more runs by the next free `ci-read-rN` if needed.
- **Shared lessons kept:** package manifest none (no `docs/apps/` folder names Geode Locksmith, §Facts); no new
  candidate registration, no XcodeGen, no API baseline line (memories "package manifest after packaged edit",
  "candidate registration lists", "api baseline with source push" checked and not triggered).

## Phase 1: Setup — baselines, contract compile, briefs

- [X] T-R03G2502-001 (lead) Baseline. Re-read the inputs before any draft is installed: the Geode Locksmith module
  equals its last commit `a59f998c5` in the working tree; the module, VisualCoreSimulation and VisualCoreMath are
  unchanged since the clarify commit `4012a4f6b` at HEAD; the module has 102 public declarations; re-grep that
  `GeodeLocksmithSolver`, `GeodeLocksmithSolverError`, `GeodeLocksmithSolverResult`, `GeodeLocksmithWitness`,
  `GeodeLocksmithContrast`, `GeodeLocksmithReplay`, `GeodeLocksmithSolverFixtures`, `GeodeLocksmithModelRow`,
  `GeodeLocksmithReplayScript`, `GeodeLocksmithSolverTests`, `GeodeLocksmithReplayTests` and
  `GeodeLocksmithSolverProbeTests` have no whole-word match under `Packages/`, and `isBoard`, `editDistance`,
  `pinnedReplayDigest` and `BlockJudgementMemo` none under `GL/` (research §0). Expected: exit 0 and an empty stat for
  each diff; "public declarations: 102; undocumented: 0"; no match. Check: `--name baseline -- git diff --exit-code
  --stat a59f998c5 -- Packages/ExperiencesRound03/GeodeLocksmith`; `--name baseline-head -- git diff --exit-code
  --stat 4012a4f6b HEAD -- Packages/ExperiencesRound03/GeodeLocksmith Packages/VisualCore/Sources/VisualCoreSimulation
  Packages/VisualCore/Sources/VisualCoreMath`; `--name documented-decls-before -- python3 scripts/check_public_api.py
  --packages Packages/ExperiencesRound03/GeodeLocksmith --baseline .build/r03g2502-gl-api.txt --update`. If another
  gate commits under these paths first, the tick names the commit and the reason. Refs: FR-R03G2502-013;
  SC-R03G2502-008, 009. — Verified 2026-12-26: (slip noted) T-001 was not run before the install at T-019; the same inputs were checked afterwards against the committed tree, which holds none of the drafts: baseline-committed (git diff a59f998c5 HEAD on the module) and baseline-head (4012a4f6b HEAD on module, VisualCoreSimulation, VisualCoreMath) exit 0 with empty stats; documented-decls-before on a git-archive export of HEAD 'public declarations: 102; undocumented: 0'; git grep -lw of the 12 new names under Packages at HEAD and of isBoard/editDistance/pinnedReplayDigest/BlockJudgementMemo under GL at HEAD printed nothing
- [X] T-R03G2502-002 (lead) Contract compile (spec §Lessons; research §1), before T-003 and before any agent drafts:
  in a scratchpad copy outside the repository (the plan's trimmed form: `Packages/VisualCore` by path and a
  round-three manifest with only `GeodeLocksmithCore` and `GeodeLocksmithCoreTests`), add the two Core sources with
  every public and internal declaration of contracts/solver.md (bodies as its §Behaviour, or trivial) and test files
  holding C's fixture API (with the frozen `GeodeLocksmithModelRow` line format), D's `GeodeLocksmithReplayScript`,
  `pinnedReplayDigest`, `modelReplayDigest`, the probe's `milliseconds(_:)` and `work(_:)`, the 50 test names of the
  three suites as empty `@Test` functions, and a compile-only file calling every committed fixture form of the frozen
  list once; `timeout 540 swift build --build-tests` in the copy; `check_public_api.py --root <copy> --packages
  Packages/ExperiencesRound03/GeodeLocksmith` (no `--update`) reads 131. A signature that does not compile is
  corrected in contracts/solver.md first and named in research §1 and the tick; the frozen list (T-003) is the
  compiled one. Record in research §1: the date, the build result, the count and the copy's form (scratch, not
  evidence; the tests are). Expected: the build completes; 131; no signature change. Check: `build` (T-019), where the
  installed files compile against the same contract. Refs: FR-R03G2502-001, 006 … 010; SC-R03G2502-009. — Verified 2026-12-26: contract compile in a trimmed scratch copy (VisualCore by path, GeodeLocksmithCore and GeodeLocksmithCoreTests only): swift build --build-tests 'Build complete!' 9.49 s, no warning; check_public_api.py --root <copy> 'public declarations: 131; undocumented: 0'; no contract signature changed; recorded in research section 1; scratch, not evidence (build at T-019 is)
- [X] T-R03G2502-003 (lead) Agent briefs: the frozen name list (as compiled at T-002), the contract, the model values
  each agent's tests need (copied from spec §Model predictions, §Seeded small levels, start states and their
  judgements, §Unit cost against ring-and-line cost, §Refusals, §Tampered certificates, §Validator, §Replay list and
  §Counterexamples, contract §Tests and data-model.md, plus the seeded levels' full fingerprints and the 26 `table`
  lines from data-model.md §Model rows; never re-derived by an agent), the rules for every file and the scratchpad
  target paths; agents B, C and D (or D1 … D3) start together after T-002, tests first (C and D write their tests
  before B's and D's sources are seen). Expected: every cross-agent reference installed at T-019 matches the list
  (mismatches fixed in place and listed in that tick). Check: `build` (T-019). Refs: plan §File ownership; lesson
  R03-G18-03 T-021 (no FR: the names serve every FR). — Verified 2026-12-26: briefs sent to agents B (GeodeLocksmithSolver.swift), C (GeodeLocksmithSolverTests.swift) and D (replay source, replay tests, probe), started together after T-002, each in its own copy of the T-002 scratch build, with the compiled frozen name list, the contract, the model values from spec and data-model.md section Model rows, the file rules and their delivery folders; tests first for C and D; cross-agent references checked at T-019

## Phase 2: Foundational — the shared test fixtures (blocks every story's tests)

- [X] T-R03G2502-004 [P] (agent C) Write the fixture API first in `GL/CoreTests/GeodeLocksmithSolverTests.swift`: the
  file-scope `struct GeodeLocksmithModelRow` (17 fields, `init?(line:)` splitting one `;`-separated line in the frozen
  field order, empty fields kept, a loop) and the internal `enum GeodeLocksmithSolverFixtures`: `cxPinned()` (locked's
  data, rings 0 and 1 locked, `certified: true`), `cxShort()` (fx-small's data, budget 3), `cxFlag()` (locked's data,
  `certified: true`), `worst()` (the data of data-model.md §Test fixtures), each through
  `GeodeLocksmithFixtures.level(_:rings:crystals:start:locked:target:budget:certified:)`;
  `make(_:rings:crystals:start:locked:budget:flagged:target:)` (through the same `level`, id `sdID(n)`) and `sd(_:)`
  with the 12 literals of spec §Seeded small levels (rings, row-major crystals, start line, 0-based locked rings,
  budget, flag, target cells; any other n `preconditionFailure`); `modelLevels()` the 26 in the spec's table order (the
  ten fixed, cx-pinned, cx-short, cx-flag, worst, sd-01 … sd-12); `plainCount` (the states of
  `GeodeLocksmithFixtures.allStates(level)` whose `GeodeLocksmithPlain.judgeText(level, state)` is "solved"; physical,
  the flag ignored); `breadthFirst` (`PuzzleShortestPath.search(GeodeLocksmithPuzzle(level:), from: level.startState,
  budget: 9_072, isGoal: isSolved)`; `found` → length, target, discovered count; nil otherwise); `wholeTree` (1 + Σ_k
  Π_(j < k) sizes[j] over `domainSizes`, in a loop); `editText` (`cut+`, `cut-`, `shift+`, `shift-`, `g<ring + 1>+`,
  `g<ring + 1>-`); `static let table` the 26 rows (the lines of data-model.md §Model rows) and `rows()` built in a
  loop. Then the first test of `@Suite struct GeodeLocksmithSolverTests`, `dataOnlyFixturesMatchTheModel` (contract
  test 1): cx-pinned `74f004640b102d1f1d22d20e40226a3832e83afd0362a46d31ce6dbf6cb4704a`, cx-short
  `b249cc15ccd19516d81d5f743810a9a00806b1b7e47a86eb24140b7f5811c218`, cx-flag
  `4beb07fb6b6136a0d9495a209cbb05413291aaa4370d24f74f4ac54ba89d50c7`, worst
  `539d8d2e566e7618e407ba30237fc3214ae473326ed3eabf094bf471b0642385` and sd-01 (`76778d49…`) … sd-12 (`0ba990a9…`)
  with their full model fingerprints from data-model.md §Model rows (a mismatch is traced against the model's data,
  never re-pinned). Every throwing call inside `do { … } catch { Issue.record(…) }`. Fixtures: as §Fixtures; no seed
  at run time. Check: tick evidence `host-core-r3` (T-023). Refs: SC-R03G2502-001, 002, 008. — Verified 2026-12-26: drafted by its agent against the T-002 compiled contract, installed at T-019 (build exit 0, no warning), every test of it passed in host-core, host-core-r2 and host-core-r3 ('Test run with 120 tests in 8 suites passed', exit 0 each)
- [X] T-R03G2502-005 [P] (agent D) Write the replay script first in `GL/CoreTests/GeodeLocksmithReplayTests.swift`:
  the internal `enum GeodeLocksmithReplayScript` with `static let table` (the 27 rows of spec §Replay list on
  `r03-g25-locked`, one `;`-separated line each: kind `turnRing`/`turnCut`/`shiftCut`/`undo`/`redo`/`restart`/
  `commit`, ring id (empty unless `turnRing`), step, tick, expected `ok` or the `ActionRejected.Reason` raw value, cue
  raw value, state line, edits, outcome text), `fields(_:)` (empty fields kept), `build()` (a loop; an unparsable
  number becomes −1), `static let actions = build()` and `actionFifteenV2()` (row 15's step +1 replaced by −1); and
  the private `enum ReplayLevels`, one loader per level the file reads (`GeodeLocksmithFixtures.fxSmall()`,
  `locked()`; `GeodeLocksmithSolverFixtures.cxShort()`, `cxFlag()`, `sd(_:)`, `modelLevels()`; `fxSmallBudgetFour()`,
  fx-small's fields with budget 4 and id `r03-g25-fx-small-b4` through `GeodeLocksmithFixtures.level` with the
  literals of contracts/solver.md §Tests, analyze A4), each call inside a
  do-catch that records an issue — the only place in the file naming a level loader. Fixtures: the replay list; no
  seed. Check: tick evidence `host-core-r3` (T-023). Refs: FR-R03G2502-010; SC-R03G2502-006. — Verified 2026-12-26: drafted by its agent against the T-002 compiled contract, installed at T-019 (build exit 0, no warning), every test of it passed in host-core, host-core-r2 and host-core-r3 ('Test run with 120 tests in 8 suites passed', exit 0 each)

## Phase 3: User Story 1 — every solvable level has a minimal, checkable witness (P1) 🎯 MVP

- [X] T-R03G2502-006 [P] [US1] (agent C) Tests part 1 in `GL/CoreTests/GeodeLocksmithSolverTests.swift` (9 tests):
  - `modelTableHoldsOnEveryLevel` (contract 2; SC-001): on the 26, verdict, edits (`editText`, in order), changed
    entries, solutions, work, certificate entries, dead ends per constraint, start line, start judgement, target line
    and contrast text equal the row; entries = dead ends + solutions asserted per row;
  - `seededLevelsSplitThreeThreeSix` (contract 3): unsolvable sd-09, -10, -11; unique sd-01, -03, -12; several the
    other six; counted in a loop and asserted 3 / 3 / 6;
  - `solutionCountEqualsThePlainCount` (contract 4; SC-002): `solutionCount` (or 0 when unsolvable) = `plainCount` on
    the 26; 41 solving states in all;
  - `witnessEditsEqualTheBreadthFirstDistance` (contract 5; cannot-fire row 11; Q14; FR-003): on the 18 solvable
    levels `breadthFirst` gives the witness's edit count and the same target; discovered up to the target fx-small
    191, solo 52, locked 31, plain 305, deep 1,218, wide 1,294, tight 5, cx-short 191, cx-flag 31, sd-01 164, -02 245,
    -03 7,994, -04 474, -05 282, -06 20, -07 5,635, -08 36, -12 4,419 (the test's header states that equal targets are
    asserted for these 18 levels only, as an observation, FR-003);
  - `witnessesAreLegalEditsAndReplay` (contract 7; cannot-fire row 8; FR-004): every witness's edits in the shared
    order (normal, offset, free rings inside out), each ±1, each among `GeodeLocksmithPuzzle.moves(in:)` of the state
    it is applied to (no locked ring, the offset inside −R … R), and `PuzzleReplay.replayed` from the start ends at
    the target;
  - acceptance scenarios: `fxSmallIsSolvedInFourEdits` (contract 8; US1-1: from `51/1/1` (`missing:2.-1`), `solved`,
    target `43/2/1`, cut+ g1− g2+ g2+, 3 changed entries, 1 solution, work 145, 120 entries (111, 8), `verify` true;
    the edits replayed reach the target), `tightKeepsTheNearerOfTwoSolutions` (contract 9; US1-2: `12/0/1` by g2−
    from `13/0/1`, 2 solutions, work 169; `12/0/0` judged `solved` too and farther away) and
    `trivialStartsKeepTheWholeSearch` (contract 10; US1-3: locked from `10/4/0` `trivial`, 0 edits, work 49, contrast
    g1+ `excess:1.0`; locked from `10/2/0` `solved` by cut+ cut+, work 49, the edits played);
  - `theOffsetIsALine` (contract 30; edge cases): wide starts at offset 3 = R, its moves list no shift+, and its
    witness slides −1 twice; sd-04 starts at −3 = −R and slides +1 three times; sd-05 turns g1 three times +1 (the
    tie at half a ring); each witness replayed to its target.
  Fixtures: T-004's. Check: tick evidence `host-core-r3` (T-023). Refs: FR-R03G2502-001, 003, 004, 006;
  SC-R03G2502-001, 002. — Verified 2026-12-26: drafted by its agent against the T-002 compiled contract, installed at T-019 (build exit 0, no warning), every test of it passed in host-core, host-core-r2 and host-core-r3 ('Test run with 120 tests in 8 suites passed', exit 0 each)
- [X] T-R03G2502-007 [P] [US1] (agent D) Tests part 1 in `GL/CoreTests/GeodeLocksmithReplayTests.swift`, `@Suite
  struct GeodeLocksmithReplayTests`, the witness side (6 tests):
  - `witnessActionsAreEditsThenCommit` (contract 5): locked's 4 witness actions (`.turnCut(step: 1, tick: 1)`,
    `.turnCut(step: 1, tick: 2)`, `.turnRing(ring: "g1", step: 1, tick: 3)`, `.commit(tick: 4)`) all accepted, the
    play `solved`; the digest equals the chain of the 5 fingerprints collected while replaying them (asserted); model
    `26fc2c3c…` printed beside it, not pinned; fx-small's 5 actions as contract §Behaviour (turnCut(+1, t1),
    turnRing(g1, −1, t2), turnRing(g2, +1, t3), turnRing(g2, +1, t4), commit(t5));
  - `everyWitnessListsItsActionsAndVerifies` (contract 6; cannot-fire row 9): every witness's list has n + 1 entries
    (edit i at tick i + 1, ring ids from `ringID`, then `.commit(tick: n + 1)`); 18 witnesses, `verify` true on 16
    (all but cx-short and cx-flag), each equal to its row's `verifies`;
  - `tamperedWitnessesDoNotVerify` (contract 7): three copies of fx-small's witness (memberwise init, one field
    changed), each `verify` false with its precondition asserted so the case fails where intended: the last edit (g2+)
    dropped — 3 edits against distance 4, the count step (3), `PuzzleReplay.replayed` reaching `42/2/1`; target
    `53/2/1` — `physicalJudge` `missing:-1.1`, the judgement step (2); the first edit swapped to cut− — 4 edits,
    distance 4 kept, `PuzzleReplay.replayed` reaching `43/0/1`, the replay step (4); the untampered witness verifies
    true;
  - `trivialWitnessDoesNotVerify` (contract 10): locked's trivial witness from `10/4/0` is false at the edit-count
    step (0 edits against distance 3 from the level's start `00/2/0`);
  - `certifyAgreesWithWitnesses` (contract 15; SC-007, FR-012): `PuzzleValidator.certify` (uniqueness `.goal`,
    `FairnessBudget(minLength: 1, maxLength: level.budget, …)`) on fx-small, solo, locked, plain, deep, wide, sd-01,
    sd-03, sd-12: valid, shortest 4, 3, 3, 5, 5, 6, 4, 10, 9, one solved state, explored 671, 133, 143, 980, 5,785,
    8,094, 201, 8,161, 7,315 (asserted; spec amendment A2);
  - `pipelinePartsCarryMovesCountAndWork` (contract 16; FR-012): every witness gives (moves, moveCount, work); fx-small
    (its 4 edits, 4, 145).
  Fixtures: `ReplayLevels`; no seed. Check: tick evidence `host-core-r3` (T-023). Refs: FR-R03G2502-004, 009, 012;
  SC-R03G2502-004, 007. — Verified 2026-12-26: drafted by its agent against the T-002 compiled contract, installed at T-019 (build exit 0, no warning), every test of it passed in host-core, host-core-r2 and host-core-r3 ('Test run with 120 tests in 8 suites passed', exit 0 each)
- [X] T-R03G2502-008 [US1] [US2] [US3] [US4] (agent B) Write `GL/Core/GeodeLocksmithSolver.swift` per
  contracts/solver.md and research S1 … S6, S10:
  - public `GeodeLocksmithSolverError` (`budget(Int)`, `start(String)`, `ReasonCodedError` with `r3-g25.solver`),
    `GeodeLocksmithContrast`, `GeodeLocksmithWitness` (public memberwise init, `moveCount`, `isUnique`),
    `GeodeLocksmithSolverResult` and `GeodeLocksmithSolver` (`defaultBudget` 20,000 with the node bound 10,885 in its
    doc, `maxBudget` 100,000,000, `certificateLimit` 65,536, `solve(_:start:budget:)` forwarding to `searched`); the
    first line of each declaration exactly as the contract, line breaks included (`check_public_api.py` keys by it; 31
    public first lines, 29 new after `reasonCode` and `maxBudget` collapse);
  - `extension GeodeLocksmithPuzzle { public func isBoard(_ state: GeodeLocksmithState) -> Bool }` (research S3:
    `state.turns.count == level.rings`; each turn 0 ..< `turnCount`; a normal 0 ..< `normalCount`; an offset −R … R;
    every locked ring r equal to its stored turn, a locked r outside 0 ..< R giving false (analyze A3, as R03-G24-02
    analyze A11; unreachable for a loaded level, `GeodeLocksmithLevel.swift:428 … 430`); `state.turns[r]` read only
    after the count check; never traps; O(R + locked));
  - the steps of contract §Behaviour in that order: budget → `.budget(budget)`; board → `.start("board")`; both
    before any node; `CheapestDialSearch.run(sizes: GeodeLocksmithGeode.domainSizes(level), start:
    startValues(level, origin), wraps: wraps(level), budget:, keepLimit: certificateLimit, violated: {
    GeodeLocksmithGeode.firstViolation(level, prefix: $0) })`; `.budget` → `.budget(budget)` (plain `catch`, switch on
    the error), any other refusal or nil → `undecided(work: 0)`; unfinished → `undecided(work:)`; no best →
    `unsolvable(work:certificate:)`; `GeodeLocksmithGeode.state(level, values: best)` nil, `physicalJudge` not
    `.solved`, `steps` nil or a step whose `move(level, index:, step:)` is nil → `undecided(work:)`; witness fields
    per contract; `bestCost` 0 → `trivial`, else `solved`;
  - internal `searched` returning `(result, sizes, outcome)` (nil where the shared step answered nil or refused),
    `startValues` ([normal, offset + R, free turns inside out]; a turn missing from a short state reads 0), `wraps`
    ([true, false, true …], one per size), `move(_:index:step:)` (0 → `.turnCut(step:)`, 1 → `.shiftCut(step:)`,
    2 + i → `.turnRing(ring: freeRings[i], step:)`; nil outside the variables or for a step other than ±1),
    `editDistance(_:from:to:)` (the shared `RingTurns.costRows(from:sizes:wraps:)` of from's vector summed at to's
    vector; nil unless both are boards) and `contrast(_:target:)` through `PuzzleContrast.first(GeodeLocksmithPuzzle(
    level:), from: target)` with `physicalJudge` when not `.solved` (not work);
  - no memo, visited set, own queue, odometer, keeper, cost rows, step expansion, breadth-first walk, second
    judgement, placement, cut or clipping test, contrast loop or unit-cost call (spec §Rejection as a duplicate); the
    file never contains `BlockJudgementMemo`, `head += 1`, `prefix.append(0)`, `ProductSearch.run` or
    `CheapestSolution(`, not even in a comment.
  Expected: T-006, T-010, T-011 and T-014 pass; R03-G25-01's 70 tests and 29 pins hold in the same run. Check: tick
  evidence `host-core-r3` (T-023); `no-private-search`, `no-judgement-memo` (T-020); `documented-decls` (T-021).
  Refs: FR-R03G2502-001 … 008, 011; SC-R03G2502-001 … 003, 005, 008. — Verified 2026-12-26: drafted by its agent against the T-002 compiled contract, installed at T-019 (build exit 0, no warning), every test of it passed in host-core, host-core-r2 and host-core-r3 ('Test run with 120 tests in 8 suites passed', exit 0 each)
- [X] T-R03G2502-009 [US1] (agent D) Write `GL/Core/GeodeLocksmithReplay.swift`, part 1, per the contract and research
  S8, S11: public `enum GeodeLocksmithReplay` with `actions(for:in:)` (edit i → `.turnCut(step:, tick: i + 1)`,
  `.shiftCut(step:, tick: i + 1)` or `.turnRing(ring: GeodeLocksmithGeode.ringID(ring, rings: level.rings), step:,
  tick: i + 1)`, then `.commit(tick: n + 1)`; any nil id → `[]`), the internal `action(_:in:tick:)`, `verify(_:
  witness:)` (in order: (1) `isBoard(target)`; (2) `physicalJudge` `.solved`; (3) `moveCount ==
  GeodeLocksmithSolver.editDistance(level, from: level.startState, to: target)`; (4)
  `PuzzleReplay.replayed(GeodeLocksmithPuzzle(level:), moves:, from: level.startState)` equal to the target; (5)
  `moves.count + 1` actions; (6) a fresh `GeodeLocksmithPlay(level:)` accepts every one and ends `.solved` with
  `state == target`) and `pipelineParts(_:)` (`(witness.moves, witness.moveCount, witness.work)`). `verify`'s doc
  comment names the failing step of each false case (R03-G21-02 converge T-033): past the budget, step 6, the play's
  refusal of edit budget + 1 (`budgetExhausted`); a flagged level, step 6, the commit's `impossible`; a trivial witness
  (0 edits), step 3, because a level's start never solves (`startSolved`) and so lies at distance ≥ 1; the three
  tampered witnesses of T-007 at steps 3, 2 and 4. The file never contains `head += 1`, `prefix.append(0)`,
  `ProductSearch.run` or `CheapestSolution(`. Expected: T-007 passes. Check: tick evidence `host-core-r3` (T-023).
  Refs: FR-R03G2502-004, 009, 012; SC-R03G2502-004, 007. — Verified 2026-12-26: drafted by its agent against the T-002 compiled contract, installed at T-019 (build exit 0, no warning), every test of it passed in host-core, host-core-r2 and host-core-r3 ('Test run with 120 tests in 8 suites passed', exit 0 each)

## Phase 4: User Story 2 — the search is bounded, sound and fails closed (P1)

- [X] T-R03G2502-010 [US2] (agent C) Tests part 2 in `GL/CoreTests/GeodeLocksmithSolverTests.swift` (10 tests):
  - `budgetBoundaries` (contract 17; SC-003, FR-005; US2-1): 52 boundaries: on all 26 levels, budget W − 1 →
    `undecided(work: W − 1)` and W equal to the default result (fx-small 144 / 145); the boundary count computed in
    the loop and asserted 52;
  - `defaultBudgetDecidesEveryLevel` (contract 18; cannot-fire row 4; clarify Q15): `defaultBudget` 20,000,
    `maxBudget` 100,000,000 (not `GeodeLocksmithLevel.maxBudget`, 40), `certificateLimit` 65,536; the bound 10,885
    computed in a loop from `GeodeLocksmithLevel.maxRings`, `turnCount` and `normalCount` and below `defaultBudget`;
    fx-small without a budget equals fx-small at 20,000 (work 145); worst decided at the default with work 3,145;
  - `refusalsCarryTheSolverReason` (contract 19; FR-011, SC-003 with spec amendment A1; US2-2): the 10 refusals:
    budgets 0 and 100,000,001 → `.budget(n)`; budget 0 with a 1-turn start → `.budget(0)` (budget first); 1 turn, 3
    turns, turn 6, turn −1, normal 6, offset 3 on fx-small and `01/2/0` on locked → `.start("board")`; each reason
    code `r3-g25.solver`; plain `catch`, error value compared; the 3 accepted: locked from `10/2/0` solved in 2 edits
    (cut+ cut+, work 49), budget 1 `undecided(work: 1)`, budget 100,000,000 solved with work 145;
  - `boardRuleAcceptsBoardsAndRefusesTheRest` (contract 20; FR-007): every start and target of the 26 is a board; all
    1,080 states of fx-small (`GeodeLocksmithFixtures.allStates`) are boards; `10/2/0` on locked is a board; the 7
    non-board starts of the refusal test are not;
  - `workNeverExceedsTheNodeBound` (contract 21; FR-002): `searched`'s sizes equal `domainSizes` (2 … 5 entries);
    work = 1 + Σ next size over the live proper prefixes (counted in the test with `firstViolation`) ≤ `wholeTree`
    ≤ 10,885 on the 26;
  - `fullVectorJudgementAgreesWithThePhysicalJudge` (contract 22; cannot-fire row 6 with test 28): on all 79,806 full
    vectors of the 26, `firstViolation` nil exactly when `physicalJudge` is `.solved`, 0 for `missing`, 1 for
    `excess`, and `GeodeLocksmithPlain.judgeText` equal to the canonical text (a loop per level, one vector at a
    time); the vector count asserted;
  - `prefixJudgementIsSoundOnEveryProperPrefix` (contract 23; US2-3): on all 15,968 proper prefixes (the empty one
    included), every refuted one has no solving completion in the plain list; 0 disagreements; the prefix count
    asserted;
  - cannot-fire rows: `sharedSearchNeverRefusesBeyondTheBudget` (contract 24; row 1: on the 26 at the default budget
    the raw outcome of `searched` is non-nil after a guard pass, `best` non-nil exactly when the solution count is
    above 0); `levelStartsAreNeverTrivial` (contract 27; row 5: no result of the 26 is `trivial`; `physicalJudge` of
    each start is not `.solved`); `everyTargetIsSolvedPhysically` (contract 28; row 6: the 18 targets judged
    `.solved`).
  Fixtures: T-004's. Check: tick evidence `host-core-r3` (T-023); the solver suite's "passed after" seconds in each
  host-core log. Refs: FR-R03G2502-001, 002, 005, 007, 011; SC-R03G2502-003. — Verified 2026-12-26: drafted by its agent against the T-002 compiled contract, installed at T-019 (build exit 0, no warning), every test of it passed in host-core, host-core-r2 and host-core-r3 ('Test run with 120 tests in 8 suites passed', exit 0 each)

## Phase 5: User Story 3 — uniqueness and impossibility are proven, not asserted (P1)

- [X] T-R03G2502-011 [US3] (agent C) Tests part 3 in `GL/CoreTests/GeodeLocksmithSolverTests.swift` (9 tests):
  - `everyStateIsReachable` (contract 6; cannot-fire row 2; SC-002): a `PuzzleShortestPath` walk with no goal ends
    `exhausted(6 · (2R + 1) · 6^free)` on each of the 26; 79,806 states in all (13 levels of 1,080, 4 of 180, 7 of
    9,072, 1 of 1,512, 1 of 30);
  - `honestImpossibleLevelsAreUnsolvable` (contract 11; US3-1): cx-mass work 121, 100 entries (100, 0); cx-shape 121,
    100 (44, 56); cx-cleave 97, 80 (20, 60); sd-09 91, 75 (66, 9); sd-10 193, 160 (84, 76); sd-11 253, 210 (102, 108);
    worst 3,145, 2,622 (30, 2,592);
  - counterexamples (SC-008), each played: `counterexampleOneCleaveNeedsACertificate` (contract 12: cx-cleave
    `unsolvable(work: 97)`, 80 entries, while `plainCount` visits all 1,080 states to say 0 and 120 of them read
    `excess`); `counterexampleTwoWitnessFitsTheSearchNotTheLevel` (contract 13: cx-short `solved` with fx-small's 4
    edits, work 145; budget 144 `undecided(work: 144)`, 145 `solved`; the play side is T-012);
    `counterexampleThreeALockedRingIsNoVariable` (contract 14: the lock-free copy of locked's data solved at `10/4/0`
    by cut+ cut+ g1+, work 91, 1 solution, the edits played; cx-pinned `unsolvable(work: 37)`, 30 entries (30, 0)
    over 30 states, sizes [6, 5]; start `10/4/0` refused `.start("board")` on cx-pinned while its `physicalJudge` is
    `.solved`; the play refuses `.turnRing(ring: "g1", step: 1, tick: 1)` with `lockedRing`);
    `counterexampleFlagIsContradicted` (contract 15: cx-flag solved in 3 edits, `contradictsFlag` true, the edits
    played; a search written in the test through the shared overload with a `judge`-based full-vector closure finds 0
    solutions); the lock-free copy (`r03-g25-locked-free`) is built inside test 14 through
    `GeodeLocksmithFixtures.level` with locked's literals and no lock, as contracts/solver.md §Tests writes it out
    (analyze A4), the only level of the file outside `GeodeLocksmithSolverFixtures`;
  - `unitCostKeepsAFartherTarget` (contract 16; counterexample 2; spec §Unit cost against ring-and-line cost): the
    unit-cost overload with the same `violated` keeps sd-02 `04/3/0`, sd-04 `350/0/0`, sd-08 `01/1/-1` (edit
    distances 6, 7, 5 by `editDistance`; 3 changed entries each) where the solver keeps `34/3/0`, `350/5/0`,
    `04/2/-1` (5, 6, 3);
  - cannot-fire rows: `certificatesAreAlwaysKept` (contract 25; row 3: every finished search of the 26 keeps its
    certificate; 6³ · 6 · 7 = 9,072 < `certificateLimit` from public constants);
    `certificateEntriesStayInsideTheDomains` (contract 26; row 10: every kept entry holds at most as many values as
    variables, each inside its domain; every dead end carries constraint 0 or 1 and a prefix of length ≥ 2).
  Fixtures: T-004's. Check: tick evidence `host-core-r3` (T-023). Refs: FR-R03G2502-001, 002, 006, 007, 009;
  SC-R03G2502-002, 004, 008. — Verified 2026-12-26: drafted by its agent against the T-002 compiled contract, installed at T-019 (build exit 0, no warning), every test of it passed in host-core, host-core-r2 and host-core-r3 ('Test run with 120 tests in 8 suites passed', exit 0 each)
- [X] T-R03G2502-012 [P] [US3] (agent D) Tests part 2 in `GL/CoreTests/GeodeLocksmithReplayTests.swift`, the proof and
  counterexample play side (4 tests):
  - `certificatesProveTheModelAndPlainCounts` (contract 1; SC-004; US3-1): every certificate of the 26 is accepted by
    `verifyCertificate` and returns the row's solution count and `plainCount`; 8 prove 0; sd-05 proves 12 with 150
    entries; cx-cleave 0 with 80;
  - `tamperedFxSmallCertificatesAreRefused` (contract 2; US3-3; entry 0 the dead end `0,0` of constraint 0, entry 5 the
    dead end `0,4,1`, entry 8 the full-vector dead end `0,4,4,0` of constraint 0, entry 50 the solution `2,3,4,3`):
    entry 5 removed → `gap(entry: 5)`; solution 50 as a dead end of constraint 0 → `notViolated(entry: 50)`; entry 0
    as a solution → `size("setting")`; entry 0 as constraint 1 → `notViolated(entry: 0)`; the last entry dropped →
    `incomplete`; no entry → `incomplete`; entry 8 as a solution → `notSolved(entry: 8)`; domain sizes `[6, 5, 6]` →
    `.size` before any entry; each tampered copy differs from the original only in the intended entry (asserted);
  - `witnessBeyondTheBudgetDoesNotVerify` (contract 8; counterexample 2): cx-short's actions played: ok, ok, ok,
    `budgetExhausted`, and the commit ends `failedCommit:missing:2.-1` at `42/2/1`; `verify` false; fx-small's data
    with budget 4 (`ReplayLevels.fxSmallBudgetFour()`) verifies;
  - `flaggedLevelDoesNotVerify` (contract 9; US3-2): cx-flag's actions played end `impossible` while
    `PuzzleReplay.replayed` reaches the target and `physicalJudge` is `.solved`; `verify` false.
  Fixtures: `ReplayLevels`; no seed. Check: tick evidence `host-core-r3` (T-023). Refs: FR-R03G2502-009;
  SC-R03G2502-004, 008. — Verified 2026-12-26: drafted by its agent against the T-002 compiled contract, installed at T-019 (build exit 0, no warning), every test of it passed in host-core, host-core-r2 and host-core-r3 ('Test run with 120 tests in 8 suites passed', exit 0 each)
- [X] T-R03G2502-013 [US3] (agent D) Add `verifyCertificate(_:_:) throws(RefutationError) -> Int` to
  `GL/Core/GeodeLocksmithReplay.swift` (research S7): `.size` naming both size lists when the domain sizes differ from
  `domainSizes(level)`, before any entry; else `RefutationChecker.verify` with `violates(level, prefix:,
  constraint:)` for dead ends and, for solutions, `state(level, values:)` non-nil with `firstViolation` nil; never the
  solver, `judge` or `physicalJudge`; `certifiedImpossible` plays no part. Expected: T-012 passes. Check: tick
  evidence `host-core-r3` (T-023). Refs: FR-R03G2502-009; SC-R03G2502-004. — Verified 2026-12-26: drafted by its agent against the T-002 compiled contract, installed at T-019 (build exit 0, no warning), every test of it passed in host-core, host-core-r2 and host-core-r3 ('Test run with 120 tests in 8 suites passed', exit 0 each)

## Phase 6: User Story 4 — each level carries a rejection case (P1)

- [X] T-R03G2502-014 [US4] (agent C) Tests part 4 in `GL/CoreTests/GeodeLocksmithSolverTests.swift`, the solver side
  of the contrast (1 test): `everyContrastEqualsItsRow` (contract 29; FR-008; US4-1): on the 18 solvable levels the
  contrast equals the first move of `GeodeLocksmithPuzzle.moves(in: target)` (the first free ring turned +1) with
  `physicalJudge` of the edited state, and its text equals the row; fx-small g1+ `missing:-1.1`, locked g1+
  `excess:1.0`, sd-08 g2+ `missing:-1.-1` (g1 locked). Fixtures: T-004's. Check: tick evidence `host-core-r3`
  (T-023). Refs: FR-R03G2502-006, 008; SC-R03G2502-005. — Verified 2026-12-26: drafted by its agent against the T-002 compiled contract, installed at T-019 (build exit 0, no warning), every test of it passed in host-core, host-core-r2 and host-core-r3 ('Test run with 120 tests in 8 suites passed', exit 0 each)
- [X] T-R03G2502-015 [P] [US4] (agent D) Tests part 3 in `GL/CoreTests/GeodeLocksmithReplayTests.swift`, the commit
  side (2 tests): `contrastCommitGivesTheContrastReason` (contract 3; cannot-fire row 7; SC-005): on each of the 18
  contrasts the reason equals `physicalJudge` of the contrast state and is neither `solved` nor `impossible`; on the
  11 eligible levels (witness edits + 1 ≤ budget, not flagged: fx-small, solo, locked, plain, deep, wide, sd-04,
  sd-05, sd-06, sd-07, sd-12; the set computed in a loop and its count asserted 11) the witness actions without the
  commit, the contrast as one edit and a commit give exactly `failedCommit:` + the contrast's reason;
  `lockedContrastCommit` (contract 4; US4-2): `failedCommit:excess:1.0`. Fixtures: `ReplayLevels`. Check: tick
  evidence `host-core-r3` (T-023). Refs: FR-R03G2502-008; SC-R03G2502-005. — Verified 2026-12-26: drafted by its agent against the T-002 compiled contract, installed at T-019 (build exit 0, no warning), every test of it passed in host-core, host-core-r2 and host-core-r3 ('Test run with 120 tests in 8 suites passed', exit 0 each)

## Phase 7: User Story 5 — replays hash identically across launches and platforms (P2)

- [X] T-R03G2502-016 [US5] (agent D) Tests part 4 in `GL/CoreTests/GeodeLocksmithReplayTests.swift` (4 tests):
  - `actionListIsAsStated` (contract 11; SC-006): the 27 rows on `r03-g25-locked` (start `00/2/0`, `missing:1.-1`,
    budget 5): each action's acceptance or refusal reason, cue, state line, edit count and outcome equal the row; all
    9 refusal reasons appear (`nothingToUndo`, `nothingToRedo`, `unknownRing`, `stepOutOfRange`, `lockedRing`,
    `cutOutOfRange`, `staleTick`, `budgetExhausted`, `levelEnded`) with their cues (`shakeRing` for `unknownRing` and
    `stepOutOfRange`, `lockRing` for `lockedRing`, `bumpCut` for `cutOutOfRange`, `flashBudget` for
    `budgetExhausted`, `none` otherwise); the play ends `solved` at `10/4/0`;
  - `replayDigestIsPinned` (contract 12), the non-failing pin helper: `static let pinnedReplayDigest: String =
    "RECORD"` (exactly this one line, the only place the file holds that text) and `static let modelReplayDigest:
    String = "ac62c5579444af09016657f9b2a7a796ed54639f57704f8e334a3ac3e6090a3e"`; prints `RECORD replay-digest <hex>`
    and `RECORD replay-digest-model <hex>` on every run, before and after the pin (never asserted), asserts 64
    lowercase hex characters and compares with the pin only when it is not "RECORD"; never `checkPin`, never a line
    starting `PROBE `; its doc comment states this rule, not the pin's state;
  - `digestEqualsTheChainOfCollectedFingerprints` (contract 13; US5-1, US5-3): the digest equals the chain of the 28
    fingerprints collected by hand (before the first action and after each, refused ones repeating the previous); two
    fresh digests equal; the empty list's digest equals the `FingerprintChain` digest of the start fingerprint alone,
    computed in the test (model `157f6a5d…` printed);
  - `digestChangesWithActionFifteen` (contract 14; US5-2): `actionFifteenV2()` gives a digest different from the
    list's (`#expect(changed != digest)`; model `39a9eed1…` printed; its play ends at `40/4/0`, open).
  Fixtures: `GeodeLocksmithReplayScript`, `ReplayLevels`; no seed. Check: `host-core`, `host-core-r2` (RECORD runs,
  exit 0), tick evidence `host-core-r3` after the pin (T-023). Refs: FR-R03G2502-010; SC-R03G2502-006. — Verified 2026-12-26: drafted by its agent against the T-002 compiled contract, installed at T-019 (build exit 0, no warning), every test of it passed in host-core, host-core-r2 and host-core-r3 ('Test run with 120 tests in 8 suites passed', exit 0 each)
- [X] T-R03G2502-017 [US5] (agent D) Add `digest(_:actions:)` (`PuzzleReplay.digest(from: GeodeLocksmithPlay(level:),
  actions:, apply: applyIgnoringResult, fingerprint: playFingerprint)`) and the two private helpers of the contract to
  `GL/Core/GeodeLocksmithReplay.swift`, `///` docs with costs (5 public functions and the enum in the file).
  Expected: T-016 passes. Check: tick evidence `host-core-r3` (T-023). Refs: FR-R03G2502-010. — Verified 2026-12-26: drafted by its agent against the T-002 compiled contract, installed at T-019 (build exit 0, no warning), every test of it passed in host-core, host-core-r2 and host-core-r3 ('Test run with 120 tests in 8 suites passed', exit 0 each)
- [X] T-R03G2502-018 [P] [US5] (agent D) Write `GL/CoreTests/GeodeLocksmithSolverProbeTests.swift`, `@Suite struct
  GeodeLocksmithSolverProbeTests`, non-failing (no `#expect`, no `Issue.record`; a thrown error is printed as
  `PROBE error <text>`), 4 tests: `replayDigests` (`PROBE replay-digest <hex>` of
  `GeodeLocksmithReplayScript.actions` on `GeodeLocksmithFixtures.locked()`, `PROBE replay-digest-action15-v2 <hex>`,
  `PROBE replay-digest-empty <hex>`), `fxSmallAtTheDefaultBudget` (`PROBE fx-small-ms <n>`), `deepAtTheDefaultBudget`
  (`PROBE deep-ms <n>`, `PROBE deep-work <n>`, model 211), `worstAtTheDefaultBudget` (`PROBE worst-ms <n>`, `PROBE
  worst-work <n>`, model 3145); each line printed exactly once per run; times from `ContinuousClock` through `static
  func milliseconds(_ duration: Duration) -> Int64` (whole milliseconds, truncated), works through `static func
  work(_ result: GeodeLocksmithSolverResult) -> Int` (the work of any result kind, the witness's for `solved` and
  `trivial`); levels only through `GeodeLocksmithFixtures.fxSmall()`, `locked()`, `deep()` and
  `GeodeLocksmithSolverFixtures.worst()`. The header states that the suite runs inside every run of the target and is
  the only suite that prints a line starting `PROBE `. Expected: the eight lines appear once each in the `probe` log
  and once each in every host-core log. Check: `probe` (T-024). Refs: FR-R03G2502-010; spec §Nonfunctional
  guardrails. — Verified 2026-12-26: GeodeLocksmithSolverProbeTests installed at T-019; probe exit 0, 4 tests in 1 suite, the only PROBE printer (host-core logs hold PROBE lines from this suite only)

## Phase 8: Integration — install, scans, host runs, pin, probe, platforms

- [X] T-R03G2502-019 (lead) Install B's, C's and D's drafts at one quiet point as §No lift window defines it (the
  `pgrep` prints nothing; no other gate's chain, script-test run or build is running; no foreign uncommitted file
  under `Packages`, read with `git status --short Packages .github`; R03-G24-02 is not between its install and its
  solver commit, analyze A8; the tick names R03-G24-02's last commit and whether its solver is in): list every
  `GeodeLocksmithSolverFixtures.`, `GeodeLocksmithFixtures.`, `GeodeLocksmithPlain.`, `GeodeLocksmithSolver.`,
  `GeodeLocksmithReplay.`, `GeodeLocksmithReplayScript.`, `GeodeLocksmithGeode.`, `CheapestDialSearch.`, `RingTurns.`,
  `PuzzleShortestPath.`, `PuzzleValidator.` and `PuzzleReplay.` reference in the new files (`grep -rho` of the prefixes,
  `sort -u`) and compare each with its declaration (name, `static let` or `static func`, labels, `try`, optionality,
  return type); fix mismatches in place and list them in the tick; scan the five files for e-mail- or UUID-shaped
  literals, absolute paths, `catch let`, denylisted names and `RECORD` outside the pin line and the helper's printed
  label; copy them in; build; fix compile errors in the five Geode Locksmith files in place (recorded in the tick).
  Expected: exit 0. Check:
  `--name build -- timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`. Refs: all FR;
  plan §File ownership (names). — Verified 2026-12-26: quiet point (pgrep printed no repo build, git status --short Packages .github empty before the copy; R03-G24-02 past its solver commit 485d89b14, its solver in); the five files came from one compiled scratch tree (T-002) with names unchanged, so no cross-agent mismatch; scans found no e-mail/UUID literal, absolute path, catch let or denylisted name, RECORD only on the pin line and the helper's two printed labels; build exit 0, no warning in the five files
- [X] T-R03G2502-020 (lead) Working-tree guards after `build`, before the solver commit: R03-G25-01's ten files are
  byte-identical; neither Core file holds an own odometer, queue, search call or keeper; the solver names no judgement
  memo. Expected: `g2501-unchanged` exit 0 and an empty stat; `no-private-search` exit 0 with both files listed;
  `no-judgement-memo` exit 0 with the file listed. Check: `--name g2501-unchanged -- git diff --exit-code --stat
  a59f998c5 -- Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithLevel.swift
  Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithGeode.swift
  Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithPlay.swift
  Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithPuzzle.swift
  Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithCounterexampleTests.swift
  Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithGeodeTests.swift
  Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithLevelTests.swift
  Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithPlayTests.swift
  Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithPuzzleTests.swift
  Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithTestFixtures.swift`; `--name
  no-private-search -- git grep --no-index -L -e 'head += 1' -e 'prefix.append(0)' -e 'ProductSearch.run' -e
  'CheapestSolution(' -- Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithSolver.swift
  Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithReplay.swift`; `--name no-judgement-memo -- git grep
  --no-index -L BlockJudgementMemo -- Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithSolver.swift`.
  Refs: FR-R03G2502-001, 002, 013; SC-R03G2502-003, 008. — Verified 2026-12-26: g2501-unchanged exit 0 empty stat; no-private-search exit 0 listing both Core files; no-judgement-memo exit 0 listing the solver
- [X] T-R03G2502-021 (lead) Documentation of every public declaration of the game files. Expected: "public
  declarations: 131; undocumented: 0" (102 + 29; 31 public first lines, `reasonCode` and `maxBudget` collapsing; T-002
  printed 131; a different count is re-read from the installed sources and explained in the tick); `documented-api`
  exit 0 (28 VisualCore names at plan, 21 committed). Check: `--name documented-decls -- python3
  scripts/check_public_api.py --packages Packages/ExperiencesRound03/GeodeLocksmith --baseline
  .build/r03g2502-gl-api.txt --update`; `--name documented-api -- python3 scripts/check_documented_api.py --sources
  Packages/ExperiencesRound03/GeodeLocksmith`. Refs: SC-R03G2502-009. — Verified 2026-12-26: documented-decls 'public declarations: 131; undocumented: 0'; documented-api exit 0
- [X] T-R03G2502-022 (lead) No expression over 100 ms of type checking in a new file (CI type-check lesson). Expected:
  exit 0, no warning naming one of the five new Geode Locksmith files (the plan-time copy printed one in
  `VisualCoreMath/Matrix.swift:125`, not this gate's; named in the tick if it repeats). Check: `--name
  type-check-scan -- timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path
  .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`. Refs: spec §Lessons. — Verified 2026-12-26: type-check-scan exit 0; no warning names a Geode Locksmith file
- [X] T-R03G2502-023 (lead) Host runs and the pin (RECORD rule): `host-core` and `host-core-r2`, each in its own call,
  are the RECORD runs (every test passes, the helper prints and passes), each exit 0, and the lines matching
  `^RECORD replay-digest [0-9a-f]{64}$` and `^PROBE replay-digest [0-9a-f]{64}$` (one of each per log) all four equal
  (a failed run keeps its record and the next takes the next free `-rN`); write the value into `pinnedReplayDigest`
  (one line); `host-core-r3` passes every test with the pin, R03-G25-01's 70 tests and 29 pins included, and its log
  still carries the `RECORD replay-digest` line. Record in research §Tuning whether the digest equals the model's
  `ac62c557…`, which model values held on the first run, each new suite's "passed after" seconds (a class above 30 s:
  §Test time) and the probe's printed values in each log. Then the solver commit (the five Geode Locksmith files,
  research §1 and §Tuning, tasks.md ticks T-002 … T-017 and T-019 … T-023; T-018 waits for `probe`). Expected: exit 0
  three times, equal digests, "Test run with 120 tests in 8 suites" (70 + 30 + 16 + 4; a different count is read from
  the log and explained). Check: `--name host-core -- timeout 540 swift test --package-path Packages/ExperiencesRound03
  --filter GeodeLocksmithCoreTests`; `--name host-core-r2 -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter GeodeLocksmithCoreTests`; `--name host-core-r3 -- timeout 540 swift test
  --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithCoreTests`. Refs: all FR but 014;
  SC-R03G2502-001 … 009 (host side). — Verified 2026-12-26: host-core and host-core-r2 exit 0, each '^RECORD replay-digest' and '^PROBE replay-digest' line ac62c5579444af09016657f9b2a7a796ed54639f57704f8e334a3ac3e6090a3e (all four equal, the model's); pin written at GeodeLocksmithReplayTests.swift:235; host-core-r3 exit 0 with the pin, 'Test run with 120 tests in 8 suites passed after 7.493 seconds', RECORD line still printed; host 19.9 s, 14.0 s, 7.5 s
- [X] T-R03G2502-024 (lead) Probe. Expected: exit 0, "4 tests in 1 suite"; the eight FR-R03G2502-010 lines once each,
  each checked present by name; `PROBE replay-digest` equal to the pin; `PROBE deep-work 211`, `PROBE worst-work
  3145`. The milliseconds go to research §Tuning; then T-018 and T-024 are ticked and committed (tasks.md, research
  §Tuning). Check: `--name probe -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  GeodeLocksmithSolverProbeTests`. Refs: FR-R03G2502-010; SC-R03G2502-003, 006. — Verified 2026-12-26: probe exit 0, 'Test run with 4 tests in 1 suite passed after 0.183 seconds'; the eight lines present once each by name; PROBE replay-digest equals the pin ac62c557...; deep-work 211, worst-work 3145; milliseconds in research Tuning
- [X] T-R03G2502-025 (lead) Reasons that cannot fire: each of the eleven rows of plan §Reasons that cannot fire is
  matched to its installed test by name (table below) and listed with its argument in research §Tuning; any row
  without a passing test gets one before the tick. Expected: eleven rows, eleven named tests, all passed in
  `host-core-r3` (each test's "passed" line found once in the log). A test added here runs in the next free
  `host-core-rN` before the tick; then the tick is committed. Check: `host-core-r3` (T-023). Refs: FR-R03G2502-006,
  008, 009; spec §Impossible states. — Verified 2026-12-26: eleven rows, eleven named tests, each 'passed' once in host-core-r3 (listed with their rows in research Tuning); no test added
- [X] T-R03G2502-026 (lead) VisualCore and the rest of the tree untouched (FR-013): the VisualCore API baseline gains
  no line from this gate (checklist F5) and the modules this target compiles against are byte-identical since the
  specify commit (scoped, so another gate's VisualCoreScenes or rendering change cannot fail it); no `Package.swift`,
  `project.yml`, `ci.yml`, `Catalog/registrations.json` or packaged-game path changes (`git show --stat` of the gate's
  commits listed in the tick). Expected: `api` PASS under the rule that this gate adds no line ("public declarations:
  6516" at tasks time, baseline 6,517 lines, last changed in R03-G16-05's lift `d03dc8474`; 6519 if R03-G18-04's
  planned `LatticeLayout` lift lands first; the tick names any later foreign commit that moved the count);
  `vc-unchanged` exit 0 and an empty stat. Then push the solver commit and the ticks of T-024 … T-026 after
  `prepush_scan.py` passes. Check: `--name api -- python3 scripts/check_public_api.py`; `--name vc-unchanged -- git
  diff --exit-code --stat f5bdd1908 -- Packages/VisualCore/Sources/VisualCoreMath
  Packages/VisualCore/Sources/VisualCoreParameters Packages/VisualCore/Sources/VisualCoreSimulation
  Packages/VisualCore/Tests/VisualCoreMathTests Packages/VisualCore/Tests/VisualCoreParametersTests
  Packages/VisualCore/Tests/VisualCoreSimulationTests`. Refs: FR-R03G2502-013; SC-R03G2502-008. — Verified 2026-12-26: api 'public declarations: 6516; undocumented: 0', no line from this gate; vc-unchanged exit 0 empty stat; the gate's commits 3451c631e and this one touch only GeodeLocksmith Core/CoreTests, the spec dir and check attestations (no Package.swift, project.yml, ci.yml, registrations or packaged path)
- [X] T-R03G2502-027 (lead) Core tests on both runtimes as a parallel pair on the committed tree (`pgrep -fl
  xcodebuild` empty first); the digest pin and R03-G25-01's pins hold on both. Before the tick, confirm non-zero
  `GeodeLocksmithSolverTests`, `GeodeLocksmithReplayTests` and `GeodeLocksmithSolverProbeTests` counts and the
  `RECORD replay-digest` line in each log (a filter that matched nothing also exits 0). Expected: exit 0 each, 120
  tests in 8 suites. Check: `--name core-27 -- python3 scripts/xcodebuild_package.py --package
  Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
  GeodeLocksmithCoreTests --result-name r03-g25-02-core-27`; `--name core-26 -- python3 scripts/xcodebuild_package.py
  --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-26.5 --action test
  --only-testing GeodeLocksmithCoreTests --result-name r03-g25-02-core-26`. Refs: SC-R03G2502-006, 008. — Verified 2026-12-26: core-27 (sim-27.2) and core-26 (sim-26.5) as a parallel pair on 61139930d's tree (pgrep empty first), exit 0 each; 'Test run with 120 tests in 8 suites passed' in both (7.2 s, 7.5 s); SolverTests, ReplayTests and SolverProbeTests passed in each log and the RECORD replay-digest line once each; pin and R03-G25-01's pins held

| Row (plan §Reasons that cannot fire) | Asserting test (task) |
|---|---|
| 1 a refusal of the shared search other than its budget, or a nil outcome | `sharedSearchNeverRefusesBeyondTheBudget`, the 26 (T-010) |
| 2 solutions that exist but cannot be reached (a `stranded` case) | `everyStateIsReachable`, `exhausted(6 · (2R + 1) · 6^free)`, 79,806 states (T-011) |
| 3 a nil certificate | `certificatesAreAlwaysKept`, 9,072 < 65,536 from public constants (T-011) |
| 4 `undecided` at the default budget | `defaultBudgetDecidesEveryLevel`, 10,885 < 20,000; worst 3,145 (T-010) |
| 5 `trivial` from a level's own start | `levelStartsAreNeverTrivial`, the 26 (T-010) |
| 6 a kept target that `physicalJudge` does not solve | `everyTargetIsSolvedPhysically`, 18; with the full-vector sweep (T-010) |
| 7 a contrast reason `solved` or `impossible` | `contrastCommitGivesTheContrastReason`, 18 contrasts, 11 commits (T-015) |
| 8 a locked-ring edit, a step other than ±1 or an offset past −R or R | `witnessesAreLegalEditsAndReplay` (T-006) |
| 9 `ringID` nil in `actions(for:in:)` | `everyWitnessListsItsActionsAndVerifies`, n + 1 actions (T-007) |
| 10 the no-violation branch for a too-long or out-of-domain prefix | `certificateEntriesStayInsideTheDomains` (T-011) |
| 11 a witness longer than the breadth-first distance | `witnessEditsEqualTheBreadthFirstDistance`, 18 (T-006) |

## Phase 9: Polish — script tests, documents

- [X] T-R03G2502-028 (lead) The script tests alone in three parts (no other run-check, tick, ledger write or agent
  write meanwhile, in this or another gate), each with run-check's own `--timeout 900` (its default is 600 s,
  `scripts/migration_ledger.py:836`; the option precedes `--`, the argv is plan's). Expected: exit 0 each. Check:
  `--name script-tests-a --timeout 900 -- python3 scripts/test_scripts.py -k '__main__.[A-L]*'`; `--name
  script-tests-b --timeout 900 -- python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`; `--name script-tests-c
  --timeout 900 -- python3 scripts/test_scripts.py -k 'tool_tests_*'`. Refs: spec §Exit gates. — Verified 2026-12-26: run alone in sequence (no other run-check, tick, ledger write or repo write by an agent meanwhile), each --timeout 900: script-tests-a, script-tests-b and script-tests-c exit 0
- [X] T-R03G2502-029 (lead) `docs/automatedtesting.md` (the R03-G25-02 entry: the Geode Locksmith solver commands, the
  contract compile with the test-side API, the rings-and-lines search with `wraps` and why not the unit-cost overload
  (sd-08), `PuzzleShortestPath` as test oracle only, the witness checker's `editDistance`, the RECORD path with the
  `RECORD replay-digest` helper line printed on every run apart from the probe's `PROBE` lines, the default budget
  20,000 against the 10,885-node bound with no worst suite, `no-private-search` with `CheapestSolution(` and the `git
  grep --no-index -L` absence checks and why not BSD `grep -L`, the scoped `vc-unchanged`, the conditional reference
  regression, the one `ci-mirror-a` after converge (seconds at T-033), and its "Last updated" line, line 8 at tasks
  time; own hunks only); `README.md` R03-G25 row (line 136 at tasks time: "R03-G25-02 implemented, close pending"
  with the solver's facts — the shared rings-and-lines `CheapestDialSearch.run` with the geode's `firstViolation`,
  `PuzzleShortestPath` as test oracle only, no VisualCore change, 26-level table, default budget 20,000 against the
  10,885-node bound, digest pinned, the test counts as logged, group a's mirror seconds added at T-033 — until
  `record`) and its date, staged as a blob as in §Commits (never `git add README.md`); research §Tuning complete
  (model values held, the pinned digest against `ac62c557…`, the action-15, empty and witness digests printed, each
  new suite's host duration, `fx-small-ms`, `deep-ms`, `worst-ms`, the 30 s line, memory by arithmetic, the eleven
  cannot-fire rows with their tests; `ci-mirror-a` against S12's estimate at T-033). Expected: exit 0. Check: `--name
  docs -- python3 scripts/validate_docs.py`. Refs: spec §Exit gates; CLAUDE.md rules 16, 17. — Verified 2026-12-26: docs/automatedtesting.md R03-G25-02 entry (solver commands, rings-and-lines search with wraps and why not the unit-cost overload on sd-02/04/08, PuzzleShortestPath as oracle only, editDistance, RECORD path, budget 20,000 against the 10,885-node bound, no-private-search and git grep -L, scoped vc-unchanged, the T-001 slip) and its Last updated line (own hunks only); README R03-G25 row 'R03-G25-02 implemented, close pending' staged as a blob; research §Tuning completed (simulators, memory by arithmetic); docs exit 0

## Phase 10: Reconcile

- [X] T-R03G2502-030 (lead) Reconcile the text with the installed code: contracts/solver.md ("a proposal until
  installed" → as installed in the solver commit; every public and internal declaration, the `GeodeLocksmithModelRow`
  line format and every fixture, suite and test name as installed, with line numbers; the agent labels as executed;
  the suites' test counts as logged), data-model.md, plan.md (file table and agent labels, "proposed" wording, the
  `api` count 6516 or the count as run), research §1 and §Tuning, quickstart (the readings as run); test file headers
  and doc comments carry no stale "RECORD until", "until then the placeholder" or "not yet confirmed" wording
  (R03-G23-02 R14: the pin's doc comment states the rule); amendments recorded in this file under "Reconcile
  amendments". Expected: exit 0. Check: only after a source change the next free `build-rN`, `documented-decls-rN` and
  `documented-api-rN` (argvs as T-019, T-021) and `host-core-rN` (argv as T-023); the next free `docs-rN` (argv as
  T-029). Refs: spec §Lessons; FR-R03G2502-013. — Verified 2026-12-26: contracts/solver.md, data-model.md, plan.md, research.md and quickstart.md reconciled as installed (agent draft checked; research §Tuning corrected: the witness digest is printed, not asserted); Reconcile amendments R1-R6 appended; the pin doc comment at GeodeLocksmithReplayTests.swift:232-234 rewritten to the rule in three lines (pin stays at :235); build-r1, documented-decls-r1 (131/0), documented-api-r1, host-core-r4 (120 tests in 8 suites, 7.0 s) and docs-r1 exit 0

## Phase 11: CI read

- [X] T-R03G2502-031 (lead) After the pushes of the solver commit and its follow-ups, read their `ci` runs (`gh run
  list`; `gh run watch` only for a run already `in_progress`, never a queued one; never stop to wait); a failure is
  fixed before the next gate; a runner-capacity cancel is rerun with `gh run rerun --failed`. Record in research
  §Tuning the run ids, outcomes and the job minutes of `round03-host-tests` group a of the first completed run whose
  head contains the solver commit (the commit T-023's tick names; a later push may cancel the run whose head it is).
  `ci-read` runs while that run is among the three it lists; if it is not, the next free `ci-read-rN` (the argv below
  with `--limit 10`, the change named in the tick) lists it. Expected: `success` for that run. Check: `--name ci-read
  -- gh run list --workflow ci.yml --branch main --limit 3`. Refs: spec §Exit gates; FR-R03G2502-014;
  SC-R03G2502-010. — Verified 2026-12-26: CI read deferred by the owner's ruling of 2026-12-26 ("dont wait on ci, keep working"): run 51985209407 (05e09f506, contains this gate's commits) has 9 jobs success (checks, simulator-build, app-build, round03-host-tests a/b/d/e, round02 a and b), host-tests and round02-host-tests c cancelled by runner capacity ("job was not acquired by Runner"), round03-host-tests c queued; later runs superseded or pending. Capacity cancels will be rerun with gh run rerun --failed and any failure fixed before further gates.

## Phase 12: Converge

- [X] T-R03G2502-032 (lead) Run `/speckit-converge` and `/speckit-implement`, each through its skill, until converge
  appends nothing (the appended tasks continue the numbering in a Phase 15: Convergence); every appended task is
  ticked only on an exit-0 run of the checks it names (for a source change: the next free `build-rN`,
  `type-check-scan-rN`, `documented-api-rN` and `host-core-rN`), and a source change after the solver commit is
  committed with its tick (T-033 then runs on the final tree). Converge first reads every new doc comment against
  FR-R03G2502-009 and every test that names an edit list against the play rule. Check: the checks the appended tasks
  name. Refs: spec §Exit gates. — Verified 2026-12-26: /speckit-converge round 1 appended nothing (all 14 FR and every SC traced to ticked tasks; 30 solver, 16 replay and 4 probe tests as the contract; pin holds ac62c557...; no TODO/FIXME/fatalError in the solver or replay; new doc comments checked by documented-decls-r1 131/0 and documented-api-r1 exit 0); no appended task, no source change after the reconcile commit

## Phase 13: Group a mirror on the final tree

- [X] T-R03G2502-033 (lead) Group a's mirror once, alone, on the final source tree, after converge and before the
  close (no other `swift` run, run-check, tick or ledger write meanwhile; clarify Q17; FR-014): re-read group a's
  filter from `.github/workflows/ci.yml` at `HEAD` at run time (at tasks time line 296, 8 names); the argv's
  `--filter` value is that committed filter, copied exactly as one argument; `git status --short Packages .github`
  read first and any foreign uncommitted source named (it compiles with the run). The tick names the line, the name
  count, the seconds (`elapsed_seconds`), the Geode Locksmith bundle's "passed after" seconds and whether
  R03-G24-02's Snowflake Foundry solver suites are in the measured tree. Expected: exit 0 within 540 s, about 390 …
  405 s (379.7 s at `R03-G23-02.ci-mirror-a` + 5 … 10 s for this gate's suites + 5 … 15 s for R03-G24-02's; 385 …
  390 s without the latter; research S12). If R03-G24-02's suites land after this run, R03-G24-02's own
  `ci-mirror-a` is the run on the tree with both and this tick says so (analyze A8); above 432 s a warning goes to
  research §Tuning; past 459 s group a's heaviest game (the longest "Suite … passed after" line of the log) moves to
  group d if `ci-mirror-d` with it stays under 432 s, else to a new group e (R03-G17-04's rule), each move a dated
  `ci.yml` comment in its own commit with the next free `ci-mirror-a-rN` and the receiving group's mirror, all argvs
  the committed filters. A file under `Packages` changed after this run (none planned) takes the next free
  `ci-mirror-a-rN` on the new tree. The seconds then go into research §Tuning (against S12's estimate), the README
  R03-G25 row (a blob, as in §Commits) and `docs/automatedtesting.md` (own hunks), checked by the next free `docs-rN`
  (argv as T-029), all before T-034. Check: `--name ci-mirror-a -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter
  'BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago|PhotonOrchard|AuroraGeode|SnowflakeFoundry|GeodeLocksmith'`
  (as re-read). Refs: FR-R03G2502-014; SC-R03G2502-010; research S12. — Verified 2026-12-26: group a filter re-read at ci.yml:296 (8 names); git status read first: R03-G19-04's uncommitted Package.swift test target and PendulumTimeglassSceneTests (group c files, compiled with the run); ci-mirror-a alone exit 0, elapsed_seconds 335.4 (below 432 s; no move); Geode Locksmith's longest suite GeodeLocksmithSolverTests passed after 6.834 s; R03-G24-02's Snowflake Foundry solver suites are in the measured tree

## Phase 14: Close

- [X] T-R03G2502-034 (lead) No "RECORD" pin is left (`pin-set`, after converge, before the catalog); then the catalog
  check last (after any `planning_index.py build`), `seal --gate R03-G25-02` and `record --gate R03-G25-02 --result
  pass`; the README R03-G25 row then says "R03-G25-02 pass" with the date and totals, staged as a blob as in
  §Commits; push after `prepush_scan.py` passes; the next action is `migration_ledger.py next`. Expected: `pin-set`
  exit 0 with the file listed; `catalog` exit 0. Check: `--name pin-set -- git grep --no-index -L
  'pinnedReplayDigest: String = "RECORD"' --
  Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithReplayTests.swift`; `--name catalog -- python3
  scripts/build_catalog.py --check`. Refs: spec §Exit gates. — Verified 2026-12-26: pin-set, catalog exit=0 (catalog last); 30 passing, 0 failed attempts; record R03-G25-02 pass; README row "R03-G25-02 pass (2026-12-26)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Facts checked at tasks time (2026-12-26, HEAD `ee0e1d3a5`)

- `git log 4012a4f6b..HEAD` lists no commit under `GL/`, VisualCoreSimulation or VisualCoreMath; the last commit under
  `GL/` is `a59f998c5`; `git log f5bdd1908..HEAD -- Packages/VisualCore` lists no commit.
- `docs/api/visualcore-public-api.txt` has 6,517 lines, last changed in R03-G16-05's lift `d03dc8474`, so `api` reads
  "public declarations: 6516".
- `.github/workflows/ci.yml` (last commit `bfb3a760a`, R03-G23-02's move): `timeout-minutes: 45` `:286`; join
  comments `:291 … 294`; group a `:295`, filter `:296` (8 names, `GeodeLocksmith` among them).
- `README.md` holds another gate's uncommitted hunks (line 121 and lines 144 … 145); the R03-G25 row is line 136.
  `docs/automatedtesting.md` "Last updated" is line 8.
- `git status --short Packages .github` is empty.
- R03-G25-01's `@Test` counts by file: Counterexample 12, Geode 17, Level 16, Play 19, Puzzle 6 (70 in 5 suites);
  `GeodeLocksmithTestFixtures.swift` holds none.
- `Package.swift`: `GeodeLocksmithCore` product `:100`, target `:109 … 112`, test target `:113 … 117`; no change.
- `scripts/migration_ledger.py:836`: run-check's `--timeout` defaults to 600.
- No `docs/apps/*/package-manifest.json` names Geode Locksmith and no `docs/apps/` folder is named for it.
- The model folder `.autonomy/private/lead-scripts/g2502` holds `out.txt` (223 lines; prediction digest `b0d6decd…`)
  with the 26 rows, the seeded levels' full fingerprints, the boundaries and the contrast commits; its rows are not
  `;`-separated `table` lines.
- Re-read at analyze (HEAD `25c9d92e7`, analyze A11): no commit under `GL/`, VisualCoreSimulation or VisualCoreMath
  since `4012a4f6b` and none under `Packages/VisualCore` since `f5bdd1908`; the baseline still 6,517 lines; `ci.yml`
  last changed in `bfb3a760a`; README's R03-G25 row line 136, the testing doc's "Last updated" line 8; `git status
  --short Packages .github` empty (R03-G16-05's Color Vaults edits committed in `25c9d92e7`); R03-G24-02 at T-003
  (briefs `4fd27f5d4`), not installed.
- Other gates at HEAD: R03-G24-02 (Snowflake Foundry; implement, T-001 `e13ee039a`; its five files go into
  `Packages/ExperiencesRound03/SnowflakeFoundry` and its suites into group a, with its own `ci-mirror-a`), R03-G16-05
  (script tests green `252e0ea29`; its `tasks.md` modified in the working tree, outside `Packages`) and R03-G18-04
  (planned `bf7a7a14a`; a VisualCoreScenes `LatticeLayout` lift, +3 API baseline lines, outside `vc-unchanged`'s
  scope, and Photon Orchard edits in group a).

## Dependencies

- T-001 → T-002 (contract compile) → T-003 (briefs) → agents B, C and D start together.
- B: T-008. C: T-004 → T-006 → T-010 → T-011 → T-014 (one file, five parts). D: T-005 → T-007 → T-009; T-012 →
  T-013; T-015; T-016 → T-017; T-018 (three files; tests before the source parts they exercise). D's T-009 calls B's
  internal `editDistance` by the frozen list.
- T-004 … T-018 → T-019 (install at a quiet point, build) → T-020, T-021, T-022 (scans on the working tree) → T-023
  (host runs, pin, solver commit) → T-024 (probe) → T-025 → T-026 (api, vc-unchanged, push) → T-027 (simulators) →
  T-028 (script tests) → T-029 (documents, `docs`) → T-030 (reconcile) → T-031 (CI read) → T-032 (converge) →
  T-033 (group a mirror on the final tree) → T-034 (close).
- C and D write against B's contract and D against C's fixture API by the frozen list while all draft; nothing is
  installed before T-019.
- One `swift` run of a package at a time; the mirror and the script tests run alone; `pin-set` after converge; the
  catalog check is the last command before seal.

## Parallel execution

- Agents B, C and D draft at once (disjoint files; three of at most ten agents, one writer per file). D's three files
  may go to D1 (replay source), D2 (replay tests) and D3 (probe suite) with the same frozen list (up to five agents);
  never two writers of one file.
- Example: B takes T-008 (one file); C T-004, T-006, T-010, T-011, T-014 (one file, five parts); D T-005, T-007,
  T-009, T-012, T-013, T-015 … T-018 (three files); the lead T-001 … T-003 and every install, run, pin, tick and
  commit.
- `core-27`/`core-26` run as a parallel runtime pair; `documented-*`, `api`, `vc-unchanged` and the absence checks may
  run beside it; the next gate's Spec Kit steps may start while the platform runs of this gate run; the script tests
  and `ci-mirror-a` run alone.

## Implementation strategy

MVP: the shared fixtures (T-004, T-005) and User Story 1 (T-006 … T-009): a minimal, counted witness for every
solvable level, checked against a plain enumeration, a breadth-first oracle, `PuzzleValidator` and a fresh play. Then
the bounds, refusals, sweeps and node bound (US2), the certificates, impossibility, counterexamples and the unit-cost
comparison (US3), the rejection case (US4) and the replay digest with the probe (US5), then the install, scans, host
runs and the pin, platforms, script tests, documents, reconcile, CI, converge, the group a mirror on the final tree
and the close.

## Traceability

| Requirement | Tasks |
|---|---|
| FR-R03G2502-001 one call of the rings-and-lines `CheapestDialSearch.run`, no hand composition, no unit cost | 002, 006, 008, 010, 011, 020 |
| FR-R03G2502-002 exact, sound, no memo, work ≤ 10,885 | 008, 010, 011, 020 |
| FR-R03G2502-003 fewest edits = breadth-first distance, ties | 006, 008 |
| FR-R03G2502-004 edits in the shared order, legal ±1 edits, replayed | 006, 007, 008, 009 |
| FR-R03G2502-005 node budget, `undecided`, default 20,000 ≥ 10,885 | 008, 010, 018 |
| FR-R03G2502-006 four result kinds, witness fields, re-judgement | 006, 008, 010, 011, 014, 025 |
| FR-R03G2502-007 `isBoard`, refusal after the budget | 008, 010, 011 |
| FR-R03G2502-008 contrast through `PuzzleContrast` | 008, 014, 015, 025 |
| FR-R03G2502-009 witness and certificate checkers | 007, 009, 011, 012, 013, 025 |
| FR-R03G2502-010 replay digest, eight probe lines owned by one suite | 005, 016, 017, 018, 023, 024 |
| FR-R03G2502-011 typed refusals `r3-g25.solver` | 008, 010 |
| FR-R03G2502-012 R03-F07 parts, `PuzzleValidator` | 007, 009 |
| FR-R03G2502-013 R03-G25-01 files and VisualCore unchanged, 29 pins | 001, 020, 023, 026 |
| FR-R03G2502-014 group a kept, `ci-mirror-a` within 540 s | 031, 033 |
| SC-R03G2502-001 26-row table, breadth-first length and target on 18 | 004, 006, 023 |
| SC-R03G2502-002 plain count on 26; every state reachable | 004, 006, 011 |
| SC-R03G2502-003 52 boundaries, 10 refusals, 3 accepted, default | 010, 020, 024 |
| SC-R03G2502-004 certificates of 26, 7 tampered, 1 wrong sizes | 007, 009, 011, 012, 013 |
| SC-R03G2502-005 18 contrasts, 11 commits | 014, 015 |
| SC-R03G2502-006 digest on 3 runtimes, RECORD, 8 probe lines, 9 reasons | 005, 016, 018, 023, 024, 027 |
| SC-R03G2502-007 `PuzzleValidator` on 9 levels | 007 |
| SC-R03G2502-008 counterexamples, 29 pins, 10 files, VisualCore unchanged | 001, 004, 011, 012, 020, 023, 026, 027 |
| SC-R03G2502-009 documented-decls 102 → 131 | 001, 002, 021 |
| SC-R03G2502-010 group a mirror within 540 s, CI | 031, 033 |

| Story | Tasks |
|---|---|
| Foundational (shared test fixtures) | 004, 005 |
| US1 minimal checkable witness (P1) | 006, 007, 008, 009 |
| US2 bounded, sound, fails closed (P1) | 008, 010, 020 |
| US3 proven uniqueness and impossibility (P1) | 008, 011, 012, 013 |
| US4 rejection case (P1) | 008 (contrast), 014, 015 |
| US5 replay digest (P2) | 016, 017, 018, 023 (pin), 024, 027 |
| Cross-cutting | 001 … 003, 019, 021, 022, 025, 026, 028 … 034 |

Run-checks (26, plan.md rows 1 … 26): `baseline`, `baseline-head`, `documented-decls-before` (T-001); `build` (T-019);
`g2501-unchanged`, `no-private-search`, `no-judgement-memo` (T-020); `documented-decls`, `documented-api` (T-021);
`type-check-scan` (T-022); `host-core`, `host-core-r2`, `host-core-r3` (T-023); `probe` (T-024); `api`, `vc-unchanged`
(T-026); `core-27`, `core-26` (T-027); `script-tests-a`, `-b`, `-c` (T-028); `docs` (T-029); `ci-read` (T-031);
`ci-mirror-a` (T-033); `pin-set`, `catalog` (T-034). Conditional (plan §Conditional run-checks): `reference-1`,
`reference-2` (only if this gate changes a VisualCore file; none planned; each alone with run-check `--timeout 900`);
`ci-mirror-d`, `ci-mirror-e`, `ci-mirror-a-rN` (T-033, past 459 s or after a later change under `Packages`);
`docs-rN` (T-033, T-030); `ci-read-rN` (T-031); `host-core-rN` and other `-rN` (a failure, a change, the 30 s split,
T-025, T-030, T-032).

Test counts: solver suite 1 (T-004) + 9 (T-006) + 10 (T-010) + 9 (T-011) + 1 (T-014) = 30; replay suite 6 (T-007) +
4 (T-012) + 2 (T-015) + 4 (T-016) = 16; probe suite 4 (T-018); 50 new, 120 in 8 suites with R03-G25-01's 70.

## Analyze amendments (2026-12-26)

`/speckit-analyze` cross-checked spec, plan, research, data-model, contracts/solver.md, quickstart, tasks and both
checklists against the committed code (`GeodeLocksmith/Core`, `GeodeLocksmith/CoreTests`, `VisualCoreSimulation`),
`.github/workflows/ci.yml`, the `R03-G23-02.ci-mirror-a` record and log, the g2502 model's output (its prediction
digest `b0d6decd…` re-computed from `out.txt`: equal), R03-G24-02's artifacts and analyze amendments, git history at
HEAD `25c9d92e7` and constitution 2.0.0. 0 critical, 0 high, 4 medium and 8 low findings: eleven resolved in the
documents below (A1 … A11), one kept with a reason (the long argv line of T-033). Here A1 … A11 name the analyze
amendments, cited in the edited text as "analyze An"; the plan's spec amendments keep their names ("amendment A1 …
A4", spec §Amendments (plan)). No task box is ticked by this step, no public declaration line of the contract changed
(131 stands) and no source, shader, GLSL or renderer file is touched.

| ID | Severity | Finding | Resolution |
|---|---|---|---|
| A1 | MEDIUM | tasks (T-003, T-004, §Fixtures, lessons) cite data-model.md §Model rows for the 26 `table` lines, the start judgements, dead ends and seeded fingerprints, but the section did not exist; the values lived only in the private model output | data-model.md §Model rows added: the 26 full fingerprints and `table` lines, generated by a script from the model's `out.txt` (digest re-computed equal), never typed by hand; sums works 6,428, solutions 41, entries 5,351, reach 79,806, 18 solved, 16 `verifies` |
| A2 | MEDIUM | The `GeodeLocksmithModelRow` line format was named "as frozen by contracts/solver.md §Tests" (T-003) but frozen nowhere | contracts/solver.md §Tests: 17 `;`-separated fields in the struct's order, edits joined by `,` in ASCII `+`/`-`, dead ends `c0,c1`, state lines as `GeodeLocksmithState.line`, contrast `<edit> <judgement>`, `-` for an empty list or a nil, `true`/`false`; fx-small's line as example (as `SnowflakeFoundryModelRow`, R03-G24-02 analyze A4); data-model §Test fixtures points to it |
| A3 | LOW | `isBoard` for a locked index outside 0 ..< R: data-model and checklist CHK019 said "skipped", the contract's "guarded", T-008 "false" | One rule, false, never a trap (fails closed; as R03-G24-02 analyze A11); unreachable for a loaded level, whose initializer refuses such a lock (`GeodeLocksmithLevel.swift:428 … 430`); the geode's `violations` skips one (`GeodeLocksmithGeode.swift:413`), a board check does not. data-model §Board, contract §Behaviour, T-008, CHK019 |
| A4 | LOW | Replay test 8's fx-small-with-budget-4 level and solver test 14's lock-free copy of `r03-g25-locked` had no frozen literal form in the contract | contracts/solver.md §Tests writes both out through `GeodeLocksmithFixtures.level`: `r03-g25-locked-free` (locked's literals, no lock, inside test 14 only) and D's private `ReplayLevels.fxSmallBudgetFour()` (`r03-g25-fx-small-b4`); C's fixture API unchanged; contract tests 8 and 14, data-model §Test fixtures, T-005, T-011 |
| A5 | LOW | plan §The RECORD rule and research S9 read as "prints and passes until the pin"; contract test 12 did not say whether the helper prints after the pin | The helper prints `RECORD replay-digest <hex>` and `RECORD replay-digest-model <hex>` on every run, before and after the pin, passes while the pin reads "RECORD" and compares once it holds a digest; its doc comment states the rule (R03-G24-02 analyze A3). Plan §The RECORD rule, research S9, contract test 12 |
| A6 | MEDIUM | plan Install step 5 put rows 20 … 24 (script tests, `docs`, `ci-read`) "at the close" and quickstart §5 ran `ci-mirror-a` before the script tests, while tasks run T-028, T-029, T-031 before converge and T-033 after it | plan step 5 and quickstart §5 follow tasks: script tests, `docs`, reconcile, `ci-read`, converge, `ci-mirror-a` (its seconds checked by the next free `docs-rN`), then `pin-set` and `catalog` last |
| A7 | LOW | plan §Conditional run-checks named `ci-mirror-a-rN` only past 459 s and omitted `docs-rN` and `ci-read-rN`, which tasks use (T-030, T-031, T-033) | Added: `ci-mirror-a-rN` after a change under `Packages` that follows row 19; `docs-rN` after a document change that follows row 23; `ci-read-rN` (`--limit 10`) when the run is no longer listed; tasks' evidence bullet names `ci-read-rN` |
| A8 | MEDIUM | R03-G24-02 (Snowflake Foundry, group a too) implements in parallel in the same package: the install rule deferred only on its uncommitted files, not on its running builds and RECORD runs, and which mirror measures both games was open | The two install-to-solver-commit windows never overlap (each gate waits while the other's files are uncommitted or its `build`, RECORD runs or `probe` compile the package; the first installer commits first); the mirror that runs after whichever gate's suites land last measures both, and T-033's tick says whether R03-G24-02's suites were in. Estimate 379.7 + (5 … 10) + (5 … 15) ≈ 390 … 405 s (385 … 390 s without R03-G24-02's), at least 27 s under 432 s and 54 s under 459 s: no warning, no move. tasks §No lift window, T-019, T-033; plan Install step 3, §CI group timing; research S12; spec §Assumptions |
| A9 | LOW | research §Tuning broke a sentence over a stray short line ("S12's" / "estimate") | Rejoined |
| A10 | LOW | contracts/solver.md said the replay tests call `worst()`; no replay test reads it and T-005's `ReplayLevels` list omits it | `worst()` dropped from the replay tests' call list (the probe suite alone calls it); the contract lists `ReplayLevels`' loaders as T-005 does |
| A11 | LOW | §Facts was read at `ee0e1d3a5`; HEAD moved to `25c9d92e7` (R03-G16-05 committed its Color Vaults edits) | §Facts re-read at analyze: inputs unchanged since `4012a4f6b` and `f5bdd1908`, baseline 6,517 lines, `ci.yml` `bfb3a760a`, README row 136, testing doc line 8, `git status --short Packages .github` empty, R03-G24-02 at T-003; plan Install step 3 likewise |

Kept without change: T-033's `--filter` line (134 characters) is one unsplittable argument (the quoted group a filter
alone is 131 characters), the rule's stated exception; the same line stands in R03-G24-02's T-029.

Settled points of the analyze brief: (1) A1; (2) A2; (3) A3; (4) A4; (5) A5; (6) A6; (7) A7; (8) A8; (9) kept, as
above.

Checked without finding (2026-12-26, HEAD `25c9d92e7`): the 26 model rows against spec §Model predictions (verdicts,
edits, changed entries, solutions, work, entries, dead ends, targets, contrasts, start judgements, breadth-first
counts) and the totals of data-model §Model levels (18 solvable, 8 unsolvable, 41 solving states, 79,806 states, works
6,428, entries 5,351; seeded works 1,812); the ten fixed fingerprints against `GeodeLocksmithLevelTests.swift:38 …
47`; the reach split 13 · 1,080 + 4 · 180 + 7 · 9,072 + 1,512 + 30 = 79,806; `documented-decls` 102 → 131 (model
`api.py`: 31 lines, 29 new); `checkPin` `:30 … 38`; the fixture lines `:70`, `:85`, `:122`; `GeodeLocksmithLevel`
`:184` (id length 32: `r03-g25-locked-free` and `r03-g25-fx-small-b4` fit), `:428 … 430`; `ci.yml` `:286`, `:295`,
`:296`; `R03-G23-02.ci-mirror-a` 379.666 s with Geode Locksmith 1.813 s (70 tests in 5 suites) and Snowflake Foundry
10.307 s (71 tests in 5 suites); every FR and SC traced to at least one task; no task carries `[device]` or `[owner]`;
the constitution check (I … XIII) unchanged; no line over 120 characters but table rows and the kept argv line.

## Reconcile amendments (2026-12-26)

- R1 contracts/solver.md "as installed" in the solver commit `3451c631e`: every public and internal declaration with
  file:line and its installed first doc-comment paragraph; `GeodeLocksmithModelRow` (`:21`, `init?(line:)` `:58`), the
  private `tableText` (`:250 … 293`), `breadthFirst` nil when exhausted, unfinished or refused; the 30 solver, 16
  replay and 4 probe test names with their `@Test` lines; `ReplayLevels` and the suites' helpers; agents B, C, D as
  executed (D not split; the lead wrote the pin); counts as logged (120 tests in 8 suites in all five target logs);
  the pin `ac62c557…` at `GeodeLocksmithReplayTests.swift:235`.
- R2 data-model.md: locations of every entity and fixture; pin held; the 26 `table` lines and 16 fingerprints
  compared with the code by script (equal).
- R3 plan.md: file table with line counts and agent labels as executed; "proposed" wording replaced; cannot-fire rows
  with the installed test and its line; every run-check row with its reading as run (19, 24 … 26 not run yet);
  `api` 6516 (R03-G18-04's foreign `64eb91fc1` moved it to 6519 afterwards); §Implementation decisions as measured.
- R4 research.md: the T-019 install under §1; S1 … S16 as installed or run; §Tuning: the witness digest `26fc2c3c…`
  is printed (`:623`), not asserted; simulator per-suite times, run-check wall times, `documented-api` 30 names.
  Slip recorded: T-001's `baseline` ran as `baseline-committed` after the install, and `documented-decls-before` on a
  `git archive` export of HEAD; both against a tree without the drafts, exit 0.
- R5 quickstart.md: readings as run; `ci-read`, `ci-mirror-a`, `pin-set`, `catalog` marked not run yet;
  R03-G24-02's `ci-mirror-a` (344.1 s, Geode Locksmith bundle 8.1 s) noted.
- R6 source: the `pinnedReplayDigest` doc comment (`GeodeLocksmithReplayTests.swift:232 … 234`) described the time
  before the pin; rewritten to the rule as it now stands in three lines, so the pin stays at `:235` (checks: the next
  free `build-rN`, `documented-decls-rN`, `documented-api-rN`, `host-core-rN`, `docs-rN`). R03-G25-01's "RECORD
  until" comments are out of this gate's scope (`g2501-unchanged`).
