# Implementation Plan: R03-G21-04 — Phase Garden: procedural geometry scene compiler

**Branch**: `main` (owner ruling 2026-11-11) | **Date**: 2026-12-26 | **Spec**: [spec.md](spec.md)
**Input**: Feature specification from `specs/r03-g21-04-procedural-geometry-scene-compiler/spec.md` (specify and
clarify sessions of 2026-12-26; clarify Q1 … Q5 binding) and the archived `/speckit-plan` prompt of R03-G21-04 with
its two canonical overrides (Auto-Creator.md §19.4).

## Summary

Phase Garden's flowers, gust dial, pollen links and the whole loop of bloom ticks become one deterministic, closed,
budgeted scene: a new `PhaseGardenScene` target compiles a level, a gust loop and a tick into seven part kinds
(ground, loop, pollen, flower, trail, cursor, verdict) with integer records, a records digest and a scene digest; a
`PhaseGardenExperience` target draws it through the shared `PartMeshDrawing` and writes five stills on iOS 27.2 and
26.5. Every phase, bloom, lone count and verdict is read from one `PhaseGardenRun.readout` (Run.swift:145); the
geometry never decides one. Two pure helpers are lifted into `VisualCoreScenes` before the scene is written (owner
ruling 2026-12-03; clarify Q1, Q2): the bead stack `Mesh.beads(at:shapes:)` with `BeadShape`, to which Pendulum
Timeglass's two echo loops forward bit for bit, and the spoke point `SpokeLayout.point(around:radius:spoke:of:y:)`,
whose first caller is Phase Garden. The plan's independent model (`.autonomy/private/lead-scripts/g2104`, research
§Model) reproduces the readout pins `790d7c7b…` and `4630d7a1…`, the nine judgement digests and R03-G21-03's catalog
digest `4bc24892…` before predicting; prediction digest
`f9c805e4f47c943e26172f78ccd83deb3f31b0569db0de45d4adefa7f3003f10`.

Predicted (model; amendments A1 … A4 of research applied): 800 curriculum focus scenes with row sums 1,201,391 /
918,839 / 680,367 / 514,175 vertices; 7 … 11 parts per scene; 0 step-downs; largest pg-096 target 9,887 / 7,619 /
5,487 / 4,143; rules bound 39,426 / 34,448 / 26,839 / 23,835 within the tiers' 196,608 / 117,964 / 68,812 / 39,321;
records digest `271add8b…` (the spec's); counts digest `eb2eab31…`; 2,245 cached keys over the witnesses, at most 38
per level; 311 witness steps that never rebuild ground, pollen or cursor; 342 probe lines.

## Technical Context

**Language/Version**: Swift 6 (strict concurrency), Swift Testing; the Xcode toolchain of the 2026-12-26 runs.
**Primary Dependencies**: `PhaseGardenCore` (R03-G21-01 … 03; read only), `VisualCoreScenes` (shared builders and
the two lifts), `VisualCoreMath` (`Vec3`, `Vec2`, `StableHash`), `VisualCoreSimulation` (`CurriculumText`,
`FamilyBudget`, `SceneRowPlan` inputs), `VisualCoreRendering` (iOS only: `PartMeshDrawing`, `MeshRenderer`).
**Storage**: none at run time; five PNG stills per runtime and their `SHA256SUMS` under
`docs/apps/phase-garden/stills/ios27` and `ios26` (new folder).
**Testing**: host `swift test` of `Packages/VisualCore` and `Packages/ExperiencesRound03` (filters per row);
simulator runs through the export's `scripts/xcodebuild_package.py` (iOS 27.2 and 26.5); the seven-step reference
regression in two chunks (a VisualCore change); script tests in three parts.
**Target Platform**: iOS 26.5 and 27.x (the unified app); the scene target is pure Swift and builds on macOS for host
tests; the experience target is empty on macOS (`#if canImport(UIKit)` as Pendulum Timeglass's).
**Project Type**: shared-package lift plus a game's scene and experience targets in `Packages/ExperiencesRound03`.
**Performance Goals**: SC-R03G2104-008 compile of the largest curriculum scene (pg-096 target, tier 0) printed in a
release run (`compile-time`); estimate under 15 ms on this Mac (Pendulum Timeglass's largest, 8,312 vertices, 7.0 ms;
scaled by vertex count). Debug test suites under 540 s per run (D14 estimates).
**Constraints**: closed, non-degenerate meshes on every part; every scene within `FamilyBudget.round3(.temporalPuzzles,
tier:)` (48 draw calls; vertices per tier above); deterministic bit for bit on host, iOS 27.2 and 26.5; no clock, no
randomness, no global state; geometry never decides a rule fact; no device run before ImplementationLock-100.
**Scale/Scope**: 100 curriculum levels, 200 focus scenes per row, 1,696 tick scenes at row 3, 411 witness loops, ten
fixtures; about 72 new public lines in Phase Garden (Scene about 61, Experience 11) and four in VisualCoreScenes.

## Constitution Check

*GATE: passed before research; re-checked after design (below). Principles of
`.specify/memory/constitution.md` (2.x).*

| Principle | Result |
|---|---|
| I Proven renderer only | pass: the shared `MeshRenderer` through `PartMeshDrawing` on the GL ES → ANGLE → Metal path; no second renderer |
| II App-neutral public API | pass: `Mesh.beads`, `BeadShape` and `SpokeLayout` are game-neutral (centres, shapes, spokes; no game term); game types stay in `ExperiencesRound03`; no ProjectM type and no denylisted name |
| II-a Preserve the reference | pass: `reference-1` and `reference-2-x` (seven steps in two chunks) because `VisualCoreScenes` changes; nothing under `External/projectm-ios` or `Vendor/angle` is touched |
| III GPU lifecycle and thread ownership | pass: GPU copies owned by the drawing's context, made, drawn and released on the render host (`PartMeshDrawing`); the scene target has no GL call |
| IV Host-testable, test-first | pass: the compiler is pure; tests drafted before the code they prove; the phase-1 probe fixes pieces and rules bound before the compiler |
| V Implementation before devices | pass: no device task; frame time and memory on devices wait for ImplementationLock-100 |
| VI Evidence over assertion | pass: every count from the independent model, re-measured by the probe and asserted by tests; the model is scratch, never evidence; simulator results never called device evidence |
| VII Native, accessible UI | pass: shape, count and place tell states apart (sphere, cube or badge bead; glyph tags; tall or low petals and pips; square wilt frame); system audits deferred to devices (owner, 2026-11-13) |
| VIII Public Apple APIs, privacy | pass: no network, tracking or purchase code |
| IX Bounded untrusted input | pass: tier, tick and loop validated first in a fixed order (D5); bounded parts (≤ 13), beads (≤ 121 per trail), sectors (≤ 12) |
| X Licensing and provenance | pass: every mesh from the level's numbers and the repository's code |
| XI One app | pass: two library targets inside `ExperiencesRound03`; no app target, bundle id, scheme or store listing |
| XII One purchase, no ads | pass: Phase Garden is premium through the shared entitlement, untouched; no ad or tracking code |
| XIII Code-driven visuals | pass: procedural meshes only; identity kept (§Game identity) |

Re-check after design: unchanged (all pass); no deviation.

## Project Structure

### Documentation (this feature)

```text
specs/r03-g21-04-procedural-geometry-scene-compiler/
├── spec.md, checklists/requirements.md   (specify, clarify)
├── plan.md, research.md, data-model.md, quickstart.md   (this step)
├── contracts/scene.md, contracts/beads.md, contracts/spoke-layout.md   (this step)
└── tasks.md   (/speckit-tasks)
```

### Source Code (repository root) — one owner per file

| File | Owner | New / edited | Lines (estimate) |
|---|---|---|---|
| `Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement+Beads.swift` | agent A | new (or skipped: bead branch) | 60 |
| `Packages/VisualCore/Sources/VisualCoreScenes/SpokeLayout.swift` | agent A | new | 25 |
| `Packages/VisualCore/Tests/VisualCoreScenesTests/MeshBeadsTests.swift` | agent A | new | 110 |
| `Packages/VisualCore/Tests/VisualCoreScenesTests/SpokeLayoutTests.swift` | agent A | new | 50 |
| `docs/api/visualcore-public-api.txt` | lead | edited (+4) | — |
| `Packages/VisualCore/README.md` (two sentences after the glyph-shape and lattice-layout sentences, :868–871) | lead | edited | +4 |
| `Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassSceneCompiler.swift` (:306–320 and :573–582 forward to `Mesh.beads`) | lead | edited | −10 / +12 |
| `Packages/ExperiencesRound03/Package.swift` (product after :98; targets after :165, Pendulum Timeglass's :189–216 as the pattern) | lead | edited | +40 |
| `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneTypes.swift` (kinds, roles, records, part, detail, error, snapshot, key) | agent B | new | 420 |
| `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneCompiler.swift` (constants, part builders, records, compile, camera, rules bound seam) | agent B | new | 560 |
| `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneCache.swift` | agent B | new | 200 |
| `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenSceneFixtures.swift` (sweep, tick sweep, step rows, cache walk statics; fixture helpers) | agent C | new | 330 |
| `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenSceneTests.swift` (US1 … US4, pins) | agent C | new | 720 |
| `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenScenePinSetTests.swift` | agent C | new | 30 |
| `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenSceneProbeTests.swift` (phase 1 and 2) | agent D | new | 380 |
| `Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenGeometryDrawing.swift` | agent E | new | 210 |
| `Packages/ExperiencesRound03/PhaseGarden/ExperienceTests/PhaseGardenStillTests.swift` | agent E | new | 220 |
| `docs/apps/phase-garden/stills/ios27/*.png`, `ios26/*.png`, both `SHA256SUMS` | lead (copied from the export) | new | 10 PNG |
| `.github/workflows/ci.yml` (conditional group move, D9) | lead | edited only if `ci-mirror-c` > 459 s | ±1 … 25 |
| `docs/automatedtesting.md` (Phase Garden scene section, the export route) | lead | edited | +25 |
| `README.md` (R03-G21 row, date) | lead | edited | ±2 |
| `specs/r03-g21-04-…/tasks.md` and plan artifacts | lead | — | — |

No file has two owners. Agents hand files to the lead; the lead edits every shared file (`Package.swift`, baseline,
READMEs, `ci.yml`, Pendulum Timeglass's compiler) and retests every agent file before a tick. Agents run no heavy
build (CLAUDE.md rule 7); the lead runs every row.

## Architecture and data flow

```text
PhaseGardenLevel + GustLoop + tick + tier
  └─ BloomSceneCache.snapshot(gusts:tick:tier:)
       ├─ validate: tier → tick → board reason ("slots", "slot <s>", "locked <s>")      (D5)
       ├─ FamilyBudget.round3(.temporalPuzzles, tier:)                                    (D6)
       ├─ PhaseGardenRun.readout(level, gusts)  ── one per snapshot                      (D4)
       │    → phases[t][k], blooms[t] (cascade order), lone[t][k], judgement (physical)
       ├─ records: ground, loop, pollen, flower k, trail k, cursor, verdict              (D3)
       ├─ per row 0 … 3 from the tier's own row:
       │    level meshes (ground, pollen)  ← levelBuilds[row]
       │    loop, flower k, trail k        ← MeshCache(256) keyed by interned records    (D7)
       │    cursor, verdict                ← built per snapshot
       │    SceneMeshBuild.closed → SceneRowPlan.firstFitting(budget)
       └─ BloomSceneSnapshot (parts, records, readout, judgement, counts, bounds, digests)
PhaseGardenGeometryDrawing (iOS) ── PartMeshDrawing<BloomPartKey> ── MeshRenderer (GL ES → ANGLE → Metal)
```

Every spoke position comes from `SpokeLayout.point`; every bead row from `Mesh.beads`; the dial from
`Mesh.sectorRing` and `Mesh.dialMark`; petals and pips from `Mesh.sectorRing`; tags and loop badges from
`MeshOutline.glyphShape` + `Mesh.flatPrism`.

## Package dependency graph

```text
PhaseGardenExperience ─┬─ PhaseGardenScene ─┬─ PhaseGardenCore ─┬─ VisualCoreMath
                       │                    │                   └─ VisualCoreSimulation
                       │                    ├─ VisualCoreScenes ─── VisualCoreMath, VisualCoreSimulation
                       │                    ├─ VisualCoreMath
                       │                    └─ VisualCoreSimulation
                       ├─ VisualCoreRendering (iOS only)
                       ├─ VisualCoreScenes
                       └─ VisualCoreMath
PhaseGardenSceneTests       → Scene, Core, VisualCoreScenes, VisualCoreMath, VisualCoreSimulation
PhaseGardenExperienceTests  → Experience, Scene, Core, VisualCoreRendering (iOS), VisualCoreScenes, VisualCoreMath
```

No edge from a Core to a Scene, from a Scene to Rendering, or between games. Pendulum Timeglass gains no dependency.

## Decisions (ADR summary)

| # | Decision | Rejected | Source |
|---|---|---|---|
| 1 | One bead builder `Mesh.beads(at:shapes:)` with `BeadShape` (sphere, cube, badge) | `echoStack(centres:boxed:…)` with two shapes (no badge); a private loop | Q1, D0, O1 |
| 2 | `SpokeLayout.point` lifted; Phase Garden the only caller | copy the pointer expression; edit Pendulum Timeglass's pointer now | Q2, D0 |
| 3 | Seven part kinds, verdict only when synced or wilted | one mesh per scene; a verdict part for unsynced loops | clarification 2 |
| 4 | Records keyed cache with an intern table, capacity 256 | hash keys (collision risk); capacity 128 (152 needed) | D7, A3, A4 |
| 5 | Prefix `Bloom…` for public scene types | `Garden…` (Standing Wave Garden's) | D0, A7 |
| 6 | Simulator and reference chunk 2 from an export / clone outside ~/Documents | from the repository (hangs since 2026-12-26) | D15 |
| 7 | CI: measure group c, move by the rule only after a measurement | move first | Q4, D9 |

## Swift boundary and fail-closed paths

`BloomSceneCache.snapshot` and `PhaseGardenSceneCompiler.compile` are `throws(PhaseGardenSceneError)`; nothing is
built before validation passes (a refused call leaves `levelBuilds` and `partBuilds` unchanged). Mapping:
`MeshError` from any builder → `.mesh(part: "<kind> <index>")`; `SceneMeshFailure`/`SceneBudgetFailure` of the plan →
`.budget(tier:vertices:)` (the smallest row's vertices) or `.mesh`; `FamilyBudget` lookup failure → `.tier`. No
`try!`, no `fatalError`, no force unwrap in the Scene target (`no-copy-pg` also greps `try!`). The experience's
`render` catches and draws nothing on a refused snapshot (Pendulum Timeglass's pattern).

## Context lifecycle and CPU / renderer isolation

The scene target is pure value code (`Sendable` snapshots; the cache is a final class used from one isolation domain,
documented, not `Sendable`). `PhaseGardenGeometryDrawing` is `@MainActor`, builds `MeshRenderer`s lazily per part
key through `PartMeshDrawing` and releases them in `teardown()`; a context loss rebuilds them from the last snapshot.
No GL call in the scene target; the still test reads pixels through the shared harness.

## Numeric stability

Research D10. Positions within 1e-9 in tests; digests bit for bit across host and both simulators; `sin π` residues
are deterministic and identical on every platform.

## Fixtures

The ten R03-G21-01 fixtures (PhaseGardenTestFixtures.swift:58–137) are reused through a test-local copy of the
builders (the Core's test target is not importable); their fingerprints are asserted equal to
PhaseGardenLevelTests.swift:33–42 so a drift fails. Named scenes for the tests: fx-small at `010101` and `020202`
(records text equal to the spec, readout `4630d7a1…`, judgement `synced:8`); cx-wilt start (`judgement impossible`,
verdict `wilted:1:1`); locked start (`slot` and `locked` refusals); wide start (13 parts, 26,620 vertices at row 0);
pg-096 target (largest, step-down seam); pg-018 start (least); pg-042 target (bloom order [1, 2, 0]); pg-022 start
and its witness (lone pair at tick 1).

## Pre-mortem: the trail cache misses on every step and the scene suites push group c past 540 s

*Imagined failure (2026-12-28):* the witness walk recompiled every trail on every edit (the records change, by
design), the cache churned at 128 entries, and the scene suite's shared statics (sweep, tick sweep, step rows,
cache walk) took 210 s in debug; group c mirrored at 610 s, the run-check timed out at 540 s, and three pushes
waited on a ci.yml move that had not been measured.

Causes and the plan's guard:
- trail records change whenever any loop value changes (cascade coupling, D4): expected and counted (311 of 311
  edits; `PROBE steps`), so the test asserts the counts, not "few rebuilds"; capacity 256 ≥ 152 (A4).
- the statics' cost is estimated at 1.7 × Pendulum Timeglass's (D14); `host-scene` is timed on its first run and the
  probe's `probeReplayAllCost` stays a separate test (R03-G18-04's R23); if `host-scene` exceeds 300 s the lead
  splits the run by suite (`--filter PhaseGardenSceneTests.<suite>`) before any CI move.
- group c is mirrored before the scene commit is pushed (row 21); the move to group e (or f) is its own commit with
  `ci-mirror-e` and `ci-mirror-c-r2` (D9; O4).

Early warning: `probe` (phase 1) timing, `host-scene`'s first run time, `ci-mirror-c` above 432 s.

## Game identity

Phase Garden reads as a round garden bed seen from above at an angle: flowers on spokes, their bead trails spiralling
outward tick by tick, the gust dial at the centre, gold rings where the garden blooms together. Bead shape carries
the bloom kind (sphere none, cube alone, glyph badge together), never colour alone; tags carry each flower's glyph.
Colours (`BloomColorRole`): ground deep soil, loop slate with gust amber, pollen pale green, flowers per glyph hue of
`HueWheel`, trails the flower's hue dimmed, cursor white, verdict gold (synced) or red (wilted).

## Simulator route (2026-12-26 environment)

`<export>` and `<clone>` stand for the relative path from the repository root to a `git archive HEAD` export and an
APFS clone of the repository kept outside `~/Documents` (the lead's scratch area; the exact relative path is recorded
in each attestation's argv, never in these documents). Steps (R04-F03 as run; R03-G16-06 plan):

1. Commit the sources, tests and the empty stills folders' `.gitkeep` first (the export is of HEAD).
2. Replace the export: remove the old `vc-export` folder and extract `git archive HEAD` (whole tree) into it.
3. APFS-clone (`cp -c -R`) `External/projectm-ios/Build/ANGLEFrameworks` into the same relative place in the export
   (the VisualCoreRendering binary targets; not in an archive; open point O3).
4. Export `TEST_RUNNER_VC_WRITE_STILLS` in the shell (never in an argv) as the export's own
   `docs/apps/phase-garden/stills/ios27` (then `ios26` for row 26).
5. Run the export's script from the repository root by a relative path (rows 23 … 26).
6. Copy the PNGs into the repository, write each `SHA256SUMS` (`shasum -a 256 *.png`), compare (rows 27 … 29).

Each tick records the exported HEAD and the tree hashes of `Packages/ExperiencesRound03`, `Packages/VisualCore` and
`Packages/VisualCoreRendering`. `sim-27-x` and `sim-26-x` run in parallel (owner, 2026-11-14), then the stills runs.

## Host SwiftPM commands and timing

Estimates (debug, this Mac): `host-shared` 40 s with the build (scratch 33.9 s); `host-visualcore-scenes` 60 … 120 s;
`pt-unchanged` 100 … 140 s; `probe` 60 … 120 s; `host-scene` 200 … 320 s (the statics; D14); `ci-mirror-c` 500 … 570 s
estimated, timed out at 540 s if it exceeds it (then the move is due anyway, and the timeout is the measurement);
`sim-27-x`/`sim-26-x` 150 … 250 s each in parallel; stills 15 … 30 s each.

## Run-checks

Every row is `python3 scripts/migration_ledger.py run-check R03-G21-04 <name> -- <argv>` from the repository root;
`--timeout 900` only where marked; base commit `543f5c25d` (clarify), re-read as the newest commit before the first
source edit and written into the tick. Relative paths only; `<export>`/`<clone>` as above.

| # | Name | Argv | Proves |
|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat 543f5c25d -- Packages/ExperiencesRound03/PhaseGarden Packages/ExperiencesRound03/PendulumTimeglass` | clean start |
| 2 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden --baseline .build/r03g2104-pg-api-before.txt --update` | 212 declarations, 0 undocumented |
| 3 | `pg-core-unchanged` | `git diff --exit-code --stat 543f5c25d -- Packages/ExperiencesRound03/PhaseGarden/Core Packages/ExperiencesRound03/PhaseGarden/CoreTests` | rule kernel untouched (rerun `pg-core-unchanged-r2` before the seal) |
| 4 | `host-shared` | `timeout 540 swift test --package-path Packages/VisualCore --filter 'MeshBeadsTests\|SpokeLayoutTests\|MeshDialMarkTests'` | D0 lifts (scratch: 11 tests in 2 suites listed plus dial marks) |
| 5 | `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes` | lift docs |
| 6 | `api` | `python3 scripts/check_public_api.py` | +4 / −0 (+2 on the adopt branch) |
| 7 | `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow literal |
| 8 | `pt-unchanged` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneTests` | forwarding keeps the five pins |
| 9 | `pt-pins` | `python3 scripts/compare_line_range.py 543f5c25d Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassSceneTests.swift 368 373` | pins unedited |
| 10 | `pt-forwards` | `git grep --no-index -c -F 'Mesh.beads(' -- Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassSceneCompiler.swift` | 2 call sites |
| 11 | `documented-decls-pt` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PendulumTimeglass --baseline .build/r03g2104-pt-api.txt --update` | 281, 0 undocumented |
| 12 | `host-visualcore-scenes` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests` | shared target |
| 13 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenSceneProbeTests` | phase 1: pieces and rules bound equal to the model |
| 14 | `build-scene` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | scene installs |
| 15 | `host-scene` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenSceneTests --skip PhaseGardenScenePinSetTests` | SC-001 … 005, 007; prints five digests |
| 16 | `host-scene-a2` | as `host-scene` | agreeing digests (RECORD rule) |
| 17 | `host-scene-r2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenSceneTests` | pins hold |
| 18 | `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenScenePinSetTests` | no RECORD |
| 19 | `probe-r2` | as `probe` (phase 2) | 342 PROBE lines equal to the model's `out.txt` values |
| 20 | `no-copy-pg` | `git grep --no-index -L -F -e 'polar(' -e 'Double.pi / 4' -e 'sin(' -e 'cos(' -e 'try!' -- Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneCompiler.swift` | no private spoke or glyph math |
| 21 | `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|WavefrontWeaver\|TimeLockLabyrinth\|PhaseGarden\|MoireObservatory'` (ci.yml:316 at the base; re-read at the scene commit) | ≤ 432 s or the move (D9) |
| 22 | `build-experience` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | experience installs |
| 23 | `sim-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhaseGardenSceneTests PhaseGardenExperienceTests --result-name r03g2104-sim-27-x` | pins and stills drawn on iOS 27.2 |
| 24 | `sim-26-x` | as `sim-27-x` with `sim-26.5`, `r03g2104-sim-26-x` | iOS 26.5 |
| 25 | `stills-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhaseGardenExperienceTests/PhaseGardenStillTests --result-name r03g2104-stills-27-x` (stills folder exported) | five PNGs |
| 26 | `stills-26-x` | as `stills-27-x` with `sim-26.5`, `r03g2104-stills-26-x`, folder `ios26` | five PNGs |
| 27 | `stills-copy-equal-27` | `python3 scripts/compare_stills.py --a docs/apps/phase-garden/stills/ios27 --b <export>/docs/apps/phase-garden/stills/ios27 --limit 0` | copy exact |
| 28 | `stills-copy-equal-26` | as row 27 with `ios26` | copy exact |
| 29 | `stills-compare` | `python3 scripts/compare_stills.py --dir docs/apps/phase-garden/stills` | runtimes within 2/255 |
| 30 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden --baseline .build/r03g2104-pg-api.txt --update` | about 283 (Core 212, Scene about 60, Experience 11), 0 undocumented |
| 31 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow literal |
| 32 | `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter PhaseGardenSceneTests.probeCompileTimeOfTheLargestLevel` | SC-008 printed |
| 33 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | reference chunk 1 |
| 34 | `reference-2-x` | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | reference chunk 2 |
| 35 | `docs` | `python3 scripts/validate_docs.py` | documents |
| 36 | `script-tests-a` | `--timeout 900`; `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (alone) | tools |
| 37 | `script-tests-b` | `--timeout 900`; `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (alone) | tools |
| 38 | `script-tests-c` | `--timeout 900`; `python3 scripts/test_scripts.py -k 'tool_tests_*'` (alone) | tools |
| 39 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | CI state (may be deferred: owner ruling 2026-12-26) |
| 40 | `pg-in-group` | `git grep --no-index -n -F -e 'PhaseGarden' -- .github/workflows/ci.yml` | which group runs the suites |
| 41 … 49 | `manifest-none-<slug>` | `git grep --no-index -L -F -e PhaseGarden -e PendulumTimeglass -e VisualCoreScenes -e MeshPlacement -e SpokeLayout -- docs/apps/<slug>/package-manifest.json` for each of the nine slugs written out | no packaged manifest names a changed path |
| 50 | `pg-core-unchanged-r2` | as row 3 | before the seal |
| 51 | `catalog` | `python3 scripts/build_catalog.py --check` (last, after any `planning_index.py build`) | catalog |
| F1 | `ci-mirror-e` (fallback) | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter '<group e filter>\|PhaseGarden'` (filter written out at the move) | group e ≤ 432 s |
| F2 | `ci-mirror-c-r2` (fallback) | row 21's filter without `PhaseGarden` | group c after the move |
| F3 | `ci-mirror-f` (fallback) | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhaseGarden'` | a new group f |
| F4 | `adopt-beads` (adopt branch only) | `git grep --no-index -n -F -e 'case badge' -- Packages/VisualCore/Sources/VisualCoreScenes/<adopted file>.swift` | the adopted builder carries the badge |

Fifty-one planned rows (rows 41 … 49 are nine), plus four conditional. Nine manifests at the base: bessel-fountain,
color-alchemy-spires, gradient-locksmith, harmonic-archipelago, harmonic-helix, phase-prism, polar-waveglass,
prism-symphony, ripple-clockwork. A `docs-r2` follows any document edit after row 35; `host-scene-r3` follows any
source edit after row 17.

## Order of work

1. Base: re-read HEAD, the ledger (`migration_ledger.py next`), R03-G20-04's state (bead branch). Rows 1 … 3.
2. **Bead branch.** If `git grep -n "func echoStack\|func beads" -- Packages/VisualCore/Sources` finds an installed
   lift (R03-G20-04 first): adopt it, add the `.badge` case only if missing, with that gate's pins and
   `pt-unchanged` equal (row F4); otherwise agent A writes the two lifts and their tests (contracts/beads.md,
   contracts/spoke-layout.md). Lead: rows 4 … 7, baseline +4, VisualCore README sentences; commit "lift".
3. Lead forwards Pendulum Timeglass's two echo loops to `Mesh.beads` (bit for bit). Rows 8 … 12; commit "forward".
4. In parallel (agents B, C, D, after step 2's commit): types, compiler, cache; fixtures and tests; probe. Lead adds
   `Package.swift` targets, then row 13 (phase 1: pieces and rules bound must equal the model before step 5).
5. Rows 14 … 16 (RECORD), pins written by the lead, rows 17 … 20; commit "scene"; row 21 before pushing it (D9;
   conditional move commit with F1 … F3).
6. Agent E: drawing and still test; lead: row 22; commit "experience".
7. Simulator route: export, rows 23 … 29; commit the stills and `SHA256SUMS`.
8. Rows 30 … 34 (reference chunk 2 from the clone).
9. Docs: `docs/automatedtesting.md`, README row and date, VisualCore README; row 35; rows 36 … 38 alone; row 39 (may
   be deferred); rows 40 … 50.
10. Converge (skill) until nothing is appended; reconcile amendments; `docs-r2`; `planning_index.py build`; row 51
    last; seal and record.

## Parallel work and ownership

At most five agents at once (A in step 2; B, C, D in step 4; E in step 6), one writer per file (table above). Agents
compile nothing heavy; they may run `python3 -I` over the model. The lead retests every agent file before a tick (an
agent's report is not evidence). Sim runs `sim-27-x` and `sim-26-x` in parallel; no host `swift test` while the
reference chunk or a sim run is active (the machine's measured slowdown). Script tests run alone.

## Open points for the lead (each with a recommendation)

- **O1 Bead builder name.** R03-G20-04 proposes `Mesh.echoStack(centres:boxed:…)`. Recommend `Mesh.beads(at:shapes:)`
  with `BeadShape` (adds the badge Phase Garden needs, one builder for both); record it in R03-G20-04's analyze as an
  amendment if this gate installs first.
- **O2 Cache capacity and key.** Recommend 256 entries and the intern table with a 4,096-id reset (D7); exact, no
  hash collision; reset clears both together.
- **O3 ANGLE frameworks in the export.** Unverified for an `ExperiencesRound03` export at plan. Recommend the APFS
  clone of step 3; if the export build fails resolving the binary targets, record the failure and copy the folder
  the error names, never symlink into ~/Documents.
- **O4 CI group.** Recommend measuring row 21 first; with Time-Lock Labyrinth in group e (R03-G20-04 Q1), group f for
  Phase Garden is the likely end; coordinate so only one gate edits `ci.yml` at a time.
- **O5 Pendulum Timeglass on the simulators after the forwarding.** Not planned: the forwarding is pure and proven bit
  for bit on the host (`pt-unchanged`, five pins); recommend `pt-sim-27-x` only if a reviewer asks.
- **O6 Contract compile.** Done for the two lifts in a scratch copy (research §Contract compile); recommend no further
  plan-time compile.
- **O7 Spec amendments A1 … A7.** Recommend analyze records them in the spec in place (book rule) before tasks.

## Complexity Tracking

No constitution violation; nothing to justify.
