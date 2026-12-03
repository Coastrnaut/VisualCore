# Research: R03-G02-07 — Ripple Clockwork: Onboarding, progression and accessibility

Date: 2026-12-03. Every decision was checked against the public APIs in code on that date. Each entry: decision,
rationale, alternatives rejected.

## D1 — Where the shared progression lives

- **Decision:** `Packages/VisualCore/Sources/VisualCoreSimulation/LevelProgression.swift`: the protocol
  `LevelProgressRules` (static `idPrefix`, `levelCount`, `perBand`, `bandOpening`, `finishedStep`, `cardIDs`,
  `reasonCode`, `completeHeader`), the generic value `LevelProgress<Rules>`, `LevelOpenRefusal`, `LevelProgressError`,
  `LevelState`, `LevelListEntry`, `LevelList<Rules>` and `HintLadder`.
- **Rationale:** VisualCoreSimulation already holds `TutorialContract`, which every game's onboarding uses, and it
  already depends on VisualCoreMath (`StableHash`). Both game cores already depend on it, so no new edge is needed.
  A protocol of static rules keeps `HelixProgress.fresh`, `HelixProgress.decode` and `HelixProgress.id(of:)`
  spelled exactly as today through a typealias.
- **Rejected:** VisualCorePersistence (storage is R03-G0x-08's; this is the value, not the store); a rules value
  stored inside each progress (Equatable and the encoding would have to ignore it, and `fresh` could not be static).

## D2 — Where the shared comfort lives

- **Decision:** `Packages/VisualCore/Sources/VisualCoreExperience/GuideComfort.swift` with `GuideSettings`,
  `GuideSystemFlags`, `GuideComfort`, `GuideCameraTransition`, `GuideRefusalCue` (`shake`, `lock`, `flashBudget`,
  `none`), `GuideCuePresentation` (`shake(s)`, `wobble(s)`, `pulse`, `outlinedCounter(s)`, `none`) and
  `GuideCelebration`.
- **Rationale:** the comfort resolves the shell's `AccessibilityChoice`, which is VisualCoreExperience's (a second
  enum of the same name lives in VisualCoreSimulation; Helix uses the shell's). The `lock` cue is new for Ripple's
  `lockGear`; Helix never produces it, so Helix's mapping is unchanged.
- **Rejected:** VisualCoreScenes (has no `AccessibilityChoice`); one `RejectCue` shared by both games (their rule
  kernels own their cue enums since R03-G0x-01; the comfort maps them).

## D3 — Helix adoption without changing a byte

- **Decision:** `HelixLevelRules` (prefix "hh-", 100, 20, 10, 4, the 8 cards, "r3-g01.progress", "Every braid
  threaded") and typealiases for every public Helix progression and comfort name. `HelixCelebration` stays an enum
  whose constants and `glowFactor` forward to `GuideCelebration`, and whose `cue(_:comfort:)` maps `shakeDial` →
  `shake`, `flashBudget` → `flashBudget`, `none` → `none`.
- **Rationale:** the shared code is a move of the Helix code with the constants turned into rules, so the encoding,
  opening rule, refusal order and sentences are identical. The Helix progress, save, guide and presenter tests and
  the pinned digests are the proof.
- **Rejected:** leaving Helix on its own copy (the owner's reuse ruling); a wrapper struct (forwards 15 members for
  no gain).

## D4 — The hint ladder

- **Decision:** `HintLadder` (value): `level` 0 … 3, `aided` Bool. `advanced()` raises the level by one up to 3 and
  sets `aided` when it reaches 3; `reset()` returns the level to 0 and keeps `aided`; `newPlay` is `HintLadder()`.
- **Rationale:** spec clarification 10 (a restart does not clear aided). Helix's view keeps its own `hintLevel`
  property (view state, sealed in X-R03-G01); the ladder is the pure model the Ripple guide view and later games use.
- **Rejected:** clearing aided on restart (would let a player read the answer and claim unaided).

## D5 — Ripple clues

- **Decision:** nodes by order: circle, triangle, square, hexagon, all solid; capsules: plus, crosshatch; the gear
  driven by dial d: diamond, star, ring, all striped. Cells: node 0.5 × radius, capsule 0.5 × radius, gear ring 2 ×
  tube radius. Antialias 0.08. Darkening 0.45. Unlit fallback relative luminance: nodes 0.55, dial gears 0.30,
  capsules 0.12. No clue on the path, the particle, the sheet or gears without a dial.
- **Rationale:** spec clarifications 1 and 8. Corner count grows with order (0, 3, 4, 6). No node pattern equals the
  capsule pattern, so goal and hazard differ even if the shape is not resolved.
- **Rejected:** decals, text in the scene, hue shifts (spec clarification 1).

## D6 — Status sentences

- **Decision:** `solved` → "The wave point holds in every node, in order: solved."; `missedNode(order k, tick t)` →
  "The wave point misses node k+1 at tick t."; `touchedVolume(contact)` → "The wave point touches capsule v+1 at
  tick t." (the contact's volume and tick); `noMovesLeft` → `SceneAnnouncements.outOfMoves`; `impossible` → "This
  clockwork has no answer."; `playing` → no sentence (nil).
- **Rationale:** one sentence per check outcome, numbers from 1, no colour words.

## D7 — Hints

- **Decision:** `ClockFeedback.hint(level:play:ladderLevel:)` → `ClockHint`: `control(Control)`,
  `direction(Control, forward: Bool)`, `dialTarget(dial:step:)`, `selectorTarget(selector:ratio:shifts:)`, `ready`,
  `notEnoughMoves`, `noAnswer` (undecided), `notFound` (unsolvable), `solvedAlready`, `failed(ClockFailure)`, `none`.
  The witness's first move gives the control and direction. Cost from the current state = changed dials + Σ |Δ
  selector index|; above the moves left → `notEnoughMoves`. Level-3 dial target "Set dial d to step s.", selector
  target "Shift selector k to ratio r (n shifts).".
- **Rationale:** spec clarifications 6 and 9; selectors have no `set`.
- **Following the level-3 hint (SC-004):** a dial target is one `set`; a selector target is n `shift`s; then commit.
  This is the minimal action count, so it fits the budget whenever the witness does.

## D8 — Tutorial

- **Decision:** `TutorialContract(id: "ripple-clockwork-basics")`, steps `turn` (.move), `check`
  (.solveLevel("rc-001")), `order` (.solveLevel("rc-002")), `free` (.acknowledge), texts of US1; `restore(step:)`
  by replaying the events for steps below; instruction only on rc-001 and rc-002 with the tutorial on; idea cards on
  the 8 levels of `ClockLevelRules.cardIDs` with the catalog notes.

## D9 — Reduce Motion preview step

- **Decision:** `ClockComfortMapping.previewStepTicks(comfort:)` = 16 under Reduce Motion, else 1. The presenter (X
  gate) advances the drawn tick by that step.

## D10 — Fixtures

- **Decision:** `RippleClockwork/CoreTests/Fixtures/progress-fixtures.json`: 6 valid progresses with pinned digests
  and open sets, 5 malformed ones with their expected errors; 6 solve sequences. Synthetic data only.

## Amendment log (analyze, 2026-12-03)

Checked against the catalog resource and the sources on 2026-12-03.

1. Capsules per level: the catalog's largest is 4, not 3 (spec Limits corrected). Node radii span 607 … 6,140 units
   and capsule radii 1,024 … 6,106 (spec clarification 8 corrected); per-part cells keep every part at two or more
   cells.
2. Gear labels: R03-G02-06 names controls "phase dial" and "ratio selector" and a gear may carry both; the new label
   keeps those words and adds the dial number and shape (spec US4 scenario 3, FR-009, T-021 corrected). Values
   are unchanged, so the R03-G02-06 transcripts and digest 354cec8a… stay valid.
3. SC-004 feasibility: the largest ratio of (changed dials + selector shifts from the start) to the budget over the
   100 levels is 0.45, and no witness exceeds its budget, so following the level-3 hint always fits.
4. API baseline: one file, `docs/api/visualcore-public-api.txt`, kept by `scripts/check_public_api.py`; docs by
   `scripts/check_documented_api.py` (T-007 names them).
5. `GuideCuePresentation.wobble` is new; Helix has no `switch` over its cue presentation, so the typealias adds no
   Helix edit.
6. Unique mechanic and shader signature (archived prompt): the mechanic stays timed node holds by summed gears
   (R03-G02-01); the signature stays the spectral ripple sheet (R03-G02-05). This feature adds only the shared clue
   term behind a uniform branch; with clues off the frame is bit-identical.
7. Stale assumptions to recheck before implement: `ClockShading.shade` signature (T-017); `ringTubeRadius(_:reach:)`
   in `RippleClockworkSceneCompiler` (cells); `vc/clue3d.glsl` include path as used by Helix (T-019); no `v_world`
   varying exists yet in Ripple's shaders.

## Implement amendments (2026-12-03)

1. **Shared views (owner reuse ruling).** Helix's `HarmonicHelixGuideView` is game-independent and its
   `HarmonicHelixLevelListView` depends only on the progress, so a Ripple copy would duplicate them. Both move to
   `Packages/VisualCoreRendering/Sources/VisualCoreUI/` as `GuidePanelView` and `LevelListView<Rules>` (generic over
   `LevelProgressRules`), drafted by agent J. Helix keeps its names as typealiases (agent I) and its guide tests run
   unchanged; Ripple uses `typealias RippleClockworkGuideView = GuidePanelView` and
   `RippleClockworkLevelListView = LevelListView<ClockLevelRules>`. VisualCoreUI gains the VisualCoreSimulation
   product if it lacks it. API baseline and reference regression cover the VisualCoreRendering change too.
