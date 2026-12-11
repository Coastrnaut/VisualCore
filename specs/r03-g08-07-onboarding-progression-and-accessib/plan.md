# Implementation Plan: R03-G08-07 — Phase Prism: Onboarding, progression and accessibility

**Branch**: `r03-g08-07-onboarding-progression-and-accessib` (spec directory only; work on `main`) | **Date**:
2026-12-11 | **Spec**: [spec.md](spec.md)

## Summary

Phase Prism gets its teaching, progression, feedback, packet and state clues and comfort layers. The shared pieces of
R03-G02-07 … R03-G07-07 are used unchanged (`LevelProgress` with `ideaCard` and `cardNotes`, `LevelList`,
`HintLadder`, `GuideHintRoute`, `TutorialContract` with `TutorialContractProgress.restored` and `instruction`,
`GuideSentences`, `GuideSettings`, `GuideComfort` with `heldBeat` and `clueNotice`, `GuideCelebration`,
`GuidePanelView` with its note, `LevelListView`, `SurfaceClue` with `vc/clue3d.glsl`, `SurfaceClueMark` with
`CluePattern.spokenName`, `SurfaceClueUniforms`, the aspect-aware `SphereFraming` and `SphereFramer`).

The round-three copy check over the seven earlier games' guide layers (research D2) finds one body Phase Prism would
otherwise copy for the third time: the spoken word of a clue shape, spelled as a switch in
`FountainClueSet.mark(_:)` (R03-G07-07) and as the array `ArchipelagoClueSet.bridgeShapeNames` (R03-G04-07), both
joined to the pattern word as "<shape>, <pattern>". It goes to VisualCoreParameters next to `SurfaceClueMark` (rule
13, owner ruling of 2026-12-03), and both earlier games delegate to it with every pin unchanged:

- **N1 `ClueShape.spokenName` and `SurfaceClueMark.init(shape:pattern:)`:** the words "circle", "square",
  "triangle", "diamond", "hexagon", "plus", "ring", "star", and a mark whose name is
  `shape.spokenName + ", " + pattern.spokenName` (for example "triangle, stripes").

Everything else the guide layer needs already delegates to shared code. The pointer words of a quarter-turn dial
(`PhasePrismInputMap.pointerWords`) have no earlier twin and stay in the game.

Game pieces:

- **Prism Core (pure):**
  - `PrismLevelRules` and the typealiases `PrismProgress` and `PrismLevelList`.
  - `PrismTutorial` (`phase-prism-basics`, texts, idea cards, restore by replay).
  - `PrismGuideFeedback` (status sentences, the out-of-moves rule, three hint levels on `GuideHintRoute` from
    `PhasePrismSolver`) with `PrismHint`, and `PrismRingShortfall` (the exact shortfall of a ring at a setting).
- **Prism Scene (pure):**
  - `PrismClueSet`: the constants (packet cell 0.10, ring cell 0.06, cage cell 0.05, antialias 0.08, darkening 0.45),
    the seven clues as `SurfaceClueMark`s, the packet clue of every packet and the clue state of every ring and cage at
    a setting.
  - `PrismComfortMapping`: `PrismCue` to the shared refusal cue (clarification 5), the beat held under Reduce Motion,
    the fallback notice.
  - The clue overload of the CPU twin `PrismShading` (`clueCoverage:`).
  - The shortfall clause in the ring values of `PhasePrismInputMap` (FR-009, clarification 2).
- **Prism iOS:**
  - Seven clue variant programs in `PhasePrismShaders` (`#define PRISM_CLUE`): cages 11, sources 12, rings 13,
    lights 14, and the clue-and-highlight variants cages 15, sources 16, rings 17 (lights have no highlight variant);
    only the variants include `vc/clue3d.glsl` and declare the clue uniforms, so the preprocessed source of classes
    0 … 10 is unchanged.
  - `setClues(_:)` and `setCelebration(factor:)` in `PhasePrismLitDrawing`.
  - `PhasePrismLevelListView` and `PhasePrismGuideView`, the shared views with the prefix "pp".

The first view is already aspect-aware (R03-G08-06 interaction, `SphereFramer` on `SphereFraming.authoredCamera(centre:
radius:aspect:)`); this feature proves it on all 100 levels at both phone aspects (SC-008) and changes nothing there
unless that test fails.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency). GLSL ES 3.00 for the clue term in the seven clue variants: the
  existing varying world position (`v_world`) and normal, the part code the fragment already decodes, and
  `#include "vc/clue3d.glsl"`.
- **Dependencies:**
  - VisualCoreParameters gains one file (N1, an extension next to `SurfaceClueMark`); no new dependency edge.
  - PhasePrismCore gains `VisualCoreScenes` (`SceneAnnouncements` numbers, as Bessel Fountain's Core does since
    R03-G07-07 amendment 5) only if the sentences need its formatter; `LevelProgression`, `TutorialContract`,
    `GuideSentences` and `GuideHintRoute` are in VisualCoreSimulation, which it already has. Its tests gain
    `resources: [.copy("Fixtures")]`.
  - PhasePrismScene gains `VisualCoreExperience` (`GuideComfort`, `GuideRefusalCue`, `GuideCuePresentation`) and
    `VisualCoreSimulation` (`GuideSentences.clueNotice`); its tests the same. It already has `VisualCoreParameters`.
  - PhasePrismExperience already has `VisualCoreUI` and `VisualCoreRendering` (`SurfaceClueUniforms`); it and its tests
    gain `VisualCoreExperience` and `VisualCoreSimulation` (the guide views' types).
- **Storage:** none. R03-G08-08 stores the progress.
- **Host testing:**
  - `swift test --package-path Packages/VisualCore --filter "SurfaceClueMark"`.
  - `swift test --package-path Packages/ExperiencesRound03 --filter "PhasePrism"` (split by bundle as the R03-G08-06
    runs were) and the adopter chunk `"BesselFountainClues|HarmonicArchipelago"` (their clue names unchanged after N1).
- **Simulator testing:** `scripts/xcodebuild_package.py` on `sim-27.2` and `sim-26.5`:
  - `--package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package` with `--only-testing
    PhasePrismExperienceTests/PhasePrismGuideTests`, plus the Prism look parity, lit still and input suites (the
    clues-off frames and the input stills stay pinned).
- **Target platforms:** iOS 26+. Core and Scene also build on the macOS host.
- **Performance goals:** a hint is one solve within the default budget (at most 1,000,000 settings); the list is
  O(100); a ring's shortfall is O(1) from its record. The clue term costs one `vc_clueSurface` per clued fragment while
  clues are on. No device timing before ImplementationLock-100.
- **Constraints:**
  - Deterministic.
  - With clues off, frames stay byte-identical to R03-G08-05's and R03-G08-06's (the base programs are untouched).
  - With a celebration factor of 1, the glow uniforms keep their R03-G08-05 values.
  - One writer per file.
  - Short tests: 100 hint runs, 200 first views, 6 sequences, 3 + 1 + 1 stills per runtime.
- **Memory budget:** progress ≤ 16 KiB encoded (about 1.2 KiB at 100 solved), a list of 100 entries, views of at most
  100 buttons, 4 more uniform floats per clued draw (on, cell, shape, pattern). Seven more programs (compiled when first
  used); no new buffers, textures or meshes.
- **XcodeGen:** unchanged. The app links the experience only at X-R03-G08.
- **Device automation:** prepared but disabled. VoiceOver, the largest Dynamic Type and the tutorial feel are checked
  on D1–D3 after ImplementationLock-100.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources in shared packages and the experience package only |
| No ads, money rules (III) | pass: no ads, analytics or purchase code; entitlement untouched |
| Visuals are code (IV) | pass: clues are shared SDF glyphs in GLSL; stills are renderer output |
| Reuse (XIII) | pass: progression, tutorial, hint route, sentences, comfort, views, clues, framing reused; N1 lifted |
| Truth separate from picture | pass: hints and progress read the rules and solver; clues and views only portray |
| Accessibility | pass: packet and state glyphs, spoken shortfalls, shell comfort, VoiceOver, 44-pt cells |
| Evidence (IX) | pass: host and both simulator runtimes; device items tagged |
| Implementation before devices (V) | pass |
| Short tests | pass |

**Re-check after design:** unchanged (pass). The VisualCore change is one additive property and one additive
initialiser in VisualCoreParameters; no existing signature changes. It needs `///` docs, the API baseline update and
the seven-step reference regression in two chunks; the two adopters' package manifests are rewritten.

## Project Structure

```text
Packages/VisualCore/
  Sources/VisualCoreParameters/ClueShapeWords.swift                    (agent A) N1
  Tests/VisualCoreParametersTests/ClueShapeWordsTests.swift            (agent A) words, mark names, distinctness
docs/api/visualcore-public-api.txt                                     (lead) API baseline
Packages/ExperiencesRound03/
  Package.swift                                                        (lead) deps; Core test resources
  BesselFountain/Scene/BesselFountainClues.swift                       (agent H) mark body delegates to N1
  HarmonicArchipelago/Scene/HarmonicArchipelagoClues.swift             (agent H) bridge names delegate to N1
  PhasePrism/Core/PhasePrismProgress.swift                             (agent B) rules + typealiases
  PhasePrism/Core/PhasePrismTutorial.swift                             (agent B) PrismTutorial
  PhasePrism/Core/PhasePrismFeedback.swift                             (agent B) shortfall, feedback, hint
  PhasePrism/CoreTests/PhasePrismProgressTests.swift                   (agent C) rules, fixtures, refusals, digests
  PhasePrism/CoreTests/PhasePrismTutorialTests.swift                   (agent C) transcripts, cards, restore
  PhasePrism/CoreTests/PhasePrismFeedbackTests.swift                   (agent C) 5 sentences, shortfall, 100-level hints
  PhasePrism/CoreTests/Fixtures/progress-fixtures.json                 (agent C) schema 1 fixtures
  PhasePrism/Scene/PhasePrismClues.swift                               (agent D) clue set, comfort, notice
  PhasePrism/Scene/PrismShading.swift                                  (lead) clue overload of the CPU twin
  PhasePrism/Scene/PhasePrismInputMap.swift                            (lead) shortfall clause in ring values
  PhasePrism/SceneTests/PhasePrismCluesTests.swift                     (agent D) clue set, twin, cues, notice
  PhasePrism/SceneTests/PhasePrismFirstViewTests.swift                 (agent E) 200 views, pins, ring values
  PhasePrism/Experience/PhasePrismShaders.swift                        (agent F) clue variants, uniforms, include
  PhasePrism/Experience/PhasePrismLitDrawing.swift                     (agent F) setClues, setCelebration
  PhasePrism/Experience/PhasePrismGuideViews.swift                     (agent F) level list and guide typealiases
  PhasePrism/ExperienceTests/PhasePrismGuideTests.swift                (agent G) views, parity, stills, frames
docs/apps/phase-prism/stills-guide/<runtime>/*.png + SHA256SUMS        (lead) evidence
```

## Architecture and data flow

```text
  VisualCoreParameters: ClueShape.spokenName, SurfaceClueMark(shape:pattern:) (N1) ◀── PrismClueSet,
                        FountainClueSet.mark, ArchipelagoClueSet (delegating)
  VisualCoreParameters                        VisualCoreRendering (iOS)
  SurfaceClue (CPU) ◀════ twin ════▶ vc/clue3d.glsl     SurfaceClueUniforms.write (on, shape, pattern, cell) per draw
        ▲                                   ▲                    │
        │                                   │                    ▼
  PrismShading (clue overload)      clue variants 11 … 17 ◀── PhasePrismLitDrawing.setClues(on)
  PhasePrismPlay.state ─▶ PhasePrismScene snapshot ─▶ PrismStateUniforms (u_rings, u_cages, u_intensity, as R03-G08-05)
              │
              ├─▶ PrismGuideFeedback.sentence(for: play, level:) ────────────┐
              └─▶ PrismGuideFeedback.hint(level:, play:, ladderLevel:) ──────┼─▶ PhasePrismGuideView ("pp")
  PrismTutorial (TutorialContract) ─ instruction / idea card ────────────────┘      └─ note: fallback notice
  PrismLevelRules ─▶ PrismProgress / PrismLevelList ─▶ PhasePrismLevelListView ─▶ open(id)
  GuideSettings + GuideSystemFlags + shell ─▶ GuideComfort ─▶ GuideCelebration, PrismComfortMapping (cue, beat)
  PhasePrismInputMap.ringHint = "Short by m of 4^k." (the ring element's hint)
```

**Call order on a check** (the caller, later the presenter):

1. `play.apply(.commit(tick:))`
2. `PrismGuideFeedback.sentence(for: play, level:)` (the out-of-moves rule first, clarification 2)
3. On a solve: `progress.recordSolve(id, unaided: !ladder.aided)` and `tutorial.apply(.solved(id))`
4. `GuideCelebration` (reduced under Reduce Flashing) into `LitDrawing.setCelebration(factor:)`
5. List refresh

On every accepted action, undo, redo or restart, `ladder.reset()` runs: the level goes back to 0 and the aided flag is
kept. An accepted turn also sends `.moved` to the tutorial.

**Hint route.** `GuideHintRoute.route(ladderLevel:ended:movesLeft:cost:solve:)` with cost `witness.moveCount` and
moves left `level.budget − movesSpent`; `.witness(w, level:)` maps to the three Prism levels from the witness's first
move (clarification 3).

**Per-fragment clue** (clarifications 1 and 2). While clues are on, the lit drawing publishes the cages, sources, rings
and lights parts in their clue variants (11 … 14, or 15 … 17 for a highlighted cages, sources or rings part) and writes
`SurfaceClueUniforms.write(program, shape:, pattern:, cell:)` per draw:

- a source or light draw (one packet per draw) writes its packet's shape and pattern and cell 0.10; in a source part
  only the emitter (code 0) carries the clue, the harmonic marks and collar (codes 1, 2) get coverage 0;
- a rings draw writes cell 0.06; its variant ignores `u_clueShape` and `u_cluePattern` and takes diamond solid while
  `u_rings[r]` is 1, diamond stripes otherwise;
- a cages draw writes cell 0.05; its variant takes plus crosshatch while `u_cages[t]` is 1, plus dots otherwise.

The fragment computes `vc_clueSurface(v_world, n̂, u_clueCell, shape, pattern, 0.08)` and multiplies the linear colour
by 1 − 0.45 · coverage after the class cap, before the fit and encode (the Archipelago, Locksmith and Fountain order).
Code 0 of a ring, cage or light (an uncoded vertex) gets coverage 0. With clues off every part stays in its R03-G08-05
or R03-G08-06 class. The CPU twin `PrismShading.linear(…, clueCoverage:)` applies the same factor, with the coverage
from `SurfaceClue.coverage`.

**Celebration.** `setCelebration(factor:)` stores the factor (clamped 1 … 2, non-finite 1) and scales the solved gain
and the ring core the look uniforms write; factor 1 writes the unchanged values, so stills stay byte-identical. The
exact uniforms are confirmed against `setLookUniforms` at implement (as R03-G07-07 amendment 7 found for Fountain).

## Context lifecycle

Core and Scene hold no GPU objects. The seven clue variants are built through the shared part drawing the first time a
part is published in them and dropped with the other programs at teardown, as the R03-G08-06 highlight variants are.
`SurfaceClueUniforms` holds no GL state. The views own no GL objects. The panel's note label belongs to the panel.

## CPU renderer isolation

Gameplay truth (plays, solver, progress, hints, tutorial, shortfalls) is in Core and never imports a renderer. The clue
set and the comfort mapping are pure Scene code. Only the Experience target writes uniforms; a GL failure falls back
to the existing flat picture and changes no truth.

## Numeric stability

- The shortfall is integer logic: 4^k − n with n the record's numerator and k ≤ 8 (4^8 = 65,536).
- `u_rings` and `u_cages` entries are the exact floats 0 and 1 of R03-G08-05; the variants test `> 0.5`.
- Packet shape and pattern are written as the shared integer codes by `SurfaceClueUniforms`; any value outside the
  enums gives coverage 0 in `vc/clue3d.glsl` (fail closed).
- Codes are decoded with the R03-G08-05 rounding; code 0 never reads the arrays.
- Clue coverage is the shared SDF with antialias 0.08. Parity with the CPU twin is within 2/255.
- The darkening factor lies in 0.55 … 1 and is applied after the class cap, before the fit and encode; darkening only
  lowers luminance, so every cap still holds. The uncapped bead and ringFull classes are darkened as well, so a dark
  cell also glows less and survives the bloom.
- Hints, the opening rule and the progress are integer logic, and the solver is exact.
- The celebration factor is clamped to 1 … 2 before it scales.
- Reduce Motion passes beat 0, so every time-dependent term is constant: two frames are bit-identical.

## Fail-closed paths

| Failure | Result |
|---|---|
| Progress decode refused | typed `LevelProgressError`; caller uses `PrismProgress.fresh` and the reason code |
| Opening a locked or unknown level | typed `LevelOpenRefusal` and sentence; nothing changes |
| Solver throws or `undecided` | the shared "No answer was found in time …" sentence; play unchanged |
| Witness needs more turns than are left | the shared not-enough-moves sentence; play unchanged |
| Clue variant fails to compile | the lit drawing's fallback; with clues on, the panel note is shown |
| Clue cell not finite and positive | `SurfaceClueUniforms` writes `u_clueOn` 0; no clue |
| An adopter's clue name changes | its pinned tests fail; the delegation is not installed |
| A first view misses the 22-point margin | the first-view test fails; an amendment decides the framing change |

## Pre-mortem: Wave mathematics visual complexity

**The failure pictured:** on pp-082 three packets share a 5-lane, 6-layer crystal; a light bead at 1 of 4,096 is a
sphere of radius 0.05, about 5 points on a portrait phone, and three packets' beads can sit on the same facet, the
front one hiding the others; a full ring blooms gold over its glyph; the shimmer travels down the lanes behind the
glyphs; and a cage bar seen end-on shows a 0.05-wide disc.

**Mitigations here:**

- The clue darkens the linear colour before the glow pass, so the darkened cells also emit less: the glyph survives
  the bloom as darker cells of the core.
- Packet clues differ in shape and pattern both (circle solid, triangle stripes, square dots), so even a partial glyph
  shows its pattern; the emitter (radius 0.10) carries a whole glyph, so every packet is identified at its source.
- A ring cell equals the band's height and a cage cell the bar's diameter, so one glyph row runs round every ring and
  along every bar; the ring and cage states differ in pattern (solid / stripes, dots / crosshatch).
- Under Reduce Motion the shimmer is held at beat 0, so nothing behind the glyphs moves.
- Every packet, ring and cage state is also spoken per element and in the status sentence, so speech remains a channel
  independent of sight.
- The stills of pp-021, pp-061 and pp-082 are the early warning. A failing greyscale still blocks the gate, and the
  cells are not tuned by eye.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, `PrismShading`, `InputMap`, docs, baselines, manifests | commits |
| Agent A | N1 source and tests | shared lift (first) |
| Agent H | Fountain and Archipelago `Clues` | delegate to N1 (after A) |
| Agent B | Prism `Progress`, `Tutorial`, `Feedback` | Prism pure models |
| Agent C | three Prism core test files and fixtures | Prism host tests |
| Agent D | `PhasePrismClues.swift`, `PhasePrismCluesTests.swift` | clue set and comfort (after A) |
| Agent E | `PhasePrismFirstViewTests.swift` | 200 first views, pins, ring values |
| Agent F | `Shaders`, `LitDrawing`, `GuideViews` | iOS (after D) |
| Agent G | `PhasePrismGuideTests.swift` | simulator tests and stills |

Agents draft in `scratchpad/g0807/<letter>/`. They do not build or commit. The lead installs, builds, retests, ticks
and commits.

## Complexity Tracking

None. The shared addition is one property and one initialiser; no dependency edge is added to VisualCore.

## Amendments (analyze, 2026-12-11)

Checked read-only against VisualCoreParameters (`ClueShape` in CodedState.swift, `CluePattern.spokenName`,
`SurfaceClueMark(shape:pattern:name:)`), VisualCoreSimulation (LevelProgression, GuideSentences, GuideHintRoute,
TutorialContract with `TutorialEvent`), VisualCoreScenes (`ObjectControl` with `hint`), the ExperiencesRound03
manifest, Phase Prism's sources and tests, and the two adopters' clue files.

- **A1 (blocker, fixed).** The R03-G08-06 interaction suite (`PhasePrismInteractionTests`, near line 2596) requires
  `ringValue(...)` to contain each ring element's value, and `PhasePrismInputTests` builds the expected element value
  from `ringValue`. Appending the shortfall to the element value would break both sealed suites. The shortfall is now
  the ring element's `ObjectControl.hint` (`ringHint`, "Short by m of 4^k."), shown by `SceneAccessibility` as the
  accessibility hint; values and readings are unchanged. FR-009, US4 scenario 4, counterexample 3, research D11, the
  contract, CHK017 and T-016/T-019 now say so.
- **A2.** `check_package_manifest.py` knows r03-g01 … r03-g07, so both adopters (Harmonic Archipelago r03-g04 and
  Bessel Fountain r03-g07) have manifests to rewrite; Phase Prism (r03-g08) has none yet. T-006 and T-028 corrected.
- **A3.** `PhasePrismLookParityTests` pins 38 parity cases; the clue parity goes in `PhasePrismGuideTests`, so neither
  it nor `PhasePrismInputTests` is edited. The tasks' ownership list corrected.
- **A4.** `TutorialEvent`, `LevelProgress` and `GuideHintRoute` live in VisualCoreSimulation, which PhasePrismCore
  already links; T-002 adds VisualCoreScenes to Core only if a model needs `SceneAnnouncements` (Prism's intensities
  are fractions, so it is expected not to).
- **A5.** The progress fixture's malformed error names follow `LevelProgressError` (`schema`, `unknownLevel`,
  `duplicate`, `unaidedNotSolved`, `tutorialStep`); data-model.md corrected before the tasks commit.
- **A6.** pp-001 has one adjustable chamber and a one-harmonic packet, so the tutorial transcript's refusal is a
  harmonic turn (`harmonicLocked`), not a fixed chamber; the 8-of-16 examples are taken at pp-001's catalog contrast
  setting (one turn past the target, `beadDim:0,2,0,8/16`), not at its start. T-007, T-012 and T-019 corrected.

Stale assumptions to verify at implementation: the R03-G08-06 pinned interaction digest does not hash control hints
(checked: no test reads `hint`); the Archipelago bridge names equal `spokenName` words for its five shapes (circle,
triangle, square, diamond, star).

## Amendments (implement, 2026-12-11)

- **I1 (corrects A3).** `PhasePrismLookParityTests` asserts `programOrder` holds exactly the classes 0 … 10. The
  seven clue variants are appended to it, so the lead edits that one assertion to 0 … 17 (18 classes), as R03-G07-07
  did for Bessel Fountain; every other assertion of the suite is unchanged.
- **I2.** `setCelebration(factor:)` scales the bead's solved gain (`u_bead.z`) and the ring core (`u_core.x`), the
  two light-glow terms of R03-G08-05; at factor 1 both uniforms keep their R03-G08-05 bits.
- **I3.** The pointer words live once, in Core (`PrismGuideFeedback.pointerWords`), which the hints use;
  `PhasePrismInputMap.pointerWords` now forwards to it (readings unchanged).
- **I4.** The progress fixture keeps Bessel Fountain's key `progresses` for the valid progresses (data-model.md said
  `valid`); data-model.md corrected.
