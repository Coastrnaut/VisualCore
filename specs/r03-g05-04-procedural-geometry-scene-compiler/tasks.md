# Tasks: R03-G05-04 — Color Alchemy Spires: procedural geometry scene compiler

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/scene.md](contracts/scene.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G05-04 --name <check> -- <command>`, with
  relative paths only.
- **Commits:** commit after each task with explicit paths and no trailers; push every gate or about 30 minutes when
  `python3 scripts/prepush_scan.py` passes.
- **Order:** the probe (T-002) runs before the detail rows are fixed; tests are written before the code they prove;
  agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `SceneTests/ColorAlchemySpiresSceneProbeTests.swift`,
    the API baseline, the package manifests, the READMEs, `docs/automatedtesting.md`, the stills under
    `docs/apps/color-alchemy-spires/stills/`, the pinned digest constants after two agreeing host runs, every run and
    every commit.
  - Agent A drafts `VisualCoreScenes/SceneMeshText.swift`, the additions to `VisualCoreScenes/MeshBounds.swift` and
    `VisualCoreScenes/MeshPlacement.swift`, and `VisualCoreScenesTests/SceneMeshTextTests.swift`.
  - Agent B drafts `Scene/ColorAlchemySpiresScene.swift` and `Scene/ColorAlchemySpiresSceneCompiler.swift`.
  - Agent C drafts `SceneTests/ColorAlchemySpiresSceneTests.swift`.
  - Agent D drafts `Experience/ColorAlchemySpiresGeometryDrawing.swift` and
    `ExperienceTests/ColorAlchemySpiresStillTests.swift`.
  - Agent E edits `HarmonicHelix/Scene/HarmonicHelixSceneCompiler.swift` and
    `RippleClockwork/Scene/RippleClockworkSceneCompiler.swift`.
  - Agent F edits `PrismSymphony/Scene/PrismSymphonySceneCompiler.swift` and
    `HarmonicArchipelago/Scene/HarmonicArchipelagoSceneCompiler.swift`.
- **Fixtures:** the stored curriculum of R03-G05-03 (`ColorAlchemySpiresCurriculum.json`, digest pinned there; no new
  seed); hand-built levels with literal cells for edge cases (2 × 2 with one beam; 6 × 6 with 12 beams and every
  plinth 3 discs high; a rock on a beam line; a fixed spire; an exhausted tray kind; six kinds for all glyphs 3 … 8);
  synthetic small budgets for the fallback. No random draw is used; every test is deterministic.
- **Tags:** [device] tasks wait for ImplementationLock-100. No [owner] task.
- **Paths:** `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/ColorAlchemySpires/`; the shared files under
  `Packages/VisualCore/Sources/VisualCoreScenes/` and `Packages/VisualCore/Tests/VisualCoreScenesTests/`.

## Phase 1: Setup

- [X] T-R03G0504-001 (lead) Baseline: VisualCore, VisualCoreRendering and ExperiencesRound03 are unchanged since the
  R03-G05-03 record (de3e68db5) except spec documents; no baseline rerun on an unchanged commit. Then
  `Packages/ExperiencesRound03/Package.swift`: add the products and targets `ColorAlchemySpiresScene` (path
  `ColorAlchemySpires/Scene`; deps ColorAlchemySpiresCore, VisualCoreScenes, VisualCoreMath) and
  `ColorAlchemySpiresExperience` (path `ColorAlchemySpires/Experience`; deps ColorAlchemySpiresScene,
  ColorAlchemySpiresCore, VisualCoreScenes, VisualCoreMath, VisualCoreRendering on iOS only), plus
  `ColorAlchemySpiresSceneTests` and `ColorAlchemySpiresExperienceTests`, in the shape of the Harmonic Archipelago
  targets. Expected: `swift build --build-tests` succeeds on the host; experience sources are wrapped in
  `#if os(iOS)`. Proof: `git diff --stat de3e68db5 HEAD -- Packages` empty before the edit; the build exit 0. — Verified 2026-12-05: `git diff --stat de3e68db5 9a5ef303c -- Packages` empty; Package.swift has the four targets and `swift build --build-tests` succeeds (module notes ColorAlchemySpiresSceneModule.swift and ColorAlchemySpiresExperienceModule.swift keep the new targets non-empty).
- [X] T-R03G0504-002 (lead) Probe first (research D5): `SceneTests/ColorAlchemySpiresSceneProbeTests.swift` builds
  the largest shape (6 × 6, every plinth 3 discs of kind 5 (8 sides), 12 beams of 6 cells, a tray of 6 kinds with 9
  discs each) from the shared shapes with each detail row of clarification 4 and prints
  `PROBE scene-vertices <row> <count>`. Expected: row 0 below 39,321 and the counts falling strictly from row 0 to
  row 3; otherwise lower only the tube and sphere columns and record it in research D5. Run `--name probe`. — Verified 2026-12-05: probe exit 0: PROBE scene-vertices 13,932 / 12,636 / 11,532 / 10,620 for rows 0 … 3 (row 0 below 39,321, strictly falling); the rows of clarification 4 stand.

## Phase 2: Foundational (shared lifts and types)

- [X] T-R03G0504-003 [P] (agent A) The five lifted helpers per research D8 and the contract:
  `SceneMeshText.swift` with `MeshError.summary` (`.budget(v, i, _)` → "mesh budget exceeded: v vertices, i indices";
  `.invalidInput(t)` → t), `BatchPlanError.summary` (the five texts of the copies) and `MeshReport.firstLine` (the
  first line of `description`, or "invalid mesh"); `MeshBounds.sphere(enclosing:)` (joint box midpoint, largest
  distance; origin and 0 for no position; the body of the Prism Symphony copy verbatim, so the arithmetic order and
  the digests stay byte-identical; analyze A2);
  `Mesh.laidFlat()` ((x, y, z) → (x, z, −y) on positions and normals, every
  other field unchanged). Tests in `SceneMeshTextTests.swift`: each summary text per case; `firstLine` of a one-line,
  multi-line and empty description; the sphere of one and of several meshes and of none; `laidFlat` of an extruded
  triangle validates closed with the same winding, and four applications give back the original. `///` on every
  public declaration. Run `--name host-text`. — Verified 2026-12-05: host-text exit 0, 8 SceneMeshTextTests (summaries, firstLine, sphere(enclosing:), laidFlat); laidFlat maps positions and normals in separate loops so differing counts never trap (implement-log I1); both runtimes in T-019.
- [X] T-R03G0504-004 [P] (agent B) `Scene/ColorAlchemySpiresScene.swift`: `SpirePartKind` (plinth, rock, fixed,
  beam, tray), `SpireColorRole`, `SpireScenePart` {kind, index, role, mesh, hues}, `SpireSceneDetail` (`table` rows
  of clarification 4: tier 0 (12, 12, 6), tier 1 (10, 10, 5), tier 2 (8, 8, 4), tier 3 (6, 6, 3), or the probe's
  corrected rows), `ColorAlchemySpiresSceneError` (`reasonCode` "r3-g05.scene"; cases `.tier`,
  `.stacks(cell:reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`) and `SpireSceneSnapshot` (bounds centre
  and radius; digest computed on read), exactly per the contract. Run `--name host-scene` with T-005. — Verified 2026-12-05: the types per the contract; host-scene-r3 exit 0.

## Phase 3: User Story 1 — every level becomes a scene (P1)

Independent test: all 100 curriculum levels compile at start and target stacks on tiers 0 … 3 with the right part
counts, glyphs and beam paths.

- [X] T-R03G0504-005 [P] [US1] (agent C) Tests first in `SceneTests/ColorAlchemySpiresSceneTests.swift`:
  - `everyCurriculumLevelCompiles`: 800 scenes; R · C cell parts row-major with the kind of each cell, one beam part
    per beam in level order, one tray part, indices in order (SC-001);
  - `worldMappingIsExact`: on a 3 × 4 board cell (0, 0) centred at (−1.5, ·, −1) and cell (2, 3) at (1.5, ·, 1);
    disc slot i spans y 0.12 + 0.20 i … 0.28 + 0.20 i (FR-002);
  - `discGlyphsHaveKPlusThreeSides`: the disc of kind k has (k + 3)-fold outline vertices on every tier, vertex 0 to
    −z, circumradius 0.34 − 0.04 i (FR-003, counterexample 2);
  - `beamsAreStraightThroughCellCentres`: every tube ring centre of a beam lies on its line at y 0.20 + 0.20 h within
    1e-9, from 0.75 before the first centre to 0.75 after the last (FR-005, counterexample 1);
  - `beamHuesEqualTheTrace`: at start and target stacks of every level,
    `hues == [source.rawValue] + trace.map(\.rawValue)` (SC-004;
    analyze A3);
  - `trayShowsTrayLeft`: discs per slot equal `trayLeft`; an exhausted kind keeps its pad (FR-006). — Verified 2026-12-05: 18 tests in ColorAlchemySpiresSceneTests; host-scene, -2, -r3 exit 0 (beam ring deviation 2.2e-16).
- [X] T-R03G0504-006 [US1] (agent B) `Scene/ColorAlchemySpiresSceneCompiler.swift` `compile` per research D1 … D4:
  validation order of D7; plinth = cut-square base (extruded 0.10, laid flat, centred y 0.05) merged with its discs
  bottom first; rock = revolution of (0, 0) → (0.40, 0) → (0.42, 0.10) → (0.30, 0.26) → (0, 0.34); fixed = base,
  discs and the tip revolution of (0, 0) → (0.18, 0) → (0, 0.30) 0.02 above the top disc; beam = `Mesh.tube`
  (radius 0.045, caps) through emitter, centres and receiver merged with two spheres of radius 0.10; tray at
  z = (R − 1) ÷ 2 + 1.10, slot x = (k − (K − 1) ÷ 2) · 0.90, pads r 0.36 depth 0.04, discs r 0.28 depth 0.05 at
  y 0.06 + 0.07 j; disc and pad orientation through `Mesh.laidFlat()`. Expected: T-005 passes. — Verified 2026-12-05: host-scene-r3 exit 0; 800 scenes compile in 8.0 s.

## Phase 4: User Story 2 — bounded geometry on every tier (P1)

Independent test: every scene's batch plan is within its tier's "Chromatic logic" budget; the fallback and refusal
are exercised with synthetic budgets.

- [X] T-R03G0504-007 [P] [US2] (agent C) Tests:
  - `everySceneFitsItsTier`: `vertexCount` and `drawCalls` ≤ `FamilyBudget.round3(.chromaticLogic, tier:)`; for
    every level tier-3 vertices strictly fewer than tier 0 with the same disc, base and pad vertices; prints
    `PROBE tier3-ratio <max>` (SC-002);
  - `overBudgetStepsDown`: an internal budget just below the tier-0 count gives `detailTier` 1 with the same parts,
    glyphs and hues;
  - `tooSmallBudgetIsRefused`: a budget of 100 vertices gives `.budget` with reason code "r3-g05.scene". — Verified 2026-12-05: PROBE tier3-ratio 0.600; host-scene-r3 exit 0.
- [X] T-R03G0504-008 [US2] (agent B) In the compiler: `BatchPlanner.plan` with one opaque identity `DrawItem` per
  part; step down the rows until the plan fits; past row 3 throw `.budget(tier:vertices:)`; record `detailTier`,
  `vertexCount` and `drawCalls`; plan errors through `BatchPlanError.summary`. — Verified 2026-12-05: host-scene-r3 exit 0.

## Phase 5: User Story 3 — well-formed meshes (P1)

Independent test: every part of the 800 scenes and of the edge-case levels validates closed.

- [X] T-R03G0504-009 [P] [US3] (agent C) Tests: `everyPartIsClosed` over the 800 scenes (SC-003);
  `edgeCaseLevelsAreClosed` with the hand-built fixtures (2 × 2 one beam of 3 segments; 6 × 6 with 49 parts within
  tier 3; a rock on a beam line drawn under the segment; a fixed spire with its tip; an exhausted tray kind; six
  kinds). — Verified 2026-12-05: 13,528 closed parts and the edge levels (6 × 6 as 18 plinths and 18 fixed spires, implement-log I4); host-scene-r3 exit 0.
- [X] T-R03G0504-010 [US3] (agent B) In the compiler: validate each part with `requireClosed: true` and throw
  `.mesh(part: "<kind> <index>", reason:)` with `MeshReport.firstLine` or `MeshError.summary`. — Verified 2026-12-05: host-scene-r3 exit 0 (implement-log I2 adds the tray refusal).

## Phase 6: User Story 4 — the same scene everywhere, separate from the truth (P1)

Independent test: 5 pinned digests on the host, equal on both simulators; play fingerprint unchanged; cache equals
compile; refusals.

- [X] T-R03G0504-011 [P] [US4] (agent C) Tests:
  - `digestsArePinned`: cas-001, cas-021, cas-041, cas-061 and cas-081 at their target stacks, tier 0; prints
    `PROBE scene-digest <id> <hex>`; the constants are "RECORD" until two host runs agree (SC-005);
  - `replayGivesOneDigestPerStep`: cas-021's witness applied move by move gives an equal digest list on a second
    compile;
  - `compilingLeavesThePlayStateUnchanged`: the play state's fingerprint before and after (SC-007);
  - `cacheEqualsCompileAndReuses`: `SpireSceneCache` snapshots equal `compile`; over 3 stack changes level parts are
    built once per row and only the changed plinths and the tray are rebuilt (FR-009);
  - `refusals`: tier −1, tier 4, a wrong cell count, a disc on a rock, a changed fixed spire, a stack above the
    heights and a kind outside the tray each throw with "r3-g05.scene" in the order of research D7 (SC-007, ≥ 5);
  - `probeCompileTimeOfTheLargestLevel`: prints `PROBE scene-compile-ms` for the curriculum level with the most
    vertices at tier 0 (SC-008; printed only). — Verified 2026-12-05: digests pinned, replay, fingerprint, cache (cas-022: levelBuilds 4, plinthBuilds 35, trayBuilds 7) and 18 refusals; compile 57.8 ms in debug (release in T-021).
- [X] T-R03G0504-012 [US4] (agent B) `SpireSceneCache` (research D9), the digest per research D6, the snapshot's
  bounds via `MeshBounds.sphere(enclosing:)` and `camera(_:)` via `SphereFraming.authoredCamera(centre:radius:)`. — Verified 2026-12-05: host-scene-r3 exit 0 (implement-log I3).
- [X] T-R03G0504-013 (lead) Run `--name host-scene` twice, pin the 5 digests, and run `--name host-scene-r3` with
  them pinned. Expected: all pass, each class under 30 s (research D9). — Verified 2026-12-05: host-scene and host-scene-2 agreed on the 5 digests; pinned; host-scene-r3 exit 0 in 9.4 s.

## Phase 7: Lifted-helper adoption (shared reuse, FR-011 and the duplicate rule)

Independent test: the four earlier compilers forward to the shared helpers with their pinned scene digests and refusal
texts unchanged.

- [X] T-R03G0504-014 [P] (agent E) In `HarmonicHelixSceneCompiler.swift` and `RippleClockworkSceneCompiler.swift`:
  `describe(MeshError)` and `describe(BatchPlanError)` become one-line forwards to `.summary`; the report's first
  line becomes `report.firstLine`. No other change. — Verified 2026-12-05: HarmonicHelix and RippleClockwork forward describe ×2 and the report line; host-adopt exit 0.
- [X] T-R03G0504-015 [P] (agent F) In `PrismSymphonySceneCompiler.swift` and `HarmonicArchipelagoSceneCompiler.swift`:
  the same forwards, `bounds(parts)` → `MeshBounds.sphere(enclosing: parts.map(\.mesh))`, and Harmonic Archipelago's
  crown loop → `mesh.laidFlat()`. No other change. — Verified 2026-12-05: PrismSymphony and HarmonicArchipelago forward describe ×2, the report line and bounds; HA crown uses laidFlat(); the two bounds copies were identical; host-adopt exit 0.
- [X] T-R03G0504-016 (lead) Run `--name host-adopt` (the four games' scene tests on the host, digests pinned and
  unchanged) and `--name manifest-hh`, `manifest-rc`, `manifest-ps`, `manifest-ha` (`check_package_manifest.py
  --experience <id> --write` then the check; the rewritten manifests committed with the forwards). — Verified 2026-12-05: host-adopt exit 0 (the four games' scene tests with their pinned digests and refusal texts unchanged); manifest-hh, -rc, -ps, -ha exit 0 after --write.

## Phase 8: User Story 5 — real stills from the GL renderer (P2)

Independent test: 5 stills per runtime meet the coverage bounds; failure, release and rebuild paths hold.

- [X] T-R03G0504-017 [P] [US5] (agent D) `ExperienceTests/ColorAlchemySpiresStillTests.swift` (iOS only):
  `stillsMatchTheCPUCoverage` (the 5 levels at 256 × 256 through `RenderHost.renderOffscreen`; the reference is
  `ProjectedCoverage.mask` of the snapshot's meshes with the camera's `projection(aspect: 1) · view()`; drawn ≥ 0.95,
  stray ≤ 0.02; `PROBE still <id> <runtime> sha256=<hex>`; PNGs under `VC_WRITE_STILLS`) (SC-006);
  `releaseAndRebuild` (release, memory warning, `RenderHost.recreateContext()`); `updateRebuildsOnlyChangedParts`
  (one plinth's stack); `failureDrawsNothingPartial`. — Verified 2026-12-05: sim-27 and sim-26 exit 0, 4 still tests, drawn 1.0 and stray 0.0 for all 5 levels.
- [X] T-R03G0504-018 [US5] (agent D) `Experience/ColorAlchemySpiresGeometryDrawing.swift`, a `RenderScene` per the
  contract over `PartMeshDrawing<SpirePartKey>` (an internal key of part kind and index) with the colour roles of
  clarification 5; clear black; the failure seams (internal); memory warning observed from `setup` to `teardown`. — Verified 2026-12-05: sim-27 and sim-26 exit 0 (release, rebuild, update and failure paths).
- [X] T-R03G0504-019 (lead) Run `--name sim-27` and `--name sim-26` (`--only-testing ColorAlchemySpiresSceneTests
  ColorAlchemySpiresExperienceTests`, the experience class in its own process if needed) and `--name scenes-27`,
  `scenes-26` for `VisualCoreScenesTests` in the VisualCore package scheme. Expected: digests equal to the host, the
  stills pass. Then write the 10 PNGs with `TEST_RUNNER_VC_WRITE_STILLS` and commit them under
  `docs/apps/color-alchemy-spires/stills/{ios27,ios26}/`. — Verified 2026-12-05: sim-27, sim-26 exit 0 with the host's 5 digests; scenes-27, scenes-26 exit 0 (563 tests); stills-27, stills-26 wrote 10 PNGs, equal SHA-256 on both runtimes.
- [ ] T-R03G0504-020 [device] After ImplementationLock-100: frame time and memory of a band-5 scene on D1–D3 (device
  campaign evidence id to be assigned then). Not done in this gate.

## Phase 9: Polish

- [X] T-R03G0504-021 Run `--name ci-local -- swift test --package-path Packages/ExperiencesRound03` and
  `--name compile-time -- swift test -c release --package-path Packages/ExperiencesRound03 --filter
  ColorAlchemySpiresSceneTests.probeCompileTimeOfTheLargestLevel` (SC-008 under 50 ms in a release build). — Verified 2026-12-05: ci-local exit 0 in 537 s; compile-time exit 0, PROBE scene-compile-ms 6.427 in release (cas-091, 5,022 vertices).
- [X] T-R03G0504-022 VisualCore changed: `--name baseline-host` (`swift test --package-path Packages/VisualCore`),
  `check_public_api.py --update` then a passing `--name api`, `--name documented-api-scenes` for the new sources, and
  the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-05: baseline-host exit 0 (no failure), api exit 0 after the baseline update, documented-api-scenes and documented-api-cas exit 0, reference-1 and reference-2 exit 0 (4/4 steps).
- [X] T-R03G0504-023 Docs: the VisualCore README names the five lifted helpers; the README R03-G05 row and package
  table; `docs/automatedtesting.md`; then `--name docs`. — Verified 2026-12-05: VisualCore README (five helpers), README R03-G05 row, docs/automatedtesting.md; docs and docs-2 exit 0.
- [X] T-R03G0504-024 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-05: script-tests exit 0, run alone.
- [X] T-R03G0504-025 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then
  `build_catalog.py --check` (`--name catalog`, last), seal and record. — Verified 2026-12-05: converge round 1 appended T-026…T-028 (done); round 2 found 0 gaps (FR-001…012, SC-001…008 against source and logs); catalog check, seal and record follow.

## Traceability

- **FR-R03G0504-001** (purity), **FR-R03G0504-010** (digest) and **FR-R03G0504-011** (truth untouched): T-006,
  T-011, T-012 and T-013.
- **FR-R03G0504-002 … 006** (mapping, glyphs, cells, beams, tray): T-005 and T-006; edge cases in T-009.
- **FR-R03G0504-007** (tier budgets and fallback): T-002, T-007 and T-008.
- **FR-R03G0504-008** (closed parts): T-009 and T-010.
- **FR-R03G0504-009** (reuse): T-011 and T-012.
- **FR-R03G0504-011** (GPU ownership, shared part drawing and coverage): T-017, T-018 and T-019.
- **FR-R03G0504-012** (refusals): T-011.
- **Lifted helpers** (clarification 5; §Rejection as a duplicate): T-003, T-014, T-015, T-016 and T-022.
- **SC-R03G0504-001 … 008**: T-005, T-007, T-009, T-005, T-011/T-019, T-017/T-019, T-011 and T-021.

## Dependencies

- T-001 → T-002 (the probe fixes the rows) → T-003, T-004.
- T-003 blocks T-006 (`laidFlat`, the summaries), T-012 (`MeshBounds.sphere`) and T-014, T-015.
- US1 (T-005, T-006) comes before US2, US3 and US4: they share the compiler file and agent B writes them in one pass.
- US5 needs US4's bounds and camera (T-012).
- The polish tasks come after all stories.

## Parallel execution

- Agents A … F draft at the same time against the contract, since their files are disjoint.
- The lead runs the probe and the host passes while the simulator code is installed.

## Implementation strategy

The MVP is the lifted helpers and US1 + US2 + US3 (a valid, bounded scene for every level). US4 pins determinism,
the adoption proves the lifts byte-identical, and US5 proves the picture through the GL path.

## Phase 10: Convergence

- [X] T-R03G0504-026 Confirm with `gh run list` that a `ci` run including the new ColorAlchemySpiresScene and
  ColorAlchemySpiresExperience targets passes, and record the `round03-host-tests` job duration against its 45-minute
  limit (split the job if it is above 80 %) per plan §Test plan (partial) — Verified 2026-12-05: CI run 47485184592 (at 201308280, with both new targets) completed success; round03-host-tests 25 m 16 s, 56 % of its 45-minute limit, so no split.
- [X] T-R03G0504-027 Add the overdrawn-tray refusal `.stacks(cell: -1, reason: "tray")` (after the per-cell checks)
  to research D7 and to the validation rule of contracts/scene.md per implement-log I2 (partial) — Verified 2026-12-05: research D7 and contracts/scene.md name the tray refusal; the refusal tests cover it (host-scene-r4 exit 0).
- [X] T-R03G0504-028 Remove the comment-only `Scene/ColorAlchemySpiresSceneModule.swift` and
  `Experience/ColorAlchemySpiresExperienceModule.swift`, now that both targets have real sources, per plan §Project
  Structure (unrequested) — Verified 2026-12-05: both comment-only files removed; host-scene-r4 exit 0 (18 tests, scene and probe suites); the experience target keeps its drawing source.
