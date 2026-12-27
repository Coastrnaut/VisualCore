# Implementation Plan: R04-F04 — Procedural surface, ribbon and shape compiler improvements (Round 4)

**Branch**: `r04-f04-procedural-surface-ribbon-and-shape` (spec directory only; work on `main`) | **Date**: 2026-12-26 |
**Spec**: [spec.md](spec.md)

**Input**: `specs/r04-f04-procedural-surface-ribbon-and-shape/spec.md` (five clarifications of 2026-12-26, binding).

**Note**: written by `/speckit-plan`; the canonical overrides of the invocation (ADR-0009, Auto-Creator.md §13, §19,
§21) apply.

## Summary

Round 4 needs four small geometry functions that VisualCore does not have. This gate adds them to VisualCoreScenes and
records for all 58 geometry needs of the 25 games which builder serves them:

- **L1 frame placement:** `Mesh.framed(origin:x:y:z:scale:)` and `Mesh.aligned(along:at:scale:)` place a built mesh by a
  right-handed frame with a uniform scale. `Mesh.capsule` uses the same loop.
- **L2 polytope edges:** `PolytopeMeshes.points(_:)`, `PolytopeMeshes.edges(_:)`, `PolytopeEdge` and
  `PolytopeMeshes.edgeTubes(_:edges:radius:sides:budget:)` draw chosen edges and contact regions without faces.
- **L3 tick ribbon:** `Mesh.tickRibbon(_:width:initialNormal:budget:)` codes texture v by tick.
- **L4 loft:** `Mesh.loft(lower:upper:closed:budget:)` joins two loops with flat quads.

A scratch build reproduced all twelve model digests, passed the 846 existing scenes tests, and settled the open facts of
the checklist ([research.md](research.md)). It also found two places where the spec needs a correction (§Spec amendments
A1 and A2).

## Technical Context

**Language/Version**: Swift 6 (language mode 6, strict concurrency), swift-testing; Python 3 (stdlib) for the models.

**Primary Dependencies**: existing types only. VisualCoreScenes: `Mesh`, `MeshBudget`, `MeshError`, `CurveSamples`,
`RibbonWidth`, `PolytopeMeshes`. VisualCoreMath: `Vec3`, `ExactPolytope`, `PolytopeContact`, `StableHash`. Stills:
`RenderHost`, `PartMeshDrawing`, `StillImageEncoder`, `ProjectedCoverage`. No new module, target, product or dependency.

**Storage**: none. Games rebuild meshes from their logic snapshots.

**Testing**: host `swift test` of `VisualCoreScenesTests`; the same target on iOS 27.2 and 26.5; one stills suite in
`VisualCoreRenderingTests` on iOS 27.2.

**Target Platform**: iOS 26+ (the app), macOS 15+ (the host).

**Project Type**: shared library (Swift package modules of the single VisualCore app, ADR-0009).

**Performance Goals** (measured and printed, never asserted):

- each new suite under 2 s on the host, run alone: measured 0.009, 0.023, 0.003 and 0.003 s for L1 … L4;
- release build times (`compile-time`): L1 0.364 ms for 66,049 vertices, L2 0.353 ms for 3,168 vertices, L3 5.968 ms for
  65,536 ticks, L4 1.117 ms for 16,384 points.

**Constraints**: pure and deterministic; a fixed evaluation order; no GPU, UIKit, time or randomness in the builders;
typed refusals and no partial mesh; no GLSL file.

**Scale/Scope**: 4 new source files, 6 new host test files, 1 new simulator test file, 3 edited source files, 1 audit
document, +11 API baseline lines. Coverage: 58 needs, 25 games, 8 families.

**Memory budget**: one copy of the result mesh plus the working state in [data-model.md](data-model.md); every count of
L2 … L4 is checked against `MeshBudget` before a vertex is built (L1 keeps its input's counts). At the default budget a
mesh holds at most 262,144 vertices (64 bytes each) and 1,572,864 indices (4 bytes each), about 23 MB. Nothing is
cached.

## Constitution Check

*GATE: passed before Phase 0; re-checked after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | The stills use the existing OpenGL ES → ANGLE → Metal path; no renderer code changes. | PASS |
| II App-neutral public API | Names carry no game term; `///` with range, exactness and cost on every declaration; baseline updated. | PASS |
| II-a Preserve the reference | `External/projectm-ios` is read only; the seven-step regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Builders are values. The stills suite destroys each host and expects 0 leaked objects. | PASS |
| IV Host-testable, test-first | Each test file is handed over before its source, written against the contract. Agents do not build, so no failing (red) run is recorded; capsule pins are committed before the forward. | PASS |
| V Implementation before devices | No device item. | PASS |
| VI Evidence over assertion | Digests come from two independent models; plan-time scratch results are labelled as such. | PASS |
| VII Native, accessible UI | No user interface; not applicable (spec). | PASS |
| VIII Public APIs, privacy, truthful capabilities | Swift standard library only in the builders; simulator results are not called device results. | PASS |
| IX Bounded untrusted input | Every input is checked first; typed errors; no clamp or fallback. | PASS |
| X Licensing and provenance | Original code. | PASS |
| XI One app, stable identity | No target change. | PASS |
| XII One purchase, no advertising | Unaffected. | PASS |
| XIII Code-driven visuals | Every mesh and still is generated by code. | PASS |

Post-design re-check: unchanged. No ADR is needed: no module is added and no dependency direction changes.

## Architecture, call and data flow

```text
Round 4 game core (CPU, deterministic): ticks, exact solids, outlines ──snapshot──▶ serialized, hashed
        │ (read only)
        ▼
game scene compiler
  ├─ L1 Mesh.framed / Mesh.aligned ──▶ mapped (one loop) ◀── Mesh.capsule
  │        └─ Mesh.orthonormalFrame
  ├─ PolytopeContact.region ─▶ L2 PolytopeMeshes.points ─▶ Mesh.capsule / Mesh.sphere
  │  ExactPolytope ─▶ L2 PolytopeMeshes.edges ─▶ edgeTubes(_:edges:…) ◀── edgeTubes(_:radius:…)
  ├─ positions per tick ─▶ L3 Mesh.tickRibbon ─▶ CurveSamples.runs ◀── CurveSamples.init
  │                                └─▶ Mesh.ribbon ─▶ CurveFrames.parallelTransport
  └─ ShadowProjector.outline + silhouette ─▶ L4 Mesh.loft
        │ Mesh values, one per part
        ▼
PartMeshDrawing ─▶ MeshRenderer ─▶ OpenGL ES ─▶ ANGLE ─▶ Metal   (portrays; never decides a rule)
```

Package dependency graph (unchanged):

```text
VisualCoreMath ◀── VisualCoreScenes ◀── VisualCoreRendering ◀── game Experience targets
                          ▲
                          └── game Scene targets
```

- **Context lifecycle:** the builders touch no GL context. The stills suite makes one `RenderHost` per still, renders
  off screen once, calls `destroy()` and checks `gpuParts == 0` and `leaked == 0`.
- **CPU and renderer isolation:** VisualCoreScenes does not link VisualCoreRendering.
- **Swift and GLSL boundary:** no GLSL is added. L3's texture v is the only value a later shader reads
  (R04-F05: v < shown tick ÷ (T − 1) is the past).

## Project Structure

### Documentation (this feature)

```text
specs/r04-f04-procedural-surface-ribbon-and-shape/
├── spec.md, checklists/requirements.md
├── plan.md, research.md, data-model.md, quickstart.md
├── contracts/  l1-frame-placement.md, l2-polytope-edges.md, l3-tick-ribbon.md, l4-loft.md
├── model/      r04f04_model.py (frozen), audit_round4_geometry.py, r04f04_ribbon_check.py (new)
└── tasks.md    (/speckit-tasks)
```

### Source Code (repository root) — one owner per file

`VC` stands for `Packages/VisualCore`. Every path marked "new" exists since this gate.

| File | Change | Owner | Content |
|---|---|---|---|
| `VC/Tests/VisualCoreScenesTests/MeshCapsulePinTests.swift` | new, **first** | lead | three capsule digests; not edited after its commit |
| `VC/Tests/VisualCoreScenesTests/GeometryBuildTimeTests.swift` | new | lead | prints the build times of L1 … L4; asserts none |
| `VC/Sources/VisualCoreScenes/CurveSampler.swift` | edit | lead | `mergeTolerance`, `coincide`, `runs`; the init uses them |
| `VC/Sources/VisualCoreScenes/MeshPlacement+Frame.swift` | new | agent A | L1 |
| `VC/Tests/VisualCoreScenesTests/MeshFrameTests.swift` | new | agent A | L1 tests |
| `VC/Sources/VisualCoreScenes/PolytopeMeshes+Edges.swift` | new | agent B | L2 |
| `VC/Tests/VisualCoreScenesTests/PolytopeEdgesTests.swift` | new | agent B | L2 tests |
| `VC/Sources/VisualCoreScenes/CurveMeshes+Ticks.swift` | new | agent C | L3 |
| `VC/Tests/VisualCoreScenesTests/TickRibbonTests.swift` | new | agent C | L3 tests |
| `VC/Sources/VisualCoreScenes/MeshShapes+Loft.swift` | new | agent D | L4 |
| `VC/Tests/VisualCoreScenesTests/MeshLoftTests.swift` | new | agent D | L4 tests |
| `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/Round4GeometryStillsTests.swift` | new | agent D | five stills (after L1 … L4 are installed) |
| `VC/Sources/VisualCoreScenes/MeshPlacement.swift` | edit | lead | `Mesh.capsule` calls `mapped` |
| `VC/Sources/VisualCoreScenes/PolytopeMeshes.swift` | edit | lead | `edgeTubes` forwards |
| `docs/architecture/geometry-audit-round4.md` | new | lead | 58 needs, lifts, stills |
| `docs/architecture/geometry-audit-round4/ios27/` | new | lead | five PNGs copied from the export |
| `specs/…/model/r04f04_ribbon_check.py` | committed with the plan | lead | no further change |
| `specs/…/model/audit_round4_geometry.py` | edit | lead | the 8 lift declarations, `Mesh.beads` and `BeadShape` (need 24 becomes covered); `--audit <doc>` compares every `file:line` of the audit; exit 1 on a miss (today it always exits 0) |
| `docs/api/visualcore-public-api.txt` | edit | lead | +11 lines |
| `VC/README.md`, `docs/automatedtesting.md`, `README.md` | edit | lead | section (also names `MeshScreenHit`), lessons, status row and date |
| `docs/catalog/shared-feature-map.json`, `Auto-Creator.md` (rendered) | edit | lead | F04 note "As built by R04-F04" |

`Package.swift`, `project.yml`, app targets, `scripts/` and `.github/workflows/ci.yml` do not change.

**Structure Decision**: each lift extends an existing type in its own file, so four agents can write at once and the
large existing files get only the lead's small edits.

### Two writers

Other open gates also write in `Packages/VisualCore`. The list was read from their specs and plans on 2026-12-26
(analyze); T-001 reads it again. At reconcile Pendulum Timeglass, Phase Garden and Time-Lock Labyrinth use `Mesh.beads`
and `SpokeLayout.point`; `SphereFraming.farToNear`, `translucentClasses`, `LitShading.levelled`, `TickBlend` and
`HexSymmetry` are not in the shared sources yet.

| Gate | What it adds | Module | Shared files with this gate |
|---|---|---|---|
| R03-G16-06 | `ScenePickCache`, `Pickable.wholeMeshes`: **landed** (`cd247bff2`, +5 declarations, +5 tests) | VisualCoreScenes | none left; part of the base |
| R03-G21-04 | `Mesh.beads(at:shapes:)`, `BeadShape`, `SpokeLayout.point`: **landed** (`f622e65c3`, +4 declarations, +7 tests). Still open: Pendulum Timeglass forwards to them (its T-011) | VisualCoreScenes | Pendulum Timeglass is a capsule caller |
| R03-G20-04 | nothing new: it adopts `Mesh.beads` | none | none |
| R03-G17-05 or R03-G18-05, the first to implement | `SphereFraming.farToNear` in `SphereFraming+DrawOrder.swift`; `LitPartDrawing.translucentClasses` | VisualCoreScenes, VisualCoreRendering | baseline, READMEs |
| R03-G17-05 | `LitShading.levelled` in `LitShading+Levelled.swift` | VisualCoreShaderSource | baseline, READMEs |
| R03-G19-05 | `TickBlend` in `TickBlend.swift` | VisualCoreParameters | baseline, README |
| R03-G24-03 or R03-G25-03, the first to implement | `HexSymmetry` in `HexSymmetry.swift` | VisualCoreMath | baseline, README |

The other open round-three gates with a plan (R03-G10-05 … R03-G15-03, R03-G22-03, R03-G23-03) lift nothing more: their
lifts have landed or they have none. All of the above add files, so no source file has two writers (`Mesh.beads` is the
lead's ruled name in place of `Mesh.echoStack`). Rules for the rest:

1. This gate alone edits `MeshPlacement.swift`, `PolytopeMeshes.swift` and `CurveSampler.swift` while it is open. A
   round-three gate that needs one of them waits for this gate's lift commit.
2. One gate at a time has uncommitted changes in the shared packages. The lead opens a window when
   `git status --short -- Packages docs/api ':!Packages/Experiences*'` prints nothing, and closes it with a commit.
   Before the runs that compile the games (rows 5, 19, 28 and 49) `git status --short Packages` prints nothing but this
   gate's own files.
3. The API baseline is regenerated on the tree being committed, never merged by hand. A second gate reruns
   `check_public_api.py --update` on top. Counts are therefore relative: with N the declaration count at T-001, this
   gate ends at N + 11 plus whatever other gates landed in between, each named in the tick.
4. R03-G21-04 forwards Pendulum Timeglass's loops to `Mesh.beads` and `SpokeLayout.point`. If that lands first,
   Pendulum Timeglass's pins are taken as they are at that commit; its scene test runs again after the capsule forward.
   Step 4 of this gate never falls between that gate's edit of Pendulum Timeglass and its commit.
5. This feature builds no bead and no spoke layout; the audit names the existing ones. Need 24 is covered by
   `Mesh.beads` and `BeadShape` (20 covered, 0 pending); both join the audit script, so the total is 54. A name that is
   not in the API baseline is written in the audit without backticks, or `audit-names` fails.

## Fail-closed paths

Exact order and wording: the contracts.

| Lift | Refused (`MeshError`) | Cannot occur by construction |
|---|---|---|
| L1 | non-finite origin or axis; scale not finite and positive; axes off unit or orthogonal by more than 1e-9; left-handed frame; zero, non-finite or non-normalisable direction | inward winding of a placed closed mesh |
| L2 | radius, sides; an edge not of the polytope; a repeated edge; budget; coincident end points | an index outside the vertex list being read |
| L3 | T < 2; non-finite or never-moving positions; width count; a bad width at any tick; what `Mesh.ribbon` refuses; budget | v outside 0 … 1, or v that does not grow |
| L4 | loop counts; too few points; non-finite point; budget; a non-finite loop length; a triangle without area | shared vertices between quads |

A refusal throws and returns no mesh. The scene compiler maps it to its own typed failure (`SceneMeshBuild`), as in
Round 3.

## Numeric stability

- The builders use +, −, ×, ÷ and square roots only. The tubes and capsules they call also use `sin` and `cos`, as
  their existing pins do.
- The 1e-9 frame tolerance accepts every frame of `Mesh.orthonormalFrame` (worst error 8.9e-16 in 2,000,000 directions).
- The compiler emits no fused multiply-add for these modules on arm64 macOS, in debug or release (research G9).
- L3's v is one division of two integers below 2⁵³; the last is exactly 1.

## Stills

`Round4GeometryStillsTests` (iOS only, serialized, main actor) draws five fixtures with `PartMeshDrawing` through
`RenderHost.renderOffscreen(width: 64, height: 64, time: 0)`:

| Id | Parts |
|---|---|
| `framed-cube` | `Mesh.cube()` aligned along (1, 2, 2) at (1, 2, 3) |
| `wedge-edges` | the wedge's edges 2-4, 2-5, 4-6, 5-7, 6-7 as tubes, radius 0.12, 8 sides |
| `tick-ribbon` | the L3 fixture, width 0.5, initial normal (0, 0, 1) |
| `frustum-loft` | the closed L4 fixture |
| `crystal-joint` | the octahedron chamfered at depth 1, and a capsule (radius 0.15, 6 segments) on the edge region the unchamfered octahedron shares with one at (2, 2, 0): (0, 2, 0) to (2, 0, 0) |

- **Camera:** `OrbitCamera` at the centre of the parts' common bounds, distance 3.0 × the bounds radius, yaw −0.6,
  pitch 0.35. Clear colour black; one opaque colour per part with one channel at 1,
  so that a face in full shade (`MeshRenderer` ambient 0.15) is still about 38 of 255, above the limit of 10.
- **What the joint shows:** the chamfer cuts back to x + y ≤ 1.5, so the capsule stands about 0.35 units off the solid,
  0.20 clear of its surface. That is expected at this depth; a game chamfers less.
- **Checks:** (a) more than 0 and fewer than all pixels are lit (any channel above 10); (b) the lit pixels' centre lies
  within 4 pixels of the projected bounds centre (predicted and measured 0.61, 1.33, 1.37, 3.38 and 1.51); (c) against
  `ProjectedCoverage.mask` of the front-facing triangles, drawn ≥ 0.95 and stray ≤ 0.02, the limits of the Round 3
  stills; (d) no leaked GPU object. No golden pixels.
- **Output:** `PROBE still <id> covered <n> offset <px> drawn <r> stray <r> sha256=<hex>`; PNGs through
  `StillImageEncoder.writePNG` when `VC_WRITE_STILLS` names a folder.

## Simulator route

`<export>` and `<clone>` are the relative paths from the repository root to a `git archive HEAD` export and an APFS
clone kept outside ~/Documents, as specs/r03-g16-06-touch-and-spatial-interaction/plan.md § Simulator route defines
them. Simulator processes stall on files under ~/Documents since 2026-12-26.

1. Commit sources and tests; export HEAD. The export and the clone have this gate's own folder names; those of another
   gate are never replaced.
2. Clone `External/projectm-ios/Build/ANGLEFrameworks` into the same relative place in the export (`cp -c -R`, no
   symlink); only the stills need it.
3. Delete `docs/architecture/geometry-audit-round4/ios27` in the export if it is there. A later export holds the
   committed PNGs, and row 32 would then compare them with themselves when the test writes none.
4. Run the export's `scripts/xcodebuild_package.py` by its relative path. The **absolute** path of that folder in the
   export goes into the shell variable `TEST_RUNNER_VC_WRITE_STILLS`, never into the argv; a relative path does not
   resolve in the simulator's test process (R03-G16-05).
5. Copy the five PNGs into the repository and prove the copy equal; the log must say "over 5 stills".
6. The tick records the exported HEAD and the tree hashes of `Packages/VisualCore` and `Packages/VisualCoreRendering`.

**As run:** the export was the shared warm export of R03-G16-06, refreshed by `git archive` to `7a6141d6f`, not a folder
of this gate's own; no still folder of this gate was in it before the run. The first clone lacked `Harnesses/`, so
`reference-2-x` ended with exit 1 (2 of 4 steps); with the folder added `reference-2-x-r2` passed 4 of 4.

**Simulator matrix:** iOS 27.2 (scenes tests, stills and the two curve suites of row 50) and iOS 26.5 (scenes tests),
one after the other. No app test, no accessibility audit. **XcodeGen:** no target link changes. **Device automation:**
prepared but disabled; this feature has no device step. **Fixture format:** literals in the test files, equal to the
contracts; no fixture files.

## Evidence

Each row is `python3 scripts/migration_ledger.py run-check --gate R04-F04 --name <name> -- <argv>`. Relative paths
only. Rows without `timeout 540` take run-check's `--timeout 540`; the script tests take `--timeout 900`. `<base>` is
the last commit before the first source edit and `<pins>` the commit of step 1; the lead writes both into the argv. A
rerun takes the next free `-rN`. A task is ticked only after `exit=0` was read, and never from a green box alone. Some
rows can exit 0 without proving anything, so the tick also quotes from the log:

- every `swift test` and simulator row: the number of tests run. A filter that matches nothing runs 0 tests and exits
  0. Each new test file therefore holds one `@Suite struct` named as the file;
- XCTest classes (row 50) print "Executed N tests, with 0 failures" instead of "Test run with N tests";
- rows 2 and 3: the last line. The models print their digest and do not assert it.

Rows 20, 21 and 23 … 27 compare the five entries of `static let pinnedDigests` in one test file. The script compares the
same line numbers in both versions, so `<first>` and `<last>` are read at T-001. At HEAD `3e75ffb98` they are:

| Row | Test file | Lines | Row | Test file | Lines |
|---|---|---|---|---|---|
| 20 | Color Vaults | 202 … 206 | 25 | Polar Waveglass | 74 … 78 |
| 21 | Harmonic Archipelago | 58 … 62 | 26 | Ripple Clockwork | 50 … 54 |
| 23 | Pendulum Timeglass | 369 … 373 | 27 | Standing Wave Garden | 72 … 76 |
| 24 | Phase Prism | 58 … 62 | | | |

If another gate's commit moves the block afterwards, that commit replaces `<base>` in the row and the lines are read
again; the tick names the commit.

| # | Name | Argv | Proves |
|---|---|---|---|
| 1 | `baseline-scenes` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests` | the scenes tests pass before any change (858 in 87 suites at analyze; the count is re-read) |
| 2 | `model` | `python3 specs/r04-f04-procedural-surface-ribbon-and-shape/model/r04f04_model.py` | prediction digest `06aa1fcd…c35a7702` |
| 3 | `ribbon-check` | `python3 specs/r04-f04-procedural-surface-ribbon-and-shape/model/r04f04_ribbon_check.py` | L3 digest `7c6b2cca…78c503d6`; check digest `3b73b78d…98f1671` |
| 4 | `capsule-pins` | `timeout 540 swift test --package-path Packages/VisualCore --filter MeshCapsulePinTests` | the three pins on the **unchanged** source |
| 5 | `scene-pins-before` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter digestsArePinned` | the scene pins pass before the change |
| 6 | `runs-helper` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests` | the drop rule moved without a change; ribbon and edge-tube pins equal |
| 7 | `suite-frame` | `timeout 540 swift test --package-path Packages/VisualCore --no-parallel --filter MeshFrameTests` | SC-001 on the host; seconds |
| 8 | `suite-edges` | `timeout 540 swift test --package-path Packages/VisualCore --no-parallel --filter PolytopeEdgesTests` | SC-002 on the host; seconds |
| 9 | `suite-ticks` | `timeout 540 swift test --package-path Packages/VisualCore --no-parallel --filter TickRibbonTests` | SC-003 on the host; seconds |
| 10 | `suite-loft` | `timeout 540 swift test --package-path Packages/VisualCore --no-parallel --filter MeshLoftTests` | SC-004 on the host; seconds |
| 11 | `capsule-pins-r2` | as row 4 | the same pins after the forward |
| 12 | `host-scenes` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests` | the whole target with the lifts and both forwards |
| 13 | `type-check-scan` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression (read the log for warnings) |
| 14 | `compile-time` | `timeout 540 swift test -c release -Xswiftc -enable-testing -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/VisualCore --filter GeometryBuildTimeTests` | prints the mesh build times of L1 … L4 at large sizes; asserts none |
| 15 | `api-update` | `python3 scripts/check_public_api.py --update` | the baseline of the L1 commit: +2 lines, none removed (diff read) |
| 16 | `api` | `python3 scripts/check_public_api.py` | baseline equal, 0 undocumented |
| 17 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/VisualCore --baseline .build/r04f04-vc-api.txt --update` | declaration count, 0 undocumented (gitignored file) |
| 18 | `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Tests/VisualCoreScenesTests` | `PolytopeEdge` is listed as used and documented (after the VisualCore README edit) |
| 19 | `scene-pins` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter digestsArePinned` | the scene pins of every pinned game, among them the 7 capsule callers, after the forward (15 games as run: the 14 of row 5 and Phase Garden) |
| 20 | `pins-color-vaults` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsSceneTests.swift <first> <last>` | five pin lines unedited |
| 21 | `pins-harmonic-archipelago` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/HarmonicArchipelago/SceneTests/HarmonicArchipelagoSceneTests.swift <first> <last>` | same |
| 22 | `pins-core` | `git diff --exit-code <pins> -- Packages/VisualCore/Tests/VisualCoreScenesTests/MeshCapsulePinTests.swift Packages/VisualCore/Tests/VisualCoreScenesTests/MeshCompatibilityTests.swift Packages/VisualCore/Tests/VisualCoreScenesTests/PolytopeMeshesTests.swift Packages/VisualCore/Tests/VisualCoreScenesTests/HarmonicCurvesTests.swift` | the capsule, cube, polytope and ribbon pin files are unedited since the pin commit |
| 23 | `pins-pendulum-levels` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassSceneTests.swift <first> <last>` | same |
| 24 | `pins-phase-prism` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/PhasePrism/SceneTests/PhasePrismSceneTests.swift <first> <last>` | same |
| 25 | `pins-polar-waveglass` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/PolarWaveglass/SceneTests/PolarWaveglassSceneTests.swift <first> <last>` | same |
| 26 | `pins-ripple-clockwork` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/RippleClockwork/SceneTests/RippleClockworkSceneTests.swift <first> <last>` | same |
| 27 | `pins-standing-wave-garden` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/StandingWaveGarden/SceneTests/StandingWaveGardenSceneTests.swift <first> <last>` | same |
| 28 | `aurora-loom` | `timeout 540 swift test --package-path Packages/ExperiencesRound02 --filter 'AuroraLoomSceneGeometryTests\|AuroraLoomRegressionGoldenTests'` | the round-two `CurveSamples` caller still passes its geometry and golden tests |
| 29 | `scenes-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination sim-27.2 --action test --result-name r04f04-scenes-27-x --only-testing VisualCoreScenesTests` | every digest on iOS 27.2 |
| 30 | `scenes-26-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination sim-26.5 --action test --result-name r04f04-scenes-26-x --only-testing VisualCoreScenesTests` | every digest on iOS 26.5 |
| 31 | `stills-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --result-name r04f04-stills-27-x --only-testing VisualCoreRenderingTests/Round4GeometryStillsTests` | SC-008: five stills, checks (a) … (d) |
| 32 | `stills-copy-equal` | `python3 scripts/compare_stills.py --a docs/architecture/geometry-audit-round4/ios27 --b <export>/docs/architecture/geometry-audit-round4/ios27 --limit 0` | the copy is exact |
| 33 | `audit-probe` | `python3 specs/r04-f04-procedural-surface-ribbon-and-shape/model/audit_round4_geometry.py . --audit docs/architecture/geometry-audit-round4.md` | 58 needs; 54 of 54 declarations (46 existing, 8 lifted) found, each at the audit's file and line; exit 1 otherwise |
| 34 | `audit-names` | `python3 scripts/check_doc_names.py docs/architecture/geometry-audit-round4.md` | every cited name is in the baseline (after row 15); a name that is not in the baseline is written without backticks |
| 35 | `host-full` | `timeout 540 swift test --package-path Packages/VisualCore` | the whole package, the content of the CI job `host-tests` |
| 36 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | reference steps 1 … 3 |
| 37 | `reference-2-x` | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | reference steps 4 … 7; the passing record is `reference-2-x-r2` |
| 38 | `render` | `python3 scripts/render_autocreator.py --check` | the shared-feature map is rendered |
| 39 | `docs` | `python3 scripts/validate_docs.py` | documents |
| 40 | `autocreator` | `python3 scripts/validate_autocreator.py` | steering documents |
| 41 | `script-tests-a` | `python3 scripts/test_scripts.py -k __main__.[A-L]*` (alone) | tools |
| 42 | `script-tests-b` | `python3 scripts/test_scripts.py -k __main__.[M-Z]*` (alone) | tools |
| 43 | `script-tests-c` | `python3 scripts/test_scripts.py -k tool_tests_*` (alone) | tools |
| 44 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | CI state; the read may be deferred by the owner ruling of 2026-12-26, and the tick then says so |
| 45 | `catalog` | `python3 scripts/build_catalog.py --check` | last, after any `planning_index.py build` |
| 46 | `api-update-r2` | as row 15 | the baseline of the L2 commit: +7 lines, none removed |
| 47 | `api-update-r3` | as row 15 | the baseline of the L3 commit: +1 line, none removed |
| 48 | `api-update-r4` | as row 15 | the baseline of the L4 commit: +1 line, none removed; +11 against `<base>` |
| 49 | `curve-picking` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'RippleClockworkInteractionTests\|HarmonicHelixInteractionTests'` | the picking tubes built through `PickShape.curve` and `CurveSamples` are unchanged: both pinned interaction digests hold (24 tests in 2 suites at analyze); run right after the forwards |
| 50 | `curve-frames-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --result-name r04f04-curve-frames-27-x --only-testing VisualCoreRenderingTests/CurveBatchRuntimeTests VisualCoreRenderingTests/FamilyBatchFrameTests` | the two rendering suites that build `CurveSamples` still draw (6 XCTest tests at analyze) |

50 rows (46 … 50 were added by analyze; they are listed in number order, not in run order). In the table, `\|` is a
plain `|` inside one argument; quote it, and the `-k` patterns, in zsh.

- **Documented API:** the script leaves out types the scanned folder declares, so scanning VisualCoreScenes itself would
  never look at `PolytopeEdge`. The scenes tests use it. Today they give one failure, `MeshScreenHit`, an older type no
  README names; the VisualCore README edit names it.
  The script also reads the contracts of every spec, and contract L2 names `PolytopeEdge`, so of the README edit it
  proves only `MeshScreenHit`. The README section of the lifts is proven by reading it (T-030).
- **README row and shared-feature map:** no run-check of their own; the README row is staged as a blob, and the map is
  covered by `render`, `docs` and `autocreator`.
- **Pendulum Timeglass:** lines 68 … 72 of its scene tests are level fingerprints of R03-G19-01, not mesh digests, so
  this gate does not compare them; its five scene digests are row 23.
- **CI:** the job `host-tests` runs the new suites without a filter. No round-three group changes.
- **Packaged games:** no package manifest names VisualCoreScenes, so none goes stale.

## Order of work

1. **Pins first (lead).** Rows 1 … 3. Write `MeshCapsulePinTests.swift` with the three digests, row 4, row 5. Commit
   and push. No source has changed yet.
2. **Shared helper (lead).** The `CurveSampler.swift` edit; row 6. Commit.
3. **Lifts (agents A … D in parallel).** Each writes tests, then its source, in an isolated copy that holds step 2, and
   compiles nothing in the repository. The lead installs one lift at a time and runs its suite (rows 7 … 10). Commit
   per lift, each with its own recorded baseline update (rows 15, 46, 47 and 48), so no push turns CI red. The L4 commit
   is not pushed yet.
4. **Forwards (lead).** `Mesh.capsule` → `mapped`; `edgeTubes` → the subset form. Add `GeometryBuildTimeTests.swift`.
   Rows 11, 12, 49, 19 … 28, 13 and 14; then the regression on the same tree: row 35, then rows 36 and 37; then 16 and
   17. Commit, and push the L4 commit and this one together after `prepush_scan.py`. If another gate has to push first,
   the L4 commit goes with it: it is complete by itself.
5. **Stills (agent D).** `Round4GeometryStillsTests.swift` against the installed API. Commit, export, rows 29 … 32
   and 50.
   Commit the PNGs.
6. **Audit and documents (lead).** The audit with file and line of every declaration after the edits; rows 33, 34; the
   VisualCore README, `docs/automatedtesting.md`, the map note (rendered) and the README row; rows 18 and
   38 … 40.
7. **Script tests (lead).** Rows 41 … 43 alone. Rows 35 … 37 ran in step 4; no VisualCore source changes after them (the
   stills suite of step 5 is a test file), or they run again.
8. **Close (lead).** Row 44 or its deferral; `/speckit-converge` in rounds until nothing is appended; row 45 last; seal
   and record.

**As executed.** Step 1: `40e1ed8e5` and `24b4b4e7f` (`<pins>`); `<base>` is `afd10abe9`. Step 2: `644b7c172`. Step 3:
`8a71509b2`, `8a2338c53`, `5f15f27f5`, `45b55984f`. Step 4: `24d68d8d8`. Step 5: `de46abd3c` (suite). Steps 5
and 6: `2d65260c0` (PNGs, audit, documents). The L4 commit was pushed with `8525005fd`, before step 4
was proven. In step 4 rows 13 and 14 ran before row 49, and rows 16 and 17 before rows 36 and 37.

At most four agents at once. Agents do not commit, push or build in the repository. An agent's report is not evidence.

## Pre-mortem (Round 4 families, visual complexity)

*Six months on, the Round 4 scenes are too heavy and hard to read. Why?*

- **What happened.** The lifts made it easy to add geometry, and every family added it per frame. The Crystal solids
  (7 games) tubed every edge of every piece: 30 pieces of 48 edges with 32 sides are 95,040 vertices. The Temporal
  puzzles (5) rebuilt a trail ribbon on every tick. The Shadow games (5) lofted a shaft per silhouette point while the
  player dragged. The Wave optics games (2) stacked cones. Each scene passed alone on the simulator, and the frame time
  broke on the oldest device.
- **Why nobody noticed.** The builders cost well under a millisecond each, and the budget check is per mesh, not per
  scene.
- **Prevention in this gate.** Each `///` comment states counts and cost. The audit says for every need whether the mesh
  is built once and placed by a model matrix, or rebuilt on a rule change; never per frame. L2 takes chosen edges, so a
  game glows the edges that matter.
- **Prevention later.** Each game's detail rows count the lifts' vertices against its scene budget
  (`SceneRowPlan.firstFitting`). R04-F06 owns batching. Frame time is measured in the device campaign.
- **Readability.** One-sided ribbons and lofts vanish seen from behind. The audit says so, and a game that shows both
  sides draws two.

## Rollback

Revert the commits. The lifts are additive. The three edits of existing files keep every pinned digest, so reverting
them changes no picture. Nothing depends on the new names until a Round 4 game adopts them.

## Spec amendments (written into the spec at the checklist step, 2026-12-26)

Each entry states the wording the spec had and why it changed; the spec now carries the result.

- **A1 — FR-R04F04-009.** Replace "a quad whose normal has zero length" by "a quad in which either triangle has zero
  area". As written, a loft whose upper loop is one point is accepted (its normal has length 1) although clarification
  Q4 and the edge case refuse it.
- **A2 — SC-R04F04-008 and the stills paragraph.** Fix the camera (yaw −0.6, pitch 0.35, distance 3.0 × bounds radius)
  and add the mask check. With the shared framing three of five stills miss the 4-pixel limit though drawn correctly.
- **A3 — FR-R04F04-011 and Q2.** `Mesh.capsule` shares L1's internal loop; it does not call the checked `framed`, which
  would refuse capsules about 1e-160 long that return a mesh today.
- **A4 — FR-R04F04-002.** `aligned` also refuses a direction whose normalised copy is not unit within 1e-9; lengths
  1e-150 … 1e150 are always accepted.
- **A5 — FR-R04F04-007.** A bad per-tick width is refused at any tick, also one no vertex uses.
- **A6 — SC-R04F04-003.** Put the full digest in: `7c6b2ccadecbb55022ffa97a25ac23c9fe4d235851191350fb71fcf078c503d6`
  (width 0.25, default normal).
- **A7 — FR-R04F04-001.** "Bit-equal" for the identity frame means equal by `==` and by digest; a −0 may become +0.
- **A8 — Proposed files.** Add `MeshCapsulePinTests.swift`, `model/r04f04_ribbon_check.py` and the stills folder.
- **A9 — found by the checklist.** FR-R04F04-009 also refuses a lower loop whose length overflows; FR-R04F04-005 names
  the coincident end points the existing `edgeTubes` already refuses; `GeometryBuildTimeTests.swift` joins A8's files.
- **A10 — found by analyze.** FR-R04F04-009 gets its missing comma ("a non-finite point, a lower loop …"); the meaning
  is unchanged. SC-R04F04-007 counts 54 declarations, because `Mesh.beads` and `BeadShape` have landed. The spec's list
  of round-three lifts names `SphereFraming.farToNear`.

## Open points (all ruled on 2026-12-26; the ruling follows the list)

- **O1 — The amendments.** Recommend accepting A1 … A8 before `/speckit-tasks`; A1 and A2 change what tests assert.
- **O2 — iOS 26.5.** The lead moved R03-G20-04's iOS 26.5 rows to its X gate (2026-12-26). This shared feature has no X
  gate of its own, its success criteria name iOS 26.5, and R04-F03 ran it. Recommend the one `scenes-26-x` package run
  as planned; dropping it needs an amendment of SC-R04F04-001 … -005.
- **O3 — Where the PNGs live.** No architecture still exists in the repository yet. Recommend
  `docs/architecture/geometry-audit-round4/ios27/`, linked from the audit; five 64 × 64 files.
- **O4 — `PolytopeEdge` initialiser.** Recommend the ordering `init(_:_:)`; the alternative `init(first:second:)` would
  let first > second exist and need one more refusal.
- **O5 — Round 3 pin runs.** `digestsArePinned` runs 14 games, not only the 7 callers. Recommend it: one filter, and it
  also covers the `CurveSamples` edit. If it nears 540 s, split it by game name with the same test name.
- **O6 — Order against `Mesh.beads`.** Recommend committing this gate's step 4 before or after the Pendulum Timeglass
  forward of R03-G20-04 or R03-G21-04, but not between its edit and its commit.

**Ruled by the lead (2026-12-26):** O1 … O6 accepted as recommended. A1 … A8 are written into the spec at the checklist
step. The one iOS 26.5 package run stays, because this feature has no X gate that could carry it. In force:

- O3: the PNGs live in `docs/architecture/geometry-audit-round4/ios27/`.
- O4: `PolytopeEdge.init(_:_:)` orders its indices.
- O5: `digestsArePinned` runs once over the Round 3 games before and once after the forward; it is split by game if a
  run nears 540 s, and the parts together must name all 14 games.
- O6: one lift window at a time (§Two writers, rules 2 and 4).

## Complexity Tracking

None. No constitution violation.
