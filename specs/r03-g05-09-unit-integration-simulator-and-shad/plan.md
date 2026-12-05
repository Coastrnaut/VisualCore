# Implementation Plan: R03-G05-09 — Color Alchemy Spires: Unit, integration, simulator and shader regression

**Branch**: `r03-g05-09-unit-integration-simulator-and-shad` (spec directory only; work on `main`) | **Date**:
2026-12-05 | **Spec**: [spec.md](spec.md)

## Summary

The feature adds the regression that guards Color Alchemy Spires and adds no rule and no visual. It is built on the
shared regression pieces of R03-G02-09 … R03-G04-09 unchanged (L1–L10 of R03-G04-09 included) and, after a read-only
comparison of the four earlier games' regression code ([research.md](research.md) §D9), lifts only what a fifth game
would copy; the earlier games adopt any lift with their fixtures, pins and output byte-identical.

- **Spires Core:** `SpireRegression.check(catalog:digest:)` and `check(entry:)` (parts witness, budget, fewest, moves,
  unique, target, digest) on the shared `RegressionCheck` and `RegressionCheck.replay`.
- **Spires Scene:** `SpireGolden.frames` (21) on the shared `GoldenFrameSet`.
- **Spires tests:** golden frames, 28 parity grids (7 part classes × 4 tiers), 11 shader pins, a 12-checkpoint
  session, 12 memory cycles, save and kept-solution alterations, tier independence, witness replay through the
  experience core.
- **Script:** `scripts/color_alchemy_spires_regression.py` (settings only) and its script test.
- **Shared lifts (research §D9, M1–M8):** `GoldenFrameSuite`, `ParityGrid.inspect`, `PuzzleSaveAlteration` and
  `CoreDriver.witnessRun`, `RegressionExpect.pair|parts|digestAlterationProblems`, `PuzzleMemoryCycles.run`,
  `PuzzleSessionScript.saveRestoreWatch|staleAndLocked` (VisualCoreTestSupport / VisualCoreRendering test side), the
  `GameRegressionScriptCase` mixin (script tests) and the shared stills switch; adopted by the earlier games with
  every fixture, pin, probe and transcript unchanged.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency), GLSL ES 3.00 (unchanged); Python 3 standard library.
- **Dependencies:** ColorAlchemySpiresCore gains VisualCoreExperience (pure, acyclic; as Archipelago's at
  R03-G04-09); Spires' Scene and Experience test targets already have VisualCoreTestSupport; Spires' Experience
  test target gains `resources: [.copy("Fixtures")]`. The earlier games' targets already have every edge.
- **Storage:** `ColorAlchemySpires/ExperienceTests/Fixtures/golden-frames.json` and `session-transcript.json`, schema 1,
  written only with `VC_WRITE_GOLDENS=1`. The earlier games' fixtures are not rewritten.
- **Testing:** Swift Testing on the host and on sim-27.2 / sim-26.5 via `scripts/xcodebuild_package.py` (build once,
  chunks); stills with `scripts/compare_stills.py`; script tests with `scripts/test_scripts.py`.
- **Target platform:** iOS 26+ (app), macOS 15 host tests.
- **Performance goals:** each host test < 10 s locally (not asserted on CI); each simulator run < 540 s.
- **Constraints:** no clock, random source or network; regeneration only with the switch; no rule, level, save or
  look change in any game; the earlier games' fixtures, pins and script output byte-identical.
- **Scale:** 100 levels; 21 golden frames; 28 parity grids; 11 shader pins; 12 checkpoints; 12 memory cycles.
- **Unknowns:** none (spec clarifications 1–5, research P1, D1–D9).

## Architecture and call flow

```text
 ColorAlchemySpiresCore ──► SpireRegression.check ─► RegressionCheck (+ replay)                 (VisualCoreExperience)
 ColorAlchemySpiresScene ─► SpireGolden.frames = GoldenFrameSet.frames(...)                     (VisualCoreExperience)
 ExperienceTests ─┬─► RegressionFixtures, GoldenManifest, ShaderSourcePins, SessionTranscript, ParityGrid,
                  │   FootprintCycles, CoreDriver, RegressionExpect, TierChecks              (VisualCoreTestSupport)
                  └─► GoldenFrameRender, RenderMemoryCycle, ParityScene, StillImageEncoder       (VisualCoreRendering)
 Archipelago / Prism / Ripple / Helix regression tests ─► any piece lifted here (adoption, bytes unchanged)
 scripts/color_alchemy_spires_regression.py ─► scripts/experience_regression.py ◄─ the four earlier games' settings
```

Package dependency graph: VisualCoreTestSupport → VisualCoreExperience; the games' test targets → VisualCoreTestSupport.
No product target depends on VisualCoreTestSupport; the one new product edge is ColorAlchemySpiresCore →
VisualCoreExperience.

## Constitution Check

| Principle | Status |
|---|---|
| One app, registered experiences (I) | Pass: no target; the script runs package tests only. |
| Launch scope, no placeholders (II) | Pass: real levels, real renderer, real input view. |
| Money: one non-consumable, no ads (III) | Pass: unchanged; R03-G05-08's privacy audit stays in the host part. |
| Visuals are code (IV) | Pass: goldens are GL frames of the code renderer; no stored art. |
| Implementation before devices (V) | Pass: device measurements tagged after ImplementationLock-100. |
| Evidence (IX) | Pass: run-check attestations; a script summary is not evidence by itself. |
| Reuse (XIII) | Pass: shared pieces reused; any lift with `///` docs, API baseline, tests, reference regression. |

Post-design re-check: unchanged (pass).

## Project Structure and ownership (one writer per file)

```text
ColorAlchemySpires/Core/ColorAlchemySpiresRegression.swift, CoreTests/…RegressionTests.swift   (new, agent A)
ColorAlchemySpires/Scene/ColorAlchemySpiresGolden.swift, SceneTests/…GoldenTests.swift          (new, agent B)
ColorAlchemySpires/ExperienceTests/ColorAlchemySpiresGoldenFrameTests.swift                     (new, agent C)
ColorAlchemySpires/ExperienceTests/ColorAlchemySpiresLookParityTests.swift (21 tier 1–3 grids added; agent D)
ColorAlchemySpires/ExperienceTests/ColorAlchemySpiresSessionTests.swift                         (new, agent E)
ColorAlchemySpires/ExperienceTests/ColorAlchemySpiresMemoryTests.swift                          (new, agent F)
scripts/color_alchemy_spires_regression.py                                     (new, agent F; script test snippet)
Packages/VisualCore/Sources/VisualCoreTestSupport: GoldenFrameSuite, ParityGrid.inspect, RegressionExpect additions,
  PuzzleSaveAlteration, CoreDriver.witnessRun, PuzzleSessionScript, FootprintCycles.isolatedKey + tests (wave 1, G, H)
Packages/VisualCoreRendering: PuzzleMemoryCycles (iOS test-support side) + test                (wave 1, agent I)
Archipelago / Prism / Ripple / Helix regression tests: adoption, one agent per game            (wave 2, J … M)
```

Wave 1: the shared lifts (agents G, H, I) with Spires' own files (A … F). Wave 2: the adoption (J … M), on the
installed wave-1 code; at most ten agents at once. The lead owns the `Package.swift` files, `scripts/test_scripts.py`
(agents hand over a snippet file; the M7 mixin is the lead's), the fixtures (made with the switch), the API baselines,
stills, docs, README, ledger and every build, test and commit.

## Boundary APIs (precise)

See [contracts/regression.md](contracts/regression.md). Final names and argument labels are settled at implement
(amendments recorded in research); behaviour is as contracted.

## Context lifecycle, CPU isolation, numeric stability

- One `RenderHost` per suite; every replaced drawing holds 0 `gpuParts`; every host is destroyed with no leak.
- Gameplay truth stays CPU and deterministic: the checker and the golden set are pure; shaders only portray.
- Frame digests are of 8-bit RGBA bytes; parity within 2/255 (the R03-G05-05 bound); runtimes within 2/255.
- Beams are drawn at beat 0, clues off and no highlight, so neither the pulse nor an interaction state moves a golden.

## Fail-closed paths

A missing, malformed or wrong-schema fixture fails by file and key; a `RECORD` shader pin fails with a probe; a
missing runtime is NOT RUN; a refused, undecided or unsolvable re-solve fails as `fewest`; a refused replay fails as
`witness`; a write switch run fails on purpose after writing.

## Compile and test plan

Host: `swift test --package-path Packages/ExperiencesRound03 --filter ColorAlchemySpires`; with a lift,
`swift test --package-path Packages/VisualCore` and the earlier games in halves
(`HarmonicHelix|PrismSymphony`, `RippleClockwork|HarmonicArchipelago`). Simulator (sim-27.2 and sim-26.5 in parallel,
build once, chunks): every Spires suite through the regression command's runs; the earlier games' golden, session
and memory suites only if their test code adopts a lift. XcodeGen target links: none (the app links Spires at
X-R03-G05). The regression command; API baselines and documented API (with a lift); reference regression in two
chunks (with a lift); docs; script tests. Deterministic fixture format: data-model.md. Device automation stays
prepared and disabled until ImplementationLock-100 (SC-008).

## Bounded memory budget

16 MB growth over 12 cycles on the simulator (own process); 0 live GPU parts after each warning and close.

## Pre-mortem (Chromatic logic visual complexity)

Glass discs with a thin-film sheen whose hue follows the disc kind, beam tubes whose held state and hue come from the
judge, a travelling emissive pulse, hue glyph clues drawn by two shader variants, highlight variants and the glow pass
make frames sensitive to tiny shading changes, and the shared fit, radial and lighting includes feed several games. A
frame drawn at a pulse beat would move with any timing change; a golden that included the glow would blur a disc's
change away; a held flag flipped by a judge change would show only as a brightness shift; a clue variant left on would
pin glyph pixels instead of the look. Answers: frames at beat 0 at the stored target (every beam reaches its receiver
held, so a held → dim flip changes the digest), clues off and no highlight; the 11 expanded-source pins name the
shader first, the clue and highlight variants included; the 28 parity grids show which class and tier moved; the
goldens leave the glow out; the earlier games' untouched goldens prove any lift changed nothing.

## Complexity Tracking

None.
