# Implementation Plan: R03-G01-07 — Harmonic Helix: Onboarding, progression and accessibility

**Branch**: `r03-g01-07-onboarding-progression-and-accessib` (spec directory only; work on `main`) | **Date**:
2026-12-03 | **Spec**: [spec.md](spec.md)

## Summary

The feature adds pure teaching, progression and feedback models to `HarmonicHelixCore`, a clue and comfort layer to
`HarmonicHelixScene`, and two UIKit views plus a clue term in the lit shader to `HarmonicHelixExperience`. It adds
no new target and changes no VisualCore or VisualCoreRendering source.

- **Core (pure):** `HelixProgress` (schema 1, opening rule, canonical encoding, typed decode), `HelixLevelList`,
  `HelixTutorial` (the shared `TutorialContract` `harmonic-helix-basics`, texts, idea cards, restore by replay) and
  `HelixFeedback` (status sentences, three hint levels from `HarmonicHelixSolver`).
- **Scene (pure):** `HelixClueSet` (shared `ClueShape`/`CluePattern` per spiral), `HelixComfort` (game settings plus
  the shell's Reduce Flashing and Reduce Motion), `HelixCelebration` (glow curves and cue substitutions), the clue
  overload of the CPU twin `HelixShading`, and the shape names in the R03-G01-06 accessibility labels.
- **iOS:** `HarmonicHelixLevelListView`, `HarmonicHelixGuideView`, the clue uniforms in `HarmonicHelixShaders` and
  `HarmonicHelixLitDrawing`, and the fallback lightness in `HarmonicHelixGeometryDrawing`.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency); GLSL ES 3.00 for the clue term (one varying, four uniforms,
  `#include "vc/clue3d.glsl"`).
- **Dependencies:** Core already has VisualCoreSimulation (tutorial contract) and VisualCoreMath (`StableHash`).
  Scene gains `VisualCoreParameters` (clue shapes, `SurfaceClue`) and `VisualCoreExperience`
  (`AccessibilityChoice`); it already has VisualCoreEffectsGraph
  (`FlashLimiterModel`). Experience already has VisualCoreRendering and VisualCoreUI (`HUDScale`, accessibility).
  `HarmonicHelixCoreTests` gains `resources: [.copy("Fixtures")]`.
- **Storage:** none here. The progress value and its encoding are defined here; R03-G01-08 stores them.
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter
  "HarmonicHelixProgressTests|HarmonicHelixFeedbackTests|HarmonicHelixTutorialTests|HarmonicHelixCluesTests"`.
- **Simulator testing:** `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing …` for the four host suites
  and `HarmonicHelixExperienceTests/HarmonicHelixGuideTests` plus the look parity suite.
- **Target platforms:** iOS 26+; macOS host for Core and Scene (the views compile to nothing there).
- **Performance goals:** a hint is one solve within the default budget (the catalog's largest certified work is far
  below it); the level list is O(100); the clue term is one function call per fragment. Device timing is measured
  only after ImplementationLock-100.
- **Constraints:** deterministic models (no clock, random source or device state); clues off leave frames
  bit-identical; one writer per file; tests short (100 hint runs, 6 sequences, 3 + 1 stills per runtime).
- **Memory budget:** progress ≤ 16 KiB encoded (typically < 2 KiB); the list holds 100 small entries; the views hold
  at most 100 buttons; no new GPU buffers (four uniforms).
- **XcodeGen:** unchanged. The app links the experience only at X-R03-G01.
- **Device automation:** prepared but disabled. VoiceOver, Dynamic Type at the largest sizes and the tutorial feel
  on D1–D3 come after ImplementationLock-100.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources inside the experience package only |
| No ads, money rules (III) | pass: no ads, analytics or purchase code; entitlement untouched |
| Visuals are code (IV) | pass: clues are shared SDF shapes in GLSL; stills are renderer output |
| Reuse (XIII) | pass: tutorial contract, clues, flash limiter, accessibility choice, HUD scale reused |
| Truth separate from picture | pass: hints and progress read the rules and solver; nothing alters play state |
| Accessibility | pass: clues without colour, shell comfort settings, VoiceOver labels, 44-pt cells |
| Evidence (IX) | pass: host and both simulator runtimes; device items tagged |
| Implementation before devices (V) | pass |
| Short tests | pass |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/ExperiencesRound03/
  Package.swift                                                    (lead) Scene deps; Core test resources
  HarmonicHelix/Core/HarmonicHelixProgress.swift                   (agent A) HelixProgress, HelixLevelList, errors
  HarmonicHelix/Core/HarmonicHelixTutorial.swift                   (agent A) HelixTutorial
  HarmonicHelix/Core/HarmonicHelixFeedback.swift                   (agent A) HelixFeedback, HelixHint
  HarmonicHelix/CoreTests/HarmonicHelixProgressTests.swift         (agent B) rule, encoding, refusals
  HarmonicHelix/CoreTests/HarmonicHelixTutorialTests.swift         (agent B) transcripts, cards, restore
  HarmonicHelix/CoreTests/HarmonicHelixFeedbackTests.swift         (agent B) 7 sentences, 100-level hints
  HarmonicHelix/CoreTests/Fixtures/progress-fixtures.json          (agent B) schema 1 fixtures
  HarmonicHelix/Scene/HarmonicHelixClues.swift                     (agent A) clues, comfort, celebration
  HarmonicHelix/Scene/HelixShading.swift                           (lead) clue overload of the CPU twin
  HarmonicHelix/Scene/HarmonicHelixInputMap.swift                  (lead) shape names in labels
  HarmonicHelix/SceneTests/HarmonicHelixCluesTests.swift           (agent B) clue set, comfort, curves, twin
  HarmonicHelix/Experience/HarmonicHelixShaders.swift              (agent C) v_world, clue uniforms, setClue
  HarmonicHelix/Experience/HarmonicHelixLitDrawing.swift           (agent C) setClues(_:)
  HarmonicHelix/Experience/HarmonicHelixGeometryDrawing.swift      (agent C) fallback lightness
  HarmonicHelix/Experience/HarmonicHelixLevelListView.swift        (agent C) level list
  HarmonicHelix/Experience/HarmonicHelixGuideView.swift            (agent C) guide panel
  HarmonicHelix/ExperienceTests/HarmonicHelixGuideTests.swift      (agent D) views, clue parity, stills
docs/apps/harmonic-helix/stills-guide/<runtime>/*.png              (lead) evidence
```

## Architecture and data flow

```text
HelixCurriculum (catalog) ─┐
                           ▼
 solves / cards / tutorial events ─▶ HelixProgress ─▶ HelixLevelList ─▶ HarmonicHelixLevelListView ─▶ open(id)
                           │                    └─▶ canonical bytes + digest ─▶ (R03-G01-08 storage)
 HarmonicHelixPlay.state ──┼─▶ HelixFeedback.sentence(status) ─┐
                           └─▶ HelixFeedback.hint(level, play) ─┼─▶ HarmonicHelixGuideView (text + announcement)
 HelixTutorial (TutorialContract) ─ instruction / idea card ────┘
 HelixComfort (game tutorial + clues; shell reduceFlashing + reduceMotion)
   ├─▶ HelixClueSet ─▶ HarmonicHelixLitDrawing.setClues ─▶ vc_clueSurface (lit) │ fallback lightness (unlit)
   └─▶ HelixCelebration ─▶ glow factor / cue substitution ─▶ EffectScene (+ shared flash limiter)
```

Call order on a check (caller, later the presenter): `play.apply(.commit)` → `HelixFeedback.sentence` → on solve
`progress.recordSolve(id, unaided:)` and `tutorial.apply(.solved(id))` → `HelixCelebration` → list refresh.

## Context lifecycle

Core and Scene hold no GPU objects. The clue term adds uniforms only; programs are rebuilt with the existing lit
programs (memory warning, context loss) and the uniforms are rewritten on every part draw, like `u_highlight`. The
views own no GL objects.

## Numeric stability

- The clue coverage is the shared SDF with a fixed antialias width; parity with the CPU twin is held at 2/255.
- The darkening factor is in 0.55 … 1, applied before clamp and encode, so no channel leaves 0 … 1.
- Hints and the opening rule are integer logic; the solver is exact.
- The celebration curves are closed-form in t ≥ 0; negative or non-finite t gives factor 1.

## Fail-closed paths

| Failure | Result |
|---|---|
| Progress decode refused | typed `HelixProgressError`; caller uses `HelixProgress.fresh` |
| Opening a locked level | typed refusal and sentence; nothing changes |
| Solver throws or `undecided` | the fixed "No answer was found in time …" sentence; play unchanged |
| Clue program fails to compile | the lit drawing's existing fallback to unlit, which draws the lightness clue |
| Unknown spiral index for a clue | no clue on that part (index ≥ 3 is impossible by the catalog) |
| Tutorial restore step out of range | refused by the progress decode (`tutorialStep`) |

## Pre-mortem: Wave mathematics visual complexity

Picture the failure: in band 4, three spirals and up to 12 rings crowd the braid. The stripes and dots of the clues
alias into moiré on thin tubes, and the clues become noise instead of help.

Mitigations here:

- the cell size scales with the tube radius, so a clue spans the tube's width, not a fraction of a pixel;
- the shared SDF is antialiased; solid, stripes and dots were chosen as the three most distinct at small size;
- clues default to the system (only players who need them see them);
- the stills of hh-061 (three spirals) are the early warning, compared across runtimes.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, `HelixShading`, `InputMap`, docs, stills, ledger | shared edits, runs, ticks, commits |
| Agent A | `Progress`, `Tutorial`, `Feedback`, `Clues` | pure models |
| Agent B | four host test files and fixtures | host tests |
| Agent C | `Shaders`, `LitDrawing`, `GeometryDrawing`, two views | iOS |
| Agent D | `HarmonicHelixGuideTests.swift` | simulator tests and stills |

Agents draft in isolated copies. The lead installs, builds, retests, ticks and commits.

## Complexity Tracking

None.
