# Tasks: R03-G22-02 — Moire Observatory: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/solver.md](contracts/solver.md), [quickstart.md](quickstart.md), [checklists/solver.md](checklists/solver.md)

**Format**: `T-R03G2202-### [P?] [US?] (owner) Description` — `[P]` runs in parallel (different files, no open
dependency); `[USn]` names the user story of spec.md; the owner is the lead or agent B … D (§Ownership below).

**Device work waits for ImplementationLock-100.** This feature is pure CPU logic (spec §Canonical overrides:
device-only items none, owner-only items none). No task here installs, launches or tests anything on a physical
device; `python3 scripts/migration_ledger.py guard-device` stays closed until ImplementationLock-100 is recorded, and
any later device observation of this solver is tagged for after it (D1 → D2 → D3). No task is a device or owner item.

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G22-02 --name <check> -- <argv>`, argument
  lists only (no `bash -c`, no `python3 -c`, no pipe; the `|` inside a `--filter` value is regular-expression
  alternation in one argument), relative paths only (never an absolute or scratchpad path in an argv) and a new name
  for every run (the next free `-rN` of its stem after a failure or a change; planned names never take a `-rN`
  suffix but the RECORD runs `host-core-r2` and `host-core-r3`). The 28 names and argvs are plan.md §Compile and test
  plan; each task writes its argvs out in full after "Check:". Every run stays under 540 s (`timeout 540` or
  `--max-seconds`); a run that nears it is split by whole test classes into `<check>-a` and `<check>-b`.
- **Ticks:** a task is ticked only on a run-check whose recorded `exit=` reads 0, read before the tick (never chained
  after a run-check unread); an agent's report is never evidence. The tick line cites the date, the check name and
  `exit=0`, and copies every count as the log prints it ("Test run with N tests in M suites", "public declarations:
  N; undocumented: M", a `PROBE` line); a count is never recounted or taken from an agent's report (R03-G21-02
  Reconcile R2: a tick said 12 tests where the log showed 11). A check that failed keeps its record and is named in
  the tick with the fix; the cited run is the first exit-0 run after the fix. No run-check, tick or ledger write while
  the script tests of this or another gate run.
- **Commits:** commit after each task with explicit paths (never `git commit -a`; `tick_task` is given the task's
  paths) and no trailers. One code commit:
  - **The solver commit** (made at the end of T-019, after the working-tree scans T-016 … T-018): the five Moire
    Observatory files with the pinned digest, research §1 and §Tuning so far and the ticks of T-002 … T-013 and
    T-015 … T-019. T-014 with T-020 (after `probe`), T-021 and T-022 are then committed each with its tick.
  - Push in batches (every gate or about 30 minutes) after `python3 scripts/prepush_scan.py` passes.
  - **Shared files:** `README.md`, `docs/automatedtesting.md` and `.github/workflows/ci.yml` may hold other gates'
    committed changes or uncommitted hunks (at tasks time `README.md` is modified in the working tree by another gate:
    the R03-G10 row, line 121, and the totals, line 144; R03-G17-04, tasked at `cd056e0d1`, edits `ci.yml` group c
    and `README.md`). Each is re-read at the task that touches it. `README.md` is staged only as a blob (T-028,
    T-031): the edit is applied to a scratchpad copy of `git show HEAD:README.md`, written with `git hash-object -w
    <copy>` and staged with `git update-index --cacheinfo 100644,<blob>,README.md`; `git diff --cached --
    README.md` shows only this gate's hunk, the same edit is made in the working tree and its foreign hunks stay
    unstaged; never `git add README.md`. Any other shared file is staged by its own hunks only (`git diff -U0 --
    <file>` cut to the own hunks, then `git apply --cached --unidiff-zero`). `.build/` and `.build-typecheck/` are
    git-ignored and never staged; other gates' untracked check records are never staged here.
- **No VisualCore change, so no lift window; the step is the install (T-015)** (spec clarify answer 2; plan §Install and
  ordering). Every build of `Packages/ExperiencesRound03` still compiles the whole round-three package and the
  VisualCore products it uses, so the five game files are copied in at one quiet point (T-015): only while `pgrep -fl
  'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing and no other gate's chain, script-test run or lift
  window is open. R03-G17-04 (tasks `cd056e0d1`) plans a VisualCoreScenes lift (`MeshOutline.hueGlyph`, API 6,512 →
  6,513), a Color Vaults adoption and a `ci.yml` move of `PhotonOrchard` to group a; `git status --short Packages
  .github` and `git log --oneline -5` are read first, and a failure in a foreign file is named in the tick, never edited
  here. Nothing is edited in the working tree while a run compiles it; agents draft in scratchpad copies (lesson "no
  source edits during a chain").
- **Ownership** (one writer per file; at most ten agents; agents never build, run `swift test`, commit or push). The
  agent letters follow R03-G21-02 as executed (A, there the lift, is not used); plan §File ownership and
  contracts/solver.md use the same letters since the analyze step (Analyze amendments A1):
  - Lead: installs every agent file; `README.md`, `docs/automatedtesting.md`, the spec documents, the contract
    compile (T-002), the digest pin (one line of D's replay test file, after installation), every run, pin, tick,
    commit and push. No `Package.swift`, VisualCore or R03-G22-01 file is edited. `ci.yml` is not edited unless
    `ci-mirror-c` exceeds 459 s; then only the group move of T-024 (one rule in spec §Lessons, research S14, plan and
    here).
  - Agent B (the solver): `Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatorySolver.swift` (with the
    additive `MoireObservatoryPuzzle.isBoard` extension); calls the committed unit-cost overload by its signature,
    never a copy.
  - Agent C (solver tests and fixtures): `.../CoreTests/MoireObservatorySolverTests.swift` with the file-scope
    `struct MoireModelRow`, the internal `enum MoireSolverFixtures` and `@Suite struct MoireObservatorySolverTests`
    (28 tests), the worst-level test with its fallback included.
  - Agent D (replay, replay tests, probe): `.../Core/MoireObservatoryReplay.swift`,
    `.../CoreTests/MoireObservatoryReplayTests.swift` (with `enum MoireReplayScript`; 16 tests) and
    `.../CoreTests/MoireObservatorySolverProbeTests.swift` (4 tests); uses C's `MoireSolverFixtures` and R03-G22-01's
    `MoireObservatoryFixtures` and `IndependentSky`, never a second enumeration or fixture copy.
  - An agent's ownership ends at installation; afterwards the lead edits the file.
- **Frozen name list** (T-003; R03-G18-03 T-021 lesson): before the agents start, the lead hands each the same list,
  each name with `static let` / `static func` / `init` / member, argument labels, `throws(…)`, optionality and return
  type, as compiled at T-002:
  - committed VisualCoreSimulation: `CheapestDialSearch.run(sizes:start:budget:keepLimit:violated:)
    throws(ProductSearchError) -> CheapestDialOutcome?` (`CheapestDialSearch.swift:106`); the ring-and-line
    `run(sizes:start:wraps:budget:keepLimit:violated:)` (`:68`, counterexample 3 only); `CheapestDialOutcome` fields
    `search`, `best`, `bestCost`, `bestChanged`, `steps: [(index: Int, delta: Int)]?` (`Sendable`, not `Equatable`:
    compared field by field); `ProductSearchOutcome` (`work`, `finished`, `solutionCount`, `refutation`;
    `Equatable`); `ProductRefutation(domainSizes:entries:)`, `RefutationEntry.deadEnd(prefix:constraint:)` /
    `.solution(_:)`; `RefutationError.size(String)`, `.gap(entry:)`, `.notViolated(entry:)`, `.notSolved(entry:)`;
    `RefutationChecker.verify(_:violates:solves:)`; `PuzzleContrast.first(_:from:reason:)`;
    `PuzzleReplay.digest(from:actions:apply:fingerprint:)`, `replayed(_:moves:from:)`; `FingerprintChain()`,
    `append(_:)`, `digest`, `static func digest(_:)`; `PuzzleValidator.certify(_:rules:)`;
  - every public and internal declaration of contracts/solver.md: `MoireSolverError` (`budget(Int)`, `start(String)`,
    `reasonCode`), `MoireContrast`, `MoireWitness` (memberwise init, `moveCount`, `isUnique`), `MoireSolverResult`,
    `MoireObservatorySolver.solve(_:start:budget:)`, `defaultBudget`, `maxBudget` (the solver's 100,000,000;
    `MoireObservatoryLevel.maxBudget` is the level's 40), `certificateLimit`, `searched(_:start:budget:)
    throws(MoireSolverError) -> (result:, sizes:, outcome:)`, `startValues(_:_:)`, `move(_:index:value:) ->
    MoireDialEdit?`, `contrast(_:target:)`, `isBoard(_:)`, `MoireObservatoryReplay.digest(_:actions:)`,
    `actions(for:in:)`, `verify(_:witness:)`, `verifyCertificate(_:_:) throws(RefutationError) -> Int`,
    `pipelineParts(_:)`, `action(_:in:tick:)`;
  - C's fixture API (contract §Tests): `MoireModelRow` and its eleven fields; `MoireSolverFixtures.fxB3()`,
    `cxFlag()`, `cxRing()`, `worst()`, `sf(_:)`, `smallLevels()`, `make(_:width:height:periods:rotations:offsets:
    locked:targets:forbidden:allowance:budget:flagged:)` — each `throws(MoireObservatoryError)` — and the
    non-throwing `sfID(_:) -> String`, `plainCount(_:) -> Int`, `nodeBound(_:) -> Int`, `wholeTree(_:) -> Int`,
    `rows() -> [MoireModelRow]`, `static let table: [String]`;
  - D's `static let pinnedReplayDigest: String` and `static let modelReplayDigest: String` (in
    `MoireObservatoryReplayTests`), `enum MoireReplayScript` (`static let table: [String]`, `static let actions:
    [MoireObservatoryAction]`, `fields(_:) -> [String]`, `build() -> [MoireObservatoryAction]`, `actionSevenR4() ->
    [MoireObservatoryAction]`), `MoireObservatorySolverProbeTests.milliseconds(_ duration: Duration) -> Int64` and
    `work(_ result: MoireSolverResult) -> Int`;
  - the committed call forms of `MoireObservatoryTestFixtures.swift` (contract §Committed test fixtures): the
    throwing `static func` levels of `enum MoireObservatoryFixtures` (:48), each `throws(MoireObservatoryError) ->
    MoireObservatoryLevel`: `fxSmall()` :57, `cxParity()` :65, `cxForbidden()` :72, `cxStrays()` :80, `pair()` :89,
    `trio()` :97, `quad()` :106, `locked()` :115, `wide()` :124, `tight()` :133, `all()` :140 (`->
    [MoireObservatoryLevel]`); `variant(_:targets:forbidden:allowance:start:) -> MoireObservatoryLevel?` :147; the
    free function at file scope `checkPin(_ label: String, _ actual: String, _ pinned: String, sourceLocation:
    SourceLocation = #_sourceLocation)` :38, returning nothing (records an Issue on "RECORD"; never used for the new
    pin); `struct LCG` :173 (`init(seed: UInt64)`, `mutating func next(_ bound: Int) -> Int`); `enum IndependentSky`
    :189 with `judgement(_:_:strayFirst:targets:forbidden:allowance:) -> String` :237, `allSettings(_:) ->
    [MoireSetting]` :270, `successors(_:_:)` :298, `reachable(_:) -> [MoireSetting: Int]` :320 (from the stored
    start), `shortestCount(_:to:) -> Int` :338, `setting(_:) -> MoireSetting` :362.
  T-015 compares every cross-agent reference with this list before the first build.
- **Fixtures (deterministic; no random source, clock or floating point in any test but the probe's printed times):**
  R03-G22-01's ten fixed levels (read-only); the data-only `r03-g22-fx-b3` (fx-small's data with budget 3,
  fingerprint `1652acc2d12fa385a2e853f548f66c62292177d5979a2305c4bb8888fb8d671a`), `r03-g22-cx-flag` (locked's data
  with `certifiedImpossible`, `ffed223fd1ba7784d01da36211c6aca2b4877708ed4b5ad9e21dc0fdd791c00c`), `r03-g22-cx-ring`
  (sky 4 × 6, layers (3, 1, 0) (2, 4, 0) as (period, rotation, offset), l1 locked, target 1.0, forbidden 3.2,
  allowance 3, budget 1; `d9cbf271e3441d8a2bc0d030e11d85c9a501a87138cd6fa879a90cf85f7c7f7b`) and `r03-g22-worst` (sky
  12 × 12, layers (6, 0, 0) (6, 1, 0) (6, 2, 0) (6, 3, 0), none locked, target 6.6, no forbidden point, allowance 0,
  budget 40; `01dd7b1ca367548d39188c29f151951e47538701167e1068ccc9e0eb4def5581`); the 12 seeded levels `r03-g22-sf-01
  … 12` of spec §Model predictions as literals (the model drew them once with seed 2202; the tests hold the literals,
  no seed at run time; fingerprints from the model's `report.py`). Expected values are the g2202 model's
  (`.autonomy/private/lead-scripts/g2202`, `VC_REPO=<repo> python3 run_all.py` from a copy, prediction digest
  `f980bb4e28a0dd794d6975cf0a364118fa0b5e57c2179eade43b9b6122316193`). A level the initializer refuses, or a value
  that differs, is traced to its cause in the model or the code and recorded in research §Tuning, never re-pinned to
  the Swift output (R03-G20-02 R3: a fingerprint written for a flagged level is checked against the model's flag
  handling before anything else).
- **RECORD rule** (plan rows 11 … 13 and 15, research S8, contract §Pins): the replay digest is the only new pin.
  While `pinnedReplayDigest` is "RECORD" it is read through a non-failing helper (model: R03-G21-02's
  `PhaseGardenReplayTests.replayDigestIsPinned`, `PhaseGardenReplayTests.swift:847 … 866`) that prints `PROBE
  replay-digest <hex>` and passes, never through `checkPin`; the pair is the first two exit-0 host runs whose printed
  digests are equal; the lead then writes the value and the next run (`host-core-r3`, or the next free `-rN`) must
  pass with it. The lines are read with the exact pattern `^PROBE replay-digest [0-9a-f]{64}$` (the probe suite runs
  inside `MoireObservatoryCoreTests` too, so a host-core log holds two such lines, and `PROBE
  replay-digest-action7-r4` / `-empty` / `-model` share the prefix). The gate is never sealed with "RECORD"
  (`pin-set`, T-031).
- **Paths:** `MO` is `Packages/ExperiencesRound03/MoireObservatory`. Argvs always spell the full relative path.
- **Test time:** each test class under 30 s on the host (measured, printed, never asserted; CI runners are about 3×
  slower); `r03-g22-wide` at the default budget (1,345 nodes, no lazy static); `r03-g22-worst` only in
  `worstLevelAttainsTheNodeBound` (twice) and once in the probe, never elsewhere; no soak, endurance or long replay
  run. Test runs go in their own call (`run_in_background` when long), never with a trailing `&`; no two `swift test`
  runs of one package overlap.
- **The worst level and the clarify fallback** (spec clarify answer 3; plan §The worst level; research S12): if
  `worstLevelAttainsTheNodeBound` takes more than 25 s in a host-core log, or `PROBE worst-ms` exceeds 12,500, the
  test runs at 32,760 only (still `undecided(work: 32,760)`), SC-R03G2202-003 counts 10 tested boundaries and the
  32,761 row is bounded by arithmetic from the model; if `worst-ms` exceeds 25,000 the probe also runs at 32,760 and
  prints `PROBE worst-work 32760`. Either change is a dated amendment in this file and research §Tuning, a new test
  run under the next free `host-core-rN`, and never a silent edit. Tasks-time trial (§Compile trial at tasks, not
  evidence): 1,205 ms for the default search and 1,180 ms at 32,760, about 2.4 s for the test, unloaded (research
  S12).
- **Rules for every file:** Swift 6 strict concurrency, `Sendable` values; `///` docs with range, cost and
  determinism on every public and internal declaration; a plain `catch` (never `catch let … as T`) around
  typed-throws calls; loops, not nested closure literals, for test tables; no e-mail- or UUID-shaped literal,
  absolute path or denylisted ProjectM name; the solver file never names `BlockJudgementMemo` or `CheapestSolution(`,
  not even in a comment; lines at most 120 characters; LF.

## Lessons carried (applied up front)

- **Compile the contract before the agents draft** (checklist CHK012; research §1): T-002, ahead of the briefs.
- **Cross-agent names before the build** (R03-G18-03 T-021): the frozen name list, compared at the install.
- **Exact argvs** (R03-G18-03 T-022; R03-G20-02 R5, R11, R12): every argv is plan.md's or written out in the task; no
  `<…>` placeholder is left at implement; absence checks use `git grep --no-index -L <pattern> -- <file>`, which lists
  the file and exits 0 exactly when the pattern is absent (BSD `/usr/bin/grep -L`, which run-check resolves, exits 1
  when it lists the file).
- **The probe prints what it promises** (R03-G17-03 T-044): the eight FR-R03G2202-010 lines on every run.
- **Every reason that cannot fire is asserted** (R03-G17-03 T-045): plan §Reasons that cannot fire, eleven rows,
  each with its named test (table at T-021).
- **Doc comments say what the code does** (R03-G21-02 converge T-033: `PhaseGardenReplay.verify`'s comment named the
  wrong failing step for a trivial witness): `MoireObservatoryReplay.verify`'s comment names the step at which each
  false case fails (T-009), and converge reads every new doc comment against FR-R03G2202-009 before anything else.
- **Counts as logs:** copied from the log, never recounted (R03-G21-02 Reconcile R2).
- **README rows** say "R03-G22-02 implemented, close pending" until `record` (T-028), then "pass" (T-031); staged
  only as a blob.
- **Test headers do not go stale** (R03-G20-02 R10): no test file comment says "RECORD until …" or "not yet
  confirmed"; the pin's doc states the rule, not the state.
- **CI:** loops, not nested literals; no `catch let … as`; no wall-clock assertion; pushes batched; never `gh run
  watch` on a queued run; never stop work to wait for CI; the group c filter is re-read at run time (R03-G17-04 moves
  `PhotonOrchard` out of it).

## Phase 1: Setup

- [X] T-R03G2202-001 (lead) Baseline. Re-read the inputs before any draft is installed: the Moire Observatory module
  equals its last commit `2234da195` in the working tree; the module and VisualCoreSimulation are unchanged since the
  clarify commit `27c0aa878` at HEAD (the last commit under VisualCoreSimulation is `73db5de29`, an ancestor); the
  module has 117 public declarations; re-grep that `MoireObservatorySolver`, `MoireSolverError`, `MoireSolverResult`,
  `MoireWitness`, `MoireContrast`, `MoireObservatoryReplay`, `MoireSolverFixtures`, `MoireModelRow`,
  `MoireReplayScript`, `MoireObservatorySolverTests`, `MoireObservatoryReplayTests` and
  `MoireObservatorySolverProbeTests` have no whole-word match under `Packages/`, and `isBoard`, `pinnedReplayDigest`,
  `BlockJudgementMemo` and `CheapestSolution` none under `MO/` (research §0); `CheapestDialSearch.swift` has 133 lines
  with the unit-cost overload's signature at line 106. Expected: exit 0 and an empty stat for each diff; "public
  declarations: 117; undocumented: 0"; no match. Check: `--name baseline -- git diff --exit-code --stat 2234da195 --
  Packages/ExperiencesRound03/MoireObservatory`; `--name baseline-head -- git diff --exit-code --stat 27c0aa878 HEAD
  -- Packages/ExperiencesRound03/MoireObservatory Packages/VisualCore/Sources/VisualCoreSimulation`; `--name
  documented-decls-before -- python3 scripts/check_public_api.py --packages
  Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2202-mo-api.txt --update`. If another gate
  commits under these paths first, the tick names the commit and the reason. Refs: SC-R03G2202-008, SC-R03G2202-009. — Verified 2026-12-26: baseline exit 0 (2234da195, empty stat); baseline-head exit 0 (27c0aa878..HEAD, empty); documented-decls-before exit 0, 117 / 0; by hand: none of the 12 proposed names under Packages, no isBoard / pinnedReplayDigest / BlockJudgementMemo / CheapestSolution under MO/, CheapestDialSearch.swift 133 lines with the unit-cost signature at :106.
- [X] T-R03G2202-002 (lead) Contract compile (checklist CHK012; research §1), before T-003 and before any agent drafts:
  in a scratchpad copy outside the repository (`Packages/ExperiencesRound03`, `Packages/VisualCore` and
  `Packages/VisualCoreRendering` without their `.build`, and a link named `External` beside `Packages` to the
  repository's `External`, so `VisualCoreRendering`'s `../../External` binary-target paths resolve unchanged), add the
  two sources with every public and internal declaration of contracts/solver.md (bodies as the contract's §Behaviour, or
  trivial) and a test file holding C's and D's fixture API and the committed call forms of the frozen list; `timeout 540
  swift build --target MoireObservatoryCore` and `--target MoireObservatoryCoreTests` in the copy; `check_public_api.py
  --packages` on the copy (a copy of the script beside it, since its baseline must lie under its root) reads 146. A
  signature that does not compile is corrected in contracts/solver.md first and named in research §1 and the tick; the
  frozen list (T-003) is the compiled one. Record in research §1: the date, the two build results, the count, and the
  trial values below (scratch, not evidence; the tests are). If the tasks-time trial (§Compile trial at tasks) is still
  current — `baseline-head` exit 0 and no declaration line of contracts/solver.md changed since `003274ce2` (the analyze
  step changed only agent labels, comments, the written-out parameter types of the two probe helpers and the `verify`
  behaviour text; Analyze amendments A13) — it is recorded as is; otherwise it is repeated. Expected: both builds
  complete; 146; no signature change. Check: `build` (T-015), where the installed files compile against the same
  contract. Refs: FR-R03G2202-001, 006 … 010; SC-R03G2202-009; checklist CHK012. — Verified 2026-12-26: the tasks-time compile trial (scratch copy with VisualCoreRendering and External; MoireObservatoryCore and MoireObservatoryCoreTests built; 146 declarations; no signature fix) is reused: the declaration lines changed since 003274ce2 only spell out the probe helpers' parameter types, and the trial's MoireObservatorySolverTrialTests.swift:85/:90 already used milliseconds(_ duration: Duration) -> Int64 and work(_ result: MoireSolverResult) -> Int (A13). Scratch, not evidence; the build check is build at T-015.
- [X] T-R03G2202-003 (lead) Agent briefs: the frozen name list (as compiled at T-002), the contract, the model values
  each agent's tests need (copied from spec §Model predictions, contract §Tests and data-model.md, never re-derived
  by an agent), the rules for every file and the scratchpad target paths; agents B, C and D start together after
  T-002. Expected: every cross-agent reference installed at T-015 matches the list (mismatches fixed in place and
  listed in that tick). Check: `build` (T-015). Refs: plan §File ownership; lesson R03-G18-03 T-021 (no FR: the names
  serve every FR). — Verified 2026-12-26: briefs sent to agents B, C and D with the frozen names, contract and model values; every cross-agent reference compared at T-015 (MoireSolverFixtures members used by D all declared by C), no mismatch; build exit 0.

## Phase 2: Foundational — the shared test fixtures (blocks every story's tests)

- [X] T-R03G2202-004 [P] (agent C) Write the fixture API first in `MO/CoreTests/MoireObservatorySolverTests.swift`:
  the file-scope `struct MoireModelRow` (eleven fields of contract §Tests) and the internal `enum
  MoireSolverFixtures` (`typealias Level`, `E`, `F`): `fxB3()`, `cxFlag()`, `cxRing()`, `worst()` through the level
  initializer with the data of §Fixtures; `make(_:width:height:periods:rotations:offsets:locked:targets:forbidden:
  allowance:budget:flagged:)` with id `sfID(_:)` ("r03-g22-sf-<nn>") and points as flat `[x, y, …]` pairs; `sf(_:)`
  for n 1 … 12 with the literals of spec §Model predictions (any other n a `preconditionFailure`); `smallLevels()`
  the 24 in the table's order (the nine fixed levels but `wide`, fx-b3, cx-flag, cx-ring, sf-01 … 12);
  `plainCount(_:)` the settings of `IndependentSky.allSettings` whose `IndependentSky.judgement(level, setting)`
  starts with "solved:" (physical, flag ignored; never a flag-aware judgement, R03-G20-02 R2); `nodeBound(_:)` = 1 +
  Σ_(k = 0 … F − 1) 8^k · 8 · (1 + p_(k+1)) over `level.freeLayers`' periods and `wholeTree(_:)` = 1 + the running
  products of `domainSizes`, both in loops; `static let table` the 24 `;`-separated rows and `rows()` built in a
  loop; and the first test of `@Suite struct MoireObservatorySolverTests`, `dataOnlyFixturesMatchTheModel`: the four
  data-only fingerprints equal the model values and every sf level builds with its model fingerprint (printed; a
  mismatch is traced against the model's flag and data handling, never re-pinned). Every throwing call inside `do {
  … } catch { Issue.record(…) }`. Fixtures: as §Fixtures; no seed at run time. Check: tick evidence `host-core-r3`
  (T-019). Refs: SC-R03G2202-001, 002, 008. — Verified 2026-12-26: agent C's MoireObservatorySolverTests.swift installed at T-015; build exit 0; host-core, host-core-r2, host-core-r3 exit 0 (117 tests in 8 suites each); MoireObservatorySolverTests 28 tests pass.

## Phase 3: User Story 1 — every solvable level has a minimal, checkable witness (P1) 🎯 MVP

- [X] T-R03G2202-005 [P] [US1] (agent C) Tests part 1 in `MO/CoreTests/MoireObservatorySolverTests.swift` (12 tests):
  - `modelTableHoldsOnEveryLevel` (SC-001): on the 24, kind, witness edits (`l<k> r<v>` / `l<k> o<v>`), solution
    count, work, node bound, certificate entries, dead ends per constraint, target line and its `physicalJudge` text
    and contrast text equal the row; `seededLevelsSplitThreeThreeSix`: unsolvable sf-01, -07, -09; unique sf-10, -11,
    -12; several the other six;
  - oracles: `solutionCountEqualsThePlainCount` (SC-002, the 24) and `editCountEqualsThePlainReach` (the least
    distance of `IndependentSky.reachable` over the revealing settings equals the edit count, the 24);
  - `witnessesApplyEditByEditToTheirTarget`: edits accepted one by one by `MoireObservatoryPuzzle.apply` from the
    start, variable order (free layer ascending, rotation before offset), ending at the target; `physicalJudge(target)`
    `solved`; `moveCount == changedEntries`; `isUnique` exactly when `solutionCount == 1`; `contradictsFlag` true only
    on cx-flag (FR-003, FR-004, FR-006);
  - acceptance scenarios (US1): `fxSmallIsSolvedInFourEdits` (l1 r0, l1 o1, l2 r2, l2 o1; target `2/1,0/1,2/1`,
    `solved:2`; 1 solution, work 353, 272 entries (0: 264, 1: 1, 2: 6), contrast l1 r1 `missing:5.2`);
    `lockedKeepsItsLockedLayers` (1 edit, l2 r0, target `4/2,5/0,0/1`); `honestImpossibleLevelsAreUnsolvable`
    (cx-parity work 1 and 1 entry; cx-forbidden and cx-strays work 25 and 16 entries);
    `tiesKeepTheFirstVectorInOdometerOrder` (pair keeps `3/2,1/0` over `3/2,7/0`);
  - counterexamples (SC-008): `counterexampleOneHalfDecidedJudgeCutsTheSolution` — the half-decided judge (a free
    layer decided once its rotation is set, its offset read from the stored start), the start-read judge and the
    forbidden-on-prefix judge, written in the test from the public sky: fx-small `unsolvable` after 42, 1 and 1
    nodes; the half-decided judge wrong on 5 of the 6 solvable small fixed levels (all but locked); the start-read
    judge ends all nine at the root; the forbidden-on-prefix judge ends fx-small, quad and tight at the root;
    `counterexampleTwoFlagIsContradicted` — cx-flag `solved` in 1 edit (l2 r0, `solved:0`; 1 solution, work 49, 40
    entries) with `contradictsFlag` true; `counterexampleThreeAnEditIsOneDialChange` — cx-ring 1 edit (l0 r4, target
    `4/0,4/0`, `solved:3`; 5 solutions, work 33, 24 entries; contrast l0 r0 `missing:1.0`) while the committed
    ring-and-line overload with every `wraps` true keeps `0/2,4/0` (2 edits, cost 2).
  Fixtures: T-004's. Check: tick evidence `host-core-r3` (T-019). Refs: FR-R03G2202-001 … 004, 006;
  SC-R03G2202-001, 002, 008. — Verified 2026-12-26: agent C's MoireObservatorySolverTests.swift installed at T-015; build exit 0; host-core, host-core-r2, host-core-r3 exit 0 (117 tests in 8 suites each); MoireObservatorySolverTests 28 tests pass.
- [X] T-R03G2202-006 [US1] [US2] [US4] (agent B) Write `MO/Core/MoireObservatorySolver.swift` per contracts/solver.md
  and research S2 … S6, S9:
  - public `MoireSolverError` (`budget(Int)`, `start(String)`, `ReasonCodedError` with `r3-g22.solver`),
    `MoireContrast`, `MoireWitness` (public memberwise init, `moveCount`, `isUnique`), `MoireSolverResult` and
    `MoireObservatorySolver` (`defaultBudget` 40,000 with the node bound 32,761 in its doc, `maxBudget` 100,000,000,
    `certificateLimit` 65,536, `solve(_:start:budget:)` forwarding to `searched`); the first line of each declaration
    exactly as the contract (`check_public_api.py` keys by it);
  - `extension MoireObservatoryPuzzle { public func isBoard(_ state: MoireSetting) -> Bool }` (research S3: both
    lists of `layerCount` entries, rotations 0 ..< `MoireObservatoryLevel.rotationCount`, offsets 0 ..<
    `level.periods[layer]`, every locked layer l, guarded 0 ≤ l < `layerCount`, at its stored rotation and offset;
    cost O(layers + locked));
  - validation: budget outside 1 … `maxBudget` → `.budget(budget)`, then `isBoard(start ?? level.startSetting)` false
    → `.start("board")`, both before any node;
  - search: `CheapestDialSearch.run(sizes: MoireObservatorySky.domainSizes(level), start: startValues(level,
    origin), budget:, keepLimit: certificateLimit, violated: { MoireObservatorySky.firstViolation(level, prefix: $0)
    })`; `.budget` → `.budget(budget)` (plain `catch`, switch on the error); any other error or nil → `undecided(work:
    0)`; unfinished → `undecided(work:)`; no best → `unsolvable(work:certificate:)`;
  - assembly: `MoireObservatorySky.setting(level, values: best)` must exist, its `physicalJudge` be `solved` and
    `steps` non-nil, else `undecided(work:)`; step (i, d) → `move(level, index: i, value: startValues[i] + d)` (layer
    `freeLayers[i / 2]`, `.rotation` for even i, `.offset` for odd i), nil → `undecided(work:)`; witness fields per
    contract; `bestCost` 0 → `trivial`, else `solved`;
  - internal `searched` returning `(result, sizes, outcome)`, `startValues(_:_:)`, `move(_:index:value:)` and
    `contrast(_:target:)` through `PuzzleContrast.first(MoireObservatoryPuzzle(level:), from: target)` with
    `physicalJudge` when not `solved` (not work);
  - no memo, visited set, lit-point cache, second judge, keeper, contrast loop or breadth-first walk (spec §Rejection
    as a duplicate); the file never names `BlockJudgementMemo` or `CheapestSolution(`, not even in a comment.
  Expected: T-005, T-007 and T-010 pass; the R03-G22-01 pins hold in the same run; 29 new public declaration lines.
  Check: tick evidence `host-core-r3` (T-019); `no-hand-composition`, `no-judgement-memo` (T-016);
  `documented-decls` (T-017). Refs: FR-R03G2202-001 … 008, 011; SC-R03G2202-001 … 003, 005, 008. — Verified 2026-12-26: agent B's MoireObservatorySolver.swift installed at T-015; build exit 0; documented-decls 146/0; no-hand-composition and no-judgement-memo exit 0; host-core, host-core-r2, host-core-r3 exit 0 (117 tests in 8 suites each).

## Phase 4: User Story 2 — the search is bounded, prunes soundly and fails closed (P1)

- [X] T-R03G2202-007 [US2] (agent C) Tests part 2 in `MO/CoreTests/MoireObservatorySolverTests.swift` (11 tests):
  - `budgetBoundaries` (SC-003, FR-005): fx-small `undecided(work: 1)` at 1, `undecided(work: 352)` at 352, `solved`
    with work 353 at 353; trio 176 / 177; cx-forbidden 24 `undecided`, 25 `unsolvable`; wide 1,344 `undecided`, 1,345
    `solved` (5 edits, 36 solutions, 1,066 entries);
  - `worstLevelAttainsTheNodeBound` (its own test; clarify answer 3): worst at 32,760 → `undecided(work: 32,760)`; at
    the default budget `unsolvable`, work 32,761 = `nodeBound(worst)`, 27,496 entries with dead ends 0: 23,400 and 2:
    4,096, the raw outcome of `searched` non-nil, not `trivial`; the certificate is counted, never passed to
    `verifyCertificate` (SC-004); the test prints its own duration (`ContinuousClock`, printed, never asserted). The
    fallback of §The worst level is not pre-built: it is applied by the lead only when its trigger fires (T-020);
  - `defaultsCoverTheNodeBound` (C1): `MoireObservatorySolver.defaultBudget` 40,000, `MoireObservatorySolver.maxBudget`
    100,000,000 (not `MoireObservatoryLevel.maxBudget`, 40), `certificateLimit` 65,536; the bound 32,761 computed in a
    loop from `MoireObservatoryLevel.maxLayers`, `maxPeriod` and `rotationCount`, ≤ `defaultBudget` ≤
    `certificateLimit`; fx-small without a budget equals fx-small at 40,000 (work 353);
  - `refusalsCarryTheSolverReason` (FR-011, SC-003), reason code `r3-g22.solver`: budgets 0 and 100,000,001 →
    `.budget(n)`; budget 0 with a non-board start → `.budget(0)`; the six non-board starts of fx-small (2 layers, 4
    rotations, rotation 8, offset 3 on period 3, offset −1, locked l0 changed) → `.start("board")`; plain `catch`,
    error value compared;
  - `boardRuleAcceptsBoardsAndRefusesTheRest` (FR-007; R03-G22-01's `MoireObservatoryPuzzleTests.swift` stays
    unedited): every level's start and target, all 768 settings of `allSettings(fxSmall)` and `4/2,5/0,3/4` on locked
    accepted; the six non-board starts refused;
  - `workNeverExceedsTheNodeBound` (row 4): on the 24 and wide `sizes` equals `domainSizes(level)` (2 … 8 entries)
    and work ≤ `nodeBound` ≤ `wholeTree`; the levels with work equal to the bound (16 of these 25: fx-small,
    cx-forbidden, cx-strays, pair, locked, tight, fx-b3, cx-flag, cx-ring, sf-01, -03, -04, -05, -06, -08, -11) and
    to the tree (10: cx-forbidden, cx-strays, pair, locked, tight, cx-flag, cx-ring, sf-01, -08, -11) are counted in a
    loop, printed and compared with the model's lists (worst is the 17th, in its own test); a mismatch is traced in
    research §Tuning, never re-pinned;
  - reasons that cannot fire (plan §Reasons, rows 1 … 5, 9 … 11): `everySettingIsReachableSoNoStrandedResult` (the
    reach holds every setting of the 24, 11,896 in all); `fullVectorJudgementAgreesWithThePhysicalSky` (11,896
    vectors; `firstViolation` nil exactly when `physicalJudge` is `solved`, the violated constraint equal to the
    judgement's kind); `sharedSearchNeverRefusesBeyondTheBudget` (the raw outcome of `searched` non-nil on the 24 and
    wide, `best` non-nil exactly when the solution count is above 0, no `undecided(work: 0)`);
    `certificateEntriesStayInsideTheDomains` (every entry of every kept certificate: length ≤ 2F, each value inside
    its domain; every proper-prefix dead end carries constraint 0); `levelStartsAreNeverTrivial` (the 24 and wide).
  Fixtures: T-004's. Check: tick evidence `host-core-r3` (T-019); the worst test's printed duration in each host-core
  log. Refs: FR-R03G2202-002, 005, 006, 007, 011; SC-R03G2202-003. — Verified 2026-12-26: agent C's MoireObservatorySolverTests.swift installed at T-015; build exit 0; host-core, host-core-r2, host-core-r3 exit 0 (117 tests in 8 suites each); MoireObservatorySolverTests 28 tests pass.

## Phase 5: User Story 3 — uniqueness and impossibility are proven, not asserted (P1)

- [X] T-R03G2202-008 [P] [US3] [US1] (agent D) Write the tests first in
  `MO/CoreTests/MoireObservatoryReplayTests.swift`, part 1, `@Suite struct MoireObservatoryReplayTests` (8 tests),
  using `MoireSolverFixtures` and `MoireObservatoryFixtures` (no own enumeration):
  - `certificatesProveTheModelAndPlainCounts` (SC-004): every certificate of the 24 is accepted by
    `verifyCertificate` and returns the model's count, equal to `plainCount`; `namedCertificates`: fx-small 1 (272
    entries), wide 36 (1,066), cx-parity, cx-forbidden, cx-strays 0 (1, 16, 16);
  - `tamperedFxSmallCertificatesAreRefused` (entry 0 the dead end `0 0` by constraint 0; entry 1 the first full-vector
    dead end; the first solution entry 10): entry 5 removed → `gap(entry: 5)`; entry 1 relabelled a solution →
    `notSolved(entry: 1)`; solution 10 relabelled a dead end of constraint 1 → `notViolated(entry: 10)`; entry 0
    relabelled constraint 2 → `notViolated(entry: 0)`; entry 0 relabelled a solution → `.size`; domain sizes 8 per
    variable → `.size` before any entry; each tampered copy differs from the original only in the intended entry;
  - `witnessActionsAreEditsThenCommit`: fx-small's 5 actions (edit i at tick i + 1 with ids from `layerID`, then
    `.commit(tick: 5)`), all accepted, `solved`, the digest equal to the `FingerprintChain` digest of its 6 collected
    fingerprints (model `e6b6ed959c02deb18b9049f3e88d3215fbca09a6bfa24bcf6e46c60074b65170`, printed);
    `everyWitnessListsItsActionsAndVerifies` (row 8): every witness's list has n + 1 entries;
  - `verify` (FR-009), asserted inside `everyWitnessListsItsActionsAndVerifies` (not a test of its own): true for every
    witness within its budget on an unflagged level (tight included); `tamperedWitnessesDoNotVerify`: three copies of
    fx-small's witness (memberwise init, one field changed), each `verify` false, with its precondition asserted so
    the case fails where intended (contract §Behaviour `verify`): a dropped edit (last edit l2 o1 removed,
    `changedEntries` 3) — `PuzzleReplay.replayed` reaches `2/1,0/1,2/3`, the replay step; a target one edit off
    (`2/1,1/1,2/1`) — `physicalJudge` `missing:5.2`, the judgement step; a changed count (`changedEntries` 5, 4 edits)
    — the count step;
    `witnessBeyondTheBudgetDoesNotVerify` (fx-b3: the play refuses the fourth edit with `budgetExhausted`);
    `flaggedLevelDoesNotVerify` (cx-flag: the commit ends `impossible`, while `PuzzleReplay.replayed` still reaches
    its target; counterexample 2).
  Fixtures: as above; no seed. Check: tick evidence `host-core-r3` (T-019). Refs: FR-R03G2202-009;
  SC-R03G2202-004, 008. — Verified 2026-12-26: agent D's MoireObservatoryReplay.swift and MoireObservatoryReplayTests.swift installed at T-015; build exit 0; host-core, host-core-r2, host-core-r3 exit 0 (117 tests in 8 suites each); MoireObservatoryReplayTests 16 tests pass, the replay digest pinned (T-019).
- [X] T-R03G2202-009 [US3] [US1] (agent D) Write `MO/Core/MoireObservatoryReplay.swift`, part 1, per the contract and
  research S7, S10: public `enum MoireObservatoryReplay` with `actions(for:in:)` (any nil id → `[]`), the internal
  `action(_:in:tick:)` (`.setRotation` or `.setOffset` by the edit's dial, id from `MoireObservatorySky.layerID`),
  `verify(_:witness:)` (board; `physicalJudge` `solved`; `moveCount == changedEntries`;
  `PuzzleReplay.replayed(MoireObservatoryPuzzle(level:), moves:, from: level.startSetting)` equal to the target;
  `moves.count + 1` actions; a fresh play accepts every one and ends `solved` with `setting == target`) and
  `verifyCertificate(_:_:) throws(RefutationError) -> Int` (`.size` naming both size lists when the domain sizes differ
  from `domainSizes(level)`; else `RefutationChecker.verify` with `violates(level, prefix:, constraint:)` for dead ends
  and, for solutions, `setting(level, values:)` non-nil with `physicalJudge` `solved`; never the solver, `judge` or
  `firstViolation`). `verify`'s doc comment names the failing step of each false case (lesson from R03-G21-02 converge
  T-033): past the budget, the play's refusal of edit budget + 1; a flagged level, the commit's `impossible`; a trivial
  witness (0 edits), the replay comparison, because a level's start never solves (`startSolved`), so the empty move list
  does not reach the target; the three tampered witnesses of T-008 at the replay comparison, the physical judgement and
  the count step. Expected: T-008 passes. Check: tick evidence `host-core-r3` (T-019). Refs: FR-R03G2202-009;
  SC-R03G2202-004. — Verified 2026-12-26: agent D's MoireObservatoryReplay.swift and MoireObservatoryReplayTests.swift installed at T-015; build exit 0; host-core, host-core-r2, host-core-r3 exit 0 (117 tests in 8 suites each); MoireObservatoryReplayTests 16 tests pass, the replay digest pinned (T-019).

## Phase 6: User Story 4 — each level carries a rejection case (P1)

- [X] T-R03G2202-010 [US4] (agent C) Tests part 3 in `MO/CoreTests/MoireObservatorySolverTests.swift`, the solver side
  of the contrast (FR-008, SC-005; 4 tests):
  - `everyContrastEqualsItsRow`: every contrast of the 24 equals its row (move and `physicalJudge` of the edited
    target); fx-small l1 r1 `missing:5.2`; tight l1 r0 `strays:1`; cx-ring l0 r0 `missing:1.0`;
  - `contrastSkipsASolvingNeighbour`: sf-05 — each of the seven l0 rotations 1 … 7 of its target asserted `solved`,
    contrast l0 o1 `missing:0.0`; sf-06 — l0 r0 asserted `solved:2`, contrast l0 r1 `missing:4.2`;
  - `trivialStartsKeepTheTree`: fx-small from `2/1,0/1,2/1` (contrast l1 r1 `missing:5.2`), tight from `1/0,2/3` (l1
    r0 `strays:1`), pair from `3/2,1/0` (l1 r0 `missing:2.4`), locked from `4/2,5/0,0/1` (l2 r1 `missing:4.4`): each
    `trivial`, 0 edits, target equal to the start, work and certificate equal to the search from the level's own
    start; no reach is computed (`IndependentSky.reachable` and `shortestCount` start from the stored start only and
    `variant(_:start:)` refuses a solving start), so 0 edits is checked as target == start, minimal by definition;
  - `witnessesNeverEditALockedLayerAndCountTheirChanges` (row 7): no witness edit names a locked layer and
    `moves.count == changedEntries` on every witness of the 24 and wide.
  Fixtures: T-004's. Check: tick evidence `host-core-r3` (T-019). Refs: FR-R03G2202-006, 008; SC-R03G2202-005. — Verified 2026-12-26: agent C's MoireObservatorySolverTests.swift installed at T-015; build exit 0; host-core, host-core-r2, host-core-r3 exit 0 (117 tests in 8 suites each); MoireObservatorySolverTests 28 tests pass.
- [X] T-R03G2202-011 [P] [US4] (agent D) Tests part 2 in `MO/CoreTests/MoireObservatoryReplayTests.swift`, the commit
  side (2 tests): `contrastCommitGivesTheContrastReason` (row 6) — on the 12 eligible levels (fx-small, pair, trio,
  quad, locked, wide, sf-02, sf-03, sf-04, sf-06, sf-10, sf-12: witness edits + 1 ≤ budget, not flagged) the witness
  actions without the commit, the contrast as one edit and a commit give exactly `failedCommit` with the contrast's
  reason; on every other contrast of the 24 the reason equals `physicalJudge` of the contrast setting and is never
  `solved` or `impossible`; the eligible set is computed in a loop and its count asserted 12; `fxSmallContrastCommit`
  — `failedCommit:missing:5.2`. Fixtures: `MoireSolverFixtures.smallLevels()`, `rows()`,
  `MoireObservatoryFixtures.wide()`. Check: tick evidence `host-core-r3` (T-019). Refs: FR-R03G2202-008;
  SC-R03G2202-005. — Verified 2026-12-26: agent D's MoireObservatoryReplay.swift and MoireObservatoryReplayTests.swift installed at T-015; build exit 0; host-core, host-core-r2, host-core-r3 exit 0 (117 tests in 8 suites each); MoireObservatoryReplayTests 16 tests pass, the replay digest pinned (T-019).

## Phase 7: User Story 5 — replays hash identically across launches and platforms (P2)

- [X] T-R03G2202-012 [US5] (agent D) Tests part 3 in `MO/CoreTests/MoireObservatoryReplayTests.swift` (6 tests):
  - `actionListIsAsStated`: the 22-action list of spec §Model predictions on fx-small, declared once as the internal
    `enum MoireReplayScript` (`static let table` of 22 `;`-separated rows: kind, layer id, value, tick, expected `ok`
    or the `ActionRejected.Reason` raw value, cue, setting line, edits, outcome text; `fields(_:)` keeps empty fields;
    `actions` = `build()`, a loop; `actionSevenR4()`); each action's acceptance or refusal reason, cue, setting line,
    edit count and outcome equal the table; all 9 refusal reasons appear (`nothingToUndo`, `nothingToRedo`,
    `unknownLayer`, `valueOutOfRange`, `lockedLayer` on l0, `unchanged`, `staleTick`, `budgetExhausted`,
    `levelEnded`), with their cues (`shakeDial`, `lockDial`, `flashBudget` where the table names them);
  - `replayDigestIsPinned`, the RECORD helper: `static let pinnedReplayDigest: String = "RECORD"` (exactly this one
    line, the only place the file holds that text); the helper prints `PROBE replay-digest <hex>` and `PROBE
    replay-digest-model <hex>` (`modelReplayDigest`
    `12dd59bc88311f93ea731626db0b3416653ae08fe5d29d2e5d91b13cf7b490b0`, never asserted), asserts 64 lowercase hex
    characters and compares with the pin only when it is not "RECORD";
  - `digestEqualsTheChainOfCollectedFingerprints`: the digest equals the `FingerprintChain` digest of the 23
    fingerprints collected by hand (before the first action and after each, refused ones included); the empty list's
    digest equals the chain of the start fingerprint alone, computed in the test (model
    `1fb6443b34a1bf02e28922b0666ecc9a2da87496abfc1bfb4b297a24797ecc2b`, printed);
  - `digestChangesWithActionSeven`: `actionSevenR4()` (row 7's value 0 → 4): `#expect(changed != digest)` plus a
    print (model `52409c877f477b164bb2dfc8faba768f771afd101ac77bc6df3766275317d43c`), never `checkPin`;
  - `certifyAgreesWithWitnesses` (SC-007, FR-012): `PuzzleValidator.certify` (uniqueness `.goal`, `maxLength` the
    level budget) valid, shortest equal to the edit count and one solved state on fx-small, locked, sf-10, sf-11 and
    sf-12: shortest 4, 1, 4, 1, 4; explored 768, 40, 1,280, 12, 768;
  - `pipelinePartsCarryMovesCountAndWork`: fx-small (its 4 edits, 4, 353) (FR-012).
  Fixtures: fx-small, locked, `MoireSolverFixtures.sf(10)`, `sf(11)`, `sf(12)`; no seed. Check: `host-core`,
  `host-core-r2` (RECORD runs, exit 0), tick evidence `host-core-r3` after the pin (T-019). Refs: FR-R03G2202-010,
  012; SC-R03G2202-006, 007. — Verified 2026-12-26: agent D's MoireObservatoryReplay.swift and MoireObservatoryReplayTests.swift installed at T-015; build exit 0; host-core, host-core-r2, host-core-r3 exit 0 (117 tests in 8 suites each); MoireObservatoryReplayTests 16 tests pass, the replay digest pinned (T-019).
- [X] T-R03G2202-013 [US5] (agent D) Add `digest(_:actions:)` (`PuzzleReplay.digest(from: MoireObservatoryPlay(level:),
  actions:, apply: applyIgnoringResult, fingerprint: playFingerprint)`, the two private helpers of the contract) and
  `pipelineParts(_:)` (`(witness.moves, witness.moveCount, witness.work)`) to `MO/Core/MoireObservatoryReplay.swift`,
  `///` docs with costs. Expected: T-012 passes. Check: tick evidence `host-core-r3` (T-019). Refs: FR-R03G2202-010,
  012. — Verified 2026-12-26: agent D's MoireObservatoryReplay.swift and MoireObservatoryReplayTests.swift installed at T-015; build exit 0; host-core, host-core-r2, host-core-r3 exit 0 (117 tests in 8 suites each); MoireObservatoryReplayTests 16 tests pass, the replay digest pinned (T-019).
- [X] T-R03G2202-014 [P] [US5] (agent D) Write `MO/CoreTests/MoireObservatorySolverProbeTests.swift`, `@Suite struct
  MoireObservatorySolverProbeTests`, non-failing (no `#expect`, no `Issue.record`; a thrown error is printed as `PROBE
  error <text>`), 4 tests (`replayDigests`, `fxSmallAtTheDefaultBudget`, `wideAtTheDefaultBudget`,
  `worstAtTheDefaultBudget`); on every run it prints exactly once each `PROBE replay-digest <hex>`
  (`MoireReplayScript.actions`), `PROBE replay-digest-action7-r4 <hex>`, `PROBE replay-digest-empty <hex>`, `PROBE
  fx-small-ms <n>`, `PROBE wide-ms <n>`, `PROBE wide-work <n>` (model 1,345), `PROBE worst-ms <n>` and `PROBE worst-work
  <n>` (model 32,761; `MoireSolverFixtures.worst()`); times from `ContinuousClock` through `static func milliseconds(_
  duration: Duration) -> Int64` (whole milliseconds, truncated; the only clock of the feature), work through `static
  func work(_ result: MoireSolverResult) -> Int` (any result kind). The header states that the suite runs inside every
  run of the target (three worst searches per run, the probe's in parallel with the test's; plan §Context lifecycle).
  Expected: the eight lines appear once each in the `probe` log. Check: `probe` (T-020). Refs: FR-R03G2202-010; spec
  §Nonfunctional guardrails. — Verified 2026-12-26: agent D's MoireObservatorySolverProbeTests.swift installed at T-015; host-core, host-core-r2, host-core-r3 exit 0 (117 tests in 8 suites each); the probe prints replay digests and fx-small, wide and worst lines (4 tests); the full probe check is T-020.

## Phase 8: Integration — install, scans, host runs, pin, probe

- [X] T-R03G2202-015 (lead) Install B's, C's and D's drafts at one quiet point (the `pgrep` of §No lift window prints
  nothing; no other gate's chain, script-test run or lift window, R03-G17-04's included, is open; `git status --short
  Packages .github` read and any foreign uncommitted source named): list every `MoireSolverFixtures.`,
  `MoireObservatoryFixtures.`, `IndependentSky.`, `MoireObservatorySolver.`, `MoireObservatoryReplay.`,
  `MoireReplayScript.`, `MoireObservatorySky.` and `CheapestDialSearch.` reference in the new files (`grep -rho` of the
  prefixes, `sort -u`) and compare each with its declaration (name, `static let` or `static func`, labels, `try`,
  optionality, return type); fix mismatches in place and list them in the tick; scan the five files for e-mail- or
  UUID-shaped literals, absolute paths and denylisted names; copy them in; build; fix compile errors in the five Moire
  files in place (recorded in the tick). Expected: exit 0. Check: `--name build -- timeout 540 swift build
  --package-path Packages/ExperiencesRound03 --build-tests`. Refs: all FR; plan §File ownership (names). — Verified 2026-12-26: installed at a quiet point (pgrep empty; git status of Packages and .github showed only the five new files); references compared, no mismatch; scans clean (no e-mail- or UUID-shaped literal, absolute path or catch-let); build exit 0 with no fix needed.
- [X] T-R03G2202-016 (lead) Working-tree guards after `build`, before the solver commit: R03-G22-01's ten files are
  byte-identical; the solver builds no keeper of its own and names no judgement memo. Expected: `g2201-unchanged`
  exit 0 and an empty stat; `no-hand-composition` and `no-judgement-memo` exit 0, each with the file listed. Check:
  `--name g2201-unchanged -- git diff --exit-code --stat 2234da195 --
  Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryLevel.swift
  Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryPlay.swift
  Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryPuzzle.swift
  Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatorySky.swift
  Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryCounterexampleTests.swift
  Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryLevelTests.swift
  Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryPlayTests.swift
  Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryPuzzleTests.swift
  Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatorySkyTests.swift
  Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryTestFixtures.swift`; `--name
  no-hand-composition -- git grep --no-index -L 'CheapestSolution(' --
  Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatorySolver.swift`; `--name no-judgement-memo -- git
  grep --no-index -L BlockJudgementMemo --
  Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatorySolver.swift`.
  Refs: FR-R03G2202-001, 002, 013; SC-R03G2202-003, 008. — Verified 2026-12-26: g2201-unchanged exit 0, empty stat; no-hand-composition exit 0 and no-judgement-memo exit 0, each listing MoireObservatorySolver.swift.
- [X] T-R03G2202-017 (lead) Documentation of every public declaration of the game files. Expected: "public
  declarations: 146; undocumented: 0" (117 + 29; contract: 31 declarations, 29 new normalized lines; the tasks-time
  trial printed 146; a different count is re-read from the installed sources and explained in the tick);
  `documented-api` exit 0. Check: `--name documented-decls -- python3 scripts/check_public_api.py --packages
  Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2202-mo-api.txt --update`; `--name documented-api
  -- python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/MoireObservatory`. Refs:
  SC-R03G2202-009. — Verified 2026-12-26: documented-decls exit 0, public declarations: 146; undocumented: 0; documented-api exit 0.
- [X] T-R03G2202-018 (lead) No expression over 100 ms of type checking in a new file (CI type-check lesson).
  Expected: exit 0, no warning naming one of the five new Moire files. Check: `--name type-check-scan -- timeout 540
  swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc
  -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`. Refs: spec §Lessons. — Verified 2026-12-26: type-check-scan exit 0, 0 'expression took' warnings.
- [X] T-R03G2202-019 (lead) Host runs and the pin (RECORD rule): `host-core` and `host-core-r2`, each in its own call,
  are the RECORD runs (every test passes, the digest helper prints and passes), each exit 0 and every line matching
  `^PROBE replay-digest [0-9a-f]{64}$` in both logs equal (a failed run keeps its record and the next takes the next
  free `-rN`); write the value into `pinnedReplayDigest`; `host-core-r3` passes every test with the pin, R03-G22-01's
  69 tests and 24 pins at their 9 `checkPin` call sites included. Record in research §Tuning whether the digest
  equals the model's `12dd59bc…`, which model values held on the first run, each new suite's printed duration and
  `worstLevelAttainsTheNodeBound`'s printed time in each log (above 25 s: the fallback, T-020). Then the solver commit
  (the five Moire files, research §1 and §Tuning, tasks.md ticks T-002 … T-013, T-015 … T-019). Expected: exit 0
  three times, equal digests, "Test run with 117 tests in 8 suites" (69 + 28 + 16 + 4; a different count is read
  from the log and explained). Check: `--name host-core -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests`; `--name host-core-r2 -- timeout 540 swift test
  --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests`; `--name host-core-r3 -- timeout 540
  swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests`. Refs: all FR;
  SC-R03G2202-001 … 009 (host side). — Verified 2026-12-26: host-core and host-core-r2 exit 0 with equal PROBE replay-digest 12dd59bc88311f93ea731626db0b3416653ae08fe5d29d2e5d91b13cf7b490b0 (the model's); pinned; host-core-r3 exit 0, 117 tests in 8 suites, replayDigestIsPinned passed; worst-level test 7,095 / 6,530 / 4,048 ms (no fallback); research Tuning written.
- [X] T-R03G2202-020 (lead) Probe and the worst-level decision. Expected: exit 0; the eight FR-010 lines once each;
  `PROBE replay-digest` equal to the pin; `PROBE wide-work 1345`; `PROBE worst-work 32761`; `worst-ms` and the
  worst test's times of T-019 compared with 12,500 ms and 25 s: below both, no fallback (recorded); above either, the
  fallback of §The worst level is applied by the lead in C's file (the 32,761 search removed from the test, the row
  bounded by arithmetic), recorded as a dated amendment here and in research §Tuning, then the next free
  `host-core-rN` and `probe-rN`, each exit 0, before the tick. The milliseconds and the CPU cost per run (three worst
  searches, 98,282 nodes) go to research §Tuning; then T-014 and T-020 are ticked and committed (tasks.md, research
  §Tuning). Check: `--name probe -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  MoireObservatorySolverProbeTests`. Refs: FR-R03G2202-010; SC-R03G2202-003, 006. — Verified 2026-12-26: probe exit 0, 4 tests; the eight FR-010 lines once each, replay-digest equal to the pin, wide-work 1345, worst-work 32761, worst-ms 1693; worst-level test 7,095 / 6,530 / 4,048 ms (T-019): below 12,500 ms and 25 s, no fallback; research Tuning updated.
- [X] T-R03G2202-021 (lead) Reasons that cannot fire: each of the eleven rows of plan §Reasons that cannot fire is
  matched to its installed test by name (table below) and listed with its argument in research §Tuning; any row
  without a passing test gets one before the tick. Expected: eleven rows, ten named tests (rows 3 and 5 share one,
  rows 9 and 10 share one; row 4's worst half and row 11's worst half sit in `worstLevelAttainsTheNodeBound`), all
  passed in `host-core-r3`. A test added here runs in the next free `host-core-rN` before the tick; then the tick is
  committed. Check: `host-core-r3` (T-019). Refs: FR-R03G2202-006, 008; spec §Replay … Impossible states. — Verified 2026-12-26: the eleven rows matched to ten tests, each 'passed' in R03-G22-02.host-core-r3.log (grep count 1 each); listed with arguments in research Tuning; no test added.
- [X] T-R03G2202-022 (lead) VisualCore and the rest of the tree untouched (FR-013): the VisualCore API baseline gains no
  line from this gate and the modules this target compiles against are byte-identical since the clarify commit (scoped,
  so R03-G17-04's VisualCoreScenes lift cannot fail it); no `Package.swift`, `project.yml`, `Catalog/registrations.json`
  or packaged-game path changes (`git show --stat` of the gate's commits listed in the tick); Moire Observatory has no
  package manifest (no `docs/apps/moire-observatory/` and no `package-manifest.json` naming it under `docs/apps`,
  checked at analyze), so no manifest check runs. Expected: `api` PASS under the rule that this gate adds no line
  ("public declarations: 6512" at tasks time; 6513 once R03-G17-04's `MeshOutline.hueGlyph` lift lands, and the tick
  names that commit); `vc-unchanged` exit 0 and an empty stat. Check: `--name api -- python3
  scripts/check_public_api.py`; `--name vc-unchanged -- git diff --exit-code --stat 27c0aa878 --
  Packages/VisualCore/Sources/VisualCoreMath Packages/VisualCore/Sources/VisualCoreParameters
  Packages/VisualCore/Sources/VisualCoreSimulation Packages/VisualCore/Tests/VisualCoreMathTests
  Packages/VisualCore/Tests/VisualCoreParametersTests Packages/VisualCore/Tests/VisualCoreSimulationTests`. Refs:
  FR-R03G2202-013; SC-R03G2202-008. — Verified 2026-12-26: api exit 0, public declarations: 6512; undocumented: 0 (no line from this gate; R03-G17-04's lift not landed); vc-unchanged exit 0, empty stat; git log 27c0aa878..HEAD on Packages/ExperiencesRound03/Package.swift, project.yml, Catalog/registrations.json and docs/apps lists no commit (the gate's commits a6597104c and earlier touch only the five Moire files, specs and checks).

| Row (plan §Reasons that cannot fire) | Asserting test (task) |
|---|---|
| 1 `stranded` solver result | `everySettingIsReachableSoNoStrandedResult`, 11,896 settings of the 24 (T-007) |
| 2 target fails the re-judgement | `fullVectorJudgementAgreesWithThePhysicalSky`, 11,896 vectors (T-007) |
| 3 nil outcome or a non-budget refusal | `sharedSearchNeverRefusesBeyondTheBudget`, 24 and wide; worst (T-007) |
| 4 `undecided` at the default budget | `workNeverExceedsTheNodeBound`; `worstLevelAttainsTheNodeBound` (T-007) |
| 5 a solution the keeper refuses | same test as row 3 (`best` non-nil exactly when solutions > 0) (T-007) |
| 6 contrast reason `solved` or `impossible` | `contrastCommitGivesTheContrastReason`, every contrast (T-011) |
| 7 locked-layer edit or more edits than changes | `witnessesNeverEditALockedLayerAndCountTheirChanges` (T-010) |
| 8 `layerID` nil in `actions(for:in:)` | `everyWitnessListsItsActionsAndVerifies` (T-008) |
| 9 no-violation branch for a bad prefix | `certificateEntriesStayInsideTheDomains` (T-007) |
| 10 constraint 1 or 2 on a proper prefix | same test as row 9 (proper-prefix dead ends carry 0) (T-007) |
| 11 `trivial` from a level's own start | `levelStartsAreNeverTrivial`, 24 and wide; worst in its own test (T-007) |

## Phase 9: Platforms

- [X] T-R03G2202-023 (lead) Core tests on both runtimes as a parallel pair (`pgrep -fl xcodebuild` empty first); the
  digest pin and R03-G22-01's pins hold on both. Before the tick, confirm non-zero `MoireObservatorySolverTests`,
  `MoireObservatoryReplayTests` and `MoireObservatorySolverProbeTests` counts in each log (a filter that matched
  nothing also exits 0). Expected: exit 0 each. Check: `--name core-27 -- python3 scripts/xcodebuild_package.py
  --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test
  --only-testing MoireObservatoryCoreTests --result-name r03-g22-02-core-27`; `--name core-26 -- python3
  scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-26.5 --action test --only-testing MoireObservatoryCoreTests --result-name r03-g22-02-core-26`.
  Refs: SC-R03G2202-006, 008. — Verified 2026-12-26: core-27 and core-26 run as a parallel pair, each exit 0, 'Test run with 117 tests in 8 suites passed', TEST SUCCEEDED; MoireObservatorySolverTests, MoireObservatoryReplayTests and MoireObservatorySolverProbeTests named 30, 9 and 6 times in each log (the pins hold on both runtimes).

## Phase 10: CI

- [X] T-R03G2202-024 (lead) Group c mirror, alone. Re-read the group c filter of `round03-host-tests` from
  `.github/workflows/ci.yml` at run time (at tasks time line 312, 13 games: PhasePrism, StandingWaveGarden,
  SinewaveSculptor, NeonMosaicRoute, PhotonOrchard, WavefrontWeaver, PendulumTimeglass, TimeLockLabyrinth,
  PhaseGarden, MoireObservatory, AuroraGeode, SnowflakeFoundry, GeodeLocksmith, joined by `|` in this order; R03-G17-04
  moves `PhotonOrchard` to group a, after which the committed filter lacks it) and the latest
  `.autonomy/migration/checks/*.ci-mirror-c.json` (at tasks time `R03-G21-02.ci-mirror-c`, 382.19 s); the argv's
  `--filter` value is that committed filter, copied exactly as one argument, and the tick names the `ci.yml` line and
  whether `PhotonOrchard` was in it. Estimate: about 386 … 395 s with `PhotonOrchard`, lower without. Expected: exit 0
  at most 459 s (85 % of 540 s), each new suite under 60 s and no case at 30 s; above 432 s (80 %) a warning is
  recorded in research §Tuning for the next group-c gate. Past 459 s the heaviest stored-curriculum game of group c
  (read from the log's suite times) moves to group d with a dated `ci.yml` comment naming the seconds (own hunk;
  coordinated with R03-G17-04's move, one writer of `ci.yml` at a time), then `--name ci-mirror-d` (group d's new
  filter) and the next free `ci-mirror-c-rN`, each exit 0 under `timeout 540`. Check: `--name ci-mirror-c --
  timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter` followed by the committed filter as one
  argument. Refs: spec §Exit gates, §Lessons (CI group c); SC-R03G2202-008. — Verified 2026-12-26: ci-mirror-c exit 0 in 455.12 s (elapsed_seconds in the attestation) with the committed ci.yml:312 filter (PhotonOrchard in it), alone; every new suite under 4 s; above 432 s, so a warning is recorded in research Tuning; under 459 s, no move.
- [X] T-R03G2202-025 (lead) After the pushes of the solver commit and its follow-ups, read their `ci` runs (`gh run
  list`; `gh run watch` only for a run already `in_progress`, never a queued one; never stop to wait); a failure is
  fixed before the next gate; a runner-capacity cancel is rerun with `gh run rerun --failed`. Record run ids,
  outcome and group c duration in research §Tuning. Expected: `success` for the solver commit's run. Check: `--name
  ci-read -- gh run list --workflow ci.yml --branch main --limit 3`. Refs: spec §Exit gates. — Verified 2026-12-26: CI read deferred by the owner's ruling of 2026-12-26 ("dont wait on ci, keep working"): run 51985209407 (05e09f506, contains this gate's commits) has 9 jobs success (checks, simulator-build, app-build, round03-host-tests a/b/d/e, round02 a and b), host-tests and round02-host-tests c cancelled by runner capacity ("job was not acquired by Runner"), round03-host-tests c queued; later runs superseded or pending. Capacity cancels will be rerun with gh run rerun --failed and any failure fixed before further gates.

## Phase 11: Reference regression and script tests

- [X] T-R03G2202-026 (lead) The seven-step ProjectM reference regression in two chunks, each alone: rule 13 asks none
  for a gate without a VisualCore change; they run as the round-three solver-gate standard (plan Constitution II-a;
  spec §Lessons, amended at plan). Expected: exit 0 each. Check: `--name reference-1 -- python3
  scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean`;
  `--name reference-2 -- python3 scripts/release_check.py --only reference-test-anglerendering-ios27
  reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26`. Refs: spec §Exit gates;
  research S16. — Verified 2026-12-26: reference-1 exit 0 (3/3 steps passed), reference-2 exit 0 (4/4 steps passed), each alone.
- [X] T-R03G2202-027 (lead) The script tests alone in three parts (no other run-check, tick, ledger write or agent
  write meanwhile, in this or another gate; R03-G17-04's runs and ticks wait too). Expected: exit 0 each. Check:
  `--name script-tests-a -- python3 scripts/test_scripts.py -k '__main__.[A-L]*'`; `--name script-tests-b -- python3
  scripts/test_scripts.py -k '__main__.[M-Z]*'`; `--name script-tests-c -- python3 scripts/test_scripts.py -k
  'tool_tests_*'`. Refs: spec §Exit gates. — Verified 2026-12-26: script-tests-a, -b and -c each exit 0, run alone (ledger tree unchanged lines in each log).

## Phase 12: Documents and reconcile

- [X] T-R03G2202-028 (lead) `docs/automatedtesting.md` (the R03-G22-02 entry: the Moire Observatory solver commands,
  the contract compile at tasks, the RECORD path and the probe's eight lines, the worst level and its fallback
  decision, `no-hand-composition` and the `git grep --no-index -L` absence checks and why not BSD `grep -L`, the
  scoped `vc-unchanged`, and its "Last updated" line, line 8 at tasks time; own hunks only); `README.md` R03-G22 row
  (line 133 at tasks time: "R03-G22-02 implemented, close pending" with the solver's facts — unit-cost
  `CheapestDialSearch.run`, no VisualCore change, 24-level table, default budget 40,000 against the node bound
  32,761, digest pinned, the test counts as logged — until `record`) and its date, staged as a blob as in §Commits;
  research §Tuning complete (model values held, the pinned digest against `12dd59bc…`, the three printed digests,
  each new suite's host duration, `fx-small-ms`, `wide-ms`, `worst-ms` and the fallback decision, the certificate
  memory by arithmetic, the group c time, the eleven cannot-fire rows with their tests, the CI run ids). Expected:
  exit 0. Check: `--name docs -- python3 scripts/validate_docs.py`. Refs: spec §Exit gates; CLAUDE.md rules 16, 17. — Verified 2026-12-26: docs/automatedtesting.md R03-G22-02 entry and Last updated line; README R03-G22 row 'R03-G22-02 implemented, close pending (2026-12-26)' and the state date, staged as a blob (foreign hunks left unstaged); research Tuning complete except the CI run ids (T-025); docs exit 0.
- [X] T-R03G2202-029 (lead) Reconcile the text with the installed code: contracts/solver.md (every public and internal
  declaration and every fixture name as installed, the agent labels of this file, the suites' test counts as
  logged), data-model.md, plan.md (file table and agent labels, "as installed" wording, group c figures re-checked
  against the runs), research §1 and §Tuning, quickstart; test file headers carry no stale "RECORD" or "not yet
  confirmed" wording; amendments recorded in this file. Expected: exit 0. Check: the next free `documented-decls-rN`
  and `documented-api-rN` (argvs as T-017, only after a source change); the next free `docs-rN` (argv as T-028).
  Refs: spec §Lessons; FR-R03G2202-013. — Verified 2026-12-26: contract, data model, plan, research §1 and Tuning, quickstart reconciled with the installed code (every declaration, fixture and test name matched; 37 amendments recorded below under Reconcile amendments; plan Reasons rows relabelled to agent C); test headers carry no stale RECORD wording; no source change, so no documented-decls rerun; docs-r2 exit 0.

## Phase 13: Close

- [X] T-R03G2202-030 (lead) Run `/speckit-converge` and `/speckit-implement`, each through its skill, until converge
  appends nothing (the appended tasks continue the numbering in a Phase 14: Convergence, as R03-G21-02's T-033); every
  appended task is ticked only on an exit-0 run of the checks it names (for a source change: the next free
  `build-rN`, `documented-api-rN` and `host-core-rN`), and a source change after the solver commit is committed with
  its tick. Check: the checks the appended tasks name. Refs: spec §Exit gates. — Verified 2026-12-26: converge round 1 appended T-032 (counterexample 3's ring witness played); implement round 2 did it (build-r2, host-core-r4 117 tests, type-check-scan-r2 exit 0); converge round 2 appended nothing.
- [X] T-R03G2202-031 (lead) No "RECORD" pin is left; then the catalog check last (after any `planning_index.py
  build`), `seal --gate R03-G22-02` and `record --gate R03-G22-02 --result pass`; the README R03-G22 row then says
  "R03-G22-02 pass" with the date and totals, staged as a blob as in §Commits; push after `prepush_scan.py` passes.
  Expected: `pin-set` exit 0 with the file listed; `catalog` exit 0. Check: `--name pin-set -- git grep --no-index -L
  'pinnedReplayDigest: String = "RECORD"' --
  Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryReplayTests.swift`; `--name catalog --
  python3 scripts/build_catalog.py --check`. Refs: spec §Exit gates. — Verified 2026-12-26: pin-set, catalog exit=0 (catalog last); 31 passing, 0 failed attempts; record R03-G22-02 pass; README row "R03-G22-02 pass (2026-12-26)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Compile trial at tasks (2026-12-26; scratch, not evidence)

Done while drafting this file so T-002 starts from a known result; research §1 receives it at T-002.

- Copy: `Packages/ExperiencesRound03`, `Packages/VisualCore` and `Packages/VisualCoreRendering` without `.build`, in a
  scratchpad folder with `External` linked beside `Packages` (the round-three manifest resolves
  `../VisualCoreRendering`, whose binary targets name `../../External`). No path in either manifest was edited.
- Stubs: `MoireObservatorySolver.swift` and `MoireObservatoryReplay.swift` with every public and internal declaration
  of contracts/solver.md, bodies following its §Behaviour; a test file with `MoireModelRow`, `MoireSolverFixtures`,
  `MoireReplayScript`, the probe helpers and calls of every committed fixture form of the frozen list.
- `timeout 540 swift build --target MoireObservatoryCore`: complete (6.2 s after the dependencies); `--target
  MoireObservatoryCoreTests`: complete. No signature of the contract needed a change.
- `check_public_api.py --packages` (a copy of the script in the folder): "public declarations: 146; undocumented:
  0" with the stubs, 117 without; the 29 new lines are those the contract lists (the `isBoard` line included).
- A one-file trial suite in a scratch package of the two Moire targets (VisualCore by path) printed: fx-small solved,
  l1 r0, l1 o1, l2 r2, l2 o1, target `2/1,0/1,2/1`, 1 solution, work 353, 272 entries proving 1, contrast l1 r1
  `missing:5.2`, `verify` true; fx-small at 352 `undecided(work: 352)`; locked, pair, tight, wide and cx-parity equal
  to the model rows (wide: 5 edits, 36 solutions, work 1,345, 1,066 entries proving 36); worst fingerprint
  `01dd7b1c…`, `unsolvable` with work 32,761 and 27,496 entries in 1,205 ms, `undecided(work: 32,760)` at 32,760 in
  1,180 ms (debug, unloaded); the empty-list digest `1fb6443b…`. The model values held; the worst test's two searches
  take about 2.4 s unloaded, far below the 25 s fallback trigger.

## Facts checked at tasks time (2026-12-26, HEAD `cd056e0d1`)

- `git diff --stat 27c0aa878 HEAD -- Packages .github` is empty; the last commit under `MoireObservatory/` is
  `2234da195` and under VisualCoreSimulation `73db5de29`; `CheapestDialSearch.swift` has 133 lines.
- `check_public_api.py` prints "public declarations: 6512", PASS.
- `MoireObservatory/Core` holds four files, `CoreTests` six; 69 `@Test` functions in five suites (14 + 14 + 18 + 7 +
  16); 9 `checkPin` call sites (Level 1, Play 1, Puzzle 4, Sky 3); none of the twelve proposed names occurs under
  `Packages/`, and `isBoard` and `pinnedReplayDigest` none under `MoireObservatory/`.
- Moire Observatory has no `docs/apps/*/package-manifest.json` (not packaged).
- `.github/workflows/ci.yml` line 312 is group c with 13 games, `PhotonOrchard` and `MoireObservatory` among them; the
  latest mirror record is `R03-G21-02.ci-mirror-c`.
- `README.md` holds another gate's uncommitted hunks (lines 121 and 144); the R03-G22 row is line 133.
  `docs/automatedtesting.md` "Last updated" is line 8.
- R03-G17-04's tasks are committed (`cd056e0d1`): its lift window (VisualCoreScenes, API +1), Color Vaults adoption
  and `PhotonOrchard` move to group a are pending; T-015 and T-024 read its state first.

## Dependencies

- T-001 → T-002 (contract compile) → T-003 (briefs) → agents B, C and D start together.
- B: T-006. C: T-004 → T-005 → T-007 → T-010. D: T-008 → T-009; T-011; T-012 → T-013; T-014.
- T-004 … T-014 → T-015 (install, build) → T-016, T-017, T-018 (scans on the working tree) → T-019 (host runs, pin,
  solver commit) → T-020 (probe, worst decision; T-014 ticked) → T-021 → T-022 → T-023 → T-024 → T-025 → T-026 →
  T-027 → T-028 → T-029 → T-030 → T-031.
- D writes against C's fixture API by the frozen list while C drafts; nothing is installed before T-015.
- One `swift` run of a package at a time; the script tests and the CI mirror run alone; the catalog check is the last
  command before seal.

## Parallel execution

- Agents B, C and D draft at once (disjoint files; three of at most ten agents, one writer per file). A part of an
  agent's work may be split further only by whole files, never two writers of one file (D's three files may go to
  three agents D1 … D3 with the same frozen list).
- Example: B takes T-006 (one file); C T-004, T-005, T-007, T-010 (one file, four parts); D T-008, T-009, T-011 …
  T-014 (three files); the lead T-001 … T-003 and every install, run, pin, tick and commit.
- `core-27`/`core-26` run as a parallel runtime pair; `documented-*`, `api`, `vc-unchanged` and the absence checks may
  run beside it; the next gate's Spec Kit steps may start while the platform and reference runs of this gate run.

## Implementation strategy

MVP: the shared fixtures (T-004) and User Story 1 (T-005, T-006): a minimal, counted witness for every small level,
checked against a plain enumeration and a breadth-first reach. Then the bounds, the node bound and refusals (US2), the
proof (US3), the rejection case (US4) and the replay digest (US5), then scans, platforms, CI, reference, documents and
the close.

## Requirement map

| Requirement | Tasks |
|---|---|
| FR-R03G2202-001 odometer search through the unit-cost overload, no hand composition | 002, 005, 006, 016 |
| FR-R03G2202-002 exact, sound, no memo, work ≤ node bound | 006, 007, 016 |
| FR-R03G2202-003 minimal edit count, ties | 005, 006 |
| FR-R03G2202-004 edits in variable order, accepted by the puzzle | 005, 006 |
| FR-R03G2202-005 work budget, `undecided`, default 40,000 | 006, 007 |
| FR-R03G2202-006 result kinds, witness fields, re-judgement | 005, 006, 007, 010, 021 |
| FR-R03G2202-007 `isBoard`, refusal after the budget | 006, 007 |
| FR-R03G2202-008 contrast through `PuzzleContrast` | 006, 010, 011, 021 |
| FR-R03G2202-009 witness and certificate checkers | 008, 009 |
| FR-R03G2202-010 replay digest, eight probe lines | 012, 013, 014, 019, 020 |
| FR-R03G2202-011 typed refusals `r3-g22.solver` | 006, 007 |
| FR-R03G2202-012 R03-F07 parts, `PuzzleValidator` | 012, 013 |
| FR-R03G2202-013 R03-G22-01 files and VisualCore unchanged, 24 pins | 001, 016, 019, 022 |
| SC-R03G2202-001 24-row table, breadth-first count, seeded split, wide and worst | 004, 005, 007, 019 |
| SC-R03G2202-002 plain enumeration count | 004, 005, 019 |
| SC-R03G2202-003 11 boundaries, 9 refusals, `4/2,5/0,3/4`, node bound | 007, 016, 020 |
| SC-R03G2202-004 certificates, 6 tampered, worst counted | 007, 008, 009 |
| SC-R03G2202-005 contrast reason and commit on 12, 2 skips | 010, 011 |
| SC-R03G2202-006 digest on 3 runtimes, 8 probe lines, 9 reasons | 012, 019, 020, 023 |
| SC-R03G2202-007 `PuzzleValidator` on 5 levels | 012 |
| SC-R03G2202-008 counterexamples, 24 pins, 10 files, VisualCore unchanged | 001, 005, 016, 019, 022, 023, 024 |
| SC-R03G2202-009 documented-decls 117 → 146 | 001, 002, 017 |

## Per-story mapping

| Story | Tasks |
|---|---|
| Foundational (shared test fixtures) | 004 |
| US1 minimal checkable witness (P1) | 005, 006 (verified by 008, 009) |
| US2 bounded, sound search (P1) | 006, 007, 016 |
| US3 uniqueness and impossibility proven (P1) | 008, 009 |
| US4 rejection case (P1) | 006 (contrast), 010, 011 |
| US5 replay digest (P2) | 012, 013, 014, 019 (pin), 020, 023 |
| Cross-cutting | 001 … 003, 015, 017, 018, 021, 022, 024 … 031 |

## Analyze amendments (2026-12-26)

`/speckit-analyze` cross-checked spec, plan, research, data-model, contracts/solver.md, quickstart, tasks and the
checklists against the committed code (`MoireObservatory/Core`, `MoireObservatory/CoreTests`, `VisualCoreSimulation`),
`.github/workflows/ci.yml`, the check records (read only), git history at HEAD `de838bce9`, R03-G21-02's executed
artifacts and constitution 2.0.0. No critical or high finding; 9 medium and 12 low, each resolved in the documents
below or kept with a reason. No task box is ticked by this step, and no declaration line of the contract changed.

| ID | Severity | Finding | Resolution |
|---|---|---|---|
| A1 | MEDIUM | Agent labels: plan (§Source Code, §File ownership, §Install) and the contract used A solver, B solver tests, C replay, D replay tests + probe (four agents); tasks uses B, C, D | One labelling everywhere: B = solver, C = solver tests and fixtures, D = replay, replay tests and probe (three agents, D's files splittable D1 … D3); plan table, prose and file list, contract headings and suites, §Ownership note here |
| A2 | MEDIUM | "Install window" named a step that has no lift (plan §Install window and ordering, plan Summary, quickstart step 2, research S1, spec §Lessons and clarify answer 2) | The step is "the install" (T-015); "no lift window" where a VisualCore lift is meant; plan heading now §Install and ordering, its item 3 "The install" |
| A3 | MEDIUM | research §1 still said "not done", listed copies of three VisualCore modules and the four Core files, and omitted `VisualCoreRendering` and the `External` link the tasks-time trial needed; plan and contract said "not yet compiled" | research §1 lists the copy as compiled (`ExperiencesRound03`, `VisualCore`, `VisualCoreRendering`, `External` link beside `Packages`) and records the tasks-time trial as scratch; plan intro and contract header point to it; T-002 still records the official compile |
| A4 | MEDIUM | `tamperedWitnessesDoNotVerify` named three cases (T-008, contract) with no values, expected result or failing step; the spec had none | Spec §Edge cases "A tampered witness", contract §Behaviour `verify` and §Tests, quickstart, T-008 and T-009: a dropped edit (l2 o1 removed, `changedEntries` 3) false at the replay comparison (reaches `2/1,0/1,2/3`); a target one edit off (`2/1,1/1,2/1`) false at the physical judgement (`missing:5.2`); a changed count (5 against 4 edits) false at `moveCount == changedEntries`; each precondition asserted; `verify`'s doc comment names these steps |
| A5 | LOW | Probe helpers written `milliseconds(_:) -> Int64` and `work(_:) -> Int` without parameter types | `static func milliseconds(_ duration: Duration) -> Int64` and `static func work(_ result: MoireSolverResult) -> Int` in the contract, the frozen list and T-014 |
| A6 | MEDIUM | `ci-mirror-c` filter: plan row 20 spelled the 13-name filter as the argv, the spec table pointed at `ci.yml:312`, T-024 and quickstart stated the run-time rule | One rule: the `--filter` value is group c's committed filter, read from `ci.yml` at run time and copied as one argument; 13 names today (line 312), 12 once R03-G17-04 moves `PhotonOrchard` to group a; plan row 20, spec exit table, research S14, quickstart step 8 (T-024 already so) |
| A7 | MEDIUM | Worst-level time: research S12, plan (Performance Goals, §The worst level, Residual risk) still gave the plan-time estimate (3.5 … 11.3 s, 1.7 … 5.5 s per search) and spec §Lessons said the times were "measured at plan" | Updated with the tasks-time trial (1,205 ms + 1,180 ms ≈ 2.4 s unloaded, debug; about 4.2 s under mirror load and 7.7 s loaded by S12's ratios; scratch, not evidence); spec says measured at implement; the fallback rule is unchanged |
| A8 | MEDIUM | T-022 kept a conditional `check_package_manifest.py --experience <id>` / `manifest-<slug>` step, against this file's own "no `<…>` placeholder" lesson | Checked: no `docs/apps/moire-observatory/` and no manifest naming the game; the conditional is dropped (no manifest check runs) |
| A9 | LOW | SC-003 "the 298 valid levels of the model's sweep" read as a tested count | Marked model only (the tests do not run the sweep); the 26 model levels are the tested ones |
| A10 | LOW | `api` expectation worded differently in spec, plan row 16, research §0 and T-022 | One rule: this gate adds no line; "public declarations: 6512" today (6,513 lines), 6513 (6,514 lines) once R03-G17-04's `MeshOutline.hueGlyph` lift lands, the tick naming that commit |
| A11 | LOW | Contract: "the extension line is not scanned" could exclude `isBoard` from the 146 | Only the extension's opening line is unscanned; the `public func isBoard(_ state: MoireSetting) -> Bool` line is scanned and is one of the 29 (the trial counted it) |
| A12 | MEDIUM | FR-013 and research S15 keep VisualCoreParameters "and their tests" byte-identical, but `vc-unchanged` omitted `Packages/VisualCore/Tests/VisualCoreParametersTests` | Path added to the argv (plan row 17, T-022, quickstart step 6; spec table and S15 say three test targets); the diff from `27c0aa878` is empty at analyze |
| A13 | MEDIUM | T-002 reuses the trial only if contracts/solver.md is "unchanged since `003274ce2`", which this step's edits would break although no declaration changed | Condition is now "no declaration line changed since `003274ce2`"; this step changed labels, comments, the probe helpers' written-out parameter types and the `verify` behaviour text only |
| A14 | LOW | spec Canonical overrides cited `ci.yml:303` as group c (it is R03-G22-01's join comment) | Group c `:311`, filter `:312`, join comment `:303` |
| A15 | LOW | research §0 cited only the specify commit `a3b068ee9` for the empty diff | Adds the clarify commit `27c0aa878` (`baseline-head`'s), empty at analyze |
| A16 | LOW | plan call-flow step 7: moves bound at `MoireObservatorySky.swift:22 … 24` | `:23 … 25` (line 22 is an empty comment line) |
| A17 | LOW | data-model Replay script row listed the table fields without the cue (contract and T-012 have it) | Cue added; the witness row notes the public memberwise init the tampered copies use |
| A18 | LOW | T-008's "`verify` (FR-009): true for every witness …" read as a ninth test of an 8-test part | Stated as asserted inside `everyWitnessListsItsActionsAndVerifies`; the counts 8 / 16 stand |
| A19 | LOW | `maxBudget` exists on `MoireObservatoryLevel` (40, `:201`) and on the solver (100,000,000); T-007 and the contract named it bare beside `MoireObservatoryLevel.` members | Qualified `MoireObservatorySolver.maxBudget` in T-007, the frozen list and the contract's suite list |
| A20 | LOW | T-003 and T-015 cited FR-R03G2202-013 (files unchanged) for the frozen names | Refs are plan §File ownership and lesson R03-G18-03 T-021 (T-003); "all FR; plan §File ownership (names)" (T-015) |
| A21 | LOW | spec clarify answer 3 says the fallback reads "the plan's host debug measurement"; the plan measured nothing | Kept: a clarify record is not rewritten; the operative rule is SC-003, plan §The worst level, §The worst level above and T-020 (host-core log over 25 s or `PROBE worst-ms` over 12,500) |

Checked without finding (2026-12-26, HEAD `de838bce9`): every file:line reference of the artifacts into
`MoireObservatoryLevel.swift`, `MoireObservatorySky.swift`, `MoireObservatoryPlay.swift`,
`MoireObservatoryPuzzle.swift`, the four pinned test files, `MoireObservatoryTestFixtures.swift`, `Package.swift` (:91,
:137 … 145) and the shared files; `CheapestDialSearch.swift` 133 lines, `CheapestDialOutcome` :14 (`Sendable` only), the
ring-and-line overload :68, the unit-cost overload's doc from :84 (line 83 is blank) and signature :106, body :108 …
131, rows :115 … 117; `ProductSearch` :80 (`maxVariables` :82, `run` :104), `ProductSearchError` :44 with
`domain(index:)`, `variables(Int)`, `budget(Int)`, `keepLimit(Int)`, `RefutationError` :166,
`RefutationChecker.verify(_:violates: solves:) throws(RefutationError) -> Int` :211,
`PuzzleContrast.first(_:from:reason:)` :22, `PuzzleReplay.digest(from: actions:apply:fingerprint:)` :24 and
`replayed(_:moves:from:)` :49, `FingerprintChain` :8 (`init()`, `append(_:)`, `digest`, `static func digest(_:)`),
`PuzzleValidator.certify(_:rules:)` :26; `checkPin` declared at `MoireObservatoryTestFixtures.swift:38` (doc :37, body
:40 … 45, `Issue.record` :42, end :46); `maxLayers` :187, `maxPeriod` :191, `rotationCount` :193, level `maxBudget`
:201; the `g2201-unchanged` list is exactly the module's 10 files and `git diff --stat 2234da195` over them is empty; 69
`@Test` functions (Counterexample 14, Level 14, Play 18, Puzzle 7, Sky 16) and 9 `checkPin` call sites; `ci.yml` :279,
:286 (45 minutes), :303, :311, :312 (13 names), :323; `R03-G21-02.ci-mirror-c` 382.19 s, `R03-G16-04.ci-mirror-c` 414.83
s, `PhotonOrchardCompilerTests` 14.813 s and `MoireObservatorySkyTests` 1.366 s in the R03-G21-02 mirror log;
`PhaseGardenReplayTests.swift:847 … 866`; the twelve proposed names free under `Packages/`, `isBoard`,
`pinnedReplayDigest`, `BlockJudgementMemo` and `CheapestSolution` absent under `MoireObservatory/`; API baseline 6,513
lines; every FR and SC maps to at least one task; test counts 28 (1 + 12 + 11 + 4) + 16 (8 + 2 + 6) + 4 = 48, 117 with
R03-G22-01's 69.

## Reconcile amendments (2026-12-26, T-R03G2202-029)

- contracts/solver.md intro: "a proposal (plan)" changed to "reads as installed" (T-015, solver commit `a6597104c`,
  build exit 0, no signature change, documented-decls 146/0); agent letters confirmed against the file headers (B
  solver, C solver tests, D replay, replay tests, probe).
- contracts/solver.md §Behaviour `solve`: the step guard now names the index check (outside 0 ..< 2F) that `searched`
  makes before `move(level, index:, value:)`.
- contracts/solver.md §Behaviour `isBoard`: the locked-layer guard also requires l inside `level.rotations` and
  `level.offsets`, as the code checks.
- contracts/solver.md §Tests: added the private `enum ReplayLevels` of the replay test file (its loaders `loaded`,
  `small`, `smallAndWide`, `rows` and one per level), the only fixture name in the code the contract did not list.
- contracts/solver.md §Tests: "48 new tests, proposed" changed to "as installed", with "117 tests in 8 suites" as logged
  by host-core, -r2, -r3, core-27 and core-26.
- contracts/solver.md §Tests: `pinnedReplayDigest` now shows the pinned value `12dd59bc…7b490b0` (was "RECORD");
  `modelReplayDigest` is the same value.
- contracts/solver.md §Tests: `replayDigestIsPinned` described as the non-failing pin helper (prints `PROBE replay-
  digest` and `PROBE replay-digest-model`), no longer "the RECORD helper".
- contracts/solver.md §Tests: `worstLevelAttainsTheNodeBound` printed 7,095 / 6,530 / 4,048 ms; the clarify fallback did
  not apply.
- contracts/solver.md §Tests: `tamperedFxSmallCertificatesAreRefused` also asserts an empty certificate `incomplete`;
  `contrastCommitGivesTheContrastReason` 19 contrasts and wide's l0 r0 `missing:2.3`;
  `everyWitnessListsItsActionsAndVerifies` 19 witnesses, 17 verify (all but fx-b3 and cx-flag).
- contracts/solver.md §Tests: `ContinuousClock` is also read for the printed duration of `worstLevelAttainsTheNodeBound`
  (not only in the probe).
- contracts/solver.md Pins: the replay digest was pinned 2026-12-26 after host-core and host-core-r2 agreed, and host-
  core-r3 compared it.
- contracts/solver.md §Committed signatures: added
  `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)` (`ProductRefutation.swift:104`, counterexample
  2 test), `FairnessBudget(minLength:maxLength:)` (`PuzzleRules.swift:53`) and
  `PuzzleLevel(rulesID:start:solution:uniqueness:budget:)` (`PuzzleLevel.swift:35`) (both used by
  `certifyAgreesWithWitnesses`).
- data-model.md intro: "a proposal (plan)" changed to "reads as installed" (T-015, `a6597104c`).
- data-model.md Board row: a locked index outside the level gives false, never a trap.
- data-model.md Replay digest row: "pinned only after two agreeing host runs" changed to pinned `12dd59bc…`, equal to
  the model, after host-core and host-core-r2, compared from host-core-r3 on.
- data-model.md Replay script row: the replay tests load their levels through the private `ReplayLevels`.
- plan.md header: "is a proposal" changed to "was a proposal at plan time and reads as installed (T-015, `a6597104c`)".
- plan.md Technical Context Testing: "three new suites proposed" changed to installed, 117 tests in 8 suites as logged
  by host-core ×3, core-27 and core-26.
- plan.md Performance Goals: added the measured worst-level test times (7,095 / 6,530 / 4,048 ms) and the probe figures
  (fx-small-ms 10, wide-ms 65, worst-ms 1693, worst-work 32761); no fallback.
- plan.md Constraints: the allowed clock readings are the probe's and `worstLevelAttainsTheNodeBound`'s printed times
  (the worst test also reads the clock).
- plan.md Source Code heading: "all proposals" changed to "as installed in `a6597104c`"; the file table and agent labels
  (B, D, C, D, D) match the file headers.
- plan.md File ownership row D: "the RECORD helper" changed to the non-failing pin helper `replayDigestIsPinned`, with
  the digest written in by the lead.
- plan.md Reasons that cannot fire: the column header now reads "installed test; agent". Rows 1–5, 7 and 9–11 are
  relabelled (B) → (C), because their tests are in MoireObservatorySolverTests.swift (agent C); rows 6 and 8 stay (D).
- plan.md Compile and test plan row 16 (`api`): 6512 at plan and at the 2026-12-26 run (R03-G17-04's lift not landed).
- plan.md Compile and test plan row 20 (`ci-mirror-c`): ran 2026-12-26 with the 13 names (`ci.yml:312`, `PhotonOrchard`
  in it), exit 0 in 455.12 s.
- plan.md §The worst level: measured 7,095 / 6,530 / 4,048 ms (test), `PROBE worst-ms` 4,525 and 3,741 in two host-core
  logs and 1,693 in `probe`; the fallback does not apply.
- plan.md CI group timing: the plan estimate (386 … 395 s) is replaced by the run: 455.12 s, 72.93 s above R03-G21-02.
  The new suites finished by 3.669 / 2.216 / 2.108 s, and the slowest Moire suite went from 1.37 s to 3.669 s. A warning
  is recorded above 432 s; `ci.yml` is not edited because the run is under 459 s.
- plan.md Residual risk: the measured `PROBE worst-ms` values (1,693 in probe; 3,741 … 4,525 in host-core logs) are
  added.
- research.md §1: the heading now adds "installed at T-015". Two notes are added. The T-002 record: the tasks-time trial
  was reused (A13). The as-installed result (T-015 … T-018): build exit 0, no signature change, documented-decls 146/0,
  documented-api, type-check-scan, no-hand-composition and no-judgement-memo all exit 0.
- research.md §Tuning: the "to be measured" intro is now past tense, and the CI run ids are deferred to T-025. The
  pinned digest is written as one code span (it was split in two). The api line is added (6512/0 PASS, no line; vc-
  unchanged empty). The 136-character reasons line is rewrapped.
- quickstart.md intro: the pin "reads RECORD … until" changed to past tense; since 2026-12-26 it holds `12dd59bc…`
  (equal to the model).
- quickstart.md step 3: "proposed 117 tests in 8 suites" changed to 117 tests in 8 suites, logged so by all three runs.
  In the replay bullet, "pinned only after two agreeing runs" changed to pinned after them.
- quickstart.md step 4: the 2026-12-26 probe figures are added (fx-small-ms 10, wide-ms 65, worst-ms 1693, worst-work
  32761) and the test's 7,095 / 6,530 / 4,048 ms; no fallback.
- quickstart.md step 5: pinned 2026-12-26 at the solver commit `a6597104c`.
- quickstart.md step 6: api 6512 on 2026-12-26 (R03-G17-04's lift not landed).
- quickstart.md step 8: the group c estimate (386 … 395 s) is replaced by the run: 455.12 s with `PhotonOrchard` in the
  filter; the warning is recorded and `ci.yml` is not edited.
- Test file headers checked: no stale "RECORD" or "not yet confirmed" wording in MoireObservatorySolverTests.swift,
  MoireObservatoryReplayTests.swift or MoireObservatorySolverProbeTests.swift. The pin is the digest, and the remaining
  "placeholder word" text describes the helper's branch accurately. No source change.

## Phase 14: Convergence

- [X] T-R03G2202-032 (lead) In `counterexampleThreeAnEditIsOneDialChange`
  (`MO/CoreTests/MoireObservatorySolverTests.swift`), play the ring witness `0/2,4/0` on `cxRing()` (budget 1): the
  first edit (`setRotation` of l0 to 0) is accepted and the second (`setOffset` of l0 to 2) is refused
  `budgetExhausted`, as spec §Counterexamples 3 and plan state. Check: the next free `build-r2`, `type-check-scan-r2`
  and `host-core-r4` (argvs as T-015, T-018, T-019), each exit 0 with 117 tests. Per spec §Counterexamples 3;
  SC-R03G2202-008 (partial). — Verified 2026-12-26: counterexampleThreeAnEditIsOneDialChange plays the ring witness 0/2,4/0 on cx-ring (budget 1): first edit accepted, second refused budgetExhausted, edits 1; build-r2 exit 0; host-core-r4 exit 0, 117 tests in 8 suites, the test passed; type-check-scan-r2 exit 0, 0 warnings.
