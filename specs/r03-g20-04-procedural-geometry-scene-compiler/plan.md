# Implementation Plan: R03-G20-04 — Time-Lock Labyrinth: procedural geometry scene compiler

**Branch**: `main` (owner rule) | **Date**: 2026-12-26 | **Spec**: [spec.md](spec.md)
**Input**: the clarified spec (12 FR, 8 SC, clarify Q1 … Q4), the archived plan prompt with its canonical overrides,
the executed plans of R03-G19-04 and R03-G18-04, the specify model (rerun byte-equal) and the plan model
`model/derive.py`.

**Canonical override notes** (from the prompt): the scene compiler is part of an experience inside the single
VisualCore app; no app target, bundle identifier, scheme, store listing or XcodeGen target is added; premium access
stays with the shared purchase controller; device testing waits for ImplementationLock-100; identifiers are
FR-R03G2004-###, SC-R03G2004-### and T-R03G2004-###.

## Summary

The compiler turns (level, patterns, tick, tier) of Time-Lock Labyrinth into a snapshot of 10 … 25 closed parts: the
grid on the floor (`LatticeLayout`), the run stacked above it one layer per tick (the traveler's path of sphere and
box echoes, each sentinel's sweep of glyph prisms), doors with dials at the shown tick, the bodies, a cursor and the
verdict of `physicalJudge`. Records state every integer truth; the digest is equal on the host and both simulator
runtimes. The traveler's echo stack is the same shape as Pendulum Timeglass's echoes, so it becomes a shared builder
(`Mesh.echoStack`, branch A) unless R03-G21-04 lifts its bead builder first (branch B, adopt it). An iOS-only
`TimeLockLabyrinthGeometryDrawing` draws the snapshot through the shared `PartMeshDrawing`, and five GL stills per
runtime prove the geometry.

Predictions (specify model, digest `60725005…`, and plan model, derived digest `32a7a4cd…`; Swift scratch draft
agrees on every count and on the records digest):

| Quantity | Value |
|---|---|
| 800 focus scenes, vertices per row 0 … 3 | 1,490,489 / 1,086,721 / 984,541 / 705,261 |
| parts per scene | 10 … 21 (curriculum), 25 (rules bound); 186 of 200 scenes have a verdict |
| largest / least focus scene (row 0) | tl-087 target t27, 15,438 v, 21 parts / tl-010 start t3, 2,934 v |
| records digest (200 records texts) | `5cf6284cc9bd70d40ed7bc4478a1d520c163c3fde8a7fbdaaa33e432506afad0` |
| counts digest (kinds and counts per row) | `22d827fb2776a10fd029c511727dafd6ac8a42753fe24f3e3f52876ffedbce5c` |
| 2,930 tick scenes at tier 3 | all fit; largest 7,761 vertices |
| rules bound rows 0 … 3 | 37,003 / 30,191 / 27,604 / 23,000 vertices, 25 parts, largest part 8,712 |
| cache | 2,151 keys per row over 462 witness settings, at most 45 per level (tl-097), 8,604 over four rows |
| witness steps | 362: dial 362, path 285, verdict 244, traveler 122, door 109, nothing else |
| still scenes (target, row 0) | tl-001 11 p 3,815 v r 3.7523; tl-021 13 p 5,542 v r 5.3871; tl-041 13 p 6,005 v r 5.7700; tl-061 17 p 10,104 v r 5.4608; tl-081 19 p 11,907 v r 6.3190 |
| echo stacks through the lift | 200 Time-Lock paths and 1,888 Pendulum Timeglass echo parts equal their counts |
| refusals | 1,100 mutations: 175 boards, 200 `gates`, 675 `gate k`, 50 `locked k`, 0 disagreements with `isBoard` |

## Technical Context

**Language/Version**: Swift 6 (strict concurrency), Swift Testing; Python 3 model (stdlib only).
**Primary Dependencies**: `TimeLockLabyrinthCore` (R03-G20-01 … 03), `VisualCoreScenes` (`LatticeLayout`,
`Mesh.flatPrism`, `Mesh.band`, `Mesh.sphere`, `Mesh.capsule`, `Mesh.bevelledBox`, `Mesh.sectorRing`, `Mesh.dialMark`,
`MeshOutline.glyphShape`, `Mesh.merged`, `MeshValidation`, `MeshDigest`, `MeshBounds`, `SceneMeshBuild`,
`SceneRowPlan`, `SphereFraming`, `ProjectedCoverage`, `MeshCache`), `VisualCoreSimulation` (`BatchPlanner`,
`FamilyBudget.temporalPuzzles`, `BodyContact`, `ShuttleStep`), `VisualCoreMath` (`StableHash`, `Vec3`), iOS only
`VisualCoreRendering` (`PartMeshDrawing`, `RenderHost.renderOffscreen`, `StillImageEncoder`).
**Storage**: none (the curriculum resource of R03-G20-03 is read only).
**Testing**: host `swift test` (ExperiencesRound03 and VisualCore), simulator `scripts/xcodebuild_package.py` on
`sim-27.2` and `sim-26.5` from an export outside ~/Documents, the reference regression in two chunks (branch A).
**Target Platform**: iOS 26.5 and 27.x; macOS host for pure tests.
**Project Type**: Swift packages inside the single app.
**Performance Goals**: tl-087 target at tier 0 under 50 ms on the host (printed); every scene within its tier budget.
**Constraints**: integer truth; deterministic IEEE 754; no Dictionary/Set order in records; 540 s per run, 432 s
warning, 459 s CI move; no test over 30 s except a recorded wait on a shared `static let`.
**Scale/Scope**: 100 levels, 2 pattern sets, 4 tiers (800 scenes), 2,930 tick scenes, 462 witness settings, 362 steps.

Memory budget: a snapshot holds at most the rules bound, 37,003 vertices and 39,168 triangles at row 0: 2,838,208 CPU
bytes (the spec's 64 per vertex and 12 per triangle) and 1,358,088 GPU bytes by
`MeshCache.byteSize` (32 per vertex, 4 per index). The cache holds at most 180 entries of at most 76,864 bytes over a
witness replay (13,835,520 < 32 MiB); the rules' largest cached part is the 121-sphere path, 230,384 bytes. GPU copies
are one context generation of `PartMeshDrawing`, released on memory warning or context loss.

## Constitution Check

| Principle | Status |
|---|---|
| I Single app | pass: two package targets and their tests; no app target, scheme, bundle or store listing |
| II Launch scope | pass: R03-G20 is premium launch scope (R03-G01 … R04-G25); no reorder |
| III Money | pass: no purchase code; entitlement via the shared purchase controller at integration |
| IV No advertising | pass: no ad, tracking or network code (the app build's audits) |
| V Visuals are code | pass: meshes from level integers through shared builders; no asset, no new GLSL |
| VI One renderer | pass: `PartMeshDrawing` on the OpenGL ES → ANGLE → Metal path |
| VII Implementation before devices | pass: no device run; still tests are the prepared automation |
| VIII Owner-only actions | pass: none needed |
| IX Evidence | pass: run-checks only; scratch numbers are cross-checks; simulator ≠ device |
| X Completed work | pass: R03-G20-01 … 03 untouched (`tl-core-unchanged`); Pendulum Timeglass pins equal (branch A) |
| XI Git | pass: commits on `main` after each task, `prepush_scan.py` before every push |
| XII Boundaries | pass: no submodule or `Vendor/angle` edit; ProjectM out of the public API |
| XIII Reuse | pass: the echo stack lifted (A) or adopted (B); no copied builder (`no-echo-copy-pt`) |

No violation; Complexity Tracking is empty.

## Project Structure

### Documentation (this feature)

```text
specs/r03-g20-04-procedural-geometry-scene-compiler/
├── spec.md  plan.md  research.md  data-model.md  quickstart.md  tasks.md (tasks step)
├── contracts/scene.md  contracts/echo-stack.md
├── checklists/
└── model/ (run_all.py, tlrules.py, tlfixtures.py, tlscene.py, derive.py, pt/ptrules.py, pt/ptscene.py)
```

### Source Code (repository root)

```text
Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement+EchoStack.swift          [A] new (lift)
Packages/VisualCore/Tests/VisualCoreScenesTests/MeshEchoStackTests.swift            [A] new
Packages/VisualCore/README.md                                                       [A] one sentence after :872
docs/api/visualcore-public-api.txt                                                  [A] +1 line at :3816
Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassSceneCompiler.swift [A] forwarding
Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthScene.swift            new
Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthSceneCompiler.swift    new
Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthSceneTests.swift  new (+ PinSet suite)
Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthSceneFixtures.swift new (test helpers)
Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthSceneProbeTests.swift new
Packages/ExperiencesRound03/TimeLockLabyrinth/Experience/TimeLockLabyrinthGeometryDrawing.swift new (iOS)
Packages/ExperiencesRound03/TimeLockLabyrinth/ExperienceTests/TimeLockLabyrinthStillTests.swift new (iOS)
Packages/ExperiencesRound03/Package.swift                                           4 targets, 2 products
docs/apps/time-lock-labyrinth/stills/{ios27,ios26}/tl-{001,021,041,061,081}.png + SHA256SUMS
.github/workflows/ci.yml  README.md  docs/automatedtesting.md
```

## Architecture and data flow

```text
TimeLockLabyrinthLevel + LabyrinthPatterns + tick + tier
   │ validate: tier → tick → isBoard order (gates, gate k, locked k)      → TimeLockLabyrinthSceneError(r3-g20.scene)
   ▼
TimeLockLabyrinthRun.readout(level, normalized)  ─ ticks: routeIndex, cells, waited, contact
TimeLockLabyrinthRun.physicalJudge / judge / readoutHash
   ▼
SceneRowPlan.firstFitting(tier, FamilyBudget.temporalPuzzles)   (row r ≥ tier; .budget past row 3)
   ▼ for row r
level-only parts (row) ──► ground, route, corridors, sweep j            (cached per row)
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
PendulumTimeglassScene ──► VisualCoreScenes (Mesh.echoStack, branch A)
```

No cycle; `TimeLockLabyrinthScene` builds on macOS and iOS; the experience is empty on macOS (Rendering is iOS-only).

## Decisions (ADR summary)

D0 lift `Mesh.echoStack` (A) / D0b adopt R03-G21-04's builder (B); D1 targets; D2 layout and parts; D3 records and
digest; D4 focus tick; D5 detail rows and budget; D6 cache; D7 errors; D8 simulator runs from an export; D9 CI group
e; D10 both Pendulum Timeglass loops forward; D11 compile time printed; D12 probe. Details and rejected alternatives in
[research.md](research.md).

## Swift boundary and fail-closed paths

- Public API (contract [scene.md](contracts/scene.md) §3): `TimeLockLabyrinthSceneCompiler.compile(_:patterns:tick:
  tier:)`, `focusTick(_:_:)`, `cellCentre(_:_:y:)`, `tickY(_:)`, `camera(_:)`, `timeBase`, `tickPitch`;
  `LabyrinthSceneCache(level:)` with `snapshot(patterns:tick:tier:)`; the snapshot, part, records and detail types;
  `TimeLockLabyrinthSceneError`. Internal (`@testable`): `validate`, `boardReason`, the part builders,
  `rulesBoundParts(row:)`, `compile(…, budget:)` seam, the cache cap seam.
- Fail-closed: every check runs before any build; any `MeshError` from a builder or `Mesh.merged` becomes `.mesh` and
  nothing is returned; `.budget` only past row 3; the drawing reports `failureReason` and draws nothing on a failed
  upload (PartMeshDrawing). No GLSL boundary is added: the shared mesh program's uniforms (model-view-projection,
  normal matrix, colour) are set by `PartMeshDrawing`; the experience passes `Vec4` colours per role only.

## Context lifecycle and CPU / renderer isolation

The compiler and cache hold no GL object and no UIKit type. `TimeLockLabyrinthGeometryDrawing` (a `RenderScene`) keeps
the latest snapshot; `setup` uploads through `PartMeshDrawing`, `teardown` and `releaseGPU()` free the context
generation's copies; a memory warning or context loss rebuilds from the CPU snapshot (`releaseAndRebuild` still test).

## Numeric stability

Positions are integers scaled by fixed constants (cells at integer offsets around the grid centre, y = 1.60 + 0.25 t);
no float decides a record. The smallest gaps between merged shapes are 0.01 (badge and tag over their tops), larger
than the weld tolerance of `MeshValidation`; shared builders are deterministic IEEE 754 (bit-equal on three platforms
by the pinned digests).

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
counts alike on both sides. Left to R03-G20-05 (and named there): ghost translucency of far ticks, the tick
interpolation, emission and the door pulse. Early warning: if any still has under 95 % coverage within 1 px, the lead
widens the camera margin in `SphereFraming` use (not a builder) before recording.

## Game identity

Time-Lock Labyrinth reads top-down as a grid of stepping stones with doors and dials; time rises above it. Pendulum
Timeglass reads as a line with hanging bobs and echoes in depth (z). They share the echo builder but not the layout
or the part kinds.

## Host SwiftPM commands, simulator matrix and device automation

- Host: `swift test --package-path Packages/VisualCore --filter 'MeshEchoStackTests|MeshDialMarkTests'` [A];
  `--package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneTests` [A];
  `--filter TimeLockLabyrinthSceneProbeTests`; `--filter TimeLockLabyrinthSceneTests` (with `--skip
  TimeLockLabyrinthPinSetTests` before the pins).
- The filter selects the whole test target `TimeLockLabyrinthSceneTests` (scene suite, pin set, probe). The 800-scene
  sweep, the 2,930-tick sweep and the cache walk are `static let`s compiled once per process (scratch: 16.1 s,
  6.1 s with one cache per pattern set, about 20 s for the walk in debug).
- Time against 540 s: estimated `host-scene*` 100 … 200 s, `probe-r2` 60 … 120 s, `pt-unchanged` about 105 s
  (R03-G19-04 `host-scene-r4` 104.8 s), `host-visualcore-scenes` about 30 s, `host-shared` under 15 s. A run above
  432 s is split by suite (`--skip 'TimeLockLabyrinthPinSetTests|TimeLockLabyrinthSceneProbeTests'`).
- Logged counts expected: `host-shared` 8 tests in 1 suite (the four `MeshDialMarkTests` are free functions in the
  same module run, as the scratch run showed; re-read at implement); `host-visualcore-scenes` 850 in 85 (846 in 84 at
  R04-F03 + 4 tests, 1 suite); `pt-unchanged` 34 in 3; `host-scene` about 35 in 2, `host-scene-r2` about 36 in 3.
- Simulators by runtime: `sim-27.2` and `sim-26.5`, one after the other, from the export (D8); `--only-testing
  TimeLockLabyrinthSceneTests TimeLockLabyrinthExperienceTests`; `VC_RUN_AUDITS` unset; run-check `--timeout 540`
  (R03-G19-04: 147.8 s and 134.4 s).
- Device automation (prepared, disabled): no device task. Frame time and memory of tl-087 on D1 → D2 → D3 belong to the
  device campaign after `python3 scripts/migration_ledger.py guard-device` passes; the still tests are the automation
  a device run would reuse (`--only-testing TimeLockLabyrinthExperienceTests/TimeLockLabyrinthStillTests`).

## Run-checks

Every check: `python3 scripts/migration_ledger.py run-check --gate R03-G20-04 --name <name> [--timeout S] -- <argv>`,
with exactly this argv (relative paths, no shell, no pipe, no `python3 -c`). A check whose argv does not start with
`timeout 540` takes run-check's `--timeout 540`, except `script-tests-a/b/c` (`--timeout 900`). `<base>` is
`21366947c` (the clarify commit; nothing later touches rows 1, 3 and 9's paths at `bfe6e12c8`); base rule: just before
rows 1, 3 and 9, `git log -1 --format=%h 21366947c..HEAD -- <the row's paths>` is read and a printed commit replaces the
base and is named in the tick. Reruns take the next free `-rN`; the RECORD runs are `host-scene`, `host-scene-a2`, then
`-a3` …; phase-1 probe reruns `probe-a2` …. `<x>` is `<scratch>`
(the lead's session scratchpad reached from the repository root, as R04-F03's `math-27-x`), written out in each argv.
Rows marked [A] run only on branch A, [B] only on branch B. 46 rows: 32 common, 12 for branch A (row 37 is nine
checks, so 52 run-checks on branch A, 33 on branch B), 1 for branch B and 1 conditional (group f).

| # | Name | Argv | Proves |
|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat 21366947c -- Packages/ExperiencesRound03/TimeLockLabyrinth Packages/ExperiencesRound03/PendulumTimeglass/Scene Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement+DialMark.swift` | clean start |
| 2 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/TimeLockLabyrinth --baseline .build/r03g2004-tl-api-before.txt --update` | 223 declarations, 0 undocumented |
| 3 | `tl-core-unchanged` | `git diff --exit-code --stat 21366947c -- Packages/ExperiencesRound03/TimeLockLabyrinth/Core Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests` | kernel untouched (again as `tl-core-unchanged-r2` before the seal) |
| 4 | `host-shared` [A] | `timeout 540 swift test --package-path Packages/VisualCore --filter 'MeshEchoStackTests\|MeshDialMarkTests'` | D0 (8 tests) |
| 5 | `documented-api` [A] | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes` | lift docs |
| 6 | `api` [A] | `python3 scripts/check_public_api.py` | only the `echoStack` line added |
| 7 | `type-check-scan-vc` [A] | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow literal |
| 8 | `pt-unchanged` [A] | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneTests` | forwarding: 34 tests in 3 suites, pins pass |
| 9 | `pt-pins` [A] | `python3 scripts/compare_line_range.py 21366947c Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassSceneTests.swift 369 373` | pins unedited |
| 10 | `documented-decls-pt` [A] | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PendulumTimeglass --baseline .build/r03g2004-pt-api.txt --update` | 281 declarations, 0 undocumented (unchanged) |
| 11 | `no-echo-copy-pt` [A] | `git grep --no-index -L -F -e 'Mesh.dialMark(at: Vec3(lineX' -e 'Mesh.dialMark(at: Vec3(Double(pendulum), echoY' -- Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassSceneCompiler.swift` | no per-tick copy left (exit 0: file listed) |
| 12 | `host-visualcore-scenes` [A] | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests` | shared target (about 850 in 85) |
| 13 | `host-shared-b` [B] | `timeout 540 swift test --package-path Packages/VisualCore --filter '<lifted suite>\|MeshDialMarkTests'` (the suite name from R03-G21-04's tasks) | adopted builder passes at this gate's commit |
| 14 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneProbeTests` | pieces, rules bound (phase 1) |
| 15 | `build-scene` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | scene installs |
| 16 | `host-scene` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneTests --skip TimeLockLabyrinthPinSetTests` | SC-001 … 005, 007 |
| 17 | `host-scene-a2` | as `host-scene` | agreeing RECORD digests |
| 18 | `host-scene-r2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneTests` | pins hold |
| 19 | `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthPinSetTests` | no RECORD |
| 20 | `probe-r2` | as `probe` (phase 2, through the compiler) | 343 promised lines |
| 21 | `build-experience` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | experience installs (macOS, empty) |
| 22 | `build-experience-x` | `python3 <x>/r03g2004-export/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` | the export resolves ANGLE and builds (D8) |
| 23 | `sim-27` | `python3 <x>/r03g2004-export/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing TimeLockLabyrinthSceneTests TimeLockLabyrinthExperienceTests --result-name r03g2004-sim-27` | SC-005, 006 on iOS 27.2 |
| 24 | `sim-26` | as `sim-27` with `sim-26.5` and `r03g2004-sim-26` (after `sim-27`, not in parallel) | SC-005, 006 on iOS 26.5 |
| 25 | `stills-27` | `python3 <x>/r03g2004-export/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing TimeLockLabyrinthExperienceTests/TimeLockLabyrinthStillTests --result-name r03g2004-stills-27` (`TEST_RUNNER_VC_WRITE_STILLS` exported in the shell as the export's `docs/apps/time-lock-labyrinth/stills/ios27`) | PNGs |
| 26 | `stills-26` | as `stills-27` with `sim-26.5`, `r03g2004-stills-26` and the export's `…/ios26` | PNGs |
| 27 | `stills-compare` | `python3 scripts/compare_stills.py --dir docs/apps/time-lock-labyrinth/stills` (after the lead copies the PNGs and writes both `SHA256SUMS`) | runtimes within 2/255, every PNG equal to its line |
| 28 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/TimeLockLabyrinth --baseline .build/r03g2004-tl-api.txt --update` | about 292 declarations (Core 223, Scene about 58, Experience 11), 0 undocumented |
| 29 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow literal |
| 30 | `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneTests.probeCompileTimeOfTheLargestLevel` | SC-008 (printed) |
| 31 | `ci-mirror-e` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PendulumTimeglass\|TimeLockLabyrinth'` | group e ≤ 432 s (estimate 280 … 380 s) |
| 32 | `ci-mirror-c-r2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|WavefrontWeaver\|PhaseGarden\|MoireObservatory'` (re-read ci.yml:316 at the move commit) | group c ≤ 432 s without Time-Lock (about 315 s); the second group c measurement of R03-G20 after R03-G20-03's `ci-mirror-c` |
| 33 | `tl-in-group-e` | `git grep --no-index -n -F -e "filter: 'PendulumTimeglass\|TimeLockLabyrinth'" -- .github/workflows/ci.yml` (one literal argument; the table escapes the bar) | the move is committed |
| 34 | `tl-not-in-group-c` | `git grep --no-index -L -E -e "filter: 'PhasePrism.*TimeLockLabyrinth" -- .github/workflows/ci.yml` | group c no longer names it (exit 0: file listed) |
| 35 | `reference-1` [A] | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | VisualCore change (repository; R04-F03 ran it there, 31.7 s) |
| 36 | `reference-2` [A] | `python3 <x>/r03g2004-clone/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | from an APFS clone of the committed tree (R04-F03 `reference-2-x`) |
| 37 | `manifest-none-<game>` [A] | `git grep --no-index -L -F -e TimeLockLabyrinth -e PendulumTimeglass -e VisualCoreScenes -e MeshPlacement -- docs/apps/<game>/package-manifest.json`, one check per game: bessel-fountain, color-alchemy-spires, gradient-locksmith, harmonic-archipelago, harmonic-helix, phase-prism, polar-waveglass, prism-symphony, ripple-clockwork | no packaged game links a changed file (9 checks; at plan none matches) |
| 38 | `tl-core-unchanged-r2` | as row 3 | before the seal |
| 39 | `docs` | `python3 scripts/validate_docs.py` | documents |
| 40 | `script-tests-a` | `--timeout 900`; `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (run alone) | tools |
| 41 | `script-tests-b` | `--timeout 900`; `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (run alone) | tools |
| 42 | `script-tests-c` | `--timeout 900`; `python3 scripts/test_scripts.py -k 'tool_tests_*'` (run alone) | tools |
| 43 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | CI state (may be deferred by the owner ruling of 2026-12-26 and stated honestly in the tick) |
| 44 | `prepush` | `python3 scripts/prepush_scan.py` | outgoing commits clean (before each push; also a plain command) |
| 45 | `catalog` | `python3 scripts/build_catalog.py --check` (last, after any `planning_index.py build`) | catalog |
| 46 | `ci-mirror-f` (conditional) | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'TimeLockLabyrinth'` | only if `ci-mirror-e` passes 459 s: the new group f (clarify Q1) and `ci-mirror-e-r2` with `'PendulumTimeglass'` |

Shell steps that are not run-checks (named in ticks): the export
(`git archive HEAD | tar -x -C <scratch>/r03g2004-export`
after the scene and experience commit, then `ditto External/projectm-ios/Build/ANGLEFrameworks
<scratch>/r03g2004-export/External/projectm-ios/Build/ANGLEFrameworks`); the APFS clone for `reference-2`
(`cp -cR` of the committed tree, submodule checkout equal); copying the ten PNGs from the export into
`docs/apps/time-lock-labyrinth/stills/{ios27,ios26}` and writing both `SHA256SUMS` with `shasum -a 256`.

API baseline (branch A): 6,551 declarations at `bfe6e12c8` → 6,552; `api` shows `+1/−0`, the new line between
`drag(from start: Vec2, to end:` (:3815) and `edgeTubes` (:3816). Branch B: no baseline change by this gate.

## Order of work

Phase 0 (lead): plan commit; tasks, analyze (skills). At implement start: decide the branch (D0b) and record it.

Branch A (this gate lifts first):

1. Lead: `baseline`, `documented-decls-before`, `tl-core-unchanged`.
2. Agent A: `MeshPlacement+EchoStack.swift` and `MeshEchoStackTests.swift` (handed over as files). Lead installs them,
   adds the README sentence and the API line, runs `host-shared`, `documented-api`, `api`, `type-check-scan-vc`.
3. Lead: Pendulum Timeglass forwarding (both loops); `pt-unchanged`, `pt-pins`, `documented-decls-pt`,
   `no-echo-copy-pt`, `host-visualcore-scenes`; commit and push (the lift with its baseline in one push, memory rule).
4. Continue with the common steps below; after the scene commit `reference-1`, `reference-2`, `manifest-none-*`.

Branch B (R03-G21-04 lifted first): 1 as above; `host-shared-b`; the path calls the lifted builder; skip rows [A].

Common:

5. Lead: Package.swift targets and products (one edit), commit.
6. Agents B … D in parallel (separate files): B `TimeLockLabyrinthScene.swift` + `TimeLockLabyrinthSceneCompiler.swift`;
   C `TimeLockLabyrinthSceneTests.swift` + `TimeLockLabyrinthSceneFixtures.swift` (tests first, pins `RECORD`);
   D `TimeLockLabyrinthSceneProbeTests.swift`. Lead installs, runs `probe` (phase 1: pieces, rules bound),
   `build-scene`, `host-scene`, `host-scene-a2` (RECORD agree), writes the five pins, `host-scene-r2`, `pin-set`,
   `probe-r2`; commit.
7. Agent E: `TimeLockLabyrinthGeometryDrawing.swift` and `TimeLockLabyrinthStillTests.swift`. Lead: `build-experience`,
   commit, export, `build-experience-x`, `sim-27`, then `sim-26`, `stills-27`, `stills-26`, copy, `stills-compare`,
   commit the PNGs.
8. Lead: ci.yml move (dated comment), `ci-mirror-e`, `ci-mirror-c-r2`, `tl-in-group-e`, `tl-not-in-group-c`
   (and row 46 if needed); `documented-decls`, `type-check-scan`, `compile-time`.
9. Lead: README row, `docs/automatedtesting.md` entry, `docs`; script tests a, b, c alone; `ci-read`;
   `tl-core-unchanged-r2`; converge (skill) until nothing is appended; `planning_index.py build` if needed; `catalog`
   last; seal and record.

## Parallel work and ownership

| File | Owner |
|---|---|
| `MeshPlacement+EchoStack.swift`, `MeshEchoStackTests.swift` [A] | agent A (lead installs) |
| `PendulumTimeglassSceneCompiler.swift` [A], `Packages/VisualCore/README.md` [A], `docs/api/visualcore-public-api.txt` [A] | lead |
| `TimeLockLabyrinthScene.swift`, `TimeLockLabyrinthSceneCompiler.swift` | agent B |
| `TimeLockLabyrinthSceneTests.swift`, `TimeLockLabyrinthSceneFixtures.swift` | agent C |
| `TimeLockLabyrinthSceneProbeTests.swift` | agent D |
| `TimeLockLabyrinthGeometryDrawing.swift`, `TimeLockLabyrinthStillTests.swift` | agent E |
| `Package.swift`, `ci.yml`, `README.md`, `docs/automatedtesting.md`, stills, `SHA256SUMS`, spec documents, ledger | lead |

Agents work in isolated copies outside ~/Documents (`git archive` + the lead's committed edits), run only `swift
build`/`swift test` of their own target there (no xcodebuild, no commit), and hand over files. Agents C and D build
against agent B's contract signatures (contract §3) and the lead integrates in the order B, C, D. The lead retests
every result before ticking.

## Complexity Tracking

None.

## Open points for the lead

- **O1 — the name of the shared stack.** R03-G21-04's clarify proposes `Mesh.beads(at:shapes:)` with a badge bead;
  this spec names `Mesh.echoStack(centres:boxed:…)`. Recommendation: lift `echoStack` as clarified (branch A, this
  gate is closer to implement), and note in R03-G21-04's plan that it adds its badge bead additively (a new overload
  or a bead enum next to it) with Pendulum Timeglass's and Time-Lock Labyrinth's pins equal.
- **O2 — the export for simulator runs.** No ExperiencesRound03 simulator run has yet gone from an export; the ANGLE
  frameworks are untracked submodule build output. Recommendation: `build-experience-x` first; if it fails on the
  binary targets, use an APFS clone (`cp -cR`) of the committed tree for the simulator rows too, as for `reference-2`.
- **O3 — the second Pendulum Timeglass loop.** Recommendation: forward `rulesBoundParts`' echo loop too (D10; no
  copy remains); `pt-unchanged` covers it. Alternative: forward `echoesMesh` only, per the spec's narrower words, and
  drop the second pattern of `no-echo-copy-pt`.
- **O4 — `ci-mirror-c-r2` naming.** The spec names it `-r2` although it is this gate's first group c run.
  Recommendation: keep the spec's name (it follows R03-G19-04's convention for the post-move run) and say so in the
  tick.
- **O5 — paths in argvs.** The export and clone argvs carry the session scratchpad path (no UUID, no home folder), as
  R04-F03's pushed records do. Recommendation: run `prepush_scan.py` after the first such record and keep the
  directory names `r03g2004-export` and `r03g2004-clone`.

**Ruled by the lead (2026-12-26):**

- O1: the shared builder is `Mesh.beads(at:shapes:)` with `BeadShape`, for this gate and for R03-G21-04. The first of
  the two to implement lifts it, the other adopts it. The checklist step replaces the `echoStack` names here.
- O2: settled. An ExperiencesRound03 export with APFS-cloned ANGLE frameworks built and passed 61 tests on iOS 27.2.
- O3: both Pendulum Timeglass loops forward, so that no copy remains.
- O4 and O5: as recommended; documents carry placeholders, only the attested argv carries the real relative path.
- All iOS 26.5 rows move to X-R03-G20 (owner's faster-gates rule); the checklist step renumbers the rows.
