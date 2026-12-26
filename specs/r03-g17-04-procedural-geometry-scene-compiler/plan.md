# Implementation Plan: R03-G17-04 — Photon Orchard: procedural geometry scene compiler

**Branch**: `r03-g17-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`) | **Date**: 2026-12-26
| **Spec**: [spec.md](spec.md)

**Input**: the clarified spec (sessions of 2026-12-25 and 2026-12-26, binding), the independent model
`.autonomy/private/lead-scripts/g1704` (prediction digest
`12c1f2ac672fff965e81204c58221c3c05780e7e8166aca3a33a844077fb542e` of `run_all.py`, unchanged at this step; the plan's
derived constants come from the new `derive.py`, which imports the model unchanged and prints its own digest
`cd94b3f381699c5cae04764001b8db5e051bb6dd4a414d2279633fbad55ae0a2`) and the executed and converged plan of R03-G16-04
(Color Vaults, the latest scene compiler) as the pattern. Facts were read at HEAD `a3b068ee9` (the clarify commit).

## Summary

The feature adds two targets to `Packages/ExperiencesRound03` in the shape Color Vaults (R03-G16-04) settled on and
lifts one helper into VisualCore (research D0).

- **`MeshOutline.hueGlyph(_:circumradius:)`** (VisualCoreScenes, new file `MeshOutline+HueGlyph.swift`): the outline
  of a `HueGlyph` (circle 12-gon from π/2, triangle from π/2, square from π/4, diamond from π/2). Color Vaults'
  `beaconOutline` (ColorVaultsSceneCompiler.swift:329) adopts it bit for bit (its five pinned scene digests unchanged,
  `cv-unchanged`, `cv-pins`).
- **`PhotonOrchardScene`** (pure, host-testable). `PhotonOrchardSceneCompiler.compile(level, setting:, tier:)`
  returns a `PhotonSceneSnapshot`: the ground, the foliage (when the level has leaves), the emitters (lanterns and hue
  badges), one part per prism (glass body and pointer), the fruits (crystals and target badges), one beam per emitter
  (a capped spline tube along the drawn chain) and the flares (one crown per reached fruit). Its beam, prism and fruit
  records and its judgement are read from `PhotonOrchardField`. `PhotonSceneCache` builds the four level-only parts
  once per detail row and each prism part once per (row, prism, direction) through the shared `MeshCache`.
- **`PhotonOrchardExperience`** (iOS only). `PhotonOrchardGeometryDrawing` is a `RenderScene` over the shared
  `PartMeshDrawing`, framed with `SphereFraming`.

Every other mesh primitive, the merge, validation, digest, row fallback, batch planner, cache, renderer, still encoder
and coverage mask are the shared ones. Photon Orchard's test filter moves from CI group c to group a (clarify Q1).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency, typed throws); no GLSL in this feature (the shared mesh program).
- **Primary Dependencies:**
  - `PhotonOrchardScene` uses PhotonOrchardCore (`PhotonOrchardLevel`, `PhotonSetting`, `PhotonOrchardField.trace`/
    `readout`/`judge`/`physicalJudge`, `PhotonOrchardPuzzle.isBoard`, `PhotonOrchardCurriculum` in tests),
    VisualCoreScenes (`Mesh` and its shapes, the new `MeshOutline.hueGlyph`, `MeshOutline.polar`, `Mesh.flatPrism`,
    `Mesh.sphere`, `Mesh.bevelledBox`, `Mesh.dialMark`, `Mesh.sectorRing`, `CubicBezierChain`, `Mesh.tube`,
    `Mesh.merged`, `MeshCache`, `SceneMeshBuild`, `SceneRowPlan`, `FamilyBudget`, `SphereFraming`, `MeshBounds`) and
    VisualCoreMath (`Vec3`, `GridPoint`, `LatticeAxis`, `HueStep`, `HueGlyph`, `OrbitCamera`, `StableHash`).
  - `PhotonOrchardExperience` uses the scene target plus, on iOS only, VisualCoreRendering (`RenderScene`,
    `PartMeshDrawing`, `RenderHost`, `StillImage`, `StillImageEncoder`, `MemoryWarningObserver`).
- **Storage:** none. Snapshots are not persisted; stills are written only into the folder named by an exported
  `TEST_RUNNER_VC_WRITE_STILLS` (an absolute folder path, one per runtime).
- **Testing:** Swift Testing; host `swift test`; simulators through `scripts/xcodebuild_package.py`; every run through
  `migration_ledger.py run-check` with an exact argument list (§Run-checks).
- **Target Platform:** iOS 26+ and a macOS 15 host; the experience target compiles to an empty module on macOS.
- **Project Type:** SwiftPM library targets inside the experience package of the one app (ADR-0009).
- **Performance Goals:** one tier-0 compile of po-092's target (the largest curriculum scene, 7,486 vertices) under
  50 ms on the host in release (printed, not asserted; Color Vaults' 15,721-vertex cv-096 took 18.9 ms,
  `R03-G16-04.compile-time`). **Measured:** `PROBE scene-compile-ms po-092 11.546` (`compile-time`, release; the
  debug host runs printed 294 … 359 ms, 1,426 ms in the overloaded `ci-mirror-a`, the simulators 435.5 and
  477.1 ms). The 800-scene sweep is computed once per
  test process, in parallel, and shared by the scene suite and, from phase 2, the probe; it reads the scene digest at
  tier 3 only. Estimated 12 … 30 s (Color Vaults' sweep took 24.5 s over 1,276,758 row-0 vertices; this curriculum
  has 656,410), bounded by the 540 s run limit. **Measured:** the sweep is not timed alone; in `probe-r2`, a process
  of its own, `piecesAndRulesBound` (the sweep plus the promised lines and their cache run) passed after 16.3 s, and
  in the five `host-scene*` runs the first sweep reader `everyCurriculumLevelCompiles` passed after 25.1 … 26.7 s
  beside the suite's other tests.
- **Constraints:** the "Chromatic logic" budgets of tiers 0 … 3 (BatchPlanner.swift:114–117); no GPU, time or
  randomness in the compiler; one writer per file; lines ≤ 120; LF.
- **Scale/Scope:** at most 17 parts and draw calls and 16,052 vertices per scene at row 0 (rules bound, model);
  5 … 16 parts over the curriculum.
- **Memory budget:** research D12: a snapshot ≤ 1.31 MB of CPU vertex and index data (rules bound, row 0); the cache
  ≤ 2.2 MB at row 0 (48 prism parts ≤ 1.57 MB plus the four level-only parts ≤ 0.64 MB) and ≤ 5.5 MB over four rows.
- **XcodeGen:** no app target links Photon Orchard or Color Vaults before their X gates (`project.yml` names neither),
  so `project.yml` is unchanged and no `xcodegen generate` runs. Color Vaults' adoption is bit-identical and adds no
  product.
- **Device automation:** prepared but disabled: no device task in this gate (§Host SwiftPM commands, last bullet).

## Constitution Check

| Principle | Result |
|---|---|
| I Proven renderer only | pass: the shared `MeshRenderer` through `PartMeshDrawing` on the GL ES → ANGLE → Metal path |
| II App-neutral public API | pass: `MeshOutline.hueGlyph` is game-neutral (it takes the shared `HueGlyph`); game types stay in `ExperiencesRound03` |
| II-a Preserve the reference | pass: `reference-1`, `reference-2` (VisualCoreScenes changes) |
| III GPU lifecycle and thread ownership | pass: GPU copies owned by the drawing's context and made, drawn and released only on the render host's main thread with that context current (`RenderScene` is `@MainActor`); released on warning, teardown, loss |
| IV Host-testable, test-first | pass: the compiler is pure; tests drafted before the code they prove |
| V Implementation before devices | pass: no device work and no device task; frame time and memory wait for ImplementationLock-100 |
| VI Evidence over assertion | pass: every count from the model, re-measured by the probe and asserted by tests |
| VII Accessible UI | pass: shape, count and place tell states apart (pointer sphere or cube, full, broken or no crown, glyph shape and marks), never colour alone; no controls here |
| VIII Public Apple APIs, privacy | pass: no network, tracking or purchase code |
| IX Bounded untrusted input | pass: tier and setting validated first (FR-012); bounded parts, vertices, bends and cache |
| X Licensing and provenance | pass: every mesh from the level's numbers and the repository's code |
| XI One app | pass: targets inside the experience package; no app target, bundle id or scheme |
| XII One purchase, no ads | pass: entitlement untouched; no ad or tracking code |
| XIII Code-driven visuals and reuse | pass: the glyph outline lifted and adopted bit for bit (D0); no asset; identity kept (§Game identity) |

Re-check after design: unchanged (pass).

## Project Structure

### Documentation (this feature)

```text
specs/r03-g17-04-procedural-geometry-scene-compiler/
  spec.md  plan.md  research.md  data-model.md  quickstart.md  contracts/scene.md  checklists/  tasks.md
```

### Source Code (repository root)

```text
Packages/VisualCore/
  Sources/VisualCoreScenes/MeshOutline+HueGlyph.swift                  (agent A) MeshOutline.hueGlyph
  Tests/VisualCoreScenesTests/MeshOutlineHueGlyphTests.swift           (agent A) host tests
  README.md                                                            (lead) hueGlyph paragraph (:831)
Packages/ExperiencesRound03/
  Package.swift                                                        (lead) 2 products, 2 targets, 2 test targets
  ColorVaults/Scene/ColorVaultsSceneCompiler.swift                     (agent A drafts, lead installs) adopts it
  PhotonOrchard/Scene/PhotonOrchardScene.swift                         (agent B) kinds, roles, records, snapshot
  PhotonOrchard/Scene/PhotonOrchardSceneCompiler.swift                 (agent B) layout, chain, compile, cache
  PhotonOrchard/SceneTests/PhotonOrchardSceneTests.swift               (agent C) host and simulator tests
  PhotonOrchard/SceneTests/PhotonOrchardSceneProbeTests.swift          (agents E1, E; lead) the probe
  PhotonOrchard/Experience/PhotonOrchardGeometryDrawing.swift          (agent D) iOS RenderScene
  PhotonOrchard/ExperienceTests/PhotonOrchardStillTests.swift          (agent D) stills, release and rebuild
.github/workflows/ci.yml                                               (lead) PhotonOrchard from group c to group a
docs/api/visualcore-public-api.txt                                     (lead) +1 declaration line (D0)
docs/apps/photon-orchard/stills/{ios27,ios26}/po-0X1.png               (lead) 10 PNGs under VC_WRITE_STILLS
README.md, docs/automatedtesting.md                                    (lead)
```

As installed (2026-12-26): the eight new source and test files above (`PhotonOrchardScene.swift` 369 lines,
`PhotonOrchardSceneCompiler.swift` 1,223, `PhotonOrchardSceneTests.swift` 2,795 with `PhotonOrchardPinSetTests`,
`PhotonOrchardSceneProbeTests.swift` 142, `PhotonOrchardGeometryDrawing.swift` 196, `PhotonOrchardStillTests.swift`
197, plus the lift's two files); commits `c5bd6e3c7` (lift and adoption), `c1b2ce99d` (scene, tests, pins, phase-1
probe), `52ee78dae` (phase-2 probe and the `ci.yml` move), `ee1dc5bf8` (mirrors), `53453a4c5` (experience and the 10
PNGs), `105dec3b2` (polish and docs).

**Structure Decision**: the per-game `Scene` / `Experience` target pair of every round-three scene gate; the shared
glyph outline in VisualCoreScenes. Photon Orchard has no package manifest yet (it is packaged at its X gate; there is
no `docs/apps/photon-orchard/` today) and is not a registered candidate before R03-G17-10, so no presenter, no
`Catalog/registrations.json` entry, no `RealCatalogTests` registrations line, no `test_scripts.py` linked product, no
`project.yml` link and no `xcodegen generate` belong to this gate. Color Vaults has no package manifest either
(`docs/apps/color-vaults/` holds `stills/` only), so its adoption refreshes none.

## Architecture and data flow

```text
PhotonOrchardLevel + PhotonSetting + tier
      │  (read only; tier, then the setting checks of isBoard split by reason, research D5)
      ▼
PhotonOrchardSceneCompiler ── cellCentre / axisVector ──▶ world positions (pitch 1, lift 0.70, lattice z up; D1)
      │── trace / readout / judge ──▶ beam, prism, fruit records, judgement ──────────────────────────────▶ records
      │── per beam: drawnChain(trace path, setting) ──▶ bends + end ──▶ tube points (CubicBezierChain elbows; D4)
      │── ground: flatPrism(rectangle) ───────────────────────────────────────────────────────────────────▶ ground 0
      │── foliage: per leaf flatPrism(polar 10-point tuft) ──▶ merged ───────────────────────────────────▶ foliage 0
      │── emitters: per emitter bevelledBox lantern + flatPrism(hueGlyph) + mark spheres ──▶ merged ────▶ emitters 0
      │── prism k: flatPrism(polar triangle) + Mesh.dialMark at centre + 0.40 axis ──▶ merged ──────────▶ prism k
      │── fruits: per fruit sphere crystal + flatPrism(hueGlyph) + mark spheres ──▶ merged ─────────────▶ fruits 0
      │── beam e: Mesh.tube(drawn-chain points, radius 0.05, caps) ──────────────────────────────────────▶ beam e
      │── flares: per reached fruit Mesh.sectorRing(6 sectors, full or broken) ──▶ merged ──────────────▶ flares 0
      │── SceneMeshBuild.closed per part ──▶ SceneRowPlan.firstFitting(budget of tier k) ──▶ step down or refuse
      ▼
PhotonSceneSnapshot (parts, records, detailTier, counts, bounds, recordsDigest, digest) ◀── PhotonSceneCache
      │                                                                     (level parts per row; MeshCache of prisms)
      ▼
PhotonOrchardGeometryDrawing (iOS RenderScene) ── PartMeshDrawing<PhotonPartKey> ── one Lambert MeshRenderer per part
Stills test ── RenderHost.renderOffscreen ── ProjectedCoverage (VisualCoreScenes) ── StillImageEncoder (PNG)
```

Call flow of a turn (R03-G17-06 will drive it): play applies a `DialTurn` → new `PhotonSetting`
(`PhotonOrchardField.turned`, PhotonOrchardField.swift:335) → `cache.snapshot(setting:tier:)` builds the turned prism's
part for its new (row, prism, direction) key only (the other keys hit `MeshCache`), the beam and flares parts and
every record → `drawing.update(snapshot)` rebuilds only renderers whose mesh changed (one prism key per turn on all
418 witness turns; 421 beam parts change over them, model).

## Package dependency graph

```text
VisualCoreMath ◀── VisualCoreScenes (MeshOutline.hueGlyph, MeshCache, SceneRowPlan, ProjectedCoverage)
VisualCoreMath, VisualCoreSimulation ◀── PhotonOrchardCore (R03-G17-01 … 03, unchanged)
PhotonOrchardCore, VisualCoreScenes, VisualCoreMath ◀── PhotonOrchardScene
PhotonOrchardScene, VisualCoreRendering (iOS) ◀── PhotonOrchardExperience
VisualCoreScenes ◀── ColorVaultsScene (adopts MeshOutline.hueGlyph)
VisualCoreScenes ◀── VisualCoreRendering (PartMeshDrawing) ◀── PhotonOrchardExperience
```

`Package.swift` entries (lead), next to `PhotonOrchardCore` (products after line 81, targets after line 198 at
`a3b068ee9`; re-read at install, the file is shared with other gates):

- products `.library(name: "PhotonOrchardScene", …)`, `.library(name: "PhotonOrchardExperience", …)` under the comment
  "R03-G17-04: Photon Orchard's scene compiler and its GL drawing.";
- `.target(name: "PhotonOrchardScene", dependencies: ["PhotonOrchardCore", VisualCoreScenes, VisualCoreMath], path:
  "PhotonOrchard/Scene")`;
- `.testTarget(name: "PhotonOrchardSceneTests", dependencies: ["PhotonOrchardScene", "PhotonOrchardCore",
  VisualCoreScenes, VisualCoreMath, VisualCoreSimulation], path: "PhotonOrchard/SceneTests")`, first without
  `PhotonOrchardScene` for the phase-1 probe (SwiftPM refuses a target without sources; R03-G10-04 U1);
- `.target(name: "PhotonOrchardExperience", dependencies: ["PhotonOrchardScene", "PhotonOrchardCore",
  VisualCoreRendering (iOS only), VisualCoreScenes, VisualCoreMath], path: "PhotonOrchard/Experience")`, added with
  its first real sources;
- `.testTarget(name: "PhotonOrchardExperienceTests", dependencies: ["PhotonOrchardExperience", "PhotonOrchardScene",
  "PhotonOrchardCore", VisualCoreRendering (iOS only), VisualCoreScenes, VisualCoreMath], path:
  "PhotonOrchard/ExperienceTests")`, added with the still tests: the list of `ColorVaultsExperienceTests`
  (Package.swift:230–236).
- As installed: the products at Package.swift:82–84 (the comment, `PhotonOrchardScene`, `PhotonOrchardExperience`)
  and the four targets at :202–229, each under its own `R03-G17-04` comment, with exactly the dependencies above.
- Above, `VisualCoreScenes`, `VisualCoreMath` and `VisualCoreSimulation` stand for `.product(name: …, package:
  visualCore)`, and `VisualCoreRendering (iOS only)` for `.product(name: "VisualCoreRendering", package:
  "VisualCoreRendering", condition: .when(platforms: [.iOS]))`, exactly as in the Color Vaults entries
  (Package.swift:210–236).

## Decisions (ADR summary)

No repository ADR is added: the packaging is ADR-0009's, and the lift follows the reuse ruling of 2026-12-03.

| Decision | Choice | Record |
|---|---|---|
| Glyph outline | lifted as `MeshOutline.hueGlyph`; Color Vaults adopts it bit for bit; the mark row stays per game | research D0, clarify Q2 |
| Layout | fixed lattice, pitch 1, layer lift 0.70, lattice y → world −z, lattice z up | D1, clarification 1 |
| Parts and shapes | seven kinds; shape codes the state, not colour | D2, clarification 2 |
| Records and digest | integer records; float mesh digests pinned bit for bit | D3, D11, clarification 5 |
| Drawn chain | cut from the field's `trace` path at objects; stops before the first undirected repeat | D4, clarification 4 |
| Detail rows | four rows; no curriculum or legal scene steps down | D6, clarification 3 |
| Cache | level parts per row; prism parts in one `MeshCache` of 192 entries keyed row · 48 + k · 6 + d | D7 |
| CI | Photon Orchard to group a (fallback stated in D9) | D9, clarify Q1 |
| Stills | five band leaders, 256 × 256, tier 0 | D8, spec §GL-still acceptance |

## Swift boundary and fail-closed paths

The precise public API is in [contracts/scene.md](contracts/scene.md). Fail-closed paths:

- `MeshOutline.hueGlyph` throws `polar`'s `.invalidInput` for a circumradius that is not finite and positive
  (MeshOutline+Polar.swift:32–37), before any point is made; a `HueGlyph` outside shape 0 … 3 cannot be made outside
  VisualCoreMath (its init is internal, HueRing.swift:24; decoding refuses it, :41–54), and shape 3 is the `default`
  branch as in Color Vaults (ColorVaultsSceneCompiler.swift:352).
- `compile` validates the tier, then the setting (research D5), and throws `.tier` or `.setting(reason:)` on the first
  bad value, before reading the field or building any mesh; `FamilyBudget.round3`'s error maps to `.tier`. As
  installed the order after the checks is the budget lookup, the records and drawn chains (one readout), then per
  detail row the parts and the batch plan (`SceneRowPlan.firstFitting`); a prism build caught from `MeshCache` becomes
  `.mesh(part: "prism <k>", …)` through `prismFailure` (contract §3).
- A shared shape error or a failed closure check throws `.mesh(part: "<kind> <index>", reason:)` through
  `SceneMeshBuild.closed`; no partial snapshot is returned.
- A plan above the tier budget steps down one row at a time; past row 3 it throws `.budget(tier:vertices:)`; another
  plan error throws `.mesh(part: "scene", …)`.
- The drawn chain is cut from `trace`'s path; a path that disagrees with the level (a cell outside the lattice or a
  repeated leg the chain did not stop at) throws `.mesh(part: "beam <e>", reason:)` (cannot fire: the path is the
  field's own walk; asserted by `beamsFollowTheField`).
- The drawing records `failureReason` on a thrown setup, build or draw, releases every GPU copy and draws only the
  clear colour until the next `setup`; the snapshot and the play state are untouched.

There is no GLSL boundary in this feature: the shared mesh program draws the parts (hue shading is R03-G17-05).

## Context lifecycle and CPU / renderer isolation

`PartMeshDrawing` (PartMeshDrawing.swift:44) holds one renderer per part key, built in the context that is current
when it draws. As installed, `setup` clears an earlier failure and starts observing memory warnings (no other setup
work); `render` resets the GL state and draws the parts through `PartMeshDrawing.draw` with the `SphereFraming` camera
of the snapshot's bounds, building changed parts lazily; it releases everything on `teardown`, on a
memory warning and on context loss, and rebuilds from the CPU snapshot on the next `render`. The CPU snapshot never
depends on the GPU: the compiler runs without a context on the host, and the drawing only reads snapshots
(`compilingLeavesThePlayStateUnchanged` and the still tests' release and rebuild prove both sides). Thread affinity:
`PhotonOrchardGeometryDrawing` is `@MainActor` like `RenderScene`, and every GL call (`sync`, draw, release) runs on the
render host's main thread with the drawing's context current; a Swift actor alone is not taken as the EGL-thread
guarantee (constitution III), the render host's ownership is. The compiler and the snapshot are `Sendable` values with
no GL and no thread affinity. `PhotonSceneCache` is a non-`Sendable` final class because the shared `MeshCache` is a
non-`Sendable` class meant for one actor (MeshCache.swift:18–21); it is owned by one actor (the presenter on the main
actor from R03-G17-06; one test at a time in the tests) and never shared.

## Numeric stability

Research D10: integer records; binary64 positions from decimal constants, the lattice coordinates and the shared
builders' libm `cos`/`sin` (polar outlines, sphere, tube frames, sector ring), equal on the host, iOS 27.2 and 26.5 in
every earlier round-three scene; Bézier elbow samples through the shared Bernstein form (CurveSplines.swift:63). Tests
compare positions within 1e-9 and the five scene digests bit for bit. The model hashes integers only and prints
lengths as micrometre integers. No float decides a path, end, hue, entry, state or verdict.

## Fixtures

- The 100 levels of the stored curriculum (`PhotonOrchardCurriculum.load()`, PhotonOrchardCurriculum.swift:661; file
  SHA-256 `219456cc…`, catalog digest `135b76fe…` pinned in R03-G17-03), at their start and target settings and along
  their witnesses (518 settings, 418 turns).
- Literal levels in the scene tests (`PhotonSceneFixtures`, not shared with `PhotonOrchardCoreTests`):
  `r03-g17-fx-small`, `r03-g17-cx-loop` and `r03-g17-cube` (certified impossible; every object maximum), each copied
  from `PhotonOrchardTestFixtures.swift` (`OrchardFixtures`, :64, :100, :161) with its fingerprint pinned to
  R03-G17-01's (PhotonOrchardLevelTests.swift:34, :37, :42); `cubeTwin()` is the cube with `certifiedImpossible: false`;
  fx-small's solution `[1, 2, 5, 3]` and 5-turn witness (PhotonOrchardTestFixtures.swift:73, :76) as literals. Model
  counts at row 0: fx-small start 3,928 / 5,936, solution 4,513 / 6,644; cx-loop start 2,798 / 3,996; cube start 8,662 /
  12,864 (`impossible`, physically `unripe:0,1,2,3,4,5::0,1,2,3`).
- The rules bound is not a level (a legal level has at least one turnable prism, so at most seven cube pointers, and
  four beams cannot each bend at all eight prisms): `rulesBoundFitsEveryTier` and the probe build its 17 parts from the
  compiler's internal part builders with synthetic placements (contract §3) and compare 16,052 / 11,100 / 9,092 /
  5,708 vertices.
- Pinned values: the five scene digests (RECORD rule, D11); asserted model values: row sums, extremes, the still
  records of po-001 and po-081, the curriculum records digest `487de9e7…` and counts digest `ee5a696d…` (D3), 753 prism
  builds, the counterexample counts 71 / 13 (5) / 131 (86, 45), the beam ends emitter 100, fruit 383, leaf 23, loop 45,
  out 407.

## Pre-mortem: Chromatic logic visual complexity

Six months on, an orchard reads as a crowd of grey blocks. The colour is the puzzle, yet this feature draws every
lantern, prism, crystal and tube in one Lambert colour per role; a 5 × 4 × 3 lattice stacks three layers whose objects
hide each other from the authored camera; beams of different emitters cross in empty cells; a badge mark (0.06 wide)
spans about 1.5 px in a 256-pixel still; po-092's eight prisms put eight pointers into one picture.

- **Mitigations here:** shape codes every state (sphere or cube pointer, full or broken crown or none, glyph shape plus
  one to three marks, a tube or none); every object stays inside its cell with a margin of 0.03 per side (model), and
  shapes of one object keep 0.01 apart; badges float above their object; the pointer sits 0.40 out along the prism's
  exit axis, so its place reads as the direction; the coverage test compares the GL frame with the CPU projection, so
  sub-pixel shapes count the same on both sides.
- **Mitigations deferred:** hue colours on beams, badges and crystals, glass and glow (R03-G17-05); a camera that frames
  the selected layer and touch (R03-G17-06); motion (R03-G17-07).
- **Early warning:** the po-081 still (5 × 4 × 3, three layers, two beams) is committed for review; the probe prints
  each still's part counts; if R03-G17-05 cannot separate the layers at 256 px, the layer lift or the camera is
  revisited there with new pins, never here silently.

## Game identity

- **Mechanic** (R03-G17-01, unchanged here): beams step cell by cell through a 3D lattice, prisms add their hue shift
  and send the beam along their direction, fruits ripen only when every arriving beam carries their target hue; the
  scene shows exactly that rule.
- **Geometry signature:** the shared `MeshOutline.hueGlyph` is a symbol, not identity. Color Vaults draws nested
  hexagonal pools seen from above with 12-tile gate wheels; Photon Orchard draws a 3D lattice of bevelled lanterns,
  triangular glass prisms with pointers, faceted floating crystals with crowns, dark leaf tufts and bending light
  tubes over a dark bed.
- **Shader signature:** none in this gate (no GLSL; the shared GLSL ES 3.00 mesh program draws Lambert colours per
  role). The signature (hue transforms, glass, glow) is R03-G17-05's, which must show it apart from Color Vaults' and
  the other Chromatic-logic looks.

## Host SwiftPM commands, simulator matrix and device automation

- Host: `swift test --package-path Packages/VisualCore --filter MeshOutlineHueGlyphTests`; `swift test --package-path
  Packages/ExperiencesRound03 --filter ColorVaultsSceneTests`; `--filter PhotonOrchardSceneProbeTests`; `--filter
  PhotonOrchardSceneTests` (with `--skip PhotonOrchardPinSetTests` before the pins).
- Scope of `--filter PhotonOrchardSceneTests`: the filter is a regular expression over `<target>.<suite>/<test>`, so
  it selects the whole test target `PhotonOrchardSceneTests`: the scene suite, `PhotonOrchardPinSetTests` (unless
  skipped) and the probe `PhotonOrchardSceneProbeTests`. From phase 2 the probe reads the same `static let sweep`, so
  the 800 scenes are compiled once per process. `pinnedDigests`, `pinnedIndices` and
  `probeCompileTimeOfTheLargestLevel` never read `sweep`, so `pin-set` and `compile-time` do not compute it.
- Time against the 540 s limit (`timeout 540` counts the build): R03-G16-04 measured elapsed `host-scene` 91.0 s,
  `host-scene-a2` 86.8 s, `host-scene-r2` 130.0 s, `pin-set` 50.0 s, `probe` 14.7 s, `probe-r2` 58.4 s,
  `cv-unchanged`'s filter there as `host-scene-r3` 66.7 s (ledger records `R03-G16-04.*`). Estimated here: sweep
  12 … 30 s; `host-scene*` 60 … 240 s; `probe-r2` 40 … 150 s (its own sweep plus the cache over all 518 witness
  settings at tier 3), all below the 432 s warning.
- Shared statics against the 30 s per-test rule (analyze U6; derived, re-measured at T-022 and T-023): Color Vaults'
  sweep took 24.5 s over 3,387,508 vertices summed over rows 0 … 3, about 7.2 µs per vertex; Photon Orchard's 800
  scenes sum 1,695,912, so `sweep` ≈ 12.3 s. `promisedProbeLines` adds one cache run per level over its witness at
  tier 3 (518 settings, about 579,000 vertices at row 3) ≈ 4.2 s; the probe's `PROBE replay-all-ms` compiles the 518
  settings twice at tier 3 (about 1.16 million vertices) ≈ 8.3 s. So the scene suite's first reader of `sweep` takes
  about 12 … 17 s, and the phase-2 probe test about 25 s (sweep, probe lines and replay cost in one test); at twice
  Color Vaults' cost per vertex they would take 34 s and 50 s. Swift Testing prints each test's duration, which
  includes the wait for a shared `static let`. A scene-suite test above 30 s whose time is that wait is recorded in
  research (the sweep stays shared, as R03-G16-04's 24.5 s sweep). If the probe test is above 30 s, the replay-all
  measurement moves into a second probe test, `probeReplayAllCost`, in the same non-failing suite (a split, not a
  shortening); the suite then holds 2 tests and the derived counts of tasks T-023 rise by one. No test is shortened.
  A run above 432 s is split by suite (`host-scene*` with `--skip
  'PhotonOrchardPinSetTests|PhotonOrchardSceneProbeTests'`, the probe then only as `probe-r2`), never by shortening a
  test.
- **Measured (elapsed from the run-check records, build included):** `host-scene` 38.1 s and `host-scene-a2` 36.9 s
  (29 tests in 2 suites), `host-scene-r2` 39.3 s (30 in 3), `host-scene-r3` 60.4 s (31 in 3: the scene suite 28, the
  pin set 1, the probe 2), `pin-set` 8.1 s and `pin-set-r2` 8.6 s (1 test), `probe` 16.1 s (phase 1, 1 test),
  `probe-r2` 52.9 s (2 tests), `compile-time` 70.4 s (release build), `build-scene` 8.2 s, `build-experience` 123.0
  s, `cv-unchanged` 93.8 s (28 tests in 3 suites), `host-shared` 11.6 s (5 tests), `host-visualcore-scenes` 29.8 s
  (826 tests in 81 suites), `type-check-scan` 20.5 s, `type-check-scan-vc` 10.3 s. The scene suite passed after
  28.3 … 29.9 s of test time, so no scene test passed 30 s; the phase-2 probe did (sweep, promised lines and the
  replay together), so `probeReplayAllCost` was split off (research D14). All far below 432 s.
- Simulators (by runtime, never by an identifier): `sim-27.2` and `sim-26.5` through `scripts/xcodebuild_package.py
  --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --action test --only-testing
  PhotonOrchardSceneTests PhotonOrchardExperienceTests`; the two runtimes may run in parallel (separate DerivedData per
  destination; owner ruling of 2026-11-14, CLAUDE.md rule 7); no system accessibility audit (`VC_RUN_AUDITS` unset).
  `xcodebuild_package.py` has no `--max-seconds` (xcodebuild bounds each test at 180 s), so these runs take run-check's
  `--timeout 540` (§Run-checks). R03-G16-04's `sim-27` and `sim-26` took 157.6 s and 162.7 s. **Measured:** run in
  parallel, `sim-27` took 440.6 s and `sim-26` 427.0 s elapsed (build included, under the 540 s limit; `sim-27` above
  the 432 s warning line of the host runs), each 31 tests in 3 suites of the scene target (73.4 s and 78.5 s of test
  time) plus the 3 still tests (1.2 s and 2.1 s), with the five pinned digests equal to the host; `stills-27` 13.3 s and
  `stills-26` 13.3 s (3 tests each, the 10 PNGs written).
- Device automation (prepared, disabled): no device task in this gate. The header note of tasks.md records that frame
  time and memory of po-092's target on D1 → D2 → D3 belong to the device campaign after `python3
  scripts/migration_ledger.py guard-device` passes (ImplementationLock-100); before that the guard refuses,
  `xcodebuild_package.py` refuses physical destinations, and nothing is installed on a device. The still tests are the
  automation a device run would reuse (`--only-testing PhotonOrchardExperienceTests/PhotonOrchardStillTests`), with a
  device destination only after the guard passes.

## Run-checks

Every check: `python3 scripts/migration_ledger.py run-check --gate R03-G17-04 --name <name> [--timeout 540] --
<argv>`, with exactly this argv (relative paths, no shell, no pipe, no `bash -c`, no `python3 -c`, no inline script).
A check whose argv does not start with `timeout 540` runs with run-check's `--timeout 540` (its default is 600 s).
Names: a rerun after a failure or a change takes the next free `-rN` of its stem, with two exceptions where `-r2` is a
planned run: the RECORD runs are `host-scene`, `host-scene-a2`, then `host-scene-a3`, `-a4` … for each RECORD run that
failed or whose digests disagree (`host-scene-r2` is the run with the pins; its reruns are `host-scene-r3` …), and the
phase-1 probe's reruns are `probe-a2`, `probe-a3` … (`probe-r2` is phase 2; its reruns are `probe-r3` …). `<base>` is
`a3b068ee9` (the clarify commit, HEAD at plan time; the plan commit adds spec documents only, so the code paths are
equal there). Base rule (analyze U3): just before `baseline` runs, `git log -1 --format=%h a3b068ee9..HEAD --` with
its four paths is read; if it prints a commit (for example R03-G16-04's close under `ColorVaults/`), that commit
replaces `a3b068ee9` in the argv and is named in the tick. `cv-pins`' revision is the newest commit touching
`Packages/ExperiencesRound03/ColorVaults` when the install window opens (`git log -1 --format=%h a3b068ee9..HEAD --
Packages/ExperiencesRound03/ColorVaults` at T-006; empty: `a3b068ee9`), and its pin lines (202 … 206 at `a3b068ee9`)
are re-read in that commit. 38 planned checks (rows 1 … 38), three for the CI fallback only (rows 39 … 41) and one
conditional row (42).

| # | Name | Argv | Proves |
|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat a3b068ee9 -- Packages/ExperiencesRound03/PhotonOrchard Packages/ExperiencesRound03/ColorVaults Packages/VisualCore/Sources/VisualCoreScenes Packages/VisualCore/Tests/VisualCoreScenesTests` | clean start |
| 2 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard --baseline .build/r03g1704-po-api-before.txt --update` | 225 declarations, 0 undocumented |
| 3 | `host-shared` | `timeout 540 swift test --package-path Packages/VisualCore --filter MeshOutlineHueGlyphTests` | D0 |
| 4 | `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes` | lift docs |
| 5 | `api` | `python3 scripts/check_public_api.py` | only the `hueGlyph` line added (6,513 declarations) |
| 6 | `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow literal in the lift's tests |
| 7 | `host-visualcore-scenes` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests` | shared target |
| 8 | `cv-unchanged` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsSceneTests` | adoption: Color Vaults' scene suites and five pins pass |
| 9 | `cv-pins` | `python3 scripts/compare_line_range.py a3b068ee9 Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsSceneTests.swift 202 206` | pins unedited |
| 10 | `no-glyph-copy-cv` | `git grep --no-index -L -F -e glyph.shape -e 'Double.pi / 4' -- Packages/ExperiencesRound03/ColorVaults/Scene/ColorVaultsSceneCompiler.swift` | no glyph-outline copy left |
| 11 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneProbeTests` | D6 pieces, rules bound |
| 12 | `build-scene` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | scene installs |
| 13 | `host-scene` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneTests --skip PhotonOrchardPinSetTests` | SC-001 … 005, 007 |
| 14 | `host-scene-a2` | as `host-scene` (further RECORD runs `host-scene-a3`, `-a4` …) | agreeing digests |
| 15 | `host-scene-r2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneTests` | pins hold |
| 16 | `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardPinSetTests` | no RECORD |
| 17 | `probe-r2` | as `probe` (phase 2, through the compiler) | FR-010 fields |
| 18 | `no-glyph-copy-po` | `git grep --no-index -L -F -e glyph.shape -e 'Double.pi / 4' -- Packages/ExperiencesRound03/PhotonOrchard/Scene/PhotonOrchardSceneCompiler.swift` | no private glyph outline |
| 19 | `build-experience` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | experience installs |
| 20 | `sim-27` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhotonOrchardSceneTests PhotonOrchardExperienceTests --result-name r03g1704-sim-27` | SC-005, 006 |
| 21 | `sim-26` | as `sim-27` with `sim-26.5`, `r03g1704-sim-26` | SC-005, 006 |
| 22 | `stills-27` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhotonOrchardExperienceTests/PhotonOrchardStillTests --result-name r03g1704-stills-27` (with `TEST_RUNNER_VC_WRITE_STILLS` exported in the shell as the absolute path of `docs/apps/photon-orchard/stills/ios27`, never in the argv; the tests read it as a folder, ColorVaultsStillTests.swift:95) | PNGs |
| 23 | `stills-26` | as `stills-27` with `sim-26.5`, `r03g1704-stills-26` and the exported folder `docs/apps/photon-orchard/stills/ios26` | PNGs |
| 24 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard --baseline .build/r03g1704-po-api.txt --update` | 302 declarations, 0 undocumented |
| 25 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow literal |
| 26 | `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneTests.probeCompileTimeOfTheLargestLevel` | SC-008 (printed) |
| 27 | `ci-mirror-a` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'BesselFountain\|GradientLocksmith\|ColorAlchemySpires\|HarmonicArchipelago\|PhotonOrchard'` (group a's filter after the move; valid only from the scene commit on) | ≤ 432 s |
| 28 | `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|WavefrontWeaver\|PendulumTimeglass\|TimeLockLabyrinth\|PhaseGarden\|MoireObservatory\|AuroraGeode\|SnowflakeFoundry\|GeodeLocksmith'` (group c's filter after the move; valid only from the scene commit on) | ≤ 432 s |
| 29 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | VisualCore change |
| 30 | `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | VisualCore change |
| 31 | `docs` | `python3 scripts/validate_docs.py` | documents |
| 32 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (run alone) | tools |
| 33 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (run alone) | tools |
| 34 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (run alone) | tools |
| 35 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | CI state |
| 36 | `catalog` | `python3 scripts/build_catalog.py --check` (last, after any `planning_index.py build`) | catalog |
| 37 | `g1604-recorded` | `git grep --no-index -c -E -e '"id":"R03-G16-04",.*"status":"pass","attempts":' -- .autonomy/migration/ledger.json` | R03-G16-04 recorded pass: exits 1 while it is pending (checked at analyze; exits 0 for R03-G16-03), so the install window opens only on exit 0 |
| 38 | `documented-decls-cv` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/ColorVaults --baseline .build/r03g1704-cv-api.txt --update` | Color Vaults 303 declarations, 0 undocumented after the adoption |
| 39 | `ci-mirror-d` (fallback only) | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'SpectrumGarden\|SurfaceSonata\|InterferenceOrchard\|PolarWaveglass\|ColorVaults\|BesselFountain'` if BesselFountain is group a's heaviest game; `… --filter 'SpectrumGarden\|SurfaceSonata\|InterferenceOrchard\|PolarWaveglass\|ColorVaults\|PhotonOrchard'` if Photon Orchard is | the moved game fits group d (≤ 432 s) |
| 40 | `ci-mirror-e` (fallback only) | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'BesselFountain'` or `… --filter 'PhotonOrchard'` (the moved game) | new group e ≤ 432 s |
| 41 | `ci-mirror-a-r2` (fallback only) | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'GradientLocksmith\|ColorAlchemySpires\|HarmonicArchipelago\|PhotonOrchard'` (BesselFountain moved) or `… --filter 'BesselFountain\|GradientLocksmith\|ColorAlchemySpires\|HarmonicArchipelago'` (Photon Orchard moved) | group a ≤ 432 s after the move |
| 42 | `manifest-<slug>` (conditional) | one of the nine argvs of tasks T-030, `python3 scripts/check_package_manifest.py --experience <id>` with the id written out; not expected (no manifest names a path of this gate, checked at analyze) | a packaged file changed after all |

The pipe characters inside the two filters are regular-expression alternation inside one quoted argument (the table
escapes them); they are not shell pipes. `documented-decls*` write only the git-ignored `.build/` files. The
`no-glyph-copy-*` checks use `git grep --no-index -L`, which lists a file that matches none of the patterns and exits 0
only then (checked at `a3b068ee9`: on `ColorVaultsSceneCompiler.swift` it exits 1 today, :342 and :351 match, and on
`ColorVaultsScene.swift` it exits 0); one check per file, because with several files it exits 0 when any one file is
listed. Neither compiler may hold `glyph.shape` or `Double.pi / 4` for any other purpose (Photon Orchard needs no π / 4:
its axes are lattice-aligned and its outlines start at π / 2; Color Vaults' compiler holds the literal only at :351
today). After any edit to `PhotonOrchard/SceneTests` once the pins are written, the next free `host-scene-rN` and
`pin-set-rN` run before the seal.

Executed (read 2026-12-26 at HEAD `7b815c807`): rows 1 … 31, 37 and 38 passed (row 27 through `ci-mirror-a-a2`, row 31
through `docs-r2`; `reference-1` 26.0 s and `reference-2` 50.2 s, T-034); `script-tests-a` (51.6 s), `script-tests-b`
(28.0 s) and `script-tests-c` (379.9 s) passed (T-035); rows 35 and 36 (`ci-read`, `catalog`) stay for T-036 and
T-040. Extra records: `host-scene-r3` and `pin-set-r2` (after the phase-2 probe edit, as
planned), `ci-mirror-a-a2` (the rerun of `ci-mirror-a`, which hit its 540 s limit under a foreign load; named `-a2`
because `ci-mirror-a-r2` is row 41) and `docs-r2` (`docs` exited 1 on another gate's tick; fixed). The fallback rows 39
… 41 and row 42 did not run. Rows 27 and 28 hold the filters committed in `52ee78dae`; R03-G23-02 has since moved
AuroraGeode, SnowflakeFoundry and GeodeLocksmith from group c to group a (`bfb3a760a`), so a later mirror reads the
filters of today's `ci.yml`.

Fallback rows 39 … 41 (research D9, analyze U4): group a's heaviest game is the game of the longest "Suite … passed
after N seconds" line in `ci-mirror-a`'s log. At `R03-G09-10.ci-local-a` it was BesselFountain (`BesselFountainScene`
74.7 s, `BesselFountainLook` 72.5 s); Photon Orchard's scene suites are first measured in `ci-mirror-a`. The two
candidates' argvs are written out above; any other game takes the same argv form with its filter word, named in the
tick. Group d's last mirror took 396.3 s (`R03-G16-04.ci-mirror-d`), 35.7 s below 432 s, so a move to group e is the
expected outcome of the fallback; group d's filter is re-read first (R03-G22-02 may move a group c game there).

Tasks without a run-check of their own: T-002 and T-020 (lead reviews, proven by `host-shared`, `build-scene`,
`build-experience` and `host-scene`), T-019 (the memory counts asserted in `host-scene`), T-029 (the commit, source
hash), T-030 (source hash; row 42 only if a packaged path changed) and T-037 (the lead reads `show --gate R03-G17-04`'s
argvs for a physical destination; source hash of the ledger record).

The four argvs the spec's §Exit gates table states differently: `type-check-scan-vc` uses `--scratch-path
.build/typecheck-vc` as executed at R03-G16-04 and R03-G21-02 (ledger records; the spec table wrote
`.build-typecheck-vc` until the checklist corrected it; `.build/` is git-ignored, `.build-typecheck-vc` is not);
`ci-mirror-c` is written out (group c's filter at ci.yml:312 without `PhotonOrchard`, 12 games); `baseline` names
`a3b068ee9` (or the commit of the base rule); `documented-decls-before`, `cv-pins`, `no-glyph-copy-*`, `build-*`,
`ci-read`, `g1604-recorded`, `documented-decls-cv` and the fallback rows 39 … 42 are added (R03-G16-04's tasks added
their counterparts).

API baseline counts (D0): `docs/api/visualcore-public-api.txt` has 6,513 lines today, a one-line `#` header plus 6,512
declaration lines (`check_public_api.py` prints "public declarations: 6512; undocumented: 0" and PASS at `a3b068ee9`;
a line is a distinct "module | kind | text" entry). The lift adds exactly one declaration line, `VisualCoreScenes |
func | public static func hueGlyph(_ glyph: HueGlyph, circumradius: Double) throws(MeshError) -> [Vec2]`: 6,513
declarations ("public declarations: 6513") in a file of 6,514 lines; "+1" always means that one added and none
removed. Another gate's lift (for example R03-G22-02's) may change the count first; the numbers are re-read at the
install and the reviewed diff must still be +1 / −0 for this gate.

## Order of work

1. `baseline`, `documented-decls-before`. The install window opens only when `pgrep -fl
   'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing and no other gate's chain or script-test run is
   in progress; it is checked again before each install. The Color Vaults adoption is installed only after R03-G16-04
   is recorded (its T-034 and T-036 were open at `a3b068ee9`; `g1604-recorded` exits 0 only then), so no two gates edit
   `ColorVaults/` at once.
2. The lift (agent A drafts; the lead installs): `host-shared`, `documented-api`, `type-check-scan-vc`; the adoption:
   `cv-unchanged`, `cv-pins`, `no-glyph-copy-cv`; the baseline line: `check_public_api.py --update` reviewed to +1
   declaration line (6,512 → 6,513 declarations, 6,513 → 6,514 file lines), `api`; `host-visualcore-scenes`. One
   commit with the outline, its tests, the baseline line, the adoption and the `Packages/VisualCore/README.md` row;
   push with it (API baseline with the source).
3. `Package.swift`: `PhotonOrchardSceneTests` with the probe only; `probe` (phase 1: pieces and the rules bound equal
   the model's table before the compiler exists).
4. Agents B, C and D draft against the contract and the frozen name list at the same time as agent A (disjoint
   files). The lead installs the scene sources and targets (`build-scene`), runs `host-scene` and `host-scene-a2`
   (then `-a3`, `-a4` … if a RECORD run fails or the digests disagree), pins the five digests only when two exit-0
   runs on the same tree print equal values, runs `host-scene-r2`, `pin-set`, `probe-r2` (phase 2) and
   `no-glyph-copy-po`, then makes the scene commit: the sources, tests, pins, probe and the `ci.yml` move (group c →
   a with a dated comment, clarify Q1). Before that commit is pushed: `ci-mirror-a` and `ci-mirror-c`, each alone and
   under 432 s (research D9 for the fallback). Group c interplay (analyze U5): from the scene install until those
   mirrors, no other gate's group-c mirror runs, because R03-G22-02's `ci-mirror-c` argv (its plan row 20) still holds
   `PhotonOrchard` and would compile and run this gate's uncommitted scene suites; after the scene commit R03-G22-02
   reads the committed filter. If R03-G22-02 moved a group c game to group d first, `ci-mirror-c`'s and `ci-mirror-d`'s
   filters are the committed ones and the change is named in the tick.
5. Drawing and stills: `build-experience`, `sim-27`, `sim-26` (digests equal to the host), `stills-27`, `stills-26`;
   commit the 10 PNGs with the experience targets.

As executed: the scene commit `c1b2ce99d` came at T-022 with the pins and the phase-1 probe (evidence committed as it
went); the phase-2 probe and the `ci.yml` move followed in `52ee78dae`, which was pushed before the mirrors ran (an
ordering slip recorded in research §CI state); the mirrors were committed in `ee1dc5bf8`; steps 5 and 6 (without
`reference-1` and `reference-2`) and the docs of step 7 are in `53453a4c5` and `105dec3b2`.
6. `documented-decls` (302), `type-check-scan`, `compile-time`, `reference-1`, `reference-2`.
7. README (R03-G17 row, package row, date), `docs/automatedtesting.md` (the pin-set suite, the group move, the lift);
   `docs`; `script-tests-a/b/c` alone (no run-check or tick meanwhile); `ci-read` after the pushes, recorded in
   research §CI state at implement.
8. `/speckit-converge` and `/speckit-implement` until nothing is appended; after any edit to
   `PhotonOrchard/SceneTests` once the pins are written, the next free `host-scene-rN` and `pin-set-rN` run before the
   seal; `catalog` last; seal and record.

`python3 scripts/prepush_scan.py` runs after every commit; evidence holds relative paths only.

## Parallel work and ownership

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, Color Vaults adoption (installed), probe (phase 2 drafted by an agent), `ci.yml`, API baseline, READMEs, testing doc, stills, pins, ledger | installs, runs, ticks, commits |
| Agent A | `MeshOutline+HueGlyph.swift`, `MeshOutlineHueGlyphTests.swift`, the Color Vaults adoption draft | the shared outline, its tests and the adoption |
| Agent B | `PhotonOrchard/Scene/*.swift` | compiler, snapshot, records, drawn chain, cache |
| Agent C | `PhotonOrchard/SceneTests/PhotonOrchardSceneTests.swift` (incl. `PhotonOrchardPinSetTests`) | host tests over the curriculum |
| Agent D | `PhotonOrchard/Experience/PhotonOrchardGeometryDrawing.swift`, `PhotonOrchard/ExperienceTests/PhotonOrchardStillTests.swift` | GL drawing and stills |

Agents draft in isolated copies against the contract; they do not commit, push or run heavy builds. The lead
installs, builds, retests every agent result (an agent's report is not evidence), ticks and commits with explicit
paths (never `git commit -a`). Scene tests (agent C), in `@Suite("PhotonOrchardScene") struct PhotonOrchardSceneTests`
with the 800-scene sweep in one `static let sweep`: `everyCurriculumLevelCompiles`, `layoutIsTheFixedLattice`,
`groundAndFoliageFollowTheLevel`, `emittersShowLanternsAndBadges`, `prismsShowTheirPointers`,
`fruitsShowCrystalsAndBadges`, `badgesShowTheirGlyphs`, `beamsFollowTheField`, `crownsFollowTheFruits`,
`recordsEqualTheField`, `oneTurnChangesOnePrismKey`, `everySceneFitsItsTier`, `overBudgetStepsDown`,
`tooSmallBudgetIsRefused`, `rulesBoundFitsEveryTier`, `budgetsExistForEveryTier`, `everyPartIsClosed`,
`edgeLevelsAreClosed`, `fixturesAreR03G1701s`, `digestsArePinned`, `replayGivesOneDigestPerSetting`,
`cacheEqualsCompileAndCountsPrismBuilds`, `prismCacheEvictsOldestPastItsCap`, `compilingLeavesThePlayStateUnchanged`,
`impossibleLevelDigestsApart`, `refusals`, `probeListsEveryPromisedField`, `probeCompileTimeOfTheLargestLevel` (28),
plus `PhotonOrchardPinSetTests.noDigestIsRecord` (a second suite in the same file reading
`PhotonOrchardSceneTests.pinnedDigests`); the reasons that cannot fire are mapped to them in research D13.

Lessons applied (R03-G16-04 as executed): predicted counts from the committed builders (the bevelled cube's
6 (2 b + 2)² − 4, its implement amendment); one sweep per process; no two shapes of one part share a position; no
wall-clock assertion; typed-throws calls caught with a plain `catch`; loops instead of nested closure literals; seams
internal, no test kit in a library target; experience tests in their own process; the API baseline with the source
push; stills only through an exported environment variable; no e-mail- or UUID-shaped literal in a fixture; script
tests alone; elapsed times read from the run-check records, not from the test log; the replay subset and the
arithmetic bound written in the spec from the start (its converge amendment C1); every reason that cannot fire mapped
to a named test before install (its T-018); the frozen name list compared at each install (its T-002); one
`no-glyph-copy` check per file.

## Complexity Tracking

None.
