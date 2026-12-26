# Tasks: R03-G19-03 — Pendulum Timeglass: procedural level compiler and authored curriculum

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/curriculum.md](contracts/curriculum.md), [quickstart.md](quickstart.md),
[checklists/curriculum.md](checklists/curriculum.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G19-03 --name <check> -- <command>`, with
  relative paths only (never an absolute or scratchpad path in an argv) and a new name for every run; the names and
  commands are plan.md's "Tests and commands" table (aligned at analyze, H1 and H2: `probe` is the CI mode,
  `probe-full` the grounding, `baseline-package` against fb8983bda). Every run stays under 540 s; a run that nears it is
  split by `--filter` into `<check>-a` and `<check>-b` (whole test classes). Each task names its checks after "Check:".
- **Ticks:** a task is ticked only on a run-check whose recorded `exit=` reads 0, read before the tick (never chained
  after a run-check unread); an agent's report is never evidence. The tick line cites the date, the check name and
  `exit=0`, and states every count exactly as the log prints it (the `documented-decls` count is its "public
  declarations: N; undocumented: M" line; a suite count is the "Test run with N tests in M suites" line; a probe
  figure is copied from its `PROBE` line). A check that failed keeps its record and is named in the tick as failed
  with the fix; the cited run is the first exit-0 run after the fix.
- **Commits:** commit after each task with explicit paths (never `git commit -a`; `tick_task` is given the task's
  paths, since it otherwise commits the whole tree, where `.build-typecheck/` and other gates' checks may sit) and
  no trailers. Push in batches (every gate or about 30 minutes, the owner's CI-capacity rule) after
  `python3 scripts/prepush_scan.py` passes. One code commit:
  - **The curriculum commit** (T-R03G1903-002 … 030): the sources and tests of agents A and B, the probe test, the
    generated resource, the `Package.swift` entry, the digest pin and the ticks, in one commit (as fb8983bda did for
    R03-G18-03); nothing of it is committed or pushed in between. No VisualCore file changes, so there is no lift
    commit and no API baseline update (spec Q7).
  - **Shared files:** `Package.swift`, `README.md`, `.github/workflows/ci.yml` and `docs/automatedtesting.md` may hold
    other gates' uncommitted hunks (at tasks time `README.md` is modified in the working tree, 3 lines in its status
    paragraphs). Before every stage, commit or `--update` run touching one, read `git diff -- <file>` and stage only
    this gate's hunks (`git diff -U0 -- <file>` cut to the own hunks, then `git apply --cached --unidiff-zero`); never
    `git add <file>` whole when a foreign hunk is present. Other gates' uncommitted sources in
    `Packages/ExperiencesRound03` are compiled into every host run: confirm the package builds (`build`) before a run
    whose result a tick cites. `.build-typecheck/` is git-ignored (`.gitignore:68`) and is never staged; the
    untracked `R03-G18-03.*` check records in `.autonomy/migration/checks/` belong to that gate and are never staged
    here.
- **Order:** write the tests before the code they prove; the bootstrap resource and the `Package.swift` entry before
  any install (the curriculum file reads `Bundle.module`).
- **Ownership (one writer per file; shared files with the lead only):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `PT/CoreTests/PendulumTimeglassProbeTests.swift` (after
    installation), the generated resource `PT/Core/Resources/PendulumTimeglassCurriculum.json`,
    `.github/workflows/ci.yml` (only for a group-d move), tuning of `TimeglassCurriculumManifest.standardShapes`'
    attempt limits, the digest pin (one line of agent B's test file, edited only after installation), `README.md`,
    `docs/automatedtesting.md`, the spec documents, every run, pin, tick and commit.
  - Agent A drafts `PT/Core/PendulumTimeglassCompiler.swift` and `PT/CoreTests/PendulumTimeglassCompilerTests.swift`,
    with the test-side `enum TimeglassCompilerFixtures` in that file: `smallManifest(shapes:authored:)` and
    `smallShapes` (the key-disjoint small manifest of research D11, seed `SeedDerivation.derive(0x5EED_1903, index:
    0)`), `exhaustedShape` (pattern "ff", loop 2, A 4 … 4, overlap 0 … 0, margin 4 … 4, ticks 2 … 4, attempts 5),
    `crossBandManifest` (`smallManifest` with authored index 8 replaced by the line mirror of authored index 2, tagged
    `lock` with its own note; research D11), `cxSlotRecipe` (spec counterexample 1 with start "0|0|-", slack 4, idea
    `hold`, its own note), `cxStillRecipe` (`TimeglassSolverFixtures.cxStill()`'s data with hidden "-|0"),
    `firstDrafts` (the five rows of spec "Model predictions"), `seededDrafts(band:)` (20 per standard shape, draft i
    of band index b from `SeededRandom(seed: derive(derive(0x5EED_1903, index: UInt64(1 + b)), index: UInt64(i)))`,
    i 0 … 19), `repairSeeds` (the accepted window-first, window-last and lock seeds of research D5), `mirrored(_:)`
    and `relisted(_:)` (the line mirror and the reversed pendulum order of a recipe, as
    `.autonomy/private/lead-scripts/g1903/dup.py`) and `advanced(seed:draws:)` (a fresh generator after n `next()`
    calls).
  - Agent B drafts `PT/Core/PendulumTimeglassCurriculum.swift`, `PT/Core/PendulumTimeglassCurriculum+Authored.swift`
    (`standardAuthored`, the 10 recipes of the spec's "Authored recipes" table with its notes) and
    `PT/CoreTests/PendulumTimeglassCurriculumTests.swift`, against the compiler contract.
  - Agent C drafts `PT/CoreTests/PendulumTimeglassProbeTests.swift` for the lead (T-008); the lead reviews and owns
    it from installation on.
  - Every agent drafts in a scratchpad copy and never builds, tests, commits or pushes; the lead installs, retests
    every draft and fixes compile errors in place before a task is ticked. Before the agents start, the lead hands
    each the same frozen name list: the contract's public and internal declarations and the fixture list above, each
    with `static let` or `static func`, argument labels, optionality and return type. The interface between agents
    is the contract: B's types (`TimeglassRole`, `TimeglassIdea`, `TimeglassRecipe`, `TimeglassBandShape`, the
    manifest, the entry, the error, the catalog, `keyID`/`keyBudget`, `standardShapes`) for A's compiler; A's
    internal helpers (`recipe(of:)`, `seenKeys(of:)`, `checkAuthored`, `candidate`, `placed`, `varieties`, `draft`,
    `draftPositions`, `draftJudge`, `goal`, `values`, `schedule`, `firstToggle`, `probeStart`, `probeLevel`, `probe`,
    `repaired`, `started`, `keyImage`) for B's tests and the probe; and A's `TimeglassCompilerFixtures`, which B's
    tests and the probe reference and never redefine. The list also carries the committed helpers' call forms
    (contract "Test-side committed helpers"): `fxSmall`, `cxAfter`, `tight`, `cxFlag`, `cxStill` are throwing
    `static func`s (`try TimeglassFixtures.cxAfter()`), `fxSolution` a `static let`, `plainNearestDepth` returns
    `Int?`, `TimeglassSolverFixtures.values` a non-optional `[Int]`.
  - An agent's ownership of its files ends at installation (T-021); afterwards the lead edits them, and may narrow
    `standardShapes`' attempt limits at T-025 (never a range).
- **Fixtures (every test deterministic-seeded):** recipes in code by plain initializer calls with typed array
  literals (no nested-closure literals); schedules as `TimeglassSchedule(holds:)` of typed `[[Int]]` literals,
  compared by `line`; the standard seed 0x0000_0a0f_b0d5_3eea (never changed after the pin); every draw from
  `SeededRandom` with seeds derived by `SeedDerivation` from the fixed test constant 0x5EED_1903, from the standard
  seed through the shared filler, or from the probe's grounding seeds `derive(0x1903 ^ b, index: k)`; no clock and no
  system random source anywhere. The committed R03-G19-01/02 levels `TimeglassFixtures.fxSmall` (:57) with
  `fxSolution` (:64), `cxAfter` (:86), `tight` (:135), `TimeglassSolverFixtures.cxFlag` (:71) and `cxStill` (:80);
  the plain references `TimeglassFixtures.plainPositions` (:188), `plainJudge` (:238), `plainAllSchedules` (:324),
  `plainDepths` (:390) and `TimeglassSolverFixtures.plainCount` (:206), `plainNearestDepth` (:249). No placeholder
  levels. Expected numbers come from the spec's model tables (hard: the first drafts with their draw counts and
  verdicts, the authored values, authored 1's and 7's "pt-key" fingerprints, pt-001's stored fingerprint and line
  end); generated expectations are read from the stored resource, never re-derived from the model; pt-003's line
  start, pt-100's line end, the slot-2 attempts and the model digest are printed comparisons, never assertions. Draw
  counts are checked by generator equality with `advanced(seed:draws:)` (research D15; no counter in production
  code). Fixed pins go through `TimeglassFixtures.checkPin` (:43); the digest pin follows the RECORD rule (spec Q9):
  it is read through a non-failing helper that prints `PROBE curriculum-digest <value>` and passes while "RECORD",
  never `TimeglassFixtures.checkPin`, which records an Issue on "RECORD"; the pair is the first two exit-0 host runs
  after `resource-write` whose printed digests are equal; a failed run keeps its record and the next run takes the
  next free `-rN`; the T-027 ticks cite the first exit-0 run after the pin; the gate is never sealed with "RECORD".
- **Tasks-time model picks** (contract §Manifest checks 4.2 and 4.3, `.autonomy/private/lead-scripts/g1903/` with
  `tgbase.py` and `compiler.py`, rerun 2026-12-25): the recipe whose start differs from the hidden schedule but
  synchronizes is `cxSlotRecipe` with start "-|-|0" (`synced:4`; the level refuses it `startSolved`); the board of
  authored 1 that does not synchronize is hidden "0|-" (`unsynced`; "-|0" is the other one, "-|-" is its start).
- **Paths:** `PT` is `Packages/ExperiencesRound03/PendulumTimeglass`.
- **Test time:** each test case under 30 s on the host and each new suite at most 60 s in the `ci-mirror-c` log
  (measured, never asserted on CI); each band recompiles in one parameterized case through `compileBand` and one
  generated slot per band through `compileSlot` (research D9); the whole-catalog proof is one case per band (research
  D13), split by slot ranges if one nears 30 s, never trimmed; the stored catalog is decoded once per process (`static
  let`); the full `compile` only in the probe test's write path; the CI probe stops each band at 20 accepted (the
  1,000-attempt grounding only under `VC_PROBE_FULL=1`); no soak or long replay run; generation always bounded (8
  repair rounds, 9 solves per attempt, 2 key images, solver budget 4,000,000, certificates 65,536, the shape's
  attempts). Test runs go in their own call (`run_in_background` when long), never with a trailing `&`.
- **Device and owner items:** none ([device] and [owner] tags are not used). This feature is pure CPU logic with no
  view, shader or purchase path; no device work is allowed before ImplementationLock-100 (CLAUDE.md rule 5), and no
  step needs a signing, account or store action. Any later device check of these levels belongs to the campaign
  after ImplementationLock-100; renders belong to R03-G19-04/05.
- **Rules for every file:** Swift 6 strict concurrency, `Sendable` values; `///` docs with range, cost and
  determinism on every public declaration; a plain `catch` (never `catch let … as T`) around typed-throws calls;
  loops, not nested literals, for test tables; no e-mail- or UUID-shaped literal, absolute path or denylisted
  ProjectM name; lines at most 120 characters; LF.

## Lessons carried from R03-G18-03, R03-G17-03 and R03-G16-03 (applied up front)

- **Cross-agent names before the build** (R03-G18-03 T-021: `build` exit 1 on two adapter lines of the curriculum
  tests naming agent A's fixtures wrongly, a `static let` called as a function and an optional result): the frozen
  name list goes to every agent, and T-021 compares every cross-agent reference with its declaration before `build`.
- **Exact argvs** (R03-G18-03 T-022, T-023): `host-bootstrap` is `--filter PendulumTimeglassCoreTests --skip
  PendulumTimeglassCurriculumTests` from its first run; the CI-mode probe is `probe`, the 1,000-attempt grounding
  `probe-full` (`VC_PROBE_FULL=1` in the argv), `resource-write` carries `VC_WRITE_CURRICULUM=1` in the argv.
- **Compile once per process:** a shared static per band; `compile` = concatenation proven on the small manifest.
- **Authored recipes** are checked against moves 1 … 12, their own slack and their band's ideas, never the band shape.
- **Resource bootstrap:** `{}` in the working tree only until the first compile; the `Package.swift` entry is
  committed together with the generated file (one commit, T-002 … T-030).
- **Manifest check order:** "start" before the level build (else `startSolved` hides it), the level's own reason
  code, one "target" reason for `isBoard` and `physicalJudge`, "slack", "idea" before "note"; the window bounds
  inside `before` and `after`.
- **Small manifest and cross-band duplicate:** key-disjoint (pendulum count, loop) classes; the copy goes through
  `joinBands` (key `geometryKey`, position (band, index)); rejection counts compared with `attempt` values.
- **Uniqueness proof:** certificate re-check, plain count, plain breadth-first depth and `certify` on all 100.
- **Pin path:** the digest test prints `PROBE curriculum-digest <value>` and passes while "RECORD".
- **Idea gate before duplicate** (R03-G16-03 I1, R03-G17-03 T-047): asserted directly with a recipe that is both
  untaught in its band and already seen (refused `untaught`), besides the copies in their own band (`duplicate`).
- **The probe prints what it promises** (R03-G17-03 T-044): every field named in T-008 appears in each `PROBE band`
  line, and its oracle checks run on the candidate loop's own drafts, never a separately seeded sample.
- **Every rejection reason by stage** (R03-G17-03 T-045, R03-G18-03 analyze F1): reached by a named test, or recorded
  unreachable with its argument and an asserting test (T-020); the guard reasons this game shares with R03-G17-03's
  `noCandidate` (a stage that returns nil: `walk` from `PuzzleWalk.walk` or `PuzzleReplay.replayed`, the repair
  loop's `ambiguous` at `maxRounds`) each get a test of their argument or a direct reach; the stored catalog's
  rejection totals go beside the probe's in research §Tuning.
- **Every decoder check** (R03-G17-03 T-046): each of D1 … D17 and P1 … P6, and each sub-check of them, has its own
  tampered copy (T-018), with the sibling and digest discipline below.
- **Moves equal distances** (R03-G16-03 T-036, R03-G18-03 T-013): the fewest toggles are the Hamming distance, so
  there is no move-count mismatch reason; every catalog entry asserts moveCount = the number of (free pendulum,
  slot) entries where its start and target differ, and every accepted probe draft asserts moves ≤ the drawn walk
  length with an even difference (each toggle changes the distance by one).
- **Text equals code before close** (T-038); README rows say "implemented, close pending" until `record` (T-037).
- **Counts as logs:** "public declarations: N" and "Test run with N tests in M suites", copied, never recounted.
- **Indices:** band indices 0 … 4 in code, the stored `band` field and the idea introduction; prose bands 1 … 5.
- **CI group time:** group c was 314.1 s locally at R03-G17-03 (`R03-G17-03.ci-mirror-c`) and 357.4 s at R03-G18-03
  with Wavefront Weaver's curriculum suites (`R03-G18-03.ci-mirror-c`, exit 0); these are estimated at 27 s (about
  384 s); the new suites are budgeted at 60 s each and the move procedure
  is ready (T-033).
- **CI:** loops, not nested literals; no `catch let … as` on a typed-throws call; pushes batched.

## Phase 1: Setup

- [X] T-R03G1903-001 (lead) Baseline: `PT/`, `VisualCoreMath` and `VisualCoreSimulation` are unchanged since the
  spec's clarify read commit 1bc82161f in the working tree and at HEAD, and the round-three `Package.swift` is
  unchanged at HEAD since its last commit fb8983bda (R03-G18-03's `WavefrontWeaverCore` resources hunk; plan.md named
  752f488a5 while that hunk was uncommitted; if another gate commits a hunk first, the then-last commit is named and
  the reason noted). Expected: exit 0, empty stat, for each. Check: `--name baseline -- git diff --exit-code --stat
  1bc82161f -- Packages/ExperiencesRound03/PendulumTimeglass Packages/VisualCore/Sources/VisualCoreMath
  Packages/VisualCore/Sources/VisualCoreSimulation`; `--name baseline-head -- git diff --exit-code --stat 1bc82161f
  HEAD -- <same paths>` (HEAD equality; the working-tree form ignores untracked files); `--name baseline-package --
  git diff --exit-code --stat fb8983bda HEAD -- Packages/ExperiencesRound03/Package.swift` (HEAD form, as plan.md).
  All three run before T-002 creates the untracked bootstrap resource. Refs: FR-R03G1903-012, SC-R03G1903-008. — Verified 2026-12-25: baseline, baseline-head and baseline-package exit=0 (empty stats against 1bc82161f and fb8983bda)

## Phase 2: Foundational — resource bootstrap (lead, working tree only; blocks every install)

- [X] T-R03G1903-002 (lead) Resource bootstrap: `PT/Core/Resources/PendulumTimeglassCurriculum.json` holds `{}` in the
  working tree only, created after T-001; replaced by T-R03G1903-026 and committed only in the curriculum commit.
  Expected: the package resolves and builds with the entry of T-003. Check: `--name host-core-r3` (T-027). Refs:
  FR-R03G1903-010. — Verified 2026-12-25: bootstrap {} resource replaced by the written catalog (65,804 bytes); build, host-bootstrap exit 0
- [X] T-R03G1903-003 (lead) `Packages/ExperiencesRound03/Package.swift`: `PendulumTimeglassCore` (lines 164-167, today
  `path: "PendulumTimeglass/Core"` and no resources) gains `resources:
  [.copy("Resources/PendulumTimeglassCurriculum.json")]` as `PhotonOrchardCore` (line 189) and `WavefrontWeaverCore`
  (line 178) have; no product, target or test target added. Committed in the curriculum commit, own hunk only.
  Expected: `load()` from `Bundle.module` passes on the host. Check: `--name host-core-r3` only (tick evidence);
  `core-27` and `core-26` are T-032's evidence. Refs: FR-R03G1903-010, SC-R03G1903-004. — Verified 2026-12-25: Package.swift PendulumTimeglassCore resources entry (own hunk); build exit 0, resource loads in host-core-r3 and core-27/26

## Phase 3: User Story 1 — a complete, ordered catalog of 100 timeglasses (P1) 🎯 MVP

- [X] T-R03G1903-004 [P] [US1] (agent A) Write tests first in `PT/CoreTests/PendulumTimeglassCompilerTests.swift`,
  part 1, with `enum TimeglassCompilerFixtures` (Ownership):
  - **Construction.** For the 10 authored recipes, `level(from:id:budget:)` gives width, pivots, amplitudes, offsets,
    directions, marks, loop, start holds, locked, horizon = window last and window exactly and ignores the hidden
    schedule; a recipe whose start synchronizes throws `r3-g19.startSolved` (`cxSlotRecipe` with start "-|-|0");
    the internal `build(_:start:id:budget:)` builds at any non-synchronizing start.
  - **First drafts (hard model values).** For each of the five rows of spec "Model predictions" (attempt 0 of
    position 2 per band, from `SeededRandom(seed: derive(derive(S, index: 20 · band + 2), index: 0))`): the level seed
    (cfb47b34f494ec1b, 4781a47fd42d45a1, 534c05b63edc8d03, 2a7c8338b6c05200, 97ef41fba18f5934); for the three drafted
    rows the width, loop, pendulums (pivot, A, offset, direction, mark, locked), window and hidden line; the generator
    after `draft` equals `advanced(seed:draws:)` with 11, 16, 16, 21, 30 draws and after `candidate` with 13, 16, 16,
    21, 40; the verdict through `candidate` with an empty seen set (band index 0 accepted with 1 move and 0 repairs;
    then `clash`, `ambiguous`, `clash`; band index 4 accepted with 9 moves and 0 repairs). A mismatch is traced to the
    first differing draw (`clarify_draws.json`), never re-pinned.
  - **Level-free helpers.** On `seededDrafts(band:)` for b 0 … 4 (drafts that are `blocked` or `clash` are counted
    apart): `draftPositions(…, through: T)` equals `PendulumTimeglassRun.positions(probeLevel, hidden)` rows 0 … T
    and `TimeglassFixtures.plainPositions` wherever the probe level builds; `draftJudge(recipe, hidden)` equals
    `physicalJudge(probeLevel, hidden)` and, for every certificate solution of the probe, `draftJudge(recipe,
    schedule(recipe, values: v))` equals `physicalJudge(probeLevel, …)`; `PendulumTimeglassRun.schedule(probeLevel,
    values: goal(recipe)) == recipe.hidden`, `values(recipe, s)` equals `TimeglassSolverFixtures.values(probeLevel,
    s)` and `schedule(recipe, values: v)` equals `PendulumTimeglassRun.schedule(probeLevel, values: v)` for every
    solution v; `firstToggle(recipe)` equals `PendulumTimeglassRun.moves(probeLevel, hidden).first`; on every draft
    whose probe start synchronizes, `draftJudge(recipe, probeStart)` is `.synced` and `probeLevel` is
    `.synchronizing`. `values` gives nil for a schedule of another slot count; `schedule(_:values:)` nil for a vector
    of another length or an entry other than 0/1.
  - **Generation.** The drafts lie inside the shape (pattern and loop from its lists, every A in `amplitudes`, pivot
    0 − A0 within `margin`, overlaps within `overlap`, width ≤ 24, T within `ticks`, window T − before … T + after
    inside `before`/`after`, marks the row-T positions and distinct, pivots strictly increasing, locked = the pattern's
    `l` positions, hidden holds: a free pendulum's in one of the four classes of r = T mod loop), start = hidden and
    the shape's slack; same seed, same recipe; `blocked` reached by `exhaustedShape` (every draft after its
    right-margin draw, 5 of 5); the offset list always holds +A (T-020's guard), so its `blocked` path is never
    reached; `clash` by counterexample 2 (T-011).
  - **Walk and acceptance.** `started` draws the walk length then one draw per step and replays to the start; `accept`
    with a hidden schedule that does not synchronize gives `targetFails`; slack 39 on `cxAfter` gives `overBudget`; an
    accepted level's witness target equals the hidden schedule and replays with `PendulumTimeglassReplay.verify` at
    budget moves + slack.
  - **Compile.** On the small manifest, `compile` equals the concatenation of its 5 `compileBand` calls with summed
    rejections; ids `pt-001` …; levels rebuilt with id and budget moveCount + slack; worlds and slots; `compileSlot`
    for each generated slot (2 … 19) of band index 0, with the seen set of T-009 (the band's authored keys and the
    earlier slots' geometry keys and "pt-key" fingerprints), equals the compiled entry after `placed` (except index,
    id, world, tier, palette, variety); a slot outside 2 … 19 throws `.shape(band:reason: "position")`; every small
    level has `plainCount` 1; no generated key repeats across bands (plan-time model: attempts 56, 43, 52, 116, 124;
    printed, not asserted).
  Check: `--name host-core-r3 -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  PendulumTimeglassCoreTests`. Refs: FR-R03G1903-001, -002, -004, -005, SC-R03G1903-009. — Verified 2026-12-25: compiler tests installed (29 tests, 5 per band); host-core-r3 exit 0 (168 tests), PendulumTimeglassCompilerTests 6.268 s
- [X] T-R03G1903-005 [US1] (agent A) Write `PT/Core/PendulumTimeglassCompiler.swift`, part 1, per the contract and
  spec clarify "Draws of one attempt" 1 … 11 (the single source of the draw order, not restated in code comments
  beyond a reference): `workBudget`, `maxRepairs`, `level(from:id:budget:)`, internal `build`, `copy`,
  `isWellFormed`, `freePendulums`, `values`, `goal`, `schedule(_:values:)`, `draftPositions` (research D2: row 0 the
  pivots plus offsets, then one `ShuttleStep.stepped()` per pendulum not `isHeld` at tick t; nil for lists of
  different length or no `ShuttleStep`), `draftJudge` and `syncTick` (research D3: ticks 0 … window last, first
  `BodyContact.first` → `.contact`, else first window tick with every bob on its mark → `.synced`, else
  `.unsynced`), `draft` (steps 1 … 8; `blocked` before the offset draw when the list is empty and after the
  right-margin draw when the width exceeds 24; `clash` at a contact over ticks 0 … T), `generate` (= `draft`; no
  twin test, spec fact "No relabeling twin exists"), `started` (research D6: `int(walk)`, `PuzzleWalk.walk` over
  `PendulumTimeglassPuzzle(level: probeLevel)` from the hidden schedule, `PuzzleReplay.replayed`; nil → `walk`),
  `accept` through `CurriculumAcceptance.accept` (research D7: `physicalJudge` first, `targetFails`; a thrown
  `TimeglassSolverError` → `invalidLevel`; summary of spec Q4, `largestBudget` 40, `replays` on `rebudgeted(level,
  budget: moves + slack)` with the flag kept, nil → `unverified`; the internal `accept(…budget:)` takes the solver
  budget), `candidate` with the reasons in spec clarify Q2's order, bands through `CurriculumBandAssembly.assemble`,
  `finalEntries` with ids `CurriculumText.levelID(prefix: "pt", index:)`, world index / 10 + 1, tier = world, slot,
  attempt, palette and variety from `LevelVarietyPlanner.planCurriculum` (scope "r03-g19", bands 5, perBand 20; the
  contract's palettes "brass", "sandglass", "twilight", "nocturne", "aurora" and ranges ghostGlow 0.8 … 1.2,
  echoOpacity 0.85 … 1.15, swingPace 0.9 … 1.1), `compile` = `compile(_:onBand:)` with a no-op through `joinBands`
  (key `geometryKey`, position (band, index)), `compileDetailed`, `compileBand`, `compileSlot` through
  `CurriculumBandFiller.fillOne`, `placed`, `varieties`, `reject`. `///` docs and a file header as R03-G18-03's.
  Expected: T-004 passes. Check: `--name host-core-r3` (argv as T-004; `///` docs proven by `documented-decls`,
  T-028). Refs: FR-R03G1903-002, -004, -005, -009, -010, -011, -012. — Verified 2026-12-25: PendulumTimeglassCompiler.swift installed; build exit 0; probe attempts equal the model in all 5 bands
- [X] T-R03G1903-006 [P] [US1] (agent B) Write tests first in `PT/CoreTests/PendulumTimeglassCurriculumTests.swift`,
  catalog part, working from the loaded resource (decoded once per process): 100 entries, 20 per band, band = index /
  20, ids `pt-001` … `pt-100`, world index / 10 + 1, tier = world (SC-R03G1903-001); every witness verifies with
  `PendulumTimeglassReplay.verify`, and its `actions(for:in:)` (which already end with the commit action; no second
  commit is appended) applied to a `PendulumTimeglassPlay` give `solved` with moveCount = moves.count ≤ budget ≤ 40;
  every generated entry's moves lie in its band's range and authored ones in 1 … 12; budget = moveCount + the band's
  slack (authored: the recipe's); palette and variety equal `planCurriculum` for the standard seed
  (FR-R03G1903-011). Fixture: the stored resource, standard seed. Check: `--name host-core-r3` (argv as T-004). Refs:
  FR-R03G1903-001, -005, -011, SC-R03G1903-001. — Verified 2026-12-25: curriculum tests installed (29 tests); host-core-r3 exit 0 with the pinned digest
- [X] T-R03G1903-007 [US1] (agent B) Write `PT/Core/PendulumTimeglassCurriculum.swift`, part 1: `TimeglassRole`
  (`isLocked`), `TimeglassIdea`, `TimeglassRecipe`, `TimeglassBandShape`, `TimeglassCurriculumManifest` (constants
  `perBand` 20, `authoredPerBand` 2, `bandCount` 5, `maxNoteLength` 80, `maxIDLength` 64; `standard` with id
  "pendulum-timeglass", seed 0x0000_0a0f_b0d5_3eea, the spec's band table with names "first-swing",
  "held-neighbour", "two-hands", "three-shadows", "full-timeglass" (band 3's `mostLocked` 0) and attempts 2,000,
  `standardAuthored`), the internal `keyID` "pt-key", `keyBudget` 40, `standardSeed`, `standardIdeas` (cumulative),
  `standardShapes`, `moveBounds` 1 … 12, `slackBounds` 0 … 10; `TimeglassCurriculumEntry` (with `slot`, `attempt`,
  `repairs`, the required `contrast`), `TimeglassCurriculumError` (reason code `r3-g19.curriculum`,
  `CurriculumFillFailure`, `CurriculumStoreFailure`), `PendulumTimeglassCurriculum` init, `schema` 1, `resourceName`,
  `idPrefix`, `digestLine`, `world(of:)`, `band(of:)`, `isAuthored(_:)`, `witness(_:)`. `///` docs. Expected: T-006
  passes. Check: `--name host-core-r3` (argv as T-004; `///` docs by `documented-decls`, T-028). Refs:
  FR-R03G1903-001, -003, -011. — Verified 2026-12-25: PendulumTimeglassCurriculum.swift installed; resource-write digest 1a6bfd92… equal to the model
- [X] T-R03G1903-008 (lead; agent C drafts) Probe: `PT/CoreTests/PendulumTimeglassProbeTests.swift` (research D16),
  one parameterized case per standard band (0 … 4), attempt k from `SeededRandom(seed: derive(0x1903 ^ UInt64(b),
  index: UInt64(k)))`, empty seen set. Default (CI and every `host-core*` run): until 20 accepted or 1,000 attempts;
  `VC_PROBE_FULL=1`: exactly 1,000 attempts. Each attempt runs `candidate` and, on an equal copy of its generator,
  the same stages one by one (`generate`, `repaired`, `started`, the level, `accept`, ideas), asserting both give the
  same reason or the same accepted value, so every oracle check runs on the candidate loop's own drafts:
  `draftPositions` against `PendulumTimeglassRun.positions(probeLevel, hidden)` and `plainPositions`, `draftJudge`
  against `physicalJudge` (hidden schedule and, when ambiguous, the competitor), `firstToggle` and `goal` against the
  run, the hidden schedule still synchronized after the repair, and for each accepted level moves ≤ the drawn walk
  length with an even difference and moveCount = the Hamming distance of start and target. As each band finishes it
  prints one line, band index first: `PROBE band <b> <name> attempts=… accepted=… rejected=[<reason>:<n> …]
  moves=[<n>:<count> …] median=… repairs=[<n>:<count> …] repairsMax=… repairKinds=[first:<n> last:<n> lock:<n>]
  probeStartSynced=… workMedian=… workMax=… certificateMax=… drafts=… positionsChecked=… judgeChecked=…
  firstToggleChecked=… goalChecked=… walkChecked=… keyImages=… keySeconds=… seconds=…`, with the model's figure
  beside it (`model=` the 1,000-attempt row or the until-20 attempts 56, 128, 539, 213, 546). It asserts only that
  every band accepts at least one candidate, that every oracle agrees and that no unreachable reason of research D14
  occurs (probe `invalidLevel`, `uncertified`, `targetFails`, `unsolvable`, `undecided`, `walk`, `trivial`,
  `overBudget`, `noContrast`); no wall-clock assertion. `writeCurriculum` compiles the standard manifest through
  `compile(_:onBand:)`, printing `PROBE compile band <b> seconds=<s> attempts=… rejections=[…]` after each band; then
  prints `PROBE curriculum-digest <value>`, `PROBE curriculum-model-digest equal` or `differ` against
  1a6bfd925a7e67c4f67e0becf22c8c309ad59a30cc99d5bb7df829aae4411a6b (a labelled model constant, never a pin), every
  digest line as `PROBE curriculum-line <index> <line>` (index 0 … 99), the slot-2 attempts (model 0, 4, 7, 7, 0),
  pt-003's line start (model `b8f4ddb3c1330a48f809`) and pt-100's line end (model " 9 1,2|0,1,2|1,2|0,1,2|1,2"), the
  entry count, the rejection totals and the byte count; it writes `PT/Core/Resources/PendulumTimeglassCurriculum.json`
  when `VC_WRITE_CURRICULUM` is set ("1" names the module resource, as `WavefrontWeaverProbeTests.swift`), else
  returns at once. Check: `--name probe` and `--name probe-full` (T-023, T-024). Refs: FR-R03G1903-003, -004,
  SC-R03G1903-009. — Verified 2026-12-25: probe test installed; probe (CI mode) exit 0, every promised field printed, 12 fields per band equal to the model

## Phase 4: User Story 2 — the same catalog everywhere (P1)

- [X] T-R03G1903-009 [P] [US2] (agent B) Write tests in `PT/CoreTests/PendulumTimeglassCurriculumTests.swift`, resource
  part: the digest of `load()` equals a pinned constant; while the pin reads "RECORD" the non-failing helper prints
  `PROBE curriculum-digest <value>` and passes (as `digestIsPinned`, WavefrontWeaverCurriculumTests.swift:875-885; never
  `TimeglassFixtures.checkPin`); hard model values through `checkPin`: authored 1's "pt-key" level (budget 40)
  fingerprint begins `d0348ab8d7025097552e`, authored 7's `f7543b6da48172052fc4`, pt-001's stored fingerprint begins
  `98291b89a05141fc915f` and its digest line ends " 2 0|0"; printed, not asserted (`PROBE curriculum-model …`):
  pt-003's line start against `b8f4ddb3c1330a48f809`, pt-100's line end against " 9 1,2|0,1,2|1,2|0,1,2|1,2", the
  slot-2 attempts against 0, 4, 7, 7, 0; band indices 0 … 4 (one parameterized case each, printing `PROBE
  curriculum-compile-seconds <s> band <b>`): the fresh `compileBand` encodes equal to the resource's entries; one
  fixed generated slot per band: `compileSlot` with the band's authored keys and the stored earlier slots' geometry
  keys and "pt-key" fingerprints as the seen set equals the stored entry field by field after `placed` (except index,
  id, world, tier, palette, variety); `encoded()` → `decode` round trip byte-equal; compiling band index 0 twice gives
  equal bytes; band index 0 of a manifest with seed + 1 changes at least one of its 18 generated levels and keeps its
  2 authored ones (SC-R03G1903-004, US2 scenario 2). Check: `--name host-core-r3` (argv as T-004). Refs:
  FR-R03G1903-002, -010, SC-R03G1903-004. — Verified 2026-12-25: stored-catalog and tamper tests (36 tampers refused, siblings decode) pass in host-core-r3 exit 0
- [X] T-R03G1903-010 [US2] (agent B) Write `PT/Core/PendulumTimeglassCurriculum.swift`, part 2: `digest` through
  `CurriculumText.catalogDigest` over id "pendulum-timeglass" and lines `<fingerprint> <moveCount> <target.line>`;
  `encoded()` and `decode` through `CurriculumDocument` (schema 1, the entry keys of spec Q8, seed as 16 lowercase hex
  digits, `CanonicalJSON.encoder` plus one LF; `StoredEntry` (the level object re-encoded with `CanonicalJSON` before
  `PendulumTimeglassLevel.decode`), `StoredMove` with unkeyed rows ["p<k>", slot], `StoredContrast` required (P6),
  the synthesized target {"holds"}); `load()` from `Bundle.module` through `CurriculumText.resourceData` and
  `decodeCatalog`; every refusal D1 … D17 of spec "Stored catalog refusals" in its order (document D1 … D4; per entry
  D5 … D13 with P1 in D7, P2 in D8, P3 in D9, P4 in D10, P5 in D11; `isBoard` as the instance method
  `PendulumTimeglassPuzzle(level:).isBoard(_:)`; P3 against `PendulumTimeglassRun.moves(level, start)` filtered to
  the differing entries; P4 against `PendulumTimeglassPuzzle.moves(in:)`; D12 through `witness(_:)` and
  `PendulumTimeglassReplay.verify`), then `checkPositions` (D14 … D16), last the digest (D17). Expected: T-009 and
  T-018's decode cases pass. Check: `--name host-core-r3` (argv as T-004; `///` docs by `documented-decls`, T-028).
  Refs: FR-R03G1903-010. — Verified 2026-12-25: decoder with ordered refusals installed; host-core-r3 exit 0

## Phase 5: User Story 3 — each timeglass unique, reachable, proven and fair (P1)

- [X] T-R03G1903-011 [P] [US3] (agent A) Write tests in `PT/CoreTests/PendulumTimeglassCompilerTests.swift`, proof
  part:
  - Counterexample 1 (`cxSlotRecipe`, width 7, loop 3, (3, 3, 0, +1) mark 6, window 4 … 4, hidden "-|0|-"): the probe
    start "0|0|-" does not synchronize; the probe solve is `trivial` with solution count 2 ("-|-|0" and "-|0|-"), work
    15 and an 8-entry certificate; the competitor's `draftJudge` tick 4 equals the hidden one; `repair` returns nil;
    the candidate is `ambiguous` in every band index 0 … 4; as authored index 0 of a manifest, compilation is refused
    `.recipe(index: 0, reason: "ambiguous")` before its start is used (US5 scenario 3).
  - Counterexample 2 (catalog index 22, attempt 0, `SeededRandom(seed: derive(derive(S, index: 22), index: 0))`): the
    draft is `clash` after 16 draws; `draftPositions(pivots: [3, 5], amplitudes: [2, 1], offsets: [0, 0], directions:
    [−1, −1], loop: 3, schedule "-|-|1", through: 9)` gives (3,5), (2,4), (1,5), (2,5), (3,6), (4,5), (5,5) at ticks 0
    … 6 and `BodyContact.first` at tick 6 on position 5.
  - Counterexample 3: catalog index 24, attempt 4 (width 4, loop 3, window 7 … 7, p0 (1, 1, 0, −1) locked, p1 (2, 1,
    0, −1) free, hidden "0,1|0,1|0,1"), run stage by stage: probe `settled`, the 3-step walk toggles p1 s2, p1 s1, p1
    s2, the start is "0,1|0|0,1", the witness 1 toggle (p1 s1), and `candidate` gives `outOfBand` against 2 … 4;
    `cxFlag` solves in 2 toggles (target "1|0", count 1, `contradictsFlag`) and `accept` refuses it `unverified`, the
    same data unflagged at budget 40 is `outOfBand` against 3 … 5; `tight` (budget 1, 2 toggles, target "0,1|-") is
    `unverified` through `accept(tight, target: "0,1|-", moves: 1...12, slack: -1)` (the replay at its own budget 1)
    and `outOfBand` at budget 40 against 3 … 5.
  - `cxStillRecipe` (hidden "-|0"): the probe start "0|0" synchronizes (tick 3), `probeLevel` is `.synchronizing`,
    `probe` is `ambiguous(goal:solutions:)` with the probe start's vector, one free pendulum: `repaired` refuses
    `ambiguous`.
  - `repair`: each kind on its fixed seed of research D5 (`repairSeeds`): window first tick at band index 2, k 347
    (accepted, window 9 … 9), window last tick at band index 2, k 69 (accepted, window 3 … 3), lock at band index 3, k
    144 (accepted, locked [1, 2]); after each round the hidden schedule still synchronizes at h under `draftJudge` and
    the competitor no longer does; its nil paths, one fixed recipe each: a competitor that is no full schedule
    (`values` nil), the competitor equal to the hidden schedule, c = h with `mostLocked` reached (band index 2's 0),
    c = h with one free pendulum (`cxSlotRecipe`); the repair loop's `ambiguous` at `maxRounds` reached by the
    window-last seed's draft through `repaired(_:mostLocked:maxRounds: 0)`.
  - Key: both key images of authored 7 built as levels keep 1 solution and 4 moves; `geometryKey` equal under
    `mirrored`, `relisted`, both, two starts of one recipe and other free hidden holds; a moved mark, a window change,
    a lock flag, a locked hold bit, the loop or the width changes it; exactly 2 key images per recipe.
  - Bounds: per (pattern, loop) of `standardShapes`, 2^(free · loop) ≤ 32,768, so 2^(free · loop + 1) − 1 ≤ 65,535 <
    4,000,000 nodes and ≤ 32,768 < 65,536 certificate entries (`PendulumTimeglassSolver.certificateLimit`); free ·
    loop ≥ 2 (every walk step keeps a toggle); moves.upperBound + slack ≤ 40; before.upperBound ≤ ticks.lowerBound and
    ticks.upperBound + after.upperBound ≤ 120.
  Check: `--name host-core-r3` (argv as T-004). Refs: FR-R03G1903-004, -005, -006, -007, SC-R03G1903-003, -007, -009. — Verified 2026-12-25: rejection-reason tests (reached or asserted unreachable) pass in host-core-r3 exit 0
- [X] T-R03G1903-012 [US3] (agent A) Write `PT/Core/PendulumTimeglassCompiler.swift`, part 2: `firstToggle`,
  `probeStart`, `ProbeLevel`, `probeLevel` (research D4: `.startSolved` → `.synchronizing`, any other refusal →
  `invalidLevel`), `probe` (spec Q2 step 7: `.synchronizing(s)` → `ambiguous(goal:solutions: [values(s)])`; a thrown
  solve `invalidLevel`; `settled`, `ambiguous(goal:solutions:)`, `uncertified`, `targetFails`, `unsolvable`,
  `undecided`), `repair` (research D5), `Repaired` and the internal `repaired(_:mostLocked:maxRounds:)` through
  `CurriculumRepair.repaired` with the competitor of `CurriculumDraw.competitor` read back by `schedule(_:values:)`,
  rounds and kinds ("first", "last", "lock") counted; `KeyImage`, `keyImage(_:mirrored:)` and `geometryKey`
  (research D8: `CanonicalJSON.leastFingerprint` over the identity and line-mirror images, rows sorted, unwrapped with
  `?? CanonicalJSON.fingerprint(identity image)`, no force unwrap), the seen check on geometry key and "pt-key"
  fingerprint at budget 40, `checkAuthored` (repaired with 0 rounds, the "pt-key" level, acceptance with moves 1 …
  12 and the recipe's slack, idea, seen; refusals `recipe(index:reason:)`), `recipe(of:)`, `seenKeys(of:)`. Expected:
  T-011 and T-013 pass. Check: `--name host-core-r3` (argv as T-004). Refs: FR-R03G1903-004, -007, -012. — Verified 2026-12-25: repair and start walk installed; probe repairs and kinds equal to the model (bands 2-4)
- [X] T-R03G1903-013 [P] [US3] (agent B) Write tests in `PT/CoreTests/PendulumTimeglassCurriculumTests.swift`,
  uniqueness part (one parameterized case per band, split by slot ranges if one nears 30 s): every level's fresh
  solve is `solved` with solution count 1, the stored moves and target, a certificate that
  `PendulumTimeglassReplay.verifyCertificate` re-checks to 1, the stored contrast (the target's first listed toggle
  with its judgement's `canonicalText`) and moves in its band's range (authored: 1 … 12);
  `TimeglassSolverFixtures.plainCount(level)` is 1 and `plainNearestDepth(level)` equals the move count (up to 32,768
  schedules in band 5); `PuzzleValidator.certify` of a `PuzzleLevel<PendulumTimeglassPuzzle>` with the stored moves,
  uniqueness `.goal` and `FairnessBudget(minLength: 1, maxLength: moveCount, maxBranching: 32, nodeBudget:
  FairnessBudget.maxNodes)` is `.valid` with `solvedStates == 1` and `shortest == moveCount`; for `recipe(of:)`:
  `physicalJudge(level, target)` is `.synced(h)` with h inside the window, `draftPositions` equals
  `PendulumTimeglassRun.positions(level, target)` and `plainPositions` (SC-R03G1903-009), `draftJudge` equals
  `physicalJudge` for the target and the start, `goal` and `schedule(_:values:)` equal the run's, `firstToggle`
  equals `PendulumTimeglassRun.moves(level, target).first`; moveCount = the number of (free pendulum, slot) entries
  where start and target differ, the rows exactly those entries in `PendulumTimeglassRun.moves` order, and each
  generated entry's moves at most its band's walk upper bound; 100 distinct "pt-key" fingerprints, stored
  fingerprints and geometry keys; authored 7 (index 60) and its `mirrored`, `relisted` and both copies
  (`TimeglassCompilerFixtures`, as `dup.py`): one `geometryKey`, 4 pairwise different "pt-key" `fingerprint`s
  (the copies' printed beside the model's `cafd9a1fbb09b4ecf932`, `082b43e4522a3ec411f9`, `b8c7ca9eff9cfc8dd8d9`), 1
  solution and 4 moves each; each copy refused `.recipe(index:reason: "duplicate")` by `checkAuthored` in band index
  3 with a seen set holding `seenKeys(of: entries[60])`, and `.recipe(index:reason: "untaught")` in band index 2 with
  the same seen set, so each is both untaught and seen there (SC-R03G1903-003). Check: `--name host-core-r3` (argv as
  T-004). Refs: FR-R03G1903-005, -006, -007, SC-R03G1903-002, -003, -009. — Verified 2026-12-25: band proof tests (bandIsUniqueAndProven, plainOraclesAndCertifyAgree) pass in host-core-r3 exit 0

## Phase 6: User Story 4 — an authored teaching sequence (P2)

- [X] T-R03G1903-014 [P] [US4] (agent B) Write tests in `PT/CoreTests/PendulumTimeglassCurriculumTests.swift`, teaching
  part: the first 2 entries of each band are the authored recipes in order with their ideas (`hold`, `release`,
  `lock`, `dodge`, `duet`, `window`, `trio`, `reach`, `quartet`, `cycle`), each tag among its level's ideas, and the
  spec's notes verbatim; each authored entry's moves (2, 2, 2, 2, 3, 3, 4, 4, 9, 6), budgets (6, 6, 6, 6, 6, 6, 7, 7,
  11, 8), witnesses and contrasts (the spec table and its witness list), work (7, 7, 31, 15, 29, 91, 31, 151, 181,
  125) and certificate entries (4, 4, 16, 8, 15, 46, 16, 76, 91, 63) equal the spec; for every level each idea it
  uses was introduced at or before its band (SC-R03G1903-005); within each band the generated moves never decrease
  and the medians of the 18 generated levels rise strictly from band index 0 to 4 (SC-R03G1903-006; model 1, 2, 3, 4,
  6). Check: `--name host-core-r3` (argv as T-004). Refs: FR-R03G1903-008, SC-R03G1903-005, -006. — Verified 2026-12-25: authored tests (key pins, seven copies refused) pass in host-core-r3 exit 0
- [X] T-R03G1903-015 [P] [US4] (agent B) Write `PT/Core/PendulumTimeglassCurriculum+Authored.swift`: the internal
  static `TimeglassCurriculumManifest.standardAuthored` with the 10 recipes of the spec table in order (width;
  pendulum rows as typed `[Int]` lists; loop; window; locked from the L marks; hidden and start as
  `TimeglassSchedule(holds:)` of typed `[[Int]]`; slack = budget − moves: 4, 4, 4, 4, 3, 3, 3, 3, 2, 2), ideas in
  table order and the spec's 10 notes verbatim (each at most 80 characters); explicit types and plain initializer
  calls (no nested-closure literals). `///` docs. Expected: T-014 passes and `checkAuthored` accepts all 10 with 0
  repair rounds. Check: `--name host-core-r3` (argv as T-004). Refs: FR-R03G1903-008. — Verified 2026-12-25: PendulumTimeglassCurriculum+Authored.swift installed (10 recipes); authored lines equal the model, host-core-r3 exit 0
- [X] T-R03G1903-016 [P] [US4] (agent A) Write tests in `PT/CoreTests/PendulumTimeglassCompilerTests.swift`, ideas
  part: each authored recipe's level and witness give exactly the ideas below (model `authored.json`, written out in
  the test): 1 {hold}; 2 {release}; 3 {hold, lock}; 4 {dodge, hold, lock}; 5 {duet, release}; 6 {duet, hold,
  release, window}; 7 {lock, release, trio, window}; 8 {duet, hold, lock, reach, trio, window}; 9 {duet, hold, lock,
  quartet, reach, release, trio}; 10 {cycle, dodge, duet, hold, lock, reach, trio}; and negatives: a one-pendulum
  level whose start has no contact has no `dodge`, a one-tick window no `window`, amplitudes ≤ 2 no `reach`;
  authored 7 (`trio`) placed as band index 2's first authored recipe (authored index 4) is refused `.recipe(index: 4,
  reason: "untaught")` by `checkAuthored`; idea gate before duplicate: authored 7 checked in band index 2 with a seen
  set already holding its own geometry key and "pt-key" fingerprint, so it is both untaught and seen, is refused
  `untaught`, not `duplicate`, and in band index 3 with that seen set `duplicate`. Check: `--name host-core-r3` (argv
  as T-004). Refs: FR-R03G1903-008, SC-R03G1903-003. — Verified 2026-12-25: authored-recipe compiler tests pass in host-core-r3 exit 0
- [X] T-R03G1903-017 [US4] (agent A) Write `PT/Core/PendulumTimeglassCompiler.swift`, part 3: `ideas(_:witness:)` per
  spec §Ideas and the contract; `introduction(of:)` with band indices 0, 0, 1, 1, 2, 2, 3, 3, 4, 4; `isTaught`
  through `CurriculumIdeas.isTaught`, run after acceptance and before the duplicate check. Expected: T-016 passes.
  Check: `--name host-core-r3` (argv as T-004). Refs: FR-R03G1903-008. — Verified 2026-12-25: idea gate before duplicate installed; compiler test on an untaught seen recipe passes, host-core-r3 exit 0

## Phase 7: User Story 5 — refusals and reports (P2)

- [X] T-R03G1903-018 [P] [US5] (agent B) Write tests in `PT/CoreTests/PendulumTimeglassCurriculumTests.swift`, refusal
  part, each with reason code `r3-g19.curriculum` and the first bad value:
  - Manifest: id "Pendulum Timeglass" (`manifest("id")`), 4 shapes (`shapes`, US5 scenario 1), 9 recipes
    (`authored`); one shape per field (`name` empty and 33 characters, `patterns` (["l", "l"]), `loops` (9),
    `amplitudes` (0 … 2), `overlap` (0 … 3), `margin` (0 … 5), `ticks` (1 … 3 with loop 4), `before` (0 … 4 with
    ticks 3 … 9), `after` (0 … 4 with ticks 4 … 118), `mostLocked` (4), `walk` (0 … 3), `moves` (1 … 4 with walk 1 …
    3), `slack` (11), `attempts` (0 and 10,001)), each otherwise valid; the recipe reasons: authored 1 with start
    "0|0" → "start"; authored 1 with width 25 → "r3-g19.width"; `cxSlotRecipe` with start "-|-|0" →
    "r3-g19.startSolved"; authored 1 with a hidden schedule of three slots, authored 3 with hidden "0,1|0|0|0" (the
    locked p1's hold removed from slot 3) and authored 1 with hidden "0|-" (a board that does not synchronize) →
    "target"; authored 1 with slack 11 → "slack"; idea nil → "idea"; a note of 81 characters → "note".
  - Compilation: `compile` of the small manifest with `exhaustedShape` at band index 0 (`TimeglassCompilerFixtures`)
    throws `.exhausted(band: 0, level: 2, rejections: ["blocked": 5])` and returns no partial catalog (US5
    scenario 2).
  - Decoder, the spec's 30 tampers, each refused with its case: D1 the file cut in half; D2 `"schema": 2`
    (`schema(2)`); D3 pt-001's `moveCount` as "2", P6 pt-001 without `contrast`; D4 the seed in upper case; D5 pt-001's
    width 25, an extra key in pt-001's level object, pt-001's level id "pt-002"; D6 pt-001's idea "swing"; D7 a row
    ["p4", 0], a row ["p0", 2] in pt-001, P1 the first stored entry with a locked pendulum and a move row (model pt-023:
    its ["p1", 1] as ["p0", 1]; the index is found from the resource and printed, the tamper names the entry's own
    locked pendulum); D8 pt-001's `moveCount` 3, pt-001's target with three slots, P2 pt-001's target "-|-"; D9 P3
    pt-001's two rows swapped; D10 pt-001's contrast reason "synced:10", P4 pt-001's contrast row ["p0", 1] with its
    true reason; D11 pt-001's slot 20, P5 `repairs` 9, `solutionCount` 2; D12 pt-001's budget 1 (as `tight`), pt-001
    flagged `certifiedImpossible` (as `cxFlag`); D13 pt-001's world 2; D14 pt-100 removed; D15 pt-001 and pt-002
    exchanged, pt-001's band 1; D16 pt-003 marked authored, pt-001 without its note; D17 one hex digit of the stored
    digest changed (`digest`). Six more, one per sub-check the spec names without a tamper: D1 the `schema` key removed;
    D10 a contrast row ["p4", 0]; D11 `attempt` −1 and `repairs` −1; D13 pt-001's tier 2; D16 an idea on pt-003 (36
    cases in all). Every case but D2 and D17 is `resource`; each copy has its digest recomputed (except D17) and differs
    from the stored bytes only in the intended field and the digest, and its untampered sibling, rebuilt by the same
    path without the edit, decodes (so the refusal is that check's, never an earlier one); the D12 budget tamper's
    sibling is the same entry rebuilt with its own budget.
  - Seeds 0 and `UInt64.max` compile band index 0.
  Check: `--name host-core-r3` (argv as T-004). Refs: FR-R03G1903-003, -009, -010, -012, SC-R03G1903-007. — Verified 2026-12-25: variety and rising-moves tests pass in host-core-r3 exit 0 (medians 1,2,3,4,6)
- [X] T-R03G1903-019 [US5] (agent B) Write `PT/Core/PendulumTimeglassCurriculum.swift`, part 3: the manifest
  initializer's checks in the contract's order through `CurriculumManifestCheck.validate` (`shapeProblem` with the
  14 single-field tests, the window bounds inside `before` and `after`; `recipeProblem` with start, level, target,
  slack, idea, note). Expected: T-018's manifest cases pass. Check: `--name host-core-r3` (argv as T-004). Refs:
  FR-R03G1903-003, -012. — Verified 2026-12-25: slot compile and digest rule installed; slot-2 attempts [0 4 7 7 0] equal to the model
- [X] T-R03G1903-020 [P] [US5] (agent A) Write tests in `PT/CoreTests/PendulumTimeglassCompilerTests.swift`, report
  part:
  - The rejection counts of a small-manifest band sum to the generated entries' `attempt` values; every key is one of
    the named reasons of spec clarify Q2.
  - The exhausted small band `compileBand` throws `.exhausted(band: 0, level: 2, rejections: ["blocked": 5])` (this
    case is the counts' only test).
  - The cross-band duplicate (research D11, `crossBandManifest`): the line mirror of authored index 2 ((7,2,+2,−1,9);
    (3,2,−1,+1,4) L, holds and start unchanged) tagged `lock` at authored index 8; its `geometryKey` equals the
    source's, its "pt-key" fingerprint differs, it passes `checkAuthored` in band index 4 with 2 moves and probe
    `settled`, and `compile` throws `.exhausted(band: 4, level: 80, rejections: ["duplicate": 1])` from `joinBands`.
  - Every reason by stage (plan.md table, research D14), one named case each: draft `blocked` (probe seed band index
    4, k 11; `exhaustedShape`) and `clash` (counterexample 2; probe seed band index 1, k 0); the probe's
    `invalidLevel` reached directly by `probe` on a width-25 hand recipe; the repair's `ambiguous` (`cxSlotRecipe`,
    `cxStillRecipe`, probe seed band index 0, k 0, and the `maxRounds` path of T-011); the start's `invalidLevel`
    (catalog index 31, attempt 1, run stage by stage — `generate`, `repaired`, `started` (walk p1 s2, p1 s1, p1 s2, p1
    s1 back to the hidden schedule), then `level(from:id:budget:)` throws `.startSolved` — and `candidate` gives
    `invalidLevel`; also probe seed band index 1, k 156; if the Swift probe disagrees, the lead substitutes the first
    k its `PROBE band 1` trace shows and records the change in research §Tuning); acceptance's pre-check
    `targetFails` (`accept(cxAfter, target: "-|-", …)`), thrown `invalidLevel` (the internal `accept(…budget: 0)`,
    asserting `solve(level, budget: 0)` throws `.budget(0)`, PendulumTimeglassSolver.swift:176), shared `undecided`
    (`accept(fxSmall, target: fxSolution, moves: 1...12, slack: 4, budget: 1)`, asserting `solve(fxSmall, budget: 1)
    == .undecided(work: 1)`), `ambiguous` (`accept(cxStill, target: "-|0", moves: 1...12, slack: 4)`, 3 solutions),
    `outOfBand` and `unverified` (T-011; probe seed band index 1, k 76), `overBudget` (`accept(cxAfter, target:
    "1|0", moves: 1...12, slack: 39)`); `untaught` and `duplicate` (T-013, T-016).
  - Unreachable reasons, each with an asserting test of its argument, named in research §Tuning by the lead (T-037):
    the draft's `blocked` before the offset draw (the track's right end pivot + A rises by 2A(k) + 1 − overlap ≥ 1
    from one pendulum to the next, so no earlier start reaches pivot(k) + A(k) and offset +A always stays listed;
    asserted for every A 1 … 4 and overlap 0 … 2, and on every seeded draft of T-004); the probe's `invalidLevel`
    (every seeded draft of T-004 that reaches the probe builds a probe level or is `.synchronizing`; the window bounds
    of T-011), the probe's `uncertified` and `undecided` and the shared
    `uncertified` (the bound of T-011; the probe's printed `workMax` and `certificateMax` go beside it), the probe's
    `targetFails` and `unsolvable` (the hidden schedule synchronizes on every probe level of the seeded drafts),
    `walk` (free · loop ≥ 2 per (pattern, loop), and a 40-step `PuzzleWalk.walk` on authored 1's level never returns
    nil), the shared `trivial` (a level at a synchronizing start throws `startSolved`), `unsolvable` and `targetFails`
    (an accepted hidden schedule synchronizes, and a unique witness has it as target), `noContrast` (every catalog
    entry carries a contrast), `overBudget` for the standard shapes (moves.upperBound + slack ≤ 40).
  Check: `--name host-core-r3` (argv as T-004). Refs: FR-R03G1903-007, -009, SC-R03G1903-007. — Verified 2026-12-25: cross-band and exhausted-manifest compiler tests pass (exhausted band 4 level 80 duplicate 1; band 0 level 2 blocked 5)

## Phase 8: Integration — install, probe, tuning, resource and pin

- [X] T-R03G1903-021 (lead) Install the drafts of agents A, B and C. First check every cross-agent reference against its
  declaration: list every `TimeglassCompilerFixtures.<name>` and `PendulumTimeglassCompiler.<name>` in `PT/CoreTests`
  (`grep -rho` of the two prefixes, `sort -u`) and every `TimeglassCurriculumManifest.` and
  `PendulumTimeglassCurriculum.` member used by agent A, and every `TimeglassFixtures.` and `TimeglassSolverFixtures.`
  reference in the new files (call form, `try`, optionality), and compare each with its declaration (name, `static let`
  or `static func`, argument labels, optional or not, return type); fix mismatches in place and list them in the tick.
  Then scan the drafts for e-mail- or UUID-shaped literals, absolute paths and denylisted names; read `git status
  --short Packages/ExperiencesRound03` (other gates' uncommitted sources there are compiled too, and must build before
  any cited run); build; fix compile errors in place (recorded in the task line). Expected: exit 0. Check: `--name build
  -- timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` (`build-r2` … after a fix). Refs:
  FR-R03G1903-012. — Verified 2026-12-25: drafts of A, B and C installed; cross-agent names compiled, lines <=120 characters; build exit 0
- [X] T-R03G1903-022 (lead) Diagnostic, never sealing: with the bootstrap `{}` resource, every Pendulum Timeglass test
  but the suite that reads the resource passes (the CI-mode probe included; its write path returns at once). Check:
  `--name host-bootstrap -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  PendulumTimeglassCoreTests --skip PendulumTimeglassCurriculumTests`. Refs: FR-R03G1903-012. — Verified 2026-12-25: host-bootstrap exit 0, 139 tests in 9 suites with the {} resource (curriculum suite skipped)
- [X] T-R03G1903-023 (lead) Run the CI-mode probe (T-008): each band stops at 20 accepted; every promised field is
  printed in each `PROBE band` line; the attempts read against the model's 56, 128, 539, 213, 546. Expected: exit 0,
  every band accepts, every oracle agrees on the loop's own drafts. Check: `--name probe -- timeout 540 swift test
  --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassProbeTests`. Refs: FR-R03G1903-003, -004,
  SC-R03G1903-009. — Verified 2026-12-25: probe exit 0 (CI mode, 29.846 s): attempts 56/128/539/213/546, every field equal to the model
- [X] T-R03G1903-024 (lead) Run the 1,000-attempt grounding (T-008); record per band in research §Tuning the Swift
  attempts, acceptances, rejections by reason, move counts and median, repair rounds and kinds, synchronizing probe
  starts, work median and maximum, largest certificate, drafts and oracle checks, key images and key seconds and
  seconds beside the model's table (accepted 404, 135, 43, 106, 32; synchronizing probe starts 194, 136, 100, 22,
  42), and read the move medians of band indices 0 … 4 before `resource-write` (model 1, 2, 3, 4, 6 for the
  catalog). Expected: every band accepts; every oracle agrees on every draft; no reason outside the named list and
  none of the unreachable ones. Check: `--name probe-full -- env VC_PROBE_FULL=1 timeout 540 swift test
  --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassProbeTests`. Refs: FR-R03G1903-003,
  SC-R03G1903-009. — Verified 2026-12-25: probe-full exit 0 (VC_PROBE_FULL=1, 54.357 s): accepted 404/135/43/106/32 equal to the model; research Tuning filled
- [X] T-R03G1903-025 (lead) Tuning: where a band is exhausted or a test case nears 30 s, change the attempt limit or
  narrow the shape (never widen a range), update the spec band table and §Tuning, rerun as `probe-r2`. Expected: no
  change needed (model: the worst generated slot needs 51 attempts against 2,000), or each change recorded with its
  figure. Check: `--name probe-r2` (only after a change; argv as `probe-full`). Refs: FR-R03G1903-001, -003, -009. — Verified 2026-12-25: no tuning needed: every band equal to the model, largest band case 10.00 s; limits and shapes unchanged (research Tuning)
- [X] T-R03G1903-026 (lead) Generate the resource, then two host runs with the "RECORD" pin; both print the same `PROBE
  curriculum-digest <value>` line (compared from the two logs) and exit 0 (the pair is the first two exit-0 runs with
  equal digests). From the `resource-write` log record in §Tuning the per-band seconds, the byte count (under 1 MB;
  estimate about 70 KB), the rejection totals (model ambiguous 542, clash 345, outOfBand 123, invalidLevel 9, blocked
  9, duplicate 1), the slot-2 attempts and `equal` or `differ`; on `differ`, in the model directory run `grep '^PROBE
  curriculum-line ' <log> | cut -d' ' -f4- | diff - <(tail -n +2 digest-lines.txt)`, trace the first differing line to
  its first differing draw and record it in research D12 (a planning finding; the catalog is never changed to match
  the model and the model digest is never pinned). Check: `--name resource-write -- env VC_WRITE_CURRICULUM=1 timeout
  540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassProbeTests/writeCurriculum`;
  `--name host-core -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  PendulumTimeglassCoreTests`; `--name host-core-r2` (same argv). Refs: FR-R03G1903-002, -010, SC-R03G1903-004. — Verified 2026-12-25: resource-write exit 0 (digest equal to the model, 65,804 bytes); host-core and host-core-r2 exit 0, both print 1a6bfd92…
- [X] T-R03G1903-027 (lead) Pin the agreed digest in `PendulumTimeglassCurriculumTests.swift` (replacing "RECORD"); run
  `host-core-r3` (the next free `-rN` if earlier runs failed); every R03-G19-01/02 suite passes with its pins
  unchanged; tick T-002 … T-027 in the curriculum commit, each citing its own Check run(s) and `exit=0`; the
  `host-core*` tasks cite the first exit-0 run after the pin (each tick read against `exit=0`); run T-028, T-029 and
  T-030 on the working tree; then the curriculum commit (`Package.swift` own hunk only): the resource,
  `Package.swift`, the three source files, the two agent test files, the probe test, research §Tuning, spec table
  changes (if any) and tasks.md, with explicit paths; push with the next batch. Check: `--name host-core-r3 --
  timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassCoreTests`. Refs:
  FR-R03G1903-010, -012, SC-R03G1903-004, -008. — Verified 2026-12-25: digest 1a6bfd925a7e67c4f67e0becf22c8c309ad59a30cc99d5bb7df829aae4411a6b pinned; host-core-r3 exit 0 (168 tests)

## Phase 9: Checks (T-028 … T-030 on the working tree before the curriculum commit; T-031 after)

- [X] T-R03G1903-028 (lead) Documentation of every public declaration of the game files (the `///` part of T-005,
  T-007, T-010, T-012, T-015, T-017, T-019). `documented-decls` scans every `.swift` file under `PT` (`Core` and
  `CoreTests`), prints `UNDOCUMENTED <path>:<line>: <declaration>` for each public declaration without `///` and
  writes the surface to the git-ignored `.build/r03g1903-pt-api.txt` instead of comparing a baseline, exiting 1 on
  any undocumented declaration (137 public declarations and 0 undocumented before this gate, plan.md, re-read at
  analyze; the before count is re-read at implement before the drafts are installed; the tick cites the log's "public
  declarations: N; undocumented: 0" line). `documented-api` stays the name check (public names used are named in a
  package README or feature contract). Check: `--name documented-decls -- python3 scripts/check_public_api.py --packages
  Packages/ExperiencesRound03/PendulumTimeglass --baseline .build/r03g1903-pt-api.txt --update`; `--name documented-api
  -- python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PendulumTimeglass/Core`. Refs:
  FR-R03G1903-012. — Verified 2026-12-25: documented-decls exit 0 (210 public declarations, 0 undocumented); documented-api exit 0
- [X] T-R03G1903-029 (lead) The VisualCore API baseline is unchanged (no lift; `docs/api/visualcore-public-api.txt` is
  not touched). Check: `--name api -- python3 scripts/check_public_api.py` (no `--update`). Refs: FR-R03G1903-012,
  SC-R03G1903-008. — Verified 2026-12-25: api exit 0 (6,493 public declarations, matches the baseline; no VisualCore change)
- [X] T-R03G1903-030 (lead) No new expression over 100 ms of type checking in a new file (CI type-check rule).
  Check: `--name type-check-scan -- timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests
  --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`
  (`.build-typecheck/` is never committed). Refs: SC-R03G1903-008. — Verified 2026-12-25: type-check-scan exit 0, 0 expressions over 100 ms
- [X] T-R03G1903-031 (lead) Every earlier curriculum digest unchanged by the new resources entry and files; the new
  suite included (confirm `PendulumTimeglassCurriculumTests` in the log). Check: `--name round03-curricula -- timeout
  540 swift test --package-path Packages/ExperiencesRound03 --filter CurriculumTests`. Refs: FR-R03G1903-012,
  SC-R03G1903-008. — Verified 2026-12-25: round03-curricula exit 0 (every CurriculumTests suite passes, earlier digests unchanged)

## Phase 10: Platforms

- [X] T-R03G1903-032 Run the Pendulum Timeglass package tests on both runtimes in parallel (check `pgrep -fl
  xcodebuild` first); the loaded digest equals the pin on both. Check: `--name core-27 -- python3
  scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2 --action test --only-testing PendulumTimeglassCoreTests --result-name r03g1903-core-27`;
  `--name core-26` (`sim-26.5`, `r03g1903-core-26`). Before the tick, confirm a non-zero
  `PendulumTimeglassCurriculumTests` count in each log (a filter that matched no test also exits 0). Refs:
  SC-R03G1903-004, -008. — Verified 2026-12-25: core-27 and core-26 exit 0 (168 tests each; PendulumTimeglassCurriculumTests 34.393 s / 36.034 s, pinned digest loaded)

## Phase 11: CI

- [X] T-R03G1903-033 (lead) Group-c mirror with the new suites; each new suite at most 60 s ("Suite … passed after")
  and no case at 30 s. The filter is copied verbatim from `.github/workflows/ci.yml` (`round03-host-tests`, group c)
  at run time; today (line 312) it names 14 games, `WavefrontWeaver` and `PendulumTimeglass` among them. Rerun
  `ci-mirror-c` before judging. `ci.yml` own hunk only. Check: `--name ci-mirror-c -- timeout 540 swift test
  --package-path Packages/ExperiencesRound03 --filter '<group c filter>'`. A suite over 60 s is split or its probe
  trimmed (never its catalog proofs) before any move. If the mirror exceeds 459 s or a case reaches 30 s, the lead
  removes `PendulumTimeglass` from group c's filter and appends it to group d's (today line 323,
  `'SpectrumGarden|SurfaceSonata|InterferenceOrchard|PolarWaveglass'`) with a dated `ci.yml` comment naming the
  seconds (a concurrent Wavefront Weaver move is a separate commit; whichever gate's mirror first passes 459 s moves
  its own game), then records `--name ci-mirror-d` (group d's new filter) and `--name ci-mirror-c-r2` (group c's new
  filter), each exit 0 under `timeout 540`. Refs: SC-R03G1903-008. — Verified 2026-12-25: ci-mirror-c exit 0, 348.3 s (under 459 s, no group move); PendulumTimeglass suites 8.072 / 28.005 / 44.744 s, largest band case 10 s
- [X] T-R03G1903-034 (lead) After pushing the curriculum commit, read its `ci` run with `gh run list` (`gh run watch`
  only for a run already `in_progress`, never a queued one; never wait for CI); record the outcome and the group
  duration in research §Tuning; fix any failure before the close. Check: none (CI run ids in §Tuning). Refs:
  SC-R03G1903-008. — Verified 2026-12-25: ci run 51886007532 on 90691537f (descendant of this gate's commits) completed success; group c 1,246.961 s of tests; recorded in research §Tuning (CI read)

## Phase 12: Reference regression and script tests

- [X] T-R03G1903-035 Run the seven-step reference regression in two chunks (CLAUDE.md rule 13). Check: `--name
  reference-1 -- python3 scripts/release_check.py --only reference-engine-xcframework
  reference-build-projectm-ios-sim reference-clean`; `--name reference-2 -- python3 scripts/release_check.py --only
  reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
  projectm-reference-ios26`. Refs: SC-R03G1903-008. — Verified 2026-12-25: reference-1 exit 0 (3/3 steps, 25.0 s); reference-2 exit 0 (4/4 steps, 46.9 s)
- [X] T-R03G1903-036 Run the script tests alone in three parts (no other run-check, tick or agent write meanwhile).
  Check: `--name script-tests-a -- python3 scripts/test_scripts.py -k '__main__.[A-L]*'`; `--name script-tests-b --
  python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`; `--name script-tests-c -- python3 scripts/test_scripts.py
  -k 'tool_tests_*'`. Refs: SC-R03G1903-008. — Verified 2026-12-25: script-tests-a 557 OK, script-tests-b 508 OK, script-tests-c 352 OK (330.3 s), all exit 0, run alone

## Phase 13: Documents

- [X] T-R03G1903-037 (lead) `docs/automatedtesting.md` (the Pendulum Timeglass curriculum entry: the probe's two
  modes and fields, the RECORD path, the model digest comparison, the level-free helpers and their oracles, the
  decoder tamper set and the lessons), `README.md` R03-G19 row ("R03-G19-03 implemented, close pending" with the
  catalog's facts, until `record`) and its date, research §Tuning complete (the probe, `probe-full` and
  `resource-write` figures, the stored catalog's rejection totals beside the probe's, the unreachable reasons of
  T-020 with the test asserting each argument, host suite times per suite and the largest case, the whole-catalog
  proof per band); both shared files staged by own hunks only. Check: `--name docs -- python3
  scripts/validate_docs.py`. Refs: SC-R03G1903-008. — Verified 2026-12-25: testing-doc entry (nineteenth stored curriculum), README R03-G19 row (implemented, close pending), research Tuning complete; docs exit 0
- [X] T-R03G1903-038 (lead) Reconcile the text with the installed code: contract (every public declaration and every
  internal name the tests use, `TimeglassCompilerFixtures` as installed), data model, plan file table and research
  §Tuning, D12 and D14 match the sources; the test file headers carry no stale "not yet confirmed" model wording once
  a host run confirmed it; amendments recorded in this file. Check: `--name documented-decls-r2` and `--name
  documented-api-r2` (argvs as T-028's, only after a source change); `--name docs-r2` (argv as T-037's). Refs:
  FR-R03G1903-012. — Verified 2026-12-25: spec, contract, data model, plan, research and quickstart reconciled (pt-021, D10, invalidLevel guards, Repaired.kinds); Reconcile amendments recorded; host-core-r4 exit 0 (168 tests), docs exit 0

## Phase 14: Close

- [X] T-R03G1903-039 Run `/speckit-converge` and `/speckit-implement` (each through its skill) until nothing is
  appended; every appended task is ticked only on an exit-0 run. Check: the checks the appended tasks name. — Verified 2026-12-25: converge round 1 appended T-041, T-042 (implemented, checks exit 0); converge round 2 appended nothing (converged)
- [X] T-R03G1903-040 (lead) The catalog check last, then `seal --gate R03-G19-03` (never with a "RECORD" pin) and
  `record --gate R03-G19-03 --result pass`; the README row then says "R03-G19-03 pass" with the date, and README
  totals; push after `prepush_scan.py` passes. Check: `--name catalog -- python3 scripts/build_catalog.py --check`.
  Refs: SC-R03G1903-008. — Verified 2026-12-25: catalog exit 0 (last); sealed (32 passing) and recorded pass; README row R03-G19-03 pass

## Facts checked at tasks time (2026-12-25, HEAD 4250eebcd)

- `git diff --stat 1bc82161f HEAD` over `PT/`, `VisualCoreMath`, `VisualCoreSimulation` and `ci.yml` is empty; the
  last commit touching `Packages/ExperiencesRound03/Package.swift` is fb8983bda (R03-G18-03 curriculum) and the
  working tree has no change there; `PendulumTimeglassCore` is declared at `Package.swift` lines 164-167 without
  resources; `WavefrontWeaverCore`'s `resources` line is 178, `PhotonOrchardCore`'s 189.
- `TimeglassFixtures` (PendulumTimeglassTestFixtures.swift:37) with `checkPin` :43, `fxSmall` :57, `fxSolution` :64,
  `cxAfter` :86, `tight` :135, `schedule` :152, `plainPositions` :188, `plainJudge` :238, `plainAllSchedules` :324,
  `plainDepths` :390; `TimeglassSolverFixtures` (PendulumTimeglassSolverTests.swift:61) with `cxFlag` :71, `cxStill`
  :80, `plainCount` :206, `values` :221, `plainNearestDepth` :249; the solver throws `.budget` for a budget outside 1
  … `maxBudget` (PendulumTimeglassSolver.swift:176) and `.start("board")` for a start that is no board (:178);
  `defaultBudget` 4,000,000 (:145), `certificateLimit` 65,536 (:149); `PendulumTimeglassRun.positions` :129,
  `physicalJudge` :162, `moves` :171, `domainSizes` :208, `schedule(_:values:)` :217; the RECORD helper model is
  WavefrontWeaverCurriculumTests.swift:873-880.
- `ci.yml` group c (line 312) names 14 games with `PendulumTimeglass`; group d (line 323) names 4.
- At analyze (2026-12-25) the working tree also holds R03-G18-03's uncommitted reconcile edits
  (`WavefrontWeaverCurriculumTests.swift` and its spec files) and untracked R03-G18-03 check records; they are compiled
  into host runs (the `build` rule) and never staged here.
- `README.md` holds an uncommitted change in the working tree (another gate's, 3 lines): stage own hunks only; the
  untracked `.autonomy/migration/checks/R03-G18-03.core-26.json`, `.core-27.json` and `.round03-curricula.json` are
  R03-G18-03's.
- `.autonomy/private/lead-scripts/g1903/` holds the model: `digest-lines.txt` (the catalog id, then 100 lines),
  `authored.json` (the 10 recipes with ideas and "pt-key" fingerprints), `dup.json` (authored 7's copies),
  `cx.json` (counterexamples and first seeds by reason), `plan_stages.out` and `plan_small.out` (plan-time seeds).
- The CurriculumAcceptance verdict order (CurriculumAcceptance.swift:69-80) and a nil witness of kind `solved` →
  `unverified` (:114); `CurriculumRepair` refuses `ambiguous` at `maxRounds` (:58).

## Dependencies

- T-001 → every agent brief and T-002, T-003 (bootstrap) → every A/B/C install.
- Agent A: T-004 → T-005; T-011 → T-012; T-016 → T-017; T-020. Agent B: T-006 → T-007; T-009 → T-010; T-013;
  T-014 → T-015; T-018 → T-019. Agent C: T-008. A, B and C start after T-001 against the contract and the frozen
  name list.
- T-005, T-007, T-008, T-010, T-012, T-015, T-017, T-019 → T-021 → T-022 → T-023 → T-024 → T-025 → T-026 → T-027
  (pin, ticks) → T-028, T-029, T-030 (working tree) → the curriculum commit → T-031 … T-038 → T-039 → T-040.
- Script tests run alone; the catalog check is the last command before seal.

## Parallel execution

- Agents A, B and C draft at the same time (disjoint files; three of at most ten agents, one writer per file; the
  test-first parts of A and B may be split further across agents only by whole files, never two writers of one
  file).
- Example: agent A takes T-004, T-005, T-011, T-012, T-016, T-017, T-020 (two files); agent B takes T-006, T-007,
  T-009, T-010, T-013, T-014, T-015, T-018, T-019 (three files); agent C drafts T-008 (one file); the lead T-001 …
  T-003, reviews T-008 and prepares the frozen name list.
- `core-27`/`core-26` run as a parallel pair; `round03-curricula`, `type-check-scan` and `ci-mirror-c` one at a time;
  the reference chunks and the script tests alone.
- The next gate's Spec Kit steps may start while the platform and reference runs of this gate run.

## Implementation strategy

MVP: US1 (a compiled catalog of 100 timeglasses whose witnesses replay) once T-005, T-007 and T-015 pass
`host-core`; US3's proofs ride on the same compile; then the stored resource and pin (US2), teaching and refusals
(US4, US5) in the one curriculum commit, then checks, platforms, CI, reference, documents and the close.

## Requirement map

| Requirement | Tasks |
|---|---|
| FR-R03G1903-001 | 004, 006, 007, 025 |
| FR-R03G1903-002 | 004, 005, 009, 026 |
| FR-R03G1903-003 | 007, 008, 018, 019, 023, 024, 025 |
| FR-R03G1903-004 | 004, 005, 008, 011, 012, 023 |
| FR-R03G1903-005 | 004, 005, 006, 011, 013 |
| FR-R03G1903-006 | 011, 013 |
| FR-R03G1903-007 | 011, 012, 013, 020 |
| FR-R03G1903-008 | 014, 015, 016, 017 |
| FR-R03G1903-009 | 005, 018, 020, 025 |
| FR-R03G1903-010 | 002, 003, 005, 009, 010, 018, 026, 027 |
| FR-R03G1903-011 | 005, 006, 007 |
| FR-R03G1903-012 | 001, 005, 012, 018, 019, 021, 022, 027, 028, 029, 031, 038 |
| SC-R03G1903-001 | 006 |
| SC-R03G1903-002 | 013 |
| SC-R03G1903-003 | 011, 013, 016 |
| SC-R03G1903-004 | 003, 009, 026, 027, 032 |
| SC-R03G1903-005 | 014 |
| SC-R03G1903-006 | 014 |
| SC-R03G1903-007 | 011, 018, 020 |
| SC-R03G1903-008 | 001, 027, 029, 030, 031, 032, 033, 034, 035, 036, 037, 040 |
| SC-R03G1903-009 | 004, 008, 011, 013, 023, 024 |

## Analyze amendments (2026-12-25)

Read-only analyze of spec, plan, research, data model, contract, quickstart, checklists and this file against the
committed `PendulumTimeglass` Core and CoreTests, the shared `Curriculum*` sources and the lead's model (`g1903/`).
No CRITICAL finding; 2 HIGH, 9 MEDIUM, 8 LOW. Data model and checklists unchanged.

- H1: `baseline-package` named 752f488a5 in plan.md (table, Input) and quickstart §1; its HEAD form now exits 1 (2
  insertions, 1 deletion: fb8983bda committed R03-G18-03's `WavefrontWeaverCore` hunk), while T-001 used fb8983bda
  (empty stat at analyze). Changed: plan Input, `Package.swift` paragraph and table row; quickstart §1.
- H2: plan's `probe` row carried `VC_PROBE_FULL=1` and `probe-r2` "as `probe`", against T-023 (`probe`, CI mode) and
  T-024/T-025 (`probe-full`, `probe-r2` as `probe-full`); quickstart §3, research D17 and §Tuning, and spec (band
  shapes heading, attempts, grounding, Assumptions) used `probe` for the grounding. Changed: plan table (`probe`,
  `probe-full`, `probe-r2`) and Order; quickstart §3; research D17, §Tuning; spec four places; contract §Tests.
- M1: the draft's `blocked` before the offset draw had no row in plan's stage table or research D14. Verified: the
  right end pivot + A rises by 2A(k) + 1 − overlap ≥ 1, so offset +A is always free (enumeration of A 1 … 4, overlap
  0 … 2, margin 0 … 4, 1 … 4 pendulums: 216,240 pairs, no exception; `compiler.py` draws the same list). Changed:
  plan table and Fail-closed "Draft"; research D2, D14; spec edge case "Which reasons a test reaches". T-020 already
  asserts it.
- M2: the contract's §Tests said 30 decoder tampers; T-018 has 36 (SC-R03G1903-007's 30 plus the six unnamed
  sub-checks). Changed: contract §Tests.
- M3: the contract's fixture list lacked `mirrored(_:)`, `relisted(_:)`, `exhaustedShape`'s loop and ticks and
  `cxSlotRecipe`'s start, slack and idea, which T-021's frozen name list is drawn from. Changed: contract §Tests.
- M4: contract manifest checks 4.2 and 4.3 still deferred the inputs to tasks time. Re-checked on the model: the
  cx-slot recipe at "-|-|0" is synced:4 (startSolved), at "0|0|-" unsynced; authored 1 at "0|-" and "-|0" unsynced,
  "0|0" synced:10. Changed: contract checks 4.2, 4.3.
- M5: the contract's compiler internals declared `keyID`, `idPrefix`, `solveBudget` and `authoredMoves` beside the
  manifest's `keyID`, `keyBudget`, `moveBounds` and the curriculum's `idPrefix` (two writers, two names). The compiler
  reads agent B's constants. Changed: contract compiler internals.
- M6: the committed fixtures are throwing `static func`s (`fxSmall`, `cxAfter`, `tight`, `cxFlag`, `cxStill`),
  `fxSolution` a `static let`, `plainNearestDepth` returns `Int?`, `TimeglassSolverFixtures.values` `[Int]` (the
  R03-G18-03 T-021 build failure was this class). Changed: contract test-side helpers; Ownership (frozen list); T-021.
- M7: the group-c estimate used R03-G18-03's 21 s guess (about 362 s); R03-G18-03 recorded `ci-mirror-c` 357.4 s
  (exit 0), so about 384 s with these suites against 459 s. Changed: lessons "CI group time"; plan table and "CI
  group c"; research D17; quickstart §6; spec Lessons and CI guardrail.
- M8: the P1 tamper named pt-023, a generated entry that matches the model only if the Swift catalog does. It now
  takes the first stored entry with a locked pendulum and a move row (model pt-023), printed. Changed: T-018.
- M9: the Evidence bullet referred to "departures recorded at the end of this file"; no such section existed. With
  H1 and H2 the plan table is the single source. Changed: Evidence bullet.
- L1: plan and quickstart named two agents and a lead-drafted probe; tasks has agent C. Changed: plan Order and
  agents paragraph; quickstart §2.
- L2: plan text called the `WavefrontWeaverCore` hunk uncommitted ("ten lines above"). Changed: plan `Package.swift`
  paragraph (with H1).
- L3: at analyze the working tree also holds R03-G18-03's uncommitted reconcile edits and untracked check records.
  Changed: Facts (new line).
- L4: contract lines of `before` and `after` ended in two spaces. Changed: contract.
- L5: the probe's `goal`/`values` are `[Int]?` but `CurriculumProbe.ambiguous` takes `[Int]`; nil now maps to
  `invalidLevel` (unreachable for a well-formed draft). Changed: contract rules (`probe`).
- L6: T-005 builds the varieties (FR-R03G1903-011) without naming it. Changed: T-005 Refs; requirement map.
- L7: the RECORD helper model is `digestIsPinned` at WavefrontWeaverCurriculumTests.swift:875-885 (T-009 said
  :873-880; plan said Photon Orchard). Changed: T-009; plan RECORD rule.
- L8: `documented-decls` re-run at analyze with a scratch baseline path: "public declarations: 137; undocumented: 0"
  (the script then fails on the out-of-repository path, as at plan). The before count is re-read at implement.
  Changed: T-028; plan table row; contract preamble; quickstart §5.

Checked without change: every committed `PendulumTimeglass` signature and line the contract cites (Level, Run,
Puzzle, Solver, Replay, Play) and the shared `Curriculum*` signatures; the 17 ordered refusals with P1 … P6 and the
36-tamper set; idea gate before duplicate (T-013, T-016, T-017); the non-failing RECORD helper; moves = distance
(T-008, T-013); every stage reason reached by a named test or asserted unreachable (T-020); no device or owner task.
Checklist items CHK032 and CHK052 keep their wording as checklist history (the `probe` name and 362 s); this section
supersedes them.

## Reconcile amendments (2026-12-25)

T-R03G1903-038 reconciled the text with the installed code of 4d8d3413e. Every public declaration of
`PendulumTimeglassCompiler.swift`, `PendulumTimeglassCurriculum.swift` and `PendulumTimeglassCurriculum+Authored.swift`
was compared with the contract: the only public-signature difference is `TimeglassRecipe.init`, whose `idea` and
`note` default to nil (now shown). Contract: the preamble no longer calls it a proposal and gives the declaration count
(137 before, 210 after, `documented-decls`); the curriculum internals became a Swift block with every internal
declaration (the manifest's 13 check bounds, `isPattern`, `pattern(_:)`, `patterns(_:)`, `authoredRecipe`,
`standardAuthored`, the catalog's `maxRepairs`, `resourceBytes()`, `toggle(pendulum:slot:level:)`,
`differences(_:from:to:)`, `contrast(move:reason:target:level:)`, `StoredMove` with its initializers and
`value(level:)`, `StoredContrast`, `StoredEntry`) and the helpers the tests call; the compiler block gained the three
typealiases, the six idea and hold-class constants, `KeyImage`'s fields, `entry(_:_:)`,
`entry(_:band:index:accepted:authored:varieties:)`, `Accepted.placed(slot:attempt:)` and `@discardableResult` on
`checkAuthored`; `Repaired.kinds` ("first", "last", "lock") was already listed. Rules: `draft`'s `invalidLevel` for a
shape the manifest refuses (no draw before the pattern, or after the first three draws), `started`'s walk back to the
hidden schedule (the candidate's level at that start is refused `startSolved`: catalog index 31, attempt 1; probe band
index 1, k 156), D10's refusal of a toggled schedule that synchronizes, the installed variety spec. §Tests: the
installed `TimeglassFirstDraft` and `TimeglassRepairSeed` fields, the pinned digest
1a6bfd925a7e67c4f67e0becf22c8c309ad59a30cc99d5bb7df829aae4411a6b and the P1 entry.

The P1 entry: the spec (stored catalog refusals, D7) named pt-023 as the entry with a locked pendulum and a move row;
the first such stored entry is pt-021 (authored 3, p1 locked, rows ["p0", 1], ["p0", 3]), which the test finds from
the resource and tampers as ["p1", 1] (`PROBE curriculum-p1-entry pt-021`). pt-023 (p0 locked) is a later entry.
Changed: spec (the tamper entries and D7); contract §Tests; analyze M8 and T-R03G1903-018 keep their wording as
history. The decoder's tamper set is 36: the spec's 30 and the six of the analyze (M2), as the contract states.

Data model: the recipe defaults, the manifest's internals and bounds, the entry's slot and attempt, the catalog's
bytes, pinned digest, rejection totals and internals (`maxRepairs` beside the compiler's), the draft's
`invalidLevel`, `ProbeLevel`, the `Repaired` row and the stored-form helpers. Plan: the file table as installed (line
counts, test counts, resource bytes and digest, the `Package.swift` hunk of 2 insertions and 1 deletion, `ci.yml`
unchanged at 348.3 s), the interface paragraph naming which helpers each test file calls, the draft `invalidLevel`
row, `documented-decls` 210 and the resource's 65,804 bytes in the memory budget. Research: D12's outcome (equal,
pinned, `host-core-r3` passed; D10, the row helpers and the second `maxRepairs`), D13's outcome (27.456 s, no split),
D14's draft `invalidLevel` row and the start row's test name, and §Tuning's stored totals beside the grounding's, the
unreachable reasons with the test asserting each, and the whole-catalog proof per band; every §Tuning figure
re-checked against the `probe`, `probe-full`, `resource-write`, `host-core-r3`, `core-27`, `core-26` and
`ci-mirror-c` logs. Quickstart: the `documented-decls` count after the feature. Test headers: two comment edits in
`PendulumTimeglassCurriculumTests.swift` (lines 8-9: the resource is the written catalog, no longer the bootstrap
`{}`; lines 814-816: the `digestIsPinned` doc no longer describes the "RECORD" phase as current); no header carries
"not yet confirmed" model wording and the compiler and probe headers are current.

Recorded as is, no source change: `PendulumTimeglassCurriculum.maxRepairs` (internal, the decoder's P5 bound)
duplicates `PendulumTimeglassCompiler.maxRepairs` (public, the repair loop's default), both 8; aliasing the internal
one to the public one is a one-line change for a later source edit. The draft's `invalidLevel` for a malformed shape
was asserted by no test; converge round 1 added `theDraftRefusesAMalformedShape` (T-R03G1903-041). The print text of
`PendulumTimeglassCurriculumTests.swift:1694` (installed numbering; printed "spec names pt-023") describes the
pre-reconcile spec; it now prints "(reconciled)", a test-only output change rerun by `host-core-r4`. No public
declaration changed, so `documented-decls-r2` and `documented-api-r2` are not run; `docs-r2` checks the documents.

## Phase 15: Convergence

Converge round 1 (2026-12-25) found two test-only gaps; no source, API or digest change.

- [X] T-R03G1903-041 Assert the draft's `invalidLevel` guards in
  `PT/CoreTests/PendulumTimeglassCompilerTests.swift` (new test `theDraftRefusesAMalformedShape`): a shape with
  patterns `[]`, loops `[]` or amplitudes `0...2` is refused `invalidLevel` with no draw (the generator equals
  `advanced(seed:draws: 0)`, `PendulumTimeglassCompiler.swift:290`); a shape with pattern `[[]]`, loop `[0]` or ticks
  `-2...-1` is refused `invalidLevel` after exactly 3 draws (`:297`); and `draftPositions` returning nil (`:353-356`)
  is asserted unreachable (a `ShuttleStep` exists for every amplitude 1 … 4, offset and direction the draft keeps).
  Update the Reconcile amendments' open item and research §Tuning (D14). Check: `--name host-core-r5 -- timeout 540
  swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassCoreTests`; `--name core-27-r2`,
  `--name core-26-r2` (argvs as T-032's, result names `r03g1903-core-27-r2`, `r03g1903-core-26-r2`); `--name
  type-check-scan-r2` (argv as T-030's); `--name docs-r2` (argv as T-037's). Refs: FR-R03G1903-012, SC-R03G1903-007,
  T-R03G1903-020 (partial). — Verified 2026-12-25: theDraftRefusesAMalformedShape added; host-core-r5 exit 0 (170 tests), core-27-r2 and core-26-r2 exit 0 (170 each), type-check-scan-r2 0 slow, docs-r2 exit 0
- [X] T-R03G1903-042 Reach the decoder's D10 synced-contrast refusal (`PendulumTimeglassCurriculum.swift:735`, today
  shadowed by the reason-text check at `:736`) with a direct `PendulumTimeglassCurriculum.contrast` case in
  `PT/CoreTests/PendulumTimeglassCurriculumTests.swift`: on cx-still (3 solutions) take a synchronizing target whose
  first listed toggle leads to another synchronizing schedule (printed; if cx-still has none, a hand level built in
  the test, said so), pass that toggle with the synced reason text and expect nil. The stored tamper set stays at 36.
  Update research D12's outcome. Check: the `host-core-r5`, `core-27-r2`, `core-26-r2`, `type-check-scan-r2` and
  `docs-r2` runs of T-041. Refs: spec D10, contract §Rules, T-R03G1903-018, T-R03G1903-019 (partial). — Verified 2026-12-25: aSynchronizingContrastIsRefused reaches the D10 synced guard on cx-still (-|0, p0 s0, synced:3); host-core-r5 exit 0, core-27-r2/26-r2 exit 0; tamper set 36
