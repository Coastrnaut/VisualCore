# Tasks: R02-G23-03 — Erosion Painter: procedural materials and hero renderer

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G23-03. Evidence: `python3
scripts/migration_ledger.py run-check --gate R02-G23-03 --name <check> -- <command>` (never a scratchpad path; recorded
only after every agent has reported; read `exit=` before ticking). Commit after every task (no trailers). Tests short
(< 10 s each), seed 2_523. Presentation sources go in `Packages/ExperiencesRound02/ErosionPainter/Core/Presentation/`. Every `host` check runs `swift test
--package-path Packages/ExperiencesRound02 --filter ErosionPainter`.

## Phase 1: Setup

- [X] T-R02G2303-001 Baselines after R02-G23-02 is recorded: `--name baseline-host`, `--name baseline-timing`, `--name — Verified 2026-11-28: 2026-11-28: baseline-host, baseline-timing, baseline-round02-1 (VoxelOrigami|MyceliumArchitect|ErosionPainter)/2/3c/3e/3f exit=0
  baseline-round02-1` (`VoxelOrigami|MyceliumArchitect|ErosionPainter`), `-2`, `-3c`, `-3e`, `-3f`

## Phase 2: Foundational

- [X] T-R02G2303-002 Edit `Packages/ExperiencesRound02/Package.swift` (ErosionPainterCore gains VisualCoreScenes, — Verified 2026-11-28: run-check R02-G23-03/host exit=0 (86 Swift Testing tests in 9 suites, 37 XCTest; adapter suite 13 tests serially 29.1 s, slowest case 1.4 s)
  VisualCoreExperience, VisualCoreDiagnostics, VisualCorePersistence; its tests gain VisualCoreScenes,
  VisualCoreExperience, VisualCoreDiagnostics; new `ErosionPainterExperience` (path `ErosionPainter/Experience`,
  iOS rendering dependencies with `.when(platforms: [.iOS])`), and the product; the `ErosionPainterExperienceTests` target lands with its test files in T-R02G2303-005, since git
  keeps no empty directory);
  create `Packages/ExperiencesRound02/ErosionPainter/Core/Presentation/ErosionPainterSceneSnapshot.swift` (snapshot with the shown epoch's derived values, palette of clarification Q2, tiers of
  Q3), `Packages/ExperiencesRound02/ErosionPainter/Core/Presentation/ErosionPainterExperienceCore.swift` (adapter of Q4: certified candidate table, the
  ten controls with declared ranges, `r02-g23.not-whole` and `r02-g23.epoch`, digest domain `r02-g23.erosion-painter.v1`, snapshot schema 1
  `{level, records}`, `qualityTiers`), `Packages/ExperiencesRound02/ErosionPainter/Core/Presentation/ErosionPainterScenarios.swift`,
  `Packages/ExperiencesRound02/ErosionPainter/scenario-manifest.json` (standard scenarios, `full-playthrough`, `hero`, fixtures and R2-G23-QA-001 … 080) and
  `Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterExperienceCoreTests.swift` (controls and refusals, digest purity on 200 seeded
  snapshots under tier, time and shown-epoch changes, restore); `--name host`

## Phase 3: Stories 1 and 2 — the hero scene, pure (P1) 🎯

- [X] T-R02G2303-003 [P] [US1] [US2] Create `Packages/ExperiencesRound02/ErosionPainter/Core/Presentation/ErosionPainterSceneGeometry.swift` (agent A: fit — Verified 2026-11-28: run-check R02-G23-03/host-2 exit=0 (18 geometry tests, 1.3 s; level-0/1/2 board vertices on the 16x16 extreme 23,235/14,609/8,420 within 48,000/24,000/12,000)
  rule, cell centres, heights to z, camera and fitted box of Q1, painter's order, the terrain mesh by tier, water
  streaks by flow, sediment, ridges, basin, outlets, clouds, canyon ghost, sky, gauges, materials in uv, CPU reference
  points) with `Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterSceneGeometryTests.swift`
  (finiteness and bounds for extreme levels, order, reference agreement, aspect 0.4 … 2.5 margins); `--name host-2`
- [X] T-R02G2303-004 [P] [US1] Create `Packages/ExperiencesRound02/ErosionPainter/Core/Presentation/ErosionPainterShaders.swift` (agent B: GLSL ES 3.00 — Verified 2026-11-28: run-check R02-G23-03/host-4 exit=0 (18 shader-source + 18 geometry tests; host-3 exit=1 was the valued-flag list before the stream conventions were reconciled with the geometry: wall/skirt t in the value, pips, pool and ridge crest valued)
  board and glow programs, at most 16 vec4 uniforms, no samplers, bounded loops, fixed hash, palette equal to Swift)
  with `Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterShaderSourceTests.swift`; `--name host-3`
- [X] T-R02G2303-005 [US1] [US3] Add the `ErosionPainterExperienceTests` target to `Package.swift`; create the iOS experience `Packages/ExperiencesRound02/ErosionPainter/Experience/ErosionPainterExperience.swift`, — Verified 2026-11-28: run-check R02-G23-03/sim-27-2 exit=0 (29 ErosionPainterExperienceTests on iOS 27.2 in 7.2 s); sim-27 exit=65 found the outlet notch wound facing down (culled), fixed; host-5 exit=0 after the fix and the shader's sunset width aligned to the geometry's 0.07; spec records the lower-corner probes, the 0.03 ledger margin and the magenta broken mark
  `ErosionPainterPresenter.swift` (frame `probes(_:)`, quality levels equal to the Core's `qualityTiers`,
  `tierLog`, `fallbackReason`), `ErosionPainterBoardScene.swift`, `ErosionPainterControls.swift` (labelled
  minimal panel) and, in `Packages/ExperiencesRound02/ErosionPainter/ExperienceTests/`, `ErosionPainterTestSupport.swift`,
  `ErosionPainterFallbackTests.swift`, `ErosionPainterTierTests.swift`, `ErosionPainterExperienceIdentityTests.swift` and
  `ErosionPainterRenderTests.swift` (agent C: frames of levels 1, 21, 41, 61,
  81 at each tier against the CPU reference; forced shader failure shows the fallback; tier changes and the shown epoch keep
  the digest); `--name sim-27` (`xcodebuild_package.py … --only-testing ErosionPainterExperienceTests`)

## Phase 4: Story 4 — a registered candidate (P2)

- [X] T-R02G2303-006 [US4] Registration: `Catalog/registrations.json` (Q5), `build_catalog.py` (catalog and VisualCore — Verified 2026-11-28: run-check R02-G23-03/app-unit exit=0 (app build-for-testing and app unit tests on iOS 27.2); catalog-search exit=0 (CatalogSearch, RealCatalog, RegistryReport); packages-2 exit=0 (packages exit=1 was before the experience test target landed with T-005)
  fixtures), `project.yml` (two products) and `xcodegen generate`, `Apps/VisualCore/App/ExperienceRegistry.swift`
  (candidate, opening seed 0), `Apps/VisualCore/Tests/Unit/AppModelTests.swift` (synthetic candidate
  `r02-g24.crystal-quarry`), `Packages/VisualCore/Tests/VisualCoreExperienceTests/RealCatalogTests.swift`,
  `scripts/test_scripts.py` (products); `--name app-unit` (`release_check.py --only app-build-for-testing-ios27
  app-unit-ios27`)

## Phase 5: Regression, documentation and close

- [X] T-R02G2303-007 Docs: `docs/architecture/erosion-painter.md` (hero renderer), package README, — Verified 2026-11-28: run-checks R02-G23-03/round02-host-1, -2, -3c, -3e, -3f exit=0; docs: architecture hero renderer section, package README, automatedtesting.md
  `docs/automatedtesting.md`; `--name round02-host-1`, `-2`, `-3c`, `-3e`, `-3f`
- [X] T-R02G2303-008 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, — Verified 2026-11-28: run-checks R02-G23-03/rendering-27, rendering-26, experiences, host-full exit=0
  `--name host-full`
- [X] T-R02G2303-009 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-28: run-check R02-G23-03/reference-1 exit=0
- [X] T-R02G2303-010 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-28: run-check R02-G23-03/reference-2 exit=0
- [X] T-R02G2303-011 Script tests, run alone (`--name script-tests`) — Verified 2026-11-28: run-check R02-G23-03/script-tests exit=0
- [ ] T-R02G2303-012 {device} After ImplementationLock-100: frame time per tier on D1/D2/D3 (SC-R02G2303-006)
- [X] T-R02G2303-013 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-28: speckit-converge 2026-11-28: converged, nothing appended (T-012 device task open); README row, feature count and gate list updated
  README row and gate list updated

## Dependencies and parallel work

001 → 002 (lead) → {003 (agent A), 004 (agent B)} → 005 (agent C) → 006 (lead) → 007 … 011, 013; 012 stays open until
device testing. Shared files (package, snapshot, adapter, scenarios, registration, docs) stay with the lead. MVP:
Stories 1 and 2. Coverage: FR-001, 002 → 003, 004; FR-003 → 002, 003, 005; FR-004 → 002, 005; FR-005 → 002; FR-006 →
003, 005; FR-007 → 005; FR-008, 009 → 006 … 011; FR-010 → 005; SC-001 → 005; SC-002 → 002; SC-003 → 003; SC-004 →
006; SC-005 → 007 … 011; SC-006 → 012.
