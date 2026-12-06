# Implementation Plan: R03-G07-07 — Bessel Fountain: Onboarding, progression and accessibility

**Branch**: `r03-g07-07-onboarding-progression-and-accessib` (spec directory only; work on `main`) | **Date**:
2026-12-06 | **Spec**: [spec.md](spec.md)

## Summary

Bessel Fountain gets its teaching, progression, feedback, state-clue and comfort layers. The shared pieces of
R03-G02-07 … R03-G06-07 are used unchanged (`LevelProgress` with `ideaCard` and `cardNotes`, `LevelList`,
`HintLadder`, `GuideHintRoute`, `TutorialContract` with `TutorialContractProgress.restored` and `instruction`,
`GuideSentences`, `GuideSettings`, `GuideComfort` with `heldBeat` and `clueNotice`, `GuideCelebration`,
`GuidePanelView` with its note, `LevelListView`, `SurfaceClue` with `vc/clue3d.glsl`, `SurfaceClueUniforms`, the
aspect-aware `SphereFraming` and `SphereFramer`).

The round-three copy check over the six earlier games' guide layers (Progress, Tutorial, Feedback, Clues, GuideViews;
research D2) finds one body Bessel Fountain would otherwise copy for the fourth time: the value type of a surface
clue — a `ClueShape`, a `CluePattern` and the spoken name — declared field for field, with the same initialiser, as
`HelixClue`, `ClockClue` and `ArchipelagoClue`. It goes to VisualCoreParameters next to `SurfaceClue` (rule 13, owner
ruling of 2026-12-03), and the three earlier games keep their type names as typealiases with every pin unchanged:

- **L1 `SurfaceClueMark`:** `shape`, `pattern`, `name`, `init(shape:pattern:name:)`, `Sendable`, `Equatable`; plus
  `CluePattern.spokenName` ("solid", "stripes", "dots", "crosshatch"), the pattern word Harmonic Archipelago spells in
  the internal `ArchipelagoClueSet.patternName` and Bessel Fountain needs for its clue names.

Everything else the guide layer needs already delegates to shared code (the comfort mappings are one-line calls of
`GuideCelebration.cue`, `heldBeat` and `GuideSentences.clueNotice`; the hint dispatch is `GuideHintRoute`; the card
notes are `LevelProgress.cardNotes`). The window direction of a crown (below, inside or above its window) has no
earlier round-three twin and stays in the game until a second game needs it.

Game pieces:

- **Fountain Core (pure):**
  - `FountainLevelRules` and the typealiases `FountainProgress` and `FountainLevelList`.
  - `FountainTutorial` (`bessel-fountain-basics`, texts, idea cards, restore by replay).
  - `FountainCrownSide` (reached, below by d, above by d) from the judgement, and `FountainGuideFeedback` (status
    sentences, three hint levels on `GuideHintRoute` from `BesselFountainSolver`) with `FountainHint`.
- **Fountain Scene (pure):**
  - `FountainClueSet`: the constants (crown cell 0.10, slab cell 0.15, antialias 0.08, darkening 0.45), the five state
    clues as `SurfaceClueMark`s, the clue state of every crown and slab at a setting, and `FountainClueUniforms` (the
    17 crown-side codes the clue variants read).
  - `FountainComfortMapping`: `FountainCue` to the shared refusal cue and the pump-readout target (FR-010,
    clarification 5), the beat held under Reduce Motion, the fallback notice.
  - The clue overload of the CPU twin `FountainShading` (`clueCoverage:`).
  - The direction clause in the crown values of `BesselFountainInputMap` (FR-009, clarification 2).
- **Fountain iOS:**
  - Four clue variant programs in `BesselFountainShaders` (`#define FOUNTAIN_CLUE`): crowns 10, lids 11, crowns
    highlight 12, lids highlight 13; only the variants include `vc/clue3d.glsl` and declare the clue uniforms, so the
    preprocessed source of classes 0 … 9 is unchanged.
  - `setClues(_:)` and `setCelebration(factor:)` in `BesselFountainLitDrawing`.
  - `BesselFountainLevelListView` and `BesselFountainGuideView`, the shared views with the prefix "bf".

The first view is already aspect-aware (R03-G07-06 interaction, `SphereFramer` on `SphereFraming.authoredCamera(centre:
radius:aspect:)`); this feature proves it on all 100 levels at both phone aspects (SC-008) and changes nothing there
unless that test fails.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency). GLSL ES 3.00 for the clue term in the four clue variants: the
  existing varying world position and normal, the part code the fragment already decodes, and
  `#include "vc/clue3d.glsl"`.
- **Dependencies:**
  - VisualCoreParameters gains one file (L1); no new dependency edge.
  - BesselFountainCore needs nothing new: `LevelProgression`, `TutorialContract`, `GuideSentences` and
    `GuideHintRoute` are in VisualCoreSimulation, which it already has.
  - BesselFountainScene gains `VisualCoreExperience` (`GuideComfort`, `GuideRefusalCue`, `GuideCuePresentation`) and
    `VisualCoreSimulation` (`GuideSentences.clueNotice` behind `FountainComfortMapping.notice`); its tests gain
    `VisualCoreExperience` and `VisualCoreSimulation`. BesselFountainScene already has `VisualCoreParameters`
    (`SurfaceClue`, the new `SurfaceClueMark`).
  - BesselFountainExperience already has `VisualCoreUI` (since R03-G07-06) and `VisualCoreRendering`
    (`SurfaceClueUniforms`); it and its tests gain `VisualCoreExperience` and `VisualCoreSimulation` (the guide views'
    types).
  - BesselFountainCoreTests gains `resources: [.copy("Fixtures")]`.
- **Storage:** none. R03-G07-08 stores the progress.
- **Host testing:**
  - `swift test --package-path Packages/VisualCore --filter "SurfaceClueMark"`.
  - `swift test --package-path Packages/ExperiencesRound03 --filter "BesselFountain"` (split by bundle as the
    R03-G07-06 runs were) and the adopter chunk `"HarmonicHelix|RippleClockwork|HarmonicArchipelago"` (their clue
    pins unchanged after L1).
- **Simulator testing:** `scripts/xcodebuild_package.py` on `sim-27.2` and `sim-26.5`:
  - `--package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package` with `--only-testing
    BesselFountainExperienceTests/BesselFountainGuideTests`, plus the Fountain look parity, lit still and input suites
    (the clues-off frames and the input stills stay pinned).
- **Target platforms:** iOS 26+. Core and Scene also build on the macOS host.
- **Performance goals:** a hint is one solve within the default budget; the list is O(100); a crown's direction is
  O(1) from the judgement. The clue term costs one `vc_clueSurface` per crown or slab fragment while clues are on. No
  device timing before ImplementationLock-100.
- **Constraints:**
  - Deterministic.
  - With clues off, frames stay byte-identical to R03-G07-05's and R03-G07-06's (the base programs are untouched).
  - With a celebration factor of 1, `u_core` keeps its R03-G07-05 value.
  - One writer per file.
  - Short tests: 100 hint runs, 200 first views, 6 sequences, 3 + 1 + 1 stills per runtime.
- **Memory budget:** progress ≤ 16 KiB encoded (about 1.2 KiB at 100 solved), a list of 100 entries, views of at most
  100 buttons, 17 more floats per crowns draw. Four more programs (compiled when first used); no new buffers,
  textures or meshes.
- **XcodeGen:** unchanged. The app links the experience only at X-R03-G07.
- **Device automation:** prepared but disabled. VoiceOver, the largest Dynamic Type and the tutorial feel are checked
  on D1–D3 after ImplementationLock-100.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources in shared packages and the experience package only |
| No ads, money rules (III) | pass: no ads, analytics or purchase code; entitlement untouched |
| Visuals are code (IV) | pass: clues are shared SDF glyphs in GLSL; stills are renderer output |
| Reuse (XIII) | pass: progression, tutorial, hint route, sentences, comfort, views, clues, framing reused; L1 lifted |
| Truth separate from picture | pass: hints and progress read the rules and solver; clues and views only portray |
| Accessibility | pass: state glyphs without colour, spoken crown directions, shell comfort, VoiceOver, 44-pt cells |
| Evidence (IX) | pass: host and both simulator runtimes; device items tagged |
| Implementation before devices (V) | pass |
| Short tests | pass |

**Re-check after design:** unchanged (pass). The VisualCore change is one additive public type and one additive
property in VisualCoreParameters; no existing signature changes. It needs `///` docs, the API baseline update and the
seven-step reference regression in two chunks; the three adopters' package manifests are rewritten.

## Project Structure

```text
Packages/VisualCore/
  Sources/VisualCoreParameters/SurfaceClueMark.swift                   (agent A) L1
  Tests/VisualCoreParametersTests/SurfaceClueMarkTests.swift           (agent A) fields, equality, pattern words
docs/api/visualcore-public-api.txt                                     (lead) API baseline
Packages/ExperiencesRound03/
  Package.swift                                                        (lead) deps; Core test resources
  {HarmonicHelix,RippleClockwork,HarmonicArchipelago}/Scene/*Clues.swift  (agent H) typealiases to L1
  BesselFountain/Core/BesselFountainProgress.swift                     (agent B) rules + typealiases
  BesselFountain/Core/BesselFountainTutorial.swift                     (agent B) FountainTutorial
  BesselFountain/Core/BesselFountainFeedback.swift                     (agent B) FountainCrownSide, feedback, hint
  BesselFountain/CoreTests/BesselFountainProgressTests.swift           (agent C) rules, fixtures, refusals, digests
  BesselFountain/CoreTests/BesselFountainTutorialTests.swift           (agent C) transcripts, cards, restore
  BesselFountain/CoreTests/BesselFountainFeedbackTests.swift           (agent C) 6 sentences, sides, 100-level hints
  BesselFountain/CoreTests/Fixtures/progress-fixtures.json             (agent C) schema 1 fixtures
  BesselFountain/Scene/BesselFountainClues.swift                       (agent D) clue set, uniforms, comfort, notice
  BesselFountain/Scene/FountainShading.swift                           (lead) clue overload of the CPU twin
  BesselFountain/Scene/BesselFountainInputMap.swift                    (lead) direction clause in crown values
  BesselFountain/SceneTests/BesselFountainCluesTests.swift             (agent D) clue set, twin, cues, notice
  BesselFountain/SceneTests/BesselFountainFirstViewTests.swift         (agent E) 200 views, pins, crown values
  BesselFountain/Experience/BesselFountainShaders.swift                (agent F) clue variants, uniforms, include
  BesselFountain/Experience/BesselFountainLitDrawing.swift             (agent F) setClues, setCelebration
  BesselFountain/Experience/BesselFountainGuideViews.swift             (agent F) level list and guide typealiases
  BesselFountain/ExperienceTests/BesselFountainGuideTests.swift        (agent G) views, parity, stills, frames
docs/apps/bessel-fountain/stills-guide/<runtime>/*.png + SHA256SUMS    (lead) evidence
```

## Architecture and data flow

```text
  VisualCoreParameters: SurfaceClueMark (L1) ◀── FountainClueSet, and HelixClue / ClockClue / ArchipelagoClue (aliases)
  VisualCoreParameters                        VisualCoreRendering (iOS)
  SurfaceClue (CPU) ◀════ twin ════▶ vc/clue3d.glsl     SurfaceClueUniforms.write (on, cell) per crowns / lids draw
        ▲                                   ▲                    │
        │                                   │                    ▼
  FountainShading (clue overload)   clue variants 10 … 13 ◀── BesselFountainLitDrawing.setClues(on)
  BesselFountainPlay.state ─▶ judge ─▶ FountainStateUniforms (u_crowns, u_lids, as R03-G07-05)
                                   └─▶ FountainClueUniforms (u_crownSide[17]: 0 reached, 1 below, 2 above)
              │
              ├─▶ FountainGuideFeedback.sentence(for: status, level:, setting:) ─┐
              └─▶ FountainGuideFeedback.hint(level:, play:, ladderLevel:) ───────┼─▶ BesselFountainGuideView ("bf")
  FountainTutorial (TutorialContract) ─ instruction / idea card ─────────────────┘      └─ note: fallback notice
  FountainLevelRules ─▶ FountainProgress / FountainLevelList ─▶ BesselFountainLevelListView ─▶ open(id)
  GuideSettings + GuideSystemFlags + shell ─▶ GuideComfort ─▶ GuideCelebration, FountainComfortMapping (cue, beat)
  BesselFountainInputMap.crownAccessibilityValue = crownValue + ", raise by h" / ", lower by h" (VoiceOver only)
```

**Call order on a check** (the caller, later the presenter):

1. `play.apply(.commit(control:tick:))`
2. `FountainGuideFeedback.sentence(for: status, level:, setting:)`
3. On a solve: `progress.recordSolve(id, unaided: !ladder.aided)` and `tutorial.apply(.solved(id))`
4. `GuideCelebration` (reduced under Reduce Flashing) into `LitDrawing.setCelebration(factor:)`
5. List refresh

On every accepted action, undo, redo or restart, `ladder.reset()` runs: the level goes back to 0 and the aided flag is
kept. An accepted step also sends `.moved` to the tutorial.

**Hint route.** `GuideHintRoute.route(ladderLevel:ended:movesLeft:cost:solve:)` with cost `witness.stepCount` and
moves left `level.budget − movesSpent`; `.witness(w, level:)` maps to the three Fountain levels from the witness's
first step (clarification 3).

**Per-fragment state clue** (clarifications 1 and 2). While clues are on, the lit drawing publishes the crowns and
lids parts in their clue variants (10 and 11, or 12 and 13 while highlighted) and writes `SurfaceClueUniforms.write(
program, shape: .circle, pattern: .solid, cell:)` per draw only to switch the clue on and set the cell (0.10 crowns,
0.15 lids); the variants ignore `u_clueShape` and `u_cluePattern` (the compiler removes them; `setIfPresent` skips
them). A crown fragment decodes its crown c from its code (c + 1, the R03-G07-05 decode), reads `u_crownSide[c]` and
takes reached → circle solid, below → triangle stripes, above → square stripes; a lid fragment decodes its slab s and
takes `u_lids[s]` 0 → ring dots, 1 → plus crosshatch. It computes `vc_clueSurface(world, n̂, u_clueCell, shape,
pattern, 0.08)` and multiplies the linear colour by 1 − 0.45 · coverage after the class cap, before the fit and encode
(the Archipelago and Locksmith order). Code 0 (no crown) and slabs beyond the level get coverage 0. With clues off
every part stays in its R03-G07-05 or R03-G07-06 class. The CPU twin `FountainShading.linear(…, clueCoverage:)`
applies the same factor, with the coverage from `SurfaceClue.coverage`.

**Celebration.** `setCelebration(factor:)` stores the factor (clamped 1 … 2, non-finite 1); the look uniforms write
`u_core` with the crown and blaze cores × factor. Factor 1 writes the unchanged value, so stills stay byte-identical.

## Context lifecycle

Core and Scene hold no GPU objects. The four clue variants are built through the shared part drawing the first time a
part is published in them and dropped with the other programs at teardown, as the R03-G07-06 highlight variants are.
`SurfaceClueUniforms` and `FountainClueUniforms` hold no GL state. The views own no GL objects. The panel's note label
belongs to the panel.

## CPU renderer isolation

Gameplay truth (plays, solver, progress, hints, tutorial, crown sides) is in Core and never imports a renderer. The
clue set and the comfort mapping are pure Scene code. Only the Experience target writes uniforms; a GL failure falls
back to the existing Lambert picture and changes no truth.

## Numeric stability

- The crown side is integer logic on the judgement's heights (`low`, `high`, height in units); the distance is an
  integer of units, spoken through the shared two-decimal numbers (÷ 1,024).
- `u_crownSide` entries are the exact small integers 0, 1, 2 carried as floats; the variant rounds floor(s + 0.5) and
  treats any other value as reached-without-clue (coverage 0, fail closed). `u_lids` entries are 0 or 1 as in
  R03-G07-05.
- The crown and slab codes are decoded with the R03-G07-05 rounding; code 0 never reads the arrays.
- Clue coverage is the shared SDF with antialias 0.08. Parity with the CPU twin is within 2/255.
- The darkening factor lies in 0.55 … 1 and is applied after the class cap, before the fit and encode; darkening only
  lowers luminance, so every cap still holds.
- Hints, the opening rule and the progress are integer logic, and the solver is exact.
- The celebration factor is clamped to 1 … 2 before it scales the cores.
- Reduce Motion passes beat 0, so every time-dependent term is constant: two frames are bit-identical.

## Fail-closed paths

| Failure | Result |
|---|---|
| Progress decode refused | typed `LevelProgressError`; caller uses `FountainProgress.fresh` and the reason code |
| Opening a locked or unknown level | typed `LevelOpenRefusal` and sentence; nothing changes |
| Solver throws or `undecided` | the shared "No answer was found in time …" sentence; play unchanged |
| Witness needs more steps than are left | the shared not-enough-moves sentence; play unchanged |
| Unreadable setting (never in play) | every crown below with no distance clause (clarification 2) |
| Clue variant fails to compile | the lit drawing's fallback to Lambert; with clues on, the panel note is shown |
| Clue cell not finite and positive | `SurfaceClueUniforms` writes `u_clueOn` 0; no clue |
| An adopter's clue pin changes | its pinned tests fail; the typealias is not installed |
| A first view misses the 22-point margin | the first-view test fails; an amendment decides the framing change |

## Pre-mortem: Wave mathematics visual complexity

**The failure pictured:** on bf-081 a wide basin of 16 rings is 4 world units across with four crowns over rings 6,
11, 12 and 13; their sleeves are 0.10 wide and 0.11 … 0.12 tall, so a portrait first view shows each at a few points;
the passed crowns emit gold at `crownCore`, which the glow blooms over the glyph; the sleeves stand inside the moving
water sheet, whose ripple and blaze sit right behind them; neighbouring crowns at rings 11, 12 and 13 stand 0.25
apart and their glyphs read as one band; and a sleeve seen edge-on shows only a sliver of its glyph.

**Mitigations here:**

- The clue darkens the linear colour before the glow pass, so the darkened cells also emit less: the glyph survives
  the bloom as darker cells of the core.
- A crown cell equals the sleeve's width and about its height, so one whole glyph sits on every face of the sleeve,
  repeated round the ring; whichever side faces the camera carries one.
- The states differ in shape and pattern both (circle solid, triangle stripes, square stripes), so a sliver still
  shows stripes or not.
- Under Reduce Motion the ripple is held at beat 0, so nothing behind the glyphs moves.
- Every crown's state and direction is also spoken per crown and in the status sentence, so speech remains a channel
  independent of sight.
- The stills of bf-022, bf-042 and bf-081 are the early warning. A failing greyscale still blocks the gate, and the
  cells are not tuned by eye.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, `FountainShading`, `InputMap`, interaction test helper, docs, baselines, manifests | commits |
| Agent A | L1 source and tests | shared lift (first) |
| Agent H | Helix, Ripple, Archipelago `Clues` | typealiases to L1 (after A) |
| Agent B | Fountain `Progress`, `Tutorial`, `Feedback` | Fountain pure models |
| Agent C | three Fountain core test files and fixtures | Fountain host tests |
| Agent D | `BesselFountainClues.swift`, `BesselFountainCluesTests.swift` | clue set and comfort (after A) |
| Agent E | `BesselFountainFirstViewTests.swift` | 200 first views, pins, crown values |
| Agent F | `Shaders`, `LitDrawing`, `GuideViews` | iOS (after D) |
| Agent G | `BesselFountainGuideTests.swift` | simulator tests and stills |

Agents draft in `scratchpad/g0707/<letter>/`. They do not build or commit. The lead installs, builds, retests, ticks
and commits.

## Complexity Tracking

None. The shared addition is one value type and one property; no dependency edge is added to VisualCore.

## Amendments (analyze, 2026-12-06)

The analyze pass checked every API the artifacts name against the source at 21dc0e763. Each fix below was applied
in the artifact named.

1. **Digest rationale (research D11, checklist CHK017).** The pinned R03-G07-06 interaction digest hashes each
   transcript's name, final fingerprint and replay digest, not its announcements. The tap reading is held by the
   R03-G07-06 reading and tap tests instead: they require `crownValue` to end in ", reached" or ", not reached".
   The decision stands; only its reason was corrected.
2. **R03-G07-06 tests (tasks ownership, T-016; plan file list).** The host control check asserts that a crown
   element's value *contains* `crownValue`, so `BesselFountainInteractionTests.swift` is not touched. The exact
   element values are asserted in the new `BesselFountainFirstViewTests.swift` (T-019). Corrected at implement: the
   simulator `BesselFountainInputTests` compares each element value for equality, so its crown reference now names
   `crownAccessibilityValue` (the lead's edit, the intended FR-009 change; the guide-27b run showed the 5
   mismatches).
3. **`patternName` (plan Summary, research D2, contract, T-005).** It is an internal static
   `ArchipelagoClueSet.patternName(_:)`, not a private member of the clue type. H replaces its body with
   `pattern.spokenName`.
4. **Fallback notice (contract, T-014).** It is built as `GuideSentences.marksNeedRenderer("Crown")`, as Harmonic
   Archipelago builds its notice, so the sentence is not copied.
5. **Core dependency (T-002).** `SceneAnnouncements.decimal(_:places:)` lives in VisualCoreScenes, which
   BesselFountainCore did not link. Core and CoreTests now link VisualCoreScenes, as AudioOdyssey's Core does, so the
   status sentences reuse the shared formatter instead of copying it (found at implement, 2026-12-06).
6. **Spec examples (US3 scenarios 1, 2).** The lid example said 640 units speak as "0.63". The shared formatter
   rounds the tie 0.625 to even, giving "0.62", so the example now uses 650 units (0.63). The crown ending is
   ": lower it.", as research D5 and the tasks state; the scenario's ", lower it." was a typo (found at implement,
   2026-12-06).
7. **Celebration uniforms (T-017, converge round 1).** `u_core` holds the crown, bead and pump cores but no blaze
   term. `setCelebration(factor:)` therefore scales the crown core in `u_core` and the rising sheet's blaze gain
   `u_glow.z`, written by `BesselFountainShaders.setGlow(_:look:rises:celebration:)` as `risingGain · f`. Factor 1
   writes both unchanged, which keeps the R03-G07-05 lit stills byte-identical (guide-27c and guide-26 runs).

Checked and found as the artifacts state:

- the clue structs' bodies (pure fields and an initialiser, so a typealias replaces them);
- `ClueShape` and `CluePattern` in VisualCoreParameters (`CodedState.swift`);
- `TutorialCondition` (`.move`, `.solveLevel`, `.acknowledge`) and `TutorialEvent` (`.moved`);
- `GuideHintRoute.route(ladderLevel:ended:movesLeft:…)`;
- `GuideComfort.heldBeat` and `cameraTransition`, `GuideCelebration.cue`;
- `SphereFraming.authoredCamera(centre:radius:aspect:)` and `SphereFramer`;
- `SurfaceClueUniforms.write(_:shape:pattern:cell:)`;
- `FlashLimiterModel(limitPerSecond:)`, `GlowSetting.graph(reduceFlashing:)`;
- `FountainCue` (5 cases) and `FountainStateUniforms.crowns` and `lids`;
- `FountainWitness.stepCount`;
- `SceneAnnouncements.decimal(_:places:)`;
- the five scripts the tasks name.

**Stable assumptions to verify before execution:** `git diff 21dc0e763..HEAD -- Packages` is empty at T-001.

The game identity is unchanged:

- **Mechanic:** radial Bessel modes summed by slot to meet crown windows under lid ceilings.
- **Shader signature:** the crown, lid and fountain classes with the new `FOUNTAIN_CLUE` variants.
- **Runtimes:** sim-27.2 and sim-26.5.
- **Shading language:** GLSL ES 3.00 only.
- **Rendering cost:** no new texture or mesh.
- **Threading:** main-thread GL.
- **Device identifiers:** none.
