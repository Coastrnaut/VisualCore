# Implementation Plan: R03-G22-03 — Moire Observatory: procedural level compiler and authored curriculum

**Branch**: `r03-g22-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`) |
**Date**: 2026-12-26 | **Spec**: [spec.md](spec.md)

**Input**: the feature specification (specify 63219a9c0, clarify 1cfaec58c) and the committed sources at HEAD
d8b1fd3c4 (2026-12-26). Every model figure comes from the lead's independent Python model (prediction digest
`4953f192…`, catalog digest `ab7c5836…`; research D0 … D13); the measured Swift figures are in §Measured against
predicted, each with its run-check. Reconciled with the installed code on 2026-12-26 (tasks.md §Reconcile amendments).
The two plan-time Swift timings are stand-alone `swiftc -Onone` copies in a scratch directory
(research D6).

## Summary

No VisualCore change (clarify Q4): the gate adds three game files, one generated resource and six test files to
`MoireObservatoryCore` in `Packages/ExperiencesRound03`, plus the target's `resources:` line.

- **`MoireObservatoryCompiler`.** The draft of a hidden setting in the normative draw order (research D3, with veils),
  the target-anchored enumeration of revealing settings as the repair's probe (D2), the separating repair through the
  shared `CurriculumRepair` and `CurriculumDraw.competitor`, the start through `CurriculumDraw.start` (D5), the
  Hamming pre-check, acceptance through `CurriculumAcceptance` after the R03-G22-02 solve, ideas, the geometry key
  over the eight sky symmetries with sorted layer entries (D12), `compile`, `compileBand`, `compileSlot`.
- **`MoireObservatoryCurriculum` (+ `+Authored`).** Manifest (id "moire-observatory", seed 0x0000_2882_fa55_8351,
  5 band shapes, 10 authored recipes with search indices 20, 19, 0, 6, 4, 7, 263, 0, 6, 7), entries, digest, decoder
  with the spec's stored-catalog refusals, the resource `MoireObservatoryCurriculum.json` (schema 1).

**Planning findings.** (1) The level refuses a revealing start, so the probe enumerates revealing settings without a
level; the solver on a carrier level agrees on 857 of 857 probes and all 100 final states (D2). (2) With allowance 0
no point can separate a competitor, so forbidden points of bands 1 … 2 come only from drafted veils (D3). (3) The
start draw changes each dial with probability ≥ 2/3, so the spec's move ranges give medians 2, 3, 3, 4, 5; bands 3 … 5
narrow to moves 4, 5, 6 and the medians are 2, 3, 4, 5, 6 (D4). (4) Band 5 needs no clarify-Q1 narrowing: 38 of 1,000
grounding attempts and 585 catalog attempts (worst slot 113 of 10,000). (5) `IndependentSky`'s plain count costs
about 0.5 ms per setting in debug (38 s CPU for one 73,728-setting level), so the plain oracles of bands 2, 4 and 5 run
on a test-side bit oracle `PlainBits` (0.013 s for the same level), with `IndependentSky` kept as its reference (D6;
O2, accepted).

## Technical Context

- **Language/Version:** Swift 6, strict concurrency; pure `Sendable` values; typed throws (plain `catch` only).
- **Primary dependencies (committed, R03-G22-01/02; lines read 2026-12-26):** `MoireObservatoryLevel.init(version:
  id:width:height:...)` (`MoireObservatoryLevel.swift:243`), `maxBudget` 40 (:201), `canonicalData` (:330),
  `fingerprint` (:339), `decode` (:349), `freeLayers` (:372), `startSetting` (:397); `MoirePoint` (:90),
  `MoireSetting` (:119, `line` :133), `MoireDial` (:146), `MoireDialEdit` (:156); `MoireObservatorySky.normals`
  (`MoireObservatorySky.swift:112`), `stars` (:146), `physicalJudge` (:189), `moves` (:199), `applied` (:219),
  `domainSizes` (:248), `setting(_:values:)` (:262); `MoireObservatorySolver.solve`
  (`MoireObservatorySolver.swift:173`), `defaultBudget` 40,000 (:158), `certificateLimit` 65,536 (:162),
  `MoireWitness` (:81), `MoireContrast` (:62), `MoireSolverResult` (:134), `isBoard` (:293);
  `MoireObservatoryReplay.verify` (`MoireObservatoryReplay.swift:100`),
  `verifyCertificate` (:133), `actions(for:in:)` (:57); `MoireObservatoryPuzzle` (`MoireObservatoryPuzzle.swift:17`).
  VisualCoreSimulation: `SeededRandom` (`int` :61), `SeedDerivation.derive(_:index:)` (:31), `CurriculumDraw`
  (`start` :41, `competitor` :73), `CurriculumRepair.repaired` (:41), `CurriculumAcceptance` (`verdict` :66,
  `accept` :109), `CurriculumBandAssembly` (`assemble` :53, `joinBands` :95), `CurriculumBandFiller` (`fill` :108,
  `fillOne` :156), `CurriculumIdeas.isTaught` (:24), `CurriculumManifestCheck.validate` (:28), `CurriculumText`
  (`isSlug` :18, `catalogDigest` :72, `levelID` :95, `resourceData` :111), `CurriculumDocument` (:24),
  `CurriculumStore.decodeCatalog` (:37), `CanonicalJSON.leastFingerprint` (:51), `LevelVarietyPlanner.planCurriculum`
  (`LevelVariety.swift:215`), `PuzzleValidator.certify` (:26). VisualCoreMath: `RingTurns.wrapped` (:53),
  `GridSymmetry` (:15), `CellGrid.symmetries` (:39), `CellGrid.image(of:under:)` (`GridSymmetry.swift:49`),
  `CellGrid.transposedImage(of:under:)` (`CellGrid+Transpose.swift:30`).
- **Storage:** one bundled JSON resource of 78,929 bytes (`resource-write`), 789 bytes per entry (level JSON 242 bytes
  on average in the model; Phase Garden's resource 662 bytes per entry).
- **Testing:** Swift Testing in `MoireObservatoryCoreTests` (host, `sim-27.2`; `sim-26.5` at X-R03-G22). Every case at
  most 10 s serial by measurement or arithmetic, so under 30 s under the parallel runner; never a wall-clock assert.
- **Target platform:** iOS 26.5+ through the one app; no app, UI, scene or GLSL code in this gate.
- **Performance goals:** research D6 (proofs, oracles), D7 (compile, recompile); all measured before ranges are fixed.
- **Constraints:** no new dependency, no ads/analytics/identifiers, no clock or system random, no wall-clock assert.
- **Scale:** 100 levels; 5 × 20; at most 4 layers and 3 free layers; at most 76,800 settings and 76,800 explored
  states per level (model); solver work ≤ 281 nodes per catalog level.
- **Memory budget (arithmetic):** an enumeration ≤ 512 products of three `UInt64` words; a certificate ≤ 281 entries;
  `PlainBits` per level: 76,800 `Int` distances (600 KB) and three words per dial (≤ 48 dials per layer); key images 8
  per level; every such case below 16 MB. The exception is `certify`: `PuzzleValidator`'s search keeps every discovered
  state with its move list (`PuzzleValidator.swift:77`, `:96`), up to 76,800 states × 34 moves × 24 bytes, about 63 MB
  of payload and about 130 MB with array growth, for one band-5 level at a time (the 19 installed cases of bands 4 and
  5 would stay below 2.5 GB on the host even if all ran at once; by arithmetic, not measured).

## Constitution Check (2.21.0, `.specify/memory/constitution.md:1364`)

| Principle | Check | Pre | Post |
|---|---|---|---|
| I Proven renderer only | No rendering, no GL; later scene gates draw these levels on ANGLE. | PASS | PASS |
| II App-neutral public API | No VisualCore change (clarify Q4); game API stays in `MoireObservatoryCore`. | PASS | PASS |
| II-a Preserve the reference | No ProjectM type; no VisualCore change, so no reference regression (spec). | PASS | PASS |
| III GPU lifecycle | Not applicable: pure CPU logic, no context. | PASS | PASS |
| IV Host-testable, test-first | Tests per file; enumeration against the solver; 3 counterexamples as tests. | PASS | PASS |
| V Implementation before devices | Simulators only; device automation prepared, disabled (§Devices). | PASS | PASS |
| VI Evidence over assertion | Certificate, plain count, plain depth, `certify` on all 100; RECORD pins; model. | PASS | PASS |
| VII Native, accessible UI | No UI in this feature. | PASS | PASS |
| VIII Public Apple APIs, privacy | `Bundle.module`, `JSONEncoder`, `JSONDecoder`; nothing collected. | PASS | PASS |
| IX Bounded untrusted input | Resource decoded with every level re-validated; the spec's refusals; 30 tampers. | PASS | PASS |
| X Licensing and provenance | Levels generated by code from a fixed seed; authored recipes are seeds. | PASS | PASS |
| XI One app, stable identity | Extends `MoireObservatoryCore`; no target, bundle id or scheme. | PASS | PASS |
| XII One purchase, no advertising | Unaffected; premium through the shared purchase controller. | PASS | PASS |
| XIII Code-driven visuals | Level data and a variety record only; visuals stay code. | PASS | PASS |

Post-design re-check: no dependency, renderer, target or app code; no VisualCore change. No violation, so §Complexity
Tracking is empty.

## Architecture

```text
MoireObservatoryCurriculumManifest.standard ─► MoireObservatoryCompiler.compile ─► MoireObservatoryCurriculum
  (shapes, seed, 10 recipes)                         │                               (100 entries, digest) ─► encoded()
                                                     │ per band (CurriculumBandAssembly.assemble, joinBands)
                                                     ├─ checkAuthored ×2 ─► candidate(derive(derive(S,1000+i),k))
                                                     └─ CurriculumBandFiller.fillOne ×18
                                                          ─► candidate(derive(levelSeed,k))
candidate:  draft (sky, periods, pre-locks, hidden rotations, anchor, offsets, targets, allowance, veils)
            ─► repaired (CurriculumRepair: revealing-setting enumeration, CurriculumDraw.competitor, separator/lock)
            ─► started (CurriculumDraw.start over the free dials, Hamming distance)
            ─► build "mo-key" level ─► finish: precheck (Hamming) ─► accept (MoireObservatorySolver.solve,
               CurriculumAcceptance, MoireObservatoryReplay.verify) ─► ideas (CurriculumIdeas) ─► duplicate (key, fp)
load(): resourceBytes (Bundle.module) ─► decode (schema, id, counts, ids, levels, flag, targets,
        witnesses, moves, budgets, keys, digest) ─► MoireObservatoryCurriculum   (fail closed: typed error)
```

**Call and data flow.** All values are immutable structs; the only state is each attempt's `SeededRandom`, created
from `SeedDerivation.derive` and dropped after the attempt. The draft, the repaired draft and the start vector are
values handed forward; nothing is cached between attempts or levels. The seen set (keys and "mo-key" fingerprints)
is passed in by value and grown by the band loop only.

**Package dependency graph.**

```text
VisualCoreMath ◄── VisualCoreSimulation ◄── MoireObservatoryCore ◄── MoireObservatoryCoreTests
                                              (resource: MoireObservatoryCurriculum.json)
```

`MoireObservatoryCore` already depends on VisualCoreMath and VisualCoreSimulation (`Package.swift:153-157`); the only
manifest change is its `resources:` line (:157). No XcodeGen change: no app target links `MoireObservatoryCore` yet; the
experience gate links it later.

**Context lifecycle and CPU/renderer isolation.** No GL context, view, timer or thread is created; the compiler is
pure CPU code in a library target without UIKit. The Swift/GLSL boundary of the later scene gates is the stored
`MoireObservatoryCurriculumEntry` (level, target, witness, variety record), read through
`MoireObservatoryCurriculum.load()`; this gate defines no uniform, buffer or shader. Fail-closed paths: `load()` throws
`.resource`, `.schema` or `.digest`; `decode` re-validates every level through `MoireObservatoryLevel.decode`;
`compile` throws `.exhausted` with the band, level and counts by reason, never a partial catalog.

## Decisions (ADR style; research D1 … D13)

| ADR | Decision | Status |
|---|---|---|
| A1 | No VisualCore lift; dial images stay in the compiler (clarify Q4) | accepted |
| A2 | Probe = target-anchored enumeration of revealing settings; the solver on a carrier level is its test oracle | accepted |
| A3 | Draft order of research D3 with veils (0 … min(2, F) dark points) and the new reason `sparse` | accepted (O5) |
| A4 | Moves narrowed: band 3 to 4, band 4 to 5, band 5 to 6 (medians 2, 3, 4, 5, 6) | accepted (O1) |
| A5 | Start: `CurriculumDraw.start`, half width 1, 32 tries; repair `maxRounds` 16 | accepted |
| A6 | Geometry key: 8 images, sorted [p, locked, r′, o′] entries, least lit-set-equal image dial | accepted |
| A7 | Byte-for-byte recompile one case per band, split only when `recompile-measure` > 10 s serial | accepted |
| A8 | Plain oracles: `PlainBits` on all 100, `IndependentSky` as its reference where affordable (O2) | accepted (O2) |
| A9 | `certify` on all 100 in ranges sized by `oracle-measure` (O3) | accepted (O3) |
| A10 | RECORD pins and a pin-set suite (after `pin`) that also compares the pin with the model's digest | accepted |
| A11 | Group c unless its mirror reaches 459 s; then `MoireObservatory` moves to group e (a new group if e ≥ 459 s) | superseded: moved to the new group g with Phase Garden at 454.5 s (`1769e6c06`; tasks.md A38) |
| A12 | Public curriculum types carry the `MoireObservatory` prefix (R03-G21-03 A8) | accepted |
| A13 | Simulator runs from a `git archive` export outside ~/Documents (2026-12-26) | accepted (O6) |

## Numeric stability

Integers only in the compiler, enumeration, key and decoder; no floating point decides a level. The only `Double`
values are the variety record from `LevelVarietyPlanner` (stored as the planner's exact values). No overflow: sides
≤ 12, |a·x + b·y + o| ≤ 2 · 11 + 11 + 5, masks of 144 bits in three `UInt64` words, counts ≤ 76,800. Every order
(odometer, row-major, slots, symmetries in `GridSymmetry.allCases` order, sorted layer entries) is defined, so the
same manifest gives the same bytes on every platform.

## Project Structure

Line counts are the installed ones; the new files came with the curriculum commit `d8ea3ce4c`.

| File | State | Owner |
|---|---|---|
| `Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryCurriculum.swift` | new, 690 lines | agent A |
| `Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryCurriculum+Authored.swift` | new, 92 lines | agent B |
| `Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryCompiler.swift` | new, 1,166 lines | agent C |
| `Packages/ExperiencesRound03/MoireObservatory/Core/Resources/MoireObservatoryCurriculum.json` | generated, 78,929 bytes | lead |
| `Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryCompilerTests.swift` | new, 1,287 lines | agent D |
| `Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryCurriculumTests.swift` | new, 524 lines | agent E |
| `Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryCurriculumPinSetTests.swift` | new, 19 lines | agent E |
| `Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryOracleTests.swift` | new, 1,020 lines | agent F |
| `Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryProbeTests.swift` | new, 235 lines | agent G, lead from T-R03G2203-033 |
| `Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryRecompileTests.swift` | new, 130 lines | agent H (table: lead) |
| `Packages/ExperiencesRound03/Package.swift` (resources line of `MoireObservatoryCore`) | edit | lead |
| `README.md`, `docs/automatedtesting.md` | edit | lead |
| `.github/workflows/ci.yml` (group g, `1769e6c06`) | edited | lead |
| `specs/r03-g22-03-procedural-level-compiler-and-autho/*` (plan, tasks, evidence notes) | edit | lead |
| `.autonomy/private/lead-scripts/g2203/` (the model; never committed) | new | lead |

`MoireObservatoryRecompileTests.swift` and `MoireObservatoryCurriculumPinSetTests.swift` are part of the spec's list
(the file set R03-G21-03 ended with). Agents E's two files are one writer (the pin-set suite reads E's pin). The test
fixtures file (`MoireObservatoryTestFixtures.swift`) and every R03-G22-01/02 file stay unchanged; `PlainBits` and the
carrier helpers live in the new test files (D's carrier, F's `PlainBits`).

## Order of work (install windows and commits)

1. **Setup (lead).** `pgrep -fl xcodebuild` and `pgrep -fl "swift-build|swift-test"` show no run; `baseline` (117
   tests in 8 suites expected); `documented-decls-before` (146 expected; model count); copy the model into
   `.autonomy/private/lead-scripts/g2203` and rerun it (byte-equal `out.txt`, prediction digest `4953f192…`); freeze
   the name list of the contract (`contracts/compiler.md`) for the agents.
2. **Curriculum types (agent A: `MoireObservatoryCurriculum.swift`; agent B: `+Authored.swift`; agent E: the
   curriculum and pin-set tests).**
3. **Compiler (agent C: `MoireObservatoryCompiler.swift`; agent D: compiler tests; agent F: oracle tests with
   `PlainBits`; agent G: probe tests; agent H: recompile tests).** Before the first build the lead adds the resource
   line to `Package.swift` (contract §Package) and a `{}` bootstrap resource, both in the working tree only
   (SwiftPM generates `Bundle.module` only for a target with resources). The line is committed with the curriculum.
   The sealing runs (`host-core-r3`, `pin-set`, the simulators, `ci-mirror-c`) run on a tree whose `git status
   --short Packages/ExperiencesRound03 Packages/VisualCore docs/api` lists only this gate's paths.
4. **Measure, resource, pin.** `build`; `probe-full` (its counts asserted equal to research D8); `resource-write`
   (writes the JSON, prints `PROBE curriculum-digest`, per-band `PROBE compile` seconds and the comparison with
   `ab7c5836…`); `load-measure` (serial; above 1.0 s the geometry key of S12 moves into a host test, FR-R03G2203-010,
   and it is repeated); `recompile-measure` and `oracle-measure` (serial; every case over 10 s is split before the
   tables are fixed); `probe`; `host-core` and `host-core-r2` agreeing on the digest under RECORD; `pin`; `pin-set`;
   `host-core-r3`; `documented-decls`, `documented-api`, `type-check-scan`, `round03-curricula`, `api-baseline`.
   **Curriculum commit**: three Core sources, six test files, the resource, the `Package.swift` hunk, the pin, the check
   records.
5. **Platforms, CI, docs, close.** Export HEAD outside ~/Documents (§Simulator matrix); `core-27-x`; `ci-mirror-c`
   alone (move rule §CI); **evidence commit**; script tests a, b, c alone; README row and testing doc (**docs
   commit**); `docs`, `autocreator`; `ci-read` (may be deferred by the owner ruling of 2026-12-26, stated honestly in
   the record); converge (skill) until nothing is appended; `catalog` last; seal and record.

**As executed (2026-12-26).** Baselines `ce7cfc356`; curriculum commit `d8ea3ce4c` (made before `type-check-scan` and
`round03-curricula` had run); README row and testing entry `aaf1f2d97` (before the evidence commit); CI move
`1769e6c06`. Still to run: see tasks.md A35.

One writer per file. Agents never commit, push, run a run-check, or build the repository; they work in their own
scratch copy and hand over files; the lead retests every file before a tick. No agent runs `swift test` while the
lead runs a host check.

## Proofs, oracles and recompiles (research D6, D7)

- `MoireObservatoryCurriculumTests.rangeIsUniqueAndProven(range:)`: solve, `verifyCertificate` to 1, `verify`, the
  enumeration's count against the solver's count. One case per band (≤ 281 nodes per level).
- `MoireObservatoryOracleTests.plainOraclesAndCertifyAgree(range:)` over `OracleRange`: `PlainBits` count 1 with the
  stored target, `PlainBits` breadth-first depth = moves, `IndependentSky.judgement` equal to `PlainBits` on the
  target-anchored settings, the start and the target, `IndependentSky.allSettings` count and
  `IndependentSky.reachable` depth on levels with at most 1,024 settings, and `certify` with depth = moves giving one
  solved state and shortest = moves. Installed ranges, 22 cases of band-order positions: bands 1 … 3 whole; band 4 in
  0…2, 3…4, 5…7, 8…9, 10…12, 13…14, 15…17, 18…19; band 5 in 0…2, 3…4, 5, 6, 7…8, 9, 10…11, 12, 13…14, 15…17, 18…19.
  Agent F split the planned 12 before installation (a scratch case took 13.2 s); `oracle-measure` printed at most
  7.634 s, so no further split (model explored sums: 565,922 and 751,616). An analyze-time scratch run (debug, load
  average about 20, `nice`) took 6.7 … 11.3 s of CPU for the nine planned cases of bands 4 and 5 without `PlainBits`.
- `MoireObservatoryRecompileTests.rangeRecompilesByteForByte(range:)`: one `RecompileRange` per band, each comparing
  the recompiled entries' canonical bytes with the stored ones and printing `PROBE recompile band <b> slots <x>…<y>
  authored <i,…|-> attempts <a> seconds <t>`. `recompile-measure` printed at most 1.867 s, so the five cases stand.

## Simulator matrix

| Run | Destination | Selection | Expectation |
|---|---|---|---|
| `core-27-x` | `sim-27.2` | `--only-testing MoireObservatoryCoreTests` | all pass, the pinned digest equal |

It runs from an export of HEAD outside ~/Documents, made after the curriculum commit (research D13). The iOS 26.5 run of
the same selection is a check of X-R03-G22 (lead's ruling; owner's faster-gates rule).

```bash
rm -rf <export>
mkdir -p <export>
git archive HEAD Packages docs scripts \
  | tar -x -C <export>
mkdir -p <export>/External/projectm-ios/Build
cp -cR External/projectm-ios/Build/ANGLEFrameworks \
  <export>/External/projectm-ios/Build/
```

`<export>` is this gate's own folder outside ~/Documents; its real path stands only in the attested argv. The export's
own `scripts/xcodebuild_package.py` is invoked by its relative path
(`<export>/scripts/xcodebuild_package.py`) (its `ROOT` is the export, so the
package, derived data and result bundles are outside ~/Documents); the tick records HEAD and the
`Packages/ExperiencesRound03` tree hash. If the folder is gone, the export is remade the same way. No accessibility
audit (deferred to devices). Fallback if the export fails to build for a missing binary: the same argv from the
repository (`core-27`), recorded with the reason (R03-G21-03's repository run passed at 16:37).

## Devices (prepared, disabled)

No device run in this gate. `python3 scripts/migration_ledger.py guard-device` refuses before
`ImplementationLock-100`. Prepared for the device campaign: the same `MoireObservatoryCoreTests` selection with the D1
phone as destination, recorded as a later gate's check; nothing in this gate calls it.

## CI (research D10)

**Outcome (2026-12-26).** `5063511ad` moved Time-Lock Labyrinth to group e (290.6 s, `R03-G20-04.ci-mirror-e`). Group
c, then with Phase Garden's scene suites and this gate's 175 tests, took 454.5 s (`R03-G20-04.ci-mirror-c-r2`): noted
above 432 s, 4.5 s below the move line. `1769e6c06` moved Phase Garden and Moire Observatory together into the new
group g (ci.yml:343-344, `PhaseGarden|MoireObservatory`) before either gains more suites. Group g's seconds: after
ci-mirror-g. Group c's new filter (ci.yml:316) has no mirror. The rule below is the plan as it stood; tasks.md A38 and
A39 supersede it.

Group c filter `ci.yml:316` already names `MoireObservatory`; no edit expected unless the rule fires. Latest mirror
397.6 s (`R03-G21-03.ci-mirror-c`); added serial CPU about 60 … 175 s (estimate); expected mirror 455 … 570 s, so a move
is likely. `ci-mirror-c` copies the filter verbatim at run time; above 432 s it is noted; at 459 s or more (or stopped
at `timeout 540`) `MoireObservatory` moves to group e (`ci.yml:332-333`) in its own commit with a dated comment, then
`ci-mirror-e` and `ci-mirror-c-r2`; if `ci-mirror-e` reaches 459 s, a new group with `MoireObservatory` alone under the
next free letter (`ci-mirror-new`; group e keeps its committed filter). Both filters and the free letter are read from
ci.yml at that time: R03-G20-04 plans Time-Lock Labyrinth in group e, R03-G21-04 may move Phase Garden, and group f
holds Color Vaults since ca378e829 (`ci.yml:336-337`), so g is the next free letter today.

## Run-checks (evidence)

Every check is `python3 scripts/migration_ledger.py run-check --gate R03-G22-03 --name <name> [--timeout S] -- <argv>`;
relative paths only; `--timeout 600` unless stated (900 for the script tests). Row 20 names the export by its relative
path from the repository.

| # | Name | Argv | Proves |
|---|---|---|---|
| 1 | `baseline` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests` | R03-G22-01/02 tests before (measured: 117 in 8 suites) |
| 2 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2203-mo-api.txt --update` | declaration count before (measured: 146) |
| 3 | `build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | the contract compiles |
| 4 | `probe-full` | `env VC_PROBE_FULL=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryProbeTests` | grounding counts asserted equal to research D8 |
| 5 | `resource-write` | `env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryProbeTests/writeCurriculum` | the resource, digest vs `ab7c5836…`, per-band seconds |
| 6 | `load-measure` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter MoireObservatoryCurriculumTests/loadTimeIsPrinted` | `load()` of 100 entries ≤ 1.0 s (host, debug, serial; read from `PROBE load seconds`) |
| 7 | `recompile-measure` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter MoireObservatoryRecompileTests` | serial seconds per recompile case |
| 8 | `oracle-measure` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter MoireObservatoryOracleTests` | serial seconds per oracle case |
| 9 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryProbeTests` | CI-mode probe |
| 10 | `host-core` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests --skip MoireObservatoryCurriculumPinSetTests` | all new tests, digest printed under RECORD |
| 11 | `host-core-r2` | same argv as `host-core`, same tree | the second agreeing digest |
| 12 | `pin` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCurriculumTests` | the pinned digest equal |
| 13 | `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCurriculumPinSetTests` | no "RECORD" left; the pin equals the model's digest |
| 14 | `host-core-r3` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests` | the whole target after the pin |
| 15 | `documented-decls` | as `documented-decls-before`, after the Core files | 221 declarations (+75), 0 undocumented |
| 16 | `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/MoireObservatory` | every public declaration documented |
| 17 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow-to-type-check expression (CI rule) |
| 18 | `round03-curricula` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter CurriculumTests` | every round-three curriculum unchanged |
| 19 | `api-baseline` | `python3 scripts/check_public_api.py` | VisualCore count unchanged (no lift) |
| 20 | `core-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing MoireObservatoryCoreTests --result-name r03g2203-core-27-x` | iOS 27.2: all pass, digest equal (iOS 26.5 at X-R03-G22) |
| 21 | `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter '<group c filter of ci.yml:316, verbatim>'` | group c time (rule §CI); not run under this gate, `R03-G20-04.ci-mirror-c-r2` stands for it (A38) |
| 22 | `ci-mirror-e` | (fallback) as `ci-mirror-c` with group e's filter as committed then plus `\|MoireObservatory` (today `'PendulumTimeglass\|MoireObservatory'`) | group e after a move; not needed (A39) |
| 23 | `ci-mirror-c-r2` | (fallback) as `ci-mirror-c` with group c's new filter | group c after a move; not run (A39) |
| 24 | `ci-mirror-new` | (fallback of the fallback) as `ci-mirror-c` with `'MoireObservatory'` | the new group (next free letter); replaced by row 32 (A39) |
| 25 | `ci-read` | `gh run view <run id> --json conclusion,headSha,status,workflowName` | the pushed run (may be deferred) |
| 26 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (`--timeout 900`, alone) | script tests, part a |
| 27 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (`--timeout 900`, alone) | script tests, part b |
| 28 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (`--timeout 900`, alone) | script tests, part c |
| 29 | `docs` | `python3 scripts/validate_docs.py` | documents valid |
| 30 | `autocreator` | `python3 scripts/validate_autocreator.py` | steering documents agree |
| 31 | `catalog` | `python3 scripts/build_catalog.py --check` (last) | catalog hash current |
| 32 | `ci-mirror-g` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhaseGarden\|MoireObservatory'` | group g time, added by A39: 150 s |

Notes. Reruns at implement take their own names with the same argv (`build-r2`, `recompile-measure-r2`,
`oracle-measure-r2`, `load-measure-r2`, `host-core-a2`, …). The two RECORD runs skip the pin-set suite, which fails by
design while a pin reads "RECORD", and print the digest through the non-failing RECORD helper, never `checkPin`; so
both exit 0. The probe filter names the suite, so `probe` also runs `writeCurriculum`, which returns at once without
`VC_WRITE_CURRICULUM=1`. `recompile-measure` and `oracle-measure` run with `--no-parallel`: their seconds are serial,
the figure the 10 s rule bounds; the parallel figures are read in `host-core` against 30 s. `ci-read` finds the run
with `gh run list`; `gh run watch` only on a run already `in_progress`. No `reference-1`/`reference-2` (no VisualCore
change). 31 planned rows, 28 to run and 3 conditional (`ci-mirror-e`, `ci-mirror-c-r2`, `ci-mirror-new`, only when the
move rule fires); row 32 was added at reconcile and takes the place of rows 21 … 24. `load-measure` runs alone; its
exit code proves only that the resource loads, so its tick quotes the printed seconds against 1.0 s.

## Probe lines (research D8)

- `PROBE band <b> mode ci|full part <x>…<y> attempts <a> accepted <n> rejections <reason>=<count>… moves
  <m>=<count>… rounds <r>=<count>… locks <l>=<count>… seconds <t>` and `PROBE band <b> model …` (full mode).
- `PROBE recompile band <b> slots <x>…<y> authored <i,…|-> attempts <a> seconds <t>`.
- `PROBE oracle-seconds band <b> slots <x>…<y> proof <t>|- oracle <t>|-`; `PROBE oracle-explored-max <n> model <m>
  (band maximum) band <b> slots <x>…<y>`.
- `PROBE compile band <b> seconds <t> attempts <a> rejections <reason>=<count>… model attempts …` (write path).
- `PROBE tamper <check> checks <failing checks>: <name>`, 29 lines (the file cut in half prints none).
- `PROBE load seconds <t> entries <n>` (`load-measure`; judged by the lead against 1.0 s, never asserted).
- `PROBE curriculum-digest <hex>`; `PROBE curriculum-model-digest equal|differ`; `PROBE curriculum-line <index>
  <line>` (write path); `PROBE resource-bytes <n>`; `PROBE curriculum-band-medians …`.

Bands are printed 0-based. Seconds are printed, never asserted.

## Pre-mortem (the visual complexity of wave mathematics)

The players' difficulty is spatial interference: a star exists only where 2 … 4 line lattices coincide, and fringes
of a period-5 or -6 lattice on a 12 × 12 sky are hard to tell apart on a phone. The failure to imagine is a catalog
that is correct but unreadable on screen.

- **Near-twin settings.** A competitor that differs from the answer in one far stray reads the same on screen. Sign:
  a level whose `contrast` reason is `strays:` rather than `missing:`. Response: the contrast is stored per level so
  the scene gate can highlight the deciding point; the model's 100 contrasts are all `missing:` (out.txt entries).
- **Dense fine lattices.** Period 6 at rotation (2, 1) on 12 × 12 lights about 24 points per layer. Sign: `fine` and
  `wide` together (38 levels). Response: tags stored; the scene gate's quality tiers thin the drawn fringes, never the
  data.
- **Swift slower than estimated.** Sign: a `PROBE recompile` or `PROBE oracle-seconds` case over 10 s serial.
  Response: split by slot range before the table is fixed (A7, A9).
- **Digest differs from the model's `ab7c5836…`.** Sign: `PROBE curriculum-model-digest differ`; `pin-set` fails even
  if two host runs agree. Response: find the first differing entry by index; fix the Swift draw order, never the model.
- **Group c over 459 s.** Sign: `ci-mirror-c` at 459 s or more, or stopped at 540 s. Response: move `MoireObservatory`
  to group e, or to the next free letter read then (A11).
- **A RECORD pin committed.** Sign: `pin-set` fails. Response: `pin`, then `pin-set`, then `host-core-r3`,
  which holds the pin-set suite again.
- **Simulator stall under ~/Documents.** Sign: "timed out while preparing to run tests". Response: the export (A13);
  `sample` the simulator's xctest process before any retry.
- **CI type-check timeouts on test literals.** Sign: `type-check-scan` warns. Response: loops and typed literals.

## Open points for the lead (each with a recommendation; all ruled, see below)

- **O1 — moves narrowed in bands 3 … 5 (A4).** Recommend: accept 4, 5, 6 and medians 2, 3, 4, 5, 6; record the
  SC-R03G2203-006 proposal change at analyze. Alternative: single-valued moves 1 … 5 per band (medians 1 … 5, no
  variety in bands 1 and 2).
- **O2 — plain oracles (A8).** Recommend: `PlainBits` on all 100 with `IndependentSky` as its reference on the 40
  levels of at most 1,024 settings and on the anchored settings of every level; amend FR-R03G2203-006 / SC-002's
  wording at analyze. Alternative: the literal `IndependentSky` oracles on all 100 (about 1,000 s CPU; a separate CI
  group of its own).
- **O3 — `certify` on bands 4 and 5 (A9).** Recommend: all 100 in measured ranges (FR-006 as written), accepting the
  likely group-e move. Alternative: `certify` on the 10 authored and the levels of at most 20,000 explored states
  (69 of 100), the rest covered by `PlainBits`.
- **O4 — band 4's most locks.** Recommend: keep 1 as specified (identical catalog either way; research D4).
- **O5 — veils and `sparse` (A3).** Recommend: accept both (without veils band 2 cannot teach `veil`); record in the
  spec's FR-004 and §Edge Cases at analyze.
- **O6 — export of the ANGLE binaries (A13).** Recommend: copy the two xcframeworks into the export; if the export
  build fails for another missing path, fall back to the repository runs and record why.
- **O7 — mo-001's note.** Recommend: "Turn a lattice until its lines cross on every marked star." (four targets).

**Ruled by the lead (2026-12-26):** O1 … O5 and O7 accepted as recommended; the checklist step writes them into the
spec. O6 settled: an ExperiencesRound03 export with the ANGLE frameworks APFS-cloned in builds and tests on iOS 27.2.
The iOS 26.5 row (`core-26-x`) moves to X-R03-G22 (owner's faster-gates rule). The decoder's per-entry re-checks are
measured at implement (`load()` over all 100 entries, host debug build, run-check `load-measure`); above 1.0 s they
move into the host tests and the decoder keeps its structural checks only, because `load()` runs while a player
waits. (Checklist F7: these re-checks hold no solve; `MoireObservatoryReplay.verify` replays without searching and the
contrast is a scan of at most 48 judgements, as Phase Garden's decoder does it.) The checklist step wrote these
rulings into the spec on 2026-12-26.

**Ruled by the lead at analyze (2026-12-26):** P1 … P14 of tasks.md (§Analyze amendments there). They supersede the
sentence above on the load budget: above 1.0 s only the geometry key moves into a host test; the contrast costs one
judgement a level and `verify` one replay, so both stay in the decoder. A scratch decoder took about 0.11 s of CPU.

## Measured against predicted (filled at reconcile, 2026-12-26)

Every named check has exit code 0. "after <check>" marks a value whose check has no record yet.

| Quantity | Predicted (model or estimate) | Measured (run-check) |
|---|---|---|
| Catalog digest | `ab7c5836…` (model) | `ab7c5836…`, model comparison "equal" (`resource-write`, `host-core`, `host-core-r2`, `pin`, `host-core-r3`) |
| Attempts per band | 65, 117, 131, 138, 585 (model) | 65, 117, 131, 138, 585; every rejection count equal (`resource-write`) |
| Grounding (1,000 attempts) | accepted 275, 164, 146, 75, 38 (model) | 275, 164, 146, 75, 38; rejections, moves, rounds and locks equal (`probe-full`) |
| Band medians (all 20) | 2, 3, 4, 5, 6 (model) | 2, 3, 4, 5, 6 (`pin`, `host-core-r3`) |
| Most settings / explored | 76,800 / 76,800 (model) | explored 76,800 (`oracle-measure`); no log prints the most settings |
| Whole compile, Swift serial | 2 … 10 s (estimate, research D7) | 2.6 s: bands 0.06, 0.30, 0.11, 0.39, 1.70 s (`resource-write`) |
| Oracle bands 4 + 5, serial | 40 … 130 s, mostly `certify` (estimate, research D6) | 84.3 s: band 4 28.8 s in 8 cases, band 5 55.5 s in 11; longest case 7.634 s (`oracle-measure`) |
| Resource bytes | 60 … 80 KB (estimate) | 78,929 bytes (`resource-write`) |
| `load()`, 100 entries, serial debug | budget 1.0 s; about 0.11 s of CPU in a scratch decoder (analyze) | 0.102 s (`load-measure`) |
| Moire declarations | 146 before (model count) | 146 before (`documented-decls-before`), 221 after, 0 undocumented (`documented-decls`) |
| Group c mirror | 455 … 570 s (estimate) | 454.5 s, without Time-Lock Labyrinth and with Phase Garden's scene suites (`R03-G20-04.ci-mirror-c-r2`) |
| Group g mirror | no prediction | 150 s |
| Longest recompile case, serial | at most 10 s (limit) | 1.867 s, band 5 (`recompile-measure`) |
| Whole target, parallel | cases under 30 s (limit) | 175 tests in 14 suites in 27.3 s (`host-core-r3`); longest printed oracle case 21.8 s (`host-core-r2`) |
| VisualCore declarations | unchanged by this gate | 6,571, equal to the committed baseline (`api-baseline`) |
| Slow expressions | none | none; 24 files compiled again after their objects were removed (`type-check-scan-r2`) |
| Round-three curricula | all pass | 25 suites, 616 tests, 0 failures, 391 s (`round03-curricula`) |
| iOS 27.2 | 175 tests, digest equal | 175 tests in 14 suites, 35.9 s, digest `ab7c5836…` equal to the pin (`core-27-x`) |

## Complexity Tracking

No constitution violation; nothing to justify.
