# Tasks: R03-G06-04 — Gradient Locksmith: procedural geometry scene compiler

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/scene.md](contracts/scene.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G06-04 --name <check> -- <command>`, with
  relative paths only.
- **Commits:** commit after each task with explicit paths and no trailers; push every gate or about 30 minutes when
  `python3 scripts/prepush_scan.py` passes.
- **Order:** the probe (T-002) runs before the detail rows are fixed; tests are written before the code they prove;
  agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `SceneTests/GradientLocksmithSceneProbeTests.swift`,
    the API baseline, the package manifests, the READMEs, `docs/automatedtesting.md`, the stills under
    `docs/apps/gradient-locksmith/stills/`, the pinned digest constants after two agreeing host runs, every run and
    every commit.
  - Agent A drafts `VisualCoreScenes/SceneMeshBuild.swift`, `VisualCoreScenes/MeshOutline.swift`, the addition to
    `VisualCoreScenes/MeshPlacement.swift` and `VisualCoreScenesTests/SceneMeshBuildTests.swift`.
  - Agent B drafts `Scene/GradientLocksmithScene.swift` and `Scene/GradientLocksmithSceneCompiler.swift`.
  - Agent C drafts `SceneTests/GradientLocksmithSceneTests.swift`.
  - Agent D drafts `Experience/GradientLocksmithGeometryDrawing.swift` and
    `ExperienceTests/GradientLocksmithStillTests.swift`.
  - Agent E edits `HarmonicHelix/Scene/HarmonicHelixSceneCompiler.swift`,
    `RippleClockwork/Scene/RippleClockworkSceneCompiler.swift` and
    `PrismSymphony/Scene/PrismSymphonySceneCompiler.swift`.
  - Agent F edits `HarmonicArchipelago/Scene/HarmonicArchipelagoSceneCompiler.swift` and
    `ColorAlchemySpires/Scene/ColorAlchemySpiresSceneCompiler.swift`.
- **Fixtures:** the stored curriculum of R03-G06-03 (`GradientLocksmithCurriculum.json`, digest pinned there; no new
  seed); hand-built levels with literal wheels and pins for edge cases (2 wheels of 3 sectors with 1 pin; 6 wheels of
  12 sectors with 4 geared wheels (one driven over several rings), a fixed wheel other than the core and 60 pins;
  two pins on one seam at neighbouring spokes of 12); synthetic small budgets for the fallback. No random draw is
  used; every test is deterministic.
- **Tags:** [device] tasks wait for ImplementationLock-100. No [owner] task.
- **Paths:** `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/GradientLocksmith/`; the shared files under
  `Packages/VisualCore/Sources/VisualCoreScenes/` and `Packages/VisualCore/Tests/VisualCoreScenesTests/`.

## Phase 1: Setup

- [X] T-R03G0604-001 (lead) Baseline: VisualCore, VisualCoreRendering and ExperiencesRound03 are unchanged since the
  R03-G06-03 record (49cd8ad04) except spec documents; no baseline rerun on an unchanged commit. Then
  `Packages/ExperiencesRound03/Package.swift`: add the products and targets `GradientLocksmithScene` (path
  `GradientLocksmith/Scene`; deps GradientLocksmithCore, VisualCoreScenes, VisualCoreMath) and
  `GradientLocksmithExperience` (path `GradientLocksmith/Experience`; deps GradientLocksmithScene,
  GradientLocksmithCore, VisualCoreScenes, VisualCoreMath, VisualCoreRendering on iOS only), plus
  `GradientLocksmithSceneTests` (path `GradientLocksmith/SceneTests`) and `GradientLocksmithExperienceTests` (path
  `GradientLocksmith/ExperienceTests`), in the shape of the Color Alchemy Spires targets. Lesson of R03-G05-04 T-028: no
  comment-only module file; the targets are added together with their first real sources (the probe and the agents'
  drafts), so `swift build --build-tests` succeeds without placeholders. Proof: `git diff --stat 49cd8ad04 HEAD --
  Packages` empty before the edit; the build exit 0. — Verified 2026-12-05: Verified 2026-12-05: git diff --stat
  49cd8ad04 HEAD -- Packages empty before the edit; Package.swift has the four targets, added with their first real
  sources (no comment-only module file); the probe run built the package (exit 0).
- [X] T-R03G0604-002 (lead) Probe first (research D6): `SceneTests/GradientLocksmithSceneProbeTests.swift` builds the
  largest shape (6 wheels × 12 sectors: wheel 0 fixed, wheel 1 free, wheels 2 … 5 geared; 60 pegs; hub) from the shared
  shapes (`Mesh.extrusion` of the annular sector, `Mesh.sphere`, `Mesh.tube`, `Mesh.revolution`) with each detail row of
  clarification 4 and prints `PROBE scene-vertices <row> <count>`. Expected: row 0 below 39,321 and the counts falling
  strictly from row 0 to row 3; otherwise lower only the arc, tube, revolution and sphere columns and record it in
  research D6. Run `--name probe`. — Verified 2026-12-05: Verified 2026-12-05: probe exit 0: PROBE scene-vertices 13,098
  / 10,602 / 8,242 / 5,898 for rows 0 … 3 (row 0 below 39,321, strictly falling); the rows of clarification 4 stand.

## Phase 2: Foundational (shared lifts and types)

- [X] T-R03G0604-003 [P] (agent A) The three lifted helpers per research D10 and the contract:
  - `SceneMeshBuild.swift`: `SceneMeshFailure` (`static func mesh(part: String, reason: String) -> Self`),
    `SceneMeshBuild.meshed(_:as:_:)` (a `MeshError` → `.mesh(part: name, reason: error.summary)`) and
    `closed(_:as:_:)` (meshed, then `validate(requireClosed: true)`; invalid → `.mesh(part: name, reason:
    report.firstLine)`), exactly the bodies of the five private copies so texts stay byte-identical;
  - `MeshOutline.swift`: `MeshOutline.annularSector(inner:outer:from:to:steps:)`: n + 1 outer points at
    `from + (to − from) k ÷ n`, then n + 1 inner points from `to` back to `from`; throws `.invalidInput` unless the
    radii are finite with 0 ≤ inner < outer, `from` and `to` finite with 0 < to − from ≤ 2π, and steps ≥ 1;
  - `MeshPlacement.swift`: `Mesh.flatPrism(outline:depth:centre:budget:)` = `Mesh.extrusion(outline:, depth:, caps:
    true, budget:)` then `laidFlat()` then `translated(by: centre)` (Spires' `prism` body). Tests in
    `SceneMeshBuildTests.swift`: a test failure enum adopting the protocol by its case; `meshed` maps a budget error to
    its summary; `closed` refuses an open mesh with the report's first line and passes a sphere; the sector's point
    count, its first and last points, counter-clockwise order (positive area), every point at its radius within 1e-12,
    and each refusal; `flatPrism` of a sector validates closed with bottom at centre.y − depth ÷ 2 and equals extrusion
    + laidFlat + translated bit for bit. `///` on every public declaration. Run `--name host-build`. — Verified
    2026-12-05: Verified 2026-12-05: host-build exit 0, 6 SceneMeshBuildTests (meshed, closed, annularSector layout, pie
    slice and refusals, flatPrism equal to the three steps); both runtimes in T-019.
- [X] T-R03G0604-004 [P] (agent B) `Scene/GradientLocksmithScene.swift`: `LockPartKind` (wheel, belt, pins, hub),
  `LockColorRole`, `LockPinRecord` {pin, seam, spoke, delta, holds}, `LockScenePart` {kind, index, role, mesh, hues
  ("HueStep.rawValue per spoke; wheels only")}, `LockSceneDetail` (`table` rows of clarification 4: tier 0 (8, 12, 12,
  8), tier 1 (6, 10, 10, 6), tier 2 (4, 8, 8, 5), tier 3 (2, 6, 6, 4), or the probe's corrected rows),
  `GradientLocksmithSceneError` (`reasonCode` "r3-g06.scene"; cases `.tier`, `.offsets(wheel:reason:)`,
  `.budget(tier:vertices:)`, `.mesh(part:reason:)`; conforms to `SceneMeshFailure`) and `LockSceneSnapshot` (pins,
  bounds centre and radius; digest computed on read), exactly per the contract. Run `--name host-scene` with T-005. —
  Verified 2026-12-05: Verified 2026-12-05: the types per the contract (the error enum conforms to SceneMeshFailure in
  its declaration); host-scene-r3 exit 0 (18 tests, digests pinned).

## Phase 3: User Story 1 — every level becomes a scene (P1)

Independent test: all 100 curriculum levels compile at start and target offsets on tiers 0 … 3 with the right part,
block, tooth, handle, belt and peg counts.

- [X] T-R03G0604-005 [P] [US1] (agent C) Tests first in `SceneTests/GradientLocksmithSceneTests.swift`:
  - `everyCurriculumLevelCompiles`: 800 scenes; W wheel parts (core outward), one belt per geared wheel in wheel
    order (index = the geared wheel), one pins part, one hub part (SC-001);
  - `worldMappingIsExact`: `innerRadius(wheel:)` 0.50 + 0.60 w, `seamRadius` 1.05 + 0.60 s, `spokeAngle` 2π p ÷ S;
    every block's centroid lies at its spoke's angle (x = r sin θ, z = −r cos θ) and between its radii within 1e-9
    (FR-002, FR-003, SC-004);
  - `aTurnMovesBlocksByWholeSpokes`: sector j at offset r sits at spoke (j + r) mod S; a turn by one moves every
    block of the wheel to the next spoke and no block to a fraction (counterexample 1);
  - `kindsHaveTheirShapes`: heights 0.10, 0.18, 0.14 by kind; a free wheel has exactly one handle at sector 0's
    spoke; a geared wheel has S teeth on its top; a fixed wheel neither (FR-004, counterexample 2);
  - `beltsShowTheSignAndTouchNothing`: two bars per belt at angle π/4 + k π/2; +1 both at y 0.48, −1 one at 0.48 and
    one at 0.60; every belt vertex above y 0.44 and every other part below y 0.39 (FR-005, counterexample 3);
  - `pegsSitInTheSeams`: one peg per pin in level order at the seam's centre radius and the spoke's angle; the stem
    inside the seam (FR-006);
  - `recordsEqualTheLock`: at start and target offsets of every level, `hues[p] == shown(…, wheel: w, spoke:
    p).rawValue` and `pins[i].holds == judge(…).pins[i].holds` (SC-004). — Verified 2026-12-05: Verified 2026-12-05: the
    US1 tests in GradientLocksmithSceneTests (800 scenes, mapping, whole-spoke turns over 22 turned wheels, kinds,
    belts, pegs, records); host-scene-r3 exit 0 (18 tests, digests pinned). Implement-log I1: two checks of the draft
    were wrong, not the compiler — a wide wedge's vertex centroid lies inside its inner arc (bearing and height checked,
    radii per vertex), and a free wheel's handle sphere is matched by its top pole, not by vertex rotation.
- [X] T-R03G0604-006 [US1] (agent B) `Scene/GradientLocksmithSceneCompiler.swift` `compile` per research D1 … D5:
  validation order of D8; wheel = blocks (`MeshOutline.annularSector` of 0.90 of the sector about spoke (j + r_w) mod S,
  `Mesh.flatPrism` to the kind's height) merged with the handle (free: sphere r 0.10 at the mid radius, y 0.28, sector
  0's spoke) or the teeth (geared: sectors a_w + 0.38 … a_w + 0.48, 0.30 of the sector, y 0.14 … 0.20); belts per D4;
  pins per D5 (revolution of the peg profile, merged in level order); hub sphere r 0.30 at (0, 0.30, 0); records from
  `shown` and `judge`; every part through `SceneMeshBuild.closed`. Expected: T-005 passes. — Verified 2026-12-05:
  Verified 2026-12-05: compile per research D1 … D5 through SceneMeshBuild.closed; host-scene-r3 exit 0 (18 tests,
  digests pinned); the 800-scene sweep takes 15.0 s.

## Phase 4: User Story 2 — bounded geometry on every tier (P1)

Independent test: every scene's batch plan is within its tier's "Chromatic logic" budget; the fallback and refusal
are exercised with synthetic budgets.

- [X] T-R03G0604-007 [P] [US2] (agent C) Tests:
  - `everySceneFitsItsTier`: `vertexCount` and `drawCalls` ≤ `try FamilyBudget.round3(.chromaticLogic, tier:)`; for
    every level tier-3 vertices strictly fewer than tier 0 with the same block, tooth, handle, belt and peg counts;
    prints `PROBE tier3-ratio <max>` (SC-002);
  - `overBudgetStepsDown`: an internal budget just below the tier-0 count gives `detailTier` 1 with the same parts
    and records;
  - `tooSmallBudgetIsRefused`: a budget of 100 vertices gives `.budget` with reason code "r3-g06.scene". — Verified
    2026-12-05: Verified 2026-12-05: PROBE tier3-ratio 0.384; step-down and the 100-vertex refusal; host-scene-r3 exit 0
    (18 tests, digests pinned).
- [X] T-R03G0604-008 [US2] (agent B) In the compiler: `BatchPlanner.plan` with one opaque identity `DrawItem` per part;
  step down the rows until the plan fits; past row 3 throw `.budget(tier:vertices:)`; record `detailTier`, `vertexCount`
  and `drawCalls`; plan errors through `BatchPlanError.summary`. — Verified 2026-12-05: Verified 2026-12-05:
  BatchPlanner step-down and .budget refusal; host-scene-r3 exit 0 (18 tests, digests pinned).

## Phase 5: User Story 3 — well-formed meshes (P1)

Independent test: every part of the 800 scenes and of the edge-case levels validates closed.

- [X] T-R03G0604-009 [P] [US3] (agent C) Tests: `everyPartIsClosed` over the 800 scenes (SC-003);
  `edgeCaseLevelsAreClosed` with the hand-built fixtures (the smallest lock: 4 parts; the largest: 12 parts, 72 blocks,
  48 teeth, 60 pegs, within tier 3; a chain driver over several rings with its belt above them; a fixed wheel other than
  the core drawn low without handle or teeth; neighbouring pegs on one seam apart). — Verified 2026-12-05: Verified
  2026-12-05: 5,376 closed parts over the 800 scenes and the three edge levels (largest: 12 parts, 72 blocks, 48 teeth,
  60 pegs; tier 3 at 5,898 vertices); host-scene-r3 exit 0 (18 tests, digests pinned).
- [X] T-R03G0604-010 [US3] (agent B) In the compiler: part names "wheel w", "belt w", "pins 0", "hub 0" in
  `.mesh(part:reason:)` through `SceneMeshBuild.closed`; a throw from `MeshOutline` reported the same way. — Verified
  2026-12-05: Verified 2026-12-05: part names wheel w, belt w, pins 0, hub 0 through SceneMeshBuild.closed;
  host-scene-r3 exit 0 (18 tests, digests pinned).

## Phase 6: User Story 4 — the same scene everywhere, separate from the truth (P1)

Independent test: 5 pinned digests on the host, equal on both simulators; play fingerprint unchanged; cache equals
compile; refusals.

- [X] T-R03G0604-011 [P] [US4] (agent C) Tests:
  - `digestsArePinned`: gl-001, gl-021, gl-041, gl-061 and gl-081 at their target offsets, tier 0; prints
    `PROBE scene-digest <id> <hex>`; the constants are "RECORD" until two host runs agree (SC-005);
  - `replayGivesOneDigestPerStep`: gl-021's stored `entry.turns` (`[LockMove]`) applied one by one with
    `GradientLocksmithPuzzle.apply` give an equal digest list on a second compile;
  - `compilingLeavesThePlayStateUnchanged`: `GradientLocksmithState.fingerprint` before and after (SC-007);
  - `cacheEqualsCompileAndReuses`: `LockSceneCache` snapshots equal `compile`; over 3 offsets changes the level parts
    are built once per row and only (wheel, offset) rings not yet cached are built (FR-009);
  - `refusals`: tier −1, tier 4, a wrong offsets count, an offset of S, a negative offset, a non-zero fixed wheel and
    an unreachable geared offset each throw with "r3-g06.scene" in the order of research D8 (SC-007, ≥ 5);
  - `probeCompileTimeOfTheLargestLevel`: prints `PROBE scene-compile-ms` for gl-082 at tier 0 (SC-008; printed only). —
    Verified 2026-12-05: Verified 2026-12-05: digests pinned, replay (3 steps), fingerprint unchanged, cache (gl-021:
    levelBuilds 4, wheelBuilds 15), 14 refusals in the D8 order; PROBE scene-compile-ms 400.6 for gl-082 in debug under
    the parallel sweep (release in T-021); host-scene-r3 exit 0 (18 tests, digests pinned).
- [X] T-R03G0604-012 [US4] (agent B) `LockSceneCache` (research D9), the digest per research D7, the snapshot's bounds
  via `MeshBounds.sphere(enclosing:)` and `camera(_:)` via `SphereFraming.authoredCamera(centre:radius:)`. — Verified
  2026-12-05: Verified 2026-12-05: LockSceneCache, digest of D7, bounds and camera; host-scene-r3 exit 0 (18 tests,
  digests pinned).
- [X] T-R03G0604-013 (lead) Run `--name host-scene` twice, pin the 5 digests, and run `--name host-scene-r3` with them
  pinned. Expected: all pass, each class under 30 s (research D12; split by band otherwise). — Verified 2026-12-05:
  Verified 2026-12-05: host-scene-2 and host-scene-3 (after the two test fixes of I1) agreed with host-scene on the 5
  digests; pinned; host-scene-r3 exit 0 in 15.2 s.

## Phase 7: Lifted-helper adoption (shared reuse and the duplicate rule)

Independent test: the five earlier compilers forward to the shared helpers with their pinned scene digests and
refusal texts unchanged.

- [X] T-R03G0604-014 [P] (agent E) In the Harmonic Helix, Ripple Clockwork and Prism Symphony scene compilers:
  `built(_:_:)` becomes a one-line forward to `SceneMeshBuild.closed(name, as: <Game>SceneError.self, make)`, and each
  game's scene error gains `extension <Game>SceneError: SceneMeshFailure {}` (in the compiler file). No other change. —
  Verified 2026-12-05: Verified 2026-12-05: HarmonicHelix, RippleClockwork and PrismSymphony built forward to
  SceneMeshBuild.closed with SceneMeshFailure conformances; each describe(MeshError) was already error.summary;
  host-adopt exit 0.
- [X] T-R03G0604-015 [P] (agent F) In the Harmonic Archipelago and Color Alchemy Spires scene compilers: `built` and
  `meshed` forward to `SceneMeshBuild.closed`/`meshed`, Spires' `prism` to `Mesh.flatPrism(outline:depth:centre:)`, and
  the conformances as in T-014. No other change. — Verified 2026-12-05: Verified 2026-12-05: HarmonicArchipelago and
  ColorAlchemySpires meshed/built forward to SceneMeshBuild, Spires prism to Mesh.flatPrism; host-adopt exit 0.
- [X] T-R03G0604-016 (lead) Run `--name host-adopt` (the five games' scene tests on the host, digests pinned and
  unchanged) and `--name manifest-g01` … `manifest-g05` (`check_package_manifest.py --experience <id> --write` then the
  check; the rewritten manifests committed with the forwards). — Verified 2026-12-05: Verified 2026-12-05: host-adopt
  exit 0 (the five games' scene tests, 566 tests, pinned digests and refusal texts unchanged); manifest-g01 … g05 exit 0
  after --write.

## Phase 8: User Story 5 — real stills from the GL renderer (P2)

Independent test: 5 stills per runtime meet the coverage bounds; failure, release and rebuild paths hold.

- [X] T-R03G0604-017 [P] [US5] (agent D) `ExperienceTests/GradientLocksmithStillTests.swift` (iOS only):
  `stillsMatchTheCPUCoverage` (gl-001, gl-021, gl-041, gl-061, gl-081 at start offsets, 256 × 256 through
  `RenderHost.renderOffscreen`; the reference is `ProjectedCoverage.mask` of the snapshot's meshes with the camera's
  `projection(aspect: 1) · view()`; drawn ≥ 0.95, stray ≤ 0.02; `PROBE still <id> <runtime> sha256=<hex>`; PNGs under
  `VC_WRITE_STILLS`) (SC-006); `releaseAndRebuild` (release, memory warning, `RenderHost.recreateContext()`);
  `updateRebuildsOnlyChangedParts` (one free wheel turned); `failureDrawsNothingPartial`. — Verified 2026-12-05:
  2026-12-05: sim-27 and sim-26 exit 0 (.autonomy/migration/checks/R03-G06-04.sim-27.json, .sim-26.json):
  GradientLocksmithStillTests 4 tests passed on both runtimes; 5 stills drawn 1.0, stray 0.0; still sha256 identical on
  27.2 and 26.5
- [X] T-R03G0604-018 [US5] (agent D) `Experience/GradientLocksmithGeometryDrawing.swift`, a `RenderScene` per the
  contract over `PartMeshDrawing<LockPartKey>` (an internal key of part kind and index) with the colour roles of
  clarification 5; clear black; the failure seams (internal); memory warning observed from `setup` to `teardown`. —
  Verified 2026-12-05: 2026-12-05: sim-27/sim-26 exit 0: every part drawn (gpuParts == parts), failureReason nil,
  releaseAndRebuild and failureDrawsNothingPartial passed on both runtimes
- [X] T-R03G0604-019 (lead) Run `--name sim-27` and `--name sim-26` (`--only-testing GradientLocksmithSceneTests
  GradientLocksmithExperienceTests`, the experience class in its own process if needed) and `--name scenes-27`,
  `scenes-26` for `VisualCoreScenesTests` in the VisualCore package scheme. Expected: digests equal to the host, the
  stills pass. Then write the 10 PNGs with `TEST_RUNNER_VC_WRITE_STILLS` and commit them under
  `docs/apps/gradient-locksmith/stills/{ios27,ios26}/`. — Verified 2026-12-05: 2026-12-05: sim-27, sim-26 exit 0 (19
  scene tests + 4 still tests each; 5 digests equal to the host); scenes-27, scenes-26 exit 0 (VisualCoreScenesTests 603
  tests); stills-27, stills-26 exit 0, 10 PNGs in docs/apps/gradient-locksmith/stills/{ios27,ios26}/ with SHA-256 equal
  to the PROBE lines and equal across runtimes
- [ ] T-R03G0604-020 [device] After ImplementationLock-100: frame time and memory of the gl-082 scene on D1–D3
  (device campaign evidence id to be assigned then). Not done in this gate.

## Phase 9: Polish

- [X] T-R03G0604-021 Run `--name ci-local -- swift test --package-path Packages/ExperiencesRound03` and `--name
  compile-time -- swift test -c release --package-path Packages/ExperiencesRound03 --filter
  GradientLocksmithSceneTests.probeCompileTimeOfTheLargestLevel` (SC-008 under 50 ms in a release build). — Verified
  2026-12-05: 2026-12-05: ci-local-a exit 0 (HarmonicHelix|RippleClockwork|PrismSymphony, 450 s) and ci-local-b exit 0
  (HarmonicArchipelago|ColorAlchemySpires|GradientLocksmith, 127 s), split by game below the 540 s limit; compile-time
  exit 0: gl-082 compiles in 11.4 ms in a release build (SC-008, under 50 ms)
- [X] T-R03G0604-022 VisualCore changed: `--name baseline-host` (`swift test --package-path Packages/VisualCore`),
  `check_public_api.py --update` then a passing `--name api`, `--name documented-api-scenes` for the new sources and
  `documented-api-gl` for the game's sources, and the reference regression in two chunks: `--name reference-1` and
  `--name reference-2`. — Verified 2026-12-05: 2026-12-05: after the convergence lift: baseline-host-2 exit 0 (swift
  test VisualCore), api-2, documented-api-scenes-2, documented-api-gl-2 exit 0 (5867 declarations, 0 undocumented),
  reference-1-c1 and reference-2-c1 exit 0 (seven-step ProjectM reference regression in two chunks); first pass
  baseline-host, reference-1, reference-2 also exit 0
- [X] T-R03G0604-023 Docs: the VisualCore README names the three lifted helpers; the README R03-G06 row and package
  table; `docs/automatedtesting.md`; then `--name docs`. — Verified 2026-12-05: 2026-12-05: VisualCore README paragraph
  (SceneMeshBuild, SceneMeshFailure, MeshOutline.annularSector, Mesh.flatPrism); README R03-G06 row and package table;
  docs/automatedtesting.md entry; docs exit 0 (.autonomy/migration/checks/R03-G06-04.docs.json)
- [X] T-R03G0604-024 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-05: 2026-12-05:
  script-tests exit 0, run alone (.autonomy/migration/checks/R03-G06-04.script-tests.json)
- [X] T-R03G0604-025 After the push, confirm with `gh run list` that a `ci` run including GradientLocksmithScene and
  GradientLocksmithExperience passes, and record the `round03-host-tests` job duration against its 45-minute limit in
  research.md §D12 (split the job if it is above 80 %); never wait idle for it. — Verified 2026-12-05: 2026-12-05: ci
  run 47573923455 (9f23ef548, with GradientLocksmithScene and GradientLocksmithExperience) completed success;
  round03-host-tests 30 min 58 s, 69 % of 45 min, recorded in research.md D12; no split
- [X] T-R03G0604-026 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then `build_catalog.py
  --check` (`--name catalog`, last), seal and record. — Verified 2026-12-05: 2026-12-05: converge 1 appended
  T-027..T-029 (implemented); converge 2 appended nothing (converged); catalog check last
  (.autonomy/migration/checks/R03-G06-04.catalog.json)

## Traceability

- **FR-R03G0604-001** (purity), **FR-R03G0604-010** (digest) and **FR-R03G0604-011** (truth untouched): T-006,
  T-011, T-012 and T-013.
- **FR-R03G0604-002 … 006** (mapping, blocks, kinds, belts, pegs): T-005 and T-006; edge cases in T-009.
- **FR-R03G0604-007** (tier budgets and fallback): T-002, T-007 and T-008.
- **FR-R03G0604-008** (closed parts): T-009 and T-010.
- **FR-R03G0604-009** (reuse): T-011 and T-012.
- **FR-R03G0604-011** (GPU ownership, shared part drawing and coverage): T-017, T-018 and T-019.
- **FR-R03G0604-012** (refusals): T-011.
- **Lifted helpers** (clarification 5; §Rejection as a duplicate): T-003, T-014, T-015, T-016 and T-022.
- **SC-R03G0604-001 … 008**: T-005, T-007, T-009, T-005, T-011/T-019, T-017/T-019, T-011 and T-021.

## Dependencies

- T-001 → T-002 (the probe fixes the rows) → T-003, T-004.
- T-003 blocks T-006 (`SceneMeshBuild`, `MeshOutline`, `flatPrism`) and T-014, T-015.
- US1 (T-005, T-006) comes before US2, US3 and US4: they share the compiler file and agent B writes them in one pass.
- US5 needs US4's bounds and camera (T-012).
- The polish tasks come after all stories; T-025 runs while other work continues.

## Parallel execution

- Agents A … F draft at the same time against the contract, since their files are disjoint.
- The lead runs the probe and the host passes while the simulator code is installed.

## Implementation strategy

The MVP is the lifted helpers and US1 + US2 + US3 (a valid, bounded scene for every level). US4 pins determinism,
the adoption proves the lifts byte-identical, and US5 proves the picture through the GL path.

## Phase 10: Convergence

- [X] T-R03G0604-027 Lift the detail-row fallback that six scene compilers copy (one opaque identity-model `DrawItem`
  per part, `BatchPlanner.plan`, step to the next row while `.overBudget`, the vertex sum on the last row, any other
  plan error as `.mesh(part: "scene", reason: summary)`, then `MeshBounds.sphere(enclosing:)`) into VisualCoreScenes as
  one documented helper with a game-supplied budget refusal (a `SceneMeshFailure` refinement), with its own tests; adopt
  it in Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago, Color Alchemy Spires and Gradient
  Locksmith with every pinned digest and refusal text unchanged (`host-adopt-2`, `host-scene-r4`), rewrite the five
  earlier package manifests, update the API baseline, README and testing doc, per Constitution XIII / CLAUDE.md rule 13
  and clarification 5 (round-three copy check) (partial) — Verified 2026-12-05: 2026-12-05: SceneRowPlan.firstFitting +
  SceneBudgetFailure in VisualCoreScenes, host-rowplan-2 exit 0 (5 tests; host-rowplan exit 1 was the typed-throws test
  closures, fixed); adopted by all six compilers, host-adopt-2 exit 0 (the six SceneTests suites, pinned digests and
  refusal texts unchanged); manifest-2-g01..g05 exit 0; API baseline 5867 declarations, 0 undocumented; VisualCore
  README and testing doc
- [X] T-R03G0604-028 Remove the one-line `describe(_: MeshError)` and `describe(_: BatchPlanError)` forwarders of
  Harmonic Helix, Ripple Clockwork, Prism Symphony and Harmonic Archipelago (two of them no longer called) and call the
  shared `summary` directly, per plan §Lifted helpers (unrequested) — Verified 2026-12-05: 2026-12-05: the
  describe(MeshError)/describe(BatchPlanError) forwarders of Helix, Ripple, Prism and Archipelago removed, callers use
  summary; host-build-2 and host-adopt-2 exit 0
- [X] T-R03G0604-029 Correct the belt clearance wording in spec.md FR-R03G0604-005 and research.md D5: the hub (sphere
  of radius 0.30 at y 0.30, top 0.60) rises above 0.38 but stays within 0.30 of the axis, while every belt runs at least
  0.75 − 0.035 from it, so no belt meets it; record the amendment in plan.md §Analysis amendments, per FR-R03G0604-005
  (contradicts) — Verified 2026-12-05: 2026-12-05: spec FR-R03G0604-005 and research D5 corrected (hub top 0.60 within
  0.30 of the axis, belts from mid radius >= 0.75); amendment A4 in plan.md §Analysis amendments
