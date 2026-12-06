# Implementation Plan: R03-G06-07 — Gradient Locksmith: Onboarding, progression and accessibility

**Branch**: `r03-g06-07-onboarding-progression-and-accessib` (spec directory only; work on `main`) | **Date**:
2026-12-06 | **Spec**: [spec.md](spec.md)

## Summary

Gradient Locksmith gets its teaching, progression, feedback, hue-clue and comfort layers. The shared pieces of
R03-G02-07 … R03-G05-07 are used unchanged (`LevelProgress`, `LevelList`, `HintLadder`, `TutorialContract` with
`TutorialContractProgress.restored` and `instruction`, `LevelProgress.ideaCard`, `GuideSentences`, `GuideSettings`,
`GuideComfort` with `heldBeat` and `clueNotice`, `GuideCelebration`, `GuidePanelView` with its note, `LevelListView`,
`HueGlyphClue` with `vc/hueclue.glsl`, `HueClueUniforms`, the aspect-aware `SphereFraming` and `SphereFramer`).

The round-three copy check over the five earlier games' guide layers (Progress, Tutorial, Feedback, Clues, GuideViews;
research D2) finds two logic bodies Gradient Locksmith would otherwise copy for the sixth time. Both go to
VisualCoreSimulation (rule 13, owner ruling of 2026-12-03), and the five earlier games delegate with every pin
unchanged:

- **L1 `GuideHintRoute`:** the hint dispatch every game repeats — no hint below ladder level 1, the solved and failed
  plays, one solve from the current state (a thrown error counts as no answer), `trivial` → ready, `undecided`,
  `unsolvable`, then not enough moves when the witness's cost exceeds the moves left, else the witness at the ladder
  level clamped to `HintLadder.maximumLevel`. Each game keeps its own hint enum and maps the route onto it, so its
  case names (`solvedAlready`, `noAnswer`, `notFound` …) and sentences stay as pinned.
- **L2 `LevelProgress.cardNotes(catalogNotes:)`:** the idea-card notes loader every game repeats — the catalog note of
  each of `Rules.cardIDs` (by its catalog number), skipping a missing entry or a nil note.

Game pieces:

- **Locksmith Core (pure):**
  - `LockLevelRules` and the typealiases `LockProgress` and `LockLevelList`.
  - `LockTutorial` (`gradient-locksmith-basics`, texts, idea cards, restore by replay).
  - `LockGuideFeedback` (status sentences, three hint levels on L1 from `GradientLocksmithSolver`) and `LockHint`.
- **Locksmith Scene (pure):**
  - `LockClueSet`: the constants (block cell 0.16, peg cell 0.14, antialias 0.08, darkening 0.45), the clue of a hue
    and which part classes carry one.
  - `LockComfortMapping`: `LockCue` to the shared refusal cue (FR-010), the beat held under Reduce Motion, the
    fallback notice.
  - The clue overload of the CPU twin `LockShading` (`clueCoverage:`).
  - The clash clause in the wheel values of `GradientLocksmithInputMap` (clarification 5).
- **Locksmith iOS:**
  - Four clue variant programs in `GradientLocksmithShaders` (`#define LOCK_CLUE`): wheel 8, pins 9, wheel highlight
    10, pins highlight 11; only the variants include `vc/hueclue.glsl` and declare the clue uniforms, so the
    preprocessed source of classes 0 … 7 is unchanged.
  - `setClues(_:)` and `setCelebration(factor:)` in `GradientLocksmithLitDrawing`.
  - `GradientLocksmithLevelListView` and `GradientLocksmithGuideView`, the shared views with the prefix "gl".

The first view is already aspect-aware (R03-G06-06 interaction, `SphereFramer` on `SphereFraming.authoredCamera(centre:
radius:aspect:)`); this feature proves it on all 100 levels at both phone aspects (SC-008) and changes nothing there
unless that test fails.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency). GLSL ES 3.00 for the clue term in the four clue variants: the
  existing varying world position and normal, the hue the fragment already shades, and `#include "vc/hueclue.glsl"`.
- **Dependencies:**
  - VisualCoreSimulation gains two files (L1, L2); no new dependency edge.
  - GradientLocksmithCore needs nothing new: `LevelProgression`, `TutorialContract`, `GuideSentences` and the new
    `GuideHintRoute` are in VisualCoreSimulation, which it already has.
  - GradientLocksmithScene gains `VisualCoreExperience` (`GuideComfort`, `GuideRefusalCue`, `GuideCuePresentation`)
    and `VisualCoreSimulation` (`GuideSentences.clueNotice` behind `LockComfortMapping.notice`); its tests gain
    `VisualCoreExperience`. GradientLocksmithScene already has `VisualCoreParameters` (`HueGlyphClue`).
  - GradientLocksmithExperience already has `VisualCoreUI` (since R03-G06-06) and `VisualCoreRendering`
    (`HueClueUniforms`); its tests gain `VisualCoreExperience` and `VisualCoreSimulation`.
  - GradientLocksmithCoreTests gains `resources: [.copy("Fixtures")]`.
- **Storage:** none. R03-G06-08 stores the progress.
- **Host testing:**
  - `swift test --package-path Packages/VisualCore --filter "GuideHintRoute|LevelProgressCardNotes"`.
  - `swift test --package-path Packages/ExperiencesRound03 --filter "GradientLocksmith"` and the two adopter chunks
    `"HarmonicHelix|RippleClockwork|PrismSymphony"` and `"HarmonicArchipelago|ColorAlchemySpires"` (their hint,
    tutorial and progress pins unchanged after L1 and L2).
- **Simulator testing:** `scripts/xcodebuild_package.py` on `sim-27.2` and `sim-26.5`:
  - `--package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package` with `--only-testing
    GradientLocksmithExperienceTests/GradientLocksmithGuideTests`, plus the Locksmith look parity, lit still and
    input suites (the clues-off frames and the input stills stay pinned).
- **Target platforms:** iOS 26+. Core and Scene also build on the macOS host.
- **Performance goals:** a hint is one solve within the default budget; the list is O(100); the clash clause is
  O(pins + W · S). The clue term costs one `vc_hueClueSurface` per block or peg fragment while clues are on. No device
  timing before ImplementationLock-100.
- **Constraints:**
  - Deterministic.
  - With clues off, frames stay byte-identical to R03-G06-05's and R03-G06-06's (the base programs are untouched).
  - With a celebration factor of 1, `u_core` keeps its R03-G06-05 value.
  - One writer per file.
  - Short tests: 100 hint runs, 200 first views, 6 sequences, 3 + 1 + 1 stills per runtime.
- **Memory budget:** progress ≤ 16 KiB encoded (about 1.2 KiB at 100 solved), a list of 100 entries, views of at most
  100 buttons. Four more programs (compiled when first used); no new buffers, textures or meshes.
- **XcodeGen:** unchanged. The app links the experience only at X-R03-G06.
- **Device automation:** prepared but disabled. VoiceOver, the largest Dynamic Type and the tutorial feel are
  checked on D1–D3 after ImplementationLock-100.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources in shared packages and the experience package only |
| No ads, money rules (III) | pass: no ads, analytics or purchase code; entitlement untouched |
| Visuals are code (IV) | pass: clues are shared SDF glyphs in GLSL; stills are renderer output |
| Reuse (XIII) | pass: progression, tutorial helpers, sentences, comfort, views, clues, framing reused; L1, L2 lifted |
| Truth separate from picture | pass: hints and progress read the rules and solver; clues and views only portray |
| Accessibility | pass: hue glyphs without colour, spoken clashes per wheel, shell comfort, VoiceOver, 44-pt cells |
| Evidence (IX) | pass: host and both simulator runtimes; device items tagged |
| Implementation before devices (V) | pass |
| Short tests | pass |

**Re-check after design:** unchanged (pass). The VisualCore change is two additive public pieces in
VisualCoreSimulation; no existing signature changes. It needs `///` docs, the API baseline update and the seven-step
reference regression in two chunks; the five adopters' package manifests are rewritten.

## Project Structure

```text
Packages/VisualCore/
  Sources/VisualCoreSimulation/GuideHintRoute.swift                    (agent A) L1
  Sources/VisualCoreSimulation/LevelProgress+CardNotes.swift           (agent A) L2
  Tests/VisualCoreSimulationTests/GuideHintRouteTests.swift            (agent A) every route, clamp, throw
  Tests/VisualCoreSimulationTests/LevelProgressCardNotesTests.swift    (agent A) ids, gaps, nil notes
docs/api/…                                                             (lead) API baselines
Packages/ExperiencesRound03/
  Package.swift                                                        (lead) deps; Core test resources
  {HarmonicHelix,RippleClockwork,PrismSymphony}/Core/*Feedback.swift, *Tutorial.swift  (agent H1) delegate to L1, L2
  {HarmonicArchipelago,ColorAlchemySpires}/Core/*Feedback.swift, *Tutorial.swift       (agent H2) delegate to L1, L2
  GradientLocksmith/Core/GradientLocksmithProgress.swift               (agent B) rules + typealiases
  GradientLocksmith/Core/GradientLocksmithTutorial.swift               (agent B) LockTutorial
  GradientLocksmith/Core/GradientLocksmithFeedback.swift               (agent B) LockGuideFeedback, LockHint
  GradientLocksmith/CoreTests/GradientLocksmithProgressTests.swift     (agent C) rules, fixtures, refusals, digests
  GradientLocksmith/CoreTests/GradientLocksmithTutorialTests.swift     (agent C) transcripts, cards, restore
  GradientLocksmith/CoreTests/GradientLocksmithFeedbackTests.swift     (agent C) 5 sentences, 100-level hints
  GradientLocksmith/CoreTests/Fixtures/progress-fixtures.json          (agent C) schema 1 fixtures
  GradientLocksmith/Scene/GradientLocksmithClues.swift                 (agent D) clue set, comfort mapping, notice
  GradientLocksmith/Scene/LockShading.swift                            (lead) clue overload of the CPU twin
  GradientLocksmith/Scene/GradientLocksmithInputMap.swift              (lead) clash clause in wheel values
  GradientLocksmith/SceneTests/GradientLocksmithCluesTests.swift       (agent D) clue set, twin, cues, notice
  GradientLocksmith/SceneTests/GradientLocksmithFirstViewTests.swift   (agent E) 200 views, pins, clash values
  GradientLocksmith/SceneTests/GradientLocksmithInteractionTests.swift (lead) reference wheel value gains the clause
  GradientLocksmith/Experience/GradientLocksmithShaders.swift          (agent F) clue variants, uniforms, include
  GradientLocksmith/Experience/GradientLocksmithLitDrawing.swift       (agent F) setClues, setCelebration
  GradientLocksmith/Experience/GradientLocksmithGuideViews.swift       (agent F) level list and guide typealiases
  GradientLocksmith/ExperienceTests/GradientLocksmithGuideTests.swift  (agent G) views, parity, stills, frames
docs/apps/gradient-locksmith/stills-guide/<runtime>/*.png + SHA256SUMS (lead) evidence
```

## Architecture and data flow

```text
  VisualCoreSimulation: GuideHintRoute (L1) ◀── LockGuideFeedback.hint, and the five earlier games' hint functions
                        LevelProgress.cardNotes (L2) ◀── LockTutorial.cardNotes, and the five earlier games' loaders
  VisualCoreParameters                       VisualCoreRendering (iOS)
  HueGlyphClue (CPU) ◀════ twin ════▶ vc/hueclue.glsl     HueClueUniforms.write (per wheel and pins draw)
        ▲                                     ▲                    │
        │                                     │                    ▼
  LockShading (clue overload)      clue variants 8 … 11 ◀── GradientLocksmithLitDrawing.setClues(on)
  GradientLocksmithPlay.state ──────────────────────────────▶ LitDrawing (u_hues per wheel, u_pins, as R03-G06-05)
              │
              ├─▶ LockGuideFeedback.sentence(for: status, level:, offsets:) ───┐
              └─▶ LockGuideFeedback.hint(level:, play:, ladderLevel:) ─────────┼─▶ GradientLocksmithGuideView ("gl")
  LockTutorial (TutorialContract) ─ instruction / idea card ───────────────────┘        └─ note: fallback notice
  LockLevelRules ─▶ LockProgress / LockLevelList ─▶ GradientLocksmithLevelListView ─▶ open(id)
  GuideSettings + GuideSystemFlags + shell ─▶ GuideComfort ─▶ GuideCelebration, LockComfortMapping (cue, beat)
  GradientLocksmithInputMap.wheelValue ─▶ + "; same hue as wheel k at spoke(s) …" (judgement conflicts)
```

**Call order on a check** (the caller, later the presenter):

1. `play.apply(.commit(control:tick:))`
2. `LockGuideFeedback.sentence(for: status, level:, offsets:)`
3. On a solve: `progress.recordSolve(id, unaided: !ladder.aided)` and `tutorial.apply(.solved(id))`
4. `GuideCelebration` (reduced under Reduce Flashing) into `LitDrawing.setCelebration(factor:)`
5. List refresh

On every accepted action, undo, redo or restart, `ladder.reset()` runs: the level goes back to 0 and the aided flag is
kept. An accepted turn also sends `.moved` to the tutorial.

**Hint route (L1).** `GuideHintRoute.route(ladderLevel:ended:movesLeft:cost:solve:)` returns `.none` below level 1,
`.solvedAlready` or `.failed(f)` for an ended play, then runs `solve()` once: a throw or `undecided` → `.undecided`,
`unsolvable` → `.unsolvable`, `trivial` → `.ready`, `solved(w)` → `.notEnoughMoves` when `cost(w) > movesLeft`, else
`.witness(w, level: min(ladderLevel, HintLadder.maximumLevel))`. Locksmith maps `.witness` to its three levels with
the witness's first turn; the earlier games keep their `witnessHint` bodies past the cost check.

**Per-fragment hue clue** (clarifications 1 and 3). While clues are on, the lit drawing publishes every wheel and the
pins part in their clue variants (8 and 9, or 10 and 11 while highlighted) and writes `HueClueUniforms.write(program,
on: true, cell:, antialias: 0.08, darkening: 0.45, root: nil)` per draw, cell 0.16 for a wheel and 0.14 for the pins.
A wheel fragment takes its block's spoke hue (`u_hues[code − 1]`, codes 1 … 12; handles and teeth, code 0, get
coverage 0); a pin fragment takes its pin's demanded hue (|`u_pins[p]`| − 1, which is the glow hue when held and the
dim hue otherwise). It computes `vc_hueClueSurface(world, n̂, u_clueCell, float(hue), u_clueAA)` and multiplies the
linear colour by 1 − u_clueDark · coverage before the cap, fit and encode. With clues off every part stays in its
R03-G06-05 or R03-G06-06 class. Belts and the hub carry no clue. The CPU twin `LockShading.linear(…, clueCoverage:)`
applies the same factor, with the coverage from `HueGlyphClue.coverage`.

**Celebration.** `setCelebration(factor:)` stores the factor (clamped 1 … 2, non-finite 1); the look uniforms write
`u_core` = (`look.pegCore` × factor, `look.hubCore` × factor, `look.beltCore`). Factor 1 writes the unchanged value, so
stills stay byte-identical.

## Context lifecycle

Core and Scene hold no GPU objects. The four clue variants are built through the shared part drawing the first time a
part is published in them and dropped with the other programs at teardown, as the R03-G06-06 highlight variants are.
`HueClueUniforms` holds no state. The views own no GL objects. The panel's note label belongs to the panel.

## CPU renderer isolation

Gameplay truth (plays, solver, progress, hints, tutorial) is in Core and never imports a renderer. The clue set and
the comfort mapping are pure Scene code. Only the Experience target writes uniforms; a GL failure falls back to the
existing Lambert picture and changes no truth.

## Numeric stability

- The hue fed to the clue is an integer 0 … 11 carried as a float (`u_hues` entries and |`u_pins`| − 1 are exact
  small integers); `vc_hueClueStep` rounds floor(s + 0.5) mod 12, so the step is exact. A non-finite value gives
  coverage 0 (fail closed), as in the twin.
- The wheel code is decoded from uv.x × 16 with the R03-G06-05 rounding; code 0 never reads `u_hues`.
- Clue coverage is the shared SDF with antialias 0.08. Parity with the CPU twin is within 2/255.
- The darkening factor lies in 0.55 … 1 and is applied before the cap, fit and encode.
- Hints, the opening rule and the progress are integer logic, and the solver is exact.
- The celebration factor is clamped to 1 … 2 before it scales the peg and hub cores.
- Reduce Motion passes beat 0, so every time-dependent term is constant: two frames are bit-identical.

## Fail-closed paths

| Failure | Result |
|---|---|
| Progress decode refused | typed `LevelProgressError`; caller uses `LockProgress.fresh` and the reason code |
| Opening a locked or unknown level | typed `LevelOpenRefusal` and sentence; nothing changes |
| Solver throws or `undecided` | the shared "No answer was found in time …" sentence; play unchanged |
| Witness needs more turns than are left | the shared not-enough-moves sentence; play unchanged |
| Clue variant fails to compile | the lit drawing's fallback to Lambert; with clues on, the panel note is shown |
| Clue cell not finite and positive | `HueClueUniforms` writes `u_clues` 0; no clue |
| An adopter's hint, tutorial or progress pin changes | its pinned tests fail; the delegation is not installed |
| A first view misses the 22-point margin | the first-view test fails; an amendment decides the framing change |

## Pre-mortem: Chromatic logic visual complexity

**The failure pictured:** on gl-082 six wheels of twelve sectors fill a lock whose outermost ring is about 8 world units
across; a portrait first view puts a sector block at a few dozen points; the glyph cell of 0.16 on a tinted glass
block (glass tint share and thin-film sheen) loses contrast exactly where the sheen is brightest at grazing angles;
pegs are small (head radius 0.07) and the held ones glow, so the bloom washes the darkening out; and two neighbouring
blocks at a clash carry identical glyphs that the eye may read as one block.

**Mitigations here:**

- The clue darkens the linear colour before the cap and the glow pass, so the darkened cells also emit less: the glyph
  survives the bloom as darker cells of the core.
- A block spans about three cells radially and more than two along its arc on the outermost wheel, so one whole glyph
  is always on the block; the blocks' gaps (block share 0.90) separate two equal glyphs.
- Pegs carry a cell the size of their head, so a peg shows one glyph seen from above, the view the first view takes.
- Comparisons that decide the lock are made between a peg and the block under it at the same spoke: the two glyphs
  sit side by side.
- Under Reduce Motion the belt pulse is held at beat 0, so nothing near the glyphs moves.
- Every clash is also spoken per wheel and every pin's hues per pin, so speech remains a channel independent of
  sight.
- The stills of gl-021, gl-061 and gl-081 are the early warning. A failing greyscale still blocks the gate, and the
  cells are not tuned by eye.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, `LockShading`, `InputMap`, interaction test helper, docs, baselines, manifests | commits |
| Agent A | L1 and L2 sources and tests | shared lifts (first) |
| Agent H1 | Helix, Ripple, Prism `Feedback` and `Tutorial` | delegate to L1, L2 (after A) |
| Agent H2 | Archipelago, Spires `Feedback` and `Tutorial` | delegate to L1, L2 (after A) |
| Agent B | Locksmith `Progress`, `Tutorial`, `Feedback` | Locksmith pure models (after A) |
| Agent C | three Locksmith core test files and fixtures | Locksmith host tests |
| Agent D | `GradientLocksmithClues.swift`, `GradientLocksmithCluesTests.swift` | clue set and comfort |
| Agent E | `GradientLocksmithFirstViewTests.swift` | 200 first views, pins, clash values |
| Agent F | `Shaders`, `LitDrawing`, `GuideViews` | iOS (after D) |
| Agent G | `GradientLocksmithGuideTests.swift` | simulator tests and stills |

Agents draft in `scratchpad/g0607/<letter>/`. They do not build or commit. The lead installs, builds, retests, ticks
and commits.

## Analysis amendments (2026-12-06)

Checked against the source of `Package.swift` (the Locksmith and Spires targets), `GuideComfort.swift`
(`GuideRefusalCue`, `GuideCelebration.cue`), `HueClueUniforms.write`, `vc/hueclue.glsl`, `LockPinUniforms` (the
packed pins), `GradientLocksmithShaders` (programs 0 … 7, `programSources`), `GradientLocksmithSolver`
(`LockSolverResult`, `LockWitness`), `HintLadder.maximumLevel` and the five adopters' `hint` functions.

- **A1 (packages):** `LockComfortMapping.notice` calls `GuideSentences.clueNotice` (VisualCoreSimulation), which
  GradientLocksmithScene did not link (Spires' Scene links both). Scene gains VisualCoreExperience and
  VisualCoreSimulation. Technical Context and T-002 corrected.
- **A2 (AccessibilityChoice):** the type exists in both VisualCoreSimulation and VisualCoreExperience; a Scene file
  importing both must not name it unqualified. Locksmith Scene needs only `GuideComfort`, `GuideRefusalCue` and
  `GuideCuePresentation`; the rationale is corrected.
- **A3 (first-view points):** SC-008 named "peg head centre"; clarification 4, research D1 and US5 name the top of
  every peg head. SC-008 aligned.
- **A4 (route mappings):** Harmonic Helix answers an ended solve with `.none`, a refused or undecided solve with
  `.notFound` and an unsolvable one with `.noAnswer`; the route's cases map onto those unchanged. The Locksmith
  solver's `trivial` carries a witness and `undecided` its work; both map onto the payload-free outcome cases.
  Research D2 records it.
- **Verified unchanged:** the packed pin value is the shown hue + 1 when held and −(demanded hue + 1) when unheld,
  so |p| − 1 is the demanded hue in both cases (the clue design of D4); `HueClueUniforms.write` takes one cell
  per call, so the wheel and pins clue programs each write their own; `vc_hueClueSurface` rounds a raw step,
  which `u_hues` and the pins carry; the Spires clue programs include `vc/hueclue.glsl` only under their
  `#ifdef`, the pattern D9 follows.
- **A5 (clue order, found in implement):** the class caps sit inside `LockShading.linear` and `lock_shadeLinear`, so
  "before the cap" in §Per-fragment hue clue and T-017 reads "after the class cap, before the fit and encode" (the
  Spires order). Darkening only lowers luminance, so every cap still holds; GPU and twin apply it at the same point.
- **Stale assumptions to verify before execution:** T-001's baseline (`git diff 9c98c6ed7..HEAD -- Packages` empty);
  the R03-G06-06 lit and input digests as pinned at its record; no newer adopter change since R03-G06-06.

## Complexity Tracking

None. The shared additions are a new generic route type and one extension of the shared progress; no dependency edge
is added to VisualCore.
