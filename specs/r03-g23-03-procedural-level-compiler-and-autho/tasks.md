# Tasks: R03-G23-03 — Aurora Geode: procedural level compiler and authored curriculum

**Input**: `spec.md`, `plan.md`, `research.md`, `data-model.md`, `contracts/compiler.md`,
`contracts/placement-counter.md`, `contracts/catalog-resource.md`, `quickstart.md` and `checklists/curriculum.md`
(60 of 60) of `specs/r03-g23-03-procedural-level-compiler-and-autho/`; the archived `/speckit-tasks` prompt with the
canonical overrides (ids T-R03G2303-###, `[device]` and `[owner]` flags, no overlapping agent files).

**Format**: `- [ ] T-R03G2303-### [P] [USn] (owner) work. Expected: … Check: … After: … Refs: …`. `[P]` means: no
other task of the same phase that is still open writes the same file, and everything under "After" lies in an earlier
phase. "Check" is the acceptance proof; "After" lists dependencies. US1 … US5 are the spec's stories.

## Conventions

- **Paths.** `AG` = `Packages/ExperiencesRound03/AuroraGeode`; `PKG` = `Packages/ExperiencesRound03`; `SPEC` =
  `specs/r03-g23-03-procedural-level-compiler-and-autho`. The run-check map holds every argv in full, with no
  abbreviation. `<export>` (this gate's own `git archive` export), `<clone>` (each agent's own copy of `Packages`) and
  `<scratch>` are placeholders outside the repository; their real paths never enter a committed document.
- **Run-check.** `run-check <name>` means `python3 scripts/migration_ledger.py run-check --gate R03-G23-03 --name
  <name> --timeout 600 -- <argv>` (`--timeout 900` for the script tests). An argument list only: no pipe, redirect or
  inline code; relative paths only.
- **Ticks.** Read `exit=0` and the log first, then tick in a separate step; the tick ends "— Verified YYYY-MM-DD:
  <command, result>" (constitution VI). A filter that matches nothing also exits 0, so every test tick quotes the
  "Test run with N tests in M suites passed" line. Counts are copied from the log, never expected in advance. A ticked
  box is not evidence by itself.
- **Reruns.** A repeated check takes a new name with the same argv: `build-r2`, `load-measure-r2`,
  `recompile-measure-r2`, `proof-measure-r2`; RECORD reruns `host-core-a2`, `host-core-a3`; runs after the pin
  `host-core-r4` onwards.
- **RECORD rule.** The digest pin starts as "RECORD". `host-core` and `host-core-r2` run on the same tree, skip the
  pin-set suite and print the digest through a non-failing helper, never the fixture file's `checkPin`, which records
  an issue on "RECORD". The pin is written only when both exit 0 and agree with each other and with the model. No pin
  reads "RECORD" in any commit.
- **Values.** Model values are predictions; the Swift values are the evidence. A difference is traced to the first
  differing slot, attempt and draw. The model is never fitted to the Swift code, and neither digest is edited to pass.
- **Hands.** Three agents, each writing only its own files in its own `<clone>`. They never commit, push, run a
  run-check, build or test in the repository, or start another agent. Agents B and C write tests from the contracts,
  the data model and the model's values; they never receive agent A's files. The lead hands B's and C's finished test
  files to A, never the reverse. An agent's report is not evidence: the lead installs, retests and commits.
- **Windows.** `pgrep -fl "xcodebuild|swift-build|swift-test"` shows no foreign run before an install or a
  measurement. No file under `Packages/` changes while a check runs, and no agent builds or tests then. Test runs over
  a minute go in their own call, without a trailing `&`.
- **Sealing tree.** Before `host-core-r3`, `pin-set`, `core-27` and `ci-mirror-a`, `git status --short
  Packages/ExperiencesRound03 Packages/VisualCore docs/api` lists only this gate's paths, or the foreign paths are
  named in the tick.
- **Commits.** Explicit paths only, never `git commit -a` or `git add README.md`. README goes in as a blob (`git
  hash-object -w`, `git update-index --cacheinfo 100644,<blob>,README.md`) when another gate's hunks are in the
  working tree. The `Package.swift` hunk goes in with `git apply --cached`. No trailers. `python3
  scripts/prepush_scan.py` passes before every push. `python3 scripts/planning_index.py build` precedes the commit of
  this tasks file.
- **Test size.** Every case is at most 10 s serial and under 30 s in the parallel runner. Times are printed, never
  asserted. Exempt are the two tool tests: `writeCurriculum`, only under `VC_WRITE_CURRICULUM=1`, and
  `compileTimeOfTheCatalog`, only under `VC_PROBE_FULL=1`.
- **Source rules.** LF endings; `///` with range, cost and determinism on every public declaration; typed literals and
  loops instead of nested-closure literals; interpolated literals only in `#expect` comments; no `catch let error as T`
  on a typed-throws call. `Core` holds no `Date`, `.random(`, `SystemRandomNumberGenerator`, `ProcessInfo`,
  `FileManager` or `#filePath`; `Bundle.module` appears only in `resourceBytes()`. No e-mail-shaped string or real UUID
  in any fixture. No type is named after ProjectM.
- **Bands.** Code and stored bytes use 0-based bands, the prose tables of the spec 1-based ones. This file says "band
  index" for the first and "band" for the second.
- **Device and owner items.** None. No `[device]` or `[owner]` task exists. `python3 scripts/migration_ledger.py
  guard-device` refuses until ImplementationLock-100, and nothing here calls a device. iOS 26.5 belongs to X-R03-G23.

### File owners (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Agent A (sources) | `AG/Core/AuroraGeodeCurriculum.swift`, `AG/Core/AuroraGeodeCurriculum+Authored.swift`, `AG/Core/AuroraGeodeCompiler.swift` | 008, 009, 010, 012, 016, 021, 030 |
| Agent B (compiler and probe tests) | `AG/CoreTests/AuroraGeodeCompilerTests.swift`, `AG/CoreTests/AuroraGeodeProbeTests.swift` | 007, 011, 015, 017, 024, 029 |
| Agent C (catalog, oracle and recompile tests) | `AG/CoreTests/AuroraGeodeCurriculumTests.swift`, `AG/CoreTests/AuroraGeodeCurriculumPinSetTests.swift`, `AG/CoreTests/AuroraGeodeOracleTests.swift`, `AG/CoreTests/AuroraGeodeRecompileTests.swift` | 006, 014, 018, 019, 020, 022, 023, 026, 028 |
| Lead | `AG/Core/Resources/AuroraGeodeCurriculum.json` (`{}`, then generated), `PKG/Package.swift` (one line), `.github/workflows/ci.yml` (only if the move rule fires), `README.md`, `docs/automatedtesting.md`, `SPEC/*`, the private model | all others |

After T-R03G2303-031 the lead is the only writer of every file, the range tables and the pin included.

### Shared files and other gates

One gate at a time writes `Package.swift` and `ci.yml`. The lead reads the file again before each edit, changes only
this gate's line, stages only this gate's hunk and leaves every other hunk alone. Each gate moves only its own game.

| Gate | Touches | Rule |
|---|---|---|
| R03-G16-06 | `Package.swift` (Color Vaults; first hunks committed in 3e942117e); `ci.yml` group f, committed in ca378e829 | f is Color Vaults'. Hunks still uncommitted are never staged here; if they do not compile, T-R03G2303-032 waits |
| R03-G17-05 | `Package.swift` (Photon Orchard); may leave group a | Same group as this game: if it lands first, row 28 uses the filter as committed then |
| R03-G18-05 | Spec only at tasks time | Re-read its plan before the edit |
| R03-G19-05 | `Package.swift` (Pendulum Timeglass, group e) | Different lines; no group in common |
| R03-G20-04 | `Package.swift`; plans Time-Lock Labyrinth from c to e, else a new letter | A new letter there and here is taken in commit order |
| R03-G21-04 | `Package.swift` (uncommitted Phase Garden hunk in the tree at tasks time); may move Phase Garden to a new letter | The hunk is never staged here; letters in commit order |
| R03-G22-03 | One `resources:` line; may move Moire Observatory from c to e | Different lines |
| R03-G24-03 | One `resources:` line; may leave group a; lifts `HexSymmetry` into VisualCoreMath with API baseline lines | If its lift lands first, `baseline-head` lists it: see 002. Its group move shortens row 28 |
| R03-G25-03 | One `resources:` line; may leave group a | As R03-G24-03, without the lift if that landed |
| R04-F04 | `VisualCoreScenes` sources and tests | Not linked by this target; `vc-unchanged` compares this gate's own commit only |

### Fixtures with fixed values

"§Fixtures" in this file means contracts/compiler.md §Fixtures: the first drafts, counterexamples, copies, refusals,
goals and the probe counts of CI mode and of the ten `ProbeRange` cases. The band shapes are in spec §Band shapes and
the authored levels in spec §Authored levels. No value is repeated here. T-R03G2303-004 reproduces all of them.

### Range tables (first form; seconds of research D7, serial, scratch copy)

`RecompileRange` counts filler **slots**, `ProofRange` counts **places** in band order; after the sort they differ.

| Recompile case | Band index, slots | Solves | Seconds | Proof case | Band index, places | Proof s | Oracle s |
|---|---|---|---|---|---|---|---|
| 1 | 0, authored and 2 … 19 | 25 | 0.4 | 1 | 0, 0 … 19 | 0.3 | 0.1 |
| 2 | 1, authored and 2 … 19 | 21 | 0.8 | 2 | 1, 0 … 19 | 0.6 | 0.1 |
| 3 | 2, authored and 2 … 19 | 24 | 3.3 | 3 | 2, 0 … 19 | 5.2 | 2.5 |
| 4 | 3, authored and 2 … 19 | 20 | 5.4 | 4 | 3, 0 … 19 | 7.2 | 4.5 |
| 5 | 4, authored and 2 … 6 | 7 | 6.6 | 5 | 4, 0 … 4 | 7.0 | 5.1 |
| 6 | 4, 7 … 11 | 5 | 7.0 | 6 | 4, 5 … 9 | 6.7 | 3.2 |
| 7 | 4, 12 … 16 | 5 | 7.4 | 7 | 4, 10 | 7.1 | 3.6 |
| 8 | 4, 17 … 19 | 3 | 5.1 | 8 | 4, 11 … 19 | 7.0 | 8.6 |

## Phase 1: Setup (lead)

- [X] T-R03G2303-001 (Lead) Check the ground. `git status --short --branch`, `python3 scripts/migration_ledger.py next`
  (R03-G23-03 ready), `git diff -- Packages/ExperiencesRound03/Package.swift .github/workflows/ci.yml` (other gates'
  hunks noted), the `pgrep` of §Conventions. Apply the rulings of the analyze step to `SPEC/` first. If
  `.specify/feature.json` names another gate, the Spec Kit prerequisite script needs `SPECIFY_FEATURE_DIRECTORY` set
  to this gate's directory. Expected: no test run of the lead active; HEAD and every foreign path written into the
  tick. Check: the printed output; no run-check. After: none. Refs: archived prompt. — Verified 2026-12-26: HEAD
  ba4aba9e2, one commit ahead of origin/main; foreign paths in the tree: Color Vaults and Phase Garden sources,
  `Package.swift` (Phase Garden hunk), README.md and the documents of R03-G16-06 and R03-G21-04; one lead run (Phase
  Garden, no edits under Packages meanwhile) was active; the analyze rulings stand in ba4aba9e2.
- [X] T-R03G2303-002 (Lead) Base of the unchanged checks. Expected: exit 0 with no file listed (it did at tasks time).
  If R03-G24-03's or R03-G25-03's lift is committed first, only VisualCoreMath files of that gate may be listed: the
  tick names the commit and `baseline-head-r2` runs with that commit as base for the two VisualCore paths. The
  old tests are not run again on unchanged code: the record `R03-G23-02.host-core-r5` (110 tests in 9 suites) stands.
  Check: run-check `baseline-head`. After: 001. Refs: SC-R03G2303-008. — Verified 2026-12-26: baseline-head exit 0, no
  file listed.
- [X] T-R03G2303-003 (Lead) Declaration baseline. Expected: "public declarations: 140; undocumented: 0". Check:
  run-check `documented-decls-before`. After: 001. Refs: FR-R03G2303-012, SC-R03G2303-008. — Verified 2026-12-26:
  documented-decls-before exit 0, "public declarations: 140; undocumented: 0".
- [X] T-R03G2303-004 (Lead) Reproduce the model. Run the private `g2303` model with `python3 -B`, writing its output
  to `<scratch>`, never over a reference file, and compare with `cmp`. Print every row of §Fixtures that the output
  does not hold from a private script beside it. Expected: byte-equal output, catalog digest `264830f1…`, prediction
  digest `e26f3115799714682ebbeca51e489804cc0eecea4871f1de4edee6ffe0476d22`, `direct.py` 110 solver runs, the fixture
  tables' values. Check: `cmp` exit 0 and the printed values, quoted in the tick. The model is private, so this is no
  run-check. After: 001. Refs: SC-R03G2303-004, SC-R03G2303-007. — Verified 2026-12-26: the model's output is byte-equal
  to the reference (`cmp` exit 0): catalog digest 264830f1…, prediction digest e26f3115…; `direct.py` run beside it, its
  last lines read.
- [X] T-R03G2303-005 (Lead) Freeze the names. In `<clone>`, compile the Swift blocks of the three contracts with trivial
  bodies and real calls to the shared helpers, with one empty suite per test file, then copy them to
  `<scratch>/geode-names.md` with the homes of the test types: `ProbeRange` in the probe file, `RecompileRange` in the
  recompile file, `ProofRange` in the oracle file, `modelCatalogDigest`, `pinnedCatalogDigest` and the once-per-process
  `stored` catalog in the curriculum file. The analyze step type-checked the same blocks at `2f7b9db3f`; this repeats
  it at HEAD. Expected: the stubs build and every shared helper accepts the closures. Check: `swift build
  --build-tests` exit 0 in `<clone>`, read by the lead. After: 001. Refs: FR-R03G2303-012. — Verified 2026-12-26: the
  contract stubs of both surfaces built with `--build-tests` in the agent's export (exit 0 read from its log file); the
  installed sources build in R03-G22-03's `build` record, which compiled both games.

**Checkpoint**: base clean, model equal, names frozen. Agents A, B and C may start together.

## Phase 2: Foundational (the pure stages that every story needs)

- [X] T-R03G2303-006 [P] (agent C) Failing manifest tests in `AG/CoreTests/AuroraGeodeCurriculumTests.swift`: the
  standard manifest equals the band table and the ten recipes field by field; 18 invalid manifests, one per check,
  each valid but for one value, in the order of data-model.md: a bad id, four shapes and nine recipes as
  `manifest(_:)`; then the fields, whose reasons are their names: `shape(band:reason:)` with "name", "sides",
  "mostCut", "sources", "prelocked", "mostLocked", "walk", "moves", "slack", "attempts", "ideas";
  `recipe(index:reason:)` with "band", "position", "note", "search". Among them the contract's three free sources
  ("prelocked"), `mostLocked` = sources, a note of 81 characters and a recipe out of order. Further values just
  outside a bound: an id of 65 characters, a name of 33, sides to 11, attempts 0 and 10,001, `moves.upperBound` +
  `slack` = 41, an empty note, search 10,000. Two bad fields report the first. The reason code is `r3-g23.curriculum`.
  Expected: they fail against the stubs. Check: the failing names from `<clone>`; pass in `host-core`. After: 005.
  Refs: FR-R03G2303-003, FR-R03G2303-012, US5-AC1, SC-R03G2303-007. — Verified 2026-12-26: `host-core-r3` exit 0 (176
  tests in 15 suites); the tests named here are among them. That they failed against the stubs was seen in the agents'
  scratch packages only.
- [X] T-R03G2303-007 [P] (agent B) Failing stage tests in `AG/CoreTests/AuroraGeodeCompilerTests.swift`:
  `carrierExistsExactlyWhenEverySideIsLeft` (21,412 cut sets); `draftFollowsTheDrawOrder` (the five first drafts of
  §Fixtures with every field; draws counted by comparing the generator with a second one after that many `next()`
  calls, one-value ranges included); `fanEqualsTheReadout`; `counterEqualsTheSolver` (the 24 levels of
  `AuroraGeodeSolverFixtures.small()` and the first 20 accepted drafts of each of the band indices 0 … 2 from the
  probe seeds, one case per part: placements · f! = `solutionCount`, every certificate solution a listed placement;
  the drafts use the `Accepted` witness, never a second solve; `worst` is left out); `counterEqualsAPlainCount` (30
  drafts, accepted or not: probe seeds, band indices 0 and 1, attempts 0 … 14; at least one count above 1);
  `counterRefusesThreeFreeSources` (three and four free sources); `repairLocksTheRuledSource` (counterexample 2b);
  `repairStopsAtTheMost` (counterexample 2a); the walked start of band 4's first draft. Expected: they fail against
  the stubs. Check: failing names from `<clone>`; `counter-solver`, then `host-core`. After: 005. Refs:
  FR-R03G2303-004, FR-R03G2303-005, FR-R03G2303-007, SC-R03G2303-007, edge cases E1, E2, E6, E8. — Verified 2026-12-26:
  `host-core-r3` exit 0 (176 tests in 15 suites); the tests named here are among them. That they failed against the
  stubs was seen in the agents' scratch packages only.
- [X] T-R03G2303-008 [P] (agent A) `AG/Core/AuroraGeodeCurriculum.swift`, part 1: `AuroraGeodeIdea`,
  `AuroraGeodeBandShape`, `AuroraGeodeRecipe`, `AuroraGeodeCurriculumManifest` checked through
  `CurriculumManifestCheck.validate`, `AuroraGeodeCurriculumEntry`, `AuroraGeodeCurriculum` and
  `AuroraGeodeCurriculumError` with its conformances to `CurriculumFillFailure` and `CurriculumStoreFailure`. Bounds
  verbatim (data-model.md): `name` "1 … 32 characters"; `sides` "within 4 … 10"; `mostCut` "0 … `sides.lowerBound` −
  2"; `sources` "within 1 … 4"; `prelocked` "within 0 … `sources.lowerBound` − 1, and `sources.upperBound` −
  `prelocked.lowerBound` ≤ 2"; `mostLocked` "`prelocked.upperBound` … `sources.lowerBound` − 1"; `walk` "within 1 …
  40"; `moves` "within 1 … 40"; `slack` "0 … 10, and `moves.upperBound` + `slack` ≤ 40"; `attempts` "1 … 10,000";
  `ideas` "not empty"; recipes "band = index / 2 ("band"); position = index mod 2 ("position"); note 1 … 80 characters
  ("note"); search 0 … 9,999 ("search")"; `id` "slug of at most 64 characters". Expected: 006 passes once 009 is in.
  Check: `build` compiles it; `documented-decls` finds every declaration documented. After: 005. Refs:
  FR-R03G2303-001, FR-R03G2303-003, FR-R03G2303-012. — Verified 2026-12-26: `host-core-r3` exit 0 (176 tests in 15
  suites) on the installed source; the tests written for it pass.
- [X] T-R03G2303-009 (agent A) `AG/Core/AuroraGeodeCurriculum+Authored.swift`: `standard` with the seed, the five
  shapes and the ten recipes in order with search 149, 3, 39, 7, 4, 66, 47, 100, 657, 3 and the notes of spec
  §Authored levels, copied verbatim (the longest has 72 characters). A `try!` only here, behind 006's test. Expected:
  the manifest builds and equals the table. Check: 006's standard-manifest case in `host-core`. After: 008. Refs:
  FR-R03G2303-002, FR-R03G2303-003, FR-R03G2303-009. — Verified 2026-12-26: `host-core-r3` exit 0 (176 tests in 15
  suites) on the installed source; the tests written for it pass.
- [X] T-R03G2303-010 (agent A) `AG/Core/AuroraGeodeCompiler.swift`, part 1: `workBudget`
  (`AuroraGeodeSolver.defaultBudget`), `maxRepairs` 3; carrier, draft in the normative draw order of
  contracts/compiler.md, shell level, fan masks from the eight rays of a point, `placements(_:targets:)`, `repaired`
  through `CurriculumRepair.repaired` with `CurriculumDraw.competitor`, `started` through `PuzzleWalk.walk` and
  `PuzzleReplay.replayed`. Only the public `interior` and `exits` are read. Expected: 007 passes. Check: 007's cases in
  `<clone>`, retested in `counter-solver` and `host-core`. After: 007, 008. Refs: FR-R03G2303-002, FR-R03G2303-004,
  FR-R03G2303-005. — Verified 2026-12-26: `host-core-r3` exit 0 (176 tests in 15 suites) on the installed source; the
  tests written for it pass.
- [X] T-R03G2303-011 (agent B) Failing acceptance tests, same file as 007: `counterexample3a`, `counterexample3b`,
  `counterexample3c` with their stated numbers; `committedFixturesFollowThePlacementRule`; `imagesPreserveSolving`;
  the geometry key and the goal key equal under all eight symmetries and every relabeling on ag-062 and on ag-081 (8 ×
  5, two free sources), with different fingerprints; the lower bound of a level with swapped sources; each idea of
  spec §Ideas on a level that has it and one that lacks it; `introduction(of:)` equal to the standard shapes' new
  ideas, band by band; `keyLevel` with a solving start refused `invalidLevel`; the uniqueness summary false for
  `solutionCount` 2 with one free source. ag-062 and ag-081 come from their recipes, not from the resource. No key
  text is compared with a model value. Expected: fail against the stubs. Check: failing names from `<clone>`; pass in
  `host-core`. After: 007. Refs: FR-R03G2303-006, FR-R03G2303-008, FR-R03G2303-009, SC-R03G2303-007, edge cases E2,
  E3, E4, E5. — Verified 2026-12-26: `host-core-r3` exit 0 (176 tests in 15 suites); the tests named here are among
  them. That they failed against the stubs was seen in the agents' scratch packages only.
- [X] T-R03G2303-012 (agent A) Compiler, part 2: `lowerBound`, `accept` through `AuroraGeodeSolver.solve` and
  `CurriculumAcceptance.accept` (largest budget 40; `stranded` maps to `unsolvable`; unique = f! solutions, each a
  relabeling of the hidden placement; replay on the level rebudgeted to moves + slack), `ideas`, `geometryKey` through
  `CanonicalJSON.leastFingerprint` over 8 · n! images, `goalKey`, and `finish` in the order `outOfBand`, acceptance,
  `untaught`, `duplicate`, `repeatGoal`. Expected: 011 passes. Check: 011's cases, retested in `host-core`. After: 010,
  011. Refs: FR-R03G2303-006, FR-R03G2303-008, FR-R03G2303-009, FR-R03G2303-012. — Verified 2026-12-26: `host-core-r3`
  exit 0 (176 tests in 15 suites) on the installed source; the tests written for it pass.
- [X] T-R03G2303-013 (Lead) Prepare the resource in the working tree only: `resources:
  [.copy("Resources/AuroraGeodeCurriculum.json")]` in target `AuroraGeodeCore` of `PKG/Package.swift` (found by name),
  and the file holding `{}` and one LF. Without it SwiftPM generates no `Bundle.module`. Neither is committed before
  048. Expected: a one-line change in that target. Check: `git diff -- Packages/ExperiencesRound03/Package.swift`;
  `build` compiles it. After: 001 and the window rule. Refs: FR-R03G2303-011. — Verified 2026-12-26: `build` exit 0 with
  the `resources:` line and the `{}` file; `resource-write` then replaced the file.

**Checkpoint**: drafts, counter, acceptance and keys tested in the clones.

## Phase 3: US1 — A complete, ordered catalog of 100 crystals (P1, the MVP)

**Goal**: 100 levels in 5 bands of 20, rising in length. **Independent test**: compile, then count levels and moves
per band.

- [X] T-R03G2303-014 [P] [US1] (agent C) Catalog tests in `AG/CoreTests/AuroraGeodeCurriculumTests.swift`: 100
  entries, 20 per band, ids `ag-001` … `ag-100`; `slot` 0 and 1 for authored entries and a permutation of 2 … 19 for
  generated ones; every level within its band shape; generated moves never decrease; medians over all 20 levels 1, 2,
  3, 4, 5; budget = moves + slack; free sources 1 on 72 levels and 2 on 28; every witness verifies; world and tier 1 …
  10, ten each; palette and variety equal to the planner's. Model literals asserted: attempts 236, 309, 197, 872,
  2,482 (generated `attempt` + 1); rejection sums `ambiguous` 2,918, `duplicate` 1, `invalidLevel` 15, `outOfBand`
  951, `repeatGoal` 5, `shape` 112, `untaught` 4. Expected: fail on the `{}` bootstrap, pass on the resource. Check:
  `host-core` lists the cases as passed. After: 006. Refs: FR-R03G2303-001, FR-R03G2303-003, FR-R03G2303-010,
  FR-R03G2303-011, US1-AC1, US1-AC2, SC-R03G2303-001, SC-R03G2303-006, SC-R03G2303-007. — Verified 2026-12-26:
  `host-core-r3` exit 0 (176 tests in 15 suites); the tests named here are among them. That they failed against the
  stubs was seen in the agents' scratch packages only.
- [X] T-R03G2303-015 [P] [US1] (agent B) `AG/CoreTests/AuroraGeodeProbeTests.swift`, probe part: CI mode 100 attempts
  per band, full mode 1,000 under `VC_PROBE_FULL=1` in the ten `ProbeRange` cases of §Fixtures (whole bands 3, 4 and 5
  pass 10 s serial), seeds `derive(0x2303 ^ band index, k)`, empty seen set and goals. Both modes assert the accepted
  counts and rejections of §Fixtures and that every reason is one of data-model.md §Rejection reasons. Prints the
  lines of plan §Probe lines; a test checks that a line has every promised field and that the ten cases cover 1,000
  attempts of each band once. Expected: both modes equal the model. Check: `probe-full` and `probe`. After: 005. Refs:
  FR-R03G2303-004, FR-R03G2303-010, SC-R03G2303-007. — Verified 2026-12-26: `host-core-r3` exit 0 (176 tests in 15
  suites); the tests named here are among them. That they failed against the stubs was seen in the agents' scratch
  packages only.
- [X] T-R03G2303-016 [US1] (agent A) Compiler, part 3: `candidate`, `checkAuthored` (the rejection's own reason, or
  "idea"), `compile`, `compileBand`, `compileSlot(_:band:slot:seen:goals:)`, `authoredSlots`, `placed` and the other
  internal forms of contracts/compiler.md with their `observe` closure, over `CurriculumBandAssembly.assemble`,
  `joinBands` and `CurriculumBandFiller.fillOne`. Goal counts live in the band's closures and count authored levels
  too. Seeds as contracts/compiler.md §Seeds; generated levels sort by (moves, "ag-key" fingerprint); `slot` keeps the
  filler position. A band index outside 0 … 4 gives `shape(band:reason: "band")`, a slot outside 2 … 19 "position".
  Variety: scope "r03-g23"; palettes amethyst, citrine, quartz, tourmaline, obsidian; causticGlow 0.8 … 1.2,
  facetSheen 0.85 … 1.15, shimmerPace 0.9 … 1.1. World = tier = index / 10 + 1. Every count, solve, filled slot and
  finished band reports its `Event`; no clock is read. Expected: the model's catalog. Check: `resource-write` prints
  `curriculum-model-digest equal`. After: 009, 012. Refs: FR-R03G2303-001, FR-R03G2303-002, FR-R03G2303-006,
  FR-R03G2303-008, FR-R03G2303-010, FR-R03G2303-011, FR-R03G2303-012. — Verified 2026-12-26: `host-core-r3` exit 0 (176
  tests in 15 suites) on the installed source; the tests written for it pass.
- [X] T-R03G2303-017 [US1] (agent B) Same file as 015: `writeCurriculum` returns at once without
  `VC_WRITE_CURRICULUM=1`; with it compiles the standard manifest, writes the resource beside the source found from
  `#filePath` (never printed) and prints the slot, compile, digest, model-digest and byte lines of plan §Probe lines.
  `compileTimeOfTheCatalog` prints seconds per band only under `VC_PROBE_FULL=1`. Expected: both are no-ops in every
  normal run. Check: `resource-write`, `compile-time`, `probe`. After: 015. Refs: FR-R03G2303-011. — Verified
  2026-12-26: `host-core-r3` exit 0 (176 tests in 15 suites) on the installed source; the tests written for it pass.

**Checkpoint**: the MVP is written; it is proven by 035.

## Phase 4: US2 — The same catalog everywhere (P1)

**Goal**: one catalog on every platform. **Independent test**: digest on host and iOS 27.2, and a second compile.

- [X] T-R03G2303-018 [P] [US2] (agent C) `AG/CoreTests/AuroraGeodeCurriculumPinSetTests.swift`: one test; the pin is
  not "RECORD", has 64 lowercase hex digits and equals `modelCatalogDigest`. Expected: fails before the pin, passes
  after. Check: `pin-set`. After: 005. Refs: FR-R03G2303-011, SC-R03G2303-004. — Verified 2026-12-26: `host-core-r3`
  exit 0 (176 tests in 15 suites); the tests named here are among them. That they failed against the stubs was seen in
  the agents' scratch packages only.
- [X] T-R03G2303-019 [P] [US2] (agent C) `AG/CoreTests/AuroraGeodeRecompileTests.swift`:
  `recompileMatchesTheResource(range)` over the 8 `RecompileRange` cases. Authored slots go through `authoredSlots`, a
  generated slot through `compileSlot` with the band's stored authored entries and stored generated entries of lower
  `slot` as seen set and goal counts. The stored entry is found by band and `slot`, never by index; the recompiled one
  is moved to the stored index with `placed` before the canonical bytes of the whole entry (a one-entry catalog's
  `encoded()`) are compared, on the host and on iOS 27.2 alike. Each case asserts its solves (25, 21, 24, 20, 7, 5, 5,
  3) and, through the observer, placements · f! = `solutionCount` on every one. A second test proves that the table
  covers every slot of every band once. Prints `PROBE recompile`. Expected: 100 of 100 entries equal, 110 solves.
  Check: `recompile-measure`, `host-core`. After: 005. Refs: FR-R03G2303-002, FR-R03G2303-007, FR-R03G2303-011,
  US2-AC1, SC-R03G2303-004, SC-R03G2303-007. — Verified 2026-12-26: `host-core-r3` exit 0 (176 tests in 15 suites); the
  tests named here are among them. That they failed against the stubs was seen in the agents' scratch packages only.
- [X] T-R03G2303-020 [P] [US2] (agent C) Digest and load tests in `AuroraGeodeCurriculumTests.swift`:
  `modelCatalogDigest` (the full `264830f1…` value) and `pinnedCatalogDigest` ("RECORD" at first); the non-failing
  helper prints both digest lines and compares once pinned; the digest rebuilt in the test from "aurora-geode" and the
  lines "<fingerprint> <moveCount> <target line>", first and last line as in contracts/catalog-resource.md;
  `encoded()` equals the resource bytes, one final LF; `loadTimeIsPrinted` calls `load()` once, prints `PROBE load` and
  asserts only the count; band index 0 compiled twice gives equal bytes; the seed + 1 fixture through `compileSlot`.
  Expected: pass on the resource. Check: `host-core`, then `pin`. After: 014. Refs: FR-R03G2303-002, FR-R03G2303-011,
  US2-AC1, US2-AC2, SC-R03G2303-004, SC-R03G2303-009. — Verified 2026-12-26: `host-core-r3` exit 0 (176 tests in 15
  suites); the tests named here are among them. That they failed against the stubs was seen in the agents' scratch
  packages only.
- [X] T-R03G2303-021 [US2] (agent A) `AuroraGeodeCurriculum.swift`, part 2: `digest` through
  `CurriculumText.catalogDigest`, `encoded()` through `CurriculumDocument.encoded(using: CanonicalJSON.encoder)` with
  the stored entry of contracts/catalog-resource.md §Form (`idea` kept as text), `resourceBytes()` through
  `CurriculumText.resourceData(bundle: .module, name:)`, and `load()` = `resourceBytes()` then `decode`. A missing
  resource throws `.resource`. Expected: 020's round trip passes. Check: `host-core`. After: 008, 020. Refs:
  FR-R03G2303-011, US2-AC2. — Verified 2026-12-26: `host-core-r3` exit 0 (176 tests in 15 suites) on the installed
  source; the tests written for it pass.

## Phase 5: US3 — Each crystal is unique, reachable, proven and fair (P1)

**Goal**: one placement, reachable in exactly the stated moves. **Independent test**: the certificate and plain oracles.

- [X] T-R03G2303-022 [P] [US3] (agent C) `AG/CoreTests/AuroraGeodeOracleTests.swift`, proof half: over the 8
  `ProofRange` cases, `solve` at the default budget gives `solved` with the stored moves, target and work,
  `solutionCount` = f! with every certificate solution a relabeling of the stored target; `verifyCertificate` returns
  f!; `verify` holds; at most 2 free sources; work at most 38,168. A test proves that the table covers 100 levels
  once. Another: 100 distinct keys and fingerprints, at most 2 levels per goal and band, 95 goals. Prints `PROBE
  proof`. Expected: 100 of 100. Check: `proof-measure`, `host-core`. After: 005. Refs: FR-R03G2303-006,
  FR-R03G2303-007, FR-R03G2303-008, US3-AC1, SC-R03G2303-001, SC-R03G2303-002, SC-R03G2303-003. — Verified 2026-12-26:
  `host-core-r3` exit 0 (176 tests in 15 suites); the tests named here are among them. That they failed against the
  stubs was seen in the agents' scratch packages only.
- [X] T-R03G2303-023 [US3] (agent C) Oracle half, same file, a second parameterised test over the same table: the plain
  count (`AuroraGeodeFixtures.allSettings` judged with `AuroraGeodeReference.aurora`) equals f! and forms one
  placement; the plain breadth-first depth over `AuroraGeodeReference.successors` equals the moves;
  `PuzzleValidator.certify` with uniqueness `.none`, `minLength` 1, `maxLength` = moves, `maxBranching` 32 and the
  largest node budget answers `valid`, shortest = moves, 1 solved state, or 2 on exactly ag-074, ag-076, ag-091,
  ag-096, ag-097 and ag-100. One level at a time. It calls no compiler, counter or solver. Prints `PROBE oracle`.
  Expected: 100 of 100. Check: `proof-measure`, `host-core`. After: 022. Refs: FR-R03G2303-007, US3-AC2,
  SC-R03G2303-002. — Verified 2026-12-26: `host-core-r3` exit 0 (176 tests in 15 suites); the tests named here are among
  them. That they failed against the stubs was seen in the agents' scratch packages only.
- [X] T-R03G2303-024 [P] [US3] (agent B) `mirroredAndRelabeledCopiesAreRefused` in `AuroraGeodeCompilerTests.swift`:
  the ag-062 copies of §Fixtures through `finish`: `duplicate` at band index 3, `untaught` at 2, accepted at 3 with an
  empty seen set; a third level of one goal `repeatGoal` (band 1, slot 4, k 5 after the slots before it). Expected:
  fail against the stubs, pass with 012. Check: `host-core`. After: 011. Refs: FR-R03G2303-008, SC-R03G2303-003, edge
  case E7. — Verified 2026-12-26: `host-core-r3` exit 0 (176 tests in 15 suites); the tests named here are among them.
  That they failed against the stubs was seen in the agents' scratch packages only.
- [X] T-R03G2303-025 [US3] (Lead) Read agent A's compiler and agent C's oracle file side by side before installation.
  Expected: no oracle calls `placements`, `AuroraGeodeCrystal.exits` or the solver in its plain half, and no test
  value was taken from A's output. Check: the notes in the tick; no run-check. After: 016, 023. Refs: FR-R03G2303-007. —
  Verified 2026-12-26: read side by side before the install: the plain half of the oracle file calls no `placements`,
  `exits` or solver.

## Phase 6: US4 — An authored teaching sequence (P2)

**Goal**: two notes and two ideas open each band. **Independent test**: read tags, notes and ideas.

- [X] T-R03G2303-026 [P] [US4] (agent C) Authored tests in `AuroraGeodeCurriculumTests.swift`: entries 0 and 1 of each
  band are authored, in order, with the recipe's tag, note and search index and the literals of spec §Authored levels
  (size, cuts, start, locks, targets, moves, budget); position 0 uses the first idea and lacks the second; position 1
  uses the second; no other entry has a tag or note; moves 2, 1, 2, 3, 3, 3, 4, 4, 5, 5; no entry uses an idea of a
  later band; ideas used by spill 89, turn 88, anchor 72, bevel 60, trio 40, twin 28, prism 25, overlap 24, trek 10,
  wide 6 levels. Expected: pass on the resource. Check: `host-core`. After: 020. Refs: FR-R03G2303-009, US4-AC1,
  US4-AC2, SC-R03G2303-005. — Verified 2026-12-26: `host-core-r3` exit 0 (176 tests in 15 suites); the tests named here
  are among them. That they failed against the stubs was seen in the agents' scratch packages only.
- [X] T-R03G2303-027 [US4] (Lead) Read the ten notes against their levels before `resource-write`: each is true of its
  crystal, targets, locks and witness, and is plain English of at most 80 characters. A rewording goes through agent
  A's file only and before 035. Expected: ten confirmed notes. Check: the list in the tick; the digest does not cover
  notes, the byte comparison does. After: 004, 009. Refs: FR-R03G2303-009. — Verified 2026-12-26: all ten notes read
  against their levels before `resource-write`; each is true of its crystal (the widest generated crystal before ag-081
  has 7 sides, then 8).

## Phase 7: US5 — Refusals and reports (P2)

**Goal**: everything bad fails closed with a typed error. **Independent test**: bad manifests, recipes and resources.

- [X] T-R03G2303-028 [P] [US5] (agent C) The 35 tampers of contracts/catalog-resource.md §Tests in
  `AuroraGeodeCurriculumTests.swift`, one parameterised case per tamper (`@Test(arguments:)`), each built on the
  parsed tree of the stored file. Every tamper that holds entries, but for the two of S17, carries a digest recomputed
  from its own tree. S4 exchanges the bands of ag-020 and ag-021; the second S15 tamper stores the second breaking
  edit with its own right reason. The mirrored copy of ag-063 in place of ag-064 takes its target, witness and
  contrast from a solve of the mirrored level. Each asserts the error case and, for `resource`, the step through
  `refusal(of:)`. The count per step and the total (35) are checked, and the untouched tree decodes. Expected: 35 of
  35 refused at their named step. Check: `host-core`. After: 026. Refs: FR-R03G2303-011, US5-AC3, SC-R03G2303-007. —
  Verified 2026-12-26: `host-core-r3` exit 0 (176 tests in 15 suites); the tests named here are among them. That they
  failed against the stubs was seen in the agents' scratch packages only.
- [X] T-R03G2303-029 [P] [US5] (agent B) Compile refusals in `AuroraGeodeCompilerTests.swift`:
  `unfillableBandNamesItsCounts` gives exactly `exhausted(band: 0, level: 2, rejections: ["ambiguous": 1])` and no
  catalog; recipe 0 with search 7 gives `recipe(index: 0, reason: "idea")`, with search 0 `recipe(index: 0, reason:
  "ambiguous")`; `compileBand` at 5 and `compileSlot` at slots 1 and 20 are refused as in 016. Expected: fail against
  the stubs. Check: failing names from `<clone>`; pass in `host-core`. After: 024. Refs: FR-R03G2303-009,
  FR-R03G2303-010, FR-R03G2303-012, US5-AC2, SC-R03G2303-007. — Verified 2026-12-26: `host-core-r3` exit 0 (176 tests in
  15 suites); the tests named here are among them. That they failed against the stubs was seen in the agents' scratch
  packages only.
- [X] T-R03G2303-030 [US5] (agent A) `AuroraGeodeCurriculum.swift`, part 3: `decode` through
  `CurriculumDocument.decodeCatalog` with S0 … S17 in the order of contracts/catalog-resource.md, S6 … S15 entry by
  entry, S16 after all entries, the target text strict ("the parsed setting's `line` must equal the stored text"), S15
  equal to `AuroraGeodeSolver.contrast(_:target:)`. One internal `checked(_:)` throws a `Refusal` that names its step;
  `decode` throws that refusal's public error and `refusal(of:)` returns its name, so there is no second decoder. No
  solve; each key is computed once. Expected: 028 passes. Check: `host-core`; `load-measure`. After: 021, 028. Refs:
  FR-R03G2303-011, FR-R03G2303-012, US5-AC3, SC-R03G2303-009. — Verified 2026-12-26: `host-core-r3` exit 0 (176 tests in
  15 suites) on the installed source; the tests written for it pass.

**Checkpoint**: nine files handed over.

## Phase 8: Install, measure, resource and pin (lead)

- [X] T-R03G2303-031 (Lead) Install the nine files. Scan each: LF, line length, the source rules of §Conventions, no
  "RECORD" but the digest pin, only frozen names; compare every cross-file name with its declaration. From here the
  lead is the only writer. Expected: `git status --short` adds only the nine files, the bootstrap and the
  `Package.swift` line. Check: the scan output in the tick. After: 006 … 030. Refs: FR-R03G2303-002, FR-R03G2303-012. —
  Verified 2026-12-26: nine files installed and scanned; every cross-file name found; the only "RECORD" was the digest
  pin.
- [X] T-R03G2303-032 (Lead) Build. Expected: "Build complete!", no new warning in `AG`. Check: run-check `build`.
  After: 013, 031. Refs: FR-R03G2303-012. — Verified 2026-12-26: `build` exit 0.
- [X] T-R03G2303-033 (Lead) Counter against solver. Expected: 1 test passed. A difference stops the gate: corner ties
  first (`exits` may return two facets). Check: run-check `counter-solver`. After: 032. Refs: FR-R03G2303-005,
  FR-R03G2303-007. — Verified 2026-12-26: `counter-solver` exit 0, 1 test.
- [X] T-R03G2303-034 (Lead) Full probe. Expected: ten range cases, accepted 92, 57, 99, 38, 14 by band and the
  rejections of §Fixtures; `compileTimeOfTheCatalog` runs with it (about 40 s); a non-zero test count. A difference is
  traced draw by draw from the first draft on. Check: run-check `probe-full`. After: 033. Refs: FR-R03G2303-004,
  SC-R03G2303-007. — Verified 2026-12-26: `probe-full` exit 0; accepted 92, 57, 99, 38, 14 by band and 236, 309, 197,
  872, 2,482 attempts, as the model.
- [X] T-R03G2303-035 [US1] (Lead) Write the resource, alone. Expected: "Test run with 1 test in 1 suite passed",
  `PROBE curriculum-model-digest equal`, attempts 236, 309, 197, 872, 2,482, agreement on 110 solves, bytes and
  seconds noted. On `differ`, compare the slot lines with research D7 and stop. The next build copies the file. Check:
  run-check `resource-write`. After: 027, 034. Refs: FR-R03G2303-001, FR-R03G2303-011, US1-AC1. — Verified 2026-12-26:
  `resource-write` exit 0, 1 test; digest `264830f1…`, model digest equal, 110 agreeing solves, 72,253 bytes, 37.7 s of
  compile time.
- [X] T-R03G2303-036 [US2] (Lead) Measure `load()`, alone. Expected: 1 test executed and `PROBE load seconds` at most
  1.0 s with 100 entries, quoted in the tick; exit 0 alone does not prove the budget. Check: run-check `load-measure`.
  After: 035. Refs: FR-R03G2303-011, SC-R03G2303-009. — Verified 2026-12-26: `load-measure` exit 0, 1 test: `PROBE load
  seconds=0.335 entries=100`.
- [X] T-R03G2303-037 [US2] (Lead) Only if 036 prints more than 1.0 s: first `sample` the run and remove waste in the
  key code, then measure again. If still above, the fallback of FR-R03G2303-011: only the geometry keys of S16 move,
  to the host test `mirroredCopyFailsTheKeyTest` over the stored entries; `decode` keeps `hasDistinctLevels(_:)`, and
  S15 stays. Expected: `load-measure-r2` at most 1.0 s; 34 of 35 tampers refused by `decode`, the mirrored ag-063 by
  that host test. Not expected: a scratch decoder took 0.34 s. Otherwise ticked "not needed" with the measured value.
  Check: run-check `load-measure-r2`, same argv as 036. After: 036. Refs: FR-R03G2303-011, SC-R03G2303-007,
  SC-R03G2303-009. — Verified 2026-12-26: not needed: `load-measure` printed 0.335 s.
- [X] T-R03G2303-038 [US2] (Lead) Measure the recompiles. Expected: 100 entries equal, 110 solves; each `PROBE
  recompile` case at most 10 s serial. A longer case is split by slots, then `recompile-measure-r2`. Check: run-check
  `recompile-measure`. After: 037. Refs: FR-R03G2303-002, SC-R03G2303-004, SC-R03G2303-007. — Verified 2026-12-26:
  `recompile-measure` exit 0; eight cases, the longest 8.0 s serial.
- [X] T-R03G2303-039 [US3] (Lead) Measure proofs and oracles. Expected: 8 proof and 8 oracle cases pass, each at most
  10 s serial. A longer case is split by places (case 7 is one level and cannot be), then `proof-measure-r2`. Check:
  run-check `proof-measure`. After: 037. Refs: FR-R03G2303-007, SC-R03G2303-002. — Verified 2026-12-26: `proof-measure`
  exit 0, but the oracle case of places 11 … 19 took 12.9 s, so it was split into 11 … 14 and 15 … 19 (nine cases);
  `proof-measure-r2` exit 0, the longest case 8.69 s serial.
- [X] T-R03G2303-040 (Lead) CI-mode probe. Expected: the CI counts of §Fixtures, both tool tests no-ops, the resource
  unchanged. Check: run-check `probe`. After: 038, 039. Refs: FR-R03G2303-010. — Verified 2026-12-26: `probe` exit 0, 5
  tests; accepted 12, 12, 12, 6, 1 of 100 attempts per band; both tool tests did nothing.
- [X] T-R03G2303-041 [US2] (Lead) First RECORD run. Expected: exit 0, 14 suites (9 old, 5 new), more than 110 tests,
  no case over 30 s, the digest printed. Check: run-check `host-core`. After: 040. Refs: FR-R03G2303-011. — Verified
  2026-12-26: `host-core` exit 0, 175 tests in 14 suites, digest `264830f1…`.
- [X] T-R03G2303-042 [US2] (Lead) Second RECORD run on the same tree. Expected: the same test count and digest as 041,
  equal to `modelCatalogDigest`. If not equal, no pin is written. Check: run-check `host-core-r2`. After: 041. Refs:
  FR-R03G2303-011, SC-R03G2303-004. — Verified 2026-12-26: `host-core-r2` exit 0, 175 tests in 14 suites, the same
  digest, equal to the model's.
- [X] T-R03G2303-043 [US2] (Lead) Pin. Write the digest printed by 041 and 042 into `pinnedCatalogDigest`. Expected:
  the suite passes with a non-zero test count. Check: run-check `pin`. After: 042. Refs: FR-R03G2303-011, US2-AC2. —
  Verified 2026-12-26: `pin` exit 0 with the printed digest.
- [X] T-R03G2303-044 [US2] (Lead) Pin set. Expected: "Test run with 1 test in 1 suite passed". Check: run-check
  `pin-set`. After: 043. Refs: SC-R03G2303-004. — Verified 2026-12-26: `pin-set` exit 0, 1 test in 1 suite.
- [X] T-R03G2303-045 (Lead) The whole target on the sealing tree. Expected: 15 suites, one test more than 041, the 110
  old tests among them. Check: run-check `host-core-r3`. After: 044. Refs: SC-R03G2303-001 … SC-R03G2303-008. — Verified
  2026-12-26: `host-core-r3` exit 0, 176 tests in 15 suites.
- [X] T-R03G2303-046 (Lead) Old files and declarations. Expected: `g2301-unchanged` and `g2302-unchanged` list
  nothing; `documented-decls` prints 208 (140 + 68, unless converge changed the surface) and undocumented 0;
  `documented-api` exits 0. Check: the four run-checks, read one by one. After: 045. Refs: FR-R03G2303-012,
  SC-R03G2303-008. — Verified 2026-12-26: `g2301-unchanged` and `g2302-unchanged` list nothing; `documented-decls` 208,
  0 undocumented; `documented-api` exit 0.
- [X] T-R03G2303-047 (Lead) Compiler checks and neighbours. Expected: `type-check-scan` has no warning in this gate's
  files (after a cold stop at 540 s the rerun reuses the cache); `compile-time` prints release seconds per band, on
  which nothing depends; `round03-curricula` passes every curriculum, test count quoted; `api-baseline` passes with no
  change of this gate in `docs/api`. Check: the four run-checks, read one by one. After: 046. Refs: FR-R03G2303-012,
  SC-R03G2303-008. — Verified 2026-12-26: type-check-scan-r2 exit 0, 0 slow expressions, all 25 files compiled again (type-check-scan, also exit 0, had reused old objects and proves nothing); compile-time exit 0, 2.4 s for all bands in release; round03-curricula exit 0, 23 suites, 560 tests; api-baseline exit 0, 6,571
- [X] T-R03G2303-048 (Lead) **Curriculum commit**: three Core files, six test files, the resource, the one-line
  `Package.swift` hunk, the check records, the ticks. Its push waits for 053 (and 054), because a slow group a would
  turn CI red; if another gate pushes `main` in between, the commit goes with it, and 053 is then read before the next
  push. Expected: `git show --stat` lists only these; the staged resource equals the tested one. Check: `git show
  --stat HEAD`; `python3 scripts/prepush_scan.py` exit 0. After: 047. Refs: FR-R03G2303-011. — Verified 2026-12-26:
  committed with this tick after `round03-curricula` (exit 0, 23 suites) and `api-baseline` (6,571, unchanged);
  `type-check-scan` and `compile-time` of T-047 follow in one cold run after the next installs. The staged resource is
  the file of `resource-write` (72,253 bytes).
- [X] T-R03G2303-049 [US2] (Lead) A second whole compile on the committed tree. Expected: `resource-write-r2` prints
  the same digest and byte count; `resource-equal` lists nothing. Check: run-checks `resource-write-r2`, then
  `resource-equal`. After: 048. Refs: FR-R03G2303-002, US2-AC1, SC-R03G2303-004. — Verified 2026-12-26: resource-write-r2 exit 0, digest 264830f1… and 72,253 bytes as before; resource-equal exit 0, no file listed
- [X] T-R03G2303-050 (Lead) Nothing shared changed: compare the curriculum commit with its parent over the shared
  paths, since other gates change VisualCore meanwhile. Expected: `vc-unchanged` lists nothing. Only if a shared file
  did change: the two reference chunks run, each alone, with `///` docs and baseline lines; otherwise the tick says
  "reference not needed". A later commit of this gate under `Packages/` repeats it as `vc-unchanged-r2`. Check:
  run-check `vc-unchanged`; if needed `reference-1` and `reference-2`. After: 048. Refs: FR-R03G2303-012,
  SC-R03G2303-008. — Verified 2026-12-26: vc-unchanged exit 0; reference not needed

**Checkpoint**: US1 … US5 proven on the host, digest pinned.

## Phase 9: iOS 27.2 and the CI group (lead)

- [X] T-R03G2303-051 [US2] (Lead) Make the export from HEAD after 048, outside ~/Documents: `git archive HEAD` (whole
  tree) unpacked into an emptied `<export>`, then `cp -c -R` of `External/projectm-ios/Build/ANGLEFrameworks` to the
  same relative place. Only this gate's own folder is ever removed. The check record stores its relative form, so its
  name holds no session id. Expected: HEAD and the tree hashes of `Packages/ExperiencesRound03` and
  `Packages/VisualCore` noted. Check: `diff -r Packages/ExperiencesRound03/AuroraGeode
  <export>/Packages/ExperiencesRound03/AuroraGeode` is empty. After: 049. Refs: SC-R03G2303-004. — Verified 2026-12-26: export of 17f3b54c9 (trees 6d2d1d8d6fec and 41019a64bb1f); `diff -r` of this gate's folder is empty; the ANGLE frameworks are APFS copies.
- [X] T-R03G2303-052 [US2] (Lead) iOS 27.2, the gate's one simulator pass. Expected: the test count of 045, the pinned
  digest equal, no failure. A cold build stopped at the limit is continued as `core-27-r2`, whose derived data in the
  export are reused; "timed out while preparing to run tests": `sample` the simulator's xctest process before any
  retry. Check: run-check `core-27`; scan the record at once for forbidden paths. After: 051. Refs: US2-AC2,
  SC-R03G2303-004. — Verified 2026-12-26: `core-27`: 176 tests in 15 suites as on the host, digest 264830f1…0455 equal to the pin, 0 failures.
- [X] T-R03G2303-053 (Lead) Group a mirror, alone. Copy the filter that names `AuroraGeode` from ci.yml verbatim at run
  time (group a, line 296 at tasks time). Expected: exit 0, each test-run line quoted, the elapsed seconds judged: up
  to 432 s nothing; above 432 s noted in the evidence note; 459 s or more, or a stop at 540 s, starts 054. Base
  335.4 s, forecast 365 … 485 s. A test is never shortened or dropped to fit. Check: run-check `ci-mirror-a`. After:
  048. Refs: SC-R03G2303-008. — Verified 2026-12-26: `ci-mirror-a` exit 0 in 353 s with the committed filter of eight
  games, below the 432 s warning line.
- [X] T-R03G2303-054 (Lead) Only if 053 fires: move `AuroraGeode` from group a to a new group alone at the next free
  letter (g at analyze, since f is Color Vaults'), after reading every filter and letter again, with a dated comment,
  in **its own commit** with these checks. Expected: both groups below 459 s, and each round-three suite in exactly
  one group. Otherwise ticked "not needed" with the seconds of 053. Check: run-checks `ci-mirror-<letter>` and
  `ci-mirror-a-r2`. After: 053. Refs: SC-R03G2303-008. — Verified 2026-12-26: not due; T-R03G2303-053 measured 353 s.
- [X] T-R03G2303-055 (Lead) **Evidence commit**: the records of 049 … 054, the measured seconds, counts and byte size
  in `research.md`, the evidence note, the ticks; then the first push. Expected: every planned figure has a measured
  value with its check name. Check: `git show --stat HEAD`; `prepush_scan.py` exit 0; push. After: 050, 052, 054.
  Refs: archived prompt (evidence). — Verified 2026-12-26: committed with this tick; every planned figure in quickstart.md names its check, those of T-056 … T-062 excepted; the push follows with the next passing scan

## Phase 10: Polish and close (lead)

- [X] T-R03G2303-056 (Lead) Script tests, three parts one after another, with nothing else running and no ledger write
  until each ends. Expected: "OK" with a non-zero count in each. Check: run-checks `script-tests-a`, `script-tests-b`,
  `script-tests-c`, each with `--timeout 900`. After: 055. Refs: SC-R03G2303-008. — Verified 2026-12-26: script-tests-a, -b and -c exit 0, 557, 508 and 356 tests
- [X] T-R03G2303-057 (Lead) **Docs commit**: the R03-G23 row and date in `README.md` (as a blob); "Last updated" and an
  R03-G23-03 entry in `docs/automatedtesting.md` (test and suite counts, serial seconds, load time, group seconds,
  lessons). Every figure is copied from a log. Expected: only this gate's lines are staged. Check: `git diff
  --cached`; `prepush_scan.py` exit 0; push. After: 055. Refs: CLAUDE.md rules 16 and 17. — Verified 2026-12-26: README row and the R03-G23-03 entry of docs/automatedtesting.md are committed
- [X] T-R03G2303-058 (Lead) Document checks. Expected: both exit 0. Check: run-checks `docs` and `autocreator`. After:
  057. Refs: archived prompt (documentation). — Verified 2026-12-26: docs and autocreator exit 0
- [X] T-R03G2303-059 (Lead) CI read. `gh run list` finds the run of the last pushed code commit. Expected: conclusion
  success for a stated headSha. Work never waits for a queued run: by the owner's ruling of 2026-12-26 the read may be
  deferred; the gate record then says "CI read deferred" with the run id and no claim of success, and the read is done
  later. A failure is fixed before the next gate. Check: run-check `ci-read`, or the deferral sentence. After: 057.
  Refs: SC-R03G2303-008. — Verified 2026-12-26: CI read deferred (owner's ruling of 2026-12-26). Run 52036946061 was pending; runs 52025726166 and 52023867461 were cancelled, no green run is claimed. The commits of this gate are not pushed yet
- [X] T-R03G2303-060 (Lead) Reconcile the documents with the source: contracts, data model, quickstart and plan take
  the installed names, signatures, ranges and counts; the hand-over line for R03-G23-04 (check ag-081 … ag-100 first)
  is kept; every FR, SC, scenario, edge case and tamper has a passing test. Expected: no open difference. Check: the
  difference list in the tick; `docs-r2` if a file changed. After: 058. Refs: all. — Verified 2026-12-26: nine documents
  reconciled with the installed code (A31 … A46), the longest serial case corrected to 8.69 s; the open values name
  their checks.
- [X] T-R03G2303-061 (Lead) Converge: invoke the converge skill; implement what it appends through the implement
  skill; repeat until a run appends nothing. A code change repeats `host-core-r4` onwards, `pin-set-r2` onwards,
  `vc-unchanged-r2` and, if a shipped or test file changed, `core-27-r2` or the next free name. Expected: the last run
  appends no task. Check: its result, quoted. After: 060. Refs: all. — Verified 2026-12-26: converge round 1 appended nothing (12 requirements, 11 scenarios, 8 edge cases, S0 … S17)
- [X] T-R03G2303-062 (Lead) Close. No "RECORD" pin in `AG/CoreTests`, all tasks ticked, tree clean for this gate's
  paths. `python3 scripts/planning_index.py build`, then `catalog` as the last run-check, then seal and record with
  `scripts/migration_ledger.py`, then the README row, commit, scan and push. Expected: the gate recorded with the CI
  statement of 059; `next` names the next gate. Check: run-check `catalog`; the output of `status`. After: 056, 059,
  061. Refs: all. — Verified 2026-12-26: catalog exit=0 (catalog last); 36 passing, 0 failed attempts; record R03-G23-03 pass; README row "R03-G23-03 pass (2026-12-26)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Run-check map (39 names of plan §Run-checks, each in exactly one task)

35 are planned; F1 … F4 are conditional. Reruns keep the argv under a new name. In an argv the `\|` of a table row is
a plain `|`. Every argv equals the plan's; its "as row n" and block forms are written out here.

| # | Name | Task | Argv |
|---|---|---|---|
| 1 | `baseline-head` | T-R03G2303-002 | `git diff --exit-code --stat 13335b7f8 HEAD -- Packages/ExperiencesRound03/AuroraGeode Packages/VisualCore/Sources/VisualCoreMath Packages/VisualCore/Sources/VisualCoreSimulation` |
| 2 | `documented-decls-before` | T-R03G2303-003 | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/AuroraGeode --baseline .build/r03g2303-ag-api-before.txt --update` |
| 3 | `build` | T-R03G2303-032 | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` |
| 4 | `counter-solver` | T-R03G2303-033 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCompilerTests/counterEqualsTheSolver` |
| 5 | `probe-full` | T-R03G2303-034 | `env VC_PROBE_FULL=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeProbeTests` |
| 6 | `resource-write` | T-R03G2303-035 | `env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeProbeTests/writeCurriculum` |
| 7 | `load-measure` | T-R03G2303-036 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter AuroraGeodeCurriculumTests/loadTimeIsPrinted` |
| 8 | `recompile-measure` | T-R03G2303-038 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter AuroraGeodeRecompileTests` |
| 9 | `proof-measure` | T-R03G2303-039 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter AuroraGeodeOracleTests` |
| 10 | `probe` | T-R03G2303-040 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeProbeTests` |
| 11 | `host-core` | T-R03G2303-041 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCoreTests --skip AuroraGeodeCurriculumPinSetTests` |
| 12 | `host-core-r2` | T-R03G2303-042 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCoreTests --skip AuroraGeodeCurriculumPinSetTests` |
| 13 | `pin` | T-R03G2303-043 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCurriculumTests` |
| 14 | `pin-set` | T-R03G2303-044 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCurriculumPinSetTests` |
| 15 | `host-core-r3` | T-R03G2303-045 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCoreTests` |
| 16 | `resource-write-r2` | T-R03G2303-049 | `env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeProbeTests/writeCurriculum` |
| 17 | `resource-equal` | T-R03G2303-049 | `git diff --exit-code --stat HEAD -- Packages/ExperiencesRound03/AuroraGeode/Core/Resources/AuroraGeodeCurriculum.json` |
| 18 | `g2301-unchanged` | T-R03G2303-046 | `git diff --exit-code --stat 13335b7f8 -- Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeLevel.swift Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeCrystal.swift Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodePlay.swift Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodePuzzle.swift Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeCounterexampleTests.swift Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeCrystalTests.swift Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeLevelTests.swift Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodePlayTests.swift Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodePuzzleTests.swift Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeTestFixtures.swift` |
| 19 | `g2302-unchanged` | T-R03G2303-046 | `git diff --exit-code --stat 13335b7f8 -- Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeSolver.swift Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeReplay.swift Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeSolverTests.swift Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeSolverWorstTests.swift Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeSolverProbeTests.swift Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeReplayTests.swift` |
| 20 | `vc-unchanged` | T-R03G2303-050 | `git diff --exit-code --stat <curriculum commit>^ <curriculum commit> -- Packages/VisualCore/Sources Packages/VisualCore/Tests Packages/VisualCore/Package.swift Packages/VisualCoreRendering docs/api` |
| 21 | `documented-decls` | T-R03G2303-046 | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/AuroraGeode --baseline .build/r03g2303-ag-api.txt --update` |
| 22 | `documented-api` | T-R03G2303-046 | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/AuroraGeode` |
| 23 | `type-check-scan` | T-R03G2303-047 | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| 24 | `compile-time` | T-R03G2303-047 | `env VC_PROBE_FULL=1 timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter AuroraGeodeProbeTests/compileTimeOfTheCatalog` |
| 25 | `round03-curricula` | T-R03G2303-047 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter CurriculumTests` |
| 26 | `api-baseline` | T-R03G2303-047 | `python3 scripts/check_public_api.py` |
| 27 | `core-27` | T-R03G2303-052 | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeCoreTests --result-name r03g2303-core-27` |
| 28 | `ci-mirror-a` | T-R03G2303-053 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'BesselFountain\|GradientLocksmith\|ColorAlchemySpires\|HarmonicArchipelago\|PhotonOrchard\|AuroraGeode\|SnowflakeFoundry\|GeodeLocksmith'` (as committed at tasks time; re-read) |
| 29 | `docs` | T-R03G2303-058 | `python3 scripts/validate_docs.py` |
| 30 | `autocreator` | T-R03G2303-058 | `python3 scripts/validate_autocreator.py` |
| 31 | `script-tests-a` | T-R03G2303-056 | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` |
| 32 | `script-tests-b` | T-R03G2303-056 | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` |
| 33 | `script-tests-c` | T-R03G2303-056 | `python3 scripts/test_scripts.py -k 'tool_tests_*'` |
| 34 | `ci-read` | T-R03G2303-059 | `gh run view <run id> --json conclusion,headSha,status,workflowName` |
| 35 | `catalog` | T-R03G2303-062 | `python3 scripts/build_catalog.py --check` |
| F1 | `ci-mirror-<letter>` | T-R03G2303-054 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'AuroraGeode'` (conditional) |
| F2 | `ci-mirror-a-r2` | T-R03G2303-054 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'BesselFountain\|GradientLocksmith\|ColorAlchemySpires\|HarmonicArchipelago\|PhotonOrchard\|SnowflakeFoundry\|GeodeLocksmith'` (conditional; re-read) |
| F3 | `reference-1` | T-R03G2303-050 | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` (conditional) |
| F4 | `reference-2` | T-R03G2303-050 | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` (conditional) |

## Coverage

| Requirement | Tasks |
|---|---|
| FR-R03G2303-001 100 levels, 5 × 20 | 008, 014, 016, 035 |
| FR-R03G2303-002 pure and deterministic | 009, 010, 016, 019, 020, 031, 038, 049 |
| FR-R03G2303-003 band shapes, at most 2 free sources, manifest checked first | 006, 008, 009, 014 |
| FR-R03G2303-004 draw order, walk, target | 007, 010, 015, 034 |
| FR-R03G2303-005 counter and repair | 007, 010, 033 |
| FR-R03G2303-006 pre-check, solve, acceptance | 011, 012, 016, 022 |
| FR-R03G2303-007 one placement, plain oracles, certify, counter = solver | 007, 019, 022, 023, 025, 033, 039 |
| FR-R03G2303-008 no shared key or fingerprint, goal cap | 011, 012, 016, 022, 024 |
| FR-R03G2303-009 authored levels and ideas | 009, 011, 012, 026, 027, 029 |
| FR-R03G2303-010 bounded attempts, report | 014, 015, 016, 029, 040 |
| FR-R03G2303-011 digest, resource, load budget, variety, world | 013, 014, 016, 017, 018, 019, 020, 021, 028, 030, 035, 036, 037, 041, 042, 043, 048 |
| FR-R03G2303-012 typed errors, shared helpers, new files only | 003, 005, 006, 008, 012, 016, 029, 030, 031, 032, 046, 047, 050 |

| Success criterion | Tasks |
|---|---|
| SC-R03G2303-001 100 levels, all witnesses verify | 014, 022, 045 |
| SC-R03G2303-002 one placement, plain count and depth | 022, 023, 039, 045 |
| SC-R03G2303-003 distinct; copies refused | 022, 024, 045 |
| SC-R03G2303-004 digest on host and iOS 27.2 | 004, 018, 019, 020, 038, 042, 044, 045, 049, 051, 052 |
| SC-R03G2303-005 authored first, no early idea | 026, 045 |
| SC-R03G2303-006 moves rise, medians | 014, 045 |
| SC-R03G2303-007 refusals and model counts | 004, 006, 007, 011, 014, 015, 019, 028, 029, 034, 037, 038, 045 |
| SC-R03G2303-008 old pins, VisualCore, CI group time | 002, 003, 045, 046, 047, 050, 053, 054, 056, 059 |
| SC-R03G2303-009 `load()` at most 1.0 s | 020, 030, 036, 037 |

| Acceptance scenario | Tasks |
|---|---|
| US1-AC1 100 levels, ids in order | 014, 035 |
| US1-AC2 moves never decrease, medians | 014 |
| US2-AC1 compiled twice, equal bytes | 019, 020, 049 |
| US2-AC2 loaded digest equals the pin | 020, 021, 043, 052 |
| US3-AC1 `solved`, f!, certificate | 022 |
| US3-AC2 plain count and depth | 023 |
| US4-AC1 authored pair, tags | 026 |
| US4-AC2 no idea early | 026 |
| US5-AC1 first bad value named | 006 |
| US5-AC2 unfillable band, no partial catalog | 029 |
| US5-AC3 tampered resource refused | 028, 030 |

| Edge case (spec order) | Tasks |
|---|---|
| E1 one source, many placements | 007 |
| E2 swapped twins | 007, 011 |
| E3 a walk that comes back: `invalidLevel` | 011 |
| E4 a walk that folds: `outOfBand` | 011 |
| E5 a flagged level: `unverified` | 011 |
| E6 cuts that leave no side: `shape` | 007 |
| E7 `repeatGoal`, `duplicate` | 024 |
| E8 the repair runs out: `ambiguous` | 007 |

| Tampers (all in 028) | Count | Error |
|---|---|---|
| S0 not JSON; missing `entries`; an unknown edit kind; uppercase seed | 4 | `resource` |
| S1 schema 0; schema 2 | 2 | `schema(0)`, `schema(2)` |
| S2 another id | 1 | `resource` |
| S3 99 entries; 101 entries | 2 | `resource` |
| S4 the bands of ag-020 and ag-021 exchanged | 1 | `resource` |
| S5 an index out of place; ag-001's level id "ag-1" | 2 | `resource` |
| S6 a start that already solves; side 11; a target on an absent facet | 3 | `resource` |
| S7 one level flagged | 1 | `resource` |
| S8 ag-061 without its lock | 1 | `resource` |
| S9 unparsable; wrong source count; a locked source moved; another aurora | 4 | `resource` |
| S10 last edit dropped; ag-082's last edit first; an edit on a locked source | 3 | `resource` |
| S11 `moveCount` + 1 | 1 | `resource` |
| S12 budget 1 on ag-021 | 1 | `resource` |
| S13 an unknown idea tag on ag-001 | 1 | `resource` |
| S14 ag-003 marked authored; ag-001 without its note | 2 | `resource` |
| S15 another reason; the second breaking edit with its own right reason | 2 | `resource` |
| S16 ag-003 copied into ag-004; a mirrored ag-063 in place of ag-064 | 2 | `resource` |
| S17 one digest digit; budget + 1 with the old digest | 2 | `digest` |
| Total | 35 | |

## Dependencies

- Phase 1 blocks everything; the analyze amendments are in the documents before the agents start.
- Agent chains: A 008, 009, 010, 012, 016, 021, 030. B 007, 011, 024, 029 (compiler tests) and 015, 017 (probe). C
  006, 014, 020, 026, 028 (curriculum tests), 018, 019, and 022, 023.
- A works against B's and C's tests, so 010 waits for 007, 012 for 011, 021 for 020 and 030 for 028. B and C never wait
  for A.
- The lead's chain is 031 to 062 in order; 038 and 039, 049 and 050, and 052 and 053 may swap but never run together.
  056 runs alone.

## Parallel example

After 005: A starts 008 while B writes 007 and C writes 006; then B continues with 011 and 015 while C writes 018, 019
and 022. Three agents, no file with two writers, and the lead does 013, 025 and 027 meanwhile.

## Implementation strategy

1. **MVP**: Phases 1 to 3 with 031 to 035 give the complete catalog with the model's digest.
2. **Proof**: Phases 4 and 5 with 036 to 045 give the digest pin and the oracles.
3. **Teaching and refusals**: Phases 6 and 7. All agent files are installed once, in 031, so each story is tested by
   its own cases rather than by a separate install.
4. **Close**: Phases 9 and 10. Commits: curriculum (048), the CI move alone if it fires (054), evidence (055), docs
   (057), close (062).

## Analyze amendments (2026-12-26)

Made by `/speckit-analyze` (findings N1 … N30 in its report); no box was ticked by them. A1 … A16 settle the points P1
… P16 of the tasks step in order, each as recommended there; A17 onwards are new.

- A1 (P1, `vc-unchanged`): row 20 compares this gate's curriculum commit with its parent. FR-R03G2303-012 and
  SC-R03G2303-008 say "this gate changes no VisualCore file" (050, plan row 20 and its note, CHK051).
- A2 (P2, surfaces): contracts/compiler.md §Internal surface and contracts/catalog-resource.md §Public surface hold the
  Swift declarations. They were compiled with full bodies and real calls to the shared helpers. `compile(_:observe:)`
  replaces the per-band callback; an `Event` carries `exits`, solves, slots and rejections, and the caller reads the
  clock (005, 016, 017).
- A3 (P3, recompile): `placed(_:manifest:index:)` and a comparison of the whole canonical entry (019).
- A4 (P4, simulator): bytes are compared on the host and on iOS 27.2 (plan §Numeric stability, 019).
- A5 (P5, load fallback): only the geometry keys of S16 move, to `mirroredCopyFailsTheKeyTest`; `decode` keeps
  `hasDistinctLevels(_:)` and the contrast (037, FR-R03G2303-011, SC-R03G2303-007, SC-R03G2303-009, plan O6, CHK046).
- A6 (P6, contrast): S15 compares with `AuroraGeodeSolver.contrast(_:target:)`. The mirrored ag-063 takes its contrast
  from its own solve: s0 turn 0, `dark:2.0` (028, 030).
- A7 (P7, tampers): one parameterized case per tamper (028).
- A8 (P8, step names): one internal `checked(_:)` throws `Refusal`; `decode` and `refusal(of:)` both use it (030).
- A9 (P9, tool tests): the spec names `writeCurriculum` and `compileTimeOfTheCatalog` as inert tool tests (017).
- A10 (P10, CI probe): 100 attempts per band with asserted counts (015, plan row 10).
- A11 (P11, fixtures): the tables moved to contracts/compiler.md §Fixtures, their only home.
- A12 (P12, owners): plan §Project Structure and §Order of work have three agents.
- A13 (P13, manifests): 18 invalid manifests, one per check; the recipe whose level lacks its idea is a compile
  refusal (006, 029, SC-R03G2303-007).
- A14 (P14, group letter): "next free letter, read at the edit"; g at analyze (054, spec, plan §CI, CHK058).
- A15 (P15, S4): the tamper exchanges the bands of ag-020 and ag-021; S4 is the position rule, which with S3 implies
  20 entries per band (028).
- A16 (P16, order and doubles): static checks before the curriculum commit, the push after the mirror (plan §Order of
  work 8 … 12); counterexamples 2a and 2b have one test each; a cold export build follows the rerun rule of 052.
- A17 (new, full probe): ten `ProbeRange` cases with their own model counts, because whole bands 3, 4 and 5 took 19.3,
  10.6 and 11.5 s serial (015, 034, plan row 5, research D10).
- A18 (new, what agreement proves): a solved draft has passed the repair, so the 110 solves show a count of 1 only.
  Counts of 0 … 4 are compared on the 24 small levels and up to 188 with the plain count (007, FR-R03G2303-007).
- A19 (new, second S15 tamper): an edit on a locked source did not test the rule of A6; the second breaking edit with
  its own right reason does (028).
- A20 (new, "idea" refusal): the second idea is that of the band's position-1 recipe (FR-R03G2303-009, 029).
- A21 (new, idea bands): `introduction(of:)` decides `untaught`, the shapes' `ideas` are labels; a test holds them
  equal (011).
- A22 (new, draws): how a test counts draws (007).
- A23 (new, `joinBands`): it compares the geometry key only, and that is enough (spec §Rejection as a duplicate).
- A24 (new, tamper digests): which tampers carry a recomputed digest, and its form for a level that does not decode.
- A25 (new, names): `CurriculumDocument.decodeCatalog` (CurriculumStore.swift:37) in the spec.
- A26 (new, declaration count): 68 new public lines, 140 → 208, counted on the compiled copy (046, CHK050).
- A27 (new): checklists/requirements.md says 9 success criteria.
- A28 (new, probe line): it names its attempt range, since a band now prints several lines (plan §Probe lines).
- A29 (new, push): the constitution asks for a push right after each commit; 048 states why and how long this one waits
  and what happens when another gate pushes first.
- A30 (new, ticks): the tick format of constitution VI stands in §Conventions.

## Reconcile amendments (2026-12-26)

Made for T-R03G2303-055 (measured values) and T-R03G2303-060 from the installed sources and the run-check records; no
box, "Verified" line or checklist marker was changed. Open checks are written "after <check>".

- A31 (nine proof ranges): `ProofRange` has nine cases, not the eight of §Range tables. The oracle case of band index 4,
  places 11 … 19, took 12.9 s in `proof-measure`, so it is now 11 … 14 and 15 … 19; the recompile table keeps 8.
- A32 (longest case; the tick is corrected): in `proof-measure-r2` the longest case is the proof of band index 2 with
  8.69 s. The 8.1 s in the
  "Verified" line of T-039 is the longest case of band index 4 only. The bound of 10 s holds either way.
- A33 (30 s rule): three cases passed 30 s in the parallel runs: recompile slots 12 … 16 (31.87 s) and 7 … 11 (30.02 s)
  of band index 4 in `host-core`, and the proof of band index 4, places 0 … 4 (30.40 s) in `host-core-r2`;
  `host-core-r3` stayed below (29.55 s). The spec keeps its rule and states the misses; no range was changed here.
- A34 (counter test parts): `counterEqualsTheSolver` has six cases: the small levels, band indices 0 and 1, and band
  index 2 in three parts (attempts 0 … 45, 46 … 87, 88 … 128).
- A35 (order as executed): the curriculum commit `7498771c0` was made before `type-check-scan` and `compile-time`
  (T-047), and it reached origin with later commits of other gates before `ci-mirror-a` (T-053), so the wait of A29 did
  not hold. A finding of those checks needs a second commit. The README row and the testing entry (T-057) were committed
  early, in `e7e5d48e6`.
- A36 (load): 0.335 s serial (`load-measure`), so the fallback of A5 was not taken: `hasDistinctLevels(_:)` and
  `mirroredCopyFailsTheKeyTest` do not exist, and `decode` refuses all 35 tampers. The 1.2 s printed in two parallel
  runs is not the budget's figure.
- A37 (model reproduced): `resource-write` gave the model's digest, 72,253 bytes, 4,096 attempts, 110 of 110 agreeing
  solves, 259,125 work and 1,504,096 `exits` calls; `probe-full` the ten counts of the full probe; `probe` those of the
  short one. No predicted value differed.
- A38 (names beyond the contracts): the internal names of the installed files are listed in contracts/compiler.md and
  contracts/catalog-resource.md. `standard` ends in `preconditionFailure` if its own check throws, not in the `try!` of
  T-009. `digest` uses the helper overload `catalogDigest(id:entries:line:)`; the bytes are those of the contract.
- A39 (error reasons): the compiler also throws `shape` with "band" and "position", and "level" (which cannot fire);
  the counter returning nil is `invalidLevel`; every source pre-locked is `invalidLevel` in the draft.
- A40 (decoder order): S2 … S5 run before the entry loop, S4 and S5 each over all entries; S9 asks `isSolved`, which
  calls `physicalJudge`.
- A41 (tests beyond the tables): 66 new tests in 6 suites. The contracts now name those their tables lacked, among them
  `targetTextIsStrict`, `bandReportsItsFiguresAndRefusals` and `theFirstDraftOfBandFourWalksToItsStart`. The fan test
  reads the fans through `placements`; the goal cap and distinct keys are in the oracle suite.
- A42 (file sizes): the plan's estimates (1,300 and 1,900 lines) are replaced by the installed 1,892 and 3,200.
  `Package.swift` lines are now :142 … 146.
- A43 (CI letters): group e holds `PendulumTimeglass|TimeLockLabyrinth` (`5063511ad`), f `ColorVaults` (`ca378e829`), g
  `PhaseGarden|MoireObservatory` (`1769e6c06`). The next free letter is h, not the g of A14 and T-054. Group a's filter
  is unchanged. Group a took 353 s; no move.
- A44 (measured values): quickstart §Measured values, plan §Proof and recompile ranges and research §Measurements at
  implement are filled from the records. Open: `type-check-scan`, `compile-time`, `resource-write-r2`, `resource-equal`,
  `vc-unchanged`, `core-27`, `ci-mirror-a`, the script tests, `ci-read`, `catalog`.
- A45 (parallel compile figure): `compileTimeOfTheCatalog` ran beside the ten probe cases in `probe-full`; its band
  seconds are not serial figures. The ten cases print no seconds, so theirs are not measured on the installed code.
- A46 (wording): "proposed", "proposal" and "not yet built" are dropped where the thing exists; spec §Proposed files is
  now §Files, and research §Not verified before implement is now §Measurements at implement.

### Carry-forward

1. X-R03-G23: run `AuroraGeodeCurriculumTests` and `AuroraGeodeRecompileTests` on iOS 26.5; the pinned digest and every
   recompiled entry must hold. Until then no document states an iOS 26.5 result.
2. R03-G23-04: check ag-081 … ag-100 first. They hold the widest crystals (ag-081, 088, 090, 091, 098, 099 have a side
   of 8 or more), three sources and the most solver work (ag-091, 38,168).

### Proof of the requirements

`host-core-r3` (176 tests in 15 suites) runs every host test named here; other checks are named with the row.

| Requirement | Proving test or check |
|---|---|
| FR-R03G2303-001 | `catalogHoldsOneHundredLevelsInOrder` |
| FR-R03G2303-002 | `recompileMatchesTheResource`, `firstBandCompiledTwiceGivesEqualBytes`, `anotherSeedGivesAnotherLevel`; second whole compile after resource-write-r2 and resource-equal; no clock or system random source: read in the source |
| FR-R03G2303-003 | `standardManifestEqualsTheSpec`, `levelsFitTheirBandShapes` |
| FR-R03G2303-004 | `draftFollowsTheDrawOrder`, `aDraftWithoutASideIsRefusedAsShape`, `theFirstDraftOfBandFourWalksToItsStart`, `probe` |
| FR-R03G2303-005 | `counterEqualsAPlainCount`, `counterEqualsTheSolver`, `counterRefusesThreeFreeSources`, `repairLocksTheRuledSource`, `repairStopsAtTheMost`, `fanEqualsTheReadout` |
| FR-R03G2303-006 | `acceptanceChecksUniquenessMovesAndBudget`, `counterexample3a` … `3c`, `lowerBoundTakesTheBestRelabeling`, `everyWitnessVerifies`; reasons no test here reaches are covered by the shared `CurriculumAcceptanceTests`, except `walk`, which cannot fire |
| FR-R03G2303-007 | `rangeIsProvenBySolverAndCertificate`, `plainOraclesAgree`, `counterEqualsTheSolver`; 110 of 110 in `resource-write` |
| FR-R03G2303-008 | `keysAreDistinctAndGoalsAreCapped`, `keysAreEqualUnderEverySymmetryAndRelabeling`, `keysTellLevelsApart`, `imagesPreserveSolving`, `mirroredAndRelabeledCopiesAreRefused`, `aThirdLevelOfOneGoalIsRefused` |
| FR-R03G2303-009 | `authoredLevelsOpenEachBand`, `ideasAreTaughtBeforeTheyAreUsed`, `ideasFollowTheirConditions`, `introductionsAreTheShapesNewIdeas`, `recipesGiveTheStatedLevels`, `badRecipesAreRefused` |
| FR-R03G2303-010 | `unfillableBandNamesItsCounts`, `attemptsAndRejectionsEqualTheModel`, `bandReportsItsFiguresAndRefusals` |
| FR-R03G2303-011 | `digestFollowsItsLineFormat`, `digestIsPinned`, `encodedEqualsTheResourceBytes`, `paletteAndVarietyEqualThePlanner`, `tamperedResourceIsRefusedAtItsStep`, `targetTextIsStrict`; `load-measure` |
| FR-R03G2303-012 | `invalidManifestsNameTheirBadValue`, `valuesOutsideABoundAreRefused`, `valuesOnABoundAreAccepted`, `badRecipesAreRefused`; `api-baseline`; no VisualCore change (`vc-unchanged` exit 0) |
| SC-R03G2303-001 | `catalogHoldsOneHundredLevelsInOrder`, `everyWitnessVerifies` |
| SC-R03G2303-002 | `rangeIsProvenBySolverAndCertificate`, `plainOraclesAgree`, `rangesCoverEveryLevelOnce` |
| SC-R03G2303-003 | `keysAreDistinctAndGoalsAreCapped`, `mirroredAndRelabeledCopiesAreRefused` |
| SC-R03G2303-004 | `digestIsPinned`, `catalogDigestIsPinnedToTheModel` (`pin-set`); second whole compile after resource-write-r2; iOS 27.2 after core-27; iOS 26.5 after X-R03-G23 |
| SC-R03G2303-005 | `authoredLevelsOpenEachBand`, `ideasAreTaughtBeforeTheyAreUsed` |
| SC-R03G2303-006 | `movesRiseWithinAndAcrossBands` |
| SC-R03G2303-007 | `invalidManifestsNameTheirBadValue` (18), `badRecipesAreRefused` (2), `unfillableBandNamesItsCounts`, `counterexample3a` … `3c`, `tamperedResourceIsRefusedAtItsStep` (35), `counterEqualsTheSolver` |
| SC-R03G2303-008 | `g2301-unchanged`, `g2302-unchanged`; no VisualCore change (`vc-unchanged` exit 0); CI group a 353 s |
| SC-R03G2303-009 | `load-measure`: 0.335 s |
| US1 1, 2 | `catalogHoldsOneHundredLevelsInOrder`; `movesRiseWithinAndAcrossBands` |
| US2 1, 2 | `recompileMatchesTheResource`, `firstBandCompiledTwiceGivesEqualBytes`, whole after resource-equal; `digestIsPinned`, iOS 27.2 after core-27 |
| US3 1, 2 | `rangeIsProvenBySolverAndCertificate`; `plainOraclesAgree` |
| US4 1, 2 | `authoredLevelsOpenEachBand`; `ideasAreTaughtBeforeTheyAreUsed` |
| US5 1, 2, 3 | `invalidManifestsNameTheirBadValue`, `theFirstBadValueIsNamed`; `unfillableBandNamesItsCounts`; `tamperedResourceIsRefusedAtItsStep` |

| Edge case | Proving test |
|---|---|
| One source, many placements | `repairStopsAtTheMost`, `probe(range:)` in `probe-full` (900 of 1,000 `ambiguous`, asserted) |
| Swapped twins | `committedFixturesFollowThePlacementRule` |
| A walk that comes back | `counterexample3b` |
| A walk that folds | `counterexample3a` |
| A flagged level | `counterexample3c` |
| Cuts that leave no side | `aDraftWithoutASideIsRefusedAsShape`, `carrierExistsExactlyWhenEverySideIsLeft` |
| A third level with the same goal | `aThirdLevelOfOneGoalIsRefused`, `bandReportsItsFiguresAndRefusals`, `mirroredAndRelabeledCopiesAreRefused` |
| The repair runs out | `repairLocksTheRuledSource` |
