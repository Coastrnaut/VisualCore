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
- **Ticks.** Read `exit=0` and the log first, then tick in a separate step. A filter that matches nothing also exits
  0, so every test tick quotes the "Test run with N tests in M suites passed" line. Counts are copied from the log,
  never expected in advance. A ticked box is not evidence by itself.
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
  asserted. `writeCurriculum` is exempt and runs only under `VC_WRITE_CURRICULUM=1`; for `compileTimeOfTheCatalog` see
  point P9.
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

Values of the lead's model (`out.txt` of the specify model). Rows marked "tasks" were computed with the same unchanged
model at tasks time; T-R03G2303-004 reproduces all of them. `S` is the standard seed, k an attempt.

| Fixture | Data | Expected |
|---|---|---|
| Standard manifest | id "aurora-geode", seed `0x0000c05be896f1c7` | catalog digest `264830f1b872cc5517af91d4949a0f53836613e8c54d1dcfca7a60e15aae0455` |
| First draft, band 1 (slot 2, k 0) | seed `c54104b5f3a06667` | 7 × 4, no cut, hidden `2.1/7`; targets 4,0,0,0,0,0,3,0; 10 draws; `ambiguous` (counterexample 2a, 15 placements) |
| First draft, band 2 (tasks) | seed `f3fba274a9228a28` | 5 × 6, no cut, hidden `4.4/7,3.3/1`; targets 7,0,4,0,0,0,1,0; 12 draws; `ambiguous` |
| First draft, band 3 (tasks) | seed `aba65b6f1fa24cea` | 7 × 7, cuts 0,0,0,0, hidden `1.6/3,5.1/0`; targets 6,0,3,0,6,0,1,0; 12 draws; `ambiguous` |
| First draft, band 4 (tasks) | seed `cff53580033ed257` | 5 × 5, cuts 2,2,1,2, hidden `1.2/7,2.4/3,1.3/4`, s2 pre-locked; targets 4,0,1,7,6,1,3,6; 15 draft draws; repair locks s1; walked start `2.3/0,2.4/3,1.3/4`; 20 draws; `outOfBand` |
| First draft, band 5 (tasks) | seed `0a75fb86aae5e78b` | 7 × 8, cuts 0,1,2,1, hidden `5.3/3,4.7/0,4.1/4`, s0 pre-locked; targets 3,0,5,2,5,2,4,0; 15 draws; `ambiguous` |
| Counterexample 1 | `r03-g23-cx-detour`, `r03-g23-fx-small` | 6 settings, 3 placements; 2 settings, 1 placement (accepted as unique) |
| Counterexample 2b | band 4, slot 2, k 3 | 107 placements; competitor `2.1/4,4.2/4`; s0 leaves 6 others, s2 26; s0 locked; 7 remain; `ambiguous` |
| Counterexample 3a | band 3, slot 2, k 8 | walk ends at `1.3/5,3.2/2`, lower bound 2: `outOfBand` |
| Counterexample 3b | band 1, slot 2, k 441 | walk ends at `1.3/4`, which solves: `invalidLevel` |
| Counterexample 3c | `r03-g23-cx-flag` | solved in 2 edits, flagged: `unverified` |
| ag-062 copies (tasks) | `mirrorColumns`; `transpose`; sources relabeled 2, 0, 1 | same geometry and goal key, new fingerprint; band index 3 `duplicate`, band index 2 `untaught`; band index 3 with an empty seen set accepted |
| `duplicate` in the compile (tasks) | band 2, slot 11, k 0 | `duplicate`; the catalog's only one |
| `repeatGoal` in the compile (tasks) | band 1: slot 4 k 5; slot 9 k 8; slot 12 k 4 and 35; slot 15 k 13 | the five `repeatGoal` refusals |
| Unfillable band (tasks) | standard manifest with band 1's attempts set to 1 | slot 2 refused at k 0: `exhausted(band: 0, level: 2, rejections: ["ambiguous": 1])` |
| Recipe 0, idea rule (tasks) | search 7 instead of 149 | an accepted level using turn and spill: `recipe(index: 0, reason: "idea")` |
| Recipe 0, rejected (tasks) | search 0 instead of 149 | `recipe(index: 0, reason: "ambiguous")` |
| Seed + 1 (tasks) | seed `0x0000c05be896f1c8`, band 1, slot 2, empty seen set and goals | accepted at k 0, target `2.2/6` (standard seed: k 4); the standard recipe 0 is `ambiguous` there, so a whole compile throws |
| Goals (tasks for the first figures) | the catalog | distinct goals per band 16, 19, 20, 20, 20; 95 in all; most 2 |

The probe (seeds `derive(0x2303 ^ band index, k)`, empty seen set and goals; tasks for every CI-mode row):

| Band | CI mode, 100 attempts | Full mode, 1,000 attempts |
|---|---|---|
| 1 | accepted 12; ambiguous 87, outOfBand 1 | accepted 92; ambiguous 900, invalidLevel 3, outOfBand 5 |
| 2 | accepted 12; ambiguous 83, outOfBand 4, untaught 1 | accepted 57; ambiguous 885, outOfBand 45, untaught 13 |
| 3 | accepted 12; ambiguous 57, outOfBand 28, untaught 3 | accepted 99; ambiguous 620, invalidLevel 7, outOfBand 255, untaught 19 |
| 4 | accepted 6; ambiguous 46, invalidLevel 1, outOfBand 33, shape 14 | accepted 38; ambiguous 518, invalidLevel 10, outOfBand 313, shape 119, untaught 2 |
| 5 | accepted 1; ambiguous 78, outOfBand 21 | accepted 14; ambiguous 748, invalidLevel 5, outOfBand 233 |

The standard band shapes (spec §Band shapes, verbatim):

| Band | Name | Sides | Cut | n | Pre | L | Walk | Moves | Slack | Tries | Ideas |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | first-light | 4–7 | 0 | 1 | 0 | 0 | 1–3 | 1–2 | 3 | 4,000 | turn, spill |
| 2 | two-lights | 4–6 | 0 | 2 | 0 | 1 | 2–4 | 2–3 | 3 | 4,000 | + twin, anchor |
| 3 | bevels | 5–7 | 2 | 2 | 0 | 1 | 3–5 | 3–4 | 3 | 6,000 | + bevel, prism |
| 4 | triad | 4–6 | 2 | 3 | 1 | 2 | 4–7 | 4–5 | 2 | 8,000 | + trio, overlap |
| 5 | deep-geode | 5–8 | 2 | 3 | 1 | 2 | 5–9 | 5–6 | 2 | 10,000 | + wide, trek |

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

- [ ] T-R03G2303-001 (Lead) Check the ground. `git status --short --branch`, `python3 scripts/migration_ledger.py next`
  (R03-G23-03 ready), `git diff -- Packages/ExperiencesRound03/Package.swift .github/workflows/ci.yml` (other gates'
  hunks noted), the `pgrep` of §Conventions. Apply the rulings of the analyze step to `SPEC/` first. If
  `.specify/feature.json` names another gate, the Spec Kit prerequisite script needs `SPECIFY_FEATURE_DIRECTORY` set
  to this gate's directory. Expected: no test run of the lead active; HEAD and every foreign path written into the
  tick. Check: the printed output; no run-check. After: none. Refs: archived prompt.
- [ ] T-R03G2303-002 (Lead) Base of the unchanged checks. Expected: exit 0 with no file listed (it did at tasks time).
  If R03-G24-03's or R03-G25-03's lift is committed first, only VisualCoreMath files of that gate may be listed: the
  tick names the commit and `baseline-head-r2` runs with that commit as base for the two VisualCore paths. The
  old tests are not run again on unchanged code: the record `R03-G23-02.host-core-r5` (110 tests in 9 suites) stands.
  Check: run-check `baseline-head`. After: 001. Refs: SC-R03G2303-008.
- [ ] T-R03G2303-003 (Lead) Declaration baseline. Expected: "public declarations: 140; undocumented: 0". Check:
  run-check `documented-decls-before`. After: 001. Refs: FR-R03G2303-012, SC-R03G2303-008.
- [ ] T-R03G2303-004 (Lead) Reproduce the model. Run the private `g2303` model with `python3 -B`, writing its output
  to `<scratch>`, never over a reference file, and compare with `cmp`. Print every "tasks" row of §Fixtures from a
  private script beside it. Expected: byte-equal output, catalog digest `264830f1…`, prediction digest
  `e26f3115799714682ebbeca51e489804cc0eecea4871f1de4edee6ffe0476d22`, `direct.py` 110 solver runs, the fixture
  tables' values. Check: `cmp` exit 0 and the printed values, quoted in the tick. The model is private, so this is no
  run-check. After: 001. Refs: SC-R03G2303-004, SC-R03G2303-007.
- [ ] T-R03G2303-005 (Lead) Freeze the names. In `<clone>`, compile stubs of the three contracts and of data-model.md
  with one empty suite per test file, then write `<scratch>/geode-names.md`: every public declaration with argument
  labels and `throws`; the internal surface that the tests call (`draft`, `carrier`, `fan`, `placements`, `repaired`,
  `started`, `lowerBound`, `candidate`, `finish`, `checkAuthored`, `authoredSlots(_:band:)`, `compile(_:onBand:)`,
  `compileDetailed`, `placed`, `SolveRecord` and its observer, `resourceBytes()`, `refusal(of:)`); the
  homes of the test types: `RecompileRange` in the recompile file, `ProofRange` in the oracle file,
  `modelCatalogDigest`, `pinnedCatalogDigest` and the once-per-process `stored` catalog in the curriculum file.
  Expected: the stubs build and every shared helper accepts the closures. Check: `swift build --build-tests` exit 0 in
  `<clone>`, read by the lead. After: 001. Refs: FR-R03G2303-012.

**Checkpoint**: base clean, model equal, names frozen. Agents A, B and C may start together.

## Phase 2: Foundational (the pure stages that every story needs)

- [ ] T-R03G2303-006 [P] (agent C) Failing manifest tests in `AG/CoreTests/AuroraGeodeCurriculumTests.swift`: the
  standard manifest equals the band table and the ten recipes field by field; the contract's cases (bad id, four
  shapes, nine recipes, three free sources, `mostLocked` = sources, a note of 81 characters, a recipe out of order);
  and one case per check, valid but for one field, in the order of data-model.md, whose reasons are the field names:
  `shape(band:reason:)` with "name", "sides", "mostCut", "sources", "prelocked", "mostLocked", "walk", "moves",
  "slack", "attempts", "ideas"; `recipe(index:reason:)` with "band", "position", "note", "search". Values just outside
  each bound: an id of 65 characters, a name of 33, sides to 11, attempts 0 and 10,001, `moves.upperBound` + `slack` =
  41, an empty note, search 10,000. Two bad fields report the first. The reason code is `r3-g23.curriculum`. Expected:
  they fail against the stubs. Check: the failing names from `<clone>`; pass in `host-core`. After: 005. Refs:
  FR-R03G2303-003, FR-R03G2303-012, US5-AC1, SC-R03G2303-007.
- [ ] T-R03G2303-007 [P] (agent B) Failing stage tests in `AG/CoreTests/AuroraGeodeCompilerTests.swift`:
  `carrierExistsExactlyWhenEverySideIsLeft` (21,412 cut sets); `draftFollowsTheDrawOrder` (the five first drafts of
  §Fixtures with every field and draw count, one-value ranges included); `fanEqualsTheReadout`;
  `counterEqualsTheSolver` (fixtures with at most two free sources and 20 accepted drafts of each of the band indices
  0 … 2 from the probe seeds: placements · f! = `solutionCount`, every certificate solution a listed placement);
  `counterEqualsAPlainCount` (30 drafts, accepted or not: probe seeds, band indices 0 and 1, attempts 0 … 14);
  `counterRefusesThreeFreeSources`; `repairLocksTheRuledSource` (counterexample 2b); `repairStopsAtTheMost`
  (counterexample 2a); the walked start of band 4's first draft. Expected: they fail against the stubs. Check: failing
  names from `<clone>`; `counter-solver`, then `host-core`. After: 005. Refs: FR-R03G2303-004, FR-R03G2303-005,
  FR-R03G2303-007, SC-R03G2303-007, edge cases E1, E2, E6, E8.
- [ ] T-R03G2303-008 [P] (agent A) `AG/Core/AuroraGeodeCurriculum.swift`, part 1: `AuroraGeodeIdea`,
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
  FR-R03G2303-001, FR-R03G2303-003, FR-R03G2303-012.
- [ ] T-R03G2303-009 (agent A) `AG/Core/AuroraGeodeCurriculum+Authored.swift`: `standard` with the seed, the five
  shapes and the ten recipes in order with search 149, 3, 39, 7, 4, 66, 47, 100, 657, 3 and the notes of spec
  §Authored levels, copied verbatim (the longest has 72 characters). A `try!` only here, behind 006's test. Expected:
  the manifest builds and equals the table. Check: 006's standard-manifest case in `host-core`. After: 008. Refs:
  FR-R03G2303-002, FR-R03G2303-003, FR-R03G2303-009.
- [ ] T-R03G2303-010 (agent A) `AG/Core/AuroraGeodeCompiler.swift`, part 1: `workBudget`
  (`AuroraGeodeSolver.defaultBudget`), `maxRepairs` 3; carrier, draft in the normative draw order of
  contracts/compiler.md, shell level, fan masks from the eight rays of a point, `placements(_:targets:)`, `repaired`
  through `CurriculumRepair.repaired` with `CurriculumDraw.competitor`, `started` through `PuzzleWalk.walk` and
  `PuzzleReplay.replayed`. Only the public `interior` and `exits` are read. Expected: 007 passes. Check: 007's cases in
  `<clone>`, retested in `counter-solver` and `host-core`. After: 007, 008. Refs: FR-R03G2303-002, FR-R03G2303-004,
  FR-R03G2303-005.
- [ ] T-R03G2303-011 (agent B) Failing acceptance tests, same file as 007: `counterexample3a`, `counterexample3b`,
  `counterexample3c` with their stated numbers; `committedFixturesFollowThePlacementRule`; `imagesPreserveSolving`;
  the geometry key and the goal key equal under all eight symmetries and every relabeling on ag-062 and on ag-081 (8 ×
  5, two free sources), with different fingerprints; the lower bound of a level with swapped sources; each idea of
  spec §Ideas on a level that has it and one that lacks it; the uniqueness summary false for `solutionCount` 2 with
  one free source. ag-062 and ag-081 come from their recipes, not from the resource. No key text is compared with a
  model value. Expected: fail against the stubs. Check: failing names from `<clone>`; pass in `host-core`. After: 007.
  Refs: FR-R03G2303-006, FR-R03G2303-008, FR-R03G2303-009, SC-R03G2303-007, edge cases E2, E3, E4, E5.
- [ ] T-R03G2303-012 (agent A) Compiler, part 2: `lowerBound`, `accept` through `AuroraGeodeSolver.solve` and
  `CurriculumAcceptance.accept` (largest budget 40; `stranded` maps to `unsolvable`; unique = f! solutions, each a
  relabeling of the hidden placement; replay on the level rebudgeted to moves + slack), `ideas`, `geometryKey` through
  `CanonicalJSON.leastFingerprint` over 8 · n! images, `goalKey`, and `finish` in the order `outOfBand`, acceptance,
  `untaught`, `duplicate`, `repeatGoal`. Expected: 011 passes. Check: 011's cases, retested in `host-core`. After: 010,
  011. Refs: FR-R03G2303-006, FR-R03G2303-008, FR-R03G2303-009, FR-R03G2303-012.
- [ ] T-R03G2303-013 (Lead) Prepare the resource in the working tree only: `resources:
  [.copy("Resources/AuroraGeodeCurriculum.json")]` in target `AuroraGeodeCore` of `PKG/Package.swift` (found by name),
  and the file holding `{}` and one LF. Without it SwiftPM generates no `Bundle.module`. Neither is committed before
  048. Expected: a one-line change in that target. Check: `git diff -- Packages/ExperiencesRound03/Package.swift`;
  `build` compiles it. After: 001 and the window rule. Refs: FR-R03G2303-011.

**Checkpoint**: drafts, counter, acceptance and keys tested in the clones.

## Phase 3: US1 — A complete, ordered catalog of 100 crystals (P1, the MVP)

**Goal**: 100 levels in 5 bands of 20, rising in length. **Independent test**: compile, then count levels and moves
per band.

- [ ] T-R03G2303-014 [P] [US1] (agent C) Catalog tests in `AG/CoreTests/AuroraGeodeCurriculumTests.swift`: 100
  entries, 20 per band, ids `ag-001` … `ag-100`; `slot` 0 and 1 for authored entries and a permutation of 2 … 19 for
  generated ones; every level within its band shape; generated moves never decrease; medians over all 20 levels 1, 2,
  3, 4, 5; budget = moves + slack; free sources 1 on 72 levels and 2 on 28; every witness verifies; world and tier 1 …
  10, ten each; palette and variety equal to the planner's. Model literals asserted: attempts 236, 309, 197, 872,
  2,482 (generated `attempt` + 1); rejection sums `ambiguous` 2,918, `duplicate` 1, `invalidLevel` 15, `outOfBand`
  951, `repeatGoal` 5, `shape` 112, `untaught` 4. Expected: fail on the `{}` bootstrap, pass on the resource. Check:
  `host-core` lists the cases as passed. After: 006. Refs: FR-R03G2303-001, FR-R03G2303-003, FR-R03G2303-010,
  FR-R03G2303-011, US1-AC1, US1-AC2, SC-R03G2303-001, SC-R03G2303-006, SC-R03G2303-007.
- [ ] T-R03G2303-015 [P] [US1] (agent B) `AG/CoreTests/AuroraGeodeProbeTests.swift`, probe part: CI mode 100 attempts
  per band, full mode 1,000 under `VC_PROBE_FULL=1`, seeds `derive(0x2303 ^ band index, k)`, empty seen set and goals.
  Both modes assert the accepted counts and rejections of §Fixtures and that every reason is one of data-model.md
  §Rejection reasons. Prints the lines of plan §Probe lines; a test checks that a line has every promised field.
  Expected: both modes equal the model. Check: `probe-full` and `probe`. After: 005. Refs: FR-R03G2303-004,
  FR-R03G2303-010, SC-R03G2303-007.
- [ ] T-R03G2303-016 [US1] (agent A) Compiler, part 3: `candidate`, `checkAuthored` (the rejection's own reason, or
  "idea"), `compile`, `compileBand`, `compileSlot(_:band:slot:seen:goals:)`, `authoredSlots(_:band:)` and the internal
  forms of 005, over `CurriculumBandAssembly.assemble`, `joinBands` and `CurriculumBandFiller.fillOne`. Goal counts
  live in the band's closures and count authored levels too. Seeds as contracts/compiler.md §Seeds; generated levels
  sort by (moves, "ag-key" fingerprint); `slot` keeps the filler position. A band index outside 0 … 4 gives
  `shape(band:reason: "band")`, a slot outside 2 … 19 "position". Variety: scope "r03-g23"; palettes amethyst, citrine,
  quartz, tourmaline, obsidian; causticGlow 0.8 … 1.2, facetSheen 0.85 … 1.15, shimmerPace 0.9 … 1.1. World = tier =
  index / 10 + 1. Every solve reports a `SolveRecord` to the internal observer. Expected: the model's catalog. Check:
  `resource-write` prints `curriculum-model-digest equal`. After: 009, 012. Refs: FR-R03G2303-001, FR-R03G2303-002,
  FR-R03G2303-006, FR-R03G2303-008, FR-R03G2303-010, FR-R03G2303-011, FR-R03G2303-012.
- [ ] T-R03G2303-017 [US1] (agent B) Same file as 015: `writeCurriculum` returns at once without
  `VC_WRITE_CURRICULUM=1`; with it compiles the standard manifest, writes the resource beside the source found from
  `#filePath` (never printed) and prints the slot, compile, digest, model-digest and byte lines of plan §Probe lines.
  `compileTimeOfTheCatalog` prints seconds per band only under `VC_PROBE_FULL=1`. Expected: both are no-ops in every
  normal run. Check: `resource-write`, `compile-time`, `probe`. After: 015. Refs: FR-R03G2303-011.

**Checkpoint**: the MVP is written; it is proven by 035.

## Phase 4: US2 — The same catalog everywhere (P1)

**Goal**: one catalog on every platform. **Independent test**: digest on host and iOS 27.2, and a second compile.

- [ ] T-R03G2303-018 [P] [US2] (agent C) `AG/CoreTests/AuroraGeodeCurriculumPinSetTests.swift`: one test; the pin is
  not "RECORD", has 64 lowercase hex digits and equals `modelCatalogDigest`. Expected: fails before the pin, passes
  after. Check: `pin-set`. After: 005. Refs: FR-R03G2303-011, SC-R03G2303-004.
- [ ] T-R03G2303-019 [P] [US2] (agent C) `AG/CoreTests/AuroraGeodeRecompileTests.swift`:
  `recompileMatchesTheResource(range)` over the 8 `RecompileRange` cases. Authored slots go through `authoredSlots`, a
  generated slot through `compileSlot` with the band's stored authored entries and stored generated entries of lower
  `slot` as seen set and goal counts. The stored entry is found by band and `slot`, never by index; the recompiled one
  is moved to the stored index before the canonical bytes are compared. Each case asserts its solves (25, 21, 24, 20,
  7, 5, 5, 3) and, through the observer, placements · f! = `solutionCount` on every one. A second test proves that the
  table covers every slot of every band once. Prints `PROBE recompile`. Expected: 100 of 100 entries equal, 110
  solves. Check: `recompile-measure`, `host-core`. After: 005. Refs: FR-R03G2303-002, FR-R03G2303-007,
  FR-R03G2303-011, US2-AC1, SC-R03G2303-004, SC-R03G2303-007.
- [ ] T-R03G2303-020 [P] [US2] (agent C) Digest and load tests in `AuroraGeodeCurriculumTests.swift`:
  `modelCatalogDigest` (the full `264830f1…` value) and `pinnedCatalogDigest` ("RECORD" at first); the non-failing
  helper prints both digest lines and compares once pinned; the digest rebuilt in the test from "aurora-geode" and the
  lines "<fingerprint> <moveCount> <target line>", first and last line as in contracts/catalog-resource.md;
  `encoded()` equals the resource bytes, one final LF; `loadTimeIsPrinted` calls `load()` once, prints `PROBE load` and
  asserts only the count; band index 0 compiled twice gives equal bytes; the seed + 1 fixture through `compileSlot`.
  Expected: pass on the resource. Check: `host-core`, then `pin`. After: 014. Refs: FR-R03G2303-002, FR-R03G2303-011,
  US2-AC1, US2-AC2, SC-R03G2303-004, SC-R03G2303-009.
- [ ] T-R03G2303-021 [US2] (agent A) `AuroraGeodeCurriculum.swift`, part 2: `digest` through
  `CurriculumText.catalogDigest`, `encoded()` through `CurriculumDocument.encoded(using: CanonicalJSON.encoder)` with
  the stored entry of contracts/catalog-resource.md §Form (`idea` kept as text), `resourceBytes()` through
  `CurriculumText.resourceData(bundle: .module, name:)`, and `load()` = `resourceBytes()` then `decode`. A missing
  resource throws `.resource`. Expected: 020's round trip passes. Check: `host-core`. After: 008, 020. Refs:
  FR-R03G2303-011, US2-AC2.

## Phase 5: US3 — Each crystal is unique, reachable, proven and fair (P1)

**Goal**: one placement, reachable in exactly the stated moves. **Independent test**: the certificate and plain oracles.

- [ ] T-R03G2303-022 [P] [US3] (agent C) `AG/CoreTests/AuroraGeodeOracleTests.swift`, proof half: over the 8
  `ProofRange` cases, `solve` at the default budget gives `solved` with the stored moves, target and work,
  `solutionCount` = f! with every certificate solution a relabeling of the stored target; `verifyCertificate` returns
  f!; `verify` holds; at most 2 free sources; work at most 38,168. A test proves that the table covers 100 levels
  once. Another: 100 distinct keys and fingerprints, at most 2 levels per goal and band, 95 goals. Prints `PROBE
  proof`. Expected: 100 of 100. Check: `proof-measure`, `host-core`. After: 005. Refs: FR-R03G2303-006,
  FR-R03G2303-007, FR-R03G2303-008, US3-AC1, SC-R03G2303-001, SC-R03G2303-002, SC-R03G2303-003.
- [ ] T-R03G2303-023 [US3] (agent C) Oracle half, same file, a second parameterised test over the same table: the plain
  count (`AuroraGeodeFixtures.allSettings` judged with `AuroraGeodeReference.aurora`) equals f! and forms one
  placement; the plain breadth-first depth over `AuroraGeodeReference.successors` equals the moves;
  `PuzzleValidator.certify` with uniqueness `.none`, `minLength` 1, `maxLength` = moves, `maxBranching` 32 and the
  largest node budget answers `valid`, shortest = moves, 1 solved state, or 2 on exactly ag-074, ag-076, ag-091,
  ag-096, ag-097 and ag-100. One level at a time. It calls no compiler, counter or solver. Prints `PROBE oracle`.
  Expected: 100 of 100. Check: `proof-measure`, `host-core`. After: 022. Refs: FR-R03G2303-007, US3-AC2,
  SC-R03G2303-002.
- [ ] T-R03G2303-024 [P] [US3] (agent B) `mirroredAndRelabeledCopiesAreRefused` in `AuroraGeodeCompilerTests.swift`:
  the ag-062 copies of §Fixtures through `finish`: `duplicate` at band index 3, `untaught` at 2, accepted at 3 with an
  empty seen set; a third level of one goal `repeatGoal` (band 1, slot 4, k 5 after the slots before it). Expected:
  fail against the stubs, pass with 012. Check: `host-core`. After: 011. Refs: FR-R03G2303-008, SC-R03G2303-003, edge
  case E7.
- [ ] T-R03G2303-025 [US3] (Lead) Read agent A's compiler and agent C's oracle file side by side before installation.
  Expected: no oracle calls `placements`, `AuroraGeodeCrystal.exits` or the solver in its plain half, and no test
  value was taken from A's output. Check: the notes in the tick; no run-check. After: 016, 023. Refs: FR-R03G2303-007.

## Phase 6: US4 — An authored teaching sequence (P2)

**Goal**: two notes and two ideas open each band. **Independent test**: read tags, notes and ideas.

- [ ] T-R03G2303-026 [P] [US4] (agent C) Authored tests in `AuroraGeodeCurriculumTests.swift`: entries 0 and 1 of each
  band are authored, in order, with the recipe's tag, note and search index and the literals of spec §Authored levels
  (size, cuts, start, locks, targets, moves, budget); position 0 uses the first idea and lacks the second; position 1
  uses the second; no other entry has a tag or note; moves 2, 1, 2, 3, 3, 3, 4, 4, 5, 5; no entry uses an idea of a
  later band; ideas used by spill 89, turn 88, anchor 72, bevel 60, trio 40, twin 28, prism 25, overlap 24, trek 10,
  wide 6 levels. Expected: pass on the resource. Check: `host-core`. After: 020. Refs: FR-R03G2303-009, US4-AC1,
  US4-AC2, SC-R03G2303-005.
- [ ] T-R03G2303-027 [US4] (Lead) Read the ten notes against their levels before `resource-write`: each is true of its
  crystal, targets, locks and witness, and is plain English of at most 80 characters. A rewording goes through agent
  A's file only and before 035. Expected: ten confirmed notes. Check: the list in the tick; the digest does not cover
  notes, the byte comparison does. After: 004, 009. Refs: FR-R03G2303-009.

## Phase 7: US5 — Refusals and reports (P2)

**Goal**: everything bad fails closed with a typed error. **Independent test**: bad manifests, recipes and resources.

- [ ] T-R03G2303-028 [P] [US5] (agent C) The 35 tampers of contracts/catalog-resource.md §Tests in
  `AuroraGeodeCurriculumTests.swift`, one parameterised case per tamper (`@Test(arguments:)`), each built on the
  parsed tree of the stored file. Every tamper but the two of S17 carries a digest recomputed from its own tree. The
  mirrored copy of ag-063 in place of ag-064 takes its target, witness and contrast from a solve of the mirrored
  level. Each asserts the error case and, for `resource`, the step through `refusal(of:)`. The count per step and the
  total (35) are checked, and the untouched tree decodes. Expected: 35 of 35 refused at their named step. Check:
  `host-core`. After: 026. Refs: FR-R03G2303-011, US5-AC3, SC-R03G2303-007.
- [ ] T-R03G2303-029 [P] [US5] (agent B) Compile refusals in `AuroraGeodeCompilerTests.swift`:
  `unfillableBandNamesItsCounts` gives exactly `exhausted(band: 0, level: 2, rejections: ["ambiguous": 1])` and no
  catalog; recipe 0 with search 7 gives `recipe(index: 0, reason: "idea")`, with search 0 `recipe(index: 0, reason:
  "ambiguous")`; `compileBand` at 5 and `compileSlot` at slots 1 and 20 are refused as in 016. Expected: fail against
  the stubs. Check: failing names from `<clone>`; pass in `host-core`. After: 024. Refs: FR-R03G2303-009,
  FR-R03G2303-010, FR-R03G2303-012, US5-AC2, SC-R03G2303-007.
- [ ] T-R03G2303-030 [US5] (agent A) `AuroraGeodeCurriculum.swift`, part 3: `decode` through
  `CurriculumDocument.decodeCatalog` with S0 … S17 in the order of contracts/catalog-resource.md, S6 … S15 entry by
  entry, S16 after all entries, the target text strict ("the parsed setting's `line` must equal the stored text"), and
  the internal `refusal(of:)` over the same checks, not a second decoder. No solve; each key is computed once.
  Expected: 028 passes. Check: `host-core`; `load-measure`. After: 021, 028. Refs: FR-R03G2303-011, FR-R03G2303-012,
  US5-AC3, SC-R03G2303-009.

**Checkpoint**: nine files handed over.

## Phase 8: Install, measure, resource and pin (lead)

- [ ] T-R03G2303-031 (Lead) Install the nine files. Scan each: LF, line length, the source rules of §Conventions, no
  "RECORD" but the digest pin, only frozen names; compare every cross-file name with its declaration. From here the
  lead is the only writer. Expected: `git status --short` adds only the nine files, the bootstrap and the
  `Package.swift` line. Check: the scan output in the tick. After: 006 … 030. Refs: FR-R03G2303-002, FR-R03G2303-012.
- [ ] T-R03G2303-032 (Lead) Build. Expected: "Build complete!", no new warning in `AG`. Check: run-check `build`.
  After: 013, 031. Refs: FR-R03G2303-012.
- [ ] T-R03G2303-033 (Lead) Counter against solver. Expected: 1 test passed. A difference stops the gate: corner ties
  first (`exits` may return two facets). Check: run-check `counter-solver`. After: 032. Refs: FR-R03G2303-005,
  FR-R03G2303-007.
- [ ] T-R03G2303-034 (Lead) Full probe. Expected: accepted 92, 57, 99, 38, 14 and the rejections of §Fixtures; a
  non-zero test count. A difference is traced draw by draw from the first draft on. Check: run-check `probe-full`.
  After: 033. Refs: FR-R03G2303-004, SC-R03G2303-007.
- [ ] T-R03G2303-035 [US1] (Lead) Write the resource, alone. Expected: "Test run with 1 test in 1 suite passed",
  `PROBE curriculum-model-digest equal`, attempts 236, 309, 197, 872, 2,482, agreement on 110 solves, bytes and
  seconds noted. On `differ`, compare the slot lines with research D7 and stop. The next build copies the file. Check:
  run-check `resource-write`. After: 027, 034. Refs: FR-R03G2303-001, FR-R03G2303-011, US1-AC1.
- [ ] T-R03G2303-036 [US2] (Lead) Measure `load()`, alone. Expected: 1 test executed and `PROBE load seconds` at most
  1.0 s with 100 entries, quoted in the tick; exit 0 alone does not prove the budget. Check: run-check `load-measure`.
  After: 035. Refs: FR-R03G2303-011, SC-R03G2303-009.
- [ ] T-R03G2303-037 [US2] (Lead) Only if 036 prints more than 1.0 s: first `sample` the run and remove waste in the
  key code, then measure again. If still above, the fallback of FR-R03G2303-011 as ruled at analyze (point P5): the
  geometry keys of S16 move to a host test over all 100 stored entries, `decode` keeps an exact-copy comparison, and
  S15 moves only if that is not enough. Expected: `load-measure-r2` at most 1.0 s and 35 of 35 tampers still refused,
  each by `decode` or by the named host test. Otherwise ticked "not needed" with the measured value. Check: run-check
  `load-measure-r2`, same argv as 036. After: 036. Refs: FR-R03G2303-011, SC-R03G2303-007, SC-R03G2303-009.
- [ ] T-R03G2303-038 [US2] (Lead) Measure the recompiles. Expected: 100 entries equal, 110 solves; each `PROBE
  recompile` case at most 10 s serial. A longer case is split by slots, then `recompile-measure-r2`. Check: run-check
  `recompile-measure`. After: 037. Refs: FR-R03G2303-002, SC-R03G2303-004, SC-R03G2303-007.
- [ ] T-R03G2303-039 [US3] (Lead) Measure proofs and oracles. Expected: 8 proof and 8 oracle cases pass, each at most
  10 s serial. A longer case is split by places (case 7 is one level and cannot be), then `proof-measure-r2`. Check:
  run-check `proof-measure`. After: 037. Refs: FR-R03G2303-007, SC-R03G2303-002.
- [ ] T-R03G2303-040 (Lead) CI-mode probe. Expected: the CI counts of §Fixtures, both tool tests no-ops, the resource
  unchanged. Check: run-check `probe`. After: 038, 039. Refs: FR-R03G2303-010.
- [ ] T-R03G2303-041 [US2] (Lead) First RECORD run. Expected: exit 0, 14 suites (9 old, 5 new), more than 110 tests,
  no case over 30 s, the digest printed. Check: run-check `host-core`. After: 040. Refs: FR-R03G2303-011.
- [ ] T-R03G2303-042 [US2] (Lead) Second RECORD run on the same tree. Expected: the same test count and digest as 041,
  equal to `modelCatalogDigest`. If not equal, no pin is written. Check: run-check `host-core-r2`. After: 041. Refs:
  FR-R03G2303-011, SC-R03G2303-004.
- [ ] T-R03G2303-043 [US2] (Lead) Pin. Write the digest printed by 041 and 042 into `pinnedCatalogDigest`. Expected:
  the suite passes with a non-zero test count. Check: run-check `pin`. After: 042. Refs: FR-R03G2303-011, US2-AC2.
- [ ] T-R03G2303-044 [US2] (Lead) Pin set. Expected: "Test run with 1 test in 1 suite passed". Check: run-check
  `pin-set`. After: 043. Refs: SC-R03G2303-004.
- [ ] T-R03G2303-045 (Lead) The whole target on the sealing tree. Expected: 15 suites, one test more than 041, the 110
  old tests among them. Check: run-check `host-core-r3`. After: 044. Refs: SC-R03G2303-001 … SC-R03G2303-008.
- [ ] T-R03G2303-046 (Lead) Old files and declarations. Expected: `g2301-unchanged` and `g2302-unchanged` list
  nothing; `documented-decls` prints 140 + N (about 208) and undocumented 0; `documented-api` exits 0. Check: the four
  run-checks, read one by one. After: 045. Refs: FR-R03G2303-012, SC-R03G2303-008.
- [ ] T-R03G2303-047 (Lead) Compiler checks and neighbours. Expected: `type-check-scan` has no warning in this gate's
  files (after a cold stop at 540 s the rerun reuses the cache); `compile-time` prints release seconds per band, on
  which nothing depends; `round03-curricula` passes every curriculum, test count quoted; `api-baseline` passes with no
  change of this gate in `docs/api`. Check: the four run-checks, read one by one. After: 046. Refs: FR-R03G2303-012,
  SC-R03G2303-008.
- [ ] T-R03G2303-048 (Lead) **Curriculum commit**: three Core files, six test files, the resource, the one-line
  `Package.swift` hunk, the check records, the ticks. Not pushed before 054. Expected: `git show --stat` lists only
  these; the staged resource equals the tested one. Check: `git show --stat HEAD`; `python3 scripts/prepush_scan.py`
  exit 0. After: 047. Refs: FR-R03G2303-011.
- [ ] T-R03G2303-049 [US2] (Lead) A second whole compile on the committed tree. Expected: `resource-write-r2` prints
  the same digest and byte count; `resource-equal` lists nothing. Check: run-checks `resource-write-r2`, then
  `resource-equal`. After: 048. Refs: FR-R03G2303-002, US2-AC1, SC-R03G2303-004.
- [ ] T-R03G2303-050 (Lead) Nothing shared changed: compare the curriculum commit with its parent over the shared
  paths, since other gates change VisualCore meanwhile (point P1). Expected: `vc-unchanged` lists nothing. Only if a
  shared file did change: the two reference chunks run, each alone, with `///` docs and baseline lines; otherwise the
  tick says "reference not needed". A later commit of this gate under `Packages/` repeats it as `vc-unchanged-r2`.
  Check: run-check `vc-unchanged`; if needed `reference-1` and `reference-2`. After: 048. Refs: FR-R03G2303-012,
  SC-R03G2303-008.

**Checkpoint**: US1 … US5 proven on the host, digest pinned.

## Phase 9: iOS 27.2 and the CI group (lead)

- [ ] T-R03G2303-051 [US2] (Lead) Make the export from HEAD after 048, outside ~/Documents: `git archive HEAD` (whole
  tree) unpacked into an emptied `<export>`, then `cp -c -R` of `External/projectm-ios/Build/ANGLEFrameworks` to the
  same relative place. Only this gate's own folder is ever removed. The check record stores its relative form, so its
  name holds no session id. Expected: HEAD and the tree hashes of `Packages/ExperiencesRound03` and
  `Packages/VisualCore` noted. Check: `diff -r Packages/ExperiencesRound03/AuroraGeode
  <export>/Packages/ExperiencesRound03/AuroraGeode` is empty. After: 049. Refs: SC-R03G2303-004.
- [ ] T-R03G2303-052 [US2] (Lead) iOS 27.2, the gate's one simulator pass. Expected: the test count of 045, the pinned
  digest equal, no failure. A cold build stopped at the limit is continued as `core-27-r2`, whose derived data in the
  export are reused; "timed out while preparing to run tests": `sample` the simulator's xctest process before any
  retry. Check: run-check `core-27`; scan the record at once for forbidden paths. After: 051. Refs: US2-AC2,
  SC-R03G2303-004.
- [ ] T-R03G2303-053 (Lead) Group a mirror, alone. Copy the filter that names `AuroraGeode` from ci.yml verbatim at run
  time (group a, line 296 at tasks time). Expected: exit 0, each test-run line quoted, the elapsed seconds judged: up
  to 432 s nothing; above 432 s noted in the evidence note; 459 s or more, or a stop at 540 s, starts 054. Base
  335.4 s, forecast 365 … 485 s. A test is never shortened or dropped to fit. Check: run-check `ci-mirror-a`. After:
  048. Refs: SC-R03G2303-008.
- [ ] T-R03G2303-054 (Lead) Only if 053 fires: move `AuroraGeode` from group a to a new group alone at the next free
  letter (f is Color Vaults'; g at tasks time), after reading every filter and letter again, with a dated comment, in
  **its own commit** with these checks. Expected: both groups below 459 s, and each round-three suite in exactly one
  group. Otherwise ticked "not needed" with the seconds of 053. Check: run-checks `ci-mirror-<letter>` and
  `ci-mirror-a-r2`. After: 053. Refs: SC-R03G2303-008.
- [ ] T-R03G2303-055 (Lead) **Evidence commit**: the records of 049 … 054, the measured seconds, counts and byte size
  in `research.md`, the evidence note, the ticks; then the first push. Expected: every planned figure has a measured
  value with its check name. Check: `git show --stat HEAD`; `prepush_scan.py` exit 0; push. After: 050, 052, 054.
  Refs: archived prompt (evidence).

## Phase 10: Polish and close (lead)

- [ ] T-R03G2303-056 (Lead) Script tests, three parts one after another, with nothing else running and no ledger write
  until each ends. Expected: "OK" with a non-zero count in each. Check: run-checks `script-tests-a`, `script-tests-b`,
  `script-tests-c`, each with `--timeout 900`. After: 055. Refs: SC-R03G2303-008.
- [ ] T-R03G2303-057 (Lead) **Docs commit**: the R03-G23 row and date in `README.md` (as a blob); "Last updated" and an
  R03-G23-03 entry in `docs/automatedtesting.md` (test and suite counts, serial seconds, load time, group seconds,
  lessons). Every figure is copied from a log. Expected: only this gate's lines are staged. Check: `git diff
  --cached`; `prepush_scan.py` exit 0; push. After: 055. Refs: CLAUDE.md rules 16 and 17.
- [ ] T-R03G2303-058 (Lead) Document checks. Expected: both exit 0. Check: run-checks `docs` and `autocreator`. After:
  057. Refs: archived prompt (documentation).
- [ ] T-R03G2303-059 (Lead) CI read. `gh run list` finds the run of the last pushed code commit. Expected: conclusion
  success for a stated headSha. Work never waits for a queued run: by the owner's ruling of 2026-12-26 the read may be
  deferred; the gate record then says "CI read deferred" with the run id and no claim of success, and the read is done
  later. A failure is fixed before the next gate. Check: run-check `ci-read`, or the deferral sentence. After: 057.
  Refs: SC-R03G2303-008.
- [ ] T-R03G2303-060 (Lead) Reconcile the documents with the source: contracts, data model, quickstart and plan take
  the installed names, signatures, ranges and counts; the hand-over line for R03-G23-04 (check ag-081 … ag-100 first)
  is kept; every FR, SC, scenario, edge case and tamper has a passing test. Expected: no open difference. Check: the
  difference list in the tick; `docs-r2` if a file changed. After: 058. Refs: all.
- [ ] T-R03G2303-061 (Lead) Converge: invoke the converge skill; implement what it appends through the implement
  skill; repeat until a run appends nothing. A code change repeats `host-core-r4` onwards, `pin-set-r2` onwards,
  `vc-unchanged-r2` and, if a shipped or test file changed, `core-27-r2` or the next free name. Expected: the last run
  appends no task. Check: its result, quoted. After: 060. Refs: all.
- [ ] T-R03G2303-062 (Lead) Close. No "RECORD" pin in `AG/CoreTests`, all tasks ticked, tree clean for this gate's
  paths. `python3 scripts/planning_index.py build`, then `catalog` as the last run-check, then seal and record with
  `scripts/migration_ledger.py`, then the README row, commit, scan and push. Expected: the gate recorded with the CI
  statement of 059; `next` names the next gate. Check: run-check `catalog`; the output of `status`. After: 056, 059,
  061. Refs: all.

## Run-check map (39 names of plan §Run-checks, each in exactly one task)

35 are planned; F1 … F4 are conditional. Reruns keep the argv under a new name. In an argv the `\|` of a table row is
a plain `|`. Row 20 has a new argv (point P1); all others are the plan's.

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
| S4 one entry's band | 1 | `resource` |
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
| S15 another reason; a contrast edit on a locked source | 2 | `resource` |
| S16 ag-003 copied into ag-004; a mirrored ag-063 in place of ag-064 | 2 | `resource` |
| S17 one digest digit; budget + 1 with the old digest | 2 | `digest` |
| Total | 35 | |

## Dependencies

- Phase 1 blocks everything; the analyze rulings on P1 … P16 are in the documents before the agents start.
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

## Points for analyze (tasks step, 2026-12-26)

- **P1 (high). `vc-unchanged` fails as planned.** Row 20 compares 13335b7f8 with the working tree. It exits 1 today:
  R03-G16-06, R03-G21-04 and R04-F04 have since changed `VisualCoreScenes`, its tests and `docs/api`. The plan's
  remedy, a base at "that gate's last commit touching those paths", proves nothing, because such a diff is empty by
  construction. Recommend row 20 as in the map: this gate's curriculum commit against its parent. FR-R03G2303-012 and
  SC-R03G2303-008 then read "this gate changes no VisualCore file".
- **P2 (high). Surfaces that are written nowhere.** The contracts give no signature for `candidate`, `finish`,
  `checkAuthored`, `authoredSlots`, the observer that carries `SolveRecord`, or the per-band callback the write path
  needs for attempts, work, `exits` and seconds; `SolveRecord` holds none of the last three. The public surface of
  `AuroraGeodeCurriculum`, its manifest and entry exists only as prose tables, though tests of another agent call it.
  Recommend two Swift blocks in contracts/compiler.md and contracts/catalog-resource.md, in Phase Garden's installed
  forms with `goals` added, type-checked in `<clone>` before the agents start; the pin is named `pinnedCatalogDigest`
  (quickstart §4).
- **P3 (high). The recompile is not byte for byte.** contracts/compiler.md compares seven fields of a `compileSlot`
  entry, whose index, world, tier, palette and variety belong to its slot and not to its sorted place.
  FR-R03G2303-011 asks for bytes. Recommend Phase Garden's `placed(_:manifest:index:)` and a comparison of the whole
  canonical entry, as 019 is written.
- **P4 (medium). Bytes on the simulator.** Plan §Numeric stability says that only the host compares bytes; the
  contract's recompile and `encoded()` tests are not limited to the host. Phase Garden's same tests carry no platform
  guard and are part of its `core-27` run. Recommend to compare on both and correct the plan's sentence.
- **P5 (medium). What the load fallback moves.** S16 compares keys only, so moving it leaves `decode` without any
  duplicate check, and moving S15 saves almost nothing: the contrast is the first legal edit on all 100 levels.
  Recommend that only the geometry key moves, that `decode` keeps an equality test of the rebuilt "ag-key" levels
  (34 of 35 tampers), and that the mirrored ag-063 is refused by a named host test. FR-R03G2303-011, SC-R03G2303-007
  and the resource contract change together.
- **P6 (medium). S15 accepts any breaking edit.** The data model says "first wrong edit"; the decoder accepts another
  one with its right reason, and the "not re-checked" list does not say so. Recommend to compare with the solver's
  existing `contrast(_:target:)`. The mirrored ag-063 then needs its own contrast (first edit turn 0; the mirrored one
  is turn 3), as 028 already does; "contrast mirrored" goes from the contract.
- **P7 (medium). One case per tamper.** Each of the 35 decodes is a partial or whole load of up to 1.0 s, so one test
  could pass 10 s. Recommend one parameterised case per tamper, as in 028.
- **P8 (medium). `refusal(of:)` has no shape.** It must not become a second decoder whose order can drift. Recommend
  one internal checking function that throws the step, with `decode` mapping it to the public error; S0, S1 and S17
  come from the shared document code and are mapped at the same place.
- **P9 (medium). A second long test.** `compileTimeOfTheCatalog` compiles the whole catalog under `VC_PROBE_FULL=1`,
  so `probe-full` runs it too, about 36 s in a debug build, although spec §Nonfunctional guardrails names
  `writeCurriculum` as the one exemption. Recommend that the spec names both as tool tests that are inert in every
  host, simulator and CI pass; no argv changes.
- **P10 (medium). CI-mode probe counts.** The plan calls the CI mode "short" and gives neither attempts nor counts.
  Recommend 100 attempts per band with the asserted counts of §Fixtures (model, tasks time).
- **P11 (medium). Fixtures without data.** The unfillable band, the refused recipes, "three derived seeds", the 30
  drafts, the key test's second level and any other-seed case had no values. Recommend §Fixtures as part of
  contracts/compiler.md. With seed + 1 a whole compile throws at recipe 0, so that case uses `compileSlot`.
- **P12 (low). Owners.** The plan names four agents, with the recompile file under C. This list has three: sources;
  compiler and probe tests; catalog, oracle and recompile tests. Recommend to correct plan §Project Structure and
  §Order of work 3.
- **P13 (low). Manifest checks without a test.** The contract lists 8 invalid manifests for 15 field checks.
  Recommend one case per check (006); the eighth contract case, a recipe whose level lacks its idea, is a compile
  refusal and stands in 029.
- **P14 (low). Stale group letters.** Color Vaults has held group f since ca378e829, so the plan's "Letter f is free"
  is out of date and g is next. R03-G24-03's plan still falls back to f. Recommend the wording "next free letter, read
  at the edit".
- **P15 (low). S4 tests one half.** "One entry's band" already breaks the count of 20, so "band other than position /
  20" is never tested alone. Recommend to exchange the band fields of two entries; the count stays 35.
- **P16 (low). Order and doubles.** This list runs the static checks before the curriculum commit (the plan after it),
  so that a finding needs no second commit, and pushes only after the group mirror. The contracts list counterexamples
  2a and 2b twice, as `counterexample2a`/`2b` and as `repairStopsAtTheMost`/`repairLocksTheRuledSource`; recommend one
  test each. A cold export build and the tests share the 540 s of row 27; recommend the rerun rule of 052, no new row.
