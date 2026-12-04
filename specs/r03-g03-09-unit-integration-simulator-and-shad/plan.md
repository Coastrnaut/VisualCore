# Implementation Plan: R03-G03-09 — Prism Symphony: Unit, integration, simulator and shader regression

**Branch**: `r03-g03-09-unit-integration-simulator-and-shad` (spec directory only; work on `main`) | **Date**:
2026-12-04 | **Spec**: [spec.md](spec.md)

## Summary

The feature adds the regression that guards Prism Symphony and adds no rule and no visual. It reuses the shared
regression pieces of R03-G02-09 unchanged and, after a read-only comparison of Ripple Clockwork's and Harmonic
Helix's regression code ([research.md](research.md) §D9), lifts six pieces both games still hold twice. Ripple and
Helix adopt them with their fixtures, pins and output byte-identical; Prism is built on them.

- **Shared, `VisualCoreExperience` (pure, shipped):** `RegressionCheck` (catalog digest part, per-entry parts at
  most once, sorted) over game closures.
- **Shared, `VisualCoreTestSupport` (pure, test only):** `RegressionFixtures` (manifest and transcript fixture load
  and write, the write switch, shader pins with `RECORD`, stills folder, byte flip, first quote), `ParityGrid`
  (worst error per cell), `FootprintCycles.run` (the cycle loop, returning messages).
- **Shared, `VisualCoreRendering` (iOS):** `GoldenFrameRender` (one host, offscreen frames, RGBA SHA-256, optional
  PNG, destroy and leak problems).
- **Prism Core:** `PrismRegression.check(catalog:digest:)` (parts witness, budget, fewest, turns, unique, target,
  digest). **Prism Scene:** `PrismGolden.frames` (21). **Prism tests:** golden frames, 16 parity grids, 5 shader
  pins, a 12-checkpoint session, 12 memory cycles, save and kept-solution alterations, tier independence.
- **Script:** `scripts/prism_symphony_regression.py` (settings only) and its script test.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency), GLSL ES 3.00 (unchanged); Python 3 standard library.
- **Dependencies:** PrismSymphonyCore gains VisualCoreExperience (already in its tests); Prism's Scene and
  Experience test targets gain VisualCoreTestSupport; Prism's Experience test target gains
  `resources: [.copy("Fixtures")]`. Ripple's and Helix's targets already have every edge (R03-G02-09).
- **Storage:** `PrismSymphony/ExperienceTests/Fixtures/golden-frames.json` and `session-transcript.json`, schema 1,
  written only with `VC_WRITE_GOLDENS=1`. Ripple's and Helix's fixtures are not rewritten.
- **Testing:** Swift Testing on the host and on sim-27.2 / sim-26.5 via `scripts/xcodebuild_package.py` (build once,
  chunks); stills with `scripts/compare_stills.py`; script tests with `scripts/test_scripts.py`.
- **Target platform:** iOS 26+ (app), macOS 15 host tests.
- **Performance goals:** each host test < 10 s locally (not asserted on CI); each simulator run < 540 s.
- **Constraints:** no clock, random source or network; regeneration only with the switch; no rule, level, save or
  look change in any game; Ripple's and Helix's fixtures, pins and script output byte-identical.
- **Scale:** 100 levels; 21 golden frames; 16 parity grids; 5 shader pins; 12 checkpoints; 12 memory cycles.
- **Unknowns:** none (spec clarifications 1–5, research D1–D9).

## Architecture and call flow

```text
 PrismSymphonyCore ──► PrismRegression.check ──► RegressionCheck ──► [RegressionFailure]  (VisualCoreExperience)
 PrismSymphonyScene ─► PrismGolden.frames = GoldenFrameSet.frames(...)                     (VisualCoreExperience)
 ExperienceTests ─┬─► RegressionFixtures, GoldenManifest, ShaderSourcePins, SessionTranscript, ParityGrid,
                  │   FootprintCycles                                                       (VisualCoreTestSupport)
                  └─► GoldenFrameRender, RenderMemoryCycle, StillImageEncoder.writePNG     (VisualCoreRendering)
 Ripple / Helix regression code and tests ─► the same lifted pieces (adoption, bytes unchanged)
 scripts/prism_symphony_regression.py ─► scripts/experience_regression.py ◄─ ripple_/harmonic_helix_regression.py
```

Package dependency graph: VisualCoreTestSupport → VisualCoreExperience; the games' test targets → VisualCoreTestSupport;
new product edge PrismSymphonyCore → VisualCoreExperience (pure, acyclic). No product target depends on
VisualCoreTestSupport.

## Constitution Check

| Principle | Status |
|---|---|
| One app, registered experiences (I) | Pass: no target; the script runs package tests only. |
| Launch scope, no placeholders (II) | Pass: real levels, real renderer, real input view. |
| Money: one non-consumable, no ads (III) | Pass: unchanged; R03-G03-08's privacy audit stays in the host part. |
| Visuals are code (IV) | Pass: goldens are GL frames of the code renderer; no stored art. |
| Implementation before devices (V) | Pass: device measurements tagged after ImplementationLock-100. |
| Evidence (IX) | Pass: run-check attestations; a script summary is not evidence by itself. |
| Reuse (XIII) | Pass: six lifts with `///` docs, API baseline, tests, reference regression in two chunks. |

Post-design re-check: unchanged (pass).

## Project Structure and ownership (one writer per file)

```text
Packages/VisualCore/Sources/VisualCoreExperience/RegressionCheck.swift            (new, agent A)
Packages/VisualCore/Tests/VisualCoreExperienceTests/RegressionCheckTests.swift    (new, agent A)
Packages/VisualCore/Sources/VisualCoreTestSupport/RegressionFixtures.swift        (new, agent B; ParityGrid too)
Packages/VisualCore/Sources/VisualCoreTestSupport/FootprintCycles.swift           (edit: run, agent B)
Packages/VisualCore/Tests/VisualCoreTestSupportTests/RegressionFixturesTests.swift (new, agent B)
Packages/VisualCoreRendering/Sources/VisualCoreRendering/GoldenFrameRender.swift   (new, agent C)
RippleClockwork/Core/RippleClockworkRegression.swift and its five regression test files (adoption, agent D)
HarmonicHelix/Core/HarmonicHelixRegression.swift and its five regression test files (adoption, agent E)
PrismSymphony/Core/PrismSymphonyRegression.swift, CoreTests/PrismSymphonyRegressionTests.swift (new, agent F)
PrismSymphony/Scene/PrismSymphonyGolden.swift, SceneTests/PrismSymphonyGoldenTests.swift      (new, agent G)
PrismSymphony/ExperienceTests/PrismSymphonyGoldenFrameTests.swift, PrismSymphonyLookParityTests.swift (agent H)
PrismSymphony/ExperienceTests/PrismSymphonySessionTests.swift                     (new, agent I)
PrismSymphony/ExperienceTests/PrismSymphonyMemoryTests.swift                      (new, agent J)
scripts/prism_symphony_regression.py                                              (new, agent J; script test snippet)
```

Wave 1: A, B, C (shared pieces). Wave 2: D … J (adoption and Prism, on the installed wave-1 code). The lead owns the
`Package.swift` files, `scripts/test_scripts.py` (agents hand over a snippet file), the fixtures (made with the
switch), the API baselines, stills, docs, README, ledger and every build, test and commit.

## Boundary APIs (precise)

See [contracts/regression.md](contracts/regression.md) for Prism and the lifted signatures:

```swift
// VisualCoreExperience
public enum RegressionCheck {
    public static let catalogItem: String                                   // "catalog"
    public static func catalog<Entry>(_ entries: [Entry], digest: String, pinned: String,
                                      check: (Entry) -> [RegressionFailure]) -> [RegressionFailure]
    public static func entry(level: String, failing parts: [(part: String, failed: Bool)]) -> [RegressionFailure] }
// VisualCoreTestSupport
public enum RegressionFixtures {
    public static var writingGoldens: Bool { get }                          // VC_WRITE_GOLDENS == "1"
    public static var stillsFolder: String? { get }                         // VC_WRITE_STILLS
    public static func load(bundle: Bundle, name: String, folder: String) throws -> Data
    public static func pins(_ pins: [String: String]) -> (pinned: [String: String], recording: [String])
    public static func flipped(_ data: Data, at index: Int) -> Data
    public static func firstQuote(_ data: Data) -> Int? }
public enum ParityGrid { public static func worstError(pixels: [UInt8], width: Int, height: Int, grid: Int,
                                                       expected: [SIMD3<Int>]) -> (worst: Int, cells: Int) }
extension FootprintCycles { public static func run(cycles: Int, bound: Int, isolated: Bool,
    footprint: () -> Int?, body: (Int) async throws -> [String]) async -> [String] }
// VisualCoreRendering (iOS)
public enum GoldenFrameRender { @MainActor public static func digests(frames: [GoldenFrame],
    scene: (GoldenFrame) throws -> RenderScene, gpuParts: () -> Int, stills: String?) -> GoldenFrameRenderResult }
```

Final names and argument labels are settled at implement (amendments recorded in research); behaviour is as above.

## Context lifecycle, CPU isolation, numeric stability

- One `RenderHost` per suite; every replaced drawing holds 0 `gpuParts`; every host is destroyed with no leak.
- Gameplay truth stays CPU and deterministic: the checker and the golden set are pure; shaders only portray.
- Frame digests are of 8-bit RGBA bytes; parity within 2/255 (the R03-G03-05 bound); runtimes within 2/255.

## Fail-closed paths

A missing, malformed or wrong-schema fixture fails by file and key; a `RECORD` shader pin fails with a probe; a
missing runtime is NOT RUN; an undecided solve fails as `fewest`; a refused replay fails as `witness`; a write switch
run fails on purpose after writing.

## Compile and test plan

Host: `swift test --package-path Packages/VisualCore --filter "RegressionCheck|RegressionFixtures|RegressionSupport"`;
`swift test --package-path Packages/ExperiencesRound03 --filter "PrismSymphony|RippleClockwork|HarmonicHelix"`.
Simulator (sim-27.2 and sim-26.5 in parallel, build once, chunks): every Prism suite; Ripple's and Helix's golden,
session and memory suites (adoption). XcodeGen target links: none (the app links Prism at X-R03-G03). The three
regression commands; API baselines; documented API; reference regression in two chunks. Deterministic fixture format:
data-model.md. Device automation stays prepared and disabled until ImplementationLock-100 (SC-008).

## Bounded memory budget

16 MB growth over 12 cycles on the simulator (own process); 0 live GPU parts after each warning and close.

## Pre-mortem (Chromatic logic visual complexity)

Twelve hues through iridescent glass, a beat-driven voice wave and the glow pass make frames sensitive to tiny
shading changes, and a shared include (hue wheel, thin film, lighting) feeds all three games. The 5 expanded-source
pins name the shader first; the 16 parity grids show which class and tier moved; the goldens leave the glow out so a
blur cannot hide a part change; Ripple's and Helix's untouched goldens prove the lifts changed nothing.

## Complexity Tracking

None.
