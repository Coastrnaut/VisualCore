# Implementation Plan: R03-G20-04 — Time-Lock Labyrinth: procedural geometry scene compiler

**Branch**: `main` (owner rule) | **Date**: 2026-12-26 | **Spec**: [spec.md](spec.md)
**Input**: the clarified spec (12 FR, 8 SC, clarify Q1 … Q4), the archived plan prompt with its canonical overrides,
the executed plans of R03-G19-04 and R03-G18-04, the specify model (rerun byte-equal), the plan model `derive.py` and
the analyze model `probe.py`, all in `.autonomy/private/lead-scripts/g2004/` (private to the lead, not in the
repository).

**Canonical override notes** (from the prompt): the scene compiler is part of an experience inside the single
VisualCore app; no app target, bundle identifier, scheme, store listing or XcodeGen target is added; premium access
stays with the shared purchase controller; device testing waits for ImplementationLock-100; identifiers are
FR-R03G2004-###, SC-R03G2004-### and T-R03G2004-###.

## Summary

The compiler turns (level, patterns, tick, tier) of Time-Lock Labyrinth into a snapshot of 10 … 25 closed parts: the
grid on the floor (`LatticeLayout`), the run stacked above it one layer per tick (the traveler's path of sphere and
box echoes, each sentinel's sweep of glyph prisms), doors with dials at the shown tick, the bodies, a cursor and the
verdict of `physicalJudge`. Records state every integer truth; the digest is equal on the host and iOS 27.2 here, and on
iOS 26.5 at X-R03-G20. The traveler's echo stack is the same shape as Pendulum Timeglass's echoes, so it uses the shared
builder `Mesh.beads(at:shapes:)`, and its dial pointers use `SpokeLayout.point`; R03-G21-04 lifted both (`f622e65c3`)
and this gate adopts them.
An iOS-only `TimeLockLabyrinthGeometryDrawing` draws the snapshot through the shared `PartMeshDrawing`, and five GL
stills on iOS 27.2 prove the geometry.

Predictions (specify model, digest `60725005…`, and plan model, derived digest `32a7a4cd…`). The installed compiler
reproduces them: the 343 probe lines of `probe-r2`, the three host scene runs and `sim-27` equal `probe.py`'s, and the
scene tests assert the counts. Measured values are in research §Measurements.

| Quantity | Value |
|---|---|
| 800 focus scenes, vertices per row 0 … 3 | 1,490,489 / 1,086,721 / 984,541 / 705,261 |
| parts per scene | 10 … 21 (curriculum), 25 (rules bound); 186 of 200 scenes have a verdict |
| largest / least focus scene (row 0) | tl-087 target t27, 15,438 v, 21 parts / tl-010 start t3, 2,934 v; largest at rows 1 and 3 tl-098 target, 11,407 and 7,761 v |
| records digest (200 records texts) | `5cf6284cc9bd70d40ed7bc4478a1d520c163c3fde8a7fbdaaa33e432506afad0` |
| counts digest (kinds and counts per row) | `22d827fb2776a10fd029c511727dafd6ac8a42753fe24f3e3f52876ffedbce5c` |
| 2,930 tick scenes at tier 3 | all fit; largest 7,761 vertices |
| rules bound rows 0 … 3 | 37,003 / 30,191 / 27,604 / 23,000 vertices, 25 parts, largest part 8,712 |
| cache | 2,151 keys per row over 462 witness settings, at most 45 per level (tl-097), 8,604 over four rows |
| witness steps | 362: dial 362, path 285, verdict 244, traveler 122, door 109, nothing else |
| still scenes (target, row 0) | tl-001 11 p 3,815 v r 3.7523; tl-021 13 p 5,542 v r 5.3871; tl-041 13 p 6,005 v r 5.7700; tl-061 17 p 10,104 v r 5.4608; tl-081 19 p 11,907 v r 6.3190 |
| bead stacks through the shared builder | 200 Time-Lock paths and 1,888 Pendulum Timeglass echo parts equal their counts |
| refusals | 1,100 mutations: 175 boards, 200 `gates`, 675 `gate k`, 50 `locked k`, 0 disagreements with `isBoard` |

## Technical Context

**Language/Version**: Swift 6 (strict concurrency), Swift Testing; Python 3 model (stdlib only).
**Primary Dependencies**: `TimeLockLabyrinthCore` (R03-G20-01 … 03), `VisualCoreScenes` (`LatticeLayout`,
`Mesh.flatPrism`, `Mesh.band`, `Mesh.sphere`, `Mesh.capsule`, `Mesh.bevelledBox`, `Mesh.sectorRing`, `Mesh.dialMark`,
`MeshOutline.glyphShape`, `Mesh.merged`, `MeshValidation`, `MeshDigest`, `MeshBounds`, `SceneMeshBuild`,
`SceneRowPlan`, `SphereFraming`, `ProjectedCoverage`, `MeshCache`, `Mesh.beads`, `SpokeLayout`, `BatchPlanner`,
`FamilyBudget` of `.temporalPuzzles`), `VisualCoreSimulation` (`CurriculumText`), `VisualCoreMath` (`StableHash`,
`Vec3`, `BodyContact`, `OrbitCamera`), iOS only `VisualCoreRendering` (`PartMeshDrawing`, `RenderHost.renderOffscreen`,
`StillImageEncoder`).
**Storage**: none (the curriculum resource of R03-G20-03 is read only).
**Testing**: host `swift test` (ExperiencesRound03 and VisualCore), simulator `scripts/xcodebuild_package.py` on
`sim-27.2` from an export outside ~/Documents (`sim-26.5` at X-R03-G20); no reference regression
(no VisualCore change here).
**Target Platform**: iOS 26.5 and 27.x; macOS host for pure tests.
**Project Type**: Swift packages inside the single app.
**Performance Goals**: tl-087 target at tier 0 under 50 ms on the host (printed); every scene within its tier budget.
**Constraints**: integer truth; deterministic IEEE 754; no Dictionary/Set order in records; 540 s per run, 432 s
warning, 459 s CI move; no test over 30 s except a recorded wait on a shared `static let`.
**Scale/Scope**: 100 levels, 2 pattern sets, 4 tiers (800 scenes), 2,930 tick scenes, 462 witness settings, 362 steps.

Memory budget: a snapshot holds at most the rules bound, 37,003 vertices and 39,168 triangles at row 0: 2,838,208 CPU
bytes (the spec's 64 per vertex and 12 per triangle), 1,654,112 bytes by `MeshCache.byteSize` (32 per vertex, 4 per
index) and 1,358,088 bytes as uploaded by `MeshRenderer` (24 per vertex, 4 per index). The cache holds at most 180
entries of at most 76,864 bytes over a witness replay (13,835,520 < 32 MiB); the rules' largest cached part is the
121-sphere path, 230,384 bytes. GPU copies are one context generation of `PartMeshDrawing`, released on memory warning
or context loss.

## Constitution Check

| Principle (constitution 2.0.0) | Status |
|---|---|
| I Proven renderer only | pass: `PartMeshDrawing` on the OpenGL ES → ANGLE → Metal path; no second renderer, no new EGL or GL entry point |
| II App-neutral public API | pass: nothing public is added to VisualCore; the adopted `Mesh.beads`, `BeadShape` and `SpokeLayout` carry no game term; game types stay in `ExperiencesRound03`; no ProjectM type; the owning module of each component is in §Project Structure |
| II-a Preserve the reference | pass: no submodule edit and no VisualCore change; R03-G21-04 ran the seven-step regression after the lift |
| III GPU lifecycle and threads | pass: compiler and cache hold no GL object; `PartMeshDrawing` owns one context generation; `LabyrinthSceneCache` is used from one thread and is not `Sendable` |
| IV Host-testable, test-first | pass: the scene is pure Swift under `swift test`; the drawing is checked by pixel readback; tests are written with the pins as `RECORD` |
| V Implementation before devices | pass: no device run; the still tests are the prepared automation |
| VI Evidence over assertion | pass: run-checks only; scratch numbers are cross-checks; simulator results are never device evidence |
| VII Native, accessible UI | pass: no control here; every state is told by shape, height, count or place, never by colour alone |
| VIII Public APIs, privacy | pass: no private API, permission or network request |
| IX Bounded untrusted input | pass: tier, tick and board checked first in a fixed order; at most 25 parts, 121 echoes per stack, 8 sectors per dial |
| X Licensing and provenance | pass: every mesh comes from the level's numbers and repository code; no asset or third-party code |
| XI One app, stable identity | pass: package targets only; no app target, scheme, bundle or listing; ids and namespaces of R03-G20 unchanged |
| XII One purchase, no advertising | pass: no purchase, ad or tracking code; entitlement stays with the shared purchase controller at integration |
| XIII Code-driven visuals | pass: procedural meshes only; no asset, no new GLSL |

No violation; Complexity Tracking is empty.

## Project Structure

### Documentation (this feature)

```text
specs/r03-g20-04-procedural-geometry-scene-compiler/
├── spec.md  plan.md  research.md  data-model.md  quickstart.md  tasks.md (tasks step)
├── contracts/scene.md  contracts/beads.md
└── checklists/requirements.md  checklists/scene.md
```

The models (run_all.py, tlrules.py, tlfixtures.py, tlscene.py, derive.py, probe.py with probe.txt, pt/) stay in
`.autonomy/private/lead-scripts/g2004/`.

### Source Code (repository root)

```text
Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthScene.swift            new
Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthSceneCompiler.swift    new
Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthSceneTests.swift  new (+ PinSet suite)
Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthSceneFixtures.swift new (test helpers)
Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthSceneProbeTests.swift new
Packages/ExperiencesRound03/TimeLockLabyrinth/Experience/TimeLockLabyrinthGeometryDrawing.swift new (iOS)
Packages/ExperiencesRound03/TimeLockLabyrinth/ExperienceTests/TimeLockLabyrinthStillTests.swift new (iOS)
Packages/ExperiencesRound03/Package.swift                                           4 targets, 2 products
docs/apps/time-lock-labyrinth/stills/ios27/tl-{001,021,041,061,081}.png + SHA256SUMS
.github/workflows/ci.yml  README.md  docs/automatedtesting.md
```

## Architecture and data flow

```text
TimeLockLabyrinthLevel + LabyrinthPatterns + tick + tier
   │ validate: tier → tick → isBoard order (gates, gate k, locked k)      → TimeLockLabyrinthSceneError(r3-g20.scene)
   ▼
TimeLockLabyrinthRun.readout(level, patterns)  ─ ticks: routeIndex, cells, waited, contact
TimeLockLabyrinthRun.physicalJudge / judge / readoutHash
   ▼
SceneRowPlan.firstFitting(tier, FamilyBudget.temporalPuzzles)   (row r ≥ tier; .budget past row 3)
   ▼ for row r
level-only parts (row) ──► ground, route, corridors, sweep j            (cached per row, read by key only)
keyed parts (MeshCache) ─► door k (open bit), dial k (pattern), path (all bits), traveler (route index),
                           sentinel j (offset)
per snapshot ───────────► cursor, verdict
   ▼
SceneMeshBuild.closed → MeshValidation.validate(requireClosed:) → MeshDigest → records
   ▼
LabyrinthSceneSnapshot (parts, records, readout, judgement, tick, tier, row, counts, bounds, digest)
   ▼ iOS only
TimeLockLabyrinthGeometryDrawing (RenderScene) → PartMeshDrawing (GPU copies per context generation)
```

The checked patterns are a board, so the core's internal `normalized` would change nothing; the scene never calls it. A
sentinel's offset at a tick is the index of its readout cell in `level.corridor(j)` minus its amplitude.

Call flow of one toggle: the play (R03-G20-01) applies the toggle → new patterns → `LabyrinthSceneCache.snapshot`
rebuilds at most door k, dial k, the path and the traveler (keys changed) plus cursor and verdict; a new tick rebuilds
only doors, traveler and sentinels whose keys changed.

## Package dependency graph

```text
VisualCoreMath ◄── VisualCoreSimulation ◄── VisualCoreScenes
      ▲                    ▲                      ▲
      └──── TimeLockLabyrinthCore ◄── TimeLockLabyrinthScene ◄── TimeLockLabyrinthExperience ──► VisualCoreRendering
                                           ▲                                 ▲                       (iOS only)
                         TimeLockLabyrinthSceneTests          TimeLockLabyrinthExperienceTests
```

No cycle; `TimeLockLabyrinthScene` builds on macOS and iOS; the experience is empty on macOS (Rendering is iOS-only).

## Decisions (ADR summary)

D0 adopt `Mesh.beads` and `SpokeLayout` from R03-G21-04; D1 targets; D2 layout and parts; D3 records and
digest; D4 focus tick; D5 detail rows and budget; D6 cache; D7 errors; D8 simulator runs from an export; D9 CI group
e; D10 the dial pointer; D11 compile time printed; D12 probe. Details and rejected alternatives in
[research.md](research.md).

## Swift boundary and fail-closed paths

- Public API (contract [scene.md](contracts/scene.md) §3): `TimeLockLabyrinthSceneCompiler.compile(_:patterns:tick:
  tier:)`, `focusTick(_:_:)`, `cellCentre(_:_:y:)`, `tickY(_:)`, `camera(_:)`, `timeBase`, `tickPitch`;
  `LabyrinthSceneCache(level:)` with `snapshot(patterns:tick:tier:)`; the snapshot, part, records and detail types;
  `TimeLockLabyrinthSceneError`. Internal (`@testable`): contract §3 "Internal seams".
- Fail-closed: every check runs before any build; any `MeshError` from a builder or `Mesh.merged` becomes
  `.mesh(part:reason:)` and nothing is returned; `.budget(tier:vertices:)` only past row 3 (the cases `SceneMeshFailure`
  and `SceneBudgetFailure` require); the drawing reports `failureReason` and draws nothing on a failed
  upload (PartMeshDrawing). No GLSL boundary is added: the shared mesh program's uniforms (model-view-projection,
  normal matrix, colour) are set by `PartMeshDrawing`; the experience passes `Vec4` colours per role only.

## Context lifecycle and CPU / renderer isolation

The compiler and cache hold no GL object and no UIKit type. `TimeLockLabyrinthGeometryDrawing` (a `RenderScene`) keeps
the latest snapshot; `setup` uploads through `PartMeshDrawing`, `teardown` and `releaseGPU()` free the context
generation's copies; a memory warning or context loss rebuilds from the CPU snapshot (`releaseAndRebuild` still test).

## Numeric stability

Positions are integers scaled by fixed constants (cells at integer offsets around the grid centre, y = 1.60 + 0.25 t);
no float decides a record. The smallest gaps between merged shapes are 0.01 (badge and tag over their tops), larger
than the weld tolerance of `MeshValidation`; shared builders are deterministic IEEE 754 (bit-equal on the host and
iOS 27.2 by the pinned digests, on iOS 26.5 at X-R03-G20).

## Fixtures

Swift literals only (the R03-G20-01 fixtures `fxSmall`, `cxSwap`, `cxAfter`, `locked`, `wide` and the curriculum):
fx-small start t17 16 parts 9,397 / 11,192 at row 0 (stranded); solution `0001|1000|0010` t15 17 parts; cx-swap t3
11 parts (impossible level); cx-after `001` t7; wide t120 24 parts 32,879 v (stranded). Every count equals the model;
no fixture file, no random generator, no wall-clock assertion, loops instead of nested literals (CI type-check rule).

## Pre-mortem: Temporal puzzles visual complexity

*It is 2027 and the scene failed.* Most likely cause: the time stack of tl-081 or wide levels became an unreadable
column (2 … 6 stacks of up to 121 layers, sub-pixel sweep prisms of 0.8 px at 256 px), so a still passed coverage but
the player could not tell a waited tick from a moved one. Mitigations here: the box / sphere distinction is shape,
not colour (FR-005); echoes 2.6 … 5.4 px in every still; sweeps are glyph prisms (identity by shape); the cursor
marks the tick across the stack; coverage compares GL and CPU projections of the same meshes, so a sub-pixel shape
counts alike on both sides. Left to R03-G20-05 (to be named in its spec): ghost translucency of far ticks, the tick
interpolation, emission and the door pulse. In the five stills of iOS 27.2 coverage was 1.0 and stray 0.0. Early
warning: if any still has under 95 % coverage within 1 px, the lead widens the camera margin in `SphereFraming` use
(not a builder) before recording.

## Game identity

Time-Lock Labyrinth reads top-down as a grid of stepping stones with doors and dials; time rises above it. Pendulum
Timeglass reads as a line with hanging bobs and echoes in depth (z). They share the echo builder but not the layout
or the part kinds.

## Host SwiftPM commands, simulator matrix and device automation

- Host: `swift test --package-path Packages/VisualCore --filter 'MeshBeadsTests|SpokeLayoutTests|MeshDialMarkTests'`;
  `--package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneProbeTests`; `--filter
  TimeLockLabyrinthSceneTests` (with `--skip TimeLockLabyrinthPinSetTests` before the pins).
- The filter selects the whole test target `TimeLockLabyrinthSceneTests` (scene suite, pin set, probe). The 800-scene
  sweep, the 2,930-tick sweep, the step rows, the cache walk and the five fixture scenes are `static let`s compiled
  once per process. In `probe-r2` they took 23.9, 10.4, 7.0, 15.1 and 3.1 s, up to 62 s in the full runs (research
  §Measurements).
- Time against 540 s, as recorded (`elapsed_seconds`): `host-scene` 110.3 s, `host-scene-a2` 136.9 s, `host-scene-r2`
  115.2 s, `probe-r2` 90.1 s, `host-shared` 5.2 s, `sim-27` 116.7 s; none reached 432 s, so no run was split.
  Pendulum Timeglass's scene run, the pattern, took 104.8 s (R03-G19-04 `host-scene-r4`) and 192.1 s beside
  other work (`R03-G21-04.pt-unchanged`), so the machine is kept free for these rows. A run above
  432 s is split by suite (`--skip 'TimeLockLabyrinthPinSetTests|TimeLockLabyrinthSceneProbeTests'`).
- Logged counts, as printed: `host-shared` 11 tests in 2 suites (4 bead, 3 spoke; the four dial-mark tests are free
  functions); `host-scene` 36 in 2 (34 scene, 2 probe), `host-scene-r2` 37 in 3,
  `pin-set` 1 in 1, `probe-r2` 2 in 1, `sim-27` 37 in 3 and 3 in 1, `stills-27` 3 in 1 (contracts/scene.md §6).
- Simulator: `sim-27.2` only, from the export (D8; iOS 26.5 at X-R03-G20); `--only-testing
  TimeLockLabyrinthSceneTests TimeLockLabyrinthExperienceTests`; `VC_RUN_AUDITS` unset; run-check `--timeout 540`
  (R03-G19-04: 147.8 s on iOS 27.2).
- Device automation (prepared, disabled): no device task. Frame time and memory of tl-087 on D1 → D2 → D3 belong to the
  device campaign after `python3 scripts/migration_ledger.py guard-device` passes; the still tests are the automation
  a device run would reuse (`--only-testing TimeLockLabyrinthExperienceTests/TimeLockLabyrinthStillTests`).

## Run-checks

Every check: `python3 scripts/migration_ledger.py run-check --gate R03-G20-04 --name <name> [--timeout S] -- <argv>`,
with exactly this argv (relative paths, no shell, no pipe, no `python3 -c`). A check whose argv does not start with
`timeout 540` takes run-check's `--timeout 540`, except `script-tests-a/b/c` (`--timeout 900`). The base of
rows 1, 3 and 35 is `f622e65c3` (the lift; nothing later touches their paths at `e7816844f`); base rule: just before
each of them, `git log -1 --format=%h f622e65c3..HEAD -- <the row's paths>` is read and a printed commit replaces the
base and is named in the tick. Reruns take the next free `-rN`; the RECORD runs are `host-scene`, `host-scene-a2`, then
`-a3` …; phase-1 probe reruns `probe-a2` …. `<export>` is the relative path
of §Simulator route, written out in each attested argv. **31 run-checks** (rows 1 … 4, 13 … 31, 35 … 42), plus row 43
(conditional) with its two reruns if the CI group splits. Rows 5 … 12 and 32 … 34 belonged to the lift and are not used;
R03-G21-04's records cover them (`documented-api`, `api`, `type-check-scan-vc`, `pt-unchanged`, `pt-pins`,
`pt-forwards`, `pt-no-spoke-copy`, `documented-decls-pt`, `host-visualcore-scenes`, `reference-1`, `reference-2-x`).
Every iOS 26.5 run of this game (scene digests, stills) and the comparison between the runtimes are X-R03-G20's (owner's
faster-gates rule).

| # | Name | Argv | Proves |
|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat f622e65c3 -- Packages/ExperiencesRound03/TimeLockLabyrinth Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement+Beads.swift Packages/VisualCore/Sources/VisualCoreScenes/SpokeLayout.swift Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement+DialMark.swift` | clean start; the adopted files are as lifted |
| 2 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/TimeLockLabyrinth --baseline .build/r03g2004-tl-api-before.txt --update` | 223 declarations, 0 undocumented |
| 3 | `tl-core-unchanged` | `git diff --exit-code --stat f622e65c3 -- Packages/ExperiencesRound03/TimeLockLabyrinth/Core Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests` | kernel untouched (again as `tl-core-unchanged-r2` before the seal) |
| 4 | `host-shared` | `timeout 540 swift test --package-path Packages/VisualCore --filter 'MeshBeadsTests\|SpokeLayoutTests\|MeshDialMarkTests'` | the adopted builders at this gate's commit (D0): 11 tests, 4 bead, 3 spoke and 4 dial-mark |
| 13 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneProbeTests` | pieces, rules bound (phase 1) |
| 14 | `build-scene` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | scene installs |
| 15 | `host-scene` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneTests --skip TimeLockLabyrinthPinSetTests` | SC-001 … 005, 007 |
| 16 | `host-scene-a2` | as `host-scene` | agreeing RECORD digests |
| 17 | `host-scene-r2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneTests` | pins hold |
| 18 | `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthPinSetTests` | no RECORD |
| 19 | `probe-r2` | as `probe` (phase 2, through the compiler) | 343 promised lines, equal to `probe.txt` (contract §5) |
| 20 | `build-experience` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | experience installs (macOS, empty) |
| 21 | `build-experience-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` | the scene and the experience compile for iOS from the export (D8) |
| 22 | `sim-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing TimeLockLabyrinthSceneTests TimeLockLabyrinthExperienceTests --result-name r03g2004-sim-27` | SC-005, 006 on iOS 27.2 (`TEST_RUNNER_VC_WRITE_STILLS` unset: nothing is written); prints the five `PROBE still` hashes |
| 23 | `stills-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing TimeLockLabyrinthExperienceTests/TimeLockLabyrinthStillTests --result-name r03g2004-stills-27` (`TEST_RUNNER_VC_WRITE_STILLS` exported in the shell, for this row only, as the absolute path of the export's `docs/apps/time-lock-labyrinth/stills/ios27`) | five PNGs whose hashes equal row 22's |
| 24 | `stills-copy-equal` | `python3 scripts/compare_stills.py --a docs/apps/time-lock-labyrinth/stills/ios27 --b <export>/docs/apps/time-lock-labyrinth/stills/ios27 --limit 0` (after the lead copies the PNGs and writes `SHA256SUMS`) | the committed PNGs equal the written ones and their `SHA256SUMS`; `--dir` needs both runtimes and is X-R03-G20's |
| 25 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/TimeLockLabyrinth --baseline .build/r03g2004-tl-api.txt --update` | 292 declarations (223 at T-001, +69: Scene 58, Experience 11; contracts/scene.md §3, §4), 0 undocumented |
| 26 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow literal |
| 27 | `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneTests.probeCompileTimeOfTheLargestLevel` | SC-008: the tick compares the printed time with 50 ms; above it is a recorded finding, not a failed test |
| 28 | `ci-mirror-e` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PendulumTimeglass\|TimeLockLabyrinth'` | group e ≤ 432 s (estimate 280 … 380 s alone); its `PendulumTimeglassSceneTests` hold the five pins (SC-007) |
| 29 | `ci-mirror-c-r2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|WavefrontWeaver\|PhaseGarden\|MoireObservatory'` (re-read ci.yml:316 at the move commit) | group c ≤ 432 s without Time-Lock (about 360 s); the second group c measurement of R03-G20 after R03-G20-03's `ci-mirror-c` |
| 30 | `tl-in-group-e` | `git grep --no-index -n -F -e "filter: 'PendulumTimeglass\|TimeLockLabyrinth'" -- .github/workflows/ci.yml` (one literal argument; the table escapes the bar) | the move is committed |
| 31 | `tl-not-in-group-c` | `git grep --no-index -L -E -e "filter: 'PhasePrism.*TimeLockLabyrinth" -- .github/workflows/ci.yml` | group c no longer names it (exit 0: file listed) |
| 35 | `tl-core-unchanged-r2` | as row 3 | before the seal |
| 36 | `docs` | `python3 scripts/validate_docs.py` | documents |
| 37 | `script-tests-a` | `--timeout 900`; `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (run alone) | tools |
| 38 | `script-tests-b` | `--timeout 900`; `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (run alone) | tools |
| 39 | `script-tests-c` | `--timeout 900`; `python3 scripts/test_scripts.py -k 'tool_tests_*'` (run alone) | tools |
| 40 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | CI state (may be deferred by the owner ruling of 2026-12-26 and stated honestly in the tick) |
| 41 | `prepush` | `python3 scripts/prepush_scan.py` | outgoing commits clean (attested once, at the first push that carries an export path; before every other push a plain command) |
| 42 | `catalog` | `python3 scripts/build_catalog.py --check` (last, after any `planning_index.py build`) | catalog |
| 43 | `ci-mirror-g` (conditional; the letter is the next free one in ci.yml at that commit, f being Color Vaults') | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'TimeLockLabyrinth'` | only if `ci-mirror-e` passes 459 s: the new group (clarify Q1) and `ci-mirror-e-r2` with `'PendulumTimeglass'`; `tl-in-group-e-r2` then greps the new group's filter line |

Shell steps that are not run-checks (named in ticks) are those of §Simulator route, the models and the
comparison of the probe log with `probe.txt`.

API baseline: N at T-001, +0 by this gate (6,560 at analyze). Time-Lock Labyrinth: 223 at T-001, +69.

**Carried forward to X-R03-G20:** the scene suites on iOS 26.5 with the five pinned scene digests unchanged, the still
suite on iOS 26.5 (coverage at least 95 %, stray at most 2 %), its five PNGs and `SHA256SUMS` in
`docs/apps/time-lock-labyrinth/stills/ios26`, and the comparison of the runtimes
(`compare_stills.py --dir docs/apps/time-lock-labyrinth/stills`, 2/255). A digest that differs is traced, never pinned
per platform.

## Simulator route

`<export>` is the relative path from the repository root to a `git archive HEAD` export outside ~/Documents. The real
path stands only in each attested argv, never in these documents. The route is settled (lead, 2026-12-26): an
`ExperiencesRound03` export with APFS-cloned ANGLE frameworks built and passed 61 tests on iOS 27.2.

1. Commit the sources and tests first; the export is of HEAD. The tick names the exported commit.
2. Replace the export: remove the old folder and extract `git archive HEAD` into it.
3. `mkdir -p <export>/External/projectm-ios/Build`, then `cp -c -R External/projectm-ios/Build/ANGLEFrameworks
   <export>/External/projectm-ios/Build/`. Never a symbolic link into ~/Documents.
4. Rows 21 and 22 with `TEST_RUNNER_VC_WRITE_STILLS` unset.
5. `mkdir -p` the export's `docs/apps/time-lock-labyrinth/stills/ios27`, export its absolute path as
   `TEST_RUNNER_VC_WRITE_STILLS` for row 23 only, then unset it.
6. Copy the five PNGs into the repository's folder, write `SHA256SUMS` with `shasum -a 256`, check that its values equal
   the `PROBE still` hashes of rows 22 and 23, and run row 24.

## Order of work

As executed (2026-12-26): scene `87294cf0d`, experience `450442e97`, export of `7a6141d6f`, stills `c0f022336`, CI move
`5063511ad`. So step 5 came after step 6, and the move was committed just before `ci-mirror-e` started; the rule that
binds is that the mirrors are read before the push (tasks A35).

Phase 0 (lead): plan commit; tasks, analyze (skills). The builders are adopted (D0), so nothing waits for a lift.

1. Lead: `baseline`, `documented-decls-before`, `tl-core-unchanged`; the settled branch confirmed; the contract compile
   in the export (T-003); the agent briefs.
2. Lead: `host-shared`. Agent D: phase 1 of the probe. Lead: `Package.swift` with the scene test target only (a target
   needs its files), `probe` (pieces, rules bound).
3. Agents B … D in parallel (separate files): B `TimeLockLabyrinthScene.swift` + `TimeLockLabyrinthSceneCompiler.swift`;
   C `TimeLockLabyrinthSceneTests.swift` + `TimeLockLabyrinthSceneFixtures.swift` (tests first, pins `RECORD`);
   D phase 2 of the probe. Agent E: the drawing and the still tests, installed in step 6.
4. Lead: `Package.swift` with the scene target and product, the five files; `build-scene`, `host-scene`, `host-scene-a2`
   (RECORD agree), the five pins, `host-scene-r2`, `pin-set`, `probe-r2`; scene commit, not pushed yet.
5. Lead: `ci-mirror-e`, `ci-mirror-c-r2` on the scene tree; the ci.yml move (dated comment), its commit,
   `tl-in-group-e`, `tl-not-in-group-c` (and row 43 if needed); push of both commits.
6. Lead: `Package.swift` with the experience targets, agent E's two files; `build-experience`, commit, export,
   `build-experience-x`, `sim-27`, `stills-27`, copy, `stills-copy-equal`, commit of the PNGs, `prepush`, push.
7. Lead: `documented-decls`, `type-check-scan`, `compile-time`; README row, `docs/automatedtesting.md` entry, `docs`;
   script tests a, b, c alone; `ci-read`; converge (skill) until nothing is appended; `tl-core-unchanged-r2`;
   `planning_index.py build` if needed; `catalog` last; seal and record.

## Parallel work and ownership

| File | Owner |
|---|---|
| `TimeLockLabyrinthScene.swift`, `TimeLockLabyrinthSceneCompiler.swift` | agent B |
| `TimeLockLabyrinthSceneTests.swift`, `TimeLockLabyrinthSceneFixtures.swift` | agent C |
| `TimeLockLabyrinthSceneProbeTests.swift` | agent D |
| `TimeLockLabyrinthGeometryDrawing.swift`, `TimeLockLabyrinthStillTests.swift` | agent E |
| `Package.swift`, `ci.yml`, `README.md`, `docs/automatedtesting.md`, stills, `SHA256SUMS`, spec documents, ledger | lead |

Agents draft in scratch copies against the compiled contract (contract §3) and hand each file over; they do not build,
test, commit or push. The lead installs, builds and retests every result before ticking.

## Complexity Tracking

None.

## Open points and the lead's rulings

- **O1 Name of the shared stack.** **Ruled (2026-12-26):** `Mesh.beads(at:shapes:)` with `BeadShape`, for this gate and
  R03-G21-04, one contract (contracts/beads.md). R03-G21-04 implemented first and lifted it (`f622e65c3`); this gate
  adopts it.
- **O2 Export for the simulator runs.** **Settled (2026-12-26):** §Simulator route; `build-experience-x` stays as the
  first iOS compile of the new targets.
- **O3 Second Pendulum Timeglass loop.** **Ruled:** both loops forward, so that no copy remains; done by R03-G21-04
  (`0579eafa2`).
- **O4 `ci-mirror-c-r2`.** **Ruled:** the spec's name stays; the tick says that it is the run after the move.
- **O5 Paths in argvs.** **Ruled:** documents carry placeholders; only the attested argv carries the real relative
  path; `prepush_scan.py` runs after the first such record.
- **iOS 26.5.** **Ruled:** every iOS 26.5 row of this game and the comparison between the runtimes move to X-R03-G20.
- **O6 Dial pointer.** The cursor's pointer is (x + r sin θ, y, z − r cos θ), the expression of Pendulum Timeglass's
  pointer (PendulumTimeglassSceneCompiler.swift:359–364 before `0579eafa2`; now the call at :365). A private copy
  breaks CLAUDE.md rule 13. **Ruled (lead, 2026-12-26):** one shared function, lifted by whichever gate is first.
  R03-G21-04 lifted `SpokeLayout.point` and forwards Pendulum Timeglass's pointer to it; this gate calls it.
