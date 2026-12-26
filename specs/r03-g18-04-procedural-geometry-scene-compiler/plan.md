# Implementation Plan: R03-G18-04 — Wavefront Weaver: procedural geometry scene compiler

**Branch**: `r03-g18-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`) | **Date**: 2026-12-26
| **Spec**: [spec.md](spec.md)

**Input**: the clarified spec (sessions of 2026-12-26, binding), the independent model
`.autonomy/private/lead-scripts/g1804` (prediction digest
`6f10fdb8413fce89bea67a197a7d2d40226236885ba82baf9e4ccb7d15bfee3d` of `run_all.py`, reproduced unchanged at this
step; the plan's derived constants come from the new `derive.py`, which imports the model unchanged and prints its own
digest `d3f26ce3fe2fde8d179005bdf43c5083f76dc45f99a6633da1c01aae3fb96c27`) and the executed and converged plan of
R03-G17-04 (Photon Orchard, the latest scene compiler; close pending) as the pattern. Facts were read at HEAD
`561d3e0fe`; no commit after the clarify commit `4af6bec4e` touches the four code paths of `baseline`.

## Summary

The feature adds two targets to `Packages/ExperiencesRound03` in the shape Photon Orchard (R03-G17-04) settled on and
lifts one helper into VisualCore (research D0).

- **`LatticeLayout`** (VisualCoreScenes, new file `LatticeLayout.swift`): `cellCentre(_:size:lift:)` and
  `bed(size:margin:thickness:)`, Photon Orchard's `cellCentre` (PhotonOrchardSceneCompiler.swift:147–151) and
  `groundMesh` (:416–421) with the same arithmetic in the same order. Photon Orchard forwards both bit for bit (its
  five pinned scene digests unchanged, `po-unchanged`, `po-pins`; its 302 declarations unchanged,
  `documented-decls-po`).
- **`WavefrontWeaverScene`** (pure, host-testable). `WavefrontWeaverSceneCompiler.compile(level, state:, tier:)`
  returns a `WavefrontSceneSnapshot`: the ground, the rocks (when the level has rocks), the marks (round rings and
  square frames), one part per source (body, oscillator ring, hand), one shells part per source whose crest meets the
  lattice (clipped octahedral facets, 0.03-thick slabs) and the nodes (one bead per node cell). Its source, shell, mark
  and node records, the field line and the judgement are read from `WavefrontWeaverField`. `WavefrontSceneCache` builds
  the three level-only parts once per detail row and each source and shells part once per (row, kind, source, cell,
  phase) through the shared `MeshCache` (128 entries).
- **`WavefrontWeaverExperience`** (iOS only). `WavefrontWeaverGeometryDrawing` is a `RenderScene` over the shared
  `PartMeshDrawing`, framed with `SphereFraming` (Photon Orchard's drawing with Wavefront Weaver's types and colours).

Every other mesh primitive, the merge, validation, digest, row fallback, batch planner, cache, renderer, still encoder
and coverage mask are the shared ones. Wavefront Weaver stays in CI group c (clarify Q15).

**Contract compile (plan step, 2026-12-26)**: the contract's public API and a full draft of the compiler were built in a
scratch copy of the three packages (outside the repository): `swift build --build-tests` of `ExperiencesRound03` exit 0
with the two new targets and their test targets; the draft reproduces the model in Swift (records digest `bc5fd415…`
over the 200 curriculum scenes, counts digest `d58c69f3…`, row sums 552,009 / 367,969 / 298,593 / 180,017, no
step-down, the 12 pieces and the rules bound on all four rows, the four fixture scenes' counts and records digests;
4 tests, 14.5 s); `LatticeLayoutTests` 5 of 5 pass; Photon Orchard's scene target with the forwarding passes 31 tests
in 3 suites with its five pins unchanged (60.7 s); `check_public_api.py` on the copy reports exactly 3 added
VisualCoreScenes lines (6,516 → 6,519 declarations) and Wavefront Weaver 222 → 292 declarations (Scene 59, Experience
11), 0 undocumented. No repository file was changed by the plan step. **As installed** (implement, 2026-12-26):
the repository gives the same counts (`api` 6519, `documented-decls` 292, `documented-decls-po` 302, all 0
undocumented), the scene target passes 32 tests in 3 suites (`host-scene-r3`) and the probe prints the model's values
(`probe-r2`, research §Measurements at implement).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency, typed throws); no GLSL in this feature (the shared mesh program).
- **Primary Dependencies:**
  - `WavefrontWeaverScene` uses WavefrontWeaverCore (`WavefrontWeaverLevel`, `WeaveState`,
    `WavefrontWeaverField.readout`/`judge`/`applied`, `WavefrontReadout`, `WeaveMarkState`,
    `WavefrontWeaverPuzzle.isBoard`'s order, `WavefrontWeaverCurriculum` in tests), VisualCoreScenes (`Mesh` and its
    shapes, the new `LatticeLayout`, `Mesh.extrusion`, `Mesh.orthonormalFrame`, `Mesh.sphere`, `Mesh.bevelledBox`,
    `Mesh.dialMark`, `Mesh.band`, `Mesh.tube`, `Mesh.merged`, `MeshCache`, `SceneMeshBuild`, `SceneRowPlan`,
    `FamilyBudget`, `SphereFraming`, `MeshBounds`) and VisualCoreMath (`Vec3`, `Vec2`, `GridPoint`, `OrbitCamera`,
    `StableHash`).
  - `WavefrontWeaverExperience` uses the scene target plus, on iOS only, VisualCoreRendering (`RenderScene`,
    `PartMeshDrawing`, `RenderHost`, `StillImage`, `StillImageEncoder`, `MemoryWarningObserver`).
- **Storage:** none. Snapshots are not persisted; stills are written only into the folder named by an exported
  `TEST_RUNNER_VC_WRITE_STILLS` (an absolute folder path, one per runtime).
- **Testing:** Swift Testing; host `swift test`; simulators through `scripts/xcodebuild_package.py`; every run through
  `migration_ledger.py run-check` with an exact argument list (§Run-checks).
- **Target Platform:** iOS 26+ and a macOS 15 host; the experience target compiles to an empty module on macOS.
- **Project Type:** SwiftPM library targets inside the experience package of the one app (ADR-0009).
- **Performance Goals:** one tier-0 compile of ww-084's target (the largest curriculum scene, 5,687 vertices) under
  50 ms on the host in release (printed, not asserted; Photon Orchard's 7,486-vertex po-092 took 11.5 ms,
  `R03-G17-04.compile-time`). The 800-scene sweep is computed once per test process and shared by the scene suite and,
  from phase 2, the probe. **Measured at plan (scratch draft, debug):** the 800 compiles plus records and counts texts
  took 14.5 s in one test; bounded by the 540 s run limit. **Measured at implement:** `compile-time` printed `PROBE
  scene-compile-ms ww-084 7.240` (release, under 50 ms); the installed sweep printed `scene-tests sweep-ms` 17,787.5
  … 18,375.0 in the four host scene runs (`host-scene`, `-a2`, `-r2`, `-r3`) and 11,263.3 in `probe-r2`.
- **Constraints:** the "Wave mathematics" budgets of tiers 0 … 3 (BatchPlanner.swift:110–113); no GPU, time or
  randomness in the compiler; one writer per file; lines ≤ 120; LF.
- **Scale/Scope:** at most 12 parts and draw calls and 18,532 vertices per scene at row 0 (rules bound, model); 3 … 10
  parts over the curriculum.
- **Memory budget:** research D12: a snapshot ≤ 1.52 MB of CPU vertex and index data (rules bound, row 0); the cache
  ≤ 6.8 MB by `MeshCache`'s byte measure (128 entries of at most 52,992 bytes) plus the level-only parts ≤ 0.61 MB
  per row; the GPU copies of a drawn scene ≤ 0.78 MB (24 bytes per vertex, 4 per index). Arithmetic only; device
  memory waits for ImplementationLock-100.
- **XcodeGen:** no app target links Wavefront Weaver or Photon Orchard before their X gates (`project.yml` names
  neither), so `project.yml` is unchanged and no `xcodegen generate` runs. Photon Orchard's forwarding is bit-identical
  and adds no product.
- **Device automation:** prepared but disabled: no device task in this gate (§Host SwiftPM commands, last bullet).

## Constitution Check

| Principle | Result |
|---|---|
| I Proven renderer only | pass: the shared `MeshRenderer` through `PartMeshDrawing` on the GL ES → ANGLE → Metal path |
| II App-neutral public API | pass: `LatticeLayout` is game-neutral (a `GridPoint` lattice); game types stay in `ExperiencesRound03`; reuse: the lattice layout lifted and adopted bit for bit (D0), the facet corners by `ConvexHull2D.hull` (D4) and the field line by `CurriculumText.joined` (D3), no private copy (analyze) |
| II-a Preserve the reference | pass: `reference-1`, `reference-2` (VisualCoreScenes changes) |
| III GPU lifecycle and thread ownership | pass: GPU copies owned by the drawing's context, made, drawn and released only on the render host's main thread with that context current (`RenderScene` is `@MainActor`); released on warning, teardown, loss |
| IV Host-testable, test-first | pass: the compiler is pure; tests drafted before the code they prove; the phase-1 probe precedes the compiler |
| V Implementation before devices | pass: no device work and no device task; frame time and memory wait for ImplementationLock-100 |
| VI Evidence over assertion | pass: every count from the model, re-measured by the probe and asserted by tests |
| VII Accessible UI | pass: shape, count and place tell states apart (ball or block body and hand, round ring or square frame, a bead or none, hand and crest direction), never colour alone; no controls here |
| VIII Public Apple APIs, privacy | pass: no network, tracking or purchase code |
| IX Bounded untrusted input | pass: tier and state validated first (FR-012); bounded parts, vertices, radii, facets and cache |
| X Licensing and provenance | pass: every mesh from the level's numbers and the repository's code |
| XI One app | pass: targets inside the experience package; no app target, bundle id, scheme or store listing |
| XII One purchase, no ads | pass: entitlement stays with the shared purchase controller, untouched; no ad or tracking code |
| XIII Code-driven visuals | pass: every mesh from the level's numbers and the shared builders; no asset; identity kept (§Game identity) |

Re-check after design: unchanged (pass).

## Project Structure

### Documentation (this feature)

```text
specs/r03-g18-04-procedural-geometry-scene-compiler/
  spec.md  plan.md  research.md  data-model.md  quickstart.md  contracts/scene.md  checklists/  tasks.md
```

### Source Code (repository root)

```text
Packages/VisualCore/
  Sources/VisualCoreScenes/LatticeLayout.swift                          (agent A) LatticeLayout
  Tests/VisualCoreScenesTests/LatticeLayoutTests.swift                  (agent A) host tests
  README.md                                                             (lead) LatticeLayout sentence (now :871)
Packages/ExperiencesRound03/
  Package.swift                                                         (lead) 2 products, 2 targets, 2 test targets
  PhotonOrchard/Scene/PhotonOrchardSceneCompiler.swift                  (agent A drafts, lead installs) forwards
  WavefrontWeaver/Scene/WavefrontWeaverScene.swift                      (agent B) kinds, roles, records, snapshot
  WavefrontWeaver/Scene/WavefrontWeaverSceneCompiler.swift              (agent B) shells, parts, compile, cache
  WavefrontWeaver/SceneTests/WavefrontWeaverSceneTests.swift            (agent C) host and simulator tests, pin set
  WavefrontWeaver/SceneTests/WavefrontWeaverSceneProbeTests.swift       (agents E1, E; lead) the probe
  WavefrontWeaver/Experience/WavefrontWeaverGeometryDrawing.swift       (agent D) iOS RenderScene
  WavefrontWeaver/ExperienceTests/WavefrontWeaverStillTests.swift       (agent D) stills, release and rebuild
docs/api/visualcore-public-api.txt                                      (lead) +3 declaration lines (D0)
docs/apps/wavefront-weaver/stills/{ios27,ios26}/ww-0X1.png              (lead) 10 PNGs under VC_WRITE_STILLS
docs/apps/wavefront-weaver/stills/{ios27,ios26}/SHA256SUMS              (lead) shasum -a 256 of the five PNGs
README.md, docs/automatedtesting.md                                     (lead)
```

Installed (2026-12-26): LatticeLayout.swift 38 lines, LatticeLayoutTests.swift 143 (`64eb91fc1`, the README
sentence after the hueGlyph paragraph); WavefrontWeaverScene.swift 295, WavefrontWeaverSceneCompiler.swift 768,
WavefrontWeaverSceneTests.swift 3,314, WavefrontWeaverSceneProbeTests.swift 138 (`8fdb4372d`);
WavefrontWeaverGeometryDrawing.swift 198, WavefrontWeaverStillTests.swift 203, the 10 PNGs and two `SHA256SUMS`
(`340d4c9bf`); the Photon Orchard forwarding, 5 insertions and 9 deletions in PhotonOrchardSceneCompiler.swift
(`c2a675fc2`).

**Structure Decision**: the per-game `Scene` / `Experience` target pair of every round-three scene gate; the shared
lattice layout in VisualCoreScenes. Wavefront Weaver has no package manifest (`docs/apps/wavefront-weaver/` does not
exist; it is packaged at its X gate) and is not a registered candidate before R03-G18-10, so no presenter, no
`Catalog/registrations.json` entry, no `RealCatalogTests` registrations line, no `test_scripts.py` linked product, no
`project.yml` link and no `xcodegen generate` belong to this gate. Photon Orchard has no package manifest either
(`docs/apps/photon-orchard/` holds `stills/` only; none of the nine manifests under `docs/apps/` names
`VisualCoreScenes` or `PhotonOrchard`), so its adoption refreshes none (row 45, conditional).

## Architecture and data flow

```text
WavefrontWeaverLevel + WeaveState + tier
      │  (read only; tier, then the board checks of isBoard split by reason, research D5)
      ▼
WavefrontWeaverSceneCompiler ── LatticeLayout.cellCentre ──▶ world positions (pitch 1, lift 0.70, lattice z up; D1)
      │── readout / judge ──▶ source, shell, mark, node records, field line, judgement ──────────────────▶ records
      │── per source: crestShell(size, k, cell, φ) ──▶ radii (12 m − φ) and octant facets, exact integers (D4)
      │── ground: LatticeLayout.bed(size, 0.30, 0.10) ─────────────────────────────────────────────────▶ ground 0
      │── rocks: per rock bevelledBox(0.40, 0.06) at the centre ──▶ merged ───────────────────────────▶ rocks 0
      │── marks: per target band(0.30, 0.40, ring segments), per forbidden band(…, 4) ──▶ merged ────────▶ marks 0
      │── source k: sphere 0.18 or bevelledBox 0.32 + tube(N oscillator samples) + dialMark hand ──▶ merged ▶ source k
      │── shells k: per facet extrusion(polygon, 0.03) in the frame of orthonormalFrame(n) ──▶ merged ──▶ shells k
      │── nodes: per node cell sphere 0.08 at c + (0, 0.38, 0) ──▶ merged ──────────────────────────────▶ nodes 0
      │── SceneMeshBuild.closed per part ──▶ SceneRowPlan.firstFitting(budget of tier k) ──▶ step down or refuse
      ▼
WavefrontSceneSnapshot (parts, records, detailTier, counts, bounds, recordsDigest, digest) ◀── WavefrontSceneCache
      │                                               (level parts per row; MeshCache of source and shells parts)
      ▼
WavefrontWeaverGeometryDrawing (iOS RenderScene) ── PartMeshDrawing<WavefrontPartKey> ── one Lambert MeshRenderer
Stills test ── RenderHost.renderOffscreen ── ProjectedCoverage (VisualCoreScenes) ── StillImageEncoder (PNG)
```

Call flow of a step (R03-G18-06 will drive it): play applies a `WeaveMove` → new `WeaveState`
(`WavefrontWeaverField.applied`, WavefrontWeaverField.swift:274) → `cache.snapshot(state:tier:)` builds the stepped
source's two parts for its new (row, kind, source, cell, phase) keys only (the other keys hit `MeshCache`), the nodes
part and every record → `drawing.update(snapshot)` rebuilds only renderers whose mesh changed (one source key per step
on all 415 witness steps; the nodes part changes 273 times over them, model).

## Package dependency graph

```text
VisualCoreMath ◀── VisualCoreScenes (LatticeLayout, MeshCache, SceneRowPlan, ProjectedCoverage)
VisualCoreMath, VisualCoreSimulation ◀── WavefrontWeaverCore (R03-G18-01 … 03, unchanged)
WavefrontWeaverCore, VisualCoreScenes, VisualCoreMath, VisualCoreSimulation ◀── WavefrontWeaverScene
WavefrontWeaverScene, VisualCoreRendering (iOS) ◀── WavefrontWeaverExperience
VisualCoreScenes ◀── PhotonOrchardScene (forwards cellCentre and groundMesh to LatticeLayout)
VisualCoreScenes ◀── VisualCoreRendering (PartMeshDrawing) ◀── WavefrontWeaverExperience
```

`Package.swift` entries (lead), next to `WavefrontWeaverCore` (product at :85–86, target at :180–190 at `561d3e0fe`;
re-read at install, the file is shared with other gates):

- products `.library(name: "WavefrontWeaverScene", …)`, `.library(name: "WavefrontWeaverExperience", …)` under the
  comment "R03-G18-04: Wavefront Weaver's scene compiler and its GL drawing.";
- `.target(name: "WavefrontWeaverScene", dependencies: ["WavefrontWeaverCore", VisualCoreScenes, VisualCoreMath,
  VisualCoreSimulation], path: "WavefrontWeaver/Scene")` (`VisualCoreSimulation` for `CurriculumText.joined`,
  analyze);
- `.testTarget(name: "WavefrontWeaverSceneTests", dependencies: ["WavefrontWeaverScene", "WavefrontWeaverCore",
  VisualCoreScenes, VisualCoreMath, VisualCoreSimulation], path: "WavefrontWeaver/SceneTests")`, first without
  `WavefrontWeaverScene` for the phase-1 probe (SwiftPM refuses a target without sources; R03-G10-04 U1);
- `.target(name: "WavefrontWeaverExperience", dependencies: ["WavefrontWeaverScene", "WavefrontWeaverCore",
  VisualCoreRendering (iOS only), VisualCoreScenes, VisualCoreMath], path: "WavefrontWeaver/Experience")`, added with
  its first real sources;
- `.testTarget(name: "WavefrontWeaverExperienceTests", dependencies: ["WavefrontWeaverExperience",
  "WavefrontWeaverScene", "WavefrontWeaverCore", VisualCoreRendering (iOS only), VisualCoreScenes, VisualCoreMath],
  path: "WavefrontWeaver/ExperienceTests")`, added with the still tests: the list of `PhotonOrchardExperienceTests`
  (Package.swift:223–229).
- Above, `VisualCoreScenes`, `VisualCoreMath` and `VisualCoreSimulation` stand for `.product(name: …, package:
  visualCore)`, and `VisualCoreRendering (iOS only)` for `.product(name: "VisualCoreRendering", package:
  "VisualCoreRendering", condition: .when(platforms: [.iOS]))`, exactly as in the Photon Orchard entries
  (Package.swift:192–229). These entries compiled in the scratch contract compile.

## Decisions (ADR summary)

No repository ADR is added: the packaging is ADR-0009's, and the lift follows the reuse ruling of 2026-12-03.

| Decision | Choice | Record |
|---|---|---|
| Lattice layout | lifted as `LatticeLayout.cellCentre` and `.bed`; Photon Orchard forwards bit for bit | research D0, clarification 6 |
| Layout | fixed lattice, pitch 1, layer lift 0.70, lattice y → world −z, lattice z up | D1, clarification 1 |
| Parts and shapes | six kinds; shape codes the state, not colour | D2, clarification 2 |
| Records and digest | integer records; float mesh digests pinned bit for bit | D3, D11, clarification 5 |
| Crest shells | exact integer facets in units of 1 ÷ (2 k), clipped to the lattice walls; corners ordered by the shared `ConvexHull2D.hull` (exact on these integers); slabs by `Mesh.extrusion` in a proper frame of `Mesh.orthonormalFrame`; kept in the game (Q13) | D4, clarification 3 |
| Detail rows | four rows; no curriculum or legal scene steps down | D6, clarification 4 |
| Cache | level parts per row; source and shells parts in one `MeshCache` of 128 entries keyed (((row · 2 + kind) · 4 + source) · 64 + cell) · 12 + phase | D7 |
| CI | Wavefront Weaver stays in group c (fallback stated in D9) | D9, clarify Q15 |
| Stills | five band leaders, 256 × 256, tier 0 | D8, spec §GL-still acceptance |

## Swift boundary and fail-closed paths

The precise public API is in [contracts/scene.md](contracts/scene.md). Fail-closed paths:

- `LatticeLayout.bed` throws `.invalidInput` for a side below 1 or a margin that is not finite and ≥ 0, before any
  point is made, and passes `Mesh.flatPrism`'s own refusal of a depth ≤ 0 through; `cellCentre` is total (no throw).
  Photon Orchard's callers keep their checked levels, so its refusals cannot fire there (`po-unchanged`).
- `compile` validates the tier, then the state (research D5), and throws `.tier` or `.state(reason:)` on the first
  bad value, before reading the field or building any mesh; `FamilyBudget.round3`'s error maps to `.tier`. After the
  checks the order is the budget lookup, the records (one readout, one crest shell per source), then per detail row
  the parts and the batch plan (`SceneRowPlan.firstFitting`); a part caught from `MeshCache` becomes
  `.mesh(part: "<kind> <k>", …)` through `cacheFailure` (contract §3).
- A shared shape error or a failed closure check throws `.mesh(part: "<kind> <index>", reason:)` through
  `SceneMeshBuild.closed`; no partial snapshot is returned.
- A plan above the tier budget steps down one row at a time; past row 3 it throws `.budget(tier:vertices:)`; another
  plan error throws `.mesh(part: "scene", …)`.
- A facet with fewer than 3 distinct points is not drawn (exact integer test, never a float tolerance); a shells part
  with no facet is absent. A slab error throws `.mesh(part: "shells <k>", …)` (cannot fire: smallest kept edge
  0.235702, area 0.024056; asserted by `shellsFollowTheCrests`).
- The drawing records `failureReason` on a thrown setup, build or draw, releases every GPU copy and draws only the
  clear colour until the next `setup`; the snapshot and the play state are untouched.

There is no GLSL boundary in this feature: the shared mesh program draws the parts (translucency, interference colour
and emission are R03-G18-05).

## Context lifecycle and CPU / renderer isolation

`PartMeshDrawing` (PartMeshDrawing.swift:44) holds one renderer per part key, built in the context that is current
when it draws. As in Photon Orchard, `setup` clears an earlier failure and starts observing memory warnings; `render`
resets the GL state and draws the parts through `PartMeshDrawing.draw` with the `SphereFraming` camera of the
snapshot's bounds, building changed parts lazily; it releases everything on `teardown`, on a memory warning and on
context loss, and rebuilds from the CPU snapshot on the next `render`. The CPU snapshot never depends on the GPU: the
compiler runs without a context on the host, and the drawing only reads snapshots
(`compilingLeavesThePlayStateUnchanged` and the still tests' release and rebuild prove both sides). Thread affinity:
`WavefrontWeaverGeometryDrawing` is `@MainActor` like `RenderScene`, and every GL call runs on the render host's main
thread with the drawing's context current; a Swift actor alone is not taken as the EGL-thread guarantee (constitution
III), the render host's ownership is. The compiler and the snapshot are `Sendable` values with no GL and no thread
affinity. `WavefrontSceneCache` is a non-`Sendable` final class because the shared `MeshCache` is a non-`Sendable`
class meant for one actor (MeshCache.swift:18–21); it is owned by one actor (the presenter on the main actor from
R03-G18-06; one test at a time in the tests) and never shared.

## Numeric stability

Research D10: integer records; the crest shells' kept-or-dropped decision and point set are exact integers
(coordinates in units of 1 ÷ (2 k), so every radius (12 m − φ) ÷ k and every wall at a half cell is an integer), and
the polygon order is the shared `ConvexHull2D.hull` on those integer values, exact (research D4); binary64 positions
from decimal constants, the lattice coordinates and the shared builders' libm `cos`/`sin`
(sphere, tube frames, band), equal on the host, iOS 27.2 and 26.5 in every earlier round-three scene; the facet normal
(σx, σz, −σy) ÷ √3 and the frame of `Mesh.orthonormalFrame` are pure binary64 arithmetic. Tests compare positions
within 1e-9 and the five scene digests bit for bit. The model hashes integers only. No float decides an arrival, node,
mark, intensity, facet or verdict.

## Fixtures

- The 100 levels of the stored curriculum (`WavefrontWeaverCurriculum.load()`, WavefrontWeaverCurriculum.swift:686;
  catalog digest `83abe769…` pinned in R03-G18-03), at their start and target states and along their witnesses (515
  settings, 415 steps: 285 moves, 130 turns).
- Literal levels in the scene tests (`WavefrontSceneFixtures`, not shared with `WavefrontWeaverCoreTests`):
  `r03-g18-fx-small`, `r03-g18-cx-coherence` and `r03-g18-cube` (certified impossible; every object maximum), each
  copied from `WavefrontWeaverTestFixtures.swift` (`WeaverFixtures`, :62, :82, :150) with its fingerprint pinned to
  R03-G18-01's (WavefrontWeaverLevelTests.swift:34, :36, :42); fx-small's solution `[[0, 0, 1], [2, 2, 0]]`, phases
  `[4, 0]` (:69) and 4-step witness (WavefrontWeaverReplayTests.swift:146) as literals. Model counts (rows 0 and 3):
  fx-small start 2,619 / 3,764 and 1,019 / 976, solution 3,399 / 5,308 and 1,151 / 1,296; cx-coherence start 1,917 /
  2,948 and 585 / 620; cube start 10,792 / 16,684 and 3,040 / 3,580 (`impossible`). Reproduced by the scratch draft.
  Installed besides: `cubeTwin()` (the cube with `certifiedImpossible: false`, research D3) and the synthetic
  `smallestFacet()` level `r03-g18-04-smallest-facet` (2 × 1 × 1, λ 2, one source at (0, 0, 0) with φ 11; research
  D4's smallest facet).
- The rules bound is not a level (four sources with block bodies and block hands, 16 rocks, 8 + 8 marks, four copies
  of the largest shells part and 32 beads cannot share one 4 × 4 × 4 lattice): `rulesBoundFitsEveryTier` and the probe
  build its 12 parts from the compiler's internal part builders with synthetic placements (contract §3) and compare
  18,532 / 12,436 / 10,724 / 6,604 vertices.
- Pinned values: the five scene digests (RECORD rule, D11; written at T-025 from two agreeing exit-0 runs, equal to the
  plan step's scratch values); asserted model values: row sums, extremes, the still
  records of ww-001 and ww-081, the curriculum records digest `bc5fd415…` and counts digest `d58c69f3…` (D3), the 584
  cache keys, the step counts 377 / 17 / 21 and 273, the counterexample counts 55, 190 (1,796; 60 flat), 603 (66).

## Pre-mortem: Wave mathematics visual complexity

Six months on, a weave reads as a nest of blue plates. The crest shells are the puzzle, yet this feature draws every
facet of every source in one opaque Lambert colour: the cube fixture stacks three sources' shells (up to 28 facets
each) inside a 4 × 4 × 4 glass box, where the front facets hide the node beads behind them; an oscillator tube (0.05
wide) spans about 1.5 px in a 256-pixel still; a node bead (0.16 across) sits inside the shells that make it, so the
answer is drawn where it is hardest to see.

- **Mitigations here:** shape codes every state (ball or block body and hand, round ring or square frame, a bead or
  none, the hand and the oscillator crest pointing along the phase); slabs are 0.03 thin so the lattice reads through
  their gaps; facets are clipped to the walls (no shell beyond the bed's extent plus 0.0087); beads float 0.38 above
  the cell centre, above the bodies; the coverage test compares the GL frame with the CPU projection, so sub-pixel
  shapes count the same on both sides; the scene digest and records pin every facet count, so a later look cannot drop
  one silently.
- **Mitigations deferred:** translucent shells, interference colour on shells and field, node emission and the shells'
  expansion (R03-G18-05); a camera that frames the selected layer and touch (R03-G18-06); motion (R03-G18-07).
- **Early warning:** the ww-081 still (4 × 4 × 2, three sources, three shells parts, 10 parts) is committed for review;
  the probe prints each still's part counts; if R03-G18-05 cannot show the nodes through opaque-equivalent shells at
  256 px, the slab thickness, the bead lift or the camera is revisited there with new pins, never here silently.

## Game identity

- **Mechanic** (R03-G18-01, unchanged here): sources emit taxicab waves on a shared wavelength; a cell is a bright
  node exactly when every source arrives at index 0; the player moves unanchored sources and turns unlocked dials
  until every target is a node and no forbidden cell is. The scene shows exactly that rule: the crest shells are the
  arrival-0 surfaces, and the beads sit where they all cross.
- **Geometry signature:** the shared `LatticeLayout` is a formula, not identity. Photon Orchard draws lanterns,
  triangular glass prisms with pointers, floating crystals with crowns, leaf tufts and bending light tubes; Wavefront
  Weaver draws balls and blocks ringed by phase oscillators, octahedral taxicab shells clipped at the glass walls, node
  beads where every shell crosses, floor rings and square frames.
- **Shader signature:** none in this gate (no GLSL; the shared GLSL ES 3.00 mesh program draws Lambert colours per
  role). The signature (translucent interference shells, emission) is R03-G18-05's, which must show it apart from the
  other Wave-mathematics looks.

## Host SwiftPM commands, simulator matrix and device automation

- Host: `swift test --package-path Packages/VisualCore --filter LatticeLayoutTests`; `swift test --package-path
  Packages/ExperiencesRound03 --filter PhotonOrchardSceneTests`; `--filter WavefrontWeaverSceneProbeTests`; `--filter
  WavefrontWeaverSceneTests` (with `--skip WavefrontWeaverPinSetTests` before the pins).
- Scope of `--filter WavefrontWeaverSceneTests`: the filter is a regular expression over `<target>.<suite>/<test>`, so
  it selects the whole test target: the scene suite, `WavefrontWeaverPinSetTests` (unless skipped) and the probe
  `WavefrontWeaverSceneProbeTests`. From phase 2 the probe reads the same `static let sweep`, so the 800 scenes are
  compiled once per process. `pinnedDigests`, `pinnedIndices` and `probeCompileTimeOfTheLargestLevel` never read
  `sweep`, so `pin-set` and `compile-time` do not compute it.
- Time against the 540 s limit (`timeout 540` counts the build): R03-G17-04 measured elapsed `host-scene` 38.1 s,
  `host-scene-r3` 60.4 s, `pin-set` 8.1 s, `probe-r2` 52.9 s, `build-experience` 123.0 s, `host-visualcore-scenes`
  29.8 s (ledger records `R03-G17-04.*`). Estimated here: the sweep 12 … 22 s (scratch draft 14.5 s for 800 compiles
  in debug; Photon Orchard's 1,695,912 summed vertices took 16.3 … 26.7 s, this curriculum sums 1,398,588); the cache
  over all 515 witness settings at tier 3 (521,529 vertices) about 4 s; `host-scene*` 40 … 120 s; `probe-r2` 30 … 90 s;
  `po-unchanged` about 61 s (scratch run 60.7 s of test time); all below the 432 s warning. **Measured at implement**
  (elapsed, run-check records): `host-shared` 10.0 s, `host-visualcore-scenes` 29.1 s, `probe` 29.1 s, `build-scene`
  11.2 s, `host-scene` 38.4 s, `host-scene-a2` 32.8 s, `host-scene-r2` 35.3 s, `pin-set` 8.9 s, `probe-r2` 62.9 s,
  `host-scene-r3` 61.1 s, `pin-set-r2` 8.8 s, `build-experience` 6.2 s, `type-check-scan` 19.9 s, `compile-time`
  73.1 s, `po-unchanged` 128.1 s (55.4 s of test time), `ci-mirror-c` 374.9 s (alone on `8fdb4372d`, no move),
  `reference-1` 31.0 s, `reference-2` 33.0 s; all below 432 s.
- Shared statics against the 30 s per-test rule: the scene suite's first reader of `sweep` takes about 15 … 22 s; the
  phase-2 probe test (sweep, promised lines and the cache run) about 20 … 30 s. A scene-suite test above 30 s whose
  time is the wait for a shared `static let` is recorded in research; if the probe test is above 30 s, the cache cost
  moves into a second probe test, `probeReplayAllCost`, in the same non-failing suite (a split, not a shortening; R03-
  G17-04 D14 did exactly this). No test is shortened. A run above 432 s is split by suite (`host-scene*` with `--skip
  'WavefrontWeaverPinSetTests|WavefrontWeaverSceneProbeTests'`, the probe then only as `probe-r2`). **Measured:**
  the scene suite passed after 24.2 … 24.7 s in the host runs (its slowest tests wait for the sweep); the phase-2
  probe test with the cache run took 48.4 s at agent E's draft run, so `probeReplayAllCost` was split out: in
  `probe-r2` `piecesAndRulesBound` passed after 21.4 s and `probeReplayAllCost` after 26.6 s.
- Simulators (by runtime, never by an identifier): `sim-27.2` and `sim-26.5` through `scripts/xcodebuild_package.py
  --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --action test --only-testing
  WavefrontWeaverSceneTests WavefrontWeaverExperienceTests`; the two runtimes may run in parallel (separate
  DerivedData per destination; owner ruling of 2026-11-14, CLAUDE.md rule 7); no system accessibility audit
  (`VC_RUN_AUDITS` unset). `xcodebuild_package.py` has no `--max-seconds`, so these runs take run-check's `--timeout
  540`. R03-G17-04's `sim-27` and `sim-26` took 440.6 s and 427.0 s in parallel (after a foreign load); R03-G16-05's
  later pairs took 148.8 / 148.0 s and 139.4 / 139.3 s, so the pair stays parallel (analyze); if a parallel pair
  passes 432 s again they run one after the other (a scheduling change, no test change). Still tests run only on
  `sim-27.2` and
  `sim-26.5` (never on the host: the experience target is empty on macOS). **Measured** (simulator figures): `sim-27`
  124.7 s and `sim-26` 128.0 s as a parallel pair (the scene tests 32 in 3 suites in 64.0 s and 66.1 s, the still
  tests 3 in 1 suite on each runtime, the five scene digests equal to the pins); `stills-27` 12.5 s and `stills-26`
  14.0 s, one after the other.
- Device automation (prepared, disabled): no device task in this gate. The header note of tasks.md records that frame
  time and memory of ww-084's target on D1 → D2 → D3 belong to the device campaign after `python3
  scripts/migration_ledger.py guard-device` passes (ImplementationLock-100); before that the guard refuses,
  `xcodebuild_package.py` refuses physical destinations, and nothing is installed on a device. The still tests are the
  automation a device run would reuse (`--only-testing WavefrontWeaverExperienceTests/WavefrontWeaverStillTests`),
  with a device destination only after the guard passes.

## Run-checks

Every check: `python3 scripts/migration_ledger.py run-check --gate R03-G18-04 --name <name> [--timeout S] --
<argv>`, with exactly this argv (relative paths, no shell, no pipe, no `bash -c`, no `python3 -c`, no inline script).
A check whose argv does not start with `timeout 540` runs with run-check's `--timeout 540` (its default is 600 s),
except `script-tests-a/b/c`, which take `--timeout 900`. Names: a rerun after a failure or a change takes the next free
`-rN` of its stem, with two exceptions where `-r2` is a planned run: the RECORD runs are `host-scene`,
`host-scene-a2`, then `host-scene-a3`, `-a4` … for each RECORD run that failed or whose digests disagree
(`host-scene-r2` is the run with the pins; its reruns are `host-scene-r3` …), and the phase-1 probe's reruns are
`probe-a2`, `probe-a3` … (`probe-r2` is phase 2; its reruns are `probe-r3` …). `<base>` is `4af6bec4e` (the clarify
commit; no later commit touches the four paths at `561d3e0fe`, and the plan commit adds spec documents only). Base
rule: just before `baseline` runs, `git log -1 --format=%h 4af6bec4e..HEAD --` with its four paths is read; if it
prints a commit (for example R03-G17-04's close under `PhotonOrchard/`), that commit replaces `4af6bec4e` in the
argvs of rows 1 and 9 and is named in the tick. 41 planned checks (rows 1 … 41), three for the CI fallback only (rows
42 … 44) and one conditional row (45).

| # | Name | Argv | Proves |
|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat 4af6bec4e -- Packages/ExperiencesRound03/WavefrontWeaver Packages/ExperiencesRound03/PhotonOrchard Packages/VisualCore/Sources/VisualCoreScenes Packages/VisualCore/Tests/VisualCoreScenesTests` | clean start |
| 2 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/WavefrontWeaver --baseline .build/r03g1804-ww-api-before.txt --update` | 222 declarations, 0 undocumented |
| 3 | `g1704-recorded` | `git grep --no-index -c -E -e '"id":"R03-G17-04",.*"status":"pass","attempts":' -- .autonomy/migration/ledger.json` | R03-G17-04 recorded pass: exits 1 while it is pending (as at `561d3e0fe` and `0f50bb773`), so the Photon Orchard install window opens only on exit 0; run once, after a hand read of the pattern prints 1 (as R03-G17-04 ran `g1604-recorded`: one record, exit 0) |
| 4 | `host-shared` | `timeout 540 swift test --package-path Packages/VisualCore --filter LatticeLayoutTests` | D0 |
| 5 | `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes` | lift docs |
| 6 | `api` | `python3 scripts/check_public_api.py` | only the three `LatticeLayout` lines added (6,519 declarations) |
| 7 | `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow literal in the lift's tests |
| 8 | `po-unchanged` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneTests` | adoption: Photon Orchard's scene target (31 tests in 3 suites) and five pins pass |
| 9 | `po-pins` | `python3 scripts/compare_line_range.py 4af6bec4e Packages/ExperiencesRound03/PhotonOrchard/SceneTests/PhotonOrchardSceneTests.swift 243 247` | pins unedited |
| 10 | `no-layout-copy-po` | `git grep --no-index -L -F -e 'size.x - 1) / 2' -e 'size.y - 1) / 2' -e '/ 2 + groundMargin' -- Packages/ExperiencesRound03/PhotonOrchard/Scene/PhotonOrchardSceneCompiler.swift` | no layout copy left |
| 11 | `documented-decls-po` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard --baseline .build/r03g1804-po-api.txt --update` | Photon Orchard 302 declarations, 0 undocumented after the forwarding |
| 12 | `host-visualcore-scenes` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests` | shared target |
| 13 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverSceneProbeTests` | D6 pieces, rules bound (phase 1) |
| 14 | `build-scene` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | scene installs |
| 15 | `host-scene` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverSceneTests --skip WavefrontWeaverPinSetTests` | SC-001 … 005, 007 |
| 16 | `host-scene-a2` | as `host-scene` (further RECORD runs `host-scene-a3`, `-a4` …) | agreeing digests |
| 17 | `host-scene-r2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverSceneTests` | pins hold |
| 18 | `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverPinSetTests` | no RECORD |
| 19 | `probe-r2` | as `probe` (phase 2, through the compiler) | FR-010 fields |
| 20 | `no-layout-copy-ww` | `git grep --no-index -L -F -e 'size.x - 1) / 2' -e 'size.y - 1) / 2' -e 'Mesh.flatPrism' -- Packages/ExperiencesRound03/WavefrontWeaver/Scene/WavefrontWeaverSceneCompiler.swift` | no private layout or bed |
| 21 | `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|WavefrontWeaver\|PendulumTimeglass\|TimeLockLabyrinth\|PhaseGarden\|MoireObservatory'` (group c's filter of ci.yml:316 at `561d3e0fe`; re-read at the scene commit) | exit 0 within 540 s; above 432 s a recorded warning, above 459 s the fallback of research D9 |
| 22 | `build-experience` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | experience installs |
| 23 | `sim-27` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing WavefrontWeaverSceneTests WavefrontWeaverExperienceTests --result-name r03g1804-sim-27` | SC-005, 006 |
| 24 | `sim-26` | as `sim-27` with `sim-26.5`, `r03g1804-sim-26` | SC-005, 006 |
| 25 | `stills-27` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing WavefrontWeaverExperienceTests/WavefrontWeaverStillTests --result-name r03g1804-stills-27` (with `TEST_RUNNER_VC_WRITE_STILLS` exported in the shell as the absolute path of `docs/apps/wavefront-weaver/stills/ios27`, never in the argv) | PNGs |
| 26 | `stills-26` | as `stills-27` with `sim-26.5`, `r03g1804-stills-26` and the exported folder `docs/apps/wavefront-weaver/stills/ios26` | PNGs |
| 27 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/WavefrontWeaver --baseline .build/r03g1804-ww-api.txt --update` | 292 declarations (Scene 59, Experience 11), 0 undocumented |
| 28 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow literal |
| 29 | `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverSceneTests.probeCompileTimeOfTheLargestLevel` | SC-008 (printed) |
| 30 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | VisualCore change |
| 31 | `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | VisualCore change |
| 32 | `docs` | `python3 scripts/validate_docs.py` | documents |
| 33 | `script-tests-a` | `--timeout 900`; `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (run alone) | tools |
| 34 | `script-tests-b` | `--timeout 900`; `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (run alone) | tools |
| 35 | `script-tests-c` | `--timeout 900`; `python3 scripts/test_scripts.py -k 'tool_tests_*'` (run alone) | tools |
| 36 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | CI state |
| 37 | `type-check-scan-po` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --target PhotonOrchardScene --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | the forwarding builds alone |
| 38 | `ww-core-unchanged` | `git diff --exit-code --stat 4af6bec4e -- Packages/ExperiencesRound03/WavefrontWeaver/Core Packages/ExperiencesRound03/WavefrontWeaver/CoreTests` | the rule kernel is untouched (at the start; the planned rerun `ww-core-unchanged-r2`, same argv, just before the seal) |
| 39 | `ww-in-group-c` | `git grep --no-index -n -E -e "filter: 'PhasePrism.*WavefrontWeaver" -- .github/workflows/ci.yml` | Wavefront Weaver still in group c (Q15; exits 0 at `561d3e0fe`, :316); other gates may edit `ci.yml`, so no diff against the base; if rows 42 … 44 ran it is not run and the tick names the reviewed `ci.yml` diff |
| 40 | `manifest-none` | `git grep --no-index -L -F -e PhotonOrchard -e VisualCoreScenes -e WavefrontWeaver -- docs/apps/bessel-fountain/package-manifest.json` | (one of nine; see below) |
| 41 | `catalog` | `python3 scripts/build_catalog.py --check` (last, after any `planning_index.py build`) | catalog |
| 42 | `ci-mirror-d` (fallback only) | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter '<group d filter of ci.yml at that commit>\|WavefrontWeaver'` written out at the move | the moved game fits group d (≤ 432 s); not run when group d's latest recorded mirror over its current filter is already above 432 s (442.8 s at `R03-G16-05.ci-mirror-d`): a game only adds suites, so the move goes to group e by arithmetic and the tick names the record |
| 43 | `ci-mirror-e` (fallback only) | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'WavefrontWeaver'` | new group e ≤ 432 s (`ci-mirror-f` and group f if another gate opened group e first) |
| 44 | `ci-mirror-c-r2` (fallback only) | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|PendulumTimeglass\|TimeLockLabyrinth\|PhaseGarden\|MoireObservatory'` | group c ≤ 432 s after the move |
| 45 | `manifest-<slug>` (conditional) | `python3 scripts/check_package_manifest.py --experience <id>` with the id written out; not expected (no manifest names a path of this gate, checked at plan) | a packaged file changed after all |

Row 40 stands for nine checks in tasks (`manifest-none-<slug>`, one per manifest under `docs/apps/`: bessel-fountain,
color-alchemy-spires, gradient-locksmith, harmonic-archipelago, harmonic-helix, phase-prism, polar-waveglass,
prism-symphony, ripple-clockwork), each `git grep --no-index -L` on that one file; tasks may fold them into a single
reviewed `git grep -l` listing if the analyze step prefers fewer records (then row 40 is one check). The counts above
treat row 40 as one.

The pipe characters inside the filters are regular-expression alternation inside one quoted argument (the table
escapes them); they are not shell pipes. `documented-decls*` write only the git-ignored `.build/` files. The
`no-layout-copy-*` checks use `git grep --no-index -L`, which lists a file that matches none of the patterns and exits
0 only then (checked at `561d3e0fe`: on `PhotonOrchardSceneCompiler.swift` it exits 1 today, :149, :150, :417 and :418
match; on the scratch copy with the forwarding it exits 0); one check per file, because with several files it exits 0
when any one file is listed. Neither compiler may hold those three strings or `Mesh.flatPrism` (Wavefront Weaver) for
any other purpose. After any edit to `WavefrontWeaver/SceneTests` once the pins are written, the next free
`host-scene-rN` and `pin-set-rN` run before the seal.

The argvs the spec's §Exit gates table does not list (it names the core checks, spec amendment A3):
`documented-decls-before`, `g1704-recorded`, `po-pins`, `no-layout-copy-po`, `no-layout-copy-ww`, `build-scene`,
`build-experience`, `ci-read`, `type-check-scan-po`, `ww-core-unchanged`, `ww-in-group-c`, `manifest-none` (12) and
the rows 42 … 45 (R03-G17-04's tasks added their counterparts); `script-tests-a/b/c` add `--timeout 900`.

API baseline counts (D0): `docs/api/visualcore-public-api.txt` has 6,517 lines at `561d3e0fe`, a one-line `#` header
plus 6,516 declaration lines (`check_public_api.py` prints "public declarations: 6516; undocumented: 0" and PASS). The
lift adds exactly three declaration lines, `VisualCoreScenes | enum | public enum LatticeLayout`, `VisualCoreScenes |
func | public static func bed(size: GridPoint, margin: Double, thickness: Double) throws(MeshError) -> Mesh` and
`VisualCoreScenes | func | public static func cellCentre(_ cell: GridPoint, size: GridPoint, lift: Double) -> Vec3`:
6,519 declarations in a file of 6,520 lines (measured on the scratch copy: "3 added, 0 removed"). "+3" always means
those three added and none removed; another gate's lift (R03-G24-02, R03-G25-02) may change the totals first, so the
numbers are re-read at the install and the reviewed diff must still be +3 / −0 for this gate.

## Order of work

1. `baseline`, `documented-decls-before`, `ww-core-unchanged`. The install window opens only when `pgrep -fl
   'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing and no other gate's chain or script-test run is
   in progress; it is checked again before each install. The Photon Orchard forwarding is installed only after
   R03-G17-04 is recorded (`g1704-recorded` exits 0 only then), so no two gates edit `PhotonOrchard/` at once.
   Mirror isolation (analyze): from the lift's install until its commit no other gate's run of `Packages/VisualCore`
   or `Packages/ExperiencesRound03` starts; from the forwarding's install until its commit no other gate's group-a
   mirror runs (R03-G24-02's and R03-G25-02's name `PhotonOrchard`); from the probe's install (step 3) until
   `ci-mirror-c` on the scene commit, and from the experience's install until its commit, no other gate's group-c
   mirror runs (R03-G23-02's names `WavefrontWeaver`), since each would compile or run this gate's uncommitted files.
2. The lift (agent A drafts; the lead installs): `host-shared`, `documented-api`, `type-check-scan-vc`; the
   forwarding: `po-unchanged`, `po-pins`, `no-layout-copy-po`, `documented-decls-po`, `type-check-scan-po`; the
   baseline lines: `check_public_api.py --update` reviewed to +3 declaration lines (6,516 → 6,519 declarations,
   6,517 → 6,520 file lines), `api`; `host-visualcore-scenes`. The lift commit holds `LatticeLayout`, its tests, the
   baseline lines and the `Packages/VisualCore/README.md` sentence, and is pushed with them (API baseline with the
   source); it is made first and does not wait for R03-G17-04 or the scene (the lift has no Photon Orchard
   dependency). The forwarding is its own later commit once `g1704-recorded` exits 0; only if it already exits 0 at
   the lift's install does the forwarding join the lift commit (amended at analyze to the order tasks.md runs).
3. `Package.swift`: `WavefrontWeaverSceneTests` with the probe only; `probe` (phase 1: pieces and the rules bound equal
   the model's table before the compiler exists). No commit of its own: the probe and its ticks join the scene commit
   of step 4, as in R03-G17-04 (`c1b2ce99d`).
4. Agents B, C and D draft against the contract and the frozen name list at the same time as agent A (disjoint
   files). The lead installs the scene sources and targets (`build-scene`), runs `host-scene` and `host-scene-a2`
   (then `-a3`, `-a4` … if a RECORD run fails or the digests disagree), pins the five digests only when two exit-0
   runs on the same tree print equal values, runs `host-scene-r2`, `pin-set`, `probe-r2` (phase 2) and
   `no-layout-copy-ww`, then makes the scene commit: the sources, tests, pins and probe. Before that commit is pushed:
   `ci-mirror-c` alone on the committed tree, exit 0 within 540 s (above 432 s a recorded warning, above 459 s the
   fallback of research D9); the commit is pushed only after it passes.
5. Drawing and stills: `build-experience`, `sim-27`, `sim-26` (digests equal to the host), `stills-27`, `stills-26`;
   commit the 10 PNGs with the experience targets.
6. `documented-decls` (292), `type-check-scan`, `compile-time`, `reference-1`, `reference-2`, `ww-in-group-c`,
   `manifest-none`.
7. README (R03-G18 row, package row, date), `docs/automatedtesting.md` (the scene suites in group c, the lift);
   `docs`; `script-tests-a/b/c` alone (no run-check or tick meanwhile); `ci-read` after the pushes, recorded in
   research §CI state at implement.
8. `/speckit-converge` and `/speckit-implement` until nothing is appended; after any edit to
   `WavefrontWeaver/SceneTests` once the pins are written, the next free `host-scene-rN` and `pin-set-rN` run before the
   seal; `ww-core-unchanged-r2` (row 38's argv) after the last edit; `catalog` last; seal and record.

`python3 scripts/prepush_scan.py` runs after every commit; evidence holds relative paths only.

**Commits as executed** (2026-12-26): `0bf0ef0a4` baselines (T-001); `d2ac2a4f4` the `derive.py` rerun and the briefs
(T-002); `64eb91fc1` the lift: `LatticeLayout`, its 5 tests, the API baseline +3 (6,519) and the
`Packages/VisualCore/README.md` sentence (T-003 … T-006); `8fdb4372d` the scene: `Package.swift`'s scene hunks, the two
Scene sources, the scene tests with the five pins and the probe in its phase-2 form (T-010 … T-027); `704808bfa` the
group c mirror, 374.9 s (T-028); `340d4c9bf` the experience: `Package.swift`'s experience hunks, the drawing, the
still tests, the 10 PNGs and the two `SHA256SUMS` (T-029 … T-032); `5e50d652d` polish (T-019, T-033 … T-035);
`b12c298c3` docs (T-036); `76395e8b6` the reference regression (T-037, with R03-G19-04's baselines); `f8fd56483` the
device record read (T-040); `c2a675fc2` the forwarding, after `g1704-recorded` exited 0: Photon Orchard's
`cellCentre` and `groundMesh` and the README clause (T-007 … T-009), the last of the gate's code commits. One foreign
commit touched the gate's paths: `4b62b10b8` (R03-G21-03's `IndexPermutations` lift) changed
`WavefrontWeaver/CoreTests/WavefrontWeaverCompilerTests.swift` (2 insertions, 14 deletions), so `git diff --stat
4af6bec4e` over `Core` and `CoreTests` (row 38's argv) is no longer empty.

## Parallel work and ownership

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, Photon Orchard forwarding (installed), probe (phase 2 drafted by an agent), API baseline, READMEs, testing doc, stills, pins, ledger | installs, runs, ticks, commits |
| Agent A | `LatticeLayout.swift`, `LatticeLayoutTests.swift`, the Photon Orchard forwarding draft | the shared layout, its tests and the forwarding |
| Agent B | `WavefrontWeaver/Scene/*.swift` | compiler, snapshot, records, crest shells, cache |
| Agent C | `WavefrontWeaver/SceneTests/WavefrontWeaverSceneTests.swift` (incl. `WavefrontWeaverPinSetTests`) | host tests over the curriculum |
| Agent D | `WavefrontWeaver/Experience/WavefrontWeaverGeometryDrawing.swift`, `WavefrontWeaver/ExperienceTests/WavefrontWeaverStillTests.swift` | GL drawing and stills |
| Agent E1 | `WavefrontWeaver/SceneTests/WavefrontWeaverSceneProbeTests.swift` (phase 1) | pieces and rules bound before the compiler |
| Agent E | the same file (phase 2, after E1's file is installed) | promised probe lines through the compiler |
| Agent F | none (read only) | reconciles the frozen name list and contract against B, C, D drafts before install |

At most six agents at once (A, B, C, D, E1, F); E follows E1. Agents draft in isolated copies against the contract;
they do not commit, push or run heavy builds. The lead installs, builds, retests every agent result (an agent's report
is not evidence), ticks and commits with explicit paths (never `git commit -a`). Agents B and C may start from the
scratch draft of the plan step (contract §3, research D4), which compiled and matched the model, but the installed
files are theirs and are retested. Agent F's comparisons end at the experience install; the end-of-gate reconcile
(contract, data model, plan, research, quickstart against the installed code) is the lead's, and a read-only agent
may only report mismatches (analyze; R03-G17-04's agent F drafted it).

Scene tests (agent C), in `@Suite("WavefrontWeaverScene") struct WavefrontWeaverSceneTests` with the 800-scene sweep in
one `static let sweep`: `everyCurriculumLevelCompiles`, `layoutIsTheSharedLattice`, `latticeLayoutBed`,
`groundRocksAndMarksFollowTheLevel`, `marksFollowTheReadout`, `sourcesShowTheirDials`, `shellsFollowTheCrests`,
`crestCellsLieOnFacets`, `nodesFollowTheField`, `recordsEqualTheField`, `oneStepChangesOneSourceKey`,
`everySceneFitsItsTier`, `overBudgetStepsDown`, `tooSmallBudgetIsRefused`, `rulesBoundFitsEveryTier`,
`budgetsExistForEveryTier`, `everyPartIsClosed`, `edgeLevelsAreClosed`, `fixturesAreR03G1801s`, `digestsArePinned`,
`replayGivesOneDigestPerState`, `cacheEqualsCompileAndCountsPartBuilds`, `sceneCacheEvictsOldestPastItsCap`,
`compilingLeavesThePlayStateUnchanged`, `counterexamplesAreCaught`, `impossibleLevelDigestsApart`, `refusals`,
`probeListsEveryPromisedField`, `probeCompileTimeOfTheLargestLevel` (29), plus
`WavefrontWeaverPinSetTests.noDigestIsRecord` (a second suite in the same file reading
`WavefrontWeaverSceneTests.pinnedDigests`); the probe file holds `WavefrontWeaverSceneProbeTests` (`.serialized`,
non-failing) with `piecesAndRulesBound` (8 lines in phase 1, the 340 promised lines in phase 2; a second test
`probeReplayAllCost` by the 30 s rule, split at implement because the joined test took 48.4 s); the reasons that
cannot fire are mapped to them in research D13.

Lessons applied (R03-G17-04 as executed): the contract compiled at plan, not at implement; predicted counts from the
committed builders; one sweep per process; no two shapes of one part share a position; no wall-clock assertion;
typed-throws calls caught with a plain `catch`; loops instead of nested closure literals; seams internal, no test kit
in a library target; experience tests in their own process and the still tests only on `sim-27.2` and `sim-26.5`; the
API baseline with the source push; stills only through an exported environment variable; no e-mail- or UUID-shaped
literal in a fixture; script tests alone with `--timeout 900`; elapsed times read from the run-check records; the
RECORD pin rule (two agreeing exit-0 host runs on one tree, then `pin-set`); probe lines owned by one suite each (the
scene suite prints only `PROBE scene-digest` and `PROBE scene-compile-ms`, the still tests only `PROBE still` and
`PROBE still-coverage`, the probe every promised line; contract §5); every reason that cannot fire
mapped to a named test before install; the frozen name list compared at each install; one `no-layout-copy` check per
file; mirrors before the push of the scene commit (R03-G17-04 pushed first, an ordering slip); README facts named as
the code names them (`LatticeLayout.cellCentre(_:size:lift:)`, not "the cell helper").

## Complexity Tracking

None.
