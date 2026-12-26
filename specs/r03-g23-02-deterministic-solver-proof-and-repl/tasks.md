# Tasks: R03-G23-02 — Aurora Geode: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/solver.md](contracts/solver.md), [quickstart.md](quickstart.md),
[checklists/solver.md](checklists/solver.md), [checklists/requirements.md](checklists/requirements.md)

**Format**: `T-R03G2302-### [P?] [US?] (owner) Description` — `[P]` runs in parallel (different files, no open
dependency); `[USn]` names the user story of spec.md; the owner is the lead or agent B … D (§Ownership below).

**Device work waits for ImplementationLock-100.** This feature is pure CPU logic (spec §Canonical overrides:
device-only items none, owner-only items none). No task here installs, launches or tests anything on a physical
device; `python3 scripts/migration_ledger.py guard-device` stays closed until ImplementationLock-100 is recorded, and
any later device observation of this solver is tagged for after it (D1 → D2 → D3). **No task is a device item and no
task is an owner item** (no signing, credential, purchase, agreement or App Store Connect step).

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G23-02 --name <check> -- <argv>`, argument
  lists only (no `bash -c`, no `python3 -c`, no pipe; the `|` inside a `--filter` value is regular-expression
  alternation in one argument), relative paths only (never an absolute or scratchpad path in an argv) and a new name for
  every run (the next free `-rN` of its stem after a failure or a change; planned names never take a `-rN` suffix but
  the RECORD runs `host-core-r2` and `host-core-r3`). The 31 names and argvs are plan.md §Compile and test plan; the
  conditional names outside them (`ci-mirror-d`, `ci-mirror-e`, `ci-mirror-a-rN`, `host-core-rN`, any `-rN`; plan
  §Compile and test plan, A8) run only when their trigger fires and are named in the tick; each task writes its argvs
  out in full after "Check:". Every run stays under 540 s (`timeout 540` or `--max-seconds`); a
  run that nears it is split by whole test classes into `<check>-a` and `<check>-b`.
- **Ticks:** a task is ticked only on a run-check whose recorded `exit=` reads 0, read before the tick (never chained
  after a run-check unread); an agent's report is never evidence. The tick line cites the date, the check name and
  `exit=0`, and copies every count as the log prints it ("Test run with N tests in M suites", "public declarations:
  N; undocumented: M", a `PROBE` line, a "Suite … passed after N seconds" line); a count is never recounted or taken
  from an agent's report (R03-G21-02 Reconcile R2). A check that failed keeps its record and is named in the tick with
  the fix; the cited run is the first exit-0 run after the fix. No run-check, tick or ledger write while the script
  tests of this or another gate run.
- **Commits:** commit after each task with explicit paths (never `git commit -a`; `tick_task` is given the task's
  paths) and no trailers. Two code commits:
  - **The solver commit** (end of T-022, after the working-tree scans T-019 … T-021): the six Aurora Geode files with
    the pinned digest, research §1 and §Tuning so far and the ticks of T-002, T-003, T-005 … T-008, T-010 … T-016 and
    T-018 … T-022. T-009 and T-017 with T-023 (their evidence includes `probe`), then T-024 and T-025 are committed
    each with its tick (Analyze amendments A12).
  - **The move commit** (T-026): `.github/workflows/ci.yml` alone, so `ci-move` shows that file only; its tick is a
    separate commit that does not touch `ci.yml`.
  - Push in batches after `python3 scripts/prepush_scan.py` passes: the solver commit and the move commit go out
    together after T-027's mirrors (an untested grouping never reaches CI); later commits every gate step or about 30
    minutes.
  - **Shared files:** `README.md`, `docs/automatedtesting.md` and `.github/workflows/ci.yml` may hold other gates'
    committed changes or uncommitted hunks (at tasks time `README.md` is modified in the working tree by another gate:
    line 121 and the totals, lines 144 … 145; the R03-G23 row is line 134; R03-G17-04, tasked at `cd056e0d1`, with
    its lift committed in `c5bd6e3c7` and its scene in `c1b2ce99d`, still plans its own `ci.yml` move and `README.md`
    edits). Each is re-read at the
    task that touches it. `README.md` is staged only as a blob (T-032, T-035): the edit is applied to a scratchpad copy
    of `git show HEAD:README.md`, written with `git hash-object -w <copy>` and staged with `git update-index
    --cacheinfo 100644,<blob>,README.md`; `git diff --cached -- README.md` shows only this gate's hunks, the same edit
    is made in the working tree and its foreign hunks stay unstaged; never `git add README.md`. Any other shared file is
    staged by its own hunks only (`git diff -U0 -- <file>` cut to the own hunks, then `git apply --cached
    --unidiff-zero`). `.build/` and `.build-typecheck/` are git-ignored and never staged; other gates' untracked check
    records are never staged here.
- **No VisualCore change, so no lift window; the step is the install (T-018)** (spec clarify Q2; plan §Install and
  ordering). Every build of `Packages/ExperiencesRound03` compiles the whole round-three package and the VisualCore
  products it uses, so the six game files are copied in at one quiet point (T-018): only while `pgrep -fl
  'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing and no other gate's chain, script-test run or
  build is running. R03-G17-04 opened its install window at its T-006 (lift `MeshOutline.hueGlyph`, committed in
  `c5bd6e3c7`; API 6513) and committed its scene install (its T-009 … T-022) in `c1b2ce99d`; its probe phase 2 (its
  T-023), its `ci.yml` move (T-024, mirrors T-025) and its experience install (T-028) remain. The quiet point is a
  moment, not the close of that window (Analyze amendments A6): the `pgrep` prints nothing, no foreign chain,
  script-test run or build is running and no foreign uncommitted file lies under `Packages`; `git status --short
  Packages .github` and `git log --oneline -5` are read first, a foreign uncommitted file under `Packages` defers the
  install (named in the tick), and a failure in a foreign committed file is named, never edited here.
  Nothing is edited in the working tree while a run compiles it; agents draft in scratchpad copies (lesson "no source
  edits during a chain").
- **Ownership** (one writer per file; at most ten agents; agents never build, run `swift test`, commit or push). The
  agent letters follow R03-G22-02 as executed (A, a lift agent, is not used); plan §File ownership and
  contracts/solver.md use the same letters:
  - Lead: installs every agent file; `.github/workflows/ci.yml` (the group move, T-026; one writer of `ci.yml`),
    `README.md`, `docs/automatedtesting.md`, the spec documents, the contract compile (T-002), the digest pin (one line
    of D's replay test file, after installation), every run, pin, tick, commit and push. No `Package.swift`,
    VisualCore or R03-G23-01 file is edited.
  - Agent B (the solver): `Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeSolver.swift` (with the additive
    `AuroraGeodePuzzle.isBoard` extension); calls `ProductSearch.run`, `PuzzleShortestPath.search` and
    `PuzzleContrast.first` by their committed signatures, never a copy.
  - Agent C (solver tests, fixtures, worst suite): `.../CoreTests/AuroraGeodeSolverTests.swift` with the file-scope
    `struct AuroraGeodeModelRow`, the internal `enum AuroraGeodeSolverFixtures` and `@Suite struct
    AuroraGeodeSolverTests` (23 tests), and `.../CoreTests/AuroraGeodeSolverWorstTests.swift` (`@Suite struct
    AuroraGeodeSolverWorstTests`, 2 tests). The two files may go to C1 and C2 with the same frozen list.
  - Agent D (replay, replay tests, probe): `.../Core/AuroraGeodeReplay.swift`,
    `.../CoreTests/AuroraGeodeReplayTests.swift` (with `enum AuroraGeodeReplayScript`; 12 tests) and
    `.../CoreTests/AuroraGeodeSolverProbeTests.swift` (3 tests); uses C's `AuroraGeodeSolverFixtures` and R03-G23-01's
    `AuroraGeodeFixtures` and `AuroraGeodeReference`, never a second enumeration or fixture copy. D's files may go to
    D1 … D3 with the same frozen list.
  - An agent's ownership ends at installation; afterwards the lead edits the file.
- **Frozen name list** (T-003; R03-G18-03 T-021 lesson): before the agents start, the lead hands each the same list,
  each name with `static let` / `static func` / `init` / member, argument labels, `throws(…)`, optionality and return
  type, as compiled at T-002:
  - committed VisualCoreSimulation: `ProductSearch.run(domainSizes: [Int], budget: Int, keepLimit: Int, violated:
    ([Int]) -> Int?, onSolution: ([Int]) -> Void) throws(ProductSearchError) -> ProductSearchOutcome`
    (`ProductRefutation.swift:104`); `ProductSearchOutcome` `work`, `finished`, `solutionCount`, `refutation` (`:67`);
    `ProductSearchError` (`:44`; `.budget(Int)` among its cases); `ProductRefutation(domainSizes:entries:)` (`:21`),
    `RefutationEntry` (`:10`, dead end with prefix and constraint, or solution); `RefutationError` (`:166`:
    `.size(String)`, `.gap(entry:)`, `.overlap(entry:)`, `.incomplete`, `.notViolated(entry:)`, `.notSolved(entry:)`);
    `RefutationChecker.verify(_:violates:solves:) throws(RefutationError) -> Int` (`:211`);
    `PuzzleShortestPath.search<Rules: PuzzleRules>(_ rules: Rules, from start: Rules.State, budget: Int, isGoal:
    (Rules.State) -> Bool) throws(ShortestPathError) -> ShortestPathOutcome<Rules>` (`PuzzleShortestPath.swift:63`)
    with `found(moves:target:explored:)`, `exhausted(explored:)`, `unfinished(explored:)` (`:27`);
    `PuzzleContrast.first(_:from:reason:)` (`PuzzleContrast.swift:22`); `PuzzleReplay.digest(from:actions:apply:
    fingerprint:)` (`PuzzleReplay.swift:24`), `replayed(_:moves:from:)` (`:49`); `FingerprintChain()`, `append(_:)`,
    `digest`, `static func digest(_:)`; `PuzzleValidator.certify(_:rules:)` (`PuzzleValidator.swift:26`);
    `PuzzleLevel.init(rulesID:start:solution:uniqueness:budget:seed:)` (`PuzzleLevel.swift:35`);
    `FairnessBudget.init(minLength:maxLength:maxBranching:nodeBudget:)` (`PuzzleRules.swift:53`); `ReasonCodedError`
    (`ReasonCodedError.swift:8`);
  - every public and internal declaration of contracts/solver.md: `AuroraGeodeSolverError` (`budget(Int)`,
    `start(String)`, `reasonCode` "r3-g23.solver"), `AuroraGeodeContrast(move:reason:)`, `AuroraGeodeWitness` (public
    memberwise init with the eight labels `target:moves:solutionCount:searchWork:states:contrast:certificate:
    contradictsFlag:`, `moveCount`, `isUnique`, `work`), `AuroraGeodeSolverResult` (five cases with their labels),
    `AuroraGeodeSolver.solve(_:start:budget:) throws(AuroraGeodeSolverError) -> AuroraGeodeSolverResult`,
    `defaultBudget` 1,000,000, `maxBudget` (the solver's 100,000,000; `AuroraGeodeLevel.maxBudget` is the level's 40),
    `certificateLimit` 65,536, `searched(_:start:budget:) throws(AuroraGeodeSolverError) -> (result:, sizes:, search:
    ProductSearchOutcome?, walk: ShortestPathOutcome<AuroraGeodePuzzle>?, walkBudget: Int?)`, `contrast(_:target:) ->
    AuroraGeodeContrast?`, `AuroraGeodePuzzle.isBoard(_:) -> Bool`; `AuroraGeodeReplay.digest(_:actions:) -> String`,
    `actions(for:in:) -> [AuroraGeodeAction]`, `verify(_:witness:) -> Bool`, `verifyCertificate(_:_:)
    throws(RefutationError) -> Int`, `pipelineParts(_:) -> (solution:, shortest:, explored:)`, the internal
    `action(_:in:tick:) -> AuroraGeodeAction?`;
  - C's fixture API (contract §Tests): `AuroraGeodeModelRow` (ten fields `id`, `verdict`, `edits: Int?`,
    `solutions`, `searchWork`, `states`, `entries: Int?`, `target: String?`, `witness: [String]`, `contrast:
    String?`; `init?(line:)`); `AuroraGeodeSolverFixtures` (`typealias Level`, `E`): `boxed()`, `detour(budget: Int =
    3)`, `flag()`, `worst()` — each `throws(E) -> Level`; `seeded()` and `small()` — `throws(E) -> [Level]`; `static
    let rowLines: [String]`; `rows() -> [AuroraGeodeModelRow]`; `row(_ id: String) -> AuroraGeodeModelRow?`;
    `editText(_:_:) -> String`; `plainCount(_:) -> Int`; `solved(_:) throws -> AuroraGeodeWitness?`;
  - D's test API: `enum AuroraGeodeReplayScript` (`static func actions() -> [AuroraGeodeAction]`, `static let
    expected: [String]`), `AuroraGeodeReplayTests.pinnedReplayDigest: String` (exactly `static let pinnedReplayDigest:
    String = "RECORD"` until the pin), and the probe's clock helper `AuroraGeodeSolverProbeTests.milliseconds(_
    duration: Duration) -> Int64` (internal `static func`, whole milliseconds truncated; the worst suite calls it;
    Analyze amendments A3);
  - the committed call forms of `AuroraGeodeTestFixtures.swift` (contract §Committed test fixtures): `enum
    AuroraGeodeFixtures` :46, each `static func … throws(E) -> Level`: `fxSmall()` :56, `cxOpposite()` :63,
    `cxSpill()` :70, `cxCollide()` :77, `solo()` :87, `locked()` :95, `plain()` :102, `bevels()` :109, `wide()` :117,
    `tight()` :125, `all()` :131; `variant(_ level: Level, targets: [Int]? = nil, start: AuroraGeodeSetting? = nil)
    throws(E) -> Level` :138; `allSettings(_ level: Level, collisions: Bool = false) -> [AuroraGeodeSetting]` :158
    (`[]` above two free sources); `setting(_ line: String) -> AuroraGeodeSetting` :196; the free function
    `checkPin(_ label: String, _ actual: String, _ pinned: String, sourceLocation: SourceLocation =
    #_sourceLocation)` :36 (records an Issue on "RECORD", :40; never used for the new pin); `struct AuroraGeodeLCG`
    :212 (`init(seed: UInt64)` :217, `mutating func next(_ bound: Int) -> Int` :222; not used at run time); `enum
    AuroraGeodeReference` :230 with `judgeText(_:_:) -> String` :339 (physical), `judgeText(_:_:certified:) -> String`
    :360, `line(_:) -> String` :365, `successors(_:_:) -> [AuroraGeodeSetting]` :417, `reachable(_:) ->
    [AuroraGeodeSetting: Int]` :447 (from the stored start), `shortestCount(_:to:) -> Int` :465 (A20).
  T-018 compares every cross-agent reference with this list before the first build.
- **Fixtures (deterministic; no random source, clock or floating point in any test but the printed times of the probe
  and the worst suite):** R03-G23-01's ten fixed levels (read-only); the data-only `r03-g23-cx-boxed`,
  `r03-g23-cx-detour` (budget parameter, default 3), `r03-g23-cx-flag` (locked's data with `certifiedImpossible`) and
  `r03-g23-worst` with data and fingerprints as data-model.md §Test levels; the 12 seeded levels `r03-g23-sf-01 … 12`
  of spec §Model predictions as literals (the model drew them once with seed 2302; the tests hold the literals, no
  seed at run time; full fingerprints from the model's `report.py`, handed over in the briefs). Expected values are the
  g2302 model's (`.autonomy/private/lead-scripts/g2302`, `VC_REPO=<repo> python3 run_all.py` from a copy, prediction
  digest `f5a7c8a392427d77adc138f840c524682da192a3830e19d9d9de6680b7a1a29d`). A level the initializer refuses, or a
  value that differs, is traced to its cause in the model or the code and recorded in research §Tuning, never
  re-pinned to the Swift output.
- **RECORD rule** (plan rows 12 … 14 and 16, research S9, spec §Lessons): the replay digest is the only new pin. While
  `pinnedReplayDigest` is "RECORD" it is read through the non-failing helper `replayDigestIsPinned` (model:
  R03-G22-02's `MoireObservatoryReplayTests.replayDigestIsPinned`, `MoireObservatoryReplayTests.swift:928`) that prints
  `PROBE replay-digest <hex>` and passes, never through `checkPin`; the pair is the first two exit-0 host runs whose
  printed digests are equal; the lead then writes the value and the next run (`host-core-r3`, or the next free `-rN`)
  must pass with it. The lines are read with the exact pattern `^PROBE replay-digest [0-9a-f]{64}$` (the probe suite
  runs inside `AuroraGeodeCoreTests` too, so a host-core log holds two such lines, and `PROBE
  replay-digest-action7-a3` / `-empty` and the pin helper's `PROBE replay-digest-model` share the prefix; A21). The
  gate is never sealed with "RECORD" (`pin-set`, T-035).
- **Paths:** `AG` is `Packages/ExperiencesRound03/AuroraGeode`. Argvs always spell the full relative path.
- **Test time:** each test class under 30 s on the host (measured from the "Suite … passed after" lines, printed,
  never asserted; CI runners are about 3× slower). `r03-g23-worst` runs once per pass, only in
  `worstLevelIsUndecidedAtTheFallbackBudget` at budget 10,000 (the clarify fallback, settled at plan, amendment P1);
  its 425,745 row is arithmetic in `worstLevelBoundsFollowByArithmetic`; the probe runs no worst search; `r03-g23-wide`
  is searched at 10,000 only in `wideLevelIsUndecidedAtTenThousand` and the probe, at 1,000 in
  `sharedStepsNeverRefuseBeyondTheBudget`, and not at all in `levelStartsAreNeverTrivial` (A10). No soak, endurance or
  long replay run.
  Test runs go in their own call (`run_in_background` when long), never with a trailing `&`; no two `swift test` runs
  of one package overlap.
- **The 30 s line after the fallback** (research S17, checklist CHK042): the class nearest the line is the solver
  suite (its full-vector sweep, about 7 s unloaded, about 18.6 s under load). A class above 30 s in a host-core log is
  recorded in research §Tuning with its load; if it repeats in a second log, the sweep test is split by whole levels
  into two tests of the same file (a dated amendment here and in contracts/solver.md, a new `host-core-rN`), never
  weakened and never silently.
- **Rules for every file:** Swift 6 strict concurrency, `Sendable` values; `///` docs with range, cost and
  determinism on every public and internal declaration; a plain `catch` (never `catch let … as T`) around
  typed-throws calls; loops, not nested closure literals, for test tables; no e-mail- or UUID-shaped literal,
  absolute path or denylisted ProjectM name; the Core files never contain `head += 1`, `prefix.append(0)` or
  `BlockJudgementMemo`, not even in a comment; every test that names an edit list plays it (the play or
  `PuzzleReplay.replayed`) and asserts where it ends (R03-G22-02 converge C1); lines at most 120 characters; LF.

## Lessons carried (applied up front)

- **Compile the contract before the agents draft** (checklist CHK012; research §1): T-002, ahead of the briefs, now
  with the test-side fixture API (the plan compiled only the two Core files).
- **Cross-agent names before the build** (R03-G18-03 T-021): the frozen name list, compared at the install.
- **Exact argvs** (R03-G18-03 T-022; R03-G20-02 R5, R11, R12): every argv is plan.md's or written out in the task; the
  only run-time values are the two `ci.yml` filters, re-read from `HEAD` and copied exactly as one argument; absence
  checks use `git grep --no-index -L <pattern> -- <file>`, which lists the file and exits 0 exactly when the pattern is
  absent (BSD `/usr/bin/grep -L`, which run-check resolves, exits 1 when it lists the file).
- **Run-check argvs are argument lists only** (spec §Lessons): no `bash -c`, no `python3 -c`, no pipe, no
  redirection; no absolute or scratchpad path (memory "no absolute paths in evidence env"); the prepush scan is run
  after each commit that adds check records.
- **Check `exit=` before every tick** (memory "check exit before tick"): the record is read, never assumed.
- **The probe prints what it promises** (R03-G17-03 T-044): the eight FR-R03G2302-010 lines in the `probe` log, six
  from the probe suite and `worst-ms`, `worst-work` from the worst suite; each checked present (T-023).
- **Every reason that cannot fire has an owning test** (R03-G17-03 T-045): spec §Impossible states and plan §Reasons
  that cannot fire, eleven rows, each with its named test (table at T-024).
- **A test that names a play's edits must play them** (R03-G22-02 converge C1, its T-032): the counterexample,
  locked-board, trivial, witness and tampered-witness tests replay the edits they name (rules above; T-006, T-008,
  T-010, T-013).
- **Doc comments say what the code does** (R03-G21-02 converge T-033): `AuroraGeodeReplay.verify`'s comment names the
  step at which each false case fails (T-012), and converge reads every new doc comment against FR-R03G2302-009 first.
- **Counts as logs:** copied from the log, never recounted (R03-G21-02 Reconcile R2).
- **README rows** say "R03-G23-02 implemented, close pending" until `record` (T-032), then "R03-G23-02 pass" (T-035);
  staged only as a blob.
- **Test headers do not go stale** (R03-G20-02 R10): no test file comment says "RECORD until …" or "not yet
  confirmed"; the pin's doc states the rule, not the state.
- **CI:** loops, not nested literals; no `catch let … as`; no wall-clock assertion; pushes batched; never `gh run
  watch` on a queued run; never stop work to wait for CI; both group filters are re-read from `HEAD` at run time
  (R03-G17-04 moves `PhotonOrchard` from group c to group a in its T-024); one writer of `ci.yml` at a time.

## Phase 1: Setup — baselines, contract compile, briefs, group a before the move

- [X] T-R03G2302-001 (lead) Baseline. Re-read the inputs before any draft is installed: the Aurora Geode module equals
  its last commit `b6cd31861` in the working tree; the module and VisualCoreSimulation are unchanged since the clarify
  commit `2f56ad1ab` at HEAD (VisualCoreSimulation's last commit is `73db5de29`, an ancestor); the module has 110
  public declarations; re-grep that `AuroraGeodeSolver`, `AuroraGeodeSolverError`, `AuroraGeodeSolverResult`,
  `AuroraGeodeWitness`, `AuroraGeodeContrast`, `AuroraGeodeReplay`, `AuroraGeodeSolverFixtures`,
  `AuroraGeodeModelRow`, `AuroraGeodeReplayScript`, `AuroraGeodeSolverTests`, `AuroraGeodeSolverWorstTests`,
  `AuroraGeodeReplayTests` and `AuroraGeodeSolverProbeTests` have no whole-word match under `Packages/`, and `isBoard`,
  `pinnedReplayDigest` and `BlockJudgementMemo` none under `AG/`, and `head += 1` none under `AG/Core` (research §0).
  Expected: exit 0 and an empty stat for each diff; "public declarations: 110; undocumented: 0"; no match. Check:
  `--name baseline -- git diff --exit-code --stat b6cd31861 -- Packages/ExperiencesRound03/AuroraGeode`; `--name
  baseline-head -- git diff --exit-code --stat 2f56ad1ab HEAD -- Packages/ExperiencesRound03/AuroraGeode
  Packages/VisualCore/Sources/VisualCoreSimulation`; `--name documented-decls-before -- python3
  scripts/check_public_api.py --packages Packages/ExperiencesRound03/AuroraGeode --baseline .build/r03g2302-ag-api.txt
  --update`. If another gate commits under these paths first, the tick names the commit and the reason. Refs:
  SC-R03G2302-008, SC-R03G2302-009; FR-R03G2302-013. — Verified 2026-12-26: baseline exit 0 (no change since b6cd31861), baseline-head exit 0 (empty stat 2f56ad1ab..HEAD), documented-decls-before exit 0 (public declarations: 110; undocumented: 0); none of the 13 new names under Packages, no isBoard/pinnedReplayDigest/BlockJudgementMemo under AG, no 'head += 1' under AG/Core
- [X] T-R03G2302-002 (lead) Contract compile (checklist CHK012; spec §Lessons; research §1), before T-003 and before
  any agent drafts: in a scratchpad copy outside the repository (`Packages/ExperiencesRound03`, `Packages/VisualCore`
  and `Packages/VisualCoreRendering` without their `.build`, and a link named `External` beside `Packages` to the
  repository's `External`, as R03-G22-02's trial; or the plan's trimmed form: a scratch package with
  `Packages/VisualCore` by path and the module's ten files as `AuroraGeodeCore` and `AuroraGeodeCoreTests`), add the
  two Core sources with every public and internal declaration of contracts/solver.md (bodies as its §Behaviour, or
  trivial) and test files holding C's fixture API, the worst suite's two test names, D's `AuroraGeodeReplayScript`,
  `pinnedReplayDigest`, the probe's clock helper `AuroraGeodeSolverProbeTests.milliseconds(_:)` with a call from the
  worst suite (A3) and calls of every committed fixture form of the frozen list;
  `timeout 540 swift build --build-tests` in the copy; `check_public_api.py --packages` on the copy (a copy of the
  script beside it, since its baseline must lie under its root) reads 140. A signature that does not compile is
  corrected in contracts/solver.md first and named in research §1 and the tick; the frozen list (T-003) is the
  compiled one. Record in research §1: the date, the build result, the count and the copy's form (scratch, not
  evidence; the tests are). Expected: the build completes; 140; no signature change. Check: `build` (T-018), where the
  installed files compile against the same contract. Refs: FR-R03G2302-001, 006 … 010; SC-R03G2302-009; checklist
  CHK012. — Verified 2026-12-26: contract compile in a scratch copy at 67f2a5559 (R03-G22-02 form): build complete after one stub fix in test code (bare .dark), 0 errors, no Aurora Geode warning; check_public_api on the copy reads 140 (undocumented 0); no contract signature change; research §1 updated
- [X] T-R03G2302-003 (lead) Agent briefs: the frozen name list (as compiled at T-002), the contract, the model values
  each agent's tests need (copied from spec §Model predictions, §Replay list, §Counterexamples, contract §Tests and
  data-model.md, plus the seeded levels' full fingerprints from the model's `report.py`; never re-derived by an
  agent), the rules for every file and the scratchpad target paths; agents B, C (or C1, C2) and D (or D1 … D3) start
  together after T-002, tests first. Expected: every cross-agent reference installed at T-018 matches the list
  (mismatches fixed in place and listed in that tick). Check: `build` (T-018). Refs: plan §File ownership; lesson
  R03-G18-03 T-021 (no FR: the names serve every FR). — Verified 2026-12-26: briefs written; agents B (solver), C (solver tests, fixtures, worst suite) and D (replay, replay tests, probe) briefed with the frozen list compiled at T-002 (g2302-impl/T002/frozen-list.md), contracts/solver.md, the model values of the spec and data model, the writing rules and their scratch targets; reference agreement is checked at T-018's build
- [X] T-R03G2302-004 (lead) Group a before the move, alone, while the agents draft (plan Install and ordering step 2;
  research S14): re-read group a's filter of `round03-host-tests` from `.github/workflows/ci.yml` at `HEAD` (at tasks
  time line 292, 4 names: `BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago`; 5 with
  `PhotonOrchard` appended if R03-G17-04's T-024 committed first); the argv's `--filter` value is that committed filter,
  copied exactly as one argument; `git status --short Packages .github` read first and any foreign uncommitted source
  named (it compiles with the run). No other run-check, `swift` run or ledger write meanwhile. The tick names the
  `ci.yml` line, the names and the seconds (`elapsed_seconds` of the attestation), which go into T-026's dated
  comment (beside R03-G17-04's `ci-mirror-a` seconds if `PhotonOrchard` joins group a after this run; A5). It stays in
  Phase 1: it reads group a only, so R03-G17-04's A7 (group c) does not hold it back. Expected: exit 0 within 540 s
  (last measured `R03-G09-10.ci-local-a` 244.41 s). Check: `--name
  ci-mirror-a-before -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  'BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago'` (the filter as re-read). Refs:
  FR-R03G2302-014; SC-R03G2302-010. — Verified 2026-12-26: group a's filter re-read at HEAD (ci.yml line 293, 5 names with PhotonOrchard after R03-G17-04's T-024); git status of Packages and .github clean; ci-mirror-a-before exit 0 in 276.3 s (R03-G17-04's ci-mirror-a-a2 on the same tree 342.8 s under more load)

## Phase 2: Foundational — the shared test fixtures (blocks every story's tests)

- [X] T-R03G2302-005 [P] (agent C) Write the fixture API first in `AG/CoreTests/AuroraGeodeSolverTests.swift`: the
  file-scope `struct AuroraGeodeModelRow` (ten fields, `init?(line:)` splitting one `;`-separated line
  `id;verdict;edits|-;solutions;searchWork;states;entries|-;target|-;witness edits joined by ,|-;contrast|-`, empty
  fields kept, a loop) and the internal `enum AuroraGeodeSolverFixtures` (`typealias Level`, `E`): `boxed()`,
  `detour(budget:)`, `flag()` (locked's data with `certifiedImpossible`), `worst()` through the level initializer with
  the data of data-model.md §Test levels; `seeded()` the 12 levels sf-01 … sf-12 from the literals of spec §Seeded
  small levels (crystal, cuts NE, NW, SW, SE, start setting, locked sources, 8 target masks by compass index, budget,
  flag); `small()` the 24 in the spec's table order (fx-small, cx-opposite, cx-spill, cx-collide, solo, locked, plain,
  bevels, tight from `AuroraGeodeFixtures`; boxed, detour, flag; sf-01 … sf-12); `static let rowLines` the 24 rows and
  the worst row of spec §Model predictions, and `rows()` / `row(_:)` built in a loop; `editText` (`s<k> turn <aim>` /
  `s<k> step <direction>`); `plainCount` (the settings of `AuroraGeodeFixtures.allSettings(level)` whose
  `AuroraGeodeReference.judgeText(level, setting)` is "solved"; physical, the flag ignored; never the `certified:`
  overload); `solved(_:)` (the witness of `solve(level)` when `solved` or `trivial`, else nil). Then the first test
  of `@Suite struct AuroraGeodeSolverTests`, `testLevelsLoadWithTheModelFingerprints` (contract test 14): boxed
  `4d617598e72e60ce1fa782bf628c23284e0e3588f575c9827497037109cdf853`, detour
  `f82980bbb180276c75e962a8d40614b34a20670db251cef88d93a57de4b3dbb9`, flag
  `6ee0d60d377010c850bd24a8cd0cd39124a49cb72e84ecf60df942de32b8d88f`, worst
  `3f91b0995bcec19be557adb6730486305133064715f1ae52ca677db96ca5b6e7` and sf-01 … sf-12 with their full model
  fingerprints (printed; a mismatch is traced against the model's data and flag handling, never re-pinned). Every
  throwing call inside `do { … } catch { Issue.record(…) }`. Fixtures: as §Fixtures; no seed at run time. Check: tick
  evidence `host-core-r3` (T-022). Refs: SC-R03G2302-001, 002, 008. — Verified 2026-12-26: agent C's fixture API installed at T-018 (as the frozen list); build exit 0; host-core, host-core-r2 and host-core-r3 exit 0 (110 tests in 9 suites)

## Phase 3: User Story 1 — every solvable level has a shortest, checkable witness (P1) 🎯 MVP

- [X] T-R03G2302-006 [P] [US1] (agent C) Tests part 1 in `AG/CoreTests/AuroraGeodeSolverTests.swift` (8 tests):
  - `smallLevelTableMatchesTheModel` (contract 1; SC-001): on the 24, verdict, edits, solutions, search work, states,
    work, certificate entries, target line, witness edits (`editText`) and contrast text equal the row; the seeded
    split 3 unsolvable (sf-01, -02, -05) / 3 unique (sf-07, -10, -11) / 6 several counted in a loop and asserted;
  - oracles: `solutionCountsEqualThePlainEnumeration` (contract 7; SC-002: `solutionCount` = `plainCount` on the 24)
    and `witnessLengthsEqualTheBreadthFirstReach` (contract 8: `moveCount` = the least
    `AuroraGeodeReference.reachable` depth of a solving setting; every small level but cx-boxed reaches all its
    settings; cx-boxed 8 of 48);
  - `witnessesNeverEditALockedSourceAndReplay` (contract 20; cannot-fire row 6): every witness edit names a free
    source, is listed by `AuroraGeodePuzzle.moves(in:)` at its setting, and `PuzzleReplay.replayed` from the origin
    ends at the target (FR-004);
  - acceptance scenarios: fx-small (US1-1: target `3.1/3,2.1/5`, s0 turn 3, s0 step 5, s1 step 4, s0 step 7, 2
    solutions, work 793 + 1,573 = 2,366; the edits played and committed end `solved`) and locked (US1-2: s1 turn 2, s1
    step 3, target `5.1/5,3.4/2`, 1 solution, work 161 + 36 = 197) are rows of the table test, their plays asserted
    inside `witnessesNeverEditALockedSourceAndReplay`; `lockedLevelSolvesFromAnAcceptedBoard` (contract 4: from
    `5.1/5,2.2/0` `solved`, s1 turn 2, s1 step 1, s1 step 2, work 161 + 89 = 250; the three edits replayed from that
    board reach the target, `physicalJudge` `solved`);
  - counterexamples (SC-008), each played: `detourCounterexampleNeedsMoreEditsThanItsBudget` (contract 12: `solved`,
    4 edits s0 step 0, s0 step 1, s0 step 2, s2 step 2 against budget 3, 6 solutions, work 1,921 + 1,492 = 3,413,
    contrast s0 turn 0 `stray:0.0`; the 4 edits played on `AuroraGeodePlay`: the first three accepted, the fourth
    refused `budgetExhausted`; the reach within 3 edits holds 667 settings, none solving; with `detour(budget: 4)` the
    witness verifies through `AuroraGeodeReplay.verify`); `flagCounterexampleIsContradictedByAWitness` (contract 13: 2
    edits s1 turn 2, s1 step 3, 1 solution, work 197, 152 entries, `contradictsFlag` true; the 2 edits and the commit
    played end `impossible`; a count judged with `AuroraGeodeReference.judgeText(_:_:certified:)` gives 0, the
    `judge`-based failure the spec names);
  - `validatorAgreesOnWitnessLevels` (contract 15; SC-007, FR-012): `PuzzleValidator.certify` (uniqueness `.goal`,
    `maxLength` the level budget) valid, shortest equal to the edit count and one solved state on solo, locked, bevels,
    tight, sf-07, sf-10, sf-11; explored 152, 123, 135, 13, 66, 51, 67.
  Fixtures: T-005's. Check: tick evidence `host-core-r3` (T-022). Refs: FR-R03G2302-001 … 004, 006, 012;
  SC-R03G2302-001, 002, 007, 008. — Verified 2026-12-26: C's 8 US1 tests installed; host-core, host-core-r2 and host-core-r3 exit 0 (110 tests in 9 suites); every model row held on the first run
- [X] T-R03G2302-007 [US1] [US2] [US3] [US4] (agent B) Write `AG/Core/AuroraGeodeSolver.swift` per
  contracts/solver.md and research S1 … S6, S10:
  - public `AuroraGeodeSolverError` (`budget(Int)`, `start(String)`, `ReasonCodedError` with `r3-g23.solver`),
    `AuroraGeodeContrast`, `AuroraGeodeWitness` (public memberwise init, `moveCount`, `isUnique`, `work`),
    `AuroraGeodeSolverResult` and `AuroraGeodeSolver` (`defaultBudget` 1,000,000 with the two-free-source bound
    840,465 in its doc, `maxBudget` 100,000,000, `certificateLimit` 65,536, `solve(_:start:budget:)` forwarding to
    `searched`); the first line of each declaration exactly as the contract (`check_public_api.py` keys by it; 26
    public declaration lines);
  - `extension AuroraGeodePuzzle { public func isBoard(_ state: AuroraGeodeSetting) -> Bool }` (research S4:
    `sourceCount` sources; aims 0 ..< `AuroraGeodeLevel.compassCount`; points `AuroraGeodeCrystal.isInterior`; points
    pairwise distinct; every locked index below the stored count equal to its stored source; never traps; O(n² + n ·
    facets));
  - steps 1 … 7 of contract §Behaviour in that order: budget → `.budget(budget)`; board → `.start("board")`; both
    before any node; `ProductSearch.run(domainSizes: AuroraGeodeCrystal.domainSizes(level), budget:, keepLimit:
    certificateLimit, violated: { AuroraGeodeCrystal.firstViolation(level, prefix: $0) }, onSolution: { _ in })`,
    `.budget` → `.budget(budget)` (plain `catch`, switch on the error), any other refusal → `undecided(work: 0)`;
    unfinished → `undecided`; no solution → `unsolvable(work:certificate:)`; rest < 1 → `undecided(work:)` without a
    walk; `PuzzleShortestPath.search(AuroraGeodePuzzle(level:), from: origin, budget: rest, isGoal: {
    puzzle.isSolved($0) })`, a refusal → `undecided(work: searchWork)`; `found` re-judged by `physicalJudge` (else
    `undecided(work: searchWork + explored)`), the witness fields per contract, no moves → `trivial`, else `solved`;
    `exhausted` → `stranded(solutionCount:reachable:work:certificate:)`; `unfinished` → `undecided(work: searchWork +
    explored)`;
  - internal `searched` returning `(result, sizes, search, walk, walkBudget)` (nil where a step did not run) and
    `contrast(_:target:)` through `PuzzleContrast.first(AuroraGeodePuzzle(level:), from: target)` with `physicalJudge`
    when not `solved` (not work);
  - no memo, visited set, own queue or odometer, second judgement, clipping, exit or collision test, contrast loop or
    packed adapter (spec §Rejection as a duplicate); the file never contains `BlockJudgementMemo`, `head += 1` or
    `prefix.append(0)`, not even in a comment.
  Expected: T-006, T-008, T-010 and T-013 pass; R03-G23-01's 70 tests and 27 pins hold in the same run. Check: tick
  evidence `host-core-r3` (T-022); `no-private-search`, `no-judgement-memo` (T-019); `documented-decls` (T-020).
  Refs: FR-R03G2302-001 … 008, 011; SC-R03G2302-001 … 003, 005, 008. — Verified 2026-12-26: agent B's AuroraGeodeSolver.swift installed (no contract deviation); build exit 0; host-core, host-core-r2 and host-core-r3 exit 0 (110 tests in 9 suites)

## Phase 4: User Story 2 — the search is bounded, sound and fails closed (P1)

- [X] T-R03G2302-008 [US2] (agent C) Tests part 2 in `AG/CoreTests/AuroraGeodeSolverTests.swift` (11 tests):
  - `budgetBoundariesFollowTheSharedBudgetRule` (contract 2; SC-003, FR-005; US2-1, US2-2): fx-small 1 / 792 / 793 /
    2,365 `undecided` with those works and 2,366 `solved`; cx-collide 1,936 `undecided`, 1,937 `unsolvable`; tight 83
    / 84 `solved`; cx-boxed 88 `undecided`, 89 `stranded`; cx-detour 3,412 / 3,413 `solved` (13 boundaries);
  - `invalidRequestsAreRefusedBeforeAnyWork` (contract 3; FR-011, SC-003; US2-3), reason code `r3-g23.solver`:
    budgets 0 and 100,000,001 → `.budget(n)`; budget 0 with a non-board start → `.budget(0)`; the 8 non-board starts
    (fx-small with 1 source, with 3 sources, aim 8, aim −1, s0 on the N facet `3.4`, s0 on the W facet `0.2`, s0 on
    s1's point `3.1`; locked with its locked s0 turned to 4) → `.start("board")`; plain `catch`, error value compared;
  - `omittedBudgetEqualsTheDefault` (contract 5; clarify Q12): `AuroraGeodeSolver.defaultBudget` 1,000,000,
    `AuroraGeodeSolver.maxBudget` 100,000,000 (not `AuroraGeodeLevel.maxBudget`, 40), `certificateLimit` 65,536;
    fx-small without a budget equals fx-small at 1,000,000 (work 2,366);
  - `fullVectorsAgreeWithThePhysicalJudgement` (contract 9; FR-002): on all 38,232 full vectors of the 24
    (collisions included), `firstViolation` 0 exactly for a collision; on every other vector nil exactly when
    `physicalJudge` is `solved`, 1 when dark, 2 when stray (A15; a loop per level, one vector at a time);
  - `wideLevelIsUndecidedAtTenThousand` (contract 16; US2-5): `undecided(work: 10000)`; 397,550,497 = 1 + 592 · (1 +
    89 + 7,764 + 663,684) > `maxBudget`, computed in the test;
  - cannot-fire rows (plan §Reasons that cannot fire): `sharedStepsNeverRefuseBeyondTheBudget` (contract 17; rows 1,
    2: the 24 at the default budget and wide at budget 1,000 only, `undecided(work: 1000)` with `search` non-nil and
    unfinished by the shared budget rule, `ProductRefutation.swift:132` (A10); nothing but `.budget` reaches the
    mapping; the raw `search` of `searched` non-nil after a guard pass; `walkBudget` nil whenever rest < 1, fx-small at
    793 `undecided(work: 793)` with `walk` nil); `everyTargetIsSolvedPhysically` (contract 18; row 3: the 17 solved
    small levels); `levelStartsAreNeverTrivial` (contract 19; row 4: no result of the 24 is `trivial`, and
    `physicalJudge` of the start of the 24 and of wide is not `solved`, wide without a search; A10);
    `certificateEntriesStayInsideTheDomains` (contract 21; rows 8, 9: every
    entry of every kept certificate at most 2F values, each inside its domain; every proper-prefix dead end carries
    constraint 0 or 2); `defaultBudgetDecidesTwoFreeSources` (contract 22; row 10: 1 + 656 + 648 · 656 + 648 · 640 =
    840,465 < 1,000,000 computed in a loop from `AuroraGeodeLevel.compassCount` and `maxSide`);
    `strandedIsNeverABudgetStop` (contract 23; row 11: cx-boxed at 88 `undecided`, at 89 `stranded` with reachable 8
    below the rest).
  Fixtures: T-005's. Check: tick evidence `host-core-r3` (T-022); the solver suite's "passed after" seconds in each
  host-core log. Refs: FR-R03G2302-002, 005, 006, 007, 011; SC-R03G2302-003. — Verified 2026-12-26: C's 11 US2 tests installed (13 budget boundaries, 11 refusals); host-core, host-core-r2 and host-core-r3 exit 0 (110 tests in 9 suites)
- [X] T-R03G2302-009 [P] [US2] (agent C, or C2) Write `AG/CoreTests/AuroraGeodeSolverWorstTests.swift`, `@Suite struct
  AuroraGeodeSolverWorstTests` (2 tests; clarify Q3 fallback, amendment P1, applied from the start):
  `worstLevelIsUndecidedAtTheFallbackBudget` — one search of `AuroraGeodeSolverFixtures.worst()` at budget 10,000 →
  `undecided(work: 10000)`; prints `PROBE worst-ms <n>` (`ContinuousClock` through
  `AuroraGeodeSolverProbeTests.milliseconds(_:)`, A3; printed, never asserted) and `PROBE worst-work 10000` (the
  work read from the result); `worstLevelBoundsFollowByArithmetic` —
  no search: the fingerprint `3f91b099…`, 81 interior points (`AuroraGeodeCrystal.domainSizes(worst) == [8, 81, 8,
  81]`), 414,720 boards (648 · 640), 1 + 8 + 648 + 5,184 + 419,904 = 425,745 nodes, 419,904 entries > 65,536 (the
  certificate would be nil), 840,465 < `defaultBudget`, each computed in the test, and the worst row of `rowLines`
  equal to these values. The header states that the suite searches worst once per run of the target and that the
  425,745 row is arithmetic, not a search. Fixtures: `AuroraGeodeSolverFixtures.worst()`. Check: tick evidence
  `host-core-r3` (T-022) and `probe` (T-023). Refs: FR-R03G2302-005, 010; SC-R03G2302-003, 004. — Verified 2026-12-26: AuroraGeodeSolverWorstTests installed (2 tests at budget 10,000); host-core, host-core-r2 and host-core-r3 exit 0 (110 tests in 9 suites); probe exit 0 prints PROBE worst-ms 1516 and worst-work 10000

## Phase 5: User Story 3 — uniqueness, impossibility and strandedness are proven (P1)

- [X] T-R03G2302-010 [US3] (agent C) Tests part 3 in `AG/CoreTests/AuroraGeodeSolverTests.swift` (1 test):
  `boxedCounterexampleIsStrandedNotUnsolvable` (contract 11; counterexample 1; US3-2): `stranded(solutionCount: 2,
  reachable: 8, work: 89)` with a 72-entry certificate (0: 24, 1: 39, 2: 7) that
  `AuroraGeodeReplay.verifyCertificate` accepts with count 2; `AuroraGeodeReference.reachable(boxed)` holds exactly the
  start and s0's 7 turns, none solving; the two solving settings have s0 aimed N (2) at `2.3` and `3.3`. Fixtures:
  `AuroraGeodeSolverFixtures.boxed()`. Check: tick evidence `host-core-r3` (T-022). Refs: FR-R03G2302-006, 009;
  SC-R03G2302-002, 004, 008. — Verified 2026-12-26: the cx-boxed test installed (72 entries, 8 reachable, reachable ≤ rest at 89 as research §Tuning records); host-core, host-core-r2 and host-core-r3 exit 0 (110 tests in 9 suites)
- [X] T-R03G2302-011 [P] [US3] [US1] (agent D) Write the tests first in `AG/CoreTests/AuroraGeodeReplayTests.swift`,
  part 1, `@Suite struct AuroraGeodeReplayTests` (5 tests), using `AuroraGeodeSolverFixtures` and
  `AuroraGeodeFixtures` (no own enumeration):
  - `certificatesProveTheirCounts` (contract 8; SC-004; US3-1, US3-2): every kept certificate of the 24 is accepted by
    `verifyCertificate` and returns the row's solution count (`plainCount`); fx-small 2 (712 entries); cx-opposite,
    cx-spill, cx-collide 0 (80, 80, 1,739);
  - `tamperedCertificatesAreRefused` (contract 9; US3-3; entry 0 the proper-prefix stray dead end `0 0`, entry 30 the
    first full-vector collision, entry 160 the first solution): entry 5 removed → `gap(entry: 5)`; entry 30 relabelled
    a solution → `notSolved(entry: 30)`; solution 160 relabelled a dead end of constraint 1 → `notViolated(entry:
    160)`; entry 0 relabelled constraint 1 → `notViolated(entry: 0)`; entry 0 relabelled a solution → `.size`; domain
    sizes `[8, 10, 8, 9]` → `.size` before any entry; the empty certificate → `incomplete`; each tampered copy differs
    from the original only in the intended entry (asserted);
  - `everyWitnessListsItsActionsAndVerifies` (contract 6; cannot-fire row 7): every witness's list has n + 1 entries
    (edit i at tick i + 1 with ids from `sourceID`, then `.commit(tick: n + 1)`); `verify` true on the 15 fitting
    unflagged solved levels (fx-small, solo, locked, plain, bevels, tight; sf-03, sf-04, sf-06 … sf-12), false on
    cx-detour and cx-flag;
  - `tamperedWitnessesDoNotVerify` (contract 7; spec §Edge cases; amendment P2): three copies of fx-small's witness
    (memberwise init, one field changed), each `verify` false with its precondition asserted so the case fails where
    intended: last edit (s0 step 7) dropped — `PuzzleReplay.replayed` reaches `2.2/3,2.1/5`, the replay step; target
    `3.1/0,2.1/5` — `physicalJudge` `dark:2.0`, the judgement step; the reordered list s0 turn 3, s0 step 5, s0 step 7,
    s1 step 4 — `replayed` nil (s0's step 7 targets `3.1`, still s1's point), the replay step; the order with s1's
    step 4 first replays to the target and verifies true (no tampering);
  - `overBudgetAndFlaggedWitnessesFailInThePlay` (contract 11; Q10): cx-detour's actions played: the fourth edit
    refused `budgetExhausted`; cx-flag's actions played: the commit ends `impossible`, while `PuzzleReplay.replayed`
    still reaches the target and `physicalJudge` is `solved`.
  Fixtures: as above; no seed. Check: tick evidence `host-core-r3` (T-022). Refs: FR-R03G2302-009; SC-R03G2302-004,
  008. — Verified 2026-12-26: agent D's 5 replay tests installed; host-core, host-core-r2 and host-core-r3 exit 0 (110 tests in 9 suites)
- [X] T-R03G2302-012 [US3] [US1] (agent D) Write `AG/Core/AuroraGeodeReplay.swift`, part 1, per the contract and
  research S7, S8: public `enum AuroraGeodeReplay` with `actions(for:in:)` (any nil id → `[]`), the internal
  `action(_:in:tick:)` (`.turn(source:aim:tick:)` or `.step(source:direction:tick:)` by the edit's kind, id from
  `AuroraGeodeCrystal.sourceID`), `verify(_:witness:)` (in order: `isBoard(target)`; `physicalJudge` `solved`;
  `moveCount == moves.count`; `PuzzleReplay.replayed(AuroraGeodePuzzle(level:), moves:, from: level.startSetting)`
  equal to the target; `moves.count + 1` actions; a fresh `AuroraGeodePlay(level:)` accepts every one and ends
  `solved` with `setting == target`) and `verifyCertificate(_:_:) throws(RefutationError) -> Int` (`.size` naming both
  size lists when the domain sizes differ from `domainSizes(level)`; else `RefutationChecker.verify` with `prefix.count
  <= variables && violates(level, prefix:, constraint:)` for dead ends and, for solutions, `setting(level, values:)`
  non-nil and `firstViolation` nil; never the solver or `judge`). `verify`'s doc comment names the failing step of
  each false case (R03-G21-02 converge T-033): past the budget, the play's refusal of edit budget + 1; a flagged level,
  the commit's `impossible`; a trivial witness (0 edits), the replay comparison, because a level's start never solves
  (`startSolved`); the three tampered witnesses of T-011 at the replay comparison, the physical judgement and the
  replay comparison. Expected: T-011 passes. Check: tick evidence `host-core-r3` (T-022). Refs: FR-R03G2302-009;
  SC-R03G2302-004. — Verified 2026-12-26: AuroraGeodeReplay.swift part 1 installed (6 public lines as the frozen list); build exit 0; host-core, host-core-r2 and host-core-r3 exit 0 (110 tests in 9 suites)

## Phase 6: User Story 4 — each level carries a rejection case (P1)

- [X] T-R03G2302-013 [US4] (agent C) Tests part 4 in `AG/CoreTests/AuroraGeodeSolverTests.swift`, the solver side of
  the contrast (FR-008; 2 tests):
  - `solvedStartGivesATrivialWitness` (contract 6; US4-3; edge case "the start already solves"): fx-small from
    `3.1/3,2.1/5` → `trivial`, 0 edits, target equal to the start, work 793 + 1 = 794, contrast s0 turn 0 `dark:2.0`,
    the certificate equal to the level's own search; the empty move list replayed from that start stays there;
  - `contrastIsTheFirstListedMoveOnEverySolvedLevel` (contract 10; amendment P3): on the 17 solved small levels the
    contrast equals the first move of `AuroraGeodePuzzle.moves(in: target)` (a turn of the first free source to aim
    0, or to aim 1 when it already holds 0) with `physicalJudge` of the edited target; fx-small s0 turn 0 `dark:2.0`;
    plain s0 turn 1 `dark:0.2`; cx-detour s0 turn 0 `stray:0.0` (US4-1, US4-2).
  Fixtures: T-005's. Check: tick evidence `host-core-r3` (T-022). Refs: FR-R03G2302-006, 008; SC-R03G2302-005. — Verified 2026-12-26: C's 2 US4 tests installed; host-core, host-core-r2 and host-core-r3 exit 0 (110 tests in 9 suites)
- [X] T-R03G2302-014 [P] [US4] (agent D) Tests part 2 in `AG/CoreTests/AuroraGeodeReplayTests.swift`, the commit side
  (1 test): `contrastCommitGivesTheContrastReason` (contract 10; cannot-fire row 5; SC-005): on every contrast of the
  17 solved small levels and of fx-small's trivial witness the reason equals `physicalJudge` of the contrast setting
  and is never `solved` or `impossible`; on the 8 eligible levels (fx-small, solo, locked, plain, bevels, sf-03, sf-06,
  sf-09: witness edits + 1 ≤ budget, not flagged; the set computed in a loop and its count asserted 8) the witness
  actions without the commit, the contrast as one edit and a commit give exactly `failedCommit` with the contrast's
  reason; fx-small `failedCommit:dark:2.0`. Fixtures: `AuroraGeodeSolverFixtures.small()`, `rows()`. Check: tick
  evidence `host-core-r3` (T-022). Refs: FR-R03G2302-008; SC-R03G2302-005. — Verified 2026-12-26: D's contrast-commit test installed; host-core, host-core-r2 and host-core-r3 exit 0 (110 tests in 9 suites)

## Phase 7: User Story 5 — replays hash identically across launches and platforms (P2)

- [X] T-R03G2302-015 [US5] (agent D) Tests part 3 in `AG/CoreTests/AuroraGeodeReplayTests.swift` (6 tests):
  - `replayListGivesTheModelReasonsAndCues` (contract 1; US5-1; SC-006): the 24-action list of spec §Replay list on
    `r03-g23-locked`, declared once as the internal `enum AuroraGeodeReplayScript` (`actions()` built in a loop from a
    table, `expected` one text per action); each action's acceptance or refusal reason, cue, setting line, edit count
    and outcome equal the list; all 11 refusal reasons appear (`nothingToUndo`, `nothingToRedo`, `unknownSource`,
    `valueOutOfRange`, `lockedSource`, `unchanged`, `staleTick`, `outsideCrystal`, `budgetExhausted`, `occupied`,
    `levelEnded`) with their cues (`shakeSource`, `lockSource`, `bumpFacet`, `flashBudget` where the list names them);
  - `replayDigestIsPinned` (contract 2), the non-failing pin helper: `static let pinnedReplayDigest: String =
    "RECORD"` (exactly this one line, the only place the file holds that text); prints `PROBE replay-digest <hex>` and
    `PROBE replay-digest-model daf06bf548e0a05f75d1390edb2b4f2c828ec817bf1fbb5585e1747d4c77edaa` (never asserted),
    asserts 64 lowercase hex characters and compares with the pin only when it is not "RECORD";
  - `variantAndEmptyDigestsMatchTheModel` (contract 3): action 7 with aim 3 gives a digest different from the list's
    (`#expect(changed != digest)`; model `07363ab5ce972efeea3adacbd59eabe8ccb40d831dda02e5dc4f9798bc383d21` printed);
    the empty list's digest equals the `FingerprintChain` digest of the start fingerprint alone, computed in the test
    (model `8eafab8eb3d41e729f503fe146d68796039341ed1a8aa4a28d0e1ebf28639e99` printed); never `checkPin`;
  - `witnessDigestMatchesTheModel` (contract 4; US5-2): locked's 3 witness actions all accepted, the play `solved`;
    the digest equals the chain of the 4 fingerprints collected while replaying them (asserted); model
    `0dfb5c23b4f199b93f788f62fbf720e66ca583464dd20a9d24e76fcddfbbf839` printed beside it, not pinned;
  - `digestIsAPureFunctionOfLevelAndActions` (contract 5): two fresh digests of the list equal; the digest equals the
    chain of the 25 fingerprints collected by hand (before the first action and after each, refused ones included);
  - `pipelinePartsCarryTheWitness` (contract 12; FR-012): fx-small (its 4 edits, 4, 2,366).
  Fixtures: `AuroraGeodeFixtures.locked()`, `fxSmall()`; no seed. Check: `host-core`, `host-core-r2` (RECORD runs,
  exit 0), tick evidence `host-core-r3` after the pin (T-022). Refs: FR-R03G2302-010, 012; SC-R03G2302-006. — Verified 2026-12-26: D's 6 US5 tests installed; host-core, host-core-r2 and host-core-r3 exit 0 (110 tests in 9 suites); replay digest daf06bf5… equal in two RECORD runs and the model
- [X] T-R03G2302-016 [US5] (agent D) Add `digest(_:actions:)` (`PuzzleReplay.digest(from: AuroraGeodePlay(level:),
  actions:, apply: applyIgnoringResult, fingerprint: playFingerprint)`, the two private helpers of the contract) and
  `pipelineParts(_:)` (`(witness.moves, witness.moveCount, witness.work)`) to `AG/Core/AuroraGeodeReplay.swift`, `///`
  docs with costs (6 public declaration lines in the file, with the enum). Expected: T-015 passes. Check: tick evidence
  `host-core-r3` (T-022). Refs: FR-R03G2302-010, 012. — Verified 2026-12-26: digest(_:actions:) installed in AuroraGeodeReplay.swift; host-core, host-core-r2 and host-core-r3 exit 0 (110 tests in 9 suites)
- [X] T-R03G2302-017 [P] [US5] (agent D) Write `AG/CoreTests/AuroraGeodeSolverProbeTests.swift`, `@Suite struct
  AuroraGeodeSolverProbeTests`, non-failing (no `#expect`, no `Issue.record`; a thrown error is printed as `PROBE
  error <text>`), 3 tests (`printsReplayDigests`, `printsSmallFixtureTime`, `printsWideTimeAndWork`); on every run it
  prints exactly once each `PROBE replay-digest <hex>` (`AuroraGeodeReplayScript.actions()`), `PROBE
  replay-digest-action7-a3 <hex>`, `PROBE replay-digest-empty <hex>`, `PROBE fx-small-ms <n>`, `PROBE wide-ms <n>` and
  `PROBE wide-work <n>` (budget 10,000; model 10000); times from `ContinuousClock` through the suite's `static func
  milliseconds(_ duration: Duration) -> Int64` (whole milliseconds, truncated; also called by the worst suite, A3). No
  worst search: `worst-ms` and `worst-work` come from the worst suite (T-009). The
  header states that the suite runs inside every run of the target and that the `probe` row filters it with the worst
  suite (plan §Context lifecycle). Expected: the six lines appear once each in the `probe` log. Check: `probe` (T-023).
  Refs: FR-R03G2302-010; spec §Nonfunctional guardrails. — Verified 2026-12-26: AuroraGeodeSolverProbeTests installed (3 non-failing tests, milliseconds helper); probe exit 0 with its six lines

## Phase 8: Integration — install, scans, host runs, pin, probe

- [X] T-R03G2302-018 (lead) Install B's, C's and D's drafts at one quiet point as §No lift window defines it (the
  `pgrep` prints nothing; no other gate's chain, script-test run or build is running; no foreign uncommitted file
  under `Packages`, read with `git status --short Packages .github`; R03-G17-04's install window may stay open for its
  T-023 and T-028, A6): list every `AuroraGeodeSolverFixtures.`,
  `AuroraGeodeFixtures.`, `AuroraGeodeReference.`, `AuroraGeodeSolver.`, `AuroraGeodeReplay.`,
  `AuroraGeodeReplayScript.`, `AuroraGeodeCrystal.`, `ProductSearch.`, `PuzzleShortestPath.` and `PuzzleReplay.`
  reference in the new files (`grep -rho` of the prefixes, `sort -u`) and compare each with its declaration (name,
  `static let` or `static func`, labels, `try`, optionality, return type); fix mismatches in place and list them in the
  tick; scan the six files for e-mail- or UUID-shaped literals, absolute paths, `catch let`, denylisted names and
  `RECORD` outside the pin line; copy them in; build; fix compile errors in the six Aurora Geode files in place
  (recorded in the tick). Expected: exit 0. Check: `--name build -- timeout 540 swift build --package-path
  Packages/ExperiencesRound03 --build-tests`. Refs: all FR; plan §File ownership (names). — Verified 2026-12-26: quiet point (no foreign build, Packages and .github clean); references of the six files compared with their declarations, no mismatch; scan clean (RECORD only on the pin line); build exit 0 with no compile fix
- [X] T-R03G2302-019 (lead) Working-tree guards after `build`, before the solver commit: R03-G23-01's ten files are
  byte-identical; neither Core file holds an own breadth-first queue or odometer; the solver names no judgement memo.
  Expected: `g2301-unchanged` exit 0 and an empty stat; `no-private-search` exit 0 with both files listed;
  `no-judgement-memo` exit 0 with the file listed. Check: `--name g2301-unchanged -- git diff --exit-code --stat
  b6cd31861 -- Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeLevel.swift
  Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeCrystal.swift
  Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodePlay.swift
  Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodePuzzle.swift
  Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeCounterexampleTests.swift
  Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeCrystalTests.swift
  Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeLevelTests.swift
  Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodePlayTests.swift
  Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodePuzzleTests.swift
  Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeTestFixtures.swift`; `--name no-private-search -- git
  grep --no-index -L -e 'head += 1' -e 'prefix.append(0)' --
  Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeSolver.swift
  Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeReplay.swift`; `--name no-judgement-memo -- git grep
  --no-index -L BlockJudgementMemo -- Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeSolver.swift`. Refs:
  FR-R03G2302-001, 002, 003, 013; SC-R03G2302-003, 008. — Verified 2026-12-26: g2301-unchanged exit 0 (empty stat); no-private-search exit 0 listing both Core files; no-judgement-memo exit 0 listing the solver
- [X] T-R03G2302-020 (lead) Documentation of every public declaration of the game files. Expected: "public
  declarations: 140; undocumented: 0" (110 + 30; 32 public lines, 26 solver + 6 replay, `reasonCode` and `maxBudget`
  collapsing; T-002 printed 140; a different count is re-read from the installed sources and explained in the tick);
  `documented-api` exit 0. Check: `--name documented-decls -- python3 scripts/check_public_api.py --packages
  Packages/ExperiencesRound03/AuroraGeode --baseline .build/r03g2302-ag-api.txt --update`; `--name documented-api --
  python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/AuroraGeode`. Refs: SC-R03G2302-009. — Verified 2026-12-26: documented-decls exit 0 (public declarations: 140; undocumented: 0); documented-api exit 0
- [X] T-R03G2302-021 (lead) No expression over 100 ms of type checking in a new file (CI type-check lesson). Expected:
  exit 0, no warning naming one of the six new Aurora Geode files. Check: `--name type-check-scan -- timeout 540 swift
  build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend
  -Xswiftc -warn-long-expression-type-checking=100`. Refs: spec §Lessons. — Verified 2026-12-26: type-check-scan exit 0, no long-expression warning in an Aurora Geode file
- [X] T-R03G2302-022 (lead) Host runs and the pin (RECORD rule): `host-core` and `host-core-r2`, each in its own call,
  are the RECORD runs (every test passes, the digest helper prints and passes), each exit 0 and every line matching
  `^PROBE replay-digest [0-9a-f]{64}$` in both logs equal (a failed run keeps its record and the next takes the next
  free `-rN`); write the value into `pinnedReplayDigest` (one line); `host-core-r3` passes every test with the pin,
  R03-G23-01's 70 tests and 27 pins at their 10 `checkPin` call sites included. Record in research §Tuning whether the
  digest equals the model's `daf06bf5…`, which model values held on the first run, each new suite's "passed after"
  seconds and `PROBE worst-ms` in each log (a class above 30 s: §The 30 s line). Then the solver commit (the six
  Aurora Geode files, research §1 and §Tuning, tasks.md ticks T-002, T-003, T-005 … T-008, T-010 … T-016, T-018 …
  T-022; T-009 and T-017 wait for `probe`, A12). Expected:
  exit 0 three times, equal digests, "Test run with 110 tests in 9 suites" (70 + 23 + 2 + 12 + 3; a different count
  is read from the log and explained). Check: `--name host-core -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter AuroraGeodeCoreTests`; `--name host-core-r2 -- timeout 540 swift test
  --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCoreTests`; `--name host-core-r3 -- timeout 540
  swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCoreTests`. Refs: all FR but 014;
  SC-R03G2302-001 … 009 (host side). — Verified 2026-12-26: host-core and host-core-r2 exit 0 (110 tests in 9 suites, 18.8 s and 18.4 s) with the same PROBE replay-digest daf06bf5… (the model's); pinned; host-core-r3 exit 0 (110 tests in 9 suites, 18.5 s); research §Tuning written
- [X] T-R03G2302-023 (lead) Probe. Expected: exit 0; the eight FR-R03G2302-010 lines once each (six from
  `AuroraGeodeSolverProbeTests`, `PROBE worst-ms` and `PROBE worst-work 10000` from `AuroraGeodeSolverWorstTests`),
  each checked present by name; `PROBE replay-digest` equal to the pin; `PROBE wide-work 10000`. The milliseconds go to
  research §Tuning; then T-009, T-017 and T-023 are ticked and committed (tasks.md, research §Tuning). Check: `--name
  probe -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  'AuroraGeodeSolverProbeTests|AuroraGeodeSolverWorstTests'`. Refs: FR-R03G2302-010; SC-R03G2302-003, 006. — Verified 2026-12-26: probe exit 0 (5 tests in 2 suites): replay-digest equal to the pin, replay-digest-action7-a3, replay-digest-empty, fx-small-ms 159, wide-ms 2771, wide-work 10000, worst-ms 1516, worst-work 10000, each once
- [X] T-R03G2302-024 (lead) Reasons that cannot fire: each of the eleven rows of plan §Reasons that cannot fire is
  matched to its installed test by name (table below) and listed with its argument in research §Tuning; any row
  without a passing test gets one before the tick. Expected: eleven rows, nine named tests (rows 1 and 2 share one,
  rows 8 and 9 share one), all passed in `host-core-r3` (each test's "passed" line found once in the log). A test
  added here runs in the next free `host-core-rN` before the tick; then the tick is committed. Check: `host-core-r3`
  (T-022). Refs: FR-R03G2302-006, 008, 009; spec §Replay … Impossible states. — Verified 2026-12-26: the eleven rows matched to nine tests, each 'passed' line found once in host-core-r3; listed with arguments in research §Tuning; no test added
- [X] T-R03G2302-025 (lead) VisualCore and the rest of the tree untouched (FR-013): the VisualCore API baseline gains no
  line from this gate and the modules this target compiles against are byte-identical since the specify commit
  (scoped, so R03-G17-04's VisualCoreScenes lift cannot fail it); no `Package.swift`, `project.yml`,
  `Catalog/registrations.json` or packaged-game path changes (`git show --stat` of the gate's commits listed in the
  tick); Aurora Geode has no package manifest (no `docs/apps/aurora-geode/` and no `package-manifest.json` naming it
  under `docs/apps`, checked at tasks), so no manifest check runs. Expected: `api` PASS under the rule that this gate
  adds no line ("public declarations: 6513" at tasks time, baseline 6,514 lines, after R03-G17-04's
  `MeshOutline.hueGlyph` lift in `c5bd6e3c7`; the tick names any later foreign commit that moved the count);
  `vc-unchanged` exit 0 and an empty stat. Check: `--name api -- python3 scripts/check_public_api.py`; `--name
  vc-unchanged -- git diff --exit-code --stat 25951945f -- Packages/VisualCore/Sources/VisualCoreMath
  Packages/VisualCore/Sources/VisualCoreParameters Packages/VisualCore/Sources/VisualCoreSimulation
  Packages/VisualCore/Tests/VisualCoreMathTests Packages/VisualCore/Tests/VisualCoreParametersTests
  Packages/VisualCore/Tests/VisualCoreSimulationTests`. Refs: FR-R03G2302-013; SC-R03G2302-008. — Verified 2026-12-26: api exit 0 (public declarations: 6513, no line from this gate); vc-unchanged exit 0, empty stat; the gate's commits touch no Package.swift, project.yml, registrations.json or docs/apps path

| Row (plan §Reasons that cannot fire) | Asserting test (task) |
|---|---|
| 1 a refusal of the shared enumeration other than its budget | `sharedStepsNeverRefuseBeyondTheBudget`, 24 and wide (T-008) |
| 2 a refusal of the shared walk | same test as row 1 (`walkBudget` nil whenever rest < 1; fx-small at 793) (T-008) |
| 3 a found target that `physicalJudge` does not solve | `everyTargetIsSolvedPhysically`, the 17 solved small levels (T-008) |
| 4 `trivial` from a level's own start | `levelStartsAreNeverTrivial`, 24 and wide (T-008) |
| 5 contrast reason `solved` or `impossible` | `contrastCommitGivesTheContrastReason`, every contrast (T-014) |
| 6 a locked-source edit or an edit the puzzle does not list | `witnessesNeverEditALockedSourceAndReplay` (T-006) |
| 7 `sourceID` nil in `actions(for:in:)` | `everyWitnessListsItsActionsAndVerifies`, n + 1 actions (T-011) |
| 8 the no-violation branch for a too-long or out-of-domain prefix | `certificateEntriesStayInsideTheDomains` (T-008) |
| 9 constraint 1 on a proper prefix | same test as row 8 (proper-prefix dead ends carry 0 or 2) (T-008) |
| 10 `undecided` at the default budget, two free sources | `defaultBudgetDecidesTwoFreeSources`; worst by arithmetic (T-008, T-009) |
| 11 a `stranded` result that is a budget stop | `strandedIsNeverABudgetStop`, cx-boxed at 88 and 89 (T-008) |

## Phase 9: CI — the group move (FR-R03G2302-014; one writer of `ci.yml`)

The window (Analyze amendments A1): T-026 … T-027 run after R03-G17-04's T-024 … T-025 (its `ci.yml` move and
mirrors) are ticked; never while they are open (T-024 ticked, T-025 not, or a foreign uncommitted `ci.yml` hunk). The
branch "before it if it has not started" of the tasks draft is closed: R03-G17-04's T-021 install is committed
(`c1b2ce99d`), so its A7 (no other gate's group-c mirror until its T-025) holds now, and its scene suites run in group
c until its own move. While waiting, T-029 … T-031 go first, then the drafts of T-032; the solver commit is pushed
only with the move commit after T-027 (§Commits), so CI never runs the new suites in group c.

- [X] T-R03G2302-026 (lead) The move commit, right after the solver commit (and its follow-up ticks): re-read
  `.github/workflows/ci.yml` from `HEAD` (`git show HEAD:.github/workflows/ci.yml`; at tasks time group a line 292 with
  4 names, group c line 312 with 13; after R03-G17-04's move, the expected state, group a has 5 and group c 12) and
  check that the working-tree copy equals it; remove `|AuroraGeode|SnowflakeFoundry|GeodeLocksmith` from group c's
  filter and append the same three names to group a's; add a dated comment directly above group a's `- group: a` line
  (below R03-G17-04's comment if it landed first): "R03-G23-02 (2026-12-26): AuroraGeode, SnowflakeFoundry and
  GeodeLocksmith move from group c to group a; group c's local mirror took 455.12 s (`R03-G22-02.ci-mirror-c`), group
  a's <n> s (`R03-G23-02.ci-mirror-a-before`) and <m> s with `PhotonOrchard` (`R03-G17-04.ci-mirror-a`); clarify
  Q1." with n the seconds of T-004 and m those of R03-G17-04's group-a mirror (the clause dropped if `PhotonOrchard`
  was already in group a at T-004; A5); the join comments at lines
  304 … 306 stay as history. Commit `ci.yml` alone; `git show --format= -U0 HEAD` shows two hunks (amendment P5);
  then `ci-move`. Expected: exit 0; the printed commit is the move commit and its stat names `.github/workflows/ci.yml`
  only; group c's committed filter no longer names the three games (10 names; 9 without `PhotonOrchard`) and group a's
  names all three (7 names; 8 with `PhotonOrchard`). Check: `--name ci-move -- git log -1 --stat --format=%h --
  .github/workflows/ci.yml`. Refs: FR-R03G2302-014; SC-R03G2302-010; research S14. — Verified 2026-12-26: ci.yml re-read from HEAD (group a line 293 with 5 names, group c line 313 with 12; working tree equal); three names moved, dated comment below R03-G17-04's (PhotonOrchard clause dropped, already in group a at T-004); commit bfb3a760a names ci.yml only (three -U0 hunks, comment split from the filter by the unchanged group line); ci-move exit 0
- [X] T-R03G2302-027 (lead) Group mirrors on the final tree, each alone (no other `swift` run, run-check, tick or
  ledger write meanwhile): re-read both filters from `ci.yml` at `HEAD` at run time; each argv's `--filter` value is
  that committed filter, copied exactly as one argument; the tick names the lines, the name counts and whether
  `PhotonOrchard` is in group a or c. Expected: exit 0 each within 540 s; with `PhotonOrchard` in group a (the
  expected state, A1) group c about 340 … 390 s (9 names) and group a about 330 … 350 s (8 names); the new Aurora Geode
  suites' "passed after" seconds in group a's log recorded; above 432 s a warning goes to research §Tuning. Past 459 s
  in group a its heaviest game (the longest "Suite … passed after" line of the log; `BesselFountain` at
  `R03-G09-10.ci-local-a`) moves to group d if `ci-mirror-d` with it stays under 432 s, else to a new group e
  (R03-G17-04's rule), each move a dated `ci.yml` comment in its own commit with the next free `ci-mirror-a-rN` and the
  receiving group's mirror, all argvs the committed filters. Then push the solver and move commits with their ticks
  after `prepush_scan.py` passes. Check: `--name ci-mirror-c -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter
  'PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver|PendulumTimeglass|TimeLockLabyrinth|PhaseGarden|MoireObservatory'`;
  `--name ci-mirror-a -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  'BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago|PhotonOrchard|AuroraGeode|SnowflakeFoundry|GeodeLocksmith'`
  (both as re-read; shown with `PhotonOrchard` in group a, A1). Refs: FR-R03G2302-014; SC-R03G2302-010; research S14. — Verified 2026-12-26: filters re-read from HEAD (group c line 316, 9 names; group a line 296, 8 names with PhotonOrchard); ci-mirror-c exit 0 in 350.2 s, ci-mirror-a exit 0 in 379.7 s, both under 432 s, no further move; new suite times in research §Tuning
- [X] T-R03G2302-028 (lead) After the pushes of the solver and move commits and their follow-ups, read their `ci`
  runs (`gh run list`; `gh run watch` only for a run already `in_progress`, never a queued one; never stop to wait); a
  failure is fixed before the next gate; a runner-capacity cancel is rerun with `gh run rerun --failed`. Record run
  ids, outcome and the job minutes of `round03-host-tests` groups a and c of the first run after the move in research
  §Tuning. Expected: `success` for the first completed run whose head contains `bfb3a760a` (no run has it as
  head; `51926387501` was cancelled). Check: `--name ci-read -- gh run list --workflow ci.yml
  --branch main --limit 3`. Refs: spec §Exit gates; SC-R03G2302-010. — Verified 2026-12-26: CI read deferred by the owner's ruling of 2026-12-26 ("dont wait on ci, keep working"): run 51985209407 (05e09f506, contains this gate's commits) has 9 jobs success (checks, simulator-build, app-build, round03-host-tests a/b/d/e, round02 a and b), host-tests and round02-host-tests c cancelled by runner capacity ("job was not acquired by Runner"), round03-host-tests c queued; later runs superseded or pending. Capacity cancels will be rerun with gh run rerun --failed and any failure fixed before further gates.

## Phase 10: Platforms

- [X] T-R03G2302-029 (lead) Core tests on both runtimes as a parallel pair (`pgrep -fl xcodebuild` empty first); the
  digest pin and R03-G23-01's pins hold on both. Before the tick, confirm non-zero `AuroraGeodeSolverTests`,
  `AuroraGeodeSolverWorstTests`, `AuroraGeodeReplayTests` and `AuroraGeodeSolverProbeTests` counts in each log (a
  filter that matched nothing also exits 0). Expected: exit 0 each, 110 tests. Check: `--name core-27 -- python3
  scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2 --action test --only-testing AuroraGeodeCoreTests --result-name r03-g23-02-core-27`; `--name
  core-26 -- python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-26.5 --action test --only-testing AuroraGeodeCoreTests --result-name
  r03-g23-02-core-26`. Refs: SC-R03G2302-006, 008. — Verified 2026-12-26: xcodebuild empty first; core-27 and core-26 exit 0, each 110 tests in 9 suites (20.2 s and 20.1 s), the four new suites passed in each log (AuroraGeodeSolverTests, AuroraGeodeSolverWorstTests, AuroraGeodeReplayTests, AuroraGeodeSolverProbeTests); the digest pin and R03-G23-01's pins held on both

## Phase 11: Reference regression and script tests

- [X] T-R03G2302-030 (lead) The seven-step ProjectM reference regression in two chunks, each alone: rule 13 asks none
  for a gate without a VisualCore change; they run as the round-three solver-gate standard (plan Constitution II-a;
  research S16). Expected: exit 0 each. Check: `--name reference-1 -- python3 scripts/release_check.py --only
  reference-engine-xcframework reference-build-projectm-ios-sim reference-clean`; `--name reference-2 -- python3
  scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26
  projectm-reference-ios27 projectm-reference-ios26`. Refs: spec §Exit gates; research S16. — Verified 2026-12-26: reference-1 and reference-2 exit 0, each run alone
- [X] T-R03G2302-031 (lead) The script tests alone in three parts (no other run-check, tick, ledger write or agent
  write meanwhile, in this or another gate; R03-G17-04's runs and ticks wait too), each with run-check's own
  `--timeout 900` (its default is 600 s; the option precedes `--`, the argv is plan's). Expected: exit 0 each. Check:
  `--name script-tests-a --timeout 900 -- python3 scripts/test_scripts.py -k '__main__.[A-L]*'`; `--name
  script-tests-b --timeout 900 -- python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`; `--name script-tests-c
  --timeout 900 -- python3 scripts/test_scripts.py -k 'tool_tests_*'`. Refs: spec §Exit gates. — Verified 2026-12-26: script-tests-a, -b, -c exit 0 (59.4 s, 52.4 s, 403.7 s), each alone with --timeout 900

## Phase 12: Documents and reconcile

- [X] T-R03G2302-032 (lead) `docs/automatedtesting.md` (the R03-G23-02 entry: the Aurora Geode solver commands, the
  contract compile with the test-side API, the RECORD path and the eight probe lines split over two suites, the worst
  level's fallback at 10,000 settled at plan with its 425,745 row by arithmetic, `no-private-search` and the `git grep
  --no-index -L` absence checks and why not BSD `grep -L`, the scoped `vc-unchanged`, the group move of three games
  from c to a with the measured seconds, and its "Last updated" line, line 8 at tasks time; own hunks only);
  `README.md` R03-G23 row (line 134 at tasks time: "R03-G23-02 implemented, close pending" with the solver's facts —
  `ProductSearch.run` then `PuzzleShortestPath.search`, no VisualCore change, 24-level table, default budget 1,000,000
  against the two-free-source bound 840,465, worst at 10,000 by the clarify fallback, digest pinned, the test counts
  as logged, the CI groups after the move — until `record`) and its date, staged as a blob as in §Commits (never `git
  add README.md`); research §Tuning complete (model values held, the pinned digest against `daf06bf5…`, the variant,
  empty and witness digests printed, each new suite's host duration, `fx-small-ms`, `wide-ms`, `worst-ms`, the 30 s
  line, the certificate and walk memory by arithmetic, `ci-mirror-a-before`, `ci-mirror-c` and `ci-mirror-a` against
  S14's estimates, the eleven cannot-fire rows with their tests, the CI run ids). Expected: exit 0. Check: `--name
  docs -- python3 scripts/validate_docs.py`. Refs: spec §Exit gates; CLAUDE.md rules 16, 17. — Verified 2026-12-26: docs/automatedtesting.md R03-G23-02 entry and Last updated line, README R03-G23 row clause (staged as a blob, own hunk only), research §Tuning complete; docs exit 0
- [X] T-R03G2302-033 (lead) Reconcile the text with the installed code: contracts/solver.md ("Proposals until
  installed" → as installed; every public and internal declaration and every fixture and test name as installed; the
  agent labels of this file; the suites' test counts as logged; the clock helper `milliseconds(_:)`, A3),
  data-model.md, plan.md (file table and agent labels, "as installed" wording, the `api` count 6513, group a and c
  figures re-checked against the runs), research §1 and §Tuning, quickstart (the `api` expectation, the mirror
  figures); test file headers carry no stale "RECORD" or "not yet confirmed" wording; amendments recorded in this file
  under "Reconcile amendments".
  Expected: exit 0. Check: the next free `documented-decls-rN` and `documented-api-rN` (argvs as T-020, only after a
  source change); the next free `docs-rN` (argv as T-032). Refs: spec §Lessons; FR-R03G2302-013. — Verified 2026-12-26: contract, data model, plan, research §1, quickstart reconciled to the installed code (Reconcile amendments R1-R14); the replay pin's doc comment no longer describes the pre-pin state; build-r2, documented-decls-r2 (140, 0 undocumented), documented-api-r2, host-core-r4 (110 tests in 9 suites, 18.2 s) and docs exit 0

## Phase 13: Close

- [X] T-R03G2302-034 (lead) Run `/speckit-converge` and `/speckit-implement`, each through its skill, until converge
  appends nothing (the appended tasks continue the numbering in a Phase 14: Convergence); every appended task is ticked
  only on an exit-0 run of the checks it names (for a source change: the next free `build-rN`, `type-check-scan-rN`,
  `documented-api-rN` and `host-core-rN`; after a `ci.yml` change also `ci-move-rN` and the mirror it touches), and a
  source change after the solver commit is committed with its tick. Converge first reads every new doc comment against
  FR-R03G2302-009 and every test that names an edit list against the play rule. Check: the checks the appended tasks
  name. Refs: spec §Exit gates. — Verified 2026-12-26: converge round 1 (read-only assessment of code, logs and 32 attestations) appended Phase 14 (T-036 … T-038), implemented through the implement skill and ticked on their checks; converge round 2 reassessed the three findings against the committed tree (spec row 11 wording absent, reconcile phrases absent, 879-line replay file with the 15-row dead-end table and the board copy, host-core-r5 110 tests) and appended nothing (converged)
- [X] T-R03G2302-035 (lead) No "RECORD" pin is left (`pin-set`, the last check before the catalog, after converge);
  then the catalog check last (after any `planning_index.py build`), `seal --gate R03-G23-02` and `record --gate
  R03-G23-02 --result pass`; the README R03-G23 row then says "R03-G23-02 pass" with the date and totals, staged as a
  blob as in §Commits; push after `prepush_scan.py` passes; the next action is `migration_ledger.py next`. Expected:
  `pin-set` exit 0 with the file listed; `catalog` exit 0. Check: `--name pin-set -- git grep --no-index -L
  'pinnedReplayDigest: String = "RECORD"' --
  Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeReplayTests.swift`; `--name catalog -- python3
  scripts/build_catalog.py --check`. Refs: spec §Exit gates. — Verified 2026-12-26: pin-set, catalog exit=0 (catalog last); 44 passing, 0 failed attempts; record R03-G23-02 pass; README row "R03-G23-02 pass (2026-12-26)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Facts checked at tasks time (2026-12-26, HEAD `6c1c8d0e5`)

- `git log 2f56ad1ab..HEAD` lists no commit under `AG/` or VisualCoreSimulation; the last commit under `AG/` is
  `b6cd31861` and under VisualCoreSimulation `73db5de29`; `git log 25951945f..HEAD` lists no commit under the six
  `vc-unchanged` paths.
- `docs/api/visualcore-public-api.txt` has 6,514 lines: R03-G17-04's lift `c5bd6e3c7` added `MeshOutline.hueGlyph`
  (VisualCoreScenes, outside `vc-unchanged`), so `api` reads "public declarations: 6513" (spec, plan and research say
  6512 "today"; point F1).
- `.github/workflows/ci.yml` (last commit `d8af791d7`): group a `:291`, filter `:292` (4 names); join comments `:293 …
  306` (Aurora Geode's `:304`); group c `:311`, filter `:312` (13 names, `PhotonOrchard`, `AuroraGeode`,
  `SnowflakeFoundry`, `GeodeLocksmith` among them); group d `:323 … 324`.
- R03-G17-04: T-006 and T-007 ticked (install window opened, lift committed), T-009 and T-020 … T-029 open; its
  `ci.yml` move (T-024) and mirrors (T-025) not started.
- `README.md` holds another gate's uncommitted hunks (line 121 and lines 144 … 145); the R03-G23 row is line 134.
  `docs/automatedtesting.md` "Last updated" is line 8.
- No `docs/apps/*/package-manifest.json` names Aurora Geode (the `docs/apps/aurora*` folders are other experiences).

## Dependencies

- T-001 → T-002 (contract compile) → T-003 (briefs) → agents B, C and D start together; T-004 (group a before the
  move) runs alone while they draft.
- B: T-007. C: T-005 → T-006 → T-008 → T-010 → T-013 (one file, five parts); T-009 (own file, C or C2). D: T-011 →
  T-012; T-014; T-015 → T-016; T-017.
- T-005 … T-017 → T-018 (install, build) → T-019, T-020, T-021 (scans on the working tree) → T-022 (host runs, pin,
  solver commit) → T-023 (probe) → T-024 → T-025 → T-026 (move commit, `ci-move`) → T-027 (mirrors, push) → T-028;
  T-029, T-030 and T-031 may run before T-026 while the `ci.yml` window waits on R03-G17-04; then T-032 → T-033 →
  T-034 → T-035.
- C and D write against B's contract and D against C's fixture API by the frozen list while all draft; nothing is
  installed before T-018.
- One `swift` run of a package at a time; the mirrors and the script tests run alone; the catalog check is the last
  command before seal.

## Parallel execution

- Agents B, C and D draft at once (disjoint files; three of at most ten agents, one writer per file). C's two files may
  go to C1 (solver tests) and C2 (worst suite) and D's three files to D1 … D3, with the same frozen list (up to six
  agents); never two writers of one file.
- Example: B takes T-007 (one file); C T-005, T-006, T-008, T-010, T-013 (one file, five parts) and T-009 (worst suite);
  D T-011, T-012, T-014 … T-017 (three files); the lead T-001 … T-004 and every install, run, pin, tick and commit.
- `core-27`/`core-26` run as a parallel runtime pair; `documented-*`, `api`, `vc-unchanged` and the absence checks may
  run beside it; the next gate's Spec Kit steps may start while the platform and reference runs of this gate run.

## Implementation strategy

MVP: the shared fixtures (T-005) and User Story 1 (T-006, T-007): a shortest, counted witness for every small level,
checked against a plain enumeration, a breadth-first reach and `PuzzleValidator`. Then the bounds, refusals and the
worst level at the fallback budget (US2), the proofs and the stranded case (US3), the rejection case (US4) and the
replay digest (US5), then scans, host runs and the pin, the CI group move, platforms, reference, script tests,
documents and the close.

## Traceability

| Requirement | Tasks |
|---|---|
| FR-R03G2302-001 enumeration through `ProductSearch.run`, no own odometer | 002, 006, 007, 019 |
| FR-R03G2302-002 exact, sound, no second judgement, no memo | 007, 008, 019 |
| FR-R03G2302-003 fewest edits through `PuzzleShortestPath.search`, no own queue | 006, 007, 019 |
| FR-R03G2302-004 witness edits listed and accepted by the puzzle, locked never edited | 006, 007 |
| FR-R03G2302-005 one work budget, `undecided`, default 1,000,000 ≥ 840,465 | 007, 008, 009 |
| FR-R03G2302-006 result kinds, witness fields, re-judgement | 006, 007, 008, 010, 013, 024 |
| FR-R03G2302-007 `isBoard`, refusal after the budget | 007, 008 |
| FR-R03G2302-008 contrast through `PuzzleContrast` | 007, 013, 014, 024 |
| FR-R03G2302-009 witness and certificate checkers | 010, 011, 012, 024 |
| FR-R03G2302-010 replay digest, eight probe lines | 009, 015, 016, 017, 022, 023 |
| FR-R03G2302-011 typed refusals `r3-g23.solver` | 007, 008 |
| FR-R03G2302-012 R03-F07 parts, `PuzzleValidator` | 006, 015, 016 |
| FR-R03G2302-013 R03-G23-01 files and VisualCore unchanged, 27 pins | 001, 019, 022, 025 |
| FR-R03G2302-014 group move c → a, one edit, mirrors | 004, 026, 027, 028 |
| SC-R03G2302-001 24-row table, breadth-first count, seeded split, worst and wide | 005, 006, 008, 009, 022 |
| SC-R03G2302-002 plain enumeration count; reach on 23 of 24 | 005, 006, 010, 022 |
| SC-R03G2302-003 13 boundaries, 11 refusals, accepted board, default, worst, wide | 006, 008, 009, 019, 023 |
| SC-R03G2302-004 certificates, 6 (+1) tampered, worst nil by arithmetic | 009, 010, 011, 012 |
| SC-R03G2302-005 contrast reasons 100 %, commit on 8 | 013, 014 |
| SC-R03G2302-006 digest on 3 runtimes, RECORD, 8 probe lines, 11 reasons | 015, 017, 022, 023, 029 |
| SC-R03G2302-007 `PuzzleValidator` on 7 levels | 006 |
| SC-R03G2302-008 counterexamples, 27 pins, 10 files, VisualCore unchanged | 001, 006, 010, 011, 019, 022, 025, 029 |
| SC-R03G2302-009 documented-decls 110 → 140 | 001, 002, 020 |
| SC-R03G2302-010 mirrors within 540 s, filters after the move | 004, 026, 027, 028 |

| Story | Tasks |
|---|---|
| Foundational (shared test fixtures) | 005 |
| US1 shortest checkable witness (P1) | 006, 007 (verified by 011, 012) |
| US2 bounded, sound, fails closed (P1) | 007, 008, 009, 019 |
| US3 proven uniqueness, impossibility, strandedness (P1) | 010, 011, 012 |
| US4 rejection case (P1) | 007 (contrast), 013, 014 |
| US5 replay digest (P2) | 015, 016, 017, 022 (pin), 023, 029 |
| Cross-cutting | 001 … 004, 018, 020, 021, 024 … 028, 030 … 035 |

Run-checks (31, plan.md rows 1 … 31): `baseline`, `baseline-head`, `documented-decls-before` (T-001);
`ci-mirror-a-before` (T-004); `build` (T-018); `g2301-unchanged`, `no-private-search`, `no-judgement-memo` (T-019);
`documented-decls`, `documented-api` (T-020); `type-check-scan` (T-021); `host-core`, `host-core-r2`, `host-core-r3`
(T-022); `probe` (T-023); `api`, `vc-unchanged` (T-025); `ci-move` (T-026); `ci-mirror-c`, `ci-mirror-a` (T-027);
`ci-read` (T-028); `core-27`, `core-26` (T-029); `reference-1`, `reference-2` (T-030); `script-tests-a`, `-b`, `-c`
(T-031); `docs` (T-032); `pin-set`, `catalog` (T-035).

## Points for analyze (2026-12-26, tasks step)

- F1 `api` count: spec §Lessons and §Exit gates, plan row 17, research §0 and quickstart say "public declarations:
  6512" today; R03-G17-04's lift (`c5bd6e3c7`) has landed, so the expected line is 6513 (6,514 baseline lines). T-025
  states 6513; the other documents should say so, with the rule unchanged (this gate adds no line).
- F2 Clock helper: the contract names no helper for the printed milliseconds, but both the probe (D) and the worst
  suite (C) print times. Proposed: one `static func milliseconds(_ duration: Duration) -> Int64` in
  `AuroraGeodeSolverProbeTests` (D), called by the worst suite (C2), added to contracts/solver.md §Tests and the frozen
  list at T-002; alternative: each suite converts inline (no shared name).
- F3 `pin-set` placement: run once, at the close (T-035, after converge), as R03-G22-02 executed it, so the 31 names
  hold; the pin itself is proven at T-022 by `host-core-r3`.
- F4 `ci-mirror-a-before` sits in Phase 1 (plan Install and ordering step 2: before the install, while the agents
  draft), not inside the Phase 9 window; it reads group a's filter only and is not restricted by R03-G17-04's A7.
- F5 The `ci.yml` window against R03-G17-04: its install window (opened at its T-006) has open install steps (T-009,
  T-021, T-028); T-018's quiet point is read as "no foreign uncommitted file under `Packages` and no foreign build
  running", since a window held open across many tasks would otherwise block the install indefinitely.
- F6 Assertions beyond the contract's table, taken from spec §Counterexamples (SC-008, "reported exactly as written")
  and the play rule: cx-detour's 667 settings within 3 edits, none solving, its play, and `verify` true at budget 4
  (T-006); cx-flag's `certified:` count 0 and its played commit (T-006); cx-boxed's reach of the start and 7 turns
  (T-010). The contract's test rows should name them.
- F7 The mirror fallback past 459 s (T-027) and the 30 s split rule (§The 30 s line) add conditional run-check names
  (`ci-mirror-d`, `ci-mirror-e`, `ci-mirror-a-rN`, `host-core-rN`) that are not among plan's 31 rows; they run only if
  their trigger fires.
- F8 T-031 gives each script-test run-check `--timeout 900` (run-check's option, before `--`; its default is 600 s,
  `scripts/migration_ledger.py:836`); the argvs are plan rows 26 … 28 unchanged, which do not mention the option.

## Analyze amendments (2026-12-26)

`/speckit-analyze` cross-checked spec, plan, research, data-model, contracts/solver.md, quickstart, tasks and the
checklists against the committed code (`AuroraGeode/Core`, `AuroraGeode/CoreTests`, `VisualCoreSimulation`),
`Packages/ExperiencesRound03/Package.swift`, `.github/workflows/ci.yml`, R03-G17-04's tasks.md, git history at HEAD
`b6bd87fef` and constitution 2.0.0. 1 high, 8 medium and 13 low findings, each resolved in the documents below or kept
with a reason; the tasks draft's points F1 … F8 are settled as A2, A3, A4, A5, A6, A7, A8 and A11. No critical finding.
No task box is ticked by this step, no declaration line of the contract changed (the clock helper is internal test
code; the count stays 140), and no shader, GLSL or renderer file is touched by this gate.

| ID | Severity | Finding | Resolution |
|---|---|---|---|
| A1 | HIGH | Phase 9 window: the branch "T-026 … T-027 before R03-G17-04's T-024 if its window has not started" is closed. R03-G17-04's scene install (its T-021) is committed in `c1b2ce99d`, so its A7 (no other gate's group-c mirror until its T-025) holds now, and its scene suites (`PhotonOrchardSceneTests`) run in group c's `PhotonOrchard` filter. A `ci-mirror-c` before its move would break A7 and would include those suites, which the plan's 428 s estimate does not; the estimates (428 s, 360 … 380 s, 271 … 276 s) assumed the plan-time tree | T-026 … T-027 run only after R03-G17-04's T-024 … T-025 are ticked (T-029 … T-031 and the T-032 drafts go first; the solver commit is still pushed only with the move commit after T-027). Expected after both moves: group c 9 names, about 340 … 390 s (R03-G17-04's estimate 367 … 415 s less 26.8 s); group a 8 names, about 330 … 350 s. Phase 9 intro, T-026, T-027 (argvs shown with `PhotonOrchard` in group a), plan Install step 6, rows 22 and 23 (argvs and notes), §CI group timing, research §0 (dated re-read) and S14, spec §Lessons (CI group c), quickstart §The group move |
| A2 | MEDIUM | F1: the `api` expectation read "public declarations: 6512" in spec §Lessons and §Exit gates, plan row 17, research §0 and quickstart; R03-G17-04's lift `c5bd6e3c7` added `MeshOutline.hueGlyph` (VisualCoreScenes) | 6513 everywhere (6,514 baseline lines; `check_public_api.py`'s scan reads 6513 at `b6bd87fef`); the rule is unchanged (this gate adds no line); 6512 kept only as the specify/plan reading. T-025 already said 6513 |
| A3 | MEDIUM | F2: both the probe (D) and the worst suite (C) print milliseconds, but the contract named no helper; T-002, T-003, T-009 and T-017 pointed at "the clock helper of F2" | Added: `static func milliseconds(_ duration: Duration) -> Int64` in `AuroraGeodeSolverProbeTests` (D; whole milliseconds, truncated; R03-G22-02's executed form), called by the worst suite as `AuroraGeodeSolverProbeTests.milliseconds(_:)`; in contracts/solver.md §Tests and §Frozen names, the frozen list here, plan §File ownership, research S9, T-002, T-009, T-017. Rejected: inline conversions (two copies of one rule). Internal test code: 140 unchanged |
| A4 | MEDIUM | F3: plan Install step 5 ran rows 5 … 16 before the solver commit (row 16 is `pin-set`) and quickstart ran `pin-set` "after the pin"; tasks run it once at T-035 | Once, at the close after converge, before `catalog` (as R03-G22-02 executed it); the pin itself is proven by `host-core-r3` (T-022). Plan steps 5 and 7 and row 16, quickstart §After the install and §Closing rows |
| A5 | LOW | F4: `ci-mirror-a-before` sits in Phase 1 (plan step 2) although the move waits for R03-G17-04 (A1), so `PhotonOrchard` will usually join group a between T-004 and T-026 | Kept in Phase 1 (group a only; A7 concerns group c). T-026's dated comment names T-004's seconds and, when `PhotonOrchard` joined after it, R03-G17-04's `ci-mirror-a` seconds; T-004, T-026, plan step 6, research S14 |
| A6 | MEDIUM | F5: §No lift window and T-018 required that "no other gate's install window is open, R03-G17-04's included" and listed its open install steps as T-009, T-021, T-028; T-009 … T-022 are committed (`c1b2ce99d`), its T-023 (probe phase 2) and T-028 (experience) remain, so the window can stay open for many tasks | The quiet point is a moment: the `pgrep` prints nothing, no foreign chain, script-test run or build is running and no foreign uncommitted file lies under `Packages` (which defers the install and is named in the tick); R03-G17-04's window may stay open. §No lift window, T-018, plan Install step 4 (its stale "proposes a lift" text replaced), research §0 |
| A7 | MEDIUM | F6: T-006 and T-010 assert values from spec §Counterexamples that the contract's rows 11 … 13 did not name (cx-boxed's reach of the start and 7 turns and its two solving settings; cx-detour's played edits, the 667 settings within 3 edits and `verify` at budget 4; cx-flag's played commit and the `certified:` count 0) | contracts/solver.md rows 11, 12 and 13 now name every assertion of T-006 and T-010 (no test added; counts 23 / 2 / 12 / 3 stand) |
| A8 | LOW | F7: conditional run-checks (`ci-mirror-d`, `ci-mirror-e`, `ci-mirror-a-rN` past 459 s; `host-core-rN` for the 30 s split, a test added at T-024, converge; `-rN` reruns) are outside plan's 31 rows, and plan §CI group timing called them "rows" | Plan §Compile and test plan gains a "Conditional run-checks" note (each named in the tick that runs it; the 31 planned names unchanged); §CI group timing says "conditional run-checks"; the Evidence rule above names them |
| A9 | MEDIUM | FR-010 and spec §Lessons said "a non-failing probe MUST print" all eight lines, but `worst-ms` and `worst-work` come from the worst suite, which asserts its search (amendment P1) | FR-010 and §Lessons say the `probe` run prints them: six from the non-failing probe suite, two from the worst suite; spec analyze amendment N3 records the reading |
| A10 | MEDIUM | Wide's budget in `sharedStepsNeverRefuseBeyondTheBudget` and `levelStartsAreNeverTrivial` ("the 24 and wide") was unstated while §Test time said wide "runs only at 10,000 (in `wideLevelIsUndecidedAtTenThousand` and the probe)": a third 10,000 search would add about 3 … 8 s to the solver suite near the 30 s line | `sharedStepsNeverRefuseBeyondTheBudget` reads wide through `searched` at budget 1,000 only (`undecided(work: 1000)`, `search` non-nil and unfinished by the shared budget rule, `ProductRefutation.swift:132`, `walk` nil); `levelStartsAreNeverTrivial` judges wide's start without a search. §Test time, T-008, contract rows 17 and 19, research S13 |
| A11 | LOW | F8: T-031 gives each script-test run-check `--timeout 900` (run-check's own option before `--`, default 600 s, `scripts/migration_ledger.py:836`), which plan rows 26 … 28, the spec's exit table and quickstart did not mention | Kept as T-031 writes it (the argvs stay plan's); plan rows 26 … 28, spec §Exit gates and quickstart §Closing rows name the option |
| A12 | MEDIUM | §Commits put the ticks of T-005 … T-022 in the solver commit (T-009 and T-017 included) and "T-017 with T-023", while T-022 listed T-005 … T-016 and T-023 ticks T-009, T-017 and T-023 after `probe` | One list: the solver commit carries T-002, T-003, T-005 … T-008, T-010 … T-016 and T-018 … T-022; T-009 and T-017 are ticked with T-023 (their evidence includes `probe`); §Commits and T-022 |
| A13 | LOW | spec §Lessons said the contract "is compiled at the tasks step … before tasks.md is written"; the plan compiled the two Core files (research §1) and T-002, an implement step, compiles them with the test-side API | §Lessons states both compiles (plan: Core files; T-002: with the fixture API, before any agent drafts) |
| A14 | LOW | plan cited `Package.swift:93`, `:127 … 135`, `:130`, `:135`; `c1b2ce99d` (R03-G17-04) added 15 lines | `:95`, `:129 … 137`, `:132`, `:137` at `b6bd87fef`, the plan-time lines kept as such; research §0 re-read. No `Package.swift` edit by this gate |
| A15 | LOW | "`firstViolation` nil exactly when `physicalJudge` is `solved`; 0 for a collision …" over all 38,232 full vectors (collisions included) reads as a biconditional that a physically solving collision vector would break | 0 exactly for a collision; on every other vector nil exactly when solved, 1 when dark, 2 when stray (as spec clarify Q2 orders it); T-008 and contract row 9 |
| A16 | LOW | Contract replay row 3 listed the model digests as if asserted (T-015: printed; the relations asserted) and row 7 listed cx-detour and cx-flag (tests 6 and 11) and omitted the s1-step-first order that verifies true | Row 3: variant differs, empty equals the chain of the start fingerprint, model values printed, never `checkPin`; row 7: the three tampered copies with their failing steps and preconditions, plus the untampered reorder (amendment P2) |
| A17 | LOW | SC-004 counts 6 corrupted certificates; T-011 and contract row 9 test a seventh (the empty certificate, `incomplete`); the requirement map says "6 (+1)" | SC-004 names the seventh as an added case; the 6 of 6 criterion stands |
| A18 | LOW | Two clarify records read against later decisions: clarify answer 1 puts the move "in this gate's commit that adds the solver suites" (tasks: its own commit after the solver commit, so `ci-move` shows `ci.yml` alone); clarify Q12 runs worst "at the default budget" (amendment P1: 10,000) | Records not rewritten; spec "Amendments 2026-12-26 (analyze)" N1 and N2 give the readings |
| A19 | LOW | plan Install step 6 put the dated comment "directly above group a's `name:` line" (there is none) and step 4 still described R03-G17-04's lift as proposed | "directly above group a's `- group: a` line (`:291`)", as T-026 and research S14; step 4 names the committed lift and scene (A6) |
| A20 | LOW | Frozen list: `.overlap` written without its label, `.size` without its payload, `successors` without its signature, `line(_:)` missing (contract had it), plan's list without `judgeText(_:_:certified:)` | `.size(String)`, `.overlap(entry:)`, `successors(_:_:) -> [AuroraGeodeSetting]` :417, `line(_:) -> String` :365 here, in plan §File ownership and in contract §Committed test fixtures; plan adds `judgeText(_:_:certified:) -> String` :360 (all read from `AuroraGeodeTestFixtures.swift` and `ProductRefutation.swift:166 … 178`) |
| A21 | LOW | RECORD rule: the pin helper also prints `PROBE replay-digest-model <hex>` (T-015), which shares the prefix but was not listed among the lines the exact pattern excludes | Listed beside `-action7-a3` and `-empty`; the pattern `^PROBE replay-digest [0-9a-f]{64}$` is unchanged |
| A22 | LOW | Faster-gates rule (CLAUDE.md rule 7: iOS 26 and the reference regression only at X gates; rule 13 asks the reference only for a VisualCore change) against `core-26`, `reference-1` and `reference-2` in a phase gate without a VisualCore change | Kept with the reason recorded in plan Constitution II-a and research S16: the round-three solver-gate standard (every R03-G01-02 … R03-G22-02 ran them), SC-006's three-runtime digest and the invocation's evidence on `sim-27.2` and `sim-26.5`; package tests only, no app or interface pass on iOS 26 |

Checked without finding (2026-12-26, HEAD `b6bd87fef`): identity `r03-g23.aurora-geode`, premium, code R03-G23
(`docs/catalog/experience-catalog.json`), no `docs/apps/` manifest naming it; `Package.swift` platforms iOS 26.0 and
macOS 15.0 (`:14`), evidence on `sim-27.2` and `sim-26.5`; `ProductRefutation.swift` `RefutationEntry` :10,
`ProductRefutation` :21, `ProductSearchError` :44 (`domain(index:)`, `variables(Int)`, `budget(Int)`,
`keepLimit(Int)`), `ProductSearchOutcome` :67 (`work`, `finished`, `solutionCount`, `refutation`), `ProductSearch` :80,
`maxVariables` :82, `run` :104 (unfinished at `work >= budget`, :132), `RefutationError` :166, `RefutationChecker` :195,
`verify` :211; `PuzzleShortestPath.swift` `ShortestPathError` :11 (one case, `budget(Int)`), `ShortestPathOutcome` :27,
`search` :63, :114 … 118; `PuzzleContrast.first` :22 (returns `(move:, reason:)?`); `PuzzleReplay.digest` :24,
`replayed` :49; `FingerprintChain` :8; `PuzzleValidator.certify` :26; `PuzzleLevel.init` :35; `FairnessBudget.init`
`PuzzleRules.swift:53`; `ReasonCodedError` :8; `LevelWitness` :58; VisualCoreSimulation last changed in `73db5de29`;
every `AuroraGeodeLevel.swift`, `AuroraGeodeCrystal.swift`, `AuroraGeodePlay.swift` and `AuroraGeodePuzzle.swift` line
the artifacts cite (among them `maxSide` :171, `compassCount` :175, `maxBudget` :179, `locked` :206,
`certifiedImpossible` :212, init :219 … 221, `startSolved` :254 … 256, `sourceCount` :328, `freeSources` :334,
`startSetting` :342; `isInterior` :153, `physicalJudge` :202, `moves` :213, `domainSizes` :266, `firstViolation` :296,
`violates` :306, `sourceID` :313, `stepTarget` :523, `violations` :556 … 597; `AuroraGeodeAction` :31 with
`turn(source:aim:tick:)` and `step(source:direction:tick:)`, `ActionRejected` :56 with 11 reasons and the cues of the
replay list, `fingerprint` :203, `apply` :219, `committedOutcome` :325 … 332, `spend` :336 … 341; `AuroraGeodePuzzle`
:18, `rulesID` :26, `isSolved` :57); every `AuroraGeodeTestFixtures.swift` line of the frozen list; 70 `@Test` (12 + 18
+ 14 + 19 + 7) and 10 `checkPin` call sites; `AuroraGeodeError.reasonCode` :80 and `AuroraGeodeLevel.maxBudget` the
only existing lines the new public lines collide with (scan: 110 declarations, 0 undocumented; `public let reason:
Reason` differs from the contrast's `reason`), so 110 + 32 − 2 = 140; `ci.yml` :279, :286, :291, :292 (4 names), :304,
:311, :312 (13 names), :323 … 324, last commit `d8af791d7`; `git diff --stat 2f56ad1ab HEAD` over the module and
VisualCoreSimulation and `git diff --stat 25951945f HEAD` over the six `vc-unchanged` paths empty; README R03-G23 row
134 and the foreign hunks at 121 and 144 … 145; `docs/automatedtesting.md` "Last updated" line 8; the model values
cross-checked by arithmetic (work column 14,655; 840,465; 425,745; 397,550,497; 13 boundaries; 11 refusals; 17 / 6 / 1
verdicts; 8 contrast-commit levels; 15 verifying witnesses; 23 + 2 + 12 + 3 = 40 new tests, 110 in 9 suites); every
FR and SC maps to at least one task. No shader is changed in this gate.

## Reconcile amendments (2026-12-26)

T-R03G2302-033 read contracts/solver.md, data-model.md, plan.md, research.md and quickstart.md against the installed
code (the solver commit `0135a624e`: `AuroraGeodeSolver.swift`, `AuroraGeodeReplay.swift` and the four test files,
at the time unchanged since), the move commit `bfb3a760a`, the 27 check records of this gate and their logs. The step
changed one source comment (R14), checked by `build-r2`, `documented-decls-r2`, `documented-api-r2` and
`host-core-r4` (all exit 0); the declarations, labels, `throws(…)`,
optionality and return types of the contract are the installed ones (`documented-decls` 140, undocumented 0).

- R1 contracts/solver.md intro: "Proposals until installed" → as installed in `0135a624e`, with each file's line count,
  the installed line number of every public, internal and private declaration and of every fixture, suite and test,
  and the agents as executed (B solver; C solver tests and worst suite; D replay, replay tests and probe; C and D not
  split; the lead edited one line, the pin). The test files import `Foundation` as well.
- R2 contracts/solver.md §Tests: the suites' test counts as logged ("110 tests in 9 suites" in `host-core` ×3,
  `core-27`, `core-26` and the Aurora Geode bundle of `ci-mirror-a`; `probe` "5 tests in 2 suites") and their end
  times; every model value held on the first run.
- R3 contracts/solver.md §AuroraGeodeReplayTests: `pinnedReplayDigest` shows the pinned
  `daf06bf548e0a05f75d1390edb2b4f2c828ec817bf1fbb5585e1747d4c77edaa` (was "RECORD"); added the installed
  `modelReplayDigest` (same value), `AuroraGeodeReplayScript.table`, `actionSevenAimThree()` and `fields(_:)`,
  `verifyingIDs`, `contrastCommitIDs`, the private `enum ReplayLevels` (the file's only level loader) and the test
  order in the file; `replayDigestIsPinned` described as installed (prints `PROBE replay-digest` and `PROBE
  replay-digest-model`; a pin that is no digest must be a capital-letter placeholder word).
- R4 contracts/solver.md test rows, as the installed assertions: solver 3 (the 11 refusals listed), 6 (certificate and
  count equal to the level's own witness), 15 (the `PuzzleLevel` and `FairnessBudget` arguments, verdict, shortest,
  solved states), 16 (73 interior points, 592 nodes per live prefix), 20 (the played fx-small and locked witnesses,
  works 2,366 and 197), 23 (see R6); replay 1 (start, the 11 reasons once each, the cue order, the end setting), 3 and
  4 (the printed "agrees" lines), 5 (25 fingerprints, repeats on refusal, restart, undo, redo), 8 (entry counts), 10
  (18 contrasts judged), 11 (cx-detour's three accepted edits, cx-flag's replay and judgement), 12 (the edits and
  work); probe (`PROBE error`, the helper `work(_:)`, the eight printed values of `probe`); worst 1 (the printed
  `worst-ms` of every run).
- R5 contracts/solver.md §Behaviour `isBoard`: a locked index is compared only when it is at least 0 and below both the
  stored and the given source count, as the code checks (`AuroraGeodeSolver.swift:274 … 277`).
- R6 cannot-fire row 11 (plan §Reasons that cannot fire, contract solver row 23): the case is a `stranded` result from
  a budget stop; reachable ≤ the rest, equal at cx-boxed's budget 89 (walk `exhausted(explored: 8)` with rest 8), as
  research §Tuning recorded at implement. The plan's "reachable count reaches the rest" and the contract's "reachable
  8 < rest" at 89 did not match the code or the test; the test asserts 88 `undecided` (walk `unfinished(7)`), 89
  `stranded` with reachable 8 ≤ 8, and 8 below the rest at the default budget.
- R7 contracts/solver.md §Committed signatures and §Frozen names: the calls as the tests make them (`PuzzleLevel`
  without `seed:`, `FairnessBudget(… maxBranching: 64, nodeBudget: FairnessBudget.maxNodes)`, `PuzzleCertificate`,
  `FingerprintChain.digest(_:)`, `ProductRefutation(domainSizes:entries:)`); every frozen name installed as listed;
  the file-local helpers beyond the list named.
- R8 data-model.md: "Proposals until installed" → as installed; `stranded`'s reachable ≤ the walk's budget;
  `searched`'s nil cases; measured worst and wide times; the largest kept certificate (cx-detour 1,741) and walk
  (fx-small 1,573); the 16 fingerprints held; the four digests reproduced (one pinned, three printed with "agrees");
  `ReplayLevels` and `AuroraGeodeReplayScript.table`.
- R9 plan.md: the header's "is a proposal" → as installed (`0135a624e`, `bfb3a760a`); Testing "four new suites
  proposed" → installed, counts as logged; Performance Goals and Memory budget with the printed and arithmetic
  figures; the source tree "proposed" → as installed with line counts; agents as executed; Install step 6 as executed
  (comment below R03-G17-04's, three `-U0` hunks, solver commit pushed before the move commit); rows 4, 9, 17, 19, 22
  and 23 with the argv as run and the measured readings; §CI group timing measured; residual risk and rollback with
  the commit ids. `api` 6513 stands (A2); group a 379.7 s and group c 350.2 s re-checked against the logs.
- R10 plan.md row 19 and quickstart §The group move: "two hunks" (amendment P5) → three hunks under `git show -U0`
  (comment `:292 … 294`, group a's filter `:296`, group c's filter `:316`): the unchanged `- group: a` line `:295`
  splits the comment from group a's filter. `ci-move` passed as planned (`ci.yml` alone, 5 insertions, 2 deletions).
- R11 plan.md row 4 and quickstart §Group a before the move: the argv as run carried 5 names (`PhotonOrchard`
  included, `ci.yml:293`), 276.3 s.
- R12 research.md §1: the installed state (build with no fix, every first line unchanged, `@Suite` on each suite,
  `Foundation` imported). §Tuning completed with every item T-032 lists: model values held, the pin against
  `daf06bf5…`, the three printed digests, each new suite's duration in every log, the `fx-small-ms`, `wide-ms`,
  `worst-ms` values of every run, the 30 s line (no class above it, no split), `documented-decls`, `api`, the
  certificate and walk memory by arithmetic, the three mirrors against S14's estimates (group a 29.7 s above its
  estimate, the moved bundles 31.7 s, the common bundles 335.7 s against 267.8 s) and the CI run ids as read at 09:35
  UTC (`51924954985` queued with group a `success`, `51926387501` and `51926748111` cancelled with no job,
  `51928864961` pending; T-028 still open).
- R13 quickstart.md: "Proposals until installed" → as executed, with each section's readings as run (baseline,
  install and pin, probe lines, `documented-decls`, `api`, the move, both mirrors, simulators, reference regression
  and script tests); "Using the solver (proposal)" → an illustration with the installed tests' values.
- R14 Test file headers: no "RECORD" or "not yet confirmed" wording in any of the four new test files. One doc comment
  (not a header) still describes the pre-pin state: `AuroraGeodeReplayTests.swift:234 … 236` ("…; until then the
  placeholder word, under which ``replayDigestIsPinned()`` only prints the computed value"), above the pinned value
  at `:237`; the lead rewrote it in `716cef225` (checked by `build-r2`, `documented-decls-r2`, `documented-api-r2`
  and `host-core-r4`, exit 0 each).

## Phase 14: Convergence

Appended by `/speckit-converge` round 1 (2026-12-26, HEAD `716cef225`): one medium and four low gaps against the
installed code, the 32 check records and their logs. Every FR, SC, acceptance scenario, counterexample and
cannot-fire row is covered; the pin equals the logged digest in all eight logs that print it.

- [X] T-R03G2302-036 (lead) Spec cannot-fire row 11 (`spec.md:820`) says a `stranded` result whose reachable count
  "reaches the rest of the budget" cannot occur, but cx-boxed at 89 is stranded with reachable 8 = rest 8 (R6;
  `AuroraGeodeSolverTests.swift:967 … 974`). Reword the row as plan row 11 states it (a `stranded` result from a
  budget stop; reachable ≤ the rest, equal when exactly the rest's settings fill the queue) and add a dated reading
  C1 under a new "Amendments 2026-12-26 (converge)" heading after N3. Expected: the old wording absent; docs exit 0.
  Check: `--name spec-row-11 -- git grep --no-index -L 'reaches the rest of the budget' --
  specs/r03-g23-02-deterministic-solver-proof-and-repl/spec.md`; `--name docs-r2 -- python3
  scripts/validate_docs.py`. Refs: spec §Impossible states row 11; plan row 11; tasks R6; FR-R03G2302-006
  (contradicts). — Verified 2026-12-26: spec cannot-fire row 11 reworded (a stranded result from a budget stop; reachable ≤ the rest, equal for cx-boxed at 89) with converge amendment C1; spec-row-11 and docs-r2 exit 0
- [X] T-R03G2302-037 (lead) Reconcile wording against `716cef225`. In contracts/solver.md (intro `:6 … 7`, `:16 …
  17`) and plan.md `:270`, state that `716cef225` also rewrote the pin's doc comment
  (`AuroraGeodeReplayTests.swift:234 … 236`; 841 lines). In this file, make the Reconcile preamble name the
  `build-r2`, `documented-decls-r2`, `documented-api-r2` and `host-core-r4` runs; R14 records the fix, as the T-033
  tick does. T-028's Expected reads: `success` for the first completed run whose head contains `bfb3a760a` (no run
  has it as head; `51926387501` cancelled). Expected: the stale phrases absent; docs exit 0. Check: `--name
  reconcile-wording -- git grep --no-index -L -e 'and unchanged since' -e 'are unchanged since' -e 'the lead edited
  one line' -- specs/r03-g23-02-deterministic-solver-proof-and-repl/contracts/solver.md
  specs/r03-g23-02-deterministic-solver-proof-and-repl/plan.md`; `--name docs-r3 -- python3
  scripts/validate_docs.py`. Refs: T-R03G2302-033 (R1, R9, R14); T-R03G2302-028; spec §Exit gates (contradicts). — Verified 2026-12-26: contract intro and agents paragraph, plan file note name 716cef225's pin-comment rewrite; Reconcile preamble and R14 name build-r2, documented-decls-r2, documented-api-r2, host-core-r4; T-028 Expected reads the first completed run containing bfb3a760a; reconcile-wording and docs-r3 exit 0
- [X] T-R03G2302-038 (lead, or one agent with the lead retesting) Assertions inside existing tests; counts stay
  23 / 2 / 12 / 3 and 110:
  - in `certificatesProveTheirCounts`, assert `deadEnds` per constraint (0, 1, 2) for the 15 levels whose model
    row lists them: fx-small 64/568/78, cx-opposite 0/80/0, cx-spill 0/77/3, cx-collide 168/1,512/59,
    solo 0/148/3, locked 8/142/1, plain 16/106/90, bevels 0/183/0, tight 0/68/3, cx-boxed 24/39/7,
    cx-detour 312/1,290/133, cx-flag 8/142/1, sf-01 80/719/71, sf-02 8/56/0 and sf-05 0/136/0
    (the table `spec.md:686 … 697`, `:744 … 748`; dead ends + solutions = entries in each row);
  - in `tamperedWitnessesDoNotVerify`, a fourth copy with target `3.1/3,3.1/5`: `isBoard` false asserted as its
    precondition, `verify` false (FR-009 step 1).
  Then update the contract's replay rows 7 and 8 and research §Tuning. Expected: exit 0 each; 110 tests in 9 suites;
  no long-expression warning in an Aurora Geode file. Check: `--name build-r3 -- timeout 540 swift build
  --package-path Packages/ExperiencesRound03 --build-tests`; `--name type-check-scan-r2 -- timeout 540 swift build
  --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend
  -Xswiftc -warn-long-expression-type-checking=100`; `--name documented-api-r3 -- python3
  scripts/check_documented_api.py --sources Packages/ExperiencesRound03/AuroraGeode`; `--name host-core-r5 --
  timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCoreTests`; `--name docs-r4
  -- python3 scripts/validate_docs.py`. Refs: SC-R03G2302-001, 004; FR-R03G2302-009; spec §Model predictions
  (partial). — Verified 2026-12-26: certificatesProveTheirCounts asserts the dead ends per constraint of the 15 listed levels (each with dead ends + solutions = entries); tamperedWitnessesDoNotVerify adds the 3.1/3,3.1/5 copy (isBoard false, verify false); counts unchanged; build-r3, type-check-scan-r2 (no Aurora Geode warning), documented-api-r3, host-core-r5 (110 tests in 9 suites, 20.0 s, pin digest printed) and docs-r4, docs-r5 exit 0; contract rows 7, 8 and research §Tuning updated
