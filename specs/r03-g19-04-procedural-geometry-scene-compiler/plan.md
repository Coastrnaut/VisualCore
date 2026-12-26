# Implementation Plan: R03-G19-04 — Pendulum Timeglass: procedural geometry scene compiler

**Branch**: `r03-g19-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`) | **Date**: 2026-12-26
| **Spec**: [spec.md](spec.md)

**Input**: the clarified spec (sessions of 2026-12-26, binding), the independent model
`.autonomy/private/lead-scripts/g1904` (prediction digest
`a99cf75d3fd26af8873994085d0d3abac64ac01bd12b84add76ab23c589c3f97` of `run_all.py`, reproduced unchanged at this
step; the plan's derived constants come from the new `derive.py`, which imports the model unchanged and prints its own
digest `f1a6d69dc09f40483b13dc2a38685db659b9ad7e6079ae2dba7d8588adc81af3`), the executed plan of R03-G17-04 (Photon
Orchard, the hue-glyph lift; close pending) and the plan of R03-G18-04 (Wavefront Weaver, in implement) as the pattern.
Facts were read at HEAD `215989dc4`, re-read at `d2ac2a4f4` and, at the checklist, at `6c6bad176` (after R03-G18-04's
lift `64eb91fc1`, which changed the API baseline, `Packages/VisualCore/README.md` and `VisualCoreScenesTests`); no
commit after the clarify commit `234d47211` touches the paths of `baseline`, `pt-core-unchanged`, `cv-pins` or
`po-pins`.

## Summary

The feature adds two targets to `Packages/ExperiencesRound03` in the shape of every round-three scene gate and lifts
one helper into VisualCore (research D0).

- **`MeshOutline.glyphShape(_:circumradius:)`** (VisualCoreScenes, `MeshOutline+HueGlyph.swift`): the four colour-free
  glyph outlines by shape index, today's `hueGlyph` body (MeshOutline+HueGlyph.swift:22–33) keyed by `shape`;
  `hueGlyph` forwards to it bit for bit. Its two callers, Color Vaults (ColorVaultsSceneCompiler.swift:340) and Photon
  Orchard (PhotonOrchardSceneCompiler.swift:468), are not edited; their pinned scene digests hold (`cv-unchanged`,
  `po-unchanged`).
- **`PendulumTimeglassScene`** (pure, host-testable). `PendulumTimeglassSceneCompiler.compile(level, schedule:, tick:,
  tier:)` returns a `TimeglassSceneSnapshot`: the ground (the bed), the frame (the beam of the pivots), the marks
  (glyph badges), the target window (one or two rails), one dial, one echoes and one pendulum part per pendulum, the
  cursor at the shown tick and, when `physicalJudge` is synced or contact, the verdict (rings or a square frame). Every
  record, the readout line and the judgement are read from one `PendulumTimeglassRun.readout` and `judge`.
  `TimeglassSceneCache` builds the four level-only parts once per detail row and each dial, echoes and pendulum part
  once per (row, kind, pendulum, slot flags or position) through the shared `MeshCache` (256 entries).
- **`PendulumTimeglassExperience`** (iOS only). `PendulumTimeglassGeometryDrawing` is a `RenderScene` over the shared
  `PartMeshDrawing`, framed with `SphereFraming` (Photon Orchard's drawing with Pendulum Timeglass's types and colours).

Every other mesh primitive, the merge, validation, digest, row fallback, batch planner, cache, renderer, still encoder
and coverage mask are the shared ones. Pendulum Timeglass was planned for CI group c with group e as the fallback
(clarify Q9); the mirror on the committed scene tree took 465.4 s, above the 459 s move line, so it moved to a new
group e in its own commit (research D9).

**Contract compile (plan step, 2026-12-26)**: the contract's public API and a full draft of the compiler were built in a
scratch copy of `Packages/VisualCore`, `Packages/VisualCoreRendering` and the Pendulum Timeglass, Photon Orchard and
Color Vaults folders of `Packages/ExperiencesRound03` (outside the repository, trimmed manifest, the ANGLE binary
targets resolved): `swift build --build-tests` exit 0 with the two new targets and the scene test target. The draft
reproduces the model in Swift: records digest `616bd199…` over the 200 curriculum scenes, counts digest `ab655c67…`,
row sums 707,161 / 535,273 / 424,769 / 312,833, no step-down, 119 verdict parts, the 15 pieces and the rules bound's
vertices on all four rows, the five still and five fixture records digests, 1,548 tick scenes with row-3 maximum
3,032, 1,795 cache keys and the 366-step check (dial 366, echoes 366, pendulum 343, verdict 159), the step-down seam
and the six refusal reasons. `MeshOutlineGlyphShapeTests` 5 of 5 and `MeshOutlineHueGlyphTests` 5 of 5 pass; with the
forwarding `ColorVaultsSceneTests` (61 tests in 6 suites) and `PhotonOrchardSceneTests` (31 tests in 3 suites) pass
with their pins. `check_public_api.py` on the copy: exactly one added VisualCoreScenes line (6,516 → 6,517), Pendulum
Timeglass 210 → 281 declarations (Scene 60, Experience 11), Photon Orchard 302 and Color Vaults 390 unchanged, 0
undocumented. The model's rules-bound triangles at rows 2 and 3 were wrong (research D6, spec amendment A1). No
repository file was changed by the plan step.

**As executed (2026-12-26):** the lift commit `64756e575` (T-003 … T-007), the scene commit `6b0fd7885` (T-008 …
T-025: the two scene sources, 31 scene tests and `PendulumTimeglassPinSetTests` with the five pins, the phase-2
probe), the CI move commit `1c6db33e2` and its records `a3ea8d45c` (T-026), all pushed; the experience (drawing,
still tests, `Package.swift` entries) is installed in the working tree (T-029) and committed with the stills at
T-030. The installed code reproduces every model value the probe prints (research D2 … D8); the measured times are in
research §Measurements at implement.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency, typed throws); no GLSL in this feature (the shared mesh program).
- **Primary Dependencies:**
  - `PendulumTimeglassScene` uses PendulumTimeglassCore (`PendulumTimeglassLevel`, `TimeglassSchedule`,
    `PendulumTimeglassRun.readout`/`judge`/`physicalJudge`/`readoutHash`/`applied`, `TimeglassReadout`,
    `TimeglassTick`, `TimeglassJudgement`, `PendulumTimeglassPuzzle.isBoard`'s order, `PendulumTimeglassCurriculum`
    in tests), VisualCoreScenes (`Mesh`, `Mesh.flatPrism`, `Mesh.extrusion`, `Mesh.bevelledBox`, `Mesh.sectorRing`,
    `Mesh.dialMark`, `Mesh.sphere`, `Mesh.capsule`, `Mesh.band`, `Mesh.merged`, `Mesh.translated(by:)`, the new
    `MeshOutline.glyphShape`, `MeshCache`, `SceneMeshBuild`, `SceneRowPlan`, `FamilyBudget`, `SphereFraming`,
    `MeshBounds`) and VisualCoreMath (`Vec3`, `Vec2`, `OrbitCamera`, `StableHash`, `BodyContact`).
  - `PendulumTimeglassExperience` uses the scene target plus, on iOS only, VisualCoreRendering (`RenderScene`,
    `PartMeshDrawing`, `RenderHost`, `StillImage`, `StillImageEncoder`, `MemoryWarningObserver`).
- **Storage:** none. Snapshots are not persisted; stills are written only into the folder named by an exported
  `TEST_RUNNER_VC_WRITE_STILLS` (an absolute folder path, one per runtime).
- **Testing:** Swift Testing; host `swift test`; simulators through `scripts/xcodebuild_package.py`; every run through
  `migration_ledger.py run-check` with an exact argument list (§Run-checks).
- **Target Platform:** iOS 26+ and a macOS 15 host; the experience target compiles to an empty module on macOS.
- **Project Type:** SwiftPM library targets inside the experience package of the one app (ADR-0009).
- **Performance Goals:** one tier-0 compile of pt-093's target (the largest curriculum scene, 6,726 vertices) under
  50 ms on the host in release (printed, not asserted; Photon Orchard's 7,486-vertex po-092 took 11.5 ms,
  `R03-G17-04.compile-time`; the scratch draft took 59.2 ms best of five in debug). **Measured at plan (scratch draft,
  debug):** the 800 focus compiles 31.7 s serially and 6.7 s in parallel; the 1,548 tick scenes, the 466-setting cache
  run and the 732 step-check compiles 50.1 s serially. Hence every sweep runs once per process in parallel (§Host).
  **Measured at implement (debug, run-check records):** in the full `host-scene*` runs the sweep took 40.3 … 56.7 s,
  the tick sweep 68.2 … 89.6 s, the step rows 31.6 … 35.8 s and the cache walk 24.0 … 27.8 s, computed while the
  other tests run; in `probe-r2` 15.4, 39.7, 6.3 and 2.7 s. `PROBE scene-compile-ms pt-093` printed 236.7 … 299.2 ms
  in debug during the sweeps; the release figure: 8.246 ms (`compile-time`, pt-093).
- **Constraints:** the "Temporal puzzles" budgets of tiers 0 … 3 (BatchPlanner.swift:118–121); no GPU, time or
  randomness in the compiler; one writer per file; lines ≤ 120; LF.
- **Scale/Scope:** at most 18 parts and draw calls and 24,535 vertices per scene at row 0 (rules bound, model and
  scratch); 8 … 18 parts over the curriculum.
- **Memory budget:** research D12: a snapshot ≤ 2.01 MB of CPU vertex and index data (rules bound, row 0); the cache
  ≤ 4.1 MB by `MeshCache`'s byte measure over a curriculum replay (152 entries of at most 27,136 bytes; under the
  rules the 32 MiB byte cap evicts first) plus the level-only parts ≤ 1,302 vertices per row; the GPU copies of a
  drawn scene ≤ 1.03 MB. Arithmetic only; device memory waits for ImplementationLock-100.
- **XcodeGen:** no app target links Pendulum Timeglass before its X gate (`project.yml` and `Catalog/registrations.json`
  do not name it), so `project.yml` is unchanged and no `xcodegen generate` runs.
- **Device automation:** prepared but disabled: no device task in this gate (§Host SwiftPM commands, last bullet).

## Constitution Check

| Principle | Result |
|---|---|
| I Proven renderer only | pass: the shared `MeshRenderer` through `PartMeshDrawing` on the GL ES → ANGLE → Metal path |
| II App-neutral public API | pass: `glyphShape` is game-neutral (a shape index, no hue); game types stay in `ExperiencesRound03`; reuse: the glyph outline lifted and adopted bit for bit through `hueGlyph` (D0); no private copy of an outline, sector ring, coverage mask, part drawing or cache (`no-glyph-copy-pt`) |
| II-a Preserve the reference | pass: `reference-1`, `reference-2` (VisualCoreScenes changes) |
| III GPU lifecycle and thread ownership | pass: GPU copies owned by the drawing's context, made, drawn and released only on the render host's main thread with that context current (`RenderScene` is `@MainActor`); released on warning, teardown, loss |
| IV Host-testable, test-first | pass: the compiler is pure; tests drafted before the code they prove; the phase-1 probe precedes the compiler |
| V Implementation before devices | pass: no device work and no device task; frame time and memory wait for ImplementationLock-100 |
| VI Evidence over assertion | pass: every count from the model, re-measured by the probe and asserted by tests |
| VII Accessible UI | pass: shape, count and place tell states apart (sphere or cube bob, sphere or box echo, tall or low sector, a glyph per pendulum, rings or a square frame), never colour alone; no controls here |
| VIII Public Apple APIs, privacy | pass: no network, tracking or purchase code |
| IX Bounded untrusted input | pass: tier, tick and schedule validated first (FR-012); bounded parts, echoes (≤ 121 per stack), sectors (≤ 8) and cache |
| X Licensing and provenance | pass: every mesh from the level's numbers and the repository's code |
| XI One app | pass: targets inside the experience package; no app target, bundle id, scheme or store listing |
| XII One purchase, no ads | pass: entitlement stays with the shared purchase controller, untouched; no ad or tracking code |
| XIII Code-driven visuals | pass: every mesh from the level's numbers and the shared builders; no asset; identity kept (§Game identity) |

Re-check after design: unchanged (pass).

## Project Structure

### Documentation (this feature)

```text
specs/r03-g19-04-procedural-geometry-scene-compiler/
  spec.md  plan.md  research.md  data-model.md  quickstart.md  contracts/scene.md  checklists/  tasks.md
```

### Source Code (repository root)

```text
Packages/VisualCore/
  Sources/VisualCoreScenes/MeshOutline+HueGlyph.swift                   (agent A drafts, lead installs) glyphShape
  Tests/VisualCoreScenesTests/MeshOutlineGlyphShapeTests.swift          (agent A) host tests
  README.md                                                             (lead) glyphShape sentence (after :833)
Packages/ExperiencesRound03/
  Package.swift                                                         (lead) 2 products, 2 targets, 2 test targets
  PendulumTimeglass/Scene/PendulumTimeglassScene.swift                  (agent B) kinds, roles, records, snapshot
  PendulumTimeglass/Scene/PendulumTimeglassSceneCompiler.swift          (agent B) layout, parts, compile, cache
  PendulumTimeglass/SceneTests/PendulumTimeglassSceneTests.swift        (agent C) host and simulator tests, pin set
  PendulumTimeglass/SceneTests/PendulumTimeglassSceneProbeTests.swift   (agents E1, E; lead) the probe
  PendulumTimeglass/Experience/PendulumTimeglassGeometryDrawing.swift   (agent D) iOS RenderScene
  PendulumTimeglass/ExperienceTests/PendulumTimeglassStillTests.swift   (agent D) stills, release and rebuild
docs/api/visualcore-public-api.txt                                      (lead) +1 declaration line (D0)
docs/apps/pendulum-timeglass/stills/{ios27,ios26}/pt-0X1.png, SHA256SUMS (lead) 10 PNGs under VC_WRITE_STILLS
README.md, docs/automatedtesting.md                                     (lead)
```

**Structure Decision**: the per-game `Scene` / `Experience` target pair of every round-three scene gate; the shared
glyph outline in VisualCoreScenes. Pendulum Timeglass has no package manifest (`docs/apps/pendulum-timeglass/` does
not exist; it is packaged at its X gate) and is not a registered candidate before R03-G19-10, so no presenter, no
`Catalog/registrations.json` entry, no `RealCatalogTests` registrations line, no `test_scripts.py` linked product, no
`project.yml` link and no `xcodegen generate` belong to this gate. None of the nine manifests under `docs/apps/` names
`PendulumTimeglass`, `VisualCoreScenes` or `MeshOutline` (checked at `d2ac2a4f4`), so the lift refreshes none (row
45, conditional).

## Architecture and data flow

```text
PendulumTimeglassLevel + TimeglassSchedule + tick + tier
      │  (read only; tier, tick, then the board checks of isBoard split by reason, research D5)
      ▼
PendulumTimeglassSceneCompiler ── lineX / tickZ ──▶ world positions (pitch 1, tick pitch 0.5, present z 1.0; D1)
      │── readout / readoutHash / judge ──▶ echo, pendulum, dial, cursor, verdict records, readout, judgement
      │── ground: flatPrism(bed rectangle, 0.10) ─────────────────────────────────────────────────────▶ ground 0
      │── frame: bevelledBox((W + 0.40) × 0.12 × 0.12) at (0, 1.90, 1.0) ───────────────────────────────▶ frame 0
      │── marks: per pendulum flatPrism(glyphShape(k, 0.30), 0.04) at its mark ──▶ merged ───────────────▶ marks 0
      │── window: bevelledBox rail at z(first) (+ z(last)) ──▶ merged ──────────────────────────────────▶ window 0
      │── dial k: sectorRing(L sectors, 0.18 held / 0.06 free) + glyph badge ──▶ merged ─────────────────▶ dial k
      │── echoes k: per tick 0 … H dialMark(sphere 0.12 / box 0.20 when held into t) ──▶ merged ─────────▶ echoes k
      │── pendulum k: shadow band + capsule rod + dialMark bob (sphere / cube if locked) + glyph tag ─────▶ pendulum k
      │── cursor: capsule across the line at z(t) + one pointer sphere per dial on spoke t mod L ─────────▶ cursor 0
      │── verdict: synced → rings at the marks at z(t); contact → one square frame (halfway for a swap) ─▶ verdict 0
      │── SceneMeshBuild.closed per part ──▶ SceneRowPlan.firstFitting(budget of tier k) ──▶ step down or refuse
      ▼
TimeglassSceneSnapshot (parts, records, detailTier, counts, bounds, recordsDigest, digest) ◀── TimeglassSceneCache
      │                                           (level parts per row; MeshCache of dial, echoes, pendulum parts)
      ▼
PendulumTimeglassGeometryDrawing (iOS RenderScene) ── PartMeshDrawing<TimeglassPartKey> ── one Lambert MeshRenderer
Stills test ── RenderHost.renderOffscreen ── ProjectedCoverage (VisualCoreScenes) ── StillImageEncoder (PNG)
```

Call flow of a toggle (R03-G19-06 will drive it): play applies a `PendulumTimeglassAction` → new `TimeglassSchedule`
(`PendulumTimeglassRun.applied`, PendulumTimeglassRun.swift:185) → `cache.snapshot(schedule:tick:tier:)` builds the
toggled pendulum's dial and echoes parts for its new slot-flag mask and its pendulum part for its new position at the
tick, when those keys are new (the other keys hit `MeshCache`), plus the cursor, the verdict and every record →
`drawing.update(snapshot)` rebuilds only renderers whose mesh changed (on all 366 witness steps at the window's first
tick: only the toggled pendulum's dial and echoes, its pendulum part on 343, the verdict on 159; model and scratch).
Scrubbing the tick (Q8) changes only the cursor, the pendulum parts (a position key each) and nothing else.

## Package dependency graph

```text
VisualCoreMath ◀── VisualCoreScenes (MeshOutline.glyphShape, MeshCache, SceneRowPlan, ProjectedCoverage)
VisualCoreMath, VisualCoreSimulation ◀── PendulumTimeglassCore (R03-G19-01 … 03, unchanged)
PendulumTimeglassCore, VisualCoreScenes, VisualCoreMath, VisualCoreSimulation ◀── PendulumTimeglassScene
PendulumTimeglassScene, VisualCoreRendering (iOS) ◀── PendulumTimeglassExperience
VisualCoreScenes ◀── ColorVaultsScene, PhotonOrchardScene (call hueGlyph, now forwarding to glyphShape)
VisualCoreScenes ◀── VisualCoreRendering (PartMeshDrawing) ◀── PendulumTimeglassExperience
```

`Package.swift` entries (lead), next to `PendulumTimeglassCore` (product at :87–88, target at :169–179 at
`d2ac2a4f4`; re-read at install, the file is shared with other gates; installed: the comment and the two products at
:92–94, the scene target :187–193, its test target :194–200, the experience target and test target :201–215, the
experience lines in the working tree until T-030):

- products `.library(name: "PendulumTimeglassScene", …)`, `.library(name: "PendulumTimeglassExperience", …)` under
  the comment "R03-G19-04: Pendulum Timeglass's scene compiler and its GL drawing.";
- `.target(name: "PendulumTimeglassScene", dependencies: ["PendulumTimeglassCore", VisualCoreScenes, VisualCoreMath,
  VisualCoreSimulation], path: "PendulumTimeglass/Scene")` (VisualCoreSimulation for the shared
  `CurriculumText.joined`, analyze A3);
- `.testTarget(name: "PendulumTimeglassSceneTests", dependencies: ["PendulumTimeglassScene", "PendulumTimeglassCore",
  VisualCoreScenes, VisualCoreMath, VisualCoreSimulation], path: "PendulumTimeglass/SceneTests")`, first without
  `PendulumTimeglassScene` for the phase-1 probe (SwiftPM refuses a target without sources; R03-G10-04 U1);
- `.target(name: "PendulumTimeglassExperience", dependencies: ["PendulumTimeglassScene", "PendulumTimeglassCore",
  VisualCoreRendering (iOS only), VisualCoreScenes, VisualCoreMath], path: "PendulumTimeglass/Experience")`, added
  with its first real sources;
- `.testTarget(name: "PendulumTimeglassExperienceTests", dependencies: ["PendulumTimeglassExperience",
  "PendulumTimeglassScene", "PendulumTimeglassCore", VisualCoreRendering (iOS only), VisualCoreScenes,
  VisualCoreMath], path: "PendulumTimeglass/ExperienceTests")`, added with the still tests: the list of
  `PhotonOrchardExperienceTests` (Package.swift:223–229).
- Above, `VisualCoreScenes`, `VisualCoreMath` and `VisualCoreSimulation` stand for `.product(name: …, package:
  visualCore)`, and `VisualCoreRendering (iOS only)` for `.product(name: "VisualCoreRendering", package:
  "VisualCoreRendering", condition: .when(platforms: [.iOS]))`, exactly as in the Photon Orchard entries
  (Package.swift:192–229). The first three entries compiled in the scratch contract compile; the experience test
  target is Photon Orchard's list renamed.

## Decisions (ADR summary)

No repository ADR is added: the packaging is ADR-0009's, and the lift follows the reuse ruling of 2026-12-03.

| Decision | Choice | Record |
|---|---|---|
| Glyph outline | lifted as `MeshOutline.glyphShape`; `hueGlyph` forwards bit for bit; Color Vaults and Photon Orchard unedited | research D0, clarification 6 |
| Layout | fixed line, pitch 1, ticks at z 0.20 − 0.5 t, present plane z 1.0, dials at z 2.40 | D1, clarification 1 |
| Parts and shapes | nine kinds; shape codes the state, not colour | D2, clarification 2 |
| Records and digest | integer records; float mesh digests pinned bit for bit | D3, D11, clarification 5 |
| Run as geometry | one readout per snapshot; held flags from `TimeglassTick.held` (slot (t − 1) mod L); verdict from `physicalJudge` only | D4, clarification 3, counterexamples 1 … 3 |
| Detail rows | four rows; no curriculum or legal scene steps down | D6, clarification 4 |
| Cache | level parts per row; dial, echoes, pendulum parts in one `MeshCache` of 256 entries keyed ((row · 3 + kind) · 4 + pendulum) · 256 + value | D7 |
| Echo stack | built in the game (not lifted) | clarify Q7 |
| Shown tick | any tick 0 … H; sweeps at the focus tick | clarify Q8 |
| CI | planned group c, fallback group e by the mirror rule; moved to group e (group c mirror 465.4 s > 459 s; `1c6db33e2`; group e 143.3 s, group c 331.6 s) | D9, clarify Q9 |
| Stills | five band leaders at their targets and synchronizing ticks, 256 × 256, tier 0 | D8, spec §GL-still acceptance |

## Swift boundary and fail-closed paths

The precise public API is in [contracts/scene.md](contracts/scene.md). Fail-closed paths:

- `MeshOutline.glyphShape` throws `.invalidInput` (from `polar`) for a circumradius that is not finite and positive,
  before any point is returned; any `shape` is accepted (0 … 2 their shapes, every other value the diamond, as
  `hueGlyph` today). Its callers here use 0.30, 0.16 and 0.10, so the refusal cannot fire (`glyphShapeMatchesHueGlyph`).
- `compile` validates the tier, the tick, then the schedule (research D5), and throws `.tier`, `.tick` or
  `.schedule(reason:)` on the first bad value, before running the level or building any mesh;
  `FamilyBudget.round3`'s error maps to `.tier`. After the checks the order is the budget lookup, the records (one
  readout, one readout hash, one judgement), then per detail row the parts and the batch plan
  (`SceneRowPlan.firstFitting`); a part caught from `MeshCache` becomes `.mesh(part: "<kind> <k>", …)` through
  `cacheFailure` (contract §3).
- A shared shape error or a failed closure check throws `.mesh(part: "<kind> <index>", reason:)` through
  `SceneMeshBuild.closed`; no partial snapshot is returned.
- A plan above the tier budget steps down one row at a time; past row 3 it throws `.budget(tier:vertices:)`; another
  plan error throws `.mesh(part: "scene", …)`.
- A level is valid by construction (`PendulumTimeglassLevel.init` throws, PendulumTimeglassLevel.swift:214), so the
  compiler does not re-check it; a schedule is re-checked because it comes from play or persistence.
- The drawing records `failureReason` on a thrown setup, build or draw, releases every GPU copy and draws only the
  clear colour until the next `setup`; the snapshot and the play state are untouched.

There is no GLSL boundary in this feature: the shared mesh program draws the parts (ghost translucency, trails,
emission and tick interpolation are R03-G19-05).

## Context lifecycle and CPU / renderer isolation

`PartMeshDrawing` (PartMeshDrawing.swift:44) holds one renderer per part key, built in the context that is current
when it draws. As in Photon Orchard, `setup` clears an earlier failure and starts observing memory warnings; `render`
resets the GL state and draws the parts through `PartMeshDrawing.draw` with the `SphereFraming` camera of the
snapshot's bounds, building changed parts lazily; it releases everything on `teardown`, on a memory warning and on
context loss, and rebuilds from the CPU snapshot on the next `render`. The CPU snapshot never depends on the GPU: the
compiler runs without a context on the host, and the drawing only reads snapshots
(`compilingLeavesThePlayStateUnchanged` and the still tests' release and rebuild prove both sides). Thread affinity:
`PendulumTimeglassGeometryDrawing` is `@MainActor` like `RenderScene`, and every GL call runs on the render host's main
thread with the drawing's context current; a Swift actor alone is not taken as the EGL-thread guarantee (constitution
III), the render host's ownership is. The compiler and the snapshot are `Sendable` values with no GL and no thread
affinity. `TimeglassSceneCache` is a non-`Sendable` final class because the shared `MeshCache` is a non-`Sendable`
class meant for one actor (MeshCache.swift:18–21); it is owned by one actor (the presenter on the main actor from
R03-G19-06; one test or one level's parallel task at a time in the tests) and never shared.

## Numeric stability

Research D10: integer records (positions, held and slot flags, locks, marks, tick and slot, verdict, readout hash,
judgement); binary64 positions from integers and decimal constants (X(x) = x − (W − 1) ÷ 2 exact, z_t = 0.20 − 0.5 t
one rounding, the swap midpoint (z_{t−1} + z_t) ÷ 2), the cursor pointer's libm `sin`/`cos` of 2π s ÷ L, and the
shared builders' libm `cos`/`sin` (spheres, capsules, bands, sector rings) and `sqrt` (capsule frame), equal on the
host, iOS 27.2 and 26.5 in every earlier round-three scene. No float decides a position, hold, contact or verdict.
Tests compare positions within 1e-9 and the five scene digests bit for bit. The model hashes integers only.

## Fixtures

- The 100 levels of the stored curriculum (`PendulumTimeglassCurriculum.load()`, PendulumTimeglassCurriculum.swift:678;
  catalog digest `1a6bfd92…` pinned in R03-G19-03), at their start and target schedules at the focus tick, at every
  tick 0 … H of those 200 schedules (1,548 scenes at row 3) and along their witnesses (466 settings, 366 steps).
- Literal levels in the scene tests (`TimeglassSceneFixtures`, not shared with `PendulumTimeglassCoreTests`):
  `r03-g19-fx-small`, `r03-g19-cx-swap`, `r03-g19-cx-after`, `r03-g19-locked` and `r03-g19-wide` (every maximum at
  once), each copied from `PendulumTimeglassTestFixtures.swift` (`TimeglassFixtures`, :57, :69, :86, :111, :127) with
  its fingerprint pinned to R03-G19-01's (PendulumTimeglassLevelTests.swift:33, :34, :36, :39, :41); fx-small's
  solution `-|-|2|1,2` (:64) and cx-after's solution `1|0` as literals. Model counts (rows 0 and 3): fx-small start
  5,304 / 7,232 and 2,276 / 2,500 (tick 6, contact), solution 5,498 / 7,200 and 2,470 / 2,516 (tick 11); cx-swap start
  2,987 / 4,188 and 1,225 / 1,316 (tick 3, swap frame, `impossible`); cx-after solution 3,060 / 4,132 and 1,298 /
  1,292 (tick 3); wide start 17,831 / 26,544 and 7,987 / 10,196 (tick 60, 121 echoes per stack). Reproduced by the
  scratch draft.
- The rules bound is not a level (four pendulums with 121 echoes each at loop 8 on a 24-wide line, three locked):
  `rulesBoundFitsEveryTier` and the probe build its 18 parts from the compiler's internal part builders with synthetic
  inputs (contract §3) and compare 24,535 / 22,547 / 15,477 / 14,233 vertices and 36,488 / 33,876 / 9,688 / 8,036
  triangles.
- Pinned values: the five scene digests (RECORD rule, D11); asserted model values: row sums, extremes, the still and
  fixture records digests, the curriculum records digest `616bd199…` and counts digest `ab655c67…` (D3), the 1,795
  cache keys, the step counts 366 / 366 / 343 / 159, the counterexample counts 3,175 of 8,529, 1 of 75, 1 of 100.

## Pre-mortem: Temporal puzzles visual complexity

Six months on, a timeglass reads as a blue pile. The echo stacks are the run, yet this feature draws every echo of every
pendulum in one opaque Lambert colour along a 0.5-pitch time axis: r03-g19-wide stacks 121 echoes per pendulum over 60
world units of depth, where near echoes hide far ones and two pendulums' stacks cross on shared positions; the rod
(0.06) and the cursor (0.05) span only 0.59 and 0.49 px in a 256-pixel still of pt-081 (1.2 and 1.0 px in pt-001's); the
verdict rings (0.21) sit at the same height as the echoes they mark.

- **Mitigations here:** shape codes every state (sphere or box echo, sphere or cube bob, tall or low sector, a glyph per
  pendulum on its mark, tag and dial, rings or a square frame halfway for a swap); echoes are 0.24 wide on a 1.0 pitch
  (0.76 gaps across, 0.26 along time), so stacks read as dotted lines; the cursor pointer names the slot on every
  dial; the coverage test compares the GL frame with the CPU projection, so sub-pixel shapes count the same on both
  sides; the scene digest and records pin every echo, so a later look cannot drop one silently.
- **Mitigations deferred:** ghost translucency fading with age, trails and the interpolation between ticks
  (R03-G19-05); a camera that frames the shown tick and touch on dials (R03-G19-06); motion (R03-G19-07).
- **Early warning:** the pt-081 still (four pendulums, 18 parts, radius 10.27) is committed for review; the probe prints
  each still's part counts; if R03-G19-05 cannot show which echo belongs to which pendulum at 256 px, the echo size,
  the stack height or the camera is revisited there with new pins, never here silently.

## Game identity

- **Mechanic** (R03-G19-01, unchanged here): pendulums swing one position per tick in exact triangle waves; the player
  edits a repeating loop of hold slots within a toggle budget; the run fails at the first contact (shared position or
  swap) and wins at the first tick inside the window where every bob stands on its mark. The scene shows exactly that:
  the echo stacks are the run, the dials are the loop, the cursor is the shown tick and its slot, the verdict is
  `physicalJudge`.
- **Geometry signature:** the shared glyph outline and sector ring are outlines, not identity. Color Vaults draws
  hexagonal chambers, hue beacons and gate rings of colour tiles; Photon Orchard lanterns, glass prisms and light
  tubes; Pendulum Timeglass draws hanging pendulums under a beam over a line, their shadows, a receding stack of motion
  echoes over the run, timeglass dials of hold slots and the rails of the target window. Time-Lock Labyrinth (R03-G20)
  shares the timeline and contact rule but has no scene yet.
- **Shader signature:** none in this gate (no GLSL; the shared GLSL ES 3.00 mesh program draws Lambert colours per
  role). The signature (ghost echoes, trails, emission) is R03-G19-05's.

## Host SwiftPM commands, simulator matrix and device automation

- Host: `swift test --package-path Packages/VisualCore --filter 'MeshOutlineGlyphShapeTests|MeshOutlineHueGlyphTests'`;
  `swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsSceneTests`; `--filter
  PhotonOrchardSceneTests`; `--filter PendulumTimeglassSceneProbeTests`; `--filter PendulumTimeglassSceneTests` (with
  `--skip PendulumTimeglassPinSetTests` before the pins).
- Scope of `--filter PendulumTimeglassSceneTests`: the filter is a regular expression over `<target>.<suite>/<test>`,
  so it selects the whole test target: the scene suite, `PendulumTimeglassPinSetTests` (unless skipped) and the probe
  `PendulumTimeglassSceneProbeTests`. From phase 2 the probe reads the same `static let sweep` and `tickSweep`, so the
  800 and 1,548 scenes are compiled once per process. `pinnedDigests`, `pinnedIndices` and
  `probeCompileTimeOfTheLargestLevel` never read them, so `pin-set` and `compile-time` do not compute them.
- Time against the 540 s limit (`timeout 540` counts the build): R03-G17-04 measured elapsed `host-scene-r3` 60.4 s,
  `pin-set` 8.1 s, `probe-r2` 52.9 s, `cv-unchanged` 93.8 s, `host-shared` 11.6 s, `host-visualcore-scenes` 29.8 s,
  `build-experience` 123.0 s, `type-check-scan` 20.5 s, `compile-time` 70.4 s (ledger records `R03-G17-04.*`).
  Estimated here: the sweep 7 … 15 s and the tick sweep 3 … 8 s in parallel (scratch 6.7 s for 800 compiles in debug);
  the cache over all 466 witness settings and the 366 steps 8 … 15 s in parallel per level (50.1 s serially);
  `host-scene*` 50 … 130 s; `probe-r2` 40 … 100 s; `cv-unchanged` about 95 s and `po-unchanged` about 60 s (scratch
  63.7 s and 53.7 s of test time); all below the 432 s warning. **Measured** (elapsed of the run-check records):
  `host-shared` 7.5 s, `host-visualcore-scenes` 29.4 s, `cv-unchanged` 83.2 s, `po-unchanged` 65.1 s, `probe` 12.5 s,
  `build-scene` 9.7 s, `host-scene` 98.3 s, `host-scene-a2` 93.7 s, `host-scene-r2` 100.4 s, `pin-set` 11.9 s,
  `probe-r2` 87.2 s, `host-scene-r3` 114.3 s, `pin-set-r2` 8.8 s, `build-experience` 6.4 s; the walks inside them as
  in §Technical Context; none near 432 s, so nothing was split.
- Shared statics against the 30 s per-test rule: the scene suite's first reader of `sweep` waits about 7 … 15 s; the
  witness cache walk runs once inside `promisedProbeLines` and the 366-step walk once inside `stepRows` (contract §6;
  analyze A1); from phase 2 the probe's `probeCacheAndSteps` prints their lines and times a serial, single compile of
  the 466 witness settings at tier 3 (`PROBE replay-all-ms`, about 8 … 15 s). A scene-suite test above 30 s whose time
  is the wait for a shared `static let` is recorded in research (recorded: research §Measurements at implement; the
  tests that read the walks report 33 … 99 s, `probeCacheAndSteps` 11.2 s in `host-scene-r3`). No test is
  shortened. Logged counts expected (analyze A8), and logged at implement for every host run: `host-shared` 10 tests in
  2 suites, `host-visualcore-scenes` 836 in 83, `probe` 1 in 1, `host-scene` 32 in 2, `host-scene-r2` 33 in 3,
  `pin-set` 1 in 1, `probe-r2` 2 in 1, `host-scene-r3` 34 in 3; each simulator run 34 in 3 and 3 in 1 (`sim-27` and
  `sim-26` logged 34 in 3 and 3 in 1). A run
  above 432 s is split by suite (`host-scene*` with `--skip
  'PendulumTimeglassPinSetTests|PendulumTimeglassSceneProbeTests'`, the probe then only as `probe-r2`).
- Simulators (by runtime, never by an identifier): `sim-27.2` and `sim-26.5` through `scripts/xcodebuild_package.py
  --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --action test --only-testing
  PendulumTimeglassSceneTests PendulumTimeglassExperienceTests`; the two runtimes may run in parallel (separate
  DerivedData per destination; owner ruling of 2026-11-14, CLAUDE.md rule 7); no system accessibility audit
  (`VC_RUN_AUDITS` unset). `xcodebuild_package.py` has no `--max-seconds`, so these runs take run-check's `--timeout
  540`. R03-G17-04's `sim-27` and `sim-26` took 440.6 s and 427.0 s in parallel (after a foreign load); if a parallel
  pair passes 432 s again they run one after the other (a scheduling change, no test change). Measured: 147.8 s and
  134.4 s in parallel. Still tests run only on
  `sim-27.2` and `sim-26.5` (never on the host: the experience target is empty on macOS).
- Device automation (prepared, disabled): no device task in this gate. The header note of tasks.md records that frame
  time and memory of pt-093's target on D1 → D2 → D3 belong to the device campaign after `python3
  scripts/migration_ledger.py guard-device` passes (ImplementationLock-100); before that the guard refuses,
  `xcodebuild_package.py` refuses physical destinations, and nothing is installed on a device. The still tests are the
  automation a device run would reuse (`--only-testing PendulumTimeglassExperienceTests/PendulumTimeglassStillTests`),
  with a device destination only after the guard passes.

## Run-checks

Every check: `python3 scripts/migration_ledger.py run-check --gate R03-G19-04 --name <name> [--timeout S] --
<argv>`, with exactly this argv (relative paths, no shell, no pipe, no `bash -c`, no `python3 -c`, no inline script).
A check whose argv does not start with `timeout 540` runs with run-check's `--timeout 540` (its default is 600 s),
except `script-tests-a/b/c`, which take `--timeout 900`. Names: a rerun after a failure or a change takes the next free
`-rN` of its stem, with three exceptions where `-r2` is a planned run: the RECORD runs are `host-scene`,
`host-scene-a2`, then `host-scene-a3`, `-a4` … for each RECORD run that failed or whose digests disagree
(`host-scene-r2` is the run with the pins; its reruns are `host-scene-r3` …); the phase-1 probe's reruns are
`probe-a2`, `probe-a3` … (`probe-r2` is phase 2; its reruns are `probe-r3` …); and a rerun of `ci-mirror-c` after a
failure that is not the move is `ci-mirror-c-a2` … (row 44's `ci-mirror-c-r2` is the run on the committed move;
analyze A9). `<base>` is `234d47211` (the clarify
commit; no later commit touches the paths of rows 1, 3, 9 and 11 at `d2ac2a4f4`, and the plan commit adds spec
documents only). Base rule: just before each of rows 1, 3, 9 and 11 runs, `git log -1 --format=%h 234d47211..HEAD --`
with that row's paths is read; if it prints a commit (for example R03-G17-04's close or R03-G18-04's forwarding under
`PhotonOrchard/`), that commit replaces `234d47211` in that row's argv and is named in the tick. 42 planned checks
(rows 1 … 42), two for the CI fallback only (rows 43 … 44) and one conditional row (45).

| # | Name | Argv | Proves |
|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat 234d47211 -- Packages/ExperiencesRound03/PendulumTimeglass Packages/VisualCore/Sources/VisualCoreScenes/MeshOutline+HueGlyph.swift Packages/VisualCore/Tests/VisualCoreScenesTests/MeshOutlineHueGlyphTests.swift` | clean start |
| 2 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PendulumTimeglass --baseline .build/r03g1904-pt-api-before.txt --update` | 210 declarations, 0 undocumented |
| 3 | `pt-core-unchanged` | `git diff --exit-code --stat 234d47211 -- Packages/ExperiencesRound03/PendulumTimeglass/Core Packages/ExperiencesRound03/PendulumTimeglass/CoreTests` | the rule kernel is untouched (at the start; the planned rerun `pt-core-unchanged-r2`, same argv, just before the seal) |
| 4 | `host-shared` | `timeout 540 swift test --package-path Packages/VisualCore --filter 'MeshOutlineGlyphShapeTests\|MeshOutlineHueGlyphTests'` | D0 (10 tests) |
| 5 | `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes` | lift docs |
| 6 | `api` | `python3 scripts/check_public_api.py` | only the `glyphShape` line added |
| 7 | `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow literal in the lift's tests |
| 8 | `cv-unchanged` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsSceneTests` | adopter 1: Color Vaults' scene target (61 tests in 6 suites at plan) and pins pass |
| 9 | `cv-pins` | `python3 scripts/compare_line_range.py 234d47211 Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsSceneTests.swift 202 206` | pins unedited |
| 10 | `po-unchanged` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneTests` | adopter 2: Photon Orchard's scene target (31 tests in 3 suites at plan) and pins pass |
| 11 | `po-pins` | `python3 scripts/compare_line_range.py 234d47211 Packages/ExperiencesRound03/PhotonOrchard/SceneTests/PhotonOrchardSceneTests.swift 243 247` | pins unedited (line numbers re-read in the newest commit touching the file, base rule) |
| 12 | `documented-decls-cv` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/ColorVaults --baseline .build/r03g1904-cv-api.txt --update` | Color Vaults 390 declarations, 0 undocumented |
| 13 | `documented-decls-po` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard --baseline .build/r03g1904-po-api.txt --update` | Photon Orchard 302 declarations, 0 undocumented (re-read if R03-G18-04's forwarding changed it; its plan keeps 302) |
| 14 | `host-visualcore-scenes` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests` | shared target |
| 15 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneProbeTests` | D2, D6 pieces, rules bound (phase 1) |
| 16 | `build-scene` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | scene installs |
| 17 | `host-scene` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneTests --skip PendulumTimeglassPinSetTests` | SC-001 … 005, 007 |
| 18 | `host-scene-a2` | as `host-scene` (further RECORD runs `host-scene-a3`, `-a4` …) | agreeing digests |
| 19 | `host-scene-r2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneTests` | pins hold |
| 20 | `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassPinSetTests` | no RECORD |
| 21 | `probe-r2` | as `probe` (phase 2, through the compiler) | FR-010, FR-011 fields (342 lines) |
| 22 | `no-glyph-copy-pt` | `git grep --no-index -L -F -e 'polar(' -e 'Double.pi / 4' -- Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassSceneCompiler.swift` | no private glyph outline (exits 0 on the scratch draft) |
| 23 | `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|WavefrontWeaver\|PendulumTimeglass\|TimeLockLabyrinth\|PhaseGarden\|MoireObservatory'` (group c's filter of ci.yml:316 at `d2ac2a4f4`; re-read at the scene commit) | exit 0 within 540 s; above 432 s a recorded warning, above 459 s the fallback of research D9 (ran: 465.4 s, the fallback fired) |
| 24 | `build-experience` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | experience installs |
| 25 | `sim-27` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PendulumTimeglassSceneTests PendulumTimeglassExperienceTests --result-name r03g1904-sim-27` | SC-005, 006 |
| 26 | `sim-26` | as `sim-27` with `sim-26.5`, `r03g1904-sim-26` | SC-005, 006 |
| 27 | `stills-27` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PendulumTimeglassExperienceTests/PendulumTimeglassStillTests --result-name r03g1904-stills-27` (with `TEST_RUNNER_VC_WRITE_STILLS` exported in the shell as the absolute path of `docs/apps/pendulum-timeglass/stills/ios27`, never in the argv) | PNGs |
| 28 | `stills-26` | as `stills-27` with `sim-26.5`, `r03g1904-stills-26` and the exported folder `docs/apps/pendulum-timeglass/stills/ios26` | PNGs |
| 29 | `stills-compare` | `python3 scripts/compare_stills.py --dir docs/apps/pendulum-timeglass/stills` (after both `SHA256SUMS` are written by hand) | the two runtimes within 2/255 and every PNG equal to its `SHA256SUMS` line |
| 30 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PendulumTimeglass --baseline .build/r03g1904-pt-api.txt --update` | 281 declarations (Core 210, Scene 60, Experience 11), 0 undocumented |
| 31 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow literal |
| 32 | `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneTests.probeCompileTimeOfTheLargestLevel` | SC-008 (printed) |
| 33 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | VisualCore change |
| 34 | `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | VisualCore change |
| 35 | `docs` | `python3 scripts/validate_docs.py` | documents |
| 36 | `script-tests-a` | `--timeout 900`; `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (run alone) | tools |
| 37 | `script-tests-b` | `--timeout 900`; `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (run alone) | tools |
| 38 | `script-tests-c` | `--timeout 900`; `python3 scripts/test_scripts.py -k 'tool_tests_*'` (run alone) | tools |
| 39 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | CI state |
| 40 | `pt-in-group-c` | `git grep --no-index -n -E -e "filter: 'PhasePrism.*PendulumTimeglass" -- .github/workflows/ci.yml` | Pendulum Timeglass still in group c (Q9; exits 0 at `d2ac2a4f4`, :316); other gates may edit `ci.yml`, so no diff against the base; if rows 43 … 44 ran it is not run and the tick names the reviewed `ci.yml` diff (rows 43 … 44 ran: not run) |
| 41 | `manifest-none` | `git grep --no-index -L -F -e PendulumTimeglass -e VisualCoreScenes -e MeshOutline -- docs/apps/bessel-fountain/package-manifest.json` | (one of nine; see below) |
| 42 | `catalog` | `python3 scripts/build_catalog.py --check` (last, after any `planning_index.py build`) | catalog |
| 43 | `ci-mirror-e` (fallback only) | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PendulumTimeglass'` (or group e's filter with `\|PendulumTimeglass` if another gate opened group e first; this gate opened group e) | group e ≤ 432 s (ran: 143.3 s) |
| 44 | `ci-mirror-c-r2` (fallback only) | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|WavefrontWeaver\|TimeLockLabyrinth\|PhaseGarden\|MoireObservatory'` (group c's committed filter without `PendulumTimeglass`, as run at the move) | group c ≤ 432 s after the move (ran: 331.6 s) |
| 45 | `manifest-<slug>` (conditional) | `python3 scripts/check_package_manifest.py --experience <id>` with the id written out; not expected (no manifest names a path of this gate, checked at plan) | a packaged file changed after all |

Row 41 stands for nine checks in tasks (`manifest-none-<slug>`, one per manifest under `docs/apps/`: bessel-fountain,
color-alchemy-spires, gradient-locksmith, harmonic-archipelago, harmonic-helix, phase-prism, polar-waveglass,
prism-symphony, ripple-clockwork), each `git grep --no-index -L` on that one file (at `d2ac2a4f4` a `git grep -l` of
the three names over all nine prints nothing, exit 1); tasks may fold them into a single reviewed listing if the
analyze step prefers fewer records (then row 41 is one check). The counts above treat row 41 as one. No group d
mirror is planned: clarify Q9 names group e as the fallback, and group d's latest mirror (442.8 s,
`R03-G16-05.ci-mirror-d`) is already above 432 s, so a move there fails by arithmetic.

The pipe characters inside the filters are regular-expression alternation inside one quoted argument (the table escapes
them); they are not shell pipes. `documented-decls*` write only the git-ignored `.build/` files. The `no-glyph-copy-pt`
check uses `git grep --no-index -L`, which lists a file that matches none of the patterns and exits 0 only then (on the
scratch draft it exits 0; R03-G17-04's `no-glyph-copy-cv` and `no-glyph-copy-po` used the same form). The compiler may
hold neither string for any other purpose (the cursor's angle is `2 * Double.pi * …`). `PendulumTimeglassScene.swift`
holds no mesh code (kinds, roles, records, detail table, errors, snapshot; contract §3), so the compiler file is the one
checked; if implement moves an outline or a builder into it, the same argv on that file runs as `no-glyph-copy-pt-types`
and the tick names it. After any edit to `PendulumTimeglass/SceneTests` once the pins are written, the next free
`host-scene-rN` and `pin-set-rN` run before the seal.

The argvs the spec's §Exit gates table does not list (it names the core ones, 29 rows; spec amendment A3):
`documented-decls-before`, `pt-core-unchanged`, `cv-pins`, `po-pins`, `documented-decls-cv`, `documented-decls-po`,
`build-scene`, `no-glyph-copy-pt`, `build-experience`, `stills-compare`, `ci-read`, `pt-in-group-c`, `manifest-none`
(13; 29 + 13 = the 42 planned rows; `po-unchanged` is in the spec's table since amendment A2) and rows 43 … 45;
`script-tests-a/b/c` add `--timeout 900`; `baseline` names the two lift files instead of the whole
`VisualCoreScenesTests` folder, because R03-G18-04 adds `LatticeLayoutTests.swift` there (amendment A3).

API baseline counts (D0): `docs/api/visualcore-public-api.txt` had 6,517 lines at `d2ac2a4f4`, a one-line `#` header
plus 6,516 declaration lines. R03-G18-04's lift (`64eb91fc1`, `LatticeLayout`, +3 / −0) made it 6,520 lines and 6,519
declarations ("public declarations: 6519", `R03-G18-04.api`), with `glowBand` at :3797, `gridPoint` at :3798 and
`hueGlyph` at :3800 (re-read at `6c6bad176`). The lift adds exactly one declaration line, `VisualCoreScenes | func |
public static func glyphShape(_ shape: Int, circumradius: Double) throws(MeshError) -> [Vec2]`, sorted after
`glowBand`: 6,520 declarations in a file of 6,521 lines, the new line at :3798, if no other gate changes the file
first (the scratch copy at `215989dc4` measured "1 added, 0 removed", 6,516 → 6,517). "+1" always means that line
added and none removed; other gates may change the totals first, so the numbers are re-read at the install and the
reviewed diff must still be +1 / −0 for this gate. `host-visualcore-scenes` ran 831 tests in 82 suites at
`64eb91fc1` (`R03-G18-04.host-visualcore-scenes`); with the five tests of the new `MeshOutlineGlyphShapeTests` suite
it expects 836 tests in 83 suites, re-read the same way.

## Order of work

1. `baseline`, `documented-decls-before`, `pt-core-unchanged`. The install window opens only when `pgrep -fl
   'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing, no other gate's chain, mirror or script-test run
   is in progress, and `git status --short -- Packages/VisualCore Packages/VisualCoreRendering
   Packages/ExperiencesRound03` prints nothing but this gate's own files (`PendulumTimeglass/` and, from step 3, this
   gate's `Package.swift` entries): no other gate's uncommitted lift, forwarding, target or test file is in the tree
   that the adopters', scene and simulator runs compile (`swift test --filter` builds every target of the package and
   the simulator runs compile `VisualCoreRendering` for iOS, so the evidence would not be the commit's; analyze A6).
   R03-G18-04's scene commit landed (`8fdb4372d`); the lift waits also for `R03-G18-04.ci-mirror-c` (and its fallback
   mirrors if they ran), which runs on that committed tree and compiles `VisualCoreScenes` (analyze A2), and
   R03-G20-03's VisualCoreMath lift and this lift install one after the other; it is never installed beside another
   gate's uncommitted files.
   `Package.swift` holds one gate's uncommitted entries at a time, so each commit takes it by explicit path with only
   its own gate's lines. The window is checked again before each install. Mirror isolation: from the lift's install
   until its commit no other gate's run of `Packages/VisualCore` or `Packages/ExperiencesRound03` starts (group a names
   `PhotonOrchard`, group d `ColorVaults`); from the probe's install (step 3) until `ci-mirror-c` on the scene commit,
   and from the experience's install until its commit, no other gate's group-c mirror runs (R03-G18-04's and
   R03-G23-02's name `PendulumTimeglass`), since each would compile or run this gate's uncommitted files.
2. The lift (agent A drafts; the lead installs): `host-shared`, `documented-api`, `type-check-scan-vc`; the adopters:
   `cv-unchanged`, `cv-pins`, `po-unchanged`, `po-pins`, `documented-decls-cv`, `documented-decls-po`; the baseline
   line: `check_public_api.py --update` reviewed to +1 declaration line, `api`; `host-visualcore-scenes`. The lift
   commit holds the source, its tests, the baseline line and the `Packages/VisualCore/README.md` sentence (after :833,
   the end of the `hueGlyph` sentence, before R03-G18-04's `LatticeLayout` sentence at :834–836), and is pushed with
   them (API baseline with the source). It is made first and alone; it needs no other gate's record (it edits no Color
   Vaults or Photon Orchard file). Executed: `64756e575`.
3. `Package.swift`: `PendulumTimeglassSceneTests` with the probe only; `probe` (phase 1: pieces and the rules bound
   equal the model's table before the compiler exists). No commit of its own: the probe and its ticks join the scene
   commit of step 4.
4. Agents B, C and D draft against the contract and the frozen name list at the same time as agent A (disjoint
   files). The lead installs the scene sources and targets (`build-scene`), runs `host-scene` and `host-scene-a2`
   (then `-a3`, `-a4` … if a RECORD run fails or the digests disagree), pins the five digests only when two exit-0
   runs on the same tree print equal values, runs `host-scene-r2`, `pin-set`, `probe-r2` (phase 2) and
   `no-glyph-copy-pt`, then makes the scene commit: the sources, tests, pins, probe and manifest entries. Before that
   commit is pushed: `ci-mirror-c` alone on the committed tree, exit 0 within 540 s (above 432 s a recorded warning,
   above 459 s the fallback of research D9); the commit is pushed only after it passes. Executed: scene commit
   `6b0fd7885`; `ci-mirror-c` 465.4 s, so the fallback: move commit `1c6db33e2` (group e), `ci-mirror-e` 143.3 s,
   `ci-mirror-c-r2` 331.6 s, records `a3ea8d45c`, then the push.
5. Drawing and stills: `build-experience`, `sim-27`, `sim-26` (digests equal to the host), `stills-27`, `stills-26`,
   the two `SHA256SUMS` by hand (`shasum -a 256 pt-001.png pt-021.png pt-041.png pt-061.png pt-081.png` inside each
   folder, a shell step, not a run-check; each line equal to its `PROBE still` line), `stills-compare`; commit the 10
   PNGs and two `SHA256SUMS` with the experience targets.
6. `documented-decls` (281), `type-check-scan`, `compile-time`, `reference-1`, `reference-2`, `pt-in-group-c`,
   `manifest-none`.
7. README (R03-G19 row, package row, date), `docs/automatedtesting.md` (the scene suites in group c or e, the lift);
   `docs`; `script-tests-a/b/c` alone (no run-check or tick meanwhile); `ci-read` after the pushes, recorded in
   research §CI state at implement.
8. `/speckit-converge` and `/speckit-implement` until nothing is appended; after any edit to
   `PendulumTimeglass/SceneTests` once the pins are written, the next free `host-scene-rN` and `pin-set-rN` run before
   the seal; `pt-core-unchanged-r2` (row 3's argv) after the last edit; `catalog` last; seal and record.

`python3 scripts/prepush_scan.py` runs after every commit; evidence holds relative paths only.

## Parallel work and ownership

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, the lift (installed), probe (phase 2 drafted by an agent), API baseline, READMEs, testing doc, stills and `SHA256SUMS`, pins, ledger | installs, runs, ticks, commits |
| Agent A | `MeshOutline+HueGlyph.swift` (draft), `MeshOutlineGlyphShapeTests.swift` | the lift and its tests |
| Agent B | `PendulumTimeglass/Scene/*.swift` | compiler, snapshot, records, cache |
| Agent C | `PendulumTimeglass/SceneTests/PendulumTimeglassSceneTests.swift` (incl. `PendulumTimeglassPinSetTests`) | host tests over the curriculum |
| Agent D | `PendulumTimeglass/Experience/PendulumTimeglassGeometryDrawing.swift`, `PendulumTimeglass/ExperienceTests/PendulumTimeglassStillTests.swift` | GL drawing and stills |
| Agent E1 | `PendulumTimeglass/SceneTests/PendulumTimeglassSceneProbeTests.swift` (phase 1) | pieces and rules bound before the compiler |
| Agent E | the same file (phase 2, after E1's file is installed) | promised probe lines through the compiler |
| Agent F | none (read only) | reconciles the frozen name list and contract against B, C, D drafts before install |

At most six agents at once (A, B, C, D, E1, F); E follows E1. Agents draft in isolated copies against the contract;
they do not commit, push or run heavy builds. The lead installs, builds, retests every agent result (an agent's report
is not evidence), ticks and commits with explicit paths (never `git commit -a`). Agents A, B and D may start from the
plan step's scratch drafts (contract §1, §3, §4), which compiled and matched the model, but the installed files are
theirs and are retested. Agent F's comparisons end at the experience install; the end-of-gate reconcile (contract,
data model, plan, research, quickstart against the installed code) is the lead's, and a read-only agent may only
report mismatches.

Scene tests (agent C), in `@Suite("PendulumTimeglassScene") struct PendulumTimeglassSceneTests` with the 800-scene sweep
in one `static let sweep` and the 1,548 tick scenes in `static let tickSweep`: `everyCurriculumLevelCompiles`,
`everyTickCompiles`, `layoutFollowsTheLine`, `groundFrameMarksAndWindowFollowTheLevel`, `marksAndDialsShowTheGlyphs`,
`dialsFollowTheSchedule`, `echoesFollowTheRun`, `pendulumsHangAtTheTick`, `cursorMarksTheTick`,
`verdictFollowsThePhysicalJudge`, `focusTickFollowsTheJudge`, `recordsEqualTheRun`, `oneToggleChangesOnlyItsPendulum`,
`everySceneFitsItsTier`, `overBudgetStepsDown`, `tooSmallBudgetIsRefused`, `rulesBoundFitsEveryTier`,
`budgetsExistForEveryTier`, `everyPartIsClosed`, `edgeLevelsAreClosed`, `fixturesAreR03G1901s`,
`glyphShapeMatchesHueGlyph`, `digestsArePinned`, `replayGivesOneDigestPerSchedule`,
`cacheEqualsCompileAndCountsPartBuilds`, `sceneCacheEvictsOldestPastItsCap`, `compilingLeavesThePlayStateUnchanged`,
`counterexamplesAreCaught`, `refusals`, `probeListsEveryPromisedField`, `probeCompileTimeOfTheLargestLevel` (31), plus
`PendulumTimeglassPinSetTests.noDigestIsRecord` (a second suite in the same file reading
`PendulumTimeglassSceneTests.pinnedDigests`); the probe file holds `PendulumTimeglassSceneProbeTests` (`.serialized`,
non-failing) with `piecesAndRulesBound` (8 lines in phase 1; in phase 2 the 240 promised lines that need no witness
walk) and, from phase 2, `probeCacheAndSteps` (the 101 `cache_keys` lines and the `steps` line of the shared statics,
and `PROBE replay-all-ms`; contract §5, §6; analyze A1); the step walk is the shared `static let stepRows`
(`TimeglassStepRow`, 366 rows), read by `oneToggleChangesOnlyItsPendulum` and the `steps` line; the reasons that
cannot fire are mapped to them in research D13.

Lessons applied (R03-G17-04 as executed, R03-G18-04's plan and analyze): the contract compiled at plan, not at
implement; predicted counts from the committed builders, and a model error found by the compile corrected before
tasks (amendment A1); one sweep per process, in parallel; no two shapes of one part share a position; no wall-clock
assertion; typed-throws calls caught with a plain `catch`; loops instead of nested closure literals; seams internal, no
test kit in a library target; experience tests in their own process and the still tests only on `sim-27.2` and
`sim-26.5`; the API baseline with the source push; stills only through an exported environment variable; no e-mail-
or UUID-shaped literal in a fixture; script tests alone with `--timeout 900`; elapsed times read from the run-check
records; the RECORD pin rule (two agreeing exit-0 host runs on one tree, then `pin-set`); probe lines owned by one
suite each (contract §5); every reason that cannot fire mapped to a named test before install; the frozen name list
compared at each install; every adopter of a changed shared function proven (both `hueGlyph` callers, not one); mirrors
before the push of the scene commit; README facts named as the code names them (`MeshOutline.glyphShape(_:
circumradius:)`, not "the glyph helper").

## Complexity Tracking

None.
