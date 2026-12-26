# Implementation Plan: R03-G16-04 — Color Vaults: procedural geometry scene compiler

**Branch**: `r03-g16-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`) | **Date**: 2026-12-25
| **Spec**: [spec.md](spec.md)

**Input**: the clarified spec (clarify 1 … 5), the independent model `.autonomy/private/lead-scripts/g1604`
(prediction digest `ea25dd9e32fc0979b426ca9b1c5c77f3af772ac906e61f8a3c200813d2ff4cbc` since the implement
amendment of 2026-12-25, which corrected the bevelled cube's count; `1bbf98a8…` at plan time) and the executed plan
of R03-G10-04 (the latest scene compiler) as the pattern.

## Summary

The feature adds two targets to `Packages/ExperiencesRound03` in the shape Standing Wave Garden (R03-G10-04) and Polar
Waveglass (R03-G09-04) settled on, and lifts one helper into VisualCore (research D0).

- **`Mesh.sectorRing(around:inner:outer:heights:share:firstSpoke:steps:)`** (VisualCoreScenes, new file
  `MeshPlacement+SectorRing.swift`): the ring of S flat annular-sector prisms with a height per sector. Gradient
  Locksmith's wheel blocks and teeth adopt it bit for bit (its five pinned scene digests unchanged).
- **`ColorVaultsScene`** (pure, host-testable). `ColorVaultsSceneCompiler.compile(level, setting, tier)` returns a
  `VaultSceneSnapshot`: the vault (one hexagonal floor per chamber), one gate part per inner chamber (its 12-tile hue
  wheel through `Mesh.sectorRing` and a pointer through `Mesh.dialMark`), the lights (a Bézier tube per lit inner
  chamber), the targets (a glyph or star beacon per targeted chamber) and the clashes (a bar per clashing wall). Its
  chamber, gate, light, target and clash records and its judgement are read from `ColorVaultsField`.
  `VaultSceneCache` builds the vault and targets once per detail row and each gate once per (row, gate, hue).
- **`ColorVaultsExperience`** (iOS only). `ColorVaultsGeometryDrawing` is a `RenderScene` over the shared
  `PartMeshDrawing`, framed with `SphereFraming`.

Every other mesh primitive, the merge, validation, digest, row fallback, batch planner, renderer, still encoder and
coverage mask are the shared ones. Color Vaults' test filter moves from CI group c to group d (clarify 4).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency, typed throws); no GLSL in this feature (the shared mesh program).
- **Primary Dependencies:**
  - `ColorVaultsScene` uses ColorVaultsCore (`ColorVaultsLevel`, `VaultSetting`, `ColorVaultsField.readout`/`hues`/
    `lit`/`judge`/`physicalJudge`, `ColorVaultsPuzzle.isBoard`, `ColorVaultsCurriculum` in tests), VisualCoreScenes
    (`Mesh` and its shapes, the new `Mesh.sectorRing`, `Mesh.dialMark`, `CubicBezierChain`, `SceneMeshBuild`,
    `SceneRowPlan`, `FamilyBudget`, `SphereFraming`, `MeshBounds`) and VisualCoreMath (`Vec3`, `HueStep`,
    `OrbitCamera`, `StableHash`).
  - `ColorVaultsExperience` uses the scene target plus, on iOS only, VisualCoreRendering (`RenderScene`,
    `PartMeshDrawing`, `RenderHost`, `StillImage`, `StillImageEncoder`, `MemoryWarningObserver`).
- **Storage:** none. Snapshots are not persisted; stills are written only under `VC_WRITE_STILLS`.
- **Testing:** Swift Testing; host `swift test`; simulators through `scripts/xcodebuild_package.py`; every run through
  `migration_ledger.py run-check` with an exact argument list (§Run-checks).
- **Target Platform:** iOS 26+ and a macOS 15 host; the experience target compiles to an empty module on macOS.
- **Project Type:** SwiftPM library targets inside the experience package of the one app (ADR-0009).
- **Performance Goals:** one tier-0 compile of cv-096's start (the largest curriculum scene, 15,721 vertices) under
  50 ms on the host in release (printed, not asserted; Standing Wave Garden's 14,544-vertex scene took 19.4 ms);
  measured 18.9 ms (`compile-time`). The 800-scene sweep is computed once per test process and shared by the scene
  suite and, from phase 2, the probe; it reads the scene digest at tier 3 only and measured 24.5 s on the host
  (estimated 35 … 52 s, spec §Lessons), bounded by the 540 s run limit (§Host SwiftPM commands gives each run's
  scope and time).
- **Constraints:** the "Chromatic logic" budgets of tiers 0 … 3 (BatchPlanner.swift:114–117); no GPU, time or
  randomness in the compiler; one writer per file; lines ≤ 120; LF.
- **Scale/Scope:** at most 15 parts and draw calls, 21 bars and 21,727 vertices per scene at row 0 (rules maximum,
  model); 3 … 15 parts over the curriculum.
- **Memory budget:** research D12: a snapshot ≤ 1.4 MB of vertex data; the cache ≤ 10.9 MB per row at row 0 and
  ≤ 28.5 MB over four rows in the worst case (132 gate keys per row); a play session about 4.6 MB.
- **XcodeGen:** no app target links Color Vaults before X-R03-G16, so `project.yml` is unchanged. Gradient Locksmith's
  products stay linked as they are (project.yml:362–366); its source change is bit-identical, so no `xcodegen
  generate` is needed.
- **Device automation:** none in this gate; no device task (§Host SwiftPM commands, last bullet).

## Constitution Check

| Principle | Result |
|---|---|
| I Proven renderer only | pass: the shared `MeshRenderer` through `PartMeshDrawing` on the GL ES → ANGLE → Metal path |
| II App-neutral public API | pass: `Mesh.sectorRing` is game-neutral; game types stay in `ExperiencesRound03` |
| II-a Preserve the reference | pass: `reference-1`, `reference-2` (VisualCore changes) |
| III GPU lifecycle and thread ownership | pass: GPU copies owned by the drawing's context and made, drawn and released only on the render host's main thread with that context current (`RenderScene` is `@MainActor`); released on warning, teardown, loss |
| IV Host-testable, test-first | pass: the compiler is pure; tests drafted before the code they prove |
| V Implementation before devices | pass: no device work and no device task; frame time and memory wait for ImplementationLock-100 (tasks.md header note) |
| VI Evidence over assertion | pass: every count from the model, re-measured by the probe and asserted by tests |
| VII Accessible UI | pass: shape, count and place tell states apart, never colour alone; no controls here |
| VIII Public Apple APIs, privacy | pass: no network, tracking or purchase code |
| IX Bounded untrusted input | pass: tier and setting validated first (FR-012); bounded parts, vertices and cache |
| X Licensing and provenance | pass: every mesh from the level's numbers and the repository's code |
| XI One app | pass: targets inside the experience package; no app target, bundle id or scheme |
| XII One purchase, no ads | pass: entitlement untouched; no ad or tracking code |
| XIII Code-driven visuals and reuse | pass: the sector ring lifted and adopted bit for bit (D0); no asset; identity kept (§Game identity) |

Re-check after design: unchanged (pass).

## Project Structure

### Documentation (this feature)

```text
specs/r03-g16-04-procedural-geometry-scene-compiler/
  spec.md  plan.md  research.md  data-model.md  quickstart.md  contracts/scene.md  checklists/  tasks.md
```

### Source Code (repository root)

```text
Packages/VisualCore/
  Sources/VisualCoreScenes/MeshPlacement+SectorRing.swift               (agent A) Mesh.sectorRing
  Tests/VisualCoreScenesTests/MeshSectorRingTests.swift                 (agent A) host tests
  README.md                                                             (lead) VisualCoreScenes row
Packages/ExperiencesRound03/
  Package.swift                                                         (lead) 2 products, 2 targets, 2 test targets
  GradientLocksmith/Scene/GradientLocksmithSceneCompiler.swift          (agent A drafts, lead installs) adopts it
  ColorVaults/Scene/ColorVaultsScene.swift                              (agent B) kinds, roles, records, snapshot
  ColorVaults/Scene/ColorVaultsSceneCompiler.swift                      (agent B) layout, compile, fallback, cache
  ColorVaults/SceneTests/ColorVaultsSceneTests.swift                    (agent C) host and simulator tests
  ColorVaults/SceneTests/ColorVaultsSceneProbeTests.swift               (lead; phase 2 agent-drafted) the probe
  ColorVaults/Experience/ColorVaultsGeometryDrawing.swift               (agent D) iOS RenderScene
  ColorVaults/ExperienceTests/ColorVaultsStillTests.swift               (agent D) stills, release and rebuild
.github/workflows/ci.yml                                                (lead) ColorVaults from group c to group d
docs/api/visualcore-public-api.txt                                      (lead) +1 declaration line (D0)
docs/apps/gradient-locksmith/package-manifest.json                      (lead) --write after the adoption
docs/apps/color-vaults/stills/{ios27,ios26}/cv-0X1.png                  (lead) 10 PNGs under VC_WRITE_STILLS
README.md, docs/automatedtesting.md                                     (lead)
```

**Structure Decision**: the per-game `Scene` / `Experience` target pair of every round-three scene gate; the shared
ring in VisualCoreScenes. Color Vaults has no package manifest yet (it is packaged at its X gate), and it is not a
registered candidate before R03-G16-10, so no presenter, no `Catalog/registrations.json` entry, no
`RealCatalogTests` registrations line, no `test_scripts.py` linked product, no `project.yml` link and no `xcodegen
generate` belong to this gate; they come with R03-G16-10 (candidate) and X-R03-G16 (integration).

## Architecture and data flow

```text
ColorVaultsLevel + VaultSetting + tier
      │  (read only; tier, then the setting checks of isBoard, research D5)
      ▼
ColorVaultsSceneCompiler ── layout(level) ──▶ [VaultRoom] (centres, radii, floor heights; research D1)
      │── readout / lit / judge ──▶ chamber, gate, light, target, clash records, judgement ───────────────▶ records
      │── per chamber flatPrism(polar hexagon) ──▶ merged ─────────────────────────────────────────────────▶ vault 0
      │── gate k: Mesh.sectorRing(12 tiles, filter 0.18 r / open 0.06 r) + Mesh.dialMark on the hue tile ──▶ gate k
      │── per lit inner chamber CubicBezierChain → Q + 1 samples → Mesh.tube ──▶ merged ───────────────────▶ lights 0
      │── per targeted chamber flatPrism(glyph or star) + mark spheres ──▶ merged ─────────────────────────▶ targets 0
      │── per clashing wall Mesh.capsule ──▶ merged ───────────────────────────────────────────────────────▶ clashes 0
      │── SceneMeshBuild.closed per part ──▶ SceneRowPlan.firstFitting(budget of tier k) ──▶ step down or refuse
      ▼
VaultSceneSnapshot (parts, records, detailTier, counts, bounds, recordsDigest, digest) ◀── VaultSceneCache
      │
      ▼
ColorVaultsGeometryDrawing (iOS RenderScene) ── PartMeshDrawing<VaultPartKey> ── one Lambert MeshRenderer per part
Stills test ── RenderHost.renderOffscreen ── ProjectedCoverage (VisualCoreScenes) ── StillImageEncoder (PNG)
```

Call flow of a turn (R03-G16-06 will drive it): play applies `DialTurn` → new `VaultSetting` → `cache.snapshot
(setting:tier:)` rebuilds the gate parts of the turned gate's subtree (new (row, gate, hue) keys only), the lights and
clashes parts and every record → `drawing.update(snapshot)` rebuilds only renderers whose mesh changed.

## Package dependency graph

```text
VisualCoreMath ◀── VisualCoreScenes (Mesh.sectorRing, Mesh.dialMark, SceneRowPlan, ProjectedCoverage)
VisualCoreMath, VisualCoreSimulation ◀── ColorVaultsCore (R03-G16-01 … 03, unchanged)
ColorVaultsCore, VisualCoreScenes, VisualCoreMath ◀── ColorVaultsScene
ColorVaultsScene, VisualCoreRendering (iOS) ◀── ColorVaultsExperience
VisualCoreScenes ◀── GradientLocksmithScene (adopts Mesh.sectorRing)
VisualCoreScenes ◀── VisualCoreRendering (PartMeshDrawing) ◀── ColorVaultsExperience
```

`Package.swift` entries (lead), next to `ColorVaultsCore` (products after line 76, targets after line 206):

- products `.library(name: "ColorVaultsScene", …)`, `.library(name: "ColorVaultsExperience", …)` under the comment
  "R03-G16-04: Color Vaults' scene compiler and its GL drawing.";
- `.target(name: "ColorVaultsScene", dependencies: ["ColorVaultsCore", VisualCoreScenes, VisualCoreMath], path:
  "ColorVaults/Scene")`;
- `.testTarget(name: "ColorVaultsSceneTests", dependencies: ["ColorVaultsScene", "ColorVaultsCore", VisualCoreScenes,
  VisualCoreMath, VisualCoreSimulation], path: "ColorVaults/SceneTests")`, first without `ColorVaultsScene` for the
  probe (SwiftPM refuses a target without sources; R03-G10-04 U1);
- `.target(name: "ColorVaultsExperience", dependencies: ["ColorVaultsScene", "ColorVaultsCore", VisualCoreRendering
  (iOS only), VisualCoreScenes, VisualCoreMath], path: "ColorVaults/Experience")`, added with its first real
  sources;
- `.testTarget(name: "ColorVaultsExperienceTests", dependencies: ["ColorVaultsExperience", "ColorVaultsScene",
  "ColorVaultsCore", VisualCoreRendering (iOS only), VisualCoreScenes, VisualCoreMath], path:
  "ColorVaults/ExperienceTests")`, added with the still tests: the list of `StandingWaveGardenExperienceTests` at
  R03-G10-04 (commit 263c01177). The still tests use the play fingerprint (`ColorVaultsCore`), the snapshot
  (`ColorVaultsScene`), `ProjectedCoverage` and the camera (`VisualCoreScenes`, `VisualCoreMath`) and `RenderHost`
  and `StillImageEncoder` (`VisualCoreRendering`).
- Above, `VisualCoreScenes`, `VisualCoreMath` and `VisualCoreSimulation` stand for `.product(name: …, package:
  visualCore)`, and `VisualCoreRendering (iOS only)` for `.product(name: "VisualCoreRendering", package:
  "VisualCoreRendering", condition: .when(platforms: [.iOS]))`, as in the Standing Wave Garden targets.

## Decisions (ADR summary)

No repository ADR is added: the packaging is ADR-0009's, and the lift follows the reuse ruling of 2026-12-03.

| Decision | Choice | Record |
|---|---|---|
| Ring of sector prisms | lifted as `Mesh.sectorRing`; Gradient Locksmith adopts it bit for bit | research D0, clarify 1 |
| Layout | fixed nest, radius 4.0, ratio 0.38, offset 0.5 R, floors 0.14 d | D1, clarification 1 |
| Parts and shapes | five kinds; shape codes the state, not colour | D2, clarification 2 |
| Records and digest | integer records; float mesh digests pinned bit for bit | D3, D11, clarify 5 |
| Detail rows | four rows; no curriculum or legal scene steps down | D4, clarification 3 |
| Cache | gate parts keyed by (row, gate, hue); cap 256 per row | D6 |
| CI | Color Vaults to group d | D9, clarify 4 |
| Stills | five band leaders, 256 × 256, tier 0 | D7, clarification 5 |

## Swift boundary and fail-closed paths

The precise public API is in [contracts/scene.md](contracts/scene.md). Fail-closed paths:

- `Mesh.sectorRing` throws `.invalidInput` (no sector, non-finite base, share outside (0, 1], firstSpoke outside
  0 ..< S) before building; the builders' `.invalidInput` and `.budget` pass through.
- `compile` validates the tier, then the setting (research D5), and throws `.tier` or `.setting(reason:)` on the first
  bad value, before building any mesh; `FamilyBudget.round3`'s error maps to `.tier`.
- A shared shape error or a failed closure check throws `.mesh(part: "<kind> <index>", reason:)` through
  `SceneMeshBuild.closed`; no partial snapshot is returned.
- A plan above the tier budget steps down one row at a time; past row 3 it throws `.budget(tier:vertices:)`; another
  plan error throws `.mesh(part: "scene", …)`.
- The drawing records `failureReason` on a thrown setup, build or draw, releases every GPU copy and draws only the
  clear colour until the next `setup`; the snapshot and the play state are untouched.

There is no GLSL boundary in this feature: the shared mesh program draws the parts (hue shading is R03-G16-05).

## Context lifecycle and CPU / renderer isolation

`PartMeshDrawing` holds one renderer per part key, built in the context that is current when `sync` runs. At `setup` the
drawing records its registry and starts observing memory warnings; in `render` it syncs and draws with the
`SphereFraming` camera of the snapshot's bounds; it releases everything on `teardown`, on a memory warning and on
context loss, and rebuilds from the CPU snapshot on the next `render`. The CPU snapshot never depends on the GPU: the
compiler runs without a context on the host, and the drawing only reads snapshots
(`compilingLeavesThePlayStateUnchanged` and the still tests' release and rebuild prove both sides). Thread
affinity: `ColorVaultsGeometryDrawing` is `@MainActor` like `RenderScene`, and every GL call (`sync`, draw,
release) runs on the render host's main thread with the drawing's context current; a Swift actor alone is not
taken as the EGL-thread guarantee (constitution III), the render host's ownership is. The compiler and
`VaultSceneCache` are `Sendable` values with no GL and no thread affinity; the memory-warning observer's handler
releases on the main actor.

## Numeric stability

Research D8: integer records; binary64 positions from decimal constants and the shared builders' libm `cos`/`sin`,
equal on the host, iOS 27.2 and 26.5 in every earlier round-three scene; tests compare positions within 1e-9 and the
five scene digests bit for bit. The model hashes integers only and prints lengths as micrometre integers.

## Fixtures

- The 100 levels of the stored curriculum (`ColorVaultsCurriculum.load()`, digest `933083ea…` pinned in R03-G16-03),
  at their start and target settings and along their witnesses.
- Literal levels in the scene tests (`VaultSceneFixtures`, not shared with `ColorVaultsCoreTests`):
  `r03-g16-fx-small`, `r03-g16-cx-clash` (certified impossible; `cxClashTwin()` is its uncertified twin),
  `r03-g16-dozen`, each with its fingerprint pinned to R03-G16-01's (ColorVaultsLevelTests.swift:33, :34, :38); the
  probe's two piece levels `r03-g16-probe-pieces` and `r03-g16-probe-star`; the rules maximum `r03-g16-rules-max`
  (parents [−1, 0, 0, 0, 1, 1, 1, 2, 2, 2, 3, 3], source 2, every shift 0, every filter width 0, gates 2 … 11
  pinned, target 2 on every inner chamber: 21 clashing walls, 15 parts); synthetic small budgets for the step-down.
  Model counts: fx-small start 8,441 / 8,972 at row 0, cx-clash 5,803 / 6,292 (`impossible`, physically
  `unmatched:3::`), dozen 14,983 / 15,516 (`unmatched:1,7::`).
- Pinned values: the five scene digests (RECORD rule, D11; pinned 2026-12-25, values in research D11); asserted
  model values: row sums, extremes, the still records of cv-001 and cv-081, the curriculum records digest
  `aae02070…` and counts digest `8de3a573…` (D3), 1,732 gate builds, the counterexample counts 206 / 44 / 55.

## Pre-mortem: Chromatic logic visual complexity

Six months on, a vault reads as a pile of rings. The colour is the puzzle, yet this feature draws every tile, pool and
tube in one Lambert colour per role; twelve identical tiles per gate carry their hue only by position; cv-096's eleven
gates put 132 tiles and 11 pointers into one picture; a depth-3 room spans about 11 px of a 256-pixel still and its
pointer less than 1 px; tubes thread the beacons above lit rooms; clash bars cross over beacons.

- **Mitigations here:** shape codes every state (filter tiles three times taller than open ones, sphere or cube
  pointers, glyph shape plus one to three marks, a star for dark); hue 0 always points north and hues run clockwise,
  so a pointer's place reads as its hue; rooms nest at one fixed scale with margins of at least 0.0074 R; tubes arrive
  from straight above and stop 0.02 above the floor, bars float 0.30 above the higher floor and step by 0.01; the
  coverage test compares the GL frame with the CPU projection, so sub-pixel shapes count the same on both sides.
- **Mitigations deferred:** hue colours on tiles, pools, tubes and glyphs, glass and glow (R03-G16-05); a camera that
  frames the selected room and touch (R03-G16-06); motion (R03-G16-07).
- **Early warning:** the cv-081 still (four depth-3 rooms, three blocked gates) is committed for review; the probe
  prints each still's part counts; if R03-G16-05 cannot separate the twelve tiles by hue at 256 px, the tile share or
  room ratio is revisited there with new pins, never here silently.

## Game identity

- **Mechanic** (R03-G16-01, unchanged here): a nested tree of chambers in which light reaches a room only through a
  lit parent and is stopped by a subtractive filter arc on the room's gate; the scene shows exactly that rule.
- **Geometry signature:** the shared `Mesh.sectorRing` is geometry, not identity. Gradient Locksmith draws
  concentric wheels of equal blocks around one centre with teeth and belts; Color Vaults draws nested hexagonal
  pools that step up by depth, one 12-tile ring per inner room coded by tile height (filter 3 : 1 open), one dial
  pointer per room, arched Bézier light tubes from parent to child, glyph and star beacons and clash bars.
- **Shader signature:** none in this gate (no GLSL; the shared GLSL ES 3.00 mesh program draws Lambert colours per
  role). The signature (hue transforms, glass, glow) is R03-G16-05's, which must show it apart from Gradient
  Locksmith's and the other Chromatic-logic looks.

## Host SwiftPM commands, simulator matrix and device automation

- Host: `swift test --package-path Packages/VisualCore --filter MeshSectorRingTests`; `swift test --package-path
  Packages/ExperiencesRound03 --filter GradientLocksmith`; `--filter ColorVaultsSceneProbeTests`; `--filter
  ColorVaultsSceneTests` (with `--skip ColorVaultsPinSetTests` before the pins).
- Scope of `--filter ColorVaultsSceneTests`: the filter is a regular expression over `<target>.<suite>/<test>`, so it
  selects the whole test target `ColorVaultsSceneTests`: the scene suite, `ColorVaultsPinSetTests` (unless skipped)
  and the probe `ColorVaultsSceneProbeTests`. From phase 2 the probe reads the same `static let sweep`, so the 800
  scenes are compiled once per process and the probe's lines also appear in every `host-scene*` log (the RECORD
  pattern reads only `PROBE scene-digest` lines, which the probe never prints). `--filter ColorVaultsPinSetTests`
  and `--filter ColorVaultsSceneProbeTests` select one suite each; `pinnedDigests`, `pinnedIndices` and
  `probeCompileTimeOfTheLargestLevel` never read `sweep`, so `pin-set` and `compile-time` do not compute it.
- Time against the 540 s limit (`timeout 540` counts the build): measured at R03-G10-04, `host-scene` 47 … 49 s
  elapsed (sweep class 38.7 … 40.0 s), `probe` 10.6 s, `probe-r2` 16.7 s. Estimated here: sweep 35 … 52 s; the
  witness-wide tests (replay, cache, one-turn subtree, `isBoard` over the one-turn neighbours) run in parallel after
  it; an incremental build after an install up to about 120 s; so `host-scene*` about 60 … 240 s and `probe-r2`
  (its own process, its own sweep) about 50 … 150 s, all below the 432 s warning. Measured here (2026-12-25): sweep
  24.5 s; `host-scene` 60.5 s and `host-scene-a2` 72.2 s (26 tests in 2 suites, phase-1 probe), `host-scene-r2`
  107.8 s (27 tests in 3 suites), `probe-r2` 33.6 s (2 tests, 334 lines), `compile-time` 18.9 ms for cv-096; no
  split was needed. The CI mirrors are research D9's. Each run's elapsed time is read from its record; a run above
  432 s is split by suite (`host-scene*` with `--skip 'ColorVaultsPinSetTests|ColorVaultsSceneProbeTests'`, the
  probe then only as `probe-r2`), never by shortening a test.
- Simulators (by runtime, never by an identifier): `sim-27.2` and `sim-26.5` through `scripts/xcodebuild_package.py
  --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --action test --only-testing
  ColorVaultsSceneTests ColorVaultsExperienceTests`; the two runtimes may run in parallel (separate DerivedData per
  destination; owner ruling of 2026-11-14, CLAUDE.md rule 7, recorded against the constitution's "one Xcode/test
  lane per Mac"); no system accessibility audit (`VC_RUN_AUDITS` unset). `xcodebuild_package.py` has no
  `--max-seconds` (xcodebuild bounds each test at 180 s), so these runs take run-check's `--timeout 540`
  (§Run-checks).
- Device automation: no device task in this gate. The header note of tasks.md (§Device and owner items) records
  that frame time and memory of cv-096's start on D1 → D2 → D3 belong to the device campaign after `python3
  scripts/migration_ledger.py guard-device` passes (ImplementationLock-100); before that the guard refuses,
  `xcodebuild_package.py` refuses physical destinations, and nothing is installed on a device.

## Run-checks

Every check: `python3 scripts/migration_ledger.py run-check --gate R03-G16-04 --name <name> [--timeout 540] --
<argv>`, with exactly this argv (relative paths, no shell, no pipe, no inline script). A check whose argv does not
start with `timeout 540` runs with run-check's `--timeout 540` (its default is 600 s). Names: a rerun after a failure
or a change takes the next free `-rN` of its stem, with two exceptions where `-r2` is a planned run: the RECORD runs
are `host-scene`, `host-scene-a2`, then `host-scene-a3`, `-a4` … for each RECORD run that failed or whose digests
disagree (`host-scene-r2` is the run with the pins; its reruns are `host-scene-r3` …), and the phase-1 probe's
reruns are `probe-a2`, `probe-a3` … (`probe-r2` is phase 2; its reruns are `probe-r3` …). 29 checks.

| # | Name | Argv | Proves |
|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat 8e14dc566 -- Packages/ExperiencesRound03/ColorVaults Packages/ExperiencesRound03/GradientLocksmith Packages/VisualCore/Sources/VisualCoreScenes Packages/VisualCore/Tests/VisualCoreScenesTests docs/apps/gradient-locksmith` | clean start |
| 2 | `host-shared` | `timeout 540 swift test --package-path Packages/VisualCore --filter MeshSectorRingTests` | D0 |
| 3 | `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes` | lift docs |
| 4 | `api` | `python3 scripts/check_public_api.py` | only the `sectorRing` line added |
| 5 | `gl-unchanged` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GradientLocksmith` | adoption |
| 6 | `manifest-gl` | `python3 scripts/check_package_manifest.py --experience r03-g06.gradient-locksmith` | manifest |
| 7 | `host-visualcore-scenes` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests` | shared target |
| 8 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsSceneProbeTests` | D4 pieces |
| 9 | `host-scene` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsSceneTests --skip ColorVaultsPinSetTests` | SC-001 … 005, 007 |
| 10 | `host-scene-a2` | as `host-scene` (further RECORD runs `host-scene-a3`, `-a4` …) | agreeing digests |
| 11 | `host-scene-r2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsSceneTests` | pins hold |
| 12 | `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsPinSetTests` | no RECORD |
| 13 | `probe-r2` | as `probe` (phase 2, through the compiler) | FR-010 fields |
| 14 | `sim-27` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing ColorVaultsSceneTests ColorVaultsExperienceTests --result-name r03g1604-sim-27` | SC-005, 006 |
| 15 | `sim-26` | as `sim-27` with `sim-26.5`, `r03g1604-sim-26` | SC-005, 006 |
| 16 | `stills-27` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing ColorVaultsExperienceTests/ColorVaultsStillTests --result-name r03g1604-stills-27` (exported `TEST_RUNNER_VC_WRITE_STILLS`, never in the argv) | PNGs |
| 17 | `stills-26` | as `stills-27` with `sim-26.5`, `r03g1604-stills-26` | PNGs |
| 18 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/ColorVaults --baseline .build/r03g1604-cv-api.txt --update` | 303 declarations, 0 undocumented |
| 19 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow literal |
| 20 | `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter ColorVaultsSceneTests.probeCompileTimeOfTheLargestLevel` | SC-008 (printed) |
| 21 | `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|PhotonOrchard\|WavefrontWeaver\|PendulumTimeglass\|TimeLockLabyrinth\|PhaseGarden\|MoireObservatory\|AuroraGeode\|SnowflakeFoundry\|GeodeLocksmith'` (group c's filter after the move of T-R03G1604-022; valid only from that commit on) | ≤ 540 s |
| 22 | `ci-mirror-d` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'SpectrumGarden\|SurfaceSonata\|InterferenceOrchard\|PolarWaveglass\|ColorVaults'` | ≤ 540 s |
| 23 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | VisualCore change |
| 24 | `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | VisualCore change |
| 25 | `docs` | `python3 scripts/validate_docs.py` | documents |
| 26 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (run alone) | tools |
| 27 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (run alone) | tools |
| 28 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (run alone) | tools |
| 29 | `catalog` | `python3 scripts/build_catalog.py --check` (last, after any `planning_index.py build`) | catalog |

The pipe characters inside the two filters are regular-expression alternation inside one quoted argument (the table
escapes them); they are not shell pipes. `documented-decls` writes only the gitignored `.build/` file. tasks.md adds
`documented-decls-before`, `gl-pins`, `type-check-scan-vc` (the slow-literal scan of the VisualCore test file),
`build-scene`, `build-experience` and `ci-read`, and after any edit to `ColorVaults/SceneTests` once the pins are
written, the next free `host-scene-rN` and `pin-set-rN`.

API baseline counts (D0): `docs/api/visualcore-public-api.txt` has 6,511 lines today, a one-line `#` header plus
6,510 declaration lines (`check_public_api.py` prints "public declarations: 6510"; a line is a distinct "module |
kind | text" entry). The lift adds exactly one declaration line, the first line of `sectorRing`'s declaration: 6,511
declarations ("public declarations: 6511") in a file of 6,512 lines; "+1" always means that one added and none
removed.

## Order of work

1. `baseline`; the install window opens only when `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'`
   prints nothing (R03-G20-02 may compile `Packages/ExperiencesRound03`); it is checked again before each install.
2. The lift (agent A drafts; the lead installs): `host-shared`, `documented-api`, `type-check-scan-vc`; the
   adoption: `gl-unchanged`, `check_package_manifest.py --experience r03-g06.gradient-locksmith --write`,
   `manifest-gl`; the baseline line: `check_public_api.py --update` reviewed to +1 declaration line (6,510 → 6,511
   declarations, 6,511 → 6,512 file lines), `api`; `host-visualcore-scenes`. One commit with the ring, its tests, the
   baseline line, the adoption and the manifest; push with it (API baseline with the source).
3. `Package.swift`: `ColorVaultsSceneTests` with the probe only; `probe` (phase 1: pieces and the rules maximum equal
   the model's table before the compiler exists).
4. Agents B, C and D draft against the contract and the frozen name list from T-R03G1604-002 on, at the same time
   as agent A (disjoint files). The lead installs the scene sources and targets, runs `host-scene` and
   `host-scene-a2` (then `-a3`, `-a4` … if a RECORD run fails or the digests disagree), pins the five digests only
   when two exit-0 runs on the same tree print equal values, runs `host-scene-r2`, `pin-set`, `probe-r2` (phase 2),
   then commits the sources, tests, pins and the ci.yml move (group c → d with a dated comment). As run: the scene
   commit 801b3ea8a held the sources, tests and pins; the move followed as its own commit d8af791d7, and phase 2 of
   the probe came with f561b5e87.
5. Drawing and stills: `sim-27`, `sim-26` (digests equal to the host), `stills-27`, `stills-26`; commit the 10 PNGs.
6. `documented-decls` (303), `type-check-scan`, `compile-time`, `ci-mirror-c`, `ci-mirror-d` (warn > 432 s, move the
   heaviest game > 459 s; only after step 4's committed `ci.yml` move, since the `ci-mirror-c` argv is group c's
   filter without `ColorVaults`), `reference-1`, `reference-2`.
7. README (R03-G16 row, package row, date), `Packages/VisualCore/README.md` (VisualCoreScenes row names
   `Mesh.sectorRing`), `docs/automatedtesting.md` (the pin-set suite, the group move); `docs`; `script-tests-a/b/c`
   alone (no run-check or tick meanwhile); read `gh run list` after the push and record the state in research.md.
8. `/speckit-converge` and `/speckit-implement` until nothing is appended; after any edit to `ColorVaults/SceneTests`
   once the pins are written (converge, implement or reconcile), the next free `host-scene-rN` and `pin-set-rN` run
   before the seal; `catalog` last; seal and record.

`python3 scripts/prepush_scan.py` runs after every commit; evidence holds relative paths only.

## Parallel work and ownership

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, Gradient Locksmith adoption (installed), probe (phase 2 drafted by an agent), `ci.yml`, API baseline, GL manifest, READMEs, testing doc, stills, pins, ledger | installs, runs, ticks, commits |
| Agent A | `MeshPlacement+SectorRing.swift`, `MeshSectorRingTests.swift`, the Gradient Locksmith adoption draft | the shared ring, its tests and the adoption |
| Agent B | `ColorVaults/Scene/*.swift` | compiler, snapshot, records, cache |
| Agent C | `ColorVaults/SceneTests/ColorVaultsSceneTests.swift` (incl. `ColorVaultsPinSetTests`) | host tests over the curriculum |
| Agent D | `ColorVaults/Experience/ColorVaultsGeometryDrawing.swift`, `ColorVaults/ExperienceTests/ColorVaultsStillTests.swift` | GL drawing and stills |

Agents draft in isolated copies against the contract; they do not commit, push or run heavy builds. The lead installs,
builds, retests every agent result (an agent's report is not evidence), ticks and commits with explicit paths (never
`git commit -a`). Scene tests (agent C), in `@Suite("ColorVaultsScene") struct ColorVaultsSceneTests` (the form whose
`compile-time` filter worked at R03-G10-04) with the 800-scene sweep in one `static let sweep`:
`everyCurriculumLevelCompiles`, `layoutIsTheFixedNest`, `vaultHasOneFloorPerChamber`, `gatesShowTheirFilterAndPointer`,
`lightsFollowTheField`, `targetsShowTheirGlyphs`, `clashesFollowTheJudgement`, `recordsEqualTheField`,
`oneTurnChangesOnlyItsSubtree`, `everySceneFitsItsTier`, `overBudgetStepsDown`, `tooSmallBudgetIsRefused`,
`rulesMaximumFitsEveryTier`, `budgetsExistForEveryTier`, `everyPartIsClosed`, `edgeLevelsAreClosed`,
`fixturesAreR03G1601s`, `digestsArePinned`, `replayGivesOneDigestPerSetting`, `cacheEqualsCompileAndCountsGateBuilds`,
`gateCacheEvictsOldestPastItsCap`, `compilingLeavesThePlayStateUnchanged`, `impossibleLevelDigestsApart`, `refusals`,
`probeCompileTimeOfTheLargestLevel`, plus `ColorVaultsPinSetTests .noDigestIsRecord` (a second suite in the same file
reading `ColorVaultsSceneTests.pinnedDigests`); the reasons that cannot fire are mapped to them in research D10. As
installed: exactly these 25 tests and the pin-set suite; the fixtures, inspection and sweep-row types are listed in
contract §3.

Lessons applied: predicted counts from the committed builders (R03-G10-04's 15 % miss); one sweep per process; no
two shapes of one part share a position; no wall-clock assertion; typed-throws calls caught with a plain `catch`; loops
instead of nested closure literals; seams internal, no test kit in a library target; experience tests in their own
process; the API baseline with the source push; the Gradient Locksmith manifest in the adoption commit; stills only
through an exported environment variable; no e-mail- or UUID-shaped literal in a fixture; script tests alone.

## Complexity Tracking

None.
