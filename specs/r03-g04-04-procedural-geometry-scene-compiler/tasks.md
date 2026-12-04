# Tasks: R03-G04-04 — Harmonic Archipelago: procedural geometry scene compiler

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/scene.md](contracts/scene.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G04-04 --name <check> -- <command>`, with
  relative paths only.
- **Commits:** commit after each task with explicit paths and no trailers; push every gate or about 30 minutes when
  `python3 scripts/prepush_scan.py` passes.
- **Order:** write the tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, the API baseline, the READMEs,
    `docs/automatedtesting.md`, the stills under `docs/apps/harmonic-archipelago/stills/`, the pinned digest
    constants after two agreeing host runs, every run and every commit.
  - Agent A drafts `VisualCoreScenes/MeshShapes+Strip.swift` and `VisualCoreScenesTests/MeshShapesStripTests.swift`.
  - Agent B drafts `Scene/HarmonicArchipelagoScene.swift` and `Scene/HarmonicArchipelagoSceneCompiler.swift`.
  - Agent C drafts `SceneTests/HarmonicArchipelagoSceneTests.swift`.
  - Agent D drafts `Experience/HarmonicArchipelagoGeometryDrawing.swift` and
    `ExperienceTests/HarmonicArchipelagoStillTests.swift`.
- **Fixtures:** the stored curriculum of R03-G04-03 (`HarmonicArchipelagoCurriculum.json`, generated from the fixed
  seed 4841524d41524348; no new seed); hand-built levels with fixed numbers for edge cases (no stones and no volumes;
  a = b and a ≠ b volumes; a one-step island; a large negative lift; crossing bridges in plan view; the largest shape
  of 8 islands, 8 bridges of 32 segments, 24 stones and 16 volumes); synthetic small budgets for the fallback. No
  random draw is used.
- **Tags:** [device] tasks wait for ImplementationLock-100. No [owner] task.
- **Paths:** `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/HarmonicArchipelago/`; the shared files under
  `Packages/VisualCore/Sources/VisualCoreScenes/` and `Packages/VisualCore/Tests/VisualCoreScenesTests/`.

## Phase 1: Setup

- [X] T-R03G0404-001 Baseline: VisualCore, VisualCoreRendering and ExperiencesRound03 are unchanged since the
  R03-G04-03 record (d4cc51f93) except spec documents; no baseline rerun on an unchanged commit. Re-read research §0. —
  Verified 2026-12-04: `git diff --stat d4cc51f93 HEAD -- Packages` is empty at 496183766.
- [X] T-R03G0404-002 (lead) `Packages/ExperiencesRound03/Package.swift`: add the products and targets
  `HarmonicArchipelagoScene` (path `HarmonicArchipelago/Scene`; deps HarmonicArchipelagoCore, VisualCoreScenes,
  VisualCoreMath) and `HarmonicArchipelagoExperience` (path `HarmonicArchipelago/Experience`; deps
  HarmonicArchipelagoScene, HarmonicArchipelagoCore, VisualCoreScenes, VisualCoreMath, VisualCoreRendering on iOS
  only), plus `HarmonicArchipelagoSceneTests` and `HarmonicArchipelagoExperienceTests`, in the shape of the Prism
  Symphony targets. Expected: `swift build --build-tests` succeeds on the host; experience sources are wrapped in
  `#if os(iOS)`. — Verified 2026-12-04: `swift build --build-tests` of ExperiencesRound03 succeeds with the four targets
  (implement-log I1).

## Phase 2: Foundational (shared lift and types)

- [X] T-R03G0404-003 [P] (agent A) `MeshShapes+Strip.swift` per research D8 and the contract: consecutive repeats
  dropped; central-difference tangents; side = normalize(T × up), normal = side × T; `sides` clamped to 4 … 256;
  elliptical section of `width` and `thickness`; fans at both ends with `caps`; `.invalidInput` for fewer than 2
  distinct points, a non-finite point, width or thickness ≤ 0, a zero `up` or |T × up| < 1e-9; `.budget` past
  `budget`. Tests in `MeshShapesStripTests.swift`: a 3-point path with caps validates closed; every ring's centroid
  equals its path point within 1e-9; the section's widest axis is perpendicular to `up` and its normal at θ = π ÷ 2
  points along +up for a level path; vertex count (points × sides + caps); each refusal; two builds are equal.
  `///` on every public declaration. — Verified 2026-12-04:
  host-strip exit 0, 9 tests (`Mesh.strip`, implement-log I2–I4); both runtimes in T-016.
- [X] T-R03G0404-004 [P] (agent B) `Scene/HarmonicArchipelagoScene.swift`: `ArchipelagoPartKind`,
  `ArchipelagoColorRole`, `ArchipelagoScenePart`, `ArchipelagoSceneDetail` (`table` rows of research D3: tier 0
  (32, 12, 6), tier 1 (24, 10, 5), tier 2 (20, 8, 4), tier 3 (16, 6, 3)), `HarmonicArchipelagoSceneError`
  (`reasonCode` "r3-g04.scene") and `ArchipelagoSceneSnapshot` (bounds centre and radius; digest computed on read),
  exactly per the contract. — Verified 2026-12-04: the types per the contract; host-scene-r3 exit 0.

## Phase 3: User Story 1 — every level becomes a scene (P1)

Independent test: all 100 curriculum levels compile at start and target settings on tiers 0 … 3 with the right part
counts, and membranes pass through every walkway sample.

- [X] T-R03G0404-005 [P] [US1] (agent C) Tests first in `SceneTests/HarmonicArchipelagoSceneTests.swift`:
  - `everyCurriculumLevelCompiles`: 800 scenes; N island parts, B membranes, one stone part per bridge with stones
    and 1 storm part iff volumes exist, kinds and indices in order (SC-001);
  - `membranesPassEveryWalkwaySample`: at start and target settings of every level, and at ticks 0 … 6 of the band-5
    levels, each membrane ring centre equals the field's walkway sample in world units within 1e-9 (SC-004);
  - `worldMappingIsExact`: `world((4u, 0, 0)) == (4, 0, 0)`, `world((0, 0, u)) == (0, 1, 0)`,
    `world((0, u, 0)) == (0, 0, −1)` (FR-002);
  - `crownShowsModeAndStep`: an island of mode number m has a crown of 2 (m + 2) outline vertices, vertex 0 at
    radius 0.52 when steps > 1 and 0.42 otherwise (analyze A1, A2); turning the step by one changes only that
    island's part and the membranes of its bridges (US1 AC3, FR-003). — Verified 2026-12-04: 15 tests in
  HarmonicArchipelagoSceneTests; host-scene-2 and host-scene-r3 exit 0 (membrane deviation 3.6e-15).
- [X] T-R03G0404-006 [US1] (agent B) `Scene/HarmonicArchipelagoSceneCompiler.swift` `compile` per research D1, D2:
  validation order tier, tick, settings; islands as the revolution rock merged with the extruded star crown
  (L = mode + 2 lobes, outer 0.42, inner 0.30, key 0.52 when steps > 1, turned 2π · step ÷ steps, extruded 0.08,
  (a, b, c) → (a, c, −b), placed 0.04 above the rock's top so no point is shared); membranes as
  `Mesh.strip(width: 0.30, thickness: 0.05, up: +y, caps: true)` through the M + 1 world samples; stones as
  `Mesh.sphere` merged per bridge; volumes as `Mesh.capsule` (a sphere when a = b) merged into one part. Expected:
  T-005 passes. — Verified 2026-12-04: host-scene-r3 exit 0; 800 scenes compile.

## Phase 4: User Story 2 — bounded geometry on every tier (P1)

Independent test: every scene's batch plan is within its tier's "Wave mathematics" budget; the fallback and refusal
are exercised with synthetic budgets.

- [X] T-R03G0404-007 [P] [US2] (agent C) Tests:
  - `everySceneFitsItsTier`: `vertexCount` and `drawCalls` ≤ `FamilyBudget.round3(.waveMathematics, tier:)`;
    tier-3 vertices ≤ 60 % of tier 0 per level; prints `PROBE tier3-ratio <max>` (SC-002);
  - `overBudgetStepsDown`: an internal budget just below the tier-0 count gives `detailTier` 1 with the same parts
    and the same walkway samples;
  - `tooSmallBudgetIsRefused`: a budget of 100 vertices gives `.budget` with reason code "r3-g04.scene". — Verified
  2026-12-04: PROBE tier3-ratio 0.536; host-scene-r3 exit 0.
- [X] T-R03G0404-008 [US2] (agent B) In the compiler: `BatchPlanner.plan` with one opaque identity `DrawItem` per
  part; step down the rows until the plan fits; past row 3 throw `.budget(tier:vertices:)`; record `detailTier`,
  `vertexCount` and `drawCalls`. — Verified 2026-12-04: host-scene-r3 exit 0.

## Phase 5: User Story 3 — well-formed meshes (P1)

Independent test: every part of the 800 scenes and of the edge-case levels validates closed.

- [X] T-R03G0404-009 [P] [US3] (agent C) Tests: `everyPartIsClosed` over the 800 scenes (SC-003);
  `edgeCaseLevelsAreClosed` with the hand-built fixtures (no stones and no volumes give no stone or storm part;
  a = b gives a sphere and a ≠ b a capsule; a one-step island has no key; a large negative lift grows the bounds;
  crossing bridges; the largest shape within tier 3's budget; two equal stones of one bridge refused as
  "duplicate shape"). — Verified 2026-12-04: 8,376 closed parts and the edge levels; repeats drawn once (implement-log
  I5); host-scene-r3 exit 0.
- [X] T-R03G0404-010 [US3] (agent B) In the compiler: validate each part with `requireClosed: true` and throw
  `.mesh(part: "<kind> <index>", reason:)` on a problem, and refuse two equal stones or volumes of one part as
  `.mesh(part:reason: "duplicate shape")` (research D2; analyze A3). — Verified 2026-12-04: host-scene-r3 exit 0
  (implement-log I5).

## Phase 6: User Story 4 — the same scene everywhere, separate from the truth (P1)

Independent test: 5 pinned digests on the host, equal on both simulators; play fingerprint unchanged; cache equals
compile.

- [X] T-R03G0404-011 [P] [US4] (agent C) Tests:
  - `digestsArePinned`: ha-001, ha-021, ha-041, ha-061 and ha-081 at the entry's `target`, tick 0, tier 0; prints
    `PROBE scene-digest <id> <hex>`; the constants are "RECORD" until two host runs agree (SC-005);
  - `replayGivesOneDigestPerStep`: ha-021's tunes applied one by one give an equal digest list on a second compile;
  - `compilingLeavesThePlayStateUnchanged`: the play state's fingerprint before and after (SC-007);
  - `cacheEqualsCompileAndReuses`: `ArchipelagoSceneCache` snapshots equal `compile`; over 3 step changes of one
    island `levelBuilds == 1` per row, `crownBuilds` grows by 1 per change, and a tick change rebuilds only
    membranes (FR-009);
  - `refusals`: tier −1, tier 4, tick 7, too few settings, a mode index past its list and a negative step each throw
    with "r3-g04.scene" (SC-007, ≥ 5);
  - `probeCompileTimeOfTheLargestLevel`: prints `PROBE scene-compile-ms` for the curriculum level with the most
    vertices at tier 0 (SC-008; printed only). — Verified 2026-12-04: digests pinned, replay, fingerprint, cache and 13
  refusals; host-scene-r3 exit 0; compile 54.7 ms in debug.
- [X] T-R03G0404-012 [US4] (agent B) `ArchipelagoSceneCache` (research D5), the digest per research D4, the
  snapshot's bounds (box midpoint, largest distance) and `camera(_:)` via `SphereFraming.authoredCamera(centre:
  radius:)`. — Verified 2026-12-04: host-scene-r3 exit 0.
- [X] T-R03G0404-013 (lead) Run `--name host-scene` twice, pin the 5 digests, and run `--name host-scene-r3` with
  them pinned; `--name host-strip` for `MeshShapesStripTests`. Expected: all pass, the scene class under 30 s. —
  Verified 2026-12-04: host-scene and host-scene-2 agreed on the 5 digests; pinned; host-scene-r3 exit 0 in 12.8 s;
  host-strip exit 0.

## Phase 7: User Story 5 — real stills from the GL renderer (P2)

Independent test: 5 stills per runtime meet the coverage bounds; failure, release and rebuild paths hold.

- [X] T-R03G0404-014 [P] [US5] (agent D) `ExperienceTests/HarmonicArchipelagoStillTests.swift` (iOS only):
  `stillsMatchTheCPUCoverage` (the 5 levels at 256 × 256 through `RenderHost.renderOffscreen`; the reference is
  `ProjectedCoverage.mask` of the snapshot's meshes with the camera's `projection(aspect: 1) · view()`; drawn ≥ 0.95,
  stray ≤ 0.02; `PROBE still <id> <runtime> sha256=<hex>`; PNGs under `VC_WRITE_STILLS`) (SC-006);
  `releaseAndRebuild` (release, memory warning, `RenderHost.recreateContext()`); `updateRebuildsOnlyChangedParts`
  (one island's step); `failureDrawsNothingPartial`. — Verified 2026-12-04: sim-27 and sim-26 exit 0, 4 still tests,
  drawn 1.0 and stray 0.0 for all 5 levels.
- [X] T-R03G0404-015 [US5] (agent D) `Experience/HarmonicArchipelagoGeometryDrawing.swift`, a `RenderScene` per the
  contract over `PartMeshDrawing<ArchipelagoPartKey>` (an internal key of part kind and index; analyze A4) with
  the colour roles of clarification 5; clear black; the failure seams
  (internal); memory warning observed from `setup` to `teardown`. — Verified 2026-12-04: sim-27 and sim-26 exit 0
  (release, rebuild, update and failure paths).
- [X] T-R03G0404-016 (lead) Run `--name sim-27` and `--name sim-26`: `scripts/xcodebuild_package.py --package
  Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test
  --only-testing HarmonicArchipelagoSceneTests HarmonicArchipelagoExperienceTests` (the experience class in its own
  process if needed, plan lesson I4); `--name scenes-27` and `scenes-26` for `VisualCoreScenesTests` in the
  VisualCore package scheme. Expected: digests equal to the host, the stills pass. Then write the 10 PNGs with
  `TEST_RUNNER_VC_WRITE_STILLS` and commit them under `docs/apps/harmonic-archipelago/stills/{ios27,ios26}/`. — Verified
  2026-12-04: sim-27, sim-26 exit 0 with the host's 5 digests; scenes-27, scenes-26 exit 0 (543 tests); stills-27,
  stills-26 wrote 10 PNGs, equal SHA-256 on both runtimes.
- [ ] T-R03G0404-017 [device] After ImplementationLock-100: frame time and memory of a band-5 scene on D1–D3 (device
  campaign evidence id to be assigned then). Not done in this gate.

## Phase 8: Polish

- [X] T-R03G0404-018 Run `--name ci-local -- swift test --package-path Packages/ExperiencesRound03` and
  `--name compile-time -- swift test -c release --package-path Packages/ExperiencesRound03 --filter
  HarmonicArchipelagoSceneTests.probeCompileTimeOfTheLargestLevel` (SC-008 under 50 ms in a release build). — Verified
  2026-12-04: ci-local exit 0 in 487 s (implement-log I7); compile-time exit 0, PROBE scene-compile-ms 6.054 in release
  (I8).
- [X] T-R03G0404-019 VisualCore changed: `--name visualcore-tests` (`swift test --package-path Packages/VisualCore
  --filter VisualCoreScenesTests`), `check_public_api.py --update` then a passing `--name public-api`,
  `check_documented_api.py` for the new sources, and the reference regression in two chunks: `--name reference-1`
  and `--name reference-2`. — Verified 2026-12-04: visualcore-tests exit 0 (543 tests), baseline-host exit 0, public-api
  exit 0 after the baseline update, documented-api and documented-api-scenes exit 0, reference-1 and reference-2 exit 0.
- [X] T-R03G0404-020 Docs: the VisualCore README names `Mesh.strip`; the README R03-G04 row and package table;
  `docs/automatedtesting.md`; then `--name docs`. — Verified 2026-12-04: VisualCore README (`Mesh.strip`), README
  R03-G04 and package rows, docs/automatedtesting.md; docs exit 0.
- [X] T-R03G0404-021 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-04: script-tests exit
  0, run alone.
- [X] T-R03G0404-022 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then
  `build_catalog.py --check`, seal and record. — Verified 2026-12-04: converge found 0 gaps (FR-001…012, SC-001…008
  against source and logs); catalog check, seal and record follow.

## Traceability

- **FR-R03G0404-001** (purity), **FR-R03G0404-010** (digest) and **FR-R03G0404-011** (truth untouched): T-006,
  T-011, T-012 and T-013.
- **FR-R03G0404-002 … 006** (mapping, islands, membranes, stones, storms): T-003, T-005 and T-006; edge cases in
  T-009.
- **FR-R03G0404-007** (tier budgets and fallback): T-007 and T-008.
- **FR-R03G0404-008** (closed parts): T-009 and T-010.
- **FR-R03G0404-009** (reuse): T-011 and T-012.
- **FR-R03G0404-011** (GPU ownership, shared part drawing and coverage): T-014, T-015 and T-016.
- **FR-R03G0404-012** (refusals): T-011.
- **SC-R03G0404-001 … 008**: T-005, T-007, T-009, T-005, T-011/T-016, T-014/T-016, T-011 and T-018.

## Dependencies

- T-001 → T-002 → T-003, T-004 (the shared strip and the types block every story).
- US1 (T-005, T-006) comes before US2, US3 and US4: they share the compiler file and agent B writes them in one pass.
- US5 needs US4's bounds and camera (T-012).
- The polish tasks come after all stories.

## Parallel execution

- Agents A … D draft at the same time against the contract, since their files are disjoint.
- The lead runs the host passes while the simulator code is installed.

## Implementation strategy

The MVP is the shared strip and US1 + US2 + US3 (a valid, bounded scene for every level). US4 pins determinism, and
US5 proves the picture through the GL path.
