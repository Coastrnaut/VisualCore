# Tasks: R03-G24-02 — Snowflake Foundry: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/solver.md](contracts/solver.md), [quickstart.md](quickstart.md),
[checklists/solver.md](checklists/solver.md), [checklists/requirements.md](checklists/requirements.md)

**Format**: `T-R03G2402-### [P?] [US?] (owner) Description` — `[P]` runs in parallel (different files, no open
dependency); `[USn]` names the user story of spec.md; the owner is the lead or agent B … D (§Ownership below).

**Device work waits for ImplementationLock-100.** This feature is pure CPU logic (spec §Canonical overrides:
device-only items none, owner-only items none). No task here installs, launches or tests anything on a physical
device; `python3 scripts/migration_ledger.py guard-device` stays closed until ImplementationLock-100 is recorded, and
any later device observation of this solver is tagged for after it (D1 → D2 → D3). **No task carries `[device]` and
no task carries `[owner]`**: the solver, its checkers and its replay are host- and simulator-testable values, and no
step needs signing, a credential, a purchase, an agreement, App Store Connect, a device operating system or a device
prompt. Developer Tools is enabled on this Mac since 2026-12-24 (plan §Simulator matrix), so the simulator pair needs
no owner step either.

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G24-02 --name <check> [--timeout <s>] --
  <argv>`, argument lists only (no `bash -c`, no `python3 -c`, no pipe, no redirection; the `|` inside a `--filter`
  value is regular-expression alternation in one argument), relative paths only (never an absolute or scratchpad path in
  an argv) and a new name for every run (the next free `-rN` of its stem after a failure or a change; planned names
  never take a `-rN` suffix but the RECORD runs `host-core-r2` and `host-core-r3`). The 26 names and argvs are plan.md
  §Compile and test plan; the conditional names outside them (plan §Conditional run-checks: `reference-1` and
  `reference-2` only if a VisualCore file changes; `ci-mirror-d`, `ci-mirror-e` and `ci-mirror-a-rN` only if group a
  passes 459 s, `ci-mirror-a-rN` also after a change under `Packages` that follows T-029 (analyze A1); `host-core-rN`
  and any other `-rN` after a failure, a change or the 30 s split) run only when their trigger fires and are named in
  the tick; each task writes its argvs out in full after "Check:". Every run stays under 540 s (`timeout 540` or
  `--max-seconds`); a run that nears it is split by whole test classes into `<check>-a` and `<check>-b`.
- **Ticks:** a task is ticked only on a run-check whose recorded `exit=` reads 0, read before the tick (never chained
  after a run-check unread); an agent's report is never evidence. The tick line cites the date, the check name and
  `exit=0`, and copies every count as the log prints it ("Test run with N tests in M suites", "public declarations:
  N; undocumented: M", a `PROBE` or `RECORD` line, a "Suite … passed after N seconds" line); a count is never
  recounted or taken from an agent's report (R03-G21-02 Reconcile R2). A check that failed keeps its record and is
  named in the tick with the fix; the cited run is the first exit-0 run after the fix. No run-check, tick or ledger
  write while the script tests of this or another gate run.
- **Commits:** commit after each task with explicit paths (never `git commit -a`; `tick_task` is given the task's
  paths; `git status --short` read first) and no trailers. One code commit:
  - **The solver commit** (end of T-023, after the working-tree scans T-020 … T-022): the five Snowflake Foundry files
    with the pinned digest, research §1 and §Tuning so far, and the ticks of T-002 … T-017 and T-019 … T-023. T-018
    (the probe suite; its evidence includes `probe`) is ticked with T-024; T-025, T-026 and T-027 are committed each
    with its tick (R03-G23-02 analyze amendment A12).
  - **No `ci.yml` commit** (clarify Q15): `SnowflakeFoundry` already runs in round-three host group a
    (`.github/workflows/ci.yml:296`, R03-G23-02's move `bfb3a760a`). Only the 459 s rule (T-029) could add one, in its
    own commit with a dated comment.
  - Push in batches after `python3 scripts/prepush_scan.py` passes: the solver commit goes out with the ticks of T-024
    … T-026 (T-026's push step; CI then runs the new suites in group a as they will stay); later commits every gate
    step or about 30 minutes; never let pushes pile up behind a queued run.
  - **Shared files:** `README.md` and `docs/automatedtesting.md` may hold other gates' committed changes or
    uncommitted hunks (at tasks time `README.md` is modified in the working tree by another gate: line 121 and lines
    144 … 145; the R03-G24 row is line 135). Each is re-read at the task that touches it. `README.md` is staged only as
    a blob (T-030, T-034): the edit is applied to a scratchpad copy of `git show HEAD:README.md`, written with `git
    hash-object -w <copy>` and staged with `git update-index --cacheinfo 100644,<blob>,README.md`; `git diff --cached
    -- README.md` shows only this gate's hunks, the same edit is made in the working tree and its foreign hunks stay
    unstaged; never `git add README.md`. `docs/automatedtesting.md` is staged by its own hunks only (`git diff -U0 --
    docs/automatedtesting.md` cut to the own hunks, then `git apply --cached --unidiff-zero`). `.build/` and
    `.build-typecheck/` are git-ignored and never staged; other gates' untracked files and check records are never
    staged here.
- **No VisualCore change, so no lift window; the step is the install (T-019)** (spec §Lessons; clarify Q14; plan
  §Install and ordering). Every build of `Packages/ExperiencesRound03` compiles the whole round-three package and the
  VisualCore products it uses, so the five game files are copied in at one quiet point: `pgrep -fl
  'xcodebuild|swift-build|swift-test|swift-frontend'` prints no run of this repository, no other gate's chain,
  script-test run or build is running and no foreign uncommitted file lies under `Packages`; `git status --short
  Packages .github` and `git log --oneline -5` are read first. A foreign uncommitted file under `Packages` defers the
  install (named in the tick); the R03-G16-05 files untracked at tasks time are committed (`561d3e0fe`) and the
  status is empty at analyze (HEAD `bf7a7a14a`, §Facts, analyze A2), so the rule stands unchanged. A failure in a
  foreign committed file is named, never edited here. Nothing is edited in the working tree while a run compiles it;
  agents draft in scratchpad copies (lesson "no source edits during a chain").
- **Ownership** (one writer per file; at most ten agents; agents never build, run `swift test`, commit or push). The
  agent letters follow R03-G22-02 and R03-G23-02 as executed (A, a lift agent, is not used); plan §File ownership and
  contracts/solver.md use the same letters:
  - Lead: installs every agent file; `README.md`, `docs/automatedtesting.md`, the spec documents, the contract
    compile (T-002), the digest pin (one line of D's replay test file, after installation), every run, pin, tick,
    commit and push. No `Package.swift`, `ci.yml` (unless the 459 s rule fires), VisualCore or R03-G24-01 file is
    edited.
  - Agent B (the solver): `Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundrySolver.swift` (with the
    additive `SnowflakeFoundryPuzzle.isBoard` extension); calls `CheapestDialSearch.run(sizes:start:budget:keepLimit:
    violated:)` and `PuzzleContrast.first` by their committed signatures, never a copy and never `ProductSearch.run`
    or `CheapestSolution(` by hand.
  - Agent C (solver tests and fixtures): `.../CoreTests/SnowflakeFoundrySolverTests.swift` with the file-scope `struct
    SnowflakeFoundryModelRow`, the internal `enum SnowflakeFoundrySolverFixtures` and `@Suite struct
    SnowflakeFoundrySolverTests` (28 tests).
  - Agent D (replay, replay tests, probe): `.../Core/SnowflakeFoundryReplay.swift`,
    `.../CoreTests/SnowflakeFoundryReplayTests.swift` (with `enum SnowflakeFoundryReplayScript` and the private `enum
    ReplayLevels`; 16 tests) and `.../CoreTests/SnowflakeFoundrySolverProbeTests.swift` (4 tests); uses C's
    `SnowflakeFoundrySolverFixtures` and R03-G24-01's `SnowflakeFoundryFixtures`, never a second enumeration or
    fixture copy. D's three files may go to D1 … D3 with the same frozen list (then up to five agents).
  - An agent's ownership ends at installation; afterwards the lead edits the file.
- **Frozen name list** (T-003; R03-G18-03 T-021 lesson): before the agents start, the lead hands each the same list,
  each name with `static let` / `static func` / `init` / member, argument labels, `throws(…)`, optionality and return
  type, as compiled at T-002:
  - committed VisualCoreSimulation (contract §Committed signatures called): `CheapestDialSearch.run(sizes: [Int],
    start: [Int], budget: Int, keepLimit: Int, violated: (_ prefix: [Int]) -> Int?) throws(ProductSearchError) ->
    CheapestDialOutcome?` (`CheapestDialSearch.swift:106`); `CheapestDialOutcome` (`:14`; `search`, `best`,
    `bestCost`, `bestChanged`, `steps: [(index: Int, delta: Int)]?`; `Sendable`, not `Equatable`);
    `ProductSearchOutcome` (`work`, `finished`, `solutionCount`, `refutation`; `ProductRefutation.swift:67`);
    `ProductSearchError` (`:44`; `domain(index:)`, `variables(Int)`, `budget(Int)`, `keepLimit(Int)`);
    `ProductRefutation(domainSizes:entries:)` (`:21`), `RefutationEntry` (`:10`, `deadEnd(prefix:constraint:)` or
    `solution(_:)`); `RefutationError` (`:166`: `.size(String)`, `.gap(entry:)`, `.overlap(entry:)`, `.incomplete`,
    `.notViolated(entry:)`, `.notSolved(entry:)`); `RefutationChecker.verify(_:violates:solves:)
    throws(RefutationError) -> Int` (`:211`); `PuzzleContrast.first(_:from:reason:) -> (move:, reason:)?`
    (`PuzzleContrast.swift:22`); `PuzzleReplay.digest(from:actions:apply:fingerprint:)` (`PuzzleReplay.swift:24`),
    `replayed(_:moves:from:)` (`:49`); `FingerprintChain()`, `append(_:)`, `digest`; and, in the tests only,
    `PuzzleShortestPath.search(_:from:budget:isGoal:) throws(ShortestPathError) -> ShortestPathOutcome<Rules>`
    (`PuzzleShortestPath.swift:63`; `found`, `exhausted`, `unfinished`, `:27`), `PuzzleValidator.certify(_:rules:)`
    (`PuzzleValidator.swift:26`), `FairnessBudget(minLength:maxLength:maxBranching:nodeBudget:)`
    (`PuzzleRules.swift:53`), `PuzzleLevel(rulesID:start:solution:uniqueness:budget:seed:)` (`PuzzleLevel.swift:35`);
    `ReasonCodedError` (`ReasonCodedError.swift:8`);
  - every public and internal declaration of contracts/solver.md: `SnowflakeFoundrySolverError` (`budget(Int)`,
    `start(String)`, `reasonCode` "r3-g24.solver"), `SnowflakeFoundryContrast(move:reason:)`,
    `SnowflakeFoundryWitness` (public memberwise init with the eight labels `target:moves:changedEntries:
    solutionCount:work:contrast:certificate:contradictsFlag:`, `moveCount`, `isUnique`), `SnowflakeFoundrySolverResult`
    (four cases with their labels), `SnowflakeFoundrySolver.solve(_:start:budget:) throws(SnowflakeFoundrySolverError)
    -> SnowflakeFoundrySolverResult`, `defaultBudget` 2,000, `maxBudget` (the solver's 100,000,000;
    `SnowflakeFoundryLevel.maxBudget` is the level's 40), `certificateLimit` 65,536, the internal `searched(_:start:
    budget:) throws(SnowflakeFoundrySolverError) -> (result:, sizes: [Int], outcome: CheapestDialOutcome?)`,
    `startValues(_:_:) -> [Int]`, `move(_:index:value:) -> SnowflakeFoundryEdit?`, `contrast(_:target:) ->
    SnowflakeFoundryContrast?`, `SnowflakeFoundryPuzzle.isBoard(_:) -> Bool`; `SnowflakeFoundryReplay.digest(_:
    actions:) -> String`, `actions(for:in:) -> [SnowflakeFoundryAction]`, `verify(_:witness:) -> Bool`,
    `verifyCertificate(_:_:) throws(RefutationError) -> Int`, `pipelineParts(_:) -> (solution:, shortest:,
    explored:)`, the internal `action(_:tick:) -> SnowflakeFoundryAction?`;
  - C's fixture API (contract §Tests): `SnowflakeFoundryModelRow` (16 fields in the contract's order: `id`, `kind`,
    `edits: [String]`, `budget`, `solutions`, `work`, `entries`, `deadEnds: [Int]`, `start`, `startJudgement`, `target:
    String?`, `contrast: String?`, `explored: Int?`, `reach`, `verifies`, `flagged`; `init?(line:)`, one `;`-separated
    line in that field order, edits joined by `,`, dead ends `c0,c1`, `-` for nil; the line format is frozen by
    contracts/solver.md §Tests, analyze A4); `SnowflakeFoundrySolverFixtures` (`typealias Level`, `E`, `F`, `Cell`):
    `cxPinned()`, `cxShort()`, `cxFlag()`, `worst()`, `sf(_:)`, `make(_:mould:seeds:ticks:start:locked:budget:
    flagged:target:)` — each `throws(E) -> Level`; `modelLevels() throws(E) -> [Level]`; `sfID(_:) -> String`;
    `plainCount(_:) -> Int`; `breadthFirst(_:) -> (length: Int, target: SnowflakeFoundryRule, explored: Int)?`;
    `wholeTree(_:) -> Int`; `editText(_:) -> String`; `static let table: [String]`; `rows() ->
    [SnowflakeFoundryModelRow]`;
  - D's test API: `enum SnowflakeFoundryReplayScript` (`static let table: [String]`, `static let actions:
    [SnowflakeFoundryAction]`, `fields(_:) -> [String]`, `build() -> [SnowflakeFoundryAction]`, `actionSevenV2() ->
    [SnowflakeFoundryAction]`), `SnowflakeFoundryReplayTests.pinnedReplayDigest: String` (exactly `static let
    pinnedReplayDigest: String = "RECORD"` until the pin), `SnowflakeFoundryReplayTests.modelReplayDigest: String`,
    the probe's `SnowflakeFoundrySolverProbeTests.milliseconds(_ duration: Duration) -> Int64` (whole milliseconds,
    truncated) and `work(_ result: SnowflakeFoundrySolverResult) -> Int` (internal `static func`s);
  - the committed call forms of `SnowflakeFoundryTestFixtures.swift` (contract §Committed test fixtures, read at
    `42c42e4b7`): the free function `checkPin(_ label: String, _ actual: String, _ pinned: String, sourceLocation:
    SourceLocation = #_sourceLocation)` :30 (records an Issue on "RECORD", :34; never used for the new pin); `enum
    SnowflakeFoundryFixtures` :40 with `fixtureMould` :46, `columns(_:)` :49, `cells(_:) -> [Cell]` :60, each `static
    func … throws(E) -> Level`: `fxSmall()` :86, `cxSymmetry()` :95, `cxReach()` :102, `cxTwins()` :110, `solo()` :120,
    `locked()` :128, `plain()` :135, `thaw()` :142, `wide()` :149, `tight()` :156, `all() throws(E) -> [Level]` :162;
    `variant(_ level: Level, target: [Cell], start: [Int], ticks: Int? = nil) throws(E) -> Level` :169;
    `allRules(_ level: Level) -> [SnowflakeFoundryRule]` :179; `struct SnowflakeFoundryLCG` :205 (`init(seed: UInt64 =
    1)` :210, `mutating func next(below bound: Int) -> Int` :215; not used at run time); `enum SnowflakeFoundryPlain`
    :224 with `cells(_:)` :261, `finalIce(mould:seeds:ticks:dials:)` :300, `frames(_:_:)` :305, `judgeText(_:_:) ->
    String` :311 (physical, flag ignored).
  T-019 compares every cross-agent reference with this list before the first build.
- **Fixtures (deterministic; no random source, clock or floating point in any test but the printed times of the probe
  suite):** R03-G24-01's ten fixed levels (read-only); the data-only `r03-g24-cx-pinned` (tight's data with k6 locked,
  flagged), `r03-g24-cx-short` (fx-small's data with budget 3), `r03-g24-cx-flag` (locked's data, flagged) and
  `r03-g24-worst` (mould 1,1,1,1,1,1, seed `1.0`, 7 ticks, start `111111`, no lock, target `1.0`, budget 40) with data
  and fingerprints as data-model.md §Test fixtures; the 12 seeded levels `r03-g24-sf-01 … 12` of spec §Seeded small
  levels as literals (the model drew them once with seed 2402 through `SnowflakeFoundryLCG`, 600 draws; the tests
  hold the literals, no seed at run time; full fingerprints, start judgements and dead ends per constraint from
  data-model.md §Model rows, copied from the model's output at analyze, A6). Expected values are the g2402 model's
  (`.autonomy/private/lead-scripts/g2402`, `VC_REPO=<repo> python3 run_all.py` from a copy, prediction digest
  `a24fe8e13a8a984eae22b98d2f3d397533c260fbf5faf7a4ef02e2bf8af85964`). A level the initializer refuses, or a value
  that differs, is traced to its cause in the model or the code and recorded in research §Tuning, never re-pinned to
  the Swift output.
- **RECORD rule** (plan rows 11 … 13 and 25, §The RECORD rule; spec amendment A2; research S8): the replay digest is
  the only new pin. While `pinnedReplayDigest` is "RECORD" it is read through the non-failing helper
  `replayDigestIsPinned` (model: `MoireObservatoryReplayTests.replayDigestIsPinned`,
  `MoireObservatoryReplayTests.swift:928`, with the printed label changed) that prints `RECORD replay-digest <hex>`
  and `RECORD replay-digest-model <hex>` and passes, never through `checkPin`. The `PROBE replay-digest` line belongs
  to the probe suite only, so each host-core log holds one line matching `^RECORD replay-digest [0-9a-f]{64}$` and one
  matching `^PROBE replay-digest [0-9a-f]{64}$` (the patterns exclude `RECORD replay-digest-model`, `PROBE
  replay-digest-action7-v2` and `PROBE replay-digest-empty`). The pair is the first two exit-0 host runs whose four
  matching lines are equal; the lead then writes the value and the next run (`host-core-r3`, or the next free `-rN`)
  must pass with it. The gate is never sealed with "RECORD" (`pin-set`, T-034).
- **Paths:** `SF` is `Packages/ExperiencesRound03/SnowflakeFoundry`. Argvs always spell the full relative path.
- **Test time:** each test class under 30 s on the host (measured from the "Suite … passed after" lines, printed,
  never asserted; CI runners are about 3× slower). Every search is at most 1,093 nodes (worst 898); there is no worst
  suite and no fallback budget. The class nearest the line is the solver suite (tests 21 and 22, the full-vector and
  prefix sweeps, about 5 … 8 s alone and 10 … 15 s beside the other suites at plan; research §Measurements). A class
  above 30 s in a host-core log is recorded in research §Tuning with its load; if it repeats in a second log, the two
  sweep tests move into their own suite in the same file (a dated amendment here and in contracts/solver.md, a new
  `host-core-rN`), never weakened and never silently. No soak, endurance or long replay run. Test runs go in their own
  call (`run_in_background` when long), never with a trailing `&`; no two `swift test` runs of one package overlap.
- **Rules for every file:** Swift 6 strict concurrency, `Sendable` values; `///` docs with range, cost and
  determinism on every public and internal declaration; a plain `catch` (never `catch let … as T`) around
  typed-throws calls; loops, not nested closure or nested array literals, for test tables; no e-mail- or UUID-shaped
  literal, absolute path or denylisted ProjectM name; the two Core files never contain `head += 1`,
  `prefix.append(0)`, `ProductSearch.run` or `CheapestSolution(`, and the solver file never `BlockJudgementMemo`, not
  even in a comment; every test that names an edit list plays it (the play or `PuzzleReplay.replayed`) and asserts
  where it ends (R03-G22-02 converge C1); lines at most 120 characters; LF.

## Lessons carried (applied up front)

- **Compile the contract before the agents draft** (spec §Lessons; checklist CHK013; research §1): T-002, ahead of
  the briefs, with the test-side fixture API (the plan compiled the two Core files and trial suites only).
- **Cross-agent names before the build** (R03-G18-03 T-021): the frozen name list, compared at the install.
- **Exact argvs** (R03-G18-03 T-022; R03-G20-02 R5, R11, R12): every argv is plan.md's or written out in the task;
  the only run-time value is group a's filter for `ci-mirror-a`, re-read from `HEAD` and copied exactly as one
  argument; absence checks use `git grep --no-index -L <pattern> -- <file>`, which lists the file and exits 0 exactly
  when the pattern is absent (BSD `/usr/bin/grep -L`, which run-check resolves, exits 1 when it lists the file).
- **Run-check argvs are argument lists only** (spec §Lessons): no absolute or scratchpad path (memory "no absolute
  paths in evidence env"); the prepush scan is run after each commit that adds check records.
- **Check `exit=` before every tick** (memory "check exit before tick"): the record is read, never assumed.
- **Probe lines are owned per suite** (spec §Lessons; R03-G23-02 analyze N3): the eight FR-R03G2402-010 lines come
  from `SnowflakeFoundrySolverProbeTests` alone, each checked present once in the `probe` log (T-024); the replay
  helper prints `RECORD …`, never `PROBE …` (amendment A2).
- **Every reason that cannot fire has an owning test** (R03-G17-03 T-045): spec §Impossible states and plan §Reasons
  that cannot fire, ten rows, each with its named test (table at T-025).
- **A test that names an edit list must play it** (R03-G22-02 converge C1): the witness, counterexample, trivial and
  tampered-witness tests replay the edits they name (T-006, T-007, T-011, T-012).
- **Doc comments say what the code does** (R03-G21-02 converge T-033): `SnowflakeFoundryReplay.verify`'s comment names
  the step at which each false case fails (T-009), and converge reads every new doc comment against FR-R03G2402-009
  first.
- **Counts as logs:** copied from the log, never recounted (R03-G21-02 Reconcile R2).
- **README rows** say "R03-G24-02 implemented, close pending" until `record` (T-030), then "R03-G24-02 pass" (T-034);
  staged only as a blob.
- **Test headers do not go stale** (R03-G20-02 R10; R03-G23-02 R14): no test file comment says "RECORD until …",
  "until then the placeholder" or "not yet confirmed"; the pin's doc states the rule, not the state.
- **CI:** loops, not nested literals; no `catch let … as`; no wall-clock assertion; pushes batched; never `gh run
  watch` on a queued run; never stop work to wait for CI; group a's filter re-read from `HEAD` at run time.
- **The record names the first CI run that contains the solver commit** (R03-G23-02 T-028, converge T-037): a later
  push can cancel the run whose head is the solver commit, so `ci-read` names the first completed run whose head
  contains it.
- **Shared lessons kept:** package manifest none (no `docs/apps/` folder names Snowflake Foundry, §Facts); no new
  candidate registration, no XcodeGen, no API baseline line (memories "package manifest after packaged edit",
  "candidate registration lists", "api baseline with source push" checked and not triggered).

## Phase 1: Setup — baselines, contract compile, briefs

- [X] T-R03G2402-001 (lead) Baseline. Re-read the inputs before any draft is installed: the Snowflake Foundry module
  equals its last commit `42c42e4b7` in the working tree; the module and VisualCoreSimulation are unchanged since the
  clarify commit `49f12f9ea` at HEAD; the module has 107 public declarations; re-grep that `SnowflakeFoundrySolver`,
  `SnowflakeFoundrySolverError`, `SnowflakeFoundrySolverResult`, `SnowflakeFoundryWitness`,
  `SnowflakeFoundryContrast`, `SnowflakeFoundryReplay`, `SnowflakeFoundrySolverFixtures`, `SnowflakeFoundryModelRow`,
  `SnowflakeFoundryReplayScript`, `SnowflakeFoundrySolverTests`, `SnowflakeFoundryReplayTests` and
  `SnowflakeFoundrySolverProbeTests` have no whole-word match under `Packages/`, and `isBoard`, `pinnedReplayDigest`
  and `BlockJudgementMemo` none under `SF/` (research §0). Expected: exit 0 and an empty stat for each diff; "public
  declarations: 107; undocumented: 0"; no match. Check: `--name baseline -- git diff --exit-code --stat 42c42e4b7 --
  Packages/ExperiencesRound03/SnowflakeFoundry`; `--name baseline-head -- git diff --exit-code --stat 49f12f9ea HEAD
  -- Packages/ExperiencesRound03/SnowflakeFoundry Packages/VisualCore/Sources/VisualCoreSimulation`; `--name
  documented-decls-before -- python3 scripts/check_public_api.py --packages
  Packages/ExperiencesRound03/SnowflakeFoundry --baseline .build/r03g2402-sf-api.txt --update`. If another gate
  commits under these paths first, the tick names the commit and the reason. Refs: FR-R03G2402-013; SC-R03G2402-008,
  009. — Verified 2026-12-26: baseline and baseline-head exit 0 with empty stats (no commit under SnowflakeFoundry or VisualCoreSimulation since 49f12f9ea); documented-decls-before exit 0, public declarations: 107; undocumented: 0; none of the 12 new names has a whole-word match under Packages/, and isBoard, pinnedReplayDigest, BlockJudgementMemo none under SF/
- [X] T-R03G2402-002 (lead) Contract compile (spec §Lessons; checklist CHK013; research §1), before T-003 and before
  any agent drafts: in a scratchpad copy outside the repository (the plan's trimmed form: `Packages/VisualCore` by
  path and a round-three manifest with only `SnowflakeFoundryCore` and `SnowflakeFoundryCoreTests`), add the two Core
  sources with every public and internal declaration of contracts/solver.md (bodies as its §Behaviour, or trivial)
  and test files holding C's fixture API (with the frozen `SnowflakeFoundryModelRow` line format), D's
  `SnowflakeFoundryReplayScript`, `pinnedReplayDigest`, `modelReplayDigest`, the probe's `milliseconds(_:)` and
  `work(_:)`, the 48 test names of the three suites as empty `@Test` functions, and a compile-only file calling every
  committed fixture form of the frozen list once; `timeout 540 swift build --build-tests` in the copy;
  `check_public_api.py --root <copy> --packages Packages/ExperiencesRound03/SnowflakeFoundry` (no `--update`) reads
  136. A signature that does not compile is corrected in contracts/solver.md first and named in research §1 and the
  tick; the frozen list (T-003) is the compiled one. Record in research §1: the date, the build result, the count and
  the copy's form (scratch, not evidence; the tests are). Expected: the build completes; 136; no signature change.
  Check: `build` (T-019), where the installed files compile against the same contract. Refs: FR-R03G2402-001, 006 …
  010; SC-R03G2402-009; checklist CHK013. — Verified 2026-12-26: contract compile in a trimmed scratch copy (VisualCore by path, round-three manifest with SnowflakeFoundryCore and SnowflakeFoundryCoreTests only): swift build --build-tests 'Build complete!' 8.62 s, no warning; check_public_api.py --root <copy> 'public declarations: 136; undocumented: 0' (107 + 29); no contract signature changed; recorded in research section 1; scratch, not evidence (build at T-019 is)
- [X] T-R03G2402-003 (lead) Agent briefs: the frozen name list (as compiled at T-002), the contract, the model values
  each agent's tests need (copied from spec §Model predictions, §Seeded small levels, §Refusals, §Tampered
  certificates, §Validator explored counts, §Replay list and §Counterexamples, contract §Tests and data-model.md, plus
  the seeded levels' full fingerprints, start judgements and dead ends per constraint from data-model.md §Model rows;
  never re-derived by an agent), the rules for every file and the scratchpad target paths; agents B, C and D (or D1 …
  D3) start together after T-002, tests first (C and D write their tests before B's and D's sources are seen). Expected:
  every cross-agent reference installed at T-019 matches the list (mismatches fixed in place and listed in that tick).
  Check: `build` (T-019). Refs: plan §File ownership; lesson R03-G18-03 T-021 (no FR: the names serve every FR). — Verified 2026-12-26: briefs sent to agents B (SnowflakeFoundrySolver.swift), C (SnowflakeFoundrySolverTests.swift) and D (replay source, replay tests, probe), started together after T-002, each in its own copy of the T-002 scratch build, with the compiled frozen name list, the contract, the model values from spec and data-model.md section Model rows, the file rules and their delivery folders; tests first for C and D; cross-agent references checked at T-019

## Phase 2: Foundational — the shared test fixtures (blocks every story's tests)

- [X] T-R03G2402-004 [P] (agent C) Write the fixture API first in `SF/CoreTests/SnowflakeFoundrySolverTests.swift`:
  the file-scope `struct SnowflakeFoundryModelRow` (16 fields, `init?(line:)` splitting one `;`-separated line in the
  frozen field order, empty fields kept, a loop) and the internal `enum SnowflakeFoundrySolverFixtures`: `cxPinned()`
  (tight's data, dial 5 locked at 2, `certifiedImpossible`), `cxShort()` (fx-small's data, budget 3), `cxFlag()`
  (locked's data, `certifiedImpossible`), `worst()` through the level initializer with the data of data-model.md
  §Test fixtures; `make(_:mould:seeds:ticks:start:locked:budget:flagged:target:)` (cells through
  `SnowflakeFoundryFixtures.cells`, sorted row-major, id `sfID(n)`) and `sf(_:)` with the 12 literals of spec
  §Seeded small levels (mould, seeds, ticks, start, 0-based locked dials, budget, flag, target cells); `modelLevels()`
  the 26 in the spec's table order (the ten fixed, cx-pinned, cx-short, cx-flag, worst, sf-01 … sf-12); `plainCount`
  (the rules of `SnowflakeFoundryFixtures.allRules(level)` whose `SnowflakeFoundryPlain.judgeText(level, rule.dials)`
  is "solved"; physical, the flag ignored); `breadthFirst` (`PuzzleShortestPath.search(SnowflakeFoundryPuzzle(level:),
  from: level.startRule, budget: 729, isGoal: isSolved)`; `found` → length, target, discovered count; nil otherwise);
  `wholeTree` (1 + Σ 3^k, k = 1 … F, in a loop); `editText` (`k<dial + 1>-><value>`); `static let table` the 26 rows
  (the lines of data-model.md §Model rows, analyze A6) and `rows()` built in a loop. Then the first test
  of `@Suite struct SnowflakeFoundrySolverTests`, `dataOnlyFixturesMatchTheModel` (contract test 1): cx-pinned
  `95faa7f6da886ae09f4c971c757fcde8ed9ccea118140fd41668040bbdb6a289`, cx-short
  `1fad8986f727e49b3c73c6221137ea8c4c235f78167d5e8d8825189954fd3749`, cx-flag
  `02cbfc863cbd40bdfcc60c63bd4a93b55c150a69f3037a17f74636f1a8f2e5b3`, worst
  `2457ce1a0164c7f6027dcdf562694e2ee98499deb589b2b1cb06aaecdbcdbe6f` and sf-01 (`f411169b…`) … sf-12 (`c9dbdda8…`)
  with their full model fingerprints (a mismatch is traced against the model's data, never re-pinned). Every throwing
  call inside `do { … } catch { Issue.record(…) }`. Fixtures: as §Fixtures; no seed at run time. Check: tick evidence
  `host-core-r3` (T-023). Refs: SC-R03G2402-001, 002, 008. — Verified 2026-12-26: agent C's fixture API (SnowflakeFoundryModelRow, SnowflakeFoundrySolverFixtures, 26 table lines equal to data-model.md Model rows, 12 sf(_:) literals) installed at T-019 (no mismatch to fix, no compile error), build exit 0; host-core, host-core-r2 (RECORD, digests equal b014f566...f106) and host-core-r3 (pinned) exit 0, 119 tests in 8 suites
- [X] T-R03G2402-005 [P] (agent D) Write the replay script first in `SF/CoreTests/SnowflakeFoundryReplayTests.swift`:
  the internal `enum SnowflakeFoundryReplayScript` with `static let table` (the 22 rows of spec §Replay list on
  `r03-g24-locked`, one `;`-separated line each: kind `set`/`undo`/`redo`/`restart`/`commit`, dial id, value, tick,
  expected `ok` or the `ActionRejected.Reason` raw value, cue raw value, rule line, edits, outcome text), `fields(_:)`
  (empty fields kept), `build()` (a loop; an unparsable number becomes −1), `static let actions = build()` and
  `actionSevenV2()` (row 7's value 0 replaced by 2); and the private `enum ReplayLevels`, one loader per level the
  file reads (`SnowflakeFoundryFixtures.fxSmall()`, `locked()`; `SnowflakeFoundrySolverFixtures.cxShort()`,
  `cxFlag()`, `modelLevels()`; `fxSmallBudgetFour()`, fx-small's fields with budget 4 and id `r03-g24-fx-small-b4`
  through the level initializer, analyze A5), each call inside a do-catch that records an issue — the only place in
  the file naming a level loader. Fixtures: the replay
  list; no seed. Check: tick evidence `host-core-r3` (T-023). Refs: FR-R03G2402-010; SC-R03G2402-006. — Verified 2026-12-26: agent D's replay script (22 rows checked against the spec, none changed) installed at T-019 (no mismatch to fix, no compile error), build exit 0; host-core, host-core-r2 (RECORD, digests equal b014f566...f106) and host-core-r3 (pinned) exit 0, 119 tests in 8 suites

## Phase 3: User Story 1 — every solvable level has a minimal, checkable witness (P1) 🎯 MVP

- [X] T-R03G2402-006 [P] [US1] (agent C) Tests part 1 in `SF/CoreTests/SnowflakeFoundrySolverTests.swift` (8 tests):
  - `modelTableHoldsOnEveryLevel` (contract 2; SC-001): on the 26, verdict, edits (`editText`), solutions, work,
    certificate entries, dead ends per constraint, start judgement, target line and contrast text equal the row;
    entries = dead ends + solutions asserted per row;
  - `seededLevelsSplitThreeThreeSix` (contract 3): unsolvable sf-02, -07, -09; unique sf-10, -11, -12; several the
    other six; counted in a loop and asserted 3 / 3 / 6;
  - `solutionCountEqualsThePlainCount` (contract 4; SC-002): `solutionCount` (or 0 when unsolvable) = `plainCount` on
    the 26; 628 solving rules in all;
  - `editCountEqualsTheBreadthFirstDistance` (contract 5; clarify Q14; FR-003): on the 19 solvable levels
    `breadthFirst` gives the witness's edit count and the same target; discovered up to the target fx-small 408, solo
    114, locked 11, plain 114, thaw 115, wide 496, tight 12, cx-short 408, cx-flag 11, worst 2, sf-01 2, -03 3, -04
    35, -05 3, -06 3, -08 3, -10 68, -11 10, -12 7 (the test's header states that equal targets are asserted for
    these 19 levels only, FR-003);
  - `witnessesEditFreeDialsOnceAndReplay` (contract 7; cannot-fire row 8; FR-004): every witness's edits in ascending
    dial order, each a free dial once, none locked, each listed by `SnowflakeFoundryPuzzle.moves(in:)` at its rule,
    and `PuzzleReplay.replayed` from the start ends at the target;
  - acceptance scenarios: `fxSmallIsSolvedInFourEdits` (contract 8; US1-1: from `100220` (`missing:1.-2`), `solved`,
    target `112021`, k2→1, k3→2, k4→0, k6→1, 1 solution, work 25, 17 entries (10, 6); the edits replayed reach the
    target), `tightKeepsTheNearerOfTwoSolutions` (contract 9; US1-2: `110220` by k6→0 from `110222`, 2 solutions,
    work 37; `111220` judged `solved` too and two edits away) and `trivialStartsKeepTheWholeSearch` (contract 10;
    US1-3: locked from `100102` `trivial`, 0 edits, work 13, contrast k3→1 `excess:0.3`; locked from `100202` `solved`
    by k4→1, work 13, the edit played).
  Fixtures: T-004's. Check: tick evidence `host-core-r3` (T-023). Refs: FR-R03G2402-001, 003, 004, 006;
  SC-R03G2402-001, 002. — Verified 2026-12-26: solver suite part 1 (8 tests) installed at T-019 (no mismatch to fix, no compile error), build exit 0; host-core, host-core-r2 (RECORD, digests equal b014f566...f106) and host-core-r3 (pinned) exit 0, 119 tests in 8 suites
- [X] T-R03G2402-007 [P] [US1] (agent D) Tests part 1 in `SF/CoreTests/SnowflakeFoundryReplayTests.swift`, `@Suite
  struct SnowflakeFoundryReplayTests`, the witness side (6 tests):
  - `witnessActionsAreEditsThenCommit` (contract 5): locked's 3 witness actions (`.set(dial: "k3", value: 0, tick:
    1)`, `.set(dial: "k4", value: 1, tick: 2)`, `.commit(tick: 3)`) all accepted, the play `solved`; the digest
    equals the chain of the 4 fingerprints collected while replaying them (asserted); model `425de14c…` printed
    beside it, not pinned;
  - `everyWitnessListsItsActionsAndVerifies` (contract 6; cannot-fire row 9): every witness's list has n + 1 entries
    (edit i at tick i + 1 with ids from `dialID`, then `.commit(tick: n + 1)`); 19 witnesses, `verify` true on 17
    (all but cx-short and cx-flag), each equal to its row's `verifies`;
  - `tamperedWitnessesDoNotVerify` (contract 7): three copies of fx-small's witness (memberwise init, one field
    changed), each `verify` false with its precondition asserted so the case fails where intended: the last edit
    (k6→1) dropped and `changedEntries` 3 — `PuzzleReplay.replayed` reaches `112020`, the replay step; target
    `012021` — `physicalJudge` `missing:1.-3`, the judgement step; `changedEntries` 5 with the 4 edits — the count
    step; the untampered witness verifies true;
  - `trivialWitnessDoesNotVerify` (contract 10): locked's trivial witness from `100102` is false at the replay
    comparison (the replayed empty list stays at the level's start `101202`);
  - `certifyAgreesWithWitnesses` (contract 15; SC-007, FR-012): `PuzzleValidator.certify` (uniqueness `.goal`,
    `FairnessBudget(minLength: 1, maxLength: level.budget, …)`) on fx-small, solo, locked, thaw, wide, sf-10, sf-11,
    sf-12: valid, shortest 4, 3, 2, 3, 5, 2, 2, 2, one solved state, explored 729, 665, 65, 665, 729, 233, 33, 9
    (asserted; spec §Validator explored counts);
  - `pipelinePartsCarryMovesCountAndWork` (contract 16; FR-012): every witness gives (moves, moveCount, work); fx-small
    (its 4 edits, 4, 25).
  Fixtures: `ReplayLevels`; no seed. Check: tick evidence `host-core-r3` (T-023). Refs: FR-R03G2402-004, 009, 012;
  SC-R03G2402-004, 007. — Verified 2026-12-26: replay suite part 1 installed at T-019 (no mismatch to fix, no compile error), build exit 0; host-core, host-core-r2 (RECORD, digests equal b014f566...f106) and host-core-r3 (pinned) exit 0, 119 tests in 8 suites
- [X] T-R03G2402-008 [US1] [US2] [US3] [US4] (agent B) Write `SF/Core/SnowflakeFoundrySolver.swift` per
  contracts/solver.md and research S1 … S6, S9:
  - public `SnowflakeFoundrySolverError` (`budget(Int)`, `start(String)`, `ReasonCodedError` with `r3-g24.solver`),
    `SnowflakeFoundryContrast`, `SnowflakeFoundryWitness` (public memberwise init, `moveCount`, `isUnique`),
    `SnowflakeFoundrySolverResult` and `SnowflakeFoundrySolver` (`defaultBudget` 2,000 with the node bound 1,093 in
    its doc, `maxBudget` 100,000,000, `certificateLimit` 65,536, `solve(_:start:budget:)` forwarding to `searched`);
    the first line of each declaration exactly as the contract (`check_public_api.py` keys by it; 31 public first
    lines, 29 new after `reasonCode` and `maxBudget` collapse);
  - `extension SnowflakeFoundryPuzzle { public func isBoard(_ state: SnowflakeFoundryRule) -> Bool }` (research S3:
    exactly `dialCount` dials; each 0 ..< `dialValues`; every locked dial d equal to its stored value, a locked d
    outside 0 ..< 6 or not below `level.dials.count` giving false (analyze A11); never traps; O(6 + locked));
  - the steps of contract §Behaviour in that order: budget → `.budget(budget)`; board → `.start("board")`; both
    before any node; `CheapestDialSearch.run(sizes: SnowflakeFoundryMould.domainSizes(level), start:
    startValues(level, origin), budget:, keepLimit: certificateLimit, violated: {
    SnowflakeFoundryMould.firstViolation(level, prefix: $0) })`; `.budget` → `.budget(budget)` (plain `catch`, switch
    on the error), any other refusal or nil → `undecided(work: 0)`; unfinished → `undecided(work:)`; no best →
    `unsolvable(work:certificate:)`; `rule(level, values: best)` nil, `physicalJudge` not `.solved`, `steps` nil, a
    step index outside 0 ..< F or `move` nil → `undecided(work:)`; witness fields per contract; `bestCost` 0 →
    `trivial`, else `solved`;
  - internal `searched` returning `(result, sizes, outcome)` (nil where the shared step answered nil or refused),
    `startValues` (an index outside the rule reads 0), `move(_:index:value:)` and `contrast(_:target:)` through
    `PuzzleContrast.first(SnowflakeFoundryPuzzle(level:), from: target)` with `physicalJudge` when not `.solved` (not
    work);
  - no memo, visited set, own queue, odometer, keeper, breadth-first walk, second judgement, growth or clipping test,
    contrast loop or packed adapter (spec §Rejection as a duplicate); the file never contains `BlockJudgementMemo`,
    `head += 1`, `prefix.append(0)`, `ProductSearch.run` or `CheapestSolution(`, not even in a comment.
  Expected: T-006, T-010, T-011 and T-014 pass; R03-G24-01's 71 tests and 28 pins hold in the same run. Check: tick
  evidence `host-core-r3` (T-023); `no-private-search`, `no-judgement-memo` (T-020); `documented-decls` (T-021).
  Refs: FR-R03G2402-001 … 008, 011; SC-R03G2402-001 … 003, 005, 008. — Verified 2026-12-26: agent B's SnowflakeFoundrySolver.swift (26 of 26 model rows reproduced; shared CheapestDialSearch, no private search, no judgement memo) installed at T-019 (no mismatch to fix, no compile error), build exit 0; host-core, host-core-r2 (RECORD, digests equal b014f566...f106) and host-core-r3 (pinned) exit 0, 119 tests in 8 suites; no-private-search and no-judgement-memo exit 0
- [X] T-R03G2402-009 [US1] (agent D) Write `SF/Core/SnowflakeFoundryReplay.swift`, part 1, per the contract and
  research S10: public `enum SnowflakeFoundryReplay` with `actions(for:in:)` (edit i → `.set(dial:
  SnowflakeFoundryMould.dialID(dial), value:, tick: i + 1)`, then `.commit(tick: n + 1)`; any nil id → `[]`; `level`
  not read), the internal `action(_:tick:)`, `verify(_:witness:)` (in order: `isBoard(target)`; `physicalJudge`
  `.solved`; `moveCount == changedEntries`; `PuzzleReplay.replayed(SnowflakeFoundryPuzzle(level:), moves:, from:
  level.startRule)` equal to the target; `moves.count + 1` actions; a fresh `SnowflakeFoundryPlay(level:)` accepts
  every one and ends `.solved` with `rule == target`) and `pipelineParts(_:)` (`(witness.moves, witness.moveCount,
  witness.work)`). `verify`'s doc comment names the failing step of each false case (R03-G21-02 converge T-033): past
  the budget, the play's refusal of edit budget + 1 (`budgetExhausted`); a flagged level, the commit's `impossible`;
  a trivial witness (0 edits), the replay comparison, because a level's start never solves (`startSolved`); the three
  tampered witnesses of T-007 at the replay comparison, the physical judgement and the count step. The file never
  contains `head += 1`, `prefix.append(0)`, `ProductSearch.run` or `CheapestSolution(`. Expected: T-007 passes.
  Check: tick evidence `host-core-r3` (T-023). Refs: FR-R03G2402-004, 009, 012; SC-R03G2402-004, 007. — Verified 2026-12-26: SnowflakeFoundryReplay.swift part 1 installed at T-019 (no mismatch to fix, no compile error), build exit 0; host-core, host-core-r2 (RECORD, digests equal b014f566...f106) and host-core-r3 (pinned) exit 0, 119 tests in 8 suites

## Phase 4: User Story 2 — the search is bounded, sound and fails closed (P1)

- [X] T-R03G2402-010 [US2] (agent C) Tests part 2 in `SF/CoreTests/SnowflakeFoundrySolverTests.swift` (10 tests):
  - `budgetBoundaries` (contract 16; SC-003, FR-005; US2-1): 51 boundaries: on the 25 levels with W > 1, budget W − 1
    → `undecided(work: W − 1)` and W equal to the default result (fx-small 24 / 25); cx-reach at W = 1 decided
    `unsolvable(work: 1)`; the boundary count computed in the loop and asserted 51;
  - `defaultBudgetDecidesEveryLevel` (contract 17; cannot-fire row 4; clarify Q13): `defaultBudget` 2,000, `maxBudget`
    100,000,000 (not `SnowflakeFoundryLevel.maxBudget`, 40), `certificateLimit` 65,536; the bound 1,093 computed in a
    loop from `SnowflakeFoundryLevel.dialCount` and `dialValues` and below `defaultBudget`; fx-small without a budget
    equals fx-small at 2,000 (work 25); worst decided at the default with work 898;
  - `refusalsCarryTheSolverReason` (contract 18; FR-011, SC-003; US2-2): budgets 0 and 100,000,001 → `.budget(n)`;
    budget 0 with a 5-dial start → `.budget(0)` (budget first); 5 dials, 7 dials, value 3, value −1 on fx-small and
    `001202`, `111202` on locked → `.start("board")`; each reason code `r3-g24.solver`; plain `catch`, error value
    compared; the 3 accepted: locked from `100202` solved in 1 edit (k4→1), budget 1 `undecided(work: 1)`, budget
    100,000,000 solved with work 25;
  - `boardRuleAcceptsBoardsAndRefusesTheRest` (contract 19; FR-007): every start and target of the 26 is a board; all
    729 rules of fx-small are boards; `100202` on locked is a board; the 6 non-board starts of the refusal test are
    not;
  - `workNeverExceedsTheNodeBound` (contract 20; FR-002): `searched`'s sizes equal `domainSizes` (1 … 6 entries of 3);
    work = 1 + 3 · L (L the live proper prefixes, counted in the test with `firstViolation`) ≤ `wholeTree` ≤ 1,093 on
    the 26;
  - `fullVectorJudgementAgreesWithThePhysicalJudge` (contract 21; cannot-fire row 6 with test 27): on all 10,620 full
    vectors of the 26, `firstViolation` nil exactly when `physicalJudge` is `.solved`, 0 for `missing`, 1 for
    `excess`, and `SnowflakeFoundryPlain.judgeText` equal to the canonical text (a loop per level, one vector at a
    time); the vector count asserted;
  - `prefixJudgementIsSoundOnEveryProperPrefix` (contract 22; US2-3): on all 5,297 proper prefixes, every refuted one
    has no solving completion in the plain list; 0 disagreements; the prefix count asserted;
  - cannot-fire rows: `sharedSearchNeverRefusesBeyondTheBudget` (contract 23; row 1: on the 26 at the default budget
    the raw outcome of `searched` is non-nil after a guard pass, `best` non-nil exactly when the solution count is
    above 0); `levelStartsAreNeverTrivial` (contract 26; row 5: no result of the 26 is `trivial`; `physicalJudge` of
    each start is not `.solved`); `everyTargetIsSolvedPhysically` (contract 27; row 6: the 19 targets judged `.solved`).
  Fixtures: T-004's. Check: tick evidence `host-core-r3` (T-023); the solver suite's "passed after" seconds in each
  host-core log. Refs: FR-R03G2402-001, 002, 005, 007, 011; SC-R03G2402-003. — Verified 2026-12-26: solver suite part 2 (10 tests) installed at T-019 (no mismatch to fix, no compile error), build exit 0; host-core, host-core-r2 (RECORD, digests equal b014f566...f106) and host-core-r3 (pinned) exit 0, 119 tests in 8 suites

## Phase 5: User Story 3 — uniqueness and impossibility are proven, not asserted (P1)

- [X] T-R03G2402-011 [US3] (agent C) Tests part 3 in `SF/CoreTests/SnowflakeFoundrySolverTests.swift` (8 tests):
  - `everyRuleIsReachable` (contract 6; cannot-fire row 2): a `PuzzleShortestPath` walk with no goal ends
    `exhausted(3^F)` on each of the 26; 10,620 rules in all (11 levels of 81, 13 of 729, 1 of 243, 1 of 9);
  - `honestImpossibleLevelsAreUnsolvable` (contract 11; US3-1): cx-symmetry work 10, 7 entries (2, 5); cx-reach work
    1, 1 entry (the root, constraint 0); cx-twins work 25, 17 entries (8, 9); sf-02 work 4, 3 entries (2, 1); sf-07
    work 4, 3 entries (2, 1); sf-09 work 7, 5 entries (2, 3);
  - counterexamples (SC-008), each played: `counterexampleOneTwinsNeedACertificate` (contract 12: cx-twins
    `unsolvable(work: 25)`, 17 entries, while `plainCount` judges all 729 rules to say 0);
    `counterexampleTwoWitnessFitsTheSearchNotTheLevel` (contract 13: cx-short `solved` with fx-small's 4 edits, work
    25; budget 24 `undecided(work: 24)`, 25 `solved`; the play side is T-012);
    `counterexampleThreeALockedDialIsNoVariable` (contract 14: tight solved by k6→0, work 37, 2 solutions; cx-pinned
    `unsolvable(work: 19)`, 13 entries (8, 5), 243 rules; start `110220` refused `.start("board")` on cx-pinned
    while its `physicalJudge` is `.solved`; the play refuses `.set(dial: "k6", value: 0, tick: 1)` with
    `lockedDial`); `counterexampleFlagIsContradicted` (contract 15: cx-flag solved in 2 edits, `contradictsFlag` true,
    the edits played; a search written in the test through the shared overload with a `judge`-based full-vector closure
    finds 0 solutions);
  - cannot-fire rows: `certificatesAreAlwaysKept` (contract 24; row 3: every finished search of the 26 keeps its
    certificate; 3^6 = 729 < `certificateLimit` from public constants); `certificateEntriesStayInsideTheDomains`
    (contract 25; row 10: every kept entry holds at most F values, each 0 … 2; every dead end carries constraint 0 or
    1).
  Fixtures: T-004's. Check: tick evidence `host-core-r3` (T-023). Refs: FR-R03G2402-002, 006, 007, 009;
  SC-R03G2402-002, 004, 008. — Verified 2026-12-26: solver suite part 3 (8 tests) installed at T-019 (no mismatch to fix, no compile error), build exit 0; host-core, host-core-r2 (RECORD, digests equal b014f566...f106) and host-core-r3 (pinned) exit 0, 119 tests in 8 suites
- [X] T-R03G2402-012 [P] [US3] (agent D) Tests part 2 in `SF/CoreTests/SnowflakeFoundryReplayTests.swift`, the proof
  and counterexample play side (4 tests):
  - `certificatesProveTheModelAndPlainCounts` (contract 1; SC-004; US3-1): every certificate of the 26 is accepted by
    `verifyCertificate` and returns the row's solution count and `plainCount`; 7 prove 0; worst proves 486 with 599
    entries; cx-twins 0 with 17;
  - `tamperedFxSmallCertificatesAreRefused` (contract 2; US3-3; entry 0 the dead end `0` of constraint 0, entry 8 the
    full-vector dead end `112020` of constraint 0, entry 9 the solution `112021`): entry 5 removed → `gap(entry: 5)`;
    solution 9 as a dead end of constraint 0 → `notViolated(entry: 9)`; entry 0 as a solution → `size("setting")`;
    entry 0 as constraint 1 → `notViolated(entry: 0)`; the last entry dropped → `incomplete`; no entry →
    `incomplete`; entry 8 as a solution → `notSolved(entry: 8)`; domain sizes `[3, 3, 3, 3, 3]` → `.size` before any
    entry; each tampered copy differs from the original only in the intended entry (asserted);
  - `witnessBeyondTheBudgetDoesNotVerify` (contract 8; counterexample 2): cx-short's actions played: ok, ok, ok,
    `budgetExhausted`, and the commit ends `failedCommit:missing:0.2`; `verify` false; fx-small's data with budget 4
    verifies;
  - `flaggedLevelDoesNotVerify` (contract 9; US3-2): cx-flag's actions played end `impossible` while
    `PuzzleReplay.replayed` reaches the target and `physicalJudge` is `.solved`; `verify` false.
  Fixtures: `ReplayLevels`; no seed. Check: tick evidence `host-core-r3` (T-023). Refs: FR-R03G2402-009;
  SC-R03G2402-004, 008. — Verified 2026-12-26: replay suite part 2 (proof) installed at T-019 (no mismatch to fix, no compile error), build exit 0; host-core, host-core-r2 (RECORD, digests equal b014f566...f106) and host-core-r3 (pinned) exit 0, 119 tests in 8 suites
- [X] T-R03G2402-013 [US3] (agent D) Add `verifyCertificate(_:_:) throws(RefutationError) -> Int` to
  `SF/Core/SnowflakeFoundryReplay.swift` (research S7): `.size` naming both size lists when the domain sizes differ
  from `domainSizes(level)`, before any entry; else `RefutationChecker.verify` with `violates(level, prefix:,
  constraint:)` for dead ends and, for solutions, `rule(level, values:)` non-nil with `physicalJudge` `.solved`; never
  the solver, `judge` or `firstViolation`; `certifiedImpossible` plays no part. Expected: T-012 passes. Check: tick
  evidence `host-core-r3` (T-023). Refs: FR-R03G2402-009; SC-R03G2402-004. — Verified 2026-12-26: verifyCertificate(_:_:) added; the mutation check (count step removed) failed tamperedWitnessesDoNotVerify in the agent's copy; installed at T-019 (no mismatch to fix, no compile error), build exit 0; host-core, host-core-r2 (RECORD, digests equal b014f566...f106) and host-core-r3 (pinned) exit 0, 119 tests in 8 suites

## Phase 6: User Story 4 — each level carries a rejection case (P1)

- [X] T-R03G2402-014 [US4] (agent C) Tests part 4 in `SF/CoreTests/SnowflakeFoundrySolverTests.swift`, the solver
  side of the contrast (1 test): `everyContrastEqualsItsRow` (contract 28; FR-008; US4-1): on the 19 solvable levels
  the contrast equals the first move of `SnowflakeFoundryPuzzle.moves(in: target)` (the first free dial set to its
  lowest other value) with `physicalJudge` of the edited rule, and its text equals the row; fx-small k1→0
  `missing:1.-3`, locked k3→1 `excess:0.3`, worst k1→1 `excess:0.-1`. Fixtures: T-004's. Check: tick evidence
  `host-core-r3` (T-023). Refs: FR-R03G2402-006, 008; SC-R03G2402-005. — Verified 2026-12-26: solver suite part 4 (28 solver tests in all) installed at T-019 (no mismatch to fix, no compile error), build exit 0; host-core, host-core-r2 (RECORD, digests equal b014f566...f106) and host-core-r3 (pinned) exit 0, 119 tests in 8 suites
- [X] T-R03G2402-015 [P] [US4] (agent D) Tests part 3 in `SF/CoreTests/SnowflakeFoundryReplayTests.swift`, the commit
  side (2 tests): `contrastCommitGivesTheContrastReason` (contract 3; cannot-fire row 7; SC-005): on each of the 19
  contrasts the reason equals `physicalJudge` of the contrast rule and is neither `solved` nor `impossible`; on the 12
  eligible levels (witness edits + 1 ≤ budget, not flagged: fx-small, solo, locked, plain, thaw, wide, worst, sf-05,
  sf-06, sf-08, sf-10, sf-12; the set computed in a loop and its count asserted 12) the witness actions without the
  commit, the contrast as one edit and a commit give exactly `failedCommit:` + the contrast's reason;
  `lockedContrastCommit` (contract 4; US4-2): `failedCommit:excess:0.3`. Fixtures: `ReplayLevels`. Check: tick
  evidence `host-core-r3` (T-023). Refs: FR-R03G2402-008; SC-R03G2402-005. — Verified 2026-12-26: replay suite part 3 (commit) installed at T-019 (no mismatch to fix, no compile error), build exit 0; host-core, host-core-r2 (RECORD, digests equal b014f566...f106) and host-core-r3 (pinned) exit 0, 119 tests in 8 suites

## Phase 7: User Story 5 — replays hash identically across launches and platforms (P2)

- [X] T-R03G2402-016 [US5] (agent D) Tests part 4 in `SF/CoreTests/SnowflakeFoundryReplayTests.swift` (4 tests):
  - `actionListIsAsStated` (contract 11; SC-006): the 22 rows on `r03-g24-locked` (start `101202`, `missing:0.1`):
    each action's acceptance or refusal reason, cue, rule line, edit count and outcome equal the row; all 9 refusal
    reasons appear (`nothingToUndo`, `nothingToRedo`, `unknownDial`, `valueOutOfRange`, `lockedDial`, `unchanged`,
    `staleTick`, `budgetExhausted`, `levelEnded`) with their cues (`shakeDial` for `unknownDial` and
    `valueOutOfRange`, `lockDial` for `lockedDial`, `flashBudget` for `budgetExhausted`, `none` otherwise); the play
    ends `solved` at `100102`;
  - `replayDigestIsPinned` (contract 12), the non-failing pin helper: `static let pinnedReplayDigest: String =
    "RECORD"` (exactly this one line, the only place the file holds that text) and `static let modelReplayDigest:
    String = "b014f566e4dfbe6b9a68155316b2d72e718daf9516c33d4f8d09ebbdb306f106"`; prints `RECORD replay-digest <hex>`
    and `RECORD replay-digest-model <hex>` on every run, before and after the pin (never asserted; analyze A3), asserts
    64 lowercase hex characters and compares with the pin only when it is not "RECORD"; never `checkPin`, never a line
    starting `PROBE `; its doc comment states this rule, not the pin's state;
  - `digestEqualsTheChainOfCollectedFingerprints` (contract 13; US5-1, US5-3): the digest equals the chain of the 23
    fingerprints collected by hand (before the first action and after each, refused ones repeating the previous); two
    fresh digests equal; the empty list's digest equals the `FingerprintChain` digest of the start fingerprint alone,
    computed in the test (model `3b2e75fd…` printed);
  - `digestChangesWithActionSeven` (contract 14; US5-2): `actionSevenV2()` gives a digest different from the list's
    (`#expect(changed != digest)`; model `00b2a043…` printed).
  Fixtures: `SnowflakeFoundryReplayScript`, `ReplayLevels`; no seed. Check: `host-core`, `host-core-r2` (RECORD runs,
  exit 0), tick evidence `host-core-r3` after the pin (T-023). Refs: FR-R03G2402-010; SC-R03G2402-006. — Verified 2026-12-26: replay suite part 4 (16 replay tests in all), RECORD helper prints on every run installed at T-019 (no mismatch to fix, no compile error), build exit 0; host-core, host-core-r2 (RECORD, digests equal b014f566...f106) and host-core-r3 (pinned) exit 0, 119 tests in 8 suites
- [X] T-R03G2402-017 [US5] (agent D) Add `digest(_:actions:)` (`PuzzleReplay.digest(from: SnowflakeFoundryPlay(level:),
  actions:, apply: applyIgnoringResult, fingerprint: playFingerprint)`) and the two private helpers of the contract to
  `SF/Core/SnowflakeFoundryReplay.swift`, `///` docs with costs (5 public functions and the enum in the file).
  Expected: T-016 passes. Check: tick evidence `host-core-r3` (T-023). Refs: FR-R03G2402-010. — Verified 2026-12-26: digest(_:actions:) through PuzzleReplay.digest; action-7 00b2a043..., empty-list 3b2e75fd... as the model; installed at T-019 (no mismatch to fix, no compile error), build exit 0; host-core, host-core-r2 (RECORD, digests equal b014f566...f106) and host-core-r3 (pinned) exit 0, 119 tests in 8 suites
- [X] T-R03G2402-018 [P] [US5] (agent D) Write `SF/CoreTests/SnowflakeFoundrySolverProbeTests.swift`, `@Suite struct
  SnowflakeFoundrySolverProbeTests`, non-failing (no `#expect`, no `Issue.record`; a thrown error is printed as
  `PROBE error <text>`), 4 tests: `replayDigests` (`PROBE replay-digest <hex>` of
  `SnowflakeFoundryReplayScript.actions`, `PROBE replay-digest-action7-v2 <hex>`, `PROBE replay-digest-empty <hex>`),
  `fxSmallAtTheDefaultBudget` (`PROBE fx-small-ms <n>`), `wideAtTheDefaultBudget` (`PROBE wide-ms <n>`, `PROBE
  wide-work <n>`, model 79), `worstAtTheDefaultBudget` (`PROBE worst-ms <n>`, `PROBE worst-work <n>`, model 898);
  each line printed exactly once per run; times from `ContinuousClock` through `static func milliseconds(_ duration:
  Duration) -> Int64` (whole milliseconds, truncated), works through `static func work(_ result:
  SnowflakeFoundrySolverResult) -> Int` (the witness's work for `solved` and `trivial`). The header states that the
  suite runs inside every run of the target and is the only suite that prints a line starting `PROBE `. Expected: the
  eight lines appear once each in the `probe` log and once each in every host-core log. Check: `probe` (T-024). Refs:
  FR-R03G2402-010; spec §Nonfunctional guardrails. — Verified 2026-12-26: SnowflakeFoundrySolverProbeTests (4 tests, the only PROBE printer) installed in 485d89b14; probe exit 0, eight lines once each

## Phase 8: Integration — install, scans, host runs, pin, probe, platforms

- [X] T-R03G2402-019 (lead) Install B's, C's and D's drafts at one quiet point as §No lift window defines it (the
  `pgrep` prints nothing; no other gate's chain, script-test run or build is running; no foreign uncommitted file
  under `Packages`, read with `git status --short Packages .github`): list every `SnowflakeFoundrySolverFixtures.`,
  `SnowflakeFoundryFixtures.`, `SnowflakeFoundryPlain.`, `SnowflakeFoundrySolver.`, `SnowflakeFoundryReplay.`,
  `SnowflakeFoundryReplayScript.`, `SnowflakeFoundryMould.`, `CheapestDialSearch.`, `PuzzleShortestPath.`,
  `PuzzleValidator.` and `PuzzleReplay.` reference in the new files (`grep -rho` of the prefixes, `sort -u`) and
  compare each with its declaration (name, `static let` or `static func`, labels, `try`, optionality, return type);
  fix mismatches in place and list them in the tick; scan the five files for e-mail- or UUID-shaped literals, absolute
  paths, `catch let`, denylisted names and `RECORD` outside the pin line and the helper's printed label; copy them in;
  build; fix compile errors in the five Snowflake Foundry files in place (recorded in the tick). Expected: exit 0.
  Check: `--name build -- timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`. Refs:
  all FR; plan §File ownership (names). — Verified 2026-12-26: quiet point (pgrep empty, git status --short Packages .github empty); every referenced name declared; scan of the five files: no e-mail or UUID literal, absolute path, catch let, denylisted name, RECORD only on the pin line and the helper labels; build exit 0, no warning
- [X] T-R03G2402-020 (lead) Working-tree guards after `build`, before the solver commit: R03-G24-01's ten files are
  byte-identical; neither Core file holds an own odometer, queue, search call or keeper; the solver names no judgement
  memo. Expected: `g2401-unchanged` exit 0 and an empty stat; `no-private-search` exit 0 with both files listed;
  `no-judgement-memo` exit 0 with the file listed. Check: `--name g2401-unchanged -- git diff --exit-code --stat
  42c42e4b7 -- Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryLevel.swift
  Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryMould.swift
  Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryPlay.swift
  Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryPuzzle.swift
  Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryCounterexampleTests.swift
  Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryLevelTests.swift
  Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryMouldTests.swift
  Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryPlayTests.swift
  Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryPuzzleTests.swift
  Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryTestFixtures.swift`; `--name
  no-private-search -- git grep --no-index -L -e 'head += 1' -e 'prefix.append(0)' -e 'ProductSearch.run' -e
  'CheapestSolution(' -- Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundrySolver.swift
  Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryReplay.swift`; `--name no-judgement-memo -- git
  grep --no-index -L BlockJudgementMemo --
  Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundrySolver.swift`. Refs: FR-R03G2402-001, 002, 013;
  SC-R03G2402-003, 008. — Verified 2026-12-26: g2401-unchanged exit 0 empty stat; no-private-search exit 0 listing both files; no-judgement-memo exit 0 listing the solver
- [X] T-R03G2402-021 (lead) Documentation of every public declaration of the game files. Expected: "public
  declarations: 136; undocumented: 0" (107 + 29; 31 public first lines, `reasonCode` and `maxBudget` collapsing; T-002
  printed 136; a different count is re-read from the installed sources and explained in the tick); `documented-api`
  exit 0. Check: `--name documented-decls -- python3 scripts/check_public_api.py --packages
  Packages/ExperiencesRound03/SnowflakeFoundry --baseline .build/r03g2402-sf-api.txt --update`; `--name documented-api
  -- python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/SnowflakeFoundry`. Refs:
  SC-R03G2402-009. — Verified 2026-12-26: documented-decls 'public declarations: 136; undocumented: 0'; documented-api exit 0
- [X] T-R03G2402-022 (lead) No expression over 100 ms of type checking in a new file (CI type-check lesson). Expected:
  exit 0, no warning naming one of the five new Snowflake Foundry files (the plan-time copy printed one in
  `VisualCoreMath/Matrix.swift:125`, not this gate's; named in the tick if it repeats). Check: `--name
  type-check-scan -- timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path
  .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`. Refs: spec §Lessons. — Verified 2026-12-26: type-check-scan exit 0, no warning at all
- [X] T-R03G2402-023 (lead) Host runs and the pin (RECORD rule): `host-core` and `host-core-r2`, each in its own call,
  are the RECORD runs (every test passes, the helper prints and passes), each exit 0, and the lines matching
  `^RECORD replay-digest [0-9a-f]{64}$` and `^PROBE replay-digest [0-9a-f]{64}$` (one of each per log) all four equal
  (a failed run keeps its record and the next takes the next free `-rN`); write the value into `pinnedReplayDigest`
  (one line); `host-core-r3` passes every test with the pin, R03-G24-01's 71 tests and 28 pins included. Record in
  research §Tuning whether the digest equals the model's `b014f566…`, which model values held on the first run, each
  new suite's "passed after" seconds (a class above 30 s: §Test time) and the probe's printed values in each log. Then
  the solver commit (the five Snowflake Foundry files, research §1 and §Tuning, tasks.md ticks T-002 … T-017 and T-019
  … T-023; T-018 waits for `probe`). Expected: exit 0 three times, equal digests, "Test run with 119 tests in 8 suites"
  (71 + 28 + 16 + 4; a different count is read from the log and explained). Check: `--name host-core -- timeout 540
  swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCoreTests`; `--name host-core-r2 --
  timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCoreTests`; `--name
  host-core-r3 -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  SnowflakeFoundryCoreTests`. Refs: all FR but 014; SC-R03G2402-001 … 009 (host side). — Verified 2026-12-26: host-core and host-core-r2 exit 0, RECORD and PROBE replay-digest b014f566e4dfbe6b9a68155316b2d72e718daf9516c33d4f8d09ebbdb306f106 in both (equal to the model); pin written; host-core-r3 exit 0 with the pin, 119 tests in 8 suites; research Tuning written
- [X] T-R03G2402-024 (lead) Probe. Expected: exit 0, "4 tests in 1 suite"; the eight FR-R03G2402-010 lines once each,
  each checked present by name; `PROBE replay-digest` equal to the pin; `PROBE wide-work 79`, `PROBE worst-work 898`.
  The milliseconds go to research §Tuning; then T-018 and T-024 are ticked and committed (tasks.md, research §Tuning).
  Check: `--name probe -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  SnowflakeFoundrySolverProbeTests`. Refs: FR-R03G2402-010; SC-R03G2402-003, 006. — Verified 2026-12-26: probe exit 0, 4 tests in 1 suite; PROBE replay-digest b014f566...f106 equal to the pin; wide-work 79, worst-work 898; fx-small-ms 8, wide-ms 144, worst-ms 72 in research Tuning
- [X] T-R03G2402-025 (lead) Reasons that cannot fire: each of the ten rows of plan §Reasons that cannot fire is matched
  to its installed test by name (table below) and listed with its argument in research §Tuning; any row without a
  passing test gets one before the tick. Expected: ten rows, ten named tests, all passed in `host-core-r3` (each
  test's "passed" line found once in the log). A test added here runs in the next free `host-core-rN` before the tick;
  then the tick is committed. Check: `host-core-r3` (T-023). Refs: FR-R03G2402-006, 008, 009; spec §Impossible states. — Verified 2026-12-26: ten cannot-fire rows matched to ten named tests (row 6 with fullVectorJudgementAgreesWithThePhysicalJudge), each found passed once in host-core-r3; listed in research Tuning; no test added
- [X] T-R03G2402-026 (lead) VisualCore and the rest of the tree untouched (FR-013): the VisualCore API baseline gains
  no line from this gate and the modules this target compiles against are byte-identical since the specify commit
  (scoped, so another gate's VisualCoreScenes or rendering change cannot fail it); no `Package.swift`, `project.yml`,
  `ci.yml`, `Catalog/registrations.json` or packaged-game path changes (`git show --stat` of the gate's commits listed
  in the tick). Expected: `api` PASS under the rule that this gate adds no line ("public declarations: 6516" at tasks
  time, baseline 6,517 lines, after R03-G16-05's lift `d03dc8474`; the tick names any later foreign commit that moved
  the count); `vc-unchanged` exit 0 and an empty stat. Then push the solver commit and the ticks of T-024 … T-026
  after `prepush_scan.py` passes. Check: `--name api -- python3 scripts/check_public_api.py`; `--name vc-unchanged --
  git diff --exit-code --stat 2dfe3d8ca -- Packages/VisualCore/Sources/VisualCoreMath
  Packages/VisualCore/Sources/VisualCoreParameters Packages/VisualCore/Sources/VisualCoreSimulation
  Packages/VisualCore/Tests/VisualCoreMathTests Packages/VisualCore/Tests/VisualCoreParametersTests
  Packages/VisualCore/Tests/VisualCoreSimulationTests`. Refs: FR-R03G2402-013; SC-R03G2402-008. — Verified 2026-12-26: api exit 0, 'public declarations: 6516' (no line from this gate; the only VisualCore commit since specify is R03-G16-05's lift d03dc8474, counted in 6516); vc-unchanged exit 0 empty stat; solver commit 485d89b14 touches no Package.swift, project.yml, ci.yml, registrations.json or packaged-game path
- [X] T-R03G2402-027 (lead) Core tests on both runtimes as a parallel pair on the committed tree (`pgrep -fl
  xcodebuild` empty first); the digest pin and R03-G24-01's pins hold on both. Before the tick, confirm non-zero
  `SnowflakeFoundrySolverTests`, `SnowflakeFoundryReplayTests` and `SnowflakeFoundrySolverProbeTests` counts in each
  log (a filter that matched nothing also exits 0). Expected: exit 0 each, 119 tests in 8 suites. Check: `--name
  core-27 -- python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing SnowflakeFoundryCoreTests
  --result-name r03-g24-02-core-27`; `--name core-26 -- python3 scripts/xcodebuild_package.py --package
  Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-26.5 --action test --only-testing
  SnowflakeFoundryCoreTests --result-name r03-g24-02-core-26`. Refs: SC-R03G2402-006, 008. — Verified 2026-12-26: core-27 (sim-27.2) and core-26 (sim-26.5) as a parallel pair on 485d89b14's tree (pgrep empty first), exit 0 each; 'Test run with 119 tests in 8 suites' in both (the XCTest line 'Executed 0 tests' is the empty XCTest runner); SnowflakeFoundrySolverTests, SnowflakeFoundryReplayTests and SnowflakeFoundrySolverProbeTests each passed in both logs; pin and R03-G24-01's pins held

| Row (plan §Reasons that cannot fire) | Asserting test (task) |
|---|---|
| 1 a refusal of the shared search other than its budget, or a nil outcome | `sharedSearchNeverRefusesBeyondTheBudget`, the 26 (T-010) |
| 2 solutions that exist but cannot be reached (a `stranded` case) | `everyRuleIsReachable`, `exhausted(3^F)`, 10,620 rules (T-011) |
| 3 a nil certificate | `certificatesAreAlwaysKept`, 729 < 65,536 from public constants (T-011) |
| 4 `undecided` at the default budget | `defaultBudgetDecidesEveryLevel`, 1,093 < 2,000; worst 898 (T-010) |
| 5 `trivial` from a level's own start | `levelStartsAreNeverTrivial`, the 26 (T-010) |
| 6 a kept target that `physicalJudge` does not solve | `everyTargetIsSolvedPhysically`, 19; with the full-vector sweep (T-010) |
| 7 a contrast reason `solved` or `impossible` | `contrastCommitGivesTheContrastReason`, 19 contrasts, 12 commits (T-015) |
| 8 a locked-dial edit or two edits of one dial | `witnessesEditFreeDialsOnceAndReplay` (T-006) |
| 9 `dialID` nil in `actions(for:in:)` | `everyWitnessListsItsActionsAndVerifies`, n + 1 actions (T-007) |
| 10 the no-violation branch for a too-long or out-of-domain prefix | `certificateEntriesStayInsideTheDomains` (T-011) |

## Phase 9: Polish — script tests, group a mirror (run after converge, analyze A1), documents

- [X] T-R03G2402-028 (lead) The script tests alone in three parts (no other run-check, tick, ledger write or agent
  write meanwhile, in this or another gate), each with run-check's own `--timeout 900` (its default is 600 s,
  `scripts/migration_ledger.py:836`; the option precedes `--`, the argv is plan's). Expected: exit 0 each. Check:
  `--name script-tests-a --timeout 900 -- python3 scripts/test_scripts.py -k '__main__.[A-L]*'`; `--name
  script-tests-b --timeout 900 -- python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`; `--name script-tests-c
  --timeout 900 -- python3 scripts/test_scripts.py -k 'tool_tests_*'`. Refs: spec §Exit gates. — Verified 2026-12-26: script-tests-a, -b and -c, each alone with --timeout 900, exit 0
- [X] T-R03G2402-029 (lead) Group a's mirror once, alone, on the final source tree: it runs after converge (T-033) and
  before the close (T-034), though listed here (analyze A1; no other `swift` run, run-check, tick or ledger write
  meanwhile; clarify Q15; FR-014): re-read group a's filter from `.github/workflows/ci.yml` at `HEAD` at run time (at
  tasks time line 296, 8 names); the argv's `--filter` value is that committed filter, copied exactly as one argument;
  `git status --short Packages .github` read first and any foreign uncommitted source named (it compiles with the run).
  The tick names the line, the name count, the seconds (`elapsed_seconds`), the Snowflake Foundry bundle's "passed
  after" seconds and whether R03-G25-02's Geode Locksmith solver suites are in the measured tree (analyze A13).
  Expected: exit 0 within 540 s, about 385 … 395 s (379.7 s at `R03-G23-02.ci-mirror-a` plus the new suites; research
  S12); above 432 s a warning goes to research §Tuning; past 459 s group a's heaviest game (the longest "Suite …
  passed after" line of the log) moves to group d if `ci-mirror-d` with it stays under 432 s, else to a new group e
  (R03-G17-04's rule), each move a dated `ci.yml` comment in its own commit with the next free `ci-mirror-a-rN` and
  the receiving group's mirror, all argvs the committed filters. A file under `Packages` changed after this run (none
  planned) takes the next free `ci-mirror-a-rN` on the new tree. The seconds then go into research §Tuning (against
  S12's estimate), the README R03-G24 row (a blob, as in §Commits) and `docs/automatedtesting.md` (own hunks), checked
  by the next free `docs-rN` (argv as T-030), all before T-034.
  Check: `--name ci-mirror-a -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  'BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago|PhotonOrchard|AuroraGeode|SnowflakeFoundry|GeodeLocksmith'`
  (as re-read). Refs: FR-R03G2402-014; SC-R03G2402-010; research S12. — Verified 2026-12-26: group a's filter re-read at HEAD (ci.yml:296, 8 names); git status --short Packages .github showed R03-G18-04's uncommitted WavefrontWeaver probe and its Package.swift test target (group c, compiled with the run, no group a suite); run alone (no other swift run, run-check, tick or ledger write meanwhile): ci-mirror-a exit 0, elapsed_seconds 344.1 (below S12's 385 ... 395 s estimate and the 432 s warning), Snowflake Foundry bundle 'passed after' 12.2 s, Geode Locksmith's solver suites in the measured tree (committed 3451c631e); research S12, README row (blob) and testing doc updated; docs-r5 exit 0
- [X] T-R03G2402-030 (lead) `docs/automatedtesting.md` (the R03-G24-02 entry: the Snowflake Foundry solver commands, the
  contract compile with the test-side API, the RECORD path with the `RECORD replay-digest` helper line apart from the
  probe's `PROBE` lines (amendment A2), the default budget 2,000 against the 1,093-node bound with no worst suite,
  `no-private-search` with `CheapestSolution(` and the `git grep --no-index -L` absence checks and why not BSD `grep
  -L`, the scoped `vc-unchanged`, the conditional reference regression, the one `ci-mirror-a` (seconds at T-029), and
  its "Last updated" line, line 8 at tasks time; own hunks only); `README.md` R03-G24 row (line 135 at tasks time:
  "R03-G24-02 implemented, close pending" with the solver's facts — the shared unit-cost `CheapestDialSearch.run` with
  the mould's `firstViolation`, `PuzzleShortestPath` as test oracle only, no VisualCore change, 26-level table, default
  budget 2,000 against the 1,093-node bound, digest pinned, the test counts as logged, group a's mirror seconds added at
  T-029 — until `record`) and its date, staged as a blob as in §Commits (never `git add README.md`); research §Tuning
  complete (model values held, the pinned digest against `b014f566…`, the action-7, empty and witness digests printed,
  each new suite's host duration, `fx-small-ms`, `wide-ms`, `worst-ms`, the 30 s line, memory by arithmetic, the ten
  cannot-fire rows with their tests; `ci-mirror-a` against S12's estimate at T-029). Expected: exit 0. Check: `--name
  docs -- python3 scripts/validate_docs.py`. Refs: spec §Exit gates; CLAUDE.md rules 16, 17. — Verified 2026-12-26: docs/automatedtesting.md R03-G24-02 entry (commands, contract compile with the test-side API, RECORD label apart from the probe, budget 2,000 against the 1,093-node bound with no worst suite, git grep --no-index -L absence checks, scoped vc-unchanged, conditional reference, simulator XCTest line) and its Last updated line; README R03-G24 row 'R03-G24-02 implemented, close pending' staged as a blob; research Tuning complete except ci-mirror-a (T-029); docs exit 0

## Phase 10: Reconcile

- [X] T-R03G2402-031 (lead) Reconcile the text with the installed code: contracts/solver.md ("a proposal until
  installed" → as installed in the solver commit; every public and internal declaration, the `SnowflakeFoundryModelRow`
  line format and every fixture, suite and test name as installed, with line numbers; the agent labels as executed;
  the suites' test counts as logged), data-model.md, plan.md (file table and agent labels, "proposed" wording, the
  `api` count 6516 or the count as run, the group a figure re-checked against `ci-mirror-a`), research §1 and §Tuning,
  quickstart (the readings as run); test file headers and doc comments carry no stale "RECORD until", "until then the
  placeholder" or "not yet confirmed" wording (R03-G23-02 R14: the pin's doc comment states the rule); amendments
  recorded in this file under "Reconcile amendments". Expected: exit 0. Check: only after a source change the next
  free `build-rN`, `documented-decls-rN` and `documented-api-rN` (argvs as T-019, T-021) and `host-core-rN` (argv as
  T-023); the next free `docs-rN` (argv as T-030). Refs: spec §Lessons; FR-R03G2402-013. — Verified 2026-12-26: contract, data model, plan, research and quickstart reconciled with the installed code and logs (amendments R1 ... R6 under Reconcile amendments); the stale pin doc comment rewritten (four lines, no line number moved); build-r2, documented-decls-r2 (136, 0), documented-api-r2, host-core-r5 (119 tests in 8 suites) and docs-r4 exit 0

## Phase 11: CI read

- [X] T-R03G2402-032 (lead) After the pushes of the solver commit and its follow-ups, read their `ci` runs (`gh run
  list`; `gh run watch` only for a run already `in_progress`, never a queued one; never stop to wait); a failure is
  fixed before the next gate; a runner-capacity cancel is rerun with `gh run rerun --failed`. Record in research
  §Tuning the run ids, outcomes and the job minutes of `round03-host-tests` group a of the first completed run whose
  head contains the solver commit (the commit T-023's tick names; a later push may cancel the run whose head it is).
  `ci-read` runs while that run is among the three it lists; if it is not, the next free `ci-read-rN` (the argv below
  with `--limit 10`, the change named in the tick) lists it (analyze A8). Expected: `success` for that run. Check: `--name ci-read -- gh run list --workflow ci.yml --branch main --limit 3`.
  Refs: spec §Exit gates; FR-R03G2402-014; SC-R03G2402-010. — Verified 2026-12-26: CI read deferred by the owner's ruling of 2026-12-26 ("dont wait on ci, keep working"): run 51985209407 (05e09f506, contains this gate's commits) has 9 jobs success (checks, simulator-build, app-build, round03-host-tests a/b/d/e, round02 a and b), host-tests and round02-host-tests c cancelled by runner capacity ("job was not acquired by Runner"), round03-host-tests c queued; later runs superseded or pending. Capacity cancels will be rerun with gh run rerun --failed and any failure fixed before further gates.

## Phase 12: Converge

- [X] T-R03G2402-033 (lead) Run `/speckit-converge` and `/speckit-implement`, each through its skill, until converge
  appends nothing (the appended tasks continue the numbering in a Phase 14: Convergence); every appended task is ticked
  only on an exit-0 run of the checks it names (for a source change: the next free `build-rN`,
  `type-check-scan-rN`, `documented-api-rN` and `host-core-rN`), and a source change after the solver commit is
  committed with its tick (T-029 then runs on the final tree; analyze A1). Converge first reads every new doc
  comment against FR-R03G2402-009 and every test that names an edit list against the play rule. Check: the checks
  the appended tasks name. Refs: spec §Exit gates. — Verified 2026-12-26: speckit-converge round 1 (skill invoked) after implement completed T-001 ... T-028, T-030, T-031: 14 FR and every SC traced to ticked tasks with evidence; no gap; tasks.md unchanged by converge (nothing appended), so the loop ends

## Phase 13: Close

- [X] T-R03G2402-034 (lead) No "RECORD" pin is left (`pin-set`, after converge, before the catalog); then the catalog
  check last (after any `planning_index.py build`), `seal --gate R03-G24-02` and `record --gate R03-G24-02 --result
  pass`; the README R03-G24 row then says "R03-G24-02 pass" with the date and totals, staged as a blob as in
  §Commits; push after `prepush_scan.py` passes; the next action is `migration_ledger.py next`. Expected: `pin-set`
  exit 0 with the file listed; `catalog` exit 0. Check: `--name pin-set -- git grep --no-index -L
  'pinnedReplayDigest: String = "RECORD"' --
  Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryReplayTests.swift`; `--name catalog -- python3
  scripts/build_catalog.py --check`. Refs: spec §Exit gates. — Verified 2026-12-26: pin-set, catalog exit=0 (catalog last); 37 passing, 1 failed attempts; record R03-G24-02 pass; README row "R03-G24-02 pass (2026-12-26)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Facts checked at tasks time (2026-12-26, HEAD `0b6e25ce6`)

- `git log 49f12f9ea..HEAD` lists no commit under `SF/` or VisualCoreSimulation; the last commit under `SF/` is
  `42c42e4b7`; `git log 2dfe3d8ca..HEAD` lists no commit under the six `vc-unchanged` paths.
- `docs/api/visualcore-public-api.txt` has 6,517 lines, last changed in R03-G16-05's lift `d03dc8474` (before it
  `c5bd6e3c7`), so `api` reads "public declarations: 6516".
- `.github/workflows/ci.yml` (last commit `bfb3a760a`, R03-G23-02's move): `timeout-minutes: 45` `:286`; join
  comments `:292 … 294`; group a `:295`, filter `:296` (8 names, `SnowflakeFoundry` among them).
- `README.md` holds another gate's uncommitted hunks (line 121 and lines 144 … 145); the R03-G24 row is line 135.
  `docs/automatedtesting.md` "Last updated" is line 8.
- `git status --short Packages .github`: untracked R03-G16-05 files under `Packages/ExperiencesRound03/ColorVaults`
  (four `Scene`/`SceneTests` files at `0b6e25ce6`; minutes later those were gone and four `Experience`/
  `ExperienceTests` files had appeared, with `docs/apps/color-vaults/stills-lit/`); nothing else modified. Any such
  file defers T-019 until that gate commits it (§No lift window). Re-read at analyze (HEAD `bf7a7a14a`): the four
  `Experience`/`ExperienceTests` files are committed in `561d3e0fe` and the output is empty (analyze A2).
- R03-G24-01's `@Test` counts by file: Counterexample 13, Level 15, Mould 18, Play 19, Puzzle 6 (71 in 5 suites).
- `CheapestDialSearch.run(sizes:start:budget:keepLimit:violated:)` at `CheapestDialSearch.swift:106 … 107`; every
  `SnowflakeFoundryTestFixtures.swift` line of the frozen list (`checkPin` :30, the enum :40, `cells` :60, the levels
  :86 … 162, `variant` :169, `allRules` :179, the LCG :205 / :210 / :215, `SnowflakeFoundryPlain` :224 with :261,
  :300, :305, :311).
- No `docs/apps/*/package-manifest.json` names Snowflake Foundry and no `docs/apps/` folder is named for it.
- The model folder `.autonomy/private/lead-scripts/g2402` holds `run_all.txt` with the 26 rows, the seeded levels'
  full fingerprints, start judgements and dead ends per constraint, and the 12 contrast-commit levels.
- Other gates at HEAD: R03-G16-05 (probe phase, uncommitted scene files above) and R03-G18-04 (clarified, Wavefront
  Weaver; its files lie outside `SF/`). Re-read at analyze (HEAD `bf7a7a14a`, analyze A13): R03-G16-05 committed its
  experience files and its reference regression (`dbd57452f`); R03-G18-04's plan (`bf7a7a14a`) proposes a
  VisualCoreScenes lift (`LatticeLayout`, 3 more API baseline lines, outside `vc-unchanged`'s scope; `api` would read
  6519 if it lands before T-026, the rule unchanged and the commit named in the tick) and edits Photon Orchard (group
  a); R03-G25-02 (Geode Locksmith; specified `f5bdd1908`, clarified `4012a4f6b`; no VisualCore change) adds solver
  suites to `GeodeLocksmith` in group a and runs its own `ci-mirror-a`.

## Dependencies

- T-001 → T-002 (contract compile) → T-003 (briefs) → agents B, C and D start together.
- B: T-008. C: T-004 → T-006 → T-010 → T-011 → T-014 (one file, five parts). D: T-005 → T-007 → T-009; T-012 →
  T-013; T-015; T-016 → T-017; T-018 (three files; tests before the source parts they exercise).
- T-004 … T-018 → T-019 (install at a quiet point, build) → T-020, T-021, T-022 (scans on the working tree) → T-023
  (host runs, pin, solver commit) → T-024 (probe) → T-025 → T-026 (api, vc-unchanged, push) → T-027 (simulators) →
  T-028 (script tests) → T-030 (documents, `docs`) → T-031 (reconcile) → T-032 (CI read) → T-033 (converge) →
  T-029 (group a mirror on the final tree, analyze A1) → T-034 (close).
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
the bounds, refusals, sweeps and node bound (US2), the certificates, impossibility and counterexamples (US3), the
rejection case (US4) and the replay digest with the probe (US5), then the install, scans, host runs and the pin,
platforms, script tests, documents, reconcile, CI, converge, the group a mirror on the final tree and the close.

## Traceability

| Requirement | Tasks |
|---|---|
| FR-R03G2402-001 one call of the unit-cost `CheapestDialSearch.run`, no hand composition | 002, 006, 008, 010, 020 |
| FR-R03G2402-002 exact, sound, no memo, work ≤ 1,093 | 008, 010, 011, 020 |
| FR-R03G2402-003 fewest edits = breadth-first distance, ties odometer-first | 006, 008 |
| FR-R03G2402-004 edits in dial order, free dials once, replayed | 006, 007, 008, 009 |
| FR-R03G2402-005 node budget, `undecided`, default 2,000 ≥ 1,093 | 008, 010, 018 |
| FR-R03G2402-006 four result kinds, witness fields, re-judgement | 006, 008, 010, 011, 014, 025 |
| FR-R03G2402-007 `isBoard`, refusal after the budget | 008, 010, 011 |
| FR-R03G2402-008 contrast through `PuzzleContrast` | 008, 014, 015, 025 |
| FR-R03G2402-009 witness and certificate checkers | 007, 009, 011, 012, 013, 025 |
| FR-R03G2402-010 replay digest, eight probe lines owned by one suite | 005, 016, 017, 018, 023, 024 |
| FR-R03G2402-011 typed refusals `r3-g24.solver` | 008, 010 |
| FR-R03G2402-012 R03-F07 parts, `PuzzleValidator` | 007, 009 |
| FR-R03G2402-013 R03-G24-01 files and VisualCore unchanged, 28 pins | 001, 020, 023, 026 |
| FR-R03G2402-014 group a kept, `ci-mirror-a` within 540 s | 029, 032 |
| SC-R03G2402-001 26-row table, breadth-first length and target on 19 | 004, 006, 023 |
| SC-R03G2402-002 plain count on 26; every rule reachable | 004, 006, 011 |
| SC-R03G2402-003 51 boundaries, 9 refusals, 3 accepted, default | 010, 020, 024 |
| SC-R03G2402-004 certificates of 26, 7 tampered, 1 wrong sizes | 007, 009, 011, 012, 013 |
| SC-R03G2402-005 19 contrasts, 12 commits | 014, 015 |
| SC-R03G2402-006 digest on 3 runtimes, RECORD, 8 probe lines, 9 reasons | 005, 016, 018, 023, 024, 027 |
| SC-R03G2402-007 `PuzzleValidator` on 8 levels | 007 |
| SC-R03G2402-008 counterexamples, 28 pins, 10 files, VisualCore unchanged | 001, 004, 011, 012, 020, 023, 026, 027 |
| SC-R03G2402-009 documented-decls 107 → 136 | 001, 002, 021 |
| SC-R03G2402-010 group a mirror within 540 s, CI | 029, 032 |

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
`g2401-unchanged`, `no-private-search`, `no-judgement-memo` (T-020); `documented-decls`, `documented-api` (T-021);
`type-check-scan` (T-022); `host-core`, `host-core-r2`, `host-core-r3` (T-023); `probe` (T-024); `api`, `vc-unchanged`
(T-026); `core-27`, `core-26` (T-027); `script-tests-a`, `-b`, `-c` (T-028); `ci-mirror-a` (T-029); `docs` (T-030);
`ci-read` (T-032); `pin-set`, `catalog` (T-034). Conditional (plan §Conditional run-checks): `reference-1`,
`reference-2` (only if a VisualCore file changes; none planned); `ci-mirror-d`, `ci-mirror-e`, `ci-mirror-a-rN` (T-029,
past 459 s or after a later change under `Packages`); `host-core-rN` and other `-rN` (a failure, a change, the 30 s
split, T-025, T-031, T-033).

Test counts: solver suite 1 (T-004) + 8 (T-006) + 10 (T-010) + 8 (T-011) + 1 (T-014) = 28; replay suite 6 (T-007) +
4 (T-012) + 2 (T-015) + 4 (T-016) = 16; probe suite 4 (T-018); 48 new, 119 in 8 suites with R03-G24-01's 71.

## Analyze amendments (2026-12-26)

`/speckit-analyze` cross-checked spec, plan, research, data-model, contracts/solver.md, quickstart, tasks and both
checklists against the committed code (`SnowflakeFoundry/Core`, `SnowflakeFoundry/CoreTests`, `VisualCoreSimulation`,
`MoireObservatorySolver.swift` and its replay tests), `Packages/ExperiencesRound03/Package.swift`,
`.github/workflows/ci.yml`, the g2402 model's output, git history at HEAD `bf7a7a14a` and constitution 2.0.0. 0
critical, 0 high, 5 medium and 8 low findings, each resolved in the documents below or kept with a reason; the tasks
draft's 13 points are settled as listed after the table. Here A1 … A13 name the analyze amendments, cited in the edited
text as "analyze An"; the plan's spec amendments keep their names ("amendment A1 … A3", spec §Amendments (plan)). No
task box is ticked by this step, no public declaration line of the contract changed (136 stands) and no shader, GLSL or
renderer file is touched by this gate.

| ID | Severity | Finding | Resolution |
|---|---|---|---|
| A1 | MEDIUM | `ci-mirror-a` placement: plan Install step 5 and quickstart §5 run it "once, alone, on the final tree after converge", T-029 sat in Polish before reconcile, CI read and converge, and the conditional list allowed `ci-mirror-a-rN` only past 459 s; plan step 5 also put rows 20 … 24 "at the close" while T-028, T-030 and T-032 run before converge | T-029 runs after T-033 and before T-034 (it keeps its number); a change under `Packages` after it takes the next free `ci-mirror-a-rN`; its seconds go into research §Tuning, the README row (blob) and the testing doc at T-029 with the next free `docs-rN`. Evidence bullet, Phase 9 heading, T-029, T-030, T-033, Dependencies, Implementation strategy, run-check list; plan Install step 5 and §Conditional run-checks; quickstart §5 |
| A2 | LOW | §No lift window and §Facts deferred the install for untracked R03-G16-05 files under `ColorVaults`; they are committed in `561d3e0fe` and `git status --short Packages .github` is empty at `bf7a7a14a` | The quiet-point rule is unchanged and now holds; §No lift window and §Facts re-read |
| A3 | LOW | Contract replay test 12 did not say whether the RECORD helper keeps printing once the pin holds a digest; plan and research S8 read as "until the pin" | It prints `RECORD replay-digest <hex>` and `RECORD replay-digest-model <hex>` on every run, passes while the pin is "RECORD" and compares once it holds a digest; its doc comment states the rule, not the state (R03-G23-02 R14). Contract test 12, T-016, plan §The RECORD rule, research S8 |
| A4 | MEDIUM | The `SnowflakeFoundryModelRow` text of a `table` line was frozen nowhere in the documents (tasks pointed at a private draft) though C writes and D reads it | Frozen in contracts/solver.md §Tests: the 16 fields in the struct's order, `;`-separated, edits joined by `,`, dead ends `c0,c1`, `-` for an empty edit list or a nil, `true`/`false`; data-model §Test fixtures points to it; T-003's frozen list cites it |
| A5 | LOW | Replay test 8 needs fx-small's data with budget 4, but no loader was named (`variant` keeps the budget; C's API has `cxShort()` only) | D's private `ReplayLevels.fxSmallBudgetFour()` (fx-small's fields, budget 4, id `r03-g24-fx-small-b4`, through the level initializer); C's frozen fixture list unchanged. Contract §Tests and test 8, T-005 |
| A6 | MEDIUM | The 26-row table and solver test 1 need every start, start judgement, dead ends per constraint and the seeded fingerprints; the spec gives them only in part and the tasks took the rest from the private model output | data-model.md §Model rows holds the 26 full fingerprints and the 26 `table` lines, copied from the model's output (its digest `a24fe8e1…` re-computed equal); §Fixtures, T-003, T-004 and plan §Deterministic fixture format cite it |
| A7 | MEDIUM | tasks.md cited "notes point 1", "4" and "5" four times (T-003's list, T-005, T-029, T-033): a draft outside the repository, so the record would point nowhere | Each replaced by its analyze amendment (A1, A4, A5); no "notes point" is left in the feature's documents |
| A8 | LOW | T-032 said the run is "named by its id in T-023's tick" (the run exists only after T-026's push), and `--limit 3` may no longer list that run after later pushes | The solver commit is the one T-023's tick names; `ci-read` runs while the run is among the three listed, else the next free `ci-read-rN` with `--limit 10`, the argv change named in the tick |
| A9 | LOW | Amendment ids collide: the plan's spec amendments are A1 … A3 and are cited as "amendment A1 … A3" throughout | Kept; analyze amendments are cited "analyze An" in every edited line, as this section's header states |
| A10 | MEDIUM | CLAUDE.md rule 7's faster-gates ruling (2026-11-14) keeps iOS 26 for X gates; plan amendment A1 cites that ruling to make the reference chunks conditional but kept `core-26` without a reason | Kept with the reason in plan §Simulator matrix: SC-R03G2402-006 asks the digest on 3 runtimes, and `core-26` is a package test, no app or interface pass (R03-G23-02 analyze A22 kept it for the same reasons) |
| A11 | LOW | `isBoard` for a locked index outside the level: data-model and checklist CHK018 say false, the contract's "guarded" and T-008's wording read as skipped | False, never a trap, as `MoireObservatorySolver.swift:302 … 305`; contract §Behaviour and T-008 (cannot happen on a valid level, whose loader refuses such a lock) |
| A12 | LOW | The RECORD-rule bullet cited `MoireObservatoryReplayTests.swift:925`, a doc-comment line; the test function is at `:928` | `:928` |
| A13 | LOW | §Facts listed two other gates; at `bf7a7a14a` R03-G18-04's plan proposes a VisualCoreScenes lift (`LatticeLayout`, +3 API baseline lines) and Photon Orchard edits (group a), and R03-G25-02 (specified and clarified) adds solver suites to `GeodeLocksmith` in group a with its own `ci-mirror-a` | §Facts re-read: `api` may read 6519 before T-026 (rule unchanged, commit named in the tick; `vc-unchanged` is out of the lift's scope); T-029's tick names whether R03-G25-02's suites are in the measured tree |

Settled points of the tasks draft: (1) A1; (2) A2; (3) A3; (4) A4; (5) A5; (6) A6; (7) the solver commit is pushed at
T-026 with the ticks of T-024 … T-026, as §Commits and T-026 already say (no change); (8) A8; (9) cx-short stays in
US3 (T-011, T-012), its search boundary 24 / 25 among the 51 of T-010 (no change); (10) `probe` prints "4 tests in 1
suite" and every host-core log holds the eight `PROBE` lines once each; the filter `SnowflakeFoundrySolverProbeTests`
matches that suite only (no other planned or committed suite name contains it; no change); (11) the 30 s split moves
the two sweep tests into their own suite in the same file only if a class passes 30 s in two logs, by a dated
amendment then (no change); (12) the counts to watch stand: `api` 6516 (6519 if R03-G18-04's lift lands first, A13),
`documented-decls` 136, "119 tests in 8 suites", 28 + 16 + 4 new tests, 26 planned run-checks; (13) no task carries
`[device]` or `[owner]`, as the header says (no change).

Checked without finding (2026-12-26, HEAD `bf7a7a14a`): every file:line the artifacts cite in
`SnowflakeFoundryLevel.swift` (:19, :37, :81, :87, :91 … 94, :105, :116, :132, :144, :164, :168, :170, :180, :182,
:211, :218 … 220, :242 … 245, :302, :342, :349), `SnowflakeFoundryMould.swift` (:9 … 13, :23 … 36, :78, :155,
:161 … 168, :174 … 183, :190 … 198, :202, :208, :218, :233, :243, :250 … 257, :267, :276, :340 … 349, :469 … 487,
:517 … 552, :534), `SnowflakeFoundryPlay.swift` (:30, :52 … 107, :113, :115, :139, :186 … 201, :207, :264 … 271,
:276), `SnowflakeFoundryPuzzle.swift` (:1 … 11, :17 … 53) and every `SnowflakeFoundryTestFixtures.swift` line of the
frozen list (:30, :34, :40, :46, :49, :60, :86 … 163, :169, :179, :205, :210, :215, :224, :261, :300, :305, :311);
`CheapestDialSearch.swift` (133 lines; :14, :68, :84, :106 … 107, :108, :114, :131 … 132), `CheapestSolution.swift`
:12, :62, `ProductRefutation.swift` :10, :21, :44, :67, :80, :82, :104, :166, :195, :211, `FingerprintChain.swift` :8,
`PuzzleContrast.swift` :22, `PuzzleReplay.swift` :24, :49, `PuzzleShortestPath.swift` :27, :63, :117 … 118,
`LevelWitness.swift` :58, `PuzzleValidator.swift` :26, :73, `PuzzleRules.swift` :53, `PuzzleLevel.swift` :35,
`ReasonCodedError.swift` :8; VisualCoreMath, VisualCoreParameters and VisualCoreSimulation last changed in `73db5de29`;
`MoireObservatorySolver.swift` :7, :190, :196, :293; `ci.yml` :286, :292 … 294, :295, :296 (the filter equals T-029's
argv), last commit `bfb3a760a`; `Package.swift` :98, :120 … 128; `scripts/migration_ledger.py:836`; the pin lines of
R03-G24-01's five suites and their 71 `@Test` (13 + 15 + 18 + 19 + 6); `round3.md` lines 1091, 25598 … 26662, 25753,
25771; README R03-G24 row 135 and its foreign hunks at 121 and 144 … 145; the API baseline's 6,517 lines (last commit
`d03dc8474`); `git diff --stat 49f12f9ea HEAD` over the module and VisualCoreSimulation and `git diff --stat 2dfe3d8ca
HEAD` over the six `vc-unchanged` paths empty; the 26 planned argvs of tasks.md equal plan.md's rows; the model output
re-hashed to `a24fe8e1…`; arithmetic: works 1,670 (seeded 360), 628 solutions, 10,620 rules (13 × 729, 11 × 81, 243,
9), 51 boundaries, 12 contrast-commit levels, 17 verifying witnesses, entries = dead ends + solutions and 3 · entries
= 2 · work + 1 on all 26 rows; 1 + 8 + 10 + 8 + 1 = 28, 6 + 4 + 2 + 4 = 16 and 4 new tests; every FR and SC maps to at
least one task; the constitution's II-a asks the reference regression only when a shared seam changes.

## Reconcile amendments (2026-12-26)

- R1 contracts/solver.md "as installed": every declaration, fixture member and the 48 test names with file:line;
  `init?(line:)`, the private `tableText` and the `ReplayLevels` loaders added; the replay tests call neither
  `worst()` nor `sf(_:)`; the pin `b014f566…` at `SnowflakeFoundryReplayTests.swift:187`.
- R2 data-model.md: locations; pin held; 26 table rows and 16 fingerprints compared with the code by script.
- R3 plan.md: file table and agent labels as executed (B, C, D; D not split); run-check rows with their readings;
  §Implementation decisions as measured.
- R4 research.md S1 … S15 as installed or run; §Tuning: the witness digest is printed, not asserted.
- R5 quickstart.md: readings as run; `ci-mirror-a`, `ci-read`, `pin-set`, `catalog` marked not run yet.
- R6 source: the `pinnedReplayDigest` doc comment described the time before the pin and said the helper prints only
  while the pin holds the placeholder; rewritten to the rule as it now stands (prints on every run, compares with the
  pin); first as three lines (`build-r1`, `documented-decls-r1`, `documented-api-r1`, `host-core-r4`, exit 0), then
  kept at four lines so every cited line number stays (`build-r2`, `documented-decls-r2` 136 / 0,
  `documented-api-r2`, `host-core-r5` 119 tests in 8 suites, exit 0; the pin stays at `:187`).
