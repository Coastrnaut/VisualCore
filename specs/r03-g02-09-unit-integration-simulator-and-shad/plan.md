# Implementation Plan: R03-G02-09 — Ripple Clockwork: Unit, integration, simulator and shader regression

**Branch**: `r03-g02-09-unit-integration-simulator-and-shad` (spec directory only; work on `main`) | **Date**:
2026-12-03 | **Spec**: [spec.md](spec.md)

## Summary

The feature adds the regression that guards Ripple Clockwork and adds no rule and no visual. It first lifts the
game-independent pieces of Harmonic Helix's R03-G01-09 regression into the shared packages and scripts (owner ruling
2026-12-03). Then Harmonic Helix adopts them with its fixtures, pins and output byte-identical, and Ripple Clockwork
is built on them.

- **Shared, `VisualCoreExperience` (pure, shipped):** `RegressionFailure` (level, part, `text`, ordering) and
  `GoldenFrame` / `GoldenFrameSet` (band levels × tiers, then the hero; keys `<level>-t<tier>` and `hero`).
- **Shared, `VisualCoreTestSupport` (pure, test only):** `GoldenManifest` (schema 1 parse, `problems`, `mismatches`,
  canonical `text`, source fixture URL), `ShaderSourcePins` (`mismatches`, `RECORD` probes), `SessionCheckpoint` /
  `SessionTranscript` (decode, `differences`, canonical `encoded`), `FootprintCycles` (`describe`, `drifts`).
- **Shared, `VisualCoreRendering` (iOS):** `RenderMemoryCycle.run` (frames, warning, one frame, close: named
  problems) and `StillImageEncoder.writePNG(_:name:folder:)`.
- **Shared script:** `scripts/experience_regression.py` (settings, parts, runtime check, tee, first failing test, one
  summary). `scripts/harmonic_helix_regression.py` becomes its settings; its script tests pass unchanged.
- **Ripple Core:** `RippleRegression.check(catalog:digest:)`. **Ripple Scene:** `ClockGolden` (21 frames).
- **Ripple Experience tests (simulator):** golden frames, 24 parity grids and 7 shader pins; a 12-checkpoint session;
  12 memory cycles. **Script:** `scripts/ripple_clockwork_regression.py` (settings only) and its script test.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency); Python 3 standard library.
- **Dependencies:** `VisualCoreTestSupport` is already a dependency of Ripple's and Helix's CoreTests (R03-G02-08);
  the Experience and Scene test targets of both games gain it (lead edit of `Package.swift`). Ripple's Experience test
  target gains `resources: [.copy("Fixtures")]`.
- **Storage:** `RippleClockwork/ExperienceTests/Fixtures/golden-frames.json` and `session-transcript.json`, schema 1,
  written only with `VC_WRITE_GOLDENS=1`. Helix's two fixtures are not rewritten.
- **Testing:** Swift Testing on the host and on sim-27.2 / sim-26.5 via `scripts/xcodebuild_package.py`; stills with
  `scripts/compare_stills.py`; script tests with `scripts/test_scripts.py`.
- **Target platform:** iOS 26+ (app), macOS 15 host tests.
- **Performance goals:** each host test < 10 s locally (not asserted on CI); each simulator run < 540 s.
- **Constraints:** no clock, random source or network; regeneration only with the switch; no rule, level, save or
  look change in either game; Helix fixtures, pins and script output byte-identical.
- **Scale:** 100 levels; 21 golden frames; 24 parity grids; 7 shader pins; 12 checkpoints; 12 memory cycles.

## Architecture and call flow

```text
 RippleClockworkCore ──► RippleRegression.check ──► [RegressionFailure]   (VisualCoreExperience)
 RippleClockworkScene ─► ClockGolden.frames = GoldenFrameSet(...)         (VisualCoreExperience)
 ExperienceTests ─┬─► GoldenManifest / ShaderSourcePins / SessionTranscript / FootprintCycles (VisualCoreTestSupport)
                  └─► RenderMemoryCycle, StillImageEncoder.writePNG, RenderHost  (VisualCoreRendering)
 scripts/ripple_clockwork_regression.py ─► scripts/experience_regression.py ◄─ scripts/harmonic_helix_regression.py
```

Package dependency graph: VisualCoreTestSupport → VisualCoreExperience; the games' Scene and Experience test targets →
VisualCoreTestSupport; new product edges RippleClockworkCore and HarmonicHelixCore → VisualCoreExperience (pure,
acyclic; corrected at implement: the shared failure lives there). No product target depends on VisualCoreTestSupport.

## Constitution Check

| Principle | Status |
|---|---|
| One app, registered experiences (I) | Pass: no target; the scripts run package tests only. |
| Launch scope, no placeholders (II) | Pass: real levels, real renderer, real input view. |
| Money: one non-consumable, no ads (III) | Pass: unchanged; the privacy audit of R03-G02-08 stays in the host part. |
| Visuals are code (IV) | Pass: goldens are GL frames of the code renderer; no stored art. |
| Implementation before devices (V) | Pass: device measurements tagged after ImplementationLock-100. |
| Evidence (IX) | Pass: run-check attestations; a script summary is not evidence by itself. |
| Reuse (XIII) | Pass: game-independent pieces lifted with `///` docs, API baseline, tests, reference regression. |

Post-design re-check: unchanged (pass).

## Project Structure and ownership (one writer per file)

```text
Packages/VisualCore/Sources/VisualCoreExperience/RegressionFailure.swift      (new, agent A)
Packages/VisualCore/Sources/VisualCoreExperience/GoldenFrameSet.swift         (new, agent A)
Packages/VisualCore/Tests/VisualCoreExperienceTests/RegressionPiecesTests.swift (new, agent A)
Packages/VisualCore/Sources/VisualCoreTestSupport/GoldenManifest.swift        (new, agent B)
Packages/VisualCore/Sources/VisualCoreTestSupport/SessionTranscript.swift     (new, agent B)
Packages/VisualCore/Sources/VisualCoreTestSupport/FootprintCycles.swift       (new, agent B; with ShaderSourcePins)
Packages/VisualCore/Tests/VisualCoreTestSupportTests/RegressionSupportTests.swift (new, agent B)
Packages/VisualCoreRendering/Sources/VisualCoreRendering/RenderMemoryCycle.swift  (new, agent C; writePNG too)
scripts/experience_regression.py                                              (new, agent D)
scripts/harmonic_helix_regression.py                                          (edit to settings, agent D)
HarmonicHelix/Core/HarmonicHelixRegression.swift, Scene/HarmonicHelixGolden.swift (adoption, agent E)
HarmonicHelix/ExperienceTests/HarmonicHelix{GoldenFrame,Session,Memory}Tests.swift (adoption, agent E)
RippleClockwork/Core/RippleClockworkRegression.swift                          (new, agent F)
RippleClockwork/CoreTests/RippleClockworkRegressionTests.swift                (new, agent F)
RippleClockwork/Scene/RippleClockworkGolden.swift, SceneTests/RippleClockworkGoldenTests.swift (new, agent G)
RippleClockwork/ExperienceTests/RippleClockworkGoldenFrameTests.swift         (new, agent H)
RippleClockwork/ExperienceTests/RippleClockworkSessionTests.swift             (new, agent I)
RippleClockwork/ExperienceTests/RippleClockworkMemoryTests.swift              (new, agent J)
scripts/ripple_clockwork_regression.py                                        (new, agent J; script test snippet)
```

The lead owns `Package.swift` files, `scripts/test_scripts.py` (agents hand over a snippet file), the fixtures (made
with the switch), the API baselines, stills, docs, README, ledger and every build, test and commit.

## Context lifecycle, CPU isolation, numeric stability

- One `RenderHost` per suite; every replaced drawing holds 0 `gpuParts`; every host is destroyed with no leak.
- Gameplay truth stays CPU and deterministic: the checker and the golden set are pure; shaders only portray.
- Frame digests are of 8-bit RGBA bytes; parity within 2/255 (the R03-G02-05 bound); runtimes within 2/255.

## Fail-closed paths

A missing, malformed or wrong-schema fixture fails by file and key; a `RECORD` shader pin fails with a probe; a
missing runtime is NOT RUN; an undecided solve fails as `fewest`; a write switch run fails on purpose after writing.

## Compile and test plan

Host: `swift test --package-path Packages/VisualCore --filter "RegressionPieces|RegressionSupport"`, then
`swift test --package-path Packages/ExperiencesRound03 --filter "RippleClockwork|HarmonicHelix"`. Simulator: the
Ripple suites and Helix's golden, session and memory suites on sim-27.2 and sim-26.5 (build once, chunks). Both
regression commands. API baseline, documented API, reference regression in two chunks. Device automation stays
prepared and disabled until ImplementationLock-100.

## Pre-mortem (Wave mathematics visual complexity)

The ripple sheet, iridescent ring film and emissive cores make frames sensitive to tiny shading changes; a shared
include edit would move every frame of both games. The pins of the expanded shader sources name the shader first, the
parity grids show which class moved, and Helix's untouched goldens prove that the lift itself changed nothing.

## Complexity Tracking

None.
