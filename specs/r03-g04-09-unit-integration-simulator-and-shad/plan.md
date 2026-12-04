# Implementation Plan: R03-G04-09 — Harmonic Archipelago: Unit, integration, simulator and shader regression

**Branch**: `r03-g04-09-unit-integration-simulator-and-shad` (spec directory only; work on `main`) | **Date**:
2026-12-04 | **Spec**: [spec.md](spec.md)

## Summary

The feature adds the regression that guards Harmonic Archipelago and adds no rule and no visual. It is built on the
shared regression pieces of R03-G02-09 and R03-G03-09 unchanged and, after a read-only comparison of Prism Symphony's
regression code with Ripple Clockwork's and Harmonic Helix's ([research.md](research.md) §D9), lifts the ten pieces a
fourth game would copy (L1–L10). The earlier games adopt them with their fixtures, pins and output byte-identical;
Archipelago is built on them.

- **Shared, `VisualCoreExperience` (pure):** `RegressionCheck.replay` (L2), `GoldenFrameSet.problems` (L4).
- **Shared, `VisualCoreTestSupport` (test only):** `CoreDriver` (L1), `RegressionExpect` (L3), `TierChecks` (L5),
  `GoldenManifest.checkOrWrite` / `alterationProblems` and `ShaderSourcePins.check` (L6), `ParityGrid.normal` /
  `toViewer` (L7), `FootprintCycles.recordRun` (L8), `SessionTranscript.checkOrWrite`, `SessionCheckpoint.probe` (L9).
- **Shared, `VisualCoreRendering` (iOS):** `ParityScene` (L7). **Script:** `Settings.for_game` (L10).
- **Archipelago Core:** `ArchipelagoRegression.check(catalog:digest:)` and `check(entry:)` (parts witness, budget,
  fewest, tunes, unique, target, digest) on the shared `RegressionCheck`.
- **Archipelago Scene:** `ArchipelagoGolden.frames` (21) on the shared `GoldenFrameSet`.
- **Archipelago tests:** golden frames, 16 parity grids, 5 shader pins, a 12-checkpoint session, 12 memory cycles,
  save and kept-solution alterations, tier independence; the parity suite's own `worstError` is replaced by the
  shared `ParityGrid.worstError` (a copy found at plan; bytes of every existing case unchanged).
- **Script:** `scripts/harmonic_archipelago_regression.py` (settings only) and its script test.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency), GLSL ES 3.00 (unchanged); Python 3 standard library.
- **Dependencies:** HarmonicArchipelagoCore gains VisualCoreExperience (already in its tests); Archipelago's Scene and
  Experience test targets gain VisualCoreTestSupport; Archipelago's Experience test target gains
  `resources: [.copy("Fixtures")]`. Prism's, Ripple's and Helix's targets already have every edge.
- **Storage:** `HarmonicArchipelago/ExperienceTests/Fixtures/golden-frames.json` and `session-transcript.json`,
  schema 1, written only with `VC_WRITE_GOLDENS=1`. The earlier games' fixtures are not rewritten.
- **Testing:** Swift Testing on the host and on sim-27.2 / sim-26.5 via `scripts/xcodebuild_package.py` (build once,
  chunks); stills with `scripts/compare_stills.py`; script tests with `scripts/test_scripts.py`.
- **Target platform:** iOS 26+ (app), macOS 15 host tests.
- **Performance goals:** each host test < 10 s locally (not asserted on CI); each simulator run < 540 s.
- **Constraints:** no clock, random source or network; regeneration only with the switch; no rule, level, save or
  look change in any game; the earlier games' fixtures, pins and script output byte-identical.
- **Scale:** 100 levels; 21 golden frames; 16 parity grids; 5 shader pins; 12 checkpoints; 12 memory cycles.
- **Unknowns:** none (spec clarifications 1–5, research D1–D9).

## Architecture and call flow

```text
 HarmonicArchipelagoCore ─► ArchipelagoRegression.check ─► RegressionCheck (+ replay)          (VisualCoreExperience)
 HarmonicArchipelagoScene ► ArchipelagoGolden.frames = GoldenFrameSet.frames(...)                (VisualCoreExperience)
 ExperienceTests ─┬─► RegressionFixtures, GoldenManifest, ShaderSourcePins, SessionTranscript, ParityGrid,
                  │   FootprintCycles, CoreDriver, RegressionExpect, TierChecks              (VisualCoreTestSupport)
                  └─► GoldenFrameRender, RenderMemoryCycle, ParityScene, StillImageEncoder       (VisualCoreRendering)
 Prism / Ripple / Helix regression code and tests ─► the lifted pieces (adoption, bytes unchanged)
 scripts/harmonic_archipelago_regression.py ─► scripts/experience_regression.py ◄─ the three earlier games' settings
```

Package dependency graph: VisualCoreTestSupport → VisualCoreExperience; the games' test targets → VisualCoreTestSupport;
new product edge HarmonicArchipelagoCore → VisualCoreExperience (pure, acyclic). No product target depends on
VisualCoreTestSupport.

## Constitution Check

| Principle | Status |
|---|---|
| One app, registered experiences (I) | Pass: no target; the script runs package tests only. |
| Launch scope, no placeholders (II) | Pass: real levels, real renderer, real input view. |
| Money: one non-consumable, no ads (III) | Pass: unchanged; R03-G04-08's privacy audit stays in the host part. |
| Visuals are code (IV) | Pass: goldens are GL frames of the code renderer; no stored art. |
| Implementation before devices (V) | Pass: device measurements tagged after ImplementationLock-100. |
| Evidence (IX) | Pass: run-check attestations; a script summary is not evidence by itself. |
| Reuse (XIII) | Pass: the lifts with `///` docs, API baseline, tests, reference regression in two chunks. |

Post-design re-check: unchanged (pass).

## Project Structure and ownership (one writer per file)

```text
Packages/VisualCore/Sources/VisualCoreExperience/RegressionCheck.swift, GoldenFrame.swift (L2, L4; agent A)
Packages/VisualCore/Sources/VisualCoreTestSupport/RegressionSupport files (L1, L3, L5, L6, L8, L9; agent B)
Packages/VisualCore/Tests/... tests of L1–L9                                         (agents A, B, their files)
Packages/VisualCoreRendering/Sources/VisualCoreRendering/ParityScene.swift, ParityGrid geometry (L7; agent C)
scripts/experience_regression.py Settings.for_game (L10; lead, shared runner)
PrismSymphony regression code, tests and script (adoption, agent I)
RippleClockwork regression code, tests and script (adoption, agent J)
HarmonicHelix regression code, tests and script (adoption, agent K)
HarmonicArchipelago/Core/HarmonicArchipelagoRegression.swift, CoreTests/…RegressionTests.swift    (new, agent D)
HarmonicArchipelago/Scene/HarmonicArchipelagoGolden.swift, SceneTests/…GoldenTests.swift          (new, agent E)
HarmonicArchipelago/ExperienceTests/HarmonicArchipelagoGoldenFrameTests.swift                     (new, agent F)
HarmonicArchipelago/ExperienceTests/HarmonicArchipelagoLookParityTests.swift (16 grids, shared ParityGrid; agent F)
HarmonicArchipelago/ExperienceTests/HarmonicArchipelagoSessionTests.swift                         (new, agent G)
HarmonicArchipelago/ExperienceTests/HarmonicArchipelagoMemoryTests.swift                          (new, agent H)
scripts/harmonic_archipelago_regression.py                                     (new, agent H; script test snippet)
```

Wave 1: the shared lifts. Wave 2: adoption and Archipelago, on the installed wave-1 code. The lead owns the
`Package.swift` files, `scripts/test_scripts.py` (agents hand over a snippet file), the fixtures (made with the
switch), the API baselines, stills, docs, README, ledger and every build, test and commit.

## Boundary APIs (precise)

See [contracts/regression.md](contracts/regression.md):

```swift
// HarmonicArchipelagoCore (new edge: VisualCoreExperience, pure)
public enum ArchipelagoRegression {
    public static let pinnedCurriculumDigest: String   // 552e690d…80b2, equal to the R03-G04-03 curriculum pin
    public static let catalogItem: String              // RegressionCheck.catalogItem, "catalog"
    public static let parts: [String]                  // witness, budget, fewest, tunes, unique, target, digest
    public static func check(catalog: ArchipelagoCurriculum, digest: String) -> [RegressionFailure]
    public static func check(entry: ArchipelagoCurriculumEntry) -> [RegressionFailure] }
// HarmonicArchipelagoScene
public enum ArchipelagoGolden { public static let frames: [GoldenFrame] }   // 21 frames, data-model.md
```

Final names and argument labels are settled at implement (amendments recorded in research); behaviour is as above.

## Context lifecycle, CPU isolation, numeric stability

- One `RenderHost` per suite; every replaced drawing holds 0 `gpuParts`; every host is destroyed with no leak.
- Gameplay truth stays CPU and deterministic: the checker and the golden set are pure; shaders only portray.
- Frame digests are of 8-bit RGBA bytes; parity within 2/255 (the R03-G04-05 bound); runtimes within 2/255.
- The membranes are drawn at beat 0 and membrane tick 0, so neither the shimmer nor the drift moves a golden frame.

## Fail-closed paths

A missing, malformed or wrong-schema fixture fails by file and key; a `RECORD` shader pin fails with a probe; a
missing runtime is NOT RUN; a refused, undecided or unsolvable re-solve fails as `fewest`; a refused replay fails as
`witness`; a write switch run fails on purpose after writing.

## Compile and test plan

Host: `swift test --package-path Packages/VisualCore` (any lifted piece);
`swift test --package-path Packages/ExperiencesRound03 --filter HarmonicArchipelago` and, after adoption,
`--filter "PrismSymphony|RippleClockwork|HarmonicHelix"` (ci-local halves a/b).
Simulator (sim-27.2 and sim-26.5 in parallel, build once, chunks): every Archipelago suite; the earlier games' golden,
session and memory suites only if their test code adopts a lift. XcodeGen target links: none (the app links
Archipelago at X-R03-G04). The regression commands; API baselines; documented API; reference regression in two
chunks. Deterministic fixture format: data-model.md. Device automation stays prepared and disabled until
ImplementationLock-100 (SC-008).

## Bounded memory budget

16 MB growth over 12 cycles on the simulator (own process); 0 live GPU parts after each warning and close.

## Pre-mortem (Wave mathematics visual complexity)

Membranes whose emissive core follows each ring's interference lift, a travelling shimmer from the shared
`vc/wave.glsl`, ghosted unsafe membranes, drifting bridges and the glow pass make frames sensitive to tiny shading
changes, and the shared wave, fit and lighting includes feed four games. A frame drawn at a drift tick or a beat
would move with any timing change; a golden that included the glow would blur a membrane's change away; a held flag
flipped by a judge change would show only as a colour shift. Answers: frames at beat 0 and tick 0 at the stored
target (every bridge holds, so a held → ghost flip changes the digest); the 5 expanded-source pins name the shader
first; the 16 parity grids show which class and tier moved; the goldens leave the glow out; the earlier games'
untouched goldens prove the lifts changed nothing.

## Complexity Tracking

None.
