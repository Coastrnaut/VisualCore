# Implementation Plan: R03-G21-03 — Phase Garden: procedural level compiler and authored curriculum

**Branch**: `r03-g21-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`) |
**Date**: 2026-12-26 | **Spec**: [spec.md](spec.md)

**Input**: the feature specification (specify dcf2a8ac7, clarify 72f34d60e) and the committed sources at 72f34d60e.
`Packages/ExperiencesRound03`, `Packages/VisualCore`, `docs/api` and `.github/workflows/ci.yml` have no uncommitted
change at plan time. Every Swift figure below was measured in a scratch copy (research D1 … D7); every model figure
comes from the lead's model output (prediction digest `517c0d2a…`, catalog digest `4bc24892…`).

## Summary

This feature lifts one game-free helper into VisualCoreMath, then adds three game files and one generated resource
to `PhaseGardenCore` (spec clarify, session "clarify"):

- **Lift L1 (own install-and-commit window, before any compiler file).** `IndexPermutations` (`all(count:)`,
  `next(after:)`) in `IndexPermutations.swift` with `IndexPermutationsTests`; exactly +3 baseline declarations
  (6,522 → 6,525; the file 6,523 → 6,526 lines); Wavefront Weaver's and Neon Mosaic Route's private copies adopt it
  (test files only); one VisualCore README paragraph; the seven-step reference regression in two chunks. Compiled and
  tested in the scratch copy: 3 tests pass, 874 brute-force orders, both adopters' suites pass (research D1).
- **`PhaseGardenCompiler`.** The draft in the normative draw order; the level-free fast judgement `GardenSketch` /
  `run` (equal to `physicalJudge` on all 54,074 loops of the 100 model levels, research D2); the exact earliest-sync
  counter; the hidden draw among the ties and the tight stamina; the lock repair through the shared
  `CurriculumRepair`; the walk on the walk level (research D3) through `PuzzleWalk`; the Hamming pre-check;
  acceptance through `CurriculumAcceptance` after the R03-G21-02 solve; ideas; the geometry key over the flower
  relabelings with L1; `compile`, `compileBand`, `compileSlot`.
- **`PhaseGardenCurriculum` (+ `+Authored`).** Manifest (id "phase-garden", seed 0x0000_d30d_11b5_683c, 5 band
  shapes, 10 authored recipes with their search indices), entries, digest, decoder with the 13 stored-catalog
  refusals of the spec, the resource `PhaseGardenCurriculum.json` (schema 1).

**Planning findings.** (1) The level refuses a synced start, so the counter judges loops on a level-free sketch
(research D2). (2) The walk runs on a walk level whose horizon is T_min + hold − 1, which leaves moves and applied
unchanged (research D3). (3) Probe seeds use the 1-based band, `derive(0x2103 ^ (band + 1), k)` (research D8). (4)
The proofs and oracles are cheap in Swift (band 5 in all 3.4 s serial), but the compile is not: about 60 s serial
for the catalog (analyze A8; the plan's 85 s counted the model's authored search), so the byte-for-byte recompile
runs in 14 slot ranges of at most 10 s each (research D7).

## Technical Context

- **Language/Version:** Swift 6, strict concurrency; pure `Sendable` values; typed throws (plain `catch` only).
- **Primary dependencies (committed, R03-G21-01/02):** `PhaseGardenLevel.init(version:id:periods:phases:...)`
  (`PhaseGardenLevel.swift:210`), `startSolved` (:68), `maxBudget` 40 (:168), `fingerprint` (:294), `decode`
  (:304), `freeSlots` (:330), `startGusts` (:337); `GustLoop` (:94, `line` :114), `GustEdit` (:124);
  `PhaseGardenRun` `physicalJudge` (`PhaseGardenRun.swift:163`), `moves` (:172), `applied` (:188), `domainSizes`
  (:207), `gusts(_:values:)` (:216); `BloomJudgement` (:83); `PhaseGardenSolver.solve` (`PhaseGardenSolver.swift:160`),
  `defaultBudget` 500,000 (:145), `certificateLimit` 65,536 (:149), `BloomContrast` (:56), `BloomWitness` (:75);
  `PhaseGardenReplay.verify` (`PhaseGardenReplay.swift:81`), `verifyCertificate` (:112); `PhaseGardenPuzzle`
  (`PhaseGardenPuzzle.swift:16`). VisualCoreSimulation: `SeededRandom`, `SeedDerivation`, `PuzzleWalk`,
  `PuzzleReplay`, `CurriculumRepair`, `CurriculumDraw`, `CurriculumAcceptance`, `CurriculumBandAssembly`,
  `CurriculumBandFiller`, `CurriculumIdeas`, `CurriculumManifestCheck`, `CurriculumText`, `CurriculumDocument`,
  `StoredJSONValue`, `CanonicalJSON`, `LevelVarietyPlanner`, `PuzzleValidator`, `FairnessBudget`.
- **Storage:** one bundled JSON resource (estimate under 100 KB, as R03-G20-03's 75,751 bytes for larger levels;
  measured at `resource-write`).
- **Testing:** Swift Testing in `PhaseGardenCoreTests` (host, `sim-27.2`, `sim-26.5`) and `VisualCoreMathTests`
  (lift); the adopters' `WavefrontWeaverCoreTests` and `NeonMosaicRouteCoreTests`. Every case at most 10 s serial by
  measurement or arithmetic, so under 30 s under the parallel runner; never a wall-clock assert.
- **Target platform:** iOS 26.5+ through the one app; this gate adds no app, UI, scene or GLSL code.
- **Performance goals:** research D6 (proofs, measured), D7 (compile, estimated from a measured rate).
- **Constraints:** no new dependency, no ads/analytics/identifiers, no clock or system random, no wall-clock assert.
- **Scale:** 100 levels; 5 × 20; at most 3 flowers, loop ≤ 8, at most 4,096 loops per level (model).
- **Memory budget (arithmetic):** counter ties ≤ 4,096 loops × 8 Ints (256 KB); a certificate ≤ 65,536 entries of
  ≤ 8 Ints (about 8 MB worst case, the solver's own cap); `plainReach` ≤ 4,096 keys; key images ≤ 6 per level; the
  catalog 100 entries. Every test case stays below 16 MB of live data.

## Constitution Check (2.21.0, `.specify/memory/constitution.md:1364`)

| Principle | Check | Pre | Post |
|---|---|---|---|
| I Proven renderer only | No rendering, no GL; later scene gates draw these levels on ANGLE. | PASS | PASS |
| II App-neutral public API | L1 game-free, `///` docs, +3 baseline lines; game API stays in the game. | PASS | PASS |
| II-a Preserve the reference | No ProjectM type; `reference-1`, `reference-2` after the lift (rule 13). | PASS | PASS |
| III GPU lifecycle | Not applicable: pure CPU logic, no context. | PASS | PASS |
| IV Host-testable, test-first | Tests per file; lift against brute force; 3 counterexamples as tests. | PASS | PASS |
| V Implementation before devices | Simulators only; device automation prepared, disabled (§Devices). | PASS | PASS |
| VI Evidence over assertion | Certificate, plain count, plain depth, `certify` on all 100; RECORD pins. | PASS | PASS |
| VII Native, accessible UI | No UI in this feature. | PASS | PASS |
| VIII Public Apple APIs, privacy | `Bundle.module`, `JSONEncoder`, `JSONDecoder`; nothing collected. | PASS | PASS |
| IX Bounded untrusted input | Resource decoded with every level re-validated; 13 refusals, 30 tampers. | PASS | PASS |
| X Licensing and provenance | Levels generated by code from a fixed seed; authored recipes are seeds. | PASS | PASS |
| XI One app, stable identity | Extends `PhaseGardenCore`; no target, bundle id or scheme. | PASS | PASS |
| XII One purchase, no advertising | Unaffected; premium through the shared purchase controller. | PASS | PASS |
| XIII Code-driven visuals | Level data and a variety record only; visuals stay code. | PASS | PASS |

Post-design re-check: the design adds no dependency, renderer, target or app code; the lift is game-free and the
adopters change test files only. No violation, so §Complexity Tracking is empty.

## Architecture

```text
PhaseGardenCurriculumManifest.standard ──► PhaseGardenCompiler.compile ──► PhaseGardenCurriculum ──► encoded()
  (shapes, seed, 10 recipes)                       │                        (100 entries, digest)       │
                                                   │ per band (CurriculumBandAssembly.assemble, joinBands)
                                                   ├─ checkAuthored ×2 ─► candidate(derive(derive(S,1000+i),k))
                                                   └─ CurriculumBandFiller.fillOne ×18 ─► candidate(derive(levelSeed,k))
candidate:  draft ─► settle (earliest counter on GardenSketch, hidden draw, tight stamina, tie filter)
            ─► repaired (CurriculumRepair + CurriculumDraw.competitor) ─► started (walk level + PuzzleWalk)
            ─► build "pg-key" level ─► finish: precheck (Hamming) ─► accept (PhaseGardenSolver.solve,
               CurriculumAcceptance, PhaseGardenReplay.verify) ─► ideas (CurriculumIdeas) ─► duplicate (key, fp)
load(): Bundle.module ─► CurriculumText.resourceData ─► decode (schema, id, counts, ids, levels, targets,
        witnesses, budgets, keys, digest) ─► PhaseGardenCurriculum   (fail closed: typed error, no partial value)
```

**Call and data flow.** All values are immutable structs; the only state is each attempt's `SeededRandom`, which is
created from `SeedDerivation.derive` and dropped after the attempt. The counter's tie list, the repair's locks and
the walk's edits are values handed forward; nothing is cached between attempts or levels. The seen set (keys and
"pg-key" fingerprints) is passed in by value and grown by the band loop only.

**Package dependency graph.**

```text
VisualCoreMath (+ IndexPermutations) ◄── VisualCoreSimulation ◄── PhaseGardenCore ◄── PhaseGardenCoreTests
         ▲                                       ▲                      (resource: PhaseGardenCurriculum.json)
         └── WavefrontWeaverCoreTests, NeonMosaicRouteCoreTests (adopt next(after:); no product change)
```

`PhaseGardenCore` already depends on VisualCoreMath and VisualCoreSimulation (`Package.swift:156-159`); the only
manifest change is its `resources:` line. No XcodeGen change: no app target links `PhaseGardenCore` yet
(`project.yml` names no Phase Garden product); the experience gate links it later.

**Context lifecycle and CPU/renderer isolation.** No GL context, view, timer or thread is created; the compiler is
pure CPU code in a library target without UIKit. The Swift/GLSL boundary of the later scene gates is the stored
`PhaseGardenCurriculumEntry` (level, target, witness, variety record), read through `PhaseGardenCurriculum.load()`;
this gate defines no uniform, buffer or shader. Fail-closed paths: `load()` throws `.resource`, `.schema`, `.digest` or
`.manifest`; `decode` re-validates every level through `PhaseGardenLevel.decode`; `compile` throws `.exhausted` with
the band, level and counts by reason, never a partial catalog.

## Decisions (ADR style; research D1 … D11)

| ADR | Decision | Status |
|---|---|---|
| A1 | Lift `IndexPermutations` first, own window; two adopters; third copy kept (O1, test oracle) | accepted |
| A2 | Level-free `GardenSketch` judgement for the counter, tested equal to `physicalJudge` | accepted |
| A3 | Walk level at horizon T_min + hold − 1, id "pg-walk" | accepted |
| A4 | Byte-for-byte recompile in 14 slot or attempt ranges, each ≤ 10 s serial; measured before fixed | accepted |
| A5 | Oracle ranges: bands 1 … 4 one case each, band 5 four ranges of 5 (clarify; measured ≤ 0.74 s) | accepted |
| A6 | RECORD pins and a pin-set suite that runs last | accepted |
| A7 | Group c unchanged unless its mirror passes 459 s; then `PhaseGarden` moves to group e (f if e passes 459 s) | accepted |
| A8 | Public curriculum types carry the `PhaseGarden` prefix (analyze A3, tasks O1) | accepted |
| A9 | Internal `finish` runs the stages after the walk in the model's order (analyze A5, tasks O8) | accepted |

## Numeric stability

Integers only in the compiler, counter, key and decoder; no floating point decides a level. The only `Double`
values are the variety record from `LevelVarietyPlanner` (stored and compared as the planner's exact values; the
canonical encoder writes them in shortest round-trip form, as R03-G20-03's resource). No overflow is possible: ticks
≤ 120, a phase stays below period + 2 + 3 · links ≤ 50 (rules: period ≤ 12, links ≤ 12, nudge ≤ 3), counter runs
per attempt ≤ 4,096. Every order (odometer, ties, slots,
relabelings, sorted links) is defined, so the same manifest gives the same bytes on every platform.

## Project Structure

| File | State | Owner |
|---|---|---|
| `Packages/VisualCore/Sources/VisualCoreMath/IndexPermutations.swift` | new (L1) | agent A |
| `Packages/VisualCore/Tests/VisualCoreMathTests/IndexPermutationsTests.swift` | new | agent A |
| `Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverCompilerTests.swift` | adopt | agent A |
| `Packages/ExperiencesRound03/NeonMosaicRoute/CoreTests/NeonMosaicRouteCurriculumTests.swift` | adopt | agent A |
| `Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenCurriculum.swift` | new | agent B |
| `Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenCurriculum+Authored.swift` | new | agent C |
| `Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenCompiler.swift` | new | agent D |
| `Packages/ExperiencesRound03/PhaseGarden/Core/Resources/PhaseGardenCurriculum.json` | generated | lead |
| `Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenCompilerTests.swift` | new | agent E |
| `Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenCurriculumTests.swift` | new | agent F |
| `Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenCurriculumPinSetTests.swift` | new | agent F |
| `Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenOracleTests.swift` | new | agent G |
| `Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenProbeTests.swift` | new | agent H |
| `Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenRecompileTests.swift` | new | agent I |
| `Packages/ExperiencesRound03/Package.swift` (resources line of `PhaseGardenCore`) | edit | lead |
| `docs/api/visualcore-public-api.txt` (+3 lines) | edit | lead |
| `Packages/VisualCore/README.md`, `README.md`, `docs/automatedtesting.md` | edit | lead |
| `.github/workflows/ci.yml` (only if the fallback runs) | edit | lead |

`PhaseGardenRecompileTests.swift` and `PhaseGardenCurriculumPinSetTests.swift` are additions to the spec's proposed
file list (research D7, D9): the recompile suite keeps its time visible in the mirror log and the pin set runs last.

## Order of work (install windows and commits)

1. **Lift window (lead installs; agent A drafts the four files in a scratch copy).** `pgrep -fl xcodebuild` and
   `pgrep -fl "swift-build|swift-test"` show no repo run; `git status --short Packages/VisualCore docs/api` empty
   (`--update` regenerates the whole baseline from the tree); re-read the count (6,522 declarations in 6,523 lines
   at 72f34d60e); copy the four files in together; `host-vc`, `documented-api-vc`, `type-check-scan-vc`;
   `check_public_api.py --update` reviewed to exactly +3 / −0 (contract `lifts.md`); `api-lift`; README paragraph
   after the "Two more (R03-G20-03)" paragraph (`Packages/VisualCore/README.md:668-672`), before "## Spatial
   controls" (:674), placed by text; `host-vc-math`; `ww-unchanged`, `nmr-unchanged`; **lift commit** and push after
   `prepush_scan.py`; then `reference-1`, `reference-2` (each alone, foreground, under 540 s).
2. **Curriculum types (agent B: `PhaseGardenCurriculum.swift`; agent C: `+Authored.swift`; agent F: the curriculum
   and pin-set tests).**
3. **Compiler (agent D: `PhaseGardenCompiler.swift`; agent E: compiler tests; agent G: oracle tests; agent H: probe
   tests; agent I: recompile tests).** Before the first build the lead adds the resource line to `Package.swift`
   (contract `curriculum.md` §Package) and a `{}` bootstrap resource, both in the working tree only: `load()` names
   `Bundle.module`, which SwiftPM generates only for a target with resources. The line is committed with the
   curriculum from a saved one-hunk patch (`git apply --cached`). The sealing runs (`host-core-r3`, `pin-set`,
   `core-27`, `core-26`, `ci-mirror-c`) run on a tree whose `git status --short Packages/ExperiencesRound03
   Packages/VisualCore docs/api` lists only this gate's paths.
4. **Measure, resource, pin.** `build`; `probe-full`; tuning; `resource-write` (writes the JSON, prints `PROBE
   curriculum-digest`, the per-band `PROBE compile` seconds and the comparison with `4bc24892…`); `recompile-measure`
   after it, because every recompile case compares with the stored entries (every `PROBE recompile` line read; a case
   over 10 s serial is split before the table is fixed; research D7); `probe`; `host-core` and `host-core-r2` agreeing
   on the digest under RECORD; `pin` (the lead writes the digest into `pinnedDigest`); `pin-set`; `host-core-r3`.
   **Curriculum commit**: three Core sources, six test files, the resource, the `Package.swift` hunk, the pin.
5. **Platforms, CI, docs, close.** `core-27` and `core-26` in parallel; `documented-decls`, `documented-api`,
   `type-check-scan`, `round03-curricula`, `api-baseline`; `ci-mirror-c` (fallback §CI); **evidence commit**; script
   tests a, b, c alone; README and testing doc (**docs commit**); `docs`, `autocreator`; `catalog` last; seal and
   record.

One writer per file. Agents never commit, push, run a run-check, or build the repository; they work in their own
scratch copy and hand over files; the lead retests every file before a tick. No agent runs `swift test` while the
lead runs a host check.

## Proofs, oracles and recompiles (research D6, D7)

- `PhaseGardenCurriculumTests.rangeIsUniqueAndProven(range:)`: solve, `verifyCertificate` to 1, `verify`, the
  counter's tie count against the solver's count. `PhaseGardenOracleTests.plainOraclesAndCertifyAgree(range:)`:
  `plainCount` 1, `plainReach` depth = moves, `certify` with depth = moves giving one solved state. Both over
  `ProofRange`: bands 0 … 3 whole, band 4 in slots 0…4, 5…9, 10…14, 15…19 (8 cases; a `ProofRange` slot is a
  band-order position, index mod 20, not an entry's `slot` field; analyze A1). Measured worst case 0.74 s.
- `PhaseGardenRecompileTests.rangeRecompilesByteForByte(range:)` over the 14 `RecompileRange` cases (research D7);
  each compares the recompiled entries' canonical bytes with the stored ones and prints
  `PROBE recompile band <b> part <label> slots <x>…<y> authored <i,…|-> attempts <a> runs <r> seconds <t>`. A
  `RecompileRange` slot is a generation slot: the stored entry of slot s is the one whose `slot` field is s.

## Simulator matrix

| Run | Destination | Selection | Expectation |
|---|---|---|---|
| `core-27` | `sim-27.2` | `--only-testing PhaseGardenCoreTests` | all pass, the pinned digest equal |
| `core-26` | `sim-26.5` | `--only-testing PhaseGardenCoreTests` | all pass, the pinned digest equal |

Both run in parallel through `scripts/xcodebuild_package.py` (`--max-seconds` 540 by default). If either nears 540 s
the run is split by suite, the recompile suite on its own. No accessibility audit (deferred to devices). `core-26`
runs at this non-X gate although CLAUDE.md rule 7 keeps iOS 26 for X gates: SC-R03G2103-004 names 3 of 3 platforms,
the run costs no wall time beside `core-27`, and every earlier curriculum gate did the same (`R03-G20-03.core-26`,
`R03-G21-02.core-26`); analyze A20.

## Devices (prepared, disabled)

No device run in this gate. `python3 scripts/migration_ledger.py guard-device` refuses before
`ImplementationLock-100`. Prepared for the device campaign: the same `PhaseGardenCoreTests` selection with
`--destination` of the D1 phone, recorded as a later gate's check; nothing in this gate calls it.

## CI (research D10)

Group c filter `ci.yml:316` already names `PhaseGarden`; no edit expected. Latest mirror 350.2 s
(`R03-G20-03.ci-mirror-c`). Added serial CPU about 80 s (estimate, analyze A8); expected mirror 375 … 450 s.
`ci-mirror-c` runs the filter copied verbatim at run time; above 432 s it is noted, above 459 s (or stopped at
`timeout 540`) `PhaseGarden` moves to group e (`ci.yml:332-333`) with a dated comment in its own commit, then
`ci-mirror-e` and `ci-mirror-c-r2`; if `ci-mirror-e` reaches 459 s, a new group f with `PhaseGarden` alone
(`ci-mirror-f`; group e keeps its committed filter), as R03-G20-03 analyze A8 (analyze A11).

## Run-checks

Every check is `python3 scripts/migration_ledger.py run-check --gate R03-G21-03 --name <name> [--timeout S] --
<argv>`; relative paths only; `--timeout 540` unless stated (900 for script tests). The argvs:

```text
baseline            timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenCoreTests
host-vc             timeout 540 swift test --package-path Packages/VisualCore --filter IndexPermutationsTests
documented-api-vc   python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreMath
type-check-scan-vc  timeout 540 swift build --package-path Packages/VisualCore --build-tests \
                      --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend \
                      -Xswiftc -warn-long-expression-type-checking=100
api-lift            python3 scripts/check_public_api.py
host-vc-math        timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreMathTests
ww-unchanged        timeout 540 swift test --package-path Packages/ExperiencesRound03 \
                      --filter WavefrontWeaverCompilerTests
nmr-unchanged       timeout 540 swift test --package-path Packages/ExperiencesRound03 \
                      --filter NeonMosaicRouteCurriculumTests
reference-1         python3 scripts/release_check.py --only reference-engine-xcframework \
                      reference-build-projectm-ios-sim reference-clean
reference-2         python3 scripts/release_check.py --only reference-test-anglerendering-ios27 \
                      reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26
build               timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests
recompile-measure   timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel \
                      --filter PhaseGardenRecompileTests
probe               timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenProbeTests
probe-full          env VC_PROBE_FULL=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 \
                      --filter PhaseGardenProbeTests
resource-write      env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 \
                      --filter PhaseGardenProbeTests/writeCurriculum
host-core           timeout 540 swift test --package-path Packages/ExperiencesRound03 \
                      --filter PhaseGardenCoreTests --skip PhaseGardenCurriculumPinSetTests
host-core-r2        (same argv as host-core, same tree, under RECORD)
pin                 timeout 540 swift test --package-path Packages/ExperiencesRound03 \
                      --filter PhaseGardenCurriculumTests
pin-set             timeout 540 swift test --package-path Packages/ExperiencesRound03 \
                      --filter PhaseGardenCurriculumPinSetTests
host-core-r3        timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenCoreTests
core-27             python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
                      --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
                      --only-testing PhaseGardenCoreTests --result-name r03g2103-core-27
core-26             (as core-27 with --destination sim-26.5 --result-name r03g2103-core-26)
documented-decls-before  python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden \
                      --baseline .build/r03g2103-pg-api.txt --update
documented-decls    (the same argv after the Core files)
documented-api      python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PhaseGarden
type-check-scan     timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests \
                      --scratch-path .build-typecheck -Xswiftc -Xfrontend \
                      -Xswiftc -warn-long-expression-type-checking=100
round03-curricula   timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter CurriculumTests
api-baseline        python3 scripts/check_public_api.py
ci-mirror-c         timeout 540 swift test --package-path Packages/ExperiencesRound03 \
                      --filter '<group c filter of ci.yml:316, copied verbatim at run time>'
ci-mirror-e         (fallback) as ci-mirror-c with group e's new filter, 'PendulumTimeglass|PhaseGarden'
ci-mirror-c-r2      (fallback) as ci-mirror-c with group c's new filter (without PhaseGarden)
ci-mirror-f         (fallback of the fallback) as ci-mirror-c with --filter 'PhaseGarden'
ci-read             gh run view <run id> --json conclusion,headSha,status,workflowName
script-tests-a      python3 scripts/test_scripts.py -k '__main__.[A-L]*'          (--timeout 900, alone)
script-tests-b      python3 scripts/test_scripts.py -k '__main__.[M-Z]*'          (--timeout 900, alone)
script-tests-c      python3 scripts/test_scripts.py -k 'tool_tests_*'            (--timeout 900, alone)
docs                python3 scripts/validate_docs.py
autocreator         python3 scripts/validate_autocreator.py
catalog             python3 scripts/build_catalog.py --check                       (last)
```

Notes. `documented-decls-before` runs before the first Core file (142 declarations at 72f34d60e) and
`documented-decls` after them (212 in the scratch contract, +70, undocumented 0). `api-lift` expects "public
declarations: 6525"; `api-baseline`'s diff from 72f34d60e holds the three lift lines and only lines of other gates'
recorded lift commits, named in the evidence note. The two RECORD runs skip the pin-set suite, which fails by design
while a pin reads "RECORD", and check the digest through the non-failing RECORD helper (research D9), never
`checkPin`, which records an Issue on "RECORD"; so both exit 0. The probe filter names the suite, so `probe` also runs
`writeCurriculum`, which returns at once without `VC_WRITE_CURRICULUM=1`. `ci-read` finds the run with `gh run list`;
`gh run watch` only on a run already `in_progress`. `recompile-measure` runs with `--no-parallel`: its
`PROBE recompile … seconds` are serial, the figure the 10 s rule bounds; the parallel figures are read in `host-core`
against 30 s (analyze A4, tasks O5).

## Probe lines (research D8)

- `PROBE band <b> mode ci|full part <x>…<y> attempts <a> accepted <n> rejections <reason>=<count>… moves
  <m>=<count>… rounds <r>=<count>… locks <l>=<count>… runs <counter runs> work-sum <s> work-max <w> seconds <t>`
- `PROBE recompile band <b> part <label> slots <x>…<y> authored <i,…|-> attempts <a> runs <r> seconds <t>`
- `PROBE oracle-seconds band <b> slots <x>…<y> proof <t>|- oracle <t>|-`: `PhaseGardenCurriculumTests` prints the proof
  half with `oracle -`, `PhaseGardenOracleTests` the oracle half with `proof -` (analyze A10, tasks O3)
- `PROBE compile band <b> seconds <t> attempts <a> runs <r> rejections <reason>=<count>…` (write path)
- `PROBE curriculum-digest <hex>`; `PROBE curriculum-model-digest equal|differ`; `PROBE curriculum-line <index>
  <line>` (write path); `PROBE resource-bytes <n>`.

Seconds are printed, never asserted. The CI-mode probe asserts only that the attempts equal accepted plus
rejections, that every reason is named and that no guard reason appears; acceptances are printed beside the model's
(band index 4 accepts about 0.5 %), never asserted (analyze A9, tasks O2).

## Pre-mortem (the visual complexity of temporal puzzles)

The players' difficulty is temporal: a loop of gusts acts on phases that are invisible until a bloom, and pollen
cascades happen inside one tick. The failure to imagine is a catalog that is correct but unreadable on screen.

- **Same-tick cascades.** An answer may hinge on a pollen cascade inside one tick that a later scene cannot show.
  Sign: `cascade` among a level's ideas. Response: the ideas gate allows none before band 3, and the idea tag is
  stored per level so the scene gate can mark a cascade.
- **Late sync hides the hold.** Band 5 syncs at T 8 … 14 (model). Sign: a long pause before the shared bloom.
  Response: sync tick and horizon are stored; the scene gate may scale time; no horizon above 120.
- **Swift compile slower than estimated.** Sign: a `PROBE recompile` case over 10 s serial. Response: split by slot
  or attempt range before the table is fixed (A4).
- **Digest differs from the model's `4bc24892…`.** Sign: `PROBE curriculum-model-digest differ`. Response: find the
  first differing entry by index; fix the Swift draw order, never the model.
- **Group c over 459 s.** Sign: `ci-mirror-c` above 459 s or stopped at 540 s. Response: move `PhaseGarden` to group
  e (A7).
- **A RECORD pin committed.** Sign: `pin-set` fails. Response: pin before `host-core-r3`; `pin-set` runs last.
- **API count off by another gate's lift.** Sign: `api-lift` ≠ 6525. Response: re-read the count; review the diff
  to exactly the three L1 lines.
- **An adopter's behaviour changes.** Sign: `ww-unchanged` or `nmr-unchanged` fails. Response: keep the call sites'
  loop shape; restore the saved original and retry.
- **CI type-check timeouts on test literals.** Sign: `type-check-scan` warns. Response: loops and typed literals.

## Measured against predicted (filled at implement)

| Quantity | Predicted (model or estimate) | Measured (run-check) |
|---|---|---|
| Catalog digest | `4bc24892…` (model) | `resource-write`, `pin` |
| Attempts per band | 58, 42, 116, 363, 5,341 (model) | `resource-write` |
| Generated move medians | 1, 2, 3, 4, 5 (model) | `host-core` |
| Most loops / most explored | 4,096 / 4,096 (model) | `host-core` |
| Band-5 proof + oracle, serial | 1.20 s + 2.25 s (scratch) | `host-core-r3` |
| Whole compile, Swift serial | about 60 s (estimate, research D7, analyze A8) | `resource-write` |
| Worst recompile case | ≤ 10 s serial (estimate; band 5 {slots 8…9} about 8.8 s) | `recompile-measure` |
| Resource bytes | < 100 KB (estimate) | `resource-write` |
| VisualCore declarations | 6,525 (scratch) | `api-lift` |
| Phase Garden declarations | 212 (scratch) | `documented-decls` |
| Group c mirror | 375 … 450 s (estimate; about 80 s of added CPU) | `ci-mirror-c` |

## Complexity Tracking

No constitution violation; nothing to justify.
