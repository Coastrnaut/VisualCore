# Implementation Plan: R03-G04-07 — Harmonic Archipelago: Onboarding, progression and accessibility

**Branch**: `r03-g04-07-onboarding-progression-and-accessib` (spec directory only; work on `main`) | **Date**:
2026-12-04 | **Spec**: [spec.md](spec.md)

## Summary

Harmonic Archipelago gets its teaching, progression, feedback, clue and comfort layers and a first view that fits a
portrait phone. The shared pieces of R03-G02-07 and R03-G03-07 are used unchanged (`LevelProgress`, `LevelList`,
`HintLadder`, `TutorialContract`, `GuideSettings`, `GuideComfort`, `GuideCelebration`, `GuidePanelView` with its note,
`SurfaceClue`). Two game-independent pieces go to VisualCore (rule 13, owner ruling of 2026-12-03):

- **VisualCoreScenes (pure, addition):** the aspect-aware first view of `SphereFraming`:
  `authoredDistance(radius:aspect:)`, `authoredCamera(centre:radius:aspect:)` and
  `orbitLimits(centre:radius:aspect:)` (clarification 2). For an aspect of 1 or wider, or a non-finite or non-positive
  aspect, each returns exactly what the existing two-argument functions return, through the same code. Those two stay
  as they are, so every adopter (Helix, Ripple, Prism, Archipelago) keeps its pins.
- **VisualCoreRendering (iOS, new):** `SurfaceClueUniforms`, the writer of the four per-part clue uniforms
  (`u_clueOn`, `u_clueShape`, `u_cluePattern`, `u_clueCell`) that Helix and Ripple each copied as `setClue`.
  Archipelago is the third adopter, so the writer is lifted and the two copies delegate to it (same writes, same
  order, so their frames are unchanged).
- **Archipelago Core (pure):**
  - `ArchipelagoLevelRules` and the typealiases `ArchipelagoProgress` and `ArchipelagoLevelList`.
  - `ArchipelagoTutorial` (`harmonic-archipelago-basics`, texts, idea cards, restore by replay).
  - `ArchipelagoGuideFeedback` (status sentences with the drift tick clause, three hint levels from
    `HarmonicArchipelagoSolver`) and `ArchipelagoHint`.
- **Archipelago Scene (pure):**
  - `ArchipelagoClueSet`: the clue of every membrane (bridge shape, verdict pattern), stone group and storm, and the
    cells of clarification 1.
  - `ArchipelagoComfortMapping`: `ArchipelagoCue` to the shared refusal cue, the beat and membrane tick held under
    Reduce Motion, and the fallback notice.
  - The clue overload of the CPU twin `ArchipelagoShading`.
  - The bridge-verdict clause in the island values of `HarmonicArchipelagoInputMap` (clarification 4).
  - The first view of `HarmonicArchipelagoInteraction` with the view's aspect.
- **Archipelago iOS:**
  - The clue uniforms and `#include "vc/clue3d.glsl"` in `HarmonicArchipelagoShaders`.
  - `setClues(level:on:)` and `setCelebration(factor:)` in `HarmonicArchipelagoLitDrawing`.
  - `HarmonicArchipelagoLevelListView` and `HarmonicArchipelagoGuideView`, the shared views with the prefix "ha".

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency). GLSL ES 3.00 for the clue term: the existing varying `v_world`
  and normal, four uniforms per part draw, and `#include "vc/clue3d.glsl"`.
- **Dependencies:**
  - VisualCoreScenes already has VisualCoreMath (`OrbitCamera`, `OrbitLimits`).
  - VisualCoreRendering already depends on VisualCoreParameters (`ClueShape`, `CluePattern`).
  - HarmonicArchipelagoCore needs nothing new: `LevelProgression` and `TutorialContract` are in
    VisualCoreSimulation, which it already has (analyze A3).
  - HarmonicArchipelagoScene and its tests gain `VisualCoreExperience` for `AccessibilityChoice` and `GuideComfort`.
  - HarmonicArchipelagoExperience already has `VisualCoreUI` (iOS, since R03-G04-06) for the shared views.
  - HarmonicArchipelagoCoreTests gains `resources: [.copy("Fixtures")]`.
- **Storage:** none. R03-G04-08 stores the progress.
- **Host testing:**
  - `swift test --package-path Packages/VisualCore --filter "SphereFramingTests|LevelProgressionTests"`.
  - `swift test --package-path Packages/ExperiencesRound03 --filter "HarmonicArchipelago"` and the closing ci-local-b
    filter `"HarmonicHelix|PrismSymphony|RippleClockwork"` (their progress and framing pins).
- **Simulator testing:** `scripts/xcodebuild_package.py` on `sim-27.2` and `sim-26.5`:
  - `--package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package` with `--only-testing
    HarmonicArchipelagoExperienceTests/HarmonicArchipelagoGuideTests`, plus the Archipelago look parity, lit still
    and input suites (the clues-off frames and the interaction digest stay pinned);
  - the Helix and Ripple look parity suites once on `sim-27.2` after the uniform writer is lifted;
  - `--package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package` with `--only-testing
    VisualCoreRenderingTests/SurfaceClueUniformsTests`.
- **Target platforms:** iOS 26+. The VisualCore pure modules, Core and Scene also build on the macOS host.
- **Performance goals:** a hint is one solve within the default budget; the list is O(100); the first view is O(1).
  The clue term costs one `vc_clueSurface` per membrane, stone and storm fragment while clues are on. No device timing
  before ImplementationLock-100.
- **Constraints:**
  - Deterministic.
  - With clues off, frames stay bit-identical to R03-G04-05's (`u_clueOn` = 0 skips the term).
  - At an aspect of 1 or wider the first view is bit-equal to `authoredCamera(centre:radius:)`.
  - One writer per file.
  - Short tests: 100 hint runs, 200 first views, 6 sequences, 3 + 1 + 1 stills per runtime.
- **Memory budget:** progress ≤ 16 KiB encoded (about 1.2 KiB at 100 solved), a list of 100 entries, views of at most
  100 buttons. No new GPU buffers, textures or meshes.
- **XcodeGen:** unchanged. The app links the experience only at X-R03-G04.
- **Device automation:** prepared but disabled. VoiceOver, the largest Dynamic Type, the tutorial feel and the
  portrait first view on a real phone are checked on D1–D3 after ImplementationLock-100.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources in shared packages and the experience package only |
| No ads, money rules (III) | pass: no ads, analytics or purchase code; entitlement untouched |
| Visuals are code (IV) | pass: clues are shared SDF shapes in GLSL; stills are renderer output |
| Reuse (XIII) | pass: progression, comfort, views and clues reused; the aspect-aware framing and clue uniforms lifted |
| Truth separate from picture | pass: hints and progress read the rules and solver; clues and views only portray |
| Accessibility | pass: shape and verdict clues without colour, spoken verdicts, shell comfort, VoiceOver, 44-pt cells |
| Evidence (IX) | pass: host and both simulator runtimes; device items tagged |
| Implementation before devices (V) | pass |
| Short tests | pass |

**Re-check after design:** unchanged (pass). The VisualCore changes are additions: three new public functions in
`SphereFraming` and one new public type in VisualCoreRendering. No existing signature changes; Helix and Ripple keep
their private `setClue` names and delegate. They need the API baseline update and the seven-step reference regression
in two chunks.

## Project Structure

```text
Packages/VisualCore/
  Sources/VisualCoreScenes/SphereFraming.swift                     (lead) aspect-aware distance, camera, limits
  Tests/VisualCoreScenesTests/SphereFramingAspectTests.swift       (agent A) bit-equality, fit, limits, refusals
Packages/VisualCoreRendering/
  Sources/VisualCoreRendering/SurfaceClueUniforms.swift            (agent B) names and the per-draw writer
  Tests/VisualCoreRenderingTests/SurfaceClueUniformsTests.swift    (agent B) writes, fail-closed, no inheritance
docs/api/…                                                         (lead) API baselines
Packages/ExperiencesRound03/
  Package.swift                                                    (lead) deps; Core test resources
  HarmonicHelix/Experience/HarmonicHelixShaders.swift              (lead) setClue delegates
  RippleClockwork/Experience/RippleClockworkShaders.swift          (lead) setClue delegates
  HarmonicArchipelago/Core/HarmonicArchipelagoProgress.swift       (agent C) rules + typealiases
  HarmonicArchipelago/Core/HarmonicArchipelagoTutorial.swift       (agent C) ArchipelagoTutorial
  HarmonicArchipelago/Core/HarmonicArchipelagoFeedback.swift       (agent C) ArchipelagoGuideFeedback, ArchipelagoHint
  HarmonicArchipelago/CoreTests/HarmonicArchipelagoProgressTests.swift  (agent D) rules, fixtures, refusals, digests
  HarmonicArchipelago/CoreTests/HarmonicArchipelagoTutorialTests.swift  (agent D) transcripts, cards, restore
  HarmonicArchipelago/CoreTests/HarmonicArchipelagoFeedbackTests.swift  (agent D) 6 sentences, 100-level hints
  HarmonicArchipelago/CoreTests/Fixtures/progress-fixtures.json    (agent D) schema 1 fixtures
  HarmonicArchipelago/Scene/HarmonicArchipelagoClues.swift         (agent E) clue set, comfort mapping, notice
  HarmonicArchipelago/Scene/ArchipelagoShading.swift               (lead) clue overload of the CPU twin
  HarmonicArchipelago/Scene/HarmonicArchipelagoInputMap.swift      (lead) bridge verdicts in island values
  HarmonicArchipelago/Scene/HarmonicArchipelagoInteraction.swift   (lead) first view with aspect
  HarmonicArchipelago/SceneTests/HarmonicArchipelagoCluesTests.swift    (agent E) clue set, cells, twin, cues
  HarmonicArchipelago/SceneTests/HarmonicArchipelagoFirstViewTests.swift (agent F) 200 views, pins, values
  HarmonicArchipelago/Experience/HarmonicArchipelagoShaders.swift  (agent G) clue uniforms and include
  HarmonicArchipelago/Experience/HarmonicArchipelagoLitDrawing.swift    (agent G) setClues, setCelebration
  HarmonicArchipelago/Experience/HarmonicArchipelagoGuideViews.swift    (agent G) level list and guide typealiases
  HarmonicArchipelago/ExperienceTests/HarmonicArchipelagoGuideTests.swift (agent H) views, parity, stills, frames
docs/apps/harmonic-archipelago/stills-guide/<runtime>/*.png + SHA256SUMS (lead) evidence
docs/apps/harmonic-archipelago/package-manifest.json               (lead) refreshed
```

## Architecture and data flow

```text
   VisualCoreScenes                                   VisualCoreParameters            VisualCoreRendering (iOS)
  SphereFraming.authoredCamera(centre:radius:aspect:)   ClueShape, CluePattern ──▶ SurfaceClueUniforms.write
        │            orbitLimits(…aspect:)              SurfaceClue (CPU) ◀═twin═▶ vc/clue3d.glsl     │
        ▼                                                     ▲                                       ▼
  ArchipelagoInteraction(level, snapshot, aspect) ──▶ BoundedOrbit ─▶ camera(orbit:radius:) ─▶ drawing + picking
  HarmonicArchipelagoPlay.state ─▶ ArchipelagoClueSet (bridge shape, verdict pattern, cells) ─▶ LitDrawing.setClues
                     │                          ArchipelagoShading (clue overload, CPU twin)
                     ├─▶ ArchipelagoGuideFeedback.sentence(status, level) ───┐
                     └─▶ ArchipelagoGuideFeedback.hint(level, play, ladder) ─┼─▶ HarmonicArchipelagoGuideView ("ha")
  ArchipelagoTutorial (TutorialContract) ─ instruction / idea card ──────────┘        └─ note: fallback notice
  ArchipelagoLevelRules ─▶ ArchipelagoProgress / ArchipelagoLevelList ─▶ HarmonicArchipelagoLevelListView ─▶ open(id)
  GuideSettings + GuideSystemFlags + shell ─▶ GuideComfort ─▶ GuideCelebration, ArchipelagoComfortMapping (cue, beat)
```

**Call order on a check** (the caller, later the presenter):

1. `play.apply(.commit(tick:))`
2. `ArchipelagoGuideFeedback.sentence(for: status, level:, settings:)`
3. On a solve: `progress.recordSolve(id, unaided: !ladder.aided)` and `tutorial.apply(.solved(id))`
4. `GuideCelebration` (reduced under Reduce Flashing) into `LitDrawing.setCelebration(factor:)`
5. List refresh

On every accepted action, undo, redo or restart, `ladder.reset()` runs: the level goes back to 0 and the aided flag is
kept. An accepted tune or set also sends `.moved` to the tutorial.

**Per-part clue** (clarification 1, 3). The drawing asks `ArchipelagoClueSet.clue(kind:index:level:settings:)` for each
part draw, with the drawn setting (the preview's while a pending count is shown), and writes the result with
`SurfaceClueUniforms.write`. The fragment multiplies the linear colour by 1 − 0.45 · `vc_clueSurface(v_world, n̂,
u_clueCell, u_clueShape, u_cluePattern, 0.08)` behind `if (u_clueOn > 0.5)`, before clamp and encode. Islands carry no
clue: their crown and rock are already shapes and their numbers are spoken. The CPU twin
`ArchipelagoShading.linear(…, clue:position:cell:)` applies the same factor from `SurfaceClue.coverage`.

**First view** (clarification 2). `authoredDistance(radius:aspect:)` = 2.2 r for a ≥ 1, else
2.2 r · sin(π/6) ÷ sin(atan(tan(π/6) · a)). `authoredCamera(centre:radius:aspect:)` uses that distance with near
0.5 r and far d + 1.8 r (= 4 r at a ≥ 1). `orbitLimits(centre:radius:aspect:)` keeps the yaw and pitch ranges, sets the
distance range 1.2 r … max(4 r, d · 4 ÷ 2.2) and the authored distance d. The interaction takes `aspect` (default 1,
so the R03-G04-06 transcripts and digest are unchanged) and a viewport change with a new aspect re-frames only while
the camera is at the first view (unmoved); a moved camera keeps its orbit and only the limits change.

## Context lifecycle

VisualCore pure modules, Core and Scene hold no GPU objects. The clue term adds uniforms only. Programs are rebuilt
with the existing lit programs, and the uniforms are rewritten on every part draw, as `u_select` is.
`SurfaceClueUniforms` holds no state. The views own no GL objects. The panel's note label belongs to the panel.

## CPU renderer isolation

Gameplay truth (plays, solver, progress, hints, tutorial) is in Core and never imports a renderer. The clue set and
the comfort mapping are pure Scene code. Only the Experience target writes uniforms; a GL failure falls back to the
existing unlit picture and changes no truth.

## Numeric stability

- The first-view distance uses sin and atan on a ∈ (0, 1): for a → 0 the distance grows without bound, so the aspect
  is clamped to 0.25 … 1 (a 1:4 view; phones are about 0.46) and a non-finite or non-positive aspect gives 1.
  At a = 1 the formula is not evaluated: the a ≥ 1 branch returns `distanceFactor · r` itself, so it is bit-equal.
- The maximum orbit distance d · 4 ÷ 2.2 at a = 0.25 is about 15.6 r, inside `OrbitLimits`' 0.012 … 1,000,000.
- Clue coverage is the shared SDF with antialias 0.08. Parity with the CPU twin is within 2/255.
- The darkening factor lies in 0.55 … 1 and is applied before clamp and encode.
- Hints, the opening rule and the progress are integer logic, and the solver is exact.
- The celebration curves are closed-form for t ≥ 0; a negative or non-finite t gives 1.
- Reduce Motion passes beat 0 and the membrane tick 0, so every time-dependent term is constant: two frames are
  bit-identical.

## Fail-closed paths

| Failure | Result |
|---|---|
| Progress decode refused | typed `LevelProgressError`; caller uses `ArchipelagoProgress.fresh` and the reason code |
| Opening a locked or unknown level | typed `LevelOpenRefusal` and sentence; nothing changes |
| Solver throws or `undecided` | the fixed "No answer was found in time …" sentence; play unchanged |
| Witness needs more tunes than moves left | the fixed not-enough-moves sentence; play unchanged |
| Clue program fails to compile | the lit drawing's existing fallback to unlit; with clues on, the panel note is shown |
| Bridge index beyond 4, or a cell not finite and positive | `SurfaceClueUniforms` writes `u_clueOn` 0; no clue |
| Aspect non-finite, ≤ 0 or ≥ 1 | the existing authored camera and limits |
| Tutorial restore step out of range | refused by the decode (`tutorialStep`) |
| Helix, Ripple or Prism digest changes | their pinned tests fail; the change is not installed |

## Pre-mortem: Wave mathematics visual complexity

**The failure pictured:** in band 5 a drifting level has six islands, five bridges and four storm capsules. The
membranes are thin, moving ribbons whose standing wave shimmers every tick. Stripes on a membrane that is itself
striped by the interference term alias into moiré; five shapes at a 0.30 cell blur into one another at the far end of
a 4.27 r portrait view; the unsafe ghost membrane is translucent, so its pattern is faint exactly where the verdict
matters; and with drift the verdict flips between ticks, so the pattern flickers.

**Mitigations here:**

- The membrane cell is the strip width, so each cell spans the ribbon and its shape reads across it; the stripes run
  at the shared pattern scale, which differs from the interference period.
- The clue darkening is applied to the linear colour before the ghost's alpha and cap, so the unsafe pattern keeps
  its contrast relative to the ghost.
- The verdict pattern follows the drawn setting, not each tick: it changes only when the player changes the setting
  (the status sentence names the failing tick under drift), so nothing flickers by itself.
- Under Reduce Motion the membrane tick and beat are held at 0, so the ribbon and its clue stand still.
- Islands carry no clue, and storms use the one crosshatch, so the patterns sit only where a verdict lives.
- Every verdict is also spoken in the island and bridge values, so speech remains a channel independent of sight.
- The stills of ha-021, ha-041 and ha-081 are the early warning. A failing greyscale still blocks the gate, and the
  cell is not tuned by eye.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `SphereFraming`, `Package.swift`, Helix, Ripple shaders, `ArchipelagoShading`, `InputMap`, docs | commits |
| Agent A | `SphereFramingAspectTests.swift` | shared framing tests (after the lead's SphereFraming) |
| Agent B | `SurfaceClueUniforms.swift`, `SurfaceClueUniformsTests.swift` | shared uniform writer (first) |
| Agent C | Archipelago `Progress`, `Tutorial`, `Feedback` | Archipelago pure models |
| Agent D | three Archipelago core test files and fixtures | Archipelago host tests |
| Agent E | `HarmonicArchipelagoClues.swift`, `HarmonicArchipelagoCluesTests.swift` | clue set and comfort |
| Agent F | `HarmonicArchipelagoFirstViewTests.swift` | 200 first views, pins, island values |
| Agent G | `Shaders`, `LitDrawing`, `GuideViews` | iOS (after B and E) |
| Agent H | `HarmonicArchipelagoGuideTests.swift` | simulator tests and stills |

The lead also owns `Interaction`, the API baselines, stills and manifests. Agents draft in
`scratchpad/r03-g04-07/<letter>/`. They do not build or commit. The lead installs, builds, retests, ticks and commits.

## Analysis amendments (2026-12-04)

Checked against the source of `SphereFraming`, Helix's and Ripple's `setClue`, the Archipelago Core
(`HarmonicArchipelagoPlay.swift`, `HarmonicArchipelagoField.swift`, `HarmonicArchipelagoSolver.swift`), the lit
drawing, `LevelProgression.swift`, `TutorialContract.swift` and Prism's -07 files.

- **A1 (names):** the status type is `ArchipelagoStatus` (with `ArchipelagoReason`), the setting `ArchipelagoSettings`
  (`modes`, `steps`), the check action `.commit(tick:)`, the stone part kind `stones`, the fixed-control refusal
  `fixedIsland`. Contract, data model, plan and tasks now use these names.
- **A2 (drift tick):** `ArchipelagoReason` carries no tick; the tick clause comes from
  `HarmonicArchipelagoField.judge(level, settings:).failingTick`, so the sentence takes the settings:
  `sentence(for:level:settings:)`, and "of 7" is the level's hold length (7 in the whole catalog).
- **A3 (packages):** Core needs no new dependency (progression and tutorial are in VisualCoreSimulation); the
  Experience target already links VisualCoreUI; only Scene and its tests gain VisualCoreExperience (T-002).
- **A4 (identity):** the one unique mechanic is tuning island waves (phase crown, mode rock) so that membranes pass
  their stones; the shader signature is the membrane's verdict pattern (solid or stripes) over the R03-G04-05
  travelling-wave membrane. Neither is shared with another game; only the clue SDFs and the uniform writer are.
- **A5 (part indices, second pass; corrected at implement, I1):** the scene compiles stone parts only for bridges with
  stones (bridge order) and one storm part for all volumes. A stone part's `ArchipelagoScenePart.index` is its bridge
  index, so `ArchipelagoClueSet.clue(kind: .stones, index:…)` takes that index as the bridge and gives nil for a
  bridge without stones; the storm clue is index 0 only. Tasks T-014 and T-017 carry this.
- **Stale assumptions, resolved in source (second pass):** `setReduceMotion(true)` already draws beat and tick 0
  (`HarmonicArchipelagoLitDrawing`), so agent G adds nothing for it; `GlowSetting` is the look's glow type
  (`HarmonicArchipelagoLook.glow`). **Still to verify at execution:** `LevelListView` and `GuidePanelView` keep the
  generic shapes Prism uses (agent G reads `PrismSymphonyGuideViews.swift`); the 22-point margin at 4.27 r on all 100
  levels (the first-view test decides).

## Implementation amendments (2026-12-04)

Recorded while the tasks were built; each follows the source as it stands.

- **I1 (stone part index):** the scene compiler names a stone part `stones <bridge>` and gives it the bridge index
  (`HarmonicArchipelagoSceneCompiler`, stone parts), so the clue lookup needs no search through the part list. A5 is
  corrected in place.
- **I2 (island clause setting):** an island's bridge clause reads the same setting as the R03-G04-06 bridge elements
  next to it, the pending preview while a count is pending and the shown setting otherwise, so an island and its
  bridges never disagree on one screen. The status sentence still describes the committed setting (clarification 3).
- **I3 (hint names):** `ArchipelagoHint` has the cases `.island`, `.control(island:kind:forward:)`,
  `.target(island:kind:place:of:mode:tunes:forward:)`, `.ready`, `.notEnoughMoves`, `.solved`, `.failed`,
  `.undecided`, `.unsolvable` and `.none`; the control kind is `ArchipelagoHintControl` (`crown`, `rock`), which
  names the object the player touches.
- **I4 (comfort helpers):** `ArchipelagoComfortMapping` adds `beat(_:comfort:)` (0 under Reduce Motion) and
  `notice(cluesOn:fallbackActive:)` / `notice(comfort:fallbackActive:)` for the fallback note in the guide panel.
- **I5 (host clue shading):** the host mirror of the clue term is `ArchipelagoShading.clueCoverage(_:position:normal:
  shape:pattern:cell:)` (0 for an island, no shape or a bad cell) and `color(_:select:clueCoverage:)`, which darkens
  the linear colour by 0.45 × coverage before the fitted encode, the same order as the GLSL.
- **I6 (fixture form):** the progress fixture keeps Prism's exact layout, `sequences` (open sets after every solve
  prefix), `progresses` (canonical bytes and pinned SHA-256) and `malformed` (input, typed error, value), so one
  reading of the format serves both games.
- **I7 (frame on layout):** the input view builds its interaction at its own aspect and calls the now public
  `HarmonicArchipelagoInteraction.reframe(viewport:)` on layout while no touch is down. A portrait view therefore
  shows the aspect-aware first view before the first touch; the re-frame on a touch-down stays as the pure
  controller's own guard. The iOS input test builds its pure controller at the same 390 × 844 aspect.

## Complexity Tracking

None. Both shared additions are new functions or a new type; no dependency edge is added to VisualCore.
