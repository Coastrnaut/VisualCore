# Tasks: R03-G21-02 — Phase Garden: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/solver.md](contracts/solver.md), [quickstart.md](quickstart.md), [checklists/solver.md](checklists/solver.md)

**Format**: `T-R03G2102-### [P?] [US?] (owner) Description` — `[P]` runs in parallel (different files, no open
dependency); `[USn]` names the user story of spec.md; the owner is the lead or agent A … D (plan §File ownership).

**Device work waits for ImplementationLock-100.** This feature is pure CPU logic (spec §Canonical overrides:
device-only items none, owner-only items none). No task here installs, launches or tests anything on a physical
device; `python3 scripts/migration_ledger.py guard-device` stays closed until ImplementationLock-100 is recorded, and
any later device observation of this solver is tagged for after it (D1 → D2 → D3).

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G21-02 --name <check> -- <argv>`, argument
  lists only (no `bash -c`, no `python3 -c`, no pipe; the `|` inside a `--filter` value is regular-expression
  alternation in one argument), relative paths only (never an absolute or scratchpad path in an argv) and a new name
  for every run (the next free `-rN` of its stem after a failure or a change; planned names never take a `-rN`
  suffix but the RECORD runs `host-core-r2` and `host-core-r3`). The 33 names and argvs are plan.md §Compile and test
  plan; each task writes its argvs out in full after "Check:". Every run stays under 540 s (`timeout 540` or
  `--max-seconds`); a run that nears it is split by whole test classes into `<check>-a` and `<check>-b`.
- **Ticks:** a task is ticked only on a run-check whose recorded `exit=` reads 0, read before the tick (never chained
  after a run-check unread); an agent's report is never evidence. The tick line cites the date, the check name and
  `exit=0`, and copies every count as the log prints it ("Test run with N tests in M suites", "public declarations:
  N; undocumented: M", a `PROBE` line). A check that failed keeps its record and is named in the tick with the fix;
  the cited run is the first exit-0 run after the fix. No run-check, tick or ledger write while the script tests of
  this or another gate run.
- **Commits:** commit after each task with explicit paths (never `git commit -a`; `tick_task` is given the task's
  paths) and no trailers. Two code commits, in this order (plan §Rollback reverts them in reverse):
  - **The lift commit** (T-003 … T-005): `CheapestDialSearch.swift`, `CheapestDialSearchUnitTests.swift`, the one
    added line of `docs/api/visualcore-public-api.txt` (`check_public_api.py --update`), the
    `Packages/VisualCore/README.md` hunk and the ticks, together (lesson "API baseline with the source push").
  - **The solver commit** (made at the end of T-020, after the working-tree scans T-017 … T-019): the five Phase
    Garden files with the pinned digest, research §Tuning so far and the ticks of T-006 … T-014 and T-016 … T-020.
    T-015 with T-021 (after `probe`) and T-022 are then committed each with its tick.
  - Push in batches (every gate or about 30 minutes) after `python3 scripts/prepush_scan.py` passes; the lift commit
    is pushed with its baseline line, never before it.
  - **Shared files:** `README.md`, `docs/automatedtesting.md`, `Packages/VisualCore/README.md` and
    `docs/api/visualcore-public-api.txt` may hold other gates' uncommitted hunks (at tasks time `README.md` is
    modified in the working tree by another gate). Before a stage, read `git diff -- <file>` and stage only this
    gate's hunks (`git diff -U0 -- <file>` cut to the own hunks, then `git apply --cached --unidiff-zero`); never `git
    add` such a file whole when a foreign hunk is present. `.build/` and `.build-typecheck/` are git-ignored and never
    staged; other gates' untracked check records are never staged here.
- **Install windows** (plan §Install windows and ordering; research S2). Every build of
  `Packages/ExperiencesRound03` compiles VisualCoreSimulation, so:
  - **Window 1, the lift** (T-005): the drafted `CheapestDialSearch.swift`, `CheapestDialSearchUnitTests.swift`, the
    baseline line and the VisualCore README row are copied in together, only while `pgrep -fl
    'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing and no other gate's chain or script-test run is
    in progress. It never overlaps R03-G16-04's work: at tasks time that gate is implementing scene files in
    `Packages/ExperiencesRound03/ColorVaults` (its lift window closed with `90691537f`), so its open edits and runs are
    read first (`git status --short Packages`, the `pgrep` above) and the window waits for a quiet point between its
    tasks. This lift lands second: `--update` writes 6,512 declarations (6,513 file lines) on a baseline that already
    holds R03-G16-04's `Mesh.sectorRing` line, and this gate's numstat is +1 / −0.
  - **Window 2, Phase Garden** (T-016): after the lift commit, under the same rule, the two sources and three test
    files into `PG/Core` and `PG/CoreTests`.
  - Nothing is edited in the working tree while a run compiles it; agents draft in scratchpad copies (lesson "no
    source edits during a chain"). A foreign uncommitted source under `Packages/ExperiencesRound03` compiles with
    every round-three build; it is named in the tick of any build it breaks, never edited here.
- **Ownership** (plan §File ownership; one writer per file; at most ten agents; agents never build, run `swift test`,
  commit or push):
  - Lead: installs every agent file; `CheapestDialSearch.swift` (installs A's draft),
    `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md`, `README.md`, `docs/automatedtesting.md`,
    the spec documents, the digest pin (one line of D's replay test file, after installation), every run, pin, tick,
    commit and push. No `Package.swift` or R03-G21-01 file is edited. `ci.yml` is not edited unless `ci-mirror-c`
    exceeds 459 s; then only the group move of T-025 (one rule in spec, research S14, plan and here).
  - Agent A: a scratchpad draft of `VCS/CheapestDialSearch.swift` (the in-place doc rewording and the appended
    overload) and `VCT/CheapestDialSearchUnitTests.swift`.
  - Agent B: `PG/Core/PhaseGardenSolver.swift` (with the additive `PhaseGardenPuzzle.isBoard` extension); calls A's
    overload by its contract, never a copy.
  - Agent C: `PG/CoreTests/PhaseGardenSolverTests.swift` with the shared `BloomModelRow` and `enum
    BloomSolverFixtures`.
  - Agent D: `PG/Core/PhaseGardenReplay.swift`, `PG/CoreTests/PhaseGardenReplayTests.swift` (with `enum
    BloomReplayScript`), `PG/CoreTests/PhaseGardenSolverProbeTests.swift`; uses C's `BloomSolverFixtures` and
    R03-G21-01's `PhaseGardenFixtures` and `IndependentGarden`, never a second enumeration or fixture copy.
  - An agent's ownership ends at installation; afterwards the lead edits the file.
- **Frozen name list** (T-002; R03-G18-03 T-021 lesson): before the agents start, the lead hands each the same list,
  each name with `static let` / `static func` / `init` / member, argument labels, `throws(…)`, optionality and return
  type: the overload `CheapestDialSearch.run(sizes:start:budget:keepLimit:violated:) throws(ProductSearchError) ->
  CheapestDialOutcome?` and the existing `CheapestDialOutcome` fields (`search`, `best`, `bestCost`, `bestChanged`,
  `steps: [(index: Int, delta: Int)]?`; `Sendable`, not `Equatable`: compared field by field); every public and
  internal declaration of contracts/solver.md (`BloomSolverError`, `BloomContrast`, `BloomWitness`,
  `BloomSolverResult`, `PhaseGardenSolver.solve`, `defaultBudget`, `maxBudget`, `certificateLimit`, `searched`,
  `startValues`, `contrast`, `isBoard`, `PhaseGardenReplay.digest`, `actions(for:in:)`, `verify`, `verifyCertificate`,
  `pipelineParts`, `action(_:in:tick:)`); C's fixture API (contract §Tests: `BloomModelRow` and its ten fields;
  `BloomSolverFixtures.fxB2()`, `cxFlag()`, `cxLine()`, `sf(_:)`, `smallLevels()`, `make(…)` — each
  `throws(PhaseGardenError)` — and the non-throwing `sfID(_:) -> String`, `plainCount(_:) -> Int`, `plainReach(_:from:)
  -> [String: Int]` (from a full loop), `rows() -> [BloomModelRow]`, `static let table: [String]`, `static let
  wideAt20k` (optional; a reader records an Issue when nil)); D's `static let pinnedReplayDigest: String` (in
  `PhaseGardenReplayTests`), `enum BloomReplayScript` (`static let table: [String]`, `static let actions:
  [PhaseGardenAction]`, `static func actionFiveF2() -> [PhaseGardenAction]`; contract §Tests),
  `PhaseGardenSolverProbeTests.wideBudget`, `.milliseconds(_:) -> Int64`; and the committed call forms of
  `PhaseGardenTestFixtures.swift` (contract §Committed test fixtures): throwing `static func` levels of `enum
  PhaseGardenFixtures`, each `throws(PhaseGardenError) -> PhaseGardenLevel`, `fxSmall()` :58, `cxCascade()` :66,
  `cxWilt()` :73, `cxLate()` :81, `pair()` :91, `trio()` :98, `quad()` :106, `locked()` :115, `wide()` :124,
  `tight()` :133, `all()` :139 (`-> [PhaseGardenLevel]`); the internal free function at file scope (not a member of
  `PhaseGardenFixtures`) `func checkPin(_ label: String, _ actual: String, _ pinned: String, sourceLocation:
  SourceLocation = #_sourceLocation)` :38, returning nothing (records an Issue on "RECORD"; never used for the new
  pin); `struct LCG` :145 (`init(seed: UInt64)`, `mutating func next(_ bound: Int) -> Int`);
  `IndependentGarden.run(_ level: PhaseGardenLevel, _ values: [Int], cascade: Bool = true, carry: Bool = false, hold:
  Int? = nil, stamina: [Int]? = nil) -> (ticks: [IndependentGarden.Tick], judgement: String)` :180;
  `IndependentGarden.verdict(_ ticks: [IndependentGarden.Tick], flowers: Int, hold: Int, horizon: Int, stamina:
  [Int]) -> String` :224 (labels `_`, `flowers:`, `hold:`, `horizon:`, `stamina:`); `allLoops(_:) -> [[Int]]` :246;
  `line(_:) -> String` :271. T-005 and T-016 compare every cross-agent reference with this list before the first
  build.
- **Fixtures (deterministic; no random source, clock or floating point in any test but the probe's printed times):**
  R03-G21-01's ten fixed levels (read-only); the data-only `r03-g21-fx-b2` (fx-small's data with budget 2,
  fingerprint `d36bdda38f8e4acb608d342f8b016336e6c05d4345655609687d9ad94f8c65a5`), `r03-g21-cx-flag` (cx-cascade's
  data with `certifiedImpossible`, `23528a0f4ecec147e207c20969761fc0681bbf372b3e68a1d69efc8ec4afb9e8`) and
  `r03-g21-cx-line` (`b3c0ab02f77e39e2bb66743c99322bb7fd104bfd651589e9a24d1bcdaad86eea`); the 12 seeded levels
  `r03-g21-sf-01 … 12` of spec §Model predictions as literals (the model drew them once with seed 2102; the tests hold
  the literals, no seed at run time); the lift's synthetic `[Int]` cases (data-model.md §Lift cases). Expected values
  are the g2102 model's (`.autonomy/private/lead-scripts/g2102`, `VC_REPO=<repo> python3 run_all.py` from a copy,
  prediction digest `f346dcd0fdb531694d4564ff147b33318d7def8b648d6690b5a4d5f5fdda89aa`). A level the initializer
  refuses, or a value that differs, is traced to its cause in the model or the code and recorded in research §Tuning,
  never re-pinned to the Swift output (R03-G20-02 R3: a fingerprint written for a flagged level is checked against
  the model's flag handling before anything else).
- **RECORD rule** (plan rows 11 … 13 and 15, research S9, contract §Pins): the replay digest is the only new pin.
  While `pinnedReplayDigest` is "RECORD" it is read through a non-failing helper (model
  `WavefrontWeaverCurriculumTests.swift:876-886`) that prints `PROBE replay-digest <hex>` and passes, never through
  `checkPin`; the pair is the first two exit-0 host runs whose printed digests are equal; the lead then writes the
  value and the next run (`host-core-r3`, or the next free `-rN`) must pass with it. The lines are read with the exact
  pattern `^PROBE replay-digest [0-9a-f]{64}$` (the probe suite runs inside `PhaseGardenCoreTests` too, so a host-core
  log holds two such lines, and `PROBE replay-digest-action5-f2` / `-empty` share the prefix). The gate is never
  sealed with "RECORD" (`pin-set`, T-032).
- **Paths:** `PG` is `Packages/ExperiencesRound03/PhaseGarden`, `VCS` is
  `Packages/VisualCore/Sources/VisualCoreSimulation`, `VCT` is `Packages/VisualCore/Tests/VisualCoreSimulationTests`.
  Argvs always spell the full relative path.
- **Test time:** each test class under 30 s on the host (measured, printed, never asserted; CI runners are about 3×
  slower); `r03-g21-wide` searched only at budget 20,000 (once per process in `BloomSolverFixtures.wideAt20k`, once
  more timed in the probe; clarify C4), never at the default budget; no soak, endurance or long replay run. Test runs
  go in their own call (`run_in_background` when long), never with a trailing `&`; no two `swift test` runs of one
  package overlap.
- **Rules for every file:** Swift 6 strict concurrency, `Sendable` values; `///` docs with range, cost and
  determinism on every public and internal declaration; a plain `catch` (never `catch let … as T`) around
  typed-throws calls; loops, not nested closure literals, for test tables; no e-mail- or UUID-shaped literal,
  absolute path or denylisted ProjectM name; lines at most 120 characters; LF.

## Lessons carried (applied up front)

- **Cross-agent names before the build** (R03-G18-03 T-021): the frozen name list, compared at each install.
- **Exact argvs** (R03-G18-03 T-022; R03-G20-02 R5, R11, R12): every argv is plan.md's or written out in the task; no
  `<…>` placeholder is left at implement; absence checks use `git grep --no-index -L <pattern> -- <file>`, which lists
  the file and exits 0 exactly when the pattern is absent (BSD `/usr/bin/grep -L`, which run-check resolves, exits 1
  when it lists the file).
- **The probe prints what it promises** (R03-G17-03 T-044): the six FR-R03G2102-010 lines on every run.
- **Every reason that cannot fire is asserted** (R03-G17-03 T-045): plan §Reasons that cannot fire, ten rows, each
  with its named test (table at T-022).
- **Counts as logs:** copied from the log, never recounted.
- **README rows** say "R03-G21-02 implemented, close pending" until `record` (T-029), then "pass" (T-032).
- **Install windows** and **API baseline with the source push** (above).
- **Test headers do not go stale** (R03-G20-02 R10): no test file comment says "RECORD until …" or "not yet
  confirmed"; the pin's doc states the rule, not the state.
- **CI:** loops, not nested literals; no `catch let … as`; no wall-clock assertion; pushes batched; never `gh run
  watch` on a queued run; never stop work to wait for CI.

## Phase 1: Setup

- [X] T-R03G2102-001 (lead) Baseline. Re-read the inputs before any draft is installed: the Phase Garden module equals
  its last commit `9f8ebf63c` in the working tree; Phase Garden, VisualCoreSimulation and its tests are unchanged
  since the clarify commit `0cd2857a6` at HEAD (the last commit under the VisualCoreSimulation paths is `938c5f249`,
  an ancestor); the module has 113 public declarations; `python3 scripts/check_public_api.py` reads "public
  declarations: 6511" with R03-G16-04's line committed (`90691537f`) and the baseline file has 6,512 lines; re-grep that
  `PhaseGardenSolver`, `BloomSolverError`, `BloomSolverResult`, `BloomWitness`, `BloomContrast`, `PhaseGardenReplay`,
  `BloomSolverFixtures`, `BloomModelRow`, `BloomReplayScript`, `PhaseGardenSolverTests`, `PhaseGardenReplayTests`,
  `PhaseGardenSolverProbeTests`, `CheapestDialSearchUnitTests` have no whole-word match under `Packages/` and
  `pinnedReplayDigest` none under `PG/` (research §0), and that `CheapestDialSearch.swift` has 83 lines with the
  ring-and-line overload at 45 … 82. Expected: exit 0 and an empty stat for each diff; "public declarations: 113;
  undocumented: 0"; no match. Check: `--name baseline -- git diff --exit-code --stat 9f8ebf63c --
  Packages/ExperiencesRound03/PhaseGarden`; `--name baseline-head -- git diff --exit-code --stat 0cd2857a6 HEAD --
  Packages/ExperiencesRound03/PhaseGarden Packages/VisualCore/Sources/VisualCoreSimulation
  Packages/VisualCore/Tests/VisualCoreSimulationTests`; `--name documented-decls-before -- python3
  scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden --baseline
  .build/r03g2102-pg-api.txt --update`. If another gate commits under these paths first, the tick names the commit
  and the reason. Refs: SC-R03G2102-008, SC-R03G2102-009. — Verified 2026-12-25: baseline exit 0 (no change under PhaseGarden since 9f8ebf63c); baseline-head exit 0 (PhaseGarden and VisualCoreSimulation sources and tests unchanged since 0cd2857a6); documented-decls-before 113/0; API baseline PASS at 6,511 declarations (R03-G16-04's sectorRing line present)
- [X] T-R03G2102-002 (lead) Agent briefs: the frozen name list, the contract, the model values each agent's tests
  need (copied from spec §Model predictions, contract §Tests and data-model.md, never re-derived by an agent), the
  rules for every file and the scratchpad target paths; agents A … D start together after T-001. Expected: every
  cross-agent reference installed at T-005 and T-016 matches the list (mismatches fixed in place and listed in those
  ticks). Check: `host-vc` (T-005), `build` (T-016). Refs: FR-R03G2102-013. — Verified 2026-12-25: briefs and the frozen name list handed to agents A-D before they ran (scratchpad brief); every cross-agent reference compiled in build (exit 0) and host-vc; no mismatch to fix

## Phase 2: Foundational — the unit-cost lift (blocks every story)

- [X] T-R03G2102-003 [P] (agent A) Write the tests first in `VCT/CheapestDialSearchUnitTests.swift`, `@Suite struct
  CheapestDialSearchUnitTests`, the synthetic table of contract §Tests (model `lift.py`; spec letters), with a
  file-private synthetic judge (data-model.md: constraint 0 first, a full vector whose sum is not a multiple of 5;
  then constraint 1, two neighbouring decided entries equal; else nil), a file-private hand composition
  (`ProductSearch.run` + `CheapestSolution` over 0/1 rows + one step per changed entry), a closure that counts its
  calls, and `CheapestDialOutcome` compared field by field (it is not `Equatable`); keep limit 65,536 and budget
  4,000,000 unless stated:
  - A: sizes `[5, 5, 5]`, start `[4, 3, 2]`: finished, work 131, 16 solutions, certificate 105 entries (dead ends
    constraint 0: 80, constraint 1: 9), first solution entry 5 `[0, 1, 4]`, best `[0, 3, 2]`, `bestCost` 1 =
    `bestChanged` 1, steps `[(0, -4)]`;
  - A-line: the existing overload with `wraps` all false, same start: same work, solutions and entries; best
    `[4, 2, 4]`, cost 3, changed 2, steps `(1, -1), (2, +1), (2, +1)` (the existing suite's semantics, read only);
  - B: start `[0, 1, 4]` (a solution): as A, best = start, cost 0, steps `[]`;
  - C budget 130: unfinished, work 130, 16 solutions, certificate nil, best `[0, 3, 2]`, cost 1, steps `[(0, -4)]`;
    D budget 9: unfinished, work 9, 1 solution, best `[0, 1, 4]`, cost 3, steps `(0, -4), (1, -2), (2, +2)`; E budget
    1: unfinished, work 1, 0 solutions, best nil, steps nil;
  - F keep limit 10: finished, work 131, 16 solutions, certificate nil, best `[0, 3, 2]`, cost 1;
  - G sizes `[3, 4, 2, 5]`, start `[2, 3, 1, 0]`: finished, work 104, 11 solutions, 77 entries (0: 56, 1: 10), best
    `[1, 3, 1, 0]`, cost 1, steps `[(0, -1)]`;
  - H sizes `[]`, start `[]`, budget 1, keep limit 1: finished, work 1, 1 solution, 1 entry, best `[]`, cost 0, steps
    `[]`;
  - malformed (budget 10, keep 10): `([5, 5], [0])`, `([5, 5], [0, 5])`, `([5, 5], [0, -1])`, `([5, 0], [0, 0])` →
    nil each, the counting judge reads 0 calls;
  - refusals (plain `catch`, error value compared): budget 0 → `ProductSearchError.budget(0)`; 65 entries of size 1,
    start all 0 → `.variables(65)`; keep limit −1 → `.keepLimit(-1)`;
  - sweep: sizes lists of length 0 … 3 with sizes 1 … 4 and every start (1,111 pairs; the count asserted) equal to
    the hand composition field by field (work, finished, solution count, refutation, best, `bestCost`, `bestChanged`,
    steps), with `bestCost == bestChanged == steps.count` whenever `best` is non-nil; small budgets: shapes `[1]`,
    `[2, 3]`, `[3, 1, 2]`, `[2, 2, 2, 2]`, budgets 1 … 8, equal to the hand composition.
  Fixtures: the literals above; no seed. Check: `host-vc` (T-005). Refs: FR-R03G2102-013, SC-R03G2102-009. — Verified 2026-12-25: CheapestDialSearchUnitTests (12 tests) installed from agent A; host-vc exit 0 (24 tests in 3 suites, the new suite 0.3 s); values from the model's lift.py
- [X] T-R03G2102-004 (agent A) Draft `VCS/CheapestDialSearch.swift` in the scratchpad from the committed file (83
  lines, byte-identical at `f47afd6f0` and HEAD) per contracts/solver.md and research S1:
  - lines 10 … 11 (`CheapestDialOutcome` doc), 22 … 23 (`bestCost`) and 27 … 28 (`steps`) reworded in place with the
    contract's text, two lines each; header 1 … 7 and enum doc 42 … 43 may be reworded in place with the same line
    counts to name the overload; lines 45 … 82 byte-identical at the same numbers;
  - the overload appended after line 82, before the enum's closing brace (a blank line, its doc from line 84; about
    131 lines in all), its first signature line exactly `    public static func run(sizes: [Int], start: [Int],
    budget: Int, keepLimit: Int,` on one line; guards before any work (lengths equal, every size ≥ 1, every start
    index in 0 ..< size, else nil without calling `violated`); rows `costs[p][v] = v == start[p] ? 0 : 1`; `var keeper
    = CheapestSolution(start:costs:)`; `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution: { _ =
    keeper.record($0) })` with `ProductSearchError` rethrown unchanged; no best → steps nil, else one `(index: p,
    delta: best[p] − start[p])` per changed entry, p ascending; the existing internal initializer of
    `CheapestDialOutcome`; no new type, no `wraps`, no `RingTurns`, no game word; `///` docs with range, cost and
    determinism as the contract.
  Expected: T-003 passes; `dial-lines` exit 0. Check: `host-vc`, `dial-lines` (T-005). Refs: FR-R03G2102-001,
  FR-R03G2102-013. — Verified 2026-12-25: unit-cost CheapestDialSearch.run installed from agent A; dial-lines exit 0 (lines 45-82 equal to f47afd6f0); dial-tests-unchanged, api (6512, PASS, +1/-0), documented-api-sim, type-check-scan-vc (0 long-expression warnings) exit 0
- [X] T-R03G2102-005 (lead) Install the lift in window 1 and make the lift commit:
  - confirm the window (the `pgrep` prints nothing; no other chain or script-test run; R03-G16-04 between tasks, its
    uncommitted ColorVaults files read with `git status --short Packages`); compare A's references
    (`CheapestDialSearch.run`, `CheapestDialOutcome` fields, `ProductSearch.run`, `CheapestSolution`) with the frozen
    list; diff A's draft against the committed file (only lines 1 … 7, 10, 11, 22, 23, 27, 28, 42, 43 and 83 … end may
    differ); scan both drafts for e-mail- or UUID-shaped literals, absolute paths and denylisted names; copy them in;
  - `python3 scripts/check_public_api.py --update` once; `git diff --numstat docs/api/visualcore-public-api.txt` reads
    1 added, 0 removed (6,512 → 6,513 file lines), the line `VisualCoreSimulation | func | public static func
    run(sizes: [Int], start: [Int], budget: Int, keepLimit: Int,`;
  - `Packages/VisualCore/README.md`: the R03-G11-02 entry of the VisualCoreSimulation row (line 10) gains "and, from
    R03-G21-02, its unit-cost overload (any change costs 1; one step per changed entry), used by Phase Garden" (own
    hunk only);
  - the checks below, each in its own call, in this order; then the lift commit (the two files, the baseline hunk,
    the VisualCore README hunk, tasks.md ticks T-003 … T-005) and its push after `prepush_scan.py`.
  Expected: every check exit 0; `host-vc` shows all three suites with a non-zero test count; "public declarations:
  6512", PASS; no type-check warning naming either file. Check: `--name host-vc -- timeout 540 swift test
  --package-path Packages/VisualCore --filter
  'CheapestDialSearchUnitTests|CheapestDialSearchTests|BinaryBlockSearchTests'`;
  `--name dial-lines -- python3 scripts/compare_line_range.py f47afd6f0
  Packages/VisualCore/Sources/VisualCoreSimulation/CheapestDialSearch.swift 45 82`; `--name dial-tests-unchanged --
  git diff --exit-code --stat f47afd6f0 --
  Packages/VisualCore/Tests/VisualCoreSimulationTests/CheapestDialSearchTests.swift
  Packages/VisualCore/Tests/VisualCoreSimulationTests/BinaryBlockSearchTests.swift`; `--name api -- python3
  scripts/check_public_api.py`; `--name documented-api-sim -- python3 scripts/check_documented_api.py --sources
  Packages/VisualCore/Sources/VisualCoreSimulation`; `--name type-check-scan-vc -- timeout 540 swift build
  --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc
  -warn-long-expression-type-checking=100`. If another gate regenerates the baseline after `api`, the next free
  `api-rN` runs on the final tree. Refs: FR-R03G2102-013, SC-R03G2102-009. — Verified 2026-12-25: window 1 (pgrep empty, no other run; R03-G16-04 between tasks); A's references match the frozen list; draft differs only in the allowed lines; scans clean; baseline numstat 1/0 (6,513 file lines); VisualCore README hunk; host-vc, dial-lines, dial-tests-unchanged, api, documented-api-sim, type-check-scan-vc exit 0

## Phase 3: User Story 1 — every solvable level has a minimal, checkable witness (P1) 🎯 MVP

- [X] T-R03G2102-006 [P] [US1] (agent C) Write the tests first in `PG/CoreTests/PhaseGardenSolverTests.swift`, part 1,
  `@Suite struct PhaseGardenSolverTests`, with the file-scope `struct BloomModelRow` and the internal `enum
  BloomSolverFixtures` of contract §Tests (`fxB2()`, `cxFlag()`, `cxLine()` through the level initializer;
  `make(_:periods:phases:stamina:links:loop:start:locked:hold:horizon:budget:flagged:)` with id `sfID(_:)`
  "r03-g21-sf-<nn>"; `sf(_:)` for n 1 … 12 with the literals of spec §Model predictions, links as `[from, to, nudge]`,
  any other n a `preconditionFailure`; `smallLevels()` the 24 levels in the table's order — the nine fixed levels but
  `wide`, fx-b2, cx-flag, cx-line, sf-01 … 12; `plainCount(_:)` the loops of `IndependentGarden.allLoops` whose
  `IndependentGarden.run(level, values).judgement` starts with "synced:" (physical, flag ignored; never a flag-aware
  judgement, R03-G20-02 R2); `plainReach(_:from:)` breadth-first over single edits written in the test, keyed by
  `IndependentGarden.line`, starting from a full loop (`level.gusts` for the start); `static let table` the 24
  `;`-separated rows and `rows()` built in a loop; `static let wideAt20k` = `try? PhaseGardenSolver.searched(wide,
  start: nil, budget: 20_000)`, computed once, and every reader records an Issue when it is nil), every throwing call
  inside `do { … } catch { Issue.record(…) }`:
  - fixtures: fx-b2, cx-flag and cx-line fingerprints equal the three model values (printed; a mismatch is traced
    against the model's flag and data handling, never re-pinned); every sf level builds;
  - model table (SC-001): on the 24 levels, kind, witness edits (`s<k> <flower>`, `calm` or `f<i>`), solution count,
    work, certificate entries, dead ends per constraint, target line and its `physicalJudge` text, and contrast text
    equal the row; seeded split 3 unsolvable (sf-03, -04, -05), 3 unique (sf-01, -10, -12), 6 several;
  - oracles: the solution count equals `plainCount` on all 24 (SC-002); the edit count equals `plainReach`'s fewest
    edits to the nearest syncing loop on all 24 (SC-001);
  - witnesses: edits accepted one by one by `PhaseGardenPuzzle.apply` from the start, free slot ascending, ending at
    the target; `physicalJudge(target)` is `synced`; `moveCount == changedEntries`; `isUnique` exactly when
    `solutionCount == 1`; `contradictsFlag` true only on cx-flag (FR-003, FR-004, FR-006);
  - acceptance scenarios (US1): fx-small `solved`, s1 f1, s3 f1, s5 f1, target `020202` (`synced:8`), 68 solutions,
    work 5,033, 3,775 entries (1: 3,707); locked s0 calm, target `02102` (`synced:2`), slots 1 and 3 untouched;
    cx-wilt and cx-late `unsolvable` with work 4 and 13, 3 and 9 entries; pair keeps the first tied vector; tight keeps
    `100` over `101`;
  - counterexamples (SC-008): 1 — fx-small as above, and two wrong judges written in the test from the public run
    (undecided slots read calm; undecided slots read as the start's values, each judging the whole run at every prefix)
    reach `unsolvable` after one node on 8 and 9 of the 9 small fixed levels; 2 — cx-flag `solved` in 2 edits (s0 f1,
    s1 f1, `synced:3`; 1 solution, work 13, 9 entries) with `contradictsFlag` true; 3 — cx-line 1 edit (s0 calm,
    target `0012`, `synced:7`; 45 solutions, work 341, 256 entries) while the existing overload with `wraps` all false
    keeps `2011` (2 edits).
  Fixtures: as above; no seed at run time. Check: tick evidence `host-core-r3` (T-020). Refs: FR-R03G2102-001 … 004,
  006; SC-R03G2102-001, 002, 008. — Verified 2026-12-25: PhaseGardenSolverTests.swift installed from agent C (27 tests, values from the model output, 14 whole-tree levels match the model's list); build exit 0; host-core and host-core-r2 (RECORD pair, 114 tests in 8 suites, both replay-digest lines b552787b... in each log) and host-core-r3 (pinned) exit 0
- [X] T-R03G2102-007 [US1] [US2] [US4] (agent B) Write `PG/Core/PhaseGardenSolver.swift` per contracts/solver.md and
  research S3 … S7, S10:
  - public `BloomSolverError` (`budget(Int)`, `start(String)`, `ReasonCodedError` with `r3-g21.solver`),
    `BloomContrast`, `BloomWitness` (public memberwise init, `moveCount`, `isUnique`), `BloomSolverResult` and
    `PhaseGardenSolver` (`defaultBudget` 500,000 with the 488,281 bound in its doc, `maxBudget` 100,000,000,
    `certificateLimit` 65,536, `solve(_:start:budget:)` forwarding to `searched`);
  - `extension PhaseGardenPuzzle { public func isBoard(_ state: GustLoop) -> Bool }` (research S4: `values.count ==
    level.loop`, each 0 … `flowerCount`, every locked slot s, guarded 0 ≤ s < loop and s < `level.gusts.count`, equal
    to `level.gusts[s]`; cost O(loop + locked));
  - validation: budget outside 1 … `maxBudget` → `.budget(budget)`, then `isBoard(start ?? level.startGusts)` false →
    `.start("board")`, both before any node;
  - search: `CheapestDialSearch.run(sizes: PhaseGardenRun.domainSizes(level), start: startValues(level, origin),
    budget:, keepLimit: certificateLimit, violated: { PhaseGardenRun.firstViolation(level, prefix: $0) })`; `.budget` →
    `.budget(budget)`; any other error or nil → `undecided(work: 0)`; unfinished → `undecided(work:)`; no best →
    `unsolvable(work:certificate:)`;
  - assembly: `gusts(level, values: best)` must exist, its `physicalJudge` be `synced` and `steps` non-nil, else
    `undecided(work:)`; step (p, d) → `GustEdit(slot: freeSlots[p], value: startValues[p] + d)`, p outside 0 ..< F →
    `undecided(work:)`; witness fields per contract; `bestCost` 0 → `trivial`, else `solved`;
  - internal `searched` returning `(result, sizes, outcome)`, `startValues(_:_:)` and `contrast(_:target:)` through
    `PuzzleContrast.first(PhaseGardenPuzzle(level:), from: target)` with `physicalJudge` when not `synced` (not work);
  - no memo, visited set, run-state cache, second judge, keeper, contrast loop or breadth-first walk (spec §Rejection
    as a duplicate); the file never names the block memo type, not even in a comment (`no-judgement-memo`).
  Expected: T-006, T-008 and T-011 pass; the R03-G21-01 pins hold in the same run; 29 new public declarations. Check:
  tick evidence `host-core-r3` (T-020); `no-judgement-memo` (T-017); `documented-decls` (T-018). Refs:
  FR-R03G2102-001 … 008, 011; SC-R03G2102-001 … 003, 005, 008. — Verified 2026-12-25: PhaseGardenSolver.swift installed from agent B (fx-small 3 edits, work 5,033, 3,775 certificate entries, 68 solutions, as the model); build exit 0; host-core and host-core-r2 (RECORD pair, 114 tests in 8 suites, both replay-digest lines b552787b... in each log) and host-core-r3 (pinned) exit 0

## Phase 4: User Story 2 — the search is bounded, prunes soundly and fails closed (P1)

- [X] T-R03G2102-008 [US2] (agent C) Tests part 2 in `PG/CoreTests/PhaseGardenSolverTests.swift`:
  - budgets (SC-003, FR-005), 12 boundaries: fx-small `undecided(work: 1)` at 1, `undecided(work: 5,032)` at 5,032,
    `solved` with work 5,033 at 5,033; quad 780 / 781 (`solved`, 3 edits, 9 solutions); trio 336 / 337; cx-late 12
    `undecided`, 13 `unsolvable` with its 9-entry certificate; cx-wilt 3 / 4; wide `undecided(work: 20,000)` read from
    `wideAt20k` (2,480 solutions met, best `00000001`; never searched at a larger budget);
  - defaults (C2): `defaultBudget` 500,000, `maxBudget` 100,000,000, `certificateLimit` 65,536; `defaultBudget` ≥ the
    whole tree Σ (n + 1)^k computed in a loop from `PhaseGardenLevel.maxLoop` and `maxFlowers` (488,281); fx-small
    without a budget equals fx-small at 500,000 (work 5,033);
  - refusals (FR-011, SC-003) with reason code `r3-g21.solver`: budgets 0 and 100,000,001 → `.budget(n)`; the five
    non-board starts (fx-small with 5 values, with 7, with a value 4, with −1; locked with s1 changed) →
    `.start("board")`; budget 0 with a non-board start → `.budget(0)`; plain `catch`, error value compared;
  - board rule (FR-007), in this file (R03-G21-01's `PhaseGardenPuzzleTests.swift` stays unedited): `isBoard` accepts
    every level's start and target, all 4,096 loops of `allLoops(fxSmall)` and `02300` on locked; refuses the five
    non-board starts;
  - one decision per loop slot (C5): `searchBranchesOncePerLoopSlot` — on the 24 and on `wideAt20k`, `sizes` equals
    `domainSizes(level)`, its count equals `freeSlots.count` (1 … 6 on the 24, 8 on wide) and each entry n + 1; work ≤
    Σ (n + 1)^k on all 24, below it on wide; the levels where work equals the tree are counted in a loop and printed,
    and the count is compared with the model's 14 (cx-cascade, cx-late, pair, quad, tight, cx-flag, cx-line, sf-01,
    -03, -04, -09, -10, -11, -12; model-only, derived from spec §Model predictions by arithmetic, so this test is its
    first confirmation; a mismatch is traced in research §Tuning, never re-pinned to the Swift output);
  - reasons that cannot fire (plan §Reasons, rows 1 … 4, 9, 10): `everyLoopIsReachableSoNoStrandedResult` (plain
    reach holds all (n + 1)^F loops of the 24, 11,088 in all); `fullVectorJudgementAgreesWithThePhysicalRun`
    (`firstViolation` of every full vector nil exactly when `physicalJudge` is `synced`, 11,088 vectors);
    `sharedSearchNeverRefusesBeyondTheBudget` (the raw outcome of `searched` non-nil on the 24 and wide, `best`
    non-nil exactly when the solution count is above 0, no `undecided(work: 0)` in the tests);
    `certificateEntriesStayInsideTheDomains` (every entry of every kept certificate: length ≤ F, each value inside its
    domain); `levelStartsAreNeverTrivial` (the 24 and wide never `trivial` from their own start).
  Fixtures: as T-006. Check: tick evidence `host-core-r3` (T-020). Refs: FR-R03G2102-002, 005, 006, 007, 011;
  SC-R03G2102-003. — Verified 2026-12-25: PhaseGardenSolverTests.swift installed from agent C (27 tests, values from the model output, 14 whole-tree levels match the model's list); build exit 0; host-core and host-core-r2 (RECORD pair, 114 tests in 8 suites, both replay-digest lines b552787b... in each log) and host-core-r3 (pinned) exit 0

## Phase 5: User Story 3 — uniqueness and impossibility are proven, not asserted (P1)

- [X] T-R03G2102-009 [P] [US3] [US1] (agent D) Write the tests first in `PG/CoreTests/PhaseGardenReplayTests.swift`,
  part 1, `@Suite struct PhaseGardenReplayTests`, using `BloomSolverFixtures` and `PhaseGardenFixtures` (no own
  enumeration):
  - certificates (SC-004): every certificate of the 24 levels is accepted by `verifyCertificate` and returns the
    model's count, equal to `plainCount`; fx-small 68 (3,775 entries), cx-cascade 1 (9), cx-wilt 0 (3), cx-late 0 (9);
  - six tampered fx-small certificates (entries 0 … 3 the full-vector dead ends `000000` … `000003` by constraint 1;
    first solution entry 170; entry 252 a 5-entry prefix): entry 5 removed → `gap(entry: 5)`; entry 3 relabelled a
    solution → `notSolved(entry: 3)`; solution 170 relabelled a dead end of constraint 1 → `notViolated(entry: 170)`;
    entry 0 relabelled constraint 0 → `notViolated(entry: 0)`; entry 252 relabelled a solution → `.size`; domain
    sizes 5 per variable → `.size` before any entry; each tampered copy differs from the original only in the intended
    entry;
  - `actions(for:in:)`: edit i at tick i + 1 with ids from `slotID` and `flowerID`, then `.commit(tick: n + 1)`;
    `everyWitnessListsItsActionsAndVerifies`: every witness's list has n + 1 entries (row 7);
  - `verify` (FR-009) true for every witness within its budget on an unflagged level (tight included); false for a
    dropped edit, a target one edit off, fx-b2 (the play refuses the third edit with `budgetExhausted`) and cx-flag
    (the commit ends `impossible`), while `PuzzleReplay.replayed` still reaches cx-flag's target (counterexample 2).
  Fixtures: as above; no seed. Check: tick evidence `host-core-r3` (T-020). Refs: FR-R03G2102-009;
  SC-R03G2102-004, 008. — Verified 2026-12-25: PhaseGardenReplay.swift, PhaseGardenReplayTests.swift and PhaseGardenSolverProbeTests.swift installed from agent D (replay digest equals the model's b552787b..., action-5 8af9bbfa..., empty c72331ba...); build exit 0; host-core and host-core-r2 (RECORD pair, 114 tests in 8 suites, both replay-digest lines b552787b... in each log) and host-core-r3 (pinned) exit 0
- [X] T-R03G2102-010 [US3] [US1] (agent D) Write `PG/Core/PhaseGardenReplay.swift`, part 1, per the contract and
  research S8, S11: public `enum PhaseGardenReplay` with `actions(for:in:)` (any nil id → `[]`), the internal
  `action(_:in:tick:)`, `verify(_:witness:)` (board; `physicalJudge` `synced`; `moveCount == changedEntries`;
  `PuzzleReplay.replayed(PhaseGardenPuzzle(level:), moves:, from: level.startGusts)` equal to the target;
  `moves.count + 1` actions; a fresh play accepts every one and ends `solved` with `gusts == target`) and
  `verifyCertificate(_:_:) throws(RefutationError) -> Int` (`.size` naming both size lists when the domain sizes
  differ from `domainSizes(level)`; else `RefutationChecker.verify` with `violates(level, prefix:, constraint:)` for
  dead ends and, for solutions, `gusts(level, values:)` non-nil with `physicalJudge` `synced`; never the solver,
  `judge` or `firstViolation`). Expected: T-009 passes. Check: tick evidence `host-core-r3` (T-020). Refs:
  FR-R03G2102-009; SC-R03G2102-004. — Verified 2026-12-25: PhaseGardenReplay.swift, PhaseGardenReplayTests.swift and PhaseGardenSolverProbeTests.swift installed from agent D (replay digest equals the model's b552787b..., action-5 8af9bbfa..., empty c72331ba...); build exit 0; host-core and host-core-r2 (RECORD pair, 114 tests in 8 suites, both replay-digest lines b552787b... in each log) and host-core-r3 (pinned) exit 0

## Phase 6: User Story 4 — each level carries a rejection case (P1)

- [X] T-R03G2102-011 [US4] (agent C) Tests part 3 in `PG/CoreTests/PhaseGardenSolverTests.swift`, the solver side of
  the contrast (FR-008, SC-005):
  - every contrast of the 24 equals its row (move and `physicalJudge` of the toggled target); fx-small s0 f0
    `wilted:8:2`; tight s0 calm `unsynced`; cx-line s0 f0 `wilted:7:0`;
  - skip cases: sf-06 (target `0211`) skips s0 f0 (`1211` still syncs) and gives s0 f1 `wilted:3:0`; tight from `011`
    (`trivial`, 0 edits) skips s0 f0 (`111`, `synced:4`) and gives s0 f1 `wilted:7:1`;
  - trivial starts: tight from `100` gives s0 calm `unsynced`; locked from `02102` gives s0 f0 `wilted:1:0`; each with
    work and certificate equal to the search from the level's start (the tree does not depend on the start);
  - `witnessesNeverEditALockedSlotAndCountTheirChanges` (row 6): no witness edit names a locked slot (locked, sf-07,
    sf-08, sf-10 solved; sf-04 unsolvable, its certificate proves 0 in T-009) and `moves.count == changedEntries`.
  Fixtures: as T-006. Check: tick evidence `host-core-r3` (T-020). Refs: FR-R03G2102-006, 008; SC-R03G2102-005. — Verified 2026-12-25: PhaseGardenSolverTests.swift installed from agent C (27 tests, values from the model output, 14 whole-tree levels match the model's list); build exit 0; host-core and host-core-r2 (RECORD pair, 114 tests in 8 suites, both replay-digest lines b552787b... in each log) and host-core-r3 (pinned) exit 0
- [X] T-R03G2102-012 [P] [US4] (agent D) Tests part 2 in `PG/CoreTests/PhaseGardenReplayTests.swift`, the commit
  side: `contrastCommitGivesTheContrastReason` — on the 10 eligible levels (fx-small, cx-cascade, pair, trio, quad,
  locked, cx-line, sf-06, sf-08, sf-10: witness edits + 1 ≤ budget, not flagged) the witness actions without the
  commit, the contrast as one edit and a commit give exactly `failedCommit` with the contrast's reason (fx-small
  `failedCommit:wilted:8:2`); on every other contrast of the 24 the reason equals `physicalJudge` of the contrast loop
  and is never `synced` or `impossible` (row 5); the eligible set is computed in a loop and its count asserted 10.
  Fixtures: `BloomSolverFixtures.smallLevels()`, `rows()`. Check: tick evidence `host-core-r3` (T-020). Refs:
  FR-R03G2102-008; SC-R03G2102-005. — Verified 2026-12-25: PhaseGardenReplay.swift, PhaseGardenReplayTests.swift and PhaseGardenSolverProbeTests.swift installed from agent D (replay digest equals the model's b552787b..., action-5 8af9bbfa..., empty c72331ba...); build exit 0; host-core and host-core-r2 (RECORD pair, 114 tests in 8 suites, both replay-digest lines b552787b... in each log) and host-core-r3 (pinned) exit 0

## Phase 7: User Story 5 — replays hash identically across launches and platforms (P2)

- [X] T-R03G2102-013 [US5] (agent D) Tests part 3 in `PG/CoreTests/PhaseGardenReplayTests.swift`:
  - `actionListIsAsStated`: the 22-action list of spec §Model predictions on fx-small, declared once as the internal
    `enum BloomReplayScript` (`static let table` of 22 rows of kind, slot id, flower id, tick; `actions` built in a
    loop; `actionFiveF2()`), each action's acceptance or refusal reason, loop line, edit count and outcome equal the
    table (8 refusal reasons: `nothingToUndo`, `nothingToRedo`, `unknownSlot`, `unknownFlower`, `staleTick`,
    `unchanged`, `budgetExhausted`, `levelEnded`; no `lockedSlot` in the list, row 8);
  - the digest through the RECORD helper: `static let pinnedReplayDigest: String = "RECORD"` (exactly this one line,
    the only place the file holds that text); the helper prints `PROBE replay-digest <hex>`, asserts 64 lowercase hex
    characters and compares with the pin only when it is not "RECORD" (model
    `b552787b86d8df327510e2f0df53e98e28f9241595d201961afbcca5ff731ff7`, printed as `PROBE replay-digest-model <hex>`,
    not asserted);
  - action 5 with `f2`: `#expect(changed != digest)` plus a print (model `8af9bbfa…`), never `checkPin`; the empty
    list's digest equals the `FingerprintChain` digest of the start fingerprint alone, computed in the test (model
    `c72331ba…`, printed); the digest equals the `FingerprintChain` digest of the 23 fingerprints collected by hand
    (before the first action and after each, refused ones included);
  - `lockedSlotIsRefusedOnLocked` (SC-006): `setGust` s1 `f0` at tick 0 on locked is refused with `lockedSlot`, cue
    `lockSlot`, fingerprint unchanged;
  - `PuzzleValidator.certify` (uniqueness `.goal`, `maxLength` the level budget) reports valid, shortest equal to the
    edit count and one solved state on cx-cascade, sf-01, sf-10 and sf-12, explored 9, 7, 4, 7 (SC-007, FR-012);
  - `pipelineParts` of fx-small: (s1 f1, s3 f1, s5 f1), 3, 5,033 (FR-012).
  Fixtures: fx-small, locked, cx-cascade, `BloomSolverFixtures.sf(1)`, `sf(10)`, `sf(12)`; no seed. Check:
  `host-core`, `host-core-r2` (RECORD runs, exit 0), tick evidence `host-core-r3` after the pin (T-020). Refs:
  FR-R03G2102-010, 012; SC-R03G2102-006, 007. — Verified 2026-12-25: PhaseGardenReplay.swift, PhaseGardenReplayTests.swift and PhaseGardenSolverProbeTests.swift installed from agent D (replay digest equals the model's b552787b..., action-5 8af9bbfa..., empty c72331ba...); build exit 0; host-core and host-core-r2 (RECORD pair, 114 tests in 8 suites, both replay-digest lines b552787b... in each log) and host-core-r3 (pinned) exit 0
- [X] T-R03G2102-014 [US5] (agent D) Add `digest(_:actions:)` (`PuzzleReplay.digest(from: PhaseGardenPlay(level:),
  actions:, apply: applyIgnoringResult, fingerprint: playFingerprint)`, the two private helpers of the contract) and
  `pipelineParts(_:)` (`(witness.moves, witness.moveCount, witness.work)`) to `PG/Core/PhaseGardenReplay.swift`, `///`
  docs with costs. Expected: T-013 passes. Check: tick evidence `host-core-r3` (T-020). Refs: FR-R03G2102-010, 012. — Verified 2026-12-25: PhaseGardenReplay.swift, PhaseGardenReplayTests.swift and PhaseGardenSolverProbeTests.swift installed from agent D (replay digest equals the model's b552787b..., action-5 8af9bbfa..., empty c72331ba...); build exit 0; host-core and host-core-r2 (RECORD pair, 114 tests in 8 suites, both replay-digest lines b552787b... in each log) and host-core-r3 (pinned) exit 0
- [X] T-R03G2102-015 [P] [US5] (agent D) Write `PG/CoreTests/PhaseGardenSolverProbeTests.swift`, `@Suite struct
  PhaseGardenSolverProbeTests`, non-failing (no `#expect`, no `Issue.record`; a thrown error is printed as `PROBE
  error <text>`): on every run it prints exactly `PROBE replay-digest <hex>` (`BloomReplayScript.actions`), `PROBE
  replay-digest-action5-f2 <hex>`, `PROBE replay-digest-empty <hex>`, `PROBE fx-small-ms <n>` (one default-budget
  solve), `PROBE wide-20k-ms <n>` and `PROBE wide-20k-work <n>` (one `solve(wide, budget: wideBudget)`), times from
  `ContinuousClock` through `milliseconds(_:) -> Int64` (the only clock of the feature); `static let wideBudget: Int =
  20_000`. Expected: the six lines appear once each in the `probe` log; `PROBE wide-20k-work 20000`. Check: `probe`
  (T-021). Refs: FR-R03G2102-010; spec §Nonfunctional guardrails. — Verified 2026-12-25: PhaseGardenReplay.swift, PhaseGardenReplayTests.swift and PhaseGardenSolverProbeTests.swift installed from agent D (replay digest equals the model's b552787b..., action-5 8af9bbfa..., empty c72331ba...); build exit 0; host-core and host-core-r2 (RECORD pair, 114 tests in 8 suites, both replay-digest lines b552787b... in each log) and host-core-r3 (pinned) exit 0

## Phase 8: Integration — install, scans, host runs, pin, probe

- [X] T-R03G2102-016 (lead) Install B's, C's and D's drafts in window 2 (after the lift commit; the `pgrep` prints
  nothing; R03-G16-04 between tasks): list every `BloomSolverFixtures.`, `PhaseGardenFixtures.`, `IndependentGarden.`,
  `PhaseGardenSolver.`, `PhaseGardenReplay.`, `BloomReplayScript.` and `CheapestDialSearch.` reference in the new
  files (`grep -rho` of the prefixes, `sort -u`) and compare each with its declaration (name, `static let` or `static
  func`, labels, `try`, optionality, return type); fix mismatches in place and list them in the tick; scan for e-mail-
  or UUID-shaped literals, absolute paths and denylisted names; read `git status --short Packages/ExperiencesRound03`
  (R03-G16-04's uncommitted ColorVaults sources compile too; a failure there is named, not edited); build; fix
  compile errors in the five Phase Garden files in place (recorded in the tick). Expected: exit 0. Check: `--name build
  -- timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`. Refs: FR-R03G2102-013 (names),
  all FR. — Verified 2026-12-25: window 2 (pgrep empty; R03-G16-04 between tasks); cross-agent names compile; scans clean; five files installed; build exit 0 with no error to fix
- [X] T-R03G2102-017 (lead) Working-tree guards after `build`, before the solver commit: the solver names no
  judgement memo (C5) and R03-G21-01's ten files are byte-identical. Expected: `no-judgement-memo` exit 0 with the
  file listed; `g2101-unchanged` exit 0 and an empty stat. Check: `--name no-judgement-memo -- git grep --no-index -L
  BlockJudgementMemo -- Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenSolver.swift`; `--name
  g2101-unchanged -- git diff --exit-code --stat 9f8ebf63c --
  Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenLevel.swift
  Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenPlay.swift
  Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenPuzzle.swift
  Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenRun.swift
  Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenCounterexampleTests.swift
  Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenLevelTests.swift
  Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenPlayTests.swift
  Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenPuzzleTests.swift
  Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenRunTests.swift
  Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenTestFixtures.swift`. Refs: FR-R03G2102-002;
  SC-R03G2102-003, 008. — Verified 2026-12-25: no-judgement-memo exit 0 (file listed: the text is absent); g2101-unchanged exit 0 (empty stat over the ten R03-G21-01 files)
- [X] T-R03G2102-018 (lead) Documentation of every public declaration of the game files. Expected: "public
  declarations: 142; undocumented: 0" (113 + 29; contract: 31 declarations, 29 new normalized lines; a different
  count is re-read from the installed sources and explained in the tick); `documented-api` exit 0. Check: `--name
  documented-decls -- python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden
  --baseline .build/r03g2102-pg-api.txt --update`; `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/PhaseGarden`. Refs: spec §Lessons (documented declarations). — Verified 2026-12-25: documented-decls 'public declarations: 142; undocumented: 0' (113 + 29); documented-api exit 0
- [X] T-R03G2102-019 (lead) No expression over 100 ms of type checking in a new round-three file (CI type-check
  lesson; the lift files were scanned at T-005). Expected: exit 0, no warning naming one of the five new Phase Garden
  files. Check: `--name type-check-scan -- timeout 540 swift build --package-path Packages/ExperiencesRound03
  --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`.
  Refs: spec §Lessons. — Verified 2026-12-25: type-check-scan exit 0, no warning naming any of the five new Phase Garden files
- [X] T-R03G2102-020 (lead) Host runs and the pin (RECORD rule): `host-core` and `host-core-r2`, each in its own call,
  are the RECORD runs (every test passes, the digest helper prints and passes), each exit 0 and every line matching
  `^PROBE replay-digest [0-9a-f]{64}$` in both logs equal (a failed run keeps its record and the next takes the next
  free `-rN`); write the value into `pinnedReplayDigest`; `host-core-r3` passes every test with the pin, R03-G21-01's
  67 tests and 26 pins at their 9 `checkPin` call sites included. Record in research §Tuning whether the digest equals
  the model's `b552787b…`, which model values held on the first run, and each new suite's printed duration. Then the
  solver commit (the five Phase Garden files, research §Tuning, tasks.md ticks T-006 … T-014, T-016 … T-020).
  Expected: exit 0 three times, equal digests, the three new suites with non-zero counts. Check: `--name host-core --
  timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenCoreTests`; `--name
  host-core-r2 -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenCoreTests`;
  `--name host-core-r3 -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  PhaseGardenCoreTests`. Refs: all FR; SC-R03G2102-001 … 009 (host side). — Verified 2026-12-25: host-core (15.3 s) and host-core-r2 (16.0 s) exit 0, every PROBE replay-digest line b552787b86d8df327510e2f0df53e98e28f9241595d201961afbcca5ff731ff7 (the model's); pinned; host-core-r3 exit 0 (114 tests in 8 suites, 8.5 s)
- [X] T-R03G2102-021 (lead) Probe. Expected: exit 0; the six FR-010 lines once each; `PROBE replay-digest` equal to the
  pin; `PROBE wide-20k-work 20000`; the milliseconds and the arithmetic bound for a default-budget wide search
  (488,281 / 20,000 ≈ 24.4 times `wide-20k-ms`, model-only) recorded in research §Tuning; then T-015 and T-021 are
  ticked and committed (tasks.md, research §Tuning). Check: `--name probe -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter PhaseGardenSolverProbeTests`. Refs: FR-R03G2102-010; SC-R03G2102-006. — Verified 2026-12-25: probe exit 0 (3 tests, 12.5 s); the six FR-010 lines once each: replay-digest b552787b... (equal to the pin), action5-f2 8af9bbfa..., empty c72331ba..., fx-small-ms 581, wide-20k-ms 12540, wide-20k-work 20000; bound 488,281 / 20,000 x 12.5 s = about 306 s for a default-budget wide search, so it is never run in a test
- [X] T-R03G2102-022 (lead) Reasons that cannot fire: each of the ten rows of plan §Reasons that cannot fire is matched
  to its installed test by name (table below) and listed with its argument in research §Tuning; any row without a
  passing test gets one before the tick. Expected: ten rows, ten named tests, all passed in `host-core-r3`. A test
  added here runs in the next free `host-core-rN` before the tick; then the tick is committed. Check: `host-core-r3`
  (T-020). Refs: FR-R03G2102-006, 008; spec §Replay … Impossible states. — Verified 2026-12-25: 10 of 10 rows matched to installed tests by name (all nine named functions present in CoreTests; row 4 shares row 3's test and lift cases A-H, host-vc); every one passed in host-core-r3

| Row (plan §Reasons that cannot fire) | Asserting test (task) |
|---|---|
| 1 `stranded` solver result | `everyLoopIsReachableSoNoStrandedResult`, 11,088 loops of the 24 (T-008) |
| 2 target fails the re-judgement | `fullVectorJudgementAgreesWithThePhysicalRun`, 11,088 vectors (T-008) |
| 3 nil outcome or a non-budget refusal | `sharedSearchNeverRefusesBeyondTheBudget`, the 24 and `wideAt20k` (T-008) |
| 4 a solution the keeper refuses | same test (`best` non-nil exactly when solutions > 0) (T-008); lift cases A … H (T-003) |
| 5 contrast reason `synced` or `impossible` | `contrastCommitGivesTheContrastReason`, every contrast (T-012) |
| 6 locked-slot edit or more edits than changes | `witnessesNeverEditALockedSlotAndCountTheirChanges` (T-011) |
| 7 `slotID` or `flowerID` nil in `actions(for:in:)` | `everyWitnessListsItsActionsAndVerifies` (T-009) |
| 8 `lockedSlot` in the fx-small replay | `actionListIsAsStated`; `lockedSlotIsRefusedOnLocked` (T-013) |
| 9 no-violation branch for an out-of-range prefix | `certificateEntriesStayInsideTheDomains` (T-008) |
| 10 `trivial` from a level's own start | `levelStartsAreNeverTrivial`, the 24 and wide (T-008) |

## Phase 9: Platforms

- [X] T-R03G2102-023 (lead) Core tests on both runtimes as a parallel pair (`pgrep -fl xcodebuild` empty first); the
  digest pin and R03-G21-01's pins hold on both. Before the tick, confirm non-zero `PhaseGardenSolverTests`,
  `PhaseGardenReplayTests` and `PhaseGardenSolverProbeTests` counts in each log (a filter that matched nothing also
  exits 0). Expected: exit 0 each. Check: `--name core-27 -- python3 scripts/xcodebuild_package.py --package
  Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
  PhaseGardenCoreTests --result-name r03-g21-02-core-27`; `--name core-26 -- python3 scripts/xcodebuild_package.py
  --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-26.5 --action test
  --only-testing PhaseGardenCoreTests --result-name r03-g21-02-core-26`. Refs: SC-R03G2102-006, 008. — Verified 2026-12-25: pgrep empty first; core-27 and core-26 exit 0 as a parallel pair, each 114 tests in 8 suites (PhaseGardenSolverTests, PhaseGardenReplayTests and PhaseGardenSolverProbeTests passed with the five R03-G21-01 suites; 13.3 s and 14.9 s); digest and R03-G21-01 pins hold
- [X] T-R03G2102-024 (lead) The lift on both runtimes as a parallel pair, after T-023 (`pgrep -fl xcodebuild`
  empty); confirm non-zero `CheapestDialSearchUnitTests`, `CheapestDialSearchTests` and `BinaryBlockSearchTests`
  counts in each log. Expected: exit 0 each. Check: `--name vc-27 -- python3 scripts/xcodebuild_package.py --package
  Packages/VisualCore --scheme VisualCore-Package --destination sim-27.2 --action test --only-testing
  VisualCoreSimulationTests --result-name r03-g21-02-vc-27`; `--name vc-26 -- python3 scripts/xcodebuild_package.py
  --package Packages/VisualCore --scheme VisualCore-Package --destination sim-26.5 --action test --only-testing
  VisualCoreSimulationTests --result-name r03-g21-02-vc-26`. Refs: FR-R03G2102-013, SC-R03G2102-009. — Verified 2026-12-25: after T-023, pgrep empty; vc-27 and vc-26 exit 0 as a parallel pair, 722 tests in 79 suites each (45.1 s, 46.6 s), CheapestDialSearchUnitTests, CheapestDialSearchTests and BinaryBlockSearch suites passed in each log

## Phase 10: CI

- [X] T-R03G2102-025 (lead) Group c mirror, alone. Re-read the group c filter of `round03-host-tests` from
  `.github/workflows/ci.yml` at run time (at tasks time line 312, 14 games with `ColorVaults` and `PhaseGarden`;
  R03-G16-04's T-022 moves `ColorVaults` to group d, after which the committed filter lacks it) and the latest
  `.autonomy/migration/checks/*.ci-mirror-c.json` (at tasks time `R03-G20-02.ci-mirror-c`, 383.97 s); the argv's
  `--filter` value is that committed filter, copied exactly, and the tick names the `ci.yml` line and whether
  `ColorVaults` was in it. Estimate: about 388 … 395 s with `ColorVaults`, lower without. Expected: exit 0 at most
  459 s (85 % of 540 s), each new suite under 60 s and no case at 30 s; above 432 s (80 %) a warning is recorded in
  research §Tuning for the next group-c gate. Past 459 s the heaviest stored-curriculum game of group c (read from the
  log's suite times) moves to group d with a dated `ci.yml` comment naming the seconds (own hunk; coordinated with
  R03-G16-04's move, one writer of `ci.yml` at a time), then `--name ci-mirror-d` (group d's new filter) and the next
  free `ci-mirror-c-rN`, each exit 0 under `timeout 540`. Check: `ci-mirror-c` as in the table below (the filter of
  tasks time; the one read at run time wins). Refs: spec §Exit gates, SC-R03G2102-008. — Verified 2026-12-25: group c filter re-read from ci.yml (13 games, ColorVaults moved to group d by R03-G16-04 in d8af791d7); ci-mirror-c exit 0 in 383 s, alone, below the 432 s warning line; no ci.yml edit

| Check | Command (tasks-time filter; replace by the committed one at run time) |
|---|---|
| `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|ColorVaults\|PhotonOrchard\|WavefrontWeaver\|PendulumTimeglass\|TimeLockLabyrinth\|PhaseGarden\|MoireObservatory\|AuroraGeode\|SnowflakeFoundry\|GeodeLocksmith'` |

- [X] T-R03G2102-026 (lead) After the pushes of the lift and solver commits, read their `ci` runs (`gh run list`; `gh
  run watch` only for a run already `in_progress`, never a queued one; never stop to wait; the first run after the
  lift push rebuilds the round-two and round-three SwiftPM caches, expected); a failure is fixed before the next
  gate; a runner-capacity cancel is rerun with `gh run rerun --failed`. Record run ids, outcome and group c duration in
  research §Tuning. Expected: `success` for the solver commit's run. Check: `--name ci-read -- gh run list --workflow
  ci.yml --branch main --limit 3`. Refs: spec §Exit gates. — Verified 2026-12-26: ci-read exit 0; run 51898274382 on dc8dd48ea (lift and solver commits inside) success in every job, group c 1,927 s job time; three queued runs cancelled for runner capacity; research §Tuning

## Phase 11: Reference regression and script tests

- [X] T-R03G2102-027 (lead) The seven-step ProjectM reference regression in two chunks (VisualCoreSimulation changed;
  CLAUDE.md rule 13), each alone. Expected: exit 0 each. Check: `--name reference-1 -- python3
  scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean`;
  `--name reference-2 -- python3 scripts/release_check.py --only reference-test-anglerendering-ios27
  reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26`. Refs: spec §Exit gates;
  plan Constitution II-a. — Verified 2026-12-25: reference-1 and reference-2 exit 0, each alone
- [X] T-R03G2102-028 (lead) The script tests alone in three parts (no other run-check, tick, ledger write or agent
  write meanwhile, in this or another gate; R03-G16-04's runs and ticks wait too). Expected: exit 0 each. Check:
  `--name script-tests-a -- python3 scripts/test_scripts.py -k '__main__.[A-L]*'`; `--name script-tests-b -- python3
  scripts/test_scripts.py -k '__main__.[M-Z]*'`; `--name script-tests-c -- python3 scripts/test_scripts.py -k
  'tool_tests_*'`. Refs: spec §Exit gates. — Verified 2026-12-25: script-tests-a, -b and -c exit 0, alone (after R03-G16-04's three, no other write meanwhile)

## Phase 12: Documents and reconcile

- [X] T-R03G2102-029 (lead) `docs/automatedtesting.md` (the R03-G21-02 entry: the unit-cost lift and its synthetic
  table, `dial-lines` and `dial-tests-unchanged`, the Phase Garden solver commands, the RECORD path, the six probe
  lines, the `git grep --no-index -L` absence checks and why not BSD `grep -L`, the one-decision-per-slot test, and its
  "Last updated" line); `README.md` R03-G21 row ("R03-G21-02 implemented, close pending" with the solver's facts:
  unit-cost lift, 24-level table, budget 500,000, digest pinned; until `record`) and its date; research §Tuning
  complete (model values held, the pinned digest against `b552787b…`, host duration of each new test class, the
  wide-20k time and the 24.4× bound, the certificate memory by arithmetic, the group c time, the ten cannot-fire rows
  with their tests, the CI run ids); shared files staged by own hunks only. Expected: exit 0. Check: `--name docs --
  python3 scripts/validate_docs.py`. Refs: spec §Exit gates; CLAUDE.md rules 16, 17. — Verified 2026-12-26: docs/automatedtesting.md R03-G21-02 entry and its Last updated line, README R03-G21 row 'R03-G21-02 implemented, close pending' (committed with the solver), research §Tuning complete with the CI run ids; docs-r3 exit 0
- [X] T-R03G2102-030 (lead) Reconcile the text with the installed code: contracts/solver.md (every public and internal
  declaration and every fixture name as installed, the suites' test counts), data-model.md, plan.md (file table, "as
  installed" wording, group c figures re-checked against the runs), research §0 (the API baseline at 6,512 / 6,513
  after the lift) and §Tuning, quickstart; test file headers carry no stale "RECORD" or "not yet confirmed" wording;
  amendments recorded in this file. Expected: exit 0. Check: the next free `documented-decls-rN` and
  `documented-api-rN` (argvs as T-018, only after a source change); the next free `docs-rN` (argv as T-029). Refs:
  spec §Lessons; FR-R03G2102-013. — Verified 2026-12-25: contract, data model, plan, quickstart and research reconciled to the installed code from a drafting agent's copies (Reconcile amendments R1, R2: the lift suite holds 11 tests); no source change, so no documented-decls-rN; docs-r2 exit 0

## Phase 13: Close

- [X] T-R03G2102-031 (lead) Run `/speckit-converge` and `/speckit-implement`, each through its skill, until converge
  appends nothing; every appended task is ticked only on an exit-0 run of the checks it names. Check: the checks the
  appended tasks name. Refs: spec §Exit gates. — Verified 2026-12-26: converge round 1 appended T-033 (implemented: build-r2, documented-api-r2, host-core-r4 exit 0); converge round 2 appended nothing (verify's doc comment matches the guard order)
- [X] T-R03G2102-032 (lead) No "RECORD" pin is left; then the catalog check last (after any `planning_index.py
  build`), `seal --gate R03-G21-02` and `record --gate R03-G21-02 --result pass`; the README row then says "R03-G21-02
  pass" with the date and totals; push after `prepush_scan.py` passes. Expected: `pin-set` exit 0 with the file
  listed; `catalog` exit 0. Check: `--name pin-set -- git grep --no-index -L 'pinnedReplayDigest: String = "RECORD"'
  -- Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenReplayTests.swift`; `--name catalog -- python3
  scripts/build_catalog.py --check`. Refs: spec §Exit gates. — Verified 2026-12-26: pin-set exit 0 (file listed, no RECORD pin); catalog exit 0 last; sealed (38 passing, 0 failed); recorded pass; README row 'R03-G21-02 pass (2026-12-26)'

## Facts checked at tasks time (2026-12-25, HEAD f93a3793f)

- `git diff --stat 9f8ebf63c -- Packages/ExperiencesRound03/PhaseGarden` and `git diff --stat 0cd2857a6 HEAD --`
  over Phase Garden, VisualCoreSimulation and its tests are empty; the last commit under the VisualCoreSimulation
  paths is `938c5f249` (R03-G20-02's lifts), an ancestor of `f47afd6f0`; `dial-tests-unchanged`'s diff against
  `f47afd6f0` is empty today.
- `CheapestDialSearch.swift` has 83 lines; `CheapestDialOutcome` is `Sendable` only (not `Equatable`).
- `docs/api/visualcore-public-api.txt` has 6,512 lines and `check_public_api.py` prints "public declarations: 6511",
  PASS (R03-G16-04's `Mesh.sectorRing` line committed in `90691537f`).
- `PhaseGarden/Core` holds four files (`PhaseGardenPuzzle.swift` 57 lines), `CoreTests` six; 67 `@Test` functions in
  five suites; 9 `checkPin` call sites; `checkPin` is a free function at `PhaseGardenTestFixtures.swift:38`, the
  levels are members of `enum PhaseGardenFixtures` (:58 … :139), `LCG` :145, `IndependentGarden` :162.
- `.github/workflows/ci.yml` line 312 is group c with 14 games, `ColorVaults` and `PhaseGarden` among them;
  R03-G16-04's T-022 (open) moves `ColorVaults` to group d. The latest mirror record is `R03-G20-02.ci-mirror-c`.
- `scripts/compare_line_range.py` exists (R03-G20-02).
- `README.md` holds another gate's uncommitted hunk (the R03-G10 row and the totals line); stage own hunks only.
  The R03-G21 row is line 132. `docs/automatedtesting.md` "Last updated" is line 8.
- R03-G16-04 is implementing (`93e804ae4`, `bdbb4b6bd`: ColorVaults scene files and its test target in
  `Packages/ExperiencesRound03/Package.swift`); both install windows read its state first.

## Dependencies

- T-001 → T-002 → agents A … D start together.
- A: T-003 → T-004. B: T-007. C: T-006 → T-008 → T-011. D: T-009 → T-010; T-012; T-013 → T-014; T-015.
- T-004 → T-005 (window 1, lift commit, push) → T-016 (window 2; needs T-007 … T-015) → T-017, T-018, T-019 (scans
  on the working tree) → T-020 (host runs, pin, solver commit) → T-021 (probe; T-015 ticked) → T-022 → {T-023 →
  T-024} → T-025 → T-026 → T-027 → T-028 → T-029 → T-030 → T-031 → T-032.
- B, C and D draft against the contract while A drafts; nothing of theirs is installed before the lift commit.
- One `swift` run of a package at a time; the script tests and the CI mirror run alone; the catalog check is the last
  command before seal.

## Parallel execution

- Agents A, B, C and D draft at once (disjoint files; four of at most ten agents, one writer per file). A part of an
  agent's work may be split further only by whole files, never two writers of one file.
- Example: A takes T-003, T-004 (two files); B T-007 (one file); C T-006, T-008, T-011 (one file, three parts); D
  T-009, T-010, T-012 … T-015 (three files); the lead T-001, T-002 and every install, run, pin, tick and commit.
- `core-27`/`core-26` and `vc-27`/`vc-26` run as parallel runtime pairs, one pair at a time; `documented-*`, `api` and
  the absence checks may run beside a simulator pair; the next gate's Spec Kit steps may start while the platform and
  reference runs of this gate run.

## Implementation strategy

MVP: the unit-cost lift (T-003 … T-005) and User Story 1 (T-006, T-007): a minimal, counted witness for every small
level, checked against a plain enumeration and a breadth-first reach. Then the bounds and refusals (US2), the proof
(US3), the rejection case (US4) and the replay digest (US5), then scans, platforms, CI, reference, documents and the
close.

## Requirement map

| Requirement | Tasks |
|---|---|
| FR-R03G2102-001 odometer search through the unit-cost overload | 003, 004, 006, 007 |
| FR-R03G2102-002 exact, sound, one decision per slot, no memo | 007, 008, 017 |
| FR-R03G2102-003 minimal edit count, ties | 006, 007 |
| FR-R03G2102-004 edits in free-slot order, accepted by the puzzle | 006, 007 |
| FR-R03G2102-005 work budget, `undecided`, default 500,000 | 007, 008 |
| FR-R03G2102-006 result kinds, witness fields, re-judgement | 006, 007, 008, 011, 022 |
| FR-R03G2102-007 `isBoard`, refusal after the budget | 007, 008 |
| FR-R03G2102-008 contrast through `PuzzleContrast` | 007, 011, 012, 022 |
| FR-R03G2102-009 witness and certificate checkers | 009, 010 |
| FR-R03G2102-010 replay digest, six probe lines | 013, 014, 015, 020, 021 |
| FR-R03G2102-011 typed refusals `r3-g21.solver` | 007, 008 |
| FR-R03G2102-012 R03-F07 parts, `PuzzleValidator` | 013, 014 |
| FR-R03G2102-013 the unit-cost lift, ring-and-line unchanged, +1 baseline line | 002 … 005, 024, 027 |
| SC-R03G2102-001 24-row table, breadth-first count, seeded split | 006, 020 |
| SC-R03G2102-002 plain enumeration count | 006, 020 |
| SC-R03G2102-003 12 boundaries, 7 refusals, `02300`, C2, C5 | 008, 017 |
| SC-R03G2102-004 certificates, 6 tampered | 009, 010 |
| SC-R03G2102-005 contrast reason and commit, 2 skips | 011, 012 |
| SC-R03G2102-006 digest on 3 runtimes, `lockedSlot` | 013, 020, 021, 023 |
| SC-R03G2102-007 `PuzzleValidator` on 4 levels | 013 |
| SC-R03G2102-008 counterexamples, 26 R03-G21-01 pins, 10 files unchanged | 001, 006, 017, 020, 023, 025 |
| SC-R03G2102-009 lift table, sweep, `dial-lines`, `dial-tests-unchanged`, +1 line | 001, 003 … 005, 024, 027 |

## Per-story mapping

| Story | Tasks |
|---|---|
| Foundational (the unit-cost lift) | 003, 004, 005 |
| US1 minimal checkable witness (P1) | 006, 007 (verified by 009, 010) |
| US2 bounded, sound search (P1) | 007, 008, 017 |
| US3 uniqueness and impossibility proven (P1) | 009, 010 |
| US4 rejection case (P1) | 007 (contrast), 011, 012 |
| US5 replay digest (P2) | 013, 014, 015, 020 (pin), 021, 023 |
| Cross-cutting | 001, 002, 016, 018, 019, 022 … 032 |

## Analyze amendments (2026-12-25)

`/speckit-analyze` cross-checked spec, plan, research, data-model, contracts/solver.md, quickstart, tasks and the
checklists against the committed code (`PhaseGarden/Core`, `PhaseGarden/CoreTests`, `VisualCoreSimulation`), the
ledger (read only), git history, R03-G20-02's executed artifacts and constitution 2.0.0. No critical finding; 1 high,
7 medium and 5 low, each resolved in the documents below. No task box is ticked by this step.

| ID | Severity | Finding | Resolution |
|---|---|---|---|
| A1 | HIGH | `ci.yml` rule contradicted: spec (overrides, proposed files) said no edit, research S14 said no edit and a move, plan and T-025 allowed a group move | One rule everywhere: no `ci.yml` edit unless `ci-mirror-c` exceeds 459 s; then the heaviest stored-curriculum game of group c moves to group d (own hunk, dated comment, one writer, then `ci-mirror-d` and the next free `ci-mirror-c-rN`). Spec overrides, §Lessons, exit-gate row, proposed files; research S14; plan §CI group timing; ownership above; quickstart step 8 |
| A2 | MEDIUM | research §0 API baseline stale (6,511 lines, "public declarations: 6510") | Now 6,512 lines and "6511" before this lift (R03-G16-04's `90691537f` committed), 6,513 and "6512" after; spec, plan, tasks already said so |
| A3 | MEDIUM | research §0: `git diff --stat f47afd6f0 HEAD -- Packages/VisualCore …` "is empty" no longer holds (`90691537f` adds 3 VisualCoreScenes files) | Scoped to VisualCoreSimulation sources and tests (still empty, as `baseline-head` checks); the VisualCoreScenes change named |
| A4 | MEDIUM | Frozen call forms incomplete in plan and contract (`checkPin` signature, `IndependentGarden.run` return type, `verdict` labels) | Read from `PhaseGardenTestFixtures.swift`: free function `checkPin(_ label: String, _ actual: String, _ pinned: String, sourceLocation: SourceLocation = #_sourceLocation)` :38; `run(…) -> (ticks: [IndependentGarden.Tick], judgement: String)` :180; `verdict(_:flowers:hold:horizon:stamina:) -> String` :224. New contract §Committed test fixtures; plan §File ownership and the frozen list above updated |
| A5 | MEDIUM | `BloomReplayScript` used by tasks, data-model and the probe but absent from contract §Tests | Added with frozen types: `static let table: [String]` (22 `;`-separated rows with the expected result), `static let actions: [PhaseGardenAction]`, `static func actionFiveF2() -> [PhaseGardenAction]`; data-model row and frozen list aligned |
| A6 | MEDIUM | `CheapestDialOutcome` is `Sendable` only (tuple `steps`), but contract, data-model and research did not say how it is compared | Contract §Tests, data-model and research S10: compared field by field (`search` with `==`, `steps` element by element, nil distinct from `[]`); no conformance added |
| A7 | LOW | "R03-G21-01 … revision `a318bc856`" reads as an R03-G21-01 commit | Checked: the ledger records `a318bc856` (HEAD when `record` ran, R03-G14-01's seal commit); the record commit is its child `2ba888512`; the module's last commit `9f8ebf63c` is an ancestor. Kept, worded as the ledger revision in spec and research |
| A8 | MEDIUM | "work equals the whole tree on 14 of the 24" stated as fact ("exactly" in T-008); `run_all.txt` does not print it | Marked model-only (derived from the model table by arithmetic: cx-cascade, cx-late, pair, quad, tight, cx-flag, cx-line, sf-01, -03, -04, -09, -10, -11, -12), to be confirmed by `searchBranchesOncePerLoopSlot`; spec C5, US2 scenario 5, SC-003, quickstart, T-008 |
| A9 | MEDIUM | `wideAt20k` is `try?`: a nil value would let rows 3 and 10, the wide boundary and C5 pass vacuously | Every reader records an Issue when it is nil (contract, data-model, research S12, T-006) |
| A10 | LOW | spec line refs: `PuzzleReplay.swift:26`/`:51` and `CheapestDialOutcome` `:13` | `:24`/`:49` and `:14` (research already had `:24`/`:49`) |
| A11 | LOW | plan §Memory: "wide … certificate is never kept" omits the transient entries the shared search holds before it stops | About 20,000 entries (under about 3 MB) held during the wide search and dropped when it stops; with the probe's search in parallel under about 6 MB |
| A12 | LOW | Thread affinity of the tests unstated (parallel suites, lazy `wideAt20k`, probe timing under load) | plan §Context lifecycle: no actor or thread affinity; lazy thread-safe initialisation; probe times printed, never asserted |
| A13 | LOW | `plainReach(_:from:)` did not say whether `from` is the free-slot vector or the full loop | A full loop (`level.gusts` for the start), keyed by the full loop's line (contract, data-model, T-006) |

Checked without finding: the 13 proposed names and `pinnedReplayDigest` are still free under `Packages/`; the target
paths `PhaseGarden/Core` and `PhaseGarden/CoreTests` are the committed targets (`Package.swift` :144 … :152); the
runtime is consistent (deployment iOS 26.0 and macOS 15; evidence on `sim-27.2` and `sim-26.5`); the identity is
consistent (`r03-g21.phase-garden`, premium; `rulesID` `r03-g21-phase-garden`; reason code `r3-g21.solver` after the
`r3-gNN.solver` pattern); 67 tests in 5 suites and 9 `checkPin` call sites; `CheapestDialSearch.swift` 83 lines with
the ring-and-line overload at 45 … 82; every FR and SC maps to at least one task.

## Reconcile amendments (2026-12-25)

- R1: contract, data model, plan, quickstart and research reconciled to the installed code (as-installed wording,
  test counts 11 / 27 / 17 / 3, line counts, fixture callers, the pinned digest, the committed group c filter, the
  `ci-mirror-c` time of 383 s).
- R2: the lift suite `CheapestDialSearchUnitTests` holds 11 tests, not 12: the ticks of T-003 and T-004 and the
  subject of `73db5de29` say 12; the testing doc and README say 11 (`host-vc` counts 24 tests in 3 suites,
  11 + 8 + 5).

## Phase 14: Convergence

- [X] T-R03G2102-033 Correct the doc comment of `PhaseGardenReplay.verify` (`PhaseGardenReplay.swift:75-77`): a
  trivial witness on an unsynced start gives false at the target's judgement (its target is the start, which the
  physical judge does not call `synced`), not at the commit, per FR-R03G2102-009 (contradicts, comment only). Check:
  the next free `build-rN`, `documented-api-rN` and `host-core-rN`. — Verified 2026-12-25: verify's doc comment corrected (comment only); build-r2, documented-api-r2 and host-core-r4 (114 tests in 8 suites) exit 0
