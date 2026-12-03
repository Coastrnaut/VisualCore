# Implementation Plan: R03-G02-07 — Ripple Clockwork: Onboarding, progression and accessibility

**Branch**: `r03-g02-07-onboarding-progression-and-accessib` (spec directory only; work on `main`) | **Date**:
2026-12-03 | **Spec**: [spec.md](spec.md)

## Summary

The feature lifts the game-independent parts of R03-G01-07 into VisualCore and builds Ripple Clockwork's teaching,
progression, feedback and clue layers on them (owner ruling 2026-12-03).

- **VisualCoreSimulation (pure, shared):** `LevelProgressRules` (a protocol of static catalog rules), the generic
  `LevelProgress<Rules>` (schema 1, opening rule, canonical encoding, typed decode), `LevelOpenRefusal`,
  `LevelProgressError`, `LevelList<Rules>` with `LevelListEntry` and `LevelState`, and `HintLadder` (three levels,
  reset rule, per-play aided flag). File `LevelProgression.swift`.
- **VisualCoreExperience (pure, shared):** `GuideSettings`, `GuideSystemFlags`, `GuideComfort`,
  `GuideCameraTransition`, `GuideRefusalCue`, `GuideCuePresentation` and `GuideCelebration`, built on the shell's
  `AccessibilityChoice`. File `GuideComfort.swift`.
- **Harmonic Helix adoption:** `HelixProgress`, `HelixOpenRefusal`, `HelixProgressError`, `HelixLevelState`,
  `HelixLevelEntry` and `HelixLevelList` become typealiases of the shared types over `HelixLevelRules`;
  `HelixGuideSettings`, `HelixSystemFlags`, `HelixComfort`, `HelixCameraTransition` and `HelixCuePresentation`
  become typealiases of the shared comfort; `HelixCelebration` forwards to `GuideCelebration` (its `cue(_:comfort:)`
  maps Helix's `RejectCue`). Bytes, digests, sentences and stills unchanged.
- **Ripple Core (pure):** `ClockLevelRules` and the typealiases `ClockProgress`, `ClockLevelList`;
  `ClockTutorial` (`ripple-clockwork-basics`, texts, idea cards, restore by replay); `ClockFeedback` (status
  sentences, hints from `RippleClockworkSolver`).
- **Ripple Scene (pure):** `ClockClueSet` (node, capsule and gear clues, cells, fallback lightness, shape names),
  the comfort mapping of Ripple's `RejectCue` and the preview step, the clue overload of the CPU twin
  `ClockShading`, and the dial and shape names in the R03-G02-06 accessibility labels.
- **Ripple iOS:** `RippleClockworkLevelListView`, `RippleClockworkGuideView`, the clue uniforms in
  `RippleClockworkShaders` and `RippleClockworkLitDrawing`, and the fallback lightness in
  `RippleClockworkGeometryDrawing`.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency); GLSL ES 3.00 for the clue term (one varying `v_world`, four
  uniforms, `#include "vc/clue3d.glsl"`), as in Helix.
- **Dependencies:** VisualCoreSimulation already has VisualCoreMath (`StableHash`). VisualCoreExperience already
  has VisualCoreSimulation. RippleClockworkCore already has VisualCoreSimulation. RippleClockworkScene gains
  `VisualCoreExperience` (shell `AccessibilityChoice`, comfort); it already has VisualCoreParameters and
  VisualCoreEffectsGraph. RippleClockworkCoreTests gains `resources: [.copy("Fixtures")]`.
- **Two `AccessibilityChoice` enums exist** (VisualCoreSimulation and VisualCoreExperience). The comfort uses the
  shell's (VisualCoreExperience), as Helix does; the shared progression does not need either.
- **Storage:** none. R03-G02-08 stores the progress.
- **Host testing:** `swift test --package-path Packages/VisualCore --filter "LevelProgressionTests|GuideComfortTests"`;
  `swift test --package-path Packages/ExperiencesRound03 --filter
  "RippleClockwork(Progress|Feedback|Tutorial|Clues)Tests|HarmonicHelix"`.
- **Simulator testing:** `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing …` for the Ripple host
  suites and `RippleClockworkExperienceTests/RippleClockworkGuideTests` plus the look parity suite;
  `scripts/harmonic_helix_regression.py --only sim27|sim26` for Helix.
- **Target platforms:** iOS 26+; macOS host for VisualCore, Core and Scene.
- **Performance goals:** a hint is one solve within the default budget; the list is O(100); the clue term is one
  function call per fragment. No device timing before ImplementationLock-100.
- **Constraints:** deterministic; clues off leave frames bit-identical; one writer per file; tests short (100 hint
  runs, 6 sequences, 3 + 1 stills per runtime).
- **Memory budget:** progress ≤ 16 KiB encoded (about 1.2 KiB at 100 solved); list 100 entries; views ≤ 100
  buttons; no new GPU buffers.
- **XcodeGen:** unchanged. The app links the experience only at X-R03-G02.
- **Device automation:** prepared but disabled (VoiceOver, largest Dynamic Type, tutorial feel on D1–D3 after
  ImplementationLock-100).

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources in shared packages and the experience package only |
| No ads, money rules (III) | pass: no ads, analytics or purchase code; entitlement untouched |
| Visuals are code (IV) | pass: clues are shared SDF shapes in GLSL; stills are renderer output |
| Reuse (XIII) | pass: progression and comfort lifted to VisualCore; Helix adopts, Ripple uses; API baseline |
| Truth separate from picture | pass: hints and progress read the rules and solver; nothing alters play state |
| Accessibility | pass: clues without colour, shell comfort, VoiceOver labels, 44-pt cells |
| Evidence (IX) | pass: host and both simulator runtimes; device items tagged |
| Implementation before devices (V) | pass |
| Short tests | pass |

Re-check after design: unchanged (pass). The VisualCore change is an addition (new public types, no changed
signature); it needs the API baseline update and the seven-step reference regression in two chunks.

## Project Structure

```text
Packages/VisualCore/
  Sources/VisualCoreSimulation/LevelProgression.swift              (agent A) rules, progress, list, refusals, ladder
  Tests/VisualCoreSimulationTests/LevelProgressionTests.swift      (agent B) generic rule, encoding, list, ladder
  Sources/VisualCoreExperience/GuideComfort.swift                  (agent C) settings, flags, comfort, curves, cues
  Tests/VisualCoreExperienceTests/GuideComfortTests.swift          (agent B) resolution, curves, cues, limiter
docs/api/…                                                         (lead) API baselines
Packages/ExperiencesRound03/
  Package.swift                                                    (lead) Scene dep; Core test resources
  HarmonicHelix/Core/HarmonicHelixProgress.swift                   (agent I) HelixLevelRules + typealiases
  HarmonicHelix/Scene/HarmonicHelixClues.swift                     (agent I) comfort typealiases, celebration forward
  RippleClockwork/Core/RippleClockworkProgress.swift               (agent D) ClockLevelRules + typealiases
  RippleClockwork/Core/RippleClockworkTutorial.swift               (agent D) ClockTutorial
  RippleClockwork/Core/RippleClockworkFeedback.swift               (agent D) ClockFeedback, ClockHint
  RippleClockwork/CoreTests/RippleClockworkProgressTests.swift     (agent E) Ripple rules, fixtures, refusals
  RippleClockwork/CoreTests/RippleClockworkTutorialTests.swift     (agent E) transcripts, cards, restore
  RippleClockwork/CoreTests/RippleClockworkFeedbackTests.swift     (agent E) 5 sentences, 100-level hints
  RippleClockwork/CoreTests/Fixtures/progress-fixtures.json        (agent E) schema 1 fixtures
  RippleClockwork/Scene/RippleClockworkClues.swift                 (agent F) clue set, cue map, preview step
  RippleClockwork/Scene/ClockShading.swift                         (lead) clue overload of the CPU twin
  RippleClockwork/Scene/RippleClockworkInputMap.swift              (lead) dial and shape names in labels
  RippleClockwork/SceneTests/RippleClockworkCluesTests.swift       (agent F) clue set, uniqueness, twin
  RippleClockwork/Experience/RippleClockworkShaders.swift          (agent G) v_world, clue uniforms, setClue
  RippleClockwork/Experience/RippleClockworkLitDrawing.swift       (agent G) setClues(_:)
  RippleClockwork/Experience/RippleClockworkGeometryDrawing.swift  (agent G) fallback lightness
  RippleClockwork/Experience/RippleClockworkLevelListView.swift    (agent G) level list
  RippleClockwork/Experience/RippleClockworkGuideView.swift        (agent G) guide panel
  RippleClockwork/ExperienceTests/RippleClockworkGuideTests.swift  (agent H) views, clue parity, stills
docs/apps/ripple-clockwork/stills-guide/<runtime>/*.png            (lead) evidence
docs/apps/harmonic-helix/package-manifest.json                     (lead) refreshed after the adoption
```

## Architecture and data flow

```text
                     VisualCoreSimulation                               VisualCoreExperience
  LevelProgressRules ─▶ LevelProgress<R> ─▶ LevelList<R>      GuideSettings + GuideSystemFlags + shell choices
         ▲                 │      └─▶ canonical bytes, digest              └─▶ GuideComfort ─▶ GuideCelebration
         │                 ▼                                                         │           (curves, cues)
  ClockLevelRules    ClockProgress / ClockLevelList ─▶ LevelListView ─▶ open(id)     │
  HelixLevelRules    HelixProgress / HelixLevelList (typealiases, bytes unchanged)   │
                                                                                     ▼
 RippleClockworkPlay.state ─▶ ClockFeedback.sentence(status) ──┐          ClockClueSet ─▶ LitDrawing.setClues
                         └─▶ ClockFeedback.hint(level, play, ladder) ─┼─▶ GuideView      ─▶ vc_clueSurface
 ClockTutorial (TutorialContract) ─ instruction / idea card ───────────┘          fallback lightness (unlit)
 HintLadder (per play: level shown, aided)
```

Call order on a check (caller, later the presenter): `play.apply(.commit)` → `ClockFeedback.sentence` → on solve
`progress.recordSolve(id, unaided: !ladder.aided)` and `tutorial.apply(.solved(id))` → `GuideCelebration` → list
refresh. On every accepted action, undo, redo or restart: `ladder.reset()` (level back to 0, aided kept).

## Context lifecycle

VisualCore, Core and Scene hold no GPU objects. The clue term adds uniforms only; programs are rebuilt with the
existing lit programs and the uniforms are rewritten on every part draw, like `u_highlight`. The views own no GL
objects.

## Numeric stability

- Clue coverage is the shared SDF with antialias 0.08; parity with the CPU twin at 2/255.
- The darkening factor is in 0.55 … 1 and is applied before clamp and encode.
- Hints, the opening rule and the progress are integer logic; the solver is exact.
- The celebration curves are closed-form for t ≥ 0; negative or non-finite t gives 1.

## Fail-closed paths

| Failure | Result |
|---|---|
| Progress decode refused | typed `LevelProgressError`; caller uses `ClockProgress.fresh`, records the reason code |
| Opening a locked or unknown level | typed `LevelOpenRefusal` and sentence; nothing changes |
| Solver throws or `undecided` | the fixed "No answer was found in time …" sentence; play unchanged |
| Clue program fails to compile | the lit drawing's existing fallback to unlit, which draws the lightness clue |
| Node order ≥ 4 or dial ≥ 3 | no clue on that part (impossible by the catalog limits) |
| Tutorial restore step out of range | refused by the decode (`tutorialStep`) |
| Helix digest changes after adoption | the pinned Helix progress tests fail; the adoption is not installed |

## Pre-mortem: Wave mathematics visual complexity

Picture the failure: in band 5 the ripple sheet, four nodes, three capsules and four gear rings overlap on screen;
crosshatch on a small capsule and stripes on thin gear rings alias into moiré, and the nodes' corner count is
unreadable at 1,000 units of radius.

Mitigations here:

- cells scale with each part's own radius (clarification 8), so a node always shows two or more cells;
- the four node shapes are the most distinct by corner count (0, 3, 4, 6), all solid, so no pattern aliases on nodes;
- the ripple sheet and the particle carry no clue, so the patterns sit only on the parts that need them;
- clues default to the system; the stills of rc-081 (3 dials, 3 nodes, 2 capsules) are the early warning.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, `ClockShading`, `InputMap`, API baselines, docs, stills, manifests | runs, ticks, commits |
| Agent A | `LevelProgression.swift` | shared progression (first) |
| Agent B | `LevelProgressionTests.swift`, `GuideComfortTests.swift` | shared tests |
| Agent C | `GuideComfort.swift` | shared comfort (first) |
| Agent D | Ripple `Progress`, `Tutorial`, `Feedback` | Ripple pure models (after A) |
| Agent E | three Ripple core test files and fixtures | Ripple host tests |
| Agent F | `RippleClockworkClues.swift`, `RippleClockworkCluesTests.swift` | clue set (after C) |
| Agent G | `Shaders`, `LitDrawing`, `GeometryDrawing`, two views | iOS |
| Agent H | `RippleClockworkGuideTests.swift` | simulator tests and stills |
| Agent I | Helix `Progress`, `Clues` | adoption (after A and C) |

Agents draft in isolated copies. The lead installs, builds, retests, ticks and commits.

## Complexity Tracking

None.
