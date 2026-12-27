# Implementation Plan: R03-G21-04 — Phase Garden: procedural geometry scene compiler

**Branch**: `main` (owner ruling 2026-11-11) | **Date**: 2026-12-26 | **Spec**: [spec.md](spec.md)
**Input**: Feature specification from `specs/r03-g21-04-procedural-geometry-scene-compiler/spec.md` (specify and
clarify sessions of 2026-12-26; clarify Q1 … Q5 binding) and the archived `/speckit-plan` prompt of R03-G21-04 with
its two canonical overrides (Auto-Creator.md §19.4).

## Summary

Phase Garden's flowers, gust dial, pollen links and the whole loop of bloom ticks become one deterministic, closed,
budgeted scene: a new `PhaseGardenScene` target compiles a level, a gust loop and a tick into seven part kinds
(ground, loop, pollen, flower, trail, cursor, verdict) with integer records, a records digest and a scene digest; a
`PhaseGardenExperience` target draws it through the shared `PartMeshDrawing` and writes five stills on iOS 27.2
(iOS 26.5 at X-R03-G21). Every phase, bloom, lone count and verdict is read from one `PhaseGardenRun.readout`
(Run.swift:145); the geometry never decides one. Two pure helpers are lifted into `VisualCoreScenes` before the scene is
written (owner ruling 2026-12-03; clarify Q1, Q2): the bead stack `Mesh.beads(at:shapes:)` with `BeadShape`, to which
Pendulum Timeglass's two echo loops forward bit for bit, and the spoke point
`SpokeLayout.point(around:radius:spoke:of:y:)`, whose first caller is Phase Garden and to which Pendulum
Timeglass's dial pointer forwards in the same commit. The plan's independent model
(`.autonomy/private/lead-scripts/g2104`, research §Model) reproduces the readout pins `790d7c7b…` and `4630d7a1…`, the
nine judgement digests and R03-G21-03's catalog digest `4bc24892…` before predicting; prediction digest
`010f56a3f4dad15253d8e8e81389b2264c55a3aca933a764ffea36a44be3e3f7`.

Predicted by the model (amendments A1 … A4 and A8 of research applied) and reproduced by the installed code
(`probe-r2`, all 342 lines equal): 800 curriculum focus scenes with row sums 1,201,391 /
941,759 / 680,367 / 529,455 vertices; 7 … 11 parts per scene; 0 step-downs; largest pg-096 target 9,887 / 7,799 /
5,487 / 4,263; rules bound 39,426 / 34,658 / 26,839 / 23,975 within the tiers' 196,608 / 117,964 / 68,812 / 39,321;
records digest `271add8b…` (the spec's); counts digest `ee693283…`; 2,245 cached keys over the witnesses, at most 38
per level; 311 witness steps that never rebuild ground, pollen or cursor; 342 probe lines.

## Technical Context

**Language/Version**: Swift 6 (strict concurrency), Swift Testing; the Xcode toolchain of the 2026-12-26 runs.
**Primary Dependencies**: `PhaseGardenCore` (R03-G21-01 … 03; read only), `VisualCoreScenes` (shared builders and
the two lifts), `VisualCoreMath` (`Vec3`, `Vec2`, `StableHash`), `VisualCoreSimulation` (`CurriculumText`,
`FamilyBudget`, `SceneRowPlan` inputs), `VisualCoreRendering` (iOS only: `PartMeshDrawing`, `MeshRenderer`).
**Storage**: none at run time; five PNG stills and their `SHA256SUMS` under `docs/apps/phase-garden/stills/ios27`
(new folder; `ios26` at X-R03-G21).
**Testing**: host `swift test` of `Packages/VisualCore` and `Packages/ExperiencesRound03` (filters per row);
simulator runs through the export's `scripts/xcodebuild_package.py` (iOS 27.2 only; the iOS 26.5 runs
and cross-runtime comparisons move to X-R03-G21, O5); the seven-step reference regression in two chunks (a VisualCore
change); script tests in three parts.
**Target Platform**: iOS 26.5 and 27.x (the unified app); the scene target is pure Swift and builds on macOS for host
tests; the experience target is empty on macOS (`#if os(iOS)` as Pendulum Timeglass's).
**Project Type**: shared-package lift plus a game's scene and experience targets in `Packages/ExperiencesRound03`.
**Performance Goals**: SC-R03G2104-008 compile of the largest curriculum scene (pg-096 target, tier 0) printed in a
release run (`compile-time`; measured value 12.390 ms); estimate under 15 ms on this Mac (Pendulum Timeglass's
largest, 8,312 vertices, 7.0 ms; scaled by vertex count). Debug test suites under 540 s per run (longest `pt-unchanged`,
192.1 s).
**Constraints**: closed, non-degenerate meshes on every part; every scene within `FamilyBudget.round3(.temporalPuzzles,
tier:)` (48 draw calls; vertices per tier above); deterministic bit for bit on host, iOS 27.2 and 26.5 (26.5 proven at
X-R03-G21); no clock, no randomness, no global state; geometry never decides a rule fact; no device run before
ImplementationLock-100.
**Scale/Scope**: 100 curriculum levels, 200 focus scenes per row, 1,696 tick scenes at row 3, 411 witness loops, ten
fixtures; 74 new public declarations in Phase Garden as the script counts them (Scene 63, Experience 11; contract §3)
and four in VisualCoreScenes (none on the adopt branch).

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

| File | Owner | New / edited | Lines (installed) |
|---|---|---|---|
| `Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement+Beads.swift` | agent A | new (`f622e65c3`) | 56 |
| `Packages/VisualCore/Sources/VisualCoreScenes/SpokeLayout.swift` | agent A | new (`f622e65c3`) | 25 |
| `Packages/VisualCore/Tests/VisualCoreScenesTests/MeshBeadsTests.swift` | agent A | new (`f622e65c3`) | 85 |
| `Packages/VisualCore/Tests/VisualCoreScenesTests/SpokeLayoutTests.swift` | agent A | new (`f622e65c3`) | 52 |
| `docs/api/visualcore-public-api.txt` | lead | edited (`f622e65c3`) | +4 |
| `Packages/VisualCore/README.md` (two sentences after the `LatticeLayout` sentence, now :902–907) | lead | edited | +6 |
| `Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassSceneCompiler.swift` (:306–318 and :580–587 forward to `Mesh.beads` through `echoShape`, the pointer :365–367 to `SpokeLayout.point`) | lead | edited (`0579eafa2`) | +25 / −23 |
| `Packages/ExperiencesRound03/Package.swift` (products now :103–104, targets from :175) | lead | edited (`e25067fa0` +16, `e4068247a` +17) | +33 |
| `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneTypes.swift` (kinds, roles, records, part, detail, error, snapshot, key) | agent B | new | 302 |
| `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneCompiler.swift` (constants, part builders, records, compile, camera, rules bound seam) | agent B | new | 756 |
| `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneCache.swift` | agent B | new | 238 |
| `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenSceneFixtures.swift` (sweep, tick sweep, step rows, cache walk statics; fixture helpers) | agent C | new | 1,208 |
| `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenSceneTests.swift` (US1 … US4, pins) | agent C | new | 1,593 |
| `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenScenePinSetTests.swift` | agent C | new | 19 |
| `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenSceneProbeTests.swift` (phase 1 and 2) | agent D | new | 442 |
| `Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenGeometryDrawing.swift` | agent E | new | 205 |
| `Packages/ExperiencesRound03/PhaseGarden/ExperienceTests/PhaseGardenStillTests.swift` | agent E | new | 185 |
| `docs/apps/phase-garden/stills/ios27/*.png` and its `SHA256SUMS` | lead (copied from the export) | new | 5 PNG |
| `.github/workflows/ci.yml` (conditional group move, D9) | lead | edited only if `ci-mirror-c` > 459 s | moved early at 455 s, to group g |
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
                       ├─ PhaseGardenCore
                       ├─ VisualCoreScenes
                       └─ VisualCoreMath
PhaseGardenSceneTests       → Scene, Core, VisualCoreScenes, VisualCoreMath, VisualCoreSimulation
PhaseGardenExperienceTests  → Experience, Scene, Core, VisualCoreRendering (iOS), VisualCoreScenes, VisualCoreMath,
                              VisualCoreTestSupport
```

No edge from a Core to a Scene, from a Scene to Rendering, or between games. Pendulum Timeglass gains no dependency.

## Decisions (ADR summary)

| # | Decision | Rejected | Source |
|---|---|---|---|
| 1 | One bead builder `Mesh.beads(at:shapes:)` with `BeadShape` (sphere, cube, badge) | `echoStack(centres:boxed:…)` with two shapes (no badge); a private loop | Q1, D0, O1 |
| 2 | `SpokeLayout.point` lifted; Phase Garden calls it and Pendulum Timeglass's dial pointer forwards to it | copy the pointer expression; leave Pendulum Timeglass's private copy | Q2 as amended at analyze, D0 |
| 3 | Seven part kinds, verdict only when synced or wilted | one mesh per scene; a verdict part for unsynced loops | clarification 2 |
| 4 | Records keyed cache with an intern table, capacity 256 | hash keys (collision risk); capacity 128 (152 needed) | D7, A3, A4 |
| 5 | Prefix `Bloom…` for public scene types | `Garden…` (Standing Wave Garden's) | D0, A7 |
| 6 | Simulator and reference chunk 2 from an export / clone outside ~/Documents | from the repository (hangs since 2026-12-26) | D15 |
| 7 | CI: measure group c, move by the rule only after a measurement | move first | Q4, D9 |

## Swift boundary and fail-closed paths

`BloomSceneCache.snapshot` and `PhaseGardenSceneCompiler.compile` are `throws(PhaseGardenSceneError)`; nothing is
built before validation passes (a refused call leaves `levelBuilds` and `partBuilds` unchanged). Mapping:
`MeshError` from any builder → `.mesh(part: "<kind> <index>", reason:)` through `SceneMeshBuild.closed`; the row plan →
`.budget(tier:vertices:)` (the last row's vertices) or `.mesh(part: "scene", reason:)`, since the error conforms to
`SceneBudgetFailure`; `FamilyBudget` lookup failure → `.tier`. No `try!`, no `fatalError`, no force unwrap in the Scene
target (`no-copy-pg` also greps `try!`). The experience's `render` catches and draws nothing on a refused snapshot
(Pendulum Timeglass's pattern).

## Context lifecycle and CPU / renderer isolation

The scene target is pure value code (`Sendable` snapshots; the cache is a final class used from one isolation domain,
documented, not `Sendable`). `PhaseGardenGeometryDrawing` is `@MainActor`, builds `MeshRenderer`s lazily per part
key through `PartMeshDrawing` and releases them in `teardown()`; a context loss rebuilds them from the last snapshot.
No GL call in the scene target; the still test reads pixels through the shared harness.

## Numeric stability

Research D10. Positions within 1e-9 in tests; digests bit for bit across host and iOS 27.2 (iOS 26.5 at X-R03-G21);
`sin π` residues are deterministic and identical on every platform.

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
- group c is mirrored before the scene commit is pushed (row 21); the move to group e (or a new group) is its own commit
  with `ci-mirror-e` and `ci-mirror-c-r2` (D9; O4).

Early warning: `probe` (phase 1) timing, `host-scene`'s first run time, `ci-mirror-c` above 432 s.

## Game identity

Phase Garden reads as a round garden bed seen from above at an angle: flowers on spokes, their bead trails running
straight outward tick by tick, the gust dial at the centre, gold rings where the garden blooms together. Bead shape
carries the bloom kind (sphere none, cube alone, glyph badge together), never colour alone; tags carry each flower's
glyph. Colours: `BloomColorRole` has one role per part kind, mapped to the seven colours of spec §GL-still acceptance;
hues per flower, a gust accent and separate sync and wilt colours belong to R03-G21-05's look.

## Simulator route (2026-12-26 environment)

`<export>` and `<clone>` stand for the relative path from the repository root to a `git archive HEAD` export and an
APFS clone of the repository kept outside `~/Documents` (the lead's scratch area; the exact relative path is recorded
in each attestation's argv, never in these documents). Steps (R04-F03 as run; R03-G16-06 plan):

1. Commit the sources and tests first (the export is of HEAD). No `.gitkeep`: the still test creates its folder, as
   Pendulum Timeglass's does (its still tests :147).
2. Replace the export: remove the old `vc-export` folder and extract `git archive HEAD` (whole tree) into it.
3. APFS-clone (`cp -c -R`) `External/projectm-ios/Build/ANGLEFrameworks` into the same relative place in the export
   (the VisualCoreRendering binary targets; not in an archive; O3, settled).
4. Warm the export up: its script with row 23's package, scheme and destination and `--action build-for-testing`
   (no `--only-testing`, which the script refuses there). It fills the DerivedData that row 23 uses, so that the
   540 s of row 23 hold no cold build. A shell step, not a run-check: the script has no `test-without-building`, so row
   23 stays the one attested build-and-test run.
5. Export `TEST_RUNNER_VC_WRITE_STILLS` in the shell (never in an argv) as the export's own
   `docs/apps/phase-garden/stills/ios27` for row 24 only; it is unset for row 23, which draws the same stills without
   writing them.
6. Run the export's script from the repository root by a relative path (rows 23, 24).
7. Copy the PNGs into the repository, write `SHA256SUMS` (`shasum -a 256 *.png`), compare (row 25).

Each tick records the exported HEAD and the tree hashes of `Packages/ExperiencesRound03`, `Packages/VisualCore` and
`Packages/VisualCoreRendering`. `stills-27-x` runs after `sim-27-x`.

As run (2026-12-26): one export of `e4068247a`, its folder and warm build shared with R03-G16-06, served rows 23 and 24.

## Host SwiftPM commands and timing

Estimates (debug, this Mac): `host-shared` 40 s with the build (scratch 33.9 s); `host-visualcore-scenes` 60 … 120 s;
`pt-unchanged` 100 … 140 s; `probe` 60 … 120 s; `host-scene` 100 … 170 s (D9: 1.7 × Pendulum Timeglass's 98.3 s) plus
the build; `ci-mirror-c` 500 … 570 s estimated, timed out at 540 s if it exceeds it (then the move is due anyway, and
the timeout is the measurement); `host-core` 60 s with the build (R03-G21-03: 52.7 s); `sim-27-x` 150 … 250 s after
the warm-up; `stills-27-x` 15 … 30 s.

Measured: `host-shared-r2` 11.1 s; `host-visualcore-scenes` 45.2 s; `pt-unchanged` 192.1 s; `probe` 21.7 s;
`host-scene-b` 129.9 s, `host-scene-a2-b` 122.7 s, `host-scene-r2` 136.7 s; `probe-r2` 128.4 s; `host-core` 40.5 s;
`sim-27-x` 160.1 s; `stills-27-x` 21.9 s; group c 455 s before the move, group g 150 s after it (research §Measurements
at implement).

## Run-checks

Every row is `python3 scripts/migration_ledger.py run-check --gate R03-G21-04 --name <name> -- <argv>` from the
repository root. A check whose argv has no `timeout 540` of its own takes `--timeout 540` before the `--`; the three
script-test runs take `--timeout 900`. Base commit `543f5c25d` (clarify); a later commit of another gate on a row's
paths replaces it in that row and is named in the tick (on the adopt branch rows 1 and 10 stand on R03-G20-04's
forwarding commit). Relative paths only; `<export>`/`<clone>` as above. **[L]** marks the rows of the lift branch.

| # | Name | Argv | Proves |
|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat 543f5c25d -- Packages/ExperiencesRound03/PhaseGarden Packages/ExperiencesRound03/PendulumTimeglass` | clean start |
| 2 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden --baseline .build/r03g2104-pg-api-before.txt --update` | 212 declarations, 0 undocumented |
| 3 | `pg-core-unchanged` | `git diff --exit-code --stat 543f5c25d -- Packages/ExperiencesRound03/PhaseGarden/Core Packages/ExperiencesRound03/PhaseGarden/CoreTests` | rule kernel untouched (rerun `pg-core-unchanged-r2` before the seal) |
| 4 | `host-shared` (rerun `host-shared-r2`) | `timeout 540 swift test --package-path Packages/VisualCore --filter 'MeshBeadsTests\|SpokeLayoutTests\|MeshDialMarkTests'` | D0 lifts, own or adopted (11 tests: 4 bead, 3 spoke, 4 dial-mark) |
| 5 [L] | `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes` | lift docs |
| 6 | `api` | `python3 scripts/check_public_api.py` | +4 / −0; on the adopt branch the committed baseline holds unedited |
| 7 [L] | `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow literal |
| 8 [L] | `pt-unchanged` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneTests` | forwarding keeps the five pins |
| 9 [L] | `pt-pins` | `python3 scripts/compare_line_range.py 543f5c25d Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassSceneTests.swift 368 373` | pins unedited |
| 10 | `pt-forwards` | `git grep --no-index -c -F 'try Mesh.beads(' -- Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassSceneCompiler.swift` | the printed count is 2 (exit 0 alone also holds for 1; doc comments do not match) |
| 11 [L] | `documented-decls-pt` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PendulumTimeglass --baseline .build/r03g2104-pt-api.txt --update` | 281, 0 undocumented |
| 12 [L] | `host-visualcore-scenes` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests` | shared target |
| 13 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenSceneProbeTests` | phase 1: pieces and rules bound equal to the first 8 lines of `probe.txt` |
| 14 | `build-scene` (passing record `build-scene-c`) | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | scene installs |
| 15 | `host-scene` (passing record `host-scene-b`) | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenSceneTests --skip PhaseGardenScenePinSetTests` | SC-001 … 005, 007; prints five digests |
| 16 | `host-scene-a2` (passing record `host-scene-a2-b`) | as `host-scene` | agreeing digests (RECORD rule) |
| 17 | `host-scene-r2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenSceneTests` | pins hold |
| 18 | `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenScenePinSetTests` | no RECORD |
| 19 | `probe-r2` | as `probe` (phase 2) | 342 PROBE lines equal, line by line, to the model's `probe.txt` (compared by the lead in a shell step, T-035) |
| 20 | `no-copy-pg` | `git grep --no-index -L -F -e 'polar(' -e 'Double.pi / 4' -e 'sin(' -e 'cos(' -e 'try!' -- Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneTypes.swift Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneCompiler.swift Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneCache.swift` | no private spoke or glyph math, no `try!`: all three names are printed (exit 0 alone also holds for one) |
| 21 | `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|WavefrontWeaver\|PhaseGarden\|MoireObservatory'` (ci.yml:316 since `5063511ad`; re-read at the run) | ≤ 432 s or the move (D9) |
| 22 | `build-experience` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | targets resolve (the experience is empty on macOS; its first real compile is `sim-27-x`) |
| 23 | `sim-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhaseGardenSceneTests PhaseGardenExperienceTests --result-name r03g2104-sim-27-x` | pins hold and stills are drawn on iOS 27.2; no stills folder exported, so nothing is written |
| 24 | `stills-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhaseGardenExperienceTests/PhaseGardenStillTests --result-name r03g2104-stills-27-x` (stills folder exported) | five PNGs; the five `PROBE still` hashes equal row 23's |
| 25 | `stills-copy-equal-27` | `python3 scripts/compare_stills.py --a docs/apps/phase-garden/stills/ios27 --b <export>/docs/apps/phase-garden/stills/ios27 --limit 0` | pixels equal; `SHA256SUMS` equals the five printed hashes (bytes) |
| 26 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden --baseline .build/r03g2104-pg-api.txt --update` | 286 (Core 212, Scene 63, Experience 11; contract §3), 0 undocumented |
| 27 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow literal |
| 28 | `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter PhaseGardenSceneTests.probeCompileTimeOfTheLargestLevel` | SC-008: the printed time is read against 50 ms in the tick; above it is a recorded finding, not a failed test |
| 29 [L] | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | reference chunk 1 |
| 30 [L] | `reference-2-x` | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | reference chunk 2 |
| 31 | `docs` | `python3 scripts/validate_docs.py` | documents |
| 32 | `script-tests-a` | `--timeout 900`; `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (alone) | tools |
| 33 | `script-tests-b` | `--timeout 900`; `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (alone) | tools |
| 34 | `script-tests-c` | `--timeout 900`; `python3 scripts/test_scripts.py -k 'tool_tests_*'` (alone) | tools |
| 35 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | CI state (may be deferred: owner ruling 2026-12-26) |
| 36 | `pg-in-group` | `git grep --no-index -n -E -e "filter: '.*PhaseGarden" -- .github/workflows/ci.yml` | exactly one filter line is printed, that of the group of row 21 or of the move (comments do not match) |
| 37 … 45 | `manifest-none-<slug>` | `git grep --no-index -L -F -e PhaseGarden -e PendulumTimeglass -e VisualCoreScenes -e MeshPlacement -e SpokeLayout -- docs/apps/<slug>/package-manifest.json` for each of the nine slugs written out | no packaged manifest names a changed path |
| 46 | `pg-core-unchanged-r2` | as row 3 | before the seal |
| 47 | `catalog` | `python3 scripts/build_catalog.py --check` (last, after any `planning_index.py build`) | catalog |
| 48 | `host-core` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenCoreTests` | R03-G21-01 … 03 unchanged (165 tests in 14 suites at R03-G21-03); numbered last so that no row moves, run before the scene commit |
| 49 | `pt-no-spoke-copy` | `git grep --no-index -L -F -e 'sin(' -e 'cos(' -e 'Double.pi' -- Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassSceneCompiler.swift` | no private spoke math is left: exit 0 and the file is printed; run with row 10 |
| F1 | `ci-mirror-e` (fallback) | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter '<group e filter>\|PhaseGarden'` (the committed filter written out at the move) | group e ≤ 459 s (above 432 s a warning) |
| F2 | `ci-mirror-c-r2` (fallback) | row 21's filter without `PhaseGarden` | group c after the move |
| F3 | `ci-mirror-g` (fallback; the letter is the next free one in ci.yml at that commit, f being Color Vaults') | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhaseGarden'` | the new group |
| F4 | `adopt-beads` (adopt branch only) | `git grep --no-index -n -F -e 'case badge' -- Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement+Beads.swift` | the adopted builder carries the badge |
| F5 | `ci-mirror-e-r2` (fallback, after F3) | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter '<group e filter>'` | group e without `PhaseGarden` again |

**Forty-nine planned rows** on the lift branch (rows 37 … 45 are nine), plus F1, F2, F3 and F5 by the CI rule. **Adopt
branch:** the eight [L] rows are not run, F4 is: 42 planned rows. A mirror that times out keeps its failed attestation;
`seal` lists it and seals on the passing rows. X-R03-G21 runs the scene digests and the
stills on iOS 26.5, writes `stills/ios26` and compares the runtimes (`compare_stills.py --dir`, 2/255). Nine manifests
at the base: bessel-fountain, color-alchemy-spires, gradient-locksmith, harmonic-archipelago, harmonic-helix,
phase-prism, polar-waveglass, prism-symphony, ripple-clockwork. A `docs-r2` follows any document edit after row 31;
`host-scene-r3` follows any source edit after row 17. At convergence (2026-12-27) rows 32 … 35, 46 and 47 are still to
come; row 21 is replaced by the move to CI group g.

## Order of work

As executed: the lift branch; commits `f622e65c3` (lift), `0579eafa2` (forward), `afd10abe9` (regression and phase-1
probe records), `e25067fa0` (scene), `e4068247a` (experience), `bc31ea373` (stills), `7b1a87b4c` (declarations) and
`aaf1f2d97` (docs). Row 21 did not run before the scene commit; the move to CI group g replaced it (T-036). The contract
compile of step 4 was
replaced by the build of the real sources (T-003).

1. Base: re-read HEAD, the ledger (`migration_ledger.py next`), R03-G20-04's state (branch). Rows 1 … 3.
2. **Branch.** `git grep -n "func beads\|enum SpokeLayout" -- Packages/VisualCore/Sources` prints nothing: lift branch.
   Agent A writes the two lifts and their tests (contracts/beads.md, contracts/spoke-layout.md). Lead: rows 4, 7, 12,
   baseline +4, VisualCore README sentences, rows 5, 6; commit "lift". It prints both: adopt branch, below.
3. Lead forwards Pendulum Timeglass's two echo loops to `Mesh.beads` and its dial pointer to `SpokeLayout.point`, one
   edit, bit for bit. Rows 8 … 11 and 49; commit "forward". Then
   at once the reference regression, rows 29 and 30 (chunk 2 from the clone): no later step changes VisualCore.
4. Lead: contract compile of the scene and experience in the export (O6; it may run beside step 2). Then in parallel
   (agents B, C, D): types, compiler, cache; fixtures and tests; probe. The manifest grows in three steps, because a
   declared target needs its folder: here only the test target `PhaseGardenSceneTests`, then row 13 (phase 1: pieces
   and rules bound must equal the model before step 5).
5. Manifest: product and target `PhaseGardenScene`. Rows 14 … 16 (RECORD), pins written by the lead, rows 17 … 20 and
   48; commit "scene"; row 21 before pushing it (D9; conditional move commit with F1 … F3, F5).
6. Agent E: drawing and still test; lead: manifest entries of `PhaseGardenExperience` and its tests, row 22; commit
   "experience".
7. Simulator route: export, warm-up, rows 23 … 25; commit the stills and `SHA256SUMS`.
8. Rows 26 … 28.
9. Docs: `docs/automatedtesting.md`, README row and date, VisualCore README; row 31; rows 32 … 34 alone; row 35 (may
   be deferred); rows 36 … 46.
10. Converge (skill) until nothing is appended; reconcile amendments; `docs-r2`; `planning_index.py build`; row 47
    last; seal and record.

### Adopt branch (R03-G20-04 lifted first; not taken)

R03-G20-04 then holds both lifts with their tests, +4 / −0 in the API baseline, the README sentences, both forwarded
Pendulum Timeglass loops, the forwarded dial pointer and the reference regression, each with its own attested rows. This
gate edits no file under `Packages/VisualCore`, `docs/api` or `PendulumTimeglass`.

| Row | Adopt branch |
|---|---|
| 1, 3 | run; row 1's base is R03-G20-04's forwarding commit |
| 4 | runs unchanged: the installed suites carry the same names (11 tests) |
| 5, 7, 8, 9, 11, 12, 29, 30 | not run; the tick names R03-G20-04's record of the same proof |
| 6 | runs; no baseline line is added |
| 10, 49 | run; row 10 prints 2, row 49 the file name |
| F4 | runs |
| all others | as on the lift branch |

A VisualCore change that this gate still needs would return it to the lift branch's rows 5, 7, 12, 29 and 30.

## Parallel work and ownership

At most five agents at once (A in step 2; B, C, D in step 4; E in step 6), one writer per file (table above). Agents
compile nothing heavy; they may run `python3 -I` over the model. The lead retests every agent file before a tick (an
agent's report is not evidence). No host `swift test` while the reference chunk or a sim run is active (the machine's
measured slowdown). Script tests run alone.

## Open points and the lead's rulings

- **O1 Bead builder name.** **Ruled:** `Mesh.beads(at:shapes:)` with `BeadShape`, the same API in both gates. This gate
  installed first and lifted it with `SpokeLayout` (`f622e65c3`); R03-G20-04 adopts both.
- **O2 Cache capacity and key.** **Ruled:** 256 entries and the intern table with a 4,096-id reset (D7); exact, no
  hash collision; the reset clears both together.
- **O3 ANGLE frameworks in the export.** **Settled (2026-12-26):** an `ExperiencesRound03` export with the APFS-cloned
  ANGLE frameworks built and ran a 61-test suite on iOS 27.2. Step 3 stands; never symlink into ~/Documents.
- **O4 CI group.** **Ruled:** measure row 21 first, then move by the rule of Q4; a new group takes the next free
  letter at that commit (R03-G16-06 takes f for Color Vaults). Only one gate edits `ci.yml` at a time. Groups c and e
  also move with R03-G20-04 and R03-G19-05, so filters, letters and the target group are read from `ci.yml` at the run.
- **O5 Simulator scope.** **Ruled:** no Pendulum Timeglass simulator run (the forwarding is pure and proven bit for bit
  on the host by `pt-unchanged`). Every iOS 26.5 run of this game (scene digests, stills) and the comparison between
  the runtimes move to X-R03-G21 (owner's faster-gates rule). The two iOS 26 steps inside `reference-2-x` stay: they
  belong to the seven-step reference regression every VisualCore change needs (CLAUDE.md rule 13).
- **O6 Contract compile.** Done for the two lifts (research §Contract compile). The scene and experience contract
  was not compiled separately: the real sources superseded it (T-003; `build-scene-c`, `build-experience`,
  `sim-27-x`). The public count is `documented-decls`' 286.
- **O7 Spec amendments A1 … A8.** **Applied at checklist** in the spec, in place.
- **O8 Ring segments.** **Ruled (accepted 2026-12-26):** ring segments 24, 24, 12, 12 on rows 0 … 3 (F25). The tick,
  sync and hold rings are polygons with a corner toward +z, and a flower ray meets a corner only if the segment count
  fits the ray angles; every multiple of 12 does for 2, 3 and 4 flowers. The counts first proposed missed the rays on
  two rows: 8 segments crossed two of three rays at 0.932 of the ring's radius, and 18 segments two of four at 0.985.
  Host test `ringsHaveACornerOnEveryRay` (FR-R03G2104-007). The model was rerun with these rows; the records digest is
  unchanged. Pendulum Timeglass keeps its own table.

## Complexity Tracking

No constitution violation; nothing to justify.
