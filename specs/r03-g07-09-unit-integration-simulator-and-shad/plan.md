# Implementation Plan: R03-G07-09 — Bessel Fountain: Unit, integration, simulator and shader regression

**Branch**: `r03-g07-09-unit-integration-simulator-and-shad` (spec directory only; work on `main`) | **Date**:
2026-12-06 | **Spec**: [spec.md](spec.md)

## Summary

The feature adds the regression that guards Bessel Fountain and adds no rule and no visual. It is built on the
shared regression pieces of R03-G02-09 … R03-G06-09 unchanged (M1–M8 of R03-G05-09 and N1 of R03-G06-09 included).
The round-three copy check of the six earlier games' regression code ([research.md](research.md) §D9) finds nothing
a seventh game would copy, so nothing is lifted and no earlier game's file changes.

- **Fountain Core:** `FountainRegression.check(catalog:digest:)` and `check(entry:)` (parts witness, budget, fewest,
  moves, unique, target, digest) on the shared `RegressionCheck` and `RegressionCheck.replay`.
- **Fountain Scene:** `FountainGolden.frames` (21) on the shared `GoldenFrameSet`.
- **Fountain tests:** golden frames, 48 parity class × tier pairs (12 part classes × 4 tiers), 16 shader pins, a
  12-checkpoint session, 12 memory cycles, save and kept-solution alterations, tier independence, witness replay
  through the experience core.
- **Script:** `scripts/bessel_fountain_regression.py` (settings only) and its script test on the shared
  `GameRegressionScriptCase` mixin.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency), GLSL ES 3.00 (unchanged); Python 3 standard library.
- **Dependencies:** BesselFountainCore gains VisualCoreExperience (pure, acyclic; as Locksmith's at R03-G06-09); the
  Fountain's Scene test and Experience test targets already have VisualCoreTestSupport; the Experience test target
  gains `resources: [.copy("Fixtures")]`. No earlier game's target changes.
- **Storage:** `BesselFountain/ExperienceTests/Fixtures/golden-frames.json` and `session-transcript.json`, schema 1,
  written only with `VC_WRITE_GOLDENS=1`.
- **Testing:** Swift Testing on the host and on sim-27.2 / sim-26.5 via `scripts/xcodebuild_package.py` (build once,
  chunks); stills with `scripts/compare_stills.py`; script tests with `scripts/test_scripts.py`.
- **Target platform:** iOS 26+ (app), macOS 15 host tests.
- **Performance goals:** each host test < 10 s locally, measured serially (not asserted on CI); each simulator run
  < 540 s. The 100 re-solves run on the host (the solver's default budget 2,000,000 per level).
- **Constraints:** no clock, random source or network; regeneration only with the switch; no rule, level, save or
  look change; the earlier games' fixtures, pins and script output byte-identical.
- **Scale:** 100 levels; 21 golden frames; 48 parity pairs; 16 shader pins; 12 checkpoints; 12 memory cycles.
- **Unknowns:** none (spec clarifications 1–5, research D1–D9).

## Architecture and call flow

```text
 BesselFountainCore ───► FountainRegression.check ─► RegressionCheck (+ replay)               (VisualCoreExperience)
 BesselFountainScene ──► FountainGolden.frames = GoldenFrameSet.frames(...)                  (VisualCoreExperience)
 ExperienceTests ─┬─► RegressionFixtures, GoldenManifest, GoldenFrameSuite, ShaderSourcePins, SessionTranscript,
                  │   ParityGrid, FootprintCycles (recordMessages), CoreDriver, RegressionExpect, TierChecks,
                  │   PuzzleSessionScript, PuzzleSessionTestHosting, PuzzleSaveAlteration    (VisualCoreTestSupport)
                  └─► GoldenFrameRender, PuzzleMemoryCycles, RenderMemoryCycle, ParityScene     (VisualCoreRendering)
 scripts/bessel_fountain_regression.py ─► scripts/experience_regression.py ◄─ the six earlier games' settings
```

Package dependency graph: VisualCoreTestSupport → VisualCoreExperience; the games' test targets → VisualCoreTestSupport.
No product target depends on VisualCoreTestSupport; the one new product edge is BesselFountainCore →
VisualCoreExperience.

## Constitution Check

| Principle | Status |
|---|---|
| One app, registered experiences (I) | Pass: no target; the script runs package tests only. |
| Launch scope, no placeholders (II) | Pass: real levels, real renderer, real input view. |
| Money: one non-consumable, no ads (III) | Pass: unchanged; R03-G07-08's privacy audit stays in the host part. |
| Visuals are code (IV) | Pass: goldens are GL frames of the code renderer; no stored art. |
| Implementation before devices (V) | Pass: device measurements tagged after ImplementationLock-100. |
| Evidence (IX) | Pass: run-check attestations; a script summary is not evidence by itself. |
| Reuse (XIII) | Pass: shared pieces reused unchanged; the copy check (§D9) finds no body to lift. |

Post-design re-check: unchanged (pass).

## Project Structure and ownership (one writer per file)

```text
BesselFountain/Core/BesselFountainRegression.swift, CoreTests/…RegressionTests.swift            (new, agent A)
BesselFountain/Scene/BesselFountainGolden.swift, SceneTests/…GoldenTests.swift                  (new, agent B)
BesselFountain/ExperienceTests/BesselFountainGoldenFrameTests.swift                             (new, agent C)
BesselFountain/ExperienceTests/BesselFountainLookParityTests.swift (class × tier grids; agent D)
BesselFountain/ExperienceTests/BesselFountainSessionTests.swift                                 (new, agent E)
BesselFountain/ExperienceTests/BesselFountainMemoryTests.swift                                  (new, agent F)
scripts/bessel_fountain_regression.py                                        (new, agent F; script test snippet)
```

One wave of six agents. The lead owns `Package.swift`, `scripts/test_scripts.py` (agents hand over a snippet file),
the fixtures (made with the switch), the pins, the API baseline, stills, docs, README, ledger and every build, test
and commit.

## Boundary APIs (precise)

See [contracts/regression.md](contracts/regression.md). Final names and argument labels are settled at implement
(amendments recorded in research); behaviour is as contracted.

## Context lifecycle, CPU isolation, numeric stability

- One `RenderHost` per suite; every replaced drawing holds 0 `gpuParts`; every host is destroyed with no leak.
- Gameplay truth stays CPU and deterministic: the checker and the golden set are pure; shaders only portray.
- Frame digests are of 8-bit RGBA bytes; parity within 2/255 (the R03-G07-05 bound); runtimes within 2/255.
- Fountains are drawn at beat 0, clues off, no highlight and no celebration, so neither the rising water's beat, the
  wave travel nor an interaction state moves a golden.

## Fail-closed paths

A missing, malformed or wrong-schema fixture fails by file and key; a `RECORD` shader pin fails with a probe; a
missing runtime is NOT RUN; a refused, undecided or unsolvable re-solve fails as `fewest`; a refused replay fails as
`witness`; a write switch run fails on purpose after writing.

## Compile and test plan

Host: `swift test --package-path Packages/ExperiencesRound03 --filter BesselFountain`. Simulator (sim-27.2 and
sim-26.5 in parallel, build once, chunks): every Fountain suite through the regression command's runs. XcodeGen target
links: none (the app links the Fountain at X-R03-G07). The regression command; API baseline and documented API;
reference regression in two chunks; docs; script tests; the earlier games' commands with `--only host` (unchanged).
Deterministic fixture format: data-model.md. Device automation stays prepared and disabled until
ImplementationLock-100 (SC-008).

## Bounded memory budget

16 MB growth over 12 cycles on the simulator (own process); 0 live GPU parts after each warning and close.

## Pre-mortem (Wave mathematics visual complexity)

A glass basin rim, metal emitters and pump, a water sheet whose rings follow Σ level · D_R(mode, k) of the shared
drum-mode table and rise with a ramp, crowns that glow only when passed, lids clear or touched, mode beads coloured by
sign, used and unused tiles, colour-independent clue glyphs drawn by four clue variants, highlight variants and the
glow pass make frames sensitive to tiny shading changes, and the shared wave, radial, glass, fit, highlight and
clue3d includes feed several games. A frame drawn mid-rise would move with any timing change; a golden that included
the glow would blur a crown's change away; a passed flag flipped by a judge change would show only as a brightness
shift; a clue variant left on would pin glyph pixels instead of the look. Answers: frames at beat 0 at the stored
target (every crown passed and every lid clear, so a passed → dim or clear → touched flip changes the digest), clues
off and no highlight; the 16 expanded-source pins name the shader first, the clue and highlight variants included;
the class × tier parity grids show which class and tier moved; the goldens leave the glow out.

## Complexity Tracking

None.
