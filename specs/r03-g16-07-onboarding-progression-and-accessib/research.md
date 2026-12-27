# Research: R03-G16-07 — Color Vaults onboarding, progression and accessibility

Phase 0 of [plan.md](plan.md). Sources were read on 2026-12-26. "Model" is the planning model g1607; its numbers are
predictions. Nothing here is built.

## D0 — The planning model

`g1607_model.py` uses the Python standard library only and reads the stored curriculum and the shader source. The lead
keeps it in `.autonomy/private/lead-scripts/g1607` and runs it once in T-R03G1607-002, without a run-check (tasks P7).
It runs from the repository root in under one second and ends with `RESULT PASS` (66 checks). Its anchors to facts:

- It recomputes the curriculum digest `933083ea…3498`, which the Core tests pin.
- Its ring extents on the five fixture levels at 390 × 844 are 58.16 … 65.55, 21.06 … 23.55 and 7.87 … 8.42 points. The
  recorded R03-G16-06 probe gave 58.17 … 65.55, 21.06 … 23.56 and 7.87 … 8.42, so its layout, bounds and camera agree.
- Its uniform counts for the seven built part programs equal the measured 41, 29, 28, 28, 16, 44 and 31.
- The digest of a fresh progress equals the one pinned for the earlier games.

Checks that must fail do fail: a changed budget, a wider filter arc (24 levels break), one turn fewer, a band opening
of 9, a removed uniform declaration, fourteen target slots, a landscape distance in portrait, marks compared by shape
alone, and a full pulse against the limiter.

Not modelled: glow, tone mapping, occlusion by other parts, antialiasing of the frame, and any Swift behaviour.

## D1 — Lessons, witnesses and hints

- **Finding (model).** All 100 stored witnesses solve only at their last turn; all contrasts give their stored reason;
  every level has one answer in 40,800 settings; the witness is the shortest and lies in the order gates ascending,
  shorter way, up on a tie. When a gate's turns are done its room shows its final hue. The ten lessons have the moves
  and budgets of the spec's table.
- **Decision.** Hints come from `ColorVaultsSolver.solve` at the current setting through `GuideHintRoute`. Following
  level 2 solves all 100 levels within budget. Level 3 names the hue of room k in the witness target.
- **Rejected.** A hint from the stored witness: wrong after any other turn.

## D2 — Sentences

- **Decision.** The kind is the first non-empty list of astray, leaks, clashes. A clash clause follows when another
  kind leads. The longest sentence among the starts and one-turn-past states has 123 characters (cv-023 one
  turn past its start; recounted at implement, 112 before); the panel wraps it.
- **Finding.** No campaign setting fails by a clash alone, and a leak is the only failure on cv-042 alone (11
  settings). The clashing-only and impossible kinds use test levels.
- **Finding.** The first clashing wall often touches chamber 0 (plan R4).
- **Test level for clashing only.** Three rooms, parents −1, 0, 0, source 3, shifts 0, 1, 0, clear filters, target hue 4
  on room 1. Rooms 0 and 2 both show hue 3. As a stored level its start must not solve, which this clash ensures. This
  clash touches chamber 0, so it gives the outer-vault sentence; the same level with shifts 0, 1, 1 (rooms 1 and 2 both
  hue 4) gives "Chambers 1 and 2 are both lit …" (tasks P5).
- **Rejected.** Moving the R03-G16-06 commit text to Core: its texts are pinned and lower case mid-sentence. One phrase
  ("are both lit") occurs in both; that is not worth changing a pinned text.

## D3 — Progress

- **Decision.** `VaultLevelRules` with the shared `LevelProgress`. Fixture names and shapes follow Polar Waveglass.
- **Predicted digests (model), to be confirmed by two host runs:**

  | Progress | Bytes | SHA-256 |
  |---|---|---|
  | `fresh` | 77 | `5db5054222568b026fafe7002ea250243f3af546c8285abec0f9d9651e095455` |
  | `first-solve` | 97 | `6a2720508c6ef5fcf526acba0c0217b5bbd6cfcd503905a0b14ebef98ed0adef` |
  | `chain-1-5` | 142 | `9e6b43b4857e6ae969cb2f26bd7335516974c0f6f6570571c595bfd2b5207bc5` |
  | `band1-skip-card` | 195 | `119a422a2346a2f552d2484d861cc623608de8060f3fb1427a3d9dac07ad12cf` |
  | `band4-skip` | 475 | `16dbec441c626b096a91864e28eab99865f61778faa9a9589c9430fc21405b60` |
  | `all-100` | 1,950 | `e10aac5bc1701b56f85e39a5e87b9e3d47f631cd00822e21db447e9342cf4ed3` |

## D4 — How the marks reach the programs

- **Constraint.** The selected vault program already uses 44 of 44 vectors.
- **Decision.** Four clue classes 9 … 12. The class says "on"; cell share, antialias and darkening are constants in the
  source; the room's centre, radius and hue are already in `u_rooms`. The targets clue classes add `u_targetRooms`.
- **Rejected.**
  - The shared uniform writers `HueClueUniforms` and `SurfaceClueUniforms`: 6 and 4 vectors, over the limit.
  - A switch uniform in the base programs: it changes classes 0 … 8 and their proof of byte-identity.
  - Packing the lit flag into the sign of the radius to win back 12 vectors: it would change the base programs.
  - Room data in the beacon mesh's second texture coordinate: it would change coded meshes for four numbers.
  - The whole `u_rooms` array in the targets program: 48 floats and a chamber index per target, more than 11 vectors.

## D5 — Where a mark lies

- The shared cell maps q ÷ cell to −1 … 1 with corners at whole numbers, so q = 0 is a corner (plan R2). With half a
  cell added the glyph's middle is at the room's centre. A mark of radius about 0.2 r then fits a beacon of
  circumradius 0.30 r, and the next marks start at 0.30 r, outside it.
- On an upward face the shared projection is (x, z), and z grows toward the viewer, so shapes stand upside down
  against the beacon outlines, whose north is −z. Sampling −z cures it (plan R3). Only the triangle shows it.

## D6 — Size and contrast

See plan §Mark size and contrast. Cells per hexagonal floor: 2.6 r² ÷ 0.25 r², about ten. The threshold of 12 pixels
is two samples for each of six pattern periods. It is an estimate; the greyscale stills decide.

The mark is applied before the fit to the display range. A very bright base could become white with and without the
mark; the model finds at least 1.23 : 1 in every case.

## D7 — Celebration and flashing

- **Decision.** Scale three existing components: `u_pool.w`, `u_core.y`, `u_core.z`. These are the solved pool, held
  beacon and held star. Tubes and pointers stay, so moving light does not brighten.
- The reduced ramp rises 0.25 in 1 s. For any frame mean up to 1 its step at 60 Hz is at most 0.00417, below the
  limiter's 0.005. The full pulse would be clipped, which is why Reduce Flashing uses the ramp.
- The solved pools brighten as soon as a preview solves (R03-G16-05). That jump is limited, not avoided (plan R7).

## D8 — First view

| View | Smallest margin (model) | Point |
|---|---|---|
| 390 × 844 | 43.8 pt | cv-072, pointer 2 |
| 844 × 390 | 110.9 pt | cv-054, pointer 3 |
| 320 × 844 (narrow split) | 34.3 pt | cv-072, pointer 2 |
| 820 × 1180 | 101.9 pt | cv-043, pointer 2 |
| 1024 × 1366 | 130.6 pt | cv-043, pointer 2 |
| 1366 × 1024 | 291.2 pt | cv-054, pointer 3 |

**Decision.** No framing change. The test measures the first two rows through `ColorVaultsInteraction`.

## D9 — Reuse check

| Need | Owner used | VisualCore module | New code in the game |
|---|---|---|---|
| progress, list, opening rule, hint ladder | `LevelProgress`, `LevelList`, `HintLadder` | VisualCoreSimulation | constants only |
| tutorial state | `TutorialContract`; `PuzzleTutorialText` | VisualCoreSimulation; VisualCoreExperience | four texts, event mapping |
| hint route, common sentences, counted nouns | `GuideHintRoute`, `GuideSentences` | VisualCoreSimulation | game sentences |
| hue and star marks | `HueGlyphClue`, `SurfaceClueMark`; shared GLSL | VisualCoreParameters; VisualCoreRendering | room-relative point, cell share |
| comfort, cues, celebration | `GuideComfort`, `GuideCelebration` | VisualCoreExperience | cue mapping |
| flash limiter model (tests) | `FlashLimiterModel` | VisualCoreEffectsGraph | none |
| views | `LevelListView`, `GuidePanelView` | VisualCoreUI | names and prefix |
| framing, scene elements | `SphereFramer`, `SceneElement` | VisualCoreScenes | none |
| part drawing | `LitPartDrawing` | VisualCoreRendering | class choice |

The tutorial and comfort files repeat a thin mapping that nine games hold. Its bodies already delegate, so nothing is
lifted here. The room-relative clue point has one user; it moves to the shared code when a second game needs it.

## Decisions kept from earlier records (no new decision record needed)

ADR-0009 (one app), ADR-0010 (constitution 2.0.0). This plan replaces no renderer path and needs no ADR.
