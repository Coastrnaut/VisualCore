# Tasks: R03-G10-04 — Standing Wave Garden: procedural geometry scene compiler

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/scene.md](contracts/scene.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G10-04 --name <check> -- <command>`, with
  relative paths only; a new name for every attempt.
- **Commits:** commit after each task with explicit paths and no trailers; push every gate or about 30 minutes when
  `python3 scripts/prepush_scan.py` passes and no CI run is in progress or queued; the API baseline goes with the
  source push; the Polar Waveglass package manifest goes with the adoption commit.
- **Order:** the probe (T-002) runs before the detail rows are fixed; tests are written before the code they prove;
  agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `PolarWaveglass/Scene/PolarWaveglassSceneCompiler.swift`
    (the adoption), `StandingWaveGarden/Core/StandingWaveGardenField.swift` (`profile`),
    `StandingWaveGarden/CoreTests/StandingWaveGardenFieldTests.swift`,
    `StandingWaveGarden/SceneTests/StandingWaveGardenSceneProbeTests.swift`, `docs/api/visualcore-public-api.txt`,
    `docs/apps/polar-waveglass/package-manifest.json`, the READMEs, `docs/automatedtesting.md`, the stills under
    `docs/apps/standing-wave-garden/stills/`, the pinned digest constants after two agreeing host runs, every run and
    every commit.
  - Agent A drafts `StandingWaveGarden/Scene/StandingWaveGardenScene.swift` and
    `StandingWaveGarden/Scene/StandingWaveGardenSceneCompiler.swift`.
  - Agent B drafts `StandingWaveGarden/SceneTests/StandingWaveGardenSceneTests.swift`.
  - Agent C drafts `StandingWaveGarden/Experience/StandingWaveGardenGeometryDrawing.swift` and
    `StandingWaveGarden/ExperienceTests/StandingWaveGardenStillTests.swift`.
  - Agent D drafts `Packages/VisualCore/Sources/VisualCoreScenes/MinimumSpan.swift`,
    `Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement+DialMark.swift`,
    `Packages/VisualCore/Tests/VisualCoreScenesTests/MinimumSpanTests.swift` and
    `Packages/VisualCore/Tests/VisualCoreScenesTests/MeshDialMarkTests.swift`.
- **Fixtures:** the stored curriculum of R03-G10-03 (`StandingWaveGardenCurriculum.load()`, digest pinned there; no
  new seed); hand-built levels with literal walls, beds, seeds and thorns: swg-001's shape (1 wall, 2 beds, 1 seed, no
  thorn); a seed on a wall (height 0, bead only); a seed at a node of its bed (height 0, bead only); a seed of negative
  height with a thorn below the ground line that snags it; a one-height socket (lo = hi) and a one-height thorn; two
  thorns on one seed with touching bands (10 … 20 and 20 … 30); a fixed wall (one allowed position) and a fixed bed
  (one allowed mode) beside adjustable ones; a `certifiedImpossible` level; the rules maximum (width 96; 4 walls of 8
  allowed positions; 5 beds at mode 6 of which 3 adjustable over modes 1 … 6: 8⁴ · 6³ = 884,736 settings, inside the
  Core's 1,000,000 cap; 12 seeds; 12 thorns); synthetic small budgets for the fallback. No random draw is used; every
  test is deterministic.
- **Lessons carried from R03-G08-04 … R03-G09-04:** whole membrane and wall parts are cached by their keys with a
  test that an unchanged part is reused; the digest ends with the "judgement <text>" line; a `certifiedImpossible`
  level digests apart from its physical twin; no two shapes of one merged part share a point (research D3).
- **Tags:** [device] tasks wait for ImplementationLock-100. No [owner] task.
- **Paths:** `Scene`, `SceneTests`, `Experience`, `ExperienceTests`, `Core` and `CoreTests` are under
  `Packages/ExperiencesRound03/StandingWaveGarden/` unless a path says otherwise.

## Analyze amendments (2026-12-25)

- U1: at T-002 the probe's test target `StandingWaveGardenSceneTests` depends only on StandingWaveGardenCore,
  VisualCoreScenes and VisualCoreMath; the `StandingWaveGardenScene` dependency is added with T-008's first sources
  (SwiftPM refuses a target without sources).
- U2: T-003 compares the adjustable dial mark with `Mesh.sphere`'s digest instead of a vertex formula.
- I1: research D6 has no separate fixed-dial check; a moved fixed wall or mode fails its allowed-list check.
- Assumptions to verify: S1 the strip's θ = 0 section vertex is p + (0, 0, +0.20) exactly (side = T × up normalised =
  (0, 0, 1) for a path advancing in +x; sign corrected at implement from the strip source), checked by T-009 within 1e-12; S2 row 3's counts lie inside the shared
  clamps (strip sides 4 … 256, bevel 1 … 16, sphere and capsule ≥ 2).

## Phase 1: Setup

- [X] T-R03G1004-001 (lead) Baseline: VisualCore, VisualCoreRendering, ExperiencesRound03 and `docs/api` are unchanged
  since the R03-G10-03 record apart from spec documents (run `--name baseline` with `git diff --exit-code --stat
  3f8d0dc38 -- Packages docs/api`); no baseline rerun on an unchanged commit. Then
  `Packages/ExperiencesRound03/Package.swift`: add the products and targets `StandingWaveGardenScene` (path
  `StandingWaveGarden/Scene`; deps StandingWaveGardenCore, VisualCoreScenes, VisualCoreMath) and
  `StandingWaveGardenExperience` (path `StandingWaveGarden/Experience`; deps StandingWaveGardenScene,
  StandingWaveGardenCore, VisualCoreScenes, VisualCoreMath, VisualCoreRendering on iOS only), plus
  `StandingWaveGardenSceneTests` (path `StandingWaveGarden/SceneTests`) and `StandingWaveGardenExperienceTests` (path
  `StandingWaveGarden/ExperienceTests`), in the shape of the Polar Waveglass targets of R03-G09-04. The targets are
  added with their first real sources. Proof: the empty diff, then a build exit 0. — Verified 2026-12-25: run-check baseline exit 0 (empty diff since 3f8d0dc38); 4 targets added with their sources (probe test target first, per U1); package builds (probe, host-scene, sim-27, sim-26 exit 0)
- [X] T-R03G1004-002 (lead) Probe first (research D5): `SceneTests/StandingWaveGardenSceneProbeTests.swift` builds,
  from the shared shapes with the sizes of spec clarification 2 (membranes through `Mesh.strip` over an inline copy of
  the rule height, replaced by `StandingWaveGardenField.profile` once T-005 lands), the rules-maximum scene and every
  curriculum scene at its target with each detail row and prints `PROBE vertices <id> tier <t> <count>` for the rules
  maximum and the largest curriculum scene, and `PROBE largest <id>`; it validates every membrane, wall, the seeds,
  sockets and thorns of the rules maximum closed after merging. Expected: rules-maximum row 0 below 52,428 (tier 3's
  budget), counts strictly falling by row; otherwise lower the rows and record it in research D5. Run `--name probe`. — Verified 2026-12-25: run-check probe exit 0: rules maximum 22,459/14,271/11,817/6,101 by row; largest curriculum scene swg-100 14,544 at row 0; parts closed; rows of clarification 3 stand

## Phase 2: Foundational (shared span and dial mark, Core profile, adoption, types)

- [X] T-R03G1004-003 [P] (agent D) Tests first in `Packages/VisualCore/Tests/VisualCoreScenesTests/
  MinimumSpanTests.swift` and `MeshDialMarkTests.swift`:
  - `MinimumSpanTests`: `longSpanIsUnchanged` (low 1, high 3, minimum 0.5 → 1 … 3 exactly); `shortSpanIsWidened`
    (13 ÷ 32 … 13 ÷ 32, minimum 0.08 → centre 13 ÷ 32, length 0.08 within 1e-15); `reversedPairIsSwapped` (3, 1 →
    1 … 3); `negativeMinimumCountsAsZero`; `polarGateExpressionIsReproduced` (for lo, hi in 0 … 255 with lo ≤ hi
    step 17: the result equals Polar Waveglass's `centre ± max((hi − lo) ÷ 128, 0.06)` bit for bit);
  - `MeshDialMarkTests`: `adjustableIsASphere` (vertex count (2s + 1)² for s = 6, bounds centre at `centre` within
    1e-12, radius 0.04; mesh digest equal to `Mesh.sphere(centre:radius:segments:)`'s); `fixedIsACube` (equal to
    `Mesh.bevelledBox` of edge 0.07, bevel 0.015 translated to `centre`,
    mesh digests equal); `bothValidateClosed`; `refusals` (radius 0, NaN centre, sphere segments 0 each throw
    `.invalidInput`).
  Run `--name host-shared`. — Verified 2026-12-25: host-shared exit 1 on a vertex-count assumption (U2), replaced by the digest comparison; host-shared-r2 exit 0 (10 tests)
- [X] T-R03G1004-004 (agent D) `Packages/VisualCore/Sources/VisualCoreScenes/MinimumSpan.swift` and
  `MeshPlacement+DialMark.swift`: `MinimumSpan.widened(low:high:minimumLength:)` and `Mesh.dialMark(at:adjustable:
  radius:cubeSize:cubeBevel:sphereSegments:bevelSegments:)` exactly per research D0 and the contract, with `///` docs
  giving range, cost and determinism. Run `--name host-shared` with T-003, then `--name documented-api` (`python3
  scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes`). — Verified 2026-12-25: host-shared-r2 exit 0; documented-api exit 0
- [X] T-R03G1004-005 (lead) Core profile (research D1): `Core/StandingWaveGardenField.swift` gains `public static func
  profile(_ bed: GardenBed) -> [Int]` ("bed.length + 1 heights for positions bed.left … bed.right; 0 at both ends");
  `CoreTests/StandingWaveGardenFieldTests.swift` gains `profileEqualsTheRule` (for every bed of every curriculum level
  at start and target: count = length + 1, ends 0, and at every seed position inside the bed the profile value equals
  the readout's seed height). Run `--name host-core` (`swift test --package-path Packages/ExperiencesRound03 --filter
  StandingWaveGardenCoreTests`). — Verified 2026-12-25: run-check host-core exit 0 (163 tests in 10 suites incl. profileEqualsTheRule)
- [X] T-R03G1004-006 (lead) Adoption: `PolarWaveglass/Scene/PolarWaveglassSceneCompiler.swift` `mark(at:adjustable:
  detail:)` returns `Mesh.dialMark(at:adjustable:radius: markRadius, cubeSize: markSize, cubeBevel: markBevel,
  sphereSegments:bevelSegments:)`; its gates use `MinimumSpan.widened(low: lo ÷ 64, high: hi ÷ 64, minimumLength:
  0.12)` and its shards `…(minimumLength: 0.06)` with `max(lowerBound, 0)` as the inner radius. Proof:
  `--name polar-unchanged` (`swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglass`, exit 0
  with its pinned scene digests unchanged), then `check_package_manifest.py --experience r03-g09.polar-waveglass
  --write` and `--name manifest-polar` (the check, exit 0; only the compiler's hash moved). — Verified 2026-12-25: polar-unchanged exit 0 (164 + 218 tests incl. pinned scene digests); manifest-polar exit 0 (only the compiler hash moved)
- [X] T-R03G1004-007 (lead) API baseline: `docs/api/visualcore-public-api.txt` gains the `MinimumSpan` and
  `Mesh.dialMark` lines as the tool writes them; `--name api` (`python3 scripts/check_public_api.py`); the VisualCore
  README's VisualCoreScenes row names `MinimumSpan` and `Mesh.dialMark`. — Verified 2026-12-25: baseline +3 lines (MinimumSpan, widened, dialMark); run-check api exit 0; VisualCore README note
- [X] T-R03G1004-008 [P] (agent A) `Scene/StandingWaveGardenScene.swift`: `GardenPartKind` (frame, membrane, wall,
  seeds, sockets, thorns), `GardenColorRole`, `GardenBedRecord` {bed, left, right, mode, amplitude, modeAdjustable},
  `GardenWallRecord` {wall, position, adjustable}, `GardenSeedRecord` {seed, position, place, height, lo, hi,
  inSocket}, `GardenThornRecord` {thorn, seed, lo, hi, low, high, snagged}, `GardenScenePart` {kind, index, role,
  mesh}, `GardenSceneDetail` (`table`: tier 0 (12, 6, 4, 3), tier 1 (10, 5, 3, 2), tier 2 (8, 4, 3, 2), tier 3 (6, 3,
  2, 1), or the probe's corrected rows), `StandingWaveGardenSceneError` (`reasonCode` "r3-g10.scene"; cases `.tier`,
  `.setting(reason:)`, `.budget(tier:vertices:)`, `.mesh(part:reason:)`; conforms to `SceneBudgetFailure`) and
  `GardenSceneSnapshot` (digest computed on read, research D4, header "swg-scene 1", ending with the
  "judgement <text>" line), exactly per the contract. Run with T-010. — Verified 2026-12-25: run-checks host-scene, host-scene-a2, host-scene-r2 exit 0 (25 tests in 2 suites)

## Phase 3: User Story 1 — every level becomes a scene (P1)

Independent test: all 100 curriculum levels compile at start and target settings on tiers 0 … 3 with the right part,
mark, bead, post and band counts.

- [X] T-R03G1004-009 [P] [US1] (agent B) Tests first in `SceneTests/StandingWaveGardenSceneTests.swift`:
  - `everyCurriculumLevelCompiles`: 800 scenes (`StandingWaveGardenCurriculum.load()`, entry `level.startSetting` and
    `target`, tiers 0 … 3); parts in the order frame, membranes 0 … B − 1, walls 0 … W − 1, seeds, sockets, thorns
    (only when the level has thorns) (SC-001);
  - `worldMappingIsExact`: `cellsPerWorld` 8, `heightsPerWorld` 32; `world(position:height:z:)` = (X ÷ 8, h ÷ 32, z)
    (FR-002);
  - `membranePassesThroughEveryCellHeight`: for each bed, at every position X in left … right a membrane vertex lies
    at (X ÷ 8, profile[X − left] ÷ 32, ·) within 1e-12, and 0 at both bounds (FR-004, SC-004, counterexample 1:
    swg-002's target seed 0 at position 12 sits on the table height 12, not the smooth 10.94);
  - `modeMarksShowTheDial`: each membrane carries `mode` marks in a column from y −2.35 spaced 0.10; spheres when the
    bed is adjustable, cubes when fixed (FR-005);
  - `wallsShowTheirState`: a capsule for an adjustable wall, a bevelled box for a fixed one, from y −2.10 to 2.10 at
    x = position ÷ 8; the frame holds one wall mark per allowed position at y −2.20 (FR-005);
  - `seedsRiseToTheirHeights`: one bead per seed at (X ÷ 8, h ÷ 32, 0.30) within 1e-12; a rise from 0 to h when h ≠ 0
    and none when h = 0 (seed on a wall, seed at a node) (FR-006, counterexample 3: swg-098's start seed 4 at
    position 75 rises through thorn 0's band 19 … 26);
  - `postsAndBandsSitOnTheirPlaces`: one socket post per seed spanning lo ÷ 32 … hi ÷ 32 or the minimum 0.08 at z
    −0.30; one thorn band per thorn spanning its band or the minimum 0.06 at z 0.30 + 0.001 · t (FR-007,
    counterexample 2: swg-015's socket 13 … 13, swg-062's thorn −28 … −28);
  - `recordsEqualTheField`: bed, wall, seed and thorn records and the judgement equal the readout, the setting and
    `judge` at start and target of every level (US4 AC3);
  - `oneStepChangesOnlyItsParts`: one move of one dial leaves the frame, the sockets, the thorns' mesh and every other
    membrane and wall mesh equal (US1 AC3). — Verified 2026-12-25: run-checks host-scene, host-scene-a2, host-scene-r2 exit 0 (25 tests in 2 suites)
- [X] T-R03G1004-010 [US1] (agent A) `Scene/StandingWaveGardenSceneCompiler.swift` `compile` per research D2 … D4, D6
  and the contract: validation order of D6; frame end posts, ground line and wall marks; membranes from `Mesh.strip`
  over `StandingWaveGardenField.profile` with mode marks from `Mesh.dialMark`; walls; seed beads and rises; socket
  posts and thorn bands from `MinimumSpan.widened`; records from the field. Run `--name host-scene` with T-009. — Verified 2026-12-25: run-checks host-scene, host-scene-a2, host-scene-r2 exit 0 (25 tests in 2 suites)

## Phase 4: User Story 2 — bounded geometry on every tier (P1)

Independent test: every scene's batch plan is within its tier's "Wave mathematics" budget; the fallback and refusal
are exercised with synthetic budgets.

- [X] T-R03G1004-011 [P] [US2] (agent B) Tests: `everySceneFitsItsTier` (`vertexCount`, `drawCalls` ≤
  `try FamilyBudget.round3(.waveMathematics, tier:)`; tier 3 strictly fewer vertices than tier 0 with the same parts,
  marks, beads, posts and bands and the same cell points; prints `PROBE tier3-ratio <max>`) (SC-002);
  `overBudgetStepsDown` (a budget just below the tier-0 count gives `detailTier` 1 with the same parts and records);
  `tooSmallBudgetIsRefused` (100 vertices gives `.budget`, reason code "r3-g10.scene"). — Verified 2026-12-25: run-checks host-scene, host-scene-a2, host-scene-r2 exit 0 (25 tests in 2 suites)
- [X] T-R03G1004-012 [US2] (agent A) In the compiler: `SceneRowPlan.firstFitting(from: tier, rowCount: 4, budget:,
  as: StandingWaveGardenSceneError.self, …)`, the internal `compile(_:setting:tier:budget:)`, `detailTier`,
  `vertexCount` and `drawCalls`. — Verified 2026-12-25: run-checks host-scene, host-scene-a2, host-scene-r2 exit 0 (25 tests in 2 suites)

## Phase 5: User Story 3 — well-formed meshes (P1)

Independent test: every part of the 800 scenes and of the hand-built edge levels validates closed.

- [X] T-R03G1004-013 [P] [US3] (agent B) Tests: `everyPartIsClosed` over the 800 scenes (SC-003);
  `edgeLevelsAreClosed` with the fixtures of the header at start and every one-move setting on tiers 0 … 3 (smallest:
  6 parts; rules maximum: 13 parts within tier 3's budget; the seed on a wall and at a node with no rise; the negative
  seed snagged below the ground line; the lo = hi post of length 0.08 and band of length 0.06; the touching bands;
  the `certifiedImpossible` level with judgement "impossible"). — Verified 2026-12-25: run-checks host-scene, host-scene-a2, host-scene-r2 exit 0 (25 tests in 2 suites)
- [X] T-R03G1004-014 [US3] (agent A) In the compiler: part names "<kind> <index>" in `.mesh(part:reason:)` through
  `SceneMeshBuild.closed` for every part. — Verified 2026-12-25: run-checks host-scene, host-scene-a2, host-scene-r2 exit 0 (25 tests in 2 suites)

## Phase 6: User Story 4 — the same scene everywhere, separate from the truth (P1)

Independent test: 5 pinned digests on the host, equal on both simulators; play fingerprint unchanged; cache equals
compile; refusals.

- [X] T-R03G1004-015 [P] [US4] (agent B) Tests:
  - `digestsArePinned`: swg-001, swg-021, swg-041, swg-061, swg-081 at their target settings, tier 0; prints
    `PROBE scene-digest <id> <hex>`; constants "RECORD" until two host runs agree (SC-005);
  - `replayGivesOneDigestPerMove`: swg-061's stored `moves` applied with `StandingWaveGardenPuzzle.apply` give an
    equal digest list on a second compile (SC-005);
  - `compilingLeavesThePlayStateUnchanged`: `StandingWaveGardenPlay.fingerprint` before and after (SC-007);
  - `cacheEqualsCompileAndReuses`: `GardenSceneCache` snapshots equal `compile`; after 3 moves `levelBuilds` is 1 per
    row, `membraneBuilds` and `wallBuilds` only for new keys (FR-010);
  - `unchangedPartsAreReused`: after one mode step of a bed on swg-061 every other membrane and every wall mesh digest
    is equal and `membraneBuilds` rises by exactly 1;
  - `partCacheIsCapped`: 300 distinct membrane and wall keys on the rules-maximum fixture leave at most 256 such
    parts per row and snapshots still equal `compile`;
  - `impossibleLevelDigestsApart`: the `certifiedImpossible` fixture and the same level with
    `certifiedImpossible: false` give equal parts but different digests and judgements;
  - `refusals`: tier −1, tier 4, a short walls list, a short modes list, a wall position outside its allowed list, a
    mode outside its allowed list, a moved fixed wall ("wall <i>") and a moved fixed mode ("mode <b>") each throw
    with "r3-g10.scene" in the
    order of research D6 (SC-007, ≥ 5);
  - `probeCompileTimeOfTheLargestLevel`: prints `PROBE scene-compile-ms` for the probe's largest curriculum scene,
    tier 0 (SC-008; printed only). — Verified 2026-12-25: run-checks host-scene, host-scene-a2, host-scene-r2 exit 0 (25 tests in 2 suites)
- [X] T-R03G1004-016 [US4] (agent A) `GardenSceneCache` (research D7, with the 256-part cap), the digest (D4), bounds
  via `MeshBounds.sphere(enclosing:)` and `camera(_:)` via `SphereFraming.authoredCamera(centre:radius:)`. — Verified 2026-12-25: run-checks host-scene, host-scene-a2, host-scene-r2 exit 0 (25 tests in 2 suites)
- [X] T-R03G1004-017 (lead) Run `--name host-scene` twice (`host-scene`, `host-scene-a2`), pin the 5 digests, then
  `--name host-scene-r2` with them. — Verified 2026-12-25: host-scene and host-scene-a2 digests equal; 5 pinned; host-scene-r2 exit 0

## Phase 7: User Story 5 — real stills from the GL renderer (P2)

Independent test: 5 stills per runtime meet the coverage bounds; failure, release and rebuild paths hold.

- [X] T-R03G1004-018 [P] [US5] (agent C) `ExperienceTests/StandingWaveGardenStillTests.swift` (iOS only):
  `stillsMatchTheCPUCoverage` (the five ids at target settings, 256 × 256 through `RenderHost.renderOffscreen`; the
  reference `ProjectedCoverage.mask` with the camera's `projection(aspect: 1) · view()`; drawn ≥ 0.95, stray ≤ 0.02;
  `PROBE still <id> <runtime> sha256=<hex>`; PNGs only under `VC_WRITE_STILLS`) (SC-006); `releaseAndRebuild`
  (release, memory warning, `RenderHost.recreateContext()`); `failureDrawsNothingPartial`. — Verified 2026-12-25: sim-27 and sim-26 exit 0 (3 still tests; drawn 1.0, stray 0.0)
- [X] T-R03G1004-019 [US5] (agent C) `Experience/StandingWaveGardenGeometryDrawing.swift`, a `RenderScene` per the
  contract over `PartMeshDrawing<GardenPartKey>` with the colour roles of spec clarification 5; clear black; memory
  warning observed from `setup` to `teardown`; failure seams internal. — Verified 2026-12-25: sim-27 and sim-26 exit 0 (drawing used by the 3 still tests)
- [X] T-R03G1004-020 (lead) Run `--name sim-27` and `--name sim-26` (`--only-testing StandingWaveGardenSceneTests
  StandingWaveGardenExperienceTests`). Expected: digests equal to the host, stills pass. Then `stills-27`, `stills-26`
  with `TEST_RUNNER_VC_WRITE_STILLS` and commit the 10 PNGs under
  `docs/apps/standing-wave-garden/stills/{ios27,ios26}/`. — Verified 2026-12-25: sim-27/sim-26 exit 0, 25 + 3 tests each, scene digests equal to the host; stills-27/stills-26 exit 0, 10 PNGs committed
- [ ] T-R03G1004-021 [device] After ImplementationLock-100: frame time and memory of the largest curriculum scene on
  D1–D3 (device campaign evidence id assigned then). Not done in this gate.

## Phase 8: Polish

- [X] T-R03G1004-022 Run `--name ci-mirror-c` (the round-three group c CI filter, split by bundle if it nears 540 s);
  `--name host-visualcore-scenes` (`swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests`);
  `--name compile-time` (`swift test -c release … --filter
  StandingWaveGardenSceneTests.probeCompileTimeOfTheLargestLevel`; SC-008 under 50 ms, printed). — Verified 2026-12-25: ci-mirror-c exit 0 (328 s); host-visualcore-scenes exit 0 (815 tests); compile-time without -DVISUALCORE_AUTOMATION failed on a DEBUG-only test kit, compile-time-r2 exit 0, swg-100 19.4 ms in release
- [X] T-R03G1004-023 Reference regression (VisualCore changed): `--name reference-1` (`python3 scripts/release_check.py
  --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean`) and `--name reference-2`
  (`… --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
  projectm-reference-ios26`). — Verified 2026-12-25: reference-1 exit 0, reference-2 exit 0 (4/4 steps)
- [X] T-R03G1004-024 Docs: the README R03-G10 row, the ExperiencesRound03 package row and the VisualCore row; a
  `docs/automatedtesting.md` entry; `--name docs` (`validate_docs.py`). — Verified 2026-12-25: README R03-G10 row and package row; VisualCore README note (T-007); testing doc entry; run-check docs exit 0
- [X] T-R03G1004-025 `--name script-tests-a`, `-b`, `-c` (`test_scripts.py` in its three parts), run alone. — Verified 2026-12-25: script-tests-a, -b, -c exit 0, run alone
- [X] T-R03G1004-026 After the push, read the next `ci` run with `gh run list` and record its outcome (or its state,
  if still running) in research.md. — Verified 2026-12-25: ci 51743314976 pending and 51739091941 queued at the close, state recorded in research.md; push-scan success
- [X] T-R03G1004-027 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record. — Verified 2026-12-25: converge rounds 1–3 appended T-028…T-031, each implemented and run-checked; round 4 appended nothing (converged)

## Traceability

- **FR-R03G1004-001** (purity), **011** (digest, truth untouched, GPU ownership): T-010, T-015 … T-020.
- **FR-R03G1004-002 … 007** (mapping, frame, membranes, walls, seeds, sockets, thorns): T-009, T-010; edge cases in
  T-013.
- **FR-R03G1004-008** (tier budgets and fallback): T-002, T-011, T-012.
- **FR-R03G1004-009** (closed parts): T-013, T-014.
- **FR-R03G1004-010** (reuse, cache): T-015, T-016.
- **FR-R03G1004-012** (refusals): T-015.
- **Lifts, adoption and profile** (research D0, D1; §Rejection as a duplicate): T-003 … T-007, T-022, T-023.
- **SC-R03G1004-001 … 008**: T-009, T-011, T-013, T-009, T-015/T-020, T-018/T-020, T-015, T-022.

## Dependencies

- T-001 → T-002 (the probe fixes the rows) → T-008.
- T-003, T-004 (the shared helpers) → T-006, T-007 and T-010 (the compiler calls them); T-005 → T-010.
- US1 (T-009, T-010) comes before US2, US3 and US4: they share the compiler file and agent A writes them in one pass.
- US5 needs US4's bounds and camera (T-016).
- Polish after all stories; T-026 runs while other work continues.

## Parallel execution

- Agents A … D draft at the same time against the contract, since their files are disjoint; agent A's compiler
  builds against agent D's signatures and the contract's `profile`.
- The lead runs the probe, the Core profile, the adoption and the API baseline while the scene code is drafted.

## Implementation strategy

The MVP is the shared helpers and profile plus US1 + US2 + US3 (a valid, bounded scene for every level). US4 pins
determinism, and US5 proves the picture through the GL path.

## Phase 9: Convergence

- [X] T-R03G1004-028 Correct the sphere vertex count to 4s² + 1 (two poles and 2s − 1 rings of 2s + 1, as
  `Mesh.revolution` lays a semicircle of 2s steps out) in `Mesh.sphere`'s `///` doc
  (`Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement.swift`), in spec §Source facts and in research D5's
  note, and pin it in `MeshDialMarkTests.adjustableIsASphere` per spec §Source facts (contradicts) — Verified 2026-12-25: doc, spec, research corrected to 4s² + 1; count pinned; host-shared-r3 exit 0 (10 tests), documented-api-r2, api-r2 exit 0
- [X] T-R03G1004-029 Align FR-R03G1004-003's "one mark on the ground line" with clarification 2 and the compiler
  (a sphere of radius 0.03 at (p ÷ 8, −2.20, 0) under each allowed position) in spec.md per FR-R03G1004-003
  (contradicts) — Verified 2026-12-25: FR-003 now names the ground line and the marks below it at (p ÷ 8, −2.20, 0) as clarification 2; docs-r2 exit 0

## Phase 10: Convergence

- [X] T-R03G1004-030 Replace plan.md's "the 800-scene sweep inside the 30 s class limit" with the measured bound
  (host-scene, host-scene-a2, host-scene-r2: 38.7–40.0 s for the class on the host; 51–56 s on the simulators; CI
  group c 328 s locally, inside the 540 s run limit) per plan: test budget (contradicts) — Verified 2026-12-25: plan.md states the measured sweep time (host-scene 38.7 s, host-scene-a2 39.9 s, host-scene-r2 40.0 s; sim-27 56 s, sim-26 51 s) and the 540 s bound; docs-r3 exit 0

## Phase 11: Convergence

- [X] T-R03G1004-031 Replace the inline `widened` copy in
  `StandingWaveGarden/SceneTests/StandingWaveGardenSceneProbeTests.swift` with `MinimumSpan.widened` (the probe was
  written before the lift); its four PROBE rows must print unchanged per CLAUDE.md rule 13 and plan: reuse (unrequested) — Verified 2026-12-25: inline copy removed; probe-r2 exit 0, its 9 PROBE lines equal to probe's
