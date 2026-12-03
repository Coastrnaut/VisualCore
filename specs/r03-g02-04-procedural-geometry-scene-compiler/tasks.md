# Tasks: R03-G02-04 — Ripple Clockwork: procedural geometry scene compiler

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/scene.md](contracts/scene.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G02-04 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers. Push at least once per gate, or every 30 minutes.
- **Order:** write the tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Package.swift`, the stills under `docs/apps/ripple-clockwork/stills/`, the pinned digest constants
    after two agreeing host runs, the documents, every run and every commit.
  - Agent A drafts `Scene/RippleClockworkScene.swift`, `Scene/RippleClockworkSceneCompiler.swift` and
    `Scene/ClockSceneFraming.swift`.
  - Agent B drafts `SceneTests/RippleClockworkSceneTests.swift`.
  - Agent C drafts `Experience/RippleClockworkGeometryDrawing.swift` and
    `ExperienceTests/RippleClockworkStillTests.swift`.
- **Fixtures:** the curriculum resource of R03-G02-03 (deterministic; no new seed); hand-built levels for edge cases
  (a zero-length volume, a gear of radius 1 grid unit, a zero-lift and a high-lift gear, the largest shape of 8 gears,
  12 nodes and 16 volumes) with fixed numbers; synthetic small budgets for the fallback. No random draw is used.
- **Tags:** [device] tasks wait for ImplementationLock-100. No [owner] task.
- **Paths:** `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/RippleClockwork/`.

## Phase 1: Setup

- [X] T-R03G0204-001 Baseline: VisualCore is unchanged since R03-G02-03 and ExperiencesRound03 differs from
  R03-G02-03's recorded commit only by the Harmonic Helix audit move (test target only). No baseline rerun on an
  unchanged commit. Re-read research §0. — Verified 2026-12-03: Verified 2026-12-03: only change since the R03-G02-03 record (80d76fdf8) is the Helix privacy audit moved into its test target; VisualCore unchanged; no baseline rerun
- [X] T-R03G0204-002 (lead) `Packages/ExperiencesRound03/Package.swift`: add the products and targets
  `RippleClockworkScene` (path `RippleClockwork/Scene`; deps RippleClockworkCore, VisualCoreScenes, VisualCoreMath)
  and `RippleClockworkExperience` (path `RippleClockwork/Experience`; deps RippleClockworkScene, RippleClockworkCore,
  VisualCoreScenes, VisualCoreMath, VisualCoreRendering on iOS only), plus `RippleClockworkSceneTests` (path
  `RippleClockwork/SceneTests`) and `RippleClockworkExperienceTests` (path `RippleClockwork/ExperienceTests`), in the
  shape of the Harmonic Helix targets. Expected: `swift build --build-tests` succeeds on the host. Experience sources
  are wrapped in `#if os(iOS)`. — Verified 2026-12-03: products and targets in Package.swift; host-scene-r5 builds and runs the scene targets (commit 7d92c7ef5)

## Phase 2: Foundational

- [X] T-R03G0204-003 [P] (agent A) `Scene/RippleClockworkScene.swift`: `ClockPartKind`, `ClockColorRole`,
  `ClockScenePart`, `ClockDetail` (`table` rows of research D2: tier 0 (12, 48, 8, 16), tier 1 (10, 40, 8, 12),
  tier 2 (8, 32, 6, 10), tier 3 (6, 24, 6, 8)), `RippleClockworkSceneError` (`reasonCode` "r3-g02.scene") and
  `ClockSceneSnapshot` (digest computed on read), exactly per contracts/scene.md. Every public declaration has `///`
  with range, cost and determinism. — Verified 2026-12-03: Scene/RippleClockworkScene.swift installed; host-scene-r5 exit 0

## Phase 3: User Story 1 — every level becomes a scene (P1)

Independent test: all 100 curriculum levels compile at start and witness settings, tick 0, tiers 0 … 3, with the
right part counts.

- [X] T-R03G0204-004 [P] [US1] (agent B) Tests first in `SceneTests/RippleClockworkSceneTests.swift`:
  - `everyCurriculumLevelCompiles`: 800 scenes; the counts are 1 path, g gears, n nodes, v volumes and 1 particle,
    with kinds and indices in order (SC-001).
  - `pathPassesThroughEveryTick`: for the first level of each band at start and witness settings, each of the 512
    world tick positions (grid ÷ 1,024, merged neighbours counted once) lies within 1e-9 of the centroid of its tube
    ring (SC-004).
  - `particleAndLastRingMeetTheField`: the marker's centre equals `RippleClockworkField.position` of all effective
    gears at the tick; the last gear ring's orbit passes within 2 grid units of the particle (SC-004).
  - `tickMovesOnlyRingsAndParticle`: ticks 0 and 37 give equal path, node and volume meshes and different ring and
    particle meshes (US1 AC2). — Verified 2026-12-03: SceneTests/RippleClockworkSceneTests.swift, 18 tests; host-scene-r5 exit 0
- [X] T-R03G0204-005 [US1] (agent A) `Scene/RippleClockworkSceneCompiler.swift` `compile`, per research D1:
  - validation order tier, tick, settings (no Core precondition reachable);
  - the path via `MeshShapes.tube(path: cycle ÷ 1,024, radius: max(0.008 R, 0.02), sides: pathSides, caps: false,
    closed: true)`;
  - gear rings via `MeshShapes.tube(path: orbit ellipse at ringSegments points, radius: min(0.004 R,
    0.1 · A ÷ 1,024), sides: ringSides, caps: false, closed: true)`, moved to the prefix position;
  - nodes, capsules and the marker via `MeshShapes.revolution`, turned and moved (normals turned too);
  - tick reduced mod 512 (research D5).

  Expected: T-004 passes. — Verified 2026-12-03: compile per D1 with shared Mesh.sphere/capsule/translated and LoopPeriod.minimal (research D8); host-scene-r5 exit 0

## Phase 4: User Story 2 — bounded geometry on every tier (P1)

Independent test: every scene's batch plan is within its tier's "Wave mathematics" budget; the fallback and refusal
are exercised with synthetic budgets.

- [X] T-R03G0204-006 [P] [US2] (agent B) Tests:
  - `everySceneFitsItsTier`: `vertexCount` and `drawCalls` ≤ `FamilyBudget.round3(.waveMathematics, tier:)`; tier 3
    ≤ 60 % of tier 0 vertices per level; prints `PROBE tier3-ratio <max>` (SC-002).
  - `overBudgetStepsDown`: an internal budget just below the tier-0 count gives `detailTier` 1 with the same parts
    (US2 AC3).
  - `tooSmallBudgetIsRefused`: a budget of 100 vertices gives `.budget` with reason code "r3-g02.scene". — Verified 2026-12-03: budget, fallback and refusal tests pass in host-scene-r5
- [X] T-R03G0204-007 [US2] (agent A) In the compiler: `BatchPlanner.plan` with one opaque identity `DrawItem` per part;
  step down the detail rows until the plan fits the requested tier's budget; past row 3 throw `.budget(tier:vertices:)`.
  Record `detailTier`, `vertexCount` and `drawCalls`. — Verified 2026-12-03: BatchPlanner plan per part, tier step-down and .budget refusal; host-scene-r5 exit 0

## Phase 5: User Story 3 — well-formed meshes (P1)

Independent test: every mesh of the 800 scenes and the edge-case levels validates closed.

- [X] T-R03G0204-008 [P] [US3] (agent B) Tests:
  - `everyMeshIsClosed` over the 800 scenes (SC-003);
  - `edgeCaseLevelsAreClosed` with hand-built levels: a zero-length volume (sphere), a gear of radius 1, a zero-lift
    and a maximum-lift gear, and the largest shape (8 gears, 12 nodes, 16 volumes);
  - `farTicksStayValid`: tick 10,000 gives the same digest as tick 10,000 mod 512 for the first level of each band;
  - `degeneratePathBecomesSphere`: an internal test of the path builder with fewer than 3 distinct points gives a
    closed sphere part with `degenerate == true` (reachable only for a tiny gear chain whose cycle rounds to fewer
    than 3 points, so the builder is tested directly). — Verified 2026-12-03: closure sweep over 800 scenes passes (host-scene-r5, PROBE scene-sweep-seconds 53.2)
- [X] T-R03G0204-009 [US3] (agent A) In the compiler: validate each mesh with `requireClosed: true` and throw
  `.mesh(part:reason:)` on a problem; when the path has fewer than 3 distinct points build the path part as a closed
  sphere of the marker radius at point 0 with `degenerate = true` (spec US3 AC2). — Verified 2026-12-03: requireClosed validation and degenerate path; host-scene-r5 exit 0

## Phase 6: User Story 4 — the same scene everywhere, separate from the truth (P1)

Independent test: 5 pinned digests on the host, equal on both simulators; fingerprints unchanged; cache equals compile.

- [X] T-R03G0204-010 [P] [US4] (agent B) Tests:
  - `digestsArePinned`: rc-001, rc-021, rc-041, rc-061 and rc-081 at the entry's `target`, tick 0, tier 0. The test
    prints `PROBE scene-digest <id> <hex>`; the constants are "RECORD" until two host runs agree (SC-005).
  - `replayGivesOneDigestPerStep`: rc-021's witness moves applied one by one give an equal digest list on a second
    compile.
  - `compilingLeavesThePlayStateUnchanged`: a `RippleClockworkPlay` state fingerprint before and after (SC-007).
  - `cacheEqualsCompileAndReuses`: `ClockSceneCache` snapshots equal `compile`; over 10 ticks and 3 setting changes
    `levelBuilds == 1` and `pathBuilds == 4` (FR-009).
  - `refusals`: a dial-step list of the wrong length, a step out of range, a ratio index out of range, tier −1, tier
    4 and tick −1 each throw with "r3-g02.scene" (SC-007, ≥ 5).
  - `PROBE scene-compile-ms` for the largest curriculum level at tier 0 (SC-008; printed only). — Verified 2026-12-03: cache, digest and tick-reduction tests pass in host-scene-r5
- [X] T-R03G0204-011 [US4] (agent A) `ClockSceneCache` (research D4), the digest per research D3, and
  `Scene/ClockSceneFraming.swift` (bounds centre and radius; camera yaw 0.6, pitch 0.35, distance 2.2 × radius). — Verified 2026-12-03: ClockSceneCache with cycle reuse, digest per D3; host-scene-r5 exit 0
- [X] T-R03G0204-012 (lead) Run `--name host-scene` twice, pin the 5 digests, and run `--name host-scene-r3` with them
  pinned. Expected: all pass. — Verified 2026-12-03: host-scene, -r2 … -r5 exit 0 with the 5 digests pinned (rc-001 78b69aab…, rc-081 eca0f461…); visualcore-tests exit 0

## Phase 7: User Story 5 — real stills from the GL renderer (P2)

Independent test: 5 stills per runtime drawn off screen meet the coverage bounds; failure, release and rebuild paths.

- [X] T-R03G0204-013 [P] [US5] (agent C) `ExperienceTests/RippleClockworkStillTests.swift` (iOS only):
  - `stillsMatchTheCPUCoverage`: the 5 levels at 256 × 256 through `RenderHost.renderOffscreen` with
    `RippleClockworkGeometryDrawing`; a CPU rasterization of the same projected triangles; ≥ 95 % of covered pixels
    have a non-black pixel within 1 px and ≤ 2 % of pixels outside the mask dilated by 1 px are non-black. It prints
    `PROBE still <id> <runtime> sha256=<hex>` and, under `VC_WRITE_STILLS`, writes PNGs (SC-006).
  - `releaseAndRebuild`: after `releaseGPU()`, after posting `UIApplication.didReceiveMemoryWarningNotification`, and
    after `RenderHost.recreateContext()`, the next frame rebuilds every part and its pixels are equal.
  - `updateRebuildsOnlyChangedParts`: after a tick change, the path, node and volume renderers are kept.
  - `failureDrawsNothingPartial`: a forced setup failure sets `failureReason` and the frame is the clear colour only. — Verified 2026-12-03: RippleClockworkStillTests 4 tests pass on sim-27.2 (scene-27-r3) and sim-26.5 (scene-26); coverage complete, stray 0
- [X] T-R03G0204-014 [US5] (agent C) `Experience/RippleClockworkGeometryDrawing.swift`, a `RenderScene` per the
  contract, as Harmonic Helix's drawing: one `MeshRenderer` per part with its colour role's RGBA (spec §Colour roles)
  through `DepthMeshPass`; clear colour black; a test-only failure seam (internal); replaced renderers set aside and
  released together; `releaseGPU` (also on the memory-warning notification, observed from `setup` to `teardown`),
  `update` and `teardown`. — Verified 2026-12-03: RippleClockworkGeometryDrawing draws 5 stills; release/rebuild, partial-update and failure tests pass on both simulators
- [X] T-R03G0204-015 (lead) Run `--name scene-27` and `--name scene-26`: `scripts/xcodebuild_package.py …
  --scheme ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
  RippleClockworkSceneTests RippleClockworkExperienceTests`. Expected: digests equal to the host; the stills pass.
  Then run with `VC_WRITE_STILLS` and commit the 10 PNGs under `docs/apps/ripple-clockwork/stills/{ios27,ios26}/`. — Verified 2026-12-03: scene-27-r3 and scene-26 exit 0 (22 tests each), scene digests equal to the host; 10 PNGs written, SHA-256 identical across iOS 27.2 and 26.5
- [ ] T-R03G0204-016 [device] After ImplementationLock-100: frame time and memory of a band-5 scene on D1–D3 (device
  campaign evidence id to be assigned then). Not done in this gate.

## Phase 8: Polish

- [X] T-R03G0204-017 Run `--name ci-local -- swift test --package-path Packages/ExperiencesRound03`. — Verified 2026-12-03: ci-local exit 0 (swift test ExperiencesRound03: 122 + 92 tests pass)
- [X] T-R03G0204-018 VisualCore changed (research D8: `MeshPlacement`, `LoopPeriod`, a leaner `validate`): run
  `--name visualcore-tests` (`swift test --package-path Packages/VisualCore`), `check_public_api.py`, and the reference
  regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-03: visualcore-tests exit 0, check_public_api PASS (4448, +6), check_documented_api PASS for RippleClockwork; reference-1 and reference-2 exit 0
- [X] T-R03G0204-019 Docs: update the README R03-G02 row and `docs/automatedtesting.md`, regenerate the package
  manifest if the packaging check needs it, then run `--name docs`. — Verified 2026-12-03: README R03-G02 row and docs/automatedtesting.md updated, VisualCore README documents MeshPlacement and LoopPeriod; no Ripple package manifest yet (created at R03-G02-10), Helix manifest PASS; docs exit 0
- [X] T-R03G0204-020 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-03: script-tests exit 0 (run alone)
- [X] T-R03G0204-021 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal,
  `build_catalog.py --check`, record and push. — Verified 2026-12-03: converge round 1 appended T-022 (done); round 2 appended nothing; sealed, build_catalog --check and recorded

## Traceability

- **FR-R03G0204-001** (purity), **FR-R03G0204-010** (digest) and **FR-R03G0204-011** (truth untouched): T-005,
  T-010, T-011 and T-012.
- **FR-R03G0204-002 … 006** (path, gears, nodes, volumes, particle): T-004 and T-005; the edge cases are in T-008.
- **FR-R03G0204-007** (tier budgets and fallback): T-006 and T-007.
- **FR-R03G0204-008** (closed meshes): T-008 and T-009.
- **FR-R03G0204-009** (reuse): T-010 and T-011.
- **FR-R03G0204-011** (GPU ownership, release and rebuild, failure): T-013 and T-014.
- **FR-R03G0204-012** (refusals): T-010 and T-005.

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

## Phase 9: Convergence

- [X] T-R03G0204-022 Record the host compile time of the largest level in a release build as
  `--name compile-time -- swift test -c release --package-path Packages/ExperiencesRound03 --filter
  RippleClockworkSceneTests.probeCompileTimeOfTheLargestLevel` (the debug probe inside the parallel suite printed
  1,313.6 ms) per SC-R03G0204-008 (partial) — Verified 2026-12-03: compile-time exit 0: release build, rc-083 tier 0 in 26.2 ms (17,790 vertices), under 50 ms
