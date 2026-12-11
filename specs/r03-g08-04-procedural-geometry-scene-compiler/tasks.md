# Tasks: R03-G08-04 — Phase Prism: procedural geometry scene compiler

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/scene.md](contracts/scene.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G08-04 --name <check> -- <command>`, with
  relative paths only.
- **Commits:** commit after each task with explicit paths and no trailers; push every gate or about 30 minutes when
  `python3 scripts/prepush_scan.py` passes and no CI run is in progress.
- **Order:** the probe (T-002) runs before the detail rows are fixed; tests are written before the code they prove;
  agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `SceneTests/PhasePrismSceneProbeTests.swift`, the
    READMEs, `docs/automatedtesting.md`, the stills under `docs/apps/phase-prism/stills/`, the pinned digest constants
    after two agreeing host runs, every run and every commit.
  - Agent A drafts `Scene/PhasePrismScene.swift` and `Scene/PhasePrismSceneCompiler.swift`.
  - Agent B drafts `SceneTests/PhasePrismSceneTests.swift`.
  - Agent C drafts `Experience/PhasePrismGeometryDrawing.swift` and `ExperienceTests/PhasePrismStillTests.swift`.
- **Fixtures:** the stored curriculum of R03-G08-03 (`PhasePrismCurriculum.json`, digest pinned there; no new seed);
  hand-built levels with literal chambers, packets and traps (the smallest: pp-001's shape, 2 lanes, 2 layers, 1
  chamber; arm 0 and arm 3 chambers; a fixed and an adjustable chamber; a three-packet level with two packets lighting
  one facet; a dim facet of 1/64 (analysis A1: 4 lanes, 8 layers,
  source lane 1, arm-0 chambers (layer, lane, phase) (1,1,3), (2,0,0), (2,2,0), (3,2,3), (4,1,1), (5,0,3), (6,1,1),
  (7,0,2), (8,0,3); lane 0 after layer 8 reads 1,024/65,536); a `certifiedImpossible` level; the
  rules maximum: 6 lanes, 8 layers, 24 chambers, 3 packets of 8 beads with allowed [1, 2, 3, 4], 12 traps); synthetic
  small budgets for the fallback. No random draw is used; every test is deterministic.
- **Tags:** [device] tasks wait for ImplementationLock-100. No [owner] task.
- **Paths:** `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/PhasePrism/`.

## Phase 1: Setup

- [X] T-R03G0804-001 (lead) Baseline: VisualCore, VisualCoreRendering and ExperiencesRound03 are unchanged since the
  R03-G08-03 record apart from spec documents (`git diff --stat 22b9ffbbb HEAD -- Packages` empty); no baseline rerun
  on an unchanged commit. Then `Packages/ExperiencesRound03/Package.swift`: add the products and targets
  `PhasePrismScene` (path `PhasePrism/Scene`; deps PhasePrismCore, VisualCoreScenes, VisualCoreMath) and
  `PhasePrismExperience` (path `PhasePrism/Experience`; deps PhasePrismScene, PhasePrismCore, VisualCoreScenes,
  VisualCoreMath, VisualCoreRendering on iOS only), plus `PhasePrismSceneTests` (path `PhasePrism/SceneTests`) and
  `PhasePrismExperienceTests` (path `PhasePrism/ExperienceTests`), in the shape of the Bessel Fountain targets of
  R03-G07-04 without its later R03-G07-05 dependencies. The targets are added with their first real sources. Proof:
  the empty diff, then a build exit 0. — Verified 2026-12-10: git diff --stat 22b9ffbbb HEAD -- Packages empty before the edit; Package.swift has PhasePrismScene, PhasePrismExperience and both test targets with their first real sources; host-scene-r2 exit 0 (.autonomy/migration/checks/R03-G08-04.host-scene-r2.json): 21 tests in 2 suites, 800-scene sweep, digests pinned
- [X] T-R03G0804-002 (lead) Probe first (research D5): `SceneTests/PhasePrismSceneProbeTests.swift` builds, from the
  shared shapes (`Mesh.sphere`, `Mesh.band`, `Mesh.capsule`, `Mesh.bevelledBox` with the sizes of spec clarification
  2), the rules-maximum scene and every curriculum scene at its target with each detail row and prints
  `PROBE vertices <id> tier <t> <count>` for the rules maximum and the largest curriculum scene (expected pp-093:
  6 lanes, 8 layers, 3 packets; analysis A3); it validates one chamber, one source and the rings and cages of the rules
  maximum closed after merging. Expected: rules-maximum row 0 below 262,144, row 3 below 52,428, counts strictly
  falling; otherwise lower the sphere rows and record it in research D5. Run `--name probe`. — Verified 2026-12-10: probe exit 0 (.autonomy/migration/checks/R03-G08-04.probe.json): rules maximum 60,318/40,278/29,478/16,074 (rows stand); largest curriculum scene pp-093 20,458 at row 0; merged chamber, source, rings and cage closed

## Phase 2: Foundational (types)

- [X] T-R03G0804-003 [P] (agent A) `Scene/PhasePrismScene.swift`: `PrismPartKind` (frame, chamber, source, light,
  rings, cages), `PrismColorRole`, `PrismChamberRecord` {chamber, dial, seen}, `PrismLightRecord` {packet, harmonic,
  numerators}, `PrismRingRecord` {packet, layer, lane, numerator, full}, `PrismCageRecord` {trap, layer, lane, lit,
  packet}, `PrismScenePart` {kind, index, role, mesh}, `PrismSceneDetail` (`table`: tier 0 (6, 48, 4, 3), tier 1 (5,
  36, 3, 2), tier 2 (4, 24, 3, 2), tier 3 (3, 16, 2, 1), or the probe's corrected rows), `PhasePrismSceneError`
  (`reasonCode` "r3-g08.scene"; cases `.tier`, `.setting(reason:)`, `.budget(tier:vertices:)`, `.mesh(part:reason:)`;
  conforms to `SceneBudgetFailure`) and `PrismSceneSnapshot` (digest computed on read, research D4), exactly per the
  contract. Run with T-005. — Verified 2026-12-10: PhasePrismScene.swift per the contract (internal record inits; digest ends with the judgement line, implement-log I2); host-scene-r2 exit 0 (.autonomy/migration/checks/R03-G08-04.host-scene-r2.json): 21 tests in 2 suites, 800-scene sweep, digests pinned

## Phase 3: User Story 1 — every level becomes a scene (P1)

Independent test: all 100 curriculum levels compile at start and target settings on tiers 0 … 3 with the right part,
chamber-mark, light-bead, ring and cage counts.

- [X] T-R03G0804-004 [P] [US1] (agent B) Tests first in `SceneTests/PhasePrismSceneTests.swift`:
  - `everyCurriculumLevelCompiles`: 800 scenes (`PrismCurriculum.load()`, entry `level.startSetting` and `target`);
    parts in the order frame, chambers 0 … C − 1, sources 0 … P − 1, lights 0 … P − 1, rings, cages (only when the
    level has traps) (SC-001);
  - `worldMappingIsExact`: `laneX` l − (lanes − 1)/2, `rowY` 0.90 (layers/2 − k), `packetZ` 0.44 (p − (P − 1)/2),
    `lightRadius` 0.05 + 0.11 √n / 2^k (FR-002);
  - `lightBeadsSitOnLitFacetsOnly`: for each packet, the light part holds exactly one sphere per facet with a non-zero
    numerator, its centre (mean of the sphere's vertices is not its centre: use the bounding box midpoint) at
    (laneX, rowY(k), packetZ) within 1e-9 and its radius `lightRadius` within 1e-9; none on a dark facet (FR-006,
    SC-004, counterexamples 1, 3);
  - `chambersShowArmDialAndKind`: arm-mark count = arm; a fixed chamber has the lock cube and an adjustable one the
    hub sphere; the pointer's far end lies 0.16 from the hub centre in the dial's direction (FR-004);
  - `sourcesShowHarmonicAndKind`: harmonic-mark count = the setting's harmonic; a collar only when `allowed.count > 1`
    (FR-005, counterexample 2);
  - `ringsAndCagesSitOnTheirFacets`: one ring per target bead around (laneX, rowY, packetZ); four bars per trap at
    x ± 0.22 spanning every packet's depth (FR-007);
  - `recordsEqualTheCrystal`: chamber, light, ring and cage records and the judgement equal `seenPhase`, `readout` and
    `judge` at start and target of every level (US4 AC3);
  - `oneStepChangesOnlyItsParts`: a step of one chamber leaves the frame, rings, cages, the other chambers and every
    source mesh equal; a harmonic step leaves every chamber mesh equal (US1 AC3). — Verified 2026-12-10: US1 tests in PhasePrismSceneTests (800 scenes, mapping, 8,836 light beads by box midpoint, 4,016 arm marks, sources, 2,904 rings and 7,456 cage bars, records, 401 one-step and 40 harmonic-step checks); host-scene-r2 exit 0 (.autonomy/migration/checks/R03-G08-04.host-scene-r2.json): 21 tests in 2 suites, 800-scene sweep, digests pinned
- [X] T-R03G0804-005 [US1] (agent A) `Scene/PhasePrismSceneCompiler.swift` `compile` per research D1 … D4, D6 and the
  contract: validation order of D6; frame guides; chamber body, arm marks, hub or lock, pointer; source emitter,
  marks, collar; light spheres; rings; cages; records from the crystal. Run `--name host-scene` with T-004. — Verified 2026-12-10: compile per research D1-D4, D6; host-scene-r2 exit 0 (.autonomy/migration/checks/R03-G08-04.host-scene-r2.json): 21 tests in 2 suites, 800-scene sweep, digests pinned

## Phase 4: User Story 2 — bounded geometry on every tier (P1)

Independent test: every scene's batch plan is within its tier's "Wave mathematics" budget; the fallback and refusal
are exercised with synthetic budgets.

- [X] T-R03G0804-006 [P] [US2] (agent B) Tests: `everySceneFitsItsTier` (`vertexCount`, `drawCalls` ≤
  `try FamilyBudget.round3(.waveMathematics, tier:)`; tier 3 strictly fewer vertices than tier 0 with the same light
  beads, rings, cages and chamber marks; prints `PROBE tier3-ratio <max>`) (SC-002); `overBudgetStepsDown` (a budget
  just below the tier-0 count gives `detailTier` 1 with the same parts and records); `tooSmallBudgetIsRefused`
  (100 vertices gives `.budget`, reason code "r3-g08.scene"). — Verified 2026-12-10: everySceneFitsItsTier (PROBE tier3-ratio 0.272), overBudgetStepsDown, tooSmallBudgetIsRefused; host-scene-r2 exit 0 (.autonomy/migration/checks/R03-G08-04.host-scene-r2.json): 21 tests in 2 suites, 800-scene sweep, digests pinned
- [X] T-R03G0804-007 [US2] (agent A) In the compiler: `SceneRowPlan.firstFitting(from: tier, rowCount: 4, budget:,
  as: PhasePrismSceneError.self, …)`, the internal `compile(_:setting:tier:budget:)`, `detailTier`, `vertexCount` and
  `drawCalls`. — Verified 2026-12-10: SceneRowPlan.firstFitting over 4 rows, internal compile(_:setting:tier:budget:); host-scene-r2 exit 0 (.autonomy/migration/checks/R03-G08-04.host-scene-r2.json): 21 tests in 2 suites, 800-scene sweep, digests pinned

## Phase 5: User Story 3 — well-formed meshes (P1)

Independent test: every part of the 800 scenes and of the hand-built edge levels validates closed.

- [X] T-R03G0804-008 [P] [US3] (agent B) Tests: `everyPartIsClosed` over the 800 scenes (SC-003); `edgeLevelsAreClosed`
  with the fixtures of the header at start and every one-move setting on tiers 0 … 3 (smallest: 5 parts; rules
  maximum: 33 parts within tier 3's budget; the 1/64 facet's bead of radius 0.05 + 0.11/8; arm 0 with no mark; two
  packets on one facet; the `certifiedImpossible` level with judgement "impossible"). — Verified 2026-12-10: everyPartIsClosed (7,992 distinct parts) and edgeLevelsAreClosed (6 fixtures incl. the 1/64 crystal; rules maximum 12,994 vertices at tier 3); host-scene-r2 exit 0 (.autonomy/migration/checks/R03-G08-04.host-scene-r2.json): 21 tests in 2 suites, 800-scene sweep, digests pinned
- [X] T-R03G0804-009 [US3] (agent A) In the compiler: part names "<kind> <index>" in `.mesh(part:reason:)` through
  `SceneMeshBuild.closed` for every part. — Verified 2026-12-10: part names <kind> <index> through SceneMeshBuild.closed; host-scene-r2 exit 0 (.autonomy/migration/checks/R03-G08-04.host-scene-r2.json): 21 tests in 2 suites, 800-scene sweep, digests pinned

## Phase 6: User Story 4 — the same scene everywhere, separate from the truth (P1)

Independent test: 5 pinned digests on the host, equal on both simulators; play fingerprint unchanged; cache equals
compile; refusals.

- [X] T-R03G0804-010 [P] [US4] (agent B) Tests:
  - `digestsArePinned`: pp-001, pp-021, pp-041, pp-061, pp-081 at their target settings, tier 0; prints
    `PROBE scene-digest <id> <hex>`; constants "RECORD" until two host runs agree (SC-005);
  - `replayGivesOneDigestPerMove`: pp-061's stored `moves` applied with `PhasePrismPuzzle.apply` give an equal digest
    list on a second compile (SC-005);
  - `compilingLeavesThePlayStateUnchanged`: `PrismPlayState.fingerprint` of a `PhasePrismPlay` before and after
    (SC-007);
  - `cacheEqualsCompileAndReuses`: `PrismSceneCache` snapshots equal `compile`; after 3 moves `levelBuilds` is 1 per
    row, `lightBuilds` P per snapshot, `chamberBuilds` only for new (chamber, dial) pairs, `sourceBuilds` only for new
    (packet, harmonic) pairs (FR-010);
  - `refusals`: tier −1, tier 4, a wrong phase count, a wrong harmonic count, a moved fixed chamber, a dial of 4 and a
    harmonic outside the allowed list each throw with "r3-g08.scene" in the order of research D6 (SC-007, ≥ 5);
  - `probeCompileTimeOfTheLargestLevel`: prints `PROBE scene-compile-ms` for the probe's largest
  curriculum scene, tier 0 (SC-008; printed only). — Verified 2026-12-10: digests pinned after two agreeing runs, replay (6 moves of pp-061), play fingerprint unchanged, cache (pp-061 levelBuilds 4 chamberBuilds 27 sourceBuilds 8 lightBuilds 18), 16 refusals in D6 order, PROBE scene-compile-ms pp-093 294.2 debug under the parallel sweep (release in T-017); host-scene-r2 exit 0 (.autonomy/migration/checks/R03-G08-04.host-scene-r2.json): 21 tests in 2 suites, 800-scene sweep, digests pinned
- [X] T-R03G0804-011 [US4] (agent A) `PrismSceneCache` (research D7), the digest (D4), bounds via
  `MeshBounds.sphere(enclosing:)` and `camera(_:)` via `SphereFraming.authoredCamera(centre:radius:)`. — Verified 2026-12-10: PrismSceneCache, digest, bounds and camera; host-scene-r2 exit 0 (.autonomy/migration/checks/R03-G08-04.host-scene-r2.json): 21 tests in 2 suites, 800-scene sweep, digests pinned
- [X] T-R03G0804-012 (lead) Run `--name host-scene` twice, pin the 5 digests, then `--name host-scene-r2` with them. — Verified 2026-12-10: host-scene and host-scene-a2 gave equal digests for the five ids; pinned; host-scene-r2 exit 0 (21 tests, 62.2 s)

## Phase 7: User Story 5 — real stills from the GL renderer (P2)

Independent test: 5 stills per runtime meet the coverage bounds; failure, release and rebuild paths hold.

- [X] T-R03G0804-013 [P] [US5] (agent C) `ExperienceTests/PhasePrismStillTests.swift` (iOS only):
  `stillsMatchTheCPUCoverage` (the five ids at target settings, 256 × 256 through `RenderHost.renderOffscreen`; the
  reference `ProjectedCoverage.mask` with the camera's `projection(aspect: 1) · view()`; drawn ≥ 0.95, stray ≤ 0.02;
  `PROBE still <id> <runtime> sha256=<hex>`; PNGs only under `VC_WRITE_STILLS`) (SC-006); `releaseAndRebuild`
  (release, memory warning, `RenderHost.recreateContext()`); `failureDrawsNothingPartial`. — Verified 2026-12-10: stillsMatchTheCPUCoverage (drawn 1.0, stray 0.0 for all five), releaseAndRebuild, failureDrawsNothingPartial; sim-27 and sim-26 exit 0 (.autonomy/migration/checks/R03-G08-04.sim-27.json, sim-26.json): 21 scene tests and 3 still tests each, digests equal to the host
- [X] T-R03G0804-014 [US5] (agent C) `Experience/PhasePrismGeometryDrawing.swift`, a `RenderScene` per the contract over
  `PartMeshDrawing<PrismPartKey>` with the colour roles of spec clarification 5; clear black; memory warning observed
  from `setup` to `teardown`; failure seams internal. — Verified 2026-12-10: PhasePrismGeometryDrawing over PartMeshDrawing<PrismPartKey> with the colour roles of clarification 5; sim-27 and sim-26 exit 0 (.autonomy/migration/checks/R03-G08-04.sim-27.json, sim-26.json): 21 scene tests and 3 still tests each, digests equal to the host
- [X] T-R03G0804-015 (lead) Run `--name sim-27` and `--name sim-26` (`--only-testing PhasePrismSceneTests
  PhasePrismExperienceTests`). Expected: digests equal to the host, stills pass. Then `stills-27`, `stills-26` with
  `TEST_RUNNER_VC_WRITE_STILLS` and commit the 10 PNGs under `docs/apps/phase-prism/stills/{ios27,ios26}/`. — Verified 2026-12-10: sim-27 and sim-26 exit 0 (.autonomy/migration/checks/R03-G08-04.sim-27.json, sim-26.json): 21 scene tests and 3 still tests each, digests equal to the host; stills-27 and stills-26 exit 0 wrote the 10 PNGs under docs/apps/phase-prism/stills/{ios27,ios26}/, byte-identical across runtimes (pp-001 sha256 aa9662da...)
- [ ] T-R03G0804-016 [device] After ImplementationLock-100: frame time and memory of the largest curriculum scene on
  D1–D3 (device campaign evidence id assigned then). Not done in this gate.

## Phase 8: Polish

- [X] T-R03G0804-017 Run `--name ci-local-b` (`swift test --package-path Packages/ExperiencesRound03 --filter
  'HarmonicHelix|PrismSymphony|RippleClockwork|PhasePrism'`, under 540 s) and `--name compile-time` (`swift test -c
  release … --filter PhasePrismSceneTests.probeCompileTimeOfTheLargestLevel`; SC-008 under 50 ms). — Verified 2026-12-10: ci-local-b exit 0 (.autonomy/migration/checks/R03-G08-04.ci-local-b.json): 8 bundles, 1,080 tests, 530 s (about 26.5 min at CI's 3x, below 36); compile-time exit 0: release PROBE scene-compile-ms pp-093 25.0 (SC-008 under 50 ms)
- [X] T-R03G0804-018 Docs: the README R03-G08 row and package table; a `docs/automatedtesting.md` entry; `--name docs`
  (`validate_docs.py`). — Verified 2026-12-10: README R03-G08 row and package table, docs/automatedtesting.md entry; docs exit 0 (.autonomy/migration/checks/R03-G08-04.docs.json)
- [X] T-R03G0804-019 `--name script-tests` (`test_scripts.py`), run alone. — Verified 2026-12-10: script-tests exit 0 (.autonomy/migration/checks/R03-G08-04.script-tests.json), run alone; ledger tree unchanged
- [X] T-R03G0804-020 After the push, read the next `ci` run with `gh run list` and record its outcome (or its state,
  if still running) in research.md. — Verified 2026-12-10: gh run list: ci 48695308445 completed success on every job; pushed 56563e95a, ci 48702447084 queued, recorded in research D10
- [X] T-R03G0804-021 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record. — Verified 2026-12-10: converge round 1 appended T-022 and T-023 (implemented, host-converge exit 0); round 2 converged with nothing appended; catalog exit 0 (.autonomy/migration/checks/R03-G08-04.catalog.json); sealed and recorded

## Traceability

- **FR-R03G0804-001** (purity), **011** (digest, truth untouched, GPU ownership): T-005, T-010, T-011, T-012, T-013,
  T-014, T-015.
- **FR-R03G0804-002 … 007** (mapping, frame, chambers, sources, light, rings, cages): T-004, T-005; edge cases in
  T-008.
- **FR-R03G0804-008** (tier budgets and fallback): T-002, T-006, T-007.
- **FR-R03G0804-009** (closed parts): T-008, T-009.
- **FR-R03G0804-010** (reuse): T-010, T-011.
- **FR-R03G0804-012** (refusals): T-010.
- **No lift** (research D0; §Rejection as a duplicate): T-005 uses only shared shapes.
- **SC-R03G0804-001 … 008**: T-004, T-006, T-008, T-004, T-010/T-015, T-013/T-015, T-010, T-017.

## Dependencies

- T-001 → T-002 (the probe fixes the rows) → T-003.
- US1 (T-004, T-005) comes before US2, US3 and US4: they share the compiler file and agent A writes them in one pass.
- US5 needs US4's bounds and camera (T-011).
- Polish after all stories; T-020 runs while other work continues.

## Parallel execution

- Agents A … C draft at the same time against the contract, since their files are disjoint.
- The lead runs the probe and the host passes while the simulator code is installed.

## Implementation strategy

The MVP is US1 + US2 + US3 (a valid, bounded scene for every level). US4 pins determinism, and US5 proves the picture
through the GL path.

## Phase 9: Convergence

- [X] T-R03G0804-022 Align FR-R03G0804-010 in spec.md and the cache note in contracts/scene.md with research D7 (whole
  chamber and source parts cached by (row, chamber, dial) and (row, packet, harmonic); a setting change builds only
  parts for keys not yet seen, plus the light parts) and add `unchangedChamberPartIsReused` to
  `SceneTests/PhasePrismSceneTests.swift` (after a dial step of chamber 0 on pp-061, every other chamber part's mesh
  digest is equal and `chamberBuilds` rises by exactly 1) per FR-R03G0804-010 (contradicts) — Verified 2026-12-10: FR-010 and the contract's cache note match research D7; unchangedChamberPartIsReused passes in host-converge exit 0 (.autonomy/migration/checks/R03-G08-04.host-converge.json): one new chamber build, every other chamber digest equal
- [X] T-R03G0804-023 Add the closing "judgement <text>" digest line to FR-R03G0804-011 in spec.md and to
  contracts/scene.md, and add `impossibleLevelDigestsApart` to `SceneTests/PhasePrismSceneTests.swift` (the
  `certifiedImpossible` fixture and the same level with `certifiedImpossible: false` give equal parts but different
  digests and judgements) per FR-R03G0804-011 (contradicts) — Verified 2026-12-10: FR-011 and the contract name the closing judgement line; impossibleLevelDigestsApart passes in host-converge exit 0 (.autonomy/migration/checks/R03-G08-04.host-converge.json): equal parts and lights, judgement impossible vs beadDim, digests differ
