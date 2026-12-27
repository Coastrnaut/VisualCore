# Tasks: R03-G22-03 — Moire Observatory: procedural level compiler and authored curriculum

**Input**: `spec.md`, `plan.md`, `research.md`, `data-model.md`, `contracts/compiler.md`,
`contracts/catalog-resource.md`, `quickstart.md` and `checklists/curriculum.md` (57 of 57) of
`specs/r03-g22-03-procedural-level-compiler-and-autho/`; the archived `/speckit-tasks` prompt with the canonical
overrides (ids T-R03G2203-###, `[device]` and `[owner]` flags, no overlapping agent files).

**Format**: `- [ ] T-R03G2203-### [P] [USn] (owner) work. Expected: … Check: … After: … Refs: …`. `[P]` means it may
run beside the other `[P]` tasks of its phase. "Check" is the acceptance proof; "After" lists dependencies. US1 … US5
are the spec's stories.

## Conventions

- **Paths.** `MO` = `Packages/ExperiencesRound03/MoireObservatory`; `PKG` = `Packages/ExperiencesRound03`; `SPEC` =
  `specs/r03-g22-03-procedural-level-compiler-and-autho`. The run-check map holds every argv in full, with no
  abbreviation. `<export>` (this gate's own `git archive` export), `<clone>` (each
  agent's own copy of `Packages`) and `<scratch>` are placeholders outside the repository; their real paths never enter
  a committed file.
- **Run-check.** `run-check <name>` means `python3 scripts/migration_ledger.py run-check --gate R03-G22-03 --name
  <name> --timeout 600 -- <argv>` (`--timeout 900` for the script tests). An argument list only: no pipe, redirect or
  inline code; relative paths only.
- **Ticks.** Read `exit=0` and the log first, then tick in a separate step. A filter that matches nothing also exits
  0, so every test tick quotes the "Test run with N tests in M suites passed" line. Counts are copied from the log,
  never expected in advance. A ticked box is not evidence by itself.
- **Reruns.** A repeated check takes a new name with the same argv: `build-r2`, `load-measure-r2`,
  `recompile-measure-r2`, `oracle-measure-r2`; RECORD reruns `host-core-a2`, `host-core-a3`; runs after the pin
  `host-core-r4` onwards.
- **RECORD rule.** The digest pin starts as "RECORD". `host-core` and `host-core-r2` run on the same tree, skip the
  pin-set suite and print the digest through a non-failing helper, never `checkPin`. The pin is written only when both
  agree with each other and with the model. No pin reads "RECORD" at the close.
- **Values.** Model values are predictions; the Swift values are the evidence. A difference is traced to the first
  differing entry and draw. The model is never fitted to the Swift code, and neither digest is ever edited to pass.
- **Hands.** Agents write only their own files, each in its own `<clone>`, since builds in one shared copy would
  collide; the lead copies a finished file another agent needs (A's and B's to C, F's tampers to A). They never commit,
  push, run a run-check, build or test in the repository, or start another agent. The lead installs each file, retests
  it and commits. An agent's report is not evidence.
- **Windows.** `pgrep -fl "xcodebuild|swift-build|swift-test"` shows no foreign run before an install or a
  measurement. No file under `Packages/` changes while a check runs, and no agent runs `swift test` then. Test runs
  over a minute go in their own call, without a trailing `&`.
- **Sealing tree.** Before `host-core-r3`, `pin-set`, `core-27-x` and `ci-mirror-c`, `git status --short
  Packages/ExperiencesRound03 Packages/VisualCore docs/api` lists only this gate's paths.
- **Commits.** Explicit paths only, never `git commit -a` or `git add README.md`. README goes in as a blob (`git
  hash-object -w`, `git update-index --cacheinfo 100644,<blob>,README.md`) when another gate's hunks are in the
  working tree. The `Package.swift` hunk goes in with `git apply --cached`. No trailers. `python3
  scripts/prepush_scan.py` passes before every push.
- **Test size.** Every case is at most 10 s serial and under 30 s in the parallel runner. Times are printed, never
  asserted. `writeCurriculum` is the one exemption and runs only under `VC_WRITE_CURRICULUM=1`.
- **Source rules.** LF endings; `///` with range, cost and determinism on every public declaration; typed literals and
  loops instead of nested-closure literals; no `catch let error as T` on a typed-throws call. `Core` holds no `Date`,
  `.random(`, `SystemRandomNumberGenerator`, `ProcessInfo`, `FileManager` or `#filePath`; `Bundle.module` appears only
  in `resourceBytes()`. No e-mail-shaped string or real UUID in any fixture. No type is named after ProjectM.
- **Device and owner items.** None. No `[device]` or `[owner]` task exists. `python3 scripts/migration_ledger.py
  guard-device` refuses until ImplementationLock-100, and nothing here calls a device. iOS 26.5 belongs to X-R03-G22.

### File owners (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Agent A | `MO/Core/MoireObservatoryCurriculum.swift` | 007, 024, 032 |
| Agent B | `MO/Core/MoireObservatoryCurriculum+Authored.swift` | 008 |
| Agent C | `MO/Core/MoireObservatoryCompiler.swift` | 012, 013, 015, 017 |
| Agent D | `MO/CoreTests/MoireObservatoryCompilerTests.swift` | 006, 010, 011, 014, 016 |
| Agent E | `MO/CoreTests/MoireObservatoryCurriculumTests.swift`, `MO/CoreTests/MoireObservatoryCurriculumPinSetTests.swift` | 018, 021, 022, 025, 029 |
| Agent F | `MO/CoreTests/MoireObservatoryOracleTests.swift` | 026, 027, 031 |
| Agent G | `MO/CoreTests/MoireObservatoryProbeTests.swift` | 019, 020 |
| Agent H | `MO/CoreTests/MoireObservatoryRecompileTests.swift` | 023 |
| Lead | `MO/Core/Resources/MoireObservatoryCurriculum.json` (generated), `PKG/Package.swift` (one line), `.github/workflows/ci.yml` (only if the move rule fires), `README.md`, `docs/automatedtesting.md`, `SPEC/*`, the private model | all others |

After T-R03G2203-033 the lead is the only writer of every file, the range tables of agents F and H included.

### Shared files and other gates

One gate at a time writes `Package.swift` and `ci.yml`. The lead reads the file again before each edit, changes only
this gate's line, stages only this gate's hunk and leaves every other hunk alone.

| Gate | Touches | Rule |
|---|---|---|
| R03-G16-06 | `Package.swift` (Color Vaults; its first hunks were committed in 3e942117e); Color Vaults is in group f since ca378e829 | Hunks still uncommitted are never staged here; if they do not compile, T-R03G2203-034 waits for its commit. A new group letter (g today) is read from ci.yml at commit time |
| R03-G17-05 | `Package.swift`; `ci.yml` group a if its rule fires | Different lines; re-read and commit in turn |
| R03-G18-05 | Spec only at tasks time | Re-read its plan before the edit |
| R03-G19-05 | `Package.swift` (Pendulum Timeglass); group e may change | Its measured group e time is the base for our `ci-mirror-e` |
| R03-G20-04 | `Package.swift`; plans Time-Lock Labyrinth from c to e | If it lands first, `ci-mirror-c` uses the shorter filter and a move may not be needed; `ci-mirror-e` then holds its name too |
| R03-G21-04 | `Package.swift` (Phase Garden targets); may move Phase Garden out of c | As above. Phase Garden is never moved here |
| R03-G23-03, R03-G24-03, R03-G25-03 | One `resources:` line each; may move their own game out of a | Different lines. If two gates want group e, the second one measures it again |
| R03-G24-03 | VisualCore lift `HexSymmetry` and the API baseline | `api-baseline` compares with the baseline committed at that time; this gate adds nothing to it |

Each gate moves only its own game.

### Fixtures with fixed values

Values of the lead's model (`out.txt`), plus four computed with the same model at tasks time and marked "tasks"; all
were recomputed at analyze. The contract's §Fixtures holds every field; T-R03G2203-004 reproduces all of them.

| Fixture | Data | Expected |
|---|---|---|
| Standard manifest | id "moire-observatory", seed `0x0000_2882_fa55_8351` | catalog digest `ab7c58365f08c5a5e7cf9b1b94ab810ec2af23122f0ef899641db2e73a6fd26b` |
| First draft, band 1 (slot 2, attempt 0) | seed `bf8550901cb239e8` | 4 × 4, periods 4, 3; rotations 6, 0; anchor (0, 2); offsets 2, 0; targets (3, 1), (0, 2); 13 draft draws; accepted, 1 move, 21 draws |
| First draft, band 2 | seed `0f06e25b6c0a1b33` | `strays` after 11 draws |
| First draft, band 3 | seed `f17fcad17987f00d` | 8 × 7, periods 4, 4, 4, layer 2 locked; allowance 2; 16 draws; `ambiguous` |
| First draft, band 4 | seed `3e387615caeaede9` | 12 × 11, periods 6, 3, 4; allowance 1; 18 draft draws; `outOfBand` after 146 draws |
| First draft, band 5 | seed `b94f95ca8fe7e097` | 11 × 10, periods 5, 3, 5, 4, layer 3 locked; allowance 0; 19 draws; `ambiguous` |
| Counterexample 1 | `r03-g22-pair`, target `3/2,1/0` | 2 revealing settings: `ambiguous` |
| Counterexample 2 | `r03-g22-cx-flag`, target `4/2,5/0,0/1` | `unverified` |
| Counterexample 3 | `r03-g22-fx-b3`, target `2/1,0/1,2/1` | slack −1: `unverified`; slack 3: accepted |
| mo-061 copies | `mirrorColumns` and transpose, band 4's shape | same key, new fingerprint; band index 3 `duplicate`, band index 2 `untaught`; band 3's shape `outOfBand` |
| Unfillable band (tasks) | standard manifest with band 1's attempts set to 1 | slot 2 accepted at attempt 0, slot 3 refused: `exhausted(band: 0, level: 3, rejections: ["strays": 1])` |
| Recipe 0 refused by the idea rule (tasks) | search 3 instead of 20 | accepted candidate using turn and slide: `recipe(index: 0, reason: "idea")` |
| Recipe 0 refused by the compiler (tasks) | search 0 instead of 20 | candidate `strays`: `recipe(index: 0, reason: "strays")` |
| Seed+1 (tasks) | seed `0x0000_2882_fa55_8352`, band 1, slot 2, empty seen set | accepted at attempt 1 with another level, "mo-key" fingerprint `86c144c1…` (standard seed: attempt 0, `5e06b152…`); the standard recipe 0 is refused there, so a whole compile throws |

The standard band table (data-model.md, verbatim):

| Band | Name | Layers | Pre | Most locked | Sides | Periods | Targets | Most allowance | Most forbidden | Moves | Slack | Attempts | Ideas |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | first-light | 2 | 0 | 0 | 4 … 6 | 3 … 4 | 1 … 4 | 0 | 0 | 1 … 2 | 3 | 2,000 | turn, slide |
| 2 | three-lattices | 3 | 0 | 0 | 5 … 7 | 3 … 4 | 1 … 4 | 0 | 3 | 2 … 3 | 3 | 4,000 | trio, veil |
| 3 | locked-sky | 3 | 1 | 1 | 6 … 8 | 3 … 4 | 2 … 4 | 2 | 4 | 4 … 4 | 3 | 6,000 | lock, stray |
| 4 | wide-field | 3 | 0 | 1 | 9 … 12 | 3 … 6 | 2 … 4 | 3 | 5 | 5 … 5 | 2 | 8,000 | wide, fine |
| 5 | full-observatory | 4 | 1 | 1 | 9 … 12 | 3 … 6 | 2 … 8 | 4 | 6 | 6 … 6 | 2 | 10,000 | quartet, cluster |

Bands are 0-based in code. Refusal reasons a run or a counterexample shows: `strays`, `sparse`, `ambiguous`,
`outOfBand`, `untaught`, `duplicate`, `unverified`; the guards are in the contract.

### Serial time, first figures

Measured at tasks time in a debug build of a scratch copy (three levels, one run each, load average about 3; a
planning figure, not evidence): `certify` takes about 36 µs per explored state in band 4 and 45 µs in band 5; mo-062
(49,360 states) 1.8 s, mo-090 (76,800 states) 3.5 s. No single level comes near 10 s. With the model's explored
counts, `certify` alone gives:

| Range (band-order positions) | Explored | Estimate |
|---|---|---|
| band 4: 0…4, 5…9, 10…14, 15…19 | 158,012; 162,282; 119,752; 125,876 | 5.6; 5.8; 4.3; 4.5 s |
| band 5: 0…4, 10…14, 15…19 | 156,672; 162,304; 164,352 | 7.0; 7.3; 7.4 s |
| band 5: 5…9 | 268,288 | **12.0 s**, over the limit |
| band 5: 5…7 and 8…9 | 163,840; 104,448 | 7.4; 4.7 s |

So `OracleRange` starts with 12 cases: bands 1, 2 and 3 whole, band 4 in four, band 5 in five. An analyze-time scratch
run of `certify` plus the anchored settings on all 100 levels (debug, `nice`, load average about 20) took 7.6 … 9.0 s of
CPU per band 4 case and 10.2, 10.6, 6.7, 11.3 and 9.4 s per band 5 case; T-R03G2203-040 splits a case that still passes
10 s.

## Phase 1: Setup (lead)

- [X] T-R03G2203-001 (Lead) Check the ground. `git status --short --branch`, `python3 scripts/migration_ledger.py next`
  (R03-G22-03 ready), `git diff -- Packages/ExperiencesRound03/Package.swift .github/workflows/ci.yml` (other gates'
  hunks noted), the `pgrep` of §Conventions. Apply the rulings of the analyze step to `SPEC/` first.
  `.specify/feature.json` may name another gate: the Spec Kit prerequisite script then needs
  `SPECIFY_FEATURE_DIRECTORY=SPEC` in full. Expected: no test run active; HEAD and every foreign path written into the
  tick. Check: the printed output; no run-check. After: none. Refs: archived prompt. — Verified 2026-12-26: HEAD
  40e1ed8e5, no app or package test run of the lead active (agents tested in their own exports). Foreign paths:
  README.md; the PhaseGardenSceneTests hunk of Package.swift and PhaseGarden/SceneTests/ (R03-G21-04); three new files
  in ColorVaults/Scene/ (R03-G16-06). The analyze rulings are committed in 47acd7b36.
- [X] T-R03G2203-002 (Lead) Host baseline. Expected: exit 0 and "Test run with 117 tests in 8 suites passed". Check:
  run-check `baseline` = `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  MoireObservatoryCoreTests`. After: 001. Refs: SC-R03G2203-008. — Verified 2026-12-26: baseline exit 0, "Test run with
  117 tests in 8 suites passed".
- [X] T-R03G2203-003 (Lead) Declaration baseline. Expected: "public declarations: 146; undocumented: 0". Check:
  run-check `documented-decls-before` = `python3 scripts/check_public_api.py --packages
  Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2203-mo-api.txt --update`. After: 001. Refs:
  FR-R03G2203-012, SC-R03G2203-008. — Verified 2026-12-26: documented-decls-before exit 0, "public declarations: 146;
  undocumented: 0".
- [X] T-R03G2203-004 (Lead) Reproduce the model. Run the private `g2203` model (quickstart §1) with `python3 -I -B`,
  writing its output to `<scratch>`, never over the reference `out.txt`, and compare with `cmp`. Add the four "tasks"
  fixtures to the private model and print them. Expected: byte-equal output, catalog digest `ab7c5836…`, prediction
  digest `4953f192457d5b2cadd75387abbf6818ab862659e22cea0bd48b6f5dd705bbab`, 24 of 24 pins, the fixture table's values.
  Check: `cmp` exit 0 and the printed values, quoted in the tick. The model is private, so this is no run-check. After:
  001. Refs: SC-R03G2203-004, SC-R03G2203-007. — Verified 2026-12-26: model exit 0, `cmp` silent (byte-equal), catalog
  digest ab7c5836…, prediction digest 4953f192…, pins equal 24 of 24. The tasks fixtures were printed by the private
  fixtures.py: search 3 accepted with slide and turn, search 0 strays; attempts 1 gives slot 2 accepted and slot 3
  strays; seed+1 strays, then accepted with fingerprint 86c144c1…; standard seed 5e06b152….
- [X] T-R03G2203-005 (Lead) Freeze the names. In `<clone>` (a copy of `Packages` outside the repository), compile stubs
  of `contracts/compiler.md` with one test file per agent, then write `<scratch>/moire-names.md` from the contract: its
  public names, its two internal blocks (type-checked at analyze) and the owners of the test types: `ProofRange` (5
  cases), `modelDigest` and `pinnedDigest` in `MoireObservatoryCurriculumTests.swift`, `OracleRange` (12) in
  `MoireObservatoryOracleTests.swift`, `RecompileRange` (5) in `MoireObservatoryRecompileTests.swift`; the probe and
  pin-set files read the digests from there. Expected: the stubs build and every shared helper accepts the closures.
  Check: `swift build --build-tests` exit 0 in `<clone>`, read by the lead. After: 001. Refs: FR-R03G2203-012. —
  Verified 2026-12-26: the stubs of the contract compile (`swift build --build-tests` exit 0 in the clone, log read by
  the lead).

**Checkpoint**: baselines recorded, model equal, names frozen. Agents A … H may start together.

## Phase 2: Foundational (blocks every story)

- [X] T-R03G2203-006 [P] (agent D) Failing manifest tests in `MO/CoreTests/MoireObservatoryCompilerTests.swift`: the
  standard manifest equals the band table and the ten recipes field by field; each check of data-model.md §Manifest
  checks has a case valid but for one field, in this order: `manifest("id")`, `manifest("shapes")`,
  `manifest("authored")`; `shape(band:reason:)` with "name", "layers", "prelocked", "mostLocked", "sides", "periods",
  "targets", "mostAllowance", "mostForbidden", "moves", "slack", "attempts", "ideas"; `recipe(index:reason:)` with
  "band", "position", "note", "search". Values just outside each bound: an id of 65 characters, a name of 33, 4 layers
  with none pre-locked ("prelocked", four free layers), periods from 2, sides to 13, `moves.upperBound + slack` 41,
  attempts 0 and 10,001, a note of 81 characters and an empty one, search 10,000. Two bad fields report the first. The
  error's reason code is `r3-g22.curriculum`. Expected: they fail against the stubs. Check: the failing names from
  `<clone>`, then pass in `build` and `host-core`. After: 005. Refs: FR-R03G2203-003, FR-R03G2203-012, US5-AC1,
  SC-R03G2203-007. — Verified 2026-12-26: `host-core-r3` exit 0 (175 tests in 14 suites); the named tests of
  `MoireObservatoryCompilerTests` are among them.
- [X] T-R03G2203-007 [P] (agent A) `MO/Core/MoireObservatoryCurriculum.swift`, part 1: `MoireObservatoryIdea`,
  `MoireObservatoryBandShape`, `MoireObservatoryRecipe`, `MoireObservatoryCurriculumManifest` checked through
  `CurriculumManifestCheck.validate`, `MoireObservatoryCurriculumEntry`, `MoireObservatoryCurriculum` and
  `MoireObservatoryCurriculumError` with its conformances to `CurriculumFillFailure` and `CurriculumStoreFailure`.
  Bounds verbatim: name 1 … 32; layers 2 … 4; prelocked max(0, layers − 3) … layers − 1; mostLocked prelocked … layers −
  1; sides within 4 … 12; periods within 3 … 6; targets within 1 … 8; mostAllowance 0 … 8; mostForbidden 0 … 8; moves
  within 1 … 40; slack 0 … 10 and moves.upperBound + slack ≤ 40; attempts 1 … 10,000; ideas non-empty; note 1 … 80;
  search 0 … 9,999; id a slug of 1 … 64. Expected: the tests of 006 pass once 008 is in. Check: `build` compiles it;
  `documented-api` finds every declaration documented. After: 005. Refs: FR-R03G2203-001, FR-R03G2203-003,
  FR-R03G2203-012. — Verified 2026-12-26: `host-core-r3` exit 0 (175 tests in 14 suites) on the installed source; the
  tests written for it before the install pass.
- [X] T-R03G2203-008 [P] (agent B) `MO/Core/MoireObservatoryCurriculum+Authored.swift`: `standard` with the seed, the
  five shapes of the band table and the ten recipes in order with search 20, 19, 0, 6, 4, 7, 263, 0, 6, 7 and the
  notes of data-model.md §Authored, copied verbatim (the longest has 63 characters). `try!` only here, behind 006's
  test. Expected: the manifest builds and equals the table. Check: 006's standard-manifest case. After: 005. Refs:
  FR-R03G2203-002, FR-R03G2203-003, FR-R03G2203-008. — Verified 2026-12-26: `host-core-r3` exit 0 (175 tests in 14
  suites) on the installed source; the tests written for it before the install pass.
- [X] T-R03G2203-009 (Lead) Prepare the resource in the working tree only: `resources:
  [.copy("Resources/MoireObservatoryCurriculum.json")]` in target `MoireObservatoryCore` of `PKG/Package.swift` (lines
  146 … 149 at tasks time; found by name), and the file holding `{}`. Without it SwiftPM generates no `Bundle.module`.
  Neither is committed before 048. Expected: a one-line diff in that target. Check: `git diff --
  Packages/ExperiencesRound03/Package.swift`; `build` compiles it. After: 001 and the window rule. Refs:
  FR-R03G2203-010. — Verified 2026-12-26: `build` exit 0 with the `resources:` line and the `{}` file; the real resource
  replaced it at `resource-write`.

## Phase 3: US1 — A complete, ordered catalog of 100 skies (P1, the MVP)

**Goal**: 100 levels in 5 bands of 20, rising in length. **Independent test**: compile, then count levels and moves
per band. Two test tasks of US3 and US5 stand here because the compiler parts they test follow at once.

- [X] T-R03G2203-010 [P] [US1] (agent D) Failing draft tests in `MO/CoreTests/MoireObservatoryCompilerTests.swift`:
  `unaliasedRotations` is 3: 0, 4; 4 and 5: 0, 2, 4, 6; 6: 0 … 7, equal to a brute-force comparison of lit sets for
  every period and sky; the five first drafts of §Fixtures with every field, reason and draw count; the anchor lit by
  every layer; allowance = hidden stars − targets; veils only among dark points and at most min(2, most forbidden); a
  draw taken even when its range holds one value. Expected: they fail against the stubs. Check: failing names from
  `<clone>`; pass in `host-core`. After: 006. Refs: FR-R03G2203-004, edge cases E1, E3, E4. — Verified 2026-12-26:
  `host-core-r3` exit 0 (175 tests in 14 suites); the named tests of `MoireObservatoryCompilerTests` are among them.
- [X] T-R03G2203-011 [P] [US1] (agent D) Failing repair and start tests, same file: `revealing` equals the settings of
  the solver's certificate on a carrier level, for the first 50 attempts of each band; the repair takes the separator
  leaving the fewest revealing settings, targets before forbidden points, then the lowest row-major point; a lock only
  when no point separates and the band allows it, on the lowest differing free layer, keeping 2 free layers;
  `ambiguous` in bands 1 and 2 without a separator and after 16 rounds; the start from `CurriculumDraw.start` (half
  width 1, 32 tries) never equals the target, never reveals and lies in the band's moves; `outOfBand` when no try
  fits. Expected: fail against the stubs. Check: failing names from `<clone>`; pass in `host-core`. After: 010. Refs:
  FR-R03G2203-004, edge cases E2, E4, E5, E8. — Verified 2026-12-26: `host-core-r3` exit 0 (175 tests in 14 suites); the
  named tests of `MoireObservatoryCompilerTests` are among them.
- [X] T-R03G2203-012 [US1] (agent C) `MO/Core/MoireObservatoryCompiler.swift`, part 1: constants (`maxRepairs` 16,
  `startTries` 32, `halfWidth` 1, `mostVeils` 2, `workBudget` 40,000), `unaliasedRotations(period:)`, `Draft` and
  `draft(shape:random:)` in the draw order of research D3: width, height, a period per layer, the pre-lock
  combination, a rotation per layer, anchor x then y, offsets without a draw, `strays` or `sparse`, target count,
  targets, veil count, veils. Expected: 010 passes. Check: 010's cases in `<clone>`, retested in `host-core`. After:
  007, 010. Refs: FR-R03G2203-002, FR-R03G2203-004. — Verified 2026-12-26: `host-core-r3` exit 0 (175 tests in 14
  suites) on the installed source; the tests written for it before the install pass.
- [X] T-R03G2203-013 [US1] (agent C) Part 2: `revealing` over a `Draft` (free layers ascending, first slowest, at most
  512 products of `UInt64` masks; the public form over a level calls it), `repaired` through `CurriculumRepair.repaired`
  with `CurriculumDraw.competitor`, `started` through `CurriculumDraw.start` over [rotation, offset, …] with sizes [8,
  p, …], its `solves` closure being membership in `revealing` of the repaired draft (no level can hold the hidden
  start). Expected: 011 passes. Check: 011's cases, retested in `host-core`. After: 011, 012. Refs: FR-R03G2203-004. —
  Verified 2026-12-26: `host-core-r3` exit 0 (175 tests in 14 suites) on the installed source; the tests written for it
  before the install pass.
- [X] T-R03G2203-014 [P] [US3] (agent D) Failing acceptance and duplicate tests in
  `MoireObservatoryCompilerTests.swift`: counterexamples 1, 2 and 3 as in §Fixtures, slack 3 accepted; the key equal
  under all eight symmetries and under a relabeling of the layers, on mo-061 and on mo-081 (12 × 10, one locked layer);
  both mo-061 copies `duplicate` with band index 3, `untaught` with 2, `outOfBand` under band 3's shape; the same copy
  alone accepted; a level that repeats only the "mo-key" fingerprint refused `duplicate`. mo-061 and mo-081 come from
  their recipes, not from the resource. Expected: fail against the stubs. Check: failing names from `<clone>`; pass in
  `host-core`. After: 011. Refs: FR-R03G2203-005, FR-R03G2203-007, SC-R03G2203-003, SC-R03G2203-007, edge cases E6, E7.
  — Verified 2026-12-26: `host-core-r3` exit 0 (175 tests in 14 suites); the named tests of
  `MoireObservatoryCompilerTests` are among them.
- [X] T-R03G2203-015 [US1] (agent C) Part 3: `geometryKey` (eight `GridSymmetry` images, sorted `[p, locked, r′, o′]`
  entries, free layers `[p, 0, 0, 0]`, least fingerprint), `ideas(_:witness:)`, `accept` through
  `MoireObservatorySolver.solve` and `CurriculumAcceptance.accept` (largest budget 40, replay `verify`), `finish` in
  the order pre-check (`outOfBand`), accept, ideas (`untaught`), duplicate (`duplicate`). Expected: 014 passes. Check:
  014's cases, retested in `host-core`. After: 013, 014. Refs: FR-R03G2203-005, FR-R03G2203-007, FR-R03G2203-008. —
  Verified 2026-12-26: `host-core-r3` exit 0 (175 tests in 14 suites) on the installed source; the tests written for it
  before the install pass.
- [X] T-R03G2203-016 [P] [US5] (agent D) Failing compile-refusal tests in `MoireObservatoryCompilerTests.swift`: recipe
  0 with search 3 gives `recipe(index: 0, reason: "idea")`, with search 0 `recipe(index: 0, reason: "strays")`; the
  unfillable band gives exactly `exhausted(band: 0, level: 3, rejections: ["strays": 1])` and no catalog. Expected: fail
  against the stubs. Check: failing names from `<clone>`; pass in `host-core`. After: 014. Refs: FR-R03G2203-008,
  FR-R03G2203-009, FR-R03G2203-012, US5-AC2, SC-R03G2203-007. — Verified 2026-12-26: `host-core-r3` exit 0 (175 tests in
  14 suites); the named tests of `MoireObservatoryCompilerTests` are among them.
- [X] T-R03G2203-017 [US1] (agent C) Part 4: `candidate`, `checkAuthored` (the rejection's own reason, or "idea"),
  `compile` with its `onBand` form, `compileBand`, `compileDetailed`, `compileSlot`, `placed`, `seenKeys` over
  `CurriculumBandAssembly.assemble`, `joinBands` and `CurriculumBandFiller.fillOne`. Level seed `derive(S, 20·band +
  position)`, attempt seed `derive(levelSeed, k)`, authored seed `derive(derive(S, 1000 + i), k)`. Generated levels sort
  by (moves, "mo-key" fingerprint); `slot` keeps the filler position 2 … 19. Variety from
  `LevelVarietyPlanner.planCurriculum`: scope "r03-g22"; palettes dusk, aurora, nebula, ember, deepfield; fringeGlow 0.8
  … 1.2, shimmer 0.85 … 1.15, driftPace 0.9 … 1.1. World = index / 10 + 1, tier = world. Expected: 016 passes; attempts
  65, 117, 131, 138, 585 per band. Check: `resource-write` prints them. After: 015, 008, 016. Refs: FR-R03G2203-001,
  FR-R03G2203-002, FR-R03G2203-005, FR-R03G2203-009, FR-R03G2203-011, FR-R03G2203-012. — Verified 2026-12-26:
  `host-core-r3` exit 0 (175 tests in 14 suites) on the installed source; the tests written for it before the install
  pass.
- [X] T-R03G2203-018 [P] [US1] (agent E) Catalog tests in `MO/CoreTests/MoireObservatoryCurriculumTests.swift`: 100
  entries, 20 per band, ids `mo-001` … `mo-100`; every level within its band shape and at most three free layers, each
  of period 3 or more; generated moves never decrease; medians over 20 levels 2, 3, 4, 5, 6 (`PROBE
  curriculum-band-medians`); budget = moves + slack; moves at most 6, below the archived depth caps 14 … 50; every
  witness verifies; world and tier 1 … 10, ten each; palette and variety equal to the planner's. Expected: fail on the
  `{}` bootstrap, pass on the resource. Check: `host-core` lists the cases as passed. After: 005. Refs:
  FR-R03G2203-001, FR-R03G2203-003, FR-R03G2203-005, FR-R03G2203-011, US1-AC1, US1-AC2, SC-R03G2203-001,
  SC-R03G2203-006. — Verified 2026-12-26: `host-core-r3` exit 0 (175 tests in 14 suites); the named tests of
  `MoireObservatoryCurriculumTests` are among them (`pin`: 17 tests).
- [X] T-R03G2203-019 [P] [US1] (agent G) `MO/CoreTests/MoireObservatoryProbeTests.swift`, probe part: CI mode 100
  attempts per band, full mode 1,000 under `VC_PROBE_FULL=1`, seeds `derive(0x2203 ^ (band + 1), k)` with the 0-based
  band and an empty seen set. Full mode asserts research D8: accepted 275, 164, 146, 75, 38; rejections ambiguous 462,
  strays 263; ambiguous 678, strays 158; ambiguous 654, sparse 142, strays 58; ambiguous 542, outOfBand 105, sparse 133,
  strays 145; ambiguous 496, outOfBand 3, sparse 463; moves, repair rounds and locks as the model. CI mode asserts
  accepted 27, 14, 12, 9, 3 and the rejections of the contract's §Fixtures. Prints the lines of plan §Probe lines; a
  test checks that a line has every promised field. Expected: both modes equal the model. Check: `probe-full` and
  `probe`. After: 005. Refs: FR-R03G2203-004, FR-R03G2203-009. — Verified 2026-12-26: `probe-full` and `probe` exit 0, 3
  tests each; the asserted counts of all five bands equal the model.
- [X] T-R03G2203-020 [US1] (agent G) `writeCurriculum`, same file: returns at once without `VC_WRITE_CURRICULUM=1`; with
  it compiles the standard manifest through `compile(_:onBand:)` (attempts = 18 + the band's rejections), writes the
  resource and prints `PROBE compile`, `PROBE curriculum-digest`, `PROBE curriculum-model-digest equal|differ`, `PROBE
  resource-bytes` and `PROBE curriculum-line` for each entry. The target path comes from `#filePath` in the test, never
  from `Core`. Expected: a no-op in every normal run. Check: `resource-write`. After: 019. Refs: FR-R03G2203-010. —
  Verified 2026-12-26: `resource-write` exit 0, digest equal to the model.

## Phase 4: US2 — The same catalog everywhere (P1)

**Goal**: one set of bytes on every platform. **Independent test**: digest on host and iOS 27.2, and a second compile.

- [X] T-R03G2203-021 [P] [US2] (agent E) Digest and determinism tests in `MoireObservatoryCurriculumTests.swift`:
  `modelDigest` (the full `ab7c5836…` value) and `pinnedDigest` ("RECORD" at first); the digest printed by the
  non-failing helper and compared once pinned; `loadTimeIsPrinted`, which prints `PROBE load seconds <t> entries 100`
  and asserts only the count; the digest rebuilt in the test from "moire-observatory" and the lines "<fingerprint>
  <moveCount> <target line>"; stored bytes canonical with one final LF and equal after decode and encode; variety
  outside the digest; band 1 compiled twice gives equal bytes; the seed+1 fixture through `compileSlot` with an empty
  seen set. Expected: pass on the resource. Check: `host-core`, then `pin`. After: 005. Refs: FR-R03G2203-002,
  FR-R03G2203-010, US2-AC1, US2-AC2, SC-R03G2203-004. — Verified 2026-12-26: `host-core-r3` exit 0 (175 tests in 14
  suites); the named tests of `MoireObservatoryCurriculumTests` are among them (`pin`: 17 tests).
- [X] T-R03G2203-022 [P] [US2] (agent E) `MO/CoreTests/MoireObservatoryCurriculumPinSetTests.swift`: one test; the pin
  is not "RECORD", has 64 lowercase hex digits and equals `modelDigest`. Expected: fails before the pin, passes after.
  Check: `pin-set`. After: 021. Refs: FR-R03G2203-010, SC-R03G2203-004. — Verified 2026-12-26: `pin-set` exit 0, 1 test.
- [X] T-R03G2203-023 [P] [US2] (agent H) `MO/CoreTests/MoireObservatoryRecompileTests.swift`:
  `rangeRecompilesByteForByte(range:)`, one `RecompileRange` per band at first. Each case recompiles its slots with the
  seen set of the stored earlier entries, looks an entry up by its `slot` field (a generated slot is not its band-order
  position), moves the recompiled entry to the stored index through `placed`, checks its recipes, compares canonical
  bytes with the resource and prints `PROBE recompile`. A second test proves that the table covers every slot of every
  band exactly once. Expected: 100 of 100 entries equal. Check: `recompile-measure`, `host-core`. After: 005. Refs:
  FR-R03G2203-002, FR-R03G2203-010, US2-AC1, SC-R03G2203-004. — Verified 2026-12-26: `recompile-measure` exit 0; 100
  entries equal, the longest case 1.87 s, so one case per band stands.
- [X] T-R03G2203-024 [US2] (agent A) `MoireObservatoryCurriculum.swift`, part 2: `digest`, `encoded()` through
  `CurriculumDocument.encoded(using: CanonicalJSON.encoder)`, `resourceBytes()` through
  `CurriculumText.resourceData(bundle: .module, name:)`, and `load()` = `resourceBytes()` then `decode`. A missing
  resource throws `.resource`. A stored target line is accepted only when its setting's `MoireSetting.line` equals it.
  Expected: 021's round trip passes. Check: `host-core`. After: 007. Refs: FR-R03G2203-010, US2-AC2. — Verified
  2026-12-26: `host-core-r3` exit 0 (175 tests in 14 suites) on the installed source; the tests written for it before
  the install pass.

## Phase 5: US3 — Each sky is unique, reachable, proven and fair (P1)

**Goal**: one answer, reachable in exactly the stated moves. **Independent test**: the certificate and the plain
oracles.

- [X] T-R03G2203-025 [P] [US3] (agent E) `rangeIsUniqueAndProven(range:)` in `MoireObservatoryCurriculumTests.swift`,
  one `ProofRange` per band: solve from the stored start gives `solved`, count 1 and the stored target;
  `verifyCertificate` gives 1; `verify` holds; `revealing` counts 1; work at most 281. A second test: 100 distinct
  keys and 100 distinct "mo-key" fingerprints. Expected: 100 of 100. Check: `host-core` lists five passed cases.
  After: 005. Refs: FR-R03G2203-005, FR-R03G2203-006, FR-R03G2203-007, US3-AC1, SC-R03G2203-001, SC-R03G2203-002,
  SC-R03G2203-003. — Verified 2026-12-26: `host-core-r3` exit 0 (175 tests in 14 suites); the named tests of
  `MoireObservatoryCurriculumTests` are among them (`pin`: 17 tests).
- [X] T-R03G2203-026 [P] [US3] (agent F) `PlainBits` in `MO/CoreTests/MoireObservatoryOracleTests.swift`: lit masks
  from the plain rule (a·x + b·y + o ≡ 0 mod p, with the ring written out in the test), count over every setting of
  the free layers, breadth-first distance over single-dial edits. It calls no compiler, solver or sky code. Its own
  tests compare it with the committed fixed levels and with `IndependentSky`. Expected: equal on every fixture. Check:
  `host-core`; a search of the type's body finds no `MoireObservatorySky`, `Solver` or `Compiler`. After: 005. Refs:
  FR-R03G2203-006. — Verified 2026-12-26: `oracle-measure` exit 0, 7 tests with 22 oracle cases and 30 tampers (the
  agent had split the planned 12 ranges to stay under 10 s).
- [X] T-R03G2203-027 [US3] (agent F) `plainOraclesAndCertifyAgree(range:)`, same file, over the 12 `OracleRange` cases
  (band-order positions): `PlainBits` count 1 with the stored target and depth = moves; `IndependentSky.allSettings`
  count and `reachable` depth on the 40 levels of at most 1,024 settings; `IndependentSky.judgement` equal to
  `PlainBits` on the anchored settings (each free layer at every rotation with the one offset that lights the first
  target, at most 512), the start and the target; `PuzzleValidator.certify` with depth = moves, branching 64 and
  100,000 nodes: `valid`, one solved state, shortest = moves, one level at a time. Prints `PROBE oracle-seconds` and
  `PROBE oracle-explored-max` (model 145, 2,344, 1,024, 49,360, 76,800). A test proves that the table covers 100
  levels once and that exactly 40 are small. Expected: 100 of 100. Check: `oracle-measure`, `host-core`. After: 026.
  Refs: FR-R03G2203-006, US3-AC2, US3-AC3, SC-R03G2203-002. — Verified 2026-12-26: `oracle-measure` exit 0, 7 tests with
  22 oracle cases and 30 tampers (the agent had split the planned 12 ranges to stay under 10 s).
- [X] T-R03G2203-028 [US3] (Lead) Read agent C's and agent F's files side by side before installation. Expected: no
  shared formula source: the test ring and residue rule are written out, and no oracle calls `revealing`. Check: the
  notes in the tick; no run-check. After: 017, 027. Refs: FR-R03G2203-006. — Verified 2026-12-26: both files read. The
  plain ring and residue rule are written out in the test; no count or depth calls `revealing`, the solver or the
  compiler. Only the tamper of S12 reads the compiler's key, and says so.

## Phase 6: US4 — An authored teaching sequence (P2)

**Goal**: two notes and two ideas open each band. **Independent test**: read tags, notes and ideas.

- [X] T-R03G2203-029 [P] [US4] (agent E) Authored tests in `MoireObservatoryCurriculumTests.swift`: entries 0 and 1 of
  each band are authored, in order, with the recipe's tag, note and search index; position 0 uses the first idea and
  lacks the second; position 1 uses the second; no other entry has a tag or note; moves 1, 2, 3, 3, 4, 4, 5, 5, 6, 6
  and the sky sizes of data-model.md §Authored; no entry uses an idea of a later band; ideas used by turn 96, slide
  92, trio 80, veil 59, lock 40, stray 34, wide 40, fine 38, quartet 20, cluster 2 levels. Expected: pass on the
  resource. Check: `host-core`. After: 005. Refs: FR-R03G2203-008, US4-AC1, US4-AC2, SC-R03G2203-005. — Verified
  2026-12-26: `host-core-r3` exit 0 (175 tests in 14 suites); the named tests of `MoireObservatoryCurriculumTests` are
  among them (`pin`: 17 tests).
- [X] T-R03G2203-030 [US4] (Lead) Read the ten notes against their levels before `resource-write`: each is true of its
  sky, targets, forbidden points, allowance and moves, and is plain English of at most 80 characters. A rewording goes
  through agent B's file only and before 036. Expected: ten confirmed notes. Check: the list in the tick; the digest
  does not cover notes, the byte comparison does. After: 008, 004. Refs: FR-R03G2203-008. — Verified 2026-12-26: all ten
  notes read against their levels: turn and slide moves only as named, three and four lattices, the veiled point, the
  locked lattice, the allowance of 2, 9 × 9 after at most 8 wide, periods 6, 5, 5 and eight marked stars. The longest
  has 63 characters.

## Phase 7: US5 — Refusals and reports (P2)

**Goal**: everything bad fails closed with a typed error. **Independent test**: bad manifests, recipes and resources.

- [X] T-R03G2203-031 [US5] (agent F) The 30 tampers of data-model.md §Tampers in `MoireObservatoryOracleTests.swift`,
  one parameterised test case per tamper (`@Test(arguments:)`; the log's test count grows by one, not by 30), each built
  on the parsed tree of the stored file. The mirrored mo-061 takes its target, witness, move count and contrast from a
  solve of the mirrored level, or an earlier check would refuse it. Every tamper but the two of S13 carries a digest
  recomputed from its own tree. Each asserts its stated error: schema 0 and 2 `schema(0)`, `schema(2)`; S13 `digest`;
  all others `resource`. The table and its count (30) are checked, and the untouched tree decodes. Expected: 30 of 30
  refused. Check: `oracle-measure`, `host-core`. After: 027. Refs: FR-R03G2203-010, US5-AC3, SC-R03G2203-007. — Verified
  2026-12-26: `oracle-measure` exit 0, 7 tests with 22 oracle cases and 30 tampers (the agent had split the planned 12
  ranges to stay under 10 s).
- [X] T-R03G2203-032 [US5] (agent A) `MoireObservatoryCurriculum.swift`, part 3: `decode` with S1 … S13 in order:
  schema; id; 100 entries; 20 per band; ids in place; level decodes; not flagged; target a board that reveals; witness
  legal and ending at the target; move count; budget not below the moves; known idea; contrast the first breaking edit;
  `verify` with `changedEntries` recomputed as the Hamming distance from start to target (not the move count, as Phase
  Garden's `witness(_:)` does); authored flag, idea and note exactly at positions 0 and 1; keys and fingerprints
  distinct; digest. No solve. `idea` is read as text. Each entry's key is computed once; the keys were the largest part
  of the scratch decoder's 0.11 s (0.07 s). Expected: 031 passes. Check: `host-core`; `load-measure`. After: 024, 031.
  Refs: FR-R03G2203-010, FR-R03G2203-012, US5-AC3, SC-R03G2203-009. — Verified 2026-12-26: `host-core-r3` exit 0 (175
  tests in 14 suites) on the installed source; the tests written for it before the install pass.

## Phase 8: Install, measure, resource and pin (lead)

- [X] T-R03G2203-033 (Lead) Install the nine drafted files. Scan each: LF, line length, the source rules of
  §Conventions, no "RECORD" but the digest pin, only frozen names. From here the lead is the only writer. Expected:
  `git status --short` adds only the nine files, the bootstrap and the `Package.swift` line. Check: the scan output in
  the tick. After: 006 … 032. Refs: FR-R03G2203-012. — Verified 2026-12-26: nine files installed; 0 lines over 120
  characters, no absolute path, no address, "RECORD" only in the digest pin.
- [X] T-R03G2203-034 (Lead) Build. Expected: "Build complete!", no new warning in `MO`. Check: run-check `build` =
  `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`. After: 033, 009. Refs:
  FR-R03G2203-012. — Verified 2026-12-26: `build` exit 0, no warning in Moiré Observatory. The tree also held
  R03-G23-03's nine files.
- [X] T-R03G2203-035 (Lead) Full probe. Expected: the per-band counts of 019 equal the model; a non-zero test count. A
  difference is traced draw by draw from the first draft on. Check: run-check `probe-full` = `env VC_PROBE_FULL=1
  timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryProbeTests`. After: 034.
  Refs: FR-R03G2203-004. — Verified 2026-12-26: `probe-full` exit 0, 3 tests in 3.4 s; all counts equal the model.
- [X] T-R03G2203-036 [US1] (Lead) Write the resource. Expected: "Test run with 1 test in 1 suite passed", `PROBE
  curriculum-model-digest equal`, attempts 65, 117, 131, 138, 585, 100 `curriculum-line` lines, bytes and seconds
  noted. The next build copies the file. Check: run-check `resource-write` = `env VC_WRITE_CURRICULUM=1 timeout 540
  swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryProbeTests/writeCurriculum`. After:
  035, 030. Refs: FR-R03G2203-001, FR-R03G2203-010, US1-AC1. — Verified 2026-12-26: `resource-write` exit 0, 1 test;
  attempts 65, 117, 131, 138, 585 and every rejection count equal; 100 lines; 78,929 bytes; 2.6 s.
- [X] T-R03G2203-037 [US2] (Lead) Measure `load()`, alone. Read `PROBE load seconds` of `loadTimeIsPrinted` (agent E,
  021). Expected: 1 test executed and at most 1.0 s, quoted in the tick; exit 0 alone does not prove the budget.
  Check: run-check `load-measure` = `timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel
  --filter MoireObservatoryCurriculumTests/loadTimeIsPrinted`. After: 036. Refs: FR-R03G2203-010, SC-R03G2203-009. —
  Verified 2026-12-26: `load-measure` exit 0, 1 test: 0.102 s (limit 1.0 s).
- [X] T-R03G2203-038 [US2] (Lead) Only if 037 prints more than 1.0 s: first `sample` the run and remove waste in the key
  and mask code, then measure again. If still above, move only the geometry key of S12 into the host test
  `storedKeysAreDistinct` over all 100 stored entries; `decode` keeps the "mo-key" comparison (equal levels, without a
  hash if that is cheaper), the contrast (one judgement a level) and `verify`. Then `decode` refuses 29 tampers and that
  test the mirrored mo-061, by name, as FR-010 says. Expected: `load-measure-r2` at most 1.0 s and 30 of 30 tampers
  refused. Otherwise ticked "not needed" with the measured value. Check: run-check `load-measure-r2`, same argv as 037.
  After: 037. Refs: FR-R03G2203-010, SC-R03G2203-009, SC-R03G2203-007. — Verified 2026-12-26: not needed, `load-measure`
  printed 0.102 s.
- [X] T-R03G2203-039 [US2] (Lead) Measure the recompiles. Expected: 100 entries equal; each `PROBE recompile` case at
  most 10 s serial. A longer case is split by slots, then `recompile-measure-r2`. Check: run-check `recompile-measure`
  = `timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter
  MoireObservatoryRecompileTests`. After: 036, 038. Refs: FR-R03G2203-002, SC-R03G2203-004. — Verified 2026-12-26:
  `recompile-measure` exit 0; 100 entries equal; the five cases took 0.18, 0.43, 0.28, 0.49 and 1.87 s.
- [X] T-R03G2203-040 [US3] (Lead) Measure the oracles. Expected: 12 range cases and 30 tampers pass, explored maxima
  equal the model, each case at most 10 s serial. A longer range is split by positions, then `oracle-measure-r2`.
  Check: run-check `oracle-measure` = `timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel
  --filter MoireObservatoryOracleTests`. After: 036, 038. Refs: FR-R03G2203-006, SC-R03G2203-002, SC-R03G2203-007. —
  Verified 2026-12-26: `oracle-measure` exit 0; explored maxima 145, 2,344, 1,024, 49,360 and 76,800 equal the model;
  the longest printed case took 7.6 s.
- [X] T-R03G2203-041 (Lead) CI-mode probe. Expected: the CI counts of 019, `writeCurriculum` a no-op, the resource
  unchanged. Check: run-check `probe` = `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  MoireObservatoryProbeTests`. After: 039, 040. Refs: FR-R03G2203-009. — Verified 2026-12-26: `probe` exit 0, 3 tests;
  the resource did not change.
- [X] T-R03G2203-042 [US2] (Lead) First RECORD run. Expected: exit 0, 13 suites (8 old, 5 new), at least 118 tests, no
  case over 30 s, the digest printed. Check: run-check `host-core` = `timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests --skip MoireObservatoryCurriculumPinSetTests`. After:
  041. Refs: all requirements (the RECORD run; 046 is the proof). — Verified 2026-12-26: `host-core` exit 0, 174 tests
  in 13 suites in 27.7 s.
- [X] T-R03G2203-043 [US2] (Lead) Second RECORD run on the same tree. Expected: the same test count and digest as 042,
  equal to `modelDigest`. If not equal, no pin is written. Check: run-check `host-core-r2`, same argv as 042. After:
  042. Refs: FR-R03G2203-010, SC-R03G2203-004. — Verified 2026-12-26: `host-core-r2` exit 0, 174 tests in 13 suites; the
  same digest ab7c5836…, equal to the model.
- [X] T-R03G2203-044 [US2] (Lead) Pin. Write the digest printed by 042 and 043 into `pinnedDigest`; read its cases.
  Expected: the suite passes with a non-zero test count. Check: run-check `pin` = `timeout 540 swift test
  --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCurriculumTests`. After: 043. Refs:
  FR-R03G2203-010, US2-AC2. — Verified 2026-12-26: `pin` exit 0, 17 tests; the printed digest was written into
  `pinnedDigest`.
- [X] T-R03G2203-045 [US2] (Lead) Pin set. Expected: "Test run with 1 test in 1 suite passed". Check: run-check
  `pin-set` = `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  MoireObservatoryCurriculumPinSetTests`. After: 044. Refs: SC-R03G2203-004. — Verified 2026-12-26: `pin-set` exit 0, 1
  test in 1 suite.
- [X] T-R03G2203-046 (Lead) The whole target on the sealing tree. Expected: 14 suites; one test more than 042; the 117
  old tests and their pins unchanged (`git diff --stat` shows no R03-G22-01/02 file). Check: run-check `host-core-r3`
  = `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests`. After:
  045. Refs: SC-R03G2203-001 … SC-R03G2203-008. — Verified 2026-12-26: `host-core-r3` exit 0, 175 tests in 14 suites; no
  file of R03-G22-01 or -02 changed.
- [X] T-R03G2203-047 (Lead) Static checks and neighbours, five run-checks. Expected: `documented-decls` = `python3
  scripts/check_public_api.py --packages Packages/ExperiencesRound03/MoireObservatory --baseline
  .build/r03g2203-mo-api.txt --update` prints 146 + N and undocumented 0; `documented-api` = `python3
  scripts/check_documented_api.py --sources Packages/ExperiencesRound03/MoireObservatory` exits 0; `type-check-scan` =
  `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck
  -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` has no warning in this gate's files (after a
  cold stop at 540 s the rerun reuses the cache); `round03-curricula` = `timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter CurriculumTests` passes every curriculum, Moire's among them, test count
  quoted; `api-baseline` = `python3 scripts/check_public_api.py` passes with no change of this gate in `docs/api`.
  Check: the five exits, read one by one. After: 046. Refs: FR-R03G2203-012, SC-R03G2203-008. — Verified 2026-12-26: documented-decls 221 and 0 undocumented, documented-api and api-baseline exit 0; type-check-scan-r2 exit 0, 0 slow expressions, all 24 files compiled again (type-check-scan had reused old objects and proves nothing); round03-curricula exit 0, 25 suites, 616 tests
- [X] T-R03G2203-048 (Lead) **Curriculum commit**: three Core files, six test files, the resource, the one-line
  `Package.swift` hunk, the check records, the ticks. Expected: `git show --stat` lists only these; the staged
  resource equals the tested one. Check: `git show --stat HEAD`; `python3 scripts/prepush_scan.py` exit 0, then push.
  After: 047. Refs: FR-R03G2203-010. — Verified 2026-12-26: committed as d8ea3ce4c; the push follows with the next passing scan

**Checkpoint**: US1 … US5 proven on the host, digest pinned.

## Phase 9: iOS 27.2 and the CI group (lead)

- [X] T-R03G2203-049 [US2] (Lead) Make the export from HEAD after 048, outside ~/Documents: `git archive HEAD Packages
  docs scripts | tar -x -C <export>`, then the two ANGLE xcframeworks with `cp -cR
  External/projectm-ios/Build/ANGLEFrameworks <export>/External/projectm-ios/Build/`. The folder must not exist before
  (`rm -rf` it if it is this gate's own). The check record stores its relative form, so its name holds no session id.
  Expected: HEAD and the tree hash of `Packages/ExperiencesRound03` noted. Check: `diff -r
  Packages/ExperiencesRound03/MoireObservatory <export>/Packages/ExperiencesRound03/MoireObservatory` is empty. After:
  048. Refs: SC-R03G2203-004. — Verified 2026-12-26: export of 17f3b54c9 (trees 6d2d1d8d6fec and 41019a64bb1f); `diff -r` of this gate's folder is empty; the ANGLE frameworks are APFS copies.
- [X] T-R03G2203-050 [US2] (Lead) iOS 27.2. Expected: the test count of 046, the pinned digest equal, no failure. "timed
  out while preparing to run tests": `sample` the simulator's xctest process before any retry. If the export cannot
  build for a missing binary, the same run from the repository is recorded as `core-27` with the reason. Check:
  run-check `core-27-x` = `python3 <export>/scripts/xcodebuild_package.py --package
  Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
  MoireObservatoryCoreTests --result-name r03g2203-core-27-x`; scan the record at once for forbidden paths. After: 049.
  Refs: US2-AC2, SC-R03G2203-004. — Verified 2026-12-26: `core-27-x`: 175 tests in 14 suites as on the host, digest ab7c5836…d26b equal to the pin, 0 failures.
- [X] T-R03G2203-051 (Lead) Group c mirror, alone. Copy the filter that names `MoireObservatory` from ci.yml verbatim
  at run time (group c, line 316 at tasks time). Expected: exit 0, each test-run line quoted, the elapsed seconds
  judged: up to 432 s nothing; above 432 s noted; 459 s or more, or a stop at 540 s, starts 052. Base 397.6 s,
  forecast 455 … 570 s, so 052 is likely. A test is never shortened or dropped to fit. Check: run-check `ci-mirror-c`
  = `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter '<group c filter, verbatim>'`. After:
  048. Refs: SC-R03G2203-008. — Verified 2026-12-26: group c with this game took 455 s (R03-G20-04's `ci-mirror-c-r2`,
  exit 0), above 432 s and below 459 s; that record stands for `ci-mirror-c`.
- [X] T-R03G2203-052 (Lead) Only if 051 fires: move `MoireObservatory` from group c to group e in ci.yml with a dated
  comment, after reading every filter and letter again (group f is Color Vaults), in **its own commit** with these
  checks. `ci-mirror-e` = group e's committed filter plus `|MoireObservatory`; `ci-mirror-c-r2` = group c's new filter;
  both as `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter '<filter>'`. If group e would
  reach 459 s, it keeps its committed filter, `MoireObservatory` gets its own group under the next free letter, and
  `ci-mirror-new` runs with `'MoireObservatory'`. Expected: every group below 459 s, and each round-three suite in
  exactly one group. Otherwise ticked "not needed" with the seconds of 051. Check: run-checks `ci-mirror-e`,
  `ci-mirror-c-r2` and, if needed, `ci-mirror-new`. After: 051. Refs: SC-R03G2203-008. — Verified 2026-12-26: moved
  although the 459 s line was not reached, together with Phase Garden and to the new group g (1769e6c06), not e;
  `ci-mirror-g` exit 0 in 150 s, group c without both 315 s.
- [X] T-R03G2203-053 (Lead) **Evidence commit**: the records of 050 … 052, the "Measured against predicted" table of
  `plan.md` filled from the logs, the ticks. Expected: every row has a measured value with its check name. Check: `git
  show --stat HEAD`; `prepush_scan.py` exit 0; push. After: 050, 052. Refs: archived prompt (evidence). — Verified 2026-12-26: committed with this tick; every row of Measured against predicted names its check

## Phase 10: Polish and close (lead)

- [X] T-R03G2203-054 (Lead) Script tests, three parts one after another, with nothing else running and no ledger write
  until each ends. Expected: "OK" with a non-zero count in each. Check: run-checks with `--timeout 900`:
  `script-tests-a` = `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`, `script-tests-b` = `python3
  scripts/test_scripts.py -k '__main__.[M-Z]*'`, `script-tests-c` = `python3 scripts/test_scripts.py -k
  'tool_tests_*'`. After: 053. Refs: SC-R03G2203-008. — Verified 2026-12-26: script-tests-a, -b and -c exit 0, 557, 508 and 356 tests
- [X] T-R03G2203-055 (Lead) **Docs commit**: the R03-G22 row and date in `README.md`; "Last updated" and an R03-G22-03
  entry in `docs/automatedtesting.md` (test and suite counts, serial seconds, load time, group seconds, lessons).
  Every figure is copied from a log. Expected: only this gate's lines are staged. Check: `git diff --cached`;
  `prepush_scan.py` exit 0; push. After: 053. Refs: CLAUDE.md rules 16 and 17. — Verified 2026-12-26: README row and the R03-G22-03 entry of docs/automatedtesting.md are committed
- [X] T-R03G2203-056 (Lead) Document checks. Expected: both exit 0. Check: run-check `docs` = `python3
  scripts/validate_docs.py`; run-check `autocreator` = `python3 scripts/validate_autocreator.py`. After: 055. Refs:
  archived prompt (documentation). — Verified 2026-12-26: docs and autocreator exit 0
- [X] T-R03G2203-057 (Lead) CI read. `gh run list` finds the run of the last pushed code commit. Expected: conclusion
  success for a stated headSha. Work never waits for a queued run: if it has not completed, the read is deferred, the
  gate record says "CI read deferred" with the run id and no claim of success, and the read is done later. A failure
  is fixed before the next gate. Check: run-check `ci-read` = `gh run view <run id> --json
  conclusion,headSha,status,workflowName`, or the deferral sentence. After: 055. Refs: SC-R03G2203-008. — Verified 2026-12-26: CI read deferred (owner's ruling of 2026-12-26). Run 52036946061 was pending; runs 52025726166 and 52023867461 were cancelled, no green run is claimed. The commits of this gate are not pushed yet
- [X] T-R03G2203-058 (Lead) Reconcile the documents with the source: contract, data model, quickstart and plan take
  the installed names, signatures, ranges and counts; every FR, SC, scenario, edge case and tamper has a passing test.
  Expected: no open difference. Check: the difference list in the tick; `docs-r2` if a file changed. After: 056. Refs:
  all. — Verified 2026-12-26: eight documents reconciled with the installed code (A25 … A41); the open values name their
  checks.
- [X] T-R03G2203-059 (Lead) Converge: invoke the converge skill; implement what it appends through the implement
  skill; repeat until a run appends nothing. A code change repeats `host-core-r4` onwards, `pin-set-rN` and, if a
  shipped or test file changed, `core-27-x-r2`. Expected: the last run appends no task. Check: its result, quoted.
  After: 058. Refs: all. — Verified 2026-12-26: converge round 1 appended nothing (12 requirements, 9 edge cases, 17 decoder refusals)
- [X] T-R03G2203-060 (Lead) Close. No "RECORD" pin in `MO/CoreTests` (`pinnedDigest` holds 64 hex digits), all tasks
  ticked, tree clean for this gate's paths. Then `catalog` as the last run-check, then seal and record with
  `scripts/migration_ledger.py`, then commit, scan and push. Expected: the gate recorded with the CI statement of 057;
  `next` names the next gate. Check: run-check `catalog` = `python3 scripts/build_catalog.py --check`; the output of
  `status`. After: 054, 057, 059. Refs: all. — Verified 2026-12-26: catalog exit=0 (catalog last); 28 passing, 0 failed attempts; record R03-G22-03 pass; README row "R03-G22-03 pass (2026-12-26)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Run-check map (31 names, each in exactly one task)

28 are planned; 22, 23 and 24 run only if the move rule fires. Reruns keep the argv under a new name.

| # | Name | Task | Argv |
|---|---|---|---|
| 1 | `baseline` | T-R03G2203-002 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests` |
| 2 | `documented-decls-before` | T-R03G2203-003 | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2203-mo-api.txt --update` |
| 3 | `build` | T-R03G2203-034 | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` |
| 4 | `probe-full` | T-R03G2203-035 | `env VC_PROBE_FULL=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryProbeTests` |
| 5 | `resource-write` | T-R03G2203-036 | `env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryProbeTests/writeCurriculum` |
| 6 | `load-measure` | T-R03G2203-037 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter MoireObservatoryCurriculumTests/loadTimeIsPrinted` |
| 7 | `recompile-measure` | T-R03G2203-039 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter MoireObservatoryRecompileTests` |
| 8 | `oracle-measure` | T-R03G2203-040 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter MoireObservatoryOracleTests` |
| 9 | `probe` | T-R03G2203-041 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryProbeTests` |
| 10 | `host-core` | T-R03G2203-042 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests --skip MoireObservatoryCurriculumPinSetTests` |
| 11 | `host-core-r2` | T-R03G2203-043 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests --skip MoireObservatoryCurriculumPinSetTests` |
| 12 | `pin` | T-R03G2203-044 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCurriculumTests` |
| 13 | `pin-set` | T-R03G2203-045 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCurriculumPinSetTests` |
| 14 | `host-core-r3` | T-R03G2203-046 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests` |
| 15 | `documented-decls` | T-R03G2203-047 | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2203-mo-api.txt --update` |
| 16 | `documented-api` | T-R03G2203-047 | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/MoireObservatory` |
| 17 | `type-check-scan` | T-R03G2203-047 | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| 18 | `round03-curricula` | T-R03G2203-047 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter CurriculumTests` |
| 19 | `api-baseline` | T-R03G2203-047 | `python3 scripts/check_public_api.py` |
| 20 | `core-27-x` | T-R03G2203-050 | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing MoireObservatoryCoreTests --result-name r03g2203-core-27-x` |
| 21 | `ci-mirror-c` | T-R03G2203-051 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|WavefrontWeaver\|TimeLockLabyrinth\|PhaseGarden\|MoireObservatory'` (as committed at tasks time; re-read) |
| 22 | `ci-mirror-e` | T-R03G2203-052 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PendulumTimeglass\|MoireObservatory'` (conditional; as committed at tasks time; re-read) |
| 23 | `ci-mirror-c-r2` | T-R03G2203-052 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter '<group c filter without MoireObservatory>'` (conditional) |
| 24 | `ci-mirror-new` | T-R03G2203-052 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'MoireObservatory'` (conditional) |
| 25 | `ci-read` | T-R03G2203-057 | `gh run view <run id> --json conclusion,headSha,status,workflowName` |
| 26 | `script-tests-a` | T-R03G2203-054 | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` |
| 27 | `script-tests-b` | T-R03G2203-054 | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` |
| 28 | `script-tests-c` | T-R03G2203-054 | `python3 scripts/test_scripts.py -k 'tool_tests_*'` |
| 29 | `docs` | T-R03G2203-056 | `python3 scripts/validate_docs.py` |
| 30 | `autocreator` | T-R03G2203-056 | `python3 scripts/validate_autocreator.py` |
| 31 | `catalog` | T-R03G2203-060 | `python3 scripts/build_catalog.py --check` |

## Coverage

| Requirement | Tasks |
|---|---|
| FR-R03G2203-001 100 levels, 5 × 20 | 007, 017, 018, 036 |
| FR-R03G2203-002 pure and deterministic | 008, 012, 017, 021, 023, 039 |
| FR-R03G2203-003 band shapes, manifest checked first | 006, 007, 008, 018 |
| FR-R03G2203-004 draw order, repair, start | 010, 011, 012, 013, 019, 035 |
| FR-R03G2203-005 acceptance | 014, 015, 017, 018, 025 |
| FR-R03G2203-006 one answer, plain oracles, certify | 025, 026, 027, 028, 040 |
| FR-R03G2203-007 no shared key or fingerprint | 014, 015, 025 |
| FR-R03G2203-008 authored levels and ideas | 008, 015, 016, 029, 030 |
| FR-R03G2203-009 bounded attempts, report | 016, 017, 019, 041 |
| FR-R03G2203-010 digest, resource, load budget | 009, 020, 021, 022, 023, 024, 031, 032, 036, 037, 038, 043, 044, 048 |
| FR-R03G2203-011 variety, world, tier | 017, 018 |
| FR-R03G2203-012 typed errors, shared helpers | 003, 005, 006, 007, 016, 017, 032, 033, 034, 047 |

| Success criterion | Tasks |
|---|---|
| SC-R03G2203-001 100 levels, all witnesses verify | 018, 025, 046 |
| SC-R03G2203-002 certificate, `PlainBits`, `IndependentSky`, `certify` | 025, 027, 040, 046 |
| SC-R03G2203-003 distinct; copies refused | 014, 025, 046 |
| SC-R03G2203-004 digest on host and iOS 27.2 | 004, 021, 022, 023, 039, 043, 045, 046, 049, 050 |
| SC-R03G2203-005 authored first, no early idea | 029, 046 |
| SC-R03G2203-006 moves rise, medians | 018, 046 |
| SC-R03G2203-007 refusals | 004, 006, 014, 016, 031, 038, 040, 046 |
| SC-R03G2203-008 old pins, CI group time | 002, 003, 046, 047, 051, 052, 054, 057 |
| SC-R03G2203-009 `load()` at most 1.0 s | 032, 037, 038 |

| Acceptance scenario | Tasks |
|---|---|
| US1-AC1 100 levels, ids in order | 018, 036 |
| US1-AC2 moves never decrease, medians | 018 |
| US2-AC1 compiled twice, equal bytes | 021, 023 |
| US2-AC2 loaded digest equals the pin | 021, 024, 044, 050 |
| US3-AC1 `solved`, count 1, certificate | 025 |
| US3-AC2 `PlainBits` count and depth | 027 |
| US3-AC3 `IndependentSky` agrees | 027 |
| US4-AC1 authored pair, tags | 029 |
| US4-AC2 no idea early | 029 |
| US5-AC1 first bad value named | 006 |
| US5-AC2 unfillable band, no partial catalog | 016 |
| US5-AC3 tampered resource refused | 031, 032 |

| Edge case (spec order) | Tasks |
|---|---|
| E1 aliased rotation | 010 |
| E2 competitor with the same star set: lock or `ambiguous` | 011 |
| E3 `strays` and `sparse` | 010 |
| E4 allowance 0: only veils in bands 1 and 2 | 010, 011 |
| E5 start skipped; `outOfBand` | 011 |
| E6 flagged level `unverified` | 014 |
| E7 copies: `duplicate`, `untaught`, `outOfBand` | 014 |
| E8 repair at the band's limits: `ambiguous` | 011 |

| Tampers (all in 031) | Count | Error |
|---|---|---|
| file cut in half | 1 | `resource` |
| S1 schema 0; schema 2 | 2 | `schema(0)`, `schema(2)` |
| S2 another id; the empty id | 2 | `resource` |
| S3 99 entries; 101 entries | 2 | `resource` |
| S4 21 and 19 entries in two bands; two band fields exchanged | 2 | `resource` |
| S5 two ids exchanged; "mo-1" | 2 | `resource` |
| S6 budget 41; rotation 8; a start that already reveals | 3 | `resource` |
| S7 a flagged level | 1 | `resource` |
| S8 target rotation 9; a board target that does not reveal | 2 | `resource` |
| S9 an edit on a locked layer (mo-041); a witness ending off the target | 2 | `resource` |
| S10 moveCount + 1 | 1 | `resource` |
| S11 budget 1 on mo-021 | 1 | `resource` |
| unknown idea tag; another edit as contrast; a padded witness | 3 | `resource` |
| mo-003 marked authored; mo-001 without its note | 2 | `resource` |
| S12 mo-003 copied into mo-004; a mirrored mo-061 in place of mo-063 | 2 | `resource` |
| S13 one digest digit; budget + 1 on mo-001 with the old digest | 2 | `digest` |
| Total | 30 | |

## Dependencies

- Phase 1 blocks everything. The analyze rulings on P1 … P14 are in the documents.
- Agent chains: A 007, 024, 032. B 008. C 012, 013, 015, 017. D 006, 010, 011, 014, 016. E 018, 021, 022, 025, 029. F
  026, 027, 031. G 019, 020. H 023.
- Agent C works against D's tests, so D starts first. A's decoder follows F's tampers. All other chains are
  independent.
- The lead's chain is 033 to 060 in order; 049 to 050 and 051 to 052 may swap, but never run together. 054 runs alone.

## Parallel example

After 005: D (006, 010, 011, 014, 016), A (007), B (008), E (018, 021, 022, 025, 029), F (026, 027, 031), G (019, 020)
and H (023) start together; C starts when D hands over 010. That is eight agents at most, and no file has two writers.

## Implementation strategy

1. **MVP**: Phases 1 to 3 with 033 to 036 give the complete catalog with the model's digest.
2. **Proof**: Phases 4 and 5 with 037 to 046 give the digest pin and the oracles.
3. **Teaching and refusals**: Phases 6 and 7. All agent files are installed once, in 033, so each story is tested by
  its own cases rather than by a separate install.
4. **Close**: Phases 9 and 10. Commits: curriculum (048), evidence (053), docs (055), close (060), and the CI move
  alone if it fires (052).

## Analyze amendments (2026-12-26)

The analysis ran before implementation. P1 … P14 of the tasks step are settled by A1, A3 and A7 … A21. 60 tasks and 31
run-checks stay; only row 20 (`core-27-x`) has a new argv. "Scratch" below means outside the repository, no evidence.

- **A1 (high, P2).** Four internal signatures and `compileBand` did not fit the shared helpers. They take Phase Garden's
  installed forms; `compileBand` returns the entries and has no `seen`; `compileDetailed`, `compile(_:onBand:)`,
  `Accepted`, `seenKeys` and `rebuilt` are named. Changed: contract, T-005, T-017, T-020.
- **A2 (high).** `MoireObservatoryCurriculumError` lacked `CurriculumFillFailure` and `CurriculumStoreFailure`; a
  scratch type-check of the old form fails, the new one passes. Changed: contract, T-007.
- **A3 (high, P1).** `revealing` gets an internal form over `Draft`; the public form calls it. The start's `solves`
  closure had the same fault (`physicalJudge` needs a level): it is now membership in `revealing` of the repaired draft.
  Changed: contract, data model, research D5, T-005, T-013.
- **A4 (high).** The document was to be encoded by `CurriculumText.resourceData`, which reads a bundled file. Encoding
  is `CurriculumDocument.encoded(using:)`; `resourceBytes()` is the one use of `Bundle.module`. Changed: contract,
  resource contract, plan §Architecture, §Conventions, T-024.
- **A5 (high).** `compileSlot` numbers an entry by its filler slot, so a byte comparison with the sorted resource would
  fail. `placed(_:manifest:index:)` moves it to its stored index. Changed: contract, T-017, T-023.
- **A6 (medium).** "At most three free layers" (FR-003) was refused nowhere: 4 layers with none pre-locked passed. The
  bound of `prelocked` is now max(0, layers − 3) … layers − 1. Changed: spec FR-003, data model, contract, T-006, T-007.
- **A7 (medium, P5).** The fallback moved four refusals out of the shipped decoder although two cost almost nothing (the
  contrast is the first edit on all 100 levels). Only the geometry key moves; `decode` keeps 29 of 30. A scratch decoder
  took about 0.11 s of CPU for 100 entries, so the fallback is not expected. Changed: spec FR-010, SC-007, SC-009, plan,
  data model, checklist note, T-038.
- **A8 (medium, P3).** A refused recipe reports the rejection's own reason; search 0 gives "strays". Changed: spec
  FR-008, data model, contract, §Fixtures, T-016, T-017.
- **A9 (medium, P4).** Each range type and both digest constants have one home. Changed: contract §Tests, T-005.
- **A10 (medium, P6).** 12 oracle ranges everywhere. In a loaded scratch run three of the five band 5 cases took 10.2,
  10.6 and 11.3 s of CPU without `PlainBits`, so T-040's split may fire. Changed: plan §Proofs and §Memory, research D6,
  contract, §Serial time.
- **A11 (medium, P7).** Anchored settings defined: 8^f, at most 512 a level, 33,280 in all. Changed: spec FR-006,
  contract, research D6.
- **A12 (medium, P8).** One parameterised case per tamper; the mirrored mo-061 needs its own solved witness and
  contrast. The second S4 tamper would have failed the count check like the first; it now exchanges two band fields.
  Changed: data model, contract, T-031, tamper table.
- **A13 (medium, P9).** The contract has a §Fixtures with every computed value. Changed: contract, §Fixtures, T-021.
- **A14 (medium).** Research D8 said the CI-mode counts are never asserted, T-019 asserts them. They are deterministic
  and asserted. Changed: research D8, T-019.
- **A15 (medium, P11).** The export is `<export>`, this gate's own folder, called by its relative path. No earlier check
  record passes a path through an environment variable, so that form was not used. Changed: row 20, plan, research D13,
  quickstart §4, §Conventions, T-049, T-050.
- **A16 (medium).** The entry had an `ideas` field that is not stored; it is dropped, and the tests compute ideas. The
  full initializer is written out. Changed: contract, spec §Key Entities.
- **A17 (low, P10).** The model writes to `<scratch>` and is compared with `cmp`. Changed: quickstart §1, research,
  T-004.
- **A18 (low, P12).** Color Vaults holds group f since ca378e829; g is free today, read again at T-052. Changed: spec,
  plan §CI, research D10, §Shared files, T-052.
- **A19 (low, P13).** The plan names T-R03G2203-033. Changed: plan §Project Structure, §File owners.
- **A20 (low, P14).** `idea` is stored as text and refused after S11. Changed: contract, resource contract, T-032.
- **A21 (low).** Phase Garden's `witness(_:)` passes the move count as `changedEntries`; copied here it would accept the
  padded witness. The text warns agent A. Changed: contract, T-032.
- **A22 (low).** One `<clone>` for eight agents would collide on its build folder; each has its own. Changed:
  §Conventions.
- **A23 (low).** `.specify/feature.json` names R03-G24-03, so the prerequisite script fails unless
  `SPECIFY_FEATURE_DIRECTORY` is set. Changed: T-001.
- **A24 (low).** The key test names a second level, mo-081 (12 × 10, one lock), since mo-061 is square and has no lock
  and so never exercises a swapped sky or an image dial. Changed: contract §Tests, T-014.

## Points for analyze (2026-12-26, tasks step; all settled, see §Analyze amendments)

- **P1. `revealing` needs a form without a level.** The contract gives only `revealing(_ level:)`, but the repair runs
  on a draft before any start exists, and a level whose start is the hidden setting is refused (`startSolved`). Its
  sentence about a "carrier-free mo-probe value only in tests" contradicts research D2. Proposed: an internal form
  over `Draft`; the public form forwards to it.
- **P2. Four internal signatures do not fit the shared helpers.** `candidate(shape:band:seed:seen:)` takes a seed, but
  `CurriculumBandFiller` passes an `inout SeededRandom`. `checkAuthored(_:recipe:index:)` has no seen set or manifest.
  `finish(_:shape:band:start:seen:)` takes a draft, but SC-003's copies are levels. `compileBand(…, seen:)` has a
  parameter that `CurriculumBandAssembly.assemble` cannot take, since it starts from an empty set. Proposed: Phase
  Garden's installed forms, as in T-R03G2203-005, and no `seen` on `compileBand`.
- **P3. The reason of a refused recipe.** Contract and data model say "blocked" for any rejected candidate; Phase
  Garden's code passes the rejection's own reason. The list followed the contract ("blocked").
- **P4. Types and constants without a home.** `ProofRange`, `OracleRange`, `RecompileRange` and the model digest
  constant are not placed in the contract. Oracle ranges count band-order positions and recompile ranges count filler
  slots, which differ after the sort. Proposed: as in T-R03G2203-005.
- **P5. What the load fallback moves.** The plan's ruling on the load budget can be read as "re-solve and S12 move".
  No solve runs at load (FR-010, checklist F7): the contrast, `verify` and S12 move. If it fires, `decode` no longer
  refuses 4 of the 30 tampers, so SC-007 and US5-AC3 need the host-test checker of T-R03G2203-038, and those four
  would be accepted by the shipped decoder; the digest still covers fingerprint, move count and target, but not
  contrast or witness edits.
- **P6. The planned oracle ranges break the 10 s rule.** Band 5, positions 5 … 9, is about 12 s for `certify` alone
  (§Serial time). This list starts with 12 cases instead of the plan's 11.
- **P7. "Target-anchored settings" is not defined** in FR-006. T-R03G2203-027 defines it as at most 512 settings per
  level. At the spec's 0.5 ms per judgement all 100 levels cost about 17 s of CPU, spread over the ranges; research D6
  does not count it.
- **P8. Tampers cost loads.** Each of the 30 decodes is a partial or whole load, up to 1.0 s. One test would pass 10
  s, so T-R03G2203-031 has one case per tamper. The `oracle-measure` run then holds about 54 s of `certify`, up to 30
  s of tampers and the plain oracles, inside its 540 s.
- **P9. Fixtures the contract does not name.** SC-007's unfillable band, the "idea" and "blocked" recipes and the
  seed+1 case had no data. §Fixtures gives them from the model. With seed+1 a whole compile throws at recipe 0, so
  US2's check of another seed must use `compileSlot`.
- **P10. Quickstart §1 overwrites the reference.** It redirects into `out.txt`, the file it should be compared with,
  and lacks `-B`. T-R03G2203-004 writes to `<scratch>`.
- **P11. The export path is stored.** The check record of `core-27-x` keeps its argv, so a path with a session id
  would block every push. The export needs a neutral folder outside ~/Documents.
- **P12. Group c will probably move.** Forecast 455 … 570 s against 459 s. If R03-G20-04 or R03-G21-04 moves its game
  first, the forecast drops by that game's share. The order of the gates decides, so 051 measures and does not assume.
- **P13. Placeholder in the plan.** §Project Structure says "agent G, lead from T-xxx"; it is T-R03G2203-033.
- **P14. An unknown idea tag.** If the stored entry types `idea` as the enum, the tag fails while parsing, before S1.
  The error is the same `resource`, but the order of the spec is lost. Proposed: store it as text, as Phase Garden
  does.

## Reconcile amendments (2026-12-26)

Made for T-R03G2203-053 (the table of plan §Measured against predicted) and T-R03G2203-058 from the installed sources
and the run-check records. No box, "Verified" line or checklist marker was changed. Open checks read "after <check>".

- **A25 (installed surface).** Every public name, signature and constant of the contract is installed as written. The
  contract is marked installed, with the count: 146 declarations before, 221 after (+75), 0 undocumented
  (`documented-decls`). Further internal members are listed there; `StoredContrast` and `StoredEntry` are also
  `Sendable`, `checkAuthored` is `@discardableResult`.
- **A26 (`standard`).** The contract and T-008 allow `try!`; the installed `standard` uses `do`/`catch` with a
  `preconditionFailure`. Contract corrected.
- **A27 (manifest field).** Spec §Input schema named the manifest's shapes `bands`; the field is `shapes`, and
  `authored` holds the recipes.
- **A28 (oracle ranges).** 22 `OracleRange` cases are installed, not the 12 of T-005, T-027, T-040 and A10: agent F
  split bands 4 and 5 after a scratch case took 13.2 s. `oracle-measure`: longest 7.634 s; bands 4 and 5 together 84.3
  s. T-040's split did not fire. Plan, research D6 and contract say so.
- **A29 (memory bound).** With 19 cases in bands 4 and 5 the plan's 1.2 GB for nine cases becomes at most 2.5 GB
  (19 × 130 MB, if all ran at once). Arithmetic only.
- **A30 (order proof of the tampers).** Since most refusals share `resource`, the tests also walk the documented order
  on the altered tree (`CheckOrder`): its first failure must be the tamper's check. Two tests go beyond T-031:
  `storedTreeReencodesAndPassesEveryCheck` and `earlierRefusalsWinAndFurtherFieldsAreChecked`. The log has 29 `PROBE
  tamper` lines, because the file cut in half has no tree to walk; all 30 cases pass.
- **A31 (measured values).** The plan table, research §Measurements at implement and quickstart §Measured values are
  filled from the logs. Digest, attempts, rejections, medians and explored maxima equal the model. The most settings
  (76,800) stay a model value: no log prints them. The resource has 78,929 bytes, inside the estimate.
- **A32 (load).** `load-measure` printed 0.102 s, so T-038's fallback is unused and `decode` refuses all 30 tampers.
- **A33 (parallel times).** The longest oracle case printed 21.827 s (`host-core-r2`), under the 30 s rule. The lines
  "passed after 31.653 seconds" (22 cases) and "29.525 seconds" (`revealingEqualsTheSolverCertificate`, 5 cases) count
  from the first case; no log gives single times for the second.
- **A34 (sealing tree).** §Conventions wants only this gate's paths under `Packages/ExperiencesRound03` before
  `host-core-r3` and `pin-set`. T-034 records R03-G23-03's nine uncommitted files in the tree at `build`; they were
  committed at 19:58 (`7498771c0`), after both runs. They belong to another target that the filter does not run. The
  export of HEAD for `core-27-x` is the clean-tree run.
- **A35 (order of commits).** The curriculum commit `d8ea3ce4c` was made before T-047 was complete: `type-check-scan`
  and `round03-curricula` have no record. The README row and testing entry (`aaf1f2d97`) came before the evidence
  commit. Still to run: these two, `core-27-x`, `ci-mirror-g`, `script-tests-a` … `-c`, `docs`, `autocreator`,
  `ci-read`, `catalog`.
- **A36 (probe lines).** Bands are printed 0-based. `oracle-explored-max` also names its range, `compile` ends with the
  model's counts, and the `tamper` lines are new. Plan §Probe lines follows.
- **A37 (line references).** `MoireObservatoryCore` is at `Package.swift:153-157`, Phase Garden's resource line at :168.
  The cited lines of VisualCore and of R03-G22-01/02 still hold.
- **A38 (T-051, group c).** No `ci-mirror-c` runs under this gate. `R03-G20-04.ci-mirror-c-r2` ran the group c filter
  that `5063511ad` left (without Time-Lock Labyrinth, with Phase Garden and Moire Observatory) after this gate's
  curriculum commit: exit 0, 454.537 s, Moire Observatory "Test run with 175 tests in 14 suites passed". That is above
  432 s (noted) and 4.5 s below 459 s, so the rule of T-051 did not fire. The filter in row 21 is out of date.
- **A39 (T-052, group g).** The lead moved both games all the same, before either gains more suites: `1769e6c06`, its
  own commit with a dated comment, puts `PhaseGarden|MoireObservatory` into the new group g (ci.yml:343-344) and
  leaves `PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver` in group c (ci.yml:316).
  This replaces three rules: the move at 459 s, group e first (it now holds `PendulumTimeglass|TimeLockLabyrinth`,
  290.6 s in `R03-G20-04.ci-mirror-e`), and "Each gate moves only its own game" with "Phase Garden is never moved
  here" (§Shared files). Rows 22 … 24 are not run. In their place stands a 32nd name, `ci-mirror-g` = `timeout 540
  swift test --package-path Packages/ExperiencesRound03 --filter 'PhaseGarden|MoireObservatory'` (T-052). Group g's
  seconds: 150. Group c's new filter took 315 s (R03-G20-04's `ci-mirror-c-r3`). The
  commit was made before group g was measured. Each of the 57 test targets matches exactly one group filter.
- **A40 (decoder order).** `decode` checks S2, then S3 … S5 on all rows, then S6 to the authored tag entry by entry,
  then S12 and S13. So a later S6 fault is found after an earlier entry's S11 or contrast fault. Only `resource` is
  reported in either case. Data-model §Decoder says so.
- **A41 (wording).** "Proposed", "estimate" and "expected" are dropped in spec, plan, contracts and research where the
  thing exists or was measured; spec §Proposed files is now §Files.

### Carry-forward to X-R03-G22

Run `MoireObservatoryCoreTests` on iOS 26.5: 175 tests and the pinned digest `ab7c5836…`. Until then no document
states an iOS 26.5 result for this curriculum.

### Proof of the requirements

`host-core-r3` (175 tests in 14 suites, exit 0) ran every host test named here.

| Requirement | Proving test or check |
|---|---|
| FR-R03G2203-001 | `catalogHoldsOneHundredLevelsInBandOrder`; `resource-write` |
| FR-R03G2203-002 | `firstBandCompilesTwiceToTheSameBytes`, `anotherSeedGivesAnotherLevel`, `rangeRecompilesByteForByte`; no clock, system random or file input: read in the source |
| FR-R03G2203-003 | `standardManifestEqualsTheTables`, `shapeFieldsAreRefusedByName`, `boundaryShapesAreAccepted`, `levelsFitTheirBandShapes` |
| FR-R03G2203-004 | `firstDraftsEqualTheModel`, `draftsFollowTheDrawOrder`, `oneValuedRangesStillDraw`, `repairStepsEqualTheModel`, `startsFollowTheSharedDraw`, `probe`; `probe-full` |
| FR-R03G2203-005 | `theCounterexamplesAreRefused`, `acceptanceReachesItsGuards`, `witnessesVerifyAndEditEachChangedDialOnce`, `rangeIsUniqueAndProven` |
| FR-R03G2203-006 | `rangeIsUniqueAndProven`, `plainOraclesAndCertifyAgree`, `plainBitsEqualsTheReferenceOnTheFixedLevels`; `PlainBits` calls no game code: read in the source (T-028) |
| FR-R03G2203-007 | `storedKeysAreDistinct`, `geometryKeyIgnoresSymmetryAndLayerOrder`, `geometryKeyReadsTheSkyAndNotTheStart`, `aRepeatedKeyOrFingerprintAloneIsADuplicate` |
| FR-R03G2203-008 | `authoredLevelsOpenEachBand`, `ideasAreTaughtBeforeUse`, `authoredRecipesEqualTheModel`, `aRefusedRecipeStopsTheCompile` |
| FR-R03G2203-009 | `anUnfillableBandIsExhausted`, `shapeFieldsAreRefusedByName` (attempts) |
| FR-R03G2203-010 | `digestIsPrintedAndCompared`, `digestIsRebuiltFromTheLines`, `storedBytesAreCanonical`, `digestIsPinnedToTheModel`, `rangeRecompilesByteForByte`, `tamperIsRefused`; `load-measure` |
| FR-R03G2203-011 | `varietyEqualsThePlan`, `varietyIsOutsideTheDigest`, `catalogHoldsOneHundredLevelsInBandOrder` (world, tier) |
| FR-R03G2203-012 | `manifestFieldsAreRefused`, `theFirstBadFieldIsReported`, `recipeFieldsAreRefusedByName`, `slotsOutsideTheBandAreRefused`; shared helpers: read in the source; `documented-api` |
| SC-R03G2203-001 | `catalogHoldsOneHundredLevelsInBandOrder`, `witnessesVerifyAndEditEachChangedDialOnce` |
| SC-R03G2203-002 | `rangeIsUniqueAndProven`, `plainOraclesAndCertifyAgree`, `rangesCoverTheCatalogOnce`; `oracle-measure` |
| SC-R03G2203-003 | `storedKeysAreDistinct`, `copiesOfTheWideLevelAreRefused` |
| SC-R03G2203-004 | host: `digestIsPrintedAndCompared`, `digestIsPinnedToTheModel`, `rangeRecompilesByteForByte`; iOS 27.2 after core-27-x; iOS 26.5 after X-R03-G22 |
| SC-R03G2203-005 | `authoredLevelsOpenEachBand`, `ideasAreTaughtBeforeUse` |
| SC-R03G2203-006 | `movesRiseWithinAndAcrossBands` |
| SC-R03G2203-007 | the refusal tests of FR-012, `anUnfillableBandIsExhausted`, `theCounterexamplesAreRefused`, `tamperIsRefused` (30 of 30) |
| SC-R03G2203-008 | old pins: `host-core-r3`, and `d8ea3ce4c` changes no R03-G22-01/02 file; `api-baseline`; group g 150 s |
| SC-R03G2203-009 | `load-measure`: 0.102 s |
| US1 1, 2 | `catalogHoldsOneHundredLevelsInBandOrder`; `movesRiseWithinAndAcrossBands` |
| US2 1, 2 | `firstBandCompilesTwiceToTheSameBytes`, `rangeRecompilesByteForByte`; `digestIsPrintedAndCompared` (iOS 27.2 after core-27-x) |
| US3 1, 2, 3 | `rangeIsUniqueAndProven`; `plainOraclesAndCertifyAgree` (scenarios 2 and 3) |
| US4 1, 2 | `authoredLevelsOpenEachBand`; `ideasAreTaughtBeforeUse` |
| US5 1, 2, 3 | `theFirstBadFieldIsReported`; `anUnfillableBandIsExhausted`; `tamperIsRefused` |
| E1 | `unaliasedRotationsEqualPlainLitSets` |
| E2, E8 | `repairStepsEqualTheModel` |
| E3 | `draftsFollowTheDrawOrder`, `firstDraftsEqualTheModel`, `probe` |
| E4 | `bandsWithoutSeparatorsAreNeverRepaired`, `draftsFollowTheDrawOrder` |
| E5 | `startsFollowTheSharedDraw`, `aStartThatNeverFitsIsOutOfBand` |
| E6 | `theCounterexamplesAreRefused` |
| E7 | `copiesOfTheWideLevelAreRefused`, `geometryKeyIgnoresSymmetryAndLayerOrder` |
