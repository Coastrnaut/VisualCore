# Tasks: R03-G01-04 — Harmonic Helix: procedural geometry scene compiler

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/scene.md](contracts/scene.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G01-04 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers. Push at least once per gate, or every 30 minutes.
- **Order:** write the tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Package.swift`, the stills under `docs/apps/harmonic-helix/stills/`, the pinned digest constants
    after two agreeing host runs, the documents, every run and every commit.
  - Agent A drafts `Scene/HarmonicHelixScene.swift`, `Scene/HarmonicHelixSceneCompiler.swift` and
    `Scene/HelixSceneFraming.swift`.
  - Agent B drafts `SceneTests/HarmonicHelixSceneTests.swift`.
  - Agent C drafts `Experience/HarmonicHelixGeometryDrawing.swift` and
    `ExperienceTests/HarmonicHelixStillTests.swift`.
- **Fixtures:** the curriculum resource of R03-G01-03 (deterministic; no new seed); hand-built levels for edge cases
  (a zero-length volume, a minimum-radius ring, a coincident-sample spiral) with fixed numbers; synthetic small
  budgets for the fallback. No random draw is used.
- **Tags:** [device] tasks wait for ImplementationLock-100. No [owner] task.
- **Paths:** `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/HarmonicHelix/`.

## Phase 1: Setup

- [X] T-R03G0104-001 Baseline: VisualCore is unchanged since R03-G01-03 and ExperiencesRound03 is at R03-G01-03's — Verified 2026-12-03: no VisualCore or ExperiencesRound03 source change since the R03-G01-03 record (git diff empty); no rerun
  recorded commit (host-core-r5, core-27/26, ci-local exit 0). No baseline rerun on an unchanged commit. Re-read
  research §0.
- [X] T-R03G0104-002 (lead) `Packages/ExperiencesRound03/Package.swift`: add the products and targets — Verified 2026-12-03: Package.swift scene and experience targets (rendering iOS-only like R02); swift build --build-tests ok; host-scene-r4 exit 0
  `HarmonicHelixScene` (path `HarmonicHelix/Scene`; deps HarmonicHelixCore, VisualCoreScenes, VisualCoreMath) and
  `HarmonicHelixExperience` (path `HarmonicHelix/Experience`; deps HarmonicHelixScene, VisualCoreRendering,
  VisualCoreScenes, VisualCoreMath), plus `HarmonicHelixSceneTests` (path `HarmonicHelix/SceneTests`) and
  `HarmonicHelixExperienceTests` (path `HarmonicHelix/ExperienceTests`). Expected: `swift build` succeeds on the host.
  Experience sources are wrapped in `#if os(iOS)`.

## Phase 2: Foundational

- [X] T-R03G0104-003 [P] (agent A) `Scene/HarmonicHelixScene.swift`: `HelixPartKind`, `HelixColorRole`, — Verified 2026-12-03: HarmonicHelixScene.swift per contract (digest computed on read, research implementation record); host-scene-r4 exit 0
  `HelixScenePart`, `HelixDetail` (`table` rows of research D2: tier 0 (12, 48, 8, 16), tier 1 (10, 40, 8, 12),
  tier 2 (8, 32, 6, 10), tier 3 (6, 24, 6, 8)), `HarmonicHelixSceneError` (`reasonCode` "r3-g01.scene") and
  `HelixSceneSnapshot`, exactly per contracts/scene.md. Every public declaration has `///` with range, cost and
  determinism.

## Phase 3: User Story 1 — every level becomes a scene (P1)

Independent test: all 100 curriculum levels compile at start and witness settings, tick 0, tiers 0 … 3, with the
right part counts.

- [X] T-R03G0104-004 [P] [US1] (agent B) Tests first in `SceneTests/HarmonicHelixSceneTests.swift`: — Verified 2026-12-03: centre-line, part-count, one-dial and tick tests pass in host-scene-r4 (17 tests) and scene-27-r3/scene-26
  - `everyCurriculumLevelCompiles`: 800 scenes; the counts are s spirals, r rings, v volumes and s markers, with kinds
    and indices in order (SC-001).
  - `centreLinePassesThroughSamples`: for every spiral of 20 levels (the first of each band at two ticks), each world
    sample (grid ÷ 1,024) lies within 1e-9 of the tube's ring centroid at that sample (SC-004).
  - `oneDialChangesOneSpiral`: turning one dial changes only its spiral's mesh digest (US1 AC2).
  - `ticksFollowTheField`: tick 0 and tick hold give different spiral meshes matching `HarmonicHelixField.samples`.
- [X] T-R03G0104-005 [US1] (agent A) `Scene/HarmonicHelixSceneCompiler.swift` `compile`, per research D1: — Verified 2026-12-03: compile with world-space parts; tube repeat = spiral length (uv fix); host-scene-r4 exit 0
  - validation order tier, tick, steps;
  - spiral tubes via `Mesh.tube(samples:radius: 0.12, sides:caps: true)`;
  - ring tori via `Mesh.tube(path: circle, radius: max(0.06 R, 0.02) < R, sides: ringSides, caps: false, closed:
    true)`;
  - capsules and spheres via `Mesh.revolution`, then vertices turned onto the axis (normals turned too);
  - markers as spheres of radius 0.3 at sample 0.

  Expected: T-004 passes.

## Phase 4: User Story 2 — bounded geometry on every tier (P1)

Independent test: every scene's batch plan is within its tier's "Wave mathematics" budget; the fallback and refusal
are exercised with synthetic budgets.

- [X] T-R03G0104-006 [P] [US2] (agent B) Tests: — Verified 2026-12-03: budget tests pass; tier-3 ratio PROBE 0.366 (<= 0.60); host-scene-r4
  - `everySceneFitsItsTier`: `vertexCount` and `drawCalls` ≤ `FamilyBudget.round3(.waveMathematics, tier:)`; tier 3
    ≤ 60 % of tier 0 vertices per level (SC-002).
  - `overBudgetStepsDown`: an internal budget just below the tier-0 count gives `detailTier` 1 with the same parts
    (US2 AC3).
  - `tooSmallBudgetIsRefused`: a budget of 100 vertices gives `.budget` with reason code "r3-g01.scene".
- [X] T-R03G0104-007 [US2] (agent A) In the compiler: `BatchPlanner.plan` with one opaque identity `DrawItem` per part; — Verified 2026-12-03: BatchPlanner fallback and .budget refusal; host-scene-r4 exit 0
  step down the detail rows until the plan fits the requested tier's budget; past row 3 throw `.budget(tier:vertices:)`.
  Record `detailTier`, `vertexCount` and `drawCalls`.

## Phase 5: User Story 3 — well-formed meshes (P1)

Independent test: every mesh of the 800 scenes and the edge-case levels validates closed.

- [X] T-R03G0104-008 [P] [US3] (agent B) Tests: — Verified 2026-12-03: 800 scenes closed, edge-case levels, far ticks, degenerate builder; host-scene-r4 exit 0
  - `everyMeshIsClosed` over the 800 scenes (SC-003);
  - `edgeCaseLevelsAreClosed` with hand-built levels: a zero-length volume (sphere), a ring at radius 128 grid units,
    a straight spiral (all amplitudes 0, so only the rise separates samples: a straight closed tube; the
    `degenerate` path is unreachable for valid levels since rise ≥ 1 grid unit, and is covered by an internal
    test of the part builder with one repeated point), and the largest shape (3 spirals, 6 rings,
    16 volumes);
  - `farTicksStayValid`: tick 10,000 compiles closed scenes for the first level of each band.
- [X] T-R03G0104-009 [US3] (agent A) In the compiler: validate each mesh with `requireClosed: true` and throw — Verified 2026-12-03: closure validation and degenerate sphere part; host-scene-r4 exit 0
  `.mesh(part:reason:)` on a problem. When `CurveSamples` throws for fewer than 2 distinct points, build the spiral
  part as a closed sphere of radius 0.12 at that point with `degenerate = true` (spec US3 AC2).

## Phase 6: User Story 4 — the same scene everywhere, separate from the truth (P1)

Independent test: 5 pinned digests on the host, equal on both simulators; fingerprints unchanged; cache equals compile.

- [X] T-R03G0104-010 [P] [US4] (agent B) Tests: — Verified 2026-12-03: pinned digests, replay, fingerprint, cache, refusals; compile PROBE 12.1 ms release (host-compile-release)
  - `digestsArePinned`: hh-001, hh-021, hh-041, hh-061 and hh-081 at witness, tick 0, tier 0. The test prints
    `PROBE scene-digest <id> <hex>`; the constants are "RECORD" until two host runs agree (SC-005).
  - `replayGivesOneDigestPerStep`: hh-021's witness actions give an equal digest list on a second compile.
  - `compilingLeavesThePlayStateUnchanged`: a `HarmonicHelixPlay` state fingerprint before and after (SC-007).
  - `cacheEqualsCompileAndReuses`: `HelixSceneCache` snapshots equal `compile`, and over 10 dial turns
    `levelBuilds == 1` and `spiralBuilds` counts only changed spirals (FR-008).
  - `refusals`: steps of the wrong length, a step out of range, tier −1, tier 4 and tick −1 each throw with
    "r3-g01.scene" (SC-007, ≥ 5).
  - `PROBE scene-compile-ms` for the largest curriculum level at tier 0 (SC-008; printed only).
- [X] T-R03G0104-011 [US4] (agent A) `HelixSceneCache` (research D4), the digest per research D3, and — Verified 2026-12-03: HelixSceneCache, digest, HelixSceneFraming; host-scene-r4 exit 0
  `Scene/HelixSceneFraming.swift` (bounds centre and radius; camera yaw 0.6, pitch 0.35, distance 2.2 × radius).
- [X] T-R03G0104-012 (lead) Run `--name host-scene` twice, pin the 5 digests, and run `--name host-scene-r3` with them — Verified 2026-12-03: digests agreed in host-scene-r2/r3, pinned; host-scene-r4 exit 0 (suite 39 s, sweep parallel)
  pinned. Expected: all pass.

## Phase 7: User Story 5 — real stills from the GL renderer (P2)

Independent test: 5 stills per runtime drawn off screen meet the coverage bounds; failure, release and rebuild paths.

- [X] T-R03G0104-013 [P] [US5] (agent C) `ExperienceTests/HarmonicHelixStillTests.swift` (iOS only): — Verified 2026-12-03: still tests pass on scene-27-r3 and scene-26: coverage 100 %, stray 0 (1-px tolerance, research D5 revised)
  - `stillsMatchTheCPUCoverage`: the 5 levels at 256 × 256 through `RenderHost.renderOffscreen` with
    `HarmonicHelixGeometryDrawing`. A CPU rasterization of the same projected triangles is eroded or dilated by 1 px;
    the test requires ≥ 95 % of covered pixels to be non-black and ≤ 2 % of empty pixels to be non-black. It prints
    `PROBE still <id> <runtime> sha256=<hex>` and, under `VC_WRITE_STILLS`, writes PNGs (SC-006).
  - `releaseAndRebuild`: after `releaseGPU()`, after posting `UIApplication.didReceiveMemoryWarningNotification`,
    and after `RenderHost.recreateContext()`, `gpuParts == 0` (or rebuilt by the host's setup); the next frame
    rebuilds every part and its pixels are equal.
  - `updateRebuildsOnlyChangedParts`: after a dial turn, only the changed spiral is rebuilt.
  - `failureDrawsNothingPartial`: a forced setup failure sets `failureReason` and the frame is the clear colour only.
- [X] T-R03G0104-014 [US5] (agent C) `Experience/HarmonicHelixGeometryDrawing.swift`, a `RenderScene` per the — Verified 2026-12-03: HarmonicHelixGeometryDrawing via DepthMeshPass; release, memory warning, context loss and failure tests pass
  contract:
  - one `MeshRenderer` per part with its colour role's RGBA (spec §Colour roles);
  - depth test on, with clear colour black;
  - a test-only failure seam (internal);
  - `releaseGPU` (also on the memory-warning notification, observed from `setup` to `teardown`), `update` and
    `teardown`.
- [X] T-R03G0104-015 (lead) Run `--name scene-27` and `--name scene-26`: — Verified 2026-12-03: scene-27-r3 and scene-26 exit 0, digests equal to the host; stills-27/26 wrote 10 PNGs, identical SHA-256 across runtimes
  `scripts/xcodebuild_package.py … --destination sim-27.2|sim-26.5 --action test --only-testing
  HarmonicHelixSceneTests HarmonicHelixExperienceTests`. Expected: digests equal to the host; the stills pass. Then
  run with `VC_WRITE_STILLS` and commit the 10 PNGs under `docs/apps/harmonic-helix/stills/{ios27,ios26}/`.
- [ ] T-R03G0104-016 [device] After ImplementationLock-100: frame time and memory of a band-5 scene on D1–D3 (device
  campaign evidence id to be assigned then). Not done in this gate.

## Phase 8: Polish

- [X] T-R03G0104-017 Run `--name ci-local -- swift test --package-path Packages/ExperiencesRound03`. — Verified 2026-12-03: ci-local exit 0 (scene 17 tests, core 77 tests)
- [X] T-R03G0104-018 VisualCore is unchanged. Run the reference regression in two chunks: `--name reference-1` and
  `--name reference-2`. — Verified 2026-12-03: reference-1 and reference-2 exit 0
- [X] T-R03G0104-019 Docs: update the README R03-G01 row and `docs/automatedtesting.md` (GL stills with a CPU coverage
  reference and the `VC_WRITE_STILLS` switch), then render and run `--name docs`. — Verified 2026-12-03: README row, testing-doc bullet; docs exit 0
- [X] T-R03G0104-020 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-03: script-tests exit 1 (EMPTY_PACKAGE: Scene and Experience targets of the unregistered game); package check widened (research, Implementation record); script-tests-r2 exit 0
- [X] T-R03G0104-021 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal,
  `build_catalog.py --check`, record and push. — Verified 2026-12-03: converge round 1 clean (0 findings); sealed; catalog check; recorded

## Traceability

- **FR-R03G0104-001** (purity), **FR-R03G0104-009** (digest) and **FR-R03G0104-010** (truth untouched): T-005,
  T-010, T-011 and T-012.
- **FR-R03G0104-002 … 005** (spirals, rings, volumes, markers): T-004 and T-005; the edge cases are in T-008.
- **FR-R03G0104-006** (tier budgets and fallback): T-006 and T-007.
- **FR-R03G0104-007** (closed meshes): T-008 and T-009.
- **FR-R03G0104-008** (reuse): T-010 and T-011.
- **FR-R03G0104-011** (GPU ownership, release and rebuild, failure): T-013 and T-014.
- **FR-R03G0104-012** (refusals): T-010 and T-005.

## Dependencies

- T-001 → T-002 → T-003, which blocks every story.
- US1 (T-004, T-005) comes before US2, US3 and US4: they share the compiler file and agent A writes them in one pass.
- US5 needs US4's framing (T-011).
- The polish tasks come after all stories.

## Parallel execution

- Agents A, B and C draft at the same time against the contract, since their files are disjoint.
- The lead runs the host pass while agent C's simulator code is installed.

## Implementation strategy

The MVP is US1 + US2 + US3 (a valid, bounded scene for every level). US4 pins determinism, and US5 proves the
picture through the GL path.
