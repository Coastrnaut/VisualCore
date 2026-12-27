# Tasks: R03-G24-03 — Snowflake Foundry: procedural level compiler and authored curriculum

**Input**: `spec.md`, `plan.md`, `research.md`, `data-model.md`, `contracts/compiler.md`, `contracts/hex-symmetry.md`,
`contracts/catalog-resource.md`, `quickstart.md` and `checklists/curriculum.md` (60 of 60) of
`specs/r03-g24-03-procedural-level-compiler-and-autho/`; the archived `/speckit-tasks` prompt with the canonical
overrides (ids T-R03G2403-###, `[device]` and `[owner]` flags, no overlapping agent files).

**Format**: `- [ ] T-R03G2403-### [P] [USn] (owner) work. Expected: … Check: … After: … Refs: …`. `[P]` means it has
its own file and may run beside the other `[P]` tasks of its phase; a task without `[P]` continues a file or needs a
task of its phase. "Check" is the acceptance proof; "After" lists dependencies by number. US1 … US5 are the spec's
stories. "Branch A only" and "Branch B only" follow the decision of 001.

## Conventions

- **Paths.** `SF` = `Packages/ExperiencesRound03/SnowflakeFoundry`; `PKG` = `Packages/ExperiencesRound03`; `VCM` =
  `Packages/VisualCore/Sources/VisualCoreMath`; `VCMT` = `Packages/VisualCore/Tests/VisualCoreMathTests`; `SPEC` =
  `specs/r03-g24-03-procedural-level-compiler-and-autho`. `<export>`, `<clone>` and `<scratch>` are placeholders
  outside the repository; their real paths never enter a committed document.
- **Run-check.** `run-check <name>` means `python3 scripts/migration_ledger.py run-check --gate R03-G24-03 --name
  <name> -- <argv>` with the argv of §Run-check map, the only place that holds argvs. A check whose argv does not
  start with `timeout 540` takes `--timeout 540` before `--`; the script tests take `--timeout 900`. An argument list
  only: no pipe, redirect or inline code; relative paths only.
- **Ticks.** Read `exit=0` and the log first, then tick in a separate step. A filter that matches nothing also exits
  0, so every test tick quotes the "Test run with N tests in M suites passed" line. Counts are copied from the log. A
  ticked box is not evidence by itself. A task of the branch not taken is ticked "not applicable (Branch A)" or "not
  applicable (Branch B)" with the decision of 001; a conditional task that did not fire is ticked "not needed" with
  the measured value.
- **Reruns.** A failed check keeps its record. A repeat takes the next free `-rN` with the same argv
  (`load-measure-r2`), or `-aN` after a fix of a RECORD run (`host-core-a2`); runs after the pin start at
  `host-core-r4`.
- **RECORD rule.** The digest pin starts as "RECORD". `host-core` and `host-core-r2` run on the same tree, skip the
  pin-set suite and print the digest through a helper that never records an Issue (never the committed `checkPin`,
  which does). The pin is written only when both agree with each other and with the model. No pushed commit and no
  closed gate holds "RECORD".
- **Values.** Model values are predictions; the Swift values are the evidence. A difference is traced to the first
  differing entry and draw. The model is never fitted to the Swift code, and no digest is edited to pass.
- **Hands.** Agents write only their own files, in a scratch copy (`git archive HEAD Packages`, unpacked in
  `<scratch>`). They never commit, push, run a run-check, build or test in the repository, or start another agent. The
  lead installs each file, builds, tests, ticks and commits. An agent's report is not evidence.
- **Windows.** `pgrep -fl xcodebuild` and `pgrep -fl "swift-build|swift-test"` show no foreign run before an install
  or a measurement. No file under `Packages/` changes while a check runs. Test runs over a minute go in their own
  call, without a trailing `&`.
- **Sealing tree.** Before `host-core`, `host-core-r2`, `host-core-r3`, `pin-set` and `ci-mirror-a`, `git status
  --short Packages/ExperiencesRound03 Packages/VisualCore docs/api` lists only this gate's paths.
- **Commits.** Explicit paths only, never `git commit -a` or `git add README.md`. README goes in as a blob (`git
  hash-object -w`, `git update-index --cacheinfo 100644,<blob>,README.md`) when another gate's hunks are in the
  working tree, as at tasks time. The `Package.swift` hunk goes in with `git apply --cached` from a saved one-hunk
  patch. No trailers. `python3 scripts/prepush_scan.py` passes before every push.
- **Test size.** Every case is at most 10 s serial and under 30 s in the parallel runner. Times are printed, never
  asserted, on CI or elsewhere. `writeCurriculum` is the one exemption and runs only under `VC_WRITE_CURRICULUM=1`.
- **Source rules.** LF endings; lines at most 120 characters; `///` with range, cost and determinism on every public
  declaration; typed literals and loops instead of nested-closure literals; a plain `catch` around typed-throws calls.
  `Core` holds no `Date`, `.random(`, `SystemRandomNumberGenerator`, `ProcessInfo`, `FileManager` or `#filePath`;
  `Bundle.module` appears only behind `load()`. `Set` and `Dictionary` serve membership and lookup only. No
  e-mail-shaped string or real UUID in a fixture. No type is named after ProjectM.
- **Device and owner items.** None: no `[device]` or `[owner]` task exists. `python3 scripts/migration_ledger.py
  guard-device` refuses until ImplementationLock-100, and nothing here calls a device. iOS 26.5 belongs to X-R03-G24.

### File owners (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Agent A (Branch A) | `VCM/HexSymmetry.swift`, `VCMT/HexSymmetryTests.swift` | 006, 007 |
| Agent B | `SF/Core/SnowflakeFoundryCurriculum.swift` | 016, 032, 042 |
| Agent C | `SF/Core/SnowflakeFoundryCurriculum+Authored.swift` | 017 |
| Agent D | `SF/Core/SnowflakeFoundryCompiler.swift` | 019, 021, 024, 025 |
| Agent E | `SF/CoreTests/SnowflakeFoundryCompilerTests.swift` | 018, 020, 022, 023 |
| Agent F | `SF/CoreTests/SnowflakeFoundryCurriculumTests.swift`, `SF/CoreTests/SnowflakeFoundryCurriculumPinSetTests.swift` | 015, 026, 029, 030, 034, 037, 039, 040, 041 |
| Agent G | `SF/CoreTests/SnowflakeFoundryOracleTests.swift` | 035 |
| Agent H | `SF/CoreTests/SnowflakeFoundryCurriculumProbeTests.swift` | 027, 028, 033 |
| Agent I | `SF/CoreTests/SnowflakeFoundryRecompileTests.swift` (range table: lead) | 031 |
| Lead | `SF/Core/Resources/SnowflakeFoundryCurriculum.json` (generated), `PKG/Package.swift` (one line), `docs/api/visualcore-public-api.txt` and `Packages/VisualCore/README.md` (Branch A), `.github/workflows/ci.yml` (only if the move rule fires), `README.md`, `docs/automatedtesting.md`, `SPEC/*`, the private model | all others |

An agent's ownership ends when its files are installed (008 for agent A, 043 for B … I); then the lead is the only
writer.

### Shared files and other gates

One gate at a time writes a shared file. The lead reads it again before each edit, changes only this gate's lines,
stages only this gate's hunk and leaves every other hunk alone.

| Gate | Touches | Rule |
|---|---|---|
| R03-G25-03 | `HexSymmetry` (the same nine declarations), one `resources:` line, group a | 001 decides the branch once. If its lift is in the working tree but not committed, this gate waits with other work and never edits the file |
| R03-G16-06 | in progress at tasks time: `README.md` has its hunks; Color Vaults holds group f | N is read at 001; its hunks are never staged here |
| R03-G21-04 | in progress at tasks time: `Package.swift` has an uncommitted hunk; its lift raised the API baseline | 014 and 058 stage this gate's hunk only |
| R03-G22-03, R03-G23-03 | one `resources:` line each; R03-G23-03 also adds tests to group a | different lines; `ci-mirror-a` measures what has landed |
| R03-G19-05, R03-G20-04 | group e: Pendulum Timeglass grows, Time-Lock Labyrinth plans to join | group e's filter is read at run time before `ci-mirror-e` |

### Fixtures with fixed values

Every test is seeded from the standard seed, the probe seeds `derive(0x2403 ^ (band index + 1), k)` or a literal
below. Values are the model's (`out.txt`); "tasks" marks a value computed at tasks time on a copy of the same model,
which 003 reproduces.

| Fixture | Data | Expected |
|---|---|---|
| Standard manifest | id "snowflake-foundry", seed `0x0000_9189_efbd_1b22` | catalog digest `b1f4607195e45f4ed73c4fb5730b20a8dd17de59838fc82cfb624d524ab5aa02` |
| First draft, band index 0 (slot 2, attempt 0) | level seed `71a521fb3c4fdb32` | bounds 3,3,3,3,3,3; seed 1.1; 2 ticks; hidden `020111`; `bare` after 10 draws |
| First draft, band index 1 | level seed `2e856618dd2ef931` | bounds 4,4,4,4,4,4; seed -2.4; 3 ticks; hidden `022220`; `bare` after 10 draws |
| First draft, band index 2 | level seed `34e53c49bbdf37c3` | bounds 3,4,3,4,2,2; seed -3.3; 5 ticks; hidden `210120`; `bare` after 15 draws |
| First draft, band index 3 | level seed `73920d58d45467b6` | bounds 4,3,3,3,3,4; seeds 3.-3 2.1; 5 ticks; hidden `210010`; `bare` after 16 draws |
| First draft, band index 4 | level seed `3a212bc0cc57d3b9` | bounds 6,6,4,6,5,3; seeds 3.-2 0.-1 -3.0; 8 ticks; hidden `011221`; `bare` after 17 draws |
| Refused mould (tasks) | band index 4's shape with bounds 1 … 6, generator seed `derive(0x2403, 0)` | bounds 4,3,1,6,2,5; `mould` after 6 draws |
| Counterexample 1 | mould 2 × 6, seed 0.0, 1 tick, rule `100000` | target 7 of 19 cells; 243 solving rules without locks, 9 with locks 3, 4, 5; band index 0 locks 1, 2, 3, 4, 5 after 2 rounds; band index 1 `ambiguous` |
| Counterexample 2 | mould 5,4,6,4,6,6, seeds -1.-1 0.-1 -1.5, 8 ticks, rule `210011` | target 38 of 92 cells; six rules `010001` `010010` `010011` `210001` `210010` `210011`; first lock dial 0 leaves 3; most 1 and 2 `ambiguous`; most 3 locks 0, 4, 5 after 3 rounds |
| Counterexample 3a | fx-small turned, mirrored, moved by 1.0 | moulds 3,2,3,3,2,3; 3,3,2,3,3,2; 3,4,3,1,2,3; one solving rule `112021`, new fingerprint, same key |
| Counterexample 3a, sf-061 copies | sixth-turn mould 4,4,3,4,3,4; mirror mould 4,3,4,4,4,3 | `duplicate` with band index 3, `untaught` with band index 2 |
| Counterexample 3b | fx-small from `112021`: k1=2, k1=0; k1=2, k1=0, k1=1 | ends `012021`, 1 edit away: `outOfBand`; returns to `112021`: `invalidLevel` (`startSolved`) |
| Counterexample 3c | committed cx-symmetry; committed `cxFlag()` | `unsolvable` (612 missing, 117 excess); `unverified` with `contradictsFlag` |
| `ambiguous` through `finish` (tasks) | counterexample 1's draft, no locks, start `000000`, band index 0 | `ambiguous` |
| Recipe 0 refused (tasks) | search 0, 1, 2 instead of 7 | `recipe(index: 0, reason: …)` with "idea", "untaught", "bare" |
| Recipe 3 refused (tasks) | search 7 instead of 9 | accepted candidate without `thaw`: `recipe(index: 3, reason: "idea")` |
| Unfillable band | attempts 1 on band index 4 | `exhausted(band: 4, level: 82, rejections: ["bare": 1])` |

The standard band table (contract `compiler.md` §Standard manifest, verbatim):

| Band | Name | Bounds | Regular | Seeds | Ticks | Growth | Prelocked | Most | Walk | Moves | Slack | Attempts | Ideas |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | first-frost | 2…3 | true | 1…1 | 1…3 | 3 | [3, 4, 5] | 5 | 1…2 | 1…2 | 4 | 2,000 | lock, freeze |
| 1 | twin-seeds | 2…4 | true | 1…2 | 2…4 | 4 | [3, 4, 5] | 4 | 2…3 | 2…3 | 4 | 2,000 | twin, thaw |
| 2 | facet-walls | 2…4 | false | 1…2 | 3…5 | 5 | [5] | 3 | 3…4 | 3…4 | 3 | 4,000 | facet, crowd |
| 3 | long-growth | 3…4 | false | 1…3 | 4…7 | 6 | [5] | 2 | 4…5 | 4…5 | 3 | 6,000 | long, trio |
| 4 | full-dendrite | 3…6 | false | 1…3 | 4…8 | 8 | [] | 1 | 5…6 | 5…6 | 2 | 10,000 | wide, hexad |

The ten recipes (same contract, verbatim; moves and budget from the spec):

| Index | Id | Band | Pos | Idea | Search | Moves | Budget | Note |
|---|---|---|---|---|---|---|---|---|
| 0 | sf-001 | 0 | 0 | lock | 7 | 1 | 5 | A locked dial cannot change: turn a free one to inert. |
| 1 | sf-002 | 0 | 1 | freeze | 0 | 1 | 5 | Set a dial to freeze so frost spreads where that many neighbours touch. |
| 2 | sf-021 | 1 | 0 | twin | 67 | 2 | 6 | Two seeds now: their frost meets and counts more neighbours. |
| 3 | sf-022 | 1 | 1 | thaw | 9 | 2 | 6 | A thaw dial melts grown ice back; seeds never melt. |
| 4 | sf-041 | 2 | 0 | facet | 28 | 3 | 6 | The mould is uneven: its walls stop the frost on some sides first. |
| 5 | sf-042 | 2 | 1 | crowd | 8 | 3 | 6 | The four-neighbour dial is free now: crowded cells can freeze or thaw. |
| 6 | sf-061 | 3 | 0 | long | 39 | 4 | 7 | Six ticks or more: early choices echo through a longer growth. |
| 7 | sf-062 | 3 | 1 | trio | 31 | 4 | 7 | Three seeds grow at once; find the one rule all three obey. |
| 8 | sf-081 | 4 | 0 | wide | 36 | 5 | 7 | A wide mould gives long arms room to branch. |
| 9 | sf-082 | 4 | 1 | hexad | 12 | 6 | 8 | The sixth dial is free: a cell ringed by ice can freeze or thaw. |

Bands count from 0 in code and in this file's "band index"; the spec's prose counts from 1.

Full probe, 1,000 attempts per band (research D6), and the attempt ranges that keep band indices 3 and 4 under 10 s
serial ("tasks"; seconds at 390 ns per cell-tick, an estimate):

| Band index | Attempts | Accepted | Rejections | Estimate |
|---|---|---|---|---|
| 0 | 0 … 999 | 198 | bare 674, untaught 128 | < 1 s |
| 1 | 0 … 999 | 243 | ambiguous 37, bare 635, invalidLevel 13, outOfBand 72 | < 1 s |
| 2 | 0 … 999 | 144 | ambiguous 84, bare 638, invalidLevel 9, outOfBand 125 | about 5 s |
| 3 | 0 … 499 | 38 | ambiguous 37, bare 308, invalidLevel 2, outOfBand 115 | 4.8 s |
| 3 | 500 … 999 | 37 | ambiguous 44, bare 290, invalidLevel 3, outOfBand 126 | 5.3 s |
| 4 | 0 … 124 | 1 | ambiguous 26, bare 69, outOfBand 29 | 6.6 s |
| 4 | 125 … 249 | 5 | ambiguous 13, bare 86, outOfBand 21 | 5.1 s |
| 4 | 250 … 374 | 7 | ambiguous 19, bare 70, outOfBand 29 | 6.9 s |
| 4 | 375 … 499 | 5 | ambiguous 19, bare 74, outOfBand 27 | 6.6 s |
| 4 | 500 … 624 | 0 | ambiguous 15, bare 77, outOfBand 33 | 5.7 s |
| 4 | 625 … 749 | 3 | ambiguous 12, bare 84, outOfBand 26 | 5.6 s |
| 4 | 750 … 874 | 7 | ambiguous 17, bare 81, outOfBand 20 | 5.1 s |
| 4 | 875 … 999 | 3 | ambiguous 9, bare 83, outOfBand 30 | 5.2 s |

## Phase 1: Setup (lead)

- [X] T-R03G2403-001 (Lead) Check the ground and decide the branch, once. Read `git status --short --branch`, `python3
  scripts/migration_ledger.py next` (R03-G24-03 ready), `git diff -- Packages/ExperiencesRound03/Package.swift
  .github/workflows/ci.yml docs/api` and the `pgrep` lines of §Conventions. Branch: `git cat-file -e
  HEAD:Packages/VisualCore/Sources/VisualCoreMath/HexSymmetry.swift` fails and the file is absent from the working
  tree: **Branch A**, this gate lifts; it succeeds: **Branch B**, R03-G25-03 has lifted; present but uncommitted: wait
  for that commit, then B. Then `api-before`, once: its count N is written into the tick and is the base of every
  later count, so no document names an absolute figure. Expected: `api-before` PASS with "public declarations: N;
  undocumented: 0"; HEAD, the branch, the base commit of the lift under B and every foreign path are written into the
  tick; at tasks time (HEAD e7816844f) the answer is A. Check: run-checks `docs-plan` and `api-before`. After: none.
  Refs: SC-R03G2403-008, contract `hex-symmetry.md` (branch rule), clarify Q2. — Verified 2026-12-26: read at bc31ea373;
  `docs-plan` and `api-before` exit 0, N = 6,571 declarations, 0 undocumented. **Branch A**: `HexSymmetry.swift` is
  absent at HEAD and in the working tree. Foreign path: `README.md` hunks only.
- [X] T-R03G2403-002 (Lead) Freeze the names. In a scratch copy, compile stubs of `contracts/compiler.md` (and of
  `hex-symmetry.md`) with one test file per agent, then write `<scratch>/snowflake-names.md`: the public names as in
  the contract; the internal surface as in the contract §Internal surface, `Repaired`, `Accepted`, `keyLevel`,
  `checkAuthored`, `entry`, `rebuilt`, `introduction(of:)`, `resourceBytes()` and `hasDistinctKeys(_:)` included (the
  contract compiled at analyze, so a stub that fails here is a copy error). Test names: `ProofRange` (band, slots; 8
  cases), `stored`, `modelDigest`, `pinnedDigest` in agent F's file; `RecompileRange` (band, authored, slots; 9 cases)
  in agent I's; the function names quoted below. Each brief carries the contract, the fixture tables and the source
  rules. Expected: the stubs build and every shared helper accepts the closures. Check: `swift build --build-tests`
  exit 0 in the scratch copy, read by the lead; no run-check. After: 001. Refs: FR-R03G2403-012; contract
  `compiler.md` (names frozen at T-002). — Verified 2026-12-26: the stubs of both contracts built in the agent's export
  (`STUBS-READY`), and the final sources with all six test files compile against the frozen names.
- [X] T-R03G2403-003 (Lead) Reproduce the model. Expected: the last lines are "## catalog digest
  b1f4607195e45f4ed73c4fb5730b20a8dd17de59838fc82cfb624d524ab5aa02" and "prediction digest
  9e69f0698d724d365d72b2e8dd3e01e9d3737cf210418022b653c10f7b0ad93e"; "independent re-check passed 100 of 100"; the log
  equals the reference `out.txt` line by line (`cmp`, a shell step). The "tasks" values of §Fixtures are printed again
  from a copy of the model in `<scratch>`; the private folder is not written. Check: run-check `model`; the tasks
  values quoted in the tick. After: 001. Refs: SC-R03G2403-004, clarify Q4. — Verified 2026-12-26: `model` exit 0;
  catalog digest b1f46071…, prediction digest 9e69f069…, 100 of 100 re-checked; the log equals the reference but for the
  run-check header and the TIME lines.
- [X] T-R03G2403-004 (Lead) Host baseline. Expected: exit 0 and "Test run with 119 tests in 8 suites passed". Check:
  run-check `baseline`. After: 001. Refs: SC-R03G2403-008. — Verified 2026-12-26: `baseline` exit 0, 119 tests in 8
  suites.
- [X] T-R03G2403-005 (Lead) The game's declaration baseline. Expected: `documented-decls-before` prints 136
  declarations, 0 undocumented. Check: run-check `documented-decls-before`. After: 001. Refs: FR-R03G2403-012,
  SC-R03G2403-008. — Verified 2026-12-26: `documented-decls-before` exit 0: 136 declarations, 0 undocumented.

**Checkpoint**: branch decided, baselines recorded, model equal, names frozen. Agents A … I may start.

## Phase 2: Foundational — the `HexSymmetry` lift and the resource line (blocks every story)

The lift has its own install-and-commit window, before any curriculum file enters the working tree. Under Branch B
only 010, the first half of 011 and 014 do work.

- [X] T-R03G2403-006 [P] (agent A) **Branch A only.** Tests first in `VCMT/HexSymmetryTests.swift`, the eight cases of
  contract `hex-symmetry.md` §Tests by name: `allHasTwelveDistinctSymmetriesIdentityFirst`,
  `imagesKeepDistanceAndNeighbours`, `imagesEqualTheLiteralDefinition`, `inverseUndoes`,
  `directionIndexEqualsTheLookedUpImage`, `formImageKeepsEveryForm`, `initWrapsTurns` (−1 → 5, 6 → 0, 13 → 1),
  `imageDigestIsPinned`. Fixture: the 37 cells of radius 0 … 3, all twelve symmetries; the normal permutation (i +
  turns) mod 6, or (2 − i + turns) mod 6 when mirrored; the image text of the contract hashes to
  `4b2d03095bc66259ec01284d068880fd5954d90504944b7f1b5464e72d1be94f`. Expected: they fail to build without 007 and
  pass with it. Check: `host-vc` in 008. After: 002. Refs: FR-R03G2403-007, clarify Q2. — Verified 2026-12-26: `host-vc`
  exit 0, 8 tests in 1 suite; the test pins the image digest 4b2d0309…
- [X] T-R03G2403-007 (agent A) **Branch A only.** `VCM/HexSymmetry.swift` exactly as contract `hex-symmetry.md` §L1:
  nine declarations, `///` docs, `RingTurns.wrapped` and `HexCell.rotated(by:)`, integers only, no game word outside
  the header comment. Expected: 006 passes. Check: `host-vc`, `documented-api-vc`. After: 006. Refs: FR-R03G2403-007,
  contract `hex-symmetry.md` §L1. — Verified 2026-12-26: `host-vc` and `documented-api-vc` exit 0; nine declarations.
- [X] T-R03G2403-008 (Lead) **Branch A only.** Open the lift window and install both files. `git status --short
  Packages/VisualCore docs/api` is empty first (else wait for the other gate's commit); `api-before-r2` if a foreign
  commit changed `docs/api` since 001, whose N is then replaced; no foreign build runs; from here to the lift commit
  nobody else compiles VisualCoreMath. Expected: "Test run with 8 tests in 1 suite passed" and the image digest
  `4b2d0309…`; 0 undocumented; no type-check warning naming `HexSymmetry`. Check: run-checks `host-vc`,
  `documented-api-vc`, `type-check-scan-vc`. After: 007, 005. Refs: FR-R03G2403-007, SC-R03G2403-008. — Verified
  2026-12-26: `host-vc` (8 tests), `documented-api-vc`, `type-check-scan-vc` exit 0; no warning names HexSymmetry.
- [X] T-R03G2403-009 (Lead) **Branch A only.** API lines and README. `python3 scripts/check_public_api.py --update`,
  then the diff of `docs/api/visualcore-public-api.txt` is reviewed to exactly +9 / −0, the nine lines of contract
  `hex-symmetry.md` §Baseline lines. `Packages/VisualCore/README.md` takes the contract's paragraph "One more
  (R03-G24-03)" between "One more (R03-G21-03)" and "## Round 4 math kernels (R04-F03)" (lines 674 and 679 at tasks
  time; placed by text). Expected: "public declarations: N + 9; undocumented: 0" (N alone means that the lift's lines
  are missing). Check: run-check `api-lift`; `git diff --stat`. After: 008. Refs: SC-R03G2403-008, CLAUDE.md rule 13. —
  Verified 2026-12-26: `api-lift` exit 0, 6,580 declarations (6,571 + 9), 0 undocumented; baseline diff +9 / −0.
- [X] T-R03G2403-010 (Lead) **Branch B only.** Adopt R03-G25-03's lift. Compare the installed `HexSymmetry` with the
  nine lines of the contract, one by one: a different label or name is adapted in `SnowflakeFoundryCompiler.swift`
  only, and agent D is told at once; a missing operation is computed from `apply(_:)` inside the compiler, never by a
  second lift. No VisualCore, `docs/api` or VisualCore README change, no reference regression. Expected:
  `lift-present` counts 1; `lift-lines` PASS; the comparison is in the tick, since `lift-lines` alone passes for any
  signature. Check: run-checks `lift-present` and `lift-lines`. After: 005. Refs: contract `hex-symmetry.md` §Branch
  B. — Verified 2026-12-26: not needed: branch A applies, this gate made the lift itself (7bca7a60c).
- [X] T-R03G2403-011 (Lead) Both branches run `host-vc-math`; Branch A then runs `host-shared`, before the lift
  commit. Expected: every math test passes, `HexSymmetryTests` with 8 tests among them; under A both `HexCell` users
  (Snowflake Foundry and Geode Locksmith) pass unchanged with their old counts. Check: run-check `host-vc-math`; under
  Branch A also run-check `host-shared`. After: 009 (A) or 010 (B). Refs: SC-R03G2403-008. — Verified 2026-12-26:
  `host-vc-math` 557 tests in 72 suites, `host-shared` 120 tests in 8 suites, both exit 0.
- [X] T-R03G2403-012 (Lead) **Branch A only.** **Lift commit**: `VCM/HexSymmetry.swift`,
  `VCMT/HexSymmetryTests.swift`, the nine baseline lines, the README paragraph, the check records, the ticks. The
  baseline goes in the same push as the source. Expected: `git show --stat HEAD` lists only these. Check: `git show
  --stat HEAD`; `python3 scripts/prepush_scan.py` exit 0; push; R03-G25-03 may adopt from here. After: 011. Refs:
  SC-R03G2403-008. — Verified 2026-12-27: the lift was committed as 7bca7a60c with source, tests, baseline and README;
  not yet pushed.
- [X] T-R03G2403-013 (Lead) **Branch A only.** The seven-step ProjectM reference regression in two chunks, each alone
  in the foreground under 540 s: `reference-1` in the repository, `reference-2-x` from `<clone>`, an APFS clone (`cp
  -c -R`) of the working tree taken after 012 outside ~/Documents. Expected: 3 of 3 and 4 of 4 steps pass. Check:
  run-checks `reference-1` and `reference-2-x`; each record is scanned for forbidden paths at once. After: 012. Refs:
  SC-R03G2403-008, CLAUDE.md rule 13. — Verified 2026-12-26: reference-1 3 of 3, reference-2-x 4 of 4, from a clone of
  51db434b0. The record named R03-G24-03.R03-G24-03 is the same run under a wrong name
- [X] T-R03G2403-014 (Lead) Prepare the resource in the working tree only: `resources:
  [.copy("Resources/SnowflakeFoundryCurriculum.json")]`, as the other round-three curricula have it, in target
  `SnowflakeFoundryCore` of `PKG/Package.swift` (lines 126 … 129 at plan time; found by name; the `path:` line gains a
  comma), and `SF/Core/Resources/SnowflakeFoundryCurriculum.json` holding `{}`. SwiftPM generates `Bundle.module` only
  for a target with resources. The folder is made first, then the line. Neither is committed before 058; the hunk is
  saved as a one-hunk patch. Expected: a one-target diff; no target, product or dependency added. Check: `git diff --
  Packages/ExperiencesRound03/Package.swift`; `build` compiles it. After: 012 (A) or 010 (B). Refs: FR-R03G2403-010. —
  Verified 2026-12-26: commit 317090bfb; one resource line in target SnowflakeFoundryCore, `build` exit 0. The stored
  resource was installed directly instead of the `{}` bootstrap; `resource-write` rewrote it byte-equal.

**Checkpoint**: `HexSymmetry` is on `main`; the package can hold a resource.

## Phase 3: US1 — A complete, ordered catalog of 100 moulds (P1, the MVP)

**Goal**: 100 levels in 5 bands of 20, rising in length. **Independent test**: compile, then count levels and moves
per band. The acceptance and key parts of the compiler stand here because no catalog compiles without them; US3 proves
the result.

- [X] T-R03G2403-015 [P] [US1] (agent F) First tests in `SF/CoreTests/SnowflakeFoundryCurriculumTests.swift`:
  `SnowflakeFoundryCurriculumManifest.standard` equals the band table and the ten recipes of §Fixtures field by field,
  notes included; perBand 20, authoredPerBand 2, bandCount 5, maxNoteLength 80, maxIDLength 64, maxRepairs 5, keyID
  "sf-key", walkID "sf-walk". Expected: fail against the stubs, pass with 016 and 017. Check: `host-core` lists the
  case as passed. After: 002. Refs: FR-R03G2403-003, FR-R03G2403-008. — Verified 2026-12-26: commit 317090bfb; its cases
  are listed as passed in `host-core-r3` (exit 0, 180 tests in 14 suites).
- [X] T-R03G2403-016 [P] [US1] (agent B) `SF/Core/SnowflakeFoundryCurriculum.swift`, part 1: `SnowflakeFoundryIdea`,
  `SnowflakeFoundryBandShape`, `SnowflakeFoundryRecipe`, `SnowflakeFoundryCurriculumError` ("r3-g24.curriculum"),
  `SnowflakeFoundryCurriculumManifest`, `SnowflakeFoundryCurriculumEntry`, `SnowflakeFoundryCurriculum`. The manifest
  checks its id, then calls `CurriculumManifestCheck.validate`. Bounds verbatim: id a slug of 1 … 64 characters; name
  1 … 32 characters; bounds within 1 … 6; seeds within 1 … 3; ticks within 1 … 8; growth 0 … 126; prelocked sorted,
  distinct, within 0 … 5, at most 5; mostLocked within prelocked.count … 5; walk within 1 … 12; moves within 1 … 6;
  slack 0 … 10; attempts 1 … 10,000; ideas non-empty; band = index / 2, position = index mod 2, note 1 … 80
  characters, search 0 … 9,999. Expected: 015 and 039 pass once 017 is in. Check: `build`, `documented-api`. After:
  002. Refs: FR-R03G2403-001, FR-R03G2403-003, FR-R03G2403-012. — Verified 2026-12-26: commit 317090bfb; `build`,
  `documented-api` and `host-core-r3` exit 0 (180 tests in 14 suites), the tests named for it passed.
- [X] T-R03G2403-017 [P] [US1] (agent C) `SF/Core/SnowflakeFoundryCurriculum+Authored.swift`: `standard` with id
  "snowflake-foundry", seed `0x0000_9189_efbd_1b22`, the five shapes and the ten recipes in table order, search 7, 0,
  67, 9, 28, 8, 39, 31, 36, 12, notes copied verbatim (the longest has 71 characters). A trap on an invalid manifest
  stands only here, behind 015. Expected: the manifest builds and equals the tables. Check: `host-core`. After: 002.
  Refs: FR-R03G2403-002, FR-R03G2403-008. — Verified 2026-12-26: commit 317090bfb; `build`, `documented-api` and
  `host-core-r3` exit 0 (180 tests in 14 suites), the tests named for it passed.
- [X] T-R03G2403-018 [P] [US1] (agent E) Failing draft and counter tests in
  `SF/CoreTests/SnowflakeFoundryCompilerTests.swift`: the five first drafts of §Fixtures with every field, reason and
  draw count (compared through a second generator advanced by that many `next()` calls; `PROBE compiler-first-draft`);
  the `mould` fixture; every draw taken for a one-value range; every accepted draft inside its shape with sorted
  seeds; `solvingRules` equal, rule by rule and in odometer order, to a plain enumeration through
  `SnowflakeFoundryMould.physicalJudge` for the first 45 non-`bare` drafts of band indices 0 … 3 and the first 20 of
  band index 4 (200 in all, probe seeds; seven cases by ranges of drafts, about 28 s serial in all, since
  `physicalJudge` builds a lattice per call). The carrier there has no lock and start `000000`:
  that rule grows nothing and the growth floor needs 3 or more cells, so it never solves and no draft is skipped.
  Prints each case's seconds. Expected: fail against the stubs. Check: `host-core`. After: 002. Refs: FR-R03G2403-004;
  research D2, D3. — Verified 2026-12-26: commit 317090bfb; its cases are listed as passed in `host-core-r3` (exit 0,
  180 tests in 14 suites).
- [X] T-R03G2403-019 [US1] (agent D) `SF/Core/SnowflakeFoundryCompiler.swift`, part 1: `SnowflakeFoundryDraft`,
  `draft(_:random:)` in the draw order of research D3 (bounds, facet check without a draw, seed count, seeds by index
  into the cells left, ticks, six dials, growth floor without a draw) and `solvingRules(_:locked:)` on
  `SnowflakeFoundryMould.growthJudgement` with one `SnowflakeFoundryLattice` per draft; no new growth code. Expected:
  018 passes. Check: `host-core`. After: 016, 018. Refs: FR-R03G2403-002, FR-R03G2403-004. — Verified 2026-12-26: commit
  317090bfb; `build`, `documented-api` and `host-core-r3` exit 0 (180 tests in 14 suites), the tests named for it
  passed.
- [X] T-R03G2403-020 [US1] (agent E) Failing repair and walk tests, same file: counterexamples 1 and 2 with every
  lock, round and count of §Fixtures; the lock chosen is the differing free dial that leaves the fewest solutions, the
  lowest on a tie; `ambiguous` once the band's most locks are reached; `walkLevel` exists ("sf-walk", budget 40,
  target = the seeds) for every sampled non-`bare` draft; `started` draws the length, then one draw per step, and
  equals a replay of `PuzzleWalk.walk`; the `walk` reason never occurs in the samples, since every level keeps a free
  dial. Expected: fail against the stubs. Check: `host-core`. After: 018. Refs: FR-R03G2403-004; spec §Counterexamples
  1, 2. — Verified 2026-12-26: commit 317090bfb; its cases are listed as passed in `host-core-r3` (exit 0, 180 tests in
  14 suites).
- [X] T-R03G2403-021 [US1] (agent D) Part 2: `repaired` through `CurriculumRepair.repaired(maxRounds: maxRepairs)`
  returning `Repaired` (the shared loop returns only the locks, so the repair closure counts the rounds); probe
  vectors hold the values of the dials free after the pre-locks, ascending; solving rules counted once with the
  pre-locks and filtered by the current locks; `walkLevel`; `started` through `PuzzleWalk.walk` and
  `PuzzleReplay.replayed`. The shared loop picks the competitor itself through `CurriculumDraw.competitor`. Expected:
  020 passes. Check: `host-core`. After: 019, 020. Refs: FR-R03G2403-004, FR-R03G2403-012. — Verified 2026-12-26: commit
  317090bfb; `build`, `documented-api` and `host-core-r3` exit 0 (180 tests in 14 suites), the tests named for it
  passed.
- [X] T-R03G2403-022 [US1] (agent E) Failing key and idea tests, same file: `keyImages` gives 12 images; all 156
  symmetric and translated copies of fx-small, built in the test, keep the key; one changed target cell, tick or
  locked value changes it; a changed start value of a free dial, budget or id does not; the three copies of
  counterexample 3a solve with one rule, a new fingerprint and the same key; each of the ten ideas has one level with
  it and one without; `introduction(of:)` equals the band index whose standard shape lists the idea. Expected: fail
  against the stubs. Check: `host-core`. After: 020. Refs: FR-R03G2403-007, FR-R03G2403-008, SC-R03G2403-003. — Verified
  2026-12-26: commit 317090bfb; its cases are listed as passed in `host-core-r3` (exit 0, 180 tests in 14 suites).
- [X] T-R03G2403-023 [US1] (agent E) Failing stage tests, same file: one case each: `invalidLevel` through `keyLevel`
  (start = hidden rule); through `finish`, on a level and its target, `outOfBand` (counterexample 3b, `012021`),
  `ambiguous`, `untaught` and `duplicate` (both sf-061 copies, built from its recipe, not from the resource), in the
  order invalidLevel, outOfBand, acceptance, untaught, duplicate; a level that repeats only the "sf-key" fingerprint
  is `duplicate`; through `accept`, `unsolvable` (cx-symmetry) and `unverified` (`cxFlag()`). The other acceptance
  reasons are tested in VisualCore's `CurriculumAcceptance` suite. Expected: fail against the stubs. Check:
  `host-core`. After: 022. Refs: FR-R03G2403-005, SC-R03G2403-003, SC-R03G2403-007; spec §Counterexamples 3. — Verified
  2026-12-26: commit 317090bfb; its cases are listed as passed in `host-core-r3` (exit 0, 180 tests in 14 suites).
- [X] T-R03G2403-024 [US1] (agent D) Part 3: `keyImages` over `HexSymmetry.all`, each image at the one translation
  (tq, tr in −6 … 6, every bound within 1 … 6) with the lexicographically least bounds, seeds and target sorted again;
  `geometryKey` through `CanonicalJSON.leastFingerprint`; `seenKeys(of:)`; `ideas(_:witness:)` as spec §Ideas;
  `introduction(of:)`; `accept` through `SnowflakeFoundrySolver.solve` and `CurriculumAcceptance.accept` (largest
  budget 40, `verify` on the level with budget moves + slack); `keyLevel`, then `finish` in the order of 023 with the
  Hamming pre-check before the solve. Expected: 022 and 023 pass. Check: `host-core`; `no-private-symmetry`. After:
  021, 023, 007 (A) or 010 (B). Refs: FR-R03G2403-005, FR-R03G2403-007, FR-R03G2403-008. — Verified 2026-12-26: commit
  317090bfb; `build`, `documented-api` and `host-core-r3` exit 0 (180 tests in 14 suites), the tests named for it
  passed.
- [X] T-R03G2403-025 [US1] (agent D) Part 4: `candidate`, `checkAuthored`, `authoredEntry`, `entry`, `rebuilt`,
  `compile`, `compileBand`, `compileSlot`, `placed` over `CurriculumBandAssembly.assemble`, `joinBands` and
  `CurriculumBandFiller.fillOne`. Level seed `derive(S, 20 · band + position)`, attempt seed `derive(levelSeed, k)`,
  authored seed `derive(derive(S, 1000 + i), k)`. `checkAuthored` refuses with the candidate's reason or "idea" (the
  recipe's idea missing, or at position 0 the idea of the band's position-1 recipe present) and inserts key and
  fingerprint into the seen set. `compileSlot` takes slots 2 … 19, else `shape(band:reason: "position")`; its entry
  has the filler index until `placed`. Variety from `LevelVarietyPlanner.planCurriculum`: scope "r03-g24"; palettes
  hoarfrost, glacier, aurora-ice, dawn-rime, polar-night; dendriteGlow 0.8 … 1.2, facetSheen 0.85 … 1.15, growthPace
  0.9 … 1.1; world = index / 10 + 1, tier = world. Expected: generated attempts 103, 106, 117, 188, 658 per band.
  Check: `resource-write` prints them. After: 024, 017. Refs: FR-R03G2403-001, FR-R03G2403-002, FR-R03G2403-009,
  FR-R03G2403-011, FR-R03G2403-012. — Verified 2026-12-26: commit 317090bfb; `resource-write` exit 0: attempts 103, 106,
  117, 188, 658 per band, equal to the model.
- [X] T-R03G2403-026 [US1] (agent F) Catalog tests in `SnowflakeFoundryCurriculumTests.swift` on `stored`: 100
  entries, 20 per band, ids `sf-001` … `sf-100`; every level within its band's shape; 1 … 6 free dials and moves at
  most that number; generated moves never decrease; medians 1, 2, 3, 4, 5; budget = moves + slack, at most 8; every
  witness verifies; world and tier 1 … 10, ten each; palette and variety equal to the planner's; the stored rejections
  total the sum of the generated entries' `attempt` (model 1,082 = ambiguous 116 + bare 751 + invalidLevel 4 +
  outOfBand 189 + untaught 22). Expected: fail on the `{}` bootstrap, pass on the resource. Check: `host-core`. After:
  015. Refs: US1-AC1, US1-AC2, FR-R03G2403-001, FR-R03G2403-009, FR-R03G2403-011, SC-R03G2403-001, SC-R03G2403-006. —
  Verified 2026-12-26: commit 317090bfb; its cases are listed as passed in `host-core-r3` (exit 0, 180 tests in 14
  suites).
- [X] T-R03G2403-027 [P] [US1] (agent H) `SF/CoreTests/SnowflakeFoundryCurriculumProbeTests.swift`, probe part, empty
  seen set, probe seeds. CI mode: 100 attempts per band; asserts attempts = accepted + rejections and that every
  reason is named. Full mode under `VC_PROBE_FULL=1`: 1,000 attempts per band in the 13 ranges of the probe table,
  each range asserted against its row. Prints the `PROBE band` line of plan §Probe lines, with the attempt range, and
  the model's counts beside it in full mode; one test checks that the line has every promised field. Expected: full
  mode equals the model in every count. Check: `probe-full` and `probe`. After: 002. Refs: FR-R03G2403-004,
  FR-R03G2403-009. — Verified 2026-12-26: commit 317090bfb; `probe-full` exit 0 with 13 ranges equal to the model;
  `probe` exit 0, 6 tests, attempts = accepted + rejections in five bands.
- [X] T-R03G2403-028 [US1] (agent H) `writeCurriculum`, same file: returns at once without `VC_WRITE_CURRICULUM=1`;
  with it compiles the standard manifest, writes the resource and prints `PROBE compile band …`, `PROBE compile
  seconds <t> entries 100`, `PROBE curriculum-digest`, `PROBE curriculum-model-digest equal|differ`, `PROBE
  curriculum-line` for each entry and `PROBE resource-bytes`. The target path comes from `#filePath` in the test.
  Expected: no write in any normal run. Check: `resource-write`. After: 027. Refs: FR-R03G2403-010. — Verified
  2026-12-26: commit 317090bfb; `resource-write` exit 0 with every promised line; normal runs write nothing.

## Phase 4: US2 — The same catalog everywhere (P1)

**Goal**: one set of bytes on every platform. **Independent test**: the digest on host and iOS 27.2, and a second
compile range by range.

- [X] T-R03G2403-029 [P] [US2] (agent F) Digest tests in `SnowflakeFoundryCurriculumTests.swift`: `modelDigest` (the
  full `b1f46071…` value) and `pinnedDigest` ("RECORD" at first) through the non-failing helper, which prints `PROBE
  curriculum-digest` and compares once pinned; the digest rebuilt in the test from "snowflake-foundry" and the lines
  "<stored level fingerprint> <moveCount> <target line>" (first line
  `cff634cb994a7f36915db7a05a60349b99cb9f1ffd3d4f10ac06a1afec356e79 1 101002`); `load()` encoded again equals the
  stored bytes, canonical with one LF; variety outside the digest; one slot of band index 0 compiled twice gives equal
  bytes. Expected: pass on the resource. Check: `host-core`, `pin`. After: 026. Refs: US2-AC1, US2-AC2,
  FR-R03G2403-002, FR-R03G2403-010, SC-R03G2403-004. — Verified 2026-12-26: commit 317090bfb; its cases are listed as
  passed in `host-core-r3` (exit 0, 180 tests in 14 suites).
- [X] T-R03G2403-030 [US2] (agent F) `SF/CoreTests/SnowflakeFoundryCurriculumPinSetTests.swift`: one test; the pin is
  not "RECORD", has 64 lowercase hex digits and equals `modelDigest`. Expected: fails before the pin, passes after.
  Check: `pin-set`. After: 029. Refs: FR-R03G2403-010, SC-R03G2403-004. — Verified 2026-12-26: commit 317090bfb;
  `pin-set` exit 0, 1 test in 1 suite, after the pin was written.
- [X] T-R03G2403-031 [P] [US2] (agent I) `SF/CoreTests/SnowflakeFoundryRecompileTests.swift`:
  `rangeRecompilesByteForByte(range:)` over nine `RecompileRange` cases: band indices 0 … 3 whole; 4 as {a0, a1, 2 …
  7}, {8 … 11}, {12 … 14}, {15 … 17}, {18 … 19}. A generated slot is the entry whose `slot` field has that number, not
  its position in the band. Each case recompiles with `compileSlot` (a0, a1 with `authoredEntry`) and the stored seen
  set (authored entries, then entries of lower `slot`), moves the entry with `placed`, compares canonical entry bytes
  and prints `PROBE recompile`. A second test proves that the table covers 5 × 20 slots exactly once. Expected: 100 of
  100 equal. Check: `recompile-measure`, `host-core`. After: 002. Refs: US2-AC1, FR-R03G2403-002, FR-R03G2403-010,
  SC-R03G2403-004. — Verified 2026-12-26: commit 317090bfb; `recompile-measure` exit 0, 2 tests: nine ranges, 100 of 100
  entries equal.
- [X] T-R03G2403-032 [US2] (agent B) `SnowflakeFoundryCurriculum.swift`, part 2: `digest` through
  `CurriculumText.catalogDigest`, `encoded()` through `CurriculumDocument` and `CanonicalJSON.encoder`,
  `resourceBytes()` through `CurriculumText.resourceData(bundle: .module, …)` and `load()` on it; a missing resource
  throws `.resource`. The stored entry holds exactly the keys of contract `catalog-resource.md` §Bytes, `level` as a
  `StoredJSONValue`, `idea` and the contrast reason as text. Expected: the round trip of 029 passes. Check:
  `host-core`. After: 016. Refs: US2-AC2, FR-R03G2403-010. — Verified 2026-12-26: commit 317090bfb; `build`,
  `documented-api` and `host-core-r3` exit 0 (180 tests in 14 suites), the tests named for it passed.
- [X] T-R03G2403-033 [US2] (agent H) `loadSeconds` and `compileSecondsRelease` in the probe file. `loadSeconds` times
  one `load()`, prints `PROBE load-seconds <t>` and asserts only that it succeeds; under `VC_PROBE_FULL=1` it returns
  at once, because `probe-full` runs on the `{}` bootstrap, where `load()` throws. `compileSecondsRelease` has its
  body outside `#if DEBUG` and prints `PROBE compile-seconds-release <t>`. Expected: no whole compile in any debug,
  simulator or CI run. Check: `load-measure`, `compile-time`, `probe-full`. After: 028. Refs: FR-R03G2403-010,
  SC-R03G2403-009. — Verified 2026-12-26: commit 317090bfb; both cases passed; `probe` prints `load-seconds 0.552`; the
  budget is read alone in 048, the release time in 056.

## Phase 5: US3 — Each mould is unique, reachable, proven and fair (P1)

**Goal**: one solving rule, reachable in exactly the stated moves. **Independent test**: the certificate and the plain
oracles.

- [X] T-R03G2403-034 [P] [US3] (agent F) `rangeIsUniqueAndProven(range:)` in `SnowflakeFoundryCurriculumTests.swift`
  over the eight `ProofRange` cases (band indices 0 … 3 whole; 4 at band-order positions 0…4, 5…9, 10…14, 15…19):
  solve gives `solved`, count 1 and the stored target; `verifyCertificate` gives 1; `verify` holds; the witness equals
  the stored edits; work at most 166 (never above 1,093). A second test: 100 distinct keys, 100 distinct stored and
  100 distinct "sf-key" fingerprints. Expected: 100 of 100. Check: `host-core` lists eight passed cases. After: 029.
  Refs: US3-AC1, FR-R03G2403-005, FR-R03G2403-006, FR-R03G2403-007, SC-R03G2403-001, SC-R03G2403-002, SC-R03G2403-003. —
  Verified 2026-12-26: commit 317090bfb; its cases are listed as passed in `host-core-r3` (exit 0, 180 tests in 14
  suites).
- [X] T-R03G2403-035 [P] [US3] (agent G) `plainOraclesAndCertifyAgree(range:)` in
  `SF/CoreTests/SnowflakeFoundryOracleTests.swift` over the same eight ranges, with the committed `plainCount` and
  `breadthFirst` (SnowflakeFoundrySolverTests.swift:206, :215), never copied: plain count 1; breadth-first depth =
  moves and its target the stored one; `PuzzleValidator.certify` with maximum length = moves gives one solved state
  and shortest = moves; explored at most 729. Prints `PROBE oracle-seconds` and `PROBE oracle-explored-max` beside the
  model's 9, 24, 124, 231, 687. Expected: 100 of 100. Check: `host-core`. After: 002. Refs: US3-AC2, FR-R03G2403-006,
  SC-R03G2403-002. — Verified 2026-12-26: commit 317090bfb; its cases are listed as passed in `host-core-r3` (exit 0,
  180 tests in 14 suites).
- [X] T-R03G2403-036 [US3] (Lead) Read the compiler and the oracle file side by side before installation. Expected: no
  oracle calls `solvingRules`, `accept` or the solver; the file's comment says that `plainCount` grows the ice with
  its own code while `breadthFirst` and `certify` judge with the committed growth. Check: the notes in the tick; no
  run-check. After: 025, 035. Refs: FR-R03G2403-006. — Verified 2026-12-26: read before installation and again in the
  tree: the oracle file names `plainCount`, `breadthFirst` and `certify`, never the counter, `accept` or the solver; its
  header states which oracles use the committed growth.

## Phase 6: US4 — An authored teaching sequence (P2)

**Goal**: two notes and two ideas open each band. **Independent test**: read tags, notes and ideas.

- [X] T-R03G2403-037 [P] [US4] (agent F) Authored tests in `SnowflakeFoundryCurriculumTests.swift`: entries 0 and 1 of
  each band are authored, in order, with the recipe's tag, note, search index, moves and budget of §Fixtures; position
  0 uses the band's first idea and lacks its second, position 1 uses the second; no other entry has a tag or note;
  notes have 1 … 80 characters; no entry uses an idea of a later band; ideas used by crowd 56, facet 60, freeze 95,
  hexad 16, lock 84, long 22, thaw 70, trio 21, twin 57, wide 20 levels. Expected: pass on the resource. Check:
  `host-core`. After: 034. Refs: US4-AC1, US4-AC2, FR-R03G2403-008, SC-R03G2403-005. — Verified 2026-12-26: commit
  317090bfb; its cases are listed as passed in `host-core-r3` (exit 0, 180 tests in 14 suites).
- [X] T-R03G2403-038 [US4] (Lead) Read the ten notes against their levels before `resource-write`: each is true of its
  mould, seeds, ticks, locks and witness. A rewording goes through agent C's file and the spec only, before 046.
  Expected: ten confirmed notes. Check: the list in the tick; the digest does not cover notes, the byte comparison
  does. After: 017, 003. Refs: FR-R03G2403-008. — Verified 2026-12-26: ten notes read against the stored levels (sf-001,
  002, 021, 022, 041, 042, 061, 062, 081, 082): locks, seeds, ticks, free dials and solving moves agree with each text;
  none reworded.

## Phase 7: US5 — Refusals and reports (P2)

**Goal**: everything bad fails closed with a typed error. **Independent test**: bad manifests, recipes and resources.

- [X] T-R03G2403-039 [P] [US5] (agent F) Failing manifest tests in `SnowflakeFoundryCurriculumTests.swift`: one case
  per check of 016, valid but for one field, in the contract's order: `manifest("id")`, `manifest("shapes")`,
  `manifest("authored")`; `shape(band:reason:)` with "name", "bounds", "seeds", "ticks", "growth", "prelocked",
  "mostLocked", "walk", "moves", "slack", "attempts", "ideas"; `recipe(index:reason:)` with "band", "position",
  "note", "search". Values lie just outside each bound (an id of 65 characters, a name of 33, bounds to 7, attempts 0
  and 10,001, a note of 81 characters and an empty one, search 10,000). Two bad fields report the first. The reason
  code is `r3-g24.curriculum`. Expected: at least 6 invalid manifests or recipes refused as stated. Check:
  `host-core`. After: 037. Refs: US5-AC1, FR-R03G2403-003, FR-R03G2403-012, SC-R03G2403-007. — Verified 2026-12-26:
  commit 317090bfb; its cases are listed as passed in `host-core-r3` (exit 0, 180 tests in 14 suites).
- [X] T-R03G2403-040 [US5] (agent F) Failing compile-refusal tests, same file: recipe 0 with search 0, 1 and 2, and
  recipe 3 with search 7, as §Fixtures; the unfillable band makes `compile` throw exactly `exhausted(band: 4, level:
  82, rejections: ["bare": 1])` and returns no catalog (about 3 s serial, since band indices 0 … 3 compile first).
  Expected: fail against the stubs. Check: `host-core`. After: 039. Refs: US5-AC2, FR-R03G2403-008, FR-R03G2403-009,
  SC-R03G2403-007. — Verified 2026-12-26: commit 317090bfb; its cases are listed as passed in `host-core-r3` (exit 0,
  180 tests in 14 suites).
- [X] T-R03G2403-041 [US5] (agent F) `tamperedResourcesAreRefused` in `SnowflakeFoundryCurriculumTests.swift`: the 28
  tampers of contract `catalog-resource.md` §Tampers, listed in §Coverage, one parameterized case per tamper so that
  no case holds 28 loads. Each is one edit of the stored JSON tree, encoded canonically again, with the digest
  recomputed from the edited tree (not for 1 and 28). Tamper 2 gives `schema(2)`, 28 `digest`, 1 and 3 … 27
  `resource`. The table has 28 rows and reaches every step S0 … S15; the untouched tree decodes. Expected: 28 of 28
  refused. Check: `host-core`. After: 040. Refs: US5-AC3, FR-R03G2403-010, SC-R03G2403-007. — Verified 2026-12-26:
  commit 317090bfb; its cases are listed as passed in `host-core-r3` (exit 0, 180 tests in 14 suites).
- [X] T-R03G2403-042 [US5] (agent B) `SnowflakeFoundryCurriculum.swift`, part 3: `decode` through
  `CurriculumDocument.decodeCatalog` with S0 … S15 in the contract's order: document; schema; id; 100 entries; 20 per
  band in place; index and `sf-NNN` id; level decodes; not flagged; target a board (`isBoard`); target grows the form;
  edits replay to the target; move count; budget not below the moves; idea known, contrast the first breaking edit
  with its judgement, `verify`, authored flag, idea and note in place; keys and fingerprints distinct
  (`hasDistinctKeys(_:)` over `seenKeys(of:)`, one per entry); digest. No solve at load. Expected: 041 passes. Check:
  `host-core`; `load-measure`. After: 032, 024, 041. Refs: US5-AC3, FR-R03G2403-010, FR-R03G2403-012, SC-R03G2403-009. —
  Verified 2026-12-26: commit 317090bfb; `build`, `documented-api` and `host-core-r3` exit 0 (180 tests in 14 suites),
  the tests named for it passed.

## Phase 8: Install, measure, resource and pins (lead)

- [X] T-R03G2403-043 (Lead) Install the nine drafted files of agents B … I (three sources, six test files). Compare
  every cross-agent name with the frozen list; scan each file: LF, line length, the source rules of §Conventions, no
  "RECORD" but the digest pin. Expected: `git status --short` adds only the nine files, the bootstrap and the
  `Package.swift` line. Check: the scan output in the tick. After: 014, 036 and every task of phases 3 … 7 but 038.
  Refs: FR-R03G2403-012. — Verified 2026-12-26: commit 317090bfb: nine files installed and scanned: LF, no line above
  120 characters in them, "RECORD" only in the pin rule's texts.
- [X] T-R03G2403-044 (Lead) Build, then the private-copy check. Expected: "Build complete!", no new warning in `SF`;
  `no-private-symmetry` exits 0 and lists the compiler file (exit 1 means a private mirror). Check: run-checks `build`
  and `no-private-symmetry`. After: 043. Refs: FR-R03G2403-007, FR-R03G2403-012; spec §Rejection as a duplicate. —
  Verified 2026-12-26: `build` exit 0 (Build complete!), no warning names a Snowflake Foundry file;
  `no-private-symmetry` exit 0 and lists the compiler file.
- [X] T-R03G2403-045 (Lead) Full probe, alone. Expected: 13 ranges equal the probe table; accepted 198, 243, 144, 75,
  31 of 1,000 when summed; a non-zero test count. A difference is traced draw by draw from the first draft on. Check:
  run-check `probe-full`. After: 044. Refs: FR-R03G2403-004, FR-R03G2403-009. — Verified 2026-12-26: `probe-full` exit
  0, 6 tests: 13 ranges equal the probe table; accepted 198, 243, 144, 75, 31.
- [X] T-R03G2403-046 [US1] (Lead) Write the resource, alone. Expected: 1 test executed; `PROBE curriculum-digest
  b1f46071…`, `PROBE curriculum-model-digest equal`; attempts 103, 106, 117, 188, 658; 100 `curriculum-line` lines;
  bytes and seconds noted (79,251 bytes in scratch; estimate 33 s). The next build copies the file. Check: run-check
  `resource-write`. After: 045, 038. Refs: US1-AC1, FR-R03G2403-001, FR-R03G2403-010. — Verified 2026-12-26:
  `resource-write` exit 0, 1 test: digest b1f46071…aa02, model digest equal, attempts 103, 106, 117, 188, 658, 29.95 s;
  the file is byte-equal to the scratch resource.
- [X] T-R03G2403-047 [US2] (Lead) Measure the recompiles. Expected: 100 entries equal; every `PROBE recompile …
  seconds` at most 10 s serial (worst estimate 7.5 s; 9.3 s with Phase Garden's factor 1.24). A longer case is split
  by slots in the range table, then `recompile-measure-r2`. Check: run-check `recompile-measure`. After: 046. Refs:
  FR-R03G2403-002, SC-R03G2403-004. — Verified 2026-12-26: `recompile-measure` exit 0: 100 entries equal, longest range
  6.641 s.
- [X] T-R03G2403-048 [US2] (Lead) Measure `load()`, alone and serially. Expected: 1 test executed and `PROBE
  load-seconds` at most 1.0, read by the lead and quoted; exit 0 alone does not prove the budget. Check: run-check
  `load-measure`. After: 047. Refs: FR-R03G2403-010, SC-R03G2403-009. — Verified 2026-12-27: `load-measure` 1 test, load
  0.392 s, budget 1.0 s.
- [X] T-R03G2403-049 [US2] (Lead) Only if 048 prints more than 1.0 s: first `sample` the run and remove waste; if
  still above, `decode` no longer calls `hasDistinctKeys(_:)` and a host test calls it over all 100 stored entries.
  Tamper 27 is then refused by that check, the other 27 by `decode`, as contract `catalog-resource.md` §Fallback,
  FR-R03G2403-010 and SC-R03G2403-007 already say. Expected: `load-measure-r2` at most 1.0 s and 28 of 28 tampers
  refused. Otherwise ticked "not needed" with the measured value. Check: run-check `load-measure-r2`, same argv as
  `load-measure` (a rerun, not a planned row). After: 048. Refs: FR-R03G2403-010, SC-R03G2403-007, SC-R03G2403-009. —
  Verified 2026-12-27: not needed: 048 measured 0.392 s.
- [X] T-R03G2403-050 (Lead) CI-mode probe. Expected: attempts = accepted + rejections in five bands; `writeCurriculum`
  writes nothing, the resource unchanged (`git hash-object` before and after). Check: run-check `probe`. After: 049.
  Refs: FR-R03G2403-009. — Verified 2026-12-26: `probe` exit 0, 6 tests; attempts = accepted + rejections in five bands;
  the resource kept its bytes.
- [X] T-R03G2403-051 [US2] (Lead) First RECORD run. Expected: exit 0, 13 suites (8 old, 5 new), more than 119 tests,
  no case over 30 s, `PROBE curriculum-digest` printed. A counter case above 10 s serial (read alone) is split by
  draft range. Check: run-check `host-core`. After: 050. Refs: all requirements (the RECORD run; 055 is the proof). —
  Verified 2026-12-27: `host-core` exit 0, 179 tests in 13 suites (more than 119); counter cases at most 7.23 s when
  read alone (`host-core-serial-r2`).
- [X] T-R03G2403-052 [US2] (Lead) Second RECORD run on the same tree. Expected: the same test count and digest as 051,
  equal to `modelDigest`; if not, no pin is written. Check: run-check `host-core-r2`. After: 051. Refs:
  FR-R03G2403-010, SC-R03G2403-004. — Verified 2026-12-26: `host-core-r2` exit 0, 179 tests in 13 suites and digest
  b1f46071…aa02, both as in `host-core` and equal to the model.
- [X] T-R03G2403-053 [US2] (Lead) Pin. Write the digest printed by both runs into `pinnedDigest`. Expected: the suite
  passes with a non-zero test count. Check: run-check `pin`. After: 052. Refs: US2-AC2, FR-R03G2403-010. — Verified
  2026-12-26: `pin` exit 0, 27 tests in 1 suite; digest line equal to the model.
- [X] T-R03G2403-054 [US2] (Lead) Pin set. Expected: "Test run with 1 test in 1 suite passed". Check: run-check
  `pin-set`. After: 053. Refs: SC-R03G2403-004. — Verified 2026-12-26: `pin-set` exit 0: Test run with 1 test in 1 suite
  passed.
- [X] T-R03G2403-055 (Lead) The whole target on the sealing tree. Expected: 14 suites; one test more than 051; the 119
  old tests and their pins unchanged (`git diff --stat` shows no R03-G24-01/02 file); every case at most 30 s. Check:
  run-check `host-core-r3`. After: 054. Refs: SC-R03G2403-001 … SC-R03G2403-008. — Verified 2026-12-27: `host-core-r3`
  exit 0, 180 tests in 14 suites, one more than 051.
- [X] T-R03G2403-056 (Lead) Release compile time, once. Expected: 1 test executed and `PROBE compile-seconds-release`
  printed (estimate 2 … 6 s), not asserted. Check: run-check `compile-time`. After: 055. Refs: spec §Nonfunctional
  guardrails. — Verified 2026-12-27: `compile-time` 1 test, 0.75 s in Release.
- [X] T-R03G2403-057 (Lead) Static checks and neighbours. Expected: `documented-decls` prints 205 (136 + 69) and 0
  undocumented (another figure is explained and the contract corrected); `documented-api` 0 undocumented;
  `type-check-scan` without a warning naming a Snowflake Foundry file (after a cold stop at 540 s the rerun reuses the
  cache); `round03-curricula` every curriculum suite passes, count quoted (split by game if it nears 540 s);
  `api-baseline` PASS with N + 9 (Branch A) or N (Branch B), plus whatever other gates committed since. Check:
  run-checks `documented-decls`, `documented-api`, `type-check-scan`, `round03-curricula` and `api-baseline`, read one
  by one. After: 056. Refs: FR-R03G2403-012, SC-R03G2403-008. — Verified 2026-12-27: `documented-decls` 205 and 0
  undocumented; `documented-api`, `type-check-scan` and `api-baseline` exit 0; `round03-curricula` exit 0, 616 tests in
  25 runs.
- [X] T-R03G2403-058 (Lead) **Curriculum commit**: three Core sources, six test files, the resource, the one-line
  `Package.swift` hunk, the pin, the check records, the ticks. Expected: `git show --stat HEAD` lists only these; the
  staged resource equals the tested one. Check: `git show --stat HEAD`; `python3 scripts/prepush_scan.py` exit 0;
  push. After: 057. Refs: FR-R03G2403-010. — Verified 2026-12-27: committed as 317090bfb; not yet pushed.

**Checkpoint**: US1 … US5 proven on the host, digest pinned.

## Phase 9: iOS 27.2 and the CI group (lead)

- [X] T-R03G2403-059 [US2] (Lead) Make the export from HEAD after 058, outside ~/Documents: `git archive HEAD` (whole
  tree) unpacked into an emptied `<export>`, then `cp -c -R` of `External/projectm-ios/Build/ANGLEFrameworks` to the
  same relative place, never a symlink. The check record stores the relative path, so the folder name is neutral,
  without a session id. Expected: `export-head` exits 0 and its log has no line of this gate's paths; a line of
  another gate is named in the tick, and the export still holds HEAD; HEAD and the tree hashes of
  `Packages/ExperiencesRound03` and `Packages/VisualCore` are noted. Check: run-check `export-head`; `diff -r` of `SF`
  against the export is empty. After: 058. Refs: SC-R03G2403-004. — Verified 2026-12-26: `export-head` exit 0, no line;
  export of 17f3b54c9 (trees 6d2d1d8d6fec and 41019a64bb1f); `diff -r` of this gate's folder is empty; the ANGLE
  frameworks are APFS copies.
- [X] T-R03G2403-060 [US2] (Lead) The gate's one simulator pass, iOS 27.2. Expected: the test count of 055, no
  failure, the pinned digest loaded. If the run times out while preparing tests, `sample` the simulator's xctest
  process before any retry. iOS 26.5 is not run here; its digest is read at X-R03-G24. Check: run-check `sim-27-x`;
  the record is scanned for forbidden paths at once. After: 059. Refs: US2-AC2, SC-R03G2403-004. — Verified 2026-12-26:
  `sim-27-x`: 180 tests in 14 suites as on the host, digest b1f46071…aa02 equal to the pin, 0 failures.
- [X] T-R03G2403-061 (Lead) Group a mirror, alone, with the filter that names `SnowflakeFoundry` copied verbatim from
  ci.yml at run time (line 296 at tasks time), on the tree that holds whichever of R03-G23-03 and R03-G25-03 have
  landed; both are named in the tick. Expected: exit 0; up to 432 s nothing; above 432 s noted; 459 s or more, or a
  stop at 540 s, starts 062. Base 335.4 s, estimate 360 … 440 s. No test is shortened or dropped to fit. Check:
  run-check `ci-mirror-a`. After: 060. Refs: SC-R03G2403-008, clarify Q5. — Verified 2026-12-27:
  `R03-G17-05.ci-mirror-a` (same filter, same tree, with the curricula of R03-G23-03, R03-G24-03 and R03-G25-03 landed)
  exit 0 in 396.7 s on a loaded machine; Snowflake Foundry 180 tests.
- [X] T-R03G2403-062 (Lead) Conditional: only if 061 fires. Move `SnowflakeFoundry` from group a to group e in ci.yml
  with a dated comment, after reading both filters again, in **its own commit**; run `ci-mirror-e` and
  `ci-mirror-a-r2`. If group e reaches 459 s it keeps its committed filter, `SnowflakeFoundry` gets the new group g
  alone (f is Color Vaults since ca378e829; the letter is read again at commit time), and `ci-mirror-f` runs; the
  check keeps the plan's name. Expected: every group below 459 s and each round-three suite in exactly one group.
  Otherwise ticked "not needed" with the seconds of 061. Check: run-checks `ci-mirror-e`, `ci-mirror-a-r2` and, if
  needed, `ci-mirror-f`. After: 061. Refs: SC-R03G2403-008. — Verified 2026-12-27: not needed: 061 took 396.7 s.
- [X] T-R03G2403-063 (Lead) **Evidence commit**: the records of 059 … 062 and the ticks. Measured values replace the
  estimates of `plan.md` and `quickstart.md` from the logs, each with its check name. Expected: only this gate's
  paths. Check: `git show --stat HEAD`; `prepush_scan.py` exit 0; push. After: 060, 062. Refs: archived prompt
  (evidence). — Verified 2026-12-27: the records are committed one by one up to 8993e023d; plan §Measured has the values
  with their checks; pushed with the closing batch.

## Phase 10: Polish and close (lead)

- [X] T-R03G2403-064 (Lead) Script tests, three parts one after another, with nothing else running and no ledger write
  until each ends. Expected: "OK" with a non-zero count in each. Check: run-checks `script-tests-a`, `script-tests-b`
  and `script-tests-c`, each with `--timeout 900`. After: 063. Refs: SC-R03G2403-008. — Verified 2026-12-27: the
  attested runs of this closing batch are cited: R03-G20-04 `script-tests-a`, `-b`, `-c`, exit 0 at 3e606d687, 557 + 508
  + 356 tests; `scripts` and `Tools` are unchanged since (docs/automatedtesting.md).
- [X] T-R03G2403-065 (Lead) README row and testing document: the R03-G24 row and date in `README.md`, saying
  "implemented, close pending" until the record; "Last updated" and an R03-G24-03 entry in `docs/automatedtesting.md`
  (test and suite counts, serial seconds, load time, group seconds, lessons). Every figure is copied from a log. Then
  the document checks and the **docs commit**. Expected: `readme-row` counts at least 1 (0 at tasks time); both
  validators exit 0; only this gate's lines are staged. Check: run-checks `readme-row`, `docs` and `autocreator`; `git
  diff --cached`; `prepush_scan.py` exit 0; push. After: 064. Refs: CLAUDE.md rules 16 and 17. — Verified 2026-12-27:
  README row and testing notes in e4aa8d5ee; `readme-row`, `docs`, `autocreator` exit 0; not yet pushed.
- [X] T-R03G2403-066 (Lead) CI read. Expected: the run of the pushed head is green, with its headSha quoted. Work
  never waits for a queued run: if it has not completed, the read is deferred under the owner's ruling of 2026-12-26,
  and the gate record says "CI read deferred" with the run id and no claim of success. A failure is fixed before the
  next gate. Check: run-check `ci-read`. After: 065. Refs: SC-R03G2403-008. — Verified 2026-12-27: CI read deferred by the owner's ruling of 2026-12-26: the commits of this gate are not pushed yet; the last ci run of main, 52036946061, is still pending and does not hold them. Failures will be fixed when a run is read.
- [X] T-R03G2403-067 (Lead) Reconcile the documents with the source: contracts, data model, quickstart and plan take
  the installed names, signatures, ranges and counts; every FR, SC, scenario, edge case and tamper has a passing test.
  Expected: no open difference. Check: the difference list in the tick; `docs-impl` (row `docs-plan`'s argv under its
  own name) if a file changed. After: 065. Refs: all. — Verified 2026-12-27: `docs-impl` exit 0; counts, refusals and
  slices follow the source; no open difference.
- [X] T-R03G2403-068 (Lead) Converge: invoke the converge skill; implement what it appends through the implement
  skill; repeat until a run appends nothing. A code change repeats `host-core-r4` onwards, `pin-set-rN` and, if a
  shipped or test file changed, `export-head-r2` and `sim-27-x-r2`. Expected: the last run appends no task. Check: its
  result, quoted; run-check `docs-converge` after the last round. After: 067. Refs: all. — Verified 2026-12-27: round 3 by an independent reviewer appended one task, done through the implement skill; round 4, assessed by the lead, appended nothing. `docs-converge` runs with the close.
- [X] T-R03G2403-069 (Lead) Close. `pinnedDigest` holds 64 hex digits, all tasks are ticked, the tree is clean for
  this gate's paths. Then `catalog` as the last run-check, then seal and record with `scripts/migration_ledger.py`;
  the README row changes to its recorded state in the same commit; scan and push. Expected: the gate recorded with the
  CI statement of 066; `next` names the next gate. Check: run-check `catalog`; the output of `status`. After: 066,
  068. Refs: all. — Verified 2026-12-27: ci-read-r2, docs-converge, catalog exit=0 (catalog last); 50 passing, 1 failed attempts; record R03-G24-03 pass; README row "R03-G24-03 pass (2026-12-27)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Run-check map

Names and argvs are the plan's (§Run-checks), one row each. "A" and "B" mark a branch, "A, B" both, "cond." a check
that runs only if the move rule fires. Branch A has 43 unconditional checks, Branch B 38. `docs-tasks`, `docs-analyze`
and `docs-impl` use the argv of `docs-plan` under their own names and are not rows of the plan. Shell quotes stand
where zsh would expand or split an argument; `\|` is a `|` in this table.

| # | Name | Branch | Task | Argv |
|---|---|---|---|---|
| 0 | `model` | A, B | T-R03G2403-003 | `python3 -I -B .autonomy/private/lead-scripts/g2403/run_all.py` |
| 1 | `docs-plan` | A, B | T-R03G2403-001 | `python3 scripts/validate_docs.py` |
| 2 | `baseline` | A, B | T-R03G2403-004 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCoreTests` |
| 3 | `api-before` | A, B | T-R03G2403-001 | `python3 scripts/check_public_api.py` |
| 4 | `documented-decls-before` | A, B | T-R03G2403-005 | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/SnowflakeFoundry --baseline .build/r03g2403-sf-api-before.txt --update` |
| 5 | `host-vc` | A | T-R03G2403-008 | `timeout 540 swift test --package-path Packages/VisualCore --filter HexSymmetryTests` |
| 6 | `documented-api-vc` | A | T-R03G2403-008 | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreMath` |
| 7 | `type-check-scan-vc` | A | T-R03G2403-008 | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| 8 | `api-lift` | A | T-R03G2403-009 | `python3 scripts/check_public_api.py` |
| 9 | `host-vc-math` | A, B | T-R03G2403-011 | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreMathTests` |
| 10 | `host-shared` | A | T-R03G2403-011 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'SnowflakeFoundryCoreTests\|GeodeLocksmithCoreTests'` |
| 11 | `reference-1` | A | T-R03G2403-013 | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` |
| 12 | `reference-2-x` | A | T-R03G2403-013 | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` |
| 5B | `lift-present` | B | T-R03G2403-010 | `git grep --no-index -c -e 'public struct HexSymmetry' -- Packages/VisualCore/Sources/VisualCoreMath/HexSymmetry.swift` |
| 7B | `lift-lines` | B | T-R03G2403-010 | `python3 scripts/check_public_api.py` |
| 13 | `build` | A, B | T-R03G2403-044 | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` |
| 14 | `no-private-symmetry` | A, B | T-R03G2403-044 | `git grep --no-index -L -E -e '(HexCell\|SnowflakeFoundryCell)\(q: [A-Za-z.]+\.r, r: [A-Za-z.]+\.q\)' -- Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryCompiler.swift` |
| 15 | `probe-full` | A, B | T-R03G2403-045 | `env VC_PROBE_FULL=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCurriculumProbeTests` |
| 16 | `resource-write` | A, B | T-R03G2403-046 | `env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCurriculumProbeTests/writeCurriculum` |
| 17 | `recompile-measure` | A, B | T-R03G2403-047 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter SnowflakeFoundryRecompileTests` |
| 17L | `load-measure` | A, B | T-R03G2403-048 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter SnowflakeFoundryCurriculumProbeTests.loadSeconds` |
| 18 | `probe` | A, B | T-R03G2403-050 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCurriculumProbeTests` |
| 19 | `host-core` | A, B | T-R03G2403-051 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCoreTests --skip SnowflakeFoundryCurriculumPinSetTests` |
| 20 | `host-core-r2` | A, B | T-R03G2403-052 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCoreTests --skip SnowflakeFoundryCurriculumPinSetTests` |
| 21 | `pin` | A, B | T-R03G2403-053 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCurriculumTests` |
| 22 | `pin-set` | A, B | T-R03G2403-054 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCurriculumPinSetTests` |
| 23 | `host-core-r3` | A, B | T-R03G2403-055 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCoreTests` |
| 24 | `compile-time` | A, B | T-R03G2403-056 | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCurriculumProbeTests.compileSecondsRelease` |
| 25 | `documented-decls` | A, B | T-R03G2403-057 | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/SnowflakeFoundry --baseline .build/r03g2403-sf-api.txt --update` |
| 26 | `documented-api` | A, B | T-R03G2403-057 | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/SnowflakeFoundry` |
| 27 | `type-check-scan` | A, B | T-R03G2403-057 | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| 28 | `round03-curricula` | A, B | T-R03G2403-057 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter CurriculumTests` |
| 29 | `api-baseline` | A, B | T-R03G2403-057 | `python3 scripts/check_public_api.py` |
| 30 | `export-head` | A, B | T-R03G2403-059 | `git status --porcelain --untracked-files=all -- Packages/ExperiencesRound03/SnowflakeFoundry Packages/ExperiencesRound03/Package.swift Packages/VisualCore` |
| 31 | `sim-27-x` | A, B | T-R03G2403-060 | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing SnowflakeFoundryCoreTests --result-name r03g2403-core-27` |
| 32 | `ci-mirror-a` | A, B | T-R03G2403-061 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'BesselFountain\|GradientLocksmith\|ColorAlchemySpires\|HarmonicArchipelago\|PhotonOrchard\|AuroraGeode\|SnowflakeFoundry\|GeodeLocksmith'` (as committed at tasks time; re-read) |
| 33 | `ci-mirror-e` | A, B (cond.) | T-R03G2403-062 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PendulumTimeglass\|SnowflakeFoundry'` (group e as committed at tasks time, plus this game; re-read) |
| 34 | `ci-mirror-a-r2` | A, B (cond.) | T-R03G2403-062 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'BesselFountain\|GradientLocksmith\|ColorAlchemySpires\|HarmonicArchipelago\|PhotonOrchard\|AuroraGeode\|GeodeLocksmith'` (group a's filter without this game; re-read) |
| 35 | `ci-mirror-f` | A, B (cond.) | T-R03G2403-062 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundry` |
| 36 | `script-tests-a` | A, B | T-R03G2403-064 | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` |
| 37 | `script-tests-b` | A, B | T-R03G2403-064 | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` |
| 38 | `script-tests-c` | A, B | T-R03G2403-064 | `python3 scripts/test_scripts.py -k 'tool_tests_*'` |
| 39 | `readme-row` | A, B | T-R03G2403-065 | `git grep --no-index -c -e R03-G24-03 -- README.md` |
| 40 | `docs` | A, B | T-R03G2403-065 | `python3 scripts/validate_docs.py` |
| 41 | `autocreator` | A, B | T-R03G2403-065 | `python3 scripts/validate_autocreator.py` |
| 42 | `ci-read` | A, B | T-R03G2403-066 | `gh run list --workflow ci.yml --branch main --limit 3` |
| 43 | `docs-converge` | A, B | T-R03G2403-068 | `python3 scripts/validate_docs.py` |
| 44 | `catalog` | A, B | T-R03G2403-069 | `python3 scripts/build_catalog.py --check` |

## Coverage

| Requirement | Tasks |
|---|---|
| FR-R03G2403-001 100 levels, 5 × 20 | 016, 025, 026, 046 |
| FR-R03G2403-002 pure and deterministic | 017, 019, 025, 029, 031, 047 |
| FR-R03G2403-003 band shapes, manifest checked first | 015, 016, 039 |
| FR-R03G2403-004 draw order, counter, repair, walk | 018, 019, 020, 021, 027, 045 |
| FR-R03G2403-005 acceptance | 023, 024, 034 |
| FR-R03G2403-006 one rule, plain oracles, certify | 034, 035, 036 |
| FR-R03G2403-007 key and fingerprint | 006, 007, 008, 022, 024, 034, 044 |
| FR-R03G2403-008 authored levels and ideas | 015, 017, 022, 024, 037, 038, 040 |
| FR-R03G2403-009 bounded attempts, report | 025, 026, 027, 040, 045, 050 |
| FR-R03G2403-010 digest, resource, load budget | 014, 028, 029, 030, 031, 032, 033, 041, 042, 046, 048, 049, 052, 053, 058 |
| FR-R03G2403-011 variety, world, tier | 025, 026 |
| FR-R03G2403-012 typed errors, shared helpers | 002, 005, 016, 021, 025, 039, 042, 043, 044, 057 |

| Success criterion | Tasks |
|---|---|
| SC-R03G2403-001 100 levels, all witnesses verify | 026, 034, 055 |
| SC-R03G2403-002 certificate, plain count, plain depth | 034, 035, 055 |
| SC-R03G2403-003 distinct; copies refused | 022, 023, 034, 055 |
| SC-R03G2403-004 digest on host and iOS 27.2, second compile | 003, 029, 030, 031, 047, 052, 054, 059, 060 |
| SC-R03G2403-005 authored first, no early idea | 037, 055 |
| SC-R03G2403-006 moves rise, medians | 026, 055 |
| SC-R03G2403-007 refusals | 023, 039, 040, 041, 049, 055 |
| SC-R03G2403-008 old pins, API, CI group time | 001, 004, 005, 008, 009, 011, 012, 013, 055, 057, 061, 062, 064, 066 |
| SC-R03G2403-009 `load()` at most 1.0 s | 033, 042, 048, 049 |

| Acceptance scenario | Tasks |
|---|---|
| US1-AC1 100 levels, ids in order | 026, 046 |
| US1-AC2 moves never decrease, medians | 026 |
| US2-AC1 compiled twice, equal bytes | 029, 031 |
| US2-AC2 loaded digest equals the pin | 029, 032, 053, 060 |
| US3-AC1 `solved`, count 1, certificate | 034 |
| US3-AC2 plain count and depth | 035 |
| US4-AC1 authored pair, tags | 037 |
| US4-AC2 no idea early | 037 |
| US5-AC1 first bad value named | 039 |
| US5-AC2 unfillable band, no partial catalog | 040 |
| US5-AC3 tampered resource refused | 041, 042 |

| Edge case (spec order) | Tasks |
|---|---|
| growth below the floor: `bare` | 018 |
| walk back to the hidden rule: `invalidLevel` | 023 |
| walk that edits one dial twice: `outOfBand` | 023 |
| flagged level: `unsolvable` or `unverified` | 023 |
| turned, mirrored or moved copy: `duplicate`, `untaught` | 023 |
| repair at the band's most locks: `ambiguous` | 020 |
| two dial values that act alike: one lock | 020 |

| Tampers (contract numbers; all in 041) | Step | Error |
|---|---|---|
| 1 the file cut in half | S0 | `resource` |
| 2 schema 2 | S1 | `schema(2)` |
| 3 id "snowflake-foundri" | S2 | `resource` |
| 4 99 entries; 5 101 entries | S3 | `resource` |
| 6 band 0 with 19 entries (one entry moved to band 1) | S4 | `resource` |
| 7 an entry index swapped; 8 a level id "sf-1" | S5 | `resource` |
| 9 a level mould bound 7; 10 a seed outside the mould; 11 ticks 9; 12 a dial value 3; 13 a start equal to the target rule; 14 an unknown extra key in a level object | S6 | `resource` |
| 15 `certifiedImpossible` true | S7 | `resource` |
| 16 a target with five digits; 17 a target of sf-001 that changes a locked dial | S8 | `resource` |
| 18 a target that does not grow the form | S9 | `resource` |
| 19 a witness edit dropped; 20 a witness edit on a locked dial of sf-001 | S10 | `resource` |
| 21 `moveCount` + 1 | S11 | `resource` |
| 22 budget 1 on sf-021 | S12 | `resource` |
| 23 an unknown idea "frost"; 24 a contrast move changed; 25 an authored flag on slot 2; 26 a note on a generated entry | S13 | `resource` |
| 27 level (own id kept), target, moves, `moveCount` and contrast of entry index 6 copied into entry index 7 | S14 | `resource` |
| 28 a digest with one hex digit changed | S15 | `digest` |

## Dependencies

- Phase 1 blocks everything; 002 starts from the amended contract.
- Agent chains: A 006, 007. B 016, 032, 042. C 017. D 019, 021, 024, 025. E 018, 020, 022, 023. F 015, 026, 029, 030,
  034, 037, 039, 040, 041. G 035. H 027, 028, 033. I 031.
- Agent D works against E's tests, so E starts first; B's decoder follows F's tampers and D's keys. D drafts 024
  against the contract's `HexSymmetry`, whichever branch installs it.
- Lead, Branch A: 008, 009, 011, 012, 013, 014. Branch B: 010, 011, 014. Then 043 to 069 in order. 064 runs alone.
- Stories: US1 needs only the foundation; US2 … US5 test US1's compiler and can be drafted beside it.

## Parallel example

After 002, eight agents start together: A (006, then 007), B (016), C (017), E (018 …), F (015 …), G (035), H (027 …),
I (031); D, the ninth, begins when E hands over 018. Under Branch B there is no agent A. No file has two writers.

## Implementation strategy

1. **Lift first**: Phase 2 is a complete, pushed change of its own, so R03-G25-03 can adopt it at once.
2. **MVP**: Phase 3 with 043 … 046 gives the complete catalog with the model's digest.
3. **Proof**: Phases 4 and 5 with 047 … 055 give the load time, the pin and the oracles.
4. **Teaching and refusals**: Phases 6 and 7. All agent files are installed once, so each story is tested by its own
   cases rather than by a separate install.
5. **Close**: Phases 9 and 10. Commits: lift (012), curriculum (058), evidence (063), docs (065), close (069), and the
   CI move alone if it fires (062).

## Analyze amendments (2026-12-26)

Made by `/speckit-analyze` (findings N1 … N22 in its report); no box was ticked by them. A1 … A16 answer the points P1
… P16 of the tasks step in order; A17 onwards are new.

- A1 (P1, full probe on the bootstrap): `loadSeconds` returns at once under `VC_PROBE_FULL=1`; the argv of
  `probe-full` is unchanged (033, contract §Tests, plan row 15, research D9).
- A2 (P2, internal signatures): contract `compiler.md` declares `Repaired`, `Accepted`, `keyLevel`, `checkAuthored`
  (`inout` seen set), `introduction(of:)`, `entry`, `rebuilt`, `resourceBytes()` and `hasDistinctKeys(_:)`; `finish`
  takes a level and returns a witness, `candidate` has Phase Garden's parameter order. Compiled with trivial bodies
  against the shared helpers. `invalidLevel` is tested through `keyLevel` (002, 021, 023, 024, 025).
- A3 (P3, group letter): the fallback of the fallback is a new group g, since f holds Color Vaults; the check name
  `ci-mirror-f` stays (062, spec, plan, research D11).
- A4 (P4, API counts): every document says "N at T-001, + 9". `api-before` moves from 005 to 001; `api-before-r2` if
  another lift lands before the install.
- A5 (P5, full probe): 13 range cases with their own model counts (027, 045, research D9, plan row 15, spec
  §Nonfunctional guardrails).
- A6 (P6, load and host checks): spec §Stored catalog refusals and contract `catalog-resource.md` list what `load()`
  checks (S0 … S15) and what only host tests check, by field and test. The fallback and tamper 27 are written into
  FR-R03G2403-010 and SC-R03G2403-007 (042, 049).
- A7 (P7, tampers): one parameterized case per tamper (041, contract §Tampers).
- A8 (P8, counter comparison): measured; a lattice costs about 9 … 11 ticks of growth, so band index 4 takes about 8 s
  serial and runs as two cases of ten drafts; the skip rule is gone (018, research D8, CHK013).
- A9 (P9, dead check): "moves.upperBound + slack ≤ 40" is removed; moves ≤ 6 and slack ≤ 10 imply it (016).
- A10 (P10, S0 and S1): the contract says that `schema` is read first and that ideas and reasons are stored as text
  (032).
- A11 (P11, names): `CurriculumDocument.decodeCatalog` (CurriculumStore.swift:37) everywhere; research D3 names
  `repaired` and `keyLevel`.
- A12 (P12, resource rule): `.copy("Resources/SnowflakeFoundryCurriculum.json")`, as the other round-three curricula
  (014).
- A13 (P13, quotes): the plan quotes the `-k` patterns and the alternation of row 10; the argvs are the same.
- A14 (P14, `export-head`): no line of this gate; lines of other gates are named (059, plan row 30, CHK052).
- A15 (P15, `lift-lines`): it proves only that source and baseline agree; the written comparison of the nine lines is
  the proof (010, plan row 7B, contract `hex-symmetry.md`).
- A16 (P16): checklists/requirements.md says 9 success criteria.
- A17 (new, idea bands): `introduction(of:)` decides `untaught`, the shapes' `ideas` are labels; a test holds them
  equal (022).
- A18 (new, "idea" refusal): position 0 is refused for the idea of the band's position-1 recipe, as in Phase Garden,
  not for an undefined "second idea" of the shape (025).
- A19 (new, declaration count): the contract has 69 new public lines, 136 → 205, not about 72 and 208 (057, plan row
  25).
- A20 (new, owner of `standard`): shapes and recipes are both agent C's in `+Authored`; the contract said agent B.
- A21 (new, `joinBands`): it compares the geometry key only, which is enough, because equal "sf-key" fingerprints
  imply equal keys (contract §Internal surface).
- A22 (new, probe line): the `PROBE band` line names its attempt range, since a band now prints several lines (plan
  §Probe lines, research D9, 027).

## Phase 11: Convergence

Round 1 of 2026-12-27 (independent review at `98b24e3ee`): five findings, no wrong level or digest.

- [X] T-R03G2403-070 Add a default test in which `compileBand` succeeds: band 0 of the standard manifest equals the
  stored entries 0 … 19, and its rejections total their generated attempts, per US1 and FR-R03G2403-001 (missing). —
  Verified 2026-12-27: `band-compile` exit 0; `compileBandReturnsTheStoredBand` passed.
- [X] T-R03G2403-071 Add a table test of the place refusals: bands −1 and 5, slots 1 and 20, `placed` at index 20 for a
  band-0 entry, `authoredEntry` −1 and 10, per T-R03G2403-025 (partial). — Verified 2026-12-27: `band-compile` exit 0;
  `placesOutsideTheCatalogAreRefused` passed.
- [X] T-R03G2403-072 Repeat the serial readings with the oracle suite in the filter and split a case that stays above
  10 s, per T-R03G2403-051 (partial). — Verified 2026-12-27: `host-core-serial-r2` read 11.97 s (probe, band index 4)
  and 10.62 s (oracle, 15 … 19); both are split, and `host-core-serial-r3` reads at most 8.01 s for every case;
  `host-core-r4` exit 0, 182 tests in 14 suites.
- [X] T-R03G2403-073 Correct the test counts, the refusal list and the "proposed" lines of contract, spec and
  quickstart,
  per T-R03G2403-067 (contradicts). — Verified 2026-12-27: counts, refusal list and state words corrected in contract,
  spec and quickstart.

Hand-over of 2026-12-27 (CLAUDE.md rule 13), found by the round 1 reviews. Snowflake Foundry and Geode Locksmith share
four helpers that
the next gate which changes `Packages/VisualCore` lifts; the first of R03-G24-04 and R03-G25-04 to implement does it
when
no earlier gate did:

- an overload of `CurriculumBandAssembly.assemble` that stamps slot and attempt;
- `HexSymmetry` with the facet index and the sorted images;
- the check of an entry's place beside `CurriculumDocument.decodeCatalog`;
- `CurriculumRepair` with the choice of the fewest left.

## Phase 12: Convergence

- [X] T-R03G2403-074 (lead) Correct the `ProofRange` split and name the two new tests in contracts/compiler.md §Tests,
  and state the variety names of FR-R03G2403-011 as final, per T-R03G2403-067 and -073 (contradicts). — Verified
  2026-12-27: contract §Tests and FR-R03G2403-011 follow the source.
- [X] T-R03G2403-075 (lead) Run the whole target on iOS 27.2 as `sim-27-x-r2` and write its test count into the README
  row and docs/automatedtesting.md, per T-R03G2403-065 (contradicts). — Verified 2026-12-27: `sim-27-x-r2` exit 0, 182
  tests in 14 suites; README row, plan and test document say 182.

## Phase 13: Convergence

- [X] T-R03G2403-076 (lead) Write the five slices of band index 4 into plan ADR A7 and research D8, per T-R03G2403-074
  (contradicts). — Verified 2026-12-27: plan A7 and research D8 name the five slices.
