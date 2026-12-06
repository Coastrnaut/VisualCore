# Implementation Plan: R03-G06-09 — Gradient Locksmith: Unit, integration, simulator and shader regression

**Branch**: `r03-g06-09-unit-integration-simulator-and-shad` (spec directory only; work on `main`) | **Date**:
2026-12-06 | **Spec**: [spec.md](spec.md)

## Summary

The feature adds the regression that guards Gradient Locksmith and adds no rule and no visual. It is built on the
shared regression pieces of R03-G02-09 … R03-G05-09 unchanged (M1–M8 of R03-G05-09 included) and, after the
round-three copy check of the five earlier games' regression code ([research.md](research.md) §D9), lifts only what a
sixth game would copy; the earlier games adopt any lift with their fixtures, pins and output byte-identical.

- **Locksmith Core:** `LockRegression.check(catalog:digest:)` and `check(entry:)` (parts witness, budget, fewest,
  moves, unique, target, digest) on the shared `RegressionCheck` and `RegressionCheck.replay`.
- **Locksmith Scene:** `LockGolden.frames` (21) on the shared `GoldenFrameSet`.
- **Locksmith tests:** golden frames, 36 parity grids (9 part classes × 4 tiers), 14 shader pins, a 12-checkpoint
  session, 12 memory cycles, save and kept-solution alterations, tier independence, witness replay through the
  experience core.
- **Script:** `scripts/gradient_locksmith_regression.py` (settings only) and its script test on the shared
  `GameRegressionScriptCase` mixin.
- **Shared lift (research §D9, N1):** `FootprintCycles.recordMessages(name:cycles:bound:earlyStop:footprint:body:)`
  (VisualCoreTestSupport), the memory frame each of the five earlier games carries word for word; adopted by the five
  with every memory line unchanged.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency), GLSL ES 3.00 (unchanged); Python 3 standard library.
- **Dependencies:** GradientLocksmithCore gains VisualCoreExperience (pure, acyclic; as Spires' at R03-G05-09);
  Locksmith's Scene test and Experience test targets already have VisualCoreTestSupport; the Experience test target
  gains `resources: [.copy("Fixtures")]`. The earlier games' targets already have every edge.
- **Storage:** `GradientLocksmith/ExperienceTests/Fixtures/golden-frames.json` and `session-transcript.json`, schema 1,
  written only with `VC_WRITE_GOLDENS=1`. The earlier games' fixtures are not rewritten.
- **Testing:** Swift Testing on the host and on sim-27.2 / sim-26.5 via `scripts/xcodebuild_package.py` (build once,
  chunks); stills with `scripts/compare_stills.py`; script tests with `scripts/test_scripts.py`.
- **Target platform:** iOS 26+ (app), macOS 15 host tests.
- **Performance goals:** each host test < 10 s locally, measured serially (not asserted on CI); each simulator run
  < 540 s.
- **Constraints:** no clock, random source or network; regeneration only with the switch; no rule, level, save or
  look change in any game; the earlier games' fixtures, pins and script output byte-identical.
- **Scale:** 100 levels; 21 golden frames; 36 parity grids; 14 shader pins; 12 checkpoints; 12 memory cycles.
- **Unknowns:** none (spec clarifications 1–5, research D1–D9).

## Architecture and call flow

```text
 GradientLocksmithCore ──► LockRegression.check ─► RegressionCheck (+ replay)                  (VisualCoreExperience)
 GradientLocksmithScene ─► LockGolden.frames = GoldenFrameSet.frames(...)                     (VisualCoreExperience)
 ExperienceTests ─┬─► RegressionFixtures, GoldenManifest, GoldenFrameSuite, ShaderSourcePins, SessionTranscript,
                  │   ParityGrid, FootprintCycles (+ recordMessages), CoreDriver, RegressionExpect, TierChecks,
                  │   PuzzleSessionScript, PuzzleSessionTestHosting, PuzzleSaveAlteration    (VisualCoreTestSupport)
                  └─► GoldenFrameRender, PuzzleMemoryCycles, RenderMemoryCycle, ParityScene     (VisualCoreRendering)
 Spires / Archipelago / Prism / Ripple / Helix memory tests ─► FootprintCycles.recordMessages (adoption, bytes same)
 scripts/gradient_locksmith_regression.py ─► scripts/experience_regression.py ◄─ the five earlier games' settings
```

Package dependency graph: VisualCoreTestSupport → VisualCoreExperience; the games' test targets → VisualCoreTestSupport.
No product target depends on VisualCoreTestSupport; the one new product edge is GradientLocksmithCore →
VisualCoreExperience.

## Constitution Check

| Principle | Status |
|---|---|
| One app, registered experiences (I) | Pass: no target; the script runs package tests only. |
| Launch scope, no placeholders (II) | Pass: real levels, real renderer, real input view. |
| Money: one non-consumable, no ads (III) | Pass: unchanged; R03-G06-08's privacy audit stays in the host part. |
| Visuals are code (IV) | Pass: goldens are GL frames of the code renderer; no stored art. |
| Implementation before devices (V) | Pass: device measurements tagged after ImplementationLock-100. |
| Evidence (IX) | Pass: run-check attestations; a script summary is not evidence by itself. |
| Reuse (XIII) | Pass: shared pieces reused; the lift with `///` docs, API baseline, tests, reference regression. |

Post-design re-check: unchanged (pass).

## Project Structure and ownership (one writer per file)

```text
GradientLocksmith/Core/GradientLocksmithRegression.swift, CoreTests/…RegressionTests.swift      (new, agent A)
GradientLocksmith/Scene/GradientLocksmithGolden.swift, SceneTests/…GoldenTests.swift            (new, agent B)
GradientLocksmith/ExperienceTests/GradientLocksmithGoldenFrameTests.swift                       (new, agent C)
GradientLocksmith/ExperienceTests/GradientLocksmithLookParityTests.swift (tier 1–3 grids added; agent D)
GradientLocksmith/ExperienceTests/GradientLocksmithSessionTests.swift                           (new, agent E)
GradientLocksmith/ExperienceTests/GradientLocksmithMemoryTests.swift                            (new, agent F)
scripts/gradient_locksmith_regression.py                                     (new, agent F; script test snippet)
Packages/VisualCore/Sources/VisualCoreTestSupport/RegressionBodies.swift: N1 + its test       (wave 1, agent G)
Spires / Archipelago / Prism / Ripple / Helix MemoryTests: N1 adoption                         (wave 2, agent H)
```

Wave 1: the lift (G) with Locksmith's own files (A … F; F writes on N1's contracted signature). Wave 2: the adoption
(H) on the installed wave-1 code; at most ten agents at once. The lead owns `Package.swift`, `scripts/test_scripts.py`
(agents hand over a snippet file), the fixtures (made with the switch), the API baseline, stills, docs, README, ledger
and every build, test and commit.

## Boundary APIs (precise)

See [contracts/regression.md](contracts/regression.md). Final names and argument labels are settled at implement
(amendments recorded in research); behaviour is as contracted.

## Context lifecycle, CPU isolation, numeric stability

- One `RenderHost` per suite; every replaced drawing holds 0 `gpuParts`; every host is destroyed with no leak.
- Gameplay truth stays CPU and deterministic: the checker and the golden set are pure; shaders only portray.
- Frame digests are of 8-bit RGBA bytes; parity within 2/255 (the R03-G06-05 bound); runtimes within 2/255.
- Locks are drawn at beat 0, clues off, no highlight and no celebration, so neither the belt travel, the ring pulse
  nor an interaction state moves a golden.

## Fail-closed paths

A missing, malformed or wrong-schema fixture fails by file and key; a `RECORD` shader pin fails with a probe; a
missing runtime is NOT RUN; a refused, undecided or unsolvable re-solve fails as `fewest`; a refused replay fails as
`witness`; a write switch run fails on purpose after writing.

## Compile and test plan

Host: `swift test --package-path Packages/ExperiencesRound03 --filter GradientLocksmith`; with the lift,
`swift test --package-path Packages/VisualCore --filter FootprintCycles`. Simulator (sim-27.2 and sim-26.5 in
parallel, build once, chunks): every Locksmith suite through the regression command's runs; the five earlier games'
memory suites (the N1 adoption) in one run per runtime. XcodeGen target links: none (the app links Locksmith at
X-R03-G06). The regression command; API baseline and documented API; reference regression in two chunks; docs; script
tests. Deterministic fixture format: data-model.md. Device automation stays prepared and disabled until
ImplementationLock-100 (SC-008).

## Bounded memory budget

16 MB growth over 12 cycles on the simulator (own process); 0 live GPU parts after each warning and close.

## Pre-mortem (Chromatic logic visual complexity)

Glass wheel blocks with a thin-film sheen whose tint follows the spoke hue, glowing pin rings whose held state comes
from the hue alignment, a hub that glows only when the lock is open, travelling amber belts, colour-independent clue
glyphs drawn by four clue variants, highlight variants and the glow pass make frames sensitive to tiny shading
changes, and the shared fit, radial, highlight and hue-clue includes feed several games. A frame drawn at a belt beat
would move with any timing change; a golden that included the glow would blur a ring's change away; a held flag
flipped by a judge change would show only as a brightness shift; a clue variant left on would pin glyph pixels
instead of the look. Answers: frames at beat 0 at the stored target (every pin held and the hub open, so a held →
dim or open → closed flip changes the digest), clues off and no highlight; the 14 expanded-source pins name the
shader first, the clue and highlight variants included; the 36 parity grids show which class and tier moved; the
goldens leave the glow out; the earlier games' untouched goldens prove the lift changed nothing.

## Complexity Tracking

None.
