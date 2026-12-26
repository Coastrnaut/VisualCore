# Tasks: R03-G18-03 — Wavefront Weaver: procedural level compiler and authored curriculum

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/curriculum.md](contracts/curriculum.md), [quickstart.md](quickstart.md),
[checklists/curriculum.md](checklists/curriculum.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G18-03 --name <check> -- <command>`, with
  relative paths only (never an absolute or scratchpad path in an argv) and a new name for every run; the names and
  commands are plan.md's "Tests and commands" table. Every run stays under 540 s; a run that nears it is split by
  `--filter` into `<check>-a` and `<check>-b` (whole test classes). Each task names its checks after "Check:".
- **Ticks:** a task is ticked only on a run-check whose recorded `exit=` reads 0, read before the tick (never chained
  after a run-check unread); an agent's report is never evidence. The tick line cites the date, the check name and
  `exit=0`, and states every count exactly as the log prints it (the `documented-decls` count is its
  "public declarations: N" line; a suite count is the "Test run with N tests in M suites" line).
- **Commits:** commit after each task with explicit paths (never `git commit -a`; `tick_task` is given the task's
  paths, since it otherwise commits the whole tree, where `.build-typecheck/` and other gates' checks may sit) and
  no trailers. Push in batches (every gate or about 30 minutes, the owner's CI-capacity rule) after
  `python3 scripts/prepush_scan.py` passes. One code commit:
  - **The curriculum commit** (T-R03G1803-002 … 029): the sources and tests of agents A and B, the probe test, the
    generated resource, the `Package.swift` entry, the digest pin and the ticks, in one commit (as 752f488a5 did for
    R03-G17-03 and 8e5e58387 for R03-G15-03); nothing of it is committed or pushed in between. No VisualCore file
    changes, so there is no lift commit and no API baseline update (spec Q7).
  - **Shared files:** `Package.swift`, `README.md`, `.github/workflows/ci.yml` and `docs/automatedtesting.md` may hold
    other gates' uncommitted hunks (at tasks time `README.md` is modified in the working tree). Before every stage,
    commit or `--update` run touching one, read `git diff -- <file>` and stage only this gate's hunks (`git diff -U0
    -- <file>` cut to the own hunks, then `git apply --cached --unidiff-zero`); never `git add <file>` whole when a
    foreign hunk is present. Other gates' uncommitted sources in `Packages/ExperiencesRound03` are compiled into
    every host run: confirm the package builds (`build`) before a run whose result a tick cites. `.build-typecheck/`
    is git-ignored (`.gitignore:68`) and is never staged.
- **Order:** write the tests before the code they prove; the bootstrap resource and the `Package.swift` entry before
  any install (the curriculum file reads `Bundle.module`).
- **Ownership (one writer per file; shared files with the lead only):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `WW/CoreTests/WavefrontWeaverProbeTests.swift`, the
    generated resource `WW/Core/Resources/WavefrontWeaverCurriculum.json`, `.github/workflows/ci.yml` (only for a
    group-d move), tuning of `WeaveCurriculumManifest.standardShapes`' attempt limits, the digest pin (one line of
    agent B's test file, edited only after installation), `README.md`, `docs/automatedtesting.md`, the spec
    documents, every run, pin, tick and commit.
  - Agent A drafts `WW/Core/WavefrontWeaverCompiler.swift` and `WW/CoreTests/WavefrontWeaverCompilerTests.swift`,
    with the test-side `enum WeaveCompilerFixtures` in that file: `smallManifest(shapes:authored:)` and `smallShapes`
    (the key-disjoint small manifest of research D11), `exhaustedShape` (3 × 3 × 1, pattern "ff", attempts 5),
    `crossBandManifest` (`smallManifest` with authored index 8 replaced by the x-mirrored copy of authored index 2,
    tagged `trio` with its own note; research D11), the counterexample recipe forms `cxPairRecipe`,
    `cxCornerRecipe`, `cxStrandRecipe`, `firstDrafts` (the five first-draft rows of spec "Model predictions"),
    `relabelTwinAny(_:)` (every source permutation allowed by anchors and locks, key the node list) and
    `advanced(seed:draws:)` (a fresh generator after n `next()` calls).
  - Agent B drafts `WW/Core/WavefrontWeaverCurriculum.swift`, `WW/Core/WavefrontWeaverCurriculum+Authored.swift`
    (`standardAuthored`, the 10 recipes of the spec's "Authored recipes" table with its notes) and
    `WW/CoreTests/WavefrontWeaverCurriculumTests.swift`, against the compiler contract.
  - Every agent drafts in a scratchpad copy and never builds, tests, commits or pushes; the lead installs, retests
    every draft and fixes compile errors in place before a task is ticked. The interface between agents is the
    contract: B's types (`WeaveRole`, `WeaveIdea`, `WeaveRecipe`, `WeaveBandShape`, the manifest, the entry, the
    error, the catalog, `keyID`/`keyBudget`, `standardShapes`) for A's compiler; A's internal helpers (`recipe(of:)`,
    `seenKeys(of:)`, `checkAuthored`, `candidate`, `placed`, `varieties`, `draft`, `nodes`, `firstMove`, `probeStart`,
    `probeLevel`, `probe`, `repaired`, `pairSwaps`, `started`) for B's tests and the probe; and A's
    `WeaveCompilerFixtures`, which B's tests and the probe reference and never redefine.
  - An agent's ownership of its files ends at installation (T-021); afterwards the lead edits them, and may narrow
    `standardShapes`' attempt limits at T-024 (never a range).
- **Fixtures (every test deterministic-seeded):** recipes in code by plain initializer calls with typed array
  literals (no nested-closure literals); the standard seed 0x000048bc147bed29 (never changed after the pin); every
  draw from `SeededRandom` with seeds derived by `SeedDerivation` from the fixed test constant 0x5EED1803 (the small
  manifest's seed is `derive(0x5EED_1803, index: 0)`), from the standard seed through the shared filler, or from the
  probe's grounding seeds `derive(0x1803 ^ b, index: k)`; no clock and no system random source anywhere. The
  committed R03-G18-02 counterexample levels `r03-g18-cx-strand` (`WeaveSolverFixtures.cxStrand()`,
  WavefrontWeaverSolverTests.swift:92), `r03-g18-cx-flag` (`.cxFlag()`, :99) and `r03-g18-cx-tight` (`.cxTight()`,
  :106); the new compiler fixtures `r03-g18-cx-pair` and `r03-g18-cx-corner` (spec "Counterexamples", in
  `WeaveCompilerFixtures`); the plain references `WeaveSolverFixtures.plainCount` (:233, every value vector judged by
  `WeaverFixtures.plainJudge`, WavefrontWeaverTestFixtures.swift:280) and `plainNearest` (:257). No placeholder
  levels. Expected numbers come from the spec's model tables (hard: the first drafts with their draw counts, the
  authored values, authored 1's and 8's "ww-key" fingerprints, ww-001's stored fingerprint and line end); generated
  expectations are read from the stored resource, never re-derived from the model; ww-003's line start, ww-082's line
  end, the slot-2 attempts and the model digest are printed comparisons, never assertions. Draw counts are checked by
  generator equality with `advanced(seed:draws:)` (research D15; no counter in production code). Pins follow the
  RECORD rule (spec Q9): the digest pin is read through a non-failing helper that prints `PROBE curriculum-digest
  <value>` and passes while "RECORD", never `WeaverFixtures.checkPin` (WavefrontWeaverTestFixtures.swift:47, which
  records an Issue on "RECORD"); the pair is the first two exit-0 host runs after `resource-write` whose printed
  digests are equal; a failed run keeps its record and the next run takes the next free `-rN`; the T-026 ticks cite
  the first exit-0 run after the pin; the gate is never sealed with "RECORD".
- **Paths:** `WW` is `Packages/ExperiencesRound03/WavefrontWeaver`.
- **Test time:** each test case under 30 s on the host and each new suite at most 60 s in the `ci-mirror-c` log
  (measured, never asserted on CI); each band recompiles in one parameterized case through `compileBand` and one
  generated slot per band through `compileSlot` (research D9); the stored catalog is decoded once per process (`static
  let`); the full `compile` only in the probe test's write path; the CI probe stops each band at 20 accepted (the
  1,000-attempt grounding only under `VC_PROBE_FULL=1`); no soak or long replay run; generation always bounded (8
  repair rounds, 9 solves per attempt, at most 48 key images, solver budget 4,000,000, certificates 65,536, the
  shape's attempts). Test runs go in their own call (`run_in_background` when long), never with a trailing `&`.
- **Device and owner items:** none ([device] and [owner] tags are not used). This feature is pure CPU logic with no
  view, shader or purchase path; no device work is allowed before ImplementationLock-100 (CLAUDE.md rule 5), and no
  step needs a signing, account or store action. Any later device check of these levels belongs to the campaign
  after ImplementationLock-100; renders belong to R03-G18-04/05.
- **Rules for every file:** Swift 6 strict concurrency, `Sendable` values; `///` docs with range, cost and
  determinism on every public declaration; a plain `catch` (never `catch let … as T`) around typed-throws calls;
  loops, not nested literals, for test tables; no e-mail- or UUID-shaped literal, absolute path or denylisted
  ProjectM name; lines at most 120 characters; LF.

## Lessons carried from R03-G17-03 and R03-G16-03 (applied up front)

- **Compile once per process:** a shared static per band; `compile` = concatenation proven on the small manifest.
- **Authored recipes** are checked against moves 1 … 12, their own slack and their band's ideas, never the band shape.
- **Resource bootstrap:** `{}` in the working tree only until the first compile; the `Package.swift` entry is
  committed together with the generated file (one commit, T-002 … T-029).
- **Manifest check order:** "start" before the level build (else `startSolved` hides it), the level's own reason
  code, one "target" reason for `isBoard` and `physicalJudge`, "slack", "idea" before "note".
- **Small manifest and cross-band duplicate:** key-disjoint (size, source count) classes; the copy goes through
  `joinBands` (key `geometryKey`, position (band, index)); rejection counts compared with `attempt` values.
- **Uniqueness proof:** certificate re-check, plain count, plain breadth-first depth and `certify` on all 100.
- **Pin path:** the digest test prints `PROBE curriculum-digest <value>` and passes while "RECORD".
- **Idea gate before duplicate** (R03-G16-03 I1, R03-G17-03 T-047): asserted directly with a recipe that is both
  untaught in its band and already seen (refused `untaught`), besides the copies in their own band (`duplicate`).
- **The probe prints what it promises** (R03-G17-03 T-044): every field named in T-008 appears in each `PROBE band`
  line, and its oracle checks run on the candidate loop's own drafts, never a separately seeded sample.
- **Every rejection reason** (R03-G17-03 T-045) is reached by a named test or recorded unreachable in research
  §Tuning with an asserting test of its argument (T-020); the stored catalog's rejection totals go beside the
  probe's in §Tuning.
- **Every decoder check** (R03-G17-03 T-046): each per-entry check, each of W1 … W6 and each catalog check has its own
  tampered copy (T-018), with the sibling and digest discipline below.
- **Moves equal distances** (R03-G16-03 T-036): the walk length bounds the move count from above, so there is no
  `turnsMismatch`; instead every catalog entry asserts per source turns = ring distance of its phases and steps ≥
  taxicab distance of its cells, and `detour ∈ ideas(level, witness)` exactly when some source's steps exceed it
  (T-013).
- **Text equals code before close** (T-037); README rows say "implemented, close pending" until `record` (T-036).
- **Indices:** band indices 0 … 4 in code, the stored `band` field and the idea introduction; prose bands 1 … 5.
- **CI group time:** group c was 297.5 s locally at R03-G16-03 (`ci-mirror-c-r3`) before Photon Orchard's
  curriculum suites; the new suites are budgeted at 60 s each and the move procedure is ready (T-032).
- **CI:** loops, not nested literals; no `catch let … as` on a typed-throws call; pushes batched.

## Phase 1: Setup

- [X] T-R03G1803-001 (lead) Baseline: `WW/`, `VisualCoreMath` and `VisualCoreSimulation` are unchanged since the
  spec's read commit 62cfe12b2 in the working tree and at HEAD (so `git diff --stat HEAD -- WW` is empty too), and the
  round-three `Package.swift` is unchanged since its last change 752f488a5 (Photon Orchard's `resources` hunk; if
  another gate commits a hunk first, the then-last commit is named and the reason noted). Expected: exit 0, empty
  stat, for each. Check: `--name baseline -- git diff --exit-code --stat 62cfe12b2 --
  Packages/ExperiencesRound03/WavefrontWeaver Packages/VisualCore/Sources/VisualCoreMath
  Packages/VisualCore/Sources/VisualCoreSimulation`; `--name baseline-head -- git diff --exit-code --stat 62cfe12b2
  HEAD -- <same paths>` (HEAD equality; the working-tree form ignores untracked files); `--name baseline-package --
  git diff --exit-code --stat 752f488a5 -- Packages/ExperiencesRound03/Package.swift`. All three run before T-002
  creates the untracked bootstrap resource. Refs: FR-R03G1803-012, SC-R03G1803-008. — Verified 2026-12-25: baseline, baseline-head and baseline-package exit=0 (empty stat for each)

## Phase 2: Foundational — resource bootstrap (lead, working tree only; blocks every install)

- [X] T-R03G1803-002 (lead) Resource bootstrap: `WW/Core/Resources/WavefrontWeaverCurriculum.json` holds `{}` in the
  working tree only, created after T-001; replaced by T-R03G1803-025 and committed only in the curriculum commit.
  Expected: the package resolves and builds with the entry of T-003. Check: `--name host-core-r3` (T-026). Refs:
  FR-R03G1803-010. — Verified 2026-12-25: resource written by resource-write exit=0 (72,707 bytes); host-core-r3 exit=0 (168 tests in 10 suites, first exit-0 run after the pin; build-r2 exit=0)
- [X] T-R03G1803-003 (lead) `Packages/ExperiencesRound03/Package.swift`: `WavefrontWeaverCore` (lines 174-177, today
  `path: "WavefrontWeaver/Core"` and no resources) gains `resources:
  [.copy("Resources/WavefrontWeaverCurriculum.json")]` as `PhotonOrchardCore` has (line 188); no product, target or test
  target added. Committed in the curriculum commit, own hunk only. Expected: `load()` from `Bundle.module` passes on the
  host. Check: `--name host-core-r3` only (tick evidence); `core-27` and `core-26` are T-031's evidence. Refs:
  FR-R03G1803-010, SC-R03G1803-004. — Verified 2026-12-25: Package.swift resources entry for WavefrontWeaverCore; load() from Bundle.module passes in host-core-r3 exit=0 (168 tests in 10 suites, first exit-0 run after the pin; build-r2 exit=0)

## Phase 3: User Story 1 — a complete, ordered catalog of 100 lattices (P1) 🎯 MVP

- [X] T-R03G1803-004 [P] [US1] (agent A) Write tests first in `WW/CoreTests/WavefrontWeaverCompilerTests.swift`,
  part 1, with `enum WeaveCompilerFixtures` (Ownership):
  - **Construction.** For the 10 authored recipes and the five first drafts, `level(from:id:budget:)` gives size,
    λ, sources (start cells and phases), anchored, locked, rocks, targets and forbidden cells exactly and ignores the
    hidden placement; a recipe whose start weaves throws `r3-g18.startSolved`; the internal `build(_:state:id:budget:)`
    builds at any non-weaving state.
  - **First drafts (hard model values).** For each of the five rows of spec "Model predictions" (attempt 0 of
    position 2 per band, from `SeededRandom(seed: derive(derive(S, 20 · band + 2), 0))`): the level seed, the drafted
    size, λ, roles, hidden cells and phases (residues 0 … 11), rocks, targets and forbidden cells; the generator after
    `draft` equals `advanced(seed:draws:)` with 9, 12, 12, 11, 14 draws and after `candidate` with 12, 16, 12, 11, 14;
    the verdict through `candidate` (band index 0 accepted with 2 moves, 0 repairs, line "3,1,0p10"; then
    `outOfBand`, `ambiguous`, `ambiguous`, `ambiguous`). A mismatch is traced to the first differing draw, never
    re-pinned.
  - **Node helper and first move.** On 20 seeded `draft` draws per standard shape (draft i of shape b from
    `SeededRandom(seed: derive(derive(0x5EED_1803, index: UInt64(1 + b)), index: UInt64(i)))`, i 0 … 19): `nodes(size,
    wavelength:state:)` equals `WavefrontWeaverField.readout(probeLevel, s).nodes` for the hidden placement (and the
    competitor when the probe is ambiguous); `firstMove(recipe)` equals `WavefrontWeaverField.moves(probeLevel,
    hidden).first`; the hidden placement is a board of the probe level and `physicalJudge` weaves it; drafts without a
    first move assert `firstMove` and `probeStart` nil and are counted apart.
  - **Generation.** The drafts lie inside the shape (size, λ and pattern from its lists; rock, target and forbidden
    counts within the ranges or stopped short; every target a node and every forbidden cell a non-node of the hidden
    placement; no source, target or forbidden cell on a rock), start = target and the shape's slack; same seed, same
    recipe; `blocked` reached by a 2 × 1 × 1 test shape with pattern "gg" and rocks 1 … 1; `walk` reached by a glider
    in a 2 × 1 × 1 recipe walked 2 … 2 (the second step keeps no move (its only move is the way back), so `walk` is
    nil → `walk`).
  - **Walk and acceptance.** `started` draws the walk length then one draw per step and replays to the start;
    `accept` with a hidden placement that does not weave gives `targetFails`; slack 60 passed directly gives
    `overBudget`; an accepted level's witness target equals the hidden placement and replays with
    `WavefrontWeaverReplay.verify` at budget moves + slack.
  - **Compile.** On the small manifest, `compile` equals the concatenation of its 5 `compileBand` calls with summed
    rejections; ids `ww-001` …; levels rebuilt with id and budget moveCount + slack; worlds and slots; `compileSlot`
    for each generated slot (2 … 19) of band index 0, with the seen set of T-009 (the band's authored keys and the
    earlier slots' geometry keys and "ww-key" fingerprints), equals the compiled entry after `placed` (except index,
    id, world, tier, palette, variety); a slot outside 2 … 19 throws `.shape(band:reason: "position")`; every small
    level has `plainCount` 1.
  Check: `--name host-core-r3 -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  WavefrontWeaverCoreTests`. Refs: FR-R03G1803-001, -002, -004, -005, SC-R03G1803-009. — Verified 2026-12-25: host-core-r3 exit=0 (168 tests in 10 suites, first exit-0 run after the pin; build-r2 exit=0); agent draft installed and retested by the lead
- [X] T-R03G1803-005 [US1] (agent A) Write `WW/Core/WavefrontWeaverCompiler.swift`, part 1, per the contract and spec
  clarify Q2 with its nine details (the single source of the draw order, not restated in code comments beyond a
  reference): `workBudget`, `maxRepairs`, `level(from:id:budget:)`, internal `build`, `copy`, `cells(of:)`, `nodes`
  (research D2: the field's arrival rule through `manhattanDistance`, `CyclicProfile.travelIndex` and
  `RingTurns.wrapped`, every cell, rocks included), `draft` (steps 1 … 5; phases `RingTurns.wrapped(−(12 / λ) · d,
  count: 12)`; `blocked`), `generate` (draft + twin test), `started` (research D6: `int(walk)`, `PuzzleWalk.walk` over
  `WavefrontWeaverPuzzle(level: probeLevel)` from the hidden placement, `PuzzleReplay.replayed`; nil → `walk`),
  `accept` through `CurriculumAcceptance.accept` (research D7: `physicalJudge` first, `targetFails`; a thrown
  `WeaveSolverError` → `invalidLevel`; `stranded` refused before the shared call; summary of spec Q4,
  `largestBudget` 60, `replays` on `rebudgeted(level, budget: moves + slack)` with the flag kept; the internal
  `accept(…budget:)` takes the solver budget), `candidate` with the reasons in spec clarify Q2's order, bands through
  `CurriculumBandAssembly.assemble`, `finalEntries` with ids `CurriculumText.levelID(prefix: "ww", index:)`, world
  index / 10 + 1, tier = world, slot, attempt, palette and variety from `LevelVarietyPlanner.planCurriculum` (scope
  "r03-g18", bands 5, perBand 20; the contract's palettes and ranges), `compile` = `compile(_:onBand:)` with a no-op
  through `joinBands` (key `geometryKey`, position (band, index)), `compileDetailed`, `compileBand`, `compileSlot`
  through `CurriculumBandFiller.fillOne`, `placed`, `varieties`. `///` docs and a file header as R03-G17-03's.
  Expected: T-004 passes. Check: `--name host-core-r3` (argv as T-004; `///` docs proven by `documented-decls`,
  T-027). Refs: FR-R03G1803-002, -004, -005, -009, -010, -012. — Verified 2026-12-25: host-core-r3 exit=0 (168 tests in 10 suites, first exit-0 run after the pin; build-r2 exit=0); agent draft installed and retested by the lead
- [X] T-R03G1803-006 [P] [US1] (agent B) Write tests first in `WW/CoreTests/WavefrontWeaverCurriculumTests.swift`,
  catalog part, working from the loaded resource (decoded once per process): 100 entries, 20 per band, band = index /
  20, ids `ww-001` … `ww-100`, world index / 10 + 1, tier = world (SC-R03G1803-001); every witness verifies with
  `WavefrontWeaverReplay.verify`, and its `actions(for:in:)` (which already end with the commit action; no second
  commit is appended) applied to a `WavefrontWeaverPlay` give `solved` with moveCount = moves.count ≤ budget ≤ 60;
  every generated entry's moves lie in its band's range and authored ones in 1 … 12; palette and variety equal
  `planCurriculum` for the standard seed (FR-R03G1803-011). Fixture: the stored resource, standard seed. Check: `--name
  host-core-r3` (argv as T-004). Refs: FR-R03G1803-001, -005, -011, SC-R03G1803-001. — Verified 2026-12-25: host-core-r3 exit=0 (168 tests in 10 suites, first exit-0 run after the pin; build-r2 exit=0); agent draft installed and retested by the lead
- [X] T-R03G1803-007 [US1] (agent B) Write `WW/Core/WavefrontWeaverCurriculum.swift`, part 1: `WeaveRole` (`isAnchored`,
  `isLocked`), `WeaveIdea`, `WeaveRecipe`, `WeaveBandShape`, `WeaveCurriculumManifest` (constants `perBand` 20,
  `authoredPerBand` 2, `bandCount` 5, `maxNoteLength` 80, `maxIDLength` 64; `standard` with id "wavefront-weaver",
  seed 0x0000_48bc_147b_ed29, the spec's band table with names "first-ripple", "stepping-stones", "two-voices",
  "deep-water", "full-chorus" and attempts 2,000, `standardAuthored`), the internal `keyID` "ww-key", `keyBudget` 60,
  `standardSeed`, `standardIdeas`, `standardShapes`, `moveBounds` 1 … 12, `slackBounds` 0 … 10;
  `WeaveCurriculumEntry` (with `slot`, `attempt`, `repairs`, the required `contrast`), `WeaveCurriculumError` (reason
  code `r3-g18.curriculum`, `CurriculumFillFailure`, `CurriculumStoreFailure`), `WavefrontWeaverCurriculum` init,
  `schema` 1, `resourceName`, `idPrefix`, `digestLine`, `world(of:)`, `band(of:)`, `isAuthored(_:)`, `witness(_:)`.
  `///` docs. Expected: T-006 passes. Check: `--name host-core-r3` (argv as T-004; `///` docs by `documented-decls`,
  T-027). Refs: FR-R03G1803-001, -003, -011. — Verified 2026-12-25: host-core-r3 exit=0 (168 tests in 10 suites, first exit-0 run after the pin; build-r2 exit=0); agent draft installed and retested by the lead
- [X] T-R03G1803-008 (lead) Probe: `WW/CoreTests/WavefrontWeaverProbeTests.swift` (research D16), one parameterized
  case per standard band (0 … 4), attempt k from `SeededRandom(seed: derive(0x1803 ^ UInt64(b), index: UInt64(k)))`,
  empty seen set. Default (CI and every `host-core*` run): until 20 accepted or 1,000 attempts; `VC_PROBE_FULL=1`:
  exactly 1,000 attempts. Each attempt runs `candidate` and, on an equal copy of its generator, the same stages one by
  one (`generate`, `repaired`, `started`, the level, `accept`, ideas), asserting both give the same reason or the same
  accepted value, so every oracle check runs on the candidate loop's own drafts: the pair rule against
  `relabelTwinAny`, `nodes` against `readout(probeLevel, …).nodes` (hidden placement, and the competitor when
  ambiguous), `firstMove` against the field's first listed move, the hidden placement still woven after the repair,
  and for each accepted level moves ≤ the drawn walk length and the per-source distance rule of T-013. As each band
  finishes it prints one line, band index first: `PROBE band <b> <name> attempts=… accepted=… rejected=[<reason>:<n>
  …] moves=[<n>:<count> …] median=… repairs=[<n>:<count> …] repairsMax=… workMedian=… workMax=… certificateMax=…
  drafts=… twinChecked=… nodesChecked=… firstMoveChecked=… walkChecked=… keyImages=… keySeconds=… seconds=…`, with the
  model's figure beside it (`model=` the 1,000-attempt row or the until-20 attempts 28, 73, 78, 165, 545). It
  asserts only that every band accepts at least one candidate and that every oracle agrees; no wall-clock assertion.
  `writeCurriculum` compiles the standard manifest through `compile(_:onBand:)`, printing `PROBE compile band <b>
  seconds=<s> attempts=… rejections=[…]` after each band; then prints `PROBE curriculum-digest <value>`, `PROBE
  curriculum-model-digest equal` or `differ` against
  83abe76942f8313043aef586c03df96ee8e4482930667427f51567ae0dc69842, every digest line as `PROBE curriculum-line
  <index> <line>` (0-based index), the slot-2 attempts, ww-003's line start and ww-082's line end beside the model's,
  the entry count, the rejection totals and the byte count; it writes `WW/Core/Resources/WavefrontWeaverCurriculum.json`
  when `VC_WRITE_CURRICULUM` is set ("1" names the module resource, as `PhotonOrchardProbeTests.swift`), else does
  nothing. Check: `--name probe -- env VC_PROBE_FULL=1 timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter WavefrontWeaverProbeTests`. Refs: FR-R03G1803-003, -004, SC-R03G1803-009. — Verified 2026-12-25: probe exit=0 (CI mode, 8.6 s, attempts 28/73/78/165/545 = model); every promised field printed; oracles on the loop's own drafts agree

## Phase 4: User Story 2 — the same catalog everywhere (P1)

- [X] T-R03G1803-009 [P] [US2] (agent B) Write tests in `WW/CoreTests/WavefrontWeaverCurriculumTests.swift`, resource
  part: the digest of `load()` equals a pinned constant; while the pin reads "RECORD" the non-failing helper prints
  `PROBE curriculum-digest <value>` and passes (as PhotonOrchardCurriculumTests.swift:893-900; never
  `WeaverFixtures.checkPin`); hard model values: authored 1's "ww-key" level (budget 60) fingerprint begins
  `35eaada716dc60ffed7c`, authored 8's `65a704ee12e564980658`, ww-001's stored fingerprint begins
  `92ba12905b07cc131bc4` and its digest line ends " 1 0,0,0p10"; printed, not asserted (`PROBE curriculum-model …`):
  ww-003's line start against `be0cf6f8f0058b3449ce`, ww-082's line end against " 8 1,1,1p10;3,3,0p0;0,3,0p2", the
  slot-2 attempts against 0, 1, 3, 4, 3; band indices 0 … 4 (one parameterized case each, printing `PROBE
  curriculum-compile-seconds <s> band <b>`): the fresh `compileBand` encodes equal to the resource's entries; one
  fixed generated slot per band: `compileSlot` with the band's authored keys and the stored earlier slots' geometry
  keys and "ww-key" fingerprints as the seen set equals the stored entry field by field after `placed` (except index,
  id, world, tier, palette, variety); `encoded()` → `decode` round trip byte-equal; compiling band index 0 twice gives
  equal bytes; band index 0 of a manifest with seed + 1 changes at least one of its 18 generated levels and keeps its
  2 authored ones (SC-R03G1803-004, US2 scenario 2). Check: `--name host-core-r3` (argv as T-004). Refs:
  FR-R03G1803-002, -010, SC-R03G1803-004. — Verified 2026-12-25: host-core-r3 exit=0 (168 tests in 10 suites, first exit-0 run after the pin; build-r2 exit=0); agent draft installed and retested by the lead
- [X] T-R03G1803-010 [US2] (agent B) Write `WW/Core/WavefrontWeaverCurriculum.swift`, part 2: `digest` through
  `CurriculumText.catalogDigest` over id "wavefront-weaver" and lines `<fingerprint> <moveCount> <target.line>`;
  `encoded()` and `decode` through `CurriculumDocument` (schema 1, the entry keys of spec Q8, seed as 16 lowercase hex
  digits, `CanonicalJSON.encoder` plus one LF; `StoredEntry`, `StoredMove` with unkeyed rows ["s<k>", "move", axis]
  or ["s<k>", "turn", ±1], `StoredContrast` required (W6), `StoredTarget`); `load()` from `Bundle.module` through
  `CurriculumText.resourceData` and `decodeCatalog`; every decode refusal of spec "Stored catalog refusals" in its
  order (document level; per entry checks 1 … 9 with W1 … W5 in checks 3 … 7; `isBoard` as the instance method
  `WavefrontWeaverPuzzle(level:).isBoard(_:)`; W3 by pair legality alone, no node set; W4 against
  `WavefrontWeaverPuzzle.moves(in:)`), then `checkPositions` (entry count 100, positions, bands, authored flags, idea
  and note presence), last `digest`. Expected: T-009 and T-018's decode cases pass. Check: `--name host-core-r3` (argv
  as T-004; `///` docs by `documented-decls`, T-027). Refs: FR-R03G1803-010. — Verified 2026-12-25: host-core-r3 exit=0 (168 tests in 10 suites, first exit-0 run after the pin; build-r2 exit=0); agent draft installed and retested by the lead

## Phase 5: User Story 3 — each lattice unique, reachable, proven and fair (P1)

- [X] T-R03G1803-011 [P] [US3] (agent A) Write tests in `WW/CoreTests/WavefrontWeaverCompilerTests.swift`, proof
  part:
  - Counterexample 1 (`cxPair`): solve `solved` with 2 solutions, 1 move (s0 Y), enumeration work 28, 4 states,
    certificate 25 entries, contrast s0 x `unwoven:0:`; as a recipe `twin` returns the (0, 1) swap and
    `generate`/`checkAuthored` refuse `twin` before any probe; carried on, `probe` counts 2, the competitor is the
    relabeling, `repair` returns nil and the candidate is `ambiguous`.
  - Counterexample 2 (`cxCorner`): solve `solved` with 16 solutions, 6 moves (s0 x ×3, s0 y ×3), work 209, 82 states,
    certificate 192, contrast s0 X `unwoven:0:`; as a recipe `twin` is nil, `probe` counts 16, the competitor is
    (1,0,0) p7 with the hidden node set, `repair` returns nil with Most T 8 and Most F 8, and the candidate is
    `ambiguous` in every band index 0 … 4.
  - Counterexample 3: `cxStrand` solves `stranded(solutionCount: 1, reachable: 1, work: 5)` with a 3-entry certificate
    and `accept` refuses `stranded`; as a recipe (hidden (2,0,0) p0) the candidate is `frozen`; `cxFlag` solves in 1
    turn (s0 −1, count 1, work 16, certificate 12, `contradictsFlag`) and is `unverified`, the same data unflagged is
    accepted with moves 1 … 12 and slack 4; `cxTight` (4 turns s0 +1, work 21) is `unverified` through `accept(cxTight,
    target: (0,0,0) p4, moves: 1...12, slack: -1)` (the replay at its own budget 3) and `outOfBand` at budget 60 against
    moves 1 … 2.
  - The pair rule: `twin(recipe) == nil` exactly when `relabelTwinAny(recipe) == nil` on the 20 seeded drafts per
    standard shape of T-004 and on the exhausted shape's drafts ("ff": every draft a twin, `generate` returns `twin`).
  - `repair`: its nil paths (a competitor that is not a full state of the recipe or equals the hidden placement; both
    limits reached; no separating cell: cx-corner); one fixed recipe per path, its seed written in the test (the first
    probe-seed draft of band index 0 that one repair round fixes by a target, and the first of band index 2 that a
    forbidden-cell repair fixes), the cell the first separating one in index order, appended at the end, the hidden
    placement still woven and the competitor no longer.
  - Key: every key image of authored 8 (4 × 4 × 2, 16 symmetries) built as a level keeps 1 solution and 5 moves;
    `geometryKey` equal under an x mirror, an x↔y swap, a layer flip and a relisting of sources and cells of 5
    catalog-like recipes; a change of one cell, phase, role or λ changes it; a 4 × 3 × 1 recipe keys over 8 images and
    a 3 × 3 × 3 one over 48.
  Check: `--name host-core-r3` (argv as T-004). Refs: FR-R03G1803-004, -005, -006, -007, SC-R03G1803-003, -007, -009. — Verified 2026-12-25: host-core-r3 exit=0 (168 tests in 10 suites, first exit-0 run after the pin; build-r2 exit=0); agent draft installed and retested by the lead
- [X] T-R03G1803-012 [US3] (agent A) Write `WW/Core/WavefrontWeaverCompiler.swift`, part 2: `twin` and `pairSwaps`
  (research D3: pairs i < j lexicographic, legal when both movable and both tunable or of equal phase, through
  `CurriculumIdeas.firstTwin` with the node list over every cell as key), `firstMove`, `probeStart`, `probeLevel`,
  `probe` (research D4 and spec Q2 step 7: `frozen`, `invalidLevel` for a refused probe level or a thrown solve,
  `settled`, `ambiguous(goal:solutions:)`, `uncertified`, `targetFails`, `unsolvable`, `undecided`), `repair`
  (research D5), the internal `repaired(_:mostTargets:mostForbidden:maxRounds:)` through `CurriculumRepair.repaired`
  with the competitor of `CurriculumDraw.competitor` read back by `WavefrontWeaverField.state(probeLevel, values:)`,
  `goal`, `geometryKey` and `keyImage` (research D8: `CanonicalJSON.leastFingerprint` over every
  `LatticeSymmetry.symmetries(of:)` image, cells through `image(of:in:)`, phases, roles and λ unmapped, rows sorted;
  unwrapped with `?? CanonicalJSON.fingerprint(identity image)`, no force unwrap), the seen check on geometry key and
  "ww-key" fingerprint at budget 60, `checkAuthored` (twin, repaired with 0 rounds, the "ww-key" level, acceptance
  with moves 1 … 12 and the recipe's slack, idea, seen; refusals `recipe(index:reason:)`), `recipe(of:)`,
  `seenKeys(of:)`. Expected: T-011 and T-013 pass. Check: `--name host-core-r3` (argv as T-004). Refs:
  FR-R03G1803-004, -007, -012. — Verified 2026-12-25: host-core-r3 exit=0 (168 tests in 10 suites, first exit-0 run after the pin; build-r2 exit=0); agent draft installed and retested by the lead
- [X] T-R03G1803-013 [P] [US3] (agent B) Write tests in `WW/CoreTests/WavefrontWeaverCurriculumTests.swift`, uniqueness
  part (one parameterized case per band): every level's fresh solve is `solved` with solution count 1, the stored moves
  and target, a certificate that `WavefrontWeaverReplay.verifyCertificate` re-checks to 1, the stored contrast (the
  target's first listed move with its judgement) and moves in its band's range (authored: 1 … 12);
  `WeaveSolverFixtures.plainCount(level)` is 1 and `plainNearest(level).depth` equals the move count;
  `PuzzleValidator.certify` of a `PuzzleLevel<WavefrontWeaverPuzzle>` with the stored moves, uniqueness `.goal` and
  `FairnessBudget(minLength: 1, maxLength: moveCount, maxBranching: 32, nodeBudget: FairnessBudget.maxNodes)` is
  `.valid` with `solvedStates == 1` and `shortest == moveCount`; the hidden placement weaves, has no legal pair swap and
  no `relabelTwinAny` twin; `nodes` equals `readout(level, target).nodes` and `firstMove(recipe(of:))` equals
  `moves(level, target).first`; per source the witness turns equal `RingTurns.distance(from: start phase, to: hidden
  phase, count: 12)` and its steps are at least the taxicab distance of its start and hidden cells, and `detour ∈
  ideas(level, witness)` exactly when some source's steps exceed it, and each generated entry's moves are at most its
  band's walk upper bound; 100 distinct "ww-key" fingerprints, stored fingerprints and geometry keys; authored 8 and its
  x-mirrored (permutation (0, 1, 2), reversals (1, 0, 0)), x↔y-swapped (permutation (1, 0, 2), no reversal),
  layer-flipped (reversals (0, 0, 1)), relisted (sources, rocks, targets and forbidden cells in reverse order) and
  all-four copies (as `.autonomy/private/lead-scripts/g1803/cx.py`): one `geometryKey`, 6 pairwise different "ww-key"
  `fingerprint`s, 1 solution and 5 moves each, each copy refused `.recipe(index:reason: "duplicate")` by `checkAuthored`
  in band index 3 with a seen set holding authored 8's keys (`seenKeys(of:)`) and `.recipe(index:reason: "untaught")` in
  band index 1 (SC-R03G1803-003). Check: `--name host-core-r3` (argv as T-004). Refs: FR-R03G1803-005, -006, -007,
  SC-R03G1803-002, -003, -009. — Verified 2026-12-25: host-core-r3 exit=0 (168 tests in 10 suites, first exit-0 run after the pin; build-r2 exit=0); agent draft installed and retested by the lead

## Phase 6: User Story 4 — an authored teaching sequence (P2)

- [X] T-R03G1803-014 [P] [US4] (agent B) Write tests in `WW/CoreTests/WavefrontWeaverCurriculumTests.swift`, teaching
  part: the first 2 entries of each band are the authored recipes in order with their ideas (`tune`, `slide`, `rock`,
  `detour`, `shadow`, `duet`, `depth`, `beacon`, `trio`, `stride`) and the spec's notes verbatim; each authored entry's
  moves (1, 2, 3, 4, 3, 3, 5, 5, 7, 8), budgets (5, 6, 7, 8, 6, 6, 8, 8, 9, 10), witnesses and contrasts (the spec
  table), work (16, 19, 20, 21, 24, 45, 45, 57, 743, 433) and certificate size (12, 12, 12, 12, 16, 23, 24, 32, 65, 59)
  equal the spec; for every level each idea it uses was introduced at or before its band (SC-R03G1803-005); within
  each band the generated moves never decrease and the medians of the 18 generated levels rise strictly from band
  index 0 to 4 (SC-R03G1803-006; model 2, 3, 4, 5, 7). Check: `--name host-core-r3` (argv as T-004). Refs:
  FR-R03G1803-008, SC-R03G1803-005, -006. — Verified 2026-12-25: host-core-r3 exit=0 (168 tests in 10 suites, first exit-0 run after the pin; build-r2 exit=0); agent draft installed and retested by the lead
- [X] T-R03G1803-015 [P] [US4] (agent B) Write `WW/Core/WavefrontWeaverCurriculum+Authored.swift`: the internal static
  `WeaveCurriculumManifest.standardAuthored` with the 10 recipes of the spec table in order (size; λ; anchored and
  locked from the roles; rocks, targets and forbidden cells; target and start as `WeaveState` from `GridPoint` lists
  and phases; slack = budget − moves: 4, 4, 4, 4, 3, 3, 3, 3, 2, 2), ideas in table order and the spec's 10 notes
  verbatim (each at most 80 characters); explicit types and plain initializer calls (no nested-closure literals).
  `///` docs. Expected: T-014 passes and `checkAuthored` accepts all 10 with 0 repair rounds. Check: `--name
  host-core-r3` (argv as T-004). Refs: FR-R03G1803-008. — Verified 2026-12-25: host-core-r3 exit=0 (168 tests in 10 suites, first exit-0 run after the pin; build-r2 exit=0); agent draft installed and retested by the lead
- [X] T-R03G1803-016 [P] [US4] (agent A) Write tests in `WW/CoreTests/WavefrontWeaverCompilerTests.swift`, ideas part:
  one fixed level per idea gives exactly the ideas of spec §Ideas, the expected sets written out in the test (`tune` a
  witness turn: authored 1; `slide` a witness move: authored 2; `rock`: authored 3; `detour` counts "move" rows only,
  turns not counted: authored 4 (4 steps for a distance of 2), while a free source that only turns and steps its taxicab
  distance has no `detour`; `shadow`: authored 5; `duet` 2 non-beacon sources: authored 6, and not for authored 8's
  beacon and glider; `depth` z ≥ 2: authored 7; `beacon`: authored 8; `trio`: authored 9; `stride` λ below 12: authored
  10); authored 7 (`depth`) checked as band index 1's first authored recipe is refused `.recipe(index: 2, reason:
  "untaught")` by `checkAuthored`; idea gate before duplicate: authored 8 checked in band index 1 with a seen set
  already holding its own keys (`seenKeys(of:)`), so it is both untaught and seen, is refused `untaught`, not
  `duplicate`. Check: `--name host-core-r3` (argv as T-004). Refs: FR-R03G1803-008, SC-R03G1803-003. — Verified 2026-12-25: host-core-r3 exit=0 (168 tests in 10 suites, first exit-0 run after the pin; build-r2 exit=0); agent draft installed and retested by the lead
- [X] T-R03G1803-017 [US4] (agent A) Write `WW/Core/WavefrontWeaverCompiler.swift`, part 3: `ideas(_:witness:)` per
  spec §Ideas and the contract; `introduction(of:)` with band indices 0, 0, 1, 1, 2, 2, 3, 3, 4, 4; the `untaught`
  gate through `CurriculumIdeas.isTaught`, run after acceptance and before the duplicate check. Expected: T-016
  passes. Check: `--name host-core-r3` (argv as T-004). Refs: FR-R03G1803-008. — Verified 2026-12-25: host-core-r3 exit=0 (168 tests in 10 suites, first exit-0 run after the pin; build-r2 exit=0); agent draft installed and retested by the lead

## Phase 7: User Story 5 — refusals and reports (P2)

- [X] T-R03G1803-018 [P] [US5] (agent B) Write tests in `WW/CoreTests/WavefrontWeaverCurriculumTests.swift`, refusal
  part, each with reason code `r3-g18.curriculum` and the first bad value:
  - Manifest: id "Wavefront Weaver" (`manifest("id")`), 4 shapes (`shapes`), 9 recipes (`authored`), one shape per
    field (`name`, `sizes`, `wavelengths` (5), `patterns` ([beacon]), `rocks`, `targets`, `forbidden`, `mostTargets`,
    `mostForbidden`, `walk` (0 … 3), `moves` (1 … 4 with walk 1 … 3), `slack`, `attempts`), and the recipe reasons
    with the contract's inputs: authored 1 with start (0,0,0) p10 → "start"; authored 1 with a rock on (2,0,0) →
    "r3-g18.cells"; the cx-corner recipe with start (1,0,0) p7 → "r3-g18.startSolved"; authored 1 with target phase 12,
    authored 3 with target phase 10 and authored 1 with target phase 9 → "target"; authored 1 with slack 11 →
    "slack"; idea nil → "idea"; a note of 81 characters → "note".
  - Compilation: the manifest whose authored index 0 is the cx-pair recipe compiles to `recipe(index: 0, reason:
    "twin")` before any solve (US5 scenario 3); `compile` of the small manifest with the exhausted shape at band index
    0 (`WeaveCompilerFixtures`) throws and returns no partial catalog (only this; the counts are agent A's T-020 case).
  - Decoder, one tampered copy each (37 cases): document level — unreadable bytes, a missing schema, schema 2
    (`schema(2)`), an entry without `contrast` (W6), a noncanonical seed; per entry — a level `decode` refuses, a level
    id other than ww-NNN, an unknown idea, a row naming "s9", a kind other than "move"/"turn", axis 6, turn 2, W1 a
    "move" row of an anchored source and a "turn" row of a locked source, a move count other than the rows', a target
    that is no board, W2 a target that does not weave (a dial's hidden phase + 1 mod 12, on the first entry with a
    dial), W3 a target with a legal pair swap (the first entry with two movable locked sources of different hidden
    phases whose source 0 is movable — model ww-052 — with both removed from the level's `locked`; its sibling removes
    only the higher-indexed one and decodes; if the Swift catalog has no such entry, the first "gd"/"dg" entry with the
    dial removed from `anchored` and the glider from `locked`, sibling the glider unlocked only), a contrast row failing
    check 3, a contrast reason other than the judgement's text, W4 a contrast that is another legal move with its own
    judgement, slot 20, attempt −1, repairs −1, W5 repairs 9, solution count 2, a level budget of moveCount − 1 on the
    first entry whose moveCount ≥ 2 (as `r03-g18-cx-tight`; its sibling, the same entry rebuilt with its own budget,
    decodes), the `certifiedImpossible` flag set (as `r03-g18-cx-flag`), a world other than index / 10 + 1, a tier other
    than the world; catalog level — 99 entries, an entry out of position, a band other than index / 20, an `authored`
    flag out of place, an idea on a generated entry, a note missing on an authored entry, a changed digest (`digest`).
    Every case but `schema(2)` and `digest` is `resource`; each copy has its digest recomputed (except the digest case)
    and differs from the stored bytes only in the intended field and the digest, and its untampered sibling, rebuilt by
    the same path without the edit, decodes (so the refusal is that check's).
  - Seeds 0 and `UInt64.max` compile band index 0.
  Check: `--name host-core-r3` (argv as T-004). Refs: FR-R03G1803-003, -009, -010, -012, SC-R03G1803-007. — Verified 2026-12-25: host-core-r3 exit=0 (168 tests in 10 suites, first exit-0 run after the pin; build-r2 exit=0); agent draft installed and retested by the lead
- [X] T-R03G1803-019 [US5] (agent B) Write `WW/Core/WavefrontWeaverCurriculum.swift`, part 3: the manifest
  initializer's checks in the contract's order through `CurriculumManifestCheck.validate` (`shapeProblem` with the
  13 single-field tests, `recipeProblem` with start, level, target, slack, idea, note). Expected: T-018's manifest cases
  pass. Check: `--name host-core-r3` (argv as T-004). Refs: FR-R03G1803-003, -012. — Verified 2026-12-25: host-core-r3 exit=0 (168 tests in 10 suites, first exit-0 run after the pin; build-r2 exit=0); agent draft installed and retested by the lead
- [X] T-R03G1803-020 [P] [US5] (agent A) Write tests in `WW/CoreTests/WavefrontWeaverCompilerTests.swift`, report
  part:
  - The rejection counts of a small-manifest band sum to the generated entries' `attempt` values; every key is one of
    the named reasons of spec clarify Q2.
  - The exhausted small band (`WeaveCompilerFixtures.exhaustedShape`) `compileBand` throws `.exhausted(band: 0,
    level: 2, rejections: ["twin": 5])` (this case is the counts' only test).
  - The cross-band duplicate (research D11, `crossBandManifest`): the x-mirrored copy of authored index 2 tagged
    `trio` with its own note at authored index 8; its `geometryKey` equals the source's, its "ww-key" fingerprint
    differs, it passes `checkAuthored` in band index 4 with 3 moves, and `compile` throws `.exhausted(band: 4, level:
    80, rejections: ["duplicate": 1])` from `joinBands`.
  - Every reason of spec clarify Q2's list, one named case each: `blocked`, `walk` (T-004 shapes); `twin` (cx-pair, and
    `generate` on the exhausted shape); `frozen` (cx-strand recipe); the probe's `invalidLevel` for a refused probe
    level (3 × 1 × 1 dial at (0,0,0) p10, rock (2,0,0), target (2,0,0): `r3-g18.cells`) and for a thrown solve (3 × 1 ×
    1 glider hidden at (0,0,0) p10 with a rock at (0,0,0), target (2,0,0); probe start (1,0,0) does not weave), and
    assert directly that `WavefrontWeaverSolver.solve(probeLevel(recipe), start: recipe.target)` throws
    `.start("board")` (WavefrontWeaverSolver.swift:178); the probe's `targetFails` (3 × 1 × 1, λ 12, dial at (0,0,0),
    target (1,0,0), hidden phase 0 (phase 11 weaves; probe start phase 1)) and `unsolvable` (the same with targets
    (1,0,0), (2,0,0)); `ambiguous` (cx-corner); the start's `invalidLevel` (band index 2, `SeededRandom(seed:
    derive(0x1803 ^ 2, index: 8))`, the model's first such attempt; the test runs the stages one by one — `generate`,
    `repaired`, `started`, then `level(from:id:budget:)` throws `.startSolved` — and asserts `candidate` gives
    `invalidLevel`; if the Swift probe disagrees, the lead substitutes the first k its `PROBE band 2` trace shows and
    records the change in research §Tuning); acceptance's pre-check `targetFails` (T-004), `invalidLevel` (the internal
    `accept(…budget: 0)`, solver `.budget(0)`), `stranded` (cx-strand), `undecided` (`accept(…budget: 1)` on cx-corner),
    with `solve(level, budget: 0)` throwing `.budget(0)` and `solve(level, budget: 1) == .undecided(work: 1)` asserted
    directly, `ambiguous` (cx-corner at its hidden target), `outOfBand` and `unverified` (cx-tight, cx-flag),
    `overBudget` (slack 60); `untaught` and `duplicate` (T-013, T-016). Unreachable reasons each get an asserting test
    of their argument, named in research §Tuning by the lead (T-036): `trivial` (a level at a woven start throws
    `startSolved`), the probe's `uncertified` and `undecided` and acceptance's `uncertified` (per standard shape the
    largest placement space P = ∏ `domainSizes` over its sizes and patterns, at most 6,912, bounds the enumeration nodes
    and the certificate entries by 1 + Σₖ ∏ᵢ≤ₖ dᵢ ≤ 2 · P + 1 = 13,825 < 65,536 ≤ 4,000,000; asserted by computing P for
    every (size, pattern) of `standardShapes`; the probe's printed `workMax` and `certificateMax` over all drafts go
    beside it in §Tuning), the shared verdicts `unsolvable` and `targetFails` (an accepted hidden placement weaves, and
    a unique witness has it as target), `noContrast` (every catalog entry carries a contrast).
  Check: `--name host-core-r3` (argv as T-004). Refs: FR-R03G1803-007, -009, SC-R03G1803-007. — Verified 2026-12-25: host-core-r3 exit=0 (168 tests in 10 suites, first exit-0 run after the pin; build-r2 exit=0); agent draft installed and retested by the lead

## Phase 8: Integration — install, probe, tuning, resource and pin

- [X] T-R03G1803-021 (lead) Install the drafts of agents A and B beside the probe test; scan them for e-mail- or
  UUID-shaped literals, absolute paths and denylisted names; build; fix compile errors in place (recorded in the task
  line). Read `git status --short Packages/ExperiencesRound03` first: other gates' uncommitted sources there are
  compiled too, and must build before any cited run. Expected: exit 0. Check: `--name build -- timeout 540 swift
  build --package-path Packages/ExperiencesRound03 --build-tests`. Refs: FR-R03G1803-012. — Verified 2026-12-25: build exit=1 (two adapter lines in the curriculum tests named agent A's fixtures wrongly: cxPairRecipe is a static let, relabelTwinAny returns [Int]?); fixed in place; build-r2 exit=0
- [X] T-R03G1803-022 (lead) Diagnostic, never sealing: with the bootstrap `{}` resource, every Wavefront Weaver test
  but the suite that reads the resource passes (the default probe included). Check: `--name host-bootstrap -- timeout
  540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverCoreTests --skip
  WavefrontWeaverCurriculumTests`. Refs: FR-R03G1803-012. — Verified 2026-12-25: host-bootstrap-r2 exit=0 (139 tests in 9 suites; argv as the task; the first host-bootstrap used a different filter and is not cited)
- [X] T-R03G1803-023 (lead) Run the 1,000-attempt grounding (T-008); record per band in research §Tuning the Swift
  attempts, acceptances, rejections by reason, move counts and median, repair rounds, work median and maximum,
  largest certificate, drafts and oracle checks, key images and key seconds and seconds beside the model's table, and
  read the move medians of band indices 0 … 4 before `resource-write` (model 2, 3, 4, 5, 7 for the catalog).
  Expected: every band accepts; every oracle agrees on every draft; no reason outside the named list. Check: `--name
  probe -- env VC_PROBE_FULL=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  WavefrontWeaverProbeTests`. Refs: FR-R03G1803-003, SC-R03G1803-009. — Verified 2026-12-25: probe-full exit=0 (VC_PROBE_FULL=1; named probe-full because the name probe was used by the CI-mode run); every band accepts (537/372/333/127/45 of 1,000), every oracle agrees, no reason outside the list; research §Tuning filled
- [X] T-R03G1803-024 (lead) Tuning: where a band is exhausted or a test case nears 30 s, change the attempt limit or
  narrow the shape (never widen a range), update the spec band table and §Tuning, rerun as `probe-r2`. Expected: no
  change needed (model: band index 4 fills in 343 attempts against 2,000 per slot), or each change recorded with its
  figure. Check: `--name probe-r2` (only after a change; argv as T-023). Refs: FR-R03G1803-001, -003, -009. — Verified 2026-12-25: no tuning change needed (band index 4 fills in 343 attempts of 2,000 per slot; largest case under 30 s); probe-r2 not run
- [X] T-R03G1803-025 (lead) Generate the resource, then two host runs with the "RECORD" pin; both print the same `PROBE
  curriculum-digest <value>` line (compared from the two logs) and exit 0 (the pair is the first two exit-0 runs with
  equal digests). From the `resource-write` log record in §Tuning the per-band seconds, the byte count (under 1 MB),
  the rejection totals, the slot-2 attempts and `equal` or `differ`; on `differ`, diff the `PROBE curriculum-line`
  lines with `entries[i].line` of `.autonomy/private/lead-scripts/g1803/catalog.json`, trace the first differing line
  to its first differing draw and record it in research D13 (a planning finding; the catalog is never changed to
  match the model and the model digest is never pinned). Check: `--name resource-write -- env VC_WRITE_CURRICULUM=1
  timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverProbeTests/writeCurriculum`;
  `--name host-core -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  WavefrontWeaverCoreTests`; `--name host-core-r2` (same argv). Refs: FR-R03G1803-002, -010, SC-R03G1803-004. — Verified 2026-12-25: resource-write exit=0 (digest equal to the model 83abe769…, 72,707 bytes, slot-2 attempts equal); host-core and host-core-r2 exit=0 with the same PROBE curriculum-digest
- [X] T-R03G1803-026 (lead) Pin the agreed digest in `WavefrontWeaverCurriculumTests.swift` (replacing "RECORD"); run
  `host-core-r3` (the next free `-rN` if earlier runs failed); every R03-G18-01/02 suite passes with its pins unchanged;
  tick T-002 … T-026 in the curriculum commit, each citing its own Check run(s) and `exit=0`; the `host-core*` tasks
  cite the first exit-0 run after the pin (each tick read against `exit=0`); run T-027, T-028 and T-029 on the working
  tree; then the curriculum commit (`Package.swift` own hunk only): the resource, `Package.swift`, the three source
  files, the two agent test files, the probe test, research §Tuning, spec table changes (if any) and tasks.md, with
  explicit paths; push with the next batch. Check: `--name host-core-r3 -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter WavefrontWeaverCoreTests`. Refs: FR-R03G1803-010, -012, SC-R03G1803-004, -008. — Verified 2026-12-25: digest pinned; host-core-r3 exit=0 (168 tests in 10 suites, first exit-0 run after the pin; build-r2 exit=0)

## Phase 9: Checks (T-027 … T-029 on the working tree before the curriculum commit; T-030 after)

- [X] T-R03G1803-027 (lead) Documentation of every public declaration of the game files (the `///` part of T-005, T-007,
  T-010, T-012, T-015, T-017, T-019). `documented-decls` scans every `.swift` file under `WW` (`Core` and `CoreTests`),
  prints `UNDOCUMENTED <path>:<line>: <declaration>` for each public declaration without `///` and writes the surface to
  the git-ignored `.build/r03g1803-ww-api.txt` instead of comparing a baseline, exiting 1 on any undocumented
  declaration (147 public declarations (the log's "public declarations: 147"; the surface file has 148 lines with its
  header) and 0 undocumented before this gate; the tick cites the log's "public declarations: N" line). `documented-api`
  stays the name check (public names used are named in a package README or feature contract). Check: `--name
  documented-decls -- python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/WavefrontWeaver
  --baseline .build/r03g1803-ww-api.txt --update`; `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/WavefrontWeaver/Core`. Refs: FR-R03G1803-012. — Verified 2026-12-25: documented-decls exit=0 (public declarations: 222; undocumented: 0); documented-api exit=0
- [X] T-R03G1803-028 (lead) The VisualCore API baseline is unchanged (no lift; `docs/api/visualcore-public-api.txt` is
  not touched). Check: `--name api -- python3 scripts/check_public_api.py` (no `--update`). Refs: FR-R03G1803-012,
  SC-R03G1803-008. — Verified 2026-12-25: api exit=0 (public declarations: 6493; undocumented: 0; matches the baseline, no update)
- [X] T-R03G1803-029 (lead) No new expression over 100 ms of type checking in a new file (CI type-check rule).
  Check: `--name type-check-scan -- timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests
  --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`
  (`.build-typecheck/` is never committed). Refs: SC-R03G1803-008. — Verified 2026-12-25: type-check-scan exit=0, 0 expressions over 100 ms
- [X] T-R03G1803-030 (lead) Every earlier curriculum digest unchanged by the new resources entry and files; the new
  suite included. Check: `--name round03-curricula -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter CurriculumTests`. Refs: FR-R03G1803-012, SC-R03G1803-008. — Verified 2026-12-25: round03-curricula exit=0 (every curriculum suite passes with its pinned digest unchanged; Wavefront Weaver's 29 tests)

## Phase 10: Platforms

- [X] T-R03G1803-031 Run the Wavefront Weaver package tests on both runtimes in parallel; the loaded digest equals the
  pin on both. Check: `--name core-27 -- python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
  --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing WavefrontWeaverCoreTests
  --result-name r03g1803-core-27`; `--name core-26` (`sim-26.5`, `r03g1803-core-26`). Before the tick, confirm a
  non-zero `WavefrontWeaverCurriculumTests` count in each log (a filter that matched no test also exits 0). Refs:
  SC-R03G1803-004, -008. — Verified 2026-12-25: core-27 and core-26 exit=0 (168 tests in 10 suites each; the loaded digest equals the pin)

## Phase 11: CI

- [X] T-R03G1803-032 (lead) Group-c mirror with the new suites; each new suite at most 60 s ("Suite … passed after")
  and no case at 30 s. The filter is copied verbatim from `.github/workflows/ci.yml` (`round03-host-tests`, group c)
  at run time; today it names 14 games, `PhotonOrchard` and `WavefrontWeaver` among them (plan table). Rerun
  `ci-mirror-c` before judging. `ci.yml` own hunk only. Check: `--name ci-mirror-c -- timeout 540 swift test
  --package-path Packages/ExperiencesRound03 --filter '<group c filter>'`. A suite over 60 s is split or its probe
  trimmed (never its catalog proofs) before any move. If the mirror exceeds 459 s or a case reaches 30 s, the lead
  removes `WavefrontWeaver` from group c's filter and appends it to group d's (today `'SpectrumGarden|SurfaceSonata|
  InterferenceOrchard|PolarWaveglass'`) with a dated `ci.yml` comment naming the seconds (a concurrent Photon Orchard
  move is a separate commit), then records `--name ci-mirror-d` (group d's new filter) and `--name ci-mirror-c-r2`
  (group c's new filter), each exit 0 under `timeout 540`. Refs: SC-R03G1803-008. — Verified 2026-12-25: ci-mirror-c exit=0 in 357.4 s (< 459 s; filter read from ci.yml); Wavefront Weaver suites at most 11.0 s (probe 11.0, curriculum and compiler below); no group move
- [X] T-R03G1803-033 (lead) After pushing the curriculum commit, read its `ci` run with `gh run list` (`gh run watch`
  only for a run already `in_progress`, never a queued one; never wait for CI); record the outcome and the group
  duration in research §Tuning; fix any failure before the close. Check: none (CI run ids in §Tuning). Refs:
  SC-R03G1803-008. — Verified 2026-12-25: ci run 51886007532 on 90691537f (descendant of this gate's commits) completed success; group c 1,246.961 s of tests; recorded in research §Tuning (CI read)

## Phase 12: Reference regression and script tests

- [X] T-R03G1803-034 Run the seven-step reference regression in two chunks (CLAUDE.md rule 13). Check: `--name
  reference-1 -- python3 scripts/release_check.py --only reference-engine-xcframework
  reference-build-projectm-ios-sim reference-clean`; `--name reference-2 -- python3 scripts/release_check.py --only
  reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
  projectm-reference-ios26`. Refs: SC-R03G1803-008. — Verified 2026-12-25: reference-1 exit=0 (3/3 steps, 25.4 s) and reference-2 exit=0 (4/4 steps, 56.9 s)
- [X] T-R03G1803-035 Run the script tests alone in three parts (no other run-check, tick or agent write meanwhile).
  Check: `--name script-tests-a -- python3 scripts/test_scripts.py -k '__main__.[A-L]*'`; `--name script-tests-b --
  python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`; `--name script-tests-c -- python3 scripts/test_scripts.py
  -k 'tool_tests_*'`. Refs: SC-R03G1803-008. — Verified 2026-12-25: script-tests-a exit=0 (557 tests), script-tests-b exit=0 (508 tests), script-tests-c exit=0 (352 tests, 345.7 s), run alone

## Phase 13: Documents

- [X] T-R03G1803-036 (lead) `docs/automatedtesting.md` (the Wavefront Weaver curriculum entry: the probe's two modes
  and fields, the RECORD path, the model digest comparison, the decoder tamper set and the lessons), `README.md`
  R03-G18 row ("R03-G18-03 implemented, close pending" with the catalog's facts, until `record`) and its date,
  research §Tuning complete (the probe and `resource-write` figures, the stored catalog's rejection totals beside
  the probe's, the unreachable reasons of T-020 with the test asserting each argument, host suite times per suite
  and the largest case); both shared files staged by own hunks only. Check: `--name docs -- python3
  scripts/validate_docs.py`. Refs: SC-R03G1803-008. — Verified 2026-12-25: docs exit=0; automatedtesting.md entry, README R03-G18 row says implemented, close pending (own hunk), research §Tuning complete (grounding, full compile, stored rejection totals, unreachable reasons with the asserting test, suite times)
- [X] T-R03G1803-037 (lead) Reconcile the text with the installed code: contract (every public declaration and every
  internal name the tests use), data model, plan file table and research §Tuning and D13 match the sources; the test
  file headers carry no stale "not yet confirmed" model wording once a host run confirmed it; amendments recorded in
  this file. Check: `--name documented-decls-r2` and `--name documented-api-r2` (argvs as T-027's, only after a
  source change). Refs: FR-R03G1803-012. — Verified 2026-12-25: contract, data model, plan file table, research D13 and §Tuning reconciled with fb8983bda (Reconcile amendments below); three comment-only header edits in the curriculum tests; documented-decls-r2 exit=0 (public declarations: 222; undocumented: 0), documented-api-r2 exit=0, host-core-r4 exit=0 (168 tests in 10 suites)

## Phase 14: Close

- [X] T-R03G1803-038 Run `/speckit-converge` and `/speckit-implement` (each through its skill) until nothing is
  appended; every appended task is ticked only on an exit-0 run. Check: the checks the appended tasks name. — Verified 2026-12-25: converge round 1 appended T-040…T-042 (implemented, checks exit 0); converge round 2 appended nothing (converged)
- [X] T-R03G1803-039 (lead) The catalog check last, then `seal --gate R03-G18-03` (never with a "RECORD" pin) and
  `record --gate R03-G18-03 --result pass`; the README row then says "R03-G18-03 pass" with the date, and README
  totals; push after `prepush_scan.py` passes. Check: `--name catalog -- python3 scripts/build_catalog.py --check`.
  Refs: SC-R03G1803-008. — Verified 2026-12-25: catalog exit 0 (last); sealed (36 passing) and recorded pass; README row R03-G18-03 pass

## Facts checked at tasks time (2026-12-25, HEAD c9e22612e)

- `git diff --stat 62cfe12b2 HEAD` over `WW/`, `VisualCoreMath` and `VisualCoreSimulation` is empty; the last
  commit touching `Packages/ExperiencesRound03/Package.swift` is 752f488a5 and the working tree has no change there;
  `WavefrontWeaverCore` is declared at `Package.swift` lines 174-177 without resources; `PhotonOrchardCore`'s
  `resources` line is 188.
- `WeaverFixtures` (WavefrontWeaverTestFixtures.swift:41) with `checkPin` :47, `plainJudge` :280; `WeaveSolverFixtures`
  (WavefrontWeaverSolverTests.swift:74) with `cxStrand` :92, `cxFlag` :99, `cxTight` :106, `plainCount` :233,
  `plainNearest` :257; the solver throws `.budget` for a budget outside 1 … `maxBudget`
  (WavefrontWeaverSolver.swift:176) and `.start("board")` for a start that is no board (:178);
  `RingTurns.distance(from:to:count:)` exists (RingTurns.swift:24); the RECORD helper model is
  PhotonOrchardCurriculumTests.swift:893-900.
- `ci.yml` group c (line 312) names 14 games with `WavefrontWeaver`; group d (line 323) names 4.
- `README.md` holds an uncommitted change in the working tree (another gate's): stage own hunks only.
- `.autonomy/private/lead-scripts/g1803/catalog.json` holds the model's 100 entries with their `line` fields.

## Dependencies

- T-001 → every agent brief and T-002, T-003 (bootstrap) → every A/B install.
- Agent A: T-004 → T-005; T-011 → T-012; T-016 → T-017; T-020. Agent B: T-006 → T-007; T-009 → T-010; T-013;
  T-014 → T-015; T-018 → T-019. A and B start after T-001 against the contract.
- T-005, T-007, T-008, T-010, T-012, T-015, T-017, T-019 → T-021 → T-022 → T-023 → T-024 → T-025 → T-026 (pin, ticks)
  → T-027, T-028, T-029 (working tree) → the curriculum commit → T-030 … T-037 → T-038 → T-039.
- Script tests run alone; the catalog check is the last command before seal.

## Parallel execution

- Agents A and B draft at the same time (disjoint files; up to two agents, one writer per file; the four test-first
  parts of each agent may be split further across agents only by whole files, never two writers of one file); the
  lead writes the probe test meanwhile.
- Example: agent A takes T-004, T-005, T-011, T-012, T-016, T-017, T-020 (two files); agent B takes T-006, T-007,
  T-009, T-010, T-013, T-014, T-015, T-018, T-019 (three files); the lead T-001 … T-003 and T-008.
- `core-27`/`core-26` run as a parallel pair; `round03-curricula`, `type-check-scan` and `ci-mirror-c` one at a time;
  the reference chunks and the script tests alone.
- The next gate's Spec Kit steps may start while the platform and reference runs of this gate run.

## Implementation strategy

MVP: US1 (a compiled catalog of 100 lattices whose witnesses replay) once T-005, T-007 and T-015 pass `host-core`;
US3's proofs ride on the same compile; then the stored resource and pin (US2), teaching and refusals (US4, US5) in the
one curriculum commit, then checks, platforms, CI, reference, documents and the close.

## Requirement map

| Requirement | Tasks |
|---|---|
| FR-R03G1803-001 | 004, 006, 007, 024 |
| FR-R03G1803-002 | 004, 005, 009, 025 |
| FR-R03G1803-003 | 007, 008, 018, 019, 023, 024 |
| FR-R03G1803-004 | 004, 005, 008, 011, 012 |
| FR-R03G1803-005 | 004, 005, 006, 011, 013 |
| FR-R03G1803-006 | 011, 013 |
| FR-R03G1803-007 | 011, 012, 013, 020 |
| FR-R03G1803-008 | 014, 015, 016, 017 |
| FR-R03G1803-009 | 005, 018, 020, 024 |
| FR-R03G1803-010 | 002, 003, 005, 009, 010, 018, 025, 026 |
| FR-R03G1803-011 | 006, 007 |
| FR-R03G1803-012 | 001, 005, 012, 018, 019, 021, 022, 026, 027, 028, 030, 037 |
| SC-R03G1803-001 | 006 |
| SC-R03G1803-002 | 013 |
| SC-R03G1803-003 | 011, 013, 016 |
| SC-R03G1803-004 | 003, 009, 025, 026, 031 |
| SC-R03G1803-005 | 014 |
| SC-R03G1803-006 | 014 |
| SC-R03G1803-007 | 011, 018, 020 |
| SC-R03G1803-008 | 001, 026, 028, 029, 030, 031, 032, 033, 034, 035, 036, 039 |
| SC-R03G1803-009 | 004, 008, 011, 013, 023 |

## Analyze amendments (2026-12-25)

- F1: the spec's "Which reasons a test reaches" was stale against T-020 and named reasons without their stage; it is
  replaced by a stage-grouped list (reached: draft `blocked`, `twin`, `frozen`, probe `invalidLevel`, `targetFails`,
  `unsolvable`, repair `ambiguous`, `walk`, start `invalidLevel`, acceptance pre-check `targetFails`, acceptance
  `invalidLevel`, `stranded`, shared `undecided`, `ambiguous`, `outOfBand`, `unverified`, `overBudget`, `untaught`,
  `duplicate`; guards: shared `trivial`, probe `uncertified` and `undecided`, shared `uncertified`, `unsolvable`,
  `targetFails`, `noContrast`). CHK026 re-checked against it: each of the 26 stage reasons of clarify Q2 is in exactly
  one group; its wording names no list, so the checklist is unchanged. Changed: spec Edge Cases.
- F2: the unreachable probe `uncertified`/`undecided` and shared `uncertified` are argued by the placement-space bound
  (P ≤ 6,912, nodes and certificate entries ≤ 2 · P + 1 = 13,825 < 65,536 ≤ 4,000,000, asserted per (size, pattern)
  of `standardShapes`), not by catalog maxima. Changed: T-020.
- F3: the start's `invalidLevel` is pinned to band index 2, `derive(0x1803 ^ 2, index: 8)` (the model's first such
  attempt), run stage by stage up to `.startSolved`, with the lead's substitution rule if the Swift probe disagrees.
  Changed: T-020.
- F4: the cx-tight-style tamper (budget moveCount − 1) runs on the first entry with moveCount ≥ 2, so it reaches
  check 8 and not check 1; its sibling with its own budget decodes. Changed: T-018.
- F5: the W3 tamper names its entry (two movable locked sources of different hidden phases, model ww-052, both
  unlocked; sibling unlocks only the higher index) and a "gd"/"dg" fallback. Changed: T-018.
- F6: `check_public_api.py --packages Packages/ExperiencesRound03/WavefrontWeaver` prints "public declarations: 147;
  undocumented: 0" (rerun at analyze with a scratch baseline path; the surface file has 148 lines with its header).
  Changed: T-027; plan table (`documented-decls` row).
- F7: `crossBandManifest` is `smallManifest` with authored index 8 replaced by the x-mirrored copy of authored index 2,
  tagged `trio` (research D11), so the full standard catalog never compiles in the compiler suite. Changed: Ownership
  (agent A bullet).
- F8: the W2 tamper is the hidden phase + 1 mod 12 on the first entry with a dial (phase 11 + 1 would fail `isBoard`
  first). Changed: T-018.
- F9: `.build-typecheck/` is git-ignored (`.gitignore:68`) and never staged. Changed: Commits bullet ("Shared
  files"); plan "Shared files" paragraph.
- F10: T-001 gains `baseline-head` (`git diff --exit-code --stat 62cfe12b2 HEAD -- <same paths>`); all three baseline
  checks run before T-002 creates the untracked bootstrap resource. Changed: T-001; plan table (`baseline`,
  `baseline-head`) and Order.
- F11: the probe recipes carry their lattice size and data (3 × 1 × 1 dial cases, the refused probe level, the
  thrown-solve glider) and cx-tight's target `(0,0,0) p4` is written out. Changed: T-020, T-011.
- F12: the probe's thrown solve is asserted directly (`solve(probeLevel(recipe), start: recipe.target)` throws
  `.start("board")`), and the solver's budget 0/1 behaviour (`.budget(0)`, `.undecided(work: 1)`). Changed: T-020.
- F13: the 20 seeded drafts per standard shape use `derive(derive(0x5EED_1803, index: UInt64(1 + b)), index:
  UInt64(i))`, i 0 … 19 (index 0 stays the small manifest's seed). Changed: T-004 (T-011 refers to it).
- F14: the distance rule is stated per level: steps ≥ taxicab per source, and `detour ∈ ideas(level, witness)` exactly
  when some source's steps exceed it. Changed: T-013; lessons bullet "Moves equal distances".
- F15: research D16 and the contract's probe paragraph carry T-008's full `PROBE band` field list. Changed: research
  D16; contract (`WavefrontWeaverProbeTests` paragraph).
- F16: the contract's committed signatures gain `RingTurns.distance(from:to:count:)` (RingTurns.swift:24); plan's
  helper list gains `started`. Changed: contract signature block; plan agents paragraph.
- F17: T-002 … T-026 are ticked in the curriculum commit, each citing its own Check run(s) and `exit=0`; the
  `host-core*` tasks cite the first exit-0 run after the pin. Changed: T-026.
- F18: the two repair paths use fixed recipes with their seeds written in the test (first probe-seed draft of band
  index 0 repaired by a target, of band index 2 by a forbidden cell). Changed: T-011.
- F19: research D11 gives authored 3's own coordinates and labels the x-mirrored copy's. Changed: research D11.
- F20: drafts without a first move assert `firstMove` and `probeStart` nil and are counted apart. Changed: T-004.
- F21: the 2 × 1 × 1 walk case: the second step keeps no move (its only move is the way back), so `walk` is nil →
  `walk`. Changed: T-004.

## Reconcile amendments (2026-12-25)

T-R03G1803-037 reconciled the text with the installed code of fb8983bda. Contract: the preamble no longer calls it a
proposal; the committed-signature list gained `LatticeSymmetry.identity`, `CanonicalJSON.data`,
`CurriculumDocument.seedValue`/`encoded(using:)`, `StoredJSONValue(trustedJSON:)` and the level's size constants and
internal `point(_:)`, and the test-helper list nine `WeaveSolverFixtures` helpers and `WeaverFixtures.state`;
`WeaveRecipe.init` shows its nil defaults for `idea` and `note` (the only public-signature difference); the
curriculum internals became a Swift block with every internal declaration (the tests' `resourceBytes`, `move`,
`hasLegalPairSwap`, `contrast` and the `Stored*` initializers among them); the compiler block gained `boxOf`,
`entry(_:band:index:accepted:authored:varieties:)`, `Accepted.placed(slot:attempt:)`, `@discardableResult` on
`checkAuthored` and the untested helpers; the rules state the probe's budget, `started`'s order, the "band",
"position", "noContrast" and "variety" refusals and the installed variety spec; §Tests lists the installed fixtures,
the pinned digest and the installed probe output. Data model: recipe defaults, manifest internals, entry slot and
attempt, the compiler's error reasons, the catalog's internals and pin, the draft without idea or note. Plan: the
file table as installed (line counts, resource bytes and digest, `Package.swift` hunk, `ci.yml` unchanged) and the
interface paragraph naming who calls which helper. Research: D13's outcome (equal, pinned, `host-core-r3` passed) and
§Tuning's pin sentence; every §Tuning figure re-checked against the logs. Test headers: three comment edits in
`WavefrontWeaverCurriculumTests.swift` (lines 35-37, 49-55, 78) for the lead; no other header is stale.

## Phase 15: Convergence

- [X] T-R03G1803-040 Assert the three unasserted stage reasons (C1) in `WavefrontWeaverCompilerTests.swift`: (a)
  `draft` on a shape with `sizes: []` and on one with `patterns: []` returns `invalidLevel` and leaves the generator
  equal to its seed's, and `WeaveCurriculumManifest` refuses each shape (`sizes`, `patterns`), so no checked manifest
  reaches it; (b) on the 20 seeded drafts per standard shape of T-R03G1803-004, whenever `probeLevel(draft)` succeeds
  `goal(draft)` is non-nil (also asserted in the probe's `checkProbe`); (c) on those drafts, every successful
  `started` walk replays (`PuzzleReplay.replayed` of the walk's moves from the hidden placement equals the walked
  start). Loops, plain `catch`, no wall-clock assert. Check: `--name host-core-r5 -- timeout 540 swift test
  --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverCoreTests` (exit 0, digest pin unchanged). Refs:
  T-R03G1803-020, spec Edge Cases, FR-R03G1803-007, -009, SC-R03G1803-007 (partial). — Verified 2026-12-25: host-core-r5 exit=0 (171 tests in 10 suites; digest 83abe769… unchanged): anUndrawableShapeIsAnInvalidLevelNoManifestHolds, everyBuiltProbeLevelHasAGoal (20 goals per band), everySuccessfulWalkReplays (20/19/19/20/20 walks), probe checkProbe asserts goal
- [X] T-R03G1803-041 Record C1's three guards in spec Edge Cases ("Which reasons a test reaches", guard list) and
  research §Tuning (unreachable reasons with the asserting test); correct C2: plan.md table (`probe` = the CI-mode
  argv, a `probe-full` row with `env VC_PROBE_FULL=1`, `documented-decls` 222 public declarations after the gate) and
  research D14 (`probe-full`, 18.6 s); correct C3: the header of `WavefrontWeaverCurriculumTests.swift` (line 38) and
  the contract §Tests say ww-082 is authored and asserted; add a "Converge notes" paragraph to tasks.md for
  T-R03G1803-008 (`probe` ran in CI mode), T-R03G1803-023 (`probe-full`), T-R03G1803-009 and the Fixtures bullet
  (ww-082 asserted). Check: `--name docs-r2 -- python3 scripts/validate_docs.py`. Refs: T-R03G1803-037,
  FR-R03G1803-012 (contradicts). — Verified 2026-12-25: docs-r2 exit=0; spec guard list, research D14 (probe 8.6 s, probe-full 18.6 s) and §Tuning, plan probe/probe-full rows and 147/222 declarations, contract §Tests, curriculum test header (ww-082 authored and asserted), Converge notes below
- [X] T-R03G1803-042 After T-040 and T-041 rerun the scans and platforms: `--name documented-decls-r3 -- python3
  scripts/check_public_api.py --packages Packages/ExperiencesRound03/WavefrontWeaver --baseline
  .build/r03g1803-ww-api.txt --update` (public declarations: 222; undocumented: 0), `--name type-check-scan-r2 --
  timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck
  -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`, `--name core-27-r2 -- python3
  scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2 --action test --only-testing WavefrontWeaverCoreTests --result-name r03g1803-core-27-r2` and
  `--name core-26-r2` (`sim-26.5`, `r03g1803-core-26-r2`), all exit 0 with a non-zero WavefrontWeaverCurriculumTests
  count and the pinned digest. Refs: SC-R03G1803-004, -008 (partial). — Verified 2026-12-25: documented-decls-r3 exit=0 (public declarations: 222; undocumented: 0), type-check-scan-r2 exit=0 (0 slow expressions), core-27-r2 and core-26-r2 exit=0 (171 tests in 10 suites each, curriculum suite present, pinned digest)

## Converge notes (2026-12-25)

Converge round 1 found that three ticked tasks name a check or a value differently from what ran; the tasks stay
ticked and their text stays as written, read with these notes. T-R03G1803-008: the check named `probe` ran in CI mode
(argv `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverProbeTests`, without
`VC_PROBE_FULL`; exit 0, 8.574 s of tests, attempts 28, 73, 78, 165 and 545 equal to the model), not under the
`env VC_PROBE_FULL=1` its Check line gives. T-R03G1803-023: the 1,000-attempt grounding ran as the check `probe-full`
(argv `env VC_PROBE_FULL=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
WavefrontWeaverProbeTests`; exit 0, 18.560 s of tests), because the name `probe` was already taken by the CI-mode run;
plan.md's table now has both rows. T-R03G1803-009 and the Fixtures bullet: ww-082 is authored 10 (index 81, the
second authored entry of band index 4); it holds no draw, and its digest line " 8 1,1,1p10;3,3,0p0;0,3,0p2" is
asserted (the authored model lines and the band-order test of `WavefrontWeaverCurriculumTests`), not printed; only
ww-003's line, the slot-2 attempts and the model digest remain printed comparisons (`PROBE curriculum-model …`).
