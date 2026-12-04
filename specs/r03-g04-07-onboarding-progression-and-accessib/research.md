# Research: R03-G04-07 — Harmonic Archipelago onboarding, progression and accessibility

Every decision below starts from the recommended option and the existing project pattern (R03-G02-07 Ripple
Clockwork, R03-G03-07 Prism Symphony). Public APIs were read in code on 2026-12-04.

## D1 — Where the aspect-aware first view lives

- **Decision:** three new functions in `VisualCoreScenes/SphereFraming.swift`: `authoredDistance(radius:aspect:)`,
  `authoredCamera(centre:radius:aspect:)` and `orbitLimits(centre:radius:aspect:)`. For an aspect a ≥ 1, or one that
  is not finite or not positive, they return exactly the values of the existing `authoredCamera(centre:radius:)` and
  `orbitLimits(centre:radius:)`, by calling them. Below 1 the aspect is clamped to 0.25 and the distance is
  d = 2.2 r · sin(π/6) ÷ sin(atan(tan(π/6) · a)); the camera keeps yaw, pitch, field of view and near 0.5 r, with far
  d + 1.8 r; the limits keep yaw and pitch ranges, with distance 1.2 r … max(4 r, d · 4 ÷ 2.2) and authored distance d.
- **Rationale:** every round-three game frames its bounding sphere through `SphereFraming`, and all of them meet the
  same portrait phone; a game-local formula would be copied by the next game (rule 13). Keeping the two-argument
  functions untouched keeps every adopter's pins without a rerun.
- **Alternatives rejected:** a defaulted `aspect` parameter on the existing functions (changes their signatures in the
  API baseline); a wider field of view in portrait (distorts islands, changes the look); fitting the bounding box
  (the first view would depend on yaw); no clamp (a → 0 gives an unbounded distance).

## D2 — Lifting the per-part clue uniform writer

- **Decision:** a new `SurfaceClueUniforms` enum in VisualCoreRendering with the four uniform names and
  `write(_ program: ShaderProgram, shape: ClueShape?, pattern: CluePattern, cell: Double)`, the exact body of Helix's
  and Ripple's `setClue` (write `u_clueOn` 1, shape, pattern and cell only for a shape and a finite cell > 0, else 0,
  0, 0, 0). Helix's and Ripple's `setClue` keep their names and delegate.
- **Rationale:** Archipelago would be the third copy of the same four writes; the owner's 2026-12-03 ruling lifts any
  helper a second game would copy. The writes, their order and their values are unchanged, so the Helix and Ripple
  frames are bit-identical; one look parity run of each on `sim-27.2` confirms it.
- **Alternatives rejected:** a third private copy (rule 13); moving the clue term into a shared GLSL function beyond
  `vc_clueSurface` (the term is one line per game and depends on each game's linear colour).

## D3 — Archipelago progress rules

- **Decision:** `ArchipelagoLevelRules: LevelProgressRules` with ids `ha-001` … `ha-100` from the curriculum, band
  size 20, the 8 idea-card ids (`ha-021`, `ha-022`, `ha-041`, `ha-042`, `ha-061`, `ha-062`, `ha-081`, `ha-082`),
  tutorial length 4 and reason code `r3-g04.progress`; typealiases `ArchipelagoProgress` and `ArchipelagoLevelList`.
- **Rationale:** identical to `PrismLevelRules`; the shared rule opens levels and the shared codec encodes them.
- **Alternatives rejected:** a game-local progress type (duplicate).

## D4 — Clue assignment

- **Decision:** clarification 1. Bridge b takes [circle, triangle, square, diamond, star][b]; membranes solid while
  held and stripes while unsafe in the drawn setting; stone groups dots; storms plus crosshatched. Cells: membrane
  `stripWidth` 0.30; stones 0.5 × the smallest stone radius of the bridge; storms 0.5 × the smallest capsule radius of
  the level. Darkening 0.45, antialias 0.08. Islands carry none.
- **Rationale:** the verdict is the information the colour carries; shape names the bridge, pattern names the
  verdict. Five catalog bridges at most, so five shapes suffice.
- **Alternatives rejected:** hexagon (reads as a circle); a clue per stone (stones are one merged part); clues on
  islands (crowns and rocks are already shapes, and islands are spoken).

## D5 — Status sentences

- **Decision:** a fixed table keyed by status kind with the exact texts of US3 scenarios 1 … 4 (missed stone, touched
  storm, crossing, solved, out of moves, impossible); numbers 1-based. On a level with drift above 0 the three block
  sentences add " at tick t + 1 of 7" before the full stop. One sentence per status.
- **Rationale:** the status already carries the bridge, stone, volume and tick; a table keeps the sentence testable
  (SC-003).
- **Alternatives rejected:** free composition from parts (untestable wording).

## D6 — Hints

- **Decision:** `HarmonicArchipelagoSolver.solve(level, start: current)` once per request; level 1 names the island of
  the witness's first tune, level 2 adds the control (crown for the phase, rock for the mode) and the direction, level
  3 the target place (1-based) and the number of tunes, the shorter way round. Special sentences: solved, failed,
  `undecided`, unsolvable and not enough moves; the fastest-answer cost is the number of controls whose target differs.
- **Rationale:** the Prism pattern; the witness gives an exact, solver-proven answer.
- **Alternatives rejected:** caching witnesses across settings (memory without need; one solve is bounded).

## D7 — Tutorial

- **Decision:** `TutorialContract` `harmonic-archipelago-basics` with `tune` (`.move`), `check`
  (`.solveLevel("ha-001")`), `back` (`.solveLevel("ha-002")`), `free` (`.acknowledge`); instructions only on levels 1
  and 2 while the tutorial setting is on; restore by replaying events up to the stored step.
- **Rationale:** the shared contract; ha-001 teaches one bridge, ha-002 tuning back.
- **Alternatives rejected:** a step per control kind (the rock is taught by the hint on ha-002).

## D8 — Reduce Motion and Reduce Flashing

- **Decision:** `ArchipelagoComfortMapping` maps `shakeIsland` and `lockIsland` to the shared outlined refusal under
  comfort, `flashBudget` to the outlined counter, holds the beat and the membrane tick at 0 under Reduce Motion
  (`setReduceMotion(true)`, already in the drawing) and makes camera glides instant. The celebration is
  `GuideCelebration` with the reduced curve; the glow graph uses `GlowSetting.graph(reduceFlashing: true)`.
- **Rationale:** the shared comfort, already used by three games.
- **Alternatives rejected:** a game-specific flash limit.

## D9 — First view in the interaction

- **Decision:** `HarmonicArchipelagoInteraction.init(level:snapshot:settings:aspect:)` with `aspect` defaulting to 1;
  the limits come from `orbitLimits(centre:radius:aspect:)`. A viewport change with a new aspect re-frames only while
  the orbit is still at its authored view; a moved camera keeps its orbit and gains the new limits.
- **Rationale:** the default keeps the R03-G04-06 transcripts (844 × 390, aspect above 1) and digest unchanged.
- **Alternatives rejected:** re-framing on every viewport change (jumps a camera the player moved).

## D10 — Fixtures and stills

- **Decision:** `CoreTests/Fixtures/progress-fixtures.json` in the Prism form (6 valid progresses with pinned
  SHA-256, 5 malformed with their typed errors). Stills per runtime in `docs/apps/harmonic-archipelago/stills-guide/`:
  ha-021, ha-041 and ha-081 with clues on (greyscale-checked), the reduced celebration end frame of ha-001 and the
  first view of ha-041 at 390 × 844, each PNG with `SHA256SUMS`, compared across runtimes within 2/255.
- **Rationale:** the R03-G03-07 evidence form; the portrait still is counterexample 3.
- **Alternatives rejected:** host-rendered images (not renderer output).

## Amendment log (analyze, 2026-12-04)

- D5: the sentence reads the failing tick from `HarmonicArchipelagoField.judge(_:settings:)` (plan A2); the hold
  length gives the "of 7".
- D4: stone parts exist only for bridges with stones, each indexed by its bridge, and the storm is one part (plan A5,
  I1).
- D9 and the contract: names aligned to the source (plan A1); package edges corrected (plan A3).

## Amendment log (implement, 2026-12-04)

- D4: the island bridge clause reads the bridge elements' setting, the preview while a count is pending (plan I2).
- D6: hint case and control names as built (plan I3).
- D8: the comfort mapping adds `beat(_:comfort:)` and the two `notice` forms (plan I4).
