# Implementation Plan: R03-G21-05 — GLSL lighting and post-processing visual signature of Phase Garden

**Branch**: `main` | **Date**: 2026-12-26 | **Spec**: [spec.md](spec.md) | **Gate**: `R03-G21-05`

**Input**: the clarified specification, the independent model `g2105`, the scene of R03-G21-04 and the sibling plans.
Everything without a cited source is **proposed** and not built. (M) marks a model prediction, (S) a committed source
or record. A figure only a build can give is written "after row <name>".

## Summary

Phase Garden gets its look: glass flowers whose petals are their own ghost trail, bead trails that fade but never
vanish, a rosette of tick rings on the bed, a step that fills the ring before it opens and plays backward through the
same frames, and one light that only the winning bloom gives.

- **`PhaseGardenScene`** (pure, host-tested): look and table, part codes with present and states, the CPU twin.
- **`PhaseGardenExperience`** (iOS): nine part programs and the backdrop, the lit drawing with step, glow and flat
  fallback.
- **Shared code**: no VisualCore change is expected; row 21 proves it. `GhostTrail` is adopted, never copied
  (§GhostTrail branches). One helper has two callers: ruling R2.
- **Model**: 17 pins reproduced, 118 spec figures compared, 0 differ, 74 of 74 checks; three findings beyond the
  spec's figures (R3, R4, R7).
- **Evidence**: 39 run-checks; interface evidence on iOS 27.2 only, through `<export>`; iOS 26.5 belongs to X-R03-G21.

## Technical Context

- **Language/Version**: Swift 6 strict concurrency; GLSL ES 3.00 through the shared expansion.
- **Primary dependencies**: VisualCoreScenes, Math and Simulation (present). `PhaseGardenScene` gains
  VisualCoreShaderSource, EffectsGraph, Parameters and Diagnostics; `PhaseGardenExperience` and its tests the same
  four and VisualCoreEffects (iOS only). The experience tests already have VisualCoreTestSupport.
- **Storage**: none at run time; five PNGs and `SHA256SUMS` as evidence.
- **Testing**: Swift Testing on macOS for the pure targets; `xcodebuild_package.py` on the iOS 27.2 simulator.
- **Target platform**: iOS and iPadOS 26.5 and later; macOS host for the pure targets.
- **Project type**: one experience inside the single app. No app target, bundle identifier, scheme or `project.yml`
  link.
- **Performance goals**: the governor's budget is 1/60 s; device cost is measured on devices only.
- **Constraints**: at most 32 uniform vectors per program (18 used, M); a frame of a step changes uniforms only; every
  simulator run under 540 s; new host tests at most 30 s of test time; no test asserts wall-clock time; mesh digests
  are compared in debug builds only.
- **Scale/Scope**: 4 tiers, 5 palettes, 23 surface cases and the backdrop, 100 levels, at most 484 beads and 22 draws.

## Constitution Check

*Gate: passes before research; re-checked after design.*

| Principle | Before | After design |
|---|---|---|
| I Proven renderer only | pass: `LitPartDrawing` and `EffectScene` on GL ES → ANGLE → Metal | pass: no own blend, cull or depth state (row 19) |
| II App-neutral public API | pass: game types stay in the game's targets | pass: no shared declaration added |
| II-a Preserve the reference | pass: no shared source changes | pass: no regression run is due unless R2 is ruled as a lift |
| III GPU lifecycle and threads | pass: main actor, shared lifecycle | pass: loss, resize and memory warning tested with 0 leaks |
| IV Host-testable, test-first | pass: look, codes, states and twin are pure | pass: 23 named host tests; digest pinned after two agreeing runs |
| V Implementation before devices | pass: simulator only | pass |
| VI Evidence over assertion | pass: figures are tagged | pass: rows whose exit code proves nothing are named |
| VII Native, accessible UI | pass: Reduce Motion, Reduce Flashing, no state by colour alone | pass: R8 names one weak cue; audits wait for devices |
| VIII Public Apple APIs, privacy | pass: no network, tracking or private API | pass |
| IX Bounded untrusted input | pass: look, variety and codes are checked before any GL call | pass: constant array bounds, indices clamped |
| X Licensing and provenance | pass: own code over shared code, no asset | pass |
| XI One app | pass: existing targets of experience R03-G21 | pass |
| XII One purchase, no advertising | pass: no store or advertising code | pass |
| XIII Code-driven visuals and reuse | pass: every shared piece of the spec is used | pass: rows 15 … 20; R2 and R5 name the candidates |

## Project Structure

### Documentation (this feature)

```text
specs/r03-g21-05-glsl-lighting-and-post-processing-v/
├── spec.md, checklists/requirements.md          (exist)
├── plan.md, research.md, data-model.md, quickstart.md
├── contracts/look.md, contracts/motion.md, contracts/shaders.md
└── tasks.md                                      (tasks step)
```

### Source files, one writer each

`PG` = `Packages/ExperiencesRound03/PhaseGarden`.

| File | State | Writer |
|---|---|---|
| `PG/Scene/PhaseGardenLook.swift` | new | A |
| `PG/Scene/BloomPartCodes.swift` | new | A |
| `PG/Scene/BloomShading.swift` | new | A |
| `PG/SceneTests/PhaseGardenLookTests.swift` (with `PhaseGardenLookPinTests`) | new | B |
| `PG/SceneTests/PhaseGardenLookProbeTests.swift` | new | lead |
| `PG/Experience/PhaseGardenShaders.swift` | new | C |
| `PG/Experience/PhaseGardenLitDrawing.swift` | new | C |
| `PG/ExperienceTests/PhaseGardenLookParityTests.swift` | new | D |
| `PG/ExperienceTests/PhaseGardenLitSafetyTests.swift` | new | D |
| `PG/ExperienceTests/PhaseGardenLitStillTests.swift` | new | D |
| `Packages/ExperiencesRound03/Package.swift` (two steps) | edited | lead |
| `docs/apps/phase-garden/stills-lit/ios27/` (5 PNGs, `SHA256SUMS`) | new | lead |
| `README.md`, `docs/automatedtesting.md`, spec amendments; `.github/workflows/ci.yml` only if row 32 demands it | edited | lead |

Not edited: `PG/Core`, the three files of `PG/Scene` from R03-G21-04, `PhaseGardenGeometryDrawing.swift`, every
`GLSL/vc/*.glsl`, everything in VisualCore and VisualCoreRendering.

## Architecture and data flow

```text
PhaseGardenCurriculumEntry ── palette, variety ─────────────┐
frame index ── beat ────────────────────────────────┐       │
step a → b, frame i, N ── TickBlend ── BloomPresent (a, p)  │
                                            │       │       │
gusts, tick ── BloomSceneCache ── BloomSceneSnapshot(s) a, b (parts, trails, flowers, verdict, bounds)
                                   │        │       │       │
                    BloomPartCodes │        ▼       ▼       ▼
           (coded copies, split,   │   BloomStateUniforms, BloomLook (tier ← FrameTimeGovernor)
            petal order ← eye)     ▼        │
                          CodedPartCache    ├──────► BloomShading (CPU twin; host tests, parity)
                                   │        ▼
                                   └─► PhaseGardenLitDrawing (iOS, main actor)
                                        LitPartDrawing: backdrop → ground → loop → pollen → plant → corolla
                                        → trail → cursor → verdict → petals (translucent, far to near)
                                               │ linear light, fit, sRGB, petals premultiplied
                                               ▼
                                        EffectScene.glowWrapped (threshold, blur, add; flash limit)
                                               │ failure at any GL step
                                               └─► PhaseGardenGeometryDrawing (flat, R03-G21-04)
```

**Call flow of one frame.** `setBeat`, `setStep` and `update` store inputs and make no GL call. A tick or gust change
asks the cache for the snapshots, codes the parts whose mesh changed and splits the flowers. `render` goes through the
shared lifecycle to `drawLit`: camera and backdrop once, states once, petal order once (a petal part is rebuilt only
when its permutation changed), then one uniform write and one draw per part.

**End of a step.** Frames 0 and N draw the resting snapshot itself through `TickBlend.restingTick`.

## Package dependency graph

```text
VisualCoreMath ◄── VisualCoreParameters (TickBlend) ◄─────┐
VisualCoreScenes, ShaderSource (GhostTrail, levelled),    ├── PhaseGardenScene ──► PhaseGardenCore
EffectsGraph, Diagnostics, Simulation ◄───────────────────┘          ▲
VisualCoreRendering, VisualCoreEffects (iOS) ◄────────────── PhaseGardenExperience
```

No edge from a Core to a Scene, from a Scene to Rendering, or between games. **XcodeGen**: none; the app target does
not link the game before its X gate.

## Decisions (ADR table)

| # | Decision | Rejected | Research |
|---|---|---|---|
| 1 | Present through the shared `TickBlend`; G and O on top | elapsed time; a blend with a direction | D1 |
| 2 | `GhostTrail` adopted, installs wait for it | a second band rule | D2 |
| 3 | Pointer shifted by its turned centre | turning the sphere (0.1000 off, M) | D4, R3 |
| 4 | Petals translucent, sorted heads and petal blocks | one part per petal; no order | D5 |
| 5 | Nine part programs, at most 18 vectors | one program with every list | D6 |
| 6 | All palettes, then all backdrops in the encoding | interleaved | D7 |
| 7 | Order at 512 px; band of the bead-only stills at 1,024 px; stills at 256 px | a stronger present bead | D8, R4 |
| 8 | Corolla part listed for the whole step, outside the clip volume at o = 0 | adding a part inside a step | contracts/motion.md |
| 9 | Scale a compiled height, never compile one | a mesh per frame | D4 |

## Swift ↔ GLSL boundary and fail-closed paths

Swift owns every number. Constants are interpolated from `BloomShading`; state arrives as the uniforms of
[contracts/shaders.md](contracts/shaders.md); vertices carry position, normal and the uv.x code. No uniform buffer, no
texture beyond the shared glow's.

| Failure | Path |
|---|---|
| look or variety out of range | throws `r3-g21.look`, first field named, before any GL call; the drawing keeps its last look |
| unknown palette name, no entry, bad entry | nightbloom, neutral variety |
| tick, gusts or tier refused by the cache | `sceneReason`; previous picture kept |
| codes of a part do not add up | that part whole, opaque, uncoded, dark and still; every failing part is listed in `codeReason` |
| ticks not adjacent, two snapshots that differ in level, gusts, tier or detail row, bad frame, N = 0, Reduce Motion | cut to the newer snapshot |
| unknown program class, build failure, GL throw | flat fallback, `fallbackReason` |
| glow graph over the effect quota | the shared renderer passes the scene through and records the error; this gate tests the quota's arithmetic, not the pass-through |

Refusals that cannot fire are listed in contracts/look.md with their tests.

## Context lifecycle

`setup` on a new context clears an old fallback; programs and renderers are built on the first frame; `resize`
rebuilds the glow targets; a context loss drops the handles and rebuilds from the coded copies, which are CPU data; a
memory warning calls `releaseGPU()`; `teardown` leaves 0 objects. All through `LitDrawingLifecycle`.

## CPU and renderer isolation

`PhaseGardenScene` imports no rendering module; its types are `Sendable` values without a clock. The drawing is
`@MainActor`, owns its cache and never writes to a play. Uniform values come from pure functions that host tests call.

## Numeric stability

- Resting frames are chosen by an integer frame, never by comparing a floating τ. p is exactly 0 at rest.
- G and O are clamped; at p = 1 the state equals the upper tick with difference 0 (M).
- Bead vertices reach 0.4000 of a tick from their centre, so the band rule keeps 0.1 of a tick on each side.
- The rosette is 0 inside radius 2.20, so its angle is never taken at the centre; `pow` sees a base clamped to 0 … 1.
- Height scales divide by the compiled 0.12, 0.10 or 0.04, never by a share.
- Zero normals pass the shared guard. The least palette luminance is 0.418, so levelling divides safely.
- Petal order compares squared distances; ties go by index.

## Memory budget

Coded copies at most 989,024 bytes on row 0 at the rules bound (M); a petal part's reordered index list at most 7,488
bytes (12 petals of 52 triangles); uniforms below 1 KB per draw; frame, depth and glow targets about 57 MB at 1,290 ×
2,796 px (arithmetic of R03-G19-05, S). Released on a memory warning. The 1,024-px measuring draw of R4 exists in
tests only.

## GhostTrail branches

| | A: `GhostTrail` is in HEAD | B: it is not |
|---|---|---|
| Test | row 4 lists one Swift and one GLSL declaration | row 4 fails with exit 1 |
| Drafting | from HEAD | from R03-G20-05's contract, in scratch copies only |
| Installs | as planned | wave 1 and later wait for the lift commit; rows 1 … 3 may run |
| Afterwards | — | row 4 is repeated as `ghost-present-r2`; the drafts are compared with the committed signatures |

Never a second copy, in neither branch. The band rule takes an already computed scalar: Phase Garden passes the plan
radius √(x² + z²), origin 2.40 and pitch 0.40. If the committed lift fixes an axis instead, that contract is corrected
there in one commit.

State at `5eda4c654`: branch B. `TickBlend`, `levelled`, `translucentClasses` and `farToNear` are in HEAD; R03-G17-05,
R03-G19-05 and R03-G21-04 are not recorded yet.

## Work order and waves

| Wave | Work | Writer |
|---|---|---|
| 0 | preconditions; rows 1 … 5; rulings; `<base>` fixed | lead |
| 1 (parallel, scratch copies) | A look, codes, twin; B host tests; C shaders and drawing; D simulator suites | A, B, C, D |
| 2 | manifest step 1 (scene target), A's files, row 6; probe, row 7; then B's file, row 8 | lead |
| 3 | rows 9 … 14, pin between 10 and 11; commit | lead |
| 4 | manifest step 2 (experience), C's and D's files, rows 15 … 21; commit; export; rows 22 … 28 | lead |
| 5 | rows 29 … 39; README and testing document; converge until nothing is appended; seal and record; push | lead |

A manifest step never names a product before the file that uses it exists. Agents do not build heavily, commit, push
or tick. No source edit while a chain runs. iOS files are pushed only after row 22, their first compile.

If R2 is ruled as a lift, a **lift window** comes before wave 2: the shared source and test, `api-before`,
`api-update`, `api`, the other caller's forward and look suites, `reference-1` and `reference-2-x` through
`scripts/release_check.py --only …`. Row 21 then expects exactly that commit.

## CI timing

CI group g runs `PhaseGarden|MoireObservatory` (`.github/workflows/ci.yml:344`); its last mirror took 149.2 s (S).
Rule: the mirror runs alone after the last source change with the filter `ci.yml` holds then. At most 432 s is fine;
432 … 459 s is a warning in the record; above 459 s the heavier game moves to the next free letter and both groups are
measured again. No test is shortened for it. New suites compute each sweep once per process.

## Host commands, simulator matrix, device automation

Host: `swift build` and `swift test --package-path Packages/ExperiencesRound03` with the filters of §Run-checks.

| Runtime | This gate | X-R03-G21 |
|---|---|---|
| iOS 27.2 (`sim-27.2`) | rows 22 … 28, one pass | app follow-through |
| iOS 26.5 (`sim-26.5`) | none | parity, digest, stills, comparison within 2/255 |
| Devices D1, D2, D3 | none before `ImplementationLock-100` | none |

Device automation is prepared but disabled: the still and safety suites have no simulator-only code;
`migration_ledger.py guard-device` refuses them until the lock.

## Simulator route

`<export>` is a `git archive HEAD` export outside the Documents folder, `<scratch>` a folder beside it; both are
written as relative paths, and the real path appears only in an attestation's argv.

1. Commit sources and tests; refresh the export; clone the ANGLE frameworks folder into it as R03-G19-05 does.
2. Row 22 builds once. Rows 23 and 24 run **without** the write switch in the shell: row 24 selects
   `PhaseGardenStillTests`, which writes files of the same names when the switch is set.
3. Row 25 runs `PhaseGardenLitStillTests` alone with `TEST_RUNNER_VC_WRITE_STILLS` set in that shell.
4. Copy the five PNGs, write `SHA256SUMS`, run rows 26 … 28.
5. Before each run `pgrep` prints no build or test. A run near 540 s is split by `--only-testing`, never extended.

## Run-checks

`python3 scripts/migration_ledger.py run-check --gate R03-G21-05 --name <name> --timeout 540 -- <argv>` (script tests:
`--timeout 900`). Relative paths only. `\|` in a cell is `|` inside one argument. Seconds are estimates. `<base>` is
the last commit that touched Phase Garden at wave 0; today `10d8407c5`.

| # | Name | argv | Expected | s |
|---|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/PhaseGarden docs/apps/phase-garden` | exit 0 | < 1 |
| 2 | `model` | `python3 -I -B .autonomy/private/lead-scripts/g2105/run_all.py` | 74 of 74 checks; prediction digest `c3ca2667…443516` | 21 |
| 3 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden --baseline .build/r03g2105-pg-api-before.txt --update` | 286, 0 undocumented | < 1 |
| 4 | `ghost-present` | `git grep -n -F -e "public static func tick(at coordinate: Double, origin: Double, pitch: Double) -> Int" -e "float vc_ghostTick(highp float coordinate" HEAD -- Packages/VisualCore/Sources Packages/VisualCoreRendering/Sources` | two lines, one Swift and one GLSL; both read (one alone also exits 0) | < 1 |
| 5 | `adopted-present` | `git grep -n -F -e "public struct TickBlend" -e "public var translucentClasses: Set<Int>" -e "public static func farToNear(" -e "public static func levelled(" HEAD -- docs/api/visualcore-public-api.txt` | four lines, read | < 1 |
| 6 | `host-build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | builds after manifest step 1 | 30 … 180 |
| 7 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenLookProbeTests` | `PROBE codes`, `bead-band`, `births`, `petal-order`, `reversible` and `blooms` equal the model | 20 … 150 |
| 8 | `host-build-r2` | same argv as 6 | builds with the look tests | 10 … 60 |
| 9 | `host-look` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenLookTests` | all pass; `PROBE pg-look-digest` printed | 15 … 150 |
| 10 | `host-look-a2` | same argv as 9 | the same digest | 15 … 150 |
| 11 | `host-look-pin` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenLookPinTests` | pinned digest equal | 10 … 60 |
| 12 | `host-look-all` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenSceneTests` | every suite of the scene test target passes | 130 … 220 |
| 13 | `pg-scene-pins` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenSceneTests.swift 122 128` | exit 0: the five scene digests | < 1 |
| 14 | `scene-sources-unchanged` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/PhaseGarden/Core Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneCache.swift Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneCompiler.swift Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneTypes.swift Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenGeometryDrawing.swift` | exit 0 | < 1 |
| 15 | `pg-no-lamp-copy` | `git grep --no-index -L -F -e "albedo * base" -e "1e-5" -- Packages/ExperiencesRound03/PhaseGarden/Scene/BloomShading.swift` | the file is listed | < 1 |
| 16 | `pg-no-ghost-copy` | `git grep --no-index -L -F -e "ghostFade" -e "0.5).rounded(.down)" -- Packages/ExperiencesRound03/PhaseGarden/Scene/BloomShading.swift Packages/ExperiencesRound03/PhaseGarden/Scene/BloomPartCodes.swift Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenShaders.swift` | all three files listed, read (one alone also exits 0) | < 1 |
| 17 | `pg-no-blend-copy` | `git grep --no-index -L -F -w -e ease -- Packages/ExperiencesRound03/PhaseGarden/Scene/BloomPartCodes.swift` | the file is listed | < 1 |
| 18 | `pg-no-vc-copy` | `git grep --no-index -L -E -e "(vec3\|float\|vec2\|vec4\|int) vc_[A-Za-z]+\(" -- Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenShaders.swift` | the file is listed | < 1 |
| 19 | `pg-no-own-pass` | `git grep --no-index -L -E -e "vcglBlendFunc\|GL_BLEND\|GL_CULL_FACE\|premultipliedAlpha" -- Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenLitDrawing.swift` | the file is listed | < 1 |
| 20 | `pg-no-own-sort` | `git grep --no-index -L -E -e "\.sorted\|\.sort\(" -- Packages/ExperiencesRound03/PhaseGarden/Scene/BloomPartCodes.swift Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenLitDrawing.swift` | both files listed, read | < 1 |
| 21 | `shared-untouched` | `git log --stat --oneline --grep=R03-G21-05 -- Packages/VisualCore Packages/VisualCoreRendering docs/api` | empty output, read: this gate changed no shared file | < 1 |
| 22 | `sim-build-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` | builds; `-r2` continues a timed-out build | 200 … 540 |
| 23 | `sim-27-look-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhaseGardenSceneTests/PhaseGardenLookTests PhaseGardenSceneTests/PhaseGardenLookPinTests PhaseGardenExperienceTests/PhaseGardenLookParityTests --result-name r03g2105-look-27-x` | 28 grids within 2/255, composite, 0.5 px, digest, vectors at most 32 | 60 … 300 |
| 24 | `sim-27-safety-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhaseGardenExperienceTests/PhaseGardenLitSafetyTests PhaseGardenExperienceTests/PhaseGardenStillTests --result-name r03g2105-safety-27-x` (no write switch) | at most 3 flashes, largest change at least 0.1 (0.2807, M), fallback, 0 leaks; flat stills keep their digests, read | 60 … 300 |
| 25 | `stills-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhaseGardenExperienceTests/PhaseGardenLitStillTests --result-name r03g2105-stills-27-x` (write switch in the shell) | 5 PNGs; `lit-order`; `glow-band` at least 0.02 at the sizes of R4; drawn checks; pg-042 byte-equal | 40 … 300 |
| 26 | `stills-copied-27` | `python3 scripts/compare_stills.py --a <export>/docs/apps/phase-garden/stills-lit/ios27 --b docs/apps/phase-garden/stills-lit/ios27 --ids pg-001 pg-021 pg-041 pg-061 pg-081 --limit 0` | 5 stills, largest difference 0/255 | < 1 |
| 27 | `stills-sums-27` | `python3 scripts/compare_stills.py --a docs/apps/phase-garden/stills-lit/ios27 --b docs/apps/phase-garden/stills-lit/ios27 --limit 0` | `SHA256SUMS: ok (5 stills)` | < 1 |
| 28 | `g2104-stills-unchanged` | `git diff --exit-code --stat <base> -- docs/apps/phase-garden/stills` | exit 0 | < 1 |
| 29 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden --baseline .build/r03g2105-pg-api.txt --update` | 0 undocumented; the count goes into the contract | < 1 |
| 30 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression in the new files; iOS files are not compiled here | 10 … 180 |
| 31 | `release-build` | `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03 --target PhaseGardenScene` | builds without test seams | 30 … 180 |
| 32 | `ci-mirror-g` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhaseGarden\|MoireObservatory'` (alone) | at most 459 s; above 432 s a warning | 160 … 260 |
| 33 | `docs` | `python3 scripts/validate_docs.py` | exit 0 | 2 |
| 34 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (alone) | exit 0 | 45 … 260 |
| 35 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (alone) | exit 0 | 20 … 40 |
| 36 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (alone) | exit 0 | 320 … 380 |
| 37 | `autocreator` | `python3 scripts/validate_autocreator.py` | exit 0 | 2 |
| 38 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | state recorded, or the read deferred and stated so | < 5 |
| 39 | `catalog` | `python3 scripts/build_catalog.py --check` (last) | exit 0 | 1 |

**Rows whose exit code proves nothing alone**: 4, 5, 16, 20, 21 and 38. Their output is read and quoted in the tick.

**RECORD rule.** Rows 9 and 10 print the look digest while the pin holds the text `RECORD`. The lead pins only when
both runs pass and agree, then runs row 11. The model predicts `7e22c576…7e38a35`; another value is explained first.
The comparison stands in `#if DEBUG`. Lit PNG digests are stored, not asserted. A failed check is repeated as `-r2`
after the fix, and both stay on record.

## Tests by name

Host tests are named in contracts/motion.md, simulator tests in contracts/shaders.md. The three counterexamples have
`bloomNeverShrinksFirst`, `lostGardenStaysDark` and `agesAreNotIndices`. Two rules of the test code:

- Class masks need depth. `ProjectedCoverage` has no depth test, so opaque masks come from id-coloured draws or a
  depth-aware pass, and petal masks count only pixels with exactly one petal. The masks handed to
  `CoverageLayers.glowBand` name the emitting silhouettes as parts and as emitters.
- The measuring draw for the bed and the parts behind heads is the frame without the petal parts.

## Pre-mortem — visual complexity of a temporal puzzle

*It is release day. Players say the garden is lovely, and that they cannot tell when their flowers will meet.* The
likely cause: up to 36 glass petals, three trails of beads, a rosette, two rings, arcs and a dial compete, and the
player reads the light instead of the count. Signs we would have ignored: `lit-order` passes on means while the slot
pointer covers 0 … 9 px; the rosette shines through where the sync ring should lead; the heads look alike from 5
petals up.

Prevention in this plan: only four classes may pass 0.25, and none of them outside the present bead and a won run;
petals carry age in brightness and phase in height, so the count reads without colour; the rosette stays under the
bed's cap 0.07, a quarter of every ring; every class below 4 px is printed, and one skipped in every still that holds
it fails; the lead writes one sentence per still at full size (quickstart step 6). If the heads of pg-081 cannot be
counted, `petalAlpha` rises first, then `filmShare` falls; both go through the model and the digest.

## Rulings of the lead (2026-12-26)

All recommendations R1 … R8 are accepted under the owner's standing delegation. R3, R4 and R7 stand in the spec. For
R2 the lift is decided when `doorShare` is committed; until then FR-012 stands as written.

- **R1 — GhostTrail.** Today branch B holds. **Recommend** waiting: draft now, install nothing that names it before
  R03-G20-05's lift commit. Order: R03-G21-04, R03-G17-05 and R03-G19-05 recorded, then that lift, then wave 2.
- **R2 — the held share.** clamp((p − hold) ÷ (1 − hold), 0, 1) has two callers: `LabyrinthShading.doorShare`
  (planned, hold 0.75) and the opening here (hold 0.6). FR-012 says the later of the two gates to implement lifts it;
  this plan was asked not to assume a lift. Because this gate waits for R03-G20-05's window, it will probably be the
  later one. **Recommend** ruling the lift as soon as `doorShare` is committed: one function beside `TickBlend`, the
  other caller forwards bit for bit, in its own window with the reference regression. Otherwise write the opening
  locally and amend FR-012.
- **R3 — pointer.** Turning the pointer about the dial's axis cannot meet SC-004: the sphere ends up to 0.1000 away.
  **Recommend** shifting it by its turned centre; the centre's path is unchanged. Amend spec Q2 in one clause.
- **R4 — glow band.** SC-005 asks for at least 0.02 at 512 px in all five stills. The model gives 0.0101 for pg-081
  and 0.0202 for pg-041, which hold beads only. **Recommend** measuring these two at 1,024 px (0.0386 and 0.0477, M),
  the other three at 512, and amending SC-005. If the simulator still falls short, the value is explained, not the
  level raised.
- **R5 — moving vertex stage.** Three games write their own body in the same frame. **Recommend** local here: the
  frame is already shared text, and the bodies have nothing in common.
- **R6 — corolla normals.** A scaled ring keeps its compiled, blended normals during a step. **Recommend** accepting
  it: the twin does the same, so parity holds, and the shape is right at both ends.
- **R7 — an unreachable refusal.** "Pulse plus rhythm above 0.4" cannot occur, because the field maxima add up to 0.4.
  **Recommend** keeping the guard and listing it as unreachable instead of testing it.
- **R8 — slot pointer.** It covers 0 … 9 px at 512 px in the stills, so the cue "slot in use" rests on a sector's
  brightness there. **Recommend** accepting it in the framed view and handing the pointer's size to R03-G21-06, whose
  camera comes closer.

## Carried forward

- **R03-G21-06**: at least 10 frames between two cuts; the pointer's legibility (R8); the petal order follows the eye
  of the play camera.
- **R03-G21-09**: shader source pins and the visual replay golden.
- **R03-G21-10**: `qualityTiers` equal to `BloomLookTable.standard.looks.count`, with its test.
- **X-R03-G21**: every iOS 26.5 run.

## Complexity Tracking

| Addition | Why needed | Simpler alternative rejected because |
|---|---|---|
| A second vertex stage | reversible motion without rebuilding meshes | a CPU rebuild costs buffers per frame |
| A flower drawn as three parts | glass must come last, light and plant must not | one part cannot be opaque and translucent |
| A third simulator suite | the still write switch must not reach the safety tests | one suite would mix writers and near 540 s |
