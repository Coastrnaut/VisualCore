# Research: R03-G01-07 — Harmonic Helix: Onboarding, progression and accessibility

**Date**: 2026-12-03 · **Spec**: [spec.md](spec.md) · **Plan**: [plan.md](plan.md)

## §0 Public APIs checked in code (read-only, 2026-12-03)

- `TutorialContract(id:steps:)`, `TutorialContractStep(id:textKey:condition:)` with conditions `move`, `moves(n)`,
  `solve`, `solveLevel(id)`, `acknowledge`; `TutorialContractProgress(contract:)`, `currentStep(in:)`,
  `apply(_:in:) -> Bool`, `skip(in:)`, `restart()`; events `moved`, `solved(id)`, `acknowledged`
  (VisualCoreSimulation). The progress has no public initialiser for a later step.
- `ClueShape` (circle, square, triangle, diamond, hexagon, plus, ring, star), `CluePattern` (solid, stripes, dots,
  crosshatch), `SurfaceClue.coverage(position:normal:cell:shape:pattern:antialias:)` (VisualCoreParameters) and its
  GLSL twin `float vc_clueSurface(vec3 pos, vec3 n, float cell, int shape, int pattern, float aa)` in
  `vc/clue3d.glsl` (VisualCoreRendering), held equal by `SurfaceClueParityTests`.
- `FlashLimiterModel(limitPerSecond: 0.3)` with `step(measured:dt:)` (VisualCoreEffectsGraph); `EffectScene` appends
  the limiter as its last pass when `reduceFlashing` is set.
- `ShellPreferences.reduceMotion` and `.reduceFlashing` (`AccessibilityChoice`: system, on, off) and `.colorVision`
  (VisualCoreExperience / VisualCoreSimulation).
- `HarmonicHelixSolver.solve(_:start:budget:)` → `solved(HelixWitness)`, `trivial`, `unsolvable`, `undecided`;
  `HelixWitness.target` and `.turns` (unit turns `HelixMove`).
- `HelixCurriculum.load()` and `entries` (100; band, level, witness target and turns, moves, contrast, idea, note);
  `StableHash.sha256Hex`.
- The lit vertex stage passes `v_normal` and `v_toViewer` only; the fragment is per part class with `u_role` and
  `u_highlight`. The unlit drawing (`HarmonicHelixGeometryDrawing`) uses the shared `MeshRenderer` with one flat
  colour per part and no game GLSL.

No VisualCore or VisualCoreRendering source changes. No ADR is needed.

## D1 Where each piece lives

- **Decision:** progress, opening rule, level list, tutorial and feedback (hints and sentences) in
  `HarmonicHelixCore` (they read only the rules, the solver and the catalog); clue set, comfort resolution and the
  celebration curves in `HarmonicHelixScene` (they read shapes and the look); views and shader edits in
  `HarmonicHelixExperience`.
- **Rationale:** the Core already owns the catalog and the solver and is host-testable; clues are presentation.
- **Alternatives:** everything in Scene (Core facts would depend on rendering types); a new target (no need).

## D2 Clue drawing in the lit path

- **Decision:** the lit vertex stage adds `out vec3 v_world` (the world position). The fragment adds
  `uniform int u_clueShape; uniform int u_cluePattern; uniform float u_clueOn; uniform float u_clueCell;` and, after
  shading, `c *= 1.0 - 0.45 * u_clueOn * vc_clueSurface(v_world, n, u_clueCell, u_clueShape, u_cluePattern, aa)`
  before the clamp and encode. `aa` is fixed at 0.08 cell units. `u_clueCell` is 2 × the level's tube radius. The CPU
  twin `HelixShading.shade(…, clue:)` applies the same factor to the linear colour before clamping. With
  `u_clueOn = 0` the frame is bit-identical to R03-G01-05/06 (the term multiplies by 1.0).
- **Rationale:** reuses the shared clue shapes and their tested GLSL twin; one multiply; no new geometry, so the
  R03-G01-04 scene digest stays pinned.
- **Alternatives:** decals (digest change), a texture atlas (asset path), a clue post-pass (second effect chain).

## D3 Clues on the unlit fallback

- **Decision:** the fallback keeps the shared `MeshRenderer`. With clues on, the flat colour of spiral s and of its
  rings is its role colour scaled to a target relative luminance of 0.12, 0.30 and 0.55 (s = 0, 1, 2); volumes and
  markers are unchanged. With clues off, colours are exactly R03-G01-04's.
- **Rationale:** the fallback exists to be minimal; a game GLSL there would defeat it. Distinct lightness keeps
  ownership visible in greyscale.
- **Alternatives:** a clue shader in the fallback (a second program path to keep alive); no clue on the fallback
  (breaks colour-independence exactly when rendering is degraded).

## D4 Tutorial progress restore

- **Decision:** the game stores the step index n (0 … 4). Restoring replays the first n canonical events
  (`moved`, `solved("hh-001")`, `solved("hh-002")`, `acknowledged`) into a fresh `TutorialContractProgress`, which
  lands exactly on step n because each condition is met by its event.
- **Rationale:** the shared progress has no public later-step initialiser; replay keeps it unchanged (no ADR).
- **Alternatives:** a shared initialiser (VisualCore change for one caller); a game copy of the progress (duplicate).

## D5 Opening rule and level list

- **Decision:** `open(n)` ⇔ n = 1, or `solved(n − 1)`, or n = 20b + 1 with b ≥ 1 and at least 10 solved in band b
  (levels 20(b − 1) + 1 … 20b). The list is recomputed from the progress (O(100)); there is no stored "open" set.
- **Rationale:** a pure function of the solved set cannot drift; the band rule prevents a dead end.
- **Alternatives:** an open-ahead window of 3 (more state, harder to explain); every level open (no progression).

## D6 Hints

- **Decision:** `hint(level k)` solves from `play.state.steps` with the default budget.
  - `solved(witness)`: s = the spiral of `witness.turns[0].dial`, direction = the sign of the first turn,
    target = `witness.target[dial]`. Level 1: "Work on spiral s+1 (shape)." Level 2: "Turn dial d+1 of spiral s+1
    up." (or "down"). Level 3: "Set dial d+1 of spiral s+1 to step t." Before that, if the number of dials whose
    step differs from the witness target exceeds the moves left, the "Not enough moves left …" sentence.
  - `trivial`: "The braid is ready: press Check."; `unsolvable` and `undecided`: the fixed sentences of the spec.
  - Hint level resets to 0 after any accepted action, undo, redo or restart (the caller reports them).
- **Rationale:** the witness is minimal by unit turns, so its target is a nearest answer; a `set` reaches it in one
  move. Showing level 3 clears the play's "unaided" flag.
- **Alternatives:** a separate hint search (a second solver); hints from the stored start witness only (wrong after
  the player moves).

## D7 Status sentences

- **Decision:** a fixed table keyed by status kind; numbers shown from 1; `volume` names the contact's spiral and
  volume; `heldOnly(t)` names t of 6. Ordinals "first … fourth" for ring order 0 … 3.
- **Alternatives:** the canonical block text ("ring 1 0", for tests only, not players).

## D8 Celebration curves and refusal cues

- **Decision:** `HelixCelebration.glowFactor(t:reduced:)`: normal = 1 + 0.6 · smoothstep pulse (up 0.15 s, down to
  0.6 s); reduced = 1 + 0.25 · min(t / 1.0, 1). Refusal cues under Reduce Flashing: `flashBudget` →
  `outlinedCounter(1.0 s)`; under Reduce Motion: `shakeDial` → none, camera glides → cut. Measurement: the reduced
  curve's mean luminance proxy (factor − 1) / 0.6 · 0.25 sampled at 60 Hz through `FlashLimiterModel` is never
  clipped.
- **Drawing (amended at analyze):** the lit drawing applies the factor through the existing emission multiplier:
  `setCelebration(factor:)` writes `u_highlight = factor` on every spiral part (the selection is empty once a level
  ends), and 1 restores the R03-G01-06 behaviour. The glow follows the emission, so no new uniform is needed.
- **Reduce Motion (amended at analyze):** `HelixComfort.cameraTransition` is `.cut` under Reduce Motion, else
  `.glide(0.35 s)`; `HelixComfort.spinInterpolation` is false under Reduce Motion (the rule spin is drawn at each
  tick's position), else true.
- **Alternatives:** no celebration under Reduce Flashing (no feedback).

## D9 Progress encoding

- **Decision:** clarification 5's canonical JSON, produced by hand-ordered writing (not `JSONEncoder`, whose key
  order and escaping are not a contract); digest = `StableHash.sha256Hex` of the bytes; a decode parses with
  `JSONSerialization` and re-checks every rule; the largest accepted input is 16 KiB.
- **Alternatives:** `JSONEncoder` with `.sortedKeys` (escaping of "/" differs between platforms' versions).

## D10 Views

- **Decision:** UIKit, like the R03-G01-06 input view: `HarmonicHelixLevelListView` (a scroll view of 5 band sections,
  each a grid of 44-point buttons scaled with `HUDScale`) and `HarmonicHelixGuideView` (a wrapping label for the
  instruction, idea card or feedback, an acknowledge button, a hint button). They take models and report choices by
  closures; they never apply actions. Announcements go through `UIAccessibility.post(.announcement)`.
- **Alternatives:** SwiftUI (the game's other iOS pieces are UIKit; mixing adds hosting glue before the presenter).

## D11 Fixtures and stills

- **Decision:** `CoreTests/Fixtures/progress-fixtures.json` (schema 1): 6 solve sequences with expected open sets and
  6 valid progresses with expected digests, 5 malformed progresses with expected errors. Stills: clue frames of
  hh-001 (1 spiral), hh-041 (2) and hh-061 (3), lit, clues on; the reduced celebration end frame of hh-001; stored
  under `docs/apps/harmonic-helix/stills-guide/<runtime>/` and compared with `scripts/compare_stills.py`.
