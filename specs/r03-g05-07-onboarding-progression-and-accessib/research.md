# Research: R03-G05-07 — Color Alchemy Spires onboarding, progression and accessibility

Every decision below starts from the recommended option and the existing project pattern (R03-G03-07 Prism Symphony,
the other hue game; R03-G04-07 Harmonic Archipelago, the latest). Public APIs were read in code on 2026-12-05.

## D1 — The first view

- **Decision:** no new framing code. The R03-G05-06 interaction already frames with
  `SphereFraming.authoredCamera(centre:radius:aspect:)` and `orbitLimits(centre:radius:aspect:)` (lifted in
  R03-G04-07). A new host test projects the base-top centre of every cell and every tray pad of all 100 levels at
  390 × 844 and 844 × 390 (clarification 5) and checks the 22-point margin and the square-view bit equality.
- **Rationale:** the shared function is the one place the first view is decided; a second formula would be a copy.
- **Alternatives rejected:** a Spires-specific framing (rule 13); fitting the bounding box (depends on yaw).

## D2 — Lifting the hue clue uniform writer

- **Decision:** a new `HueClueUniforms` enum in VisualCoreRendering with the names `u_clues`, `u_clueCell`,
  `u_clueAA`, `u_clueDark`, `u_clueShape`, `u_cluePattern` and `write(_ program: ShaderProgram, on: Bool, cell:
  Double, antialias: Double, darkening: Double, root: HueGlyphClue?)`, the exact body of
  `PrismSymphonyShaders.setClue` (on as 1 or 0, the three floats, the root's shape and pattern raw values or −1 each),
  in the same order through `setIfPresent`. Prism's `setClue` keeps its name and delegates with its `PrismClueSet`
  constants. A cell that is not finite and positive writes the switch 0 (fail closed).
- **Rationale:** Spires would be the second copy of the same six writes; the owner's 2026-12-03 ruling lifts any
  helper a second game would copy. The writes, their order and their values are unchanged, so Prism's frames are
  bit-identical; one run of its look parity and guide suites on `sim-27.2` confirms it.
- **Alternatives rejected:** a private Spires copy (rule 13); reusing `SurfaceClueUniforms` (its shape and pattern are
  per part, while the hue clue is derived per fragment and needs the antialias and darkening uniforms).

## D3 — Spires progress rules

- **Decision:** `SpireLevelRules: LevelProgressRules` with ids `cas-001` … `cas-100`, band size 20, band opening 10,
  the 8 idea-card ids (`cas-021`, `cas-022`, `cas-041`, `cas-042`, `cas-061`, `cas-062`, `cas-081`, `cas-082`),
  tutorial length 4, reason code `r3-g05.progress` and complete header "Every beam arrives"; typealiases
  `SpireProgress` and `SpireLevelList`.
- **Rationale:** identical in form to `ArchipelagoLevelRules` and `PrismLevelRules`.
- **Alternatives rejected:** a game-local progress type (duplicate).

## D4 — Clue assignment

- **Decision:** clarification 1. Beam fragments only: the tube's segment hue, the emitter's source hue and the
  receiver's target hue each give `HueGlyphClue(step:)`; cell 0.09 world units (2 × `beamRadius`), antialias 0.08,
  darkening 0.45. `SpireClueSet` holds the constants and `clue(hue:)`; the shader derives the clue per fragment from
  the hue it already shades, so clue and colour come from one value.
- **Rationale:** the Prism pattern for hue-carrying tubes; equal hues give equal glyphs because the glyph is
  injective over the 12 steps; the glass discs already differ in silhouette (kind + 3 sides).
- **Alternatives rejected:** clues on discs (their tint is a turn, not a beam hue); a root-style crosshatched receiver
  (it would drop the marks and so not tell 3 hues of one shape apart).

## D5 — Status sentences

- **Decision:** a fixed table keyed by status kind: wrong hue "Beam b arrives at hue a but needs hue t." (a the judge's
  arrival, the last trace hue or the source); conflict "<first label> and <second label> both hold kind k at level h."
  (labels as `cellLabel`, first letter lower-cased after the start of the sentence, kind and level from 1); solved
  "Every beam arrives: solved."; no moves left the shared text; impossible "No stacking brings every beam to its
  hue." Playing gives none.
- **Rationale:** each sentence names the place of the failure in the words the VoiceOver elements already use.
- **Alternatives rejected:** naming every differing beam (the judge reports one reason; more would disagree with it).

## D6 — Hints

- **Decision:** clarification 3. `SpireGuideFeedback.hint(level:play:ladderLevel:)` solves from the current stacks
  with the default budget. `solved(w)` or `trivial(w)`: when the current stacks already solve, `.ready`; when
  `w.moveCount` exceeds budget − moves spent, `.notEnoughMoves`; else by ladder level `.plinth(cell)`,
  `.move(cell:kind:)` (kind nil for a lift), `.target(cell:stack:moves:)`. `undecided` and a thrown error give
  `.undecided`, `unsolvable` gives `.unsolvable`, a solved or failed play `.solved` / `.failed`.
- **Rationale:** the witness lifts before it places, so its first move is always applicable; the level-3 count is
  that plinth's share of the witness.
- **Alternatives rejected:** hints from the catalog witness (wrong after the player has moved).

## D7 — Tutorial

- **Decision:** `SpireTutorial.contract` (`place` `.move`, `check` `.solveLevel("cas-001")`, `lift`
  `.solveLevel("cas-002")`, `free` `.acknowledge`) with the US1 texts; events (`event(for:)`, plan A1): accepted place
  and lift → `.moved`, every other action nil; the caller reports a commit that solves as `.solved(id)`; the acknowledge
  control → `.acknowledged`; restore by replaying the step count. Instructions only on cas-001 and cas-002; idea cards
  from the catalog notes.
- **Rationale:** the Prism and Archipelago contracts in the same form.
- **Alternatives rejected:** a per-band tutorial (the idea cards carry those teachings).

## D8 — Reduce Motion and Reduce Flashing

- **Decision:** clarification 2 for the cues (`shakeSpire` → `shake`, `lockSpire` → `lock`, `flashTray` and
  `flashBudget` → `flashBudget`, `none` → `none`, presented by `GuideCelebration.cue(_:comfort:)`; the caller draws a
  `flashTray` presentation on the tray slot). The beat is 0 under Reduce Motion through the existing
  `setReduceMotion`; the camera transition is the shared `GuideCameraTransition` (cut under Reduce Motion). The glow
  graph is the existing `setReduceFlashing`.
- **Rationale:** the shared comfort layer decides; Spires only maps its cue names.
- **Alternatives rejected:** a new shared cue case (every adopter's switch changes).

## D9 — Clue variant programs

- **Decision:** two more program classes in `ColorAlchemySpiresShaders`: `beamClueProgram` 7 (`#define CAS_CLUE`) and
  `beamHighlightClueProgram` 8 (`CAS_HIGHLIGHT` and `CAS_CLUE`); the clue uniforms, the `vc/hueclue.glsl` include and
  the clue branch exist only under `CAS_CLUE`. The lit drawing publishes a beam in class 7 or 8 while clues are on.
- **Rationale:** the R03-G05-06 finding: code added to a shared program changed one still's bytes although its
  arithmetic was equal; a variant keeps the base source identical after preprocessing, so the R03-G05-05 lit stills
  and the R03-G05-06 input stills stay byte-identical.
- **Alternatives rejected:** a runtime `if (u_clues > 0.5)` in the base beam program (the R03-G05-06 cas-001 risk);
  clue variants for spire and rock programs (they carry no clue).

## D10 — Fixtures and stills

- **Decision:** `CoreTests/Fixtures/progress-fixtures.json` in the Prism form (6 sequences, 6 valid progresses with
  pinned SHA-256, 5 malformed with their typed errors). Stills per runtime in
  `docs/apps/color-alchemy-spires/stills-guide/`: cas-021, cas-061 and cas-081 with clues on (greyscale-checked), the
  reduced celebration end frame of cas-001 and the first view of cas-081 at 390 × 844, each PNG with `SHA256SUMS`,
  compared across runtimes within 2/255.
- **Rationale:** the R03-G03-07 evidence form; cas-081 is the widest board, the hardest portrait fit.
- **Alternatives rejected:** host-rendered images (not renderer output).

## D11 — Cell beam clause

- **Decision:** clarification 4, built from `ColorAlchemySpiresField.trace` (the hue after each cell of the line in
  travel order): enter = the previous cell's hue or the source, leave = the hue after the cell. Appended to
  `cellValue` (so to `cellReading`) as "; beams: " and the entries joined by "; ". The R03-G05-06 test's own reference
  of the cell value gains the same clause, computed independently from the level's beams.
- **Rationale:** one place builds the cell value, so the element, the announcement and the reading agree.
- **Alternatives rejected:** a separate custom content field (VoiceOver reads it only on request).
