# Implementation Plan: R03-G03-07 — Prism Symphony: Onboarding, progression and accessibility

**Branch**: `r03-g03-07-onboarding-progression-and-accessib` (spec directory only; work on `main`) | **Date**:
2026-12-04 | **Spec**: [spec.md](spec.md)

## Summary

Prism Symphony gets its teaching, progression, feedback and clue layers. They are built on the shared pieces lifted at
R03-G02-07, and those are used unchanged. Three new game-independent pieces go to VisualCore, as the owner ruled on
2026-12-03.

- **VisualCoreParameters (pure, new):** `HueGlyphClue` maps a hue glyph to its clue: `HueGlyph` shape 0 … 3 becomes
  circle, triangle, square or diamond, and marks 1 … 3 become solid, stripes or dots. Its `root(_:)` variant uses the
  same shape crosshatched. It also provides the per-fragment rule (the step is round(wheel step) mod 12) and the CPU
  coverage twin. File `HueGlyphClue.swift`. VisualCoreParameters gains the dependency `VisualCoreMath`, which has no
  dependencies, so no cycle is formed.
- **VisualCoreRendering (GLSL, new):** `vc/hueclue.glsl` provides `vc_hueClueStep`, `vc_hueClueShape`,
  `vc_hueCluePattern` and `vc_hueClueSurface`. It is the GPU twin of `HueGlyphClue` over `vc_clueSurface`, and is
  listed in `ShaderBundleTests`.
- **VisualCoreUI (iOS, addition):** `GuidePanelView.note` is a second wrapping line beneath the shown text
  (identifier `<prefix>.guide.note`), used for a fixed notice such as the clue-fallback line. While it is nil the panel
  is unchanged, so Helix and Ripple are untouched.
- **Prism Core (pure):**
  - `PrismLevelRules` and the typealiases `PrismProgress` and `PrismLevelList`.
  - `PrismTutorial` (`prism-symphony-basics`, texts, idea cards, restore by replay).
  - `PrismGuideFeedback` (status sentences, and the three hint levels from `PrismSymphonySolver`).
- **Prism Scene (pure):**
  - `PrismClueSet`: the voice clue per hue step, the root clue per fixed-root ring, cell, darkening and antialias.
  - `PrismComfortMapping`: `RejectCue` to `GuideRefusalCue`, the beat held at 0 under Reduce Motion, and the fallback
    notice.
  - The clue overload of the CPU twin `PrismShading`.
  - The hue clauses in the R03-G03-06 accessibility values.
- **Prism iOS:**
  - `PrismSymphonyLevelListView` and `PrismSymphonyGuideView`, the shared views with the prefix "ps".
  - The clue uniforms and the `#include "vc/hueclue.glsl"` in `PrismSymphonyShaders`.
  - `setClues(_:)` and the Reduce Motion beat in `PrismSymphonyLitDrawing`.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency). GLSL ES 3.00 for the clue term: the existing varyings `v_uv` and
  `v_world`, five uniforms, and `#include "vc/hueclue.glsl"` (which includes `vc/clue3d.glsl`).
- **Dependencies:**
  - VisualCoreParameters gains `VisualCoreMath`, for `HueGlyph` and `HueStep`. VisualCoreParametersTests gains
    VisualCoreMath.
  - PrismSymphonyCore already has VisualCoreSimulation.
  - PrismSymphonyScene gains `VisualCoreExperience` (the shell's `AccessibilityChoice` and the comfort) if it lacks it;
    it already has VisualCoreParameters and VisualCoreMath.
  - PrismSymphonyCoreTests gains `resources: [.copy("Fixtures")]`.
- **Storage:** none. R03-G03-08 stores the progress.
- **Host testing:**
  - `swift test --package-path Packages/VisualCore --filter
    "HueGlyphClueTests|LevelProgressionTests|GuideComfortTests"`.
  - `swift test --package-path Packages/ExperiencesRound03 --filter
    "PrismSymphony(Progress|Feedback|Tutorial|Clues)Tests|RippleClockworkProgressTests|HarmonicHelix"`.
- **Simulator testing:** `scripts/xcodebuild_package.py` on `sim-27.2` and `sim-26.5`:
  - `--package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package` with `--only-testing
    PrismSymphonyExperienceTests/PrismSymphonyGuideTests`, plus the look parity and lit still suites;
  - `--package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package` with `--only-testing
    VisualCoreRenderingTests/HueClueParityTests`, `VisualCoreRenderingTests/ShaderBundleTests` and
    `VisualCoreUITests/GuidePanelNoteTests`.
- **Target platforms:** iOS 26+. The VisualCore pure modules, Core and Scene also build on the macOS host.
- **Performance goals:** a hint is one solve within the default budget, and the list is O(100). The clue term costs one
  rounding and one `vc_clueSurface` per voice and ring fragment. No device timing before ImplementationLock-100.
- **Constraints:**
  - Deterministic.
  - With clues off, frames stay bit-identical to R03-G03-05's (`u_clues` = 0 skips the term).
  - One writer per file.
  - Short tests: 100 hint runs, 6 sequences, and 3 + 1 stills per runtime.
- **Memory budget:** progress ≤ 16 KiB encoded (about 1.2 KiB at 100 solved), a list of 100 entries, views of at most
  100 buttons. No new GPU buffers or textures.
- **XcodeGen:** unchanged. The app links the experience only at X-R03-G03.
- **Device automation:** prepared but disabled. VoiceOver, the largest Dynamic Type and the tutorial feel are checked on
  D1–D3 after ImplementationLock-100.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources in shared packages and the experience package only |
| No ads, money rules (III) | pass: no ads, analytics or purchase code; entitlement untouched |
| Visuals are code (IV) | pass: clues are shared SDF shapes in GLSL; stills are renderer output |
| Reuse (XIII) | pass: progression, comfort and the views reused; hue-glyph clue, its GLSL and the panel note lifted |
| Truth separate from picture | pass: hints and progress read the rules and solver; nothing alters play state |
| Accessibility | pass: hue clues without colour, spoken hues, shell comfort, VoiceOver labels, 44-pt cells |
| Evidence (IX) | pass: host and both simulator runtimes; device items tagged |
| Implementation before devices (V) | pass |
| Short tests | pass |

**Re-check after design:** unchanged (pass). The VisualCore changes are additions: two new public types, one new GLSL
file, one new public property and one new dependency edge. No existing signature changes. They need the API baseline
update and the seven-step reference regression in two chunks.

## Project Structure

```text
Packages/VisualCore/
  Package.swift                                                    (lead) Parameters → Math; tests → Math
  Sources/VisualCoreParameters/HueGlyphClue.swift                  (agent A) glyph → clue, root, step rule, twin
  Tests/VisualCoreParametersTests/HueGlyphClueTests.swift          (agent B) mapping, injectivity, root, twin
Packages/VisualCoreRendering/
  Sources/VisualCoreRendering/GLSL/vc/hueclue.glsl                 (agent C) GPU twin
  Sources/VisualCoreUI/GuidePanelView.swift                        (lead) `note` line
  Tests/VisualCoreRenderingTests/HueClueParityTests.swift          (agent C) GL vs CPU within 2/255
  Tests/VisualCoreRenderingTests/ShaderBundleTests.swift           (lead) list vc/hueclue.glsl
  Tests/VisualCoreUITests/GuidePanelNoteTests.swift                (agent B) note label, identifier, nil unchanged
docs/api/…                                                         (lead) API baselines
Packages/ExperiencesRound03/
  Package.swift                                                    (lead) Scene dep; Core test resources
  PrismSymphony/Core/PrismSymphonyProgress.swift                   (agent D) PrismLevelRules + typealiases
  PrismSymphony/Core/PrismSymphonyTutorial.swift                   (agent D) PrismTutorial
  PrismSymphony/Core/PrismSymphonyFeedback.swift                   (agent D) PrismGuideFeedback, PrismHint
  PrismSymphony/CoreTests/PrismSymphonyProgressTests.swift         (agent E) rules, fixtures, refusals, digests
  PrismSymphony/CoreTests/PrismSymphonyTutorialTests.swift         (agent E) transcripts, cards, restore
  PrismSymphony/CoreTests/PrismSymphonyFeedbackTests.swift         (agent E) 5 sentences, 100-level hints
  PrismSymphony/CoreTests/Fixtures/progress-fixtures.json          (agent E) schema 1 fixtures
  PrismSymphony/Scene/PrismSymphonyClues.swift                     (agent F) clue set, comfort mapping, notice
  PrismSymphony/Scene/PrismShading.swift                           (lead) clue overload of the CPU twin
  PrismSymphony/Scene/PrismSymphonyInputMap.swift                  (lead) hue clauses in the values
  PrismSymphony/SceneTests/PrismSymphonyCluesTests.swift           (agent F) clue set, segments, twin, cues
  PrismSymphony/Experience/PrismSymphonyShaders.swift              (agent G) clue uniforms, include, setClue
  PrismSymphony/Experience/PrismSymphonyLitDrawing.swift           (agent G) setClues(_:), Reduce Motion beat
  PrismSymphony/Experience/PrismSymphonyGuideViews.swift           (agent G) level list and guide typealiases
  PrismSymphony/ExperienceTests/PrismSymphonyGuideTests.swift      (agent H) views, clue parity, stills, frames
docs/apps/prism-symphony/stills-guide/<runtime>/*.png + SHA256SUMS (lead) evidence
docs/apps/prism-symphony/package-manifest.json                     (lead) refreshed
```

## Architecture and data flow

```text
   VisualCoreMath            VisualCoreParameters                    VisualCoreRendering (GLSL)
  HueStep ─▶ HueGlyph ─▶ HueGlyphClue (shape, pattern, root) ◀═twin═▶ vc/hueclue.glsl ─▶ vc/clue3d.glsl
                                 │                                            ▲
                                 ▼                                            │ #include
  PrismSymphonyPlay.state ─▶ PrismClueSet (cell 0.12, dark 0.45, aa 0.08) ─▶ LitDrawing.setClues ─▶ ps_* programs
                     │                          PrismShading (clue overload, CPU twin)
                     ├─▶ PrismGuideFeedback.sentence(status) ────────────┐
                     └─▶ PrismGuideFeedback.hint(level, play, ladder) ───┼─▶ PrismSymphonyGuideView (GuidePanelView "ps")
  PrismTutorial (TutorialContract) ─ instruction / idea card ───────┘        └─ note: fallback notice
  PrismLevelRules ─▶ PrismProgress / PrismLevelList ─▶ PrismSymphonyLevelListView ─▶ open(id)
  GuideSettings + GuideSystemFlags + shell ─▶ GuideComfort ─▶ GuideCelebration, PrismComfortMapping (cue, beat)
```

**Call order on a check** (the caller, later the presenter):

1. `play.apply(.commit)`
2. `PrismGuideFeedback.sentence`
3. On a solve: `progress.recordSolve(id, unaided: !ladder.aided)` and `tutorial.apply(.solved(id))`
4. `GuideCelebration`
5. List refresh

On every accepted action, undo, redo or restart, `ladder.reset()` runs: the level goes back to 0 and the aided flag is
kept.

**Per-fragment clue** (clarification 1). The voice program reads `s = v_uv.x · 12`, then
`step = vc_hueClueStep(s)` = int(mod(floor(s + 0.5), 12)). The coverage is
`vc_clueSurface(v_world, n, u_clueCell, vc_hueClueShape(step), vc_hueCluePattern(step), u_clueAA)`. The ring program
uses its per-draw uniforms `u_clueShape` and `u_cluePattern`, where −1 means no clue. The lit colour is multiplied by
1 − `u_clueDark` · coverage · `u_clues` before clamp and encode. The CPU twin `PrismShading` applies the same factor
from `HueGlyphClue.coverage`.

## Context lifecycle

VisualCore, Core and Scene hold no GPU objects. The clue term adds uniforms only. Programs are rebuilt with the existing
lit programs, and the uniforms are rewritten on every part draw, as `u_highlight` is. The views own no GL objects. The
panel's note label belongs to the panel.

## Numeric stability

- The step rounding is floor(s + 0.5) on s = uv.x · 12 with uv.x = k ÷ 12 at vertices. An exact half (s = k + 0.5)
  occurs only at the mid-point of a prism's cross-over, which the opaque glass hides. The CPU twin uses the same
  floor(s + 0.5).
- Clue coverage is the shared SDF with antialias 0.08. Parity with the CPU twin is within 2/255.
- The darkening factor lies in 0.55 … 1 and is applied before clamp and encode.
- Hints, the opening rule and the progress are integer logic, and the solver is exact.
- The celebration curves are closed-form for t ≥ 0; a negative or non-finite t gives 1.
- Reduce Motion passes b = 0, so every time-dependent term is constant: two frames are bit-identical.

## Fail-closed paths

| Failure | Result |
|---|---|
| Progress decode refused | typed `LevelProgressError`; caller uses `PrismProgress.fresh`, records the reason code |
| Opening a locked or unknown level | typed `LevelOpenRefusal` and sentence; nothing changes |
| Solver throws or `undecided` | the fixed "No answer was found in time …" sentence; play unchanged |
| Witness needs more sets than moves left | the fixed not-enough-moves sentence; play unchanged |
| Clue program fails to compile | the lit drawing's existing fallback to unlit; with clues on, the panel note is shown |
| Glyph shape or marks out of range | none: `HueGlyph` refuses them at decode, so `HueGlyphClue(glyph:)` is total |
| Ring without a fixed root | `u_clueShape` = −1; no clue on that ring |
| Tutorial restore step out of range | refused by the decode (`tutorialStep`) |
| Helix or Ripple digest changes | their pinned progress tests fail; the change is not installed |

## Pre-mortem: Chromatic logic visual complexity

**The failure pictured:** in band 4, nine prisms, four rings and three voices crowd the frame. On a thin voice tube,
stripes and dots alias into moiré at the phone's portrait scale. The four shapes cannot be told apart across a tube
only 0.12 units wide. The opaque glass hides the clue where hues change, so a player cannot see which side of a prism
carries which hue.

**Mitigations here:**

- The cell is 2 × the tube radius, so each cell spans the tube's full width and the shape reads across it. Along the
  tube, every segment between two prisms carries several cells.
- Only two patterns appear on voices: stripes and dots, at the shared pattern scale. Crosshatch is kept for the roots,
  so a ring never reads as a voice.
- Prisms, links and the background carry no clue, so the patterns sit only where the hue lives.
- Every hue is also spoken in the values (clarification 4), so speech remains a channel independent of sight.
- Clues default to the system. The stills of ps-022, ps-041 and ps-061 are the early warning. A failing greyscale
  still blocks the gate, and the cell is not tuned by eye.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift` ×2, `GuidePanelView`, `ShaderBundleTests`, `PrismShading`, `InputMap`, docs | runs, commits |
| Agent A | `HueGlyphClue.swift` | shared glyph clue (first) |
| Agent B | `HueGlyphClueTests.swift`, `GuidePanelNoteTests.swift` | shared tests |
| Agent C | `vc/hueclue.glsl`, `HueClueParityTests.swift` | GPU twin and parity (after A) |
| Agent D | Prism `Progress`, `Tutorial`, `Feedback` | Prism pure models |
| Agent E | three Prism core test files and fixtures | Prism host tests |
| Agent F | `PrismSymphonyClues.swift`, `PrismSymphonyCluesTests.swift` | clue set and comfort (after A) |
| Agent G | `Shaders`, `LitDrawing`, `GuideViews` | iOS (after C and F) |
| Agent H | `PrismSymphonyGuideTests.swift` | simulator tests and stills |

The lead also owns the API baselines, stills and manifests. Agents draft in `scratchpad/r03-g03-07/<letter>/`.
They do not build or commit. The lead installs, builds, retests, ticks and commits.

## Complexity Tracking

None. The one structural change, the dependency edge VisualCoreParameters → VisualCoreMath, is recorded in research D1.
