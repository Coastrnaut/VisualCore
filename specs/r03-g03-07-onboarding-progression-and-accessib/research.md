# Research: R03-G03-07 — Prism Symphony: Onboarding, progression and accessibility

Date: 2026-12-04. Every decision was checked against the public APIs in code on that date. Each entry gives the
decision, the rationale and the alternatives rejected.

## D1 — Where the hue-glyph clue lives

- **Decision:** `Packages/VisualCore/Sources/VisualCoreParameters/HueGlyphClue.swift`, beside `SurfaceClue`, whose
  coverage it wraps. VisualCoreParameters gains the dependency `VisualCoreMath`, for `HueGlyph` and `HueStep`.
- **Rationale:**
  - The mapping from a hue glyph to a shared clue is game-independent. Any hue-wheel game that draws hues would copy
    it, so the owner ruling of 2026-12-03 applies.
  - VisualCoreMath has no dependencies, so the new edge forms no cycle.
  - Every module that imports VisualCoreParameters already builds VisualCoreMath.
- **Rejected:**
  - Taking plain ints (`shape:marks:`). This would duplicate `HueStep.glyph`'s rule, step ÷ 3 and step mod 3 + 1, in a
    second module.
  - VisualCoreSimulation. It is not where clues live, and `SurfaceClue` is in VisualCoreParameters.
  - The Prism Scene. A second game would copy it from there.

## D2 — The GLSL twin

- **Decision:** a new shared include, `vc/hueclue.glsl`, over `vc/clue3d.glsl`. It contains the step rounding, the
  shape and pattern switch, and `vc_hueClueSurface`. `ShaderBundleTests` lists it, and a GL parity suite checks it
  against `HueGlyphClue.coverage` within 2/255 on both runtimes.
- **Rationale:** per-fragment derivation (clarification 1) needs the mapping in GLSL. Writing it once in VisualCore
  keeps one copy, as `vc/hue.glsl` does for the wheel.
- **Rejected:**
  - A Prism-only GLSL function. It would be copied by the next game.
  - A 12-entry uniform array. It would be a second copy of the table, uploaded per draw.

## D3 — The fallback notice in the shared panel

- **Decision:** `GuidePanelView` gains a `note` line, an addition that changes nothing while it is nil. Prism sets the
  note to `PrismComfortMapping.fallbackNotice` while the lit drawing reports a fallback and clues resolve on.
- **Rationale:** clarification 5 needs a line beneath the instruction. Any game whose clue lives in the lit path has
  the same need, so the line belongs in the shared view, not in a Prism subclass.
- **Rejected:**
  - Folding the notice into `feedback`. The next check result would overwrite it.
  - A Prism-only overlay label. It would duplicate the panel's layout and Dynamic Type handling.

## D4 — Prism progress rules

- **Decision:** `PrismLevelRules`, with prefix "ps-", 100 levels, bands of 20, band opening 10, finished step 4, the 8
  card ids of the levels whose idea is neither `oneChord` nor `turnBack`, reason code "r3-g03.progress" and header
  "Every chord in tune". Typealiases are `PrismProgress` and `PrismLevelList`.
- **Rationale:** the shared rule is the spec's. The pinned Helix and Ripple digests prove the shared code did not
  change.
- **Rejected:** none. This is configuration only.

## D5 — Clue assignment

- **Decision:**
  - Voice segments: `HueGlyphClue(step:)`, so the shape comes from the glyph and the pattern is solid, stripes or dots
    by its marks.
  - Fixed-root rings: `HueGlyphClue.root` of the root step, crosshatched.
  - The cell is 2 × the tube radius (0.12), the darkening is 0.45 and the antialias is 0.08.
  - Prisms, links and the backdrop carry no clue.
- **Rationale:**
  - The glyph is injective over the 12 steps (R03-G03-01). The clue map is injective too, so two segments carry equal
    clues exactly when their hues are equal.
  - Crosshatch is unused by voices, so a ring root never reads as a voice hue.
  - The darkening and antialias values are the ones Ripple and Helix use.
- **Rejected:**
  - Clues on prisms. A prism's hue offset differs per voice, so one clue would mislead.
  - The ring's mean hue. A sounding ring already shows its chord, and only the root is a demand.

## D6 — Status sentences

- **Decision:** the sentence table of the contract. Rings, prisms and places are numbered from 1, and voices are A, B
  and C.
  - A conflict position k > 0 reads "after prism k", and k = 0 reads "at its source".
  - A hue reads `HueStep.name`.
  - The chord kind reads `ChordKind`'s lower-case name.
- **Rationale:** every sentence is colour-free and names the deciding object, as Ripple's sentences do.
- **Rejected:** naming a colour ("red"). The game's hues are wheel steps, not named colours, and a colour word excludes
  exactly the players the clues serve.

## D7 — Hints

- **Decision:** `PrismSymphonySolver.solve(level, start: current)`.
  - `trivial` gives the hint ready.
  - `solved(w)`:
    - Level 1 is the prism of `w.turns[0]`.
    - Level 2 adds the direction: +1 is forward and −1 is back.
    - Level 3 is the target place of that prism (index + 1 of n) and the number of that prism's turns in the witness.
    - When the number of changed prisms (the sets needed) exceeds the moves left, the hint is notEnoughMoves.
  - `undecided` gives noAnswer, and `unsolvable` gives notFound.
  - A solved play gives solvedAlready, and a failed play gives failed.
- **Rationale:** clarification 3. The witness is the solver's certified fewest-turns answer, and setting every
  changed prism once costs at most as many moves as turning.
- **Rejected:** `fewestSets` as the cost. It may describe another target than the one hinted.

## D8 — Tutorial

- **Decision:** `TutorialContract("prism-symphony-basics")` with `turn` (`.move`), `check` (`.solveLevel("ps-001")`),
  `back` (`.solveLevel("ps-002")`) and `free` (`.acknowledge`). `event(for:)` maps an accepted turn or set to
  `.moved`. A solve gives `.solved(id)` and the acknowledge control gives `.acknowledged`. Undo, redo, restart and
  commit give nil.
  - The instruction shows only on ps-001 and ps-002 while `tutorial` is on.
  - `restore(step:)` replays the events to reach the step.
- **Rationale:** this is the Ripple and Helix shape with Prism's texts.
- **Rejected:** a step for the ring reading. Readings are optional help, not a loop step.

## D9 — Reduce Motion and Reduce Flashing

- **Decision:**
  - Under Reduce Motion, `PrismComfortMapping.beat` returns 0, so the wave and rhythm hold still at beat 0. The cues
    go through `GuideCelebration.cue`, which removes the shake and wobble under Reduce Motion, and the camera cuts
    (`GuideComfort.cameraTransition`).
  - Under Reduce Flashing, the reduced celebration curve is used, `flashBudget` becomes the outlined counter, and the
    glow uses `GlowSetting.graph(reduceFlashing: true)`.
- **Rationale:** clarification 2. Holding b keeps the frame's brightness that of beat 0, so the R03-G03-05 parity
  still describes it.
- **Rejected:** an amplitude of 0 (changes brightness); a slowed beat (still motion).

## D10 — Fixtures and stills

- **Decision:**
  - `PrismSymphony/CoreTests/Fixtures/progress-fixtures.json` holds 6 solve sequences with pinned open sets and
    SHA-256 values, plus 5 malformed documents with their typed errors.
  - The stills are ps-022, ps-041 and ps-061 with clues on, in greyscale for the check, and the reduced celebration end
    frame. They are kept per runtime with a SHA256SUMS file checked by `compare_stills.py`.
- **Rationale:** this is Ripple's fixture shape. The three levels show a shared prism, linked neighbours and a fixed
  root.
- **Rejected:** stills of every band. That would be longer than the short-test rule allows, and three levels cover
  every clue kind.

## Amendment log (analyze, 2026-12-04)

The analysis checked the spec, plan and tasks against the code (read-only) on 2026-12-04. Findings were resolved in
place:

- **A1 (MEDIUM, underspecified):** the position of the hue clause in a value relative to the R03-G03-06 pending
  clause was not stated. **Resolution:** after the current-state words, before the pending clause (contract
  §Accessibility values; T-017). Current-state facts stay together, and the pending preview stays last as in
  R03-G03-06.
- **A2 (HIGH, coverage):** `PrismSymphonyInteractionTests` and `PrismSymphonyInputTests` assert today's values
  exactly (12 assertion lines), and no task owned their update. **Resolution:** the lead owns those expectations
  with T-017. The pinned interaction digest hashes fingerprints and replay digests only, so it does not change.
- **A3 (MEDIUM, inconsistency):** T-019 put the glow-graph check in a Scene test, but the iOS graph
  (`PrismSymphonyLitDrawing.graph(look:reduceFlashing:)`) is not visible there. **Resolution:** the Scene test checks
  the look's `GlowSetting.graph(reduceFlashing: true)`, and agent H checks the iOS graph in T-021.
- **Checked, no change:**
  - `PrismSymphonyScene` lacks `VisualCoreExperience` today, so T-002 adds it.
  - `TutorialEvent` has `moved`, `solved(_)` and `acknowledged`.
  - `SceneAnnouncements.outOfMoves` exists.
  - `ChordKind` raw names are lower-case (`major`, `minor`, …).
  - `PrismSymphonyLitDrawing.fallbackReason` exists for the notice.
  - The level's `root` is 0 … 11 or nil.
- **Coverage:** FR-001 … FR-012 and SC-001 … SC-008 each map to at least one task, and no task is unmapped. No
  constitution conflict was found.

## Implement amendments (2026-12-04)

- **I1 — `PrismGuideFeedback`.** The Scene module already exports R03-G03-06's interaction `PrismFeedback`, so the
  core sentence type of the contract is named `PrismGuideFeedback`; every document of this feature uses that name.
- **I2 — `setComfort(_:)`.** The lit drawing takes the whole `GuideComfort?` instead of a `setReduceMotion` flag, so
  the beat goes through `PrismComfortMapping.beat` with the same comfort as the cues.
- **I3 — `PrismClueSet.ring(junction:level:)`.** A helper beyond the contract gives a junction's root clue straight
  from the level (nil for a ring with no fixed root); `ring(root:)` stays the single mapping.
- **I4 — `refusalCue` is internal.** `PrismComfortMapping.refusalCue` serves the tests and the presenter in the same
  module; the public surface stays `cue`, `beat`, `fallbackNotice` and `notice`.
- **I5 — `setCelebration(factor:)`.** FR-010's reduced celebration needs a writer: the lit drawing scales the voice
  and ring cores (`u_core`) by the factor, as Ripple Clockwork does for its nodes; 1 writes nothing extra, so the
  R03-G03-06 stills stay byte-identical. The presenter that drives it per frame arrives with Prism's X gate.
