# Implementation Plan: R03-G09-07 — Polar Waveglass: Onboarding, progression and accessibility

**Branch**: `r03-g09-07-onboarding-progression-and-accessib` (spec directory only; work on `main`) | **Date**:
2026-12-22 | **Spec**: [spec.md](spec.md)

## Summary

Polar Waveglass gets its teaching, progression, feedback, bead, gate and shard clues and comfort layers. The shared
pieces of R03-G02-07 … R03-G08-07 are used unchanged (`LevelProgress` with `ideaCard` and `cardNotes`, `LevelList`,
`HintLadder`, `GuideHintRoute`, `TutorialContract` with `TutorialContractProgress.restored` and `instruction`,
`PuzzleTutorialText`, `GuideSentences`, `GuideSettings`, `GuideComfort` with `heldBeat` and `clueNotice`,
`GuideCelebration`, `GuidePanelView` with its note, `LevelListView`, `SurfaceClue` with `vc/clue3d.glsl`,
`SurfaceClueMark(shape:pattern:)` with `ClueShape.spokenName` (R03-G08-07 N1), `SurfaceClueUniforms`, the
aspect-aware `SphereFraming` and `SphereFramer`).

The round-three copy check over the eight earlier games' guide layers (research D2) finds one body Polar Waveglass
would otherwise copy for the eighth time: the step-count phrase of a level-3 hint, spelled inline as
`"(\(n) \(n == 1 ? "<noun>" : "<noun>s"))"` in Bessel Fountain, Gradient Locksmith, Harmonic Archipelago, Color
Alchemy Spires, Phase Prism (`PrismGuideFeedback.stepCount`), Ripple Clockwork and Prism Symphony. It goes to
VisualCoreSimulation next to the other guide sentences (rule 13, owner ruling of 2026-12-03), and all seven adopters
delegate to it with every pinned sentence unchanged:

- **N1 `GuideSentences.counted(_:_:plural:)`:** `counted(1, "step")` is "1 step", `counted(3, "step")` is "3 steps";
  `plural` defaults to the noun + "s" and is given only for an irregular noun (none of the adopters has one).

Everything else the guide layer needs already delegates to shared code. The degree words of a twist
(`PolarWaveglassInputMap.degrees`, 15 · t "°") have no earlier twin; they move once into Core
(`PolarGuideFeedback.degrees(_:)`, which the hints use) and the input map forwards to it, so the readings are unchanged
(the R03-G08-07 amendment I3 lesson, carried up front).

Game pieces:

- **Polar Core (pure):**
  - `PolarLevelRules` and the typealiases `PolarProgress` and `PolarLevelList`.
  - `PolarTutorial` (`polar-waveglass-basics`, texts, idea cards, restore by replay) and its `PuzzleTutorialText`
    conformance.
  - `PolarGuideFeedback` (status sentences, the out-of-moves rule, three hint levels on `GuideHintRoute` from
    `PolarWaveglassSolver`, the degree words) with `PolarHint`.
- **Polar Scene (pure):**
  - `PolarClueSet`: the constants (bead cell 0.16, gate cell 0.07, shard cell 0.06, antialias 0.08, darkening 0.45),
    the seven clues as `SurfaceClueMark`s, the clue kind of every crest bead, gate and shard of a snapshot.
  - `PolarComfortMapping`: `ActionRejected.Cue` to the shared refusal cue (clarification 5), the beat held under Reduce
    Motion, the fallback notice ("Iris marks need the full renderer.").
  - The clue overload of the CPU twin `WaveglassShading.linear(…, clueCoverage:)`.
  - The gate hint of `PolarWaveglassInputMap` (`gateHint(_:snapshot:)`, the gate element's `ObjectControl.hint`,
    FR-009, clarification 2) and the degree words forwarding to Core.
- **Polar iOS:**
  - Six clue variant programs in `PolarWaveglassShaders` (`#define PW_CLUE`): shards 11, gates 12, rim 13, and the
    clue-and-highlight variants shards 14, gates 15, rim 16; only the variants include `vc/clue3d.glsl` and declare the
    clue uniforms, so the preprocessed source of classes 0 … 10 is unchanged.
  - `setClues(_:)` and `setCelebration(factor:)` in `PolarWaveglassLitDrawing`.
  - `PolarWaveglassLevelListView` and `PolarWaveglassGuideView`, the shared views with the prefix "pw".

The first view is already aspect-aware (R03-G09-06 interaction, `SphereFramer` on `SphereFraming.authoredCamera(centre:
radius:aspect:)`); the planning probe (research D1) found all 200 first views inside the 22-point margin (the closest
point 52.4 pt from an edge, pw-058 at 844 × 390). The feature adds the test (SC-008) and changes no framing code.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency). GLSL ES 3.00 for the clue term in the six clue variants: the
  existing varying world position and normal, the part code the fragment already decodes (rim and gates ÷ 16, shards
  ÷ 32), the state arrays the base programs already read (`u_beads`, `u_gates`, `u_shards`) and
  `#include "vc/clue3d.glsl"`.
- **Dependencies:**
  - VisualCoreSimulation gains N1 (one static function in `GuideSentences.swift`); no new dependency edge.
  - PolarWaveglassCore gains `VisualCoreExperience` (`PuzzleTutorialText`, as PhasePrismCore has since R03-G08-07); its
    tests gain `VisualCoreExperience`, `VisualCoreTestSupport` and `resources: [.copy("Fixtures")]`.
  - PolarWaveglassScene and its tests gain `VisualCoreExperience` (`GuideComfort`, `GuideRefusalCue`,
    `GuideCuePresentation`, `GuideCelebration`); they already have `VisualCoreParameters` and `VisualCoreSimulation`.
  - PolarWaveglassExperience already has `VisualCoreUI` and `VisualCoreRendering` (`SurfaceClueUniforms`); it and its
    tests gain `VisualCoreExperience` and `VisualCoreSimulation` (the guide views' types).
  - No `VisualCorePersistence` edge: R03-G09-08 stores the progress.
- **Storage:** none. R03-G09-08 stores the progress.
- **Host testing:**
  - `swift test --package-path Packages/VisualCore --filter "GuideSentences"`.
  - `swift test --package-path Packages/ExperiencesRound03 --filter "PolarWaveglass"` (split by bundle as the
    R03-G09-06 runs were) and the adopter chunk `"BesselFountain|GradientLocksmith|HarmonicArchipelago|
    ColorAlchemySpires|PhasePrism|RippleClockwork|PrismSymphony"` restricted to their `Feedback` suites (their hint
    sentences unchanged after N1).
- **Simulator testing:** `scripts/xcodebuild_package.py` on `sim-27.2` and `sim-26.5`:
  - `--package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package` with `--only-testing
    PolarWaveglassExperienceTests/PolarWaveglassGuideTests`, plus the Waveglass look parity, lit still and input suites
    (the clues-off frames and the input stills stay pinned).
- **Target platforms:** iOS 26+. Core and Scene also build on the macOS host.
- **Performance goals:** a hint is one solve within the default budget (4,000,000 nodes); the probe's largest witness
  search visited 5,476 nodes and the slowest solve took 0.097 s in a debug host build (research D1, not a device
  claim). The list is O(100); a gate hint is O(1) from its record. The clue term costs one `vc_clueSurface` per clued
  fragment while clues are on. No device timing before ImplementationLock-100.
- **Constraints:**
  - Deterministic.
  - With clues off, frames stay byte-identical to R03-G09-05's and R03-G09-06's (the base programs are untouched).
  - With a celebration factor of 1, the look uniforms keep their R03-G09-05 bits.
  - One writer per file.
  - Short tests: 100 hint runs (565 solves, 2.2 s in the probe), 200 first views (11.7 s), 6 sequences, 3 + 1 + 1
    stills per runtime.
- **Memory budget:** progress ≤ 16 KiB encoded (about 1.2 KiB at 100 solved), a list of 100 entries, views of at most
  100 buttons, 4 more uniform floats per clued draw (on, cell, shape, pattern). Six more programs (compiled when first
  used); no new buffers, textures or meshes.
- **XcodeGen:** unchanged. The app links the experience only at X-R03-G09.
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
| Accessibility | pass: bead, gate and shard glyphs, spoken gate hints, shell comfort, VoiceOver, 44-pt cells |
| Evidence (IX) | pass: host and both simulator runtimes; device items tagged |
| Implementation before devices (V) | pass |
| Short tests | pass |

**Re-check after design:** unchanged (pass). The VisualCore change is one additive static function in
VisualCoreSimulation; no existing signature changes. It needs `///` docs, the API baseline update and the seven-step
reference regression in two chunks; the seven adopters' package manifests are rewritten (all seven have one).

## Project Structure

```text
Packages/VisualCore/
  Sources/VisualCoreSimulation/GuideSentences.swift                     (agent A) N1 counted(_:_:plural:)
  Tests/VisualCoreSimulationTests/GuideSentencesTests.swift             (agent A) counted cases
docs/api/visualcore-public-api.txt                                      (lead) API baseline
Packages/ExperiencesRound03/
  Package.swift                                                         (lead) deps; Core test resources
  BesselFountain/Core/BesselFountainFeedback.swift                      (agent H) step count delegates to N1
  GradientLocksmith/Core/GradientLocksmithFeedback.swift                (agent H) turn count delegates to N1
  HarmonicArchipelago/Core/HarmonicArchipelagoFeedback.swift            (agent H) tune count delegates to N1
  ColorAlchemySpires/Core/ColorAlchemySpiresFeedback.swift              (agent H) move count delegates to N1
  PhasePrism/Core/PhasePrismFeedback.swift                              (agent H) stepCount delegates to N1
  RippleClockwork/Core/RippleClockworkFeedback.swift                    (agent H) shift count delegates to N1
  PrismSymphony/Core/PrismSymphonyFeedback.swift                        (agent H) turn count delegates to N1
  PolarWaveglass/Core/PolarWaveglassProgress.swift                      (agent B) rules + typealiases
  PolarWaveglass/Core/PolarWaveglassTutorial.swift                      (agent B) PolarTutorial
  PolarWaveglass/Core/PolarWaveglassTutorial+Text.swift                 (agent B) PuzzleTutorialText conformance
  PolarWaveglass/Core/PolarWaveglassFeedback.swift                      (agent B) sentences, hints, degree words
  PolarWaveglass/CoreTests/PolarWaveglassProgressTests.swift            (agent C) rules, fixtures, refusals, digests
  PolarWaveglass/CoreTests/PolarWaveglassTutorialTests.swift            (agent C) transcripts, cards, restore
  PolarWaveglass/CoreTests/PolarWaveglassFeedbackTests.swift            (agent C) 6 + 1 sentences, 100-level hints
  PolarWaveglass/CoreTests/Fixtures/progress-fixtures.json              (agent C) schema 1 fixtures
  PolarWaveglass/Scene/PolarWaveglassClues.swift                        (agent D) clue set, comfort, notice
  PolarWaveglass/Scene/WaveglassShading.swift                           (lead) clue overload of the CPU twin
  PolarWaveglass/Scene/PolarWaveglassInputMap.swift                     (lead) gate hint; degrees forward to Core
  PolarWaveglass/SceneTests/PolarWaveglassCluesTests.swift              (agent D) clue set, twin, cues, notice
  PolarWaveglass/SceneTests/PolarWaveglassFirstViewTests.swift          (agent E) 200 views, pins, gate hints
  PolarWaveglass/Experience/PolarWaveglassShaders.swift                 (agent F) clue variants, uniforms, include
  PolarWaveglass/Experience/PolarWaveglassLitDrawing.swift              (agent F) setClues, setCelebration
  PolarWaveglass/Experience/PolarWaveglassGuideViews.swift              (agent F) level list and guide typealiases
  PolarWaveglass/ExperienceTests/PolarWaveglassGuideTests.swift         (agent G) views, parity, stills, frames
  PolarWaveglass/ExperienceTests/PolarWaveglassLookParityTests.swift    (lead) programOrder assertion 0 … 16 only
docs/apps/polar-waveglass/stills-guide/<runtime>/*.png + SHA256SUMS     (lead) evidence
docs/apps/<seven adopters>/package-manifest.json                        (lead) rewritten with --write
```

## Architecture and data flow

```text
  VisualCoreSimulation: GuideSentences.counted(_:_:plural:) (N1) ◀── PolarGuideFeedback and the seven adopters' hints
  VisualCoreParameters                        VisualCoreRendering (iOS)
  SurfaceClue (CPU) ◀════ twin ════▶ vc/clue3d.glsl     SurfaceClueUniforms.write (on, shape, pattern, cell) per draw
        ▲                                   ▲                    │
        │                                   │                    ▼
  WaveglassShading (clue overload)   clue variants 11 … 16 ◀── PolarWaveglassLitDrawing.setClues(on)
  PolarWaveglassPlay ─▶ PolarSceneSnapshot ─▶ WaveglassStateUniforms (u_beads, u_gates, u_shards, as R03-G09-05)
              │
              ├─▶ PolarGuideFeedback.sentence(for: play) ─────────────────┐
              └─▶ PolarGuideFeedback.hint(level:, play:, ladderLevel:) ───┼─▶ PolarWaveglassGuideView ("pw")
  PolarTutorial (TutorialContract) ─ instruction / idea card ─────────────┘      └─ note: fallback notice
  PolarLevelRules ─▶ PolarProgress / PolarLevelList ─▶ PolarWaveglassLevelListView ─▶ open(id)
  GuideSettings + GuideSystemFlags + shell ─▶ GuideComfort ─▶ GuideCelebration, PolarComfortMapping (cue, beat)
  PolarWaveglassInputMap.gateHint = "Raise the crest by d." | "Lower the crest by d." | "Needs a crest on this spoke."
```

**Call order on a check** (the caller, later the presenter):

1. `play.apply(.commit(tick:))`
2. `PolarGuideFeedback.sentence(for: play)` (the out-of-moves rule first, clarification 2)
3. On a solve: `progress.recordSolve(id, unaided: !ladder.aided)` and `tutorial.apply(.solved(id))`
4. `GuideCelebration` (reduced under Reduce Flashing) into `LitDrawing.setCelebration(factor:)`
5. List refresh

On every accepted step, undo, redo or restart, `ladder.reset()` runs: the level goes back to 0 and the aided flag is
kept. An accepted step also sends `.moved` to the tutorial (`PolarTutorial.event(for:)`: `.step` → `.moved`; undo,
redo, restart, commit → nil).

**Hint route.** `GuideHintRoute.route(ladderLevel:ended:movesLeft:cost:solve:)` with cost `witness.moveCount` and moves
left `level.budget − play.moves`; the solve maps `PolarSolverResult` (`.solved`, `.trivial`, `.unsolvable(work:
certificate:)`, `.undecided(work:)`) to `GuideSolveOutcome`; `.witness(w, level:)` maps to the three Polar levels from
the witness's first move (clarification 3).

**Per-fragment clue** (clarifications 1 and 2). While clues are on, the lit drawing publishes the shards, gates and rim
parts in their clue variants (11 … 13, or 14 … 16 for a highlighted shards, gates or rim part) and writes
`SurfaceClueUniforms.write(program, shape:, pattern:, cell:)` per draw with the part's cell (shards 0.06, gates 0.07,
rim 0.16). Each variant ignores `u_clueShape` and `u_cluePattern` and takes its glyph from the state array the base
program already reads:

- rim: code 0 (the tube) gets coverage 0; code c + 1 (bead c) takes circle solid while `u_beads[c]` is 0 (held),
  circle stripes while 1 (misplaced), circle crosshatch while 2 (stray);
- gates: code g + 1 takes diamond solid while `u_gates[g]` is 1 (holds), diamond stripes otherwise;
- shards: code s + 1 takes hexagon crosshatch while `u_shards[s]` is 1 (crossed), hexagon dots otherwise.

The fragment computes `vc_clueSurface(v_world, n̂, u_clueCell, shape, pattern, 0.08)` and multiplies the linear colour
by 1 − 0.45 · coverage after the class cap, before the fit and encode (the Archipelago, Locksmith, Fountain and Prism
order). Code 0 of gates and shards (an uncoded vertex) gets coverage 0. With clues off every part stays in its
R03-G09-05 or R03-G09-06 class. The CPU twin `WaveglassShading.linear(…, clueCoverage:)` applies the same factor, with
the coverage from `SurfaceClue.coverage`.

**Celebration.** `setCelebration(factor:)` stores the factor (clamped 1 … 2, non-finite 1) and scales the solved-glow
terms the look uniforms write; factor 1 writes the unchanged values, so stills stay byte-identical. The exact uniforms
are confirmed against the drawing's look-uniform writer at implement and recorded as an implement amendment (as
R03-G08-07 amendment I2 did for Phase Prism).

## Context lifecycle

Core and Scene hold no GPU objects. The six clue variants are built through the shared part drawing the first time a
part is published in them and dropped with the other programs at teardown, as the R03-G09-06 highlight variants are.
`SurfaceClueUniforms` holds no GL state. The views own no GL objects. The panel's note label belongs to the panel.

## CPU renderer isolation

Gameplay truth (plays, solver, progress, hints, tutorial, gate hints) is in Core or derived from Core records and never
imports a renderer. The clue set and the comfort mapping are pure Scene code. Only the Experience target writes
uniforms; a GL failure falls back to the existing flat picture and changes no truth.

## Numeric stability

- The gate hint is integer logic: d = lo − r or r − hi from the record's integers.
- `u_beads` entries are the exact floats 0, 1, 2 and `u_gates`, `u_shards` the exact floats 0 and 1 of R03-G09-05; the
  variants compare with `< 0.5`, `< 1.5` and `> 0.5`.
- Shape and pattern are the shared integer codes; any value outside the enums gives coverage 0 in `vc/clue3d.glsl`
  (fail closed).
- Codes are decoded with the R03-G09-05 rounding; code 0 never reads the arrays.
- Clue coverage is the shared SDF with antialias 0.08. Parity with the CPU twin is within 2/255.
- The darkening factor lies in 0.55 … 1 and is applied after the class cap, before the fit and encode; darkening only
  lowers luminance, so every cap still holds. The uncapped rim, beadHeld and gateHeld classes are darkened as well, so
  a dark cell also glows less and survives the bloom.
- Hints, the opening rule and the progress are integer logic, and the solver is exact.
- The celebration factor is clamped to 1 … 2 before it scales.
- Reduce Motion passes beat 0, so every time-dependent term is constant: two frames are bit-identical.

## Fail-closed paths

| Failure | Result |
|---|---|
| Progress decode refused | typed `LevelProgressError`; caller uses `PolarProgress.fresh` and the reason code |
| Opening a locked or unknown level | typed `LevelOpenRefusal` and sentence; nothing changes |
| Solver throws or `undecided` | the shared "No answer was found in time …" sentence; play unchanged |
| Witness needs more steps than are left | the shared not-enough-moves sentence; play unchanged |
| Curriculum fails to load for the card notes | no idea cards (empty notes); the tutorial still runs |
| Clue variant fails to compile | the lit drawing's fallback; with clues on, the panel note is shown |
| Clue cell not finite and positive | `SurfaceClueUniforms` writes `u_clueOn` 0; no clue |
| An adopter's sentence changes | its pinned tests fail; the delegation is not installed |
| A first view misses the 22-point margin | the first-view test fails; an amendment decides the framing change |

## Pre-mortem: Wave mathematics visual complexity

**The failure pictured:** on pw-082 four lenses drive a rim with six crests through eight shards; a bead is a sphere of
radius 0.08 next to a gate post of radius 0.035, both at the rim; the emissive tube blooms over the bead glyph; a shard
band seen edge-on shows a sliver 0.04 deep; and the shimmer runs along the tube behind every glyph.

**Mitigations here:**

- The clue darkens the linear colour before the glow pass, so darkened cells also emit less: the glyph survives the
  bloom as darker cells of the bead.
- The three kinds differ in shape (circle, diamond, hexagon) and the states in pattern, so even a partial glyph shows
  its pattern; a bead cell equals its diameter, so every bead carries one whole glyph.
- A gate cell equals the post's diameter and a shard cell its smallest band width, so one glyph row runs along every
  post and across every band.
- Under Reduce Motion the shimmer is held at beat 0, so nothing behind the glyphs moves.
- Every bead, gate and shard state is also spoken per element and in the status sentence, and a gate that does not
  hold has its hint, so speech remains a channel independent of sight.
- The stills of pw-002, pw-022 and pw-082 are the early warning. A failing greyscale still blocks the gate, and the
  cells are not tuned by eye.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, `WaveglassShading`, `InputMap`, LookParity assertion, docs, baselines, manifests | commits |
| Agent A | N1 source and tests | shared lift (first) |
| Agent H | the seven adopters' `Feedback` files | delegate to N1 (after A) |
| Agent B | Polar `Progress`, `Tutorial`, `Tutorial+Text`, `Feedback` | Polar pure models (after A) |
| Agent C | three Polar core test files and fixtures | Polar host tests |
| Agent D | `PolarWaveglassClues.swift`, `PolarWaveglassCluesTests.swift` | clue set and comfort |
| Agent E | `PolarWaveglassFirstViewTests.swift` | 200 first views, pins, gate hints |
| Agent F | `Shaders`, `LitDrawing`, `GuideViews` | iOS (after D) |
| Agent G | `PolarWaveglassGuideTests.swift` | simulator tests and stills |

Agents draft in `scratchpad/g0907/<letter>/`. They do not build or commit. The lead installs, builds, retests, ticks
and commits.

## Run-check names

`baseline-*`, `n1-host`, `adopters-host`, `core-host-<n>`, `scene-host-<n>`, `firstview-host`, `parity-sim-27`,
`parity-sim-26`, `guide-sim-27`, `guide-sim-26`, `stills-sim-27`, `stills-sim-26`, `reference-1`, `reference-2`,
`docs-api-*`, `manifest-<game>`, `ci-local-c`, `ci-local-d`, `docs`, `script-tests`, `autocreator`, `catalog`; each
retry gets a new suffix.

## Complexity Tracking

None. The shared addition is one function; no dependency edge is added to VisualCore.

## Amendments (analyze, 2026-12-22)

The analyze step found no CRITICAL or HIGH finding. Every shared signature the plan names exists in the committed
source; coverage is 12 of 12 FRs and 8 of 8 SCs. The lead resolved its four findings in tasks.md:

- **A1 (MEDIUM):** T-019's pw-001 gate hint had no single expected text; it is now the sentence research D11 derives
  from the gate record, pinned after the first host run.
- **A2 (LOW):** T-012's stray-crest state is the first `strayCrest` judgement of a fixed scan (levels in curriculum
  order, single steps from each target in control order).
- **A3 (LOW):** T-012's impossible play is a level built with the public `PolarWaveglassLevel` initialisers and
  certified `.unsolvable` by the solver.
- **A4 (LOW):** T-006 names the seven adopters' manifest ids.

## Amendments (implement, 2026-12-22)

- **I1 (T-017):** the celebration scales two uniforms on every part draw (never the backdrop):
  `u_rim` = (`rimBase`, `rimSpan`, (solved ? `solvedGain` : 1) · f) and `u_core` = (`beadCore` · f, `gateCore` · f,
  `pointerCore`), f the factor clamped to 1 … 2 (non-finite 1). Factor 1 writes the look's values bit for bit.
- **I2 (T-022):** the lead's one edit to `PolarWaveglassLookParityTests`: `programOrder` holds `Set(0...16)` and 17
  classes (research D9); every other sealed assertion is unchanged.
- **I3 (T-013):** `PolarGuideFeedback.hint(level:play:ladderLevel:budget:)` takes a defaulted solver budget so the
  undecided route can be tested; `degreesPerSpoke` and `degreeSign` stay internal, `degrees(_:)` is the public owner.
- **I4 (T-006):** the seven adopters' whole bundles passed 580 s in one filter (exit 124, every completed bundle
  green); the change touches Core files only, so the proof is the Core bundles (`adopters-core`, 1,336 tests), and
  the scene and experience bundles run in the ci-local halves (T-025).
