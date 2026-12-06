# Tasks: R03-G07-04 — Bessel Fountain: procedural geometry scene compiler

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/scene.md](contracts/scene.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G07-04 --name <check> -- <command>`, with
  relative paths only.
- **Commits:** commit after each task with explicit paths and no trailers; push every gate or about 30 minutes when
  `python3 scripts/prepush_scan.py` passes and no CI run is in progress.
- **Order:** the probe (T-002) runs before the detail rows and the lid thickness are fixed; tests are written before
  the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `SceneTests/BesselFountainSceneProbeTests.swift`, the
    API baseline, the READMEs, `docs/automatedtesting.md`, the stills under `docs/apps/bessel-fountain/stills/`, the
    pinned digest constants after two agreeing host runs, every run and every commit.
  - Agent A drafts the `Mesh.band` addition to `VisualCoreScenes/MeshPlacement.swift` and
    `VisualCoreScenesTests/MeshBandTests.swift`.
  - Agent B drafts `Scene/BesselFountainScene.swift` and `Scene/BesselFountainSceneCompiler.swift`.
  - Agent C drafts `SceneTests/BesselFountainSceneTests.swift`.
  - Agent D drafts `Experience/BesselFountainGeometryDrawing.swift` and
    `ExperienceTests/BesselFountainStillTests.swift`.
- **Fixtures:** the stored curriculum of R03-G07-03 (`BesselFountainCurriculum.json`, digest pinned there; no new
  seed); hand-built levels with literal slots, crowns and lids (the smallest: 8 rings, 1 amplitude slot, 1 crown, no
  lid, pump 1; the rules maximum: 16 rings, 4 full slots of 5 modes, 17 crowns, 8 lids, pump 12; an exact crown; a
  crown and a lid on ring 0; a trough; two overlapping lids at different ceilings; two equal neighbouring lids; a
  negative level); synthetic small budgets for the fallback. No random draw is used; every test is deterministic.
- **Tags:** [device] tasks wait for ImplementationLock-100. No [owner] task.
- **Paths:** `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/BesselFountain/`; the shared files under `Packages/VisualCore/Sources/VisualCoreScenes/`
  and `Packages/VisualCore/Tests/VisualCoreScenesTests/`.

## Phase 1: Setup

- [X] T-R03G0704-001 (lead) Baseline: VisualCore, VisualCoreRendering and ExperiencesRound03 are unchanged since the
  R03-G07-03 record apart from spec documents (`git diff --stat 3d87a3cb1 HEAD -- Packages` empty); no baseline rerun
  on an unchanged commit. Then `Packages/ExperiencesRound03/Package.swift`: add the products and targets
  `BesselFountainScene` (path `BesselFountain/Scene`; deps BesselFountainCore, VisualCoreScenes, VisualCoreMath) and
  `BesselFountainExperience` (path `BesselFountain/Experience`; deps BesselFountainScene, BesselFountainCore,
  VisualCoreScenes, VisualCoreMath, VisualCoreRendering on iOS only), plus `BesselFountainSceneTests` (path
  `BesselFountain/SceneTests`) and `BesselFountainExperienceTests` (path `BesselFountain/ExperienceTests`), in the
  shape of the Gradient Locksmith targets of R03-G06-04. No comment-only module file: the targets are added with their
  first real sources. Proof: the empty diff, then a build exit 0. — Verified 2026-12-06: Verified 2026-12-06: git diff --stat 3d87a3cb1 HEAD -- Packages empty before the edit; Package.swift has BesselFountainScene, BesselFountainExperience and both test targets, added with their first real sources; the build and host-scene-r2 exit 0 (.autonomy/migration/checks/R03-G07-04.host-scene-r2.json): 22 tests, 800-scene sweep, digests pinned
- [X] T-R03G0704-002 (lead) Probe first (research D3, D4, D7): `SceneTests/BesselFountainSceneProbeTests.swift` builds,
  from the shared shapes (`Mesh.revolution` with the band profiles of research D2 written inline, `Mesh.sphere`,
  `Mesh.bevelledBox`), the rules-maximum scene with each detail row and prints `PROBE scene-vertices <row> <count>`;
  over the curriculum it prints `PROBE lid-gap <units>` (smallest ceiling gap of two lids with overlapping rings and
  different ceilings) and `PROBE fold <units>` (largest |h(k) − h(k + 1)| at start and target), and validates the
  most folded sheet and a closed band profile closed. Expected: row 0 below 52,428 and counts strictly falling;
  otherwise lower the columns and record it in research D7; a lid gap under 205 fixes the pair rule of D4. Run
  `--name probe`. — Verified 2026-12-06: Verified 2026-12-06: probe exit 0 (.autonomy/migration/checks/R03-G07-04.probe.json): PROBE scene-vertices 20,402 / 14,226 / 10,322 / 6,610 (row 0 below 52,428, strictly falling; rows stand); lid-gap 15 (slabs stay 0.05, research D4 outcome); fold 4085 sheet, band and column validate closed

## Phase 2: Foundational (shared lift and types)

- [X] T-R03G0704-003 [P] (agent A) `Mesh.band(inner:outer:bottom:top:segments:budget:)` in
  `VisualCoreScenes/MeshPlacement.swift` per research D2 and the contract (header comment names R03-G07-04
  T-R03G0704-003), with tests in `VisualCoreScenesTests/MeshBandTests.swift`: both forms validate closed with
  `validate(requireClosed: true)`; vertex counts 2 (s + 1) + 2 and 5 (s + 1); every position's radius is inner, outer
  or 0 and its height bottom or top within 1e-12; outer-wall normals point away from the axis; refusals for a
  non-finite value, inner < 0, inner ≥ outer and bottom ≥ top; equal inputs give equal digests. `///` on the
  declaration. Run `--name host-band`. — Verified 2026-12-06: Verified 2026-12-06: host-band exit 0 (.autonomy/migration/checks/R03-G07-04.host-band.json): MeshBand 7 tests (closed at 3/8/24/64 segments, counts 52 and 125, positions on the rectangle, outer normals, refusals, digests); both runtimes in T-016
- [X] T-R03G0704-004 [P] (agent B) `Scene/BesselFountainScene.swift`: `FountainPartKind` (basin, fountain, crowns, lids,
  emitter, pump), `FountainColorRole`, `FountainCrownRecord` {crown, ring, low, high, height, passed},
  `FountainLidRecord` {lid, first, last, ceiling, touched}, `FountainScenePart` {kind, index, role, mesh},
  `FountainSceneDetail` (`table`: tier 0 (64, 6, 3), tier 1 (48, 5, 2), tier 2 (32, 4, 2), tier 3 (24, 3, 1), or the
  probe's corrected rows), `BesselFountainSceneError` (`reasonCode` "r3-g07.scene"; cases `.tier`,
  `.setting(reason:)`, `.budget(tier:vertices:)`, `.mesh(part:reason:)`; conforms to `SceneBudgetFailure`) and
  `FountainSceneSnapshot` (digest computed on read, research D8), exactly per the contract. Run with T-006. — Verified 2026-12-06: Verified 2026-12-06: BesselFountainScene.swift per the contract (internal slotKinds for the emitter digest line); host-scene-r2 exit 0 (.autonomy/migration/checks/R03-G07-04.host-scene-r2.json): 22 tests, 800-scene sweep, digests pinned

## Phase 3: User Story 1 — every level becomes a scene (P1)

Independent test: all 100 curriculum levels compile at start and target settings on tiers 0 … 3 with the right part,
sleeve, slab, emitter, bead and tile counts.

- [X] T-R03G0704-005 [P] [US1] (agent C) Tests first in `SceneTests/BesselFountainSceneTests.swift`:
  - `everyCurriculumLevelCompiles`: 800 scenes (`FountainCurriculum.load()`, entry `level.startSetting` and `target`);
    parts in the order basin, fountain, crowns, lids (only when the level has lids), emitters 0 … N − 1, pump (SC-001);
  - `worldMappingIsExact`: `ringRadius` 0.25 k, `worldHeight` h · 2⁻¹², `slotCentre` radius 4.80 at π/4 + i π/2,
    `pumpTileCentre` radius 5.60 (FR-002);
  - `sheetPassesTheExactRingHeights`: for every ring k a fountain vertex at (r_k, worldHeight(h_k)) within 1e-9 and no
    vertex with a radius strictly between two rings off the straight segment between their heights (FR-003, SC-004,
    counterexample 1);
  - `sleevesAndSlabsSitOnTheirRings`: each crown's vertices span r_k ± 0.05 (0 … 0.05 on ring 0) and its window ± 0.01;
    each distinct lid's slab spans r_first − 0.10 … r_last + 0.10 (from 0 when first = 0) at c … c + 0.05; equal lids
    give one slab (FR-004, FR-005);
  - `emittersShowKindModeAndLevel`: plinth top 0.10, 0.16, 0.28 by kind; a fixed slot has the lock and no column; a
    column's top at b + 0.14 L + 0.08; m mode beads; |ℓ| level beads, spheres for ℓ > 0 and discs for ℓ < 0
    (FR-006, counterexample 2);
  - `pumpShowsItsUse`: P tiles, the first `pumpUsed` 0.40 high, the rest 0.12 (FR-007);
  - `recordsEqualTheJudge`: heights, crown and lid records and `pumpUsed` equal `BesselFountainBasin.judge` at start
    and target of every level (US4 AC3);
  - `oneStepChangesOnlyItsParts`: a step of one slot leaves the basin, crown and lid meshes and the other emitters
    equal (US1 AC3). — Verified 2026-12-06: Verified 2026-12-06: US1 tests in BesselFountainSceneTests (800 scenes, mapping, exact sheet, sleeves and slabs, emitters, pump, records, one step); implement-log I1: tile centres by box midpoint (a bevelled box's vertex mean is not its centre), slabs by the same-ceiling union rule; host-scene-r2 exit 0 (.autonomy/migration/checks/R03-G07-04.host-scene-r2.json): 22 tests, 800-scene sweep, digests pinned
- [X] T-R03G0704-006 [US1] (agent B) `Scene/BesselFountainSceneCompiler.swift` `compile` per research D1 … D6 and the
  contract: validation order of D9; rim band; fountain revolution profile of D3; crown and lid bands merged in order
  (one slab per distinct lid); emitters (plinth band, lock bevelled box or column band, mode-bead spheres, level-bead
  spheres or disc bands) translated to `slotCentre`; pump tiles; records from `judge`. Run `--name host-scene` with
  T-005. — Verified 2026-12-06: Verified 2026-12-06: compile per research D1-D6; same-ceiling overlapping lids share one slab (research D4, bf-064 and bf-085); host-scene-r2 exit 0 (.autonomy/migration/checks/R03-G07-04.host-scene-r2.json): 22 tests, 800-scene sweep, digests pinned

## Phase 4: User Story 2 — bounded geometry on every tier (P1)

Independent test: every scene's batch plan is within its tier's "Wave mathematics" budget; the fallback and refusal
are exercised with synthetic budgets.

- [X] T-R03G0704-007 [P] [US2] (agent C) Tests: `everySceneFitsItsTier` (`vertexCount`, `drawCalls` ≤
  `try FamilyBudget.round3(.waveMathematics, tier:)`; tier 3 strictly fewer vertices than tier 0 with the same sleeves,
  slabs, beads and tiles; prints `PROBE tier3-ratio <max>`) (SC-002); `overBudgetStepsDown` (a budget just below the
  tier-0 count gives `detailTier` 1 with the same parts and records); `tooSmallBudgetIsRefused` (100 vertices gives
  `.budget`, reason code "r3-g07.scene"). — Verified 2026-12-06: Verified 2026-12-06: everySceneFitsItsTier (PROBE tier3-ratio 0.360), overBudgetStepsDown, tooSmallBudgetIsRefused; host-scene-r2 exit 0 (.autonomy/migration/checks/R03-G07-04.host-scene-r2.json): 22 tests, 800-scene sweep, digests pinned
- [X] T-R03G0704-008 [US2] (agent B) In the compiler: `SceneRowPlan.firstFitting(from: tier, rowCount: 4, budget:,
  as: BesselFountainSceneError.self, …)`, the internal `compile(_:setting:tier:budget:)`, `detailTier`, `vertexCount`
  and `drawCalls`. — Verified 2026-12-06: Verified 2026-12-06: SceneRowPlan.firstFitting over 4 rows, internal compile(_:setting:tier:budget:); host-scene-r2 exit 0 (.autonomy/migration/checks/R03-G07-04.host-scene-r2.json): 22 tests, 800-scene sweep, digests pinned

## Phase 5: User Story 3 — well-formed meshes (P1)

Independent test: every part of the 800 scenes and of the hand-built edge levels validates closed.

- [X] T-R03G0704-009 [P] [US3] (agent C) Tests: `everyPartIsClosed` over the 800 scenes (SC-003); `edgeLevelsAreClosed`
  with the fixtures of the header (smallest: 5 parts; rules maximum: 9 parts within tier 3; exact crown of non-zero
  height 0.02; ring-0 crown column and lid disc; trough below y = 0; overlapping and equal lids; level 0 with no bead). — Verified 2026-12-06: Verified 2026-12-06: everyPartIsClosed over 800 scenes and edgeLevelsAreClosed (6 fixtures at start and every one-move setting, tiers 0-3); host-scene-r2 exit 0 (.autonomy/migration/checks/R03-G07-04.host-scene-r2.json): 22 tests, 800-scene sweep, digests pinned
- [X] T-R03G0704-010 [US3] (agent B) In the compiler: part names "<kind> <index>" in `.mesh(part:reason:)` through
  `SceneMeshBuild.closed` for every part. — Verified 2026-12-06: Verified 2026-12-06: part names <kind> <index> through SceneMeshBuild.closed; host-scene-r2 exit 0 (.autonomy/migration/checks/R03-G07-04.host-scene-r2.json): 22 tests, 800-scene sweep, digests pinned

## Phase 6: User Story 4 — the same scene everywhere, separate from the truth (P1)

Independent test: 5 pinned digests on the host, equal on both simulators; play fingerprint unchanged; cache equals
compile; refusals.

- [X] T-R03G0704-011 [P] [US4] (agent C) Tests:
  - `digestsArePinned`: bf-001, bf-021, bf-041, bf-061, bf-081 at their target settings, tier 0; prints
    `PROBE scene-digest <id> <hex>`; constants "RECORD" until two host runs agree (SC-005);
  - `replayGivesOneDigestPerStep`: bf-021's stored `steps` applied with `BesselFountainPuzzle.apply` give an equal
    digest list on a second compile (SC-005);
  - `compilingLeavesThePlayStateUnchanged`: `BesselFountainState.fingerprint` of a `BesselFountainPlay` before
    and after (SC-007);
  - `cacheEqualsCompileAndReuses`: `FountainSceneCache` snapshots equal `compile`; after 3 steps `levelBuilds` is 1
    per row, `fountainBuilds` 1 per snapshot, `emitterBuilds` only for new (slot, term) pairs, `pumpBuilds` only for
    new uses (FR-010);
  - `refusals`: tier −1, tier 4, a wrong slot count, a moved fixed slot, an amplitude slot off its mode, a full slot's
    mode outside its list, a level beyond ±L and Σ |level| over the pump each throw with "r3-g07.scene" in the order of
    research D9 (SC-007, ≥ 5);
  - `probeCompileTimeOfTheLargestLevel`: prints `PROBE scene-compile-ms` for the largest curriculum level, tier 0
    (SC-008; printed only). — Verified 2026-12-06: Verified 2026-12-06: digests pinned, replay (3 steps), play fingerprint unchanged, cache (bf-021 levelBuilds 4 emitterBuilds 11 pumpBuilds 7 fountainBuilds 9), 13 refusals in D9 order, PROBE scene-compile-ms bf-089 232.9 debug under the parallel sweep (release in T-018); host-scene-r2 exit 0 (.autonomy/migration/checks/R03-G07-04.host-scene-r2.json): 22 tests, 800-scene sweep, digests pinned
- [X] T-R03G0704-012 [US4] (agent B) `FountainSceneCache` (research D10), the digest (D8), bounds via
  `MeshBounds.sphere(enclosing:)` and `camera(_:)` via `SphereFraming.authoredCamera(centre:radius:)`. — Verified 2026-12-06: Verified 2026-12-06: FountainSceneCache, digest (records joined by ;), bounds and camera; host-scene-r2 exit 0 (.autonomy/migration/checks/R03-G07-04.host-scene-r2.json): 22 tests, 800-scene sweep, digests pinned
- [X] T-R03G0704-013 (lead) Run `--name host-scene` twice, pin the 5 digests, then `--name host-scene-r2` with them. — Verified 2026-12-06: Verified 2026-12-06: host-scene and host-scene-a2 gave equal digests for the five ids; pinned; host-scene-r2 exit 0 (22 tests, 45.6 s)

## Phase 7: User Story 5 — real stills from the GL renderer (P2)

Independent test: 5 stills per runtime meet the coverage bounds; failure, release and rebuild paths hold.

- [X] T-R03G0704-014 [P] [US5] (agent D) `ExperienceTests/BesselFountainStillTests.swift` (iOS only):
  `stillsMatchTheCPUCoverage` (the five ids at target settings, 256 × 256 through `RenderHost.renderOffscreen`; the
  reference `ProjectedCoverage.mask` with the camera's `projection(aspect: 1) · view()`; drawn ≥ 0.95, stray ≤ 0.02;
  `PROBE still <id> <runtime> sha256=<hex>`; PNGs only under `VC_WRITE_STILLS`) (SC-006); `releaseAndRebuild`
  (release, memory warning, `RenderHost.recreateContext()`); `failureDrawsNothingPartial`. — Verified 2026-12-06: 2026-12-06: stills-27, stills-26 exit 0; 5 stills drawn 1.0, stray 0.0, PNG sha256 equal on 27.2 and 26.5
- [X] T-R03G0704-015 [US5] (agent D) `Experience/BesselFountainGeometryDrawing.swift`, a `RenderScene` per the contract
  over `PartMeshDrawing<FountainPartKey>` with the colour roles of clarification 5; clear black; memory warning
  observed from `setup` to `teardown`; failure seams internal. — Verified 2026-12-06: 2026-12-06: sim-27, sim-26 exit 0; 3 experience tests (stills, release and rebuild) pass
- [X] T-R03G0704-016 (lead) Run `--name sim-27` and `--name sim-26` (`--only-testing BesselFountainSceneTests
  BesselFountainExperienceTests`) and `--name scenes-27`, `scenes-26` (`VisualCoreScenesTests`, VisualCore package
  scheme). Expected: digests equal to the host, stills pass. Then `stills-27`, `stills-26` with
  `TEST_RUNNER_VC_WRITE_STILLS` and commit the 10 PNGs under `docs/apps/bessel-fountain/stills/{ios27,ios26}/`. — Verified 2026-12-06: 2026-12-06: sim-27, sim-26, scenes-27, scenes-26 (725 tests), stills-27, stills-26 exit 0; digests equal to the host
- [ ] T-R03G0704-017 [device] After ImplementationLock-100: frame time and memory of the largest curriculum scene on
  D1–D3 (device campaign evidence id assigned then). Not done in this gate.

## Phase 8: Polish

- [X] T-R03G0704-018 Run `--name ci-local-a` and `--name ci-local-b` (`swift test --package-path
  Packages/ExperiencesRound03` by the two filter halves, each under 540 s) and `--name compile-time` (`swift test -c
  release … --filter BesselFountainSceneTests.probeCompileTimeOfTheLargestLevel`; SC-008 under 50 ms). — Verified 2026-12-06: 2026-12-06: ci-local-a (193 s), ci-local-b, compile-time exit 0; release compile of bf-089 15.8 ms, under 50 ms
- [X] T-R03G0704-019 VisualCore changed: `--name baseline-host` (`swift test --package-path Packages/VisualCore`),
  `check_public_api.py --update` then `--name api`, `--name documented-api-scenes` and `documented-api-bf` for the
  game's sources, and the reference regression in two chunks `--name reference-1`, `reference-2`. — Verified 2026-12-06: 2026-12-06: baseline-host, api, documented-api-scenes, documented-api-bf, reference-1, reference-2 exit 0
- [X] T-R03G0704-020 Docs: the VisualCore README names `Mesh.band`; the README R03-G07 row and package table; a
  `docs/automatedtesting.md` entry; `--name docs` (`validate_docs.py`). — Verified 2026-12-06: 2026-12-06: VisualCore README names Mesh.band, README package table names BesselFountainScene and BesselFountainExperience, testing doc entry; docs exit 0 (the R03-G07 row gains the pass text at record)
- [X] T-R03G0704-021 `--name script-tests` (`test_scripts.py`), run alone. — Verified 2026-12-06: 2026-12-06: script-tests exit 0, run alone
- [X] T-R03G0704-022 After the push, confirm with `gh run list` that a `ci` run including BesselFountainScene passes and
  record the `round03-host-tests` duration against its 45-minute limit in research D12; above 80 % (36 min), split the
  job into two halves by game (round03-host-tests a/b) in `.github/workflows/ci.yml`. — Verified 2026-12-06: 2026-12-06: ci run 47665417190 at 0ff6c6b4b success; round03-host-tests 36 min 2 s of 45 (80.1 %), so the job is split into halves a/b by game in ci.yml; research D12 records it
- [X] T-R03G0704-023 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record. — Verified 2026-12-06: 2026-12-06: converge rounds 1 and 2 appended nothing; catalog exit 0 last

## Traceability

- **FR-R03G0704-001** (purity), **011** (digest, truth untouched, GPU ownership): T-006, T-011, T-012, T-013, T-014,
  T-015, T-016.
- **FR-R03G0704-002 … 007** (mapping, sheet, crowns, lids, emitters, pump): T-005, T-006; edge cases in T-009.
- **FR-R03G0704-008** (tier budgets and fallback): T-002, T-007, T-008.
- **FR-R03G0704-009** (closed parts): T-009, T-010.
- **FR-R03G0704-010** (reuse): T-011, T-012.
- **FR-R03G0704-012** (refusals): T-011.
- **Lifted band** (clarification 5; §Rejection as a duplicate): T-003, T-019.
- **SC-R03G0704-001 … 008**: T-005, T-007, T-009, T-005, T-011/T-016, T-014/T-016, T-011, T-018.

## Dependencies

- T-001 → T-002 (the probe fixes the rows and the lid rule) → T-003, T-004.
- T-003 blocks T-006 (`Mesh.band`).
- US1 (T-005, T-006) comes before US2, US3 and US4: they share the compiler file and agent B writes them in one pass.
- US5 needs US4's bounds and camera (T-012).
- Polish after all stories; T-022 runs while other work continues.

## Parallel execution

- Agents A … D draft at the same time against the contract, since their files are disjoint.
- The lead runs the probe and the host passes while the simulator code is installed.

## Implementation strategy

The MVP is the band and US1 + US2 + US3 (a valid, bounded scene for every level). US4 pins determinism, and US5 proves
the picture through the GL path.
