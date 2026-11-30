# Tasks: R02-G25-03 — Starlight Surveyors: procedural materials and hero renderer

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G25-03. Evidence: `python3
scripts/migration_ledger.py run-check --gate R02-G25-03 --name <check> -- <command>` (never a scratchpad path; recorded
only after every agent has reported; read `exit=` before ticking; a rerun after a fix takes the next suffix, `host-2`,
`sim-27-2` …). Commit after every task (no trailers). Tests short (< 10 s each), seed 2_543 (2_548 for neighbouring
draws), catalog levels 1, 21, 41, 61, 81. Presentation sources go in
`Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/`; the kernel sources in `Core/`, `Core/Content/` and
the existing `CoreTests` files are not edited (FR-R02G2503-009). Every `host` check runs `swift test --package-path
Packages/ExperiencesRound02 --filter StarlightSurveyors`; every `sim-27` check runs `python3
scripts/xcodebuild_package.py --package Packages/ExperiencesRound02 --scheme ExperiencesRound02-Package --destination
sim-27.2 --action test --only-testing StarlightSurveyorsExperienceTests`.

## Phase 1: Setup

- [X] T-R02G2503-001 Baselines after R02-G25-02 is recorded (its pinned catalog digest — Verified 2026-11-29: run-checks R02-G25-03/baseline-host, baseline-timing, baseline-round02-1, -2, -3c, -3e, -3f all exit=0 after R02-G25-02's record
  `c96489928486697434c08de96a6e22bfac4267aa47fdb4d39cd6c81ae3696e53` and the witnesses' `skipped` indices are inputs
  of T-R02G2503-002 and -006), once on the recorded commit: `--name baseline-host`, `--name baseline-timing`
  (R02-G25-02's filter), `--name baseline-round02-1`
  (`VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors`), `-2`, `-3c`, `-3e`, `-3f`
  (filters of `.autonomy/migration/checks/R02-G25-02.*.json`)

## Phase 2: Foundational

- [X] T-R02G2503-002 Edit `Packages/ExperiencesRound02/Package.swift` (StarlightSurveyorsCore gains VisualCoreScenes, — Verified 2026-11-29: run-check R02-G25-03/host exit=0: StarlightSurveyorsExperienceCoreTests 14 (adapter controls and refusal mapping, digest purity, sky helper equal to the kernel, certified candidate table against the pinned catalog digest, scenario manifest 94 scenarios); Package.swift product and targets with the placeholder experience
  VisualCoreExperience, VisualCoreDiagnostics, VisualCorePersistence; its tests gain VisualCoreScenes,
  VisualCoreExperience, VisualCoreDiagnostics; new `StarlightSurveyorsExperience` (path
  `StarlightSurveyors/Experience`, iOS rendering dependencies VisualCoreRendering, VisualCoreExperienceHost,
  VisualCoreUI with `.when(platforms: [.iOS])`, no audio products) with a placeholder
  `StarlightSurveyorsExperience.swift` (an empty public namespace) so SwiftPM accepts the target, and the product
  beside `StarlightSurveyorsCore`; the `StarlightSurveyorsExperienceTests` target lands with its test files in
  T-R02G2503-005, since git keeps no empty directory); create
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/StarlightSurveyorsSceneSnapshot.swift` (snapshot
  with the kernel's level, stage, pose, locks, report, failure, sky (`StarlightSurveyorsSky.camera` at `basis(pose)`),
  actions left, budget, level number, crystal fraction f and time; `isWon`, `isCommitted`, `drawnPairs`,
  `ghostPairs`, `isHeld(lens:)`, `skyPosition(star:)` by the kernel's integer law of research R3,
  `constellationLines(checkpoint:)`; the 26 colours of clarification Q2 as `StarlightSurveyorsPalette`; tiers of Q3
  as `StarlightSurveyorsTier`: `level-0` rings 96 × 12, tubes 24 × 8, star detail, 48 sparkle, 64 dust, 2 glow
  shells; `level-1` 48 × 6, 12 × 6, star detail, 24, 32, 1; `level-2` 24 × 4, 6 × 3, flat, 0, 0, 0),
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/StarlightSurveyorsExperienceCore.swift` (adapter
  of Q4: certified candidate table copied from each R02-G25-02 witness's `skipped` (12 non-zero), certified through
  `StarlightSurveyorsGenerator.attempt(_:index:previous:profile:)` with `previous: nil`, level (seed mod 100) + 1,
  seed 0 opens level 1, tutorial dismissed; the eight controls `gimbal.turn`, `zoom.step`, `checkpoint.lock`,
  `checkpoint.unlock`, `alignment.commit`, `play.undo`, `play.redo`, `level.next` with declared ranges axis 0 … 2,
  step −1 … 1; `r02-g25.not-whole` and `r02-g25.step` (a step of 0, kernel untouched); every action applied with the
  play's fingerprint; digest domain `r02-g25.starlight-surveyors.v1` (level number and play fingerprint only),
  snapshot schema 1 `{level, records}` with sorted keys, restore through `StarlightSurveyorsPlay.replay` with
  `StarlightSurveyorsRestoreRefusal`; the crystal fraction of research R11 (smoothstep over 0.5 s after `committedAt`
  set by `noteShown(time:)` after the first won snapshot; 1 under Reduce Motion, after restoring a won play and in
  `snapshotForRendering` of a won play; 0 while playing, after a failed commit, undo, `level.next`, reset and a
  restore of a playing trace); `qualityTiers` 3 with `qualityProfile` of R13),
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/StarlightSurveyorsScenarios.swift`,
  `Packages/ExperiencesRound02/StarlightSurveyors/scenario-manifest.json` (kind `game`, round 2, schema 1, the eight
  controls; nine standard scenarios, `full-playthrough` (levels 1 … 3 won, `level.next` between), `hero` (level 1's
  witness plan and `alignment.commit`, every checkpoint locked, drawn at f = 1), `acceptance-001` … `acceptance-080`
  (row r opens level (7 · (r − 1) + 82) mod 100 + 1 with seed level − 1; the five matrix pairings of Q4 and research
  R16), fixtures `fixture-level-1-solved`, `fixture-commit-fails` (the opening commit fails `unfinished`),
  `fixture-undo-redo`; 94 scenarios) and
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsExperienceCoreTests.swift` (controls and
  refusals `r02-g25.not-whole`, `r02-g25.step`, `action.out-of-range` and the kernel's `r02-g25.action`,
  `r02-g25.budget`, `r02-g25.stage`; digest purity on 200 seeded snapshots under tier, time and crystal-fraction
  changes; the sky helper equal to the kernel's pair reports (u, v, projected, inside-viewport) on those snapshots;
  the crystal fraction after a won commit, a failed commit, undo, `level.next`, reset and restore; the manifest: 94
  scenarios, 80 distinct acceptance levels, every certified action accepted, every illegal one refused with its code);
  `--name host`

## Phase 3: Stories 1 and 2 — the hero scene, pure (P1) 🎯

- [X] T-R02G2503-003 [P] [US1] [US2] Create — Verified 2026-11-29: run-check R02-G25-03/host-2 exit=0: StarlightSurveyorsSceneGeometryTests 14 (material table, plate and lens rules agreeing with the kernel, extreme levels within the vertex limits and draw calls, camera aspect 0.4-2.5, painter's order, reference points, fallback, glow)
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/StarlightSurveyorsSceneGeometry.swift` (agent A:
  the transform adapter (x, y, z) → (x, z, y) for sky anchors and ring orientations only, the plate rule (0.5·u,
  −0.004, 1.0 + 0.5·v), the lens rule (centre (0.5·Lx/256, 1.0 + 0.5·Ly/256), radius 0.5·r/256, line 0.008), anchors
  O + 1.4·ŵ, ring rotations Rz, Rz·Ry, Rz·Ry·Rx from the kernel's sine table divided by 16 384,
  `StarlightSurveyorsViewCamera` (eye (0, −5.6, 0.9) looking at (0, 0, 0.7), the box of Q1, 5 % margin), the
  painter's order of research R4 in three draw calls; the instrument mesh: backdrop gradient, gimbal rings of radius
  1.06, 0.96, 0.86 with tube 0.025, 72 gear teeth, a tick every 30° (zero tick longer), pivots (square and value 0.6
  for a fixed gimbal), bezel 0.74 … 0.80, plate and rim, lens rings solid or dashed by the kernel's verdict,
  constellation lines (0.004, after a won commit 0.008), ray tubes of radius 0.006 (inside the viewport, to the rim
  point outside it, none behind the near depth), gap lines and the failure marks of R15, gauge plate, zoom dial, pips,
  behind tray from x = −0.45 (step 0.08) and actions bars; the sprite mesh of camera-facing quads: stardust, sky
  anchors (behind the plate skipped where they overlap the bezel disc), ghost markers with 1 … 6 dots (inside the
  viewport only), plain, bright (halo, glare cross) and designated stars, edge markers at the clamped rim point, tray
  markers, sparkle; the glow mesh (absent at `level-2`); materials in uv as `StarlightSurveyorsMaterial` (32 codes);
  the CPU reference points of Q5) with
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsSceneGeometryTests.swift` (finiteness
  and bounds for the extreme levels at f = 0 and 1 (components ±1024, near 1 and 256, radii 4 and 128, centres at the
  viewport's limits, y at ±17), instrument vertices ≤ 24 000 / 12 000 / 6 000, sprites ≤ 1 200 and glow ≤ 3 000 by
  tier, draw calls 3, 3, 2, painter's order, reference agreement (plate points from the kernel's u, v, lens compass
  points on dash centres), catalog levels 1, 21, 41, 61, 81 at opening and won, aspect 0.4 … 2.5 margins);
  `--name host-2` (`--filter StarlightSurveyorsSceneGeometryTests`)
- [X] T-R02G2503-004 [P] [US1] Create — Verified 2026-11-29: run-check R02-G25-03/host-3 exit=0: StarlightSurveyorsShaderSourceTests 19 (uniform slots 8/7/8, palette constants equal StarlightSurveyorsPalette, the material table agreeing with the geometry; the edge marker carries no value since the geometry turns its quad outward)
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/StarlightSurveyorsShaders.swift` (agent B: GLSL ES
  3.00 instrument, sprite and glow programs with 8, 7 and 8 vec4 uniform slots (at most 16), no samplers, bounded
  loops, fixed hash, key light (−0.4, −0.6, 0.7) as a constant, `u_motion`, `u_detail`, `u_won`, `u_crystal` and
  `u_glowLimit`, gold with a Blinn highlight, star volumes (1 − (d/R)²)² with four rays, twinkle ±15 %, lens dashes 16
  every 22.5°, ray pulse toward the plate, blaze toward glow #FFF4DC, palette equal to Swift, material table
  `StarlightSurveyorsShaderMaterial`, `glowGain(gain:limit:)`) with
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsShaderSourceTests.swift` (uniform slots,
  no samplers, palette and material table equal to `StarlightSurveyorsPalette` and `StarlightSurveyorsMaterial`,
  loops, codes); `--name host-3`
- [X] T-R02G2503-005 [US1] [US3] Add the `StarlightSurveyorsExperienceTests` target to `Package.swift` (lead); create — Verified 2026-11-29: run-check R02-G25-03/sim-27 exit=0: StarlightSurveyorsExperienceTests 30 on sim-27.2 (frames of levels 1, 21, 41, 61, 81 at each tier at opening and won, fallback, tiers, identity, Reduce Motion still; the Reduce Motion frame is not compared with the full-motion frame at 0 s because the twinkle stands at 1)
  the iOS experience `Packages/ExperiencesRound02/StarlightSurveyors/Experience/StarlightSurveyorsExperience.swift`
  (replacing the placeholder), `StarlightSurveyorsPresenter.swift` (frame `probes(_:)` at (0.02, 0.02) and (0.98,
  0.02), class `dark`; quality levels equal to the Core's `qualityTiers`, `tierLog`, `fallbackReason`,
  `noteShown(time:)` after the first won snapshot), `StarlightSurveyorsInstrumentScene.swift` (three programs; unlit
  `level-2` fallback on a program failure, zero-size view draws nothing, memory warning releases the meshes),
  `StarlightSurveyorsControls.swift` (labelled minimal panel, buttons only, no segmented picker: Turn X −/+, Turn Y
  −/+, Turn Z −/+, Zoom −/+, Lock, Unlock, Commit, Undo, Redo, Next level, text line with the kernel's words) and, in
  `Packages/ExperiencesRound02/StarlightSurveyors/ExperienceTests/`, `StarlightSurveyorsTestSupport.swift`,
  `StarlightSurveyorsFallbackTests.swift`, `StarlightSurveyorsTierTests.swift`,
  `StarlightSurveyorsExperienceIdentityTests.swift` and `StarlightSurveyorsRenderTests.swift` (agent C: offscreen
  1,152 × 768 frames of levels 1, 21, 41, 61, 81 at each tier, at opening and after the witness plan's commit (f = 1),
  against the CPU reference with the checks of Q5 at a 6-pixel position tolerance (plate, bezel, gauge margin and
  backdrop patch must qualify); forced shader failure shows the fallback within 0.1; tier changes and the crystal
  fraction keep the digest); `--name sim-27`, then `--name host` rerun (suffixed) after any fix to A's or B's files

## Phase 4: Story 4 — a registered candidate (P2)

- [X] T-R02G2503-006 [US4] Registration: `Catalog/registrations.json` (Q5: `r02-g25.starlight-surveyors`, tier free, the — Verified 2026-11-29: 2026-11-29: packages, catalog-search, app-unit exit=0 (.autonomy/migration/checks/R02-G25-03.{packages,catalog-search,app-unit}.json)
  five capabilities, quality tiers `level-0` … `level-2`, palette #03050C, #10162B, #E9E4F7, #D4A443, #0B1022, the
  scenario manifest, no permissions, the summary of research R17 (≤ 300 characters), content facts 100 levels and
  the catalog digest pinned by R02-G25-02 copied in), `build_catalog.py` (catalog `available: false` and VisualCore
  fixtures), `project.yml` (two products after `CrystalQuarryExperience`) and `xcodegen generate --spec project.yml`,
  `Apps/VisualCore/App/ExperienceRegistry.swift` (candidate `starlightSurveyors`, examples none, opening seed 0,
  manifest in debug and automation builds, outside `all` until X-R02-G25),
  `Apps/VisualCore/Tests/Unit/AppModelTests.swift` (synthetic candidate `r03-g01.harmonic-helix`),
  `Packages/VisualCore/Tests/VisualCoreExperienceTests/RealCatalogTests.swift` (registrations list, not available),
  `scripts/test_scripts.py` (products in `UnifiedAppTargetTests`); `--name packages` (`check_experience_packages.py`),
  `--name catalog-search`, `--name app-unit` (`release_check.py --only app-build-for-testing-ios27 app-unit-ios27`)

## Phase 5: Regression, documentation and close

- [X] T-R02G2503-007 Docs: `docs/architecture/starlight-surveyors.md` (hero renderer), — Verified 2026-11-29: 2026-11-29: round02-host-1, -2, -3c, -3e, -3f exit=0 (.autonomy/migration/checks/R02-G25-03.round02-host-*.json)
  `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md`; `--name round02-host-1`, `-2`, `-3c`, `-3e`,
  `-3f`
- [X] T-R02G2503-008 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, — Verified 2026-11-29: 2026-11-29: rendering-27, rendering-26, experiences, host-full exit=0 (.autonomy/migration/checks/R02-G25-03.{rendering-27,rendering-26,experiences,host-full}.json)
  `--name host-full`
- [X] T-R02G2503-009 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-29: 2026-11-29: reference-1 exit=0 (.autonomy/migration/checks/R02-G25-03.reference-1.json)
- [X] T-R02G2503-010 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-29: 2026-11-29: reference-2 exit=0 (.autonomy/migration/checks/R02-G25-03.reference-2.json)
- [X] T-R02G2503-011 Script tests, run alone (`--name script-tests`) — Verified 2026-11-29: 2026-11-29: script-tests exit=0 (.autonomy/migration/checks/R02-G25-03.script-tests.json)
- [ ] T-R02G2503-012 {device} After ImplementationLock-100: frame time per tier on D1/D2/D3 (SC-R02G2503-007)
- [X] T-R02G2503-013 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-29: 2026-11-29: converged in two rounds (round one appended T-014, round two appended nothing); README updated; seal and record follow
  README row (hero renderer and candidate registration) and gate list updated, round-two game-feature count 242 → 243

## Dependencies and parallel work

R02-G25-02 recorded → 001 → 002 (lead) → {003 (agent A), 004 (agent B)} → 005 (agent C; test target by the lead) →
006 (lead) → 007 … 011, 013; 012 stays open until device testing. Shared files (package, snapshot, adapter, scenarios,
manifest, registration, docs) stay with the lead; one writer per file. MVP: Stories 1 and 2. Coverage: FR-001, 002 →
003, 004; FR-003 → 002, 003, 005; FR-004 → 002, 005; FR-005 → 002; FR-006 → 003, 005; FR-007 → 005; FR-008 → 006;
FR-009 → 006 … 011; FR-010 → 003, 004, 005; FR-011 → 002; SC-001 → 005; SC-002 → 002, 005; SC-003 → 003, 004;
SC-004 → 006; SC-005 → 007 … 011; SC-006 → 002; SC-007 → 012.

## Phase 6: Convergence

- [X] T-R02G2503-014 List in `specs/543-starlight-surveyors-procedural-materials-and-hero-renderer/contracts/api.md`, — Verified 2026-11-29: Verified 2026-11-29: contracts/api.md lists every public name beyond the contract with its reason (a scripted comparison of the public declarations of Core/Presentation/*.swift and Experience/*.swift against the contract text found no other); validate_docs PASS
  grouped by type and each group with its reason, the public names the implementation added beyond the contract (the
  acceptance-table members of `StarlightSurveyorsExperienceCore`, the layout, size and colour constants of
  `StarlightSurveyorsSceneGeometry` and its palette, the shader constant names and the panel's identifiers) per plan:
  contract rule (partial)
