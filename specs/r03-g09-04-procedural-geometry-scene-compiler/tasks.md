# Tasks: R03-G09-04 — Polar Waveglass: procedural geometry scene compiler

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/scene.md](contracts/scene.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G09-04 --name <check> -- <command>`, with
  relative paths only; a new name for every attempt.
- **Commits:** commit after each task with explicit paths and no trailers; push every gate or about 30 minutes when
  `python3 scripts/prepush_scan.py` passes and no CI run is in progress or queued; the API baseline goes with the
  source push.
- **Order:** the probe (T-002) runs before the detail rows are fixed; tests are written before the code they prove;
  agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `HarmonicArchipelago/Scene/
    HarmonicArchipelagoSceneCompiler.swift` (the crown adoption), `SceneTests/PolarWaveglassSceneProbeTests.swift`,
    `docs/api/visualcore-public-api.txt`, `docs/apps/harmonic-archipelago/package-manifest.json`, the READMEs,
    `docs/automatedtesting.md`, the stills under `docs/apps/polar-waveglass/stills/`, the pinned digest constants
    after two agreeing host runs, every run and every commit.
  - Agent A drafts `Scene/PolarWaveglassScene.swift` and `Scene/PolarWaveglassSceneCompiler.swift`.
  - Agent B drafts `SceneTests/PolarWaveglassSceneTests.swift`.
  - Agent C drafts `Experience/PolarWaveglassGeometryDrawing.swift` and
    `ExperienceTests/PolarWaveglassStillTests.swift`.
  - Agent D drafts `Packages/VisualCore/Sources/VisualCoreScenes/MeshOutline+Polar.swift` and
    `Packages/VisualCore/Tests/VisualCoreScenesTests/MeshOutlinePolarTests.swift`.
- **Fixtures:** the stored curriculum of R03-G09-03 (`PolarWaveglassCurriculum.load()`, digest pinned there; no new
  seed); hand-built levels with literal lenses, gates and shards: pw-001's shape (1 lens, 1 gate, no shard); two lenses
  of equal petals and amplitude with twists 12 apart (implement: the table term negates, a constant rim, no crest);
  pw-033 at its start (a plateau at gate 0's spoke 1); a gate window lo = hi; two shards on one sector with touching
  bands (10 … 20 and 20 … 30); a fixed lens (one allowed petals, one allowed amplitude, twist fixed) and an adjustable
  one; a `certifiedImpossible` level; the rules maximum (analysis A1: base 255; 4 lenses at 6 petals with amplitudes 4,
  4, 4, 3 (Σ 15, the most the radius floor allows); lens 0 adjustable in petals 1 … 6, amplitude 1 … 4 and twist, lens 1
  in twist, lens 2 in petals, lens 3 fixed: 576 · 24 · 6 = 82,944 settings, within the core's 1,000,000 cap; 12 gates;
  24 shards, one per sector); synthetic small budgets for the fallback. No random draw is used; every test is
  deterministic.
- **Lessons carried from R03-G08-04's convergence:** whole lens parts are cached by (row, lens, petals, amplitude,
  twist) with a test that an unchanged lens part is reused; the digest ends with the "judgement <text>" line; a
  `certifiedImpossible` level digests apart from its physical twin.
- **Tags:** [device] tasks wait for ImplementationLock-100. No [owner] task.
- **Paths:** `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/PolarWaveglass/`.

## Phase 1: Setup

- [X] T-R03G0904-001 (lead) Baseline: VisualCore, VisualCoreRendering, ExperiencesRound03 and `docs/api` are unchanged
  since the R03-G09-03 record apart from spec documents (`git diff --stat d88ba8a8d HEAD -- Packages docs/api` empty;
  run `--name baseline` with `git diff --exit-code --stat d88ba8a8d -- Packages docs/api`); no baseline rerun on an
  unchanged commit. Then `Packages/ExperiencesRound03/Package.swift`: add the products and targets
  `PolarWaveglassScene` (path `PolarWaveglass/Scene`; deps PolarWaveglassCore, VisualCoreScenes, VisualCoreMath) and
  `PolarWaveglassExperience` (path `PolarWaveglass/Experience`; deps PolarWaveglassScene, PolarWaveglassCore,
  VisualCoreScenes, VisualCoreMath, VisualCoreRendering on iOS only), plus `PolarWaveglassSceneTests` (path
  `PolarWaveglass/SceneTests`) and `PolarWaveglassExperienceTests` (path `PolarWaveglass/ExperienceTests`), in the
  shape of the Phase Prism targets of R03-G08-04 without their later dependencies. The targets are added with their
  first real sources. Proof: the empty diff, then a build exit 0. — Verified 2026-12-11: run-check baseline exit 0 (empty diff since d88ba8a8d); 4 targets added, package builds (probe run-check exit 0)
- [X] T-R03G0904-002 (lead) Probe first (research D5): `SceneTests/PolarWaveglassSceneProbeTests.swift` builds, from
  the shared shapes with the sizes of spec clarification 2 (the outline with an inline copy of research D1's formula,
  replaced by `MeshOutline.polar` once T-004 lands), the rules-maximum scene and every curriculum scene at its target
  with each detail row and prints `PROBE vertices <id> tier <t> <count>` for the rules maximum and the largest
  curriculum scene, and `PROBE largest <id>`; it validates the disk, the rim, one lens and the gates and shards of the
  rules maximum closed after merging. Expected: rules-maximum row 0 below 52,428 (tier 3's budget), counts strictly
  falling; otherwise lower the rows and record it in research D5. Run `--name probe`. — Verified 2026-12-11: run-check probe exit 0: rules maximum 17,333/11,891/8,289/4,447 vertices by row; largest curriculum scene pw-095 18,838 at row 0; parts closed; rows of clarification 3 stand

## Phase 2: Foundational (shared outline, adoption, types)

- [X] T-R03G0904-003 [P] (agent D) Tests first in `Packages/VisualCore/Tests/VisualCoreScenesTests/
  MeshOutlinePolarTests.swift`: `pointsFollowTheFormula` (radii [1, 2, 3, 4], samples 3, from 0.25: 12 points; point
  (j, k) at the angle and radius of research D1, bit-equal to the formula); `spokePointsAreExact` (k = 0 points have
  radius r_j and angle 2π j ÷ m + from, compared bit for bit); `crownExpressionIsReproduced` (radii of Harmonic
  Archipelago's crown shape [0.52, 0.30, 0.42, 0.30, …] with samples 1 and from = 2π · 3 ÷ 16 equal the crown's loop
  `Vec2(r · cos(2π m ÷ count + turn), r · sin(…))` bit for bit); `outlineExtrudesClosed` (24 radii of pw-041's target
  ÷ 64 with samples 8 extrude with caps and validate closed); `refusals` (2 radii, a radius of 0, −1, NaN or ∞,
  samples 0, from NaN each throw `.invalidInput`). Run `--name host-outline`. — Verified 2026-12-11: 5 tests pass (run-check host-outline exit 0)
- [X] T-R03G0904-004 (agent D) `Packages/VisualCore/Sources/VisualCoreScenes/MeshOutline+Polar.swift`:
  `MeshOutline.polar(radii:samples:from:)` exactly per research D1 and the contract, with `///` docs giving range, cost
  and determinism. Run `--name host-outline` with T-003, then `--name documented-api` (`python3
  scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes`). — Verified 2026-12-11: host-outline exit 0; documented-api exit 0
- [X] T-R03G0904-005 (lead) Adoption: `HarmonicArchipelagoSceneCompiler.crown(lobes:step:steps:)` builds its radii list
  (vertex 0 `crownKey` when steps > 1, else even `crownOuter`, odd `crownInner`) and calls
  `MeshOutline.polar(radii:samples: 1, from: turn)`. Proof: `--name harmonic-unchanged` (`swift test --package-path
  Packages/ExperiencesRound03 --filter HarmonicArchipelago`, exit 0 with its pinned scene digests unchanged), then
  `check_package_manifest.py --experience r03-g04.harmonic-archipelago --write` and `--name manifest-harmonic`
  (the check, exit 0; only the compiler's hash moved). — Verified 2026-12-11: harmonic-unchanged exit 0 (306 tests incl. pinned scene digests); manifest-harmonic exit 0 (only the compiler hash moved)
- [X] T-R03G0904-006 (lead) API baseline: `docs/api/visualcore-public-api.txt` gains the `MeshOutline.polar` line as
  the tool writes it; `--name api` (`python3 scripts/check_public_api.py`); the VisualCore README's VisualCoreScenes
  row names `MeshOutline.polar`. — Verified 2026-12-11: baseline +1 line (MeshOutline.polar); run-check api exit 0; VisualCore README note
- [X] T-R03G0904-007 [P] (agent A) `Scene/PolarWaveglassScene.swift`: `PolarPartKind` (frame, disk, rim, lens, gates,
  shards), `PolarColorRole`, `PolarRimRecord` {radii, crests}, `PolarLensRecord` {lens, petals, amplitude, twist,
  petalsAdjustable, amplitudeAdjustable, twistAdjustable}, `PolarGateRecord` {gate, spoke, lo, hi, radius, crest,
  holds}, `PolarShardRecord` {shard, sector, lo, hi, low, high, crossed}, `PolarScenePart` {kind, index, role, mesh},
  `PolarSceneDetail` (`table`: tier 0 (8, 12, 6, 4, 3), tier 1 (6, 10, 5, 3, 2), tier 2 (4, 8, 4, 3, 2), tier 3 (2, 6,
  3, 2, 1), or the probe's corrected rows), `PolarWaveglassSceneError` (`reasonCode` "r3-g09.scene"; cases `.tier`,
  `.setting(reason:)`, `.budget(tier:vertices:)`, `.mesh(part:reason:)`; conforms to `SceneBudgetFailure`) and
  `PolarSceneSnapshot` (digest computed on read, research D4, ending with the "judgement <text>" line), exactly per
  the contract. Run with T-009. — Verified 2026-12-11: run-checks host-scene, host-scene-a2, host-scene-r2 exit 0 (24 tests)

## Phase 3: User Story 1 — every level becomes a scene (P1)

Independent test: all 100 curriculum levels compile at start and target settings on tiers 0 … 3 with the right part,
crest-bead, post and band counts.

- [X] T-R03G0904-008 [P] [US1] (agent B) Tests first in `SceneTests/PolarWaveglassSceneTests.swift`:
  - `everyCurriculumLevelCompiles`: 800 scenes (`PolarWaveglassCurriculum.load()`, entry `level.startSetting` and
    `target`); parts in the order frame, disk, rim, lenses 0 … L − 1, gates, shards (only when the level has shards)
    (SC-001);
  - `worldMappingIsExact`: `unitsPerWorld` 64; `reach` (base + 16 · Σ largest allowed amplitude) ÷ 64; `hubCentre`
    (0.9 (i − (L − 1) ÷ 2), −(R + 0.9), 0); `spokePoint` (radius ÷ 64 at 2π spoke ÷ 24) (FR-002);
  - `outlinePassesThroughEverySpokePoint`: the disk's front-cap vertices include each spoke point within 1e-9, and
    for every sector every outline point's radius lies in that sector's exact sweep ÷ 64 within 1e-9 (FR-004, SC-004,
    counterexample 1: pw-026's shard 0 sector never reaches radius 145 ÷ 64);
  - `crestBeadsSitOnCrestsOnly`: the rim part holds one sphere per crest of the readout, its bounding-box midpoint at
    the crest's spoke point (z 0.12) within 1e-9; none on pw-033's plateau at its start (counterexample 3);
  - `lensesShowTheirDials`: petal-mark count = petals, amplitude-mark count = amplitude, the pointer's far end 0.28
    from the hub centre at the angle 15° · twist; spheres for an adjustable dial, cubes for a fixed one (FR-006);
  - `postsAndBandsSitOnTheirPlaces`: one post per gate on its spoke spanning lo ÷ 64 … hi ÷ 64 or the minimum 0.12;
    one band per shard over its sector between its radii or the minimum width 0.06, at z 0.09 + 0.0005 · shard
    (FR-007, counterexample 2);
  - `recordsEqualTheRim`: rim, lens, gate and shard records and the judgement equal `radii`, `readout`, the setting
    and `judge` at start and target of every level (US4 AC3);
  - `oneStepChangesOnlyItsParts`: a step of one lens's dial leaves the frame, the gates, the shards and every other
    lens mesh equal (US1 AC3). — Verified 2026-12-11: run-checks host-scene, host-scene-a2, host-scene-r2 exit 0 (24 tests)
- [X] T-R03G0904-009 [US1] (agent A) `Scene/PolarWaveglassSceneCompiler.swift` `compile` per research D2 … D4, D6 and
  the contract: validation order of D6; frame hub and spoke marks; disk from `MeshOutline.polar` and
  `Mesh.extrusion`; rim tube and crest beads; lens centre or lock, pointer, petal and amplitude marks; gate posts;
  shard bands from `MeshOutline.annularSector`; records from the rim. Run `--name host-scene` with T-008. — Verified 2026-12-11: run-checks host-scene, host-scene-a2, host-scene-r2 exit 0 (24 tests)

## Phase 4: User Story 2 — bounded geometry on every tier (P1)

Independent test: every scene's batch plan is within its tier's "Wave mathematics" budget; the fallback and refusal
are exercised with synthetic budgets.

- [X] T-R03G0904-010 [P] [US2] (agent B) Tests: `everySceneFitsItsTier` (`vertexCount`, `drawCalls` ≤
  `try FamilyBudget.round3(.waveMathematics, tier:)`; tier 3 strictly fewer vertices than tier 0 with the same parts,
  crest beads, posts and bands and the same 24 spoke points; prints `PROBE tier3-ratio <max>`) (SC-002);
  `overBudgetStepsDown` (a budget just below the tier-0 count gives `detailTier` 1 with the same parts and records);
  `tooSmallBudgetIsRefused` (100 vertices gives `.budget`, reason code "r3-g09.scene"). — Verified 2026-12-11: run-checks host-scene, host-scene-a2, host-scene-r2 exit 0 (24 tests)
- [X] T-R03G0904-011 [US2] (agent A) In the compiler: `SceneRowPlan.firstFitting(from: tier, rowCount: 4, budget:,
  as: PolarWaveglassSceneError.self, …)`, the internal `compile(_:setting:tier:budget:)`, `detailTier`,
  `vertexCount` and `drawCalls`. — Verified 2026-12-11: run-checks host-scene, host-scene-a2, host-scene-r2 exit 0 (24 tests)

## Phase 5: User Story 3 — well-formed meshes (P1)

Independent test: every part of the 800 scenes and of the hand-built edge levels validates closed.

- [X] T-R03G0904-012 [P] [US3] (agent B) Tests: `everyPartIsClosed` over the 800 scenes (SC-003); `edgeLevelsAreClosed`
  with the fixtures of the header at start and every one-move setting on tiers 0 … 3 (smallest: 5 parts; rules
  maximum: 9 parts within tier 3's budget; the constant rim with no crest bead; the lo = hi post of length 0.12; the
  touching bands; the `certifiedImpossible` level with judgement "impossible"). — Verified 2026-12-11: run-checks host-scene, host-scene-a2, host-scene-r2 exit 0 (24 tests)
- [X] T-R03G0904-013 [US3] (agent A) In the compiler: part names "<kind> <index>" in `.mesh(part:reason:)` through
  `SceneMeshBuild.closed` for every part. — Verified 2026-12-11: run-checks host-scene, host-scene-a2, host-scene-r2 exit 0 (24 tests)

## Phase 6: User Story 4 — the same scene everywhere, separate from the truth (P1)

Independent test: 5 pinned digests on the host, equal on both simulators; play fingerprint unchanged; cache equals
compile; refusals.

- [X] T-R03G0904-014 [P] [US4] (agent B) Tests:
  - `digestsArePinned`: pw-001, pw-021, pw-041, pw-061, pw-081 at their target settings, tier 0; prints
    `PROBE scene-digest <id> <hex>`; constants "RECORD" until two host runs agree (SC-005);
  - `replayGivesOneDigestPerMove`: pw-061's stored `moves` applied with `PolarWaveglassPuzzle.apply` give an equal
    digest list on a second compile (SC-005);
  - `compilingLeavesThePlayStateUnchanged`: `PolarWaveglassPlay.fingerprint` before and after (SC-007);
  - `cacheEqualsCompileAndReuses`: `PolarSceneCache` snapshots equal `compile`; after 3 moves `levelBuilds` is 1 per
    row, `rimBuilds` one per snapshot, `lensBuilds` only for new (lens, dials) keys (FR-010);
  - `unchangedLensPartIsReused`: after one dial step of lens 0 on pw-061 every other lens part's mesh digest is equal
    and `lensBuilds` rises by exactly 1 (R03-G08-04 lesson);
  - `lensCacheIsCapped`: 300 distinct lens keys on a rules-maximum fixture leave at most 256 lens parts per row and
    snapshots still equal `compile`;
  - `impossibleLevelDigestsApart`: the `certifiedImpossible` fixture and the same level with
    `certifiedImpossible: false` give equal parts but different digests and judgements (R03-G08-04 lesson);
  - `refusals`: tier −1, tier 4, a short petals list, a short amplitudes list, a short twists list, petals outside
    the allowed list, an amplitude outside it, a twist of 24 and a moved fixed twist each throw with "r3-g09.scene"
    in the order of research D6 (SC-007, ≥ 5);
  - `probeCompileTimeOfTheLargestLevel`: prints `PROBE scene-compile-ms` for the probe's largest curriculum scene,
    tier 0 (SC-008; printed only). — Verified 2026-12-11: run-checks host-scene, host-scene-a2, host-scene-r2 exit 0 (24 tests)
- [X] T-R03G0904-015 [US4] (agent A) `PolarSceneCache` (research D7, with the 256-part cap), the digest (D4), bounds via
  `MeshBounds.sphere(enclosing:)` and `camera(_:)` via `SphereFraming.authoredCamera(centre:radius:)`. — Verified 2026-12-11: run-checks host-scene, host-scene-a2, host-scene-r2 exit 0 (24 tests)
- [X] T-R03G0904-016 (lead) Run `--name host-scene` twice (`host-scene`, `host-scene-a2`), pin the 5 digests, then
  `--name host-scene-r2` with them. — Verified 2026-12-11: host-scene and host-scene-a2 digests equal; 5 pinned; host-scene-r2 exit 0

## Phase 7: User Story 5 — real stills from the GL renderer (P2)

Independent test: 5 stills per runtime meet the coverage bounds; failure, release and rebuild paths hold.

- [X] T-R03G0904-017 [P] [US5] (agent C) `ExperienceTests/PolarWaveglassStillTests.swift` (iOS only):
  `stillsMatchTheCPUCoverage` (the five ids at target settings, 256 × 256 through `RenderHost.renderOffscreen`; the
  reference `ProjectedCoverage.mask` with the camera's `projection(aspect: 1) · view()`; drawn ≥ 0.95, stray ≤ 0.02;
  `PROBE still <id> <runtime> sha256=<hex>`; PNGs only under `VC_WRITE_STILLS`) (SC-006); `releaseAndRebuild`
  (release, memory warning, `RenderHost.recreateContext()`); `failureDrawsNothingPartial`. — Verified 2026-12-11: sim-27 and sim-26 exit 0 (3 still tests; drawn 1.0, stray 0.0)
- [X] T-R03G0904-018 [US5] (agent C) `Experience/PolarWaveglassGeometryDrawing.swift`, a `RenderScene` per the contract
  over `PartMeshDrawing<PolarPartKey>` with the colour roles of spec clarification 5; clear black; memory warning
  observed from `setup` to `teardown`; failure seams internal. — Verified 2026-12-11: sim-27, sim-26, stills-27, stills-26 exit 0
- [X] T-R03G0904-019 (lead) Run `--name sim-27` and `--name sim-26` (`--only-testing PolarWaveglassSceneTests
  PolarWaveglassExperienceTests`). Expected: digests equal to the host, stills pass. Then `stills-27`, `stills-26` with
  `TEST_RUNNER_VC_WRITE_STILLS` and commit the 10 PNGs under `docs/apps/polar-waveglass/stills/{ios27,ios26}/`. — Verified 2026-12-11: sim-27/sim-26 exit 0, 27 tests each, scene digests equal to the host; stills-27/stills-26 exit 0, 10 PNGs committed
- [ ] T-R03G0904-020 [device] After ImplementationLock-100: frame time and memory of the largest curriculum scene on
  D1–D3 (device campaign evidence id assigned then). Not done in this gate.

## Phase 8: Polish

- [X] T-R03G0904-021 Run `--name ci-local-a` (`swift test --package-path Packages/ExperiencesRound03 --filter
  'BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago'`) and `--name ci-local-b` (`… --filter
  'HarmonicHelix|PrismSymphony|RippleClockwork|PhasePrism|PolarWaveglass'`), each under 540 s or split by bundle;
  `--name host-visualcore-scenes` (`swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests`);
  `--name compile-time` (`swift test -c release … --filter
  PolarWaveglassSceneTests.probeCompileTimeOfTheLargestLevel`; SC-008 under 50 ms, printed). — Verified 2026-12-11: ci-local-a exit 0; ci-local-b timed out at 560 s with every reached suite passing, split into ci-local-b1 and ci-local-b2, both exit 0 (CI split likewise); host-visualcore-scenes exit 0 (800 tests); compile-time-r2 exit 0, pw-095 24.3 ms in release (compile-time without -DVISUALCORE_AUTOMATION failed on Harmonic Helix's DEBUG-only test kit)
- [X] T-R03G0904-022 Reference regression (VisualCore changed): `--name reference-1` (`python3 scripts/release_check.py
  --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean`) and `--name reference-2`
  (`… --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
  projectm-reference-ios26`). — Verified 2026-12-11: reference-1 exit 0, reference-2 exit 0 (4/4 steps)
- [X] T-R03G0904-023 Docs: the README R03-G09 row, the ExperiencesRound03 package row and the VisualCore row; a
  `docs/automatedtesting.md` entry; `--name docs` (`validate_docs.py`). — Verified 2026-12-11: README R03-G09 row, package row and VisualCore row; testing doc entry; run-check docs exit 0
- [X] T-R03G0904-024 `--name script-tests` (`test_scripts.py`), run alone. — Verified 2026-12-11: run-check script-tests exit 0, run alone
- [X] T-R03G0904-025 After the push, read the next `ci` run with `gh run list` and record its outcome (or its state,
  if still running) in research.md. — Verified 2026-12-11: 48804307505 success; 48826083673 queued at the close, state recorded in research.md
- [X] T-R03G0904-026 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record. — Verified 2026-12-11: converge round 1 appended T-027 (done); round 2 converged; run-check catalog exit 0

## Traceability

- **FR-R03G0904-001** (purity), **011** (digest, truth untouched, GPU ownership): T-009, T-014, T-015, T-016, T-017,
  T-018, T-019.
- **FR-R03G0904-002 … 007** (mapping, frame, disk, rim, lenses, gates, shards): T-008, T-009; edge cases in T-012.
- **FR-R03G0904-008** (tier budgets and fallback): T-002, T-010, T-011.
- **FR-R03G0904-009** (closed parts): T-012, T-013.
- **FR-R03G0904-010** (reuse, cache): T-014, T-015.
- **FR-R03G0904-012** (refusals): T-014.
- **Lift and adoption** (research D0, D1; §Rejection as a duplicate): T-003 … T-006, T-021, T-022.
- **SC-R03G0904-001 … 008**: T-008, T-010, T-012, T-008, T-014/T-019, T-017/T-019, T-014, T-021.

## Dependencies

- T-001 → T-002 (the probe fixes the rows) → T-007.
- T-003, T-004 (the shared outline) → T-005, T-006 and T-009 (the compiler calls it).
- US1 (T-008, T-009) comes before US2, US3 and US4: they share the compiler file and agent A writes them in one pass.
- US5 needs US4's bounds and camera (T-015).
- Polish after all stories; T-025 runs while other work continues.

## Parallel execution

- Agents A … D draft at the same time against the contract, since their files are disjoint; agent A's compiler
  builds against agent D's signature.
- The lead runs the probe, the adoption and the API baseline while the scene code is drafted.

## Implementation strategy

The MVP is the shared outline plus US1 + US2 + US3 (a valid, bounded scene for every level). US4 pins determinism, and
US5 proves the picture through the GL path.

## Phase 9: Convergence

- [X] T-R03G0904-027 Align FR-R03G0904-006's wording ("its amplitude as a count of rings") with spec clarification 2
  and the built lens part (a column of `amplitude` marks under the hub, spheres when adjustable, cubes when fixed) in
  specs/r03-g09-04-procedural-geometry-scene-compiler/spec.md per FR-R03G0904-006 (contradicts) — Verified 2026-12-11: FR-006 names the amplitude marks of clarification 2; spec lines within 120
