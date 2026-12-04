# Tasks: R03-G03-04 — Prism Symphony: procedural geometry scene compiler

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/scene.md](contracts/scene.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G03-04 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers. Pushes stay held while the pre-push scan reports its known
  findings (`docs/release/owner-push-blocked-2026-12-03.md`); commit locally.
- **Order:** write the tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Package.swift`, the API baseline, the READMEs, `docs/automatedtesting.md`, the stills under
    `docs/apps/prism-symphony/stills/`, the pinned digest constants after two agreeing host runs, every run and every
    commit.
  - Agent A drafts `VisualCoreScenes/ProjectedCoverage.swift` and
    `VisualCoreScenesTests/ProjectedCoverageTests.swift`.
  - Agent B drafts `VisualCoreRendering/PartMeshDrawing.swift` and
    `VisualCoreRenderingTests/PartMeshDrawingTests.swift`.
  - Agent C drafts `Scene/PrismSymphonyScene.swift`, `Scene/PrismSceneLayout.swift` and
    `Scene/PrismSymphonySceneCompiler.swift`.
  - Agent D drafts `SceneTests/PrismSymphonySceneTests.swift`.
  - Agent E drafts `Experience/PrismSymphonyGeometryDrawing.swift` and `ExperienceTests/PrismSymphonyStillTests.swift`.
  - Agent F edits Ripple Clockwork's `Experience/RippleClockworkGeometryDrawing.swift` and
    `Experience/RippleClockworkLitDrawing.swift`.
  - Agent G edits `RippleClockworkStillTests.swift`, `RippleClockworkLitStillTests.swift` and
    `HarmonicHelixStillTests.swift`.
- **Fixtures:** the curriculum resource of R03-G03-03 (deterministic; no new seed); hand-built levels with fixed
  numbers for edge cases (no shared prism; a prism on all three paths; a first junction at (0, 0, 0); two junctions
  sharing one voice's position; 32 listed pairs; the largest shape of 24 prisms with 12 per voice); synthetic small
  budgets for the fallback. No random draw is used.
- **Tags:** [device] tasks wait for ImplementationLock-100. No [owner] task.
- **Paths:** `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/PrismSymphony/`; the shared files under `Packages/VisualCore/Sources/VisualCoreScenes/`,
  `Packages/VisualCore/Tests/VisualCoreScenesTests/`, `Packages/VisualCoreRendering/Sources/VisualCoreRendering/` and
  `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/`.

## Phase 1: Setup

- [X] T-R03G0304-001 Baseline: VisualCore, VisualCoreRendering and ExperiencesRound03 are unchanged since the
  R03-G03-03 record (9043ad692) except spec documents; no baseline rerun on an unchanged commit. Re-read research §0. — Verified 2026-12-03: git diff 9043ad692..HEAD touches only specs/r03-g03-04-*; VisualCore, VisualCoreRendering and ExperiencesRound03 unchanged; no baseline rerun
- [X] T-R03G0304-002 (lead) `Packages/ExperiencesRound03/Package.swift`: add the products and targets
  `PrismSymphonyScene` (path `PrismSymphony/Scene`; deps PrismSymphonyCore, VisualCoreScenes, VisualCoreMath) and
  `PrismSymphonyExperience` (path `PrismSymphony/Experience`; deps PrismSymphonyScene, PrismSymphonyCore,
  VisualCoreScenes, VisualCoreMath, VisualCoreRendering on iOS only), plus `PrismSymphonySceneTests` (path
  `PrismSymphony/SceneTests`) and `PrismSymphonyExperienceTests` (path `PrismSymphony/ExperienceTests`), in the shape
  of the Ripple Clockwork targets. Expected: `swift build --build-tests` succeeds on the host. Experience sources are
  wrapped in `#if os(iOS)`. — Verified 2026-12-03: Package.swift products and targets PrismSymphonyScene/Experience with their test targets; host build of the tests succeeded in host-scene-r5 (exit 0)

## Phase 2: Foundational (shared lifts and types)

- [X] T-R03G0304-003 [P] (agent A) `ProjectedCoverage.swift` per contracts/scene.md: `mask(_:viewProjection:size:)`
  with exactly the earlier tests' rule (pixel centres, edges included, either winding, rows top down, clip w ≤ 1e-9
  or doubled area ≤ 1e-12 skipped), `dilated(radius:)`, `eroded(radius:)`, `count`, `subscript`, and
  `ratios(lit:)`. Tests in `ProjectedCoverageTests.swift`: a hand-computed 8 × 8 triangle mask; both windings equal; a
  triangle behind the eye skipped; dilation and erosion of a single cell and of the border; ratios on hand masks
  (drawn 1 with an empty mask, stray 0 with no outside cells). `///` on every public declaration. — Verified 2026-12-03: ProjectedCoverage.swift and 9 host tests installed (subscript labels made explicit by the lead); host-coverage-r2 exit 0
- [X] T-R03G0304-004 [P] (agent B) `PartMeshDrawing.swift` per contracts/scene.md: renderers by key, `update`,
  `sync(_:)` (generation change forgets, more than 16 retired releases everything, new or changed mesh builds and
  retires the old one, vanished keys retired, a thrown build leaves built renderers held for the caller's release),
  `draw(colors:view:projection:fog:context:)` through one owned `DepthMeshPass`, `release()`, `renderer(for:)`,
  `gpuParts`, `partBuilds`, `failAfterBuildsForTesting`. Tests in `PartMeshDrawingTests.swift` (iOS, off screen
  through `RenderHost`): two small meshes build 2 renderers; an update of one mesh builds 1 more and keeps the other
  renderer identical; release gives 0 and the next draw rebuilds; the failure seam throws and `release()` leaves 0. — Verified 2026-12-03: PartMeshDrawing.swift and 4 simulator tests installed; part-drawing-27-r2 and part-drawing-26 exit 0 (4 tests each)
- [X] T-R03G0304-005 [P] (agent C) `Scene/PrismSymphonyScene.swift`: `PrismPartKind`, `PrismColorRole`,
  `PrismScenePart`, `PrismSceneDetail` (`table` rows of research D3: tier 0 (12, 12, 64, 8, 8), tier 1 (10, 10, 48,
  8, 8), tier 2 (8, 8, 40, 6, 6), tier 3 (6, 6, 32, 6, 6)), `PrismSymphonySceneError` (`reasonCode`
  "r3-g03.scene") and `PrismSceneSnapshot` (bounds centre and radius; digest computed on read), exactly per the
  contract. — Verified 2026-12-03: PrismSymphonyScene.swift types per contract; host-scene-r5 exit 0 (18 tests)

## Phase 3: User Story 1 — every level becomes a scene (P1)

Independent test: all 100 curriculum levels compile at start and target settings on tiers 0 … 3 with the right part
counts and layout.

- [X] T-R03G0304-006 [P] [US1] (agent D) Tests first in `SceneTests/PrismSymphonySceneTests.swift`:
  - `everyCurriculumLevelCompiles`: 800 scenes; 3 voices, P prisms, J rings and 1 link part iff the level lists
    pairs, kinds and indices in order (SC-001);
  - `layoutSidesHold`: for every curriculum level, every junction j and voice v, occurrences 1 … k_v lie left of
    X_j and the rest right of it; columns strictly increase (SC-004);
  - `voiceTubesPassEveryPrismCentre`: for the first level of each band, every prism centre of a voice is a tube
    centre point within 1e-9, and every tube point at a junction column lies within 1.35 of (X_j, 0, 0) (SC-004);
  - `oneIndexChangesOnePrism`: changing one adjustable prism's index changes only that prism's part (US1 AC3). — Verified 2026-12-03: everyCurriculumLevelCompiles, layoutSidesHold, voiceTubesPassEveryPrismCentre, oneIndexChangesOnePrism pass in host-scene-r5 (800 scenes)
- [X] T-R03G0304-007 [US1] (agent C) `Scene/PrismSceneLayout.swift` per research D1 and
  `Scene/PrismSymphonySceneCompiler.swift` `compile` per research D2: validation order tier, settings; voices as
  capped tubes through the fixed samples of a `CatmullRomSpline` of the wave control points; prisms as the turned
  outline, `MeshShapes.extrusion(caps: true)`, the (a, b, c) → (c, a, b) permutation of positions and normals, the
  translation, and the bridges, merged with `Mesh.merged`; rings as closed tubes; links as one merged part.
  Expected: T-006 passes. — Verified 2026-12-03: layout and compile per research D1/D2 with plan amendments I1 (keyed outline) and I3 (chained inset bridges, inset links, bent A-C links); host-scene-r5 exit 0

## Phase 4: User Story 2 — bounded geometry on every tier (P1)

Independent test: every scene's batch plan is within its tier's "Chromatic logic" budget; the fallback and refusal
are exercised with synthetic budgets.

- [X] T-R03G0304-008 [P] [US2] (agent D) Tests:
  - `everySceneFitsItsTier`: `vertexCount` and `drawCalls` ≤ `FamilyBudget.round3(.chromaticLogic, tier:)`; tier 3
    ≤ 60 % of tier 0 vertices per level; prints `PROBE tier3-ratio <max>` (SC-002);
  - `overBudgetStepsDown`: an internal budget just below the tier-0 count gives `detailTier` 1 with the same parts;
  - `tooSmallBudgetIsRefused`: a budget of 100 vertices gives `.budget` with reason code "r3-g03.scene". — Verified 2026-12-03: everySceneFitsItsTier (PROBE tier3-ratio 0.359), overBudgetStepsDown, tooSmallBudgetIsRefused pass in host-scene-r5
- [X] T-R03G0304-009 [US2] (agent C) In the compiler: `BatchPlanner.plan` with one opaque identity `DrawItem` per
  part; step down the rows until the plan fits; past row 3 throw `.budget(tier:vertices:)`; record `detailTier`,
  `vertexCount` and `drawCalls`. — Verified 2026-12-03: BatchPlanner fallback and .budget refusal; host-scene-r5 exit 0

## Phase 5: User Story 3 — well-formed meshes (P1)

Independent test: every part of the 800 scenes and the edge-case levels validates closed.

- [X] T-R03G0304-010 [P] [US3] (agent D) Tests: `everyPartIsClosed` over the 800 scenes (SC-003);
  `edgeCaseLevelsAreClosed` with the hand-built fixtures (no shared prism; a prism on all three paths giving 3
  polygons and 2 chained bridges (plan amendment I3); first junction at (0, 0, 0); two junctions sharing a voice position; 32 pairs; the largest
  shape); `polygonFacetCounts`: a fixed prism gives a triangle prism and an 11-transfer prism an 11-gon prism (US3
  AC2). — Verified 2026-12-03: everyPartIsClosed (9,232 parts), edgeCaseLevelsAreClosed (six levels), polygonFacetCounts pass in host-scene-r5
- [X] T-R03G0304-011 [US3] (agent C) In the compiler: validate each part with `requireClosed: true` and throw
  `.mesh(part:reason:)` on a problem. — Verified 2026-12-03: parts validated closed with .mesh(part:reason:); host-scene-r5 exit 0 after the I3 fix (host-scene r1-r4 failures recorded)

## Phase 6: User Story 4 — the same scene everywhere, separate from the truth (P1)

Independent test: 5 pinned digests on the host, equal on both simulators; fingerprints unchanged; cache equals compile.

- [X] T-R03G0304-012 [P] [US4] (agent D) Tests:
  - `digestsArePinned`: ps-001, ps-021, ps-041, ps-061 and ps-081 at the entry's `target`, tier 0; prints
    `PROBE scene-digest <id> <hex>`; the constants are "RECORD" until two host runs agree (SC-005);
  - `replayGivesOneDigestPerStep`: ps-021's turns applied one by one give an equal digest list on a second compile;
  - `compilingLeavesThePlayStateUnchanged`: a `PrismSymphonyPlay` state fingerprint before and after (SC-007);
  - `cacheEqualsCompileAndReuses`: `PrismSceneCache` snapshots equal `compile`; over 3 setting changes of one prism
    `levelBuilds == 1` per row and `prismBuilds` grows by 1 per change (FR-009);
  - `refusals`: tier −1, tier 4, too few indices, too many indices, an index past its list and a negative index each
    throw with "r3-g03.scene" (SC-007, ≥ 5);
  - `probeCompileTimeOfTheLargestLevel`: prints `PROBE scene-compile-ms` for the curriculum level with the most
    vertices at tier 0 (SC-008; printed only). — Verified 2026-12-03: digestsArePinned, replayGivesOneDigestPerStep, compilingLeavesThePlayStateUnchanged, cacheEqualsCompileAndReuses, refusals, probeCompileTimeOfTheLargestLevel pass in host-scene-r5
- [X] T-R03G0304-013 [US4] (agent C) `PrismSceneCache` (research D5), the digest per research D4, the snapshot's
  bounds (box midpoint, largest distance) and `camera(_:)` via `SphereFraming.authoredCamera(centre:radius:)`. — Verified 2026-12-03: PrismSceneCache, digest, bounds and camera; host-scene-r5 exit 0
- [X] T-R03G0304-014 (lead) Run `--name host-scene` twice, pin the 5 digests, and run `--name host-scene-r3` with them
  pinned; `--name host-coverage` for `ProjectedCoverageTests`. Expected: all pass, the scene class under 30 s. — Verified 2026-12-03: digests printed by host-scene-r4 pinned, host-scene-r5 agrees (exit 0, 18 tests in 16.0 s, sweep 13 s); host-coverage-r2 exit 0 (9 tests)

## Phase 7: User Story 5 — real stills, with shared helpers (P2)

Independent test: 5 stills per runtime meet the coverage bounds; failure, release and rebuild paths; the adopters'
still tests unchanged.

- [X] T-R03G0304-015 [P] [US5] (agent E) `ExperienceTests/PrismSymphonyStillTests.swift` (iOS only):
  `stillsMatchTheCPUCoverage` (the 5 levels at 256 × 256 through `RenderHost.renderOffscreen`; the reference is
  `ProjectedCoverage.mask` of the snapshot's meshes with the camera's `projection(aspect: 1) · view()`; drawn ≥ 0.95,
  stray ≤ 0.02; `PROBE still <id> <runtime> sha256=<hex>`; PNGs under `VC_WRITE_STILLS`) (SC-006);
  `releaseAndRebuild` (release, memory warning, `RenderHost.recreateContext()`); `updateRebuildsOnlyChangedParts`
  (one prism's index); `failureDrawsNothingPartial`. — Verified 2026-12-03: PrismSymphonyStillTests (4 tests) pass in sim-27-r3 and sim-26-r3; 5 stills drawn 1.0, stray 0.0, PNG sha256 equal on iOS 27.2 and 26.5
- [X] T-R03G0304-016 [US5] (agent E) `Experience/PrismSymphonyGeometryDrawing.swift`, a `RenderScene` per the
  contract over `PartMeshDrawing<PrismPartKey>` with the colour roles of clarification 4; clear black; the failure
  seams (internal); memory warning observed from `setup` to `teardown`. — Verified 2026-12-03: PrismSymphonyGeometryDrawing over PartMeshDrawing<PrismPartKey>; release/rebuild, update and failure tests pass in sim-27-r3 and sim-26-r3
- [X] T-R03G0304-017 [P] [US5] (agent F) Ripple Clockwork adopts `PartMeshDrawing`: `RippleClockworkGeometryDrawing`
  and the part table of `RippleClockworkLitDrawing` delegate to it, keeping every public and internal member their
  tests use (`gpuParts`, `partBuilds`, `renderer(_:_:)`, `failSetupForTesting`, `failAfterBuildsForTesting`,
  `rendererBuilds`) and their behaviour. Expected: `RippleClockworkExperienceTests` pass unchanged on both
  simulators. — Verified 2026-12-03: RippleClockworkGeometryDrawing delegates to PartMeshDrawing; the lit table stays local (plan amendment I2); ripple-regression exit 0 (host, sim27, sim26, memory, stills, package PASS; golden stills byte-identical)
- [X] T-R03G0304-018 [P] [US5] (agent G) The still tests of Ripple Clockwork (`RippleClockworkStillTests`,
  `RippleClockworkLitStillTests`) and Harmonic Helix (`HarmonicHelixStillTests`) replace their private `edge`,
  `coverageMask`/`coverage`, `morph` and `dilate` with `ProjectedCoverage`. Expected: the same classes pass with the
  same probes on both simulators. — Verified 2026-12-03: Ripple (Still, LitStill, Guide, Input tests) and Helix still tests use ProjectedCoverage; ripple-regression and helix-regression exit 0 with every still unchanged
- [X] T-R03G0304-019 (lead) Run `--name sim-27` and `--name sim-26`: `scripts/xcodebuild_package.py --package
  Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test
  --only-testing PrismSymphonySceneTests PrismSymphonyExperienceTests RippleClockworkExperienceTests
  HarmonicHelixExperienceTests` (split by class if near 540 s); `--name part-drawing-27` and `part-drawing-26` for
  `PartMeshDrawingTests` in `VisualCoreRendering-Package`. Expected: digests equal to the host, the stills pass. Then
  write the 10 PNGs with `VC_WRITE_STILLS` and commit them under `docs/apps/prism-symphony/stills/{ios27,ios26}/`. — Verified 2026-12-03: sim-27-r3 and sim-26-r3 exit 0 (Prism scene 18 + experience 4 tests, digests equal to the host); Ripple and Helix by their regression scripts (plan amendment I4: presenter and memory suites need their own process; sim-27/26 r1-r2 failures recorded); part-drawing-27-r2 and part-drawing-26 exit 0; 10 PNGs under docs/apps/prism-symphony/stills
- [ ] T-R03G0304-020 [device] After ImplementationLock-100: frame time and memory of a band-5 scene on D1–D3 (device
  campaign evidence id to be assigned then). Not done in this gate.

## Phase 8: Polish

- [X] T-R03G0304-021 Run `--name ci-local -- swift test --package-path Packages/ExperiencesRound03` and
  `--name compile-time -- swift test -c release --package-path Packages/ExperiencesRound03 --filter
  PrismSymphonySceneTests.probeCompileTimeOfTheLargestLevel` (SC-008 under 50 ms in a release build). — Verified 2026-12-03: ci-local exit 0 (every ExperiencesRound03 host suite); compile-time exit 0: PROBE scene-compile-ms ps-095 9.262 (7,317 vertices) in a release build, under 50 ms (SC-008)
- [X] T-R03G0304-022 VisualCore and VisualCoreRendering changed: `--name visualcore-tests` (`swift test
  --package-path Packages/VisualCore --filter VisualCoreScenesTests`), `check_public_api.py --update` then a passing
  `--name public-api`, `check_documented_api.py` for the new sources, and the reference regression in two chunks:
  `--name reference-1` and `--name reference-2`. — Verified 2026-12-03: visualcore-tests exit 0 (VisualCoreScenesTests, 514 tests); check_public_api.py --update then public-api exit 0 (26 added); documented-api exit 0; reference-1 exit 0 (3/3) and reference-2 exit 0 (4/4)
- [X] T-R03G0304-023 Docs: the VisualCore and VisualCoreRendering READMEs name `ProjectedCoverage` and
  `PartMeshDrawing`; the README R03-G03 row and `docs/automatedtesting.md`; the Helix and Ripple package manifests
  rewritten (`check_package_manifest.py --write`) for their edited files; then `--name docs`. — Verified 2026-12-03: VisualCore README §Projected coverage, VisualCoreRendering README §Part mesh drawing, README R03-G03 row and date, docs/automatedtesting.md entry; Helix and Ripple manifests written in c450c5c29 (both PASS); docs exit 0 (504 dossiers, 0 problems)
- [X] T-R03G0304-024 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-03: script-tests exit 0, run alone (ledger tree unchanged)
- [X] T-R03G0304-025 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal,
  `build_catalog.py --check`, record. — Verified 2026-12-03: converge round 1 appended T-026 and T-027 (documents), implement completed them (bc2b01806), converge round 2 appended nothing

## Traceability

- **FR-R03G0304-001** (purity), **FR-R03G0304-010** (digest) and **FR-R03G0304-011** (truth untouched): T-007,
  T-012, T-013 and T-014.
- **FR-R03G0304-002 … 006** (layout, voices, prisms, rings, links): T-006 and T-007; edge cases in T-010.
- **FR-R03G0304-007** (tier budgets and fallback): T-008 and T-009.
- **FR-R03G0304-008** (closed parts): T-010 and T-011.
- **FR-R03G0304-009** (reuse): T-012 and T-013.
- **FR-R03G0304-011** (GPU ownership, shared part drawing, Ripple adoption): T-004, T-015, T-016 and T-017.
- **FR-R03G0304-012** (refusals; shared coverage and adoption): T-003, T-012, T-015 and T-018.
- **SC-R03G0304-001 … 008**: T-006, T-008, T-010, T-006, T-012, T-015/T-019, T-012 and T-021.

## Dependencies

- T-001 → T-002 → T-003, T-004, T-005 (shared lifts and types block every story).
- US1 (T-006, T-007) comes before US2, US3 and US4: they share the compiler file and agent C writes them in one pass.
- US5 needs US4's bounds and camera (T-013) and the lifts (T-003, T-004); T-017 and T-018 need only the lifts.
- The polish tasks come after all stories.

## Parallel execution

- Agents A … G draft at the same time against the contract, since their files are disjoint; agents E, F and G code
  against the lifts' contract while A and B write them.
- The lead runs the host passes while the simulator code is installed.

## Phase 9: Convergence

- [X] T-R03G0304-026 Correct `quickstart.md` steps 3–5 per plan amendment I4 and T-019 (contradicts): the Prism
  targets alone per runtime, Ripple and Helix through `ripple_clockwork_regression.py` and
  `harmonic_helix_regression.py`, `VisualCoreRenderingTests/PartMeshDrawingTests` as the test id, and
  `TEST_RUNNER_VC_WRITE_STILLS` for the PNGs. — Verified 2026-12-03: quickstart steps 3-5 now name the Prism-only runs, the two regression scripts, VisualCoreRenderingTests/PartMeshDrawingTests and TEST_RUNNER_VC_WRITE_STILLS, matching sim-27-r3, sim-26-r3, ripple-regression, helix-regression and part-drawing-27-r2
- [X] T-R03G0304-027 Align `contracts/scene.md` with the shipped shared API per FR-R03G0304-012 and research D8
  (partial): `subscript(x x: Int, y y: Int)`, and `PartMeshDrawing`'s `retiredCount`, `needsSync`,
  `markNeedsSync()` and `PartMeshInjectedFailure`. — Verified 2026-12-03: contracts/scene.md lists subscript(x x:, y y:), PartMeshInjectedFailure, retiredCount, needsSync and markNeedsSync, checked against ProjectedCoverage.swift and PartMeshDrawing.swift and the public-api baseline (public-api exit 0)

## Implementation strategy

The MVP is the two lifts and US1 + US2 + US3 (a valid, bounded scene for every level). US4 pins determinism, and US5
proves the picture through the GL path and moves both earlier games onto the shared helpers.
