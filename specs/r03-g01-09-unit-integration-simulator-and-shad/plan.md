# Implementation Plan: R03-G01-09 — Harmonic Helix: Unit, integration, simulator and shader regression

**Branch**: `r03-g01-09-unit-integration-simulator-and-shad` (spec directory only; work on `main`) | **Date**:
2026-12-03 | **Spec**: [spec.md](spec.md)

## Summary

The feature adds the regression that guards Harmonic Helix. It adds no rule and no visual. It reuses the solver, the
curriculum, the lit GL drawing, the CPU shading twin, the input view and the experience core of R03-G01-01 … 08, and
the round-two regression pattern (`AuroraLoomRegression*Tests`, `scripts/aurora_loom_regression.py`).

- **Core (pure):** `HelixRegression.check(catalog:)` gives named failures (`level <id> <part>`) for witness replay,
  the certified fewest moves, budget, target and the curriculum digest.
- **Scene (pure):** `HarmonicHelixExperienceCore` declares 4 quality tiers (`qualityTiers`, `setQualityTier`, tier
  read by the drawing); `HelixGolden` lists the 21 golden frames (level, tier, spin, size).
- **Experience tests (simulator):** golden frames against a pinned manifest, plus pinned shader-source digests; a
  12-checkpoint integration session against a pinned transcript; 12 memory cycles.
- **Script:** `scripts/harmonic_helix_regression.py`, one command with a summary line per part; its script test.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency); Python 3 standard library for the script.
- **Dependencies:** existing targets only. The Experience test target already has VisualCoreRendering
  (`ProcessMemory`, the GL host) and the shared still encoder.
- **Storage:** two pinned JSON fixtures, `ExperienceTests/Fixtures/golden-frames.json` and
  `ExperienceTests/Fixtures/session-transcript.json`. Both are schema 1 and written only when `VC_WRITE_GOLDENS=1`.
- **Testing:** Swift Testing on the host and on sim-27.2 / sim-26.5 via `scripts/xcodebuild_package.py`. Stills are
  compared with `scripts/compare_stills.py`.
- **Target platform:** iOS 26+ (app), macOS 15 host tests.
- **Performance goals:** each host test < 10 s (measured locally, not asserted on CI); each simulator part < 540 s.
- **Constraints:** no clock, random source or network; regeneration only with the explicit switch; no rule, level,
  save or look change.
- **Scale:** 100 levels; 21 golden frames; 12 session checkpoints; 12 memory cycles.

## Constitution Check

| Principle | Status |
|---|---|
| One app, registered experiences (I) | Pass: no target; the script runs package tests only. |
| Launch scope, no placeholders (II) | Pass: real levels, real renderer, real input view. |
| Money: one non-consumable, no ads (III) | Pass: unchanged; the privacy audit of R03-G01-08 stays in the host part. |
| Visuals are code (IV) | Pass: goldens are GL frames of the code renderer; no stored art. |
| Implementation before devices (V) | Pass: device measurements tagged after ImplementationLock-100. |
| Evidence (IX) | Pass: run-check attestations; the script's summary is not evidence by itself. |
| Reuse, shared pieces unchanged (XIII) | Pass: no VisualCore change; the round-two script pattern is copied. |

Post-design re-check: unchanged (pass).

## Project Structure

```text
Packages/ExperiencesRound03/HarmonicHelix/
  Core/HarmonicHelixRegression.swift                       (new, agent A)
  Scene/HarmonicHelixExperienceCore.swift                  (edit: quality tiers, lead)
  Scene/HarmonicHelixGolden.swift                          (new, agent A)
  Experience/HarmonicHelixLitDrawing.swift                 (read; edit only if the tier is not yet an input, lead)
  CoreTests/HarmonicHelixRegressionTests.swift             (new, agent B)
  SceneTests/HarmonicHelixGoldenTests.swift                (new, agent B: set shape, tier declaration)
  ExperienceTests/HarmonicHelixGoldenFrameTests.swift      (new, agent C)
  ExperienceTests/HarmonicHelixSessionTests.swift          (new, agent D)
  ExperienceTests/HarmonicHelixMemoryTests.swift           (new, agent C)
  ExperienceTests/Fixtures/golden-frames.json              (generated with the switch, lead)
  ExperienceTests/Fixtures/session-transcript.json         (generated with the switch, lead)
scripts/harmonic_helix_regression.py                       (new, agent E)
scripts/test_scripts.py                                    (edit: its script test, lead)
docs/apps/harmonic-helix/stills-golden/<runtime>/          (lead)
```

The lead owns `Package.swift` (the Experience test target gains `resources: [.copy("Fixtures")]`), the experience core
edit, the fixtures, the stills, the docs and the ledger.

## Complexity Tracking

None.
