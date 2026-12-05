# Implementation Plan: R03-G05-07 — Color Alchemy Spires: Onboarding, progression and accessibility

**Branch**: `r03-g05-07-onboarding-progression-and-accessib` (spec directory only; work on `main`) | **Date**:
2026-12-05 | **Spec**: [spec.md](spec.md)

## Summary

Color Alchemy Spires gets its teaching, progression, feedback, hue-clue and comfort layers. The shared pieces of
R03-G02-07, R03-G03-07 and R03-G04-07 are used unchanged (`LevelProgress`, `LevelList`, `HintLadder`,
`TutorialContract`, `GuideSettings`, `GuideComfort`, `GuideCelebration`, `GuidePanelView` with its note,
`LevelListView`, `HueGlyphClue` with `vc/hueclue.glsl`, the aspect-aware `SphereFraming`). One game-independent piece
goes to VisualCore (rule 13, owner ruling of 2026-12-03):

- **VisualCoreRendering (iOS, new):** `HueClueUniforms`, the writer of the per-fragment hue clue uniforms (`u_clues`,
  `u_clueCell`, `u_clueAA`, `u_clueDark`, and the optional root clue `u_clueShape`, `u_cluePattern`) that Prism
  Symphony holds privately as `PrismSymphonyShaders.setClue`. Spires is the second adopter, so the writer is lifted
  and Prism's `setClue` delegates to it (same writes, same order, same values, so Prism's frames are unchanged).

Game pieces:

- **Spires Core (pure):**
  - `SpireLevelRules` and the typealiases `SpireProgress` and `SpireLevelList`.
  - `SpireTutorial` (`color-alchemy-spires-basics`, texts, idea cards, restore by replay).
  - `SpireGuideFeedback` (status sentences, three hint levels from `ColorAlchemySpiresSolver`) and `SpireHint`.
- **Spires Scene (pure):**
  - `SpireClueSet`: the constants (cell 0.09, antialias 0.08, darkening 0.45) and the clue of a hue.
  - `SpireComfortMapping`: `SpireCue` to the shared refusal cue (clarification 2), the beat held under Reduce
    Motion, the fallback notice.
  - The clue overload of the CPU twin `SpireShading` (`clueCoverage:`).
  - The beam clause in the cell values of `ColorAlchemySpiresInputMap` (clarification 4).
- **Spires iOS:**
  - Clue variant programs in `ColorAlchemySpiresShaders`: the beam program with `#define CAS_CLUE` (class 7) and the
    beam highlight program with both defines (class 8); only the variants include `vc/hueclue.glsl` and declare the
    clue uniforms, so the preprocessed source of classes 0 … 6 is unchanged.
  - `setClues(_:)` and `setCelebration(factor:)` in `ColorAlchemySpiresLitDrawing`.
  - `ColorAlchemySpiresLevelListView` and `ColorAlchemySpiresGuideView`, the shared views with the prefix "cas".

The first view is already aspect-aware (R03-G05-06 interaction, `SphereFraming.authoredCamera(centre:radius:
aspect:)`); this feature proves it on all 100 levels at both phone aspects (SC-008) and changes nothing there unless
that test fails.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency). GLSL ES 3.00 for the clue term in the beam clue variants:
  the existing varying world position and normal, the hue the fragment already shades, and
  `#include "vc/hueclue.glsl"`.
- **Dependencies:**
  - VisualCoreRendering already depends on VisualCoreParameters (`HueGlyphClue`).
  - ColorAlchemySpiresCore needs nothing new: `LevelProgression` and `TutorialContract` are in VisualCoreSimulation,
    which it already has (checked at analyze).
  - ColorAlchemySpiresScene and its tests gain `VisualCoreExperience` (for `AccessibilityChoice`, `GuideComfort`) and
    `VisualCoreParameters` if not present.
  - ColorAlchemySpiresExperience already has `VisualCoreUI` (since R03-G05-06) for the shared views.
  - ColorAlchemySpiresCoreTests gains `resources: [.copy("Fixtures")]`.
- **Storage:** none. R03-G05-08 stores the progress.
- **Host testing:**
  - `swift test --package-path Packages/ExperiencesRound03 --filter "ColorAlchemySpires"` and the closing ci-local-b
    filter `"HarmonicHelix|PrismSymphony|RippleClockwork|HarmonicArchipelago"` (their progress pins).
- **Simulator testing:** `scripts/xcodebuild_package.py` on `sim-27.2` and `sim-26.5`:
  - `--package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package` with `--only-testing
    ColorAlchemySpiresExperienceTests/ColorAlchemySpiresGuideTests`, plus the Spires look parity, lit still and input
    suites (the clues-off frames and the input stills stay pinned);
  - the Prism look parity and guide suites once on `sim-27.2` after its writer delegates;
  - `--package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package` with `--only-testing
    VisualCoreRenderingTests/HueClueUniformsTests`.
- **Target platforms:** iOS 26+. Core and Scene also build on the macOS host.
- **Performance goals:** a hint is one solve within the default budget; the list is O(100); the cell clause is
  O(beams · cells). The clue term costs one `vc_hueClueSurface` per beam fragment while clues are on. No device timing
  before ImplementationLock-100.
- **Constraints:**
  - Deterministic.
  - With clues off, frames stay byte-identical to R03-G05-05's and R03-G05-06's (the base programs are untouched).
  - With a celebration factor of 1, `u_core` keeps its R03-G05-05 value.
  - One writer per file.
  - Short tests: 100 hint runs, 200 first views, 6 sequences, 3 + 1 + 1 stills per runtime.
- **Memory budget:** progress ≤ 16 KiB encoded (about 1.2 KiB at 100 solved), a list of 100 entries, views of at most
  100 buttons. Two more beam programs (compiled with the others); no new buffers, textures or meshes.
- **XcodeGen:** unchanged. The app links the experience only at X-R03-G05.
- **Device automation:** prepared but disabled. VoiceOver, the largest Dynamic Type and the tutorial feel are
  checked on D1–D3 after ImplementationLock-100.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources in shared packages and the experience package only |
| No ads, money rules (III) | pass: no ads, analytics or purchase code; entitlement untouched |
| Visuals are code (IV) | pass: clues are shared SDF glyphs in GLSL; stills are renderer output |
| Reuse (XIII) | pass: progression, comfort, views, hue glyph clues and framing reused; the hue clue writer lifted |
| Truth separate from picture | pass: hints and progress read the rules and solver; clues and views only portray |
| Accessibility | pass: hue glyphs without colour, spoken hues per cell, shell comfort, VoiceOver, 44-pt cells |
| Evidence (IX) | pass: host and both simulator runtimes; device items tagged |
| Implementation before devices (V) | pass |
| Short tests | pass |

**Re-check after design:** unchanged (pass). The VisualCore change is one new public type in VisualCoreRendering; no
existing signature changes. Prism keeps its internal `setClue` name and delegates. The change needs the API baseline
update and the seven-step reference regression in two chunks.

## Project Structure

```text
Packages/VisualCoreRendering/
  Sources/VisualCoreRendering/HueClueUniforms.swift                (agent A) names and the per-draw writer
  Tests/VisualCoreRenderingTests/HueClueUniformsTests.swift        (agent A) writes, order, root, fail-closed
docs/api/…                                                         (lead) API baselines
Packages/ExperiencesRound03/
  Package.swift                                                    (lead) deps; Core test resources
  PrismSymphony/Experience/PrismSymphonyShaders.swift              (lead) setClue delegates
  ColorAlchemySpires/Core/ColorAlchemySpiresProgress.swift         (agent B) rules + typealiases
  ColorAlchemySpires/Core/ColorAlchemySpiresTutorial.swift         (agent B) SpireTutorial
  ColorAlchemySpires/Core/ColorAlchemySpiresFeedback.swift         (agent B) SpireGuideFeedback, SpireHint
  ColorAlchemySpires/CoreTests/ColorAlchemySpiresProgressTests.swift  (agent C) rules, fixtures, refusals, digests
  ColorAlchemySpires/CoreTests/ColorAlchemySpiresTutorialTests.swift  (agent C) transcripts, cards, restore
  ColorAlchemySpires/CoreTests/ColorAlchemySpiresFeedbackTests.swift  (agent C) 5 sentences, 100-level hints
  ColorAlchemySpires/CoreTests/Fixtures/progress-fixtures.json     (agent C) schema 1 fixtures
  ColorAlchemySpires/Scene/ColorAlchemySpiresClues.swift           (agent D) clue set, comfort mapping, notice
  ColorAlchemySpires/Scene/SpireShading.swift                      (lead) clue overload of the CPU twin
  ColorAlchemySpires/Scene/ColorAlchemySpiresInputMap.swift        (lead) beam clause in cell values
  ColorAlchemySpires/SceneTests/ColorAlchemySpiresCluesTests.swift (agent D) clue set, twin, cues, notice
  ColorAlchemySpires/SceneTests/ColorAlchemySpiresFirstViewTests.swift (agent E) 200 views, pins, cell beam values
  ColorAlchemySpires/SceneTests/ColorAlchemySpiresInteractionTests.swift (lead) reference cell value gains the clause
  ColorAlchemySpires/Experience/ColorAlchemySpiresShaders.swift    (agent F) clue variants, uniforms, include
  ColorAlchemySpires/Experience/ColorAlchemySpiresLitDrawing.swift (agent F) setClues, setCelebration
  ColorAlchemySpires/Experience/ColorAlchemySpiresGuideViews.swift (agent F) level list and guide typealiases
  ColorAlchemySpires/ExperienceTests/ColorAlchemySpiresGuideTests.swift (agent G) views, parity, stills, frames
docs/apps/color-alchemy-spires/stills-guide/<runtime>/*.png + SHA256SUMS (lead) evidence
```

## Architecture and data flow

```text
  VisualCoreParameters                       VisualCoreRendering (iOS)
  HueGlyphClue (CPU) ◀════ twin ════▶ vc/hueclue.glsl     HueClueUniforms.write ◀── PrismSymphonyShaders.setClue
        ▲                                     ▲                    │
        │                                     │                    ▼
  SpireShading (clue overload)     beam clue variants 7, 8 ◀── ColorAlchemySpiresLitDrawing.setClues(on)
  ColorAlchemySpiresPlay.state ─────────────────────────────▶ LitDrawing (hues per beam, as R03-G05-05)
              │
              ├─▶ SpireGuideFeedback.sentence(for: status, level:, stacks:) ───┐
              └─▶ SpireGuideFeedback.hint(level:, play:, ladderLevel:) ────────┼─▶ ColorAlchemySpiresGuideView ("cas")
  SpireTutorial (TutorialContract) ─ instruction / idea card ──────────────────┘        └─ note: fallback notice
  SpireLevelRules ─▶ SpireProgress / SpireLevelList ─▶ ColorAlchemySpiresLevelListView ─▶ open(id)
  GuideSettings + GuideSystemFlags + shell ─▶ GuideComfort ─▶ GuideCelebration, SpireComfortMapping (cue, beat)
  ColorAlchemySpiresInputMap.cellValue ─▶ + "; beams: b enters hue x, leaves hue y" (field trace)
```

**Call order on a check** (the caller, later the presenter):

1. `play.apply(.commit(tick:))`
2. `SpireGuideFeedback.sentence(for: status, level:, stacks:)`
3. On a solve: `progress.recordSolve(id, unaided: !ladder.aided)` and `tutorial.apply(.solved(id))`
4. `GuideCelebration` (reduced under Reduce Flashing) into `LitDrawing.setCelebration(factor:)`
5. List refresh

On every accepted action, undo, redo or restart, `ladder.reset()` runs: the level goes back to 0 and the aided flag is
kept. An accepted place or lift also sends `.moved` to the tutorial.

**Per-fragment hue clue** (clarification 1). While clues are on, the lit drawing publishes every beam part in its clue
variant (class 7, or 8 while it is highlighted) and writes `HueClueUniforms.write(program, on: true, cell: 0.09,
antialias: 0.08, darkening: 0.45, root: nil)` per beam draw. The fragment takes the hue it already shades (segment hue
on the tube, `u_hues[0]` on the emitter, `u_target` on the receiver), computes `vc_hueClueSurface(world, n̂, u_clueCell,
float(hue), u_clueAA)` and multiplies the linear colour by 1 − u_clueDark · coverage before the fit and encode. With
clues off every beam stays in class 2 or 6, whose source is the R03-G05-06 source. Discs, stone, rock and tips carry no
clue (clarification 1). The CPU twin `SpireShading.linear(…, clueCoverage:)` applies the same factor, with the coverage
from `HueGlyphClue.coverage`.

**Celebration.** `setCelebration(factor:)` stores the factor (clamped 1 … 2, non-finite 1); the look uniforms of the
beam programs (2, 6, 7, 8) write `u_core` = `look.beamCore` × factor (plan A3). Factor 1 writes the unchanged value,
so stills stay byte-identical.

## Context lifecycle

Core and Scene hold no GPU objects. The two clue variants are compiled with the other programs at setup and dropped
with them at teardown, as the R03-G05-06 highlight variants are. `HueClueUniforms` holds no state. The views own no GL
objects. The panel's note label belongs to the panel.

## CPU renderer isolation

Gameplay truth (plays, solver, progress, hints, tutorial) is in Core and never imports a renderer. The clue set and
the comfort mapping are pure Scene code. Only the Experience target writes uniforms; a GL failure falls back to the
existing unlit picture and changes no truth.

## Numeric stability

- The hue fed to the clue is an integer 0 … 11 carried as a float; `vc_hueClueStep` rounds floor(s + 0.5) mod 12, so
  the step is exact. A non-finite value gives coverage 0 (fail closed), as in the twin.
- Clue coverage is the shared SDF with antialias 0.08. Parity with the CPU twin is within 2/255.
- The darkening factor lies in 0.55 … 1 and is applied before the fit and encode.
- Hints, the opening rule and the progress are integer logic, and the solver is exact.
- The celebration curves are closed-form for t ≥ 0; a negative or non-finite t gives 1. The factor is clamped to
  1 … 2 before it scales `u_core`.
- Reduce Motion passes beat 0, so every time-dependent term is constant: two frames are bit-identical.

## Fail-closed paths

| Failure | Result |
|---|---|
| Progress decode refused | typed `LevelProgressError`; caller uses `SpireProgress.fresh` and the reason code |
| Opening a locked or unknown level | typed `LevelOpenRefusal` and sentence; nothing changes |
| Solver throws or `undecided` | the fixed "No answer was found in time …" sentence; play unchanged |
| Witness needs more moves than are left | the fixed not-enough-moves sentence; play unchanged |
| Clue variant fails to compile | the lit drawing's existing fallback to unlit; with clues on, the panel note is shown |
| Clue cell not finite and positive | `HueClueUniforms` writes `u_clues` 0; no clue |
| Prism, Helix, Ripple or Archipelago digest changes | their pinned tests fail; the change is not installed |
| A first view misses the 22-point margin | the first-view test fails; an amendment decides the framing change |

## Pre-mortem: Chromatic logic visual complexity

**The failure pictured:** on cas-081 four rows of four spires carry eight beams crossing at two heights. The beam
tubes are thin (radius 0.045) and glow; a glyph cell of 0.09 on a tube seen from a portrait first view at about 4 r is
a few pixels; the pulsing emissive core and the glow bloom wash the darkening out exactly on the held beams; where a
row beam and a column beam cross, two glyph patterns overlap; and a segment between two spires is short, so a glyph
may not fit before the hue changes.

**Mitigations here:**

- The clue darkens the linear colour before the fit and the glow pass, so the darkened cells also emit less: the glyph
  survives the bloom as darker cells of the core.
- The cell spans the tube's diameter (2 × radius), the scale Prism Symphony's voice tubes proved readable; a segment
  between two cell centres is 1 world unit long, about 11 cells.
- Emitter and receiver spheres (radius 0.10) carry the source and target glyphs at more than twice the tube's size,
  so the comparison that decides a beam is made on the largest surfaces.
- Beams at different heights never touch, and crossing beams at one height cross through a spire, where the disc
  hides the crossing.
- Under Reduce Motion the pulse is held at beat 0, so the glyphs stand still.
- Every hue is also spoken per cell and per beam, so speech remains a channel independent of sight.
- The stills of cas-021, cas-061 and cas-081 are the early warning. A failing greyscale still blocks the gate, and the
  cell is not tuned by eye.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, Prism shaders, `SpireShading`, `InputMap`, interaction test helper, docs | commits |
| Agent A | `HueClueUniforms.swift`, `HueClueUniformsTests.swift` | shared writer (first) |
| Agent B | Spires `Progress`, `Tutorial`, `Feedback` | Spires pure models |
| Agent C | three Spires core test files and fixtures | Spires host tests |
| Agent D | `ColorAlchemySpiresClues.swift`, `ColorAlchemySpiresCluesTests.swift` | clue set and comfort |
| Agent E | `ColorAlchemySpiresFirstViewTests.swift` | 200 first views, pins, cell beam values |
| Agent F | `Shaders`, `LitDrawing`, `GuideViews` | iOS (after A and D) |
| Agent G | `ColorAlchemySpiresGuideTests.swift` | simulator tests and stills |

Agents draft in `scratchpad/g0507/<letter>/`. They do not build or commit. The lead installs, builds, retests, ticks
and commits.

## Analysis amendments (2026-12-05)

Checked against the source of `PrismSymphonyShaders.setClue`, `HarmonicArchipelagoTutorial`,
`HarmonicArchipelagoClues`, `GuideCelebration.cue`, `HueGlyphClue.coverage`, `ColorAlchemySpiresSolver`
(`solve`, `movesBetween`), `ColorAlchemySpiresShaders` (`u_core` in the look uniforms) and `Package.swift`.

- **A1 (tutorial event):** `SpireTutorial.event(for action:)` takes the action alone, as Prism's and Archipelago's:
  accepted places and lifts give `.moved`, every other action nil, and the caller reports a solving commit as
  `.solved(levelID)`. Contract and research D7 corrected.
- **A2 (packages):** the Scene target already links VisualCoreParameters; Scene, its tests and the experience tests
  gain VisualCoreExperience, the experience tests also VisualCoreSimulation (the progress digest). T-002 corrected.
- **A3 (celebration):** `u_core` is a per-program look uniform written by the look setter, not per draw; the
  celebration rewrites it on the beam programs 2, 6, 7 and 8 as `look.beamCore` × factor. Plan and T-015 corrected.
- **A4 (hint proof):** the witness lifts every plinth before it places, so applying one plinth's whole level-3 target
  can be refused `trayEmpty` while a needed disc still sits on another plinth. The 100-level proof follows the
  level-2 hint (the witness's first move, always applicable) and re-asks after each move, and checks separately that
  each level-3 hint equals the witness target of its plinth. SC-004 and T-010 corrected.
- **A5 (comfort names):** as in Archipelago, `refusalCue(_:)` may stay internal; `cue(_:comfort:)`, `beat`, `notice`
  and `fallbackNotice` are public.

## Complexity Tracking

None. The shared addition is a new type; no dependency edge is added to VisualCore.
