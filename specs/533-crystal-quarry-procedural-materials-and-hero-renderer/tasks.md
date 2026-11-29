# Tasks: R02-G24-03 — Crystal Quarry: procedural materials and hero renderer

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G24-03. Evidence: `python3
scripts/migration_ledger.py run-check --gate R02-G24-03 --name <check> -- <command>` (never a scratchpad path; recorded
only after every agent has reported; read `exit=` before ticking; a rerun after a fix takes the next suffix, `host-2`,
`sim-27-2` …). Commit after every task (no trailers). Tests short (< 10 s each), seed 2_533 (2_538 for neighbouring
draws). Presentation sources go in `Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/`; the kernel sources
in `Core/`, `Core/Content/` and the existing `CoreTests` files are not edited (FR-R02G2403-009). Every `host` check
runs `swift test --package-path Packages/ExperiencesRound02 --filter CrystalQuarry`; every `sim-27` check runs
`python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound02 --scheme ExperiencesRound02-Package
--destination sim-27.2 --action test --only-testing CrystalQuarryExperienceTests`.

## Phase 1: Setup

- [X] T-R02G2403-001 Baselines after R02-G24-02 is recorded (its pinned catalog digest and the witnesses' `skipped` — Verified 2026-11-29: baseline-host, baseline-timing, baseline-round02-1/2/3c/3e/3f exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-03.baseline-*.json)
  indices are inputs of T-R02G2403-002 and -006), once on the recorded commit: `--name baseline-host`, `--name
  baseline-timing` (R02-G24-02's filter), `--name baseline-round02-1`
  (`VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry`), `-2`, `-3c`, `-3e`, `-3f` (filters of
  `.autonomy/migration/checks/R02-G24-02.*.json`)

## Phase 2: Foundational

- [X] T-R02G2403-002 Edit `Packages/ExperiencesRound02/Package.swift` (CrystalQuarryCore gains VisualCoreScenes, — Verified 2026-11-29: run-check R02-G24-03/host exit=0 (14 experience-core tests incl. 200 seeded digest-purity snapshots, the certified candidate table equal to the generator's skips in 20 groups, 80 acceptance rows, manifest committed); 9 split-chunk rows on lift-only plans use the first legal split (research R16 wording to correct)
  VisualCoreExperience, VisualCoreDiagnostics, VisualCorePersistence; its tests gain VisualCoreScenes,
  VisualCoreExperience, VisualCoreDiagnostics; new `CrystalQuarryExperience` (path `CrystalQuarry/Experience`, iOS
  rendering dependencies VisualCoreRendering, VisualCoreExperienceHost, VisualCoreUI with `.when(platforms: [.iOS])`,
  no audio products) with a stub `CrystalQuarryExperience.swift` so the target builds, and the product; the
  `CrystalQuarryExperienceTests` target lands with its test files in T-R02G2403-005, since git keeps no empty
  directory); create `Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarrySceneSnapshot.swift`
  (snapshot with the report's integers, fit scale s = min(1.9 / W, 1.5 / H) and lift fraction f; `CrystalQuarryEdge`,
  `largestChunk`, `fractureEdges`, `chunkEdges`; the 27 colours of clarification Q2 as `CrystalQuarryPalette`; tiers of
  Q3: `level-0` 3 bevel segments, 48 sparkle, 64 dust, 2 shells; `level-1` 1, 24, 32, 1; `level-2` square, 0, 0, 0),
  `Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryExperienceCore.swift` (adapter of Q4:
  certified candidate table copied from each R02-G24-02 witness's `skipped`, level (seed mod 100) + 1, seed 0 opens
  level 1, tutorial dismissed; the ten controls `plane.select`, `plane.rotate`, `cell.split`, `plan.unsplit`,
  `cell.lift`, `cell.unlift`, `quarry.commit`, `play.undo`, `play.redo`, `level.next` with declared ranges column
  0 … 11, row 0 … 9, index 0 … 15; `r02-g24.not-whole` and `r02-g24.plane`; digest domain `r02-g24.crystal-quarry.v1`
  (level number and play fingerprint only), snapshot schema 1 `{level, records}`, restore through
  `CrystalQuarryPlay.replay` with `CrystalQuarryRestoreRefusal`; the lift fraction of research R11 (smoothstep over
  0.5 s after `committedAt`, 1 under Reduce Motion and after restoring a committed play, 0 after undo, `level.next`,
  reset); `qualityTiers` 3 with `qualityProfile` of R13),
  `Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryScenarios.swift`,
  `Packages/ExperiencesRound02/CrystalQuarry/scenario-manifest.json` (kind `game`, round 2, schema 1; nine standard
  scenarios, `full-playthrough` (levels 1 … 3 won, `level.next` between), `hero` (level 1's certified plan and
  `quarry.commit`, drawn at f = 1), `acceptance-001` … `acceptance-080` (row r opens level (7 · (r − 1) + 79) mod 100
  + 1 with seed level − 1; the five matrix pairings of Q4), fixtures `fixture-level-1-solved`, `fixture-commit-fails`,
  `fixture-undo-redo`) and `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryExperienceCoreTests.swift`
  (controls and refusals, digest purity on 200 seeded snapshots under tier, time and lift-fraction changes, the lift
  fraction after commit, undo, `level.next`, reset and restore); `--name host`

## Phase 3: Stories 1 and 2 — the hero scene, pure (P1) 🎯

- [X] T-R02G2403-003 [P] [US1] [US2] Create — Verified 2026-11-29: run-check R02-G24-03/host-2 exit=0 (14 geometry tests: 12x10 extreme finite and within 40000/20000/10000 board and 3000 glow vertices, catalog levels 1/21/41/61/81 at opening and won, camera margin at 7 aspects, painter's order, reference agreement)
  `Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarrySceneGeometry.swift` (agent A: fit rule,
  front-face cell centres at y = −0.2, camera eye (0, −3.2, 1.6) looking at (0, 0, 0.75) and the fitted box of Q1,
  lift 0.05 as a ghost while playing and 0.45 · f committed, painter's order, backdrop, quarry floor, the slab block
  with bevels 0.06·s by tier, slate and bedrock faces with hatching, chunk-edge lines, zigzag fracture lines and
  parting grooves, seam ribbons with critical cores, star, ringed and round gems, dashed plane lines, ghost and raised
  lifted pieces with outlines, sparkle and dust, energy gauge, pips, actions bars, the broken marks of Q3, materials in
  uv as `CrystalQuarryMaterial`, the CPU reference points of Q5) with
  `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarrySceneGeometryTests.swift` (finiteness and bounds
  for the 12 × 10 extreme at f = 0 and 1, board vertices ≤ 40 000 / 20 000 / 10 000 and glow ≤ 3 000 by tier, order,
  reference agreement, aspect 0.4 … 2.5 margins); `--name host-2` (`--filter CrystalQuarrySceneGeometryTests`)
- [X] T-R02G2403-004 [P] [US1] Create — Verified 2026-11-29: run-check R02-G24-03/host-3 exit=0 (20 shader-source tests: 7/7 uniform slots, no samplers, bounded loops, palette and 30-code material table equal to the CPU's)
  `Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryShaders.swift` (agent B: GLSL ES 3.00
  board and glow programs, at most 16 vec4 uniforms, no samplers, bounded loops, fixed hash, `u_motion` and
  `u_glowLimit`, blaze toward #FFF1E0 by at most 0.5, palette equal to Swift, material table
  `CrystalQuarryShaderMaterial`) with
  `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryShaderSourceTests.swift` (uniform slots, palette
  and material table equal to `CrystalQuarryPalette` and `CrystalQuarryMaterial`, loops, codes); `--name host-3`
- [X] T-R02G2403-005 [US1] [US3] Add the `CrystalQuarryExperienceTests` target to `Package.swift` (lead); create the — Verified 2026-11-29: run-check R02-G24-03/sim-27 exit=0 (29 CrystalQuarryExperienceTests on iOS 27.2: renders of levels 1/21/41/61/81 at 3 tiers at opening and after commit at f=1 against the CPU reference, fallback, tiers, identity; a won commit refuses undo, as the kernel rules); no change to A's or B's files
  iOS experience `Packages/ExperiencesRound02/CrystalQuarry/Experience/CrystalQuarryExperience.swift`,
  `CrystalQuarryPresenter.swift` (frame `probes(_:)` at (0.02, 0.02) and (0.98, 0.02), class `dark`; quality levels
  equal to the Core's `qualityTiers`, `tierLog`, `fallbackReason`), `CrystalQuarryBoardScene.swift` (unlit `level-2`
  fallback on a program failure, zero-size view draws nothing, memory warning releases the meshes),
  `CrystalQuarryControls.swift` (labelled minimal panel, buttons only, no segmented picker: cell cursor column −/+ and
  row −/+, Plane −/+, Rotate, Split, Unsplit, Lift, Unlift, Commit, Undo, Redo, Next level, text line) and, in
  `Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/`, `CrystalQuarryTestSupport.swift`,
  `CrystalQuarryFallbackTests.swift`, `CrystalQuarryTierTests.swift`, `CrystalQuarryExperienceIdentityTests.swift` and
  `CrystalQuarryRenderTests.swift` (agent C: offscreen 1,152 × 768 frames of levels 1, 21, 41, 61, 81 at each tier, at
  opening and after the certified plan's commit (f = 1), against the CPU reference with the checks of Q5 at a 6-pixel
  position tolerance; forced shader failure shows the fallback within 0.1; tier changes and the lift fraction keep the
  digest); `--name sim-27`, then `--name host` rerun (suffixed) after any fix to A's or B's files

## Phase 4: Story 4 — a registered candidate (P2)

- [X] T-R02G2403-006 [US4] Registration: `Catalog/registrations.json` (Q5: `r02-g24.crystal-quarry`, tier free, the — Verified 2026-11-29: run-checks R02-G24-03/packages, catalog-search, app-unit exit=0 (2026-11-29): r02-g24.crystal-quarry registered (tier free, catalog digest eae8c1a8...01ef, 100 levels), catalog available false (48 available), candidate in the one app, synthetic candidate r02-g25.starlight-surveyors
  five capabilities, quality tiers `level-0` … `level-2`, palette #05070B, #2B2F36, #2BD98B, #FF4F7B, #141821, the
  scenario manifest, no permissions, summary ≤ 300 characters, content facts 100 levels and the catalog digest pinned
  by R02-G24-02 copied in), `build_catalog.py` (catalog `available: false` and VisualCore fixtures), `project.yml` (two
  products) and `xcodegen generate`, `Apps/VisualCore/App/ExperienceRegistry.swift` (candidate `crystalQuarry`,
  examples none, opening seed 0, manifest in debug and automation builds, outside `all` until X-R02-G24),
  `Apps/VisualCore/Tests/Unit/AppModelTests.swift` (synthetic candidate `r02-g25.starlight-surveyors`),
  `Packages/VisualCore/Tests/VisualCoreExperienceTests/RealCatalogTests.swift`, `scripts/test_scripts.py` (products);
  `--name packages` (`check_experience_packages.py`), `--name catalog-search`, `--name app-unit` (`release_check.py
  --only app-build-for-testing-ios27 app-unit-ios27`)

## Phase 5: Regression, documentation and close

- [X] T-R02G2403-007 Docs: `docs/architecture/crystal-quarry.md` (hero renderer), package README, — Verified 2026-11-29: run-checks R02-G24-03/round02-host-1, -2, -3c, -3e, -3f exit=0 (2026-11-29); docs: architecture hero renderer section, package README, automatedtesting.md
  `docs/automatedtesting.md`; `--name round02-host-1`, `-2`, `-3c`, `-3e`, `-3f`
- [X] T-R02G2403-008 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, — Verified 2026-11-29: rendering-27, rendering-26, experiences, host-full exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-03.{rendering-27,rendering-26,experiences,host-full}.json)
  `--name host-full`
- [X] T-R02G2403-009 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-29: reference-1 exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-03.reference-1.json)
- [X] T-R02G2403-010 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-29: reference-2 exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-03.reference-2.json)
- [X] T-R02G2403-011 Script tests, run alone (`--name script-tests`) — Verified 2026-11-29: script-tests exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-03.script-tests.json)
- [ ] T-R02G2403-012 {device} After ImplementationLock-100: frame time per tier on D1/D2/D3 (SC-R02G2403-006)
- [X] T-R02G2403-013 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-29: /speckit-converge 2026-11-29: converged, nothing appended (T-012 device task open); README row and gate list updated (233 features); seal and record follow
  README row and gate list updated

## Dependencies and parallel work

R02-G24-02 recorded → 001 → 002 (lead) → {003 (agent A), 004 (agent B)} → 005 (agent C; test target by the lead) →
006 (lead) → 007 … 011, 013; 012 stays open until device testing. Shared files (package, snapshot, adapter, scenarios,
manifest, registration, docs) stay with the lead; one writer per file. MVP: Stories 1 and 2. Coverage: FR-001, 002 →
003, 004; FR-003 → 002, 003, 005; FR-004 → 002, 005; FR-005 → 002; FR-006 → 003, 005; FR-007 → 005; FR-008, 009 →
006 … 011; FR-010 → 003, 005; SC-001 → 005; SC-002 → 002; SC-003 → 003; SC-004 → 006; SC-005 → 007 … 011; SC-006 →
012.
