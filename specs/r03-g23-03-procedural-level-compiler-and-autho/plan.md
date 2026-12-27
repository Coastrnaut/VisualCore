# Implementation Plan: R03-G23-03 — Aurora Geode: procedural level compiler and authored curriculum

**Branch**: `r03-g23-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`) |
**Date**: 2026-12-26 | **Spec**: [spec.md](spec.md)

**Input**: the feature specification (specify `bfe6e12c8`, clarify `a93dc28fa`) and the committed sources; the base of
every unchanged check is `13335b7f8` (the record of R03-G23-02), after which `Packages/ExperiencesRound03/AuroraGeode`
has no change. Swift figures were measured in a scratch copy made by `git archive` (debug build, host, serial;
research D1 … D7); model figures come from the specify model, rerun for this plan with both digests reproduced
(prediction `e26f3115…`, catalog `264830f1…`). Figures of the prototype are no evidence of the installed code; those of
the installed code (commit `7498771c0`) name their check and stand in research §Measurements at implement.

## Summary

Three game files, one generated resource and six test files join `AuroraGeodeCore`; VisualCore is not changed.

- **`AuroraGeodeCompiler`** builds a level from a hidden setting: draft in the normative draw order, the exact
  **placement counter** over the public `AuroraGeodeCrystal.exits`, the shared lock repair, the shared walk, the
  lower-bound pre-check, one `AuroraGeodeSolver.solve`, the shared acceptance, ideas, key and goal cap.
- **`AuroraGeodeCurriculum`** holds the ideas, band shapes, recipes, manifest, entries, digest, encoder and decoder.
- **`AuroraGeodeCurriculum.json`** is written by one gated tool test, then recompiled byte for byte by ranges.

A complete Swift prototype of the compile loop was built in the scratch copy: it produced all 100 levels with the
model's catalog digest `264830f1b872cc5517af91d4949a0f53836613e8c54d1dcfca7a60e15aae0455` on its first run, in 36.0 s
serial, and its counter equalled the solver on 110 of 110 solves. The method and every draw order are therefore
settled; the installed code reproduced the digest, the 110 solves and every count (`resource-write`).

## Technical Context

- **Language/Version**: Swift 6 language mode, `swift-tools-version` of `Packages/ExperiencesRound03/Package.swift`.
- **Primary dependencies**: VisualCoreMath (`CellGrid`, `GridSymmetry`, `IndexPermutations`, `RingTurns`, `GridPoint`)
  and VisualCoreSimulation (curriculum helpers, `CanonicalJSON`, `PuzzleWalk`, `PuzzleReplay`, `SeededRandom`,
  `SeedDerivation`, `LevelVarietyPlanner`, `StoredJSONValue`). Both are already linked by `AuroraGeodeCore`
  (`Package.swift:136 … 139`). No new dependency.
- **Storage**: one bundled JSON resource, schema 1, read only. 72,253 bytes (`resource-write`; Phase Garden's
  is 66,233).
- **Model comparisons are asserted**: `probe-full` its accepted counts, the recompile cases their solver runs, the
  curriculum suite attempts and rejection counts, the pin-set suite the digest (checklist F10).
- **Testing**: Swift Testing on the host; one package run on iOS 27.2 through `<export>` (§Simulator route).
- **Target platforms**: iOS 26+; the target is pure logic and also builds on the macOS host.
- **Performance goals**: no wall-clock assertion. Host cases at most 10 s serial and 30 s under the parallel runner;
  the app only loads the resource (`load()` at most 1.0 s in a debug build, O6; `load-measure` printed 0.335 s).
- **Constraints**: deterministic; no clock, system random source or file input in the compiler; one writer per file;
  R03-G23-01/02 files unedited.
- **Memory budget (arithmetic, not asserted)**: at most 81 · 8 = 648 candidates and 209,628 pairs per counter call
  (measured at most 192 candidates); certificate at most 65,536 entries (model 21,374); the solver's breadth-first
  states at most 18,940 per level (model); below 16 MB live in every case but `certify`, which keeps every state's move
  list (at most 26,812 states and 728,821 moves, ag-091): about 21 MB of payload, about 40 MB with array growth, so
  below 200 MB with the five band-5 oracle cases in parallel.
- **XcodeGen**: unchanged. No app target links `AuroraGeodeCore` before the experience gate.
- **Scale**: 100 levels; three source files (1,892 lines with documentation: compiler 1,103, curriculum 683, authored
  106), six test files (3,200: compiler 1,274, curriculum 1,205, oracle 274, probe 270, recompile 157, pin set 20).

## Constitution Check (2.21.0, `.specify/memory/constitution.md:1364`)

| Principle | Check | Pre | Post |
|---|---|---|---|
| I Proven renderer only | No rendering; later scene gates draw these levels on ANGLE. | PASS | PASS |
| II App-neutral public API | No VisualCore change; every game declaration documented (`documented-decls`). | PASS | PASS |
| II-a Preserve the reference | This gate changes no shared or ProjectM source; `vc-unchanged` shows it (amendment A2). | PASS | PASS |
| III GPU lifecycle | Not applicable: pure CPU logic, no context. | PASS | PASS |
| IV Host-testable, test-first | Tests per file by another agent than the source's; counterexamples as tests. | PASS | PASS |
| V Implementation before devices | One simulator pass; device automation prepared, disabled (§Devices). | PASS | PASS |
| VI Evidence over assertion | Certificate, plain count, plain depth and `certify` on all 100; RECORD pin. | PASS | PASS |
| VII Native, accessible UI | No UI; notes are plain sentences for the later interface gate. | PASS | PASS |
| VIII Public Apple APIs, privacy | `Bundle.module`, `JSONEncoder`, `JSONDecoder`; nothing collected. | PASS | PASS |
| IX Bounded untrusted input | Every stored level re-validated at load; 17 refusal steps after the document check, 35 tampers. | PASS | PASS |
| X Licensing and provenance | Levels generated by code from a fixed seed; recipes are search indices. | PASS | PASS |
| XI One app, stable identity | Extends `AuroraGeodeCore`; no target, bundle id or scheme. | PASS | PASS |
| XII One purchase, no advertising | Unaffected; premium through the shared purchase controller. | PASS | PASS |
| XIII Code-driven visuals | Level data and a variety record only; visuals stay code. | PASS | PASS |

Post-design re-check: no new dependency, renderer, target, app code or shared declaration. §Complexity Tracking is
empty.

## Architecture

```text
Manifest.standard ──► AuroraGeodeCompiler.compile ──► AuroraGeodeCurriculum ──► encoded() ──► resource
 (seed, 5 shapes,            │                          (100 entries, digest)
  10 recipes)                │ per band: CurriculumBandAssembly.assemble, then joinBands over the five bands
                             ├─ checkAuthored x2 ─► candidate(derive(derive(S, 1000 + i), k))
                             └─ CurriculumBandFiller x18 ─► candidate(derive(derive(S, 20b + slot), k))

candidate: draft ─► target = aurora(hidden) ─► repaired (placements + CurriculumRepair + CurriculumDraw.competitor)
           ─► started (PuzzleWalk, PuzzleReplay) ─► build "ag-key" ─► lowerBound ─► accept (AuroraGeodeSolver.solve,
           CurriculumAcceptance, AuroraGeodeReplay.verify) ─► ideas ─► seen (key, fingerprint) ─► goal cap

load(): Bundle.module ─► CurriculumText.resourceData ─► decode (contracts/catalog-resource.md) ─► curriculum
        any failure ─► typed AuroraGeodeCurriculumError, never a partial value
```

**Call and data flow.** Every value is an immutable struct. The only state is each attempt's `SeededRandom` (made from
its derived seed, dropped after the attempt), the band's seen set (grown by the shared assembly) and the band's goal
counts (a `[String: Int]` captured by the band's closures; §Decisions ADR-5).

**Package dependency graph.**

```text
VisualCoreMath ◄── VisualCoreSimulation ◄── AuroraGeodeCore (+ AuroraGeodeCurriculum.json) ◄── AuroraGeodeCoreTests
```

**Context lifecycle and CPU/renderer isolation.** No GL context, view, timer or thread. The target imports no UIKit.

**Swift/GLSL boundary.** None here: no uniform, buffer or shader. Scene gates read `AuroraGeodeCurriculumEntry` from
`AuroraGeodeCurriculum.load()`. Fail-closed paths: `load` and `decode` throw `.resource`, `.schema` or `.digest`;
`compile` throws `.manifest`, `.shape`, `.recipe` or `.exhausted` with band, level and counts.

## Decisions (ADR style; evidence in research.md)

| ADR | Decision | Rejected | Research |
|---|---|---|---|
| 1 | Exact placement counter as repair probe; the solver runs once per survivor | Solver as probe (about an hour) | D1 |
| 2 | Eight `exits` calls per point, fans composed from rays | Three calls per aim (three times the calls) | D2 |
| 3 | Carrier level for interior points: one source at the centre | A source at (1, 1), outside some cut crystals | D3 |
| 4 | Recipes store k; the compiler checks one candidate per recipe | Searching 0 … k at compile time | D4 |
| 5 | Goal counts live in the band closure and are a `compileSlot` parameter | Goal strings inside the seen set | D5 |
| 6 | Unique means f! solutions, all relabelings of the hidden placement | `isUnique` (count 1) | spec Q1 |
| 7 | `certify` runs with uniqueness `.none` and asserts depth | `.goal`, which refuses 6 valid levels | D6 |
| 8 | Recompile in 8 ranges, proofs in 9 ranges (8 at plan), both from measured seconds | One case per band | D7 |
| 9 | No VisualCore lift | Lifting compass ring, band reversal, fan masks (one caller) | spec Q4 |
| 10 | iOS 27.2 only in this gate | iOS 26.5 here (moves to X-R03-G23) | A1 |

## Numeric stability

All level logic is integer arithmetic; fans and targets are 24-bit masks in `Int`; the largest intermediate is a pair
index below 209,628. No floating-point value enters a level, key, order or digest. Variety values are `Double`,
produced by `LevelVarietyPlanner` and stored in the JSON; they are outside the digest but inside the bytes compared by
the recompile, so host and simulator both compare digest and bytes, as Phase Garden's suites do without a platform
guard.

## Project Structure

Specification folder: `plan.md`, `research.md`, `data-model.md`, `quickstart.md`, `contracts/compiler.md`,
`contracts/placement-counter.md`, `contracts/catalog-resource.md` (tasks.md comes from the tasks step).

Files and owners (all installed by `7498771c0`; "existing" marks files that were there before; one writer per file):

| Owner | File | Content |
|---|---|---|
| A | `Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeCompiler.swift` | draft, counter, repair, walk, accept, ideas, key, goal, compile |
| A | `Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeCurriculum.swift` | types, manifest checks, digest, encode, decode, load |
| A | `Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeCurriculum+Authored.swift` | the ten recipes with notes |
| B | `Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeCompilerTests.swift` | counter, repair, key, ideas, counterexamples |
| B | `Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeProbeTests.swift` | band probe, compile time, `writeCurriculum` |
| C | `Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeRecompileTests.swift` | `RecompileRange` table, byte equality |
| C | `Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeCurriculumTests.swift` | catalog facts, refusals, tampers, pin |
| C | `Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeCurriculumPinSetTests.swift` | the pin is a digest and equals the model's |
| C | `Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeOracleTests.swift` | `ProofRange` table, certificate and plain oracles |
| Lead | `Packages/ExperiencesRound03/Package.swift` (existing) | `resources: [.copy("Resources/AuroraGeodeCurriculum.json")]` |
| Lead | `Packages/ExperiencesRound03/AuroraGeode/Core/Resources/AuroraGeodeCurriculum.json` | `{}` first, then written |
| Lead | `README.md`, `docs/automatedtesting.md` (existing) | row, date, entry |
| Lead | `.github/workflows/ci.yml` (existing) | only if the group moves (§CI) |

Agent A writes the sources, agent B the compiler and probe tests, agent C the catalog, oracle and recompile tests. B
and C write against the two Swift blocks of the contracts, never from A's files. The lead commits nothing until all
nine files compile together.

Declarations: `AuroraGeodeCore` has 140 public declarations at the base (`check_public_api.py`); the scratch contract
and the analyze step's type-checked copy have 208, so +68. The `documented-decls` record confirms 208, 0 undocumented.

## Order of work

1. **Base.** Re-read HEAD and the ledger. Rows 1 and 2.
2. **Bootstrap (lead).** Resource folder with `{}` plus one LF and the `resources:` line in `Package.swift`, so the
   target builds before the catalog exists. No commit yet.
3. **Parallel writing.** Agents A, B and C, no heavy builds by agents. The lead reads each file.
4. **Build and measure (lead).** Rows 3 … 5: `build`, `counter-solver`, `probe-full`.
5. **Write the resource.** Rows 6 and 7: the write prints its digest and whether the model's is equal; `load-measure`
   is read against 1.0 s. On `differ`, stop and trace; row 14 (`pin-set`) fails on any difference.
6. **Fix the tables.** Rows 8 and 9 with `--no-parallel`; any case above 10 s serial is split and the row rerun.
7. **RECORD.** Rows 10 … 12: two agreeing exit-0 runs with the pin reading "RECORD" and the pin-set suite skipped.
8. **Pin.** The lead writes the digest; rows 13 … 15.
9. **Static checks, then the commit.** Rows 18, 19 and 21 … 26, so that a finding needs no second commit; then commit
   "curriculum" (sources, tests, resource, manifest line), not pushed yet.
10. **On the committed tree.** Rows 16 and 17 (byte equality of a second write) and row 20 (the commit against its
    parent).
11. **Simulator.** Row 27 from an export of the committed HEAD (§Simulator route).
12. **CI mirror.** Row 28; if it moves the group, rows F1 … F2 and the `ci.yml` commit. The first push follows.
13. **Documents, script tests alone, CI read.** Rows 29 … 34.
14. **Converge** (the skill) until nothing is appended; reconcile; then row 35 (catalog) last; seal and record.

**As executed (2026-12-26).** Steps 1 … 8 ran in order, with row 9 repeated as `proof-measure-r2` after one split. Rows
18, 19, 21, 22 and 26 ran beside the first `proof-measure`, before the split and the pin; both of those edits touch test
files only. The curriculum commit `7498771c0` was made before rows 23 and 24, and it was pushed with later commits of
other gates before row 28 ran (tasks.md A35).

## Proof and recompile ranges (research D7)

Seconds are serial, debug: "Plan" from the scratch run, "Installed" from `recompile-measure` and `proof-measure-r2`.

`RecompileRange` (band is 0-based; authored slots 0 and 1 are compiled by the case marked "authored"):

| Case | Band | Slots | Plan | Installed |
|---|---|---|---|---|
| 1 | 0 | authored, 2 … 19 | 0.4 | 0.6 |
| 2 | 1 | authored, 2 … 19 | 0.8 | 1.2 |
| 3 | 2 | authored, 2 … 19 | 3.3 | 4.0 |
| 4 | 3 | authored, 2 … 19 | 5.4 | 6.8 |
| 5 | 4 | authored, 2 … 6 | 6.6 | 6.8 |
| 6 | 4 | 7 … 11 | 7.0 | 7.4 |
| 7 | 4 | 12 … 16 | 7.4 | 8.0 |
| 8 | 4 | 17 … 19 | 5.1 | 5.3 |

`ProofRange` (catalog order in the band, not slot; first figure `solve`, `verify` and `verifyCertificate`; second
figure `certify`, plain breadth-first depth and plain count); nine cases since the split of places 11 … 19:

| Case | Band | Places | Proof, plan | Oracle, plan | Proof, installed | Oracle, installed |
|---|---|---|---|---|---|---|
| 1 | 0 | 0 … 19 | 0.3 | 0.1 | 0.8 | 0.02 |
| 2 | 1 | 0 … 19 | 0.6 | 0.1 | 1.1 | 0.1 |
| 3 | 2 | 0 … 19 | 5.2 | 2.5 | 8.7 | 3.3 |
| 4 | 3 | 0 … 19 | 7.2 | 4.5 | 8.3 | 7.6 |
| 5 | 4 | 0 … 4 | 7.0 | 5.1 | 8.1 | 6.3 |
| 6 | 4 | 5 … 9 | 6.7 | 3.2 | 6.7 | 3.4 |
| 7 | 4 | 10 | 7.1 | 3.6 | 7.4 | 3.6 |
| 8 | 4 | 11 … 14 | 7.0 (11 … 19) | 8.6 (11 … 19) | 2.1 | 2.6 |
| 9 | 4 | 15 … 19 | with case 8 | with case 8 | 4.9 | 5.6 |

Proof and oracle are two parameterised tests over the same table, never one test doing both. The plan expected
about 26 s for the longest case under the parallel runner (factor 3, R03-G20-03). Measured on the installed code: at
most 31.9 s in `host-core`, 30.4 s in `host-core-r2` and 29.6 s in `host-core-r3`. ag-091 alone (work 38,168) takes 7.1
s, so case 7 cannot be split further.

## CI

`AuroraGeode` runs in group a of `round03-host-tests` (`.github/workflows/ci.yml:296`). Local mirrors of group a:
379.7 s (R03-G23-02), 344.1 s (R03-G24-02), 335.4 s (R03-G25-02). The new cases cost about 105 s serial (36 recompile,
41 proof, 28 oracle; installed about 122: 41, 48 and 33) and run in parallel with other suites, so the mirror is
estimated at 365 … 485 s; the move is a real possibility and is prepared:

- up to 432 s: nothing changes; above 432 s and below 459 s: a sentence in the evidence note;
- at 459 s or more, or stopped at 540 s: `AuroraGeode` leaves group a for a **new group alone at the next free
  letter** (amendment A3), with a dated comment naming the measurement, and `ci-mirror-<letter>` and `ci-mirror-a-r2`
  run before the push. Since the analyze step Time-Lock Labyrinth joined group e (`5063511ad`) and Phase
  Garden and Moire Observatory took g (`1769e6c06`), so h is next at the reconcile; the letter is read when `ci.yml` is
  edited.
- Snowflake Foundry and Geode Locksmith also have curricula ahead in group a. Whichever gate measures 459 s first
  moves **its own** game; one writer of `ci.yml` at a time; the filter in row 28 is re-read from the file at run time.

## Simulator route

`<export>` stands for the relative path from the repository root to a `git archive HEAD` export kept outside
`~/Documents`, as `specs/r03-g16-06-touch-and-spatial-interaction/plan.md` §Simulator route defines it. The exact path
appears only in the attestation's argv.

1. Commit sources, tests and resource first; the export is of HEAD.
2. Remove the old export and extract `git archive HEAD` (whole tree) into it.
3. APFS-clone (`cp -c -R`) `External/projectm-ios/Build/ANGLEFrameworks` into the same relative place in the export.
4. Run row 27 from the repository root. No stills switch is set: this feature draws nothing.
5. The tick records HEAD and the tree hashes of `Packages/ExperiencesRound03` and `Packages/VisualCore`.

Matrix: `sim-27.2` in this gate; `sim-26.5` at X-R03-G23 (amendment A1). Fallback when the export build stalls: the
APFS clone route of the same plan. The run has a 540 s limit; the R03-G23-02 run took 35.8 s and the new cases add
about 105 s serial, so no split is planned; if it is stopped, the suites are divided by `--only-testing`.

## Devices (prepared, disabled)

No device run before ImplementationLock-100 (`python3 scripts/migration_ledger.py guard-device`). The curriculum suites
are part of `AuroraGeodeCoreTests` and need no extra switch later; load time and memory on D1 … D3 belong to the device
campaign. D3 is not updated from iPadOS 26.5.

## Deterministic fixtures

No fixture file is added. The stored resource is the fixture; model predictions are literals in tests with a
`// MODEL:` comment naming the script; counterexamples use derived seeds (band, position, attempt), not copied levels;
committed levels come from `AuroraGeodeFixtures` (existing, unedited).

## Run-checks

Each row is `python3 scripts/migration_ledger.py run-check --gate R03-G23-03 --name <name> [--timeout S] -- <argv>`
from the repository root. Relative paths only. Runs above 540 s do not exist; script tests use `--timeout 900`.

| # | Name | Argv | Proves |
|---|---|---|---|
| 1 | `baseline-head` | `git diff --exit-code --stat 13335b7f8 HEAD -- Packages/ExperiencesRound03/AuroraGeode Packages/VisualCore/Sources/VisualCoreMath Packages/VisualCore/Sources/VisualCoreSimulation` | clean start |
| 2 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/AuroraGeode --baseline .build/r03g2303-ag-api-before.txt --update` | 140 declarations |
| 3 | `build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | contracts compile |
| 4 | `counter-solver` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCompilerTests/counterEqualsTheSolver` | counter = solver on fixtures and drafts |
| 5 | `probe-full` | `env VC_PROBE_FULL=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeProbeTests` | ten range cases, counts asserted; accepted 92, 57, 99, 38, 14 of 1,000; it also runs `compileTimeOfTheCatalog` |
| 6 | `resource-write` | `env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeProbeTests/writeCurriculum` | the resource and its digest |
| 7 | `load-measure` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter AuroraGeodeCurriculumTests/loadTimeIsPrinted` | `load()` of 100 entries at most 1.0 s (host, debug, serial; read from `PROBE load`) |
| 8 | `recompile-measure` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter AuroraGeodeRecompileTests` | byte equality; each case <= 10 s serial |
| 9 | `proof-measure` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter AuroraGeodeOracleTests` | proofs; each case <= 10 s serial; run again as `proof-measure-r2` after the split |
| 10 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeProbeTests` | 100 attempts per band with asserted counts; both tool tests inert |
| 11 | `host-core` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCoreTests --skip AuroraGeodeCurriculumPinSetTests` | first digest under RECORD |
| 12 | `host-core-r2` | as `host-core` | second, equal digest |
| 13 | `pin` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCurriculumTests` | the pin holds |
| 14 | `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCurriculumPinSetTests` | no RECORD left; the pin equals the model's `264830f1…` |
| 15 | `host-core-r3` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCoreTests` | whole target, 110 old tests included |
| 16 | `resource-write-r2` | as `resource-write` | a second full compile |
| 17 | `resource-equal` | `git diff --exit-code --stat HEAD -- Packages/ExperiencesRound03/AuroraGeode/Core/Resources/AuroraGeodeCurriculum.json` | both writes byte-equal |
| 18 | `g2301-unchanged` | see block G1 | R03-G23-01 files untouched |
| 19 | `g2302-unchanged` | see block G2 | R03-G23-02 files untouched |
| 20 | `vc-unchanged` | `git diff --exit-code --stat <curriculum commit>^ <curriculum commit> -- Packages/VisualCore/Sources Packages/VisualCore/Tests Packages/VisualCore/Package.swift Packages/VisualCoreRendering docs/api` | no shared change by this gate (see note) |
| 21 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/AuroraGeode --baseline .build/r03g2303-ag-api.txt --update` | 208, undocumented 0 |
| 22 | `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/AuroraGeode` | used shared API documented |
| 23 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression in the new files |
| 24 | `compile-time` | `env VC_PROBE_FULL=1 timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter AuroraGeodeProbeTests/compileTimeOfTheCatalog` | release seconds per band, printed |
| 25 | `round03-curricula` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter CurriculumTests` | the other curricula still pass |
| 26 | `api-baseline` | `python3 scripts/check_public_api.py` | shared baseline unchanged by this gate |
| 27 | `core-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeCoreTests --result-name r03g2303-core-27` | the digest on iOS 27.2 |
| 28 | `ci-mirror-a` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'BesselFountain\|GradientLocksmith\|ColorAlchemySpires\|HarmonicArchipelago\|PhotonOrchard\|AuroraGeode\|SnowflakeFoundry\|GeodeLocksmith'` (re-read from `ci.yml:296`) | 432 s and 459 s rule |
| 29 | `docs` | `python3 scripts/validate_docs.py` | documents |
| 30 | `autocreator` | `python3 scripts/validate_autocreator.py` | steering documents |
| 31 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (`--timeout 900`, alone) | tools |
| 32 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (`--timeout 900`, alone) | tools |
| 33 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (`--timeout 900`, alone) | tools |
| 34 | `ci-read` | `gh run view <run id> --json conclusion,headSha,status,workflowName` | the pushed run (deferrable, owner 2026-12-26) |
| 35 | `catalog` | `python3 scripts/build_catalog.py --check` (last, after `planning_index.py build`) | catalog |
| F1 | `ci-mirror-<letter>` | as row 28 with `--filter 'AuroraGeode'` (only if the group moves) | the new group |
| F2 | `ci-mirror-a-r2` | as row 28 without `AuroraGeode` (only if the group moves) | group a after the move |
| F3 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` (only if VisualCore changes) | reference chunk 1 |
| F4 | `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` (only if VisualCore changes) | reference chunk 2 |

Thirty-nine rows: 35 planned and 4 conditional (F1 … F4); one rerun so far, `proof-measure-r2`. `load-measure` exits 0
whenever the resource loads, so its tick quotes the printed seconds against 1.0 s; above it the fallback of O6 runs and
the row is repeated as `load-measure-r2`. In argvs the `\|` of the table is a plain `|`.

```text
G1  git diff --exit-code --stat 13335b7f8 --
      Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeLevel.swift
      Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeCrystal.swift
      Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodePlay.swift
      Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodePuzzle.swift
      Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeCounterexampleTests.swift
      Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeCrystalTests.swift
      Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeLevelTests.swift
      Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodePlayTests.swift
      Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodePuzzleTests.swift
      Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeTestFixtures.swift
G2  git diff --exit-code --stat 13335b7f8 --
      Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeSolver.swift
      Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeReplay.swift
      Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeSolverTests.swift
      Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeSolverWorstTests.swift
      Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeSolverProbeTests.swift
      Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeReplayTests.swift
```

**Note on row 20.** It compares this gate's curriculum commit (`7498771c0`) with its parent (`df6f1a0c1`). A comparison
of the base with the working tree fails since R03-G16-06, R03-G21-04 and R04-F04 changed `VisualCoreScenes`, its tests
and `docs/api`, and a later base would prove nothing. A later commit of this gate under `Packages/` repeats the row as
`vc-unchanged-r2`.

**Note on row 1 and unstaged work.** Row 1 compares commits, so it also passes while drafts are in the tree.

## Probe lines

```text
PROBE geode band=<b> range=<first>…<last> accepted=<n> <reason>=<n> …  (probe, probe-full; reasons sorted)
PROBE geode slot band=<b> slot=<s> attempt=<k> seconds=<s>             (resource-write)
PROBE geode compile band=<b> attempts=<n> solves=<n> work=<n> exits=<n> agree=<n> seconds=<s>
PROBE curriculum-digest <hex>    PROBE curriculum-model-digest equal|differ    PROBE curriculum-bytes <n>
PROBE recompile <case> seconds=<s>    PROBE proof <case> seconds=<s>    PROBE oracle <case> seconds=<s>
PROBE load seconds=<s> entries=<n>                                      (load-measure; never asserted)
```

## Pre-mortem: *Crystal solids visual complexity*

It is a month later, the catalog is sealed, and the scene gates report that Aurora Geode's crystals are hard to read.
What went wrong, and what this gate does about it:

| Cause | Sign | Action here |
|---|---|---|
| Deep levels have eight facets, three lights and up to nine beams; the refraction look hides which band is missing | Band 5 stills unreadable at phone size | Data caps: at most 3 sources, 2 free, sides at most 8 (`wide` on 6 levels only); the scene gate gets these maxima from data-model.md |
| Corner exits light two facets and look like an error | Players report "wrong" facets | `spill` is taught in ag-002, the second level; its note says so |
| Overlapping bands cannot be seen as two lights | Overlap reads as one beam | `overlap` starts in band 4, taught by ag-062; an entry's target gives both sources for a hint |
| Many levels look alike | Band 1 shows the same crystal repeatedly | Keys distinct under 8 symmetries and relabelings; at most 2 levels per goal per band; five palettes |
| The aurora has several valid answers, so the picture "solves" unexpectedly | A placement other than the stored one is accepted | One placement, proven on all 100 by the counter, the certificate and the plain count |
| Caustic parameters exceed the scene budget | Frame drops in band 5 | Variety ranges are renderer hints within narrow factors; the scene gate may clamp them without touching the digest |

The leading risk is the first row. It cannot be tested without a renderer, so its mitigation is the cap on data and a
line in the R03-G23-04 hand-over: check ag-081 … ag-100 first.

## Process risks

| Risk | Mitigation |
|---|---|
| The installed code differs from the prototype and the digest changes | The model digest is printed next to the actual one and `pin-set` fails on a difference; it is traced by slot attempts (research D7 table) before any pin |
| A `Comment` built by string concatenation fails to compile (R03-G21-03) | Interpolated literals only in `#expect` comments |
| The type checker is slow on CI (nested literals) | Tables as typed arrays of structs; row 23 |
| A case passes 30 s on a loaded machine | Rows 8 and 9 measure alone; no `swift test` by agents meanwhile |
| Edits during a run change what is compiled | No source edit while a row runs |

## Amendments to the spec (accepted; written into the spec at checklist, 2026-12-26)

- **A1 iOS 26.5.** US2, SC-R03G2303-004 ("3 of 3"), the simulator sentence of the overrides and §Exit gates
  (`core-26`): iOS 26.5 moves to X-R03-G23 (CLAUDE.md rule 7: iOS 26 only at X gates; precedents R03-G16-06 and
  R03-G20-04).
  SC-004 becomes "on the host and iOS 27.2 (2 of 2); iOS 26.5 at X-R03-G23".
- **A2 Reference chunks.** §Reference regression and §Exit gates: `reference-1` and `reference-2` run only if a
  VisualCore file changes; `vc-unchanged` is the proof that none did.
- **A3 Group move.** At 459 s the game moves straight to a new group at the next free letter, not to group e, which
  R03-G20-04 plans to fill.
- **A4 Compile figures.** "137 of 137" solver runs, 309,127 work and 5,452,848 `exits` calls count the model's search
  over 0 … k for each recipe. The Swift compiler checks one candidate per recipe: **110 solver runs** (25, 21, 24, 20,
  20 by band), 259,125 work, 7,624 counter calls and 1,504,096 `exits` calls, measured in Swift and, but for the
  `exits` count, confirmed by the model (`direct.py` beside the specify model). FR-007, SC-007 and §Nonfunctional
  guardrails.
- **A5 Carrier.** FR-R03G2303-004: interior points are listed on a carrier level whose one source stands at
  (width / 2, height / 2); the draw order is unchanged. A carrier the level loader refuses gives `shape`.
- **A6 Rays.** FR-R03G2303-005: a fan is composed from the point's eight rays (8 `exits` calls per point).
- **A7 `certify`.** FR-R03G2303-007 says `certify` at depth = moves gives "the f! solved states". It does not: the
  swapped setting is usually farther than the witness. Of the 28 levels with two free sources only 6 (ag-074, ag-076,
  ag-091, ag-096, ag-097, ag-100) have both within the move count. The test uses uniqueness `.none` and asserts
  `valid`, `shortest` = moves, and solved states 1, or 2 on exactly those six. The f! count stays proven by the
  certificate and the plain count.
- **A8 Counterexample 2b.** Its competitor and counts do not match the counter. Recomputed for the stated draft: 107
  placements; the first other placement is `2.1/4,4.2/4`, which uses neither hidden value; locking s0 leaves 6 others
  and s2 26, so s0 is locked, as the spec says; 7 placements remain (the hidden one and 6), and the draft is refused
  `ambiguous`. The spec's "`1.2/0,3.2/0,2.4/5` uses s2's hidden value" and "12 other placements left before" go.

## Open points for the lead (each with a recommendation; all ruled, see below)

- **O1** Accept A1 … A8. Recommend yes; A7 corrects a claim that would fail, A4 and A8 figures that tests assert.
- **O2** `compileSlot(_:band:slot:seen:goals:)` carries the goal counts as a parameter. Recommend yes (ADR-5): the
  shared seen set stays a set of keys and fingerprints.
- **O3** Order of the three group-a curricula. Recommend this gate or Geode Locksmith first, Snowflake Foundry when its
  plan is ready; each re-reads `ci.yml` and measures its own mirror.
- **O4** The authored notes. Recommend the spec's ten sentences (each at most 80 characters; the checklist step
  reworded ag-041, ag-061 and ag-081, which were not exact for their levels).
- **O5** Compile seconds in release: after compile-time (row 24 prints them). Nothing depends on them.
- **O6** Load budget. The sibling plans (R03-G24-03, R03-G25-03) measure `load()` in a host debug build against 1.0 s.
  Recommend the same here: read from the printed `PROBE load`, not asserted on CI. If it is above 1.0 s, S16's
  geometry keys move to a host test (amendment A5 of tasks.md). Settled: 0.335 s, no fallback.

**Ruled by the lead (2026-12-26):** A1 … A8 and O1 … O5 accepted as recommended; the checklist step writes A1 … A8
into the spec. The decoder's load time is measured at implement (`load()` over all 100 entries, host debug build)
against a budget of 1.0 s and is not asserted on CI, as for the other curricula of this group, because `load()` runs
while a player waits. Run-check: `load-measure`. The fallback moves the key recomputation (S16) to a host test; this
decoder has no per-entry solve, and the contrast (S15) stays because it costs almost nothing.

## Complexity Tracking

Empty: no constitution violation to justify.
