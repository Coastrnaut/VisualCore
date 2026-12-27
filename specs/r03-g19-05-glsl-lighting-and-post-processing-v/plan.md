# Implementation Plan: R03-G19-05 — GLSL lighting and post-processing visual signature of Pendulum Timeglass

**Branch**: `main` | **Date**: 2026-12-26 | **Spec**: [spec.md](spec.md) | **Gate**: `R03-G19-05`

**Input**: the feature specification (clarified 2026-12-26, amended at checklist and analyze), the independent model
`g1905`, and the executed plan of R03-G16-05 as the pattern. The design was built on
2026-12-26.

## Summary

Pendulum Timeglass gets its look: brass machinery, glass and steel bobs over true shadows, the whole run as ghosts with
sand behind and clear glass ahead, a glowing present, lit marks and synced rings, and a tick transition that plays the
same frames forward and back. The scene compiler of R03-G19-04 is not edited.

- **Lift**: `TickBlend` in VisualCoreParameters (clarify Q1; [contracts/tick-blend.md](contracts/tick-blend.md)), CPU
  only, 8 API lines, installed in its own window before any game file.
- **`PendulumTimeglassScene`** (pure, host-tested): look and table (`PendulumTimeglassLook.swift`), codes, present and
  states (`TimeglassPartCodes.swift`), the CPU twin with the vertex deformation (`TimeglassShading.swift`).
- **`PendulumTimeglassExperience`** (iOS): eight GLSL programs on two vertex stages
  (`PendulumTimeglassShaders.swift`), the lit drawing with transition, glow and flat fallback
  (`PendulumTimeglassLitDrawing.swift`).
- **Evidence**: 44 run-checks; interface evidence on iOS 27.2 only, through `<export>`; iOS 26.5 at X-R03-G19 (O3).

## Technical Context

- **Language/Version**: Swift 6 strict concurrency; GLSL ES 3.00 through `ShaderBundle.visualCoreIncludes`; no
  `#version` line in game sources.
- **Primary dependencies**: VisualCoreScenes, Math, Simulation (present); PendulumTimeglassScene gains
  VisualCoreShaderSource, EffectsGraph, Parameters and Diagnostics; its tests also VisualCoreTestSupport; the
  Experience target and its tests the same four and VisualCoreEffects (iOS only), as Color Vaults.
- **Storage**: none at run time; five PNGs and `SHA256SUMS` as evidence.
- **Testing**: Swift Testing on macOS for the pure targets; `xcodebuild_package.py` on the iOS 27.2 simulator.
- **Target platform**: iOS and iPadOS 26.5 and later; macOS host for the pure targets.
- **Project type**: one experience inside the single app; no app target, bundle identifier or XcodeGen change.
- **Performance goals**: 60 frames per second budget handed to the governor; device cost measured on devices only.
- **Constraints**: ≤ 32 uniform vectors per program; a transition frame changes uniforms only; every simulator run
  under 540 s; new host tests ≤ 30 s of test time.
- **Scale/Scope**: 4 tiers, 5 palettes, 15 surface classes and the backdrop, 100 levels, ≤ 484 echoes per scene.

## Constitution Check

*Gate: passes before research; re-checked after design.*

| Principle | Result |
|---|---|
| I Proven renderer only | pass: shared `LitPartDrawing` on GL ES → ANGLE → Metal; no second renderer; nothing in `Vendor/angle` or `External/projectm-ios` changes |
| II App-neutral public API | pass: `TickBlend` names ticks and frames only; game types stay in the game's targets; no ProjectM type |
| II-a Preserve the reference | pass: `reference-1` and `reference-2-x` (seven steps in two chunks) after the lift |
| III GPU lifecycle and thread ownership | pass: GPU objects belong to their context on the main actor; loss, resize and memory warning tested with 0 leaks |
| IV Host-testable, test-first | pass: look, codes, states, twin and deformation are pure and host-tested; digests pinned after two agreeing runs |
| V Implementation before devices | pass: no device step; device automation waits for `guard-device` |
| VI Evidence over assertion | pass: every number is a run-check; simulator results are never called device evidence |
| VII Native, accessible UI | pass: Reduce Motion cuts and holds the beat, Reduce Flashing halves the glow; no state by colour alone; audits wait for devices |
| VIII Public Apple APIs, privacy | pass: no new system API, no network, no tracking code |
| IX Bounded untrusted input | pass: every look field, variety value, palette name and frame is checked; shader loops have constant bounds |
| X Licensing and provenance | pass: own code over shared code; no asset |
| XI One app and stable identity | pass: sources in the existing Pendulum Timeglass targets; no app target or identifier |
| XII One purchase, no advertising | pass: premium entitlement untouched; no advertising code |
| XIII Code-driven visuals and reuse | pass: GLSL over existing procedural meshes; one lift; no `vc_`, lamp or ease copy (rows 21 … 23); a deforming vertex stage stays local with one user (O5) |

Re-check after design: unchanged (pass). Two complexity items (§Complexity Tracking).

## Project Structure

### Documentation (this feature)

```text
specs/r03-g19-05-glsl-lighting-and-post-processing-v/
├── spec.md, checklists/requirements.md          (exist)
├── plan.md, research.md, data-model.md, quickstart.md
├── contracts/look.md, contracts/shaders.md, contracts/tick-blend.md
└── tasks.md                                      (tasks step)
```

### Source files, one owner each

`PT` = `Packages/ExperiencesRound03/PendulumTimeglass`, `VC` = `Packages/VisualCore`.

| File | State | Owner |
|---|---|---|
| `VC/Sources/VisualCoreParameters/TickBlend.swift` | new | A |
| `VC/Tests/VisualCoreParametersTests/TickBlendTests.swift` | new | A |
| `PT/Scene/PendulumTimeglassLook.swift` | new | B |
| `PT/Scene/TimeglassPartCodes.swift` | new | B |
| `PT/Scene/TimeglassShading.swift` | new | B |
| `PT/SceneTests/PendulumTimeglassLookTests.swift` | new | C |
| `PT/Experience/PendulumTimeglassShaders.swift` | new | D |
| `PT/Experience/PendulumTimeglassLitDrawing.swift` | new | D |
| `PT/ExperienceTests/PendulumTimeglassLookParityTests.swift` | new | A (after the lift) |
| `PT/ExperienceTests/PendulumTimeglassLitStillTests.swift` | new | A (after the lift) |
| `PT/ExperienceTests/PendulumTimeglassLitSafetyTests.swift` | new | A (after the lift) |
| `PT/SceneTests/PendulumTimeglassLookProbeTests.swift` | new | lead |
| `Packages/ExperiencesRound03/Package.swift` (two steps: scene targets with the probe, experience targets with their files) | edited | lead |
| `docs/api/visualcore-public-api.txt`, `VC/README.md` | edited | lead |
| `docs/apps/pendulum-timeglass/stills-lit/ios27/` (5 PNGs, `SHA256SUMS`) | new | lead |
| `README.md`, `docs/automatedtesting.md`, spec amendments, `.github/workflows/ci.yml` (only if row 35 demands it) | edited | lead |

`PendulumTimeglassLitSafetyTests.swift` is one file more than the spec's list: it separates the tests that must not run
with the still write switch and keeps each simulator run short. Not edited: `PendulumTimeglassScene.swift`,
`PendulumTimeglassSceneCompiler.swift`, `PendulumTimeglassGeometryDrawing.swift`, every `GLSL/vc/*.glsl`.

## Architecture and data flow

```text
TimeglassCurriculumEntry ── palette, variety ──────────────┐
frame index ── beat ───────────────────────────────┐       │
step a → b, frame i, N ─ TickBlend ─ TimeglassPresent      │
   (VisualCoreParameters)     (tick, share)  │     │       │
                                             ▼     │       │
schedule, tick ─ TimeglassSceneCache ─ TimeglassSceneSnapshot (parts, records, bounds)
                                 │           │     │       │
              TimeglassPartCodes │           ▼     ▼       ▼
              (coded copies)     │   TimeglassStateUniforms, TimeglassLook (tier ← FrameTimeGovernor)
                                 ▼           │
                       CodedPartCache        ├───────────► TimeglassShading (CPU twin; host tests, parity)
                                 │           ▼
                                 └─► PendulumTimeglassLitDrawing (iOS)
                                      LitPartDrawing: backdrop → machinery → dial → echoes → marks
                                      → pendulum → cursor → verdict  (all opaque, depth tested)
                                             │ linear light, fit, sRGB
                                             ▼
                                      EffectScene.glowWrapped (threshold, blur, add; flash limit)
                                             │ failure at any GL step
                                             └─► PendulumTimeglassGeometryDrawing (flat, R03-G19-04)
```

**Call flow of one frame.** `setBeat`, `setTransition` or `update` store inputs (no GL). A tick or schedule change asks
the cache for the snapshot of `present.tick`, codes the parts whose mesh changed and hands the list to `LitPartDrawing`.
`render` → shared lifecycle → `drawLit`: camera and backdrop frame once, states once, then one uniform write and one
draw per part. A transition frame touches neither the cache nor a buffer.

**End of a step.** Frame 0 and frame N rest on tick a and a + 1 (`TickBlend.restingTick`): the drawing uses that tick's
own snapshot undeformed, in both directions, so mirrored frames stay byte-equal at the ends too.

## Package dependency graph

```text
VisualCoreMath ◄── VisualCoreParameters (TickBlend) ◄──┐
VisualCoreScenes, ShaderSource, EffectsGraph,          ├── PendulumTimeglassScene ──► PendulumTimeglassCore
Diagnostics, Simulation ◄──────────────────────────────┘            ▲
VisualCoreRendering, VisualCoreEffects (iOS) ◄── PendulumTimeglassExperience
```

No edge from a Core to a Scene, from a Scene to Rendering, or between games. **XcodeGen**: none; the app target does
not link the game before its X gate.

## Decisions (ADR table)

| # | Decision | Rejected | Research |
|---|---|---|---|
| 1 | `TickBlend` drops the direction at init; resting frames use the resting snapshot | direction-of-travel lerp (176 of 11,400 differ); elapsed time | D1 |
| 2 | Eight programs, `u_class` for the three machinery parts | one über-program; ten programs | D6 |
| 3 | A game-local deforming vertex stage for pendulum and cursor | CPU rebuild per frame; lifting it with one user | D4, O5 |
| 4 | The rod's width is corrected by one gain g, the shear continued over the caps | plain shear, whose rod is up to 0.0146 too thick at a step's end; a clamped shear, whose cap rings are up to 0.0121 off | D4, A4 |
| 5 | Continuous sand weight clamp(τ − t, 0, 1) | a hard side test that pops at the step's start | D3, A1 |
| 6 | Echo tick from the undeformed z band | `VertexCode` at scale 128 | spec Q3 |
| 7 | Palette as `vec4[4]` with luminance in w | a new vec3 array setter in VisualCoreRendering | D6 |
| 8 | Emission through `levelled`, whose lift (R03-G17-05) lands before the scene install | an inline copy without a recorded amendment | D5 |
| 9 | Opaque ghosts; translucent classes unused | alpha-blended stacks | spec Q2, D5 |
| 10 | iOS 27.2 through the export; stills in their own run | in-repository runs (they hang) | D9 |

## Swift ↔ GLSL boundary and fail-closed paths

Swift owns every number: constants are interpolated from `TimeglassShading`, state arrives as the uniforms of
[contracts/shaders.md](contracts/shaders.md), vertices carry position, normal and uv.x code. No uniform buffer, no
texture beyond the shared glow's.

| Failure | Path |
|---|---|
| look or variety out of range | throws `r3-g19.look`, first field named; before any GL call, so the drawing keeps its last look |
| unknown palette name, no entry | nocturne, neutral variety |
| tick, schedule or tier refused by the cache | `sceneReason`; previous picture kept |
| part codes do not add up | that part `VertexCode.uncoded`; in its own draw count uniform 0 (marks, cursor, verdict), L = −1 (dial), coded flag 0 (pendulum); no emission, no deformation; `codeReason` |
| step not adjacent, frame outside 0 … N, N = 0, Reduce Motion | cut to the end tick |
| present does not match the snapshot, or a share at the horizon | drawn at rest |
| program or buffer build fails, draw throws | flat fallback, `fallbackReason` |
| unknown program class, or an include that cannot be expanded | `programSource` does not throw: `#error` source or an unexpanded include, so a build failure, so the fallback |
| glow graph over the effect quota | shared renderer passes the scene through and records the error |

## Context lifecycle

`setup` (new context) clears a former fallback; renderers and programs are built on the first frame; `resize` rebuilds
the glow targets; a context loss drops GPU handles and rebuilds from the coded copies (CPU data, kept); a memory warning
calls `releaseGPU()`; `teardown` leaves 0 objects. All through `LitDrawingLifecycle`. Tests: release, recreate, resize
to 128 px and back, memory warning; each redraws the first frame byte for byte.

## CPU and renderer isolation

`PendulumTimeglassScene` imports no rendering module; its types are `Sendable` values without a clock. The drawing is
`@MainActor`, owns its cache (`TimeglassSceneCache` is not `Sendable`) and never writes to a play. Uniform values are
computed by pure functions that host tests call; only the writers are main-actor.

## Numeric stability

- `restingTick` avoids comparing a floating τ with an integer; share is exactly 0 at rest.
- `ease` gives 0 and 1 exactly at the ends; Δ at share 1 is exactly the position difference (half-integers).
- Zero normals pass the shared guard; luminance divisions use max(Y, 1e-5) and the smallest palette Y is 0.239.
- The rod gain is √(s² + (d + Δ)²) ÷ √(s² + d²) with s = 1.22, finite and positive for every d; w is not clamped on the
  rod, so the map is affine and its normal matrix constant.
- The film's height share is clamped to 0 … 1: a pole rounded past y 0.40 or 0.84 stays in 240 … 480 nm.
- Band rounding has a margin of 0.26 of a tick on either side; `highp` is forced in every stage.
- `pow` in the ghost fade sees 1 − t in 0 … 1 and an exponent 1.5.

## Memory budget

At 1,290 × 2,796 px: scene target about 14 MB, colour and depth about 29 MB, tier 0 blur targets about 14 MB (R03-G16-05
arithmetic), coded copies ≤ 174,816 bytes, uniforms < 1 KB per draw. About 57 MB, all released on a memory warning. No
allocation per transition frame. The quota test covers 2,048 × 2,732 px on every tier.

## Quality tiers

`TimeglassLookTable.standard.looks.count` is 4 and a host test compares it with `TimeglassSceneDetail.table.count`
(PendulumTimeglassScene.swift:164) and with the governor's level count. No experience core exists yet: the first later
gate that adds `PendulumTimeglassExperienceCore` declares `qualityTiers` from this table and copies the Polar Waveglass
test (`PolarWaveglassGoldenTests.swift:229`). Carried forward in tasks.md so the presenter's levels cannot differ.

## Behaviour with the neighbouring lifts

| Lift | It lands first | This gate lands first |
|---|---|---|
| `LitShading.levelled`, `vc/level.glsl` (R03-G17-05) | the ruled order: twin and GLSL call it; row 44 proves it before the install, row 21 forbids `1e-5` | only the scene install (T-R03G1905-031) waits. If the lead records an amendment instead, `emission` and `pt_emission` hold `c ÷ max(Y, 1e-5) · level`, row 44 is not applicable and row 21 runs without `-e "1e-5"`; the later switch is bit-identical in Swift and within 2/255 in GLSL, and repeats rows 26 and 28 … 30 |
| translucent classes in `LitPartDrawing` (R03-G18-05) | not used; the set stays empty | nothing to do; every class here is opaque |
| bead stack `Mesh.beads` (R03-G21-04, landed as `0579eafa2`) or the like (R03-G20-04) | rows 1, 19, 20 and 31 stand on `0579eafa2`; meshes equal bit for bit, so digests, codes and bands hold; a later edit re-bases the four rows together | that gate edits the scene compiler afterwards; the look suites are its regression |

## Pre-mortem — visual complexity of a temporal puzzle

*It is release day and players say the stills are pretty but they cannot tell which bob goes where.* The most likely
cause: up to 44 echoes, four dials, four bobs and rings compete, and the glow of a present echo hides the shadow the
player must align. Signs we would have ignored: `lit-order` passes on means while pt-081's shadows cover fewer than 4
pixels and are printed as skipped; the glow band rises where two stacks are one unit apart.
Prevention in this plan: only three classes may exceed 0.25; ghosts fade in 6 ticks to a floor; the shadow must be
below the bed and its lit badge above every capped class in every still; order is measured at 512 px and the glow band
at 1,024 px (A33);
skipped classes are listed in the tick, and an ordered class (shadow, present echo, lit mark, ring, past and future
echo) skipped in every scene that holds it fails `testClassesKeepTheOrder`; the lead looks at each still at full size
and
records
one sentence per still. If pt-081 is unreadable, `presentLevel` stays in its window (0.5349 … 0.5635) and the glow
radius of tier 0 is lowered first; the change goes through the model and the digest.

## Host commands, simulator matrix, device automation

Host: `swift build` and `swift test --package-path Packages/ExperiencesRound03` or `Packages/VisualCore` with the
filters of §Run-checks. Fixtures: the stored curriculum JSON and the `r03-g19-*` test levels; no new fixture file.

| Runtime | This gate | X-R03-G19 |
|---|---|---|
| iOS 27.2 (`sim-27.2`) | rows 25 … 30 | app follow-through |
| iOS 26.5 (`sim-26.5`) | none (O3) | parity, stills, digest, cross-runtime ≤ 2/255 |
| Devices D1, D2, D3 | none before `ImplementationLock-100` | none |

Device automation is prepared but disabled: the still and safety suites have no simulator-only code and can run in the
device campaign; `migration_ledger.py guard-device` refuses them until the lock.

## Simulator route

As specs/r03-g16-06-touch-and-spatial-interaction/plan.md §Simulator route defines it: `<export>` and `<clone>` stand
for relative paths from the repository root to a `git archive HEAD` export and an APFS clone kept outside ~/Documents;
the real relative path appears only in an attestation's argv.

1. Commit sources and tests; extract `git archive HEAD` into the export, or refresh changed files only.
2. APFS-clone (`cp -c -R`) `External/projectm-ios/Build/ANGLEFrameworks` into the same place in the export
   (settled by R03-G17-05's O1: an ExperiencesRound03 export builds and tests with it).
3. Row 25 builds; rows 26 and 27 run **without** the write switch (unset in that shell: row 27 selects
   `PendulumTimeglassStillTests`, which would write its flat PNGs into the lit folder under the same names).
4. Row 28 runs `PendulumTimeglassLitStillTests` alone with `TEST_RUNNER_VC_WRITE_STILLS` set in that shell to the
   absolute path of the export's own `docs/apps/pendulum-timeglass/stills-lit/ios27`. Never together with
   `PendulumTimeglassStillTests`: both write `<level>.png` to the switch's folder.
5. Copy the five PNGs into the repository, write `SHA256SUMS`, run rows 29 and 30.
6. Before each run `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing. A run near 540 s is
   split by `--only-testing`, never extended.

## Run-checks

`python3 scripts/migration_ledger.py run-check --gate R03-G19-05 --name <name> --timeout 540 -- <argv>` (script tests:
`--timeout 900`). Argument lists only; relative paths only; `\|` in a table cell is `|` inside one argument. Absence
checks use `git grep --no-index -L` (exit 0 when the file lacks every pattern). Times are estimates. Row 44 was added at
analyze and runs before row 15. Repeats planned from the start: `host-build-r2` (row 13), `docs-r2` (row 37).

| # | Name | argv | Expected | s |
|---|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat 0579eafa2 -- Packages/ExperiencesRound03/PendulumTimeglass docs/apps/pendulum-timeglass` | exit 0 (re-based at T-R03G1905-001 when another gate edited the scene) | < 1 |
| 2 | `model` | `python3 -I .autonomy/private/lead-scripts/g1905/run_all.py .` | prediction digest `fd0873c8…cb695`, 6 of 6 self-checks | 5 |
| 3 | `api-before` | `python3 scripts/check_public_api.py` | "undocumented: 0"; count N recorded; run between two lift windows, because another gate's uncommitted lift makes it fail | 0.5 |
| 4 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PendulumTimeglass --baseline .build/r03g1905-pt-api-before.txt --update` | 281 before (gitignored file) | 0.1 |
| 5 | `host-params` | `timeout 540 swift test --package-path Packages/VisualCore --filter TickBlendTests` | 6 tests pass | 10 … 60 |
| 6 | `host-params-all` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreParametersTests` | every parameters test passes | 20 … 60 |
| 7 | `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreParameters` | 0 undocumented | 1 |
| 8 | `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression in the new files | 10 … 60 |
| 9 | `api-update` | `python3 scripts/check_public_api.py --update` | the 8 lines of contracts/tick-blend.md added, none removed | 0.5 |
| 10 | `api` | `python3 scripts/check_public_api.py` | count N + 8; "undocumented: 0" | 0.5 |
| 11 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | 3 steps pass | 25 … 60 |
| 12 | `reference-2-x` | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | 4 steps pass | 30 … 90 |
| 13 | `host-build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | builds after the manifest edit | 30 … 180 |
| 14 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassLookProbeTests` | run lengths and totals per detail row, echo band, bob and mark widths at 256 and 512 px, undeformed rod radius, still counts printed; no film or class figure, the look does not exist yet | 40 … 150 |
| 15 | `host-look` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassLook --skip PendulumTimeglassLookPinTests` | all pass, the probe suite included (same prefix); `PROBE pt-look-digest <hex>`, `PROBE coded row=0 scenes=200 vertices=407978 mismatches=0`, `PROBE pt-codes …` (the quarters), `PROBE pt-rod …` (0.03; at most 1e-12) | 25 … 150 |
| 16 | `host-look-a2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassLook --skip PendulumTimeglassLookPinTests` | the same digest (RECORD rule) | 25 … 150 |
| 17 | `host-look-pin` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassLookPinTests` | pinned digest equal (compared in debug only) | 15 … 60 |
| 18 | `host-look-all` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneTests` | scene, pin-set, look, probe and pin suites pass; the count in the tick is theirs together | 110 … 200 |
| 19 | `pt-scene-pins` | `python3 scripts/compare_line_range.py 0579eafa2 Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassSceneTests.swift 369 373` | exit 0 (five scene digests) | < 1 |
| 20 | `scene-sources-unchanged` | `git diff --exit-code --stat 0579eafa2 -- Packages/ExperiencesRound03/PendulumTimeglass/Core Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassScene.swift Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassSceneCompiler.swift Packages/ExperiencesRound03/PendulumTimeglass/Experience/PendulumTimeglassGeometryDrawing.swift` | exit 0 | < 1 |
| 21 | `pt-no-lamp-copy` | `git grep --no-index -L -F -e "base + SIMD3<Double>(repeating:" -e "lit + SIMD3<Double>(repeating:" -e "1e-5" -- Packages/ExperiencesRound03/PendulumTimeglass/Scene/TimeglassShading.swift` | exit 0 (file listed: no lamp sum and no inline division; under a recorded inline amendment without `-e "1e-5"`) | < 1 |
| 22 | `pt-no-blend-copy` | `git grep --no-index -L -F -w -e ease -- Packages/ExperiencesRound03/PendulumTimeglass/Scene/TimeglassPartCodes.swift` | exit 0 (file listed: the easing is only in `TickBlend`; the word must not appear in a comment either) | < 1 |
| 23 | `pt-no-vc-copy` | `git grep --no-index -L -E -e "(vec3\|float\|vec2\|vec4\|int) vc_[A-Za-z]+\(" -- Packages/ExperiencesRound03/PendulumTimeglass/Experience/PendulumTimeglassShaders.swift` | exit 0 | < 1 |
| 24 | `vc-glsl-untouched` | `git diff --exit-code --stat <t001> -- Packages/VisualCoreRendering/Sources` | exit 0 (no other game's shader pin can change); re-based on the lift's commit when R03-G17-05 or R03-G18-05 lands in between | < 1 |
| 25 | `sim-build-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` | builds; `-r2` continues a timed-out build | 200 … 540 |
| 26 | `sim-27-look-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PendulumTimeglassSceneTests/PendulumTimeglassLookTests PendulumTimeglassSceneTests/PendulumTimeglassLookPinTests PendulumTimeglassExperienceTests/PendulumTimeglassLookParityTests --result-name r03g1905-look-27-x` | 20 grids ≤ 2/255, deformation ≤ 0.5 px, digest equal to the host's, ≤ 32 vectors per program | 60 … 240 |
| 27 | `sim-27-safety-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PendulumTimeglassExperienceTests/PendulumTimeglassLitSafetyTests PendulumTimeglassExperienceTests/PendulumTimeglassStillTests --result-name r03g1905-safety-27-x` (no write switch) | flashes ≤ 3 with a largest region change ≥ 0.1 printed, Reduce Motion and Flashing, fallback, lifecycle, 0 leaks; the five `PROBE still` digests of the flat drawing equal `docs/apps/pendulum-timeglass/stills/ios27/SHA256SUMS`, read line by line before the tick | 60 … 240 |
| 28 | `stills-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PendulumTimeglassExperienceTests/PendulumTimeglassLitStillTests --result-name r03g1905-stills-27-x` (write switch in the shell) | 5 PNGs at 256 px, `PROBE lit-still`; `lit-order` on 512-px draws of the five, `glow-band` ≥ 0.02 on their 1,024-px draws (at 512 px four levels gave 0.0073 … 0.0146) and `lit-order` with the future echoes on pt-058 and pt-093; no ordered class skipped in every scene that holds it; pt-058 pair byte-equal; class footprints printed by `lit-order` | 40 … 200 |
| 29 | `stills-copied-27` | `python3 scripts/compare_stills.py --a <export>/docs/apps/pendulum-timeglass/stills-lit/ios27 --b docs/apps/pendulum-timeglass/stills-lit/ios27 --ids pt-001 pt-021 pt-041 pt-061 pt-081 --limit 0` | 5 stills, maxdiff 0/255 | < 1 |
| 30 | `stills-sums-27` | `python3 scripts/compare_stills.py --a docs/apps/pendulum-timeglass/stills-lit/ios27 --b docs/apps/pendulum-timeglass/stills-lit/ios27 --limit 0` (after `SHA256SUMS`) | `SHA256SUMS: ok (5 stills)` | < 1 |
| 31 | `g1904-stills-unchanged` | `git diff --exit-code --stat 0579eafa2 -- docs/apps/pendulum-timeglass/stills` | exit 0 | < 1 |
| 32 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PendulumTimeglass --baseline .build/r03g1905-pt-api.txt --update` | 430 (281 + 149, contracts/look.md); 0 undocumented | 0.1 |
| 33 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression | 10 … 120 |
| 34 | `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneTests.probeCompileTimeOfTheLargestLevel` | scene compile time printed, and the Release build of the new files | 100 … 200 |
| 35 | `ci-mirror-e` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglass` (alone; the filter committed in ci.yml for the game's group at that time, O6) | ≤ 459 s; above 432 s a warning in the record | 150 … 200 |
| 36 | `readme-lift` | `git grep -n -F -e TickBlend -- Packages/VisualCore/README.md` | listed | < 1 |
| 37 | `docs` | `python3 scripts/validate_docs.py` | exit 0 | 2 |
| 38 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (alone) | exit 0 | 45 … 260 |
| 39 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (alone) | exit 0 | 20 … 40 |
| 40 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (alone) | exit 0 | 320 … 380 |
| 41 | `autocreator` | `python3 scripts/validate_autocreator.py` | exit 0 | 2 |
| 42 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | state recorded, or the read deferred and stated so (owner ruling 2026-12-26) | < 5 |
| 43 | `catalog` | `python3 scripts/build_catalog.py --check` (last, after any `planning_index.py build`) | exit 0 | 1 |
| 44 | `level-lift` | `git grep -n -F -e "func levelled" -e "vec3 vc_litLevelled" -- Packages/VisualCore/Sources/VisualCoreShaderSource Packages/VisualCoreRendering/Sources` | two lines, one Swift and one GLSL (one line alone also exits 0, so both are read); runs before the scene install; not applicable under a recorded inline amendment | < 1 |

**RECORD rule.** Rows 15 and 16 print the look digest with the pin holding the text `RECORD`; the lead pins the value
only when both exits are 0 and both digests agree, then runs row 17. The model predicts `79133aac…c756d`; any other
value is a finding to explain (a field order or a number), never silently pinned. The comparison is debug only (`#if
DEBUG`): optimised code may give another last bit. Lit PNG digests are printed and
stored in `SHA256SUMS`, not asserted. A failed check is repeated as `-r2` after the fix and both stay on record.

## CI timing

CI group e holds Pendulum Timeglass alone today (`.github/workflows/ci.yml:332`, last mirror 143.3 s). R03-G20-04 plans
to move Time-Lock Labyrinth there; row 35 therefore uses the filter committed at that moment. Measured-mirror rule: the
mirror runs alone after the last source change; ≤ 432 s fine; 432 … 459 s a warning in the record; above 459 s the
group's heaviest game moves to the next free group with a dated comment, and both groups are measured again. No test is
shortened. Host suites compute each sweep once per process (a static fixture), as in R03-G16-05.

## Order of work

1. **T-001**, in a moment between two VisualCore lift windows: rows 1 … 4; if another gate touched the scene, its
   tests, its flat drawing or its stills, re-base `0579eafa2` in rows 1, 19, 20 and 31 together and name the commit;
   `<t001>` in row 24 is this task's commit; note whether `LitShading.levelled` is in the source.
2. **Lift window** (no other gate's agent builds VisualCore): install A's two files; rows 5 … 10; README paragraph;
   one commit with source, tests, baseline and README; rows 11 and 12, once for this gate; push after
   `prepush_scan.py`.
3. **Manifest and probe** (lead): Package.swift for the two scene targets, row 13, the probe, row 14; probe results
   annotated into research D3.
4. **Parallel drafts** in scratch copies: B, C and D from the contracts; A writes the three simulator suites.
5. **Scene install**, after R03-G17-05's lift commit: row 44, B, then C; row 13 again (`host-build-r2`), rows 15, 16,
   pin, 17, 18 … 22. Commit.
6. **Experience install**: Package.swift for the two experience targets, D, then A's suites; rows 23, 32; commit;
   export; row 25; push; rows 26 … 31. Commit the stills.
7. **Quality**: rows 24, 33, 34, then 35 alone, with the filter `ci.yml` holds at that moment.
8. **Docs**: README row R03-G19, `docs/automatedtesting.md`, contracts reconciled with the code; row 37, and again
   (`docs-r2`) after the hand-over. Row 36 ran with the lift.
9. Script tests alone, one after the other (38 … 40); 41; 42 (read, or stated as deferred).
10. Converge until nothing is appended; row 43 last; seal and record; push.

## Parallel work

| Agent | Files | Needs | Delivers |
|---|---|---|---|
| A | lift and its tests, then the parity, still and safety suites | contracts only | the lift first (small), then three suites |
| B | look, part codes, twin | contracts, scene sources | three files that compile against HEAD plus the lift |
| C | host look tests with the pin suite | contracts | suites of §Host tests |
| D | shaders and lit drawing | contracts, Color Vaults' two files as pattern | two files |

One writer per file; agents never build heavily, commit or tick. The lead owns every shared file, retests each result
and keeps the working tree still while a chain runs.

## Host tests (agent C)

`PendulumTimeglassLookTests`: digest equality and lines (header, constants, field counts 2, 31, 146, 146, 146, 142);
≥ 12 refusals by field name; variety sweep over 100 entries and N 16 … 20, beat 218 … 267; tiers equal detail rows;
codes over 200 scenes on row 0 (407,978 vertices) and every tick of the five still levels; band rule there and on
`r03-g19-wide`; states against `PendulumTimeglassRun.readout`, marks and `physicalJudge`; blend over the 674
transitions of the 100 targets at N 16 … 20 (64,030 pairs, 0 mismatches, 5,794 of the other form printed); deformed
centres equal the next snapshot's within 1e-12; **rod radius** (A4): at both ends of every step every vertex of the
deformed rod keeps its undeformed distance from the axis (0.03 on the side rings) within 1e-12, over the 12 reach pairs
of the curriculum and d −6 … 6;
**film mapping** (A5): 240, 360 and 480 nm at y 0.40, 0.62 and 0.84 within 1e-9, clamped outside; camera equal
over all ticks of a schedule; class order, caps and glow bands (SC-005); shared-term equality; uncoded parts (`coded:
false`) take the non-emitting class; pt-049 at tick 8 is not red. `PendulumTimeglassLookPinTests`: `lookDigestIsPinned`.

## Implementation decisions

- Look values are the spec's; no tuning is planned. A probe surprise goes through the model first.
- The safety suite's 60-frame alternation uses 16-frame steps between ticks 2 and 3 of pt-033's target (research D7);
  expected below 2 flashes per window, with a largest region change of at least 0.1 printed.
- Carried forward in tasks.md to R03-G19-06: with Reduce Motion a scrub leaves at least 10 frames between two cuts.
- Seams sit in `#if DEBUG || VISUALCORE_AUTOMATION`; CI builds Release. The digest comparison stands in `#if DEBUG`.
- Public surface (contracts/look.md): 281 declarations of the game before, 430 after, measured at analyze.
- iOS files are committed after row 23 and pushed only after row 25, their first compile.
- Typed throws are caught with a plain `catch`. Test literals are loops, not nested closures.
- The registration summary, catalog text and app target stay untouched.

## Open points for the lead

Spec amendments, applied at the checklist step (2026-12-26); the contracts carry the same form.

- **A1 — side of an echo between ticks.** The spec tints t < τ sand and t > τ glass; the first frame of a step would
  switch echo a from one to the other. Recommend the continuous weight clamp(τ − t, 0, 1), which equals the spec at
  rest. The resting present (t = τ) then takes the glass tint, one of the two sides the model evaluated for it.
- **A2 — where the pulse runs.** "Along each stack from tick 0 toward the present" with one amplitude for all capped
  echoes would also pulse the future. Recommend amplitude · sand weight; every bound of the model still holds because
  the pulse range only narrows.
- **A3 = O3 — iOS 26.5.** FR-008, FR-010, FR-011, SC-001, SC-004, SC-007 and SC-008 named both runtimes. Recommend iOS
  27.2 here and the 26.5 half at X-R03-G19, as ruled for R03-G16-06 (O3) and R03-G17-05 (O4). Only `stills-lit/ios27`
  now.
- **A4 — rod width.** A plain shear keeps the rod's horizontal width, so its true radius ends up to 0.0146 off (0.0446
  instead of 0.03, reach 2 to 1) and snaps at the switch. Recommend the width gain g of contracts/shaders.md: one
  uniform component; radius 0.03 at both ends. Corrected at checklist: this holds only when w is not clamped over the
  caps (model copy: 0.0179 … 0.0342 with the clamp, 0.03 within 3e-16 without).
- **A5 — bob film thickness.** The spec gives 240 … 480 nm without saying where. Recommend by height over the bob (y
  0.40 → 240, 0.84 → 480), inside the range the model swept.

Other points:

- **O1 — the stall route.** The ANGLE question is settled by R03-G17-05; if row 25 still stalls, use `<clone>`.
- **O2 — rebase order.** R03-G16-06, G17-05, G18-05, G20-04 and G21-04 share the API baseline, the VisualCore README,
  Package.swift, README.md and ci.yml. Recommend installing the small lift as soon as a window opens; quote deltas.
- **O5 — deforming lit vertex stage.** One user today. Recommend local now, lifted by R03-G20-05 or R03-G21-05 when the
  second copy would appear; spec Q1 limits this lift to `TickBlend`.
- **O6 — CI group.** If Time-Lock Labyrinth has joined group e, measure the joint filter; recommend no pre-emptive move.
- **O4 — uniform counts.** The declared lists reach 19 (dial) and 18 (echoes), above the model's 16 but below the limit
  of 32. Recommend updating the spec's parenthesis rather than packing tighter. Applied at checklist: 19, 18, 16
  (pendulum), 15 (marks), 14 (verdict), 10 (machinery, cursor), 5 (backdrop).

**Ruled by the lead (2026-12-26):** A1 … A5 and O1 … O6 accepted as recommended. The checklist step wrote A1 … A5 and
the uniform counts of O4 into the spec and added the two host checks (rod radius under A4, film mapping of A5) to spec
SC-004 and SC-009, §Host tests and rows 15 and 16. It corrected A4's formula (no clamp on the rod).

## Complexity Tracking

| Addition | Why needed | Simpler alternative rejected because |
|---|---|---|
| A second vertex stage | reversible motion without rebuilding meshes | CPU rebuild costs buffers per frame and breaks the cache rule |
| A third simulator suite | the write switch must not reach the safety tests | one suite would near 540 s and mix writers |
